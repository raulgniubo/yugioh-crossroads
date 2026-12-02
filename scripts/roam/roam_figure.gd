class_name RoamFigure
extends Node3D
## A person walking around the world: a VRM model when one exists, otherwise a
## stylized stand-in. Faces +Z. Call set_speed() every frame to drive the walk.

var key := ""
var _model: Node3D        # VRM root (or null)
var _rig := {}            # stand-in parts
var _swing_bones := {}    # bone idx -> [parent global basis, relaxed local rotation, side sign]
var _phase := 0.0
var _speed := 0.0
var _time := randf() * 10.0
var _anim: AnimationPlayer = null
var _cur_clip := ""
var _hold := 0.0          # seconds a one-off clip (cheer) still owns the animation
var _riding := false

## Everyday life. `watch` is who this person notices (the player): they turn their head, and
## wave or nod when you walk up. `stance` is what they do when standing still: "stand", "sit"
## or "browse" (looking over shelves). `lively` people shift, scratch, check their phone.
var watch: Node3D = null
var watch_far := false     # a duelist: they follow what happens on the table, however far it is
var stance := "stand"
var lively := true
var greets := true
var _speaking := false
var _look: HeadLook = null
var _fidget_t := randf_range(2.5, 9.0)
var _greet_cd := 0.0
var _was_near := false
var _warm: Array = []
var _warm_t := randf_range(0.2, 1.2)
var _stand_clip := ""
var _started := false


func setup(char_key: String, color: Color, display_name := "", show_name := true) -> void:
	var dev_t0 := Time.get_ticks_usec()
	_setup_now(char_key, color, display_name, show_name)
	PerfJournal.note("person " + char_key, (Time.get_ticks_usec() - dev_t0) / 1000.0)
	if Router._frame_log and Time.get_ticks_usec() - dev_t0 > 12000:
		print("FIGURE %s made in %.0f ms  t=%.1f" % [char_key, (Time.get_ticks_usec() - dev_t0) / 1000.0, Time.get_ticks_msec() / 1000.0])


func _setup_now(char_key: String, color: Color, display_name := "", show_name := true) -> void:
	key = char_key
	_model = Avatars.load_model(char_key) if char_key != "" else null
	if _model:
		add_child(_model)
		if char_key == "player":
			_model.scale *= Profile.height()
		elif char_key.begins_with("net:"):
			var gl: Dictionary = Avatars.guest_look(char_key)
			_model.scale *= float(HeroLook.HEIGHTS[clampi(int(gl.get("look_height", 2)), 0, HeroLook.HEIGHTS.size() - 1)][1])
		await get_tree().process_frame
		_face_plus_z()
		_anim = Avatars.anim_player(_model)
		if Avatars.rest_idle(_model) != "":
			_anim = Avatars.anim_player(_model)
			_stand_clip = "g_rest"
			# (0.72.3: one line for everybody, worked through by the clock; see Avatars.warm_gestures)
			Avatars.warm_gestures(_model, ["wave", "chat", "scratch", "listen", "phone", "cheer"])
			if stand_motion != "":
				stand_as(stand_motion)
		if _anim == null:
			Avatars._relax_pose(_model)
			_collect_bones()
		_add_head_look()
		_find_face()
		Avatars.request_lods(_model)
		ready_to_show = true
		if _riding:
			ride_pose()          # (again, now that the model has been turned to face forward)
		if extra_layers != 0:
			_apply_layers(self)
	else:
		_build_standin(color)
	if show_name and display_name != "":
		var l := Label3D.new()
		l.text = display_name
		l.font_size = 46
		l.pixel_size = 0.0035
		l.outline_size = 10
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		# Drawn over what stands in front (a shop counter, a card display) so the name is never hidden,
		# and only near you, so names do not show through walls across the map.
		l.no_depth_test = true
		l.render_priority = 30
		l.visibility_range_end = 14.0
		l.visibility_range_end_margin = 2.0
		l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		l.position = Vector3(0, 2.05, 0)
		l.modulate = Color(1, 1, 1, 0.95)
		l.outline_modulate = Color(0, 0, 0, 0.8)
		l.name = "NameTag"
		l.add_to_group("name_tags")     # (RoamScene keeps two close people's names from printing over each other)
		add_child(l)


## A mask across the eyes (the Midnight Circle).
func wear_mask() -> void:
	if _model:
		Avatars.add_mask(_model)


func _add_head_look() -> void:
	var sk := Avatars._skeleton(_model)
	if sk == null:
		return
	var h := Avatars.bone(_model, "Head")
	if h < 0:
		return
	_look = HeadLook.new()
	_look.head = h
	_look.neck = sk.find_bone("neck")
	if _look.neck < 0:
		_look.neck = sk.find_bone("Neck")
	# The lowest bone of the back: the one that hangs off the hips, whatever the rig calls it.
	var hip_i := Avatars.bone(_model, "Hips")
	for b in sk.get_bone_count():
		if hip_i >= 0 and sk.get_bone_parent(b) == hip_i and sk.get_bone_name(b).to_lower().contains("spine"):
			_look.spine = b
			break
	for side in [["LeftUpperArm", "LeftLowerArm"], ["RightUpperArm", "RightLowerArm"]]:
		var ua := Avatars.bone(_model, side[0])
		var la := Avatars.bone(_model, side[1])
		if ua >= 0 and la >= 0:
			var sx := signf(sk.get_bone_global_rest(ua).origin.x - sk.get_bone_global_rest(Avatars.bone(_model, "Hips")).origin.x) if Avatars.bone(_model, "Hips") >= 0 else 1.0
			_look.arms.append([ua, la, sx if sx != 0.0 else 1.0])
	sk.add_child(_look)
	var to_sk := sk.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized()
	_look.up = (to_sk * Vector3.UP).normalized()
	_look.right = (to_sk * Vector3.RIGHT).normalized()
	# Which way is "out" for each arm, measured along the figure's own right.
	var hips := Avatars.bone(_model, "Hips")
	for a in _look.arms:
		var off: Vector3 = sk.get_bone_global_rest(a[0]).origin - (sk.get_bone_global_rest(hips).origin if hips >= 0 else Vector3.ZERO)
		a[2] = 1.0 if off.dot(_look.right) >= 0.0 else -1.0


# ---- the face. A model that comes with face shapes (most VRM files do: a blink, an open
# mouth) blinks every few seconds and moves its mouth while it talks. A model with a painted
# face has nothing to move, and is left as it is.
var _face_parts: Array = []      # [[MeshInstance3D, [blink shape indexes], [mouth shape indexes]]]
var _blink_t := randf_range(1.0, 5.0)
var _blink := 0.0
var _mouth := 0.0
var _mouth_until := 0.0      # the mouth moves until then (a line said at the duel table)

## Move the mouth for a line that takes this long (only the face: the body keeps doing what it does).
func mouth_for(secs: float) -> void:
	_mouth_until = _time + secs


func _find_face() -> void:
	_face_parts.clear()
	if _model == null:
		return
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.get_blend_shape_count() == 0:
			continue
		var blinks: Array = []
		var mouths: Array = []
		for i in mi.get_blend_shape_count():
			var nm := str(mi.mesh.get_blend_shape_name(i)).to_lower()
			if nm in ["blink", "fcl_eye_close", "eyeblinkleft", "eyeblinkright", "eye_close", "eyes_closed", "eyesclosed", "blink_l", "blink_r"] or (nm.contains("blink") and not nm.contains("look")):
				blinks.append(i)
			elif nm in ["a", "aa", "fcl_mth_a", "jawopen", "mouthopen", "mouth_open", "v_aa", "viseme_aa", "mouth_a"]:
				mouths.append(i)
		if not blinks.is_empty() or not mouths.is_empty():
			_face_parts.append([mi, blinks, mouths])


func _face(delta: float) -> void:
	if _face_parts.is_empty():
		return
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.2, 6.5) if randf() > 0.15 else 0.32      # now and then a double blink
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta * 7.5)
	var lid := sin(clampf(_blink, 0.0, 1.0) * PI)
	var want := 0.0
	if _speaking or _time < _mouth_until:
		want = clampf(0.3 + 0.45 * sin(_time * 13.0) * sin(_time * 5.3 + 1.0) + 0.2 * sin(_time * 21.0), 0.0, 0.85)
	_mouth = lerpf(_mouth, want, 1.0 - exp(-delta * 22.0))
	for part in _face_parts:
		var mi: MeshInstance3D = part[0]
		if not is_instance_valid(mi):
			continue
		# (Setting a face shape, even to the value it has, makes the chip skin the face again.)
		for i in part[1]:
			if absf(mi.get_blend_shape_value(i) - lid) > 0.004:
				mi.set_blend_shape_value(i, lid)
		for i in part[2]:
			if absf(mi.get_blend_shape_value(i) - _mouth) > 0.004:
				mi.set_blend_shape_value(i, _mouth)


## A small nod hello, done with the head alone.
func do_nod() -> void:
	if _look == null:
		return
	var tw := create_tween()
	tw.tween_property(_look, "nod", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_look, "nod", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


## Talking: hands move while the lines are on screen.
func speak(on: bool) -> void:
	if on == _speaking:
		return
	_speaking = on
	_cur_clip = ""
	if on:
		_hold = 0.0


## A one-off everyday motion from the shared library ("wave", "agree", "bow", "cheer", ...).
func gesture(motion: String, blend := 0.3) -> bool:
	if _model == null or _riding:
		return false
	var c := Avatars.gesture(_model, motion)
	if c == "":
		return false
	_anim = Avatars.anim_player(_model)
	_anim.speed_scale = 1.0
	_play_fresh(c, blend)
	_hold = _anim.get_animation(c).length - 0.3
	_cur_clip = ""
	return true


## Play a one-off clip from its start. (0.96.3) play() of the clip that is already on carries on
## from where it is: the same motion twice in a row (Bastion's cards, crossed arms) started at
## its very end, ran out, and left the body standing still for the whole hold, 10 s at a time.
func _play_fresh(c: String, blend: float, speed := 1.0) -> void:
	var again := _anim.current_animation == c or _anim.assigned_animation == c
	if again:
		_anim.stop(true)
	_anim.play(c, blend, speed)
	if again:
		_anim.seek(0.0, true)


## A motion of a duel ("draw", "point", "hit", ...): like gesture(), at its own speed and, when asked,
## only a part of the clip (seconds `from` .. `to`). Returns false when this model cannot do it.
func act(motion: String, blend := 0.2, speed := 1.0, from := 0.0, to := 0.0) -> bool:
	if _model == null or _riding:
		return false
	var c := Avatars.gesture(_model, motion)
	if c == "":
		return false
	_anim = Avatars.anim_player(_model)
	_anim.speed_scale = 1.0
	_play_fresh(c, blend, speed)
	if from > 0.0:
		_anim.seek(from, true)
	var n := (to if to > from else _anim.get_animation(c).length) - from
	_hold = maxf(0.2, n / maxf(speed, 0.1) - 0.3)
	_cur_clip = ""
	return true


## Draw this figure on more render layers as well (a camera that only sees duelists: the live portraits).
var extra_layers := 0
var ready_to_show := false     # the model is in and dressed

func show_on_layers(mask: int) -> void:
	extra_layers |= mask
	_apply_layers(self)


## (0.99.0) Off those layers again (a Tag Duel's duelist who steps out of the corner picture).
func hide_on_layers(mask: int) -> void:
	extra_layers &= ~mask
	_strip_layers(self, mask)


func _strip_layers(n: Node, mask: int) -> void:
	if n is VisualInstance3D and not (n is Light3D):
		(n as VisualInstance3D).layers &= ~mask
	for c in n.get_children():
		_strip_layers(c, mask)


func _apply_layers(n: Node) -> void:
	if n is VisualInstance3D and not (n is Light3D):
		(n as VisualInstance3D).layers |= extra_layers
	for c in n.get_children():
		_apply_layers(c)


## A card in the right hand for a moment (a duelist drawing one, or about to play one). It is a prop:
## the back of a card, a little larger than life so it reads from across the table.
var _card_prop: MeshInstance3D = null
var _card_tw: Tween = null

func hold_card(secs: float, delay := 0.0) -> void:
	if _model == null or not is_inside_tree():
		return
	var sk := Avatars._first_skeleton(_model)
	if sk == null:
		return
	var b := sk.find_bone("RightHand")
	if b < 0:
		if "--pose-debug" in OS.get_cmdline_user_args():
			print("CARD PROP no RightHand bone")
		return
	if _card_prop == null or not is_instance_valid(_card_prop):
		var att := BoneAttachment3D.new()
		att.name = "CardHand"
		sk.add_child(att)
		att.bone_name = "RightHand"
		_card_prop = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.085, 0.124, 0.002)
		_card_prop.mesh = bm
		bm.size = Vector3(0.085, 0.124, 0.006)
		var m := StandardMaterial3D.new()
		m.albedo_texture = Cards.get_back()
		m.roughness = 0.5
		# It lights itself a little, with a bright edge, so it reads in a dark arena from across the table.
		m.emission_enabled = true
		m.emission_texture = Cards.get_back()
		m.emission_energy_multiplier = 1.5
		var rim := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(0.095, 0.134, 0.003)
		rim.mesh = rb
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.albedo_color = Color(0.75, 0.9, 1.0)
		rim.material_override = rmat
		_card_prop.add_child(rim)
		if "--card-debug" in OS.get_cmdline_user_args():
			bm.size = Vector3(0.085, 0.124, 0.03)
			m.albedo_texture = null
			m.albedo_color = Color(1, 0, 0)
			m.emission = Color(1, 0, 0)
			m.emission_energy_multiplier = 3.0
		_card_prop.material_override = m
		att.add_child(_card_prop)
		# The bone may live in a skeleton of another size (centimetres): undo that, so the card is its own size.
		var sc := att.global_transform.basis.get_scale()
		var mine := global_transform.basis.get_scale()
		_card_prop.scale = Vector3(mine.x / maxf(sc.x, 0.0001), mine.y / maxf(sc.y, 0.0001), mine.z / maxf(sc.z, 0.0001))
		# Out past the fingers, standing up in the hand.
		_card_prop.position = CARD_AT * (mine.y / maxf(sc.y, 0.0001))
		_card_prop.rotation = CARD_TURN
		_card_prop.visible = false
		if extra_layers != 0:
			_apply_layers(att)
		if "--pose-debug" in OS.get_cmdline_user_args():
			print("CARD PROP bone ", b, " att scale ", sc, " mine ", mine, " prop scale ", _card_prop.scale, " at ", _card_prop.position, " world ", att.global_position)
	if _card_tw:
		_card_tw.kill()
	_card_tw = create_tween()
	_card_tw.tween_interval(maxf(delay, 0.001))
	_card_tw.tween_callback(func(): _card_prop.visible = true)
	_card_tw.tween_interval(secs)
	_card_tw.tween_callback(func(): _card_prop.visible = false)

const CARD_AT := Vector3(0.0, 0.11, 0.025)
const CARD_TURN := Vector3(0.0, 1.5708, 0.0)


## Stand in a motion of the library from now on (a duelist's own stance), in place of the calm stand.
var stand_motion := ""

func stand_as(motion: String) -> bool:
	stand_motion = motion
	if _model == null or not _model.is_inside_tree():
		return false      # (the model is still on its way: setup applies it when it is in)
	var c := Avatars.gesture(_model, motion)
	if c == "":
		return false
	_stand_clip = c
	_cur_clip = ""
	return true


func _idle_clip() -> String:
	if stance == "sit" or stance == "rest":
		# "sit": upright at a table, hands busy. "rest": leaning on the knees, on a bench.
		var c := Avatars.gesture(_model, "sittalk" if (stance == "sit" or _speaking) else "sit")
		if c != "":
			return c
	if _speaking:
		var c2 := Avatars.gesture(_model, "chat")
		if c2 != "":
			return c2
	if _stand_clip != "":
		return _stand_clip
	return Avatars.clip(_anim, "idle")


func _live(delta: float) -> void:
	_greet_cd -= delta
	var near := false
	var want_yaw := 0.0
	var want_pitch := 0.0
	if watch and is_instance_valid(watch) and watch != self:
		var local := to_local(watch.global_position + Vector3(0, 1.5, 0)) - Vector3(0, 1.5, 0)
		var dist := Vector2(local.x, local.z).length()
		if dist < (40.0 if watch_far else 5.5) and dist > 0.25:
			var ang := atan2(local.x, local.z)
			if absf(ang) < 1.75:
				want_yaw = clampf(ang, -1.15, 1.15)
				want_pitch = clampf(-atan2(local.y, dist), -0.3, 0.3)
		near = dist < 3.4
	if _look:
		var k := 1.0 - exp(-delta * 5.0)
		_look.yaw = lerpf(_look.yaw, want_yaw if stance == "stand" or absf(want_yaw) < 0.9 else 0.0, k)
		# The talking clip hunches forward; lift the chin so a speaker looks at who they talk to.
		_look.pitch = lerpf(_look.pitch, want_pitch - (0.3 if _speaking and stance == "stand" else 0.0), k)
		if _speaking or _time < _mouth_until:
			# Nobody talks with a still head: small nods on the beat of the words.
			_look.pitch += (sin(_time * 7.3) * 0.022 + sin(_time * 11.9) * 0.012) * k * 6.0
			_look.yaw += sin(_time * 3.1) * 0.012 * k * 6.0
	_face(delta)
	if _speed >= 0.3 or _hold > 0.0 or _speaking:
		_was_near = near
		return
	# Someone walks up: a wave or a nod, once in a while.
	if near and not _was_near and greets and _greet_cd <= 0.0 and stance == "stand":
		_greet_cd = randf_range(35.0, 60.0)
		if randf() < 0.5 and gesture("wave"):
			_hold = minf(_hold, 3.4)
		else:
			do_nod()
		_fidget_t = randf_range(6.0, 12.0)
	_was_near = near
	if not lively or _hold > 0.0:
		return
	_fidget_t -= delta
	if _fidget_t <= 0.0:
		_fidget_t = randf_range(9.0, 22.0)
		var pool: Array = []
		if stance == "stand":
			pool = ["scratch", "listen", "phone"]
		elif stance == "browse":
			pool = ["listen", "scratch"]
		if not pool.is_empty() and gesture(str(pool[randi() % pool.size()]), 0.45) and _hold > 6.5:
			_hold = 6.5


## Sit this person on a duel runner. With a `fit` (RiderFit: where this frame's saddle, grips
## and pegs are) the body is posed to reach them; without one, or for a model with no bones to
## pose, the old all-purpose crouch is used. The walk and idle animations are switched off.
var _ride_fit := {}
var _ride_fitted := false
var _ride_size := 0.0
var _ride_last := Vector3(-9, -9, -9)


func ride_pose(fit: Dictionary = _ride_fit) -> void:
	_riding = true
	_ride_fit = fit
	_ride_fitted = false
	if _model == null:
		return
	var ap := Avatars.anim_player(_model)
	if ap:
		ap.stop()
		ap.active = false
	if _look:
		_look.active = false
	var sk := Avatars._skeleton(_model)
	if sk == null:
		return
	if not fit.is_empty() and get_parent() is Node3D:
		sk.reset_bone_poses()
		_model.position = Vector3.ZERO
		# (measured afresh each time: the first call comes before the model is turned to face forward)
		if _ride_size <= 0.0:
			_ride_size = scale.x
		scale = Vector3.ONE * _ride_size
		if _model.has_meta("ride_state"):
			_model.remove_meta("ride_state")
		if RiderFit.pose(self, _model, fit):
			_ride_fitted = true
			_ride_last = Vector3.ZERO
			return
	sk.reset_bone_poses()
	var map: Dictionary = _model.get_meta("human_bones", {})
	var turn := func(human: String, axis: Vector3, deg: float):
		var idx := sk.find_bone(str(map.get(human, human)))
		if idx < 0:
			idx = sk.find_bone(human.to_lower())
		if idx < 0:
			return
		var g := sk.get_bone_global_pose(idx)
		g.basis = Basis(axis, deg_to_rad(deg)) * g.basis
		sk.set_bone_global_pose(idx, g)
	# Point a limb (from this bone to its first child) along a direction, in the model's own
	# space where +Z is forward and +Y is up. Works whatever pose the model rests in.
	var aim := func(human: String, dir: Vector3):
		var idx := sk.find_bone(str(map.get(human, human)))
		if idx < 0:
			return
		var kids := sk.get_bone_children(idx)
		if kids.is_empty():
			return
		var g := sk.get_bone_global_pose(idx)
		var cur: Vector3 = (sk.get_bone_global_pose(kids[0]).origin - g.origin).normalized()
		if cur.length() < 0.5:
			return
		g.basis = Basis(Quaternion(cur, dir.normalized())) * g.basis
		sk.set_bone_global_pose(idx, g)
	# Parents before children: each move carries everything below it along.
	turn.call("Spine", Vector3.RIGHT, 38.0)
	turn.call("Head", Vector3.RIGHT, -30.0)
	for side in ["Left", "Right"]:
		var idx := sk.find_bone(str(map.get(side + "UpperArm", "")))
		var sx := 1.0
		if idx >= 0:
			sx = 1.0 if sk.get_bone_global_rest(idx).origin.x >= 0.0 else -1.0
		aim.call(side + "UpperArm", Vector3(0.16 * sx, -0.42, 0.9))
		aim.call(side + "LowerArm", Vector3(-0.06 * sx, -0.12, 1.0))
		aim.call(side + "UpperLeg", Vector3(0.3 * sx, -0.36, 0.9))
		aim.call(side + "LowerLeg", Vector3(0.0, -0.6, -0.8))
	# Sit down onto the saddle.
	_model.position.y = -0.2


## While riding: down on the tank (`tuck` 0..1) and into the corner (`lean`, about -1..1, the
## way the runner is shown leaning). The hands stay on the grips and the feet on the pegs.
## Returns false for a figure with no fitted pose (the caller then moves it whole, as before).
func ride_move(tuck: float, lean: float) -> bool:
	if not _ride_fitted or _model == null:
		return false
	var now := Vector3(snappedf(tuck, 0.04), snappedf(lean, 0.03), 0.0)
	if now == _ride_last:
		return true
	_ride_last = now
	RiderFit.pose(self, _model, _ride_fit, now.x, -now.y * 0.26, now.y * 0.09)
	return true


## Somebody who sits needs something to sit on. Looks under them once the room is built and,
## if there is no seat there already, puts a small stool in.
func seat_if_needed() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.95, 0)
	var q := PhysicsRayQueryParameters3D.create(from, global_position + Vector3(0, 0.2, 0), 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		return
	var back := -global_transform.basis.z.normalized()
	var q2 := PhysicsRayQueryParameters3D.create(from + back * 0.18, global_position + back * 0.18 + Vector3(0, 0.2, 0), 1)
	if not space.intersect_ray(q2).is_empty():
		return
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.25, 0.16)
	wood.roughness = 0.7
	var pad := StandardMaterial3D.new()
	pad.albedo_color = Color(0.2, 0.22, 0.3)
	pad.roughness = 0.9
	var stool := Node3D.new()
	add_child(stool)
	stool.position = Vector3.ZERO
	var top := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.24
	tm.bottom_radius = 0.24
	tm.height = 0.07
	tm.radial_segments = 18
	top.mesh = tm
	top.material_override = pad
	top.position.y = SEAT_H - 0.035
	stool.add_child(top)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.25
	rm.bottom_radius = 0.23
	rm.height = 0.05
	rm.radial_segments = 18
	rim.mesh = rm
	rim.material_override = wood
	rim.position.y = SEAT_H - 0.09
	stool.add_child(rim)
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.022
		lm.bottom_radius = 0.028
		lm.height = SEAT_H - 0.1
		lm.radial_segments = 8
		leg.mesh = lm
		leg.material_override = wood
		leg.position = Vector3(cos(a) * 0.17, (SEAT_H - 0.1) / 2.0, sin(a) * 0.17)
		stool.add_child(leg)


const SEAT_H := 0.5

## The dorm jacket this person has on ("" for their own clothes), so their picture matches.
var coat := ""


## Put a Duel Academy dorm jacket on this person.
func wear_uniform(color: Color) -> void:
	if _model == null:
		return
	coat = color.to_html(false)
	Avatars.wear(_model, key, color)


## Play a one-off motion ("victory"), then fall back to idle. Returns false without one.
func play_once(motion: String, loops := 1) -> bool:
	if _model == null:
		return false
	if _anim == null:
		_anim = Avatars.anim_player(_model)
	if _anim == null and Avatars.gesture(_model, "stand") == "":
		return false
	var lib_motion: String = {"victory": "cheer", "lose": "defeat", "bow": "bow", "cheer": "cheer2"}.get(motion, "")
	var c := Avatars.gesture(_model, lib_motion) if lib_motion != "" else ""
	if c == "":
		c = Avatars.clip(_anim, motion)
	if c == "" or (motion != "idle" and c == Avatars.clip(_anim, "idle")):
		return false
	_anim = Avatars.anim_player(_model)
	_anim.speed_scale = 1.0
	_play_fresh(c, 0.2)
	_hold = _anim.get_animation(c).length * loops - 0.25
	_cur_clip = ""
	return true


func set_speed(s: float) -> void:
	_speed = s


func _face_plus_z() -> void:
	var sk := Avatars._skeleton(_model)
	if sk == null:
		return
	var toes := Avatars.bone(_model, "LeftToes")
	var foot := Avatars.bone(_model, "LeftFoot")
	if toes == -1 or foot == -1:
		return
	var dz := sk.get_bone_global_rest(toes).origin.z - sk.get_bone_global_rest(foot).origin.z
	if dz < 0.0:
		_model.rotation.y = PI


func _collect_bones() -> void:
	var sk := Avatars._skeleton(_model)
	if sk == null:
		return
	for pair in [["LeftUpperLeg", 1.0], ["RightUpperLeg", -1.0], ["LeftUpperArm", -0.6], ["RightUpperArm", 0.6], ["LeftLowerLeg", 0.0], ["RightLowerLeg", 0.0]]:
		var b := Avatars.bone(_model, pair[0])
		if b == -1:
			continue
		var parent := sk.get_bone_parent(b)
		var pb := sk.get_bone_global_rest(parent).basis if parent != -1 else Basis()
		_swing_bones[b] = [pb, sk.get_bone_pose_rotation(b), pair[1], pair[0]]


# ---- pacing: somebody far down the street does not need sixty poses a second, and somebody
# behind the camera does not need any. Close up (and whenever they talk or act) nothing changes.
static var _eye := Vector3.ZERO
static var _eye_frame := -1
## (0.96.1) The camera's view, once a frame. Whether somebody is in it is worked out here, not
## asked of a VisibleOnScreenNotifier3D: on Raul's Mac (Vulkan) the notifier said "not on screen"
## for people in plain view, so everybody past 7 m stood frozen until you walked up to them.
static var _view: Array[Plane] = []
var _pace := 0                # 0 every frame, 1 every 2nd, 2 every 4th, 3 resting (out of view)
var _acc := 0.0
var _slot := randi() % 4
var _shadow_parts: Array = []
var _lod_parts: Array = []
var always_live := false


func _set_pace(p: int) -> void:
	if p == _pace:
		return
	var far_now := p >= 2
	var far_was := _pace >= 2
	_pace = p
	_acc = 0.0
	if _anim:
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if p == 0 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _model and Settings.gfx_preset != Settings.GFX_PRESETS.size() - 1 and not ("--no-lodbias" in OS.get_cmdline_user_args()):
		# People are the heaviest thing on a street (a real report: 1.6 million triangles of them,
		# a third of the frame). Past 26 m a person is drawn from the lighter version of the
		# model sooner, past 55 m sooner still. On Max everybody keeps every triangle.
		if _lod_parts.is_empty():
			_lod_parts = _model.find_children("*", "GeometryInstance3D", true, false)
		var bias: float = [1.0, 0.5, 0.28, 0.28][clampi(p, 0, 3)]
		for g in _lod_parts:
			if is_instance_valid(g):
				(g as GeometryInstance3D).lod_bias = bias
	if far_now != far_was and _model:
		# From that far a person's shadow is a smudge, and it is the most expensive smudge there is.
		if _shadow_parts.is_empty():
			for g in _model.find_children("*", "GeometryInstance3D", true, false):
				if (g as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
					_shadow_parts.append(g)
		for g in _shadow_parts:
			if is_instance_valid(g):
				(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far_now else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## How much time this figure should act out this frame: all of it, a few frames' worth at
## once, or none.
func _paced(delta: float) -> float:
	if _anim == null or key == "player" or always_live or _speaking or _hold > 0.0 or not is_inside_tree():
		_set_pace(0)
		_touch_up(true)
		return delta
	var f := Engine.get_process_frames()
	if f != _eye_frame:
		_eye_frame = f
		var cam := get_viewport().get_camera_3d()
		if cam:
			_eye = cam.global_position
			_view = cam.get_frustum()
		else:
			_view.clear()
	var d := _eye.distance_squared_to(global_position)
	var p := 0 if d < 26.0 * 26.0 else (1 if d < 55.0 * 55.0 else 2)
	if TexFit.on():
		# (0.96.6) A phone: everything of a person (every frame, head turn, shadow) within 15 m,
		# every other frame to 34 m, every fourth beyond. On a 6 inch screen nobody can tell.
		p = 0 if d < 15.0 * 15.0 else (1 if d < 34.0 * 34.0 else 2)
	if d > 49.0 and not _in_view():
		p = 3
	_set_pace(p)
	_touch_up(p == 0)
	if p == 0:
		if _look:
			# Eased out over the last 8 m, so nothing pops when the touches go off at 26 m.
			_look.fade = clampf(((15.0 if TexFit.on() else 26.0) - sqrt(d)) / (5.0 if TexFit.on() else 8.0), 0.0, 1.0)
		return delta
	if p == 3:
		return 0.0
	_acc += delta
	if (f + _slot) % (2 if p == 1 else 4) != 0:
		return 0.0
	var out := _acc
	_acc = 0.0
	_anim.advance(out)
	return out


## In the camera's view: a ball around the body (1.6 m across its middle) against the six sides
## of the view. Generous on purpose: one wrongly paused is worse than one moved for nothing.
func _in_view() -> bool:
	return in_view_at(global_position + Vector3(0, 0.9 * scale.y, 0), 1.6 * maxf(scale.x, scale.y))


static func in_view_at(c: Vector3, r: float) -> bool:
	if _view.is_empty():
		return true
	for pl in _view:
		if pl.distance_to(c) > r:
			return false
	return true


## The small touches on top of the animation (head turn, arms tucked in) are a skeleton
## modifier, and a modifier that is on re-poses its skeleton EVERY frame, which makes the
## graphics chip skin the whole body again every frame: also for somebody 80 m away who is
## only animated every 4th frame, and for somebody behind the camera who is not animated at
## all. Measured in Domino at night: 93 of 117 skeletons were re-posed every single frame.
## So the touches are on for the people near you (the ones animated every frame anyway) and
## off for everybody else. (Switching a modifier on and off also re-poses the skeleton, and
## shows a frame without the touches: it is switched only when somebody crosses the 26 m line.)
func _touch_up(on: bool) -> void:
	if _look and _look.active != on:
		_look.active = on
		if on:
			_look.fade = 1.0


func _process(delta: float) -> void:
	if _riding:
		return
	delta = _paced(delta)
	if delta <= 0.0:
		return
	_time += delta
	var walk := clampf(_speed / 4.0, 0.0, 1.6)
	_phase += delta * (2.0 + _speed * 2.2)
	var s := sin(_phase)
	if _model:
		_live(delta)
		# Sitting: the motions were made with the body well behind the feet, so slide the model
		# forward until the hips are over this node. A seat is then simply "where the node is".
		var seat_shift := Vector3.ZERO
		if _speed < 0.3 and _hold <= 0.0:
			if stance == "sit":
				seat_shift = Vector3(0.14, 0, 0.29)
			elif stance == "rest":
				seat_shift = Vector3(-0.11, 0, 0.31)
		var k := 1.0 - exp(-delta * 8.0)
		if _look:
			_look.sit_up = lerpf(_look.sit_up, 0.36 if (stance == "rest" and _speed < 0.3 and _hold <= 0.0 and not _speaking) else 0.0, k)
		_model.position.x = lerpf(_model.position.x, seat_shift.x, k)
		_model.position.z = lerpf(_model.position.z, seat_shift.z, k)
	if _hold > 0.0:
		_hold -= delta
		if _speed < 0.3:
			return
		_hold = 0.0       # started walking: drop the gesture
	if _model and _anim:
		var want := _idle_clip() if _speed < 0.3 else Avatars.clip(_anim, "run" if _speed > 5.5 else "walk")
		if want != "" and want != _cur_clip:
			var first := not _started
			_started = true
			_cur_clip = want
			_anim.play(want, 0.35)
			if first and _speed < 0.3:
				# Nobody breathes in step with the person next to them.
				_anim.seek(randf() * _anim.get_animation(want).length, true)
		if _speed >= 0.3:
			_anim.speed_scale = clampf(_speed / (6.5 if _speed > 5.5 else 1.6), 0.6, 1.8)
		else:
			_anim.speed_scale = 1.0
	elif _model:
		var sk := Avatars._skeleton(_model)
		if sk:
			for b in _swing_bones:
				var info: Array = _swing_bones[b]
				var angle: float
				if str(info[3]).ends_with("LowerLeg"):
					var side := 1.0 if str(info[3]).begins_with("Left") else -1.0
					angle = -maxf(0.0, sin(_phase * side + 0.9)) * 0.7 * walk
				else:
					angle = s * 0.55 * walk * float(info[2])
				var q := Quaternion(Vector3.RIGHT, angle)
				var pb: Basis = info[0]
				var local := pb.inverse() * Basis(q) * pb * Basis(info[1])
				sk.set_bone_pose_rotation(b, local.get_rotation_quaternion())
		_model.position.y = absf(cos(_phase)) * 0.035 * walk + sin(_time * 1.7) * 0.004
	elif _rig.has("model"):
		(_rig["model"] as DuelistModel).set_speed(_speed)


# ------------------------------------------------------------------ stand-in

func _build_standin(color: Color) -> void:
	var m := DuelistModel.new()
	add_child(m)
	var l: Dictionary = DuelistModel.player_look() if key == "player" else DuelistModel.look_for(key, color)
	m.build(l)
	_rig["model"] = m

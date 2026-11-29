class_name RiderFitView
extends CanvasLayer
## Dev (`-- --rider-fit=<frame>[:key[:tuck[:lean]]]`): one runner with its rider from the side, from
## behind and from above, flat (no perspective), over a 10 cm grid in the runner's own space,
## with the fit's saddle, grip and peg points marked. For setting RiderFit.FITS by eye.

const PPM := 250.0

var _frame := 0
var _key := "player"
var _tuck := 0.0
var _lean := 0.0
var _bare := false
var _fig: RoamFigure = null
var _shots: Array = []
var _out := ""
var _stage: Node3D = null
var _holder: Node3D = null
var _grids: Array = []
var _tag: Label = null


## One or more shots, "+" between them: <frame>[:key[:tuck[:lean]]]
func setup(arg: String) -> void:
	for spec in arg.split("+"):
		var parts := spec.split(":")
		for f in parts[0].split(","):
			_shots.append([int(f), parts[1] if parts.size() > 1 and parts[1] != "" else "player", float(parts[2]) if parts.size() > 2 else 0.0, float(parts[3]) if parts.size() > 3 else 0.0])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fit-out="):
			_out = a.substr(10)


func _ready() -> void:
	layer = 95
	var k := get_viewport().get_visible_rect().size.x / 1280.0
	var bg := ColorRect.new()
	bg.color = Color(0.82, 0.84, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var world := World3D.new()
	var views := [
		[Rect2(0, 0, 800, 480), Vector3(0, 0.86, 6), Vector3(0, 0.86, 0), "side"],
		[Rect2(800, 0, 480, 480), Vector3(-6, 0.86, 0), Vector3(0, 0.86, 0), "behind"],
		[Rect2(0, 480, 800, 240), Vector3(0, 6, 0), Vector3(0, 0, 0), "above"],
	]
	for v: Array in views:
		var r := Rect2((v[0] as Rect2).position * k, (v[0] as Rect2).size * k)
		var c := SubViewportContainer.new()
		c.position = r.position
		c.size = r.size
		add_child(c)
		var vp := SubViewport.new()
		vp.size = Vector2i(r.size)
		vp.world_3d = world
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		c.add_child(vp)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = (v[0] as Rect2).size.y / PPM
		cam.position = v[1]
		vp.add_child(cam)
		cam.look_at(v[2], Vector3.UP if v[3] != "above" else Vector3(0, 0, -1))
		cam.current = true
		if _stage == null:
			_stage = Node3D.new()
			vp.add_child(_stage)
			var env := WorldEnvironment.new()
			var e := Environment.new()
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.82, 0.84, 0.88)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(1, 1, 1)
			e.ambient_light_energy = 0.7
			env.environment = e
			_stage.add_child(env)
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-45, 30, 0)
			sun.light_energy = 1.1
			_stage.add_child(sun)
		var grid := _Grid.new()
		grid.kind = v[3]
		grid.ppm = PPM * k
		grid.size = r.size
		grid.position = r.position
		add_child(grid)
		_grids.append(grid)
	_tag = Label.new()
	_tag.position = Vector2(820, 500) * k
	_tag.add_theme_color_override("font_color", Color(0.1, 0.1, 0.15))
	_tag.add_theme_font_size_override("font_size", 30)
	add_child(_tag)
	await get_tree().create_timer(1.0).timeout
	while Router.loading:
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	for i in _shots.size():
		var shot: Array = _shots[i]
		_key = shot[1]
		_tuck = shot[2]
		_lean = shot[3]
		_bare = _key == "none"
		await _show(int(shot[0]))
		if _out != "":
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_out, i])
			print("RIDER-FIT saved %s_%d.png" % [_out, i])
	if _out != "":
		get_tree().quit()


func _show(frame: int) -> void:
	_frame = frame
	if _holder:
		_holder.queue_free()
	_holder = Node3D.new()
	_stage.add_child(_holder)
	for g: _Grid in _grids:
		g.fit = RiderFit.fit(_frame)
		g.queue_redraw()
	var made := RiderFit.add_bike(_holder, _frame)
	if not made.is_empty():
		var bx: AABB = made[1]
		print("RIDER-FIT frame %d box %s scale %.3f own %s" % [_frame, str(bx.size), float(made[2]), str(made[3])])
	_tag.text = "%d  %s   %s   tuck %.1f lean %.1f" % [_frame, TurboGarage.FRAMES[_frame % 8], _key, _tuck, _lean]
	_fig = null
	if not _bare:
		_fig = RoamFigure.new()
		RiderFit.seat(_holder, _fig, _frame)
		_fig.setup(_key, Color(0.3, 0.6, 1.0), "", false)
		_fig.ride_pose.call_deferred(RiderFit.fit_of(_holder, _frame))
		await _late()
	else:
		await get_tree().create_timer(0.3).timeout


func _late() -> void:
	await get_tree().create_timer(1.2).timeout
	if _fig == null:
		return
	if _tuck != 0.0 or _lean != 0.0:
		print("RIDER-FIT move ", _fig.ride_move(_tuck, _lean))
	var m: Node3D = _fig._model
	if m != null:
		var st: Dictionary = m.get_meta("ride_state", {})
		var sk := Avatars._skeleton(m)
		var names := []
		for n: String in (st.get("b", {}) as Dictionary):
			names.append(n)
		print("RIDER-FIT fitted ", _fig._ride_fitted, " lean ", st.get("lean", -1), " grow ", st.get("grow", 0), " scale ", _fig.scale.x, " arm ", st.get("arm", 0), " leg ", st.get("leg", 0), " fingers ", (st.get("fingers", {}) as Dictionary).keys(), " bones ", names)
		if sk and OS.get_cmdline_user_args().has("--rider-bones"):
			var all := []
			for i in sk.get_bone_count():
				all.append(sk.get_bone_name(i))
			print("RIDER-FIT all bones ", all)


class _Grid:
	extends Control
	var kind := "side"
	var fit := {}
	var ppm := 250.0

	func _draw() -> void:
		var c := size * 0.5
		var mid_y := 0.86 if kind != "above" else 0.0
		var thin := Color(0, 0, 0, 0.10)
		var bold := Color(0, 0, 0, 0.28)
		var font := ThemeDB.fallback_font
		for i in range(-20, 21):
			var x := c.x + i * 0.1 * ppm
			if x >= 0 and x <= size.x:
				draw_line(Vector2(x, 0), Vector2(x, size.y), bold if i % 5 == 0 else thin, 1.0)
				if i % 5 == 0:
					var val := i * 0.1 if kind != "above" else i * 0.1
					draw_string(font, Vector2(x + 2, size.y - 4), "%.1f" % val, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0, 0.7))
		for j in range(-10, 30):
			var yv := j * 0.1
			var y := c.y - (yv - mid_y) * ppm
			if kind == "above":
				y = c.y + yv * ppm
			if y >= 0 and y <= size.y:
				draw_line(Vector2(0, y), Vector2(size.x, y), bold if j % 5 == 0 else thin, 1.0)
				if j % 5 == 0:
					draw_string(font, Vector2(2, y - 2), "%.1f" % yv, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0, 0.7))
		# The fit's points.
		if fit.is_empty():
			return
		var seat: Vector2 = fit["seat"]
		var grip: Vector3 = fit["grip"]
		var peg: Vector3 = fit["peg"]
		var pts := []
		match kind:
			"side":
				pts = [[Vector2(seat.x, seat.y), Color.RED], [Vector2(grip.x, grip.y), Color.BLUE], [Vector2(peg.x, peg.y), Color(0, 0.6, 0)]]
			"behind":
				pts = [[Vector2(0, seat.y), Color.RED], [Vector2(grip.z, grip.y), Color.BLUE], [Vector2(-grip.z, grip.y), Color.BLUE], [Vector2(peg.z, peg.y), Color(0, 0.6, 0)], [Vector2(-peg.z, peg.y), Color(0, 0.6, 0)],
					[Vector2(float(fit.get("knee", 0.2)), seat.y - 0.1), Color.MAGENTA], [Vector2(-float(fit.get("knee", 0.2)), seat.y - 0.1), Color.MAGENTA]]
			"above":
				pts = [[Vector2(seat.x, 0), Color.RED], [Vector2(grip.x, grip.z), Color.BLUE], [Vector2(grip.x, -grip.z), Color.BLUE], [Vector2(peg.x, peg.z), Color(0, 0.6, 0)], [Vector2(peg.x, -peg.z), Color(0, 0.6, 0)]]
		for p: Array in pts:
			var q: Vector2 = p[0]
			var at := Vector2(c.x + q.x * ppm, c.y - (q.y - mid_y) * ppm)
			if kind == "above":
				at = Vector2(c.x + q.x * ppm, c.y + q.y * ppm)
			draw_line(at - Vector2(7, 0), at + Vector2(7, 0), p[1], 2.0)
			draw_line(at - Vector2(0, 7), at + Vector2(0, 7), p[1], 2.0)

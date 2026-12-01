class_name WorldLife
extends Node3D
## Everything that makes a district feel lived in: street dressing, clouds, lamp halos, birds that
## scatter, cats to pet, people sitting and chatting, benches you can sit on, vending machines,
## favors to do for people, and the small sounds of the place.

var scene: Node                 # the RoamScene
var city: CityBuilder
var key := "domino"
var _t := 0.0
var _clouds: Array = []
var _halos: Array = []          # [Sprite3D, OmniLight3D]
var _flocks: Array = []         # [{birds: [...], home: Vector3, state, t}]
var _gulls: Array = []
var _flutter: Array = []        # butterflies: [node, center, phase]
var _pairs: Array = []          # chatting pairs: [figure a, figure b, timer, who]
var _items: Array = []          # errand items lying around: [node, errand]
var _water: Array = []          # fountain sounds waiting for their stream
var _amb_t := 3.0
var _waves: Array = []
var errands := {}               # id -> 0 not started, 1 looking, 2 item found, 3 done
var seated := false
var duels: StreetDuels
var tourney: TourneyWorld
var _seat_out := Vector3.ZERO

const PEOPLE := ["student_boy", "student_girl", "office_worker", "stylish_woman", "street_duelist", "duelist_f1", "duelist_m5", "duelist_m9"]

## Favors people ask of you. "giver" is the id of someone in the district.
const ERRANDS := {
	"newdomino": [
		{"id": "nd_wrench", "giver": "nd_rider", "thing": "the torque wrench", "at": Vector3(-26.0, 0, -5.6),
			"ask": ["I lent my torque wrench to a guy at the Runner Showcase and he never brought it back.", "It's got orange tape on the handle. If you're headed up that way, grab it for me?"],
			"wait": ["The showcase is north-west, past Security. Orange tape on the handle."],
			"done": ["That's her! Twelve years I've had this wrench. Here, for the legwork."], "reward": 300},
		{"id": "nd_part", "giver": "nd_rider", "thing": "a runner fuel cell", "at": Vector3(14.0, 0, 37.6),
			"ask": ["Since you're so good at finding things: a courier dropped a fuel cell for me somewhere in the Daimon Market.", "It glows blue. Hard to miss, unless a cook has put it under a counter."],
			"wait": ["The market row, south-east. Blue glow."],
			"done": ["Still sealed. You just saved somebody's race. Take this, and come ride the ring some time."], "reward": 450},
		{"id": "nd_collar", "giver": "nd_resident", "thing": "a diamond cat collar", "at": Vector3(20.6, 0, 20.4),
			"ask": ["My cat came home from her walk without her collar. It is, I'm afraid, rather valuable.", "She likes the fountain and the square by the card shop. Would you look? I don't go down there."],
			"wait": ["Somewhere between the fountain and the card shop, I imagine."],
			"done": ["Oh, wonderful. She will pretend she never lost it. Please, take this for your trouble."], "reward": 400},
		{"id": "nd_mic", "giver": "nd_mc", "thing": "the lucky microphone", "at": Vector3(-14.5, 0, 22.4),
			"ask": ["Disaster! My lucky microphone! I had it at the cafe this morning and now I'm announcing with a spare!", "The crowd can TELL. Please, the cafe terrace, south-west!"],
			"wait": ["The cafe terrace! South-west! Hurry, the qualifiers start soon!"],
			"done": ["LAAADIES AND GENTLEMEN, it's BACK! You, my friend, are a hero of the sport. Take this!"], "reward": 350},
	],
	"domino": [
		{"id": "dom_card", "giver": "kid", "thing": "a lost card", "at": Vector3(21.0, 0, 62.5),
			"ask": ["Oh no, oh no... I dropped my best card somewhere by the harbor benches.", "If you see it, could you bring it back? I'll make it worth your while!"],
			"wait": ["Any luck? I dropped it down by the harbor, near the benches."],
			"done": ["My card! You found it! Here, take this. You earned it."], "reward": 250},
		{"id": "dom_card2", "giver": "kid", "thing": "a torn card sleeve", "at": Vector3(26.0, 0, 52.2),
			"ask": ["Wait. Look at the corner. This isn't my card. Mine has a little star I drew on the sleeve. Somebody swapped it!", "The takoyaki man at the harbor market said someone was hanging around the stalls. Could you look there?"],
			"wait": ["The harbor market, by the stalls. Anything that looks out of place."],
			"done": ["A torn sleeve... with a star on it. That's mine! And there's paint on it. Blue paint."], "reward": 150},
		{"id": "dom_card3", "giver": "kid", "thing": "the card with the star", "at": Vector3(24.5, 0, -24.5),
			"ask": ["Blue paint like that is only in one place: the back alleys behind the cafe, where they painted the shutters.", "One more look? Please? It's the first rare card I ever pulled."],
			"wait": ["The back alleys behind the cafe. Be careful back there."],
			"done": ["THAT'S IT! That's the real one! You went all over the city for a kid's card.", "I'm going to be a duelist like you. Here. I saved up. Don't say no."], "reward": 600},
		{"id": "dom_parcel", "giver": "vendor", "thing": "the parcel", "at": Vector3(-3.5, 0, -41.0),
			"ask": ["A courier left my parcel of sleeves in the KaibaCorp plaza by mistake.", "My knees aren't what they were. Would you fetch it for me?"],
			"wait": ["The parcel should still be in the plaza, up north by the tower."],
			"done": ["That's the one. Not a scratch on it. Thank you, here's something for your trouble."], "reward": 250},
	],
	"academy": [
		{"id": "ac_deckbox", "giver": "syrus", "thing": "Syrus's deck box", "at": Vector3(50.5, 0, 53.0),
			"ask": ["I left my deck box on the beach this morning and now I can't find it...", "If you're heading that way, could you look for it? Please?"],
			"wait": ["It's a small blue box. I think I left it near the umbrellas on the beach."],
			"done": ["You found it! Oh man, thank you. I thought I'd have to tell my brother. Take this!"], "reward": 250},
		{"id": "ac_deckbox2", "giver": "syrus", "thing": "Syrus's missing card", "at": Vector3(-33.0, 0, 36.6),
			"ask": ["The box is back, but my best card isn't in it. I think... I think I know where it is.", "I went to the old dorm path last night to practice where nobody could watch. I got scared and ran. Could you look by the lanterns?"],
			"wait": ["The lantern path into the old woods. I'm not going back there in the dark."],
			"done": ["You found it. You went out there for me.", "My brother says a duelist is only as good as the friends who show up. I think I finally get it. Thank you."], "reward": 500},
		{"id": "ac_notes", "giver": "professor", "thing": "the lecture notes", "at": Vector3(41.5, 0, -34.0),
			"ask": ["I was reading at the lookout and the wind took my lecture notes right out of my hands.", "Would you be so kind as to gather them up?"],
			"wait": ["The lookout is past the practice fields, at the north-east cliff."],
			"done": ["Every page! Splendid. Consider this extra credit."], "reward": 250},
	],
}


func setup(roam: Node) -> void:
	scene = roam
	city = roam.city
	key = str(Router.roam.get("district", "domino"))
	errands = roam.extras._errands if roam.extras else {}
	if key == "museum":
		# The Curator's museum has no street life: nothing in it is allowed to change.
		tourney = TourneyWorld.new()
		add_child(tourney)
		duels = StreetDuels.new()
		add_child(duels)
		return
	_build_clouds()
	_build_halos()
	match key:
		"academy":
			_decor_academy()
		"newdomino":
			_decor_newdomino()
		"satellite", "heartland":
			_decor_arena()
		_:
			_decor_domino()
	_build_seats()
	_room_extras()
	_build_routines()
	tourney = TourneyWorld.new()
	add_child(tourney)
	tourney.setup(scene, self)
	duels = StreetDuels.new()
	add_child(duels)
	# Story scenes stage their own crowd; the street duels sit out a chapter.
	if str(Router.roam.get("story", "")) == "":
		duels.setup(self, key)
	if "--sit" in OS.get_cmdline_user_args():
		get_tree().create_timer(0.5).timeout.connect(debug_sit)
	_build_errands()
	for pl in city.places:
		if pl[0] == "fountain":
			var a := AudioStreamPlayer3D.new()
			a.position = (pl[1] as Vector3) + Vector3(0, 1.0, 0)
			a.unit_size = 4.0
			a.max_distance = 26.0
			a.volume_db = -8.0
			a.bus = "SFX"
			add_child(a)
			_water.append(a)
	_mark_movers()


## Things that fly, ride and drift are parked in one spot until their first move. The pass that
## clears flicker (PerfPass.unfight) must leave them alone: it is told which ones they are.
func _mark_movers() -> void:
	var movers: Array = []
	for f in _flocks:
		for b in f["birds"]:
			movers.append(b["n"])
	for list: Array in [_gulls, _flutter]:
		for e in list:
			movers.append(e["n"])
	for list: Array in [_clouds, _bobs, _drones, _ring_runners, _bots]:
		for e in list:
			movers.append(e[0])
	movers.append_array(_waves)
	movers.append_array(_lanterns)
	for m in movers:
		if m is Node and is_instance_valid(m):
			(m as Node).set_meta("moves", true)


# ------------------------------------------------------------------ small builders

func _m(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	return city.mat(c, rough, metal)


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(rt: float, rb: float, h: float, pos: Vector3, m: Material, parent: Node3D = null, segs := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = segs
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _ball(r: float, pos: Vector3, m: Material, parent: Node3D = null, squash := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = squash
	(parent if parent else self).add_child(mi)
	return mi


func _solid(r: float, h: float, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	body.add_child(cs)
	body.position = pos + Vector3(0, h / 2.0, 0)
	body.collision_layer = 2
	add_child(body)


func bin(p: Vector3) -> void:
	_cyl(0.26, 0.22, 0.8, p + Vector3(0, 0.4, 0), _m(Color(0.16, 0.34, 0.26), 0.6, 0.3))
	_cyl(0.28, 0.28, 0.06, p + Vector3(0, 0.83, 0), _m(Color(0.1, 0.2, 0.16), 0.5, 0.4))
	_solid(0.26, 0.9, p)


func planter(p: Vector3, long := 1.6, rot := 0.0, flowers := true) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	# (Round corners, a lip round the top and a foot: a cast stone trough, not a block.)
	var stone := _m(Color(0.62, 0.6, 0.56), 0.9)
	city.round_box(Vector3(long, 0.42, 0.6), Vector3(0, 0.25, 0), stone, 0.14, n)
	city.round_box(Vector3(long + 0.08, 0.09, 0.68), Vector3(0, 0.47, 0), _m(Color(0.7, 0.68, 0.64), 0.9), 0.17, n)
	city.round_box(Vector3(long - 0.14, 0.05, 0.46), Vector3(0, 0.03, 0), _m(Color(0.5, 0.48, 0.45), 0.9), 0.1, n)
	city.round_box(Vector3(long - 0.1, 0.06, 0.5), Vector3(0, 0.5, 0), _m(Color(0.24, 0.16, 0.1), 1.0), 0.12, n)
	var leaf := _m(Color(0.22, 0.5, 0.26), 0.9)
	var cols := [Color("ff6b8a"), Color("ffd166"), Color("ffffff"), Color("c78bff"), Color("ff9a3c")]
	var k := 0
	var x := -long / 2.0 + 0.3
	while x < long / 2.0 - 0.1:
		_ball(0.24, Vector3(x, 0.66, 0), leaf, n, Vector3(1, 0.8, 1))
		if flowers:
			for f in 3:
				_ball(0.06, Vector3(x + cos(f * 2.1 + k) * 0.14, 0.86 + 0.03 * f, sin(f * 2.1 + k) * 0.14), _m(cols[(k + f) % cols.size()], 0.7), n)
		x += 0.42
		k += 1
	_solid(0.34, 0.6, p)


func hydrant(p: Vector3) -> void:
	var red := _m(Color(0.82, 0.14, 0.12), 0.5, 0.2)
	_cyl(0.11, 0.13, 0.55, p + Vector3(0, 0.28, 0), red)
	_ball(0.12, p + Vector3(0, 0.56, 0), red)
	_cyl(0.05, 0.05, 0.34, p + Vector3(0, 0.4, 0), red).rotation.z = PI / 2
	_solid(0.14, 0.7, p)


func cone(p: Vector3) -> void:
	_cyl(0.03, 0.16, 0.45, p + Vector3(0, 0.24, 0), _m(Color(1.0, 0.45, 0.1), 0.6))
	_cyl(0.085, 0.105, 0.08, p + Vector3(0, 0.26, 0), _m(Color.WHITE, 0.6))
	_box(Vector3(0.36, 0.03, 0.36), p + Vector3(0, 0.02, 0), _m(Color(1.0, 0.45, 0.1), 0.6))


func mailbox(p: Vector3, rot := 0.0) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	city.round_box(Vector3(0.5, 0.75, 0.45), Vector3(0, 0.85, 0), _m(Color(0.85, 0.16, 0.14), 0.45, 0.2), 0.07, n)
	_cyl(0.225, 0.225, 0.5, Vector3(0, 1.22, 0), _m(Color(0.85, 0.16, 0.14), 0.45, 0.2), n).rotation.z = PI / 2
	_box(Vector3(0.3, 0.04, 0.02), Vector3(0, 1.0, 0.23), _m(Color(0.1, 0.1, 0.1)), n)
	_cyl(0.05, 0.05, 0.5, Vector3(0, 0.25, 0), _m(Color(0.2, 0.2, 0.22), 0.4, 0.6), n)
	_solid(0.28, 1.4, p)


func a_sign(p: Vector3, rot: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	for s: float in [-1.0, 1.0]:
		var b := _box(Vector3(0.6, 0.9, 0.04), Vector3(0, 0.45, s * 0.14), _m(Color(0.12, 0.12, 0.14), 0.7), n)
		b.rotation.x = -s * 0.28
		var f := _box(Vector3(0.5, 0.5, 0.02), Vector3(0, 0.55, s * 0.175), city.glow_mat(col, 0.5), n)
		f.rotation.x = -s * 0.28


func crate_stack(p: Vector3, n := 3) -> void:
	var wood := _m(Color(0.56, 0.4, 0.24), 0.9)
	for i in n:
		var cp := p + Vector3((i % 2) * 0.72, 0.3 + (i / 2) * 0.6, 0)
		var b := city.round_box(Vector3(0.7, 0.6, 0.7), cp, wood, 0.03, self)
		b.rotation.y = i * 0.2
		# Slats and corner battens, so it is a crate and not a cube.
		var slat := _m(Color(0.44, 0.31, 0.18), 0.9)
		for sy: float in [-0.2, 0.0, 0.2]:
			var band := city.round_box(Vector3(0.73, 0.035, 0.73), cp + Vector3(0, sy, 0), slat, 0.04, self)
			band.rotation.y = i * 0.2
	_solid(0.6, 1.0, p + Vector3(0.36, 0, 0))


func cafe_table(p: Vector3, col: Color) -> void:
	var metal := _m(Color(0.85, 0.86, 0.88), 0.3, 0.7)
	_cyl(0.5, 0.5, 0.04, p + Vector3(0, 0.74, 0), _m(Color(0.95, 0.95, 0.93), 0.4))
	_cyl(0.04, 0.04, 0.74, p + Vector3(0, 0.37, 0), metal)
	_cyl(0.26, 0.26, 0.03, p + Vector3(0, 0.02, 0), metal)
	_cyl(0.03, 0.03, 2.3, p + Vector3(0, 1.15, 0), metal)
	_cyl(0.04, 1.25, 0.42, p + Vector3(0, 2.36, 0), _m(col, 0.8), null, 8)
	for a in 3:
		var cp := p + Vector3(cos(a * 2.1 + 0.4) * 0.85, 0, sin(a * 2.1 + 0.4) * 0.85)
		_cyl(0.2, 0.2, 0.04, cp + Vector3(0, 0.46, 0), _m(col.darkened(0.2), 0.7))
		_cyl(0.025, 0.14, 0.46, cp + Vector3(0, 0.23, 0), metal)
	_cyl(0.05, 0.04, 0.1, p + Vector3(0.15, 0.81, 0.1), _m(Color.WHITE, 0.4))
	_solid(0.5, 0.9, p)


func bunting(a: Vector3, b: Vector3, n := 12) -> void:
	var cols := [Color("ff5a5a"), Color("ffd166"), Color("5ac8ff"), Color("7dffb0"), Color("c78bff")]
	var line := _box(Vector3(0.02, 0.02, a.distance_to(b)), (a + b) / 2.0, _m(Color(0.1, 0.1, 0.1)))
	line.look_at_from_position((a + b) / 2.0, b)
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.5 + 0.2, 0)
		var f := _box(Vector3(0.34, 0.4, 0.01), p, _m(cols[i % cols.size()], 0.8))
		f.look_at_from_position(p, p + (b - a).cross(Vector3.UP))
		f.set_meta("sway", i * 0.7)
		_waves.append(f)


func puddle(p: Vector3, r: float) -> void:
	var m := _m(Color(0.16, 0.19, 0.24, 0.55), 0.25, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var d := _cyl(r, r, 0.004, p + Vector3(0, 0.014, 0), m, null, 18)
	d.scale = Vector3(1.0, 1.0, 0.62)
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func manhole(p: Vector3) -> void:
	_cyl(0.42, 0.42, 0.006, p + Vector3(0, 0.013, 0), _m(Color(0.2, 0.2, 0.22), 0.5, 0.7), null, 18).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func bike(p: Vector3, rot: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	n.rotation.z = 0.12
	add_child(n)
	var tire := _m(Color(0.08, 0.08, 0.09), 0.7)
	for s: float in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.27
		tm.outer_radius = 0.33
		w.mesh = tm
		w.material_override = tire
		w.rotation.x = PI / 2
		w.position = Vector3(s * 0.5, 0.33, 0)
		n.add_child(w)
	var fr := _m(col, 0.4, 0.5)
	_box(Vector3(0.9, 0.04, 0.04), Vector3(0, 0.62, 0), fr, n)
	_box(Vector3(0.04, 0.5, 0.04), Vector3(-0.2, 0.62, 0), fr, n)
	_box(Vector3(0.04, 0.6, 0.04), Vector3(0.45, 0.66, 0), fr, n).rotation.z = 0.25
	_box(Vector3(0.24, 0.05, 0.12), Vector3(-0.2, 0.9, 0), tire, n)
	_box(Vector3(0.04, 0.04, 0.5), Vector3(0.52, 0.98, 0), tire, n)


func signpost(p: Vector3, arrows: Array) -> void:
	_cyl(0.05, 0.06, 2.6, p + Vector3(0, 1.3, 0), _m(Color(0.36, 0.26, 0.18), 0.8))
	_solid(0.12, 2.0, p)
	for i in arrows.size():
		var a: Array = arrows[i]
		var holder := Node3D.new()
		holder.position = p + Vector3(0, 2.35 - i * 0.36, 0)
		holder.rotation.y = float(a[1])
		add_child(holder)
		_box(Vector3(1.5, 0.28, 0.05), Vector3(0.7, 0, 0), _m(Color(0.93, 0.89, 0.78), 0.8), holder)
		for face: float in [1.0, -1.0]:
			var l := Label3D.new()
			l.text = Loc.t(str(a[0])) + ("  ▸" if face > 0 else "")
			if face < 0:
				l.text = "◂  " + Loc.t(str(a[0]))
			l.font = UITheme.semi_font()
			l.font_size = 40
			l.pixel_size = 0.0042
			l.modulate = Color(0.2, 0.14, 0.1)
			l.outline_size = 0
			l.double_sided = false
			l.position = Vector3(0.7, 0, 0.03 * face)
			l.rotation.y = 0.0 if face > 0 else PI
			holder.add_child(l)


func cat(p: Vector3, rot: float, fur_col: Color, name := "cat") -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	var fur := _m(fur_col, 0.95)
	_ball(0.17, Vector3(0, 0.17, 0), fur, n, Vector3(1.0, 1.0, 1.5))
	_ball(0.11, Vector3(0, 0.3, 0.2), fur, n)
	for e: float in [-1.0, 1.0]:
		_cyl(0.0, 0.035, 0.08, Vector3(e * 0.06, 0.41, 0.2), fur, n, 4)
		_ball(0.014, Vector3(e * 0.04, 0.32, 0.3), city.glow_mat(Color("b8ff7a"), 0.6), n)
	var tail := _cyl(0.02, 0.028, 0.34, Vector3(0.1, 0.12, -0.26), fur, n)
	tail.rotation = Vector3(PI / 2, 0, 0.7)
	tail.set_meta("tail", true)
	_waves.append(tail)
	var who := name
	scene._spots.append({"pos": p, "range": 1.5, "label": "Pet the cat", "action": func(): _pet(n, who)})


func _pet(n: Node3D, who: String) -> void:
	Sfx.play("meow", -6.0, randf_range(0.9, 1.2))
	Sfx.play("purr", -6.0)
	scene._figure.gesture("listen", 0.2)
	scene._figure._hold = 1.6
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(1.08, 0.9, 1.08), 0.15)
	tw.tween_property(n, "scale", Vector3.ONE, 0.25)
	var flag := "cat_%s_%s" % [who, scene._today()]
	Collection.daily_bump("cat")
	if not scene._shop_flag(flag):
		scene._shop_set(flag, true)
		Collection.dp += 5
		Collection.save()
		Router.toast(Loc.t("The cat purrs.  +5 Duel Points"))
	else:
		Collection.save()
		Router.toast(Loc.t(["The cat purrs.", "The cat rolls over.", "The cat blinks slowly at you."][randi() % 3]))


# ------------------------------------------------------------------ sky and light

func _build_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	set_meta("cloud_mat", m)
	for i in 14:
		var c := Node3D.new()
		c.position = Vector3(rng.randf_range(-260, 260), rng.randf_range(70, 110), rng.randf_range(-260, 260))
		add_child(c)
		for k in rng.randi_range(4, 7):
			var puff := _ball(rng.randf_range(9, 16), Vector3(rng.randf_range(-22, 22), rng.randf_range(-2, 3), rng.randf_range(-9, 9)), m, c, Vector3(1.6, 0.45, 1.0))
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clouds.append([c, rng.randf_range(1.2, 2.6)])


func _build_halos() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	grad.colors = PackedColorArray([Color(1, 0.92, 0.75, 0.9), Color(1, 0.85, 0.6, 0.28), Color(1, 0.8, 0.5, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	for l in city._lamp_lights:
		if not is_instance_valid(l):
			continue
		var s := Sprite3D.new()
		s.texture = gt
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.022
		s.shaded = false
		s.transparent = true
		s.no_depth_test = false
		s.modulate = Color(1, 0.9, 0.7, 0.8)
		s.position = (l as Node3D).global_position
		add_child(s)
		_halos.append([s, l])


# ------------------------------------------------------------------ animals

func flock(home: Vector3, n := 7, col := Color(0.55, 0.56, 0.62)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(home.x * 13 + home.z * 7)
	var birds: Array = []
	var body := _m(col, 0.9)
	for i in n:
		var b := Node3D.new()
		var off := Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
		b.position = home + off
		b.rotation.y = rng.randf() * TAU
		add_child(b)
		_ball(0.09, Vector3(0, 0.1, 0), body, b, Vector3(1, 1, 1.5))
		_ball(0.055, Vector3(0, 0.19, 0.11), body, b)
		_cyl(0.0, 0.02, 0.05, Vector3(0, 0.18, 0.18), _m(Color(0.9, 0.6, 0.2)), b, 4).rotation.x = PI / 2
		var wings: Array = []
		for s: float in [-1.0, 1.0]:
			var w := _box(Vector3(0.22, 0.015, 0.13), Vector3(s * 0.12, 0.13, 0), body, b)
			w.visible = false
			wings.append(w)
		birds.append({"n": b, "home": home + off, "wings": wings, "dir": Vector3(off.x, 0, off.z).normalized() if off.length() > 0.1 else Vector3(1, 0, 0), "ph": rng.randf() * 6.0})
	_flocks.append({"birds": birds, "home": home, "state": 0, "t": 0.0})


func gulls(center: Vector3, n := 5) -> void:
	var white := _m(Color(0.96, 0.96, 0.96), 0.9)
	for i in n:
		var b := Node3D.new()
		add_child(b)
		_ball(0.14, Vector3.ZERO, white, b, Vector3(1, 0.8, 2.0))
		var wings: Array = []
		for s: float in [-1.0, 1.0]:
			wings.append(_box(Vector3(0.7, 0.02, 0.2), Vector3(s * 0.4, 0, 0), white, b))
		_gulls.append({"n": b, "c": center + Vector3(i * 9.0 - 18.0, i * 2.0, (i % 2) * 14.0), "r": 14.0 + i * 5.0, "sp": 0.25 + i * 0.04, "ph": i * 1.3, "wings": wings})


func butterflies(center: Vector3, n := 5) -> void:
	var cols := [Color("ffd166"), Color("ff8ad4"), Color("7dd3ff"), Color("ffffff"), Color("ff9a3c")]
	for i in n:
		var b := Node3D.new()
		add_child(b)
		var m := city.glow_mat(cols[i % cols.size()], 0.4)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var wings: Array = []
		for s: float in [-1.0, 1.0]:
			wings.append(_box(Vector3(0.09, 0.004, 0.11), Vector3(s * 0.05, 0, 0), m, b))
		_flutter.append({"n": b, "c": center, "ph": i * 2.3, "wings": wings})


# ------------------------------------------------------------------ people who are just there

func _person(model: String, pos: Vector3, rot: float, stance := "stand", dorm := "") -> RoamFigure:
	var f := RoamFigure.new()
	add_child(f)
	f.position = city.call("clear_spot", pos) if city.has_method("clear_spot") else pos
	f.rotation.y = rot
	f.setup(model if Avatars.has_avatar(model) else "student_boy", Color.GRAY, "", false)
	f.stance = stance
	f.greets = false
	f.watch = scene._player
	if dorm != "":
		f.wear_uniform(Avatars.DORM_COLORS[dorm])
	if pos.length() < 200.0:
		_day_people.append(f)      # outdoors (rooms sit far out past 400)
	return f


## Two people talking: they take turns, one moves their hands while the other listens.
## "People in the world" in the graphics settings: how many of the people who are only there
## for atmosphere actually turn up. Anyone you can talk to or duel is always there.
var _crowd_n := 0


func _crowd_ok() -> bool:
	_crowd_n += 1
	var level := int(Settings.gfx.get("people", 1))
	if level >= 2:
		return true
	if level == 1:
		return _crowd_n % 4 != 0
	if level < 0:
		return _crowd_n % 5 == 1      # (0.97.0: Very Low on a phone or tablet: one in five)
	return _crowd_n % 3 == 1


func chat_pair(at: Vector3, yaw: float, a: String, b: String, dorm_a := "", dorm_b := "") -> void:
	if not _crowd_ok():
		return
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var fa := _person(a, at - dir * 0.55, yaw, "stand", dorm_a)
	var fb := _person(b, at + dir * 0.55, yaw + PI, "stand", dorm_b)
	fa.lively = false
	fb.lively = false
	fa.watch = null
	fb.watch = null
	_pairs.append([fa, fb, randf_range(0.5, 3.0), 0])
	_solid(0.75, 1.7, at)


## The harbor market: four stalls under striped canopies with lanterns strung between them.
## Each one does something: rare singles, hot food, a fortune, and a duel puzzle board.
func _market() -> void:
	var stalls := [
		{"x": 10.0, "name": "RARE SINGLES", "col": Color("d9342b"), "who": "shopkeeper", "label": "Buy a mystery rare  ·  250 DP", "do": "single"},
		{"x": 14.6, "name": "TAKOYAKI", "col": Color("f0a030"), "who": "office_worker", "label": "Buy takoyaki  ·  20 DP", "do": "food"},
		{"x": 19.2, "name": "FORTUNES", "col": Color("8a4fd9"), "who": "stylish_woman", "label": "Have your fortune read", "do": "fortune"},
		{"x": 23.8, "name": "DUEL PUZZLES", "col": Color("2a8cff"), "who": "student_boy", "label": "Try the puzzle board", "do": "quiz"},
	]
	var z := 54.6
	var wood := _m(Color(0.42, 0.28, 0.16), 0.8)
	for st in stalls:
		var c := Vector3(float(st["x"]), 0.2, z)
		var col: Color = st["col"]
		_box(Vector3(3.2, 0.9, 1.0), c + Vector3(0, 0.45, 0), wood)
		_box(Vector3(3.4, 0.06, 1.2), c + Vector3(0, 0.93, 0), _m(Color(0.86, 0.8, 0.68), 0.7))
		_solid(1.5, 1.2, c + Vector3(0, 0.6, 0))
		for px: float in [-1.6, 1.6]:
			for pz: float in [-0.55, 0.9]:
				_cyl(0.05, 0.05, 2.7, c + Vector3(px, 1.35, pz), wood, null, 6)
		# Striped canopy, sloping down toward the customers.
		for k in 8:
			var strip := _box(Vector3(0.44, 0.05, 2.0), c + Vector3(-1.54 + k * 0.44, 2.72, 0.15), _m(col if k % 2 == 0 else Color(0.95, 0.94, 0.9), 0.8))
			strip.rotation.x = 0.22
		var sign := Label3D.new()
		sign.text = str(st["name"])
		sign.font = UITheme.title_font()
		sign.font_size = 56
		sign.pixel_size = 0.006
		sign.outline_size = 10
		sign.modulate = col.lightened(0.55)
		sign.position = c + Vector3(0, 2.25, -0.86)
		sign.rotation.y = PI
		add_child(sign)
		# Goods on the counter.
		for k in 6:
			_box(Vector3(0.3, 0.14 + (k % 3) * 0.06, 0.3), c + Vector3(-1.25 + k * 0.5, 1.03 + (k % 3) * 0.03, -0.1), _m([col, col.lightened(0.4), Color(0.95, 0.9, 0.7)][k % 3], 0.6))
		# A paper lantern on each corner, lit after dark.
		for px: float in [-1.6, 1.6]:
			var lan := _ball(0.2, c + Vector3(px, 2.35, -0.6), city.glow_mat(Color(1.0, 0.72, 0.36), 1.6), null, Vector3(1, 1.25, 1))
			_lanterns.append(lan)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.76, 0.46)
		glow.light_energy = 0.0
		glow.omni_range = 6.0
		glow.position = c + Vector3(0, 2.2, -0.8)
		add_child(glow)
		_lanterns.append(glow)
		var keeper := _person(str(st["who"]), c + Vector3(0, 0, 0.95), PI, "stand")
		keeper.watch = scene._player
		_day_people.erase(keeper)
		var what := str(st["do"])
		scene._spots.append({"pos": Vector3(c.x, 0, z - 1.6), "range": 1.5, "label": str(st["label"]), "action": func(): _stall(what)})
	bunting(Vector3(8.2, 3.3, z - 0.6), Vector3(25.6, 3.3, z - 0.6), 18)
	city.neon_sign("HARBOR MARKET", Vector3(17.0, 4.3, z - 0.6), Color("ffd166"), 70, PI, false)
	crate_stack(Vector3(26.4, 0.2, z + 0.4), 3)
	crate_stack(Vector3(7.6, 0.2, z + 0.5), 2)


## Rivals with names, one per dorm, who remember whether you beat them; a ghost who only duels
## after dark at the old dorm; and a livelier island: hills, a lantern path, a busy beach.
const RIVALS := [
	{"id": "rival_red", "char": "", "model": "street_duelist", "name": "Rin Akagi", "color": Color("ff6b6b"), "dorm": "red", "pos": Vector3(-20.0, 0.1, 9.5), "face": 2.2,
		"lines": ["Rin Akagi, Red dorm. Everybody says Red is the bottom. I say the bottom is where you push off from.", "You look like you can take a hit. Let's find out."],
		"after": [["You beat me. Fair and square. I went back to the dorm and rebuilt my whole deck that night.", "Nobody ever bothered to beat me properly before. They just looked down. Rematch?"],
			["My little brother thinks you're a legend now. Thanks for that. I have to hear about it at dinner.", "One more. I've got a new trick."],
			["When you move up a dorm, don't forget where the floor is. Some of us like it down here.", "Duel me any time, {player}."]],
		"duel": {"deck": "jaden", "difficulty": 2, "intro": "No holding back!"}},
	{"id": "rival_yellow", "char": "", "model": "duelist_m5", "name": "Dax Morrow", "color": Color("ffd166"), "dorm": "yellow", "pos": Vector3(26.0, 0.1, -1.0), "face": -1.9,
		"lines": ["Dax Morrow. I keep a notebook on every duelist in this school. Your page is still blank.", "Give me something to write down."],
		"after": [["Page one: 'Does not play the obvious card.' Page two is blank again. I don't like blank pages.", "Again. For the notebook."],
			["I showed my notes on you to the professor. He asked if he could keep them. I said no.", "I have a theory about your opening hands. Test it with me."],
			["Last page: 'Beat me three ways. Never the same way twice.' I'm starting a second notebook.", "Whenever you're ready."]],
		"duel": {"deck": "syrus", "difficulty": 2, "intro": "Page one. Begin."}},
	{"id": "rival_blue", "char": "", "model": "duelist_f1", "name": "Celeste Vane", "color": Color("7cc4ff"), "dorm": "blue", "pos": Vector3(-26.4, 0.1, -9.0), "face": 0.9,
		"lines": ["Celeste Vane. Top of my year in Blue, three terms running. People stop talking when I walk in. You didn't.", "Interesting. Show me why."],
		"after": [["...I lost. I have not said those words out loud since first year. They taste terrible.", "Again. Now."],
			["I told the Blue dorm it was a fluke. Nobody believed me. I'm not sure I did either.", "Humor me."],
			["You know what the worst part is? It's more fun now. Don't tell anyone I said that.", "Shall we?"]],
		"duel": {"deck": "alexis", "difficulty": 3, "intro": "Do try to keep up."}},
]
var _ghost: Node3D


## Two students in the middle of a duel on the lawn, a painted mat between them, their monsters
## standing over it as holograms, and a ring of others watching. Something to walk up to.
func lawn_duel(at: Vector3, yaw: float, dorm_a: String, dorm_b: String) -> void:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(dir.z, 0, -dir.x)
	var mat_m := _m(Color(0.16, 0.2, 0.3), 0.7)
	var pad := _box(Vector3(2.6, 0.03, 4.4), at + Vector3(0, 0.04, 0), mat_m)
	pad.rotation.y = yaw
	city.clear_detail(at, Vector2(2.6, 4.4), yaw)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line := StandardMaterial3D.new()
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line.albedo_color = Color(0.6, 0.9, 1.0)
	for k in [-1.0, 0.0, 1.0]:
		var ln := _box(Vector3(2.4, 0.034, 0.04), at + dir * (k * 1.9) + Vector3(0, 0.045, 0), line)
		ln.rotation.y = yaw
	# Monsters as holograms: real cards from the game standing over each half of the mat.
	var picks: Array = []
	for id in Collection.all_cards():
		var d := CardData.get_card(id)
		if d.get("kind", "") == "monster" and int(d.get("level", 4)) <= 4:
			picks.append(id)
	picks.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 13.0 + at.z * 7.0)
	for k in [-1.0, 1.0]:
		if picks.is_empty():
			break
		var got := Cards.cover_art(picks[rng.randi() % picks.size()])
		var tex: Texture2D = got[0]
		if tex == null:
			continue
		var region: Rect2 = got[1]
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.albedo_color = Color(0.85, 0.95, 1.0, 0.82)
		hm.albedo_texture = tex
		hm.uv1_scale = Vector3(region.size.x / tex.get_size().x, region.size.y / tex.get_size().y, 1.0)
		hm.uv1_offset = Vector3(region.position.x / tex.get_size().x, region.position.y / tex.get_size().y, 0.0)
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		hm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.25, 1.25)
		q.mesh = qm
		q.material_override = hm
		q.position = at + dir * (k * 0.95) + Vector3(0, 1.15, 0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_bobs.append([q, 1.15, rng.randf() * 3.0])
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.6, 0.85, 1.0)
		glow.light_energy = 0.9
		glow.omni_range = 3.0
		glow.position = at + dir * (k * 0.95) + Vector3(0, 0.6, 0)
		add_child(glow)
	var fa := _person("student_boy", at - dir * 2.9, yaw, "stand", dorm_a)
	var fb := _person("student_girl", at + dir * 2.9, yaw + PI, "stand", dorm_b)
	fa.watch = null
	fb.watch = null
	_pairs.append([fa, fb, randf_range(0.5, 2.0), 0])
	var models := ["student_girl", "student_boy", "street_duelist", "stylish_woman", "student_boy"]
	var dorms := ["red", "yellow", "blue"]
	for i in 5:
		if not _crowd_ok():
			continue
		var along := -2.4 + i * 1.2
		var sp := at + dir * along + side * (2.6 if i % 2 == 0 else -2.7)
		var w := _person(models[i % models.size()], sp, atan2(at.x - sp.x, at.z - sp.z), "stand", dorms[i % 3])
		w.watch = null
	_solid(1.6, 1.7, at)


var _bobs: Array = []

const GHOST := {"id": "old_dorm_ghost", "char": "", "model": "duelist_m9", "name": "The One Who Stayed", "color": Color("9fe8ff"), "pos": Vector3(-49.0, 0.3, 42.6), "face": 1.9,
	"aloof": true, "lines": ["...you can see me. Nobody has stayed past dark in years.", "One duel. That is all I ever wanted from this place."],
	"duel": {"deck": "bakura", "difficulty": 3, "intro": "...draw."}}


func _island_extras() -> void:
	lawn_duel(Vector3(-10.5, 0.1, 10.5), 0.5, "red", "blue")
	lawn_duel(Vector3(26.0, 0.1, 9.5), 2.1, "yellow", "red")
	if str(Router.roam.get("story", "")) == "":
		for r in RIVALS:
			scene._add_npc(r, Vector3.ZERO)
		# The ghost of the old dorm: there only at night.
		scene._add_npc(GHOST, Vector3.ZERO)
		_ghost = (scene._npcs.back() as Array)[1]
		# Washed in pale blue light with a cold glow at the feet: not quite solid.
		var veil := StandardMaterial3D.new()
		veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		veil.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		veil.albedo_color = Color(0.45, 0.75, 1.0, 0.5)
		veil.rim_enabled = true
		for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = veil
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var gl2 := OmniLight3D.new()
		gl2.light_color = Color("8fd8ff")
		gl2.light_energy = 1.8
		gl2.omni_range = 4.0
		gl2.position.y = 1.0
		_ghost.add_child(gl2)
	# Rolling hills behind the dorms and along the north shore (scenery: nobody walks there).
	var hill := city.grass_material(1.3)
	for h in [[Vector3(-52, 0, -30), 13.0, 6.0], [Vector3(-38, 0, -44), 10.0, 4.5], [Vector3(60, 0, -34), 7.0, 3.6], [Vector3(56, 0, -22), 9.0, 4.0], [Vector3(58, 0, 14), 8.0, 3.0], [Vector3(-58, 0, 6), 9.0, 3.6]]:
		var c: Vector3 = h[0]
		if Vector2(c.x, c.z).length() > 66.0:
			c = c.normalized() * 66.0
		_ball(float(h[1]), c + Vector3(0, -0.3, 0), hill, null, Vector3(1.0, float(h[2]) / float(h[1]), 1.0))
		_solid(float(h[1]) * 0.8, float(h[2]), c + Vector3(0, float(h[2]) * 0.5, 0))
		for k in 3:
			city.tree(c + Vector3(cos(k * 2.1) * float(h[1]) * 0.75, 0, sin(k * 2.1) * float(h[1]) * 0.75), 1.1 + k * 0.15)
	# A lantern path into the old woods.
	for k in 7:
		var lp := Vector3(-30.0 - k * 2.4, 0.1, 36.0 + k * 0.9)
		_box(Vector3(1.6, 0.05, 1.0), lp + Vector3(0, 0.02, 0), _m(Color(0.6, 0.56, 0.48), 0.95))
		if k % 2 == 0:
			_cyl(0.05, 0.07, 1.3, lp + Vector3(0.9, 0.65, 0.7), _m(Color(0.2, 0.16, 0.12), 0.8), null, 6)
			var lan := _box(Vector3(0.26, 0.32, 0.26), lp + Vector3(0.9, 1.45, 0.7), city.glow_mat(Color(1.0, 0.74, 0.4), 1.0))
			_lanterns.append(lan)
			var gl := OmniLight3D.new()
			gl.light_color = Color(1.0, 0.76, 0.46)
			gl.omni_range = 5.0
			gl.light_energy = 0.0
			gl.position = lp + Vector3(0.9, 1.5, 0.7)
			add_child(gl)
			_lanterns.append(gl)
	# The beach: a volleyball net, a ball, a sandcastle, a drinks hut and people.
	var bc := Vector3(48.0, 0.12, 52.0)
	for px: float in [-3.0, 3.0]:
		_cyl(0.06, 0.06, 2.4, bc + Vector3(px, 1.2, 6.0), _m(Color(0.9, 0.9, 0.9), 0.5), null, 6)
	_box(Vector3(6.0, 0.9, 0.03), bc + Vector3(0, 1.85, 6.0), _mesh_net())
	_ball(0.22, bc + Vector3(1.2, 0.3, 4.8), _m(Color(0.98, 0.96, 0.9), 0.6))
	for k in 4:
		_cyl(0.3 - k * 0.05, 0.36 - k * 0.05, 0.3, bc + Vector3(-5.0, 0.15 + k * 0.3, 2.0), _m(Color(0.86, 0.76, 0.52), 0.95), null, 10)
	_box(Vector3(2.6, 2.2, 1.6), bc + Vector3(-7.0, 1.1, -5.0), _m(Color(0.5, 0.34, 0.2), 0.8))
	_box(Vector3(3.2, 0.12, 2.2), bc + Vector3(-7.0, 2.3, -5.0), _m(Color(0.86, 0.3, 0.26), 0.8))
	_box(Vector3(2.8, 0.08, 0.5), bc + Vector3(-7.0, 1.0, -3.95), _m(Color(0.86, 0.8, 0.66), 0.7))
	_solid(1.6, 2.0, bc + Vector3(-7.0, 1.0, -5.0))
	scene._spots.append({"pos": Vector3(bc.x - 7.0, 0, bc.z - 3.0), "range": 1.5, "label": "Buy a drink  ·  10 DP", "action": _drink})
	if str(Router.roam.get("story", "")) == "":
		chat_pair(bc + Vector3(2.0, 0, 3.0), 0.4, "student_girl", "student_boy", "yellow", "red")
		var w1 := _person("student_boy", bc + Vector3(-1.6, 0, 7.2), PI, "stand", "blue")
		w1.watch = null
		var w2 := _person("student_girl", bc + Vector3(1.4, 0, 4.6), 0.0, "stand", "red")
		w2.watch = null
		_pairs_cheer.append(w1)
		_pairs_cheer.append(w2)


var _pairs_cheer: Array = []


func _mesh_net() -> StandardMaterial3D:
	var m := _m(Color(1, 1, 1, 0.35), 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


var _lanterns: Array = []
const FORTUNES := ["Your next pack hides something shiny. Probably.", "Beware a face-down card on the right.", "Today favors the bold: attack first.",
	"A rival is thinking about you. Duel them.", "Patience. The card you need is three draws away.", "Luck is with LIGHT monsters today."]


func _stall(what: String) -> void:
	match what:
		"single":
			if Collection.dp < 250:
				Router.toast("Not enough Duel Points")
				Sfx.play("error", -6.0)
				return
			var pools: Array = []
			for era in ["Duel Monsters", "GX", "5D's", "ZEXAL"]:
				pools.append_array(Collection.pool(era))
			var rare: Array = pools.filter(func(id): return CardData.rarity(int(id)) >= 2)
			if rare.is_empty():
				rare = pools
			if rare.is_empty():
				return
			Collection.dp -= 250
			var id: int = rare[randi() % rare.size()]
			Collection.owned[id] = mini(3, int(Collection.owned.get(id, 0)) + 1)
			Collection.save()
			Sfx.play("rare", -4.0)
			Router.toast(Loc.t("The seller slides a sleeve across: %s. It is in your collection.") % str(CardData.get_card(id).get("name", "?")))
		"food":
			if Collection.dp < 20:
				Router.toast("Not enough Duel Points")
				return
			Collection.dp -= 20
			Collection.save()
			Sfx.play("fizz", -8.0)
			Router.toast(Loc.t("Six takoyaki, too hot to eat. You eat them anyway."))
		"fortune":
			Sfx.play("sparkle", -6.0)
			Router.toast("\"" + Loc.t(FORTUNES[absi(hash(Time.get_date_string_from_system())) % FORTUNES.size()]) + "\"")
		"quiz":
			MoreRooms._quiz(scene)


var _shift := ""
var _day_people: Array = []      # go home when it gets dark


## The crowd changes with the hour: half of the bystanders go home at night.
func _night_shift() -> void:
	if _shift == city.tod:
		return
	_shift = city.tod
	var night := city.tod == "night"
	if _ghost and is_instance_valid(_ghost):
		# By day the ghost is simply not there (parked out of reach under the island).
		_ghost.position.y = 0.3 if night else -40.0
	for l in _lanterns:
		if l is OmniLight3D:
			(l as OmniLight3D).light_energy = 1.6 if city.tod != "day" else 0.0
		elif l is MeshInstance3D:
			((l as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 3.2 if city.tod != "day" else 0.6
	for i in _day_people.size():
		var f: Node3D = _day_people[i]
		if is_instance_valid(f):
			f.visible = not night or i % 2 == 0
	for r in _routines:
		(r["fig"] as Node3D).visible = not night or _routines.find(r) % 2 == 0


## People with somewhere to be: each walks a loop of stops and does something at every one
## (looks over a shop window, checks a phone, watches the fountain), then moves on.
const ROUTINES := {
	"newdomino": [
		["office_worker", "", [[Vector3(-8.6, 0.06, 36.0), 0.6, "stand", 5.0, "phone"], [Vector3(-9.2, 0.06, 13.0), 1.4, "stand", 6.0, "checkout"], [Vector3(-9.0, 0.06, -18.0), 0.9, "stand", 7.0, "listen"]]],
		["stylish_woman", "", [[Vector3(26.5, 0.06, 23.6), 0.0, "browse", 6.0, ""], [Vector3(9.0, 0.06, 24.0), -1.2, "stand", 5.0, "phone"], [Vector3(14.0, 0.06, 38.4), 0.0, "browse", 7.0, ""]]],
		["student_girl", "", [[Vector3(9.0, 0.06, -6.0), -1.0, "stand", 6.0, "cheer"], [Vector3(9.2, 0.06, -24.0), -0.6, "stand", 8.0, "checkout"], [Vector3(18.6, 0.06, -6.4), 1.0, "stand", 5.0, "listen"]]],
		["duelist_m9", "", [[Vector3(-20.0, 0.06, -5.6), -0.6, "stand", 7.0, "checkout"], [Vector3(-27.0, 0.06, 12.4), 1.2, "stand", 5.0, "phone"], [Vector3(-10.0, 0.06, 22.6), 2.0, "stand", 6.0, "scratch"]]],
	],
	"satellite": [
		["street_duelist", "", [[Vector3(-14.0, 0.02, 24.0), 1.2, "stand", 6.0, "scratch"], [Vector3(14.0, 0.02, 24.0), -1.2, "stand", 6.0, "checkout"], [Vector3(0.0, 0.02, 14.0), 0.0, "stand", 7.0, "listen"]]],
		["duelist_m5", "", [[Vector3(24.0, 0.02, -8.0), -1.5, "stand", 6.0, "phone"], [Vector3(24.0, 0.02, 10.0), -1.5, "stand", 6.0, "checkout"]]],
	],
	"heartland": [
		["student_girl", "", [[Vector3(-14.0, 0.02, 25.0), 1.2, "stand", 6.0, "phone"], [Vector3(14.0, 0.02, 25.0), -1.2, "stand", 6.0, "cheer"], [Vector3(0.0, 0.02, 14.0), 0.0, "stand", 7.0, "listen"]]],
		["office_worker", "", [[Vector3(-23.0, 0.02, -6.0), 1.5, "stand", 6.0, "phone"], [Vector3(-23.0, 0.02, 12.0), 1.5, "stand", 6.0, "checkout"]]],
	],
	"domino": [
		["office_worker", "", [[Vector3(13.0, 0.2, 12.2), 0.8, "stand", 5.0, "scratch"], [Vector3(15.6, 0.2, 15.2), 0.75, "stand", 7.0, "listen"], [Vector3(6.6, 0.16, 7.0), 2.6, "stand", 6.0, "phone"]]],
		["student_girl", "", [[Vector3(-12.4, 0.16, -13.6), PI, "browse", 6.0, ""], [Vector3(-18.0, 0.16, -9.6), PI, "browse", 5.0, ""], [Vector3(-8.2, 0.16, -8.2), 0.8, "stand", 6.5, "phone"]]],
		["stylish_woman", "", [[Vector3(12.6, 0.2, -39.2), 0.3, "stand", 6.0, "checkout"], [Vector3(10.6, 0.2, -41.6), -0.5, "stand", 7.0, "phone"], [Vector3(16.0, 0.2, -37.2), 2.4, "stand", 5.0, "listen"]]],
		["duelist_m9", "", [[Vector3(-12.5, 0.2, 57.4), 0.0, "stand", 7.0, "listen"], [Vector3(-4.0, 0.2, 58.6), 0.0, "stand", 6.0, "phone"], [Vector3(6.0, 0.2, 57.6), 0.0, "stand", 6.0, "scratch"]]],
	],
	"academy": [
		["student_boy", "red", [[Vector3(2.4, 0.1, 2.0), -2.4, "stand", 6.0, "phone"], [Vector3(2.6, 0.1, 9.6), 0.0, "stand", 4.0, "checkout"], [Vector3(-18.4, 0.1, 26.6), -1.2, "browse", 7.0, ""]]],
		["student_girl", "blue", [[Vector3(22.5, 0.1, -17.6), PI, "stand", 9.0, "cheer"], [Vector3(14.0, 0.1, -5.6), 1.0, "stand", 5.0, "phone"], [Vector3(3.0, 0.1, -14.0), -0.8, "stand", 6.0, "listen"]]],
		["student_boy", "yellow", [[Vector3(-3.2, 0.1, 40.0), 0.6, "stand", 6.0, "checkout"], [Vector3(-2.6, 0.1, 54.0), 0.0, "stand", 8.0, "listen"], [Vector3(-2.4, 0.1, 22.0), 2.2, "stand", 5.0, "phone"]]],
	],
}
var _routines: Array = []


func _build_routines() -> void:
	if str(Router.roam.get("story", "")) != "":
		return
	for r in ROUTINES.get(key, []):
		var stops: Array = r[2]
		var f := _person(str(r[0]), stops[0][0], float(stops[0][1]), "stand", str(r[1]))
		f.watch = null
		_routines.append({"fig": f, "stops": stops, "i": 0, "wait": randf_range(1.0, 6.0), "walking": false})


func _move_routines(delta: float) -> void:
	for r in _routines:
		var f: RoamFigure = r["fig"]
		var stops: Array = r["stops"]
		if not r["walking"]:
			r["wait"] = float(r["wait"]) - delta
			if float(r["wait"]) <= 0.0:
				r["i"] = (int(r["i"]) + 1) % stops.size()
				r["walking"] = true
				f.stance = "stand"
				f._cur_clip = ""
			continue
		var stop: Array = stops[int(r["i"])]
		var to: Vector3 = stop[0]
		var d := Vector3(to.x - f.position.x, 0, to.z - f.position.z)
		if d.length() < 0.12:
			# Arrived: turn to what they came for and do their thing.
			r["walking"] = false
			r["wait"] = float(stop[3]) + randf_range(0.0, 3.0)
			f.set_speed(0.0)
			f.position.y = to.y
			f.rotation.y = float(stop[1])
			f.stance = str(stop[2])
			f._cur_clip = ""
			if str(stop[4]) != "":
				f.gesture(str(stop[4]), 0.3)
				f._hold = minf(4.0, float(stop[3]) * 0.6)
			continue
		var step_len := minf(d.length(), 1.35 * delta)
		f.position += d.normalized() * step_len
		f.position.y = lerpf(f.position.y, to.y, clampf(delta * 3.0, 0.0, 1.0))
		f.rotation.y = lerp_angle(f.rotation.y, atan2(d.x, d.z), clampf(delta * 7.0, 0.0, 1.0))
		f.set_speed(1.35)


## People who are just there: in line at the counter, on the arcade cabinets, talking in the hall.
## They have nothing to say to you, which is what makes a room feel busy.
func _room_extras() -> void:
	var rooms := Interiors.all_rooms()
	var extras := {
		"burger": [["line", Vector3(-1.2, 0, -2.2), PI, "office_worker", ""], ["line", Vector3(-1.2, 0, -1.2), PI, "student_girl", ""],
			["pair", Vector3(-0.4, 0, 0.5), 0.4, "duelist_m5", "stylish_woman"]],
		"arcade": [["line", Vector3(-1.5, 0, -3.3), PI, "student_boy", ""], ["line", Vector3(1.5, 0, -3.3), PI, "duelist_f1", ""],
			["pair", Vector3(0.0, 0, 0.0), 1.2, "student_girl", "duelist_m9"]],
		"kc_lobby": [["pair", Vector3(3.8, 0, 3.0), 0.8, "office_worker", "stylish_woman"], ["line", Vector3(-2.2, 0, -2.2), PI, "office_worker", ""]],
		"ac_hall": [["pair", Vector3(-6.0, 0, 4.5), 0.5, "student_boy", "student_girl", "red", "blue"], ["pair", Vector3(7.0, 0, 1.0), -0.9, "student_girl", "student_boy", "yellow", "red"],
			["line", Vector3(-9.5, 0, -2.0), 1.4, "student_boy", "blue"]],
		"dorm_blue": [["pair", Vector3(4.0, 0, 3.0), 0.3, "student_boy", "student_girl", "blue", "blue"]],
		"dorm_yellow": [["pair", Vector3(-3.5, 0, 2.6), -0.4, "student_girl", "student_boy", "yellow", "yellow"]],
		"mart": [["line", Vector3(4.4, 0, -0.9), PI, "student_boy", ""]],
		"ac_library": [["line", Vector3(-7.9, 0, -1.0), -PI / 2.0, "student_girl", "red"], ["line", Vector3(7.9, 0, -3.0), PI / 2.0, "student_boy", "blue"]],
	}
	for rk in extras:
		if not rooms.has(rk) or str(rooms[rk].get("district", "domino")) != key:
			continue
		var o: Vector3 = rooms[rk]["at"]
		for e in extras[rk]:
			if e[0] == "pair":
				chat_pair(o + (e[1] as Vector3), float(e[2]), str(e[3]), str(e[4]), str(e[5]) if e.size() > 5 else "", str(e[6]) if e.size() > 6 else "")
			else:
				var f := _person(str(e[3]), o + (e[1] as Vector3), float(e[2]), "browse" if rk in ["mart", "ac_library", "arcade"] else "stand", str(e[4]))
				f.watch = null


func sitter(seat_pos: Vector3, rot: float, model: String, dorm := "") -> void:
	if not _crowd_ok():
		return
	var dir := Vector3(sin(rot), 0, cos(rot))
	_person(model, seat_pos + dir * 0.02, rot, "rest", dorm)


func _build_seats() -> void:
	var i := 0
	if "--count-seats" in OS.get_cmdline_user_args():
		var n := 0
		for pl in city.places:
			if pl[0] == "bench":
				n += 1
		print("SEATS ", key, " benches=", n)
	for pl in city.places:
		var pos: Vector3 = pl[1]
		var rot: float = pl[2]
		if pl[0] == "bench":
			var front := Vector3(sin(rot), 0, cos(rot))
			# Some benches are taken; the rest are yours to sit on.
			if i % 3 == 1:
				sitter(Vector3(pos.x, 0.16 if key != "academy" else 0.1, pos.z), rot, PEOPLE[(i * 3) % PEOPLE.size()], ["red", "yellow", "blue"][i % 3] if key == "academy" else "")
			else:
				var sp := Vector3(pos.x, 0, pos.z)
				scene._spots.append({"pos": sp + front * 0.9, "range": 1.5, "label": "Sit down", "action": func(): sit(sp, rot)})
			i += 1
		elif pl[0] == "vending":
			var vfront := Vector3(sin(rot), 0, cos(rot))
			var vp := Vector3(pos.x, 0, pos.z)
			scene._spots.append({"pos": vp + vfront * 1.0, "range": 1.4, "label": "Buy a drink  ·  10 DP", "action": _drink})


## Dev: --sit puts the player on the first free bench and prints where, for a screenshot.
func debug_sit() -> void:
	for pl in city.places:
		if pl[0] == "bench":
			var pos: Vector3 = pl[1]
			sit(Vector3(pos.x, 0, pos.z), pl[2])
			print("SIT at ", pos, " rot ", pl[2])
			return


func sit(seat: Vector3, rot: float) -> void:
	if seated:
		return
	seated = true
	var front := Vector3(sin(rot), 0, cos(rot))
	_seat_out = seat + front * 1.0
	scene._player.velocity = Vector3.ZERO
	scene._player.global_position = seat + front * 0.02 + Vector3(0, scene._player.global_position.y, 0)
	scene._figure.rotation.y = rot
	scene._figure.stance = "rest"
	scene._figure._cur_clip = ""
	Sfx.play("sit", -6.0)
	Collection.daily_bump("sit")
	Collection.save()
	Router.toast(Loc.t("You take a seat. Move to stand up."))
	scene.wait_menu(true)


func stand_up() -> void:
	if not seated:
		return
	seated = false
	scene.wait_menu(false)
	scene._figure.stance = "stand"
	scene._figure._cur_clip = ""
	scene._player.global_position = Vector3(_seat_out.x, scene._player.global_position.y, _seat_out.z)


const DRINKS := ["A cold Duel Cola. Refreshing.", "Melon soda. Bright green, tastes like summer.", "Canned coffee. Still warm.",
	"Mystery flavor. You still don't know what it was.", "Peach tea. Good choice."]


func _drink() -> void:
	if Collection.dp < 10:
		Router.toast("Not enough Duel Points")
		Sfx.play("error", -6.0)
		return
	Collection.dp -= 10
	Sfx.play("can", -4.0)
	get_tree().create_timer(0.5).timeout.connect(func(): Sfx.play("fizz", -10.0))
	scene._figure.gesture("phone", 0.25)
	scene._figure._hold = 2.2
	if randi() % 8 == 0:
		Collection.dp += 60
		Router.toast(Loc.t("A winning can! The machine pays out.  +60 Duel Points"))
		Sfx.play("coin", -3.0)
	else:
		Router.toast(Loc.t(DRINKS[randi() % DRINKS.size()]))
	Collection.save()


# ------------------------------------------------------------------ favors

func _errand_for(npc_id: String) -> Dictionary:
	# Favors can run in a chain: the same person asks for the next thing once the last is done.
	var last := {}
	for e in ERRANDS.get(key, []):
		if e["giver"] == npc_id:
			last = e
			if int(errands.get(e["id"], 0)) < 3:
				return e
	return last


func _build_errands() -> void:
	for e in ERRANDS.get(key, []):
		if int(errands.get(e["id"], 0)) == 1:
			_drop_item(e)


func _drop_item(e: Dictionary) -> void:
	var n := Node3D.new()
	n.position = (e["at"] as Vector3) + Vector3(0, 0.5, 0)
	add_child(n)
	_box(Vector3(0.34, 0.24, 0.24), Vector3.ZERO, city.glow_mat(Color("7dd3ff"), 1.4), n)
	_box(Vector3(0.36, 0.05, 0.26), Vector3(0, 0.1, 0), city.glow_mat(Color("ffd166"), 1.6), n)
	var l := OmniLight3D.new()
	l.light_color = Color("9fe0ff")
	l.light_energy = 1.6
	l.omni_range = 4.0
	n.add_child(l)
	var beam := _cyl(0.05, 0.3, 5.0, Vector3(0, 2.4, 0), city.glow_mat(Color(0.6, 0.85, 1.0), 0.8), n)
	(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(beam.material_override as StandardMaterial3D).albedo_color.a = 0.25
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_items.append([n, e])


## What someone says when you talk to them, if a favor is involved. Empty when it isn't.
func errand_talk(npc: Dictionary) -> Array:
	var e := _errand_for(str(npc.get("id", "")))
	if e.is_empty():
		return []
	var st := int(errands.get(e["id"], 0))
	match st:
		0:
			errands[e["id"]] = 1
			_save()
			_drop_item(e)
			if scene.extras:
				scene.extras.set_waypoint(e["at"], Loc.t(str(e["thing"])).capitalize())
			Router.toast(Loc.t("New favor: find %s") % Loc.t(str(e["thing"])))
			Sfx.play("quest", -6.0)
			return e["ask"]
		1:
			if scene.extras and not scene.extras.has_waypoint():
				scene.extras.set_waypoint(e["at"], Loc.t(str(e["thing"])).capitalize())
			return e["wait"]
		2:
			errands[e["id"]] = 3
			_save()
			Collection.dp += int(e["reward"])
			Collection.daily_bump("errand")
			Collection.save()
			Router.toast(Loc.t("Favor done!  +%d Duel Points") % int(e["reward"]))
			Sfx.play("quest", -3.0)
			return e["done"]
	return []


func _save() -> void:
	if scene.extras:
		scene.extras._errands = errands
		scene.extras._save()


# ------------------------------------------------------------------ Domino City

func _decor_domino() -> void:
	_market()
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	# Along the kerbs: bins, planters, hydrants, bikes. Kept clear of the crossings.
	var k := 0
	for z: float in [11.0, 16.5, 21.0, 27.5, 31.0]:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var p := Vector3(sx * 6.45, 0.16, sz * z)
				var q := Vector3(sz * z, 0.16, sx * 6.45)
				match k % 5:
					0: planter(p, 1.6, PI / 2)
					1: bin(q)
					2: bike(p + Vector3(sx * 0.2, 0, 0), PI / 2 + 0.2, [Color("e0533f"), Color("3f7be0"), Color("3fbf8a")][k % 3])
					3: planter(q, 1.6, 0.0)
					4: hydrant(p)
				k += 1
	mailbox(Vector3(-6.8, 0.16, 8.6), PI / 2)
	mailbox(Vector3(8.6, 0.16, -6.8), 0.0)
	# The cafe terrace and a few boards outside the shops.
	for i in 3:
		cafe_table(Vector3(20.0 + i * 2.6, 0.16, -8.4), [Color("d9342b"), Color("f2f2ee"), Color("d9342b")][i])
	a_sign(Vector3(-11.8, 0.16, -14.6), 0.3, Color("ffd166"))
	a_sign(Vector3(18.2, 0.16, -9.6), -0.4, Color("ff8a5a"))
	a_sign(Vector3(-20.0, 0.16, -9.6), 0.2, Color("7dffb0"))
	crate_stack(Vector3(-17.5, 0.16, 20.5), 3)
	crate_stack(Vector3(27.0, 0.16, 18.0), 4)
	for c in [Vector3(3.2, 0, 16.0), Vector3(3.6, 0, 17.2), Vector3(-3.4, 0, -22.0)]:
		cone(c)
	# Festival bunting over the main streets.
	bunting(Vector3(-6.6, 6.0, 12.0), Vector3(6.6, 6.0, 12.0))
	bunting(Vector3(-6.6, 6.0, -12.0), Vector3(6.6, 6.0, -12.0))
	bunting(Vector3(12.0, 6.0, -6.6), Vector3(12.0, 6.0, 6.6))
	bunting(Vector3(-12.0, 6.0, -6.6), Vector3(-12.0, 6.0, 6.6))
	bunting(Vector3(-6.6, 6.2, -30.0), Vector3(6.6, 6.2, -30.0))
	# The road itself: covers and puddles that catch the lights.
	for p in [Vector3(2.5, 0, 14), Vector3(-2.4, 0, -18), Vector3(15, 0, 2.6), Vector3(-21, 0, -2.2), Vector3(2.2, 0, 30)]:
		manhole(p)
	for p in [Vector3(-3.6, 0, 9.5), Vector3(4.4, 0, -15.5), Vector3(-17.5, 0, 3.8), Vector3(22.0, 0, -3.5), Vector3(-4.0, 0, 26.0), Vector3(9.5, 0, 4.4)]:
		puddle(p, rng.randf_range(0.8, 1.5))
	# Pigeons where there is room for them, a couple of cats, butterflies in the park.
	flock(Vector3(19.0, 0.18, 14.5))
	flock(DominoPlus.PLAZA + Vector3(7.0, 0.05, 3.0), 9)
	flock(Vector3(-6.0, 0.05, 62.0), 6, Color(0.9, 0.9, 0.9))
	gulls(Vector3(0, 22, 78), 4)
	cat(Vector3(-13.6, 0.16, -14.4), 0.9, Color(0.9, 0.55, 0.2), "ginger")
	cat(Vector3(23.4, 0.16, 20.6), -2.0, Color(0.18, 0.18, 0.2), "black")
	cat(Vector3(-9.0, 0.02, 61.0), 2.4, Color(0.92, 0.92, 0.9), "harbor")
	butterflies(Vector3(19.0, 1.0, 22.0), 5)
	# People who are just out and about.
	chat_pair(Vector3(12.0, 0.16, 20.5), 0.9, "stylish_woman", "office_worker")
	chat_pair(Vector3(-20.2, 0.16, -8.0), -0.6, "student_girl", "student_boy")
	chat_pair(DominoPlus.PLAZA + Vector3(-8.5, 0.02, 4.0), 2.2, "duelist_m5", "street_duelist")
	chat_pair(Vector3(10.0, 0.02, 57.0), 1.57, "duelist_f1", "office_worker")


# ------------------------------------------------------------------ Duel Academy

## New Domino City: tidy, bright and busy. Planters and bikes along the boulevard, people on
## their way somewhere, Security drones overhead and runners circling the highway ring.
var _drones: Array = []          # [node, center, radius, speed, phase, height]
var _ring_runners: Array = []    # [node, along, speed, lane]

func _decor_newdomino() -> void:
	var g := 0.06
	var k := 0
	for z: float in [36.0, 29.0, 22.0, 15.0, -5.0, -11.5, -18.0, -24.5]:
		for sx: float in [-1.0, 1.0]:
			var p := Vector3(sx * 8.9, g, z + 3.2)
			match k % 4:
				0: planter(p, 1.8, PI / 2)
				1: bin(Vector3(sx * 7.4, g, z + 1.6))
				2: bike(p, PI / 2 + 0.2, [Color("ff8a3a"), Color("2de2e6"), Color("f2f6ff")][k % 3])
				3: planter(p, 1.8, PI / 2, false)
			k += 1
	a_sign(Vector3(-11.6, g, 26.6), 0.9, Color("ff8ac0"))
	a_sign(Vector3(9.4, g, 39.0), -0.6, Color("ffd166"))
	a_sign(Vector3(25.6, g, 23.4), 0.3, Color("7cc4ff"))
	mailbox(Vector3(-7.4, g, 43.0), PI / 2)
	crate_stack(Vector3(26.5, g, 41.6), 3)
	crate_stack(Vector3(8.6, g, 42.4), 2)
	signpost(Vector3(7.6, g, 10.6), [["Stadium", PI / 2], ["Security HQ", PI], ["The Tops", 0.0], ["Highway Gate", -PI / 2]])
	cat(Vector3(22.0, g, 39.6), 2.4, Color(0.92, 0.9, 0.86), "the market cat")
	cat(Vector3(41.0, g, -12.0), 0.6, Color(0.24, 0.22, 0.26), "a Tops cat with a diamond collar")
	flock(Vector3(-5.0, g, 14.5), 8, Color(0.86, 0.88, 0.92))
	flock(Vector3(12.0, g, -14.0), 6, Color(0.86, 0.88, 0.92))
	butterflies(Vector3(37.0, 0.9, -6.0), 7)
	butterflies(Vector3(10.5, 1.0, 37.0), 4)
	butterflies(Vector3(-10.5, 1.0, 23.0), 4)
	if str(Router.roam.get("story", "")) == "":
		chat_pair(Vector3(-8.8, g, 19.0), 0.5, "office_worker", "stylish_woman")
		chat_pair(Vector3(9.2, g, 31.0), -0.8, "student_girl", "duelist_f1")
		chat_pair(Vector3(-9.4, g, -22.0), 0.2, "duelist_m5", "student_boy")
		chat_pair(Vector3(22.0, g, -3.6), 1.5, "stylish_woman", "office_worker")
		chat_pair(Vector3(-24.0, g, -3.4), -1.5, "duelist_m9", "office_worker")
		chat_pair(Vector3(17.5, g, 38.2), 1.3, "street_duelist", "student_girl")
		chat_pair(Vector3(-13.6, g, 34.6), 2.2, "duelist_f1", "student_boy")
		# Fans waiting at the stadium doors and people looking over the runners in the showcase.
		for i in 4:
			var f := _person(PEOPLE[(i * 3 + 1) % PEOPLE.size()], Vector3(-7.6 + i * 1.5 + (6.0 if i > 1 else 0.0), g, -24.6 - (i % 2) * 0.9), PI, "stand")
			f.watch = null
		_person("office_worker", Vector3(-25.0, g, -7.4), PI + 0.4, "browse").watch = null
		_person("student_boy", Vector3(-30.6, g, -7.2), PI - 0.3, "browse").watch = null
	# Security drones: small white bodies with a blinking light, each flying its own loop.
	for d in [[Vector3(0, 0, 4), 13.0, 0.35, 7.5], [Vector3(-30, 0, 2), 9.0, -0.5, 9.0], [Vector3(20, 0, 28), 8.0, 0.45, 6.5], [Vector3(0, 0, -24), 11.0, -0.3, 10.0]]:
		var n := Node3D.new()
		add_child(n)
		_ball(0.28, Vector3.ZERO, _m(Color(0.92, 0.94, 0.98), 0.3, 0.5), n, Vector3(1.0, 0.5, 1.4))
		_box(Vector3(1.1, 0.03, 0.12), Vector3.ZERO, _m(Color(0.2, 0.22, 0.28), 0.5), n)
		_box(Vector3(0.12, 0.03, 1.1), Vector3.ZERO, _m(Color(0.2, 0.22, 0.28), 0.5), n)
		for rx: float in [-0.55, 0.55]:
			_cyl(0.18, 0.18, 0.02, Vector3(rx, 0.04, 0), _m(Color(0.6, 0.8, 1.0, 0.5), 0.3), n, 10)
		var eye := StandardMaterial3D.new()
		eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.albedo_color = Color("3a86ff")
		_ball(0.08, Vector3(0, -0.1, 0.3), eye, n)
		n.set_meta("eye", eye)
		_drones.append([n, d[0], float(d[1]), float(d[2]), randf() * TAU, float(d[3])])
	# Runners on the ring road overhead: streaks of light doing laps.
	for i in 7:
		var r := Node3D.new()
		add_child(r)
		var col: Color = [Color("ff8a3a"), Color("2de2e6"), Color("ff5a7a"), Color("f2f6ff")][i % 4]
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.albedo_color = col
		_box(Vector3(0.5, 0.5, 1.9), Vector3(0, 0.35, 0), _m(Color(0.12, 0.13, 0.17), 0.4, 0.4), r)
		_box(Vector3(0.3, 0.12, 0.2), Vector3(0, 0.45, 1.0), gm, r)
		var trail := StandardMaterial3D.new()
		trail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		trail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		trail.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		trail.albedo_color = Color(col, 0.5)
		_box(Vector3(0.24, 0.1, 5.0), Vector3(0, 0.3, -3.4), trail, r)
		_ring_runners.append([r, i * 71.0, 26.0 + (i % 3) * 7.0, -2.4 if i % 2 == 0 else 2.4])


## Where a runner is after `d` meters around the ring road (a square with its corners cut).
func _ring_at(d: float, lane: float) -> Array:
	var half_x := 60.0 + lane
	var z0 := -62.0 - lane
	var z1 := 54.0 + lane
	var w := half_x * 2.0
	var h := z1 - z0
	d = fposmod(d, (w + h) * 2.0)
	if d < w:
		return [Vector3(-half_x + d, 15.6, z1), PI / 2.0]
	d -= w
	if d < h:
		return [Vector3(half_x, 15.6, z1 - d), PI]
	d -= h
	if d < w:
		return [Vector3(half_x - d, 15.6, z0), -PI / 2.0]
	d -= w
	return [Vector3(-half_x, 15.6, z0 + d), 0.0]


## Satellite and Heartland: the small things and the people that go with the scenery
## ArenaScenery builds. Satellite gets its clutter, its crows and the folk round the fire and
## in the garage; Heartland its sweeper robots, an ice cream queue and people out for the day.
var _bots: Array = []            # sweeper robots: [node, radius, speed, phase, eye material]


func _decor_arena() -> void:
	var g := 0.02
	var junk := key == "satellite"
	var story := str(Router.roam.get("story", "")) != ""
	if junk:
		for cs in [[Vector3(24.5, g, 21.0), 3], [Vector3(-28.5, g, -4.5), 2], [Vector3(5.0, g, -24.5), 3], [Vector3(-21.0, g, 25.5), 2], [Vector3(17.0, g, -3.5), 2]]:
			crate_stack(cs[0], cs[1])
		cone(Vector3(3.3, g, -8.0))
		cone(Vector3(3.5, g, -10.6))
		cone(Vector3(-3.2, g, -9.4))
		bike(Vector3(-28.0, g, 10.5), 0.7, Color("ff8a3a"))
		bike(Vector3(17.5, g, -22.0), 2.2, Color("8a8f98"))
		cat(Vector3(-18.0, g, -27.0), 1.2, Color(0.45, 0.4, 0.36), "a junkyard cat")
		cat(Vector3(27.6, g, 1.2), -1.9, Color(0.16, 0.15, 0.17), "a cat that owns the container stairs")
		flock(Vector3(-4.0, g, 31.0), 7, Color(0.12, 0.12, 0.15))
		flock(Vector3(15.0, g, -27.0), 5, Color(0.12, 0.12, 0.15))
		manhole(Vector3(1.2, g, 8.5))
		manhole(Vector3(-14.0, g, 20.6))
		if not story:
			var folk: Array = ["street_duelist", "duelist_m5", "duelist_m9", "duelist_f1"]
			# Two warming their hands at the barrel, a mechanic at the welder, one eyeing the runner.
			_person(folk[1], Vector3(12.4, g, 23.8), atan2(-1.4, -0.6), "stand").watch = null
			_person(folk[3], Vector3(10.0, g, 24.3), atan2(1.0, -1.1), "stand").watch = null
			_person(folk[2], Vector3(-11.5, g, 20.1), 0.0, "browse").watch = null
			_person(folk[0], Vector3(-8.9, g, 17.7), 0.0, "stand").watch = null
			chat_pair(Vector3(21.0, g, 6.0), 0.2, folk[2], folk[3])
			chat_pair(Vector3(-27.5, g, -3.0), 0.4, folk[1], folk[2])
			chat_pair(Vector3(-9.0, g, -27.0), 1.6, folk[3], folk[0])
			chat_pair(Vector3(-26.0, g, 6.5), -1.3, folk[0], folk[1])
	else:
		a_sign(Vector3(-12.0, g, 30.0), 0.5, Color("ffd23a"))
		a_sign(Vector3(13.0, g, 29.0), -0.5, Color("7cc4ff"))
		bin(Vector3(14.6, g, 11.6))
		bin(Vector3(-14.6, g, 11.6))
		bin(Vector3(15.0, g, -13.0))
		cat(Vector3(18.0, g, -27.0), -1.2, Color(0.95, 0.8, 0.5), "a very round cat")
		flock(Vector3(-8.0, g, 27.0), 8)
		flock(Vector3(16.0, g, 8.0), 6, Color(0.92, 0.92, 0.96))
		butterflies(Vector3(19.8, 1.0, 26.3), 6)
		butterflies(Vector3(-31.2, 1.0, 10.7), 5)
		butterflies(Vector3(-18.9, 1.0, 27.0), 5)
		butterflies(Vector3(31.5, 1.0, 9.6), 4)
		# Sweeper robots: a white dome on a skirt of brushes, doing slow laps of the plaza.
		for bd in [[10.6, 0.16, 0.0], [19.0, -0.1, 2.0], [28.5, 0.07, 4.0]]:
			var n := Node3D.new()
			add_child(n)
			_cyl(0.42, 0.46, 0.16, Vector3(0, 0.08, 0), _m(Color(0.22, 0.24, 0.3), 0.6), n, 14)
			_ball(0.4, Vector3(0, 0.3, 0), _m(Color(0.95, 0.96, 0.98), 0.25, 0.1), n, Vector3(1.0, 0.8, 1.0))
			_cyl(0.43, 0.43, 0.04, Vector3(0, 0.2, 0), _m(Color("ff7ac8") if _bots.size() % 2 == 0 else Color("5ae0ff"), 0.4), n, 14)
			var eye := StandardMaterial3D.new()
			eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			eye.albedo_color = Color("5ae0ff")
			_box(Vector3(0.3, 0.07, 0.04), Vector3(0, 0.4, 0.34), eye, n)
			_cyl(0.015, 0.015, 0.3, Vector3(0, 0.72, -0.1), _m(Color(0.22, 0.24, 0.3), 0.6), n, 5)
			_ball(0.045, Vector3(0, 0.89, -0.1), eye, n)
			_bots.append([n, float(bd[0]), float(bd[1]), float(bd[2]), eye])
		if not story:
			var folk2: Array = ["student_girl", "student_boy", "office_worker", "stylish_woman"]
			# The ice cream seller and somebody making up their mind; two by the balloons.
			_person(folk2[3], Vector3(11.85, g, 24.67), -0.4, "stand").watch = null
			_person(folk2[1], Vector3(11.2, g, 26.9), PI - 0.4, "browse").watch = null
			chat_pair(Vector3(-10.4, g, 27.4), 1.3, folk2[0], folk2[1])
			chat_pair(Vector3(27.5, g, 3.0), 0.2, folk2[2], folk2[3])
			chat_pair(Vector3(-27.5, g, -3.0), 0.4, folk2[1], folk2[2])
			chat_pair(Vector3(9.0, g, -27.0), 1.6, folk2[3], folk2[0])
			_person(folk2[2], Vector3(-19.5, g, -11.5), atan2(-4.5, -6.5), "browse").watch = null
	if not story:
		var ring: Array = ["street_duelist", "duelist_m5", "duelist_m9", "duelist_f1"] if junk else ["student_girl", "student_boy", "office_worker", "stylish_woman"]
		# A few people at the ring ropes, watching whoever is up.
		for i in 4:
			var ang := 0.6 + i * 0.75
			var wp := Vector3(cos(ang) * 9.6, g, sin(ang) * 7.2)
			var w := _person(ring[i % ring.size()], wp, atan2(-wp.x, -wp.z), "stand")
			w.watch = null


func _decor_academy() -> void:
	_island_extras()
	# Hedges and flower beds along the main walk, lanterns at the forks.
	for z: float in [44.0, 32.0, 20.0, -11.0, -17.0]:
		for sx: float in [-1.0, 1.0]:
			planter(Vector3(sx * 4.4, 0.1, z), 2.4, PI / 2)
	for a in 8:
		var ang := a * TAU / 8.0 + 0.39
		planter(Vector3(cos(ang) * 10.6, 0.1, sin(ang) * 10.6), 2.2, -ang + PI / 2)
	signpost(Vector3(3.6, 0.1, 8.6), [["Red Dorm", PI], ["Yellow Dorm", 0.0], ["Main Hall", PI / 2]])
	signpost(Vector3(-3.6, 0.1, 40.0), [["Old Dorm", PI], ["Beach", 0.0], ["Ferry", -PI / 2]])
	signpost(Vector3(16.6, 0.1, -1.4), [["Duel Field", -PI / 2], ["Lighthouse", -PI / 2 + 0.5], ["Practice Fields", PI / 2]])
	signpost(Vector3(-27.6, 0.1, 3.6), [["Blue Dorm", PI / 2], ["Plaza", 0.0]])
	# Dorm colors on flags by each door, banners at the school steps.
	var flag_at := {"dorm_red": Color("d9342b"), "dorm_yellow": Color("f2c230"), "dorm_blue": Color("2f6fe0"), "academy_main": Color("ffe9a8")}
	var doors: Dictionary = city.get_meta("doors", {})
	for dk in doors:
		if not flag_at.has(dk):
			continue
		var d: Vector3 = doors[dk][0]
		var out: Vector3 = doors[dk][1]
		var side := out.cross(Vector3.UP)
		for s: float in [-1.0, 1.0]:
			var fp: Vector3 = d + out * (3.0 if str(dk).begins_with("dorm_") else 1.4) + side * s * (2.4 if dk != "academy_main" else 4.2)
			_cyl(0.05, 0.06, 4.6, fp + Vector3(0, 2.3, 0), _m(Color(0.85, 0.85, 0.88), 0.3, 0.7))
			var fl := _box(Vector3(1.3, 0.8, 0.02), fp + Vector3(0, 4.0, 0) + side * 0.7, _m(flag_at.get(dk, Color.WHITE), 0.8))
			fl.rotation.y = atan2(side.x, side.z) + PI / 2
			fl.set_meta("sway", s)
			_waves.append(fl)
			_solid(0.1, 2.0, fp)
	# Picnic blankets on the plaza lawn, a ball and boards on the beach.
	for b in [[Vector3(-14.0, 0.1, 22.0), Color("ff6b6b")], [Vector3(13.0, 0.1, 12.0), Color("5ac8ff")], [Vector3(-18.0, 0.1, -6.0), Color("ffd166")]]:
		# A blanket lies on grass: if this spot is partly on a path, it moves over until it is
		# not (one of them used to hang over the edge of the paving and read as a piece of white
		# floor that went on too far). The grass under it is taken out, so none grows through.
		var bp: Vector3 = b[0]
		var found := not city.on_paving(bp, Vector2(3.0, 2.6), 0.4)
		for ring in range(1, 7):
			if found:
				break
			for k in 8:
				var tryp := (b[0] as Vector3) + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * (ring * 1.2)
				if not city.on_paving(tryp, Vector2(3.0, 2.6), 0.4):
					bp = tryp
					found = true
					break
		var bcol: Color = b[1]
		var bl := _box(Vector3(2.4, 0.03, 1.8), bp + Vector3(0, 0.05, 0), _m(bcol, 0.95))
		bl.rotation.y = 0.4
		# Checks in a paler shade, so it reads as cloth and not as a slab of floor.
		var pale := _m(bcol.lerp(Color.WHITE, 0.55), 0.95)
		var bb := Basis(Vector3.UP, 0.4)
		for cx in 4:
			for cz in 3:
				if (cx + cz) % 2 == 0:
					var sq := _box(Vector3(0.6, 0.032, 0.6), bp + bb * Vector3(-0.9 + cx * 0.6, 0, -0.6 + cz * 0.6) + Vector3(0, 0.052, 0), pale)
					sq.rotation.y = 0.4
		city.clear_detail(bp, Vector2(2.4, 1.8), 0.4)
		_cyl(0.22, 0.18, 0.2, bp + Vector3(0.5, 0.17, 0.2), _m(Color(0.7, 0.5, 0.3), 0.9))
	_ball(0.3, Vector3(45.0, 0.42, 44.0), _m(Color("ff5a5a"), 0.5))
	for i in 3:
		var sb := _box(Vector3(0.5, 2.0, 0.08), Vector3(53.0 + i * 0.7, 1.05, 45.0), _m([Color("5ac8ff"), Color("ffd166"), Color("ff8ad4")][i], 0.4))
		sb.rotation.x = -0.22
	# Sailboats out on the water.
	for i in 4:
		var bp := Vector3(-120.0 + i * 85.0, -0.4, 120.0 + (i % 2) * 40.0)
		var boat := Node3D.new()
		boat.position = bp
		add_child(boat)
		_box(Vector3(5.0, 1.0, 1.8), Vector3(0, 0.3, 0), _m(Color(0.95, 0.95, 0.95), 0.6), boat)
		_cyl(0.08, 0.08, 7.0, Vector3(0, 4.0, 0), _m(Color(0.5, 0.4, 0.3)), boat)
		var sail := _cyl(0.0, 2.6, 6.0, Vector3(1.0, 4.2, 0), _m(Color(1, 1, 1), 0.9), boat, 3)
		sail.scale = Vector3(1, 1, 0.08)
		boat.set_meta("boat", i)
		_waves.append(boat)
	# Birds, butterflies, a cat that lives at the Red dorm.
	gulls(Vector3(20, 26, 50), 6)
	flock(Vector3(6.0, 0.14, 4.0), 6, Color(0.92, 0.92, 0.92))
	flock(Vector3(42.0, 0.22, 52.0), 5, Color(0.92, 0.92, 0.92))
	butterflies(Vector3(-4.4, 1.0, 32.0), 4)
	butterflies(Vector3(8.0, 1.0, -8.0), 4)
	butterflies(Vector3(-14.0, 1.0, 22.0), 3)
	cat(Vector3(-36.6, 0.1, 5.0), 1.2, Color(0.75, 0.6, 0.4), "pharaoh")
	# Students between classes.
	chat_pair(Vector3(-6.0, 0.1, 14.0), 0.5, "student_girl", "student_boy", "yellow", "red")
	chat_pair(Vector3(6.5, 0.1, -13.5), -0.9, "stylish_woman", "street_duelist", "blue", "blue")
	chat_pair(Vector3(24.0, 0.1, 20.5), 2.0, "student_boy", "student_girl", "red", "yellow")
	chat_pair(Vector3(-30.0, 0.1, 31.0), 0.0, "street_duelist", "student_boy", "red", "red")


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if key == "museum":
		return
	_move_routines(delta)
	_night_shift()
	_t += delta
	for b in _bobs:
		(b[0] as Node3D).position.y = float(b[1]) + sin(_t * 1.4 + float(b[2])) * 0.07
	var pp: Vector3 = scene._player.global_position
	var outside: bool = scene._inside == ""
	var night: bool = city.tod == "night"
	# Clouds drift; they pick up the color of the hour.
	var cm: StandardMaterial3D = get_meta("cloud_mat")
	var want := Color(1, 1, 1, 0.85) if city.tod == "day" else (Color(1.0, 0.72, 0.6, 0.8) if city.tod in ["sunset", "dawn"] else Color(0.22, 0.24, 0.36, 0.7))
	cm.albedo_color = cm.albedo_color.lerp(want, clampf(delta * 1.5, 0.0, 1.0))
	for c in _clouds:
		var n: Node3D = c[0]
		n.position.x += float(c[1]) * delta
		if n.position.x > 280.0:
			n.position.x = -280.0
	for h in _halos:
		(h[0] as Sprite3D).visible = is_instance_valid(h[1]) and bool(h[1].get_meta("want", true)) and city.tod != "day"
	# Flags, bunting, tails and boats.
	for w in _waves:
		var n: Node3D = w
		if n.has_meta("sway"):
			n.rotation.z = sin(_t * 2.2 + float(n.get_meta("sway"))) * 0.14
		elif n.has_meta("tail"):
			n.rotation.z = 0.7 + sin(_t * 1.6) * 0.35
		elif n.has_meta("boat"):
			n.position.x += delta * 1.4
			n.rotation.z = sin(_t * 0.8 + int(n.get_meta("boat"))) * 0.05
			if n.position.x > 220.0:
				n.position.x = -220.0
	for d in _drones:
		var dn: Node3D = d[0]
		var a := _t * float(d[3]) + float(d[4])
		var c: Vector3 = d[1]
		dn.position = c + Vector3(cos(a) * float(d[2]), float(d[5]) + sin(_t * 1.3 + float(d[4])) * 0.35, sin(a) * float(d[2]))
		dn.rotation.y = -a + (0.0 if float(d[3]) > 0.0 else PI)
		((dn.get_meta("eye")) as StandardMaterial3D).albedo_color = Color("ff3a4a") if fmod(_t + float(d[4]), 1.2) < 0.25 else Color("3a86ff")
	for bt in _bots:
		var bn: Node3D = bt[0]
		var ba := _t * float(bt[2]) + float(bt[3])
		bn.position = Vector3(cos(ba) * float(bt[1]), 0.02, sin(ba) * float(bt[1]))
		bn.rotation.y = -ba + (0.0 if float(bt[2]) > 0.0 else PI)
		(bt[4] as StandardMaterial3D).albedo_color = Color("ffffff") if fmod(_t * 0.7 + float(bt[3]), 2.0) < 0.2 else Color("5ae0ff")
	for rr in _ring_runners:
		rr[1] = float(rr[1]) + float(rr[2]) * delta
		var at := _ring_at(float(rr[1]), float(rr[3]))
		(rr[0] as Node3D).position = at[0]
		(rr[0] as Node3D).rotation.y = float(at[1])
	_birds(delta, pp)
	# Chatting pairs trade turns.
	for pr in _pairs:
		pr[2] = float(pr[2]) - delta
		if float(pr[2]) <= 0.0:
			pr[2] = randf_range(3.5, 6.5)
			pr[3] = 1 - int(pr[3])
			(pr[0] as RoamFigure).speak(int(pr[3]) == 0)
			(pr[1] as RoamFigure).speak(int(pr[3]) == 1)
			if randf() < 0.3:
				(pr[int(pr[3])] as RoamFigure).do_nod()
	# Things you were asked to find.
	for it in _items.duplicate():
		var n: Node3D = it[0]
		n.rotation.y = _t * 1.5
		n.position.y = 0.5 + sin(_t * 2.0) * 0.1
		if outside and Vector2(pp.x - n.position.x, pp.z - n.position.z).length() < 1.3:
			var e: Dictionary = it[1]
			errands[e["id"]] = 2
			_save()
			_items.erase(it)
			n.queue_free()
			Sfx.play("pickup", -3.0)
			Router.toast(Loc.t("You found %s. Take it back.") % Loc.t(str(e["thing"])))
			if scene.extras:
				scene.extras.clear_waypoint()
	# Fountains start splashing once their sound is ready.
	for a in _water:
		var ap: AudioStreamPlayer3D = a
		if not ap.playing and Sfx.stream("water") != null:
			ap.stream = Sfx.stream("water")
			ap.play()
	# The sounds of the place, now and then.
	_amb_t -= delta
	if _amb_t <= 0.0 and outside:
		_amb_t = randf_range(2.5, 7.0)
		if night:
			Sfx.play("cricket", -20.0, randf_range(0.95, 1.05))
		elif key == "academy":
			Sfx.play(["gull", "chirp", "chirp2", "wave", "wave"][randi() % 5], -17.0, randf_range(0.9, 1.1))
		else:
			Sfx.play(["chirp", "chirp2", "horn", "chirp"][randi() % 4], -20.0, randf_range(0.9, 1.1))


func _birds(delta: float, pp: Vector3) -> void:
	for fl in _flocks:
		var near := Vector2(pp.x - (fl["home"] as Vector3).x, pp.z - (fl["home"] as Vector3).z).length()
		fl["t"] = float(fl["t"]) + delta
		if int(fl["state"]) == 0 and near < 4.2 and scene._inside == "":
			fl["state"] = 1
			fl["t"] = 0.0
			Sfx.play("flutter", -5.0)
		elif int(fl["state"]) == 1 and float(fl["t"]) > 9.0 and near > 9.0:
			fl["state"] = 2
			fl["t"] = 0.0
		elif int(fl["state"]) == 2 and float(fl["t"]) > 2.5:
			fl["state"] = 0
		for b in fl["birds"]:
			var n: Node3D = b["n"]
			var home: Vector3 = b["home"]
			var wings: Array = b["wings"]
			match int(fl["state"]):
				0:
					# Pecking about.
					for w in wings:
						(w as Node3D).visible = false
					n.position = home
					var peck := sin(_t * 3.0 + float(b["ph"]))
					n.rotation.x = maxf(0.0, peck) * 0.5
					if peck < -0.98:
						n.rotation.y += 0.3
				1, 2:
					var tt := float(fl["t"])
					var up := Vector3(0, 9.0, 0) + (b["dir"] as Vector3) * 9.0
					var orbit := Vector3(cos(_t * 0.9 + float(b["ph"])), 0, sin(_t * 0.9 + float(b["ph"]))) * 4.0
					var target := home + up + orbit
					if int(fl["state"]) == 2:
						target = home
					n.position = n.position.lerp(target, clampf(delta * (1.6 if int(fl["state"]) == 1 else 1.3), 0.0, 1.0))
					n.rotation.x = 0.0
					var vel := target - n.position
					if Vector2(vel.x, vel.z).length() > 0.2:
						n.rotation.y = atan2(vel.x, vel.z)
					for wi in wings.size():
						var w: Node3D = wings[wi]
						w.visible = true
						w.rotation.z = sin(_t * 22.0 + float(b["ph"])) * 0.9 * (1.0 if wi == 0 else -1.0)
					if tt > 0.0:
						pass
	for g in _gulls:
		var n: Node3D = g["n"]
		var a := _t * float(g["sp"]) + float(g["ph"])
		var c: Vector3 = g["c"]
		n.position = c + Vector3(cos(a) * float(g["r"]), sin(a * 0.7) * 2.0, sin(a) * float(g["r"]))
		n.rotation.y = -a
		var wings: Array = g["wings"]
		for wi in wings.size():
			(wings[wi] as Node3D).rotation.z = sin(_t * 5.0 + float(g["ph"])) * 0.45 * (1.0 if wi == 0 else -1.0)
	for f in _flutter:
		var n: Node3D = f["n"]
		var ph := float(f["ph"])
		var c: Vector3 = f["c"]
		n.position = c + Vector3(sin(_t * 0.7 + ph) * 2.2, sin(_t * 1.9 + ph) * 0.4, cos(_t * 0.5 + ph * 1.7) * 2.2)
		n.rotation.y = _t * 0.7 + ph
		var wings: Array = f["wings"]
		for wi in wings.size():
			(wings[wi] as Node3D).rotation.z = sin(_t * 18.0 + ph) * 1.0 * (1.0 if wi == 0 else -1.0)

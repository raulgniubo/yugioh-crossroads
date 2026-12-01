class_name AcademyRooms
## Duel Academy's rooms: the main hall (card shop, indoor duel arena, exam office) and the three
## dorms. The shells (floor, walls, lights, exit door) come from Interiors.build; this fills them.

const ROOMS := {
	"ac_hall": {"district": "academy", "door_of": "academy_main", "name": "Academy Main Hall", "area": "Card shop, duel arena and the exam office",
		"at": Vector3(400, 0, -400), "half": Vector2(15.0, 11.0), "height": 8.0, "label": "Enter the main building", "music": "shop",
		"floor": Color(0.78, 0.74, 0.66), "wall": Color(0.95, 0.91, 0.82), "trim": Color("e0b04a")},
	"dorm_red": {"district": "academy", "door_of": "dorm_red", "name": "Red Dorm", "area": "Common room, bedrooms upstairs",
		"at": Vector3(480, 0, -400), "half": Vector2(6.5, 7.4), "height": 6.2, "label": "Enter the Red Dorm", "music": "shop",
		"floor": Color(0.52, 0.36, 0.24), "wall": Color(0.9, 0.82, 0.7), "trim": Color("d9342b")},
	"dorm_yellow": {"district": "academy", "door_of": "dorm_yellow", "name": "Yellow Dorm", "area": "Study hall, kitchen, bedrooms upstairs",
		"at": Vector3(560, 0, -400), "half": Vector2(9.0, 8.8), "height": 6.3, "label": "Enter the Yellow Dorm", "music": "shop",
		"floor": Color(0.74, 0.6, 0.4), "wall": Color(0.98, 0.93, 0.74), "trim": Color("f2c230")},
	"dorm_blue": {"district": "academy", "door_of": "dorm_blue", "name": "Blue Dorm", "area": "The grand hall and the suites",
		"at": Vector3(640, 0, -400), "half": Vector2(12.5, 11.8), "height": 8.0, "label": "Enter the Blue Dorm", "music": "shop",
		"floor": Color(0.86, 0.87, 0.9), "wall": Color(0.93, 0.95, 0.99), "trim": Color("2f6fe0")},
	# The bedrooms off the red dorm's outside walkway.
	"red_room_1": {"district": "academy", "door_of": "red_room_1", "name": "Red Dorm, Room 1", "area": "Somebody's half-built deck is all over the desk",
		"at": Vector3(480, 0, -470), "half": Vector2(3.0, 2.6), "height": 2.9, "label": "Enter room 1", "music": "shop", "step": 0.75,
		"floor": Color(0.52, 0.36, 0.24), "wall": Color(0.9, 0.82, 0.7), "trim": Color("d9342b")},
	"red_room_2": {"district": "academy", "door_of": "red_room_2", "name": "Red Dorm, Room 2", "area": "Three bunks and one very tired fan",
		"at": Vector3(500, 0, -470), "half": Vector2(3.0, 2.6), "height": 2.9, "label": "Enter room 2", "music": "shop", "step": 0.75,
		"floor": Color(0.5, 0.35, 0.24), "wall": Color(0.88, 0.8, 0.68), "trim": Color("d9342b")},
	"red_room_3": {"district": "academy", "door_of": "red_room_3", "name": "Red Dorm, Room 3", "area": "Posters on every wall",
		"at": Vector3(520, 0, -470), "half": Vector2(3.0, 2.6), "height": 2.9, "label": "Enter room 3", "music": "shop", "step": 0.75,
		"floor": Color(0.54, 0.38, 0.25), "wall": Color(0.9, 0.83, 0.72), "trim": Color("d9342b")},
	"red_room_4": {"district": "academy", "door_of": "red_room_4", "name": "Red Dorm, Room 4", "area": "The quiet one at the end",
		"at": Vector3(540, 0, -470), "half": Vector2(3.0, 2.6), "height": 2.9, "label": "Enter room 4", "music": "shop", "step": 0.75,
		"floor": Color(0.5, 0.36, 0.25), "wall": Color(0.9, 0.82, 0.7), "trim": Color("d9342b")},
	"yel_room_1": {"district": "academy", "door_of": "yel_room_1", "name": "Yellow Dorm, Room 1", "area": "A study timetable taped to every surface",
		"at": Vector3(480, 0, -500), "half": Vector2(3.7, 3.1), "height": 3.1, "label": "Enter room 1", "music": "shop", "step": 0.75,
		"floor": Color(0.7, 0.56, 0.38), "wall": Color(0.98, 0.93, 0.76), "trim": Color("f2c230")},
	"yel_room_2": {"district": "academy", "door_of": "yel_room_2", "name": "Yellow Dorm, Room 2", "area": "Somebody is growing herbs on the windowsill",
		"at": Vector3(500, 0, -500), "half": Vector2(3.7, 3.1), "height": 3.1, "label": "Enter room 2", "music": "shop", "step": 0.75,
		"floor": Color(0.7, 0.56, 0.38), "wall": Color(0.98, 0.93, 0.76), "trim": Color("f2c230")},
	"yel_room_3": {"district": "academy", "door_of": "yel_room_3", "name": "Yellow Dorm, Room 3", "area": "Trophies from three quiz bowls",
		"at": Vector3(520, 0, -500), "half": Vector2(3.7, 3.1), "height": 3.1, "label": "Enter room 3", "music": "shop", "step": 0.75,
		"floor": Color(0.7, 0.56, 0.38), "wall": Color(0.98, 0.93, 0.76), "trim": Color("f2c230")},
	"yel_room_4": {"district": "academy", "door_of": "yel_room_4", "name": "Yellow Dorm, Room 4", "area": "Neat as a pin, books in height order",
		"at": Vector3(540, 0, -500), "half": Vector2(3.7, 3.1), "height": 3.1, "label": "Enter room 4", "music": "shop", "step": 0.75,
		"floor": Color(0.7, 0.56, 0.38), "wall": Color(0.98, 0.93, 0.76), "trim": Color("f2c230")},
	"blue_room_1": {"district": "academy", "door_of": "blue_room_1", "name": "Blue Dorm, Room 1", "area": "A suite with its own trophy shelf",
		"at": Vector3(480, 0, -530), "half": Vector2(4.6, 3.6), "height": 3.6, "label": "Enter room 1", "music": "shop", "step": 0.75,
		"floor": Color(0.34, 0.25, 0.2), "wall": Color(0.8, 0.84, 0.92), "trim": Color("2f6fe0")},
	"blue_room_2": {"district": "academy", "door_of": "blue_room_2", "name": "Blue Dorm, Room 2", "area": "Silk curtains and a very large mirror",
		"at": Vector3(500, 0, -530), "half": Vector2(4.6, 3.6), "height": 3.6, "label": "Enter room 2", "music": "shop", "step": 0.75,
		"floor": Color(0.34, 0.25, 0.2), "wall": Color(0.8, 0.84, 0.92), "trim": Color("2f6fe0")},
	"blue_room_3": {"district": "academy", "door_of": "blue_room_3", "name": "Blue Dorm, Room 3", "area": "Chess set mid-game by the window",
		"at": Vector3(520, 0, -530), "half": Vector2(4.6, 3.6), "height": 3.6, "label": "Enter room 3", "music": "shop", "step": 0.75,
		"floor": Color(0.34, 0.25, 0.2), "wall": Color(0.8, 0.84, 0.92), "trim": Color("2f6fe0")},
	"blue_room_4": {"district": "academy", "door_of": "blue_room_4", "name": "Blue Dorm, Room 4", "area": "The corner suite, with the best view",
		"at": Vector3(540, 0, -530), "half": Vector2(4.6, 3.6), "height": 3.6, "label": "Enter room 4", "music": "shop", "step": 0.75,
		"floor": Color(0.34, 0.25, 0.2), "wall": Color(0.8, 0.84, 0.92), "trim": Color("2f6fe0")},
}

const PEOPLE := {
	"ac_hall": [
		# Dorothy runs the shop (0.69): the same counter and the same shop, in her own voice. When a
		# chapter places her somewhere, this everyday copy of her steps aside (hide_npcs by "char").
		{"id": "ac_vendor", "char": "dorothy", "color": Color("ffd166"), "pos": Vector3(9.2, 0, -8.6), "face": 0.0, "shop": true,
			"chats": [["Welcome to the card shop, dear! Same packs as the mainland, same prices too.", "Packs, a ready-made deck, or a look at your own decks?"],
				["Exam week again, dear. Everybody suddenly wants Traps.", "What can I get you?"],
				["Between you and me, dear, the Blue dorm bought every Trap Hole on the shelf this morning.", "Now, what can I get you?"],
				["Back again, dear? I hear you have been busy. I hear everything, you know.", "Packs, a deck, or a look at your own?"]]},
		{"id": "ac_shop_kid", "char": "", "model": "student_boy", "dorm": "red", "name": "Red Dorm Student", "color": Color("d9342b"), "pos": Vector3(6.0, 0, -6.0), "face": -2.6,
			"wander": [[Vector3(6.0, 0, -6.0), 3.14], [Vector3(12.6, 0, -6.4), 3.14], [Vector3(13.0, 0, -2.0), 1.57]], "order": [1, 2, 1, 0],
			"chats": [["I've got exactly enough for one pack. One. This is the one."], ["The Beyond the Limit set has every Fusion monster. My wallet hates it."]]},
		{"id": "ac_proctor", "char": "", "model": "duelist_m3", "name": "Exam Proctor", "color": Color("c9a76a"), "pos": Vector3(9.5, 0, 5.4), "face": -1.57,
			"lines": ["The exam office. Class duels, the weekly exam and the tournament are all signed up here.", "Step up to the desk when you're ready."]},
		{"id": "ac_arena", "char": "", "model": "duelist_m4", "dorm": "yellow", "name": "Arena Champion", "color": Color("f2c230"), "pos": Vector3(-6.0, 0, -5.2), "face": 0.3,
			"lines": ["The indoor arena is for practice. Nobody is grading you here.", "...But I'm still not losing."],
			"duel": {"deck": "deck_machine", "difficulty": 2, "intro": "Arena rules. Winner keeps the stage."}},
		{"id": "ac_fan_a", "char": "", "model": "student_girl", "dorm": "blue", "name": "Spectator", "color": Color("2f6fe0"), "pos": Vector3(-12.6, 0, 2.4), "face": 3.1416, "pose": "sit", "seat": false,
			"chats": [["I come here between classes just to watch."], ["Somebody summoned a ten-thousand ATK monster in here last week. The floor still has a mark."]]},
		{"id": "ac_fan_b", "char": "", "model": "street_duelist", "dorm": "red", "name": "Spectator", "color": Color("d9342b"), "pos": Vector3(0.3, 0, 2.4), "face": 3.1416, "pose": "sit", "seat": false,
			"chats": [["Go on, challenge the champion. I want to see a good duel."]]},
	],
	"dorm_red": [
		{"id": "red_head", "char": "", "model": "duelist_m3", "name": "Red Dorm Head", "color": Color("d9342b"), "pos": Vector3(-3.0, 0, -2.6), "face": 0.6,
			"chats": [["Welcome to the Red dorm. The roof leaks, the food is great and nobody here gives up.", "Dinner is fried shrimp. Again. Nobody has ever complained."],
				["Grades are a number. A duelist is a heart. Write that down."]]},
		{"id": "red_bunk", "char": "", "model": "student_boy", "dorm": "red", "name": "Red Dorm Roommate", "color": Color("d9342b"), "pos": Vector3(1.4, 0, -0.4), "face": -2.4, "pose": "rest",
			"lines": ["Shh, I'm planning my deck for the exam. ...Okay, I'm napping. Same thing.", "Want to duel? Loser does the dishes."],
			"duel": {"deck": "deck_warrior", "difficulty": 1, "intro": "Dish duty is on the line!"}},
	],
	"dorm_yellow": [
		{"id": "yel_cook", "char": "", "model": "shopkeeper", "name": "Dorm Cook", "color": Color("f2c230"), "pos": Vector3(5.6, 0, -6.6), "face": 0.0,
			"chats": [["Curry's on! Yellow dorm curry wins more duels than any card.", "Second helpings are free if you win a duel in the study hall."]]},
		{"id": "yel_study", "char": "", "model": "student_girl", "dorm": "yellow", "name": "Yellow Dorm Scholar", "color": Color("f2c230"), "pos": Vector3(-4.6, 0, -0.63), "face": 3.1416, "pose": "sit", "seat": false,
			"lines": ["I've charted the odds for every pack in the shop. Want to see my spreadsheet?", "No? A duel, then. I'll show you the numbers in action."],
			"duel": {"deck": "deck_arcane", "difficulty": 2, "intro": "Probability is on my side."}},
		{"id": "yel_reader", "char": "", "model": "student_boy", "dorm": "yellow", "name": "Yellow Dorm Student", "color": Color("f2c230"), "pos": Vector3(-1.0, 0, 3.37), "face": 3.1416, "pose": "sit", "seat": false,
			"chats": [["The library closes at nine, so I moved in here.", "The Blue dorm has a chandelier. We have a chalkboard. We use the chalkboard."]]},
	],
	"dorm_blue": [
		{"id": "blue_butler", "char": "", "model": "office_worker", "name": "Dorm Steward", "color": Color("2f6fe0"), "pos": Vector3(0, 0, 5.4), "face": 3.14,
			"chats": [["Welcome to the Blue dorm. Please wipe your feet. Twice.", "The grand hall is open to visitors until curfew."]]},
		{"id": "blue_queen", "char": "", "model": "stylish_woman", "dorm": "blue", "name": "Blue Dorm Senior", "color": Color("2f6fe0"), "pos": Vector3(-7.7, 0, 1.46), "face": 3.1416, "pose": "sit", "seat": false,
			"lines": ["A visitor from the lower dorms. How brave.", "Shall we see if you belong in this hall?"],
			"duel": {"deck": "deck_wind", "difficulty": 2, "intro": "Elegance first."}},
		{"id": "blue_elite", "char": "blue_student", "name": "Blue Dorm Elite", "color": Color("2f6fe0"), "pos": Vector3(7.6, 0, -3.0), "face": -1.0,
			"lines": ["Top of the ranking table. Third year running.", "You can try. Everyone tries."],
			"duel": {"deck": "deck_dragon", "difficulty": 3, "intro": "Know your place."}},
		{"id": "blue_piano", "char": "", "model": "student_girl", "dorm": "blue", "name": "Blue Dorm Student", "color": Color("2f6fe0"), "pos": Vector3(-9.4, 0, -5.0), "face": 3.1416,
			"chats": [["Nobody actually plays the piano. It's just here to look expensive."]]},
	],
}


static func dress(city: CityBuilder, key: String, o: Vector3, half: Vector2, hgt: float) -> void:
	if key.contains("_room_"):
		var dorm := key.get_slice("_", 0)
		_bedroom(city, o, half, hgt, int(key.get_slice("_", 2)) + {"red": 0, "yel": 4, "blue": 8}.get(dorm, 0),
				{"red": Color("c8322a"), "yel": Color("e8b21e"), "blue": Color("2f5fc0")}.get(dorm, Color("c8322a")), dorm)
		return
	match key:
		"ac_hall": _hall(city, o, half, hgt)
		"dorm_red": _red(city, o, half, hgt)
		"dorm_yellow": _yellow(city, o, half, hgt)
		"dorm_blue": _blue(city, o, half, hgt)


static func _sign(city: CityBuilder, text: String, pos: Vector3, rot: float, color: Color, size: int) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	l.font_size = size
	l.pixel_size = 0.006
	l.outline_size = 8
	l.modulate = color * 1.5
	l.outline_modulate = Color(0, 0, 0, 0.7)
	l.position = pos
	l.rotation.y = rot
	city.add_child(l)


static func _block(city: CityBuilder, size: Vector3, pos: Vector3) -> void:
	if not city.make_solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	city.add_child(body)


static func _light(city: CityBuilder, at: Vector3, col: Color, energy := 2.0, rng := 9.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.position = at
	city.add_child(l)


static func _ball(city: CityBuilder, at: Vector3, r: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = m
	mi.position = at
	city.add_child(mi)
	return mi


static func _plant(city: CityBuilder, at: Vector3, s := 1.0) -> void:
	city.cyl(0.32 * s, 0.24 * s, 0.55 * s, at + Vector3(0, 0.275 * s, 0), city.mat(Color(0.72, 0.5, 0.32), 0.8))
	var leaf := city.mat(Color(0.24, 0.5, 0.28), 0.9)
	for k in 5:
		var b := _ball(city, at + Vector3(cos(k * 1.26) * 0.22 * s, (0.9 + (k % 2) * 0.2) * s, sin(k * 1.26) * 0.22 * s), 0.3 * s, leaf)
		b.scale = Vector3(1, 1.3, 1)


static func _ring(city: CityBuilder, at: Vector3, r: float, w: float, col: Color, energy := 1.6) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r
	tm.outer_radius = r + w
	tm.rings = 64
	ring.mesh = tm
	ring.material_override = city.glow_mat(col, energy)
	ring.scale = Vector3(1, 0.04, 1)
	ring.position = at
	city.add_child(ring)


# ------------------------------------------------------------------ the main hall

static func _hall(city: CityBuilder, o: Vector3, half: Vector2, hgt: float) -> void:
	var gold := Color("e0b04a")
	var stone := city.mat(Color(0.86, 0.83, 0.76), 0.5)
	var dark := city.mat(Color(0.2, 0.16, 0.12), 0.6)
	# Floor inlay: the academy crest in the middle of the hall.
	_ring(city, o + Vector3(0, 0.03, 2.0), 3.2, 0.14, gold, 1.2)
	_ring(city, o + Vector3(0, 0.03, 2.0), 2.2, 0.08, gold, 1.0)
	city.box(Vector3(3.0, 0.02, 30.0), o + Vector3(0, 0.012, 0), city.mat(Color(0.55, 0.12, 0.14), 0.95), false)
	# Columns and a gallery band.
	for sx: float in [-1.0, 1.0]:
		for z: float in [-6.0, 0.0, 6.0]:
			var cp := o + Vector3(sx * 3.2, 0, z)
			city.cyl(0.42, 0.48, hgt, cp + Vector3(0, hgt / 2.0, 0), stone)
			city.solid_cyl(0.5, 3.0, cp)
			city.cyl(0.6, 0.6, 0.3, cp + Vector3(0, 0.15, 0), stone)
			city.cyl(0.6, 0.5, 0.4, cp + Vector3(0, hgt - 0.2, 0), stone)
	city.box(Vector3(half.x * 2, 0.5, 0.4), o + Vector3(0, hgt - 1.2, -half.y + 0.2), city.mat(Color(0.82, 0.78, 0.7), 0.6), false)
	# Back wall: the name, the crest, tall windows.
	_sign(city, "DUEL ACADEMY", o + Vector3(0, hgt - 2.2, -half.y + 0.16), 0.0, Color("ffe9a8"), 210)
	for rr in [[1.2, 0.12], [0.8, 0.08]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rr[0]
		tm.outer_radius = rr[0] + rr[1]
		ring.mesh = tm
		ring.material_override = city.glow_mat(gold, 1.6)
		ring.rotation.x = PI / 2
		ring.position = o + Vector3(0, hgt - 4.2, -half.y + 0.12)
		city.add_child(ring)
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			var wx := sx * (6.0 + k * 4.0)
			city.box(Vector3(2.0, 4.2, 0.06), o + Vector3(wx, 3.6, -half.y + 0.05), city.glow_mat(Color(0.75, 0.88, 1.0), 0.9), false)
			city.box(Vector3(2.3, 0.18, 0.12), o + Vector3(wx, 5.75, -half.y + 0.08), dark, false)
			city.box(Vector3(0.08, 4.2, 0.1), o + Vector3(wx, 3.6, -half.y + 0.08), dark, false)
	# Chandeliers.
	for z: float in [-5.0, 4.0]:
		var c := o + Vector3(0, hgt - 1.6, z)
		city.cyl(0.04, 0.04, 1.4, c + Vector3(0, 0.8, 0), dark)
		_ring(city, c, 0.9, 0.08, Color(1.0, 0.86, 0.6), 2.4)
		for k in 6:
			_ball(city, c + Vector3(cos(k * TAU / 6.0) * 0.9, 0.12, sin(k * TAU / 6.0) * 0.9), 0.1, city.glow_mat(Color(1.0, 0.9, 0.7), 3.0))
		_light(city, c - Vector3(0, 0.6, 0), Color(1.0, 0.88, 0.7), 2.6, 14.0)
	# ---- the indoor duel arena (west)
	var ac := o + Vector3(-6.2, 0, -1.6)
	var stage := city.prop("duel_stage", ac, 0.0, 7.0)
	if stage == null:
		city.cyl(3.4, 3.6, 0.4, ac + Vector3(0, 0.2, 0), city.mat(Color(0.3, 0.32, 0.4), 0.4, 0.4), null, 40)
	_ring(city, ac + Vector3(0, 0.06, 0), 4.0, 0.12, Color("7cc4ff"), 2.0)
	var spot := SpotLight3D.new()
	spot.light_color = Color(0.85, 0.92, 1.0)
	spot.light_energy = 5.0
	spot.spot_range = 12.0
	spot.spot_angle = 32.0
	spot.position = ac + Vector3(0, hgt - 0.5, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	city.add_child(spot)
	_sign(city, "ARENA", o + Vector3(-half.x + 0.14, 5.0, -1.6), PI / 2, Color("7cc4ff"), 120)
	# Two rows of benches in front of the stage, the back row on a step so it sees over the
	# front one. Real benches: a padded seat on a frame with room for your legs under it.
	var seat := city.mat(Color(0.17, 0.3, 0.62), 0.75)
	var frame := city.mat(Color(0.2, 0.21, 0.26), 0.5, 0.5)
	var riser := city.surf("wood", Color(0.5, 0.38, 0.26))
	city.box(Vector3(14.9, 0.3, 1.5), o + Vector3(-6.2, 0.15, 3.95), riser)
	for row in 2:
		for k in 5:
			var base := row * 0.3
			var sp := o + Vector3(-12.2 + k * 3.0, base, 2.4 + row * 1.4)
			city.box(Vector3(2.4, 0.09, 0.46), sp + Vector3(0, 0.455, 0), seat, false)
			city.box(Vector3(2.4, 0.04, 0.5), sp + Vector3(0, 0.39, 0), frame, false)
			var back := city.box(Vector3(2.4, 0.42, 0.07), sp + Vector3(0, 0.82, 0.31), seat, false)
			back.rotation.x = 0.14
			for sx: float in [-1.12, 1.12]:
				city.box(Vector3(0.06, 0.39, 0.06), sp + Vector3(sx, 0.195, -0.19), frame, false)
				city.box(Vector3(0.06, 1.02, 0.06), sp + Vector3(sx, 0.51, 0.26), frame, false)
				city.box(Vector3(0.06, 0.05, 0.5), sp + Vector3(sx, 0.62, 0.03), frame, false)
			_block(city, Vector3(2.4, 0.5, 0.5), sp + Vector3(0, 0.25, 0.02))
			_block(city, Vector3(2.4, 1.0, 0.1), sp + Vector3(0, 0.5, 0.3))
	# ---- the card shop (east)
	ShopFittings.counter(city, o + Vector3(9.2, 0, -7.2), 0.0, 4.6)
	for x in [6.6, 9.2, 11.8]:
		var sh := city.prop("shop_shelf", o + Vector3(x, 0, -half.y + 0.5), 0.0, 2.6, true)
		if sh:
			city.collide(sh)
	ShopFittings.spinner(city, o + Vector3(13.0, 0, -3.6), -0.8)
	city.box(Vector3(7.4, 0.9, 0.1), o + Vector3(9.2, 3.6, -half.y + 0.08), city.mat(Color(0.3, 0.12, 0.1), 0.6), false)
	_sign(city, "ACADEMY CARD SHOP", o + Vector3(9.2, 3.6, -half.y + 0.16), 0.0, Color("ffd166"), 70)
	var packs := ["Duel Monsters", "GX", "5D's", "ZEXAL", "beyond", "dragons"]
	for i in packs.size():
		if Collection.pack_cover(packs[i]) == 0:
			continue
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.6, 0.8)
		q.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_texture = Cards.get_face_world(Collection.pack_cover(packs[i]))
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.35
		q.material_override = m
		q.position = o + Vector3(6.4 + i * 1.1, 4.7, -half.y + 0.1)
		city.add_child(q)
	_light(city, o + Vector3(9.2, 3.2, -6.0), Color(1.0, 0.9, 0.72), 2.0, 8.0)
	# ---- the exam office (front right)
	var desk := city.mat(Color(0.42, 0.28, 0.18), 0.6)
	city.box(Vector3(1.0, 1.05, 4.0), o + Vector3(8.2, 0.525, 5.4), desk)
	city.box(Vector3(1.2, 0.08, 4.2), o + Vector3(8.2, 1.09, 5.4), city.mat(Color(0.86, 0.82, 0.74), 0.4), false)
	city.box(Vector3(0.5, 0.4, 0.6), o + Vector3(8.4, 1.33, 4.6), city.mat(Color(0.2, 0.2, 0.24), 0.5), false)
	city.box(Vector3(0.04, 0.3, 0.5), o + Vector3(8.14, 1.36, 4.6), city.glow_mat(Color("7dffb0"), 0.8), false)
	for k in 3:
		city.box(Vector3(0.3, 0.04, 0.4), o + Vector3(8.0, 1.15 + k * 0.04, 6.0), city.mat(Color(0.95, 0.95, 0.92), 0.8), false)
	city.box(Vector3(0.1, 2.2, 6.0), o + Vector3(half.x - 0.1, 2.6, 5.4), city.mat(Color(0.12, 0.2, 0.16), 0.8), false)
	_sign(city, "EXAM OFFICE", o + Vector3(half.x - 0.18, 4.2, 5.4), -PI / 2, Color("ffd166"), 90)
	for row in 3:
		_sign(city, ["RED  ·  CLASS DUELS", "YELLOW  ·  WEEKLY EXAM", "BLUE  ·  TOURNAMENT"][row], o + Vector3(half.x - 0.18, 3.1 - row * 0.5, 5.4), -PI / 2,
				[Color("ff8a8a"), Color("ffe07a"), Color("8ac4ff")][row], 40)
	city.box(Vector3(2.2, 0.03, 1.4), o + Vector3(6.6, 0.03, 5.4), city.glow_mat(Color("ffd166"), 1.2), false)
	# Benches and plants along the front.
	for sx: float in [-1.0, 1.0]:
		var bench := city.prop("bench", o + Vector3(sx * 6.0, 0, half.y - 1.6), PI, 2.0)
		if bench:
			city.collide(bench, 0.8)
		_plant(city, o + Vector3(sx * (half.x - 1.0), 0, half.y - 1.0), 1.4)
		_plant(city, o + Vector3(sx * (half.x - 1.0), 0, -half.y + 1.4), 1.4)
	for sx: float in [-1.0, 1.0]:
		var st := city.prop("dragon_statue", o + Vector3(sx * 2.0, 0, -half.y + 1.6), 0.0, 3.0, true)
		if st:
			city.collide(st, 0.6)


# ------------------------------------------------------------------ red dorm

static func _red(city: CityBuilder, o: Vector3, half: Vector2, hgt: float) -> void:
	var wood := city.mat(Color(0.46, 0.3, 0.2), 0.8)
	var light_wood := city.mat(Color(0.66, 0.5, 0.34), 0.8)
	var red := city.mat(Color("c8322a"), 0.7)
	# Plank walls and exposed beams.
	for i in range(-6, 7):
		city.box(Vector3(0.04, hgt, 0.02), o + Vector3(i * 1.0, hgt / 2.0, -half.y + 0.03), wood, false)
	for i in 4:
		city.box(Vector3(half.x * 2, 0.22, 0.22), o + Vector3(0, hgt - 0.12, -half.y + 1.4 + i * 2.6), wood, false)
	_sign(city, "RED DORM", o + Vector3(0, hgt - 0.7, -half.y + 0.1), 0.0, Color("ff8a8a"), 90)
	# Two bunk beds on the left wall.
	for k in 2:
		var bp := o + Vector3(-half.x + 0.7, 0, -3.2 + k * 2.6)
		for lv in 2:
			var y := 0.45 + lv * 1.3
			city.box(Vector3(1.0, 0.18, 2.1), bp + Vector3(0, y, 0), light_wood)
			city.box(Vector3(0.9, 0.16, 1.9), bp + Vector3(0.0, y + 0.17, 0.05), city.mat(Color(0.94, 0.92, 0.86), 0.9), false)
			city.box(Vector3(0.9, 0.14, 1.0), bp + Vector3(0.0, y + 0.3, 0.45), red, false)
			city.box(Vector3(0.5, 0.14, 0.32), bp + Vector3(0.0, y + 0.32, -0.75), city.mat(Color.WHITE, 0.9), false)
		for c in [Vector2(-0.45, -1.0), Vector2(0.45, -1.0), Vector2(-0.45, 1.0), Vector2(0.45, 1.0)]:
			city.box(Vector3(0.08, 2.6, 0.08), bp + Vector3(c.x, 1.3, c.y), wood, false)
		_block(city, Vector3(1.1, 2.6, 2.2), bp + Vector3(0, 1.3, 0))
	# A low table with cushions in the middle.
	var t := o + Vector3(0.2, 0, -0.6)
	city.box(Vector3(2.2, 0.08, 1.4), t + Vector3(0, 0.42, 0), light_wood)
	for c in [Vector2(-1.0, -0.6), Vector2(1.0, -0.6), Vector2(-1.0, 0.6), Vector2(1.0, 0.6)]:
		city.box(Vector3(0.1, 0.4, 0.1), t + Vector3(c.x, 0.2, c.y), wood, false)
	for c in [Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(0, 0, 1.1)]:
		city.box(Vector3(0.7, 0.14, 0.7), t + c + Vector3(0, 0.07, 0), red, false)
	for k in 5:
		city.box(Vector3(0.2, 0.01, 0.28), t + Vector3(-0.6 + k * 0.3, 0.47, 0.1 * sin(k)), city.mat(Color("f2d27a") if k % 2 == 0 else Color("8a4fd9"), 0.6), false)
	# A bowl of fried shrimp, obviously.
	city.cyl(0.22, 0.16, 0.12, t + Vector3(0.7, 0.52, -0.3), city.mat(Color(0.95, 0.95, 0.92), 0.5))
	for k in 3:
		var sh := city.box(Vector3(0.06, 0.06, 0.26), t + Vector3(0.66 + k * 0.05, 0.6, -0.3), city.mat(Color("e8a040"), 0.8), false)
		sh.rotation.y = k * 0.5
	# Fridge, a small TV on a crate, posters and a window.
	city.box(Vector3(0.8, 1.6, 0.7), o + Vector3(half.x - 0.5, 0.8, -half.y + 0.5), city.mat(Color(0.92, 0.92, 0.9), 0.4, 0.2))
	city.box(Vector3(0.04, 0.5, 0.04), o + Vector3(half.x - 0.85, 1.1, -half.y + 0.86), city.mat(Color(0.6, 0.6, 0.62), 0.3, 0.8), false)
	city.box(Vector3(1.2, 0.6, 0.6), o + Vector3(half.x - 0.7, 0.3, -half.y + 2.2), wood)
	city.box(Vector3(0.9, 0.6, 0.5), o + Vector3(half.x - 0.7, 0.9, -half.y + 2.2), city.mat(Color(0.12, 0.12, 0.14), 0.5))
	city.box(Vector3(0.03, 0.46, 0.38), o + Vector3(half.x - 1.16, 0.92, -half.y + 2.2), city.glow_mat(Color("7cc4ff"), 0.9), false)
	for k in 3:
		city.box(Vector3(0.7, 0.9, 0.02), o + Vector3(-1.8 + k * 1.6, 2.1, -half.y + 0.06), city.mat([Color("ffd166"), Color("7dd3ff"), Color("ff8a8a")][k], 0.8), false)
	_light(city, o + Vector3(0, hgt - 0.6, -1.0), Color(1.0, 0.8, 0.55), 2.0, 9.0)
	_ball(city, o + Vector3(0, hgt - 0.35, -1.0), 0.16, city.glow_mat(Color(1.0, 0.82, 0.5), 3.0))
	_upstairs(city, o, half, hgt, {"h": 3.4, "side": 1.0, "rooms": 4, "closed": true, "wood": city.surf("wood", Color(0.5, 0.34, 0.22)),
		"wall": city.surf("wood", Color(0.72, 0.56, 0.4)), "floor": city.surf("wood", Color(0.6, 0.44, 0.3)), "rail": city.mat(Color(0.3, 0.2, 0.13), 0.7),
		"accent": Color("c8322a"), "first": 1})


# ------------------------------------------------------------------ yellow dorm

static func _yellow(city: CityBuilder, o: Vector3, half: Vector2, hgt: float) -> void:
	var wood := city.mat(Color(0.58, 0.4, 0.24), 0.7)
	var yellow := city.mat(Color("f2c230"), 0.6)
	_sign(city, "YELLOW DORM  ·  STUDY HALL", o + Vector3(0, hgt - 0.8, -half.y + 0.12), 0.0, Color("ffe07a"), 80)
	# Chalkboard with notes.
	city.box(Vector3(5.0, 1.8, 0.08), o + Vector3(-3.2, 2.2, -half.y + 0.06), city.mat(Color(0.12, 0.22, 0.16), 0.9), false)
	city.box(Vector3(5.2, 0.12, 0.14), o + Vector3(-3.2, 1.25, -half.y + 0.1), wood, false)
	for row in 4:
		city.box(Vector3(1.4 + (row % 2) * 1.2, 0.05, 0.02), o + Vector3(-4.4 + (row % 2) * 0.6, 2.8 - row * 0.35, -half.y + 0.11), city.mat(Color(0.95, 0.95, 0.9), 0.9), false)
	# Study desks in rows, each with a lamp and books.
	for row in 2:
		for k in 2:
			var dp := o + Vector3(-5.2 + k * 3.6, 0, -1.4 + row * 4.0)
			city.box(Vector3(2.6, 0.08, 1.0), dp + Vector3(0, 0.76, 0), wood)
			for c in [Vector2(-1.2, -0.42), Vector2(1.2, -0.42), Vector2(-1.2, 0.42), Vector2(1.2, 0.42)]:
				city.box(Vector3(0.07, 0.76, 0.07), dp + Vector3(c.x, 0.38, c.y), wood, false)
			city.cyl(0.03, 0.03, 0.42, dp + Vector3(0.9, 1.0, -0.2), city.mat(Color(0.2, 0.2, 0.22), 0.4, 0.6))
			city.cyl(0.06, 0.16, 0.14, dp + Vector3(0.9, 1.24, -0.12), yellow)
			_light(city, dp + Vector3(0.9, 1.1, 0), Color(1.0, 0.9, 0.6), 0.6, 3.0)
			for b in 3:
				city.box(Vector3(0.22, 0.05, 0.3), dp + Vector3(-0.8, 0.83 + b * 0.05, 0), city.mat([Color("2f6fe0"), Color("d9342b"), Color("3fbf8a")][b], 0.8), false)
			for sx: float in [-1.0, 1.0]:
				var ch := dp + Vector3(sx * 0.6, 0, 0.75)
				city.box(Vector3(0.48, 0.06, 0.48), ch + Vector3(0, 0.46, 0), wood, false)
				city.box(Vector3(0.48, 0.5, 0.06), ch + Vector3(0, 0.72, 0.22), wood, false)
	# Bookshelves down the right wall.
	for z: float in [-3.0, 0.2, 3.4]:
		city.box(Vector3(0.5, 2.6, 2.6), o + Vector3(half.x - 0.3, 1.3, z), wood)
		for shelf in 4:
			for b in 7:
				var bh := 0.36 + 0.08 * ((b * 3 + shelf) % 3)
				city.box(Vector3(0.3, bh, 0.24), o + Vector3(half.x - 0.58, 0.32 + shelf * 0.62 + bh / 2.0, z - 1.0 + b * 0.32),
						city.mat([Color("2f6fe0"), Color("d9342b"), Color("3fbf8a"), Color("f2c230"), Color("8a4fd9")][(b + shelf) % 5], 0.8), false)
	# The curry kitchen corner.
	city.box(Vector3(4.6, 1.0, 0.8), o + Vector3(5.6, 0.5, -half.y + 0.5), city.mat(Color(0.9, 0.88, 0.84), 0.4))
	city.box(Vector3(4.7, 0.06, 0.9), o + Vector3(5.6, 1.03, -half.y + 0.5), city.mat(Color(0.3, 0.3, 0.32), 0.3, 0.6), false)
	city.cyl(0.36, 0.32, 0.42, o + Vector3(5.0, 1.27, -half.y + 0.5), city.mat(Color(0.25, 0.25, 0.28), 0.3, 0.8))
	city.cyl(0.33, 0.33, 0.02, o + Vector3(5.0, 1.47, -half.y + 0.5), city.mat(Color("c98a2a"), 0.6))
	_sign(city, "CURRY", o + Vector3(5.6, 2.6, -half.y + 0.12), 0.0, Color("ffb030"), 70)
	var dining := o + Vector3(5.6, 0, -1.6)
	city.box(Vector3(3.4, 0.08, 1.4), dining + Vector3(0, 0.76, 0), wood)
	for c in [Vector2(-1.6, -0.6), Vector2(1.6, -0.6), Vector2(-1.6, 0.6), Vector2(1.6, 0.6)]:
		city.box(Vector3(0.08, 0.76, 0.08), dining + Vector3(c.x, 0.38, c.y), wood, false)
	for k in 4:
		city.cyl(0.18, 0.14, 0.08, dining + Vector3(-1.2 + k * 0.8, 0.84, 0), city.mat(Color.WHITE, 0.5))
		city.cyl(0.14, 0.14, 0.02, dining + Vector3(-1.2 + k * 0.8, 0.88, 0), city.mat(Color("c98a2a"), 0.6))
	_plant(city, o + Vector3(-half.x + 0.9, 0, half.y - 0.9), 1.2)
	_plant(city, o + Vector3(half.x - 1.2, 0, half.y - 0.9), 1.2)
	for x: float in [-4.0, 0.0, 4.0]:
		_light(city, o + Vector3(x, hgt - 0.5, 0), Color(1.0, 0.92, 0.72), 1.6, 9.0)
		city.box(Vector3(1.4, 0.06, 0.4), o + Vector3(x, hgt - 0.05, 0), city.glow_mat(Color(1.0, 0.95, 0.8), 2.0), false)
	_upstairs(city, o, half, hgt, {"h": 3.4, "side": -1.0, "rooms": 4, "closed": true, "wood": city.surf("wood", Color(0.6, 0.42, 0.26)),
		"wall": city.surf("plaster", Color(0.98, 0.93, 0.76)), "floor": city.surf("wood", Color(0.7, 0.54, 0.36)), "rail": city.mat(Color(0.5, 0.36, 0.2), 0.6),
		"accent": Color("f2c230"), "first": 1})


# ------------------------------------------------------------------ blue dorm

static func _blue(city: CityBuilder, o: Vector3, half: Vector2, hgt: float) -> void:
	var white := city.mat(Color(0.95, 0.96, 0.98), 0.25, 0.1)
	var blue := city.mat(Color("2f5fc0"), 0.7)
	var gold := city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	var dark_wood := city.mat(Color(0.28, 0.16, 0.1), 0.4)
	# A long blue carpet from the door to the stairs, with a gold edge.
	city.box(Vector3(3.2, 0.02, half.y * 2 - 2.0), o + Vector3(0, 0.012, 1.0), blue, false)
	for sx: float in [-1.0, 1.0]:
		city.box(Vector3(0.1, 0.022, half.y * 2 - 2.0), o + Vector3(sx * 1.6, 0.013, 1.0), gold, false)
	# Grand staircase up to a landing on the back wall.
	var steps := 9
	var sz0 := -half.y + 6.25                 # the first step; the ninth meets the landing
	for i in steps:
		var y := (i + 1) * 0.28
		city.box(Vector3(5.0, 0.28, 0.5), o + Vector3(0, y - 0.14, sz0 - i * 0.5), white, false)
		city.box(Vector3(5.0, y - 0.28, 0.5), o + Vector3(0, (y - 0.28) / 2.0, sz0 - i * 0.5), white, false)
		city.box(Vector3(3.2, 0.02, 0.5), o + Vector3(0, y + 0.01, sz0 - i * 0.5), blue, false)
	# What your feet walk on: one smooth ramp under the steps, and a wall each side of it.
	_ramp(city, o + Vector3(0, 0, sz0 + 0.5), o + Vector3(0, steps * 0.28, sz0 - steps * 0.5 + 0.7), 5.0)
	_block(city, Vector3(5.0, 0.2, 0.46), o + Vector3(0, steps * 0.28 - 0.105, sz0 - steps * 0.5 + 0.46))
	for sx: float in [-1.0, 1.0]:
		_block(city, Vector3(0.12, 3.6, 4.6), o + Vector3(sx * 2.56, 1.8, sz0 - 2.0))
	city.box(Vector3(half.x * 2, 0.3, 2.0), o + Vector3(0, steps * 0.28 - 0.15, -half.y + 1.0), white)
	city.box(Vector3(half.x * 2, 0.02, 1.2), o + Vector3(0, steps * 0.28 + 0.01, -half.y + 1.0), blue, false)
	for sx: float in [-1.0, 1.0]:
		for i in steps + 1:
			city.cyl(0.04, 0.04, 0.9, o + Vector3(sx * 2.5, i * 0.28 + 0.45, sz0 + 0.25 - i * 0.5), gold)
		var rail := city.box(Vector3(0.1, 0.1, 5.2), o + Vector3(sx * 2.5, steps * 0.14 + 0.9, sz0 - 2.0), gold, false)
		rail.rotation.x = atan2(steps * 0.28, steps * 0.5)
		# A balustrade along the landing either side of the stairs.
		var la := 2.6
		var lb := half.x - 0.1
		city.box(Vector3(lb - la, 0.08, 0.08), o + Vector3(sx * (la + lb) / 2.0, steps * 0.28 + 0.95, -half.y + 1.95), gold, false)
		for k in 8:
			city.cyl(0.035, 0.035, 0.95, o + Vector3(sx * lerpf(la, lb, k / 7.0), steps * 0.28 + 0.475, -half.y + 1.95), gold, null, 8)
		_block(city, Vector3(lb - la, 1.1, 0.1), o + Vector3(sx * (la + lb) / 2.0, steps * 0.28 + 0.55, -half.y + 1.95))
	_sign(city, "BLUE DORM", o + Vector3(0, hgt - 1.0, -half.y + 0.12), 0.0, Color("9cc8ff"), 150)
	# Portraits of past champions along the landing.
	for k in 4:
		var px := -7.5 + k * 5.0
		if absf(px) < 3.0:
			continue
		city.box(Vector3(1.6, 2.0, 0.1), o + Vector3(px, steps * 0.28 + 1.8, -half.y + 0.08), gold, false)
		city.box(Vector3(1.36, 1.76, 0.04), o + Vector3(px, steps * 0.28 + 1.8, -half.y + 0.14), city.mat([Color("2f4a7a"), Color("4a2f6a"), Color("2f6a5a"), Color("6a3a2f")][k], 0.8), false)
	# Columns.
	for sx: float in [-1.0, 1.0]:
		for z: float in [-2.0, 3.5]:
			var cp := o + Vector3(sx * 4.6, 0, z)
			city.cyl(0.45, 0.45, hgt, cp + Vector3(0, hgt / 2.0, 0), white)
			city.solid_cyl(0.5, 3.0, cp)
			city.cyl(0.6, 0.6, 0.3, cp + Vector3(0, 0.15, 0), gold)
			city.cyl(0.6, 0.6, 0.3, cp + Vector3(0, hgt - 0.15, 0), gold)
	# The chandelier.
	var ch := o + Vector3(0, hgt - 1.8, 1.0)
	city.cyl(0.04, 0.04, 1.6, ch + Vector3(0, 0.9, 0), gold)
	for tier in 2:
		_ring(city, ch + Vector3(0, -tier * 0.5, 0), 1.3 - tier * 0.5, 0.08, Color(1.0, 0.9, 0.65), 2.4)
		for k in 8:
			var a := k * TAU / 8.0
			_ball(city, ch + Vector3(cos(a) * (1.3 - tier * 0.5), 0.12 - tier * 0.5, sin(a) * (1.3 - tier * 0.5)), 0.09, city.glow_mat(Color(1.0, 0.95, 0.8), 3.4))
	_light(city, ch - Vector3(0, 0.8, 0), Color(1.0, 0.92, 0.8), 3.0, 16.0)
	# Sitting room (west): sofas facing a fireplace.
	var fp := o + Vector3(-half.x + 0.5, 0, -1.0)
	city.box(Vector3(1.0, 2.4, 3.2), fp + Vector3(0, 1.2, 0), white)
	city.box(Vector3(0.6, 1.0, 1.6), fp + Vector3(0.25, 0.6, 0), city.mat(Color(0.08, 0.06, 0.06), 0.9), false)
	city.box(Vector3(0.3, 0.5, 1.2), fp + Vector3(0.3, 0.35, 0), city.glow_mat(Color(1.0, 0.5, 0.15), 2.6), false)
	_light(city, fp + Vector3(1.0, 0.8, 0), Color(1.0, 0.55, 0.25), 2.2, 7.0)
	city.box(Vector3(1.2, 0.1, 3.6), fp + Vector3(0.1, 2.45, 0), gold, false)
	var sofa := city.mat(Color("1f3f8a"), 0.8)
	for s in [[Vector3(-7.2, 0, 1.6), 0.0], [Vector3(-7.2, 0, -3.6), PI]]:
		var sp: Vector3 = o + s[0]
		var holder := Node3D.new()
		holder.position = sp
		holder.rotation.y = s[1]
		city.add_child(holder)
		city.box(Vector3(3.0, 0.45, 0.9), Vector3(0, 0.225, 0), sofa, false, holder)
		_block(city, Vector3(3.2, 1.0, 1.0), sp + Vector3(0, 0.5, 0))
		city.box(Vector3(3.0, 0.7, 0.24), Vector3(0, 0.75, 0.36), sofa, false, holder)
		for sx: float in [-1.0, 1.0]:
			city.box(Vector3(0.24, 0.65, 0.9), Vector3(sx * 1.38, 0.5, 0), sofa, false, holder)
	city.box(Vector3(1.8, 0.08, 1.2), o + Vector3(-7.2, 0.45, -1.0), dark_wood)
	city.box(Vector3(1.4, 0.4, 0.8), o + Vector3(-7.2, 0.2, -1.0), dark_wood, false)
	# A piano in the corner.
	var pn := o + Vector3(-9.4, 0, -6.0)
	city.box(Vector3(1.6, 1.1, 0.7), pn + Vector3(0, 0.55, 0), city.mat(Color(0.05, 0.05, 0.06), 0.15, 0.3))
	city.box(Vector3(1.4, 0.06, 0.28), pn + Vector3(0, 0.78, 0.45), city.mat(Color(0.95, 0.95, 0.95), 0.3), false)
	# Duel corner (east): a table and a holo pylon.
	var dt := city.prop("duel_table", o + Vector3(7.6, 0, 1.4), 0.0, 2.4)
	if dt:
		city.collide(dt, 0.75)
	var py := city.prop("holo_pylon", o + Vector3(half.x - 1.0, 0, -4.0), -PI / 2, 3.2, true)
	if py:
		city.collide(py, 0.5)
	_upstairs(city, o, half, hgt, {"h": 3.8, "side": 1.0, "rooms": 4, "closed": true, "wood": white,
		"wall": city.surf("plaster", Color(0.93, 0.95, 0.99)), "floor": city.mat(Color(0.82, 0.84, 0.9), 0.35, 0.1), "rail": gold,
		"accent": Color("2f5fc0"), "first": 1, "depth": 5.4})
	for sx: float in [-1.0, 1.0]:
		_plant(city, o + Vector3(sx * (half.x - 1.0), 0, half.y - 1.2), 1.5)
		city.box(Vector3(0.06, 3.6, 2.0), o + Vector3(sx * (half.x - 0.04), 3.4, 3.0), city.glow_mat(Color(0.75, 0.88, 1.0), 0.9), false)
		for fz: float in [-1.0, 1.0]:
			city.box(Vector3(0.1, 3.8, 0.12), o + Vector3(sx * (half.x - 0.08), 3.4, 3.0 + fz * 1.0), gold, false)
		city.box(Vector3(0.1, 0.12, 2.1), o + Vector3(sx * (half.x - 0.08), 5.25, 3.0), gold, false)


# ------------------------------------------------------------------ upstairs

## The upper floor of each dorm hall (_upstairs): the doors along its gallery are the way into the
## dorm's bedrooms (red_room_2 is the second door upstairs in the Red hall).
const UPSTAIRS := {
	"dorm_red": {"h": 3.4, "side": 1.0, "rooms": 4, "depth": 4.7, "fmt": "red_room_%d"},
	"dorm_yellow": {"h": 3.4, "side": -1.0, "rooms": 4, "depth": 4.7, "fmt": "yel_room_%d"},
	"dorm_blue": {"h": 3.8, "side": 1.0, "rooms": 4, "depth": 5.4, "fmt": "blue_room_%d"},
}


## For a bedroom: {"in": the dorm hall its door is in, "pos": where you stand at that door, on the
## gallery, "foot": the bottom of the stairs up to the gallery, "h": how high the gallery is}.
## Empty for any other room.
static func inner_door(room: String) -> Dictionary:
	for hall in UPSTAIRS:
		var u: Dictionary = UPSTAIRS[hall]
		var n: int = u["rooms"]
		for i in n:
			if str(u["fmt"]) % (i + 1) != room:
				continue
			var o: Vector3 = ROOMS[hall]["at"]
			var half: Vector2 = ROOMS[hall]["half"]
			var h: float = u["h"]
			var ze: float = half.y - float(u["depth"])
			var xm: float = -half.x + (i + 0.5) * (half.x * 2.0 / n)
			var xs: float = float(u["side"]) * (half.x - 0.75)
			return {"in": hall, "pos": o + Vector3(xm, h, ze + 0.8), "foot": o + Vector3(xs, 0, ze - h * 1.5 - 0.8), "h": h}
	return {}


## An invisible ramp from `foot` (on the floor) up to `head`, `width` wide. Steps are only for
## show: this is what you actually walk on, so climbing is smooth.
static func _ramp(city: CityBuilder, foot: Vector3, head: Vector3, width: float) -> void:
	var run := Vector2(head.x - foot.x, head.z - foot.z).length()
	var rise := head.y - foot.y
	var length := sqrt(run * run + rise * rise)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.2, length)
	cs.shape = sh
	body.add_child(cs)
	city.add_child(body)
	var mid := (foot + head) / 2.0
	# Local +Z runs up the slope; drop it half its thickness so the top face is the walking line.
	var fwd := (head - foot).normalized()
	var right := Vector3.UP.cross(fwd).normalized()
	var up := fwd.cross(right).normalized()
	body.transform = Transform3D(Basis(right, up, fwd), mid - up * 0.1)


## The upper floor of a dorm: a gallery over the entrance, reached by a staircase along one
## side wall, with a row of bedrooms you can walk into. cfg: h (floor height), side (which wall
## the stairs climb: -1 left, 1 right), rooms, wood / wall / floor / rail materials, accent
## color, first (number on the first door), depth.
static func _upstairs(city: CityBuilder, o: Vector3, half: Vector2, hgt: float, cfg: Dictionary) -> void:
	var H: float = cfg["h"]
	var side: float = cfg["side"]
	var depth: float = cfg.get("depth", 4.7)
	var wood: Material = cfg["wood"]
	var wall: Material = cfg["wall"]
	var floor_m: Material = cfg["floor"]
	var rail_m: Material = cfg["rail"]
	var accent: Color = cfg["accent"]
	var n: int = cfg["rooms"]
	var ze := half.y - depth                   # the gallery's open edge
	var zw := ze + 1.55                        # the wall the bedroom doors are in
	var stair_w := 1.5
	var xs := side * (half.x - stair_w / 2.0)
	# The floor and the beam along its edge.
	city.box(Vector3(half.x * 2, 0.24, depth), o + Vector3(0, H - 0.12, half.y - depth / 2.0), floor_m)
	city.box(Vector3(half.x * 2, 0.36, 0.22), o + Vector3(0, H - 0.2, ze + 0.02), wood, false)
	city.box(Vector3(half.x * 2, 0.04, depth - 0.1), o + Vector3(0, H - 0.26, half.y - depth / 2.0), city.mat(Color(0.82, 0.8, 0.76), 0.9), false)
	for px: float in [-half.x * 0.5, half.x * 0.5]:
		city.box(Vector3(0.26, H - 0.24, 0.26), o + Vector3(px, (H - 0.24) / 2.0, ze + 0.1), wood, false)
		city.solid_cyl(0.2, H - 0.3, o + Vector3(px, (H - 0.3) / 2.0, ze + 0.1))
	for lx: float in [-half.x * 0.5, half.x * 0.5]:
		_light(city, o + Vector3(lx, H - 0.6, half.y - depth / 2.0), Color(1.0, 0.9, 0.72), 1.3, 6.5)
		city.box(Vector3(0.8, 0.05, 0.3), o + Vector3(lx, H - 0.3, half.y - depth / 2.0), city.glow_mat(Color(1.0, 0.94, 0.8), 2.0), false)
	# ---- the staircase
	var run := H * 1.5
	var z0 := ze - run
	var foot := o + Vector3(xs, 0, z0)
	var head := o + Vector3(xs, H, ze)
	# The slope tops out a step before the gallery and a short flat piece carries you onto it,
	# so there is never a lip to catch your feet on.
	_ramp(city, foot + Vector3(0, 0, -0.1), head + Vector3(0, 0, -0.4), stair_w + 0.1)
	_block(city, Vector3(stair_w + 0.1, 0.2, 0.42), o + Vector3(xs, H - 0.105, ze - 0.17))
	var count := int(ceil(H / 0.19))
	var rise := H / count
	var tread := run / count
	for i in count:
		city.box(Vector3(stair_w - 0.08, 0.06, tread + 0.05), o + Vector3(xs, (i + 1) * rise - 0.03, z0 + (i + 0.5) * tread), floor_m, false)
		city.box(Vector3(stair_w - 0.12, rise - 0.06, 0.04), o + Vector3(xs, (i + 0.5) * rise - 0.03, z0 + i * tread + 0.02), wood, false)
	var slope := atan2(H, run)
	var length := sqrt(run * run + H * H)
	var inner := xs - side * (stair_w / 2.0)             # the open side of the stairs
	for sx2: float in [inner, xs + side * (stair_w / 2.0 - 0.06)]:
		var stringer := city.box(Vector3(0.1, 0.36, length), o + Vector3(sx2, H / 2.0 - 0.12, z0 + run / 2.0), wood, false)
		stringer.rotation.x = -slope
	var hand := city.box(Vector3(0.08, 0.08, length), o + Vector3(inner, H / 2.0 + 0.98, z0 + run / 2.0), rail_m, false)
	hand.rotation.x = -slope
	for i in range(0, count + 1, 2):
		city.box(Vector3(0.06, 0.98, 0.06), o + Vector3(inner, i * rise + 0.49, z0 + i * tread), rail_m, false)
	# Nobody steps off the open side, and nobody walks in under the stairs to get wedged where
	# the slope meets the floor: the open side is a wall from the floor up to the handrail,
	# stepped like the stairs, and the space underneath is boxed in with panels.
	var parts := 6
	for k in parts:
		var za := z0 + run * float(k) / parts
		var zb := z0 + run * float(k + 1) / parts
		var top_y := H * float(k + 1) / parts + 1.15
		_block(city, Vector3(0.12, top_y, zb - za), o + Vector3(inner, top_y / 2.0, (za + zb) / 2.0))
		var under := H * float(k) / parts - 0.12
		if under > 0.25:
			city.box(Vector3(0.05, under, zb - za + 0.01), o + Vector3(inner + side * 0.03, under / 2.0, (za + zb) / 2.0), wood, false)
	# The far end under the top landing is closed too.
	_block(city, Vector3(stair_w, H - 0.3, 0.12), o + Vector3(xs, (H - 0.3) / 2.0, ze - 0.06))
	# ---- the railing along the gallery, open where the stairs arrive
	var open_a := minf(inner, xs + side * stair_w / 2.0)
	var open_b := maxf(inner, xs + side * stair_w / 2.0)
	var spans: Array = [[-half.x, open_a], [open_b, half.x]]
	for sp in spans:
		var a: float = sp[0]
		var b: float = sp[1]
		if b - a < 0.3:
			continue
		city.box(Vector3(b - a, 0.08, 0.08), o + Vector3((a + b) / 2.0, H + 1.0, ze + 0.08), rail_m, false)
		city.box(Vector3(b - a, 0.05, 0.05), o + Vector3((a + b) / 2.0, H + 0.5, ze + 0.08), rail_m, false)
		var posts := int((b - a) / 1.1) + 1
		for k in posts + 1:
			city.box(Vector3(0.06, 1.0, 0.06), o + Vector3(lerpf(a, b, float(k) / posts), H + 0.5, ze + 0.08), rail_m, false)
		_block(city, Vector3(b - a, 1.2, 0.1), o + Vector3((a + b) / 2.0, H + 0.6, ze + 0.08))
	# A runner down the corridor.
	city.box(Vector3(half.x * 2 - stair_w - 0.6, 0.015, 0.9), o + Vector3(-side * (stair_w / 2.0), H + 0.01, ze + 0.85), city.mat(accent.darkened(0.15), 0.9), false)
	# ---- the bedrooms
	var room_h := hgt - H
	var bw := (half.x * 2) / n
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["first"])
	var blanket := city.mat(accent, 0.85)
	var linen := city.mat(Color(0.95, 0.94, 0.9), 0.9)
	var dark := city.mat(Color(0.16, 0.16, 0.2), 0.6)
	var posters := [Color("ffd166"), Color("7dd3ff"), Color("ff8a8a"), Color("b79cff"), Color("8be0a4")]
	for i in n:
		var xa := -half.x + i * bw
		var xb := xa + bw
		var xm := (xa + xb) / 2.0
		var dw := 1.15
		# The corridor wall with its doorway, and the wall between this room and the next.
		for seg in [[xa, xm - dw / 2.0], [xm + dw / 2.0, xb]]:
			var sa: float = seg[0]
			var sb: float = seg[1]
			city.box(Vector3(sb - sa, room_h, 0.14), o + Vector3((sa + sb) / 2.0, H + room_h / 2.0, zw), wall)
		city.box(Vector3(dw, room_h - 2.15, 0.14), o + Vector3(xm, H + 2.15 + (room_h - 2.15) / 2.0, zw), wall, false)
		for fx: float in [-1.0, 1.0]:
			city.box(Vector3(0.09, 2.2, 0.2), o + Vector3(xm + fx * (dw / 2.0 + 0.02), H + 1.1, zw), wood, false)
		city.box(Vector3(dw + 0.22, 0.1, 0.2), o + Vector3(xm, H + 2.2, zw), wood, false)
		if cfg.get("closed", false):
			# A real door, shut: it is the way into that bedroom (the scene puts the "enter" spot in
			# front of it; see AcademyRooms.inner_door). Nothing is built behind it.
			city.box(Vector3(dw - 0.06, 2.12, 0.07), o + Vector3(xm, H + 1.06, zw - 0.01), wood, false)
			for py: float in [0.62, 1.5]:
				city.box(Vector3(dw - 0.36, 0.62, 0.02), o + Vector3(xm, H + py, zw - 0.055), city.mat(accent.darkened(0.25), 0.8), false)
			city.box(Vector3(0.05, 0.12, 0.06), o + Vector3(xm + dw / 2.0 - 0.14, H + 1.02, zw - 0.08), city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8), false)
			_block(city, Vector3(dw, 2.2, 0.16), o + Vector3(xm, H + 1.1, zw))
			city.box(Vector3(0.5, 0.34, 0.03), o + Vector3(xm, H + 2.42, zw - 0.09), city.mat(Color(0.1, 0.1, 0.13), 0.6), false)
			_sign(city, str(int(cfg["first"]) + i), o + Vector3(xm, H + 2.42, zw - 0.11), PI, accent.lightened(0.5), 46)
			var mat := city.box(Vector3(1.0, 0.02, 0.46), o + Vector3(xm, H + 0.02, zw - 0.42), city.glow_mat(accent, 1.2), false)
			mat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		# The door stands open, swung back against the wall inside.
		var leaf := city.box(Vector3(dw - 0.08, 2.08, 0.05), o + Vector3(xm - dw / 2.0 + 0.04, H + 1.05, zw + 0.07 + (dw - 0.08) / 2.0), wood, false)
		leaf.rotation.y = PI / 2.0
		city.box(Vector3(0.05, 0.12, 0.05), o + Vector3(xm - dw / 2.0 + 0.1, H + 1.02, zw + dw - 0.12), city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8), false)
		_sign(city, str(int(cfg["first"]) + i), o + Vector3(xm + dw / 2.0 + 0.42, H + 1.75, zw - 0.09), PI, accent.lightened(0.45), 34)
		if i > 0:
			city.box(Vector3(0.14, room_h, half.y - zw), o + Vector3(xa, H + room_h / 2.0, (zw + half.y) / 2.0), wall)
		# Bed along the outside wall, under the window.
		var bx := xm + (0.25 if i % 2 == 0 else -0.25)
		var bz := half.y - 0.62
		city.box(Vector3(2.05, 0.3, 1.0), o + Vector3(bx, H + 0.2, bz), wood, false)
		city.box(Vector3(1.95, 0.16, 0.92), o + Vector3(bx, H + 0.42, bz), linen, false)
		city.box(Vector3(1.25, 0.1, 0.96), o + Vector3(bx + 0.34, H + 0.5, bz), blanket, false)
		city.box(Vector3(0.42, 0.12, 0.6), o + Vector3(bx - 0.72, H + 0.55, bz), linen, false)
		city.box(Vector3(0.08, 0.75, 1.0), o + Vector3(bx - 1.02, H + 0.5, bz), wood, false)
		_block(city, Vector3(2.1, 0.7, 1.0), o + Vector3(bx, H + 0.35, bz))
		# Window over the bed: frame, glass with daylight, a cross bar and a sill.
		var wy := H + 1.65
		city.box(Vector3(1.5, 1.2, 0.06), o + Vector3(xm, wy, half.y - 0.03), wood, false)
		city.box(Vector3(1.32, 1.02, 0.03), o + Vector3(xm, wy, half.y - 0.07), city.glow_mat(Color(0.72, 0.88, 1.0), 1.1), false)
		city.box(Vector3(0.05, 1.02, 0.04), o + Vector3(xm, wy, half.y - 0.09), wood, false)
		city.box(Vector3(1.32, 0.05, 0.04), o + Vector3(xm, wy, half.y - 0.09), wood, false)
		city.box(Vector3(1.6, 0.06, 0.2), o + Vector3(xm, wy - 0.64, half.y - 0.1), wood, false)
		for cs2: float in [-1.0, 1.0]:
			city.box(Vector3(0.3, 1.3, 0.05), o + Vector3(xm + cs2 * 0.86, wy, half.y - 0.12), blanket, false)
		# Desk and chair against the side wall, a lamp, a few cards and a book.
		var dx := xa + 0.42 if i % 2 == 0 else xb - 0.42
		var ds := 1.0 if i % 2 == 0 else -1.0
		var dz := zw + 0.95
		city.box(Vector3(0.6, 0.06, 1.2), o + Vector3(dx, H + 0.76, dz), wood, false)
		for lz: float in [-0.52, 0.52]:
			city.box(Vector3(0.52, 0.74, 0.06), o + Vector3(dx, H + 0.37, dz + lz), wood, false)
		_block(city, Vector3(0.6, 0.8, 1.2), o + Vector3(dx, H + 0.4, dz))
		city.cyl(0.025, 0.025, 0.34, o + Vector3(dx - ds * 0.12, H + 0.96, dz - 0.4), dark, null, 8)
		city.cyl(0.05, 0.13, 0.12, o + Vector3(dx - ds * 0.12, H + 1.16, dz - 0.4), blanket, null, 10)
		for k in 3:
			var card := city.box(Vector3(0.13, 0.008, 0.19), o + Vector3(dx + ds * 0.02, H + 0.8, dz + 0.02 + k * 0.17), city.mat(posters[(i + k) % posters.size()], 0.6), false)
			card.rotation.y = rng.randf_range(-0.4, 0.4)
		city.box(Vector3(0.42, 0.05, 0.42), o + Vector3(dx + ds * 0.62, H + 0.46, dz), wood, false)
		city.box(Vector3(0.05, 0.5, 0.42), o + Vector3(dx + ds * 0.84, H + 0.72, dz), wood, false)
		for c in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
			city.box(Vector3(0.04, 0.44, 0.04), o + Vector3(dx + ds * 0.62 + c.x, H + 0.22, dz + c.y), wood, false)
		# A rug, a shelf with a trophy and books, two posters, a ceiling light.
		city.box(Vector3(1.7, 0.014, 1.15), o + Vector3(xm, H + 0.008, zw + 1.35), city.mat(accent.lerp(Color(0.9, 0.86, 0.78), 0.55), 0.95), false)
		city.box(Vector3(1.3, 0.016, 0.8), o + Vector3(xm, H + 0.009, zw + 1.35), city.mat(accent.darkened(0.1), 0.95), false)
		var shx := xb - 0.12 if i % 2 == 0 else xa + 0.12
		city.box(Vector3(0.22, 0.04, 1.3), o + Vector3(shx - ds * 0.04, H + 1.6, zw + 1.6), wood, false)
		for b2 in 5:
			var bh := 0.2 + 0.05 * ((b2 * 2 + i) % 3)
			city.box(Vector3(0.16, bh, 0.06), o + Vector3(shx - ds * 0.04, H + 1.62 + bh / 2.0, zw + 1.1 + b2 * 0.09), city.mat(posters[(b2 + i) % posters.size()].darkened(0.2), 0.8), false)
		city.cyl(0.05, 0.03, 0.14, o + Vector3(shx - ds * 0.04, H + 1.69, zw + 2.05), city.mat(Color(0.9, 0.74, 0.3), 0.3, 0.8), null, 10)
		for k in 2:
			var pz := zw + 0.6 + k * 1.2
			var px2 := (xb - 0.08) if i % 2 == 0 else (xa + 0.08)
			if i == n - 1 and i % 2 == 0:
				px2 = xb - 0.01
			if i == 0 and i % 2 == 1:
				px2 = xa + 0.01
			city.box(Vector3(0.02, 0.8, 0.58), o + Vector3(px2, H + 2.25 - k * 0.0, pz), city.mat(posters[(i * 2 + k + 1) % posters.size()], 0.85), false)
		_light(city, o + Vector3(xm, hgt - 0.5, zw + 1.5), Color(1.0, 0.92, 0.78), 1.1, 5.0)
		_ball(city, o + Vector3(xm, hgt - 0.22, zw + 1.5), 0.12, city.glow_mat(Color(1.0, 0.92, 0.75), 2.6))


## What the better dorms have that the red one does not. Yellow: a proper bed with a headboard
## and a bedside lamp, an armchair by a reading lamp, a bookcase, a plant. Blue: a four-poster
## with curtains, a chandelier, a fireplace with a mirror over it, a sofa, a rug with a gold edge.
static func _fine_bedroom(city: CityBuilder, o: Vector3, half: Vector2, hgt: float, n: int, trim: Color, dorm: String,
		wood: Material, pale: Material, linen: Material, cloth: Material, cover: Material) -> void:
	var grand := dorm == "blue"
	var gilt := city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	var bw := 1.9 if grand else 1.25
	var bp := o + Vector3(-half.x + bw / 2.0 + 0.12, 0, -half.y + 1.25)
	# The bed, head to the back wall.
	city.box(Vector3(bw + 0.1, 0.3, 2.2), bp + Vector3(0, 0.3, 0), pale, false)
	city.box(Vector3(bw, 0.2, 2.1), bp + Vector3(0, 0.55, 0), linen, false)
	city.box(Vector3(bw + 0.04, 0.12, 1.35), bp + Vector3(0, 0.67, 0.36), cloth if grand else cover, false)
	city.box(Vector3(bw + 0.05, 0.05, 0.22), bp + Vector3(0, 0.71, -0.2), linen, false)
	for px: float in ([-0.45, 0.45] if grand else [0.0]):
		city.box(Vector3(0.6, 0.14, 0.38), bp + Vector3(px, 0.72, -0.78), linen, false)
	city.box(Vector3(bw + 0.2, 1.3 if grand else 1.0, 0.1), bp + Vector3(0, 0.75 if grand else 0.6, -1.1), wood, false)
	if grand:
		city.box(Vector3(bw - 0.3, 0.08, 0.12), bp + Vector3(0, 1.45, -1.1), gilt, false)
		for c in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
			city.cyl(0.05, 0.06, 2.5, bp + Vector3(c.x * (bw / 2.0 + 0.02), 1.25, c.y * 1.06), wood, null, 8)
			_ball(city, bp + Vector3(c.x * (bw / 2.0 + 0.02), 2.56, c.y * 1.06), 0.08, gilt)
		city.box(Vector3(bw + 0.2, 0.06, 2.3), bp + Vector3(0, 2.5, 0), cloth, false)
		for sx: float in [-1.0, 1.0]:
			city.box(Vector3(0.05, 0.36, 2.3), bp + Vector3(sx * (bw / 2.0 + 0.08), 2.3, 0), cloth, false)
			city.box(Vector3(0.06, 1.7, 0.3), bp + Vector3(sx * (bw / 2.0 + 0.06), 1.6, -0.95), cloth, false)
		city.box(Vector3(bw + 0.2, 0.36, 0.05), bp + Vector3(0, 2.3, 1.13), cloth, false)
		city.box(Vector3(bw + 0.22, 0.05, 0.06), bp + Vector3(0, 2.13, 1.14), gilt, false)
	_block(city, Vector3(bw + 0.2, 1.0, 2.3), bp + Vector3(0, 0.5, 0))
	# Bedside table and lamp.
	var nt := bp + Vector3(bw / 2.0 + 0.42, 0, -0.85)
	city.box(Vector3(0.5, 0.55, 0.45), nt + Vector3(0, 0.275, 0), wood, false)
	city.box(Vector3(0.4, 0.03, 0.02), nt + Vector3(0, 0.36, 0.23), gilt, false)
	city.cyl(0.03, 0.06, 0.26, nt + Vector3(0, 0.68, 0), gilt, null, 8)
	city.cyl(0.1, 0.16, 0.2, nt + Vector3(0, 0.9, 0), city.glow_mat(Color(1.0, 0.86, 0.6), 1.6), null, 12)
	_light(city, nt + Vector3(0, 1.0, 0.2), Color(1.0, 0.86, 0.62), 0.8, 3.2)
	_block(city, Vector3(0.5, 0.6, 0.45), nt + Vector3(0, 0.3, 0))
	# The front left corner: a chair to read in, a tall lamp, a bookcase.
	var ac := o + Vector3(-half.x + 0.75, 0, half.y - 0.9)
	var seat: Material = cloth if grand else city.mat(Color(0.5, 0.36, 0.24), 0.9)
	city.box(Vector3(0.85 if not grand else 1.7, 0.36, 0.8), ac + Vector3(0.0 if not grand else 0.42, 0.24, 0), seat, false)
	city.box(Vector3(0.85 if not grand else 1.7, 0.6, 0.18), ac + Vector3(0.0 if not grand else 0.42, 0.66, -0.34), seat, false)
	for sx: float in [-1.0, 1.0]:
		city.box(Vector3(0.16, 0.3, 0.8), ac + Vector3((0.0 if not grand else 0.42) + sx * (0.42 if not grand else 0.85), 0.52, 0), seat, false)
	if grand:
		for k in 2:
			city.box(Vector3(0.4, 0.4, 0.12), ac + Vector3(0.0 + k * 0.85, 0.6, -0.2), city.mat(Color(0.94, 0.92, 0.86), 0.9), false).rotation.x = -0.3
	_block(city, Vector3(1.0 if not grand else 1.9, 0.8, 0.9), ac + Vector3(0.0 if not grand else 0.42, 0.4, 0))
	var fl := ac + Vector3(-0.3, 0, -0.9)
	city.cyl(0.02, 0.02, 1.6, fl + Vector3(0, 0.8, 0), gilt if grand else city.mat(Color(0.16, 0.16, 0.2), 0.5), null, 6)
	city.cyl(0.16, 0.2, 0.03, fl + Vector3(0, 0.02, 0), gilt if grand else city.mat(Color(0.16, 0.16, 0.2), 0.5), null, 10)
	city.cyl(0.12, 0.22, 0.26, fl + Vector3(0, 1.66, 0), city.glow_mat(Color(1.0, 0.88, 0.64), 1.5), null, 12)
	_light(city, fl + Vector3(0.2, 1.5, 0.2), Color(1.0, 0.86, 0.62), 0.9, 3.6)
	# Bookcase on the front wall, right of the door.
	var bc := o + Vector3(half.x - 1.5, 0, half.y - 0.22)
	city.box(Vector3(1.5, 2.1, 0.36), bc + Vector3(0, 1.05, 0), wood, false)
	var spines := [Color("c8322a"), Color("2f6fe0"), Color("3fbf8a"), Color("f2c230"), Color("b79cff"), Color("e8e4d8"), Color("5a4634")]
	for row in 4:
		city.box(Vector3(1.38, 0.03, 0.34), bc + Vector3(0, 0.3 + row * 0.5, -0.02), pale, false)
		for k in 11:
			var bh := 0.24 + 0.06 * ((k * 3 + row + n) % 3)
			if n == 8:
				bh = 0.38 - k * 0.014        # (Yellow room 4: "books in height order")
			city.box(Vector3(0.1, bh, 0.22), bc + Vector3(-0.6 + k * 0.12, 0.32 + row * 0.5 + bh / 2.0, -0.1), city.mat((spines[(k + row * 2 + n) % spines.size()] as Color).darkened(0.1), 0.8), false)
	_block(city, Vector3(1.5, 2.1, 0.4), bc + Vector3(0, 1.05, 0))
	# A plant in a pot.
	var pl := o + Vector3(half.x - 0.45, 0, -half.y + 0.45)
	city.cyl(0.2, 0.15, 0.36, pl + Vector3(0, 0.18, 0), gilt if grand else city.mat(Color(0.6, 0.36, 0.24), 0.9), null, 10)
	for k in 5:
		var leaf := _ball(city, pl + Vector3(cos(k * 1.26) * 0.14, 0.62 + (k % 2) * 0.2, sin(k * 1.26) * 0.14), 0.2, city.mat(Color(0.16, 0.42, 0.2), 0.95))
		leaf.scale = Vector3(0.7, 1.2, 0.7)
	if not grand:
		return
	# Blue only. The fireplace on the right wall: stone surround, a fire, a gilt mirror above.
	var fp := o + Vector3(half.x - 0.2, 0, -0.6)
	var stone := city.mat(Color(0.92, 0.93, 0.96), 0.5)
	city.box(Vector3(0.4, 1.3, 1.7), fp + Vector3(0, 0.65, 0), stone, false)
	city.box(Vector3(0.5, 0.1, 1.9), fp + Vector3(-0.03, 1.34, 0), stone, false)
	city.box(Vector3(0.1, 0.8, 1.0), fp + Vector3(-0.17, 0.42, 0), city.mat(Color(0.05, 0.04, 0.04), 0.9), false)
	for k in 3:
		city.cyl(0.0, 0.12 - k * 0.02, 0.36 + k * 0.08, fp + Vector3(-0.2, 0.26 + k * 0.03, -0.2 + k * 0.2), city.glow_mat([Color(1.0, 0.5, 0.1), Color(1.0, 0.72, 0.2), Color(1.0, 0.36, 0.08)][k], 3.0), null, 6)
	_light(city, fp + Vector3(-0.6, 0.5, 0), Color(1.0, 0.6, 0.3), 1.6, 4.5)
	city.box(Vector3(0.05, 1.1, 1.3), fp + Vector3(-0.2, 2.1, 0), gilt, false)
	city.box(Vector3(0.03, 0.94, 1.14), fp + Vector3(-0.23, 2.1, 0), city.mat(Color(0.7, 0.82, 0.9), 0.05, 0.6), false)
	for k in 2:
		city.cyl(0.04, 0.06, 0.3, fp + Vector3(-0.1, 1.54, -0.7 + k * 1.4), gilt, null, 8)
	_block(city, Vector3(0.5, 1.4, 1.9), fp + Vector3(0, 0.7, 0))
	# A chandelier: a gilt ring with a light at each quarter.
	var ch := o + Vector3(0.3, hgt - 0.75, 0.4)
	city.cyl(0.02, 0.02, 0.7, ch + Vector3(0, 0.38, 0), gilt, null, 6)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.56
	ring.mesh = tm
	ring.material_override = gilt
	ring.position = ch
	city.add_child(ring)
	for k in 6:
		var ca := k * TAU / 6.0
		city.cyl(0.03, 0.04, 0.16, ch + Vector3(cos(ca) * 0.53, 0.1, sin(ca) * 0.53), city.glow_mat(Color(1.0, 0.9, 0.7), 3.0), null, 6)
	_light(city, ch + Vector3(0, -0.3, 0), Color(1.0, 0.9, 0.72), 1.4, 6.5)
	# A wide rug with a gold border under the middle of the room.
	city.box(Vector3(3.6, 0.006, 2.6), o + Vector3(0.9, 0.004, 0.9), gilt, false)
	city.box(Vector3(3.36, 0.006, 2.36), o + Vector3(0.9, 0.007, 0.9), city.mat(trim.darkened(0.25), 0.95), false)


## One small red dorm bedroom: a bunk bed, a desk under the window, a wardrobe, a low table
## with a half-built deck on it. `n` changes the colors and what is lying about.
static func _bedroom(city: CityBuilder, o: Vector3, half: Vector2, hgt: float, n: int, trim := Color("c8322a"), dorm := "red") -> void:
	var wood: Material = city.surf("wood", Color(0.5, 0.35, 0.23))
	var pale: Material = city.surf("wood", Color(0.7, 0.54, 0.38))
	if dorm == "blue":
		# The blue dorm's rooms are white and gilt, not bare planks.
		wood = city.mat(Color(0.88, 0.9, 0.95), 0.4, 0.1)
		pale = city.mat(Color(0.96, 0.96, 0.99), 0.35, 0.1)
	elif dorm == "yel":
		wood = city.surf("wood", Color(0.6, 0.42, 0.26))
		pale = city.surf("wood", Color(0.8, 0.64, 0.42))
	var linen := city.mat(Color(0.95, 0.94, 0.9), 0.9)
	var red := city.mat(trim, 0.8)
	var covers := [Color("c8322a"), Color("2f6fe0"), Color("3fbf8a"), Color("f2c230")]
	var cover := city.mat(covers[(n - 1) % covers.size()], 0.85)
	var posters := [Color("ffd166"), Color("7dd3ff"), Color("ff8a8a"), Color("b79cff"), Color("8be0a4")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + n
	# Plank wall behind the bed and a beam across the ceiling.
	for i in range(-3, 4):
		city.box(Vector3(0.03, hgt, 0.02), o + Vector3(i * 0.85, hgt / 2.0, -half.y + 0.03), wood, false)
	city.box(Vector3(half.x * 2, 0.16, 0.16), o + Vector3(0, hgt - 0.09, 0), wood, false)
	if dorm != "red":
		_fine_bedroom(city, o, half, hgt, n, trim, dorm, wood, pale, linen, red, cover)
	# Bunk bed against the left wall.
	var bp := o + Vector3(-half.x + 0.6, 0, -0.5)
	for lv in (2 if dorm == "red" else 0):
		var y := 0.42 + lv * 1.25
		city.box(Vector3(0.98, 0.14, 2.05), bp + Vector3(0, y, 0), pale, false)
		city.box(Vector3(0.9, 0.14, 1.9), bp + Vector3(0, y + 0.14, 0), linen, false)
		city.box(Vector3(0.92, 0.1, 1.1), bp + Vector3(0, y + 0.23, 0.38), cover if lv == 0 else red, false)
		city.box(Vector3(0.5, 0.12, 0.34), bp + Vector3(0, y + 0.26, -0.72), linen, false)
	if dorm == "red":
		for c in [Vector2(-0.46, -1.0), Vector2(0.46, -1.0), Vector2(-0.46, 1.0), Vector2(0.46, 1.0)]:
			city.box(Vector3(0.08, 2.35, 0.08), bp + Vector3(c.x, 1.18, c.y), wood, false)
		for k in 4:
			city.box(Vector3(0.05, 0.05, 0.5), bp + Vector3(0.48, 0.75 + k * 0.3, 0.75), wood, false)
		_block(city, Vector3(1.05, 2.35, 2.1), bp + Vector3(0, 1.18, 0))
	# Desk under the window on the back wall, a chair, a lamp, cards laid out.
	var dp := o + Vector3(0.9, 0, -half.y + 0.42)
	city.box(Vector3(1.5, 0.06, 0.62), dp + Vector3(0, 0.76, 0), pale, false)
	for lx: float in [-0.7, 0.7]:
		city.box(Vector3(0.06, 0.74, 0.56), dp + Vector3(lx, 0.37, 0), wood, false)
	_block(city, Vector3(1.5, 0.8, 0.62), dp + Vector3(0, 0.4, 0))
	city.cyl(0.025, 0.025, 0.34, dp + Vector3(0.55, 0.96, -0.12), city.mat(Color(0.16, 0.16, 0.2), 0.5), null, 8)
	city.cyl(0.05, 0.13, 0.12, dp + Vector3(0.55, 1.16, -0.12), red, null, 10)
	_light(city, dp + Vector3(0.5, 1.2, 0.1), Color(1.0, 0.88, 0.62), 0.7, 3.0)
	for k in 5:
		var card := city.box(Vector3(0.13, 0.008, 0.19), dp + Vector3(-0.5 + k * 0.17, 0.8, 0.02 + (k % 2) * 0.05), city.mat(posters[(n + k) % posters.size()], 0.6), false)
		card.rotation.y = rng.randf_range(-0.3, 0.3)
	city.box(Vector3(0.42, 0.05, 0.42), dp + Vector3(0, 0.46, 0.62), wood, false)
	city.box(Vector3(0.42, 0.5, 0.05), dp + Vector3(0, 0.72, 0.82), wood, false)
	for c in [Vector2(-0.18, -0.18), Vector2(0.18, -0.18), Vector2(-0.18, 0.18), Vector2(0.18, 0.18)]:
		city.box(Vector3(0.04, 0.44, 0.04), dp + Vector3(c.x, 0.22, 0.62 + c.y), wood, false)
	# The window: frame, daylight, a cross bar, short red curtains.
	var wy := 1.75
	city.box(Vector3(1.5, 1.15, 0.06), o + Vector3(0.9, wy, -half.y + 0.03), wood, false)
	city.box(Vector3(1.32, 0.98, 0.03), o + Vector3(0.9, wy, -half.y + 0.07), city.glow_mat(Color(0.72, 0.88, 1.0), 1.1), false)
	city.box(Vector3(0.05, 0.98, 0.04), o + Vector3(0.9, wy, -half.y + 0.09), wood, false)
	city.box(Vector3(1.32, 0.05, 0.04), o + Vector3(0.9, wy, -half.y + 0.09), wood, false)
	for cs2: float in [-1.0, 1.0]:
		city.box(Vector3(0.28, 1.25, 0.05), o + Vector3(0.9 + cs2 * 0.85, wy, -half.y + 0.12), red, false)
	# Wardrobe on the right wall, a shelf of books and a trophy.
	var wp := o + Vector3(half.x - 0.38, 0, 0.9)
	city.box(Vector3(0.62, 2.0, 1.2), wp + Vector3(0, 1.0, 0), wood, false)
	city.box(Vector3(0.02, 1.8, 0.02), wp + Vector3(-0.32, 1.0, 0), pale, false)
	for hz: float in [-0.08, 0.08]:
		city.box(Vector3(0.03, 0.2, 0.03), wp + Vector3(-0.33, 1.05, hz), city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8), false)
	_block(city, Vector3(0.66, 2.0, 1.2), wp + Vector3(0, 1.0, 0))
	if dorm != "blue":
		city.box(Vector3(0.24, 0.04, 1.3), o + Vector3(half.x - 0.14, 1.7, -1.1), pale, false)
		for b in 6:
			var bh := 0.2 + 0.05 * ((b * 2 + n) % 3)
			city.box(Vector3(0.17, bh, 0.06), o + Vector3(half.x - 0.14, 1.72 + bh / 2.0, -1.62 + b * 0.09), city.mat(posters[(b + n) % posters.size()].darkened(0.2), 0.8), false)
		city.cyl(0.05, 0.03, 0.15, o + Vector3(half.x - 0.14, 1.8, -0.65), city.mat(Color(0.9, 0.74, 0.3), 0.3, 0.8), null, 10)
	# Low table and cushions in the middle, a rug under them.
	var t := o + Vector3(0.6, 0, 0.7)
	city.box(Vector3(1.9, 0.014, 1.3), t + Vector3(0, 0.008, 0), city.mat(trim.darkened(0.15), 0.95), false)
	city.box(Vector3(1.5, 0.016, 0.95), t + Vector3(0, 0.01, 0), city.mat(Color(0.86, 0.76, 0.6), 0.95), false)
	city.box(Vector3(1.0, 0.06, 0.6), t + Vector3(0, 0.34, 0), pale, false)
	for c in [Vector2(-0.44, -0.24), Vector2(0.44, -0.24), Vector2(-0.44, 0.24), Vector2(0.44, 0.24)]:
		city.box(Vector3(0.06, 0.32, 0.06), t + Vector3(c.x, 0.16, c.y), wood, false)
	_block(city, Vector3(1.0, 0.4, 0.6), t + Vector3(0, 0.2, 0))
	for c3 in [Vector3(-0.85, 0, 0), Vector3(0.85, 0, 0)]:
		city.box(Vector3(0.5, 0.1, 0.5), t + c3 + Vector3(0, 0.05, 0), red, false)
	for k in (0 if n == 11 else 4):
		var deck_card := city.box(Vector3(0.12, 0.006, 0.17), t + Vector3(-0.3 + k * 0.2, 0.376, rng.randf_range(-0.12, 0.12)), city.mat(posters[(k + n * 2) % posters.size()], 0.6), false)
		deck_card.rotation.y = rng.randf_range(-0.5, 0.5)
	city.box(Vector3(0.14, 0.09, 0.2), t + Vector3(0.36, 0.415, 0.1), city.mat(Color(0.5, 0.3, 0.16), 0.7), false)
	# Posters: two over the bed's wall side of the back wall, one by the wardrobe.
	for k in 2:
		city.box(Vector3(0.6, 0.85, 0.02), o + Vector3(-1.9 + k * 0.8, 1.95, -half.y + 0.05), city.mat(posters[(n + k) % posters.size()], 0.85), false)
	city.box(Vector3(0.02, 0.85, 0.6), o + Vector3(half.x - 0.02, 1.95, 2.0), city.mat(posters[(n + 2) % posters.size()], 0.85), false)
	var fan_room := dorm == "red" and n == 2
	_light(city, o + Vector3(0, hgt - 0.5, 0.3), Color(1.0, 0.86, 0.62), 1.6, 6.0)
	# (Under the fan in room 2 the bulb hangs below its hub, as a fan's light does.)
	_ball(city, o + Vector3(0, hgt - (0.56 if fan_room else 0.3), 0.3), 0.13, city.glow_mat(Color(1.0, 0.84, 0.55), 2.8))
	_room_promise(city, o, half, hgt, n, dorm, wood, pale, trim)


## What each room's card says is in it ("one very tired fan", "posters on every wall"...), in
## plain shapes: everything is out of the way of walking and has no collision of its own.
static func _room_promise(city: CityBuilder, o: Vector3, half: Vector2, hgt: float, n: int, dorm: String,
		wood: Material, pale: Material, trim: Color) -> void:
	var gilt := city.mat(Color(0.86, 0.7, 0.32), 0.3, 0.8)
	var paper := city.mat(Color(0.97, 0.96, 0.92), 0.9)
	var inks := [Color("ffd166"), Color("7dd3ff"), Color("ff8a8a"), Color("b79cff"), Color("8be0a4"), Color("f29f4b")]
	match [dorm, n]:
		["red", 2]:
			# Red room 2: the very tired ceiling fan, high in the middle of the room.
			var fan := TiredFan.new()
			fan.position = o + Vector3(0, hgt, 0.3)
			city.add_child(fan)
			var metal := city.mat(Color(0.32, 0.3, 0.28), 0.45, 0.6)
			city.cyl(0.018, 0.018, 0.3, Vector3(0, -0.15, 0), metal, fan, 8)
			city.cyl(0.07, 0.07, 0.04, Vector3(0, -0.02, 0), metal, fan, 12)
			city.cyl(0.12, 0.1, 0.12, Vector3(0, -0.36, 0), metal, fan, 14)
			var blade_wood := city.mat(Color(0.46, 0.3, 0.18), 0.75)
			for k in 4:
				var arm := Node3D.new()
				arm.rotation.y = k * TAU / 4.0
				arm.position = Vector3(0, -0.38, 0)
				fan.add_child(arm)
				city.box(Vector3(0.2, 0.025, 0.05), Vector3(0.16, 0, 0), metal, false, arm)
				var blade := city.box(Vector3(0.52, 0.016, 0.15), Vector3(0.48, -0.005, 0), blade_wood, false, arm)
				blade.rotation.x = 0.12          # (pitched, as fan blades are)
		["red", 3]:
			# Red room 3: posters on every wall (plain shapes: a color, a band, a circle).
			var spots: Array = [
				[Vector3(2.35, 1.95, -half.y + 0.05), 0.0], [Vector3(-2.15, 1.9, half.y - 0.05), PI],
				[Vector3(-1.35, 1.9, half.y - 0.05), PI], [Vector3(1.45, 1.9, half.y - 0.05), PI],
				[Vector3(2.25, 1.9, half.y - 0.05), PI], [Vector3(-half.x + 0.05, 1.9, 1.45), PI / 2.0],
				[Vector3(-half.x + 0.05, 1.9, 2.15), PI / 2.0], [Vector3(half.x - 0.05, 2.45, 0.9), -PI / 2.0],
			]
			for i in spots.size():
				var at: Vector3 = o + (spots[i][0] as Vector3)
				var holder := Node3D.new()
				holder.position = at
				holder.rotation.y = float(spots[i][1])
				city.add_child(holder)
				var tall := 0.42 if at.y > o.y + 2.3 else 0.78
				var col: Color = inks[(i + n) % inks.size()]
				city.box(Vector3(0.55, tall, 0.012), Vector3.ZERO, city.mat(col, 0.85), false, holder)
				city.box(Vector3(0.55, tall * 0.16, 0.014), Vector3(0, tall * 0.3, 0.002), city.mat(col.darkened(0.45), 0.85), false, holder)
				var dot := city.cyl(0.13 if tall > 0.5 else 0.08, 0.13 if tall > 0.5 else 0.08, 0.01, Vector3(0, -tall * 0.08, 0.008), city.mat(col.lightened(0.5), 0.8), holder, 18)
				dot.rotation.x = PI / 2.0
		["yel", 1]:
			# Yellow room 1: a study timetable taped to every surface.
			var sheets: Array = [
				[Vector3(-0.9, 1.6, -half.y + 0.05), 0.0], [Vector3(-0.5, 1.95, -half.y + 0.05), 0.0],
				[Vector3(half.x - 0.72, 1.4, 0.6), -PI / 2.0], [Vector3(half.x - 0.72, 1.4, 1.2), -PI / 2.0],
				[Vector3(-1.2, 1.5, half.y - 0.05), PI], [Vector3(0.2, 1.75, half.y - 0.05), PI],
				[Vector3(-half.x + 0.05, 1.6, 0.4), PI / 2.0],
			]
			for i in sheets.size():
				var holder := Node3D.new()
				holder.position = o + (sheets[i][0] as Vector3)
				holder.rotation.y = float(sheets[i][1])
				holder.rotation.z = (i % 3 - 1) * 0.04
				city.add_child(holder)
				city.box(Vector3(0.3, 0.42, 0.008), Vector3.ZERO, paper, false, holder)
				city.box(Vector3(0.3, 0.05, 0.01), Vector3(0, 0.17, 0.001), city.mat(inks[i % inks.size()], 0.8), false, holder)
				for r in 5:
					city.box(Vector3(0.26, 0.006, 0.01), Vector3(0, 0.11 - r * 0.06, 0.002), city.mat(Color(0.55, 0.6, 0.7), 0.8), false, holder)
				city.box(Vector3(0.006, 0.3, 0.01), Vector3(-0.05, -0.02, 0.002), city.mat(Color(0.55, 0.6, 0.7), 0.8), false, holder)
			# And one lying on the desk.
			city.box(Vector3(0.3, 0.004, 0.42), o + Vector3(0.2, 0.795, -half.y + 0.5), paper, false)
		["yel", 2]:
			# Yellow room 2: herbs growing on the windowsill.
			city.box(Vector3(1.5, 0.04, 0.2), o + Vector3(0.9, 1.16, -half.y + 0.16), pale, false)
			for k in 3:
				var pot := o + Vector3(0.45 + k * 0.45, 1.18, -half.y + 0.16)
				city.cyl(0.07, 0.055, 0.11, pot + Vector3(0, 0.055, 0), city.mat(Color(0.7, 0.4, 0.26), 0.9), null, 10)
				for l in 4:
					var leaf := _ball(city, pot + Vector3(cos(l * 1.6 + k) * 0.04, 0.16 + (l % 2) * 0.05, sin(l * 1.6 + k) * 0.04), 0.05,
							city.mat(Color(0.22, 0.55, 0.25).lightened(0.08 * k), 0.95))
					leaf.scale = Vector3(0.8, 1.3, 0.8)
		["yel", 3]:
			# Yellow room 3: trophies from three quiz bowls, on top of the wardrobe.
			for k in 3:
				var tp := o + Vector3(half.x - 0.38, 2.0, 0.55 + k * 0.35)
				city.box(Vector3(0.14, 0.06, 0.14), tp + Vector3(0, 0.03, 0), wood, false)
				city.cyl(0.02, 0.03, 0.1, tp + Vector3(0, 0.11, 0), gilt, null, 8)
				city.cyl(0.08 - k * 0.01, 0.03, 0.14 + k * 0.03, tp + Vector3(0, 0.23 + k * 0.015, 0), gilt, null, 12)
		["blue", 1]:
			# Blue room 1: a suite with its own trophy shelf, on the left wall past the bed.
			var sp := o + Vector3(-half.x + 0.2, 1.55, 0.5)
			city.box(Vector3(0.34, 0.05, 1.5), sp, wood, false)
			city.box(Vector3(0.34, 0.05, 1.5), sp + Vector3(0, 0.5, 0), wood, false)
			for k in 4:
				for lv in 2:
					var tp := sp + Vector3(0, 0.025 + lv * 0.5, -0.55 + k * 0.37)
					city.cyl(0.04, 0.05, 0.05, tp + Vector3(0, 0.025, 0), gilt, null, 8)
					city.cyl(0.07, 0.025, 0.13 + ((k + lv) % 2) * 0.05, tp + Vector3(0, 0.13, 0), gilt if (k + lv) % 3 != 0 else city.mat(Color(0.8, 0.82, 0.86), 0.3, 0.8), null, 12)
		["blue", 2]:
			# Blue room 2: silk curtains to the floor and a very large mirror.
			var silk := city.mat(trim.lightened(0.35), 0.25, 0.1)
			for sx: float in [-1.0, 1.0]:
				city.box(Vector3(0.42, hgt - 0.35, 0.05), o + Vector3(0.9 + sx * 1.0, (hgt - 0.35) / 2.0, -half.y + 0.16), silk, false)
			city.box(Vector3(2.6, 0.12, 0.08), o + Vector3(0.9, hgt - 0.3, -half.y + 0.16), gilt, false)
			var mp := o + Vector3(-half.x + 0.06, 0, 0.7)
			city.box(Vector3(0.06, 2.4, 1.25), mp + Vector3(0, 1.3, 0), gilt, false)
			city.box(Vector3(0.03, 2.22, 1.08), mp + Vector3(0.03, 1.3, 0), city.mat(Color(0.78, 0.86, 0.92), 0.04, 0.9), false)
		["blue", 3]:
			# Blue room 3: a chess set mid-game on the low table by the window.
			var cb := o + Vector3(0.45, 0.375, 0.7)
			city.box(Vector3(0.42, 0.02, 0.42), cb, wood, false)
			var light_sq := city.mat(Color(0.93, 0.9, 0.82), 0.6)
			var dark_sq := city.mat(Color(0.28, 0.2, 0.14), 0.6)
			for r in 8:
				for c in 8:
					if (r + c) % 2 == 0:
						continue
					city.box(Vector3(0.045, 0.004, 0.045), cb + Vector3(-0.1575 + c * 0.045, 0.012, -0.1575 + r * 0.045), dark_sq, false)
			city.box(Vector3(0.36, 0.002, 0.36), cb + Vector3(0, 0.0105, 0), light_sq, false)
			# A game in the middle: a few pieces each, some taken and set aside.
			var white := city.mat(Color(0.95, 0.94, 0.9), 0.4)
			var black := city.mat(Color(0.12, 0.1, 0.1), 0.4)
			var pieces := [[1, 1, 0], [2, 3, 0], [4, 4, 0], [6, 2, 0], [5, 6, 0], [3, 1, 1], [5, 5, 1], [2, 6, 1], [6, 6, 1], [0, 7, 1], [4, 2, 1]]
			for pc in pieces:
				var at := cb + Vector3(-0.1575 + int(pc[0]) * 0.045, 0.04, -0.1575 + int(pc[1]) * 0.045)
				city.cyl(0.012, 0.016, 0.05 + (int(pc[0]) % 3) * 0.012, at, white if int(pc[2]) == 0 else black, null, 8)
			for k in 3:
				city.cyl(0.012, 0.016, 0.05, cb + Vector3(0.26, 0.04, -0.12 + k * 0.05), black if k < 2 else white, null, 8)


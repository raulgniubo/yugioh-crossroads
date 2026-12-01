extends Node3D
## The New Domino Highway ring: one loop from Satellite through a tunnel, over the bay bridge
## and past the Tops, with exits down to both cities. Hit boost strips and jump ramps, grab Star
## Chips, dodge the haulers, pull alongside a rider for a Turbo Duel, or line up at the start flag
## and race everyone for a lap.
##
## (0.93.0) The ring is a real road now (RideCircuit, RideWorld) and a runner is ridden (RideBike):
## it leans to turn, has gears, brakes for the corners, slides, and the others race (RideAI). Where
## everything is was always kept as meters along the ring and meters across it, so the events, the
## Grand Prix, the garage and the duels are the ones that were here: what changed is the riding.

static var SAVE := Saves.u("turbo.cfg")
const LANE := 4.0
const LAP := 2600.0
## Stretches of the ring: [from, to, scenery, name].
const ZONES := [[0.0, 500.0, "satellite", "Satellite Flats"], [500.0, 800.0, "tunnel", "Old Harbor Tunnel"],
	[800.0, 1500.0, "bridge", "Daedalus Bay Bridge"], [1500.0, 2300.0, "tops", "The Tops Skyway"], [2300.0, 2600.0, "tunnel", "Ring Tunnel"]]
const EXITS := [{"s": 250.0, "to": "satellite", "name": "Satellite"}, {"s": 1640.0, "to": "newdomino", "name": "New Domino City"}]
const RAMPS := [1200.0, 1420.0, 2520.0]
const RIVALS := [
	{"key": "crow", "deck": "crow", "difficulty": 1, "pace": 30.0, "race": 39.0, "line": "Delivery run can wait. Let's ride!"},
	{"key": "akiza", "deck": "akiza", "difficulty": 1, "pace": 34.0, "race": 41.0, "line": "Keep up, if you can."},
	{"key": "kalin", "deck": "kalin", "difficulty": 2, "pace": 38.0, "race": 43.0, "line": "A duel at full speed. Now that is satisfying."},
	{"key": "yusei", "deck": "yusei", "difficulty": 2, "pace": 42.0, "race": 45.5, "line": "Speed World 2, set on! Let's rev it up!"},
	{"key": "trudge", "deck": "trudge", "difficulty": 1, "pace": 33.0, "race": 40.0, "line": "Sector Security! Pull over! ...After this duel."},
	{"key": "sherry", "deck": "sherry", "difficulty": 2, "pace": 40.0, "race": 44.0, "line": "Keep your eyes on the road. I will be gone before you blink."},
	{"key": "dragan", "deck": "dragan", "difficulty": 2, "pace": 39.0, "race": 43.5, "line": "Full throttle! Thunder rides with me!"},
	{"key": "broder", "deck": "broder", "difficulty": 2, "pace": 41.0, "race": 44.5, "line": "Catch me if you can. You cannot."},
	{"key": "halldor", "deck": "halldor", "difficulty": 3, "pace": 45.0, "race": 46.5, "line": "The road is long and cold. Ride it with honor."},
	{"key": "jack", "deck": "jack", "difficulty": 3, "pace": 47.0, "race": 47.0, "line": "The King rides alone. Prove you belong on my road!"},
]

var track: RideWorld
var _cam: Camera3D
var _me := RideBike.new()       # your runner
var _audio: RideAudio
var _turbo := 0.0              # 0 to 100: what a boost is spent from (slides, slipstreams and near misses fill it)
var _key_x := 0.0              # the bars as the keys give them, eased in
var _last := {}                # where you were after the last step (to notice being put somewhere else)
var _cam_at := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_back := 5.6            # (0.94.0) the camera's own eased state: how far back, which way from, where across, how high, its roll
var _cam_dir := Vector3.RIGHT
var _cam_d := 0.0
var _cam_y := 0.0
var _cam_roll := 0.0
var _mark_from := Vector3.INF
var _shake := 0.0
var _map: Control
var _boost_held := false
var _s := 0.0                 # where on the ring the player is
var _z := 0.0                 # the player's place across the road
var _vz := 0.0
var _y := 0.0                 # height off the road (ramps)
var _vy := 0.0
var _speed := 28.0
var _boost := 0.0
var _stun := 0.0
var _dist := 0.0
var _riders: Array = []       # {info, x, z, lane_t, index, tag, race_d}
var _things: Array = []       # {kind, node, x, z}
var _fixed: Array = []        # ring furniture at a set place: {s, node, kind}
var _beaten := {}
var _chips := 0
var _best := 0.0
var _wins := 0
var _near := -1
var _exit := -1
var _ui: CanvasLayer
var _prompt: Label
var _info: Label
var _zone_l: Label
var _big: Label
var _gauge: Control
var _radar: Control
var _paused := false
var _t := 0.0
var _rng := RandomNumberGenerator.new()
# race
var _blur: SpeedBlur
var _combo := 0               # boost pads chained without a gap
var _combo_t := 0.0
var _lines: SpeedLines
var _pop_l: Label
var _draft := 0.0             # seconds spent tucked in behind another rider
var _flame: MeshInstance3D
var _test_on := false         # --ride-test: an autopilot rides a race lap, then takes an exit
var _test_z := 0.0
var _race := ""               # "", "count", "on", "done"
var _mode := "circuit"        # which event is being raced: circuit, sprint, elim, trial
var _race_len := LAP
var _elim_t := 0.0            # elimination: seconds until the last rider is put out
var _medals := {}             # time trial medals already paid: {"bronze": true, ...}
var _trial_best := 0.0
var _ghost := PackedFloat32Array()        # your best time-trial lap: distance and lane, ten times a second
var _ghost_rec := PackedFloat32Array()
var _ghost_node: Node3D
var _mom := 0.0               # Momentum, 0 to 100: how well you have been riding
var _mom_ui: Control
var _events_best := {}        # best place per event
var _race_d := 0.0
var _race_t := 0.0
var _count := 0.0
var _eye := ""                # dev: --ride-eye, a fixed camera offset for a picture
var _env: Environment
var _tuck_test := "--ride-tuck" in OS.get_cmdline_user_args()      # dev: always tucked in, for a picture


func _ready() -> void:
	_rng.randomize()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		_beaten = cfg.get_value("turbo", "beaten", {})
		_chips = int(cfg.get_value("turbo", "chips", 0))
		_best = float(cfg.get_value("turbo", "best", 0.0))
		_wins = int(cfg.get_value("turbo", "wins", 0))
		_medals = cfg.get_value("turbo", "medals", {})
		_trial_best = float(cfg.get_value("turbo", "trial_best", 0.0))
		_ghost = cfg.get_value("turbo", "ghost", PackedFloat32Array())
		_events_best = cfg.get_value("turbo", "events_best", {})
		if int(cfg.get_value("turbo", "ring", 1)) < 2:
			# (0.93.0) Times and the ghost from the straight road mean nothing on the real one.
			_best = 0.0
			_trial_best = 0.0
			_ghost = PackedFloat32Array()
			_medals = {}
		for tk in RideBike.tune.keys():
			RideBike.tune[tk] = float(cfg.get_value("handling", tk, RideBike.tune[tk]))
	_mom = float(Router.roam.get("ride_mom", 0.0))
	TurboGarage.load_data()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--garage-set="):
			# Dev, e.g. --garage-set=paint:3,trail:5,mark:1,frame:1
			for kv in a.trim_prefix("--garage-set=").split(","):
				TurboGarage.data[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
	# Where you come onto the ring.
	var from := str(Router.roam.get("ride_from", ""))
	_s = float(Router.roam.get("ride_s", {"satellite": 262.0, "newdomino": 1652.0}.get(from, 40.0)))
	_speed = 30.0
	Router.roam["ride_from"] = ""
	if from != "":
		Router.roam["ride_gate"] = false     # (came on from a city's ramp, not from the Turbo screen)
	var came_back := false
	if Router.story_result != "" and str(Router.roam.get("turbo_rival", "")) != "":
		var who := str(Router.roam["turbo_rival"])
		var prize := 0
		if Router.story_result == "won":
			_beaten[who] = true
			_save()
			prize = _speed_prize()      # (0.94.0) a rider you beat hands over a Speed Spell
		came_back = true
		var nm := str(Characters.get_char(who).get("short", who))
		if prize != 0:
			Router.toast.call_deferred(Loc.t("You beat %s!   New Speed Spell: %s") % [nm, _speed_name(prize)], 4.5)
		else:
			Router.toast.call_deferred((Loc.t("You beat %s!") % nm) if Router.story_result == "won" else (Loc.t("%s wins this time. Try again!") % nm))
		Router.story_result = ""
		Router.roam["turbo_rival"] = ""
	_build_world()
	_build_ui()
	# Back from a Grand Prix duel: settle the round and show the bracket.
	Tournament.load_data()
	if str(Router.roam.get("tourney", "")) == "turbo" and Router.story_result != "":
		var gp_won := Router.story_result == "won"
		Router.story_result = ""
		Router.roam["tourney"] = ""
		came_back = true
		var res := Tournament.resolve("turbo", gp_won)
		print("GP back won=", gp_won, " stage=", Tournament.st("turbo")["stage"], " next=", Tournament.my_match("turbo").get("name", "-"))
		_gp_panel.call_deferred(res)
	Router.when_shown(func():
		if is_inside_tree():
			Music.play("turbo")
			Sfx.ambience(""))        # (0.93.0) the engine and the wind are RideAudio's now
	Pad.walk_mode = true
	Pad.hint("RT  throttle     LT  brake     RB  slide     LB  turbo     X  race events     Back  garage     R3  handling")
	if "--ride-test" in OS.get_cmdline_user_args():
		_self_test.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ride-at="):
			# Dev: start at this point of the lap with the throttle held, for a picture of a zone.
			_s = float(a.trim_prefix("--ride-at="))
			_apply_zone()
			_dev_throttle = true
	for a in OS.get_cmdline_user_args():
		# Dev: straight into the garage, the events board or an event, for a picture.
		if a == "--garage":
			get_tree().create_timer(2.0).timeout.connect(_garage_panel)
		elif a == "--events":
			get_tree().create_timer(2.0).timeout.connect(_events_panel)
		elif a == "--handling":
			get_tree().create_timer(2.0).timeout.connect(_handling_panel)
		elif a == "--corner-test":
			# Dev (0.74.1): race the first rival to the first corner, the autopilot riding.
			_test_on = true
			get_tree().create_timer(2.0).timeout.connect(func():
				_near = 0
				_challenge())
		elif a == "--ride-auto":
			_test_on = true          # dev: the autopilot rides, at the game's own speed (for pictures)
		elif a == "--race-test":
			_test_on = true
			Engine.time_scale = 8.0
		elif a.begins_with("--race="):
			get_tree().create_timer(1.0).timeout.connect(_start_race.bind(a.trim_prefix("--race=")))
		elif a.begins_with("--momentum="):
			_mom = float(a.trim_prefix("--momentum="))
		elif a == "--no-ui":
			# Dev: a clean picture of the road (the Turbo screen's backdrop): no HUD, no toasts.
			get_tree().create_timer(0.3).timeout.connect(func():
				for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
					(layer as CanvasLayer).visible = false)
		elif a.begins_with("--ride-eye="):
			# Dev: hold the camera at an offset from your runner (x ahead, y up, z across), looking at it.
			_eye = a.trim_prefix("--ride-eye=")
	if "--traffic-show" in OS.get_cmdline_user_args():
		# Dev: the four kinds of traffic lined up ahead, keeping pace, for a picture.
		for k in TRAFFIC.size():
			var tn := Node3D.new()
			var tsize := _vehicle(tn, TRAFFIC[k])
			add_child(tn)
			_things.append({"kind": "hauler", "node": tn, "x": 7.0 + k * 10.0, "s": fposmod(_s + 7.0 + k * 10.0, LAP), "z": LANE * (1.0 if k % 2 == 0 else -1.0), "hx": tsize.x / 2.0, "hz": 0.1, "v": 46.0, "pin": true})
	if "--gp" in OS.get_cmdline_user_args() and not came_back:
		_test_on = true
		Engine.time_scale = 8.0
		Tournament.register("turbo")
		Tournament.start_finals("turbo")
		_gp = true
		_start_race.call_deferred()
	elif "--gp" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(get_tree().quit)
	# From the Turbo screen: straight to the thing picked there (an event at the line, the Grand
	# Prix, the garage, or a rider just up the road).
	var go := str(Router.roam.get("ride_go", ""))
	Router.roam["ride_go"] = ""
	if go != "" and not came_back:
		_ride_go.call_deferred(go)
	elif not came_back:
		# (0.93.0) The first thing said is how it rides now; the duel and the exits have their own prompts.
		if Pad.connected:
			Router.toast.call_deferred(Loc.t("Slide through the bends: hold RB, let go for a burst. LB spends your turbo. Pull alongside a rider and press A to duel."), 4.5)
		else:
			Router.toast.call_deferred(Loc.t("Slide through the bends: hold Space, let go for a burst. Shift spends your turbo. Pull alongside a rider and press E to duel."), 4.5)


## What the Turbo screen asked for: "race:<event>", "gp", "garage" or "rider:<key>".
func _ride_go(go: String) -> void:
	await get_tree().create_timer(0.8).timeout
	print("RIDE GO ", go)
	if go.begins_with("race:"):
		var id := go.trim_prefix("race:")
		if EVENTS.has(id):
			Router.toast(Loc.t("%s: get ready at the line.") % Loc.t(str(EVENTS[id]["name"])))
			_start_race(id)
	elif go == "gp":
		_s = 0.0
		_gp_key()
	elif go == "garage":
		_garage_panel()
	elif go.begins_with("rider:"):
		var key := go.trim_prefix("rider:")
		for r in _riders:
			if str(r["info"]["key"]) == key:
				# Put them a little way up the road in your lane, riding easy, so you can catch them.
				r["x"] = 26.0
				r["z"] = _z
				var nm := str(Characters.get_char(key).get("name", key))
				Router.toast(Loc.t("%s is just up the road. Pull alongside and press E for a Turbo Duel.") % nm)
				print("RIDE GO rider placed ", key, " lane ", snappedf(_z, 0.1))
				break


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE)             # the garage keeps its things in the same file
	cfg.set_value("turbo", "medals", _medals)
	cfg.set_value("turbo", "trial_best", _trial_best)
	cfg.set_value("turbo", "ghost", _ghost)
	cfg.set_value("turbo", "events_best", _events_best)
	cfg.set_value("turbo", "beaten", _beaten)
	cfg.set_value("turbo", "chips", _chips)
	cfg.set_value("turbo", "best", _best)
	cfg.set_value("turbo", "wins", _wins)
	cfg.set_value("turbo", "ring", 2)
	for tk in RideBike.tune.keys():
		cfg.set_value("handling", tk, RideBike.tune[tk])
	cfg.save(SAVE)


func _build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	_env = env
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("03040a")
	sm.sky_horizon_color = Color("5a2f66")
	sm.ground_bottom_color = Color("020308")
	sm.ground_horizon_color = Color("2a1840")
	sm.sky_curve = 0.09
	sm.sky_energy_multiplier = 1.4
	# Stars: a few thousand points, made once.
	var stars := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	stars.fill(Color(0, 0, 0, 0))
	var srng := RandomNumberGenerator.new()
	srng.seed = 404
	for k in 2600:
		var sy := int(pow(srng.randf(), 1.4) * 500.0)
		var b := srng.randf_range(0.35, 1.0)
		stars.set_pixel(srng.randi() % 2048, sy, Color(b, b, minf(1.0, b * 1.1), b))
	sm.sky_cover = ImageTexture.create_from_image(stars)
	sm.sky_cover_modulate = Color(1, 1, 1, 1)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color("140c22")
	env.fog_density = 0.0022
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.7, 0.78, 1.0)
	moon.light_energy = 0.7
	moon.rotation_degrees = Vector3(-50, 40, 0)
	add_child(moon)
	RideAudio.prepare()
	track = RideWorld.new()
	add_child(track)
	track.accent = Color("ff8a3a")
	track.accent2 = Color("2de2e6")
	track.build_ring()
	track.trail_scale = 0.4        # the camera sits close behind: a long trail would fill the picture
	track.add_rider(0, "player", Vector3.ZERO, TurboGarage.paint(Profile.color()), _my_look())
	_me.s = fposmod(_s, LAP)
	_me.v = 30.0
	_me.top = 46.0 + TurboGarage.top_bonus()
	_me.grip = TurboGarage.grip()
	_me.crash_k = TurboGarage.crash()
	_audio = RideAudio.new()
	add_child(_audio)
	var i := 1
	for r in RIVALS:
		var info: Dictionary = r
		var col: Color = Characters.get_char(str(info["key"])).get("color", Color.WHITE)
		# (each on a runner of their own: the Security officer on the patrol frame)
		track.add_rider(i, str(info["key"]), Vector3.ZERO, col, {"frame": 5 if str(info["key"]) == "trudge" else [2, 7, 3, 0, 5, 4, 6, 1, 3, 2][(i - 1) % 10]})
		track.engine_on(i, 0.78 + 0.07 * float(i), -5.0)      # (0.74.1) you hear them come up and go past
		var tag := Label3D.new()
		tag.font_size = 44
		tag.pixel_size = 0.006
		tag.outline_size = 12
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.5, 0)
		track.rider_node(i).add_child(tag)
		var bk := RideBike.new()
		bk.help = 0.0
		bk.v = float(info["pace"])
		var ai := RideAI.new()
		ai.setup(100 + i, [0.74, 0.74, 0.84, 0.93][clampi(int(info["difficulty"]), 0, 3)], LANE * float((i % 5) - 2) * 0.8)
		ai.nerve = [0.2, 0.2, 0.5, 0.85][clampi(int(info["difficulty"]), 0, 3)]
		_riders.append({"info": info, "x": 60.0 + 190.0 * i, "z": LANE * float((i % 5) - 2) * 0.8, "lane_t": _rng.randf() * 6.0, "index": i, "tag": tag, "race_d": 0.0, "bike": bk, "ai": ai})
		i += 1
	_refresh_tags()
	for k in 7:
		_spawn_thing(60.0 + k * 45.0)
	_build_fixed()
	PerfPass.settle(self)      # no two surfaces left lying on top of each other (flicker)
	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.far = 1700.0
	add_child(_cam)
	_cam.current = true
	track.cam = _cam
	_apply_zone()
	track.place_bike(0, _me, 1.0)
	_place_camera(1.0)
	# (0.74.0) The hour and the weather: picked once when you come onto the highway and kept
	# while you go in and out of duels on it.
	var w: Dictionary = Router.roam.get("ride_weather", {})
	if w.is_empty():
		w = {"mood": ["dusk", "dusk", "night", "dawn"][_rng.randi() % 4], "rain": _rng.randf() < 0.3}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="):
			w = {"mood": a.trim_prefix("--weather=").get_slice(",", 0), "rain": "rain" in a}
	Router.roam["ride_weather"] = w
	track.set_weather(str(w["mood"]), bool(w["rain"]), _cam)
	_me.wet = 0.86 if bool(w["rain"]) else 1.0
	for r in _riders:
		(r["bike"] as RideBike).wet = _me.wet
	if bool(w["rain"]):
		_env.fog_density = 0.0045
		_env.fog_light_color = Color("1a1c26")
	elif str(w["mood"]) == "dawn":
		_env.fog_light_color = Color("3a3650")
		_env.ambient_light_energy = 0.75


func _refresh_tags() -> void:
	for r in _riders:
		var key := str(r["info"]["key"])
		var short := str(Characters.get_char(key).get("short", key))
		(r["tag"] as Label3D).text = ("✓ " if _beaten.has(key) else "⚔ ") + short
		(r["tag"] as Label3D).modulate = Color("5affa0") if _beaten.has(key) else Color("ffd166")


## Ring furniture that sits at one place on the loop: the start gantry, exit signs and lanes, ramps.
func _build_fixed() -> void:
	# Start and finish line.
	var start := Node3D.new()
	track._box(start, Vector3(1.0, 9.5, 1.0), Vector3(0, 4.75, -12.2), track._solid(Color(0.85, 0.87, 0.9)))
	track._box(start, Vector3(1.0, 9.5, 1.0), Vector3(0, 4.75, 12.2), track._solid(Color(0.85, 0.87, 0.9)))
	track._box(start, Vector3(1.2, 2.2, 25.4), Vector3(0, 8.6, 0), track._solid(Color(0.08, 0.09, 0.12)))
	for k in 12:
		track._box(start, Vector3(0.1, 1.0, 1.0), Vector3(-0.66, 8.6 + (0.5 if k % 2 == 0 else -0.5), -11.5 + k * 2.09), track._glow(Color.WHITE, 2.0))
	for k in 20:
		track._box(start, Vector3(1.0, 0.02, 1.0), Vector3((0.5 if k % 2 == 0 else -0.5), 0.04, -9.5 + k * 1.0), track._glow(Color.WHITE, 0.9))
	var sl := Label3D.new()
	sl.text = "START  ·  FINISH"
	sl.font_size = 150
	sl.pixel_size = 0.012
	sl.modulate = Color("ffd166")
	sl.position = Vector3(-0.8, 10.6, 0)
	sl.rotation.y = -PI / 2
	start.add_child(sl)
	add_child(start)
	track.put(start, 0.0)
	_fixed.append({"s": 0.0, "node": start, "kind": "start"})
	# Where a Sprint ends: a light gate that only stands while one is being ridden.
	var gate := Node3D.new()
	for sz: float in [-1.0, 1.0]:
		track._box(gate, Vector3(0.6, 8.0, 0.6), Vector3(0, 4.0, sz * 12.2), track._solid(Color(0.1, 0.11, 0.15)))
		track._box(gate, Vector3(0.14, 7.6, 0.14), Vector3(-0.4, 4.0, sz * 11.8), track._glow(Color("5aff90"), 4.0))
	track._box(gate, Vector3(0.6, 1.6, 25.0), Vector3(0, 8.2, 0), track._solid(Color(0.06, 0.07, 0.1)))
	track._box(gate, Vector3(0.12, 0.14, 24.0), Vector3(-0.4, 7.3, 0), track._glow(Color("5aff90"), 4.5))
	for k in 20:
		track._box(gate, Vector3(1.0, 0.02, 1.0), Vector3((0.5 if k % 2 == 0 else -0.5), 0.04, -9.5 + k * 1.0), track._glow(Color.WHITE, 0.9))
	var gl := Label3D.new()
	gl.text = "SPRINT  ·  FINISH"
	gl.font_size = 130
	gl.pixel_size = 0.011
	gl.modulate = Color("5aff90")
	gl.position = Vector3(-0.4, 8.2, 0)
	gl.rotation.y = -PI / 2
	gate.add_child(gl)
	add_child(gate)
	track.put(gate, SPRINT_LEN)
	_fixed.append({"s": SPRINT_LEN, "node": gate, "kind": "sprint"})
	for e in EXITS:
		var ex := Node3D.new()
		track._box(ex, Vector3(0.8, 8.4, 0.8), Vector3(0, 4.2, 12.2), track._solid(Color(0.1, 0.11, 0.15)))
		track._box(ex, Vector3(0.6, 0.6, 10.0), Vector3(0, 8.2, 7.6), track._solid(Color(0.1, 0.11, 0.15)))
		track._box(ex, Vector3(0.2, 2.6, 9.0), Vector3(-0.3, 6.6, 8.0), track._glow(Color(0.1, 0.5, 0.25), 1.2))
		var el := Label3D.new()
		el.text = "EXIT  ▶\n" + str(e["name"]).to_upper()
		el.font_size = 110
		el.pixel_size = 0.011
		el.modulate = Color.WHITE
		el.position = Vector3(-0.5, 6.6, 8.0)
		el.rotation.y = -PI / 2
		ex.add_child(el)
		# The exit lane: green arrows painted along the right edge for the whole window.
		for k in 10:
			var arrow := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(2.0, 2.4, 0.04)
			arrow.mesh = pm
			arrow.rotation = Vector3(-PI / 2.0, 0, -PI / 2.0)
			arrow.position = Vector3(-54.0 + k * 12.0, 0.03, LANE * 2.2)
			arrow.material_override = track._glow(Color("5aff90"), 2.4)
			ex.add_child(arrow)
		add_child(ex)
		track.put(ex, float(e["s"]))
		_fixed.append({"s": float(e["s"]), "node": ex, "kind": "exit"})
	for rs in RAMPS:
		var ramp := Node3D.new()
		var wedge := MeshInstance3D.new()
		var pm2 := PrismMesh.new()
		pm2.size = Vector3(7.0, 1.5, 8.0)
		pm2.left_to_right = 1.0
		wedge.mesh = pm2
		wedge.position = Vector3(0, 0.75, 0)
		wedge.material_override = track._solid(Color(0.16, 0.17, 0.22))
		ramp.add_child(wedge)
		for k in 3:
			track._box(ramp, Vector3(0.3, 0.03, 7.6), Vector3(-2.4 + k * 2.0, 0.3 + k * 0.42, 0), track._glow(Color("ffd23a"), 3.0)).rotation.z = 0.21
		add_child(ramp)
		track.put(ramp, float(rs))
		_fixed.append({"s": float(rs), "node": ramp, "kind": "ramp"})


## What else is on the highway. `len` is how long it stands on the road, `v` how fast it goes.
const TRAFFIC := [
	{"file": "truck", "len": 11.0, "v": 14.0},
	{"file": "bus", "len": 10.5, "v": 16.0},
	{"file": "van", "len": 4.7, "v": 19.0},
	{"file": "car", "len": 4.4, "v": 22.0},
]
static var _traffic_ps := {}


## One vehicle, standing on the road with its nose down the way you ride. Returns its size.
func _vehicle(node: Node3D, pick: Dictionary) -> Vector3:
	var file := str(pick["file"])
	if not _traffic_ps.has(file):
		TexFit.before("res://assets/models/vehicles/traffic_%s.glb" % file)
		_traffic_ps[file] = load("res://assets/models/vehicles/traffic_%s.glb" % file)
	var want := float(pick["len"])
	var size := Vector3(want, 2.6, 2.2)
	var ps = _traffic_ps[file]
	if ps is PackedScene:
		var model: Node3D = ps.instantiate()
		node.add_child(model)
		var box := track._aabb(model, Transform3D())
		var k := want / maxf(0.01, box.size.x)
		model.scale = Vector3.ONE * k
		model.rotation.y = TRAFFIC_TURN
		model.position = Vector3(-box.get_center().x * k * cos(TRAFFIC_TURN), -box.position.y * k, box.get_center().z * k)
		size = box.size * k
		# (0.74.0) Not every car on the road is the same white one: a coat of paint each, and a
		# slightly different size. (An overlay, so the model and its texture stay shared.)
		var paint: Color = CAR_PAINTS[_rng.randi() % CAR_PAINTS.size()]
		if paint.a > 0.0:
			var coat := StandardMaterial3D.new()
			coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			coat.albedo_color = paint
			coat.metallic = 0.7
			coat.roughness = 0.3
			for mi in model.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_overlay = coat
		model.scale *= _rng.randf_range(0.94, 1.06)
	else:
		track._box(node, size, Vector3(0, size.y / 2.0, 0), track._solid(Color(0.3, 0.32, 0.36)))
	# Tail lights you can read from far back, their glow on the road, and headlights ahead.
	for sz: float in [-1.0, 1.0]:
		track._box(node, Vector3(0.06, 0.16, size.z * 0.2), Vector3(-size.x / 2.0 - 0.02, size.y * 0.3, sz * size.z * 0.33), track._glow(Color("ff2a2a"), 4.5))
		track._box(node, Vector3(0.06, 0.14, size.z * 0.16), Vector3(size.x / 2.0 + 0.02, size.y * 0.26, sz * size.z * 0.33), track._glow(Color(1.0, 0.96, 0.85), 4.0))
	var pool := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(5.0, size.z + 1.2)
	pool.mesh = qm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_color = Color(1.0, 0.12, 0.1, 0.28)
	pm.albedo_texture = track._puff()
	pool.material_override = pm
	pool.rotation.x = -PI / 2.0
	pool.position = Vector3(-size.x / 2.0 - 1.8, 0.04, 0)
	node.add_child(pool)
	var tail := OmniLight3D.new()
	tail.light_color = Color(1.0, 0.25, 0.2)
	tail.light_energy = 1.6
	tail.omni_range = 5.0
	tail.position = Vector3(-size.x / 2.0 - 0.8, 0.9, 0)
	node.add_child(tail)
	return size


const TRAFFIC_TURN := PI      # the models are built nose toward -X
const CAR_PAINTS := [Color(0, 0, 0, 0), Color(0.08, 0.09, 0.11, 0.62), Color(0.55, 0.06, 0.07, 0.5), Color(0.06, 0.2, 0.5, 0.5),
	Color(0.6, 0.6, 0.62, 0.4), Color(0.75, 0.5, 0.08, 0.45), Color(0.05, 0.3, 0.22, 0.5), Color(0.3, 0.06, 0.32, 0.45)]


## Things on the road: boost strips, Star Chips and slow cargo haulers.
func _spawn_thing(x: float) -> void:
	var roll := _rng.randf()
	var kind := "boost" if roll < 0.35 else ("chip" if roll < 0.75 else "hauler")
	if _race in ["count", "on"] and kind == "chip":
		kind = "boost"
	var z := LANE * float(_rng.randi_range(-2, 2))
	var node := Node3D.new()
	match kind:
		"boost":
			for k in 3:
				var mi := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(2.4, 2.0, 0.04)
				mi.mesh = pm
				mi.rotation = Vector3(-PI / 2.0, 0, -PI / 2.0)
				mi.position = Vector3(k * 2.2, 0.03, 0)
				mi.material_override = track._glow(Color("5affd0"), 3.0)
				node.add_child(mi)
		"chip":
			var mi2 := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.34
			tm.outer_radius = 0.5
			mi2.mesh = tm
			mi2.rotation.z = PI / 2.0
			mi2.position.y = 1.1
			mi2.material_override = track._glow(Color("ffd23a"), 3.5)
			node.add_child(mi2)
		"hauler":
			var pick: Dictionary = TRAFFIC[_rng.randi() % TRAFFIC.size()]
			if "--traffic=" in " ".join(OS.get_cmdline_user_args()):
				for a in OS.get_cmdline_user_args():
					if a.begins_with("--traffic="):
						pick = TRAFFIC[int(a.trim_prefix("--traffic=")) % TRAFFIC.size()]
			var size := _vehicle(node, pick)
			add_child(node)
			_things.append({"kind": kind, "node": node, "x": x, "s": fposmod(_s + x, LAP), "z": z, "hx": size.x / 2.0 + 0.9, "hz": size.z / 2.0 + 0.55, "v": float(pick["v"])})
			return
	add_child(node)
	_things.append({"kind": kind, "node": node, "x": x, "s": fposmod(_s + x, LAP), "z": z})


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_blur = SpeedBlur.new()
	_ui.add_child(_blur)
	_lines = SpeedLines.new()
	_ui.add_child(_lines)
	_pop_l = UITheme.label("", 44, Color("5affd0"), UITheme.title_font())
	_pop_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_pop_l.add_theme_constant_override("outline_size", 10)
	_pop_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_pop_l.offset_top = 210
	_pop_l.offset_left = -500
	_pop_l.offset_right = 500
	_pop_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pop_l.modulate.a = 0.0
	_pop_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_pop_l)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	# The place plate: on a dark glass card, so it reads over a bright sky or the moon.
	var plate := PanelContainer.new()
	plate.position = Vector2(30, 24)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := UITheme.panel_box(Color(0.03, 0.045, 0.1, 0.78), 14, Color(1, 1, 1, 0.1))
	psb.content_margin_left = 20
	psb.content_margin_right = 22
	psb.content_margin_top = 10
	psb.content_margin_bottom = 12
	plate.add_theme_stylebox_override("panel", psb)
	root.add_child(plate)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	plate.add_child(pv)
	var title := UITheme.label("NEW DOMINO HIGHWAY", 38, Color.WHITE, UITheme.title_font())
	pv.add_child(title)
	_zone_l = UITheme.label("", 22, Color("ff8a3a"), UITheme.semi_font())
	pv.add_child(_zone_l)
	_info = UITheme.label("", 18, UITheme.TEXT_DIM)
	pv.add_child(_info)
	_prompt = UITheme.label("", 30, UITheme.GOLD, UITheme.title_font())
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -210
	_prompt.offset_bottom = -160
	_prompt.offset_left = -700
	_prompt.offset_right = 700
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)
	_big = UITheme.label("", 150, Color.WHITE, UITheme.title_font())
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_big.offset_left = -700
	_big.offset_right = 700
	_big.offset_top = -220
	_big.offset_bottom = 0
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_big)
	_gauge = Control.new()
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_gauge.offset_left = -300
	_gauge.offset_top = -296
	_gauge.offset_right = -40
	_gauge.offset_bottom = -30
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.draw.connect(_draw_gauge)
	root.add_child(_gauge)
	_mom_ui = Control.new()
	_mom_ui.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_mom_ui.offset_left = -470
	_mom_ui.offset_top = -394
	_mom_ui.offset_right = -40
	_mom_ui.offset_bottom = -308
	_mom_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mom_ui.draw.connect(_draw_momentum)
	root.add_child(_mom_ui)
	if TouchPad.touching():
		# (0.96.0) On a touch screen the thumb buttons live bottom right, so the speedometer goes
		# under the minimap and Momentum beside it, up in the sky. Computers keep the old places.
		_gauge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_gauge.position = Vector2(26, 330)
		_gauge.size = Vector2(260, 266)
		_mom_ui.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_mom_ui.position = Vector2(310, 160)
		_mom_ui.size = Vector2(430, 86)
	_map = Control.new()
	_map.position = Vector2(30, 150)
	_map.size = Vector2(250, 160)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	root.add_child(_map)
	_radar = Control.new()
	_radar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_radar.offset_left = -140      # (right of the place plate, in any language)
	_radar.offset_right = 810
	_radar.offset_top = 30
	_radar.offset_bottom = 120
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.draw.connect(_draw_radar)
	root.add_child(_radar)
	var help := UITheme.label("W / S  throttle and brake     A / D  steer     Space  slide     Shift  turbo     E  duel / exit     R  events     T  garage     H  handling     Esc  menu", 17, Color(0.93, 0.95, 1.0, 0.95))
	# On a dark strip of its own, so the light trails on the road never run through it.
	var hb := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.03, 0.05, 0.11, 0.72)
	hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 16
	hsb.content_margin_right = 16
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 6
	hb.add_theme_stylebox_override("panel", hsb)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(help)
	hb.visible = not TouchPad.touching()      # (0.96.0: the buttons on a touch screen say what they do)
	hb.anchor_top = 1.0
	hb.anchor_bottom = 1.0
	hb.offset_left = 40
	hb.offset_top = -62
	hb.offset_bottom = -22
	hb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(hb)


func _draw_gauge() -> void:
	var c := Vector2(130, 135)
	var r := 104.0
	var a0 := deg_to_rad(150.0)
	var a1 := deg_to_rad(390.0)
	var f := clampf(_speed / 62.0, 0.0, 1.0)
	var col := Color("5affd0") if _boost > 0.0 else Color("ff8a3a")
	_gauge.draw_circle(c, r + 12.0, Color(0.02, 0.03, 0.06, 0.85))
	_gauge.draw_arc(c, r + 12.0, 0, TAU, 64, Color(col, 0.5), 2.0, true)
	# Outside: the speed. Inside: the revs across the gear, red at the top of it.
	_gauge.draw_arc(c, r, a0, a1, 48, Color(1, 1, 1, 0.12), 8.0, true)
	_gauge.draw_arc(c, r, a0, lerpf(a0, a1, f), 48, col, 8.0, true)
	var rv := clampf(_me.revs(), 0.0, 1.05) / 1.05
	_gauge.draw_arc(c, r - 16.0, a0, a1, 48, Color(1, 1, 1, 0.08), 9.0, true)
	_gauge.draw_arc(c, r - 16.0, lerpf(a0, a1, 0.88), a1, 12, Color(1.0, 0.25, 0.2, 0.35), 9.0, true)
	_gauge.draw_arc(c, r - 16.0, a0, lerpf(a0, a1, rv), 48, Color("ff5a4a") if rv > 0.88 else Color(1, 1, 1, 0.85), 9.0, true)
	for i in 13:
		var a := lerpf(a0, a1, i / 12.0)
		var d := Vector2(cos(a), sin(a))
		_gauge.draw_line(c + d * (r - 6.0), c + d * (r + 5.0), Color(1, 1, 1, 0.6), 2.0)
	var font := UITheme.title_font()
	var gear_t := str(_me.gear + 1)
	var gs := font.get_string_size(gear_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64)
	_gauge.draw_string(font, c + Vector2(-gs.x / 2.0, 6), gear_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color("ffd166") if _me.shift_t > 0.0 else Color.WHITE)
	var txt := str(int(_speed * 5.2))
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
	_gauge.draw_string(font, c + Vector2(-ts.x / 2.0, 54), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	_gauge.draw_string(UITheme.semi_font(), c + Vector2(-20, 74), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.6))
	# The turbo: three charges. A slide's own charge shows over it while you hold the slide.
	var bx := 14.0
	var by := 236.0
	var bw := 232.0
	_gauge.draw_rect(Rect2(bx, by, bw, 12), Color(0.02, 0.03, 0.06, 0.85))
	var tcol := Color("5affd0") if _turbo >= 30.0 else Color(0.5, 0.6, 0.7)
	_gauge.draw_rect(Rect2(bx + 2, by + 2, (bw - 4.0) * _turbo / 100.0, 8), tcol)
	for k in [1, 2, 3]:
		_gauge.draw_rect(Rect2(bx + bw * 0.3 * k - 1.0, by - 2, 2, 16), Color(1, 1, 1, 0.75))
	_gauge.draw_string(UITheme.semi_font(), Vector2(bx, by - 6), Loc.t("TURBO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tcol)
	if _me.drift != 0:
		var dc: Color = [Color(1, 1, 1, 0.6), Color("7cc4ff"), Color("ffb347"), Color("d58cff")][_me.drift_stage]
		var dk := clampf(_me.drift_t / float(RideBike.STAGE_AT[2]), 0.0, 1.0)
		_gauge.draw_rect(Rect2(bx, by + 15, bw * dk, 5), dc)


## Momentum: how well you have been riding. It is what you carry into a Turbo Duel.
func _gain(amount: float) -> void:
	_mom = clampf(_mom + amount, 0.0, 100.0)


## What your Momentum is worth right now: [Speed Counters, do you take the first turn].
func _mom_worth() -> Array:
	return [mini(4, int(_mom / 25.0)), _mom >= 50.0]


func _draw_momentum() -> void:
	if _race != "":
		return
	var w := _mom_ui.size.x
	var font := UITheme.semi_font()
	var worth := _mom_worth()
	var col := Color("5affd0") if _mom >= 50.0 else Color("ffd166")
	_mom_ui.draw_string(UITheme.title_font(), Vector2(0, 20), Loc.t("MOMENTUM"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	var num := str(int(_mom))
	var ns := UITheme.title_font().get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	_mom_ui.draw_string(UITheme.title_font(), Vector2(w - ns.x, 20), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	_mom_ui.draw_rect(Rect2(0, 30, w, 18), Color(0.02, 0.03, 0.06, 0.85))
	_mom_ui.draw_rect(Rect2(2, 32, (w - 4.0) * _mom / 100.0, 14), col)
	# A mark at every Speed Counter; the tall one in the middle is where the first turn becomes yours.
	for k in [1, 2, 3]:
		var x: float = w * float(k) / 4.0
		_mom_ui.draw_rect(Rect2(x - 1.0, 28 if k != 2 else 24, 2, 22 if k != 2 else 30), Color(1, 1, 1, 0.8))
	var txt := Loc.t("Duel now: %d Speed Counters, %s") % [int(worth[0]), Loc.t("you go first") if worth[1] else Loc.t("they go first")]
	_mom_ui.draw_string(font, Vector2(0, 74), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, col)


## How the garage left your runner.
func _my_look() -> Dictionary:
	var paint := TurboGarage.paint(Profile.color())
	# (the six newer frames come painted: they take a coat only when a paint was picked in the garage)
	return {"frame": TurboGarage.frame(), "trail": TurboGarage.trail(paint), "mark": TurboGarage.mark(), "coat": 0.3 if TurboGarage.has_paint() else 0.0}


## Upright and still where it is, for the garage's picture of it.
func _stand_for_garage() -> void:
	var was := [_me.v, _me.lean, _me.phi, _me.wheelie, _me.pitch, _me.a_side, _me.beta]
	_me.lean = 0.0
	_me.phi = 0.0
	_me.wheelie = 0.0
	_me.pitch = 0.0
	_me.a_side = 0.0
	_me.beta = 0.0
	track.place_bike(0, _me, 1.0)
	var rn := track.rider_node(0)
	if rn != null:
		rn.set_meta("lean", 0.0)
		track.place_bike(0, _me, 1.0)
	_me.lean = was[1]
	_me.phi = was[2]


## (0.93.0) How the runner answers, set by whoever rides it: kept with the garage.
const HANDLING := [["grip", "Grip", "How hard it can turn before it runs wide", 0.8, 1.3], ["lean", "Quickness", "How fast it tips into a bend and back", 0.6, 1.6],
	["help", "Road help", "How much of a bend the road takes for you", 0.0, 0.8], ["drift", "Slide", "How easily it holds a slide", 0.6, 1.5],
	["cam", "Camera distance", "How far back the view sits", 0.7, 1.5], ["shake", "Camera shake", "How much the view shakes at speed and on a hit", 0.0, 1.5]]


func _handling_panel() -> void:
	if _paused:
		return
	_paused = true
	Sfx.play("select", -4.0)
	var p := SidePanel.new(Loc.t("HANDLING"), 640.0)
	_ui.add_child(p)
	p.closed.connect(func():
		_paused = false
		_save())
	var note := UITheme.label(Loc.t("How your runner answers. Change one thing, ride a few bends, change it again."), 17, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.body.add_child(note)
	var first: HSlider = null
	for h in HANDLING:
		var key := str(h[0])
		var title := UITheme.label(Loc.t(str(h[1])), 21, Color.WHITE, UITheme.title_font())
		p.body.add_child(title)
		var what := UITheme.label(Loc.t(str(h[2])), 15, UITheme.TEXT_DIM)
		p.body.add_child(what)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var sl := HSlider.new()
		sl.min_value = float(h[3])
		sl.max_value = float(h[4])
		sl.step = 0.05
		sl.value = float(RideBike.tune[key])
		sl.custom_minimum_size = Vector2(380, 30)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var num := UITheme.label("%d%%" % int(round(float(RideBike.tune[key]) * 100.0)), 19, UITheme.GOLD, UITheme.semi_font())
		num.custom_minimum_size = Vector2(70, 0)
		sl.value_changed.connect(func(v: float):
			RideBike.tune[key] = v
			num.text = "%d%%" % int(round(v * 100.0)))
		row.add_child(sl)
		row.add_child(num)
		p.body.add_child(row)
		if first == null:
			first = sl
	var reset := Button.new()
	reset.text = Loc.t("Back to how it was built")
	reset.custom_minimum_size = Vector2(0, 46)
	reset.pressed.connect(func():
		RideBike.tune = {"grip": 1.0, "lean": 1.0, "help": 0.35, "drift": 1.0, "cam": 1.0, "shake": 1.0}
		p.close()
		_handling_panel.call_deferred())
	p.body.add_child(reset)
	if first != null:
		first.grab_focus.call_deferred()


## The ring from above, with everyone on it.
func _draw_map() -> void:
	var c := track.circ
	if c == null:
		return
	var size := _map.size
	var mn := Vector2(-410.0, -10.0)
	var span := Vector2(950.0, 565.0)
	var k := minf((size.x - 16.0) / span.x, (size.y - 16.0) / span.y)
	var at := func(p: Vector3) -> Vector2: return Vector2(8.0 + (p.x - mn.x) * k, 8.0 + (p.z - mn.y) * k)
	_map.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.6))
	var cols := {"satellite": Color("ff8a3a"), "tunnel": Color("8a8f9c"), "bridge": Color("5affd0"), "tops": Color("7cc4ff")}
	var i := 0
	while i < c.count:
		var j := (i + 10) % c.count
		_map.draw_line(at.call(c.pts[i]), at.call(c.pts[j]), Color(cols[_zone_at(i * RideCircuit.STEP)[2]], 0.85), 3.0, true)
		i += 10
	_map.draw_circle(at.call(c.pts[0]), 3.5, Color.WHITE)
	for e in EXITS:
		_map.draw_circle(at.call(c.at(float(e["s"]), 14.0)), 3.0, Color("5aff90"))
	for r in _riders:
		if float(r["x"]) < -2000.0:
			continue
		var key := str(r["info"]["key"])
		_map.draw_circle(at.call(c.at((r["bike"] as RideBike).s)), 3.6, Color("5affa0") if _beaten.has(key) else Color("ffd166"))
	var me: Vector2 = at.call(c.at(_me.s))
	_map.draw_circle(me, 6.0, Color.WHITE)
	_map.draw_circle(me, 4.2, Profile.color())


## The whole ring as a strip: its stretches, the start line, exits, ramps, you and the riders.
func _draw_radar() -> void:
	var w := _radar.size.x
	var font := UITheme.semi_font()
	var cols := {"satellite": Color("ff8a3a"), "tunnel": Color("8a8f9c"), "bridge": Color("5affd0"), "tops": Color("7cc4ff")}
	for zn in ZONES:
		var x0: float = float(zn[0]) / LAP * w
		var x1: float = float(zn[1]) / LAP * w
		_radar.draw_rect(Rect2(x0, 40, x1 - x0 - 2.0, 7), Color(cols[zn[2]], 0.55))
	_radar.draw_rect(Rect2(0, 34, 3, 19), Color.WHITE)
	for e in EXITS:
		var ex: float = float(e["s"]) / LAP * w
		_radar.draw_rect(Rect2(ex - 1.5, 36, 3, 15), Color("5aff90"))
		_radar.draw_string(font, Vector2(ex - 16, 30), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("5aff90"))
	for rs in RAMPS:
		_radar.draw_circle(Vector2(float(rs) / LAP * w, 43.5), 3.0, Color("ffd23a"))
	var taken := [[], []]          # the stretch of each row of names already written on
	for r in _riders:
		if r.get("out", false):
			continue
		var rs2: float = fposmod(_s + float(r["x"]), LAP)
		var key := str(r["info"]["key"])
		var col := Color("5affa0") if _beaten.has(key) else Color("ffd166")
		var px := rs2 / LAP * w
		_radar.draw_circle(Vector2(px, 43.5), 5.0 if _race != "" else 6.0, col)
		if _race != "":
			continue                 # racing: a pack is dots, and the names would be a smudge
		var short := str(Characters.get_char(key).get("short", key))
		var ts := font.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		# A name goes on the first row with room for it; with no room on either it is left out.
		for row in 2:
			var free := true
			for span in taken[row]:
				if px + ts.x / 2.0 + 4.0 > float(span[0]) and px - ts.x / 2.0 - 4.0 < float(span[1]):
					free = false
					break
			if free:
				(taken[row] as Array).append([px - ts.x / 2.0, px + ts.x / 2.0])
				_radar.draw_string(font, Vector2(px - ts.x / 2.0, 70 if row == 0 else 84), short, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
				break
	var me := fposmod(_s, LAP) / LAP * w
	_radar.draw_circle(Vector2(me, 43.5), 9.0, Color.WHITE)
	_radar.draw_circle(Vector2(me, 43.5), 6.5, Profile.color())


func _zone_at(s: float) -> Array:
	var m := fposmod(s, LAP)
	for zn in ZONES:
		if m >= float(zn[0]) and m < float(zn[1]):
			return zn
	return ZONES[0]


func _apply_zone() -> void:
	var zn := _zone_at(_s)
	if track.zone != str(zn[2]):
		track.set_zone(str(zn[2]))
		Sfx.play("whoosh", -6.0, 0.8)
		# Inside the tunnel the engine booms back off the walls.
		Sfx.ambience("tunnel" if "tunnel" in str(zn[2]) else "", -15.0)
	if _zone_l:
		_zone_l.text = Loc.t(str(zn[3]))


## How hard the ring bends here: positive pushes you toward the left edge.
func _curve_at(s: float) -> float:
	return track.circ.bend(s) if track != null and track.circ != null else 0.0


## Behind the runner and a little above, where it trails in a bend: the runner sits toward the
## inside of the picture and the eye is drawn to the road coming. It drops back and widens with
## speed, tips with the lean, and shakes on a boost or a hit.
func _place_camera(w: float) -> void:
	var f := track.frame_at(_me.s, _me.d, _me.y)
	if _eye != "":
		var e := _eye.split(",")
		_cam.global_position = f * Vector3(float(e[0]), float(e[1]), float(e[2]))
		_cam.look_at(f * Vector3(float(e[3]) if e.size() > 3 else 0.0, 0.9, float(e[4]) if e.size() > 4 else 0.0), Vector3.UP)
		_cam.fov = float(e[5]) if e.size() > 5 else 58.0
		return
	# (0.94.0) Further back and steadier. It was close (the runner a third of the picture) and held
	# on a fixed length of string, so every twitch of the bars swung the whole view. Now: a third
	# further back; the DISTANCE never lags (so it is never left behind), but which way it looks
	# from, where it sits across the road and where it looks all follow gently.
	var k := float(RideBike.tune["cam"])
	var snap := w >= 1.0 or _cam_at == Vector3.ZERO
	var up := Vector3.UP.lerp(f.basis.y, 0.6).normalized()
	var back := (5.6 + _speed * 0.03 - _me.brake * 0.4 + (0.6 if _me.boost > 0.0 else 0.0)) * k
	var high := (2.2 + _speed * 0.012) * k        # (the road ahead shows over the rider's head: that is where you look)
	var dir: Vector3 = (f.basis * Basis(Vector3.UP, -_me.phi * 0.5)).x
	if snap:
		_cam_back = back
		_cam_dir = dir
		_cam_d = _me.d
		_cam_y = _me.y
	else:
		_cam_back = lerpf(_cam_back, back, clampf(w * 0.5, 0.0, 1.0))
		_cam_dir = _cam_dir.lerp(dir, clampf(w * 0.9, 0.0, 1.0)).normalized()
		_cam_d = lerpf(_cam_d, _me.d, clampf(w * 1.4, 0.0, 1.0))
		_cam_y = lerpf(_cam_y, _me.y, clampf(w * 1.2, 0.0, 1.0))
	_cam_at = track.circ.at(_me.s, _cam_d, _cam_y * 0.7) - _cam_dir * _cam_back + up * high
	var ahead := track.circ.at(_me.s + 14.0 + _speed * 0.32, _me.d * 0.8, 1.0 + _me.y * 0.5)
	_cam_look = ahead if snap else _cam_look.lerp(ahead, clampf(w * 1.3, 0.0, 1.0))
	_shake = maxf(0.0, _shake - get_process_delta_time() * 2.6)
	var sh := float(RideBike.tune["shake"]) * (_shake * 0.14 + (0.02 if _me.boost > 0.0 else 0.0) + clampf((_speed - 44.0) / 400.0, 0.0, 0.02))
	_cam.global_position = _cam_at + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
	_cam.look_at(_cam_look, up)
	var lean_shown := 0.0
	var rn := track.rider_node(0)
	if rn != null:
		lean_shown = float(rn.get_meta("lean", 0.0))
	_cam_roll = -lean_shown * 0.14 if snap else lerpf(_cam_roll, -lean_shown * 0.14, clampf(w * 1.0, 0.0, 1.0))
	_cam.rotate_object_local(Vector3.BACK, _cam_roll)
	var fov_want := clampf(58.0 + (_speed - 20.0) * 0.24 + (4.0 if _me.boost > 0.0 else 0.0) - _me.brake * 2.0, 56.0, 74.0)
	_cam.fov = fov_want if snap else lerpf(_cam.fov, fov_want, clampf(w * 0.35, 0.0, 1.0))
	_cam.h_offset = 0.0
	_cam.v_offset = 0.0


## A boost from the road, a slipstream or a slide.
func _kick(secs: float) -> void:
	_me.boost = maxf(_me.boost, secs)
	_me.boost_age = 0.0
	_boost = _me.boost


func _fill(amount: float) -> void:
	_turbo = clampf(_turbo + amount, 0.0, 100.0)


## The bars: [throttle, brake, steer, slide, turbo pressed just now].
## A stick or trigger, whichever controller it is on (the one furthest from rest wins).
func _axis(axis: int) -> float:
	var out := 0.0
	for dev in Input.get_connected_joypads():
		var v := Input.get_joy_axis(dev, axis)
		if absf(v) > absf(out):
			out = v
	var t := float(Pad.touch_axes.get(axis, 0.0))      # (0.96.0: the touch stick)
	return t if absf(t) > absf(out) else out


func _bars(delta: float) -> Array:
	# (keys and triggers only: the stick steers, and pulling it back in a bend must not brake)
	var t := 1.0 if _dev_throttle else 0.0
	var b := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Pad.held(JOY_BUTTON_DPAD_UP):
		t = 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Pad.held(JOY_BUTTON_DPAD_DOWN):
		b = 1.0
	t = maxf(t, _axis(JOY_AXIS_TRIGGER_RIGHT))
	b = maxf(b, _axis(JOY_AXIS_TRIGGER_LEFT))
	# Keys are all or nothing, so they are eased in: a tap is a nudge, held it goes all the way over.
	var key := 0.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Pad.held(JOY_BUTTON_DPAD_RIGHT):
		key += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Pad.held(JOY_BUTTON_DPAD_LEFT):
		key -= 1.0
	var rate := 7.5 if key == 0.0 else (9.0 if signf(key) != signf(_key_x) and _key_x != 0.0 else 4.2)
	_key_x = move_toward(_key_x, key, delta * rate)
	var x := _key_x
	var jx := _axis(JOY_AXIS_LEFT_X)
	if absf(jx) > 0.12:
		x = signf(jx) * pow((absf(jx) - 0.12) / 0.88, 1.4)
	# (not B: on a pad B is "back", and it took you out of the ride in the middle of a bend)
	var slide := Input.is_key_pressed(KEY_SPACE) or Pad.held(JOY_BUTTON_RIGHT_SHOULDER)
	var held := Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_F) or Pad.held(JOY_BUTTON_LEFT_SHOULDER)
	var press := held and not _boost_held
	_boost_held = held
	if _test_on:
		# The autopilot rides like the others do.
		_auto.pace = 60.0
		_auto.skill = 0.9
		var auto: Array = _auto.drive(delta, _me, track.circ, _others_for(_me, -1), [], true)
		t = auto[0]
		b = auto[1]
		x = auto[2]
		_auto.lane = _test_z
		slide = false
		press = _turbo >= 30.0
		if "--ride-boost" in OS.get_cmdline_user_args():
			_turbo = 100.0        # dev: a boost whenever one ends, for a picture of the fire
		if "--ride-slide" in OS.get_cmdline_user_args():
			# Dev: the autopilot slides the tight bends, for a picture of it.
			var bend := track.circ.bend(_me.s + 6.0)
			if absf(bend) > 1.0 / 95.0 and _me.v > 20.0:
				var side := signf(bend)
				slide = true
				t = 0.8
				b = 0.0
				x = side * 0.6 if _me.drift == 0 else side * clampf(0.3 - side * _me.d * 0.16 - side * _me.phi * 1.4, -1.0, 1.0)
	return [clampf(t, 0.0, 1.0), clampf(b, 0.0, 1.0), clampf(x, -1.0, 1.0), slide, press]


var _auto := RideAI.new()
var _dev_throttle := false


## What a rider has to mind: [how far ahead along the ring, where across, how fast] for everything
## within reach of `bk` (you, the other riders, the traffic). `skip`: its own place in _riders.
func _others_for(bk: RideBike, skip: int) -> Array:
	var out: Array = []
	if skip >= 0:
		var g0 := RideCircuit.gap(bk.s, _me.s)
		if absf(g0) < 70.0:
			out.append([g0, _me.d, _me.v])
	for k in _riders.size():
		if k == skip:
			continue
		var ob: RideBike = _riders[k]["bike"]
		var g := RideCircuit.gap(bk.s, ob.s)
		if absf(g) < 70.0:
			out.append([g, ob.d, ob.v])
	for th in _things:
		if str(th["kind"]) == "hauler":
			var g2 := RideCircuit.gap(bk.s, float(th["s"]))
			if absf(g2) < 80.0:
				out.append([g2, float(th["z"]), float(th.get("v", 0.0))])
	return out


func _process(delta: float) -> void:
	if _paused:
		if _audio != null:
			_audio.update(_me, delta, true)
		return
	delta = minf(delta, 0.05)
	_t += delta
	# Put somewhere else from outside (a race's grid, back from a duel, a test)?
	if _last.is_empty():
		_me.s = fposmod(_s, LAP)
		_me.d = _z
		_me.v = _speed
	else:
		if _s != float(_last["s"]):
			_me.s = fposmod(_s, LAP)
			_me.phi = 0.0
			_cam_at = Vector3.ZERO
			_cam_look = Vector3.ZERO
		if _z != float(_last["z"]):
			_me.d = _z
		if _speed != float(_last["v"]):
			_me.v = _speed
		if _boost != float(_last["boost"]):
			_me.boost = _boost
			if _boost > 0.0:
				_me.boost_age = 0.0
		if _stun != float(_last["stun"]):
			_me.stun = _stun
	_me.top = 46.0 + TurboGarage.top_bonus()
	_me.grip = TurboGarage.grip()
	_me.crash_k = TurboGarage.crash()
	# ---- you
	var bars := _bars(delta)
	if _race == "count":
		_me.v = move_toward(_me.v, 0.0, delta * 60.0)
		_me.phi = lerpf(_me.phi, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_me.step(delta, track.circ, 0.0, 0.0, 0.0, false)
		_me.throttle = bars[0]      # (heard: you can rev it on the line)
	else:
		if bool(bars[4]) and _turbo >= 30.0 and _me.stun <= 0.0:
			_fill(-30.0)
			_kick(2.3 + TurboGarage.boost_bonus())
			if not Sfx.play_own("ride_turbo", -1.0):
				Sfx.play("whoosh", -2.0, 1.2)
			_pop("TURBO!", Color("5affd0"))
			_shake = maxf(_shake, 0.5)
			Pad.rumble(0.5, 0.8, 0.35)
			_lines.kick(0.8)
		_me.step(delta, track.circ, bars[0], bars[1], bars[2], bars[3])
	for ev in _me.events:
		match str(ev):
			"slide":
				_audio.shot("ride_slide", -6.0)
			"stage1":
				Sfx.play_or("ride_stage", "coin", -7.0, 1.0)
			"stage2":
				Sfx.play_or("ride_stage", "coin", -5.0, 1.18)
			"stage3":
				Sfx.play_or("ride_stage", "special", -3.0, 1.38)
			"burst1", "burst2", "burst3":
				var lvl := int(str(ev).right(1))
				_fill([0.0, 8.0, 16.0, 26.0][lvl])
				_gain([0.0, 4.0, 8.0, 14.0][lvl])
				if not Sfx.play_own("ride_burst", -5.0 + 1.5 * lvl, 0.92 + 0.08 * lvl):
					Sfx.play("whoosh", -3.0, 1.2 + 0.15 * lvl)
				_pop(["", "DRIFT BOOST", "DRIFT BOOST x2", "DRIFT BOOST x3"][lvl], [Color.WHITE, Color("7cc4ff"), Color("ffb347"), Color("d58cff")][lvl])
				_lines.kick(0.4 + 0.2 * lvl)
				_shake = maxf(_shake, 0.25 + 0.12 * lvl)
				Pad.rumble(0.4, 0.5, 0.2 + 0.08 * lvl)
			"crash":
				if not Sfx.play_own("ride_crash", -1.0):
					Sfx.play("impact", -2.0, 0.7)
				_gain(-18.0 * TurboGarage.crash())
				_shake = maxf(_shake, 1.0)
				Pad.rumble(1.0, 1.0, 0.45)
				_combo = 0
			"wall":
				_audio.shot("ride_wall", -5.0, randf_range(0.9, 1.15))
				_shake = maxf(_shake, 0.4)
				Pad.rumble(0.6, 0.3, 0.15)
			"land":
				if not Sfx.play_own("ride_land", -5.0):
					Sfx.play("impact", -8.0, 1.3)
				_shake = maxf(_shake, 0.45)
				Pad.rumble(0.3, 0.6, 0.2)
				_fill(6.0)
	_s = _me.s
	_z = _me.d
	_speed = _me.v
	_y = _me.y
	_vy = _me.vy
	_vz = _me.v * sin(_me.phi)
	_boost = _me.boost
	_stun = _me.stun
	_dist += _me.ds
	if _me.scraping != 0:
		_gain(-delta * 9.0)
		Pad.rumble(0.25, 0.1, 0.08)
	# Momentum drains slowly by itself, faster if you crawl: it has to be kept up.
	if _race == "":
		_gain(-delta * (0.7 if _speed >= 30.0 else 3.0))
	track.place_bike(0, _me, delta)
	track.scrape(0, _me.scraping != 0)
	track.boost_fx(0, clampf(_me.boost / 0.35, 0.0, 1.0))
	track.tyre_fx(0, _me.slip > 0.4 and not _me.airborne(), (_me.drift_stage + 1 if _me.drift != 0 and not _me.airborne() else 0))
	track.set_tuck(0, 1.0 if _boost > 0.0 or _tuck_test else clampf((_speed - 38.0) / 16.0, 0.0, 0.7))
	# Rubber on the road under a sliding tyre.
	var rn := track.rider_node(0)
	if rn != null and _me.slip > 0.3 and not _me.airborne():
		var rear: Vector3 = rn.global_transform * Vector3(-0.84, 0.0, 0.0)
		if _mark_from != Vector3.INF and rear.distance_to(_mark_from) > 0.5:
			track.mark((rear + _mark_from) * 0.5, rear - _mark_from, rn.global_transform.basis.y, rear.distance_to(_mark_from) + 0.1, _me.slip)
			_mark_from = rear
		elif _mark_from == Vector3.INF:
			_mark_from = rear
	else:
		_mark_from = Vector3.INF
	_apply_zone()
	_tick_race(delta)
	if not _corner.is_empty():
		_corner_tick(delta)
	# ---- the other riders
	_near = -1
	var best := 99.0
	for k in _riders.size():
		var r: Dictionary = _riders[k]
		var info: Dictionary = r["info"]
		var bk: RideBike = r["bike"]
		var ai: RideAI = r["ai"]
		var h: Node3D = track.rider_node(int(r["index"]))
		if float(r["x"]) != float(r.get("x_was", r["x"])) or not r.has("x_was"):
			bk.s = fposmod(_me.s + float(r["x"]), LAP)
			bk.phi = 0.0
		if float(r["z"]) != float(r.get("z_was", r["z"])):
			bk.d = float(r["z"])
		if _mode == "trial" and _race in ["count", "on", "done"]:
			# A time trial is ridden alone.
			r["x"] = -3000.0
			r["x_was"] = -3000.0
			if h != null:
				h.visible = false
			continue
		if h != null:
			h.visible = true
		var racing_me: bool = not _corner.is_empty() and _corner["r"] == r
		var pace := float(info["pace"])
		if _race == "on":
			# Racing: their own top speed, easing off a little when far ahead, pushing when behind.
			pace = float(info["race"]) + 1.0 + clampf((_race_d - float(r["race_d"])) * 0.02, -3.0, 3.5)
			if r.get("out", false):
				pace = 18.0        # put out: they sit up and roll
		elif racing_me:
			pace = float(_corner["pace"])
		if _race == "count" or (racing_me and float(_corner["count"]) > 0.0):
			# Held on the line (or beside you, waiting for the word).
			if racing_me:
				bk.s = fposmod(_me.s + 1.5, LAP)
				bk.v = _me.v
			else:
				bk.v = 0.0
			bk.phi = 0.0
			bk.lean = 0.0
			bk.ds = 0.0
		else:
			ai.pace = pace
			bk.top = maxf(pace + 2.0, 32.0)
			var inp: Array = ai.drive(delta, bk, track.circ, _others_for(bk, k), [RideCircuit.gap(bk.s, _me.s), _me.d, _me.v], _race == "on" or racing_me)
			bk.step(delta, track.circ, inp[0], inp[1], inp[2], inp[3])
			if _race == "on" and not r.get("out", false):
				r["race_d"] = float(r["race_d"]) + bk.ds
		r["x"] = RideCircuit.gap(_me.s, bk.s)
		r["z"] = bk.d
		r["x_was"] = r["x"]
		r["z_was"] = r["z"]
		track.place_bike(int(r["index"]), bk, delta)
		track.set_rev(int(r["index"]), 0.2 + 0.8 * bk.revs())
		if h != null and track.cam != null:
			# The name over a rider keeps its size on the screen when they are close (it was a billboard
			# across half the picture when one drew alongside), and steps aside for a race.
			var away := h.global_position.distance_to(track.cam.global_position)
			(r["tag"] as Label3D).pixel_size = 0.006 * clampf(away / 14.0, 0.3, 1.0)
			(r["tag"] as Label3D).modulate.a = (0.55 if _race != "" else 1.0) * clampf((away - 2.5) / 3.0, 0.0, 1.0)
		track.set_tuck(int(r["index"]), clampf((bk.v - 38.0) / 16.0, 0.0, 0.7))
		track.boost_fx(int(r["index"]), clampf(bk.boost / 0.35, 0.0, 1.0))
		# Rubbing: two runners in the same place push each other apart.
		var gx: float = r["x"]
		var gz: float = bk.d - _me.d
		if absf(gx) < 2.3 and absf(gz) < 1.15 and not _me.airborne():
			var push := (1.15 - absf(gz)) * 0.5
			var dir := signf(gz) if absf(gz) > 0.01 else 1.0
			bk.d += dir * push
			_me.d -= dir * push
			_z = _me.d
			if absf(gx) < 1.6:
				var mid := (_me.v + bk.v) * 0.5
				_me.v = lerpf(_me.v, mid, 0.2)
				bk.v = lerpf(bk.v, mid, 0.2)
				_speed = _me.v
			if _shake < 0.2:
				_shake = 0.3
				Pad.rumble(0.5, 0.2, 0.12)
				_audio.shot("ride_wall", -9.0, 1.3)
		var d := Vector2(gx, gz).length()
		if _race == "" and absf(gx) < 7.0 and absf(gz) < LANE * 1.4 and d < best:
			best = d
			_near = k
	# ---- what stands on the ring
	_exit = -1
	for fx in _fixed:
		var rel := RideCircuit.gap(_me.s, float(fx["s"]))
		var node: Node3D = fx["node"]
		node.visible = absf(rel) < 340.0 and (fx["kind"] != "sprint" or (_mode == "sprint" and _race != ""))
		if fx["kind"] == "ramp" and absf(rel) < 3.6 and absf(_z) < 3.6 and _y < 0.3 and _speed > 24.0:
			_me.jump(6.5 + _speed * 0.09)
			Sfx.play_or("ride_jump", "whoosh", -2.0, 1.0)
			_gain(5.0)
			_fill(8.0)
			Collection.dp += 5
		elif fx["kind"] == "exit" and rel > -60.0 and rel < 70.0 and _z > LANE * 1.55 and _race == "":
			_exit = EXITS.find(EXITS.filter(func(e): return is_equal_approx(float(e["s"]), float(fx["s"])))[0])
	# ---- things on the road
	var lights: Array = []
	for th in _things.duplicate():
		if th.get("pin", false):
			th["s"] = fposmod(_me.s + float(th["x"]), LAP)
		else:
			th["s"] = fposmod(float(th["s"]) + float(th.get("v", 0.0)) * delta, LAP)
			th["x"] = RideCircuit.gap(_me.s, float(th["s"]))
		var tnode: Node3D = th["node"]
		track.put(tnode, float(th["s"]), float(th["z"]))
		if th["kind"] == "chip":
			th["spin"] = float(th.get("spin", 0.0)) + delta * 3.0
			tnode.rotate_object_local(Vector3.UP, float(th["spin"]))
		tnode.visible = absf(float(th["x"])) < 330.0
		if float(th["x"]) < -40.0 or float(th["x"]) > 420.0:
			_recycle(th)
			continue
		var hit_x: float = float(th.get("hx", 3.6 if th["kind"] != "chip" else 1.6))
		if _y < 1.2 and absf(float(th["x"])) < hit_x and absf(float(th["z"]) - _z) < float(th.get("hz", 1.7)):
			match str(th["kind"]):
				"boost":
					if _boost <= 0.0:
						Sfx.play("whoosh", -2.0, 1.3)
						Sfx.play("charge", -4.0, 1.4)
					# Chain pads without letting the boost run out and the chain pays more each time.
					if not th.get("hit", false):
						th["hit"] = true
						_combo = _combo + 1 if _combo_t > 0.0 else 1
						_combo_t = 4.5
						if _combo >= 2:
							Collection.dp += 5 * _combo
							Sfx.play("coin", -8.0, 1.0 + 0.1 * _combo)
							_pop(Loc.t("BOOST CHAIN x%d  +%d") % [_combo, 5 * _combo], Color("5affd0"))
						_gain(6.0 + 3.0 * minf(_combo, 4.0))
						_shake = maxf(_shake, 0.3)
					_kick(2.6 + minf(1.2, 0.3 * _combo) + TurboGarage.boost_bonus())
				"chip":
					_chips += 1
					Collection.dp += 15
					Collection.save()
					_save()
					Sfx.play_or("star_chip", "coin", -3.0)
					_gain(4.0)
					_fill(5.0)
					Router.toast(Loc.t("Star Chip!  +15 Duel Points  (%d on this road)") % _chips)
					_recycle(th)
				"hauler":
					if _stun <= 0.0:
						_me.knock(signf(_z - float(th["z"]) + 0.01), TurboGarage.crash())
						_me.v = minf(_me.v, maxf(18.0, float(th.get("v", 0.0))))
						if not Sfx.play_own("ride_crash", -1.0):
							Sfx.play("impact", -2.0, 0.7)
						_gain(-28.0 * TurboGarage.crash())
						_shake = 1.0
						_combo = 0
						Pad.rumble(1.0, 1.0, 0.5)
		if str(th["kind"]) == "hauler" and float(th["x"]) > -12.0 and float(th["x"]) < 95.0 and lights.size() < 5:
			lights.append(th)
	_tricks(delta)
	_place_camera(clampf(delta * 5.0, 0.0, 1.0))
	if _audio != null:
		_audio.tunnel = "tunnel" in track.zone
		_audio.update(_me, delta)
	_last = {"s": _s, "z": _z, "v": _speed, "boost": _boost, "stun": _stun}
	# Prompts.
	var at_start := fposmod(_s, LAP) > LAP - 90.0 or fposmod(_s, LAP) < 12.0
	if _race == "on":
		_prompt.text = ""
	elif _exit >= 0:
		_prompt.text = Pad.keys(Loc.t("E   Take the exit to %s") % Loc.t(str(EXITS[_exit]["name"])))
	elif _near >= 0:
		var key := str(_riders[_near]["info"]["key"])
		_prompt.text = Pad.keys(Loc.t("E   Turbo Duel with %s") % str(Characters.get_char(key).get("name", key)))
	elif at_start and _race == "":
		_prompt.text = Pad.keys(Loc.t("R   Race events        G   Highway Grand Prix        T   Garage"), {"R": "X", "G": "Y", "T": "Back"})
	else:
		_prompt.text = ""
	if _race == "on" and _mode == "trial":
		var gap := ""
		if _ghost.size() >= 4:
			var gi := clampi(int(_race_t * 10.0), 0, _ghost.size() / 2 - 1)
			var behind := (_ghost[gi * 2] - _race_d) / maxf(20.0, _speed)
			gap = "     " + (Loc.t("%.1f s behind your best") % behind if behind > 0.0 else Loc.t("%.1f s ahead of your best") % -behind)
		_info.text = Loc.t("TIME TRIAL     %s     %d m to go") % [_clock(_race_t), int(maxf(0.0, LAP - _race_d))] + gap
	elif _race == "on" and _mode == "elim":
		_info.text = Loc.t("ELIMINATION     Position %d / %d     Last place is out in %d s") % [_position(), _riding(), int(ceilf(_elim_t))]
	elif _race == "on":
		_info.text = Loc.t("%s     Position %d / %d     %d m to go     %s") % [Loc.t(str(EVENTS[_mode]["name"])).to_upper(), _position(), _riders.size() + 1, int(maxf(0.0, _race_len - _race_d)), _clock(_race_t)]
	else:
		_info.text = Loc.t("Riders beaten %d / %d     Star Chips %d     Races won %d     Best lap %s") % [_beaten.size(), RIVALS.size(), _chips, _wins, _clock(_best) if _best > 0.0 else "--"]
	_gauge.queue_redraw()
	_radar.queue_redraw()
	_mom_ui.queue_redraw()
	if _map != null:
		_map.queue_redraw()


## A short shout in the middle of the screen: SLIPSTREAM, NEAR MISS.
func _pop(text: String, col: Color) -> void:
	_pop_l.text = Loc.t(text)
	_pop_l.add_theme_color_override("font_color", col)
	_pop_l.modulate.a = 1.0
	_pop_l.scale = Vector2(1.3, 1.3)
	_pop_l.pivot_offset = Vector2(500, 30)
	var tw := _pop_l.create_tween()
	tw.tween_property(_pop_l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(_pop_l, "modulate:a", 0.0, 0.3)


## Tucked in behind someone for a moment gives a free burst; so does shaving past a hauler.
func _tricks(delta: float) -> void:
	var drafting := false
	if _race != "count" and _y < 0.1:
		for r in _riders:
			var dx := float(r["x"])
			if dx > 2.0 and dx < 15.0 and absf(float(r["z"]) - _z) < 1.5:
				drafting = true
	_draft = _draft + delta if drafting else maxf(0.0, _draft - delta * 2.0)
	if _draft > 1.3:
		_draft = 0.0
		_kick(1.8 + TurboGarage.boost_bonus())
		_fill(14.0)
		_gain(12.0)
		_lines.kick(0.7)
		Sfx.play("whoosh", -3.0, 1.4)
		_pop("SLIPSTREAM!", Color("5affd0"))
	for th in _things:
		if th["kind"] != "hauler" or th.get("missed", false):
			continue
		var gap := absf(float(th["z"]) - _z)
		if absf(float(th["x"])) < 3.0 and gap >= 1.9 and gap < 3.3 and _speed > 38.0 and _stun <= 0.0:
			th["missed"] = true
			_kick(1.0)
			_fill(12.0)
			_gain(10.0)
			Collection.dp += 5
			_lines.kick(0.5)
			Sfx.play("coin", -8.0, 1.4)
			_pop("NEAR MISS  +5", Color("ffd23a"))
	# (the fire of a boost is RideWorld.boost_fx now: the prism of solid light that was here is gone)
	# The picture only smears at the edges once you are properly fast; cruising stays sharp.
	_blur.amount = clampf((_speed - 40.0) / 30.0, 0.0, 0.4) + (0.3 if _boost > 0.0 else 0.0)
	_combo_t = maxf(0.0, _combo_t - delta)
	if _combo_t <= 0.0:
		_combo = 0
	# Passing a rider is worth a shout and a few points.
	if _race != "count":
		for r in _riders:
			var was: float = r.get("was_x", float(r["x"]))
			if was > 0.5 and float(r["x"]) <= 0.5 and absf(float(r["x"])) < 6.0 and _speed > 30.0:
				Collection.dp += 10
				_fill(10.0)
				_gain(8.0)
				_lines.kick(0.4)
				Sfx.play_or("ride_pass", "whoosh", -4.0, randf_range(0.95, 1.1))
				_pop("OVERTAKE  +10", Color("ff8a3a"))
			r["was_x"] = float(r["x"])
	# (the engine is RideAudio's now; what Sfx plays here is the air of the place: wind, or the tunnel's boom)
	Sfx.ambience_pitch(0.8 + _speed / 70.0)
	_lines.amount = clampf((_speed - 42.0) / 30.0, 0.0, 0.45) + (0.3 if _boost > 0.0 else 0.0) + (0.15 if drafting else 0.0)


func _clock(t: float) -> String:
	return "%d:%04.1f" % [int(t) / 60, fmod(t, 60.0)]


func _position() -> int:
	var ahead := 1
	for r in _riders:
		if not r.get("out", false) and float(r["race_d"]) > _race_d:
			ahead += 1
	return ahead


func _riding() -> int:
	var n := 1
	for r in _riders:
		if not r.get("out", false):
			n += 1
	return n


# ------------------------------------------------------------------ racing

const EVENTS := {
	"circuit": {"name": "Circuit", "what": "One full lap of the ring against every rider.", "prize": [600, 300, 150, 60, 40, 20]},
	"sprint": {"name": "Sprint", "what": "800 metres flat out from the line. Over in twenty seconds: the start decides it.", "prize": [250, 120, 60, 30, 20, 10]},
	"elim": {"name": "Elimination", "what": "Every 16 seconds the rider in last place is out. Be the last one riding.", "prize": [800, 350, 150, 60, 40, 20]},
	"trial": {"name": "Time Trial", "what": "The road to yourself and the clock. Your best lap rides with you as a ghost.", "prize": []},
}
const EVENT_ORDER := ["circuit", "sprint", "elim", "trial"]
const MEDALS := [["gold", 56.0, 600], ["silver", 61.0, 300], ["bronze", 68.0, 150]]      # (0.93.0: times for the real ring; a clean lap without a boost is about 62 s)
const SPRINT_LEN := 800.0


## The board at the start line: pick what to race.
func _events_panel() -> void:
	if _paused or _race != "":
		return
	_paused = true
	Input.action_release("ui_up")
	var p := SidePanel.new(Loc.t("RACE EVENTS"), 720.0)
	_ui.add_child(p)
	p.closed.connect(func(): _paused = false)
	var first_btn: Button = null
	for id in EVENT_ORDER:
		var ev: Dictionary = EVENTS[id]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		var b := Button.new()
		b.text = Loc.t(str(ev["name"]))
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(func():
			p.queue_free()
			_paused = false
			_start_race(id))
		box.add_child(b)
		if first_btn == null:
			first_btn = b
		var what := UITheme.label(Loc.t(str(ev["what"])), 18, UITheme.TEXT_DIM)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(what)
		var best := ""
		if id == "trial":
			var have: Array = []
			for m in MEDALS:
				have.append("%s %s%s" % [Loc.t(str(m[0]).capitalize()), _clock(float(m[1])), "  ✓" if _medals.has(m[0]) else ""])
			best = "   ·   ".join(have) + ("\n" + Loc.t("Your best: %s") % _clock(_trial_best) if _trial_best > 0.0 else "")
		else:
			var prize: Array = ev["prize"]
			best = Loc.t("First place pays %d Duel Points.") % int(prize[0])
			if _events_best.has(id):
				best += "   " + Loc.t("Your best finish: place %d.") % int(_events_best[id])
			if id == "circuit" and _best > 0.0:
				best += "   " + Loc.t("Best lap %s.") % _clock(_best)
		box.add_child(UITheme.label(best, 17, UITheme.GOLD))
		p.body.add_child(box)
	if first_btn:
		first_btn.grab_focus.call_deferred()


func _start_race(mode := "circuit") -> void:
	if _race != "" or not _corner.is_empty():
		return
	_mode = mode
	_race_len = SPRINT_LEN if mode == "sprint" else LAP
	_elim_t = 16.0
	_ghost_rec = PackedFloat32Array()
	for r in _riders:
		r["out"] = false
	if _ghost_node:
		_ghost_node.queue_free()
		_ghost_node = null
	if mode == "trial" and _ghost.size() >= 4:
		_ghost_node = track.ghost_runner(TurboGarage.frame(), Color("7cc4ff"))
	print("RIDE race start ", mode)
	_race = "count"
	_count = 3.99
	_race_d = 0.0
	_race_t = 0.0
	# Line everyone up on the grid just behind the line.
	_s = 0.0
	_z = 0.0
	_me.s = 0.0
	_me.d = 0.0
	_me.phi = 0.0
	_me.lean = 0.0
	_me.boost = 0.0
	_me.drift = 0
	_me.gear = 0
	_cam_at = Vector3.ZERO
	_cam_look = Vector3.ZERO
	_last = {}
	var i := 0
	for r in _riders:
		# You start in the pack with riders to pass (a sprint is too short for that: there it is a
		# line abreast, two rows). Nobody sits right in front of you.
		if mode == "sprint":
			r["x"] = 3.0 if i < 4 else (-3.0 if i < 8 else -9.0)
		else:
			r["x"] = float(7 - i) * 6.0 if i < 7 else -float(i - 6) * 6.0
		r["z"] = LANE * [-1.5, -0.5, 0.5, 1.5][i % 4]
		r["race_d"] = float(r["x"])
		(r["bike"] as RideBike).v = 0.0
		(r["bike"] as RideBike).gear = 0
		(r["bike"] as RideBike).stun = 0.0
		r.erase("x_was")
		i += 1
	Music.play("duel_tense")
	Sfx.play("gong", -3.0)
	Sfx.play_own("ride_ready", -3.0)      # the grid blips its engines


func _tick_race(delta: float) -> void:
	if _race == "count":
		var before := int(_count)
		_count -= delta
		if int(_count) != before or _big.text == "":
			_big.text = str(maxi(1, int(_count))) if _count >= 1.0 else Loc.t("GO!")
			_big.add_theme_color_override("font_color", Color("ffd166") if _count >= 1.0 else Color("5aff90"))
			Sfx.play("phase" if _count >= 1.0 else "special", -2.0)
		if _count < 1.0:
			_race = "on"
			# A good start: the throttle already open when the lights go is a burst off the line.
			_kick(1.6 if _me.throttle > 0.5 else 0.6)
			get_tree().create_timer(0.9).timeout.connect(func(): _big.text = "")
	elif _race == "on":
		var before_t := _race_t
		_race_t += delta
		_race_d += _me.ds
		if _mode == "trial":
			# Write this lap down ten times a second, and move the ghost of the best one.
			if int(_race_t * 10.0) != int(before_t * 10.0):
				_ghost_rec.append(_race_d)
				_ghost_rec.append(_z)
			if _ghost_node:
				var gi := clampi(int(_race_t * 10.0), 0, _ghost.size() / 2 - 1)
				var gd: float = _ghost[gi * 2]
				if gi + 1 < _ghost.size() / 2:
					gd = lerpf(gd, _ghost[gi * 2 + 2], fposmod(_race_t * 10.0, 1.0))
				track.put(_ghost_node, gd, _ghost[gi * 2 + 1])
				_ghost_node.visible = absf(gd - _race_d) < 260.0
		elif _mode == "elim":
			_elim_t -= delta
			if _elim_t <= 0.0:
				_eliminate()
		if _mode != "elim" and _race_d >= _race_len:
			_finish_race()


## Elimination: whoever is last when the clock runs out is done.
func _eliminate() -> void:
	_elim_t = 16.0
	var last: Dictionary = {}
	var last_d := _race_d
	if "--race-test" in OS.get_cmdline_user_args():
		var ds: Array = []
		for r in _riders:
			ds.append("%s%d" % ["x" if r.get("out", false) else "", int(float(r["race_d"]))])
		print("ELIM at %.1f s: me %d (v %.0f, stun %.1f)  riders %s" % [_race_t, int(_race_d), _me.v, _me.stun, str(ds)])
	var left := 0
	for r in _riders:
		if r.get("out", false):
			continue
		left += 1
		if float(r["race_d"]) < last_d:
			last_d = float(r["race_d"])
			last = r
	if last.is_empty():
		# It is you at the back.
		_finish_race(left + 1)
		return
	last["out"] = true
	Sfx.play("impact", -4.0, 0.8)
	_pop(Loc.t("%s IS OUT") % str(Characters.get_char(str(last["info"]["key"])).get("short", "")).to_upper(), Color("ff5a5a"))
	if left <= 1:
		_finish_race(1)


## (0.94.0) A Speed Spell won on the highway: one more copy of one you hold fewer than three of.
## Returns its id (0 when you hold three of every one).
func _speed_prize() -> int:
	var id := Collection.speed_copy()
	if id != 0:
		Collection.save()
	return id


func _speed_name(id: int) -> String:
	return Loc.t(str(CardData.get_card(id).get("name", ""))).trim_prefix("Speed Spell - ")


func _finish_race(place := 0) -> void:
	var pos := place if place > 0 else _position()
	_race = "done"
	if _mode == "trial":
		_finish_trial()
		return
	var prize: int = (EVENTS[_mode]["prize"] as Array)[clampi(pos - 1, 0, 5)]
	Collection.dp += prize
	Collection.save()
	if pos == 1:
		_wins += 1
	if _mode == "circuit" and (_best <= 0.0 or _race_t < _best):
		_best = _race_t
	if pos < int(_events_best.get(_mode, 99)):
		_events_best[_mode] = pos
	_gain(40.0 if pos == 1 else (20.0 if pos <= 3 else 0.0))     # a good result is Momentum for the next duel
	_save()
	_big.text = [Loc.t("1ST!"), Loc.t("2ND"), Loc.t("3RD")][pos - 1] if pos <= 3 else Loc.t("%dTH") % pos
	_big.add_theme_color_override("font_color", Color("ffd166") if pos == 1 else Color.WHITE)
	Sfx.play("win" if pos <= 3 else "lose")
	if pos == 1:
		Sfx.play("cheer", -4.0)
	Music.play("victory" if pos == 1 else "turbo")
	var card := _speed_prize() if pos == 1 else 0      # (0.94.0) winning a race pays a Speed Spell too
	var extra := ("   " + Loc.t("New Speed Spell: %s") % _speed_name(card)) if card != 0 else ""
	if _mode == "circuit":
		Router.toast(Loc.t("Lap %s.   +%d Duel Points") % [_clock(_race_t), prize] + extra, 4.5 if card != 0 else 1.8)
	else:
		Router.toast(Loc.t("%s: place %d.   +%d Duel Points") % [Loc.t(str(EVENTS[_mode]["name"])), pos, prize] + extra, 4.5 if card != 0 else 1.8)
	if _gp:
		_gp = false
		_gp_duel(pos)
		return
	await _after_race()


## Back to free riding after an event.
func _after_race() -> void:
	if "--race-test" in OS.get_cmdline_user_args():
		print("RACE TEST %s: place=%d time=%s riding=%d medals=%s trial_best=%s ghost=%d momentum=%d" % [_mode, _position(), _clock(_race_t), _riding(), str(_medals.keys()), _clock(_trial_best), _ghost.size() / 2, int(_mom)])
		get_tree().quit()
	await get_tree().create_timer(3.5).timeout
	_big.text = ""
	_race = ""
	_mode = "circuit"
	if _ghost_node:
		_ghost_node.queue_free()
		_ghost_node = null
	Music.play("turbo")
	var i := 0
	for r in _riders:
		r["out"] = false
		if absf(float(r["x"])) > 900.0:
			r["x"] = 120.0 + 190.0 * i      # back from wherever a time trial or an elimination left them
		r["x"] = fposmod(float(r["x"]) + LAP / 2.0, LAP) - LAP / 2.0
		i += 1


## A time trial lap is done: medals pay once each, a new best becomes the ghost.
func _finish_trial() -> void:
	var t := _race_t
	var better := _trial_best <= 0.0 or t < _trial_best
	var paid := 0
	var got := ""
	var new_medals := 0
	for m in MEDALS:
		if t <= float(m[1]):
			if got == "":
				got = str(m[0])
			if not _medals.has(m[0]):
				_medals[m[0]] = true
				paid += int(m[2])
				new_medals += 1
	if better:
		_trial_best = t
		_ghost = _ghost_rec.duplicate()
		paid += 40
	Collection.dp += paid
	Collection.save()
	_gain(25.0 if got != "" else 10.0)
	_save()
	_big.text = _clock(t)
	_big.add_theme_color_override("font_color", {"gold": Color("ffd166"), "silver": Color("d8dde6"), "bronze": Color("d99a5a")}.get(got, Color.WHITE))
	Sfx.play("win" if got != "" or better else "lose")
	var line := Loc.t("Lap %s.") % _clock(t)
	if got != "":
		line += "  " + Loc.t("%s medal.") % Loc.t(got.capitalize())
	if better:
		line += "  " + Loc.t("New best: it rides with you next time.")
	if paid > 0:
		line += "  " + Loc.t("+%d Duel Points") % paid
	# (0.94.0) Each medal won for the first time pays a Speed Spell.
	var cards: Array = []
	for k in new_medals:
		var card := _speed_prize()
		if card != 0:
			cards.append(_speed_name(card))
	if not cards.is_empty():
		line += "   " + Loc.t("New Speed Spell: %s") % ", ".join(cards)
	Router.toast(line, 4.5 if not cards.is_empty() else 1.8)
	await _after_race()


func _recycle(th: Dictionary) -> void:
	th["missed"] = false
	th["hit"] = false
	(th["node"] as Node3D).queue_free()
	_things.erase(th)
	_spawn_thing(_rng.randf_range(150.0, 260.0))


# ------------------------------------------------------------------ Highway Grand Prix

var _gp := false       # the lap being raced is a Grand Prix heat


## The bracket, over the road. "Race" starts the heat for your next round.
func _gp_panel(result := {}) -> void:
	if _paused and result.is_empty():
		return
	_paused = true
	var p := BracketPanel.new("turbo", result)
	_ui.add_child(p)
	p.closed.connect(func(): _paused = false)
	p.play.connect(func():
		p.queue_free()
		_paused = false
		_gp = true
		_race = ""
		_start_race())


## G at the start line: enter the Grand Prix, or look at where you stand in it.
func _gp_key() -> void:
	var s := Tournament.st("turbo")
	if str(s["stage"]) != "finals":
		if _beaten.size() < 2 and not "--gp" in OS.get_cmdline_user_args():
			Router.toast(Loc.t("The Grand Prix is for riders who have won 2 Turbo Duels on this road. You have %d.") % _beaten.size())
			Sfx.play("error", -8.0)
			return
		Tournament.register("turbo")
		Tournament.start_finals("turbo")
		Sfx.play("quest", -3.0)
		Router.toast(Loc.t(str(Tournament.DEFS["turbo"]["blurb"])))
	_gp_panel()


## The heat is over: your place becomes your starting Speed Counters, then the duel begins.
func _gp_duel(place: int) -> void:
	var start: int = [4, 3, 2][place - 1] if place <= 3 else 1
	Router.toast(Loc.t("Heat finished: place %d. You start the duel with %d Speed Counters.") % [place, start])
	await get_tree().create_timer(3.2).timeout
	var cfg := Tournament.duel_config("turbo")
	cfg["return_to"] = Router.RIDE
	cfg["speed_start"] = [start, 2]
	cfg["continue_label"] = Loc.t("Back to the bracket")
	Router.roam["tourney"] = "turbo"
	Router.roam["turbo_rival"] = ""
	Router.roam["ride_s"] = 0.0
	Router.match_state = {}
	Router.duel_config = cfg
	print("GP duel vs ", cfg["opponent_name"], " speed ", cfg["speed_start"])
	Router.go(Router.DUEL)


## (0.74.1) The first corner: before a Turbo Duel on the road, the two of you race to the
## first bend, CORNER_LEN meters away. Whoever takes it first takes the first turn.
const CORNER_LEN := 340.0
var _corner := {}      # {r, mine, theirs, count, pace} while the race to the corner is on


func _corner_start(r: Dictionary) -> void:
	# To the next real corner of the ring, at least 260 m on: whoever is first to its tightest point.
	var apex := track.circ.next_corner(_me.s, 260.0, 210.0)
	var length := fposmod(apex - _me.s, LAP)
	_corner = {"r": r, "mine": 0.0, "theirs": 0.0, "count": 2.99, "pace": float(r["info"]["race"]) + 3.0, "len": length}
	r["x"] = 1.5
	r["z"] = clampf(_z + (LANE if _z < LANE else -LANE), -LANE * 2.0, LANE * 2.0)
	Sfx.play("gong", -3.0)
	Router.toast(str(r["info"]["line"]))
	_pop(Loc.t("RACE TO THE FIRST CORNER: first there takes the first turn"), Color("ffd166"))
	print("RIDE corner start vs ", r["info"]["key"], " ", int(length), " m to the corner at ", int(apex))


func _corner_tick(delta: float) -> void:
	var r: Dictionary = _corner["r"]
	if float(_corner["count"]) > 0.0:
		var before := int(_corner["count"]) + 1
		_corner["count"] = float(_corner["count"]) - delta
		var now := int(_corner["count"]) + 1
		_big.text = str(now) if float(_corner["count"]) > 0.0 else Loc.t("GO!")
		_big.add_theme_color_override("font_color", Color("ffd166") if float(_corner["count"]) > 0.0 else Color("5aff90"))
		if now != before or float(_corner["count"]) <= 0.0:
			Sfx.play("phase" if float(_corner["count"]) > 0.0 else "special", -2.0)
		return
	_corner["mine"] = float(_corner["mine"]) + _me.ds
	_corner["theirs"] = float(_corner["theirs"]) + (r["bike"] as RideBike).ds
	var left := float(_corner["len"]) - maxf(float(_corner["mine"]), float(_corner["theirs"]))
	_big.text = Loc.t("CORNER  %d m") % maxi(0, int(left))
	_big.add_theme_color_override("font_color", Color.WHITE)
	if left <= 0.0:
		var me_first := float(_corner["mine"]) >= float(_corner["theirs"])
		_corner = {}
		_big.text = Loc.t("YOU TAKE THE CORNER!") if me_first else Loc.t("THEY TAKE THE CORNER")
		_big.add_theme_color_override("font_color", Color("5aff90") if me_first else Color("ff8a5a"))
		Sfx.play("win" if me_first else "error", -4.0)
		print("RIDE corner done me_first=", me_first)
		_near = _riders.find(r)
		_challenge(1 if me_first else 0)


func _challenge(first := -1) -> void:
	if _exit >= 0 and first < 0:
		_take_exit()
		return
	if not _corner.is_empty():
		return
	if _near < 0:
		return
	if first < 0 and not "--no-corner" in OS.get_cmdline_user_args():
		_corner_start(_riders[_near])
		return
	var info: Dictionary = _riders[_near]["info"]
	var key := str(info["key"])
	_paused = true
	_audio.hush()
	Sfx.play("gong", -3.0)
	Router.toast(str(info["line"]))
	Router.roam["turbo_rival"] = key
	Router.roam["ride_s"] = _s
	Router.roam["ride_mom"] = 0.0      # spent on this duel
	# How you rode up to them is how the duel opens: Speed Counters on your dial and who moves
	# first. A tougher rider starts with counters of their own, so ride well before you ask.
	var worth := _mom_worth()
	var mine := mini(DuelState.SPEED_MAX, int(worth[0]) + int(Collection.record.get("runner_tune", 0)))
	var theirs := maxi(0, int(info["difficulty"]) - 1)
	if first >= 0:
		worth[1] = first == 1       # (the first corner decided who goes first, not Momentum)
	Router.toast.call_deferred(Loc.t("Momentum %d: you start with %d Speed Counters (%s has %d) and %s.") % [int(_mom), mine,
		str(Characters.get_char(key).get("short", key)), theirs, Loc.t("you take the first turn") if worth[1] else Loc.t("they take the first turn")])
	print("RIDE duel setup: momentum=%d speed=[%d,%d] first=%s" % [int(_mom), mine, theirs, "me" if worth[1] else "them"])
	var deck := str(info["deck"])
	if not CardData.has_deck(deck):
		deck = ["yusei", "jaden", "kaiba", "yugi", "joey"][absi(key.hash()) % 5]
	Router.match_state = {}
	Router.duel_config = {
		"opponent": key, "opponent_deck": DeckTiers.for_duel(deck, key, int(info["difficulty"]) + 1), "player_deck": Collection.turbo_deck(), "player_char": "player",
		"difficulty": int(info["difficulty"]), "turbo": true, "story": true, "lose_ok": true, "return_to": Router.RIDE,
		"continue_label": Loc.t("Back to the highway"),
		"speed_start": [mine, theirs], "first_turn": 0 if worth[1] else 1,
	}
	await get_tree().create_timer(2.4).timeout
	Router.go(Router.DUEL)


## Down the ramp into a city.
## Rides a full race lap on autopilot and then leaves by the first exit, printing what happened.
func _self_test() -> void:
	_test_on = true
	Engine.time_scale = 8.0
	await get_tree().create_timer(1.0).timeout
	var zones := {}
	_start_race()
	var jumps := 0
	var guard := 0.0
	while _race != "done" and guard < 400.0:
		await get_tree().process_frame
		guard += get_process_delta_time()
		zones[track.zone] = true
		if _y > 0.5:
			jumps += 1
		_test_z = 0.0
	print("RIDE race: state=%s position=%d time=%s zones=%s airborne_frames=%d" % [_race, _position(), _clock(_race_t), str(zones.keys()), jumps])
	while _race != "":
		await get_tree().process_frame
	_test_z = LANE * 2.2
	guard = 0.0
	while _exit < 0 and guard < 400.0:
		await get_tree().process_frame
		guard += get_process_delta_time()
	print("RIDE exit: index=%d at s=%d prompt=%s" % [_exit, int(fposmod(_s, LAP)), _prompt.text])
	Engine.time_scale = 1.0
	if _exit >= 0:
		_take_exit()
		await get_tree().create_timer(2.0).timeout
		print("RIDE arrived: district=", Router.roam.get("district", ""))


func _take_exit() -> void:
	var e: Dictionary = EXITS[_exit]
	_paused = true
	Sfx.play("whoosh", -2.0, 0.7)
	Sfx.ambience_pitch(1.0)
	Sfx.ambience("")
	_audio.hush()
	Pad.walk_mode = false
	Router.toast(Loc.t("Exit: %s") % Loc.t(str(e["name"])))
	Router.roam.erase("ride_s")
	Router.roam["district"] = str(e["to"])
	Router.roam["pos"] = null
	Router.roam.erase("yaw")
	Router.roam.erase("tod")
	Router.go(Router.ROAM)


func _unhandled_input(event: InputEvent) -> void:
	if _paused:
		return
	var pad: bool = event is InputEventJoypadButton and event.pressed
	if event.is_action_pressed("ui_cancel"):
		_paused = true
		Sfx.ambience_pitch(1.0)
		Sfx.ambience("")
		_audio.hush()
		Pad.walk_mode = false
		Router.roam.erase("ride_s")
		if bool(Router.roam.get("ride_gate", false)):
			Router.menu_open = "turbo"       # came from the Turbo screen: back to it, one more Back to the menu
		Router.go(Router.MAIN_MENU)
	elif (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_G) or (pad and Pad.b(event) == JOY_BUTTON_Y):
		var gm := fposmod(_s, LAP)
		if _race == "" and (gm > LAP - 90.0 or gm < 12.0):
			_gp_key()
	elif (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R) or (pad and Pad.b(event) == JOY_BUTTON_X):
		var m := fposmod(_s, LAP)
		if _race == "" and (m > LAP - 90.0 or m < 12.0):
			_events_panel()
	elif (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T) or (pad and Pad.b(event) == JOY_BUTTON_BACK):
		if _race == "":
			_garage_panel()
	elif ((event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H) or (pad and Pad.b(event) == JOY_BUTTON_RIGHT_STICK)) and _race == "":
		_handling_panel()
	elif (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E) or (event.is_action_pressed("ui_accept") and not (event is InputEventKey and (event as InputEventKey).keycode == KEY_SPACE)):
		# (Space is the slide: it does not answer a prompt here)
		if _race == "":
			_challenge()


# ------------------------------------------------------------------ the garage

## Your runner, up close, and everything you can do to it. Changes show at once.
func _garage_panel() -> void:
	if _paused:
		return
	_paused = true
	Input.action_release("ui_up")
	Sfx.play("select", -4.0)
	# Come round to the side of the runner so you can see what you are choosing.
	_stand_for_garage()
	var gf := track.frame_at(_me.s, _me.d)
	_cam.global_position = gf * Vector3(0.9, 1.25, 4.6)
	_cam.look_at(gf * Vector3(1.6, 0.75, 0.0), Vector3.UP)
	_cam.fov = 50.0
	_blur.amount = 0.0
	_lines.amount = 0.0
	var p := SidePanel.new(Loc.t("GARAGE"), 700.0)
	p._dim.color = Color(0.02, 0.03, 0.08, 0.12)       # keep the runner in the light
	_ui.add_child(p)
	p.closed.connect(func():
		_paused = false
		_place_camera(1.0))
	_garage_fill(p)


func _garage_fill(p: SidePanel) -> void:
	for c in p.body.get_children():
		c.queue_free()
	var dp := UITheme.label(Loc.t("Duel Points: %d") % Collection.dp, 20, UITheme.GOLD, UITheme.semi_font())
	p.body.add_child(dp)
	var first: Button = null
	# Frame.
	p.body.add_child(UITheme.label(Loc.t("FRAME"), 22, Color.WHITE, UITheme.title_font()))
	var fr: Container = HFlowContainer.new()
	fr = HFlowContainer.new()
	fr.add_theme_constant_override("h_separation", 10)
	fr.add_theme_constant_override("v_separation", 8)
	for i in TurboGarage.FRAMES.size():
		var b := Button.new()
		b.text = Loc.t(str(TurboGarage.FRAMES[i]))
		b.toggle_mode = true
		b.button_pressed = TurboGarage.frame() == i
		UITheme.chip(b)
		b.pressed.connect(func(): _garage_set(p, "frame", i))
		fr.add_child(b)
		if first == null:
			first = b
	p.body.add_child(fr)
	# Paint and trail: swatches.
	for row in [["PAINT", "paint", TurboGarage.PAINTS], ["TRAIL", "trail", TurboGarage.TRAILS]]:
		var list: Array = row[2]
		var cur := clampi(int(TurboGarage.val(str(row[1]), 0)), 0, list.size() - 1)
		p.body.add_child(UITheme.label("%s   ·   %s" % [Loc.t(str(row[0])), Loc.t(str(list[cur][0]))], 22, Color.WHITE, UITheme.title_font()))
		var grid := HFlowContainer.new()
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for i in list.size():
			var hex := str(list[i][1])
			var sw := Button.new()
			sw.custom_minimum_size = Vector2(54, 44)
			sw.tooltip_text = Loc.t(str(list[i][0]))
			var col := Color(hex) if hex != "" else (Profile.color() if str(row[1]) == "paint" else TurboGarage.paint(Profile.color()))
			var sb := UITheme.button_box(col, Color.WHITE if i == cur else Color(1, 1, 1, 0.15), 10)
			sb.set_border_width_all(3 if i == cur else 1)
			for st in ["normal", "hover", "pressed", "focus"]:
				sw.add_theme_stylebox_override(st, sb)
			if hex == "":
				sw.text = "●"
				sw.add_theme_color_override("font_color", Color(0, 0, 0, 0.55))
			sw.pressed.connect(func(): _garage_set(p, str(row[1]), i))
			grid.add_child(sw)
		p.body.add_child(grid)
	# What is painted on the side.
	p.body.add_child(UITheme.label(Loc.t("ON THE SIDE"), 22, Color.WHITE, UITheme.title_font()))
	var mk := HFlowContainer.new()
	mk.add_theme_constant_override("h_separation", 8)
	mk.add_theme_constant_override("v_separation", 8)
	for i in TurboGarage.MARKS.size():
		var b2 := Button.new()
		var sign := str(TurboGarage.MARKS[i][1])
		b2.text = Loc.t(str(TurboGarage.MARKS[i][0])) if sign in ["", "#"] else sign + "  " + Loc.t(str(TurboGarage.MARKS[i][0]))
		b2.toggle_mode = true
		b2.button_pressed = int(TurboGarage.val("mark", 0)) == i
		UITheme.chip(b2)
		b2.pressed.connect(func(): _garage_set(p, "mark", i))
		mk.add_child(b2)
	p.body.add_child(mk)
	if str(TurboGarage.MARKS[clampi(int(TurboGarage.val("mark", 0)), 0, TurboGarage.MARKS.size() - 1)][1]) == "#":
		var nr := HBoxContainer.new()
		nr.add_theme_constant_override("separation", 10)
		nr.add_child(UITheme.label(Loc.t("Your number"), 19, UITheme.TEXT_DIM))
		for step in [-10, -1, 1, 10]:
			var nb := Button.new()
			nb.text = ("+%d" % step) if step > 0 else str(step)
			nb.pressed.connect(func(): _garage_set(p, "number", posmod(int(TurboGarage.val("number", 7)) + step, 100)))
			nr.add_child(nb)
		nr.add_child(UITheme.label(str(int(TurboGarage.val("number", 7))), 30, UITheme.GOLD, UITheme.title_font()))
		p.body.add_child(nr)
	# Parts.
	p.body.add_child(UITheme.label(Loc.t("PARTS"), 22, Color.WHITE, UITheme.title_font()))
	for part in TurboGarage.PART_ORDER:
		var info: Dictionary = TurboGarage.PARTS[part]
		var lvl := TurboGarage.level(part)
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 12)
		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_constant_override("separation", 0)
		txt.add_child(UITheme.label("%s   %s" % [Loc.t(str(info["name"])), "■".repeat(lvl) + "□".repeat(TurboGarage.COST.size() - lvl)], 21, Color.WHITE, UITheme.semi_font()))
		var what := UITheme.label("%s.  %s: %s" % [Loc.t(str(info["what"])), Loc.t("Now"), Loc.t(TurboGarage.gives(part, lvl))], 16, UITheme.TEXT_DIM)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.add_child(what)
		row2.add_child(txt)
		var buy := Button.new()
		if lvl >= TurboGarage.COST.size():
			buy.text = Loc.t("Maxed")
			buy.disabled = true
		else:
			buy.text = Loc.t("%s  ·  %d DP") % [Loc.t(TurboGarage.gives(part, lvl + 1)), int(TurboGarage.COST[lvl])]
			buy.disabled = Collection.dp < int(TurboGarage.COST[lvl])
			buy.pressed.connect(func():
				var why := TurboGarage.buy(part)
				if why != "":
					Router.toast(Loc.t(why))
					Sfx.play("error", -8.0)
				else:
					Sfx.play("rare", -4.0)
				_garage_fill(p))
		buy.custom_minimum_size = Vector2(220, 46)
		row2.add_child(buy)
		p.body.add_child(row2)
	var note := UITheme.label(Loc.t("Your runner looks like this in every Turbo Duel too. Speed Counters at the start of a duel come from your Momentum on the road, and from the tuning bench in the Satellite garage."), 16, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.body.add_child(note)
	if first:
		first.grab_focus.call_deferred()


## One thing changed in the garage: keep it, and put the new look on the runner right away.
func _garage_set(p: SidePanel, key: String, value: int) -> void:
	TurboGarage.put(key, value)
	Sfx.play("select", -6.0)
	track.replace_rider(0, "player", TurboGarage.paint(Profile.color()), _my_look())
	_stand_for_garage()
	_flame = null
	_garage_fill(p)

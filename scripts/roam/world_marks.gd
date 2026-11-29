class_name WorldMarks
extends RefCounted
## (0.92.0) The big pieces a world is known by. Raul: New Domino and the Academy "al nivel de
## Satellite": 0.88.0 and 0.89.0 gave them the small things (the ground, what stands against a
## wall); this is the large ones, each built here from boxes and round pieces into ONE mesh with a
## colour on every corner (SatScrap.MB), plus one mesh for whatever glows. All of them are our own
## designs: none is taken from a scene of the shows.
##
## New Domino: the highway ring dressed (flared pillars, parapets, lit portals), the Skyline train
## running above it with a station, and three towers that close the views down its streets.
## The Academy: a harbour at the pier, an observatory on the north-west headland, the Champions'
## Walk on the west lawn, and rocks standing out in the sea.


static func put(c: CityBuilder, mb: SatScrap.MB, name: String, shadows := true, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mb.done(SatScrap.paint(c))
	mi.name = name
	mi.set_meta("mark", name)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else c).add_child(mi)
	Router.pulse()
	return mi


## The same for the parts that give light: one colour, one mesh.
static func lit(c: CityBuilder, mb: SatScrap.MB, name: String, col: Color, energy := 2.4, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mb.done(c.glow_mat(col, energy))
	mi.name = name
	mi.set_meta("mark", name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else c).add_child(mi)
	return mi


## Glass: one see-through mesh.
static func glass(c: CityBuilder, mb: SatScrap.MB, name: String, col: Color, parent: Node3D = null) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.roughness = 0.08
	m.metallic = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mb.done(m)
	mi.name = name
	mi.set_meta("mark", name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else c).add_child(mi)
	return mi


# ====================================================================== New Domino City

const ND_DECK := 15.6            # the top of the highway's road
const ND_RING := [[Vector3(0, 15, 54), 130.0, true], [Vector3(0, 15, -62), 130.0, true], [Vector3(-60, 15, -4), 126.0, false], [Vector3(60, 15, -4), 126.0, false]]
const ND_LOOP := [Vector3(-60, 0, 54), Vector3(60, 0, 54), Vector3(60, 0, -62), Vector3(-60, 0, -62)]
const ND_RAIL := 22.6            # the top of the train's beam


static func new_domino(c: CityBuilder) -> void:
	_nd_highway(c)
	_nd_skyline(c)
	_nd_towers(c)


## The ring was a flat slab on square posts. Now: every pillar has a foot and a flared head, the road
## has parapets with posts, a line of light runs under the deck, and portals stand over the lanes
## (they carry the Skyline's beam, and every other one a lane sign).
static func _nd_highway(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var conc := Color(0.66, 0.68, 0.74)
	var pale := Color(0.84, 0.86, 0.9)
	var dark := Color(0.17, 0.19, 0.25)
	var teal := Color(0.1, 0.62, 0.72)
	var mb := SatScrap.MB.new()
	var under := SatScrap.MB.new()
	var sign_a := SatScrap.MB.new()
	var sign_b := SatScrap.MB.new()
	for seg in ND_RING:
		var mid: Vector3 = seg[0]
		var length: float = seg[1]
		var long_x: bool = seg[2]
		var along := Vector3.RIGHT if long_x else Vector3.BACK
		var side := Vector3.BACK if long_x else Vector3.RIGHT
		var turn := id if long_x else Basis(Vector3.UP, PI * 0.5)
		# Pillars: a foot, a collar of light under the head, a head that opens out to carry the deck.
		for k in 5:
			var pp := mid + along * (-52.0 + k * 26.0)
			mb.cyl(1.9, 1.35, 1.1, Vector3(pp.x, 0.55, pp.z), id, conc, 8)
			mb.cyl(1.25, 3.6, 2.6, Vector3(pp.x, 13.1, pp.z), id, conc, 8, false)
			mb.cyl(1.32, 1.32, 0.5, Vector3(pp.x, 11.4, pp.z), id, dark, 8, false)
			under.cyl(1.36, 1.36, 0.16, Vector3(pp.x, 11.4, pp.z), id, Color.WHITE, 8, false)
		# Parapets on both edges, a post every 6.5 m.
		for e: float in [-1.0, 1.0]:
			mb.box(Vector3(length, 0.9, 0.34), Vector3(mid.x, ND_DECK + 0.45, mid.z) + side * e * 5.2, turn, pale)
			var posts := int(length / 6.5)
			for i in posts + 1:
				mb.box(Vector3(0.3, 1.5, 0.42), Vector3(mid.x, ND_DECK + 0.75, mid.z) + side * e * 5.2 + along * (-length * 0.5 + i * length / float(posts)), turn, dark)
		# A line of light under the deck, and the deck's edge beams.
		under.box(Vector3(length - 4.0, 0.08, 0.5), Vector3(mid.x, 14.36, mid.z), turn, Color.WHITE)
		for e2: float in [-1.0, 1.0]:
			mb.box(Vector3(length, 0.7, 0.5), Vector3(mid.x, 14.5, mid.z) + side * e2 * 4.4, turn, dark)
		# Portals over the lanes, 13 m apart.
		var n := int(length / 13.0)
		for i in n:
			var at := mid + along * (-length * 0.5 + 6.5 + i * 13.0)
			if absf(at.x) > 56.0 and absf(at.z - (54.0 if at.z > 0.0 else -62.0)) < 6.0:
				continue      # (the corners belong to the other pair of roads)
			for e3: float in [-1.0, 1.0]:
				mb.box(Vector3(0.4, 6.0, 0.4), Vector3(at.x, ND_DECK + 3.0, at.z) + side * e3 * 4.75, turn, dark)
				mb.box(Vector3(0.32, 1.9, 0.32), Vector3(at.x, ND_DECK + 5.2, at.z) + side * e3 * 4.1, turn * Basis(Vector3.RIGHT, e3 * 0.75), dark)
				mb.box(Vector3(0.46, 0.5, 0.46), Vector3(at.x, ND_DECK + 1.4, at.z) + side * e3 * 4.75, turn, teal)
			mb.box(Vector3(0.56, 0.56, 10.0), Vector3(at.x, ND_DECK + 6.2, at.z), turn, dark)
			mb.box(Vector3(0.6, 0.16, 10.0), Vector3(at.x, ND_DECK + 6.56, at.z), turn, teal)
			if i % 2 == 0:
				# A lane sign on each side of the beam: a dark board with a bar of light.
				for e4: float in [-1.0, 1.0]:
					mb.box(Vector3(0.14, 1.3, 3.4), Vector3(at.x, ND_DECK + 5.3, at.z) + side * e4 * 2.3, turn, dark)
					for face: float in [-1.0, 1.0]:
						var sm: SatScrap.MB = sign_a if e4 > 0.0 else sign_b
						sm.box(Vector3(0.04, 0.16, 3.0), Vector3(at.x, ND_DECK + 4.85, at.z) + side * e4 * 2.3 + along * face * 0.09, turn, Color.WHITE)
						sm.box(Vector3(0.04, 0.5, 0.5), Vector3(at.x, ND_DECK + 5.45, at.z) + side * (e4 * 2.3 + 0.9) + along * face * 0.09, turn, Color.WHITE)
	put(c, mb, "ND highway dressing")
	lit(c, under, "ND highway underlight", Color(0.72, 0.9, 1.0), 2.2)
	lit(c, sign_a, "ND lane signs a", Color("2de2e6"), 3.0)
	lit(c, sign_b, "ND lane signs b", Color("ff8a3a"), 3.0)


## The Skyline: a train on a beam above the highway, all the way round, with a station on the
## south side. It moves (LoopTrain), slows into the station, waits, and goes.
static func _nd_skyline(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var pale := Color(0.86, 0.88, 0.93)
	var dark := Color(0.15, 0.17, 0.23)
	var teal := Color(0.1, 0.62, 0.72)
	var mb := SatScrap.MB.new()
	var glow := SatScrap.MB.new()
	for seg in ND_RING:
		var mid: Vector3 = seg[0]
		var length: float = seg[1] - 6.0
		var turn := id if bool(seg[2]) else Basis(Vector3.UP, PI * 0.5)
		mb.box(Vector3(length, 0.8, 0.9), Vector3(mid.x, ND_RAIL - 0.4, mid.z), turn, pale)
		mb.box(Vector3(length, 0.26, 1.4), Vector3(mid.x, ND_RAIL - 0.9, mid.z), turn, teal)
		glow.box(Vector3(length, 0.06, 0.08), Vector3(mid.x, ND_RAIL - 0.55, mid.z) + (turn * Vector3(0, 0, 0.47)), turn, Color.WHITE)
		glow.box(Vector3(length, 0.06, 0.08), Vector3(mid.x, ND_RAIL - 0.55, mid.z) - (turn * Vector3(0, 0, 0.47)), turn, Color.WHITE)
	# The station, on the south road: two platforms beside the beam, a roof on slim posts, glass
	# screens, and a stair tower down the outside of the highway.
	var st := Vector3(-22.0, ND_RAIL, 54.0)
	var gl := SatScrap.MB.new()
	for e: float in [-1.0, 1.0]:
		mb.box(Vector3(30.0, 0.34, 3.0), st + Vector3(0, 0.25, e * 2.9), id, pale)
		mb.box(Vector3(30.0, 0.5, 0.3), st + Vector3(0, -0.1, e * 4.3), id, dark)
		glow.box(Vector3(30.0, 0.05, 0.14), st + Vector3(0, 0.43, e * 1.5), id, Color.WHITE)
		gl.box(Vector3(30.0, 1.5, 0.06), st + Vector3(0, 1.2, e * 4.3), id, Color.WHITE)
		for i in 6:
			mb.box(Vector3(0.22, 4.2, 0.22), st + Vector3(-13.5 + i * 5.4, 2.5, e * 4.1), id, pale)
	mb.box(Vector3(31.0, 0.22, 10.2), st + Vector3(0, 4.7, 0), id, dark)
	mb.box(Vector3(31.4, 0.9, 0.5), st + Vector3(0, 4.95, 5.1), id, teal)
	mb.box(Vector3(31.4, 0.9, 0.5), st + Vector3(0, 4.95, -5.1), id, teal)
	for e5: float in [-1.0, 1.0]:
		mb.box(Vector3(0.5, 0.9, 10.2), st + Vector3(e5 * 15.5, 4.95, 0), id, teal)
		mb.box(Vector3(30.0, 0.9, 0.24), st + Vector3(0, 0.1, e5 * 4.42), id, teal)
	glow.box(Vector3(31.0, 0.1, 0.1), st + Vector3(0, 4.5, 5.1), id, Color.WHITE)
	glow.box(Vector3(31.0, 0.1, 0.1), st + Vector3(0, 4.5, -5.1), id, Color.WHITE)
	# (the tower stands outside the highway, on the far side from the city: a lift shaft and landings)
	mb.box(Vector3(3.6, ND_RAIL + 4.6, 3.6), Vector3(st.x + 9.0, (ND_RAIL + 4.6) * 0.5, 61.6), id, dark)
	mb.box(Vector3(3.9, 0.4, 3.9), Vector3(st.x + 9.0, ND_RAIL + 4.8, 61.6), id, pale)
	gl.box(Vector3(3.7, ND_RAIL + 3.0, 0.08), Vector3(st.x + 9.0, (ND_RAIL + 3.0) * 0.5 + 1.0, 59.75), id, Color.WHITE)
	mb.box(Vector3(2.4, 0.3, 3.0), Vector3(st.x + 9.0, ND_RAIL + 0.25, 58.6), id, pale)
	glow.box(Vector3(0.1, ND_RAIL + 3.0, 0.1), Vector3(st.x + 7.2, (ND_RAIL + 3.0) * 0.5 + 1.0, 59.8), id, Color.WHITE)
	glow.box(Vector3(0.1, ND_RAIL + 3.0, 0.1), Vector3(st.x + 10.8, (ND_RAIL + 3.0) * 0.5 + 1.0, 59.8), id, Color.WHITE)
	put(c, mb, "ND skyline line")
	lit(c, glow, "ND skyline lights", Color(0.55, 0.9, 1.0), 2.6)
	glass(c, gl, "ND skyline glass", Color(0.7, 0.9, 1.0, 0.2))
	c.neon_sign("SKYLINE", st + Vector3(0, 4.95, -5.37), Color(1.0, 1.0, 1.0), 130, PI, false)
	c.neon_sign("SKYLINE", st + Vector3(0, 4.95, 5.37), Color(1.0, 1.0, 1.0), 130, 0.0, false)
	# The train: three cars, each one mesh and its lights.
	var train := LoopTrain.new()
	train.name = "SkylineTrain"
	c.add_child(train)
	for k in 3:
		var car := Node3D.new()
		train.add_child(car)
		var cb := SatScrap.MB.new()
		var cl := SatScrap.MB.new()
		var nose := 0.7 if k == 0 else 1.0
		var tail := 0.7 if k == 2 else 1.0
		# (a car stands along its own z: the front is +z)
		cb.box(Vector3(2.7, 0.5, 9.0), Vector3(0, 0.55, 0), id, dark)
		cb.box(Vector3(2.7, 1.5, 8.8), Vector3(0, 1.5, 0), id, Color(0.93, 0.95, 0.98))
		cb.box(Vector3(2.5, 0.5, 8.4), Vector3(0, 2.45, 0), id, Color(0.8, 0.83, 0.9), 0.86)
		cb.box(Vector3(2.74, 0.62, 8.2 * minf(nose, tail)), Vector3(0, 1.72, 0), id, Color(0.1, 0.13, 0.2))
		cb.box(Vector3(2.76, 0.3, 8.9), Vector3(0, 0.98, 0), id, teal)
		cb.box(Vector3(2.76, 0.1, 8.9), Vector3(0, 2.22, 0), id, Color(1.0, 0.55, 0.2))
		for sx: float in [-1.0, 1.0]:
			cb.box(Vector3(0.3, 0.9, 7.6), Vector3(sx * 0.8, 0.1, 0), id, dark)      # (the skirts that grip the beam)
			for w in 5:
				cl.box(Vector3(0.03, 0.4, 1.05), Vector3(sx * 1.39, 1.74, -3.2 + w * 1.6), id, Color.WHITE)
		if k == 0:
			cb.box(Vector3(2.3, 1.2, 0.9), Vector3(0, 1.45, 4.75), Basis(Vector3.RIGHT, -0.5), Color(0.1, 0.13, 0.2))
			cl.box(Vector3(1.6, 0.14, 0.06), Vector3(0, 0.9, 4.95), id, Color.WHITE)
		if k == 2:
			cb.box(Vector3(2.3, 1.2, 0.9), Vector3(0, 1.45, -4.75), Basis(Vector3.RIGHT, 0.5), Color(0.1, 0.13, 0.2))
		put(c, cb, "ND train car %d" % k, true, car)
		lit(c, cl, "ND train lights %d" % k, Color(1.0, 0.95, 0.8) if k > 0 else Color(0.8, 0.95, 1.0), 2.2, car)
		train.cars.append(car)
	for p in ND_LOOP:
		train.corners.append(Vector3((p as Vector3).x, ND_RAIL, (p as Vector3).z))
	train.station = (st.x + 60.0) + 9.6      # (the middle car at the middle of the platform)
	train.start(train.station, 9.0)           # (it is standing at its platform when you arrive, and leaves soon after)


## Three towers beyond the ring, one at the end of each long view: the Spire to the north behind
## the stadium, the Twins to the east, the Sail to the west. Tall enough to stand over the rest.
static func _nd_towers(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var mb := SatScrap.MB.new()
	var glow := SatScrap.MB.new()
	var warm := SatScrap.MB.new()
	var steel := Color(0.6, 0.66, 0.76)
	var deep := Color(0.2, 0.25, 0.36)
	var pale := Color(0.86, 0.89, 0.95)
	# The Spire: eight-sided, stepping in three times, a needle and three rings of light.
	var sp := Vector3(6.0, 0, -142.0)
	var y := 0.0
	for stp in [[13.0, 11.5, 62.0], [10.5, 9.0, 40.0], [7.6, 5.6, 30.0], [3.6, 1.2, 18.0]]:
		mb.cyl(float(stp[0]), float(stp[1]), float(stp[2]), sp + Vector3(0, y + float(stp[2]) * 0.5, 0), id, deep if int(y) % 2 == 0 else steel, 8)
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			var r := (float(stp[0]) + float(stp[1])) * 0.5 * 0.94
			glow.box(Vector3(0.22, float(stp[2]) - 3.0, 0.22), sp + Vector3(cos(a) * r, y + float(stp[2]) * 0.5, sin(a) * r), Basis(Vector3.UP, -a), Color.WHITE)
		y += float(stp[2])
		mb.cyl(float(stp[1]) + 1.1, float(stp[1]) + 1.1, 0.9, sp + Vector3(0, y, 0), id, pale, 8)
		warm.torus(float(stp[1]) + 1.5, 0.6, sp + Vector3(0, y + 0.2, 0), id, Color.WHITE, 16, 5)
	mb.cyl(0.5, 0.06, 26.0, sp + Vector3(0, y + 13.0, 0), id, pale, 6)
	# The Twins: two slim towers, two bridges between them, an arch of light over both.
	var tw := Vector3(142.0, 0, -6.0)
	for s: float in [-1.0, 1.0]:
		mb.box(Vector3(11.0, 118.0, 11.0), tw + Vector3(0, 59.0, s * 11.5), id, steel, 0.82)
		mb.box(Vector3(9.4, 10.0, 9.4), tw + Vector3(0, 123.0, s * 11.5), id, deep, 0.6)
		for k in 4:
			glow.box(Vector3(0.2, 112.0, 0.2), tw + Vector3((-1.0 if k < 2 else 1.0) * 5.1, 58.0, s * 11.5 + (-1.0 if k % 2 == 0 else 1.0) * 5.1), id, Color.WHITE)
	for by: float in [58.0, 92.0]:
		mb.box(Vector3(5.0, 3.4, 12.6), tw + Vector3(0, by, 0), id, pale)
		glow.box(Vector3(5.1, 0.3, 12.6), tw + Vector3(0, by - 1.9, 0), id, Color.WHITE)
	warm.torus(11.5, 0.9, tw + Vector3(0, 128.0, 0), Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, PI * 0.5), Color.WHITE, 20, 6)
	# The Sail: a slab that leans, cut to a point, with one edge of light.
	var sa := Vector3(-142.0, 0, 6.0)
	var lean := Basis(Vector3.RIGHT, 0.07)
	mb.box(Vector3(9.0, 96.0, 26.0), sa + lean * Vector3(0, 48.0, 0), lean, steel, 1.0)
	mb.box(Vector3(8.0, 40.0, 14.0), sa + lean * Vector3(0, 114.0, -5.0), lean * Basis(Vector3.RIGHT, 0.2), deep, 0.5)
	glow.box(Vector3(0.4, 132.0, 0.4), sa + lean * Vector3(4.7, 66.0, 13.2), lean, Color.WHITE)
	glow.box(Vector3(0.4, 96.0, 0.4), sa + lean * Vector3(-4.7, 48.0, 13.2), lean, Color.WHITE)
	for fl in 9:
		mb.box(Vector3(9.4, 0.5, 26.4), sa + lean * Vector3(0, 9.0 + fl * 10.0, 0), lean, pale)
	var far := put(c, mb, "ND landmark towers", false)
	far.extra_cull_margin = 40.0
	lit(c, glow, "ND tower lights", Color(0.5, 0.86, 1.0), 2.6)
	lit(c, warm, "ND tower rings", Color(1.0, 0.72, 0.38), 4.0)


# ====================================================================== Duel Academy

static func academy(c: CityBuilder) -> void:
	_ac_harbour(c)
	_ac_walk(c)
	_ac_sea(c)


static func _solid(c: CityBuilder, size: Vector3, at: Vector3, yaw := 0.0) -> void:
	if not c.make_solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	c.add_child(body)


## A rowing boat or a small sailing boat, bow toward +z, into `mb`.
static func _boat(mb: SatScrap.MB, at: Vector3, yaw: float, hull: Color, length := 3.6, sail := Color(-1, 0, 0)) -> void:
	var b := Basis(Vector3.UP, yaw)
	var w := length * 0.36
	var keel := b * Basis(Vector3.FORWARD, PI)      # (upside down: the narrow face is the bottom)
	mb.box(Vector3(w, 0.5, length * 0.7), at + b * Vector3(0, 0.25, -length * 0.1), keel, hull, 0.62)
	# The bow: three short pieces, each narrower, so it comes to a point.
	for k in 3:
		mb.box(Vector3(w * (0.78 - k * 0.24), 0.5, length * 0.1), at + b * Vector3(0, 0.25, length * (0.3 + k * 0.1)), keel, hull, 0.62)
	mb.box(Vector3(w * 1.04, 0.07, length * 0.72), at + b * Vector3(0, 0.52, -length * 0.1), b, hull.darkened(0.25))
	mb.box(Vector3(w * 0.84, 0.05, length * 0.66), at + b * Vector3(0, 0.3, -length * 0.1), b, hull.darkened(0.45))
	for t: float in [-0.28, 0.02]:
		mb.box(Vector3(w * 0.9, 0.05, 0.26), at + b * Vector3(0, 0.44, length * t), b, Color(0.62, 0.46, 0.3))
	if sail.r < 0.0:
		# Oars laid across the seats.
		for sx: float in [-1.0, 1.0]:
			mb.box(Vector3(0.06, 0.05, length * 0.72), at + b * Vector3(sx * w * 0.2, 0.5, -length * 0.08), b * Basis(Vector3.UP, sx * 0.07), Color(0.74, 0.6, 0.4))
			mb.box(Vector3(0.18, 0.03, 0.5), at + b * Vector3(sx * w * 0.23, 0.5, length * 0.3), b, Color(0.74, 0.6, 0.4))
	else:
		var mast := length * 1.25
		mb.cyl(0.05, 0.035, mast, at + b * Vector3(0, 0.5 + mast * 0.5, length * 0.08), b, Color(0.8, 0.78, 0.72), 5)
		mb.cyl(0.035, 0.035, length * 0.62, at + b * Vector3(0, 1.0, -length * 0.22), b * Basis(Vector3.RIGHT, PI * 0.5), Color(0.8, 0.78, 0.72), 5)
		var top := at + b * Vector3(0, 0.5 + mast * 0.96, length * 0.08)
		var tack := at + b * Vector3(0, 1.08, length * 0.06)
		var clew := at + b * Vector3(0.12, 1.08, -length * 0.52)
		var side := b * Vector3.RIGHT
		mb.tri(top, tack, clew, side, side, side, sail)
		mb.tri(top, tack, clew, -side, -side, -side, sail.darkened(0.12))
		var jib := at + b * Vector3(0, 0.62, length * 0.58)
		mb.tri(top + b * Vector3(0, -0.5, 0.03), tack + b * Vector3(0, -0.2, 0.1), jib, side, side, side, sail.lightened(0.1))
		mb.tri(top + b * Vector3(0, -0.5, 0.03), tack + b * Vector3(0, -0.2, 0.1), jib, -side, -side, -side, sail)


## The pier was a single plank into the sea. Now a small harbour west of it: a boardwalk along the
## sand, a boathouse with its slip, boats pulled up and boats at their moorings (they ride the
## swell), a breakwater of boulders with a beacon at its end, crates and mooring posts.
static func _ac_harbour(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var plank := Color(0.6, 0.44, 0.28)
	var plank_d := Color(0.44, 0.31, 0.2)
	var white := Color(0.93, 0.93, 0.9)
	var mb := SatScrap.MB.new()
	var glow := SatScrap.MB.new()
	# The boardwalk: boards with gaps, on posts, from beside the pier to the boathouse.
	for i in 22:
		mb.box(Vector3(0.74, 0.12, 3.6), Vector3(-3.4 - i * 0.8, 0.24 + (i % 3) * 0.012, 65.6), id, plank if i % 2 == 0 else plank.darkened(0.1))
	for i in 6:
		for sz: float in [-1.0, 1.0]:
			mb.cyl(0.14, 0.14, 1.3, Vector3(-3.6 - i * 3.3, 0.0, 65.6 + sz * 1.7), id, plank_d, 6)
	# Rope rail on the sea side: posts and a sagging rope (short pieces).
	for i in 7:
		var px := -3.6 - i * 2.75
		mb.cyl(0.07, 0.07, 1.0, Vector3(px, 0.8, 67.3), id, plank_d, 6)
		if i < 6:
			for k in 4:
				var u := (k + 0.5) / 4.0
				mb.box(Vector3(0.7, 0.04, 0.04), Vector3(px - 2.75 * u, 1.22 - sin(u * PI) * 0.16, 67.3), Basis(Vector3.FORWARD, (0.5 - u) * 0.36), Color(0.82, 0.74, 0.56))
	# The boathouse: plank walls, a roof with two slopes, the sea side open, a deck in front.
	var bh := Vector3(-25.0, 0.0, 62.6)
	var wall := Color(0.3, 0.5, 0.62)
	mb.box(Vector3(8.4, 0.3, 6.0), bh + Vector3(0, 0.3, 0), id, plank_d)
	mb.box(Vector3(8.0, 3.2, 0.22), bh + Vector3(0, 2.05, -2.8), id, wall)
	for sx: float in [-1.0, 1.0]:
		mb.box(Vector3(0.22, 3.2, 5.6), bh + Vector3(sx * 3.9, 2.05, 0), id, wall)
		mb.box(Vector3(1.5, 3.2, 0.22), bh + Vector3(sx * 3.25, 2.05, 2.8), id, wall)
		mb.box(Vector3(4.9, 0.16, 6.8), bh + Vector3(sx * 2.15, 4.55, 0), Basis(Vector3.FORWARD, -sx * 0.52), Color(0.72, 0.3, 0.24))
		for k in 5:
			mb.box(Vector3(0.1, 3.0, 0.26), bh + Vector3(sx * 4.02, 2.05, -2.2 + k * 1.1), id, white)
	mb.box(Vector3(5.0, 0.7, 0.22), bh + Vector3(0, 3.3, 2.8), id, wall)
	mb.box(Vector3(8.6, 0.22, 0.3), bh + Vector3(0, 3.72, 2.86), id, white)
	mb.box(Vector3(0.3, 0.3, 7.0), bh + Vector3(0, 5.72, 0), id, white)
	mb.box(Vector3(4.6, 3.0, 0.1), bh + Vector3(0, 1.9, -2.6), id, Color(0.08, 0.1, 0.13))      # (the dark inside)
	# Lifebuoys either side of the door, a lamp over it.
	for sx2: float in [-1.0, 1.0]:
		mb.torus(0.34, 0.09, bh + Vector3(sx2 * 3.25, 2.3, 2.96), Basis(Vector3.RIGHT, PI * 0.5), Color(0.9, 0.25, 0.2), 10, 5)
	glow.box(Vector3(0.5, 0.16, 0.2), bh + Vector3(0, 3.5, 3.0), id, Color.WHITE)
	# The slip: planks going down into the water, two rails, a boat on it.
	for i in 9:
		mb.box(Vector3(3.2, 0.1, 1.05), bh + Vector3(0, 0.36 - i * 0.14, 3.7 + i * 1.1), Basis(Vector3.RIGHT, 0.125), plank if i % 2 == 0 else plank.darkened(0.12))
	for sx3: float in [-1.0, 1.0]:
		mb.box(Vector3(0.14, 0.14, 10.2), bh + Vector3(sx3 * 1.1, -0.1, 8.2), Basis(Vector3.RIGHT, 0.125), Color(0.3, 0.3, 0.33))
	_boat(mb, bh + Vector3(0, 0.12, 5.2), 0.0, Color(0.86, 0.3, 0.24))
	# Boats pulled up on the sand, crates, a rack of oars, mooring posts.
	_boat(mb, Vector3(-16.5, 0.05, 61.6), 2.5, Color(0.26, 0.5, 0.74))
	_boat(mb, Vector3(-12.8, 0.05, 62.4), 2.9, Color(0.92, 0.82, 0.4))
	for cr in [[-5.2, 64.4, 0.2, 0.7], [-6.1, 64.6, 0.9, 0.55], [-5.6, 64.5, 0.5, 0.5], [-19.4, 64.3, 0.1, 0.72], [-20.4, 64.6, 0.6, 0.6]]:
		var up := 0.3 + float(cr[3]) * 0.5 + (0.56 if cr == [-5.6, 64.5, 0.5, 0.5] else 0.0)
		mb.box(Vector3.ONE * float(cr[3]), Vector3(float(cr[0]), up, float(cr[1])), Basis(Vector3.UP, float(cr[2])), Color(0.66, 0.5, 0.3))
	for i in 5:
		mb.cyl(0.03, 0.03, 2.6, Vector3(-9.2 - i * 0.3, 1.5, 64.1), Basis(Vector3.FORWARD, 0.16), Color(0.78, 0.64, 0.42), 5)
	mb.box(Vector3(1.9, 0.08, 0.08), Vector3(-9.8, 1.6, 64.1), id, plank_d)
	for sx4: float in [-1.0, 1.0]:
		mb.cyl(0.05, 0.05, 1.7, Vector3(-9.8 + sx4 * 0.9, 0.9, 64.0), id, plank_d, 5)
	# The harbour mast: a flag in the school's three colours.
	mb.cyl(0.09, 0.06, 8.0, Vector3(-2.9, 4.2, 63.4), id, white, 6)
	for k in 3:
		mb.box(Vector3(1.5, 0.34, 0.04), Vector3(-3.75, 7.75 - k * 0.36, 63.4), id, [Color(0.86, 0.22, 0.18), Color(0.95, 0.76, 0.16), Color(0.2, 0.45, 0.9)][k])
	# The breakwater: boulders in a curve out from the west shore, a beacon on the last of them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 30:
		var u2 := i / 29.0
		var p := Vector3(lerpf(-41.0, -11.0, u2), 0, lerpf(71.0, 91.0, u2) + sin(u2 * PI) * 5.5)
		var s := rng.randf_range(1.5, 2.7)
		var g := rng.randf_range(0.42, 0.6)
		mb.cyl(s * 0.72, s * rng.randf_range(0.36, 0.56), s * 0.95, p + Vector3(rng.randf_range(-0.7, 0.7), -0.35 + rng.randf() * 0.3, rng.randf_range(-0.7, 0.7)),
				Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), Color(g, g * 0.98, g * 0.95), 6)
		if i % 3 == 0:
			mb.cyl(s * 0.5, s * 0.3, s * 0.7, p + Vector3(rng.randf_range(-1.6, 1.6), -0.5, rng.randf_range(-1.6, 1.6)), Basis.from_euler(Vector3(0.3, rng.randf() * TAU, 0.2)), Color(g * 0.9, g * 0.9, g * 0.9), 5)
	var tip := Vector3(-11.0, 0.5, 91.0)
	mb.cyl(1.5, 1.3, 0.7, tip + Vector3(0, 0.35, 0), id, Color(0.6, 0.6, 0.6), 8)
	for k2 in 4:
		mb.cyl(0.62 - k2 * 0.06, 0.56 - k2 * 0.06, 1.0, tip + Vector3(0, 1.2 + k2 * 1.0, 0), id, white if k2 % 2 == 0 else Color(0.2, 0.62, 0.42), 8)
	mb.cyl(0.6, 0.6, 0.1, tip + Vector3(0, 4.75, 0), id, Color(0.25, 0.27, 0.3), 8)
	glow.cyl(0.3, 0.3, 0.6, tip + Vector3(0, 5.1, 0), id, Color.WHITE, 8)
	mb.cyl(0.42, 0.05, 0.5, tip + Vector3(0, 5.65, 0), id, Color(0.2, 0.62, 0.42), 8)
	put(c, mb, "AC harbour")
	lit(c, glow, "AC harbour lights", Color(0.55, 1.0, 0.7), 3.0)
	_solid(c, Vector3(8.2, 3.6, 5.8), bh + Vector3(0, 1.8, 0))
	_solid(c, Vector3(2.0, 1.2, 4.0), Vector3(-16.5, 0.6, 61.6), 2.5)
	_solid(c, Vector3(2.0, 1.2, 4.0), Vector3(-12.8, 0.6, 62.4), 2.9)
	c.neon_sign("BOATHOUSE", bh + Vector3(0, 3.3, 2.94), Color("ffe9a8"), 54, 0.0, false)
	# Boats at their moorings inside the breakwater: each its own node, so it can ride the swell.
	var bob: Array = c.get("_bobbers") if c.get("_bobbers") != null else []
	for bt in [[Vector3(-20.0, -0.5, 80.5), 0.5, Color(0.95, 0.95, 0.92), Color(0.96, 0.96, 0.92), 4.6], [Vector3(-28.5, -0.5, 78.0), -0.4, Color(0.2, 0.4, 0.7), Color(0.98, 0.9, 0.7), 4.0],
			[Vector3(-14.5, -0.5, 84.5), 1.3, Color(0.85, 0.32, 0.26), Color(-1, 0, 0), 3.4]]:
		var holder := Node3D.new()
		holder.position = bt[0]
		c.add_child(holder)
		var bm := SatScrap.MB.new()
		_boat(bm, Vector3.ZERO, float(bt[1]), bt[2], float(bt[4]), bt[3])
		put(c, bm, "AC moored boat", true, holder)
		bob.append([holder, (bt[0] as Vector3).y])


## The Champions' Walk, on the south-west lawn: a ring of paving round a dais, seven plinths in an
## arc, and over each a card of light turning slowly (frames of light: no pictures, no monsters).
static func _ac_walk(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var ctr := Vector3(-19.0, 0.0, 47.0)
	var stone := Color(0.8, 0.77, 0.7)
	var stone_d := Color(0.6, 0.58, 0.54)
	var mb := SatScrap.MB.new()
	var gold := SatScrap.MB.new()
	# The floor: a round of paving with a darker rim, a way in from the main path, a low dais.
	mb.cyl(9.6, 9.6, 0.1, ctr + Vector3(0, 0.13, 0), id, stone_d, 32)
	mb.cyl(8.9, 8.9, 0.1, ctr + Vector3(0, 0.15, 0), id, stone, 32)
	mb.box(Vector3(8.4, 0.1, 3.0), Vector3(-6.6, 0.14, 47.0), id, stone)
	mb.cyl(2.6, 2.9, 0.34, ctr + Vector3(0, 0.36, 0), id, stone_d, 16)
	mb.cyl(2.2, 2.2, 0.12, ctr + Vector3(0, 0.58, 0), id, stone, 16)
	gold.torus(2.0, 0.07, ctr + Vector3(0, 0.66, 0), id, Color.WHITE, 24, 4)
	gold.torus(8.6, 0.06, ctr + Vector3(0, 0.22, 0), id, Color.WHITE, 40, 4)
	# The school's three colours as tall banners behind the arc.
	for k in 3:
		var ab := PI + (k - 1) * 0.5
		var bp := ctr + Vector3(cos(ab) * 8.2, 0, sin(ab) * 8.2)
		mb.cyl(0.1, 0.07, 6.4, bp + Vector3(0, 3.2, 0), id, Color(0.84, 0.84, 0.82), 6)
		mb.box(Vector3(0.06, 3.6, 1.3), bp + Vector3(0, 4.3, 0) + Basis(Vector3.UP, -ab) * Vector3(0, 0, 0.75), Basis(Vector3.UP, -ab),
				[Color(0.84, 0.2, 0.17), Color(0.95, 0.74, 0.15), Color(0.2, 0.44, 0.9)][k])
	# Benches facing the dais.
	for k2 in 2:
		var ae := -0.55 + k2 * 1.1
		var ep := ctr + Vector3(cos(ae) * 6.6, 0, sin(ae) * 6.6)
		var eb := Basis(Vector3.UP, -ae + PI * 0.5)
		mb.box(Vector3(2.4, 0.1, 0.6), ep + Vector3(0, 0.62, 0), eb, Color(0.56, 0.4, 0.26))
		for sx: float in [-1.0, 1.0]:
			mb.box(Vector3(0.14, 0.45, 0.5), ep + Vector3(0, 0.38, 0) + eb * Vector3(sx * 0.95, 0, 0), eb, stone_d)
	# Seven plinths in an arc on the west side, each with its card of light.
	var spin: Array = c.get("_spinners") if c.get("_spinners") != null else []
	var tints := [Color("ffd166"), Color("7cdcff"), Color("ff8a7a"), Color("b48cff"), Color("7cf0a8"), Color("7cdcff"), Color("ffd166")]
	for i in 7:
		var a := PI * 0.5 + (i + 0.5) / 7.0 * PI
		var pp := ctr + Vector3(cos(a) * 6.9, 0, sin(a) * 6.9)
		mb.cyl(0.62, 0.74, 0.3, pp + Vector3(0, 0.32, 0), id, stone_d, 8)
		mb.cyl(0.46, 0.52, 0.9, pp + Vector3(0, 0.92, 0), id, stone, 8)
		mb.cyl(0.6, 0.5, 0.14, pp + Vector3(0, 1.44, 0), id, stone_d, 8)
		gold.torus(0.5, 0.04, pp + Vector3(0, 1.54, 0), id, Color.WHITE, 12, 4)
		# The card: a frame of light and a faint face, on a node of its own that turns.
		var holder := Node3D.new()
		holder.position = pp + Vector3(0, 2.75, 0)
		holder.rotation.y = -a
		holder.set_meta("spin", 0.35 if i % 2 == 0 else -0.28)
		c.add_child(holder)
		var cm := SatScrap.MB.new()
		for e: float in [-1.0, 1.0]:
			cm.box(Vector3(1.16, 0.06, 0.05), Vector3(0, e * 0.83, 0), id, Color.WHITE)
			cm.box(Vector3(0.06, 1.72, 0.05), Vector3(e * 0.55, 0, 0), id, Color.WHITE)
		cm.box(Vector3(0.86, 0.05, 0.04), Vector3(0, 0.08, 0), id, Color.WHITE)
		cm.box(Vector3(0.86, 0.72, 0.012), Vector3(0, 0.38, 0), id, Color.WHITE)
		for r in 3:
			cm.box(Vector3(0.7 - r * 0.12, 0.035, 0.03), Vector3(-0.06 * r, -0.2 - r * 0.2, 0), id, Color.WHITE)
		lit(c, cm, "AC walk card", tints[i], 2.2, holder)
		spin.append(holder)
		_solid(c, Vector3(1.1, 1.6, 1.1), pp + Vector3(0, 0.8, 0))
	put(c, mb, "AC champions walk")
	lit(c, gold, "AC walk inlay", Color(1.0, 0.82, 0.4), 1.6)
	_solid(c, Vector3(4.6, 0.6, 4.6), ctr + Vector3(0, 0.3, 0))
	c.neon_sign("CHAMPIONS' WALK", ctr + Vector3(0, 1.25, 2.95), Color("ffe9a8"), 48, 0.0, false)
	if "no_grass" in c:
		c.no_grass.append(Rect2(ctr.x - 9.6, ctr.z - 9.6, 19.2, 19.2))


## Out in the sea: the Observatory Rock to the west (a dome on a crag, with a jetty), and rocks
## standing in the water round the island, so the horizon is not a bare line.
static func _ac_sea(c: CityBuilder) -> void:
	var id := Basis.IDENTITY
	var mb := SatScrap.MB.new()
	var glow := SatScrap.MB.new()
	var warm := SatScrap.MB.new()
	var rk := Vector3(-124.0, 0.0, 10.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7171
	# The crag: rings of rock, each smaller and a little off the one below.
	var y := -2.0
	var r := 21.0
	var off := Vector3.ZERO
	for k in 5:
		var h := 4.6 - k * 0.3
		var g := 0.4 + k * 0.035
		mb.cyl(r, r * 0.8, h, rk + off + Vector3(0, y + h * 0.5, 0), Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05))), Color(g, g * 0.97, g * 0.92), 9, true, Color(0.36, 0.5, 0.3) if k >= 3 else Color(g * 1.1, g * 1.05, g))
		y += h
		r *= 0.76
		off += Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
	for k2 in 9:
		var a := rng.randf() * TAU
		var d := rng.randf_range(15.0, 24.0)
		var s := rng.randf_range(2.0, 5.0)
		mb.cyl(s, s * 0.45, s * 1.5, rk + Vector3(cos(a) * d, -1.0 + s * 0.4, sin(a) * d), Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))), Color(0.42, 0.41, 0.39), 6)
	var top := rk + off + Vector3(0, y, 0)
	# The observatory: a white drum, a ring of windows, a dome in four steps with its slit, the barrel.
	mb.cyl(6.6, 6.6, 0.5, top + Vector3(0, 0.25, 0), id, Color(0.7, 0.7, 0.68), 16)
	mb.cyl(5.6, 5.6, 4.4, top + Vector3(0, 2.7, 0), id, Color(0.94, 0.94, 0.9), 16)
	mb.cyl(5.9, 5.9, 0.4, top + Vector3(0, 5.1, 0), id, Color(0.72, 0.74, 0.76), 16)
	for k3 in 8:
		var aw := TAU * k3 / 8.0
		warm.box(Vector3(0.9, 1.3, 0.1), top + Vector3(cos(aw) * 5.62, 2.9, sin(aw) * 5.62), Basis(Vector3.UP, -aw + PI * 0.5), Color.WHITE)
	var dome := Color(0.42, 0.66, 0.66)
	var dy := 5.3
	for stp in [[5.7, 5.2, 1.5], [5.2, 4.2, 1.4], [4.2, 2.8, 1.2], [2.8, 0.6, 0.9]]:
		mb.cyl(float(stp[0]), float(stp[1]), float(stp[2]), top + Vector3(0, dy + float(stp[2]) * 0.5, 0), id, dome, 16)
		dy += float(stp[2])
	var slit := Basis(Vector3.UP, 0.5)      # (it looks east-south-east, toward the island)
	mb.box(Vector3(1.5, 5.4, 0.5), top + slit * Vector3(0, 7.6, 4.2) , slit * Basis(Vector3.RIGHT, 0.62), Color(0.07, 0.08, 0.1))
	mb.cyl(0.55, 0.7, 5.2, top + slit * Vector3(0, 8.4, 3.6), slit * Basis(Vector3.RIGHT, 0.75), Color(0.85, 0.85, 0.82), 8)
	glow.cyl(0.25, 0.25, 0.5, top + Vector3(0, dy + 0.5, 0), id, Color.WHITE, 6)
	mb.cyl(0.07, 0.07, 1.0, top + Vector3(0, dy, 0), id, Color(0.3, 0.3, 0.3), 5)
	# The way up: a jetty at the water, flights of steps along the crag (seen from the island's shore).
	var jt := rk + Vector3(19.0, 0.0, 3.0)
	mb.box(Vector3(11.0, 0.22, 2.2), jt + Vector3(4.0, 0.25, 0), id, Color(0.56, 0.42, 0.28))
	for k4 in 4:
		for sz: float in [-1.0, 1.0]:
			mb.cyl(0.14, 0.14, 2.2, jt + Vector3(0.5 + k4 * 2.6, -0.6, sz * 0.95), id, Color(0.4, 0.3, 0.2), 5)
	for fl in 3:
		var from := rk + Vector3(18.0 - fl * 5.0, 1.0 + fl * 4.6, 3.0 + (fl % 2) * 3.0)
		for st in 8:
			mb.box(Vector3(0.7, 0.2, 1.6), from + Vector3(-st * 0.62, st * 0.56, 0), id, Color(0.74, 0.72, 0.68))
	_boat(mb, jt + Vector3(8.6, -0.5, 2.0), 1.4, Color(0.9, 0.9, 0.86), 4.2, Color(0.96, 0.94, 0.86))
	var far := put(c, mb, "AC observatory rock", false)
	far.extra_cull_margin = 20.0
	lit(c, glow, "AC observatory beacon", Color(1.0, 0.3, 0.25), 4.0)
	lit(c, warm, "AC observatory windows", Color(1.0, 0.86, 0.55), 1.8)
	# Rocks standing in the sea (the game's own weathered rock), away from where the ferry comes in.
	var cliff := c.mat(Color(0.47, 0.46, 0.44), 0.95)
	for sp in [[104.0, -52.0, 9.0, 17.0, 11], [118.0, 6.0, 6.0, 11.0, 12], [96.0, 62.0, 7.0, 13.0, 13], [-70.0, 96.0, 6.5, 10.0, 14], [-104.0, 70.0, 5.0, 8.0, 15],
			[60.0, 112.0, 5.5, 9.0, 16], [126.0, -30.0, 4.5, 7.0, 17], [-92.0, -74.0, 8.0, 14.0, 18]]:
		c.rock(Vector3(float(sp[0]), float(sp[3]) * 0.28 - 1.0, float(sp[1])), Vector3(float(sp[2]) * 1.5, float(sp[3]) * 1.5, float(sp[2]) * 1.3), cliff, 900 + int(sp[4]), float(sp[4]) * 1.7)
		c.rock(Vector3(float(sp[0]) + float(sp[2]) * 0.9, float(sp[3]) * 0.1 - 1.0, float(sp[1]) + float(sp[2]) * 0.6), Vector3(float(sp[2]) * 0.7, float(sp[3]) * 0.5, float(sp[2]) * 0.7), cliff, 950 + int(sp[4]), float(sp[4]) * 0.9)
		Router.pulse()

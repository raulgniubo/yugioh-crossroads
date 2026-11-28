class_name CityPolish
extends RefCounted
## (0.88.0) The small things on the ground that make a place look lived in rather than laid out:
## kerbs, inlaid paving, worn patches, manholes, lane arrows and bollards in a city; shells, pebbles,
## driftwood, starfish, seaweed and beach grass on a shore; patches of longer grass and edging
## stones in a lawn. Raul asked for New Domino and the Academy "al nivel de Satellite nuevo": this
## is the same idea as SatScrap (each kind of thing ONE small mesh, drawn many times with its own
## colour), for places that are clean.
## Nothing here has a collision body: all of it is flat, low or thin, and none of it is in the
## way of walking, of the walkways people follow or of the camera.

static var _meshes := {}


static func mesh(kind: String, c: CityBuilder) -> ArrayMesh:
	if _meshes.has(kind) and is_instance_valid(_meshes[kind]):
		return _meshes[kind]
	var mb := SatScrap.MB.new()
	var w := Color.WHITE
	var id := Basis.IDENTITY
	match kind:
		"tile":
			mb.box(Vector3(1, 0.02, 1), Vector3(0, 0.01, 0), id, w)
		"block":
			mb.box(Vector3(1, 1, 1), Vector3(0, 0.5, 0), id, w)
		"mast":
			# A road lamp: a thin post, an arm out over the lane, a pale head.
			mb.box(Vector3(0.16, 3.4, 0.16), Vector3(0, 1.7, 0), id, w)
			mb.box(Vector3(0.12, 0.12, 1.5), Vector3(0, 3.36, 0.7), id, w)
			mb.box(Vector3(0.3, 0.1, 0.6), Vector3(0, 3.28, 1.3), id, Color(1.0, 1.0, 1.0))
		"disc":
			mb.cyl(0.5, 0.5, 0.02, Vector3(0, 0.01, 0), id, w, 12)
		"kerb":
			mb.box(Vector3(1, 0.11, 0.24), Vector3(0, 0.055, 0), id, w, 0.86)
		"manhole":
			mb.cyl(0.5, 0.5, 0.02, Vector3(0, 0.01, 0), id, Color(0.55, 0.55, 0.55), 12)
			mb.cyl(0.4, 0.4, 0.024, Vector3(0, 0.012, 0), id, w, 12)
			for k in 3:
				mb.box(Vector3(0.62, 0.028, 0.05), Vector3(0, 0.014, (k - 1) * 0.2), id, Color(0.6, 0.6, 0.6))
		"grate":
			mb.box(Vector3(1, 0.02, 1), Vector3(0, 0.01, 0), id, Color(0.7, 0.7, 0.7))
			mb.box(Vector3(0.84, 0.024, 0.84), Vector3(0, 0.012, 0), id, Color(0.25, 0.25, 0.25))
			for k in 5:
				mb.box(Vector3(0.8, 0.03, 0.05), Vector3(0, 0.015, (k - 2) * 0.17), id, Color(0.62, 0.62, 0.62))
		"arrow":
			mb.box(Vector3(0.22, 0.014, 1.5), Vector3(0, 0.007, 0.35), id, w)
			mb.box(Vector3(0.2, 0.014, 0.9), Vector3(-0.26, 0.007, -0.62), SatScrap.rot(-0.7), w)
			mb.box(Vector3(0.2, 0.014, 0.9), Vector3(0.26, 0.007, -0.62), SatScrap.rot(0.7), w)
		"bollard":
			mb.cyl(0.09, 0.08, 0.72, Vector3(0, 0.36, 0), id, w, 8)
			mb.cyl(0.095, 0.095, 0.07, Vector3(0, 0.6, 0), id, Color(0.25, 0.75, 1.0), 8, false)
			mb.cyl(0.14, 0.12, 0.05, Vector3(0, 0.025, 0), id, Color(0.6, 0.6, 0.6), 8)
		"stone":
			mb.cyl(0.5, 0.3, 0.42, Vector3(0, 0.17, 0), SatScrap.rot(0.0, 0.08, 0.05), w, 6, true, Color(0.9, 0.9, 0.9))
		"shell":
			mb.cyl(0.5, 0.06, 0.16, Vector3(0, 0.05, 0), SatScrap.rot(0.0, 0.5), w, 7, true, Color(0.92, 0.85, 0.85))
		"star":
			for k in 5:
				var a := TAU * k / 5.0
				mb.box(Vector3(0.16, 0.05, 0.5), Vector3(sin(a) * 0.24, 0.025, cos(a) * 0.24), SatScrap.rot(a), w, 0.5)
			mb.cyl(0.14, 0.1, 0.07, Vector3(0, 0.035, 0), id, w, 6)
		"log":
			mb.cyl(0.11, 0.08, 1.0, Vector3(0, 0.1, 0), SatScrap.rot(0.0, PI * 0.5), w, 7, true, Color(0.85, 0.78, 0.66))
			mb.cyl(0.05, 0.03, 0.32, Vector3(0.12, 0.2, 0.2), SatScrap.rot(0.0, 0.7, 0.5), w, 5)
		"tuft":
			for k in 6:
				var a2 := TAU * k / 6.0 + 0.3
				mb.box(Vector3(0.05, 0.6, 0.012), Vector3(sin(a2) * 0.09, 0.28, cos(a2) * 0.09), SatScrap.rot(a2, 0.0, 0.0) * Basis(Vector3.RIGHT, 0.32), Color(1, 1, 1) if k % 2 == 0 else Color(0.82, 0.9, 0.7), 0.15)
		"weed":
			mb.cyl(0.5, 0.42, 0.016, Vector3(0, 0.008, 0), id, w, 7)
			mb.cyl(0.24, 0.2, 0.02, Vector3(0.33, 0.01, 0.2), id, Color(0.8, 0.9, 0.7), 6)
			mb.cyl(0.2, 0.16, 0.02, Vector3(-0.3, 0.01, -0.26), id, Color(0.7, 0.85, 0.7), 6)
	var m := mb.done(SatScrap.paint(c))
	_meshes[kind] = m
	return m


class Kit:
	var items := {}

	func put(kind: String, at: Vector3, yaw: float, size: Vector3, col: Color) -> void:
		if not items.has(kind):
			items[kind] = []
		(items[kind] as Array).append([Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), at), col])

	func count() -> int:
		var n := 0
		for k in items:
			n += (items[k] as Array).size()
		return n

	func commit(c: CityBuilder, far := 120.0) -> void:
		for kind in items:
			var list: Array = items[kind]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = CityPolish.mesh(kind, c)
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i][0])
				mm.set_instance_color(i, list[i][1])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.name = "Polish_" + kind
			mmi.set_meta("polish", kind)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# (small things: from far away they are not drawn at all)
			mmi.visibility_range_end = far
			mmi.visibility_range_end_margin = 10.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			c.add_child(mmi)


## How much of it: the "detail" setting (lowest: under half).
static func _amount() -> float:
	return [0.45, 0.7, 1.0, 1.0][clampi(int(Settings.gfx.get("detail", 2)), 0, 3)]


static var last_count := 0      # (the tests look at this)


# ------------------------------------------------------------------ New Domino

## New Domino: the boulevard runs along z (x from -5.5 to 5.5), the cross street along x (z from
## -0.5 to 8.5), the pale paving goes out to 52 each way. The round plaza is at `plaza`.
static func new_domino(c: CityBuilder, plaza: Vector3) -> void:
	var kit := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8811
	var amt := _amount()
	var pale := Color(0.78, 0.81, 0.86)
	var deep := Color(0.4, 0.44, 0.52)
	var kerb := Color(0.86, 0.88, 0.92)
	var y_tile := 0.062
	var y_road := 0.082
	# Kerbs down both sides of both roads (not across the junction).
	for s: float in [-1.0, 1.0]:
		var z := -50.0
		while z < 50.0:
			if z + 2.0 < -0.9 or z > 8.9:
				kit.put("kerb", Vector3(s * 5.72, 0.06, z + 1.0), PI * 0.5, Vector3(1.98, 1, 1), kerb.darkened(rng.randf() * 0.08))
			z += 2.0
		var x := -50.0
		while x < 50.0:
			if x + 2.0 < -5.9 or x > 5.9:
				kit.put("kerb", Vector3(x + 1.0, 0.06, 4.0 + s * 4.72), 0.0, Vector3(1.98, 1, 1), kerb.darkened(rng.randf() * 0.08))
			x += 2.0
	# Inlaid bands across the pavement every few metres, and a darker course along the kerb.
	for s: float in [-1.0, 1.0]:
		var z2 := -48.0
		while z2 < 48.0:
			if z2 < -2.0 or z2 > 10.0:
				kit.put("tile", Vector3(s * 9.4, y_tile, z2), 0.0, Vector3(6.9, 1, 0.3), deep)
				kit.put("tile", Vector3(s * 9.4, y_tile, z2 + 0.42), 0.0, Vector3(6.9, 1, 0.08), pale.lightened(0.3))
			z2 += 6.0
		kit.put("tile", Vector3(s * 6.25, y_tile, -26.0), 0.0, Vector3(0.6, 1, 48.0), deep.lightened(0.12))
		kit.put("tile", Vector3(s * 6.25, y_tile, 29.5), 0.0, Vector3(0.6, 1, 41.0), deep.lightened(0.12))
		var x2 := -48.0
		while x2 < 48.0:
			if absf(x2) > 8.0:
				kit.put("tile", Vector3(x2, y_tile, 4.0 + s * 8.4), 0.0, Vector3(0.3, 1, 6.6), deep)
			x2 += 6.0
		for sx: float in [-1.0, 1.0]:
			kit.put("tile", Vector3(sx * 29.0, y_tile, 4.0 + s * 5.25), 0.0, Vector3(46.0, 1, 0.6), deep.lightened(0.12))
	# The paving is not one colour: slabs a touch lighter or darker, here and there, and rings round the plaza.
	for i in int(260 * amt):
		var p := Vector3(rng.randf_range(-51, 51), y_tile - 0.004, rng.randf_range(-51, 51))
		if absf(p.x) < 6.2 or (p.z > -1.2 and p.z < 9.2):
			continue
		var sz := float([1.0, 2.0, 2.0, 3.0][rng.randi() % 4])
		p.x = snappedf(p.x, 1.0) + 0.5 * (int(sz) % 2)
		p.z = snappedf(p.z, 1.0) + 0.5 * (int(sz) % 2)
		var tone := pale.darkened(rng.randf_range(0.04, 0.16)) if rng.randf() < 0.6 else pale.lightened(rng.randf_range(0.05, 0.2))
		kit.put("tile", p, 0.0, Vector3(sz - 0.04, 1, sz - 0.04), tone)
	for r: float in [9.6, 12.4]:
		var n := int(r * 5.0)
		for k in n:
			var a := TAU * k / float(n)
			var q := plaza + Vector3(cos(a) * r, 0, sin(a) * r)
			if absf(q.x) < 6.0 or (q.z > -1.0 and q.z < 9.0):
				continue
			kit.put("tile", Vector3(q.x, y_tile + 0.002, q.z), -a, Vector3(0.34, 1, 1.05), deep if k % 2 == 0 else pale.lightened(0.25))
	# On the road: arrows before the junction, manholes, stop lines.
	var paint := Color(0.92, 0.95, 1.0)
	for s: float in [-1.0, 1.0]:
		for zz: float in [-16.0, -34.0, 22.0, 40.0]:
			kit.put("arrow", Vector3(s * 2.75, y_road, zz), 0.0 if s < 0.0 else PI, Vector3(0.8, 1, 0.8), paint)
		for xx: float in [-34.0, -18.0, 18.0, 34.0]:
			kit.put("arrow", Vector3(xx, y_road, 4.0 + s * 2.25), PI * 0.5 * s, Vector3(0.8, 1, 0.8), paint)
		kit.put("tile", Vector3(s * 2.75, y_road, -1.6 if s > 0.0 else 9.6), 0.0, Vector3(4.6, 0.7, 0.34), paint)
		kit.put("tile", Vector3(s * 7.0, y_road, 4.0 + s * 2.25), 0.0, Vector3(0.34, 0.7, 3.6), paint)
	for i in int(14 * amt):
		var along := rng.randf() < 0.55
		var mp := Vector3(rng.randf_range(-4.2, 4.2), y_road, rng.randf_range(-46, 46)) if along else Vector3(rng.randf_range(-46, 46), y_road, 4.0 + rng.randf_range(-3.4, 3.4))
		kit.put("manhole", mp, rng.randf() * TAU, Vector3(0.85, 1, 0.85), Color(0.42, 0.44, 0.5))
	# Drain grates in the gutter, and a row of low bollards with a blue band along the kerb.
	for s: float in [-1.0, 1.0]:
		for zz2: float in [-44.0, -30.0, -18.0, 16.0, 28.0, 44.0]:
			kit.put("grate", Vector3(s * 5.2, y_road, zz2), 0.0, Vector3(0.5, 1, 0.8), Color(0.75, 0.78, 0.85))
		var zb := -46.0
		while zb < 47.0:
			if (zb < -3.5 or zb > 11.5) and absf(fposmod(zb + 3.0, 7.0) - 3.5) > 1.2:
				kit.put("bollard", Vector3(s * 6.05, 0.06, zb), 0.0, Vector3.ONE, Color(0.9, 0.92, 0.96))
			zb += 2.4
	kit.commit(c, 110.0)
	last_count = kit.count()
	ring_road(c, [[Vector3(0, 15, 54), Vector3(130, 1.2, 10)], [Vector3(0, 15, -62), Vector3(130, 1.2, 10)], [Vector3(-60, 15, -4), Vector3(10, 1.2, 126)], [Vector3(60, 15, -4), Vector3(10, 1.2, 126)]])


## The highway overhead was four bare slabs on square posts. Now it is built like a road: girders
## and cross beams under the deck, a head on every pillar, a parapet along both edges and lamps
## leaning in over the lanes. `segs`: [centre, size] of each stretch of deck.
static func ring_road(c: CityBuilder, segs: Array) -> void:
	var kit := Kit.new()
	var steel := Color(0.3, 0.33, 0.4)
	var pale := Color(0.74, 0.77, 0.83)
	for seg in segs:
		var mid: Vector3 = seg[0]
		var sz: Vector3 = seg[1]
		var long_x := sz.x > sz.z
		var length := sz.x if long_x else sz.z
		var yaw := 0.0 if long_x else PI * 0.5
		var under := mid.y - sz.y * 0.5
		var along := func(t: float, side: float, y: float) -> Vector3:
			return Vector3(mid.x + t, y, mid.z + side) if long_x else Vector3(mid.x + side, y, mid.z + t)
		# Three girders the whole length, and a cross beam every six and a half metres.
		for g: float in [-3.3, 0.0, 3.3]:
			kit.put("block", along.call(0.0, g, under - 0.7), yaw, Vector3(length, 0.7, 0.5), steel)
		var t := -length * 0.5 + 3.25
		while t < length * 0.5:
			kit.put("block", along.call(t, 0.0, under - 0.45), yaw, Vector3(0.4, 0.45, 9.4), steel.lightened(0.08))
			t += 6.5
		# A parapet along each edge with a pale cap, and lamps over the lanes.
		for e: float in [-1.0, 1.0]:
			kit.put("block", along.call(0.0, e * 4.86, mid.y + sz.y * 0.5), yaw, Vector3(length, 0.62, 0.22), pale.darkened(0.12))
			kit.put("block", along.call(0.0, e * 4.86, mid.y + sz.y * 0.5 + 0.62), yaw, Vector3(length, 0.07, 0.34), pale)
			var tl := -length * 0.5 + 6.5 + (3.25 if e > 0.0 else 0.0)
			while tl < length * 0.5 - 3.0:
				kit.put("mast", along.call(tl, e * 4.7, mid.y + sz.y * 0.5), yaw + (PI if e > 0.0 else 0.0), Vector3.ONE, pale)
				tl += 13.0
		# A head on each pillar (they stand every 26 m from -52).
		for k in 5:
			kit.put("block", along.call(-52.0 + k * 26.0, 0.0, under - 1.5), yaw, Vector3(2.6, 0.8, 7.6), steel.lightened(0.15))
	kit.commit(c, 260.0)
	last_count += kit.count()


# ------------------------------------------------------------------ the Academy

## Duel Academy's island: lawn out to `lawn_r`, sand from there to `sand_r`, the pier down the
## middle to the south (+z). `paths` are the stone paths: [centre x, centre z, size x, size z].
static func academy(c: CityBuilder, lawn_r: float, sand_r: float, paths: Array, blocked: Callable) -> void:
	var kit := Kit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4407
	var amt := _amount()
	var on_path := func(x: float, z: float, room: float) -> bool:
		if Vector2(x, z).length() < 9.6 + room:
			return true
		for p in paths:
			if absf(x - float(p[0])) < float(p[2]) * 0.5 + room and absf(z - float(p[1])) < float(p[3]) * 0.5 + room:
				return true
		return false
	# The shore: what the tide leaves. Shells and pebbles everywhere, more of them near the water;
	# starfish, driftwood and dark weed along the tide line; beach grass where the sand meets the lawn.
	var shell_cols := [Color(0.96, 0.9, 0.84), Color(0.98, 0.8, 0.74), Color(0.9, 0.86, 0.95), Color(0.99, 0.95, 0.88), Color(0.85, 0.7, 0.6)]
	for i in int(420 * amt):
		var a := rng.randf() * TAU
		var r := lerpf(lawn_r + 3.5, sand_r - 0.6, pow(rng.randf(), 0.7))
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if absf(p.x) < 3.6 and p.z > 0.0:
			continue      # (the pier and its path)
		var roll := rng.randf()
		if roll < 0.5:
			var s := rng.randf_range(0.09, 0.2)
			kit.put("shell", p, rng.randf() * TAU, Vector3(s, s, s), shell_cols[rng.randi() % shell_cols.size()])
		elif roll < 0.86:
			var s2 := rng.randf_range(0.1, 0.34)
			kit.put("stone", p - Vector3(0, s2 * 0.12, 0), rng.randf() * TAU, Vector3(s2 * rng.randf_range(0.8, 1.5), s2 * 0.7, s2), Color(0.5, 0.48, 0.45).lerp(Color(0.72, 0.68, 0.6), rng.randf()))
		elif roll < 0.93 and r > sand_r - 5.0:
			var s3 := rng.randf_range(0.3, 0.5)
			kit.put("star", p, rng.randf() * TAU, Vector3(s3, s3, s3), [Color(0.95, 0.45, 0.3), Color(0.98, 0.62, 0.3), Color(0.85, 0.35, 0.5)][rng.randi() % 3])
		elif r > sand_r - 6.0:
			kit.put("log", p, rng.randf() * TAU, Vector3(rng.randf_range(1.2, 2.6), rng.randf_range(0.9, 1.4), rng.randf_range(0.9, 1.4)), Color(0.62, 0.52, 0.4).lerp(Color(0.78, 0.72, 0.62), rng.randf()))
	for i in int(90 * amt):
		var a2 := rng.randf() * TAU
		var r2 := sand_r - rng.randf_range(0.4, 2.2)
		var p2 := Vector3(cos(a2) * r2, 0.004, sin(a2) * r2)
		if absf(p2.x) < 3.6 and p2.z > 0.0:
			continue
		kit.put("weed", p2, rng.randf() * TAU, Vector3(rng.randf_range(0.5, 1.5), 1, rng.randf_range(0.3, 0.7)), Color(0.2, 0.34, 0.2).lerp(Color(0.34, 0.3, 0.16), rng.randf()))
	for i in int(520 * amt):
		var a3 := rng.randf() * TAU
		var r3 := lawn_r + rng.randf_range(-0.6, 5.0) * rng.randf()
		var p3 := Vector3(cos(a3) * r3, 0.0, sin(a3) * r3)
		if absf(p3.x) < 3.4 and p3.z > 0.0:
			continue
		var s4 := rng.randf_range(0.7, 1.5)
		kit.put("tuft", p3, rng.randf() * TAU, Vector3(s4, s4 * rng.randf_range(0.8, 1.3), s4), Color(0.56, 0.66, 0.34).lerp(Color(0.74, 0.74, 0.44), rng.randf()))
	# The lawn: places where the grass is longer and a shade darker, so it is not one green.
	for i in int(150 * amt):
		var a4 := rng.randf() * TAU
		var r4 := sqrt(rng.randf()) * (lawn_r - 3.0)
		var p4 := Vector3(cos(a4) * r4, 0.096, sin(a4) * r4)
		var sz := rng.randf_range(2.0, 6.5)
		if on_path.call(p4.x, p4.z, sz * 0.5 + 0.3) or blocked.call(p4.x, p4.z):
			continue
		# (Only a shade darker than the lawn. A pale, dry tone was tried too: from above it read as stains.)
		var tone := Color(0.24, 0.47, 0.18)
		rng.randf()
		kit.put("disc", p4, rng.randf() * TAU, Vector3(sz, 1, sz * rng.randf_range(0.6, 1.0)), tone.lerp(Color(0.3, 0.52, 0.2), rng.randf() * 0.5))
		for k in 3:
			var off := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * sz * 0.45
			kit.put("disc", p4 + off + Vector3(0, 0.002 * (k + 1), 0), rng.randf() * TAU, Vector3(sz * 0.5, 1, sz * 0.4), tone.lerp(Color(0.3, 0.52, 0.2), rng.randf() * 0.7))
	# Edging stones along the paths, a little uneven, and a few bigger rocks out in the grass.
	for p5 in paths:
		var cx := float(p5[0])
		var cz := float(p5[1])
		var sx := float(p5[2])
		var szz := float(p5[3])
		var long_z := szz > sx
		var length := szz if long_z else sx
		var half_w := (sx if long_z else szz) * 0.5
		var t := -length * 0.5 + 0.4
		while t < length * 0.5:
			for side: float in [-1.0, 1.0]:
				var q := Vector3(cx + side * (half_w + 0.14), 0.09, cz + t) if long_z else Vector3(cx + t, 0.09, cz + side * (half_w + 0.14))
				if Vector2(q.x, q.z).length() < 9.4 or Vector2(q.x, q.z).length() > lawn_r - 0.5:
					continue
				var crossing := false
				for other in paths:
					if other != p5 and absf(q.x - float(other[0])) < float(other[2]) * 0.5 + 0.1 and absf(q.z - float(other[1])) < float(other[3]) * 0.5 + 0.1:
						crossing = true
				if crossing or rng.randf() < 0.12:
					continue
				var s5 := rng.randf_range(0.24, 0.38)
				kit.put("stone", q, rng.randf() * TAU, Vector3(s5 * rng.randf_range(1.0, 1.5), s5 * 0.55, s5), Color(0.66, 0.64, 0.6).lerp(Color(0.8, 0.77, 0.7), rng.randf()))
			t += rng.randf_range(0.6, 0.95)
	for i in int(40 * amt):
		var a6 := rng.randf() * TAU
		var r6 := sqrt(rng.randf()) * (lawn_r - 4.0)
		var p6 := Vector3(cos(a6) * r6, 0.06, sin(a6) * r6)
		if on_path.call(p6.x, p6.z, 1.6) or blocked.call(p6.x, p6.z):
			continue
		var s6 := rng.randf_range(0.5, 1.1)
		kit.put("stone", p6, rng.randf() * TAU, Vector3(s6 * 1.3, s6 * 0.7, s6), Color(0.52, 0.52, 0.5).lerp(Color(0.68, 0.66, 0.6), rng.randf()))
		for k in 2:
			var s7 := s6 * rng.randf_range(0.3, 0.5)
			kit.put("stone", p6 + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * s6, rng.randf() * TAU, Vector3(s7, s7 * 0.7, s7), Color(0.56, 0.55, 0.52))
	kit.commit(c, 95.0)
	last_count = kit.count()

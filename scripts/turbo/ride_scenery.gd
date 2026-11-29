class_name RideScenery
extends RefCounted
## (0.93.0) What stands beside the highway ring, stretch by stretch: Satellite's shore (sheds,
## stacks of containers, cranes, chimneys), the bay bridge (two towers and their cables), the Tops
## (towers close on both sides, lit, with frames of light over the road), and a far city all round
## so the horizon is never bare. Each stretch is a couple of meshes (SatScrap.MB), the towers a box
## each with one shared material.


static func _flat(w: RideWorld, s: float) -> Basis:
	var x := w.circ.frame(s).basis.x
	return Basis(Vector3.UP, atan2(-x.z, x.x))


## Is this spot clear of every part of the road by `room` meters?
static func _clear(w: RideWorld, p: Vector3, room: float) -> bool:
	for i in range(0, w.circ.count, 4):
		var q := w.circ.pts[i]
		if Vector2(q.x - p.x, q.z - p.z).length() < room:
			return false
	return true


## A thin piece from `a` to `b` (a cable, a brace).
static func _rod(mb: SatScrap.MB, a: Vector3, b: Vector3, thick: float, col: Color) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.01:
		return
	var x := dir / length
	var z := x.cross(Vector3.UP)
	if z.length() < 0.01:
		z = Vector3.RIGHT
	z = z.normalized()
	mb.box(Vector3(length, thick, thick), (a + b) * 0.5, Basis(x, z.cross(x).normalized(), z), col)


# ---------------------------------------------------------------- Satellite Flats (the start, 0 to 500 m)

static func satellite(w: RideWorld) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9301
	var ground := w._plain(Color(0.07, 0.07, 0.08), 0.95)
	# The shore the road runs along: flat ground a long way out on both sides.
	for side: float in [-1.0, 1.0]:
		w.sweep([[side * 10.6, -0.28], [side * 150.0, -0.3]], -110.0, 455.0, ground, 10.0, "SatGround", side > 0.0)
	var mb := SatScrap.MB.new()
	var lit := SatScrap.MB.new()
	var warm := SatScrap.MB.new()
	var s := -90.0
	var paints := [Color(0.5, 0.2, 0.16), Color(0.16, 0.3, 0.44), Color(0.5, 0.42, 0.16), Color(0.2, 0.36, 0.24), Color(0.4, 0.4, 0.42), Color(0.5, 0.3, 0.12)]
	while s < 440.0:
		var b := _flat(w, s)
		for side2: float in [-1.0, 1.0]:
			var roll := rng.randf()
			var d := side2 * rng.randf_range(17.0, 30.0)
			var at := w.circ.at(s, d, -0.3)
			if roll < 0.42:
				# Containers, stacked two or three high.
				var rows := rng.randi_range(1, 3)
				for r in rows:
					var high := rng.randi_range(1, 3)
					for hgt in high:
						mb.box(Vector3(12.0, 2.5, 2.4), at + b * Vector3(rng.randf_range(-0.4, 0.4), 1.25 + hgt * 2.5, side2 * r * 2.7), b, paints[rng.randi() % paints.size()].darkened(rng.randf() * 0.25))
			elif roll < 0.72:
				# A shed with a saw-tooth roof, a door, a few panes lit.
				var wd := rng.randf_range(22.0, 34.0)
				var dp := rng.randf_range(16.0, 26.0)
				var ht := rng.randf_range(7.0, 11.0)
				var c := w.circ.at(s, d + side2 * dp * 0.5, -0.3)
				mb.box(Vector3(wd, ht, dp), c + Vector3(0, ht * 0.5, 0), b, Color(0.22, 0.23, 0.26).lerp(Color(0.3, 0.24, 0.2), rng.randf()))
				for k in int(wd / 6.0):
					mb.box(Vector3(5.6, 1.8, dp), c + b * Vector3(-wd * 0.5 + 3.0 + k * 6.0, ht + 0.9, 0), b * Basis(Vector3.BACK, 0.22), Color(0.17, 0.18, 0.2), 0.3)
				for k2 in int(wd / 4.0):
					if rng.randf() < 0.45:
						warm.box(Vector3(1.6, 1.0, 0.1), c + b * Vector3(-wd * 0.5 + 2.0 + k2 * 4.0, ht * 0.72, -side2 * (dp * 0.5 + 0.06)), b, Color.WHITE)
			elif roll < 0.86:
				# A chimney with a light at its top.
				var ch := rng.randf_range(22.0, 38.0)
				var cp := w.circ.at(s, d + side2 * 22.0, -0.3)
				mb.cyl(1.8, 1.2, ch, cp + Vector3(0, ch * 0.5, 0), Basis.IDENTITY, Color(0.26, 0.24, 0.24), 8)
				mb.cyl(1.35, 1.35, 1.2, cp + Vector3(0, ch * 0.72, 0), Basis.IDENTITY, Color(0.6, 0.2, 0.16), 8, false)
				lit.cyl(0.35, 0.35, 0.5, cp + Vector3(0, ch + 0.4, 0), Basis.IDENTITY, Color.WHITE, 6)
			else:
				# A heap of scrap: a few tilted blocks and drums.
				for k3 in 7:
					var hp := at + b * Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(0.3, 1.6), side2 * rng.randf_range(0.0, 6.0))
					if k3 % 2 == 0:
						mb.box(Vector3(rng.randf_range(1.2, 3.4), rng.randf_range(0.8, 1.8), rng.randf_range(1.0, 2.6)), hp, Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), Color(0.3, 0.26, 0.22).lerp(paints[rng.randi() % paints.size()], 0.35))
					else:
						mb.cyl(0.55, 0.55, 1.3, hp, Basis.from_euler(Vector3(rng.randf() * 1.5, rng.randf() * TAU, 0)), Color(0.34, 0.3, 0.26), 7)
		s += rng.randf_range(26.0, 40.0)
		Router.pulse()
	# Two yard cranes over the road's left side, and a line of pylons out toward the water.
	for cs in [120.0, 330.0]:
		var cb := _flat(w, float(cs))
		var cp2 := w.circ.at(float(cs), -62.0, -0.3)
		for lx: float in [-9.0, 9.0]:
			for lz: float in [-7.0, 7.0]:
				mb.box(Vector3(1.0, 30.0, 1.0), cp2 + cb * Vector3(lx, 15.0, lz), cb, Color(0.72, 0.5, 0.12))
		mb.box(Vector3(20.0, 2.2, 16.0), cp2 + cb * Vector3(0, 30.0, 0), cb, Color(0.72, 0.5, 0.12))
		mb.box(Vector3(3.0, 3.0, 62.0), cp2 + cb * Vector3(0, 33.5, 16.0), cb, Color(0.66, 0.46, 0.1))
		mb.box(Vector3(4.0, 3.4, 5.0), cp2 + cb * Vector3(0, 30.6, 30.0), cb, Color(0.2, 0.22, 0.26))
		_rod(mb, cp2 + cb * Vector3(0, 30.0, 36.0), cp2 + cb * Vector3(0, 9.0, 36.0), 0.16, Color(0.1, 0.1, 0.1))
		mb.box(Vector3(12.0, 2.5, 2.4), cp2 + cb * Vector3(0, 7.6, 36.0), cb, paints[1])
		lit.box(Vector3(0.6, 0.6, 0.6), cp2 + cb * Vector3(0, 36.0, 46.0), cb, Color.WHITE)
		warm.box(Vector3(3.0, 0.3, 3.0), cp2 + cb * Vector3(0, 28.7, 0), cb, Color.WHITE)
	for k4 in 7:
		var ps := 40.0 + k4 * 62.0
		var pp := w.circ.at(ps, 118.0, -0.3)
		mb.box(Vector3(0.7, 26.0, 0.7), pp + Vector3(0, 13.0, 0), Basis.IDENTITY, Color(0.3, 0.31, 0.34))
		mb.box(Vector3(0.5, 0.5, 9.0), pp + Vector3(0, 24.0, 0), _flat(w, ps), Color(0.3, 0.31, 0.34))
		mb.box(Vector3(0.5, 0.5, 6.0), pp + Vector3(0, 20.0, 0), _flat(w, ps), Color(0.3, 0.31, 0.34))
		if k4 > 0:
			var prev := w.circ.at(ps - 62.0, 118.0, -0.3)
			for off: float in [-4.0, 4.0]:
				var o := _flat(w, ps) * Vector3(0, 0, off)
				_rod(mb, prev + Vector3(0, 24.0, 0) + o, pp + Vector3(0, 24.0, 0) + o, 0.07, Color(0.08, 0.08, 0.09))
	# Flood lights on tall masts, lighting the yards.
	for k5 in 6:
		var fs := 10.0 + k5 * 78.0
		var side3 := -1.0 if k5 % 2 == 0 else 1.0
		var fp := w.circ.at(fs, side3 * 44.0, -0.3)
		mb.box(Vector3(0.5, 22.0, 0.5), fp + Vector3(0, 11.0, 0), Basis.IDENTITY, Color(0.3, 0.31, 0.34))
		warm.box(Vector3(3.6, 1.2, 0.4), fp + Vector3(0, 22.4, 0), _flat(w, fs) * Basis(Vector3.UP, PI * 0.5), Color.WHITE)
	WorldMarks.put(w.host, mb, "Ring Satellite", false)
	WorldMarks.lit(w.host, lit, "Ring Satellite beacons", Color(1.0, 0.2, 0.15), 4.0)
	WorldMarks.lit(w.host, warm, "Ring Satellite lamps", Color(1.0, 0.78, 0.45), 2.6)
	w.host.neon_sign("NEW DOMINO HIGHWAY", w.circ.at(-40.0, -22.0, 9.0), Color("ffb060"), 300, atan2(-w.circ.frame(-40.0).basis.x.z, w.circ.frame(-40.0).basis.x.x) - PI * 0.5, false)


# ---------------------------------------------------------------- the bay bridge (800 to 1500 m)

static func bridge(w: RideWorld) -> void:
	var mb := SatScrap.MB.new()
	var lit := SatScrap.MB.new()
	var white := SatScrap.MB.new()
	var steel := Color(0.36, 0.4, 0.5)
	var from := 1040.0
	var to := 1500.0
	# The railing: a post every 8 m and two rails, both sides.
	var rail := w._plain(Color(0.4, 0.44, 0.54), 0.5, 0.5)
	for side: float in [-1.0, 1.0]:
		w.sweep([[side * 11.4, 2.5], [side * 11.4, 2.75], [side * 11.65, 2.75], [side * 11.65, 2.5]], from, to, rail, 6.0, "BridgeRail", side < 0.0)
		w.sweep([[side * 11.4, 1.7], [side * 11.4, 1.85], [side * 11.6, 1.85], [side * 11.6, 1.7]], from, to, rail, 6.0, "BridgeRail", side < 0.0)
	var s := from
	while s <= to:
		var f := w.circ.frame(s)
		for side2: float in [-1.0, 1.0]:
			mb.box(Vector3(0.24, 2.8, 0.24), f.origin + f.basis.z * side2 * 11.5 + f.basis.y * 1.4, f.basis, steel)
		s += 8.0
	# Two towers, their cross-beams, and the cables fanning down to the deck.
	for ts in [1165.0, 1385.0]:
		var f2 := w.circ.frame(float(ts))
		var up := Vector3.UP
		var flat := _flat(w, float(ts))
		var top_y := f2.origin.y + 62.0
		for side3: float in [-1.0, 1.0]:
			var leg := Vector3(f2.origin.x, 0, f2.origin.z) + flat * Vector3(0, 0, side3 * 13.6)
			mb.box(Vector3(5.0, top_y + 13.0, 3.6), leg + up * ((top_y - 13.0) * 0.5), flat, steel, 0.7)
			lit.box(Vector3(0.7, 0.7, 0.7), leg + up * (top_y + 0.6), flat, Color.WHITE)
			white.box(Vector3(0.3, top_y - f2.origin.y - 6.0, 0.3), leg + up * ((top_y + f2.origin.y) * 0.5) + flat * Vector3(2.6, 0, 0), flat, Color.WHITE)
			# Cables: from the top of the leg down to the deck's edge, ahead and behind.
			for k in range(1, 9):
				for way: float in [-1.0, 1.0]:
					var ds2 := way * k * 13.5
					var foot := w.circ.at(float(ts) + ds2, side3 * 11.5, 2.7)
					_rod(mb, leg + up * (top_y - 2.0 - k * 1.2), foot, 0.16, Color(0.7, 0.72, 0.78))
		for beam_y: float in [f2.origin.y + 22.0, f2.origin.y + 44.0, top_y - 1.5]:
			mb.box(Vector3(3.4, 2.6, 27.2), Vector3(f2.origin.x, beam_y, f2.origin.z), flat, steel.darkened(0.15))
		white.box(Vector3(0.3, 0.3, 26.0), Vector3(f2.origin.x, f2.origin.y + 20.5, f2.origin.z) + flat * Vector3(1.8, 0, 0), flat, Color.WHITE)
		Router.pulse()
	WorldMarks.put(w.host, mb, "Ring bridge", false)
	WorldMarks.lit(w.host, lit, "Ring bridge beacons", Color(1.0, 0.2, 0.15), 4.5)
	WorldMarks.lit(w.host, white, "Ring bridge lights", Color(0.7, 0.9, 1.0), 2.4)
	# A few ships standing off in the bay, their lights on.
	var ships := SatScrap.MB.new()
	var ship_l := SatScrap.MB.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 933
	for k2 in 5:
		var sp := Vector3(rng.randf_range(-260.0, 420.0), -13.0, rng.randf_range(640.0, 900.0))
		var sb := Basis(Vector3.UP, rng.randf() * TAU)
		var ln := rng.randf_range(60.0, 120.0)
		ships.box(Vector3(ln, 9.0, 16.0), sp + Vector3(0, 3.0, 0), sb, Color(0.12, 0.13, 0.16), 0.92)
		ships.box(Vector3(12.0, 14.0, 13.0), sp + sb * Vector3(-ln * 0.36, 14.0, 0), sb, Color(0.5, 0.5, 0.52))
		for k3 in 5:
			ships.box(Vector3(11.0, rng.randf_range(2.5, 7.5), 13.0), sp + sb * Vector3(-ln * 0.2 + k3 * 12.5, 9.5, 0), sb, [Color(0.5, 0.2, 0.16), Color(0.16, 0.3, 0.44), Color(0.5, 0.42, 0.16)][k3 % 3])
		for k4 in 6:
			ship_l.box(Vector3(0.8, 0.8, 0.8), sp + sb * Vector3(-ln * 0.36 + rng.randf_range(-5.0, 5.0), 16.0 + rng.randf_range(0.0, 5.0), rng.randf_range(-6.0, 6.0)), sb, Color.WHITE)
	WorldMarks.put(w.host, ships, "Ring ships", false)
	WorldMarks.lit(w.host, ship_l, "Ring ship lights", Color(1.0, 0.9, 0.6), 3.0)


# ---------------------------------------------------------------- the Tops (1500 to 2300 m)

static func tops(w: RideWorld) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9307
	var mats: Array = []
	for k in 5:
		mats.append(w.tower_mat([Color(0.07, 0.08, 0.12), Color(0.09, 0.1, 0.13), Color(0.06, 0.07, 0.1), Color(0.1, 0.09, 0.12), Color(0.05, 0.08, 0.12)][k],
				[Color(1.0, 0.84, 0.6), Color(0.7, 0.9, 1.0), Color(1.0, 0.75, 0.5), Color(0.85, 0.8, 1.0), Color(0.6, 1.0, 0.9)][k], float(k) * 13.7))
	var crown := SatScrap.MB.new()
	var red := SatScrap.MB.new()
	var cyan := SatScrap.MB.new()
	var pink := SatScrap.MB.new()
	var made := 0
	var s := 1470.0
	while s < 2330.0:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.12:
				continue
			var wd := rng.randf_range(18.0, 30.0)
			var dp := rng.randf_range(18.0, 30.0)
			var d := side * (13.0 + wd * 0.5 + rng.randf_range(4.0, 34.0))
			var p := w.circ.at(s, d)
			if not _clear(w, p, 13.0 + maxf(wd, dp) * 0.72):
				continue
			var ht := rng.randf_range(46.0, 150.0)
			var base := -13.0
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(wd, ht - base, dp)
			mi.mesh = bm
			mi.material_override = mats[rng.randi() % mats.size()]
			mi.position = Vector3(p.x, (ht + base) * 0.5, p.z)
			mi.basis = _flat(w, s)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.name = "RingTower"
			w.host.add_child(mi)
			made += 1
			var fb := _flat(w, s)
			var topc := Vector3(p.x, ht, p.z)
			# What is on the roof: a rim of light, a mast with a red light, sometimes a second block.
			var rim: SatScrap.MB = cyan if rng.randf() < 0.6 else pink
			for e: float in [-1.0, 1.0]:
				rim.box(Vector3(wd, 0.5, 0.3), topc + fb * Vector3(0, 0.3, e * dp * 0.5), fb, Color.WHITE)
				rim.box(Vector3(0.3, 0.5, dp), topc + fb * Vector3(e * wd * 0.5, 0.3, 0), fb, Color.WHITE)
			if rng.randf() < 0.5:
				crown.box(Vector3(wd * 0.5, 8.0, dp * 0.5), topc + Vector3(0, 4.0, 0), fb, Color(0.1, 0.11, 0.15))
				crown.cyl(0.25, 0.08, 16.0, topc + Vector3(0, 16.0, 0), Basis.IDENTITY, Color(0.5, 0.5, 0.55), 5)
				red.box(Vector3(0.7, 0.7, 0.7), topc + Vector3(0, 24.3, 0), fb, Color.WHITE)
			# A sign of light on the face toward the road, on some.
			if rng.randf() < 0.4 and ht > 60.0:
				var sgn: SatScrap.MB = pink if rim == cyan else cyan
				var face := topc + fb * Vector3(0, -rng.randf_range(12.0, 30.0), -side * (dp * 0.5 + 0.2))
				var sw := wd * rng.randf_range(0.4, 0.7)
				var shh := rng.randf_range(5.0, 11.0)
				for e2: float in [-1.0, 1.0]:
					sgn.box(Vector3(sw, 0.35, 0.2), face + fb * Vector3(0, e2 * shh * 0.5, 0), fb, Color.WHITE)
					sgn.box(Vector3(0.35, shh, 0.2), face + fb * Vector3(e2 * sw * 0.5, 0, 0), fb, Color.WHITE)
				for bar in 3:
					sgn.box(Vector3(sw * rng.randf_range(0.3, 0.75), 0.5, 0.2), face + fb * Vector3(rng.randf_range(-sw * 0.1, sw * 0.1), (bar - 1) * shh * 0.26, 0), fb, Color.WHITE)
		s += rng.randf_range(24.0, 36.0)
		Router.pulse()
	# Frames of light over the road, through the Tops.
	var k2 := 0
	for fs in [1540.0, 1690.0, 1790.0, 2030.0, 2160.0, 2290.0]:
		var f := w.circ.frame(float(fs))
		var m: SatScrap.MB = cyan if k2 % 2 == 0 else pink
		for side2: float in [-1.0, 1.0]:
			crown.box(Vector3(0.7, 10.5, 0.7), f.origin + f.basis.z * side2 * 12.4 + f.basis.y * 5.25, f.basis, Color(0.12, 0.13, 0.17))
			m.box(Vector3(0.2, 9.6, 0.2), f.origin + f.basis.z * side2 * 12.0 + f.basis.y * 5.2 - f.basis.x * 0.5, f.basis, Color.WHITE)
		crown.box(Vector3(0.7, 0.9, 25.6), f.origin + f.basis.y * 10.9, f.basis, Color(0.12, 0.13, 0.17))
		m.box(Vector3(0.2, 0.24, 24.0), f.origin + f.basis.y * 10.2 - f.basis.x * 0.5, f.basis, Color.WHITE)
		k2 += 1
	WorldMarks.put(w.host, crown, "Ring Tops roofs", false)
	WorldMarks.lit(w.host, red, "Ring Tops beacons", Color(1.0, 0.2, 0.15), 4.5)
	WorldMarks.lit(w.host, cyan, "Ring Tops light a", Color("2de2e6"), 3.0)
	WorldMarks.lit(w.host, pink, "Ring Tops light b", Color("ff5ac8"), 3.0)
	w.host.set_meta("towers", made)


# ---------------------------------------------------------------- the city far away, all round

static func far_city(w: RideWorld) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9311
	var mats: Array = [w.tower_mat(Color(0.04, 0.05, 0.08), Color(1.0, 0.85, 0.6), 3.0), w.tower_mat(Color(0.05, 0.05, 0.09), Color(0.7, 0.9, 1.0), 9.0)]
	var centre := Vector3(60.0, 0.0, 270.0)
	var red := SatScrap.MB.new()
	for i in 64:
		var a := TAU * i / 64.0 + rng.randf_range(-0.03, 0.03)
		# (denser and taller to the west, where New Domino is; the bay to the south stays open)
		var south := maxf(0.0, sin(a))
		if south > 0.55 and rng.randf() < 0.75:
			continue
		var dist := rng.randf_range(760.0, 1050.0)
		var west := maxf(0.0, -cos(a))
		var ht := rng.randf_range(60.0, 150.0) + west * rng.randf_range(40.0, 170.0)
		var wd := rng.randf_range(40.0, 80.0)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(wd, ht + 13.0, wd * rng.randf_range(0.7, 1.2))
		mi.mesh = bm
		mi.material_override = mats[i % 2]
		mi.position = centre + Vector3(cos(a) * dist, (ht - 13.0) * 0.5, sin(a) * dist)
		mi.rotation.y = rng.randf() * TAU
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "FarTower"
		w.host.add_child(mi)
		if ht > 150.0:
			red.box(Vector3(2.5, 2.5, 2.5), centre + Vector3(cos(a) * dist, ht + 2.0, sin(a) * dist), Basis.IDENTITY, Color.WHITE)
	WorldMarks.lit(w.host, red, "Far beacons", Color(1.0, 0.2, 0.15), 5.0)

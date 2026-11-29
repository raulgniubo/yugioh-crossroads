class_name RideCircuit
extends RefCounted
## (0.93.0) The New Domino Highway ring as a real road: a closed line through the world with real
## bends, climbs and banking. Until now the ring was a straight strip that never ended, its "bends"
## a trick of the picture; nothing could be ridden as a corner. Everything on the ring has a place
## on this line: `s` meters along it (0 at the start flag, LAP at the end of a lap) and `d` meters
## across it (0 on the middle, + to the right of the way you ride).
##
## The line is drawn through a few points by hand (CONTROL), smoothed, measured, and scaled so that a
## lap is exactly LAP meters: the stretches of the ring (Satellite Flats 0 to 500, the tunnel to 800,
## the bay bridge to 1500, the Tops to 2300, the ring tunnel back) keep the places they always had.

const LAP := 2600.0
const STEP := 2.0                # one sample every two meters
const HALF := 10.0               # from the middle of the road to its barrier (five lanes of four meters)

## Where the road goes: [x, z, height]. East is +x, south is +z, the ring is ridden clockwise.
## (Laid out by hand and tuned with RideCircuit.report(): see tools/dev/HANDOFF.md, 0.93.0.)
const CONTROL := [
	[0.0, 0.0, 0.0], [150.0, 0.0, 0.0], [300.0, 4.0, 0.0],                      # the start straight, Satellite Flats
	[420.0, 40.0, 0.0], [505.0, 130.0, -2.0],                                   # the first bend, right, down toward the harbour
	[530.0, 250.0, -6.0], [500.0, 360.0, -6.0],                                 # Old Harbor Tunnel, under the water's edge
	[415.0, 448.0, -2.0], [335.0, 456.0, 3.0], [250.0, 492.0, 8.0],             # out of the tunnel: a left-right onto the bridge
	[110.0, 540.0, 16.0], [-60.0, 540.0, 19.0], [-220.0, 500.0, 16.0],          # Daedalus Bay Bridge, one long arc over the water
	[-330.0, 420.0, 12.0], [-350.0, 330.0, 11.0],                               # off the bridge, right, into the Tops
	[-312.0, 262.0, 11.0], [-318.0, 205.0, 11.0], [-378.0, 158.0, 10.0],        # the Tops esses: right, left
	[-400.0, 80.0, 9.0], [-340.0, 20.0, 7.0],                                   # the hairpin at the top of the ring
	[-250.0, 30.0, 4.0], [-150.0, 0.0, 1.0],                                    # Ring Tunnel, down to the flag
]

var pts := PackedVector3Array()
var tans := PackedVector3Array()
var rights := PackedVector3Array()
var ups := PackedVector3Array()
var kappa := PackedFloat32Array()      # how hard the road bends, 1 / meters: + to the right
var slope := PackedFloat32Array()      # climb, meters per meter
var count := 0
static var _shared: RideCircuit = null


## The ring (built once and kept: it never changes).
static func ring() -> RideCircuit:
	if _shared == null:
		_shared = RideCircuit.new()
		_shared.build(CONTROL, LAP)
	return _shared


func build(control: Array, want_len: float) -> void:
	# A smooth closed line through the points (Catmull-Rom), sampled finely.
	var raw := PackedVector3Array()
	var n := control.size()
	for i in n:
		var p0 := _cp(control, i - 1)
		var p1 := _cp(control, i)
		var p2 := _cp(control, i + 1)
		var p3 := _cp(control, i + 2)
		var seg := maxi(8, int(p1.distance_to(p2) / 2.0))
		for k in seg:
			var t := float(k) / seg
			raw.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	# Its length; then the same line scaled (on the ground only) so that a lap is `want_len`.
	var total := 0.0
	for i in raw.size():
		total += raw[i].distance_to(raw[(i + 1) % raw.size()])
	var k_scale := want_len / total
	for i in raw.size():
		raw[i] = Vector3(raw[i].x * k_scale, raw[i].y, raw[i].z * k_scale)
	# (the heights were not scaled, so measure again and scale once more by the little that is left)
	for pass_n in 3:
		total = 0.0
		for i in raw.size():
			total += raw[i].distance_to(raw[(i + 1) % raw.size()])
		var fix := want_len / total
		for i in raw.size():
			raw[i] = Vector3(raw[i].x * fix, raw[i].y, raw[i].z * fix)
	# One point every STEP meters along it.
	count = int(round(want_len / STEP))
	pts.resize(count)
	var seg_i := 0
	var seg_at := 0.0
	var seg_len := raw[0].distance_to(raw[1])
	for i in count:
		var want := i * STEP
		while seg_at + seg_len < want and seg_i < raw.size() - 1:
			seg_at += seg_len
			seg_i += 1
			seg_len = raw[seg_i].distance_to(raw[(seg_i + 1) % raw.size()])
		pts[i] = raw[seg_i].lerp(raw[(seg_i + 1) % raw.size()], clampf((want - seg_at) / maxf(seg_len, 0.0001), 0.0, 1.0))
	# The way it points, how hard it bends, how it climbs; then the road's tilt into its bends.
	tans.resize(count)
	kappa.resize(count)
	slope.resize(count)
	for i in count:
		var a := pts[(i - 1 + count) % count]
		var b := pts[(i + 1) % count]
		tans[i] = (b - a).normalized()
		slope[i] = (b.y - a.y) / (2.0 * STEP)
	var head := PackedFloat32Array()
	head.resize(count)
	for i in count:
		head[i] = atan2(tans[i].z, tans[i].x)
	for i in count:
		kappa[i] = wrapf(head[(i + 1) % count] - head[(i - 1 + count) % count], -PI, PI) / (2.0 * STEP)
	# (smoothed over a few samples: a rider feels the bend come and go, not one sample at a time)
	for pass_k in 2:
		var sm := PackedFloat32Array()
		sm.resize(count)
		for i in count:
			var acc := 0.0
			for o in range(-3, 4):
				acc += kappa[(i + o + count) % count]
			sm[i] = acc / 7.0
		kappa = sm
	rights.resize(count)
	ups.resize(count)
	for i in count:
		var bank := clampf(kappa[i] * 9.0, -0.16, 0.16)      # (up to nine degrees, into the bend)
		var flat_right := tans[i].cross(Vector3.UP).normalized()
		var up := Vector3.UP.rotated(tans[i], -bank)
		rights[i] = tans[i].cross(up).normalized() if up.length() > 0.0 else flat_right
		ups[i] = rights[i].cross(tans[i]).normalized()


func _cp(control: Array, i: int) -> Vector3:
	var c: Array = control[posmod(i, control.size())]
	return Vector3(float(c[0]), float(c[2]), float(c[1]))


func _idx(s: float) -> Array:
	var f := fposmod(s, LAP) / STEP
	var i := int(f) % count
	return [i, (i + 1) % count, f - floorf(f)]


## The road's own frame at `s`: x the way you ride, y up out of the road, z to the right.
func frame(s: float) -> Transform3D:
	var ix := _idx(s)
	var t: float = ix[2]
	var x := tans[ix[0]].lerp(tans[ix[1]], t).normalized()
	var z := rights[ix[0]].lerp(rights[ix[1]], t).normalized()
	var y := z.cross(x).normalized()
	z = x.cross(y).normalized()
	return Transform3D(Basis(x, y, z), pts[ix[0]].lerp(pts[ix[1]], t))


func at(s: float, d := 0.0, y := 0.0) -> Vector3:
	var f := frame(s)
	return f.origin + f.basis.z * d + f.basis.y * y


func bend(s: float) -> float:
	var ix := _idx(s)
	return lerpf(kappa[ix[0]], kappa[ix[1]], ix[2])


func climb(s: float) -> float:
	var ix := _idx(s)
	return lerpf(slope[ix[0]], slope[ix[1]], ix[2])


## From `a` forward to `b` along the ring, the short way: -LAP/2 to LAP/2.
static func gap(a: float, b: float) -> float:
	return fposmod(b - a + LAP / 2.0, LAP) - LAP / 2.0


## The hardest bend in the next `ahead` meters after `s`: [how hard (signed), how far away].
func worst_ahead(s: float, ahead: float) -> Array:
	var best := 0.0
	var where := 0.0
	var i0 := int(fposmod(s, LAP) / STEP)
	for k in int(ahead / STEP):
		var kk := kappa[(i0 + k) % count]
		if absf(kk) > absf(best):
			best = kk
			where = k * STEP
	return [best, where]


## Where the next real corner after `s` reaches its tightest point (a bend tighter than 1 / `tight`
## meters), at least `after` meters on.
func next_corner(s: float, after := 200.0, tight := 150.0) -> float:
	var i0 := int(fposmod(s + after, LAP) / STEP)
	var inside := false
	var best := 0.0
	var best_i := -1
	for k in count:
		var i := (i0 + k) % count
		var kk := absf(kappa[i])
		if kk > 1.0 / tight:
			inside = true
			if kk > best:
				best = kk
				best_i = i
		elif inside:
			break
	return (best_i if best_i >= 0 else i0) * STEP


## Every corner of the lap, for a report or a map: [{from, to, apex, radius, right}].
func corners(tight := 220.0) -> Array:
	var out: Array = []
	var cur := {}
	for i in count:
		var kk := kappa[i]
		if absf(kk) > 1.0 / tight:
			if cur.is_empty() or (kk > 0.0) != bool(cur["right"]):
				if not cur.is_empty():
					out.append(cur)
				cur = {"from": i * STEP, "to": i * STEP, "apex": i * STEP, "radius": 1.0 / absf(kk), "right": kk > 0.0}
			cur["to"] = i * STEP
			if 1.0 / absf(kk) < float(cur["radius"]):
				cur["radius"] = 1.0 / absf(kk)
				cur["apex"] = i * STEP
		elif not cur.is_empty():
			out.append(cur)
			cur = {}
	if not cur.is_empty():
		out.append(cur)
	return out


## The lap written out (dev): its length as measured and every corner.
func report() -> String:
	var total := 0.0
	var lo := 9999.0
	var hi := -9999.0
	for i in count:
		total += pts[i].distance_to(pts[(i + 1) % count])
		lo = minf(lo, pts[i].y)
		hi = maxf(hi, pts[i].y)
	var lines: Array = ["lap %.1f m in %d samples, height %.1f to %.1f m" % [total, count, lo, hi]]
	for c in corners():
		lines.append("  %4.0f to %4.0f m  %s  tightest %3.0f m at %4.0f" % [c["from"], c["to"], "right" if c["right"] else "left ", c["radius"], c["apex"]])
	return "\n".join(lines)

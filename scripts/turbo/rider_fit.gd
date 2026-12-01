class_name RiderFit
extends RefCounted
## (0.95.0) How a rider sits on each runner. Until now every frame used one seat and one stiff
## pose: arms straight out, hands in the air, legs through the fairing. Each frame now names
## where its saddle, its grips and its foot pegs are, and the rider is posed to reach them:
## the bum on the saddle, the back leaned as far as the bars ask, the elbows bent, the hands
## closed on the grips, the knees outside the tank and the feet on the pegs.
##
## All points are in the runner's own space, in meters, with the model at its 2.55 m length:
## +X is the way it rides, +Y is up, +Z is the rider's right. `seat` is the top of the saddle
## under the rider; `grip` and `peg` give x, y and half the distance between the two sides;
## `knee` is how far out from the middle a knee has to stay to clear the tank; `lean` is the
## least the back leans forward, in degrees (the bars ask for more on the sport frames); `fore`
## is how far forward of `seat` the saddle still lets somebody with short arms sit.

const FITS := [
	{"seat": Vector2(-0.30, 0.73), "grip": Vector3(0.30, 0.89, 0.31), "peg": Vector3(-0.18, 0.31, 0.25), "knee": 0.24, "lean": 16.0, "fore": 0.15},   # a  Street frame
	{"seat": Vector2(-0.42, 0.59), "grip": Vector3(0.13, 0.88, 0.32), "peg": Vector3(0.26, 0.26, 0.27), "knee": 0.20, "lean": 4.0, "fore": 0.12},     # b  Long frame
	{"seat": Vector2(-0.30, 0.95), "grip": Vector3(0.44, 1.00, 0.33), "peg": Vector3(-0.34, 0.45, 0.27), "knee": 0.27, "lean": 30.0, "fore": 0.14},   # c  Apex
	{"seat": Vector2(-0.35, 0.71), "grip": Vector3(0.44, 0.98, 0.38), "peg": Vector3(-0.20, 0.27, 0.28), "knee": 0.26, "lean": 14.0, "fore": 0.16},   # d  Brute
	{"seat": Vector2(-0.32, 0.97), "grip": Vector3(0.50, 1.05, 0.36), "peg": Vector3(-0.34, 0.44, 0.29), "knee": 0.27, "lean": 30.0, "fore": 0.12},   # e  Phantom
	{"seat": Vector2(-0.36, 0.89), "grip": Vector3(0.30, 1.22, 0.38), "peg": Vector3(-0.20, 0.36, 0.28), "knee": 0.30, "lean": 6.0, "fore": 0.16},    # f  Marshal
	{"seat": Vector2(-0.34, 0.95), "grip": Vector3(0.52, 1.10, 0.30), "peg": Vector3(-0.30, 0.42, 0.26), "knee": 0.27, "lean": 28.0, "fore": 0.12},   # g  Classic
	{"seat": Vector2(-0.32, 1.04), "grip": Vector3(0.46, 1.37, 0.40), "peg": Vector3(-0.26, 0.45, 0.27), "knee": 0.26, "lean": 10.0, "fore": 0.18},   # h  Scrambler
]

const SCALE := 1.16          # the rider against the runner (the runners are drawn a little large)
const ARM_TO_LEG := 0.64     # a real rider's arm (shoulder to wrist) against the leg (hip to ankle)
const TALL := 1.8            # floor to the head's bone, standing, likewise
const LEG := 0.98            # hip to ankle, in the runner's meters, that every rider is brought near


static func fit(frame: int) -> Dictionary:
	return FITS[posmod(frame, FITS.size())]


## A fit read off a runner's own shape, for a model the table above does not know (a file the
## player put in place of one of ours): the saddle is the dip in the top line behind the
## middle, the grips are the widest thing up front above it, the pegs are taken a leg's fold
## below the saddle. `bike` is the model as add_bike left it, under its holder.
static func guess(bike: Node3D) -> Dictionary:
	var pts := PackedVector3Array()
	_points(bike, bike.transform, pts)
	if pts.size() < 50:
		return FITS[0]
	# The top line along the middle, in 4 cm steps from the tail (-1.3) to the nose (+1.3).
	var tops := PackedFloat32Array()
	tops.resize(65)
	tops.fill(0.0)
	for p in pts:
		if absf(p.z) < 0.09:
			var i := clampi(int((p.x + 1.3) / 0.04), 0, 64)
			tops[i] = maxf(tops[i], p.y)
	var seat_i := -1
	var seat_y := 9.0
	for i in range(19, 31):               # x from -0.54 to -0.06
		var y := (tops[i - 1] + tops[i] + tops[i + 1]) / 3.0
		if tops[i] > 0.3 and y < seat_y:
			seat_y = y
			seat_i = i
	if seat_i < 0:
		return FITS[0]
	# (sit a little ahead of the lowest point, where the saddle meets the tank's rise)
	var seat_x := minf(-1.3 + (seat_i + 0.5) * 0.04 + 0.06, -0.22)
	seat_y = tops[seat_i]
	# The grips: the bar ends are the widest thing up front, bar mirrors on stalks, which
	# stand higher. So: of what is nearly as wide as the widest, the lower part.
	var wide := 0.0
	for p in pts:
		if p.x > seat_x + 0.35 and p.x < seat_x + 0.84 and p.y > seat_y + 0.08 and p.y < seat_y + 0.6:
			wide = maxf(wide, absf(p.z))
	var ends: Array[Vector3] = []
	for p in pts:
		if p.x > seat_x + 0.35 and p.x < seat_x + 0.84 and p.y > seat_y + 0.08 and p.y < seat_y + 0.6 and absf(p.z) >= maxf(0.26, wide - 0.12):
			ends.append(p)
	var grip := Vector3(seat_x + 0.7, seat_y + 0.25, 0.3)
	if not ends.is_empty():
		ends.sort_custom(func(a: Vector3, c: Vector3) -> bool: return a.y < c.y)
		var low := ends[ends.size() / 8]
		var sum := Vector3.ZERO
		var n := 0
		for p in ends:
			if absf(p.y - low.y) < 0.035:
				sum += Vector3(p.x, p.y, absf(p.z))
				n += 1
		grip = sum / maxf(1.0, n)
		grip.z += 0.04
	grip.z = clampf(grip.z - 0.06, 0.24, 0.42)
	var tank := 0.0
	for p in pts:
		if p.x > seat_x + 0.2 and p.x < seat_x + 0.5 and p.y > seat_y - 0.12 and p.y < seat_y + 0.25 and absf(p.z) < grip.z:
			tank = maxf(tank, absf(p.z))
	var drop := grip.y - seat_y
	return {"seat": Vector2(seat_x, seat_y), "grip": grip, "peg": Vector3(seat_x + (0.08 if drop > 0.12 else -0.04), maxf(0.24, seat_y - 0.48), 0.26),
		"knee": clampf(tank + 0.05, 0.2, 0.32), "lean": clampf(34.0 - drop * 90.0, 6.0, 30.0), "fore": 0.12}


static func _points(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mesh := (n as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var step := maxi(1, vs.size() / 20000)
				for i in range(0, vs.size(), step):
					out.append(xf * vs[i])
	for c in n.get_children():
		if c is Node3D:
			_points(c, xf * (c as Node3D).transform, out)


## The box around a model and everything in it.
static func box_of(n: Node, xf := Transform3D()) -> AABB:
	var out := AABB()
	var first := true
	var here := xf
	if n is Node3D:
		here = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = here * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := box_of(c, here)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


## Put a runner's model under `holder`: 2.55 m long, wheels on the ground, nose toward +X.
## Returns [model, its box before scaling, the scale, whether it is the player's own file].
static func add_bike(holder: Node3D, frame: int) -> Array:
	var letter: String = "abcdefgh"[posmod(frame, 8)]
	var own := CityBuilder.own_instance("runner_" + letter)
	var bike: Node3D = own
	if bike == null:
		TexFit.before(TurboTrack.RUNNERS[posmod(frame, TurboTrack.RUNNERS.size())])
		var ps = load(TurboTrack.RUNNERS[posmod(frame, TurboTrack.RUNNERS.size())])
		if not (ps is PackedScene):
			return []
		bike = (ps as PackedScene).instantiate()
	holder.add_child(bike)
	var box := box_of(bike)
	var s := 2.55 / maxf(0.01, maxf(box.size.x, box.size.z))
	bike.scale = Vector3.ONE * s
	# The models are built nose toward -X: turn them to face down the road.
	bike.rotation.y = PI if box.size.x >= box.size.z else PI / 2.0
	bike.position = Vector3(box.get_center().x * s, -box.position.y * s, box.get_center().z * s)
	# (a model of the player's own is measured; ours have their fit written down)
	holder.set_meta("ride_fit", guess(bike) if own != null else fit(frame))
	return [bike, box, s, own != null]


## The fit of the runner that was put under `holder`.
static func fit_of(holder: Node3D, frame: int) -> Dictionary:
	return holder.get_meta("ride_fit", fit(frame))


## Sit a figure on the runner under `holder`.
static func seat(holder: Node3D, fig: RoamFigure, frame: int) -> void:
	var f := fit_of(holder, frame)
	fig.rotation = Vector3(0, PI / 2.0, 0)
	fig.position = Vector3(float((f["seat"] as Vector2).x), 0.0, 0.0)
	fig.scale = Vector3.ONE * SCALE * float(f.get("scale", 1.0))
	if fig.get_parent() != holder:
		holder.add_child(fig)


# ---------------------------------------------------------------------------------------------
# The pose.

const TORSO := ["Hips", "Spine", "Chest", "UpperChest"]
const ALIASES := {
	"Spine": ["spine", "spine01"],
	"Chest": ["chest", "spine1", "spine02"],
	"UpperChest": ["upperchest", "spine2", "spine03"],
	"Neck": ["neck", "neck01"],
	"Head": ["head"],
	"LeftShoulder": ["leftshoulder", "claviclel", "shoulderl"],
	"RightShoulder": ["rightshoulder", "clavicler", "shoulderr"],
	"RightToes": ["righttoebase", "toer", "rtoe", "righttoes"],
}
const FINGERS := ["Index", "Middle", "Ring", "Little"]


## Pose `model` (a child, at any depth, of the figure that sits in the runner's holder) to the
## fit. `tuck` 0..1 brings the chest down on the tank, `roll` leans the body into a corner
## (radians, about the way it rides) and `slide` moves the hips across the saddle (meters).
## Returns false when the model has no skeleton to pose (the caller keeps its old pose).
static func pose(fig: Node3D, model: Node3D, f: Dictionary, tuck := 0.0, roll := 0.0, slide := 0.0) -> bool:
	var holder := fig.get_parent() as Node3D
	var sk := Avatars._skeleton(model)
	if holder == null or sk == null or not sk.is_inside_tree():
		return false
	var st: Dictionary = model.get_meta("ride_state", {})
	if st.is_empty():
		st = _learn(model, sk)
		model.set_meta("ride_state", st)
	if not bool(st.get("ok", false)):
		return false
	var b: Dictionary = st["b"]
	for i in st["all"]:
		sk.reset_bone_pose(i)
	# The runner's directions and sizes, as the skeleton sees them.
	var m := sk.global_transform.affine_inverse() * holder.global_transform
	var k := m.basis.get_scale().x
	var fwd := (m.basis * Vector3(1, 0, 0)).normalized()
	var up := (m.basis * Vector3(0, 1, 0)).normalized()
	var right := (m.basis * Vector3(0, 0, 1)).normalized()
	var seat_at: Vector2 = f["seat"]
	var grip: Vector3 = f["grip"]
	var peg: Vector3 = f["peg"]
	var hips: int = b["Hips"]
	var leg_len: float = float(st["leg"]) / k
	if float(st.get("lean", -1.0)) < 0.0 or st.get("lean_for") != f:
		# Once per rider and runner: how large, how far forward on the saddle, how far leaned.
		# The size first: people come tall and short and the runners are drawn large, so
		# everybody rides at about the same height and leg length, within reason.
		fig.scale *= clampf(minf(LEG / maxf(0.2, leg_len), TALL * k / maxf(0.001, float(st["tall"]))), 0.93, 1.155)
		m = sk.global_transform.affine_inverse() * holder.global_transform
		k = m.basis.get_scale().x
		leg_len = float(st["leg"]) / k
		# Where the shoulders come to, from the hips, at each lean (in the runner's meters).
		var to_h := holder.global_transform.affine_inverse() * sk.global_transform
		var least := float(f.get("lean", 12.0))
		var most := float(f.get("most", least + 24.0))
		var offs := []
		var lv := least
		while lv <= 72.01:
			_torso(sk, st["chain"], right, fwd, lv, 0.0)
			var hp := to_h * sk.get_bone_global_pose(hips).origin
			offs.append([lv, to_h * sk.get_bone_global_pose(b["LeftUpperArm"]).origin - hp, to_h * sk.get_bone_global_pose(b["RightUpperArm"]).origin - hp])
			for i in st["torso"]:
				sk.reset_bone_pose(i)
			lv += 2.0
		var arm_h := float(st["arm"]) / k
		var hip0 := 0.115 * leg_len / 0.8 + float(f.get("sit", 0.0))
		# How stretched the longer-reaching arm would be: 1 is a straight arm. (`dx` forward on
		# the saddle, the rider `g` times larger, the arms `a` times longer.)
		var far := func(o: Array, dx: float, g: float, a: float) -> float:
			var worst := 0.0
			for side in 2:
				var sh: Vector3 = Vector3(seat_at.x + dx, seat_at.y + hip0 * g, 0.0) + (o[1 + side] as Vector3) * g
				worst = maxf(worst, sh.distance_to(Vector3(grip.x - 0.075, grip.y + 0.035, (-1.0 if side == 0 else 1.0) * grip.z)) / (arm_h * g * a))
			return worst
		var fore_max := float(f.get("fore", 0.12))
		var ask := float(f.get("reach", 0.88))
		var pick := [-1.0, 0.0, 1.0, 1.0]          # lean, how far forward, how much larger, arms how much longer
		var best := 1e9
		# The easiest way to have the elbows bent: lean a little more, sit a little forward.
		for o: Array in offs:
			if float(o[0]) > most + 0.01:
				break
			for step in 5:
				if float(far.call(o, fore_max * step / 4.0, 1.0, 1.0)) <= ask:
					var cost := (float(o[0]) - least) / 24.0 + step / 4.0 * 0.7
					if cost < best:
						best = cost
						pick = [o[0], fore_max * step / 4.0, 1.0, 1.0]
					break
		if float(pick[0]) < 0.0:
			# Short arms or far bars (drawn people often have arms shorter than a real rider's):
			# as far forward and as leaned as the frame is ridden, then the arms a little longer
			# than drawn, then the whole rider a little larger, and at last the back on down.
			var at_most: Array = offs[0]
			for o: Array in offs:
				if float(o[0]) <= most + 0.01:
					at_most = o
			var long_arms := clampf(ARM_TO_LEG / maxf(0.2, float(st["arm"]) / float(st["leg"])), 1.12, 1.28)
			for ai in 8:
				var a := lerpf(1.0, long_arms, (ai + 1) / 8.0)
				if float(far.call(at_most, fore_max, 1.0, a)) <= 0.9:
					pick = [at_most[0], fore_max, 1.0, a]
					break
			if float(pick[0]) < 0.0:
				for gi in 3:
					if float(far.call(at_most, fore_max, 1.0 + 0.02 * gi, long_arms)) <= 0.94:
						pick = [at_most[0], fore_max, 1.0 + 0.02 * gi, long_arms]
						break
			if float(pick[0]) < 0.0:
				pick = [72.0, fore_max, 1.04, long_arms]
				for o: Array in offs:
					if float(o[0]) >= most and float(far.call(o, fore_max, 1.04, long_arms)) <= 0.97:
						pick = [o[0], fore_max, 1.04, long_arms]
						break
		st["lean"] = float(pick[0])
		st["fore"] = float(pick[1])
		st["long"] = float(pick[3])
		st["lean_for"] = f
		if float(pick[2]) > 1.001:
			fig.scale *= float(pick[2])
			m = sk.global_transform.affine_inverse() * holder.global_transform
			k = m.basis.get_scale().x
			leg_len = float(st["leg"]) / k
	var lean := float(st["lean"])
	# 1. The hips onto the saddle. (The hip bone sits a hand above what the rider sits on.)
	var hip_up := 0.115 * leg_len / 0.8 + float(f.get("sit", 0.0))
	var want := holder.global_transform * Vector3(seat_at.x + float(st.get("fore", 0.0)), seat_at.y + hip_up - 0.03 * tuck, slide)
	var have := sk.global_transform * sk.get_bone_global_pose(hips).origin
	model.global_position += want - have
	m = sk.global_transform.affine_inverse() * holder.global_transform
	# 2. The back: forward as far as the hands need to reach the bars with the elbows bent.
	var wrists := [m * Vector3(grip.x - 0.075, grip.y + 0.035, -grip.z), m * Vector3(grip.x - 0.075, grip.y + 0.035, grip.z)]
	var now_lean := lean + tuck * float(f.get("tuck", 11.0))
	_torso(sk, st["chain"], right, fwd, now_lean, roll)
	# The head back up to look down the road.
	var lift := deg_to_rad(minf(now_lean * 0.82, 50.0))
	if b.has("Neck"):
		_turn(sk, b["Neck"], right, lift * 0.4)
		_turn(sk, b["Neck"], fwd, -roll * 0.5)
		lift *= 0.6
	if b.has("Head"):
		_turn(sk, b["Head"], right, lift)
		_turn(sk, b["Head"], fwd, -roll * 0.4)
	# 3. The arms: shoulder, a bent elbow (down and out), the wrist just behind the grip.
	for side in 2:
		var s := "Left" if side == 0 else "Right"
		var out := right * (-1.0 if side == 0 else 1.0)
		if not (b.has(s + "UpperArm") and b.has(s + "LowerArm") and b.has(s + "Hand")):
			continue
		var long := float(st.get("long", 1.0))
		if long > 1.001:
			# (the arm a little longer than drawn; the hand keeps its size)
			sk.set_bone_pose_scale(b[s + "UpperArm"], sk.get_bone_rest(b[s + "UpperArm"]).basis.get_scale() * long)
			sk.set_bone_pose_scale(b[s + "Hand"], sk.get_bone_rest(b[s + "Hand"]).basis.get_scale() / long)
		var pole := -up + out * 0.62 - fwd * 0.15
		_two_bone(sk, b[s + "UpperArm"], b[s + "LowerArm"], b[s + "Hand"], wrists[side], pole)
		# The hand: laid along the way it rides, palm down on the grip, whatever the rig's own
		# idea of a hand at rest (told from where the forearm and the head are at rest).
		var hand: int = b[s + "Hand"]
		var g := sk.get_bone_global_pose(hand)
		var from_rest := g.basis.orthonormalized() * (st["hand_rest"][s] as Basis).inverse()
		var along := (from_rest * (st["hand_along"][s] as Vector3)).normalized()
		var to := (fwd - up * 0.3 - out * 0.12).normalized()
		g.basis = Basis(Quaternion(along, to)) * g.basis
		from_rest = g.basis.orthonormalized() * (st["hand_rest"][s] as Basis).inverse()
		var palm := from_rest * (st["hand_palm"][s] as Vector3)
		palm = (palm - to * palm.dot(to)).normalized()
		var down := (-up - to * (-up).dot(to)).normalized()
		if palm.length() > 0.5 and down.length() > 0.5:
			g.basis = Basis(to, palm.signed_angle_to(down, to)) * g.basis
		sk.set_bone_global_pose(hand, g)
		if st["knuckles"].has(s):
			var kn: Array = st["knuckles"][s]
			for finger: Array in st["fingers"].get(s, []):
				var axis := (sk.get_bone_global_pose(kn[1]).origin - sk.get_bone_global_pose(kn[0]).origin).normalized()
				var sign := 0.0
				for j in finger.size():
					var fb: int = finger[j]
					var kids := sk.get_bone_children(fb)
					if sign == 0.0:
						sign = 1.0
						if not kids.is_empty():
							var d := sk.get_bone_global_pose(kids[0]).origin - sk.get_bone_global_pose(fb).origin
							if (Basis(axis, 0.8) * d).dot(up) > d.dot(up):
								sign = -1.0
					_turn(sk, fb, axis, sign * deg_to_rad([62.0, 72.0, 40.0][mini(j, 2)]))
	# 4. The legs: the ankle over the peg, the knee forward and outside the tank.
	var ankle_up: float = float(st["ankle"]) / k
	for side in 2:
		var s := "Left" if side == 0 else "Right"
		var zs := -1.0 if side == 0 else 1.0
		if not (b.has(s + "UpperLeg") and b.has(s + "LowerLeg") and b.has(s + "Foot")):
			continue
		var ankle := m * Vector3(peg.x - 0.05, peg.y + ankle_up, zs * peg.z)
		var hip_at := sk.get_bone_global_pose(b[s + "UpperLeg"]).origin
		var l1: float = st["len"][s + "UpperLeg"]
		var l2: float = st["len"][s + "LowerLeg"]
		var axis := ankle - hip_at
		var d := clampf(axis.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.995)
		axis = axis.normalized()
		var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var h := sqrt(maxf(0.0, l1 * l1 - a * a))
		# The knee can be anywhere on a ring around the hip-to-ankle line: take the place most
		# forward and up that stays outside the tank.
		var u := (fwd - axis * fwd.dot(axis)).normalized()
		var v := axis.cross(u).normalized()
		var best := hip_at + axis * a + u * h
		var best_score := -1e9
		var clear := float(f.get("knee", 0.22)) * k
		for step in 24:
			var ang := TAU * step / 24.0
			var kp := hip_at + axis * a + (u * cos(ang) + v * sin(ang)) * h
			var rel := kp - m.origin
			var side_out := rel.dot(right) * zs
			var score := rel.dot(fwd) + rel.dot(up) * 0.45
			if side_out < clear:
				score -= (clear - side_out) * 9.0
			score -= maxf(0.0, side_out - clear - 0.05 * k) * 2.5
			if score > best_score:
				best_score = score
				best = kp
		_aim(sk, b[s + "UpperLeg"], b[s + "LowerLeg"], best)
		_aim(sk, b[s + "LowerLeg"], b[s + "Foot"], hip_at + axis * d)
		if b.has(s + "Toes"):
			var foot: int = b[s + "Foot"]
			var g3 := sk.get_bone_global_pose(foot)
			var cur3 := (sk.get_bone_global_pose(b[s + "Toes"]).origin - g3.origin).normalized()
			var to3 := (fwd - up * 0.42 + right * zs * 0.12).normalized()
			g3.basis = Basis(Quaternion(cur3, to3)) * g3.basis
			sk.set_bone_global_pose(foot, g3)
	return true


## How well a posed rider sits (for the tests and the dev view), in meters and degrees in the
## runner's space: how far each hand is from its grip and each foot from its peg (the worse
## side), how far the hips are from the saddle point, the straighter elbow's angle (180 is a
## straight arm), and how far out the nearer knee is.
static func measure(fig: Node3D, model: Node3D, f: Dictionary) -> Dictionary:
	var holder := fig.get_parent() as Node3D
	var sk := Avatars._skeleton(model)
	var st: Dictionary = model.get_meta("ride_state", {})
	if holder == null or sk == null or not bool(st.get("ok", false)):
		return {}
	var b: Dictionary = st["b"]
	var to := holder.global_transform.affine_inverse() * sk.global_transform
	var k := (sk.global_transform.affine_inverse() * holder.global_transform).basis.get_scale().x
	var grip: Vector3 = f["grip"]
	var peg: Vector3 = f["peg"]
	var seat_at: Vector2 = f["seat"]
	var at := func(n: String) -> Vector3:
		return to * sk.get_bone_global_pose(b[n]).origin
	var out := {"hand": 0.0, "foot": 0.0, "elbow": 0.0, "knee": 9.0, "knee_bend": 180.0}
	for side in 2:
		var s := "Left" if side == 0 else "Right"
		var zs := -1.0 if side == 0 else 1.0
		out["hand"] = maxf(out["hand"], (at.call(s + "Hand") as Vector3).distance_to(Vector3(grip.x - 0.075, grip.y + 0.035, zs * grip.z)))
		out["foot"] = maxf(out["foot"], (at.call(s + "Foot") as Vector3).distance_to(Vector3(peg.x - 0.05, peg.y + float(st["ankle"]) / k, zs * peg.z)))
		var e: Vector3 = at.call(s + "LowerArm")
		out["elbow"] = maxf(out["elbow"], rad_to_deg(((at.call(s + "UpperArm") as Vector3) - e).angle_to((at.call(s + "Hand") as Vector3) - e)))
		var kn: Vector3 = at.call(s + "LowerLeg")
		out["knee"] = minf(out["knee"], kn.z * zs)
		out["knee_bend"] = minf(out["knee_bend"], rad_to_deg(((at.call(s + "UpperLeg") as Vector3) - kn).angle_to((at.call(s + "Foot") as Vector3) - kn)))
	var hp: Vector3 = at.call("Hips")
	out["hips_x"] = absf(hp.x - seat_at.x)
	out["hips_up"] = hp.y - seat_at.y
	out["head"] = (at.call("Head") as Vector3).y if b.has("Head") else 0.0
	out["lean"] = float(st.get("lean", 0.0))
	out["long"] = float(st.get("long", 1.0))
	out["raw"] = "leg %.2f arm %.2f tall %.2f" % [float(st["leg"]) / k * 1.0 / fig.scale.x * 1.0, float(st["arm"]) / k / fig.scale.x, float(st["tall"]) / k / fig.scale.x]
	out["size"] = fig.scale.x
	return out


## What a model's skeleton has: the bones by their human names, limb lengths, fingers.
static func _learn(model: Node3D, sk: Skeleton3D) -> Dictionary:
	var b := {}
	var names := TORSO + ["Neck", "Head"]
	for s in ["Left", "Right"]:
		for part in ["Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot", "Toes"]:
			names.append(s + part)
	# Names as the model's own rig spells them, without case, prefixes or underscores.
	var plain := {}
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower().replace("mixamorig:", "").replace("mixamorig_", "").replace(" ", "").replace("_", "").replace("-", "").replace(".", "")
		if not plain.has(bn):
			plain[bn] = i
	for n: String in names:
		var i := Avatars.bone(model, n)
		if i < 0:
			for alias: String in ALIASES.get(n, []):
				if plain.has(alias):
					i = plain[alias]
					break
		if i >= 0 and not b.values().has(i):
			b[n] = i
	var st := {"b": b, "ok": false}
	for need in ["Hips", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot"]:
		if not b.has(need):
			return st
	var at := func(n: String) -> Vector3:
		return sk.get_bone_global_rest(b[n]).origin
	var lens := {}
	for s in ["Left", "Right"]:
		lens[s + "UpperArm"] = (at.call(s + "LowerArm") - at.call(s + "UpperArm")).length()
		lens[s + "LowerArm"] = (at.call(s + "Hand") - at.call(s + "LowerArm")).length()
		lens[s + "UpperLeg"] = (at.call(s + "LowerLeg") - at.call(s + "UpperLeg")).length()
		lens[s + "LowerLeg"] = (at.call(s + "Foot") - at.call(s + "LowerLeg")).length()
	st["len"] = lens
	st["arm"] = float(lens["LeftUpperArm"]) + float(lens["LeftLowerArm"])
	st["leg"] = float(lens["LeftUpperLeg"]) + float(lens["LeftLowerLeg"])
	# How high the ankle stands over the sole: from the lowest bone of the foot.
	var low: float = at.call("LeftFoot").y
	var floor_y := low
	for i in sk.get_bone_count():
		floor_y = minf(floor_y, sk.get_bone_global_rest(i).origin.y)
	st["tall"] = (at.call("Head") as Vector3).y - floor_y if b.has("Head") else float(st["leg"]) * 1.75
	st["ankle"] = clampf(low - floor_y + 0.03 * float(st["leg"]), 0.06 * float(st["leg"]), 0.16 * float(st["leg"]))
	# Fingers, where the model has them.
	var hm: Dictionary = model.get_meta("human_bones", {}) if model.has_meta("human_bones") else {}
	var find := func(n: String) -> int:
		var i := sk.find_bone(str(hm.get(n, n)))
		if i < 0:
			# (other rigs: LeftHandIndex1, index_01_l, ...)
			var side := "left" if n.begins_with("Left") else "right"
			var rest := n.substr(side.length())
			var num := 1
			var fn := ""
			for seg in ["Proximal", "Intermediate", "Distal"]:
				if rest.ends_with(seg):
					fn = rest.trim_suffix(seg).to_lower()
					num = ["Proximal", "Intermediate", "Distal"].find(seg) + 1
			if fn == "little":
				for alt in ["pinky", "little"]:
					for form in [side + "hand" + alt + str(num), alt + "0" + str(num) + side[0], alt + str(num) + side[0], side[0] + alt + str(num)]:
						if plain.has(form):
							return plain[form]
			else:
				for form in [side + "hand" + fn + str(num), fn + "0" + str(num) + side[0], fn + str(num) + side[0], side[0] + fn + str(num)]:
					if plain.has(form):
						return plain[form]
		return i
	var fingers := {}
	var knuckles := {}
	var hand_tip := {}
	for s in ["Left", "Right"]:
		var list := []
		var first := -1
		var last := -1
		for fn: String in FINGERS:
			var chain := []
			for seg in ["Proximal", "Intermediate", "Distal"]:
				var i: int = find.call(s + fn + seg)
				if i >= 0:
					chain.append(i)
			if chain.is_empty():
				continue
			list.append(chain)
			if first < 0:
				first = chain[0]
			last = chain[0]
			if fn == "Middle":
				hand_tip[s] = chain[0]
		if list.size() >= 2 and first != last:
			fingers[s] = list
			knuckles[s] = [first, last]
			if not hand_tip.has(s):
				hand_tip[s] = (list[list.size() / 2] as Array)[0]
		else:
			# No fingers: the hand's own first child tells which way it points.
			var kids := sk.get_bone_children(b[s + "Hand"])
			if not kids.is_empty():
				hand_tip[s] = kids[0]
	st["fingers"] = fingers
	st["knuckles"] = knuckles
	st["hand_tip"] = hand_tip
	# The hand at rest: which way it points (on from the forearm) and where its palm faces
	# (down, as rigs rest with the arms out or half down).
	var rest_up: Vector3 = Vector3.UP
	if b.has("Head"):
		rest_up = ((at.call("Head") as Vector3) - (at.call("Hips") as Vector3)).normalized()
	var hand_rest := {}
	var hand_along := {}
	var hand_palm := {}
	for s in ["Left", "Right"]:
		var al: Vector3 = ((at.call(s + "Hand") as Vector3) - (at.call(s + "LowerArm") as Vector3)).normalized()
		if hand_tip.has(s):
			var tip_at: Vector3 = sk.get_bone_global_rest(hand_tip[s]).origin - (at.call(s + "Hand") as Vector3)
			if tip_at.length() > 0.0001 and tip_at.normalized().dot(al) > 0.5:
				al = tip_at.normalized()
		var pm: Vector3 = (-rest_up - al * (-rest_up).dot(al))
		if pm.length() < 0.2:
			# (arms hanging straight down at rest: the palms face the body)
			var inward: Vector3 = (at.call("Hips") as Vector3) - (at.call(s + "Hand") as Vector3)
			pm = inward - al * inward.dot(al)
		hand_rest[s] = sk.get_bone_global_rest(b[s + "Hand"]).basis.orthonormalized()
		hand_along[s] = al
		hand_palm[s] = pm.normalized()
	st["hand_rest"] = hand_rest
	st["hand_along"] = hand_along
	st["hand_palm"] = hand_palm
	# The back, bone by bone from the hips up, as this rig has it (rigs name and order their
	# spine bones every which way: go by who hangs from whom).
	var spine := []
	var top: int = b.get("Neck", b.get("Head", -1))
	if top < 0:
		top = b["LeftUpperArm"]
	var up_i := sk.get_bone_parent(top)
	while up_i >= 0 and up_i != b["Hips"] and spine.size() < 8:
		if not (b.has("LeftShoulder") and up_i == b["LeftShoulder"]):
			spine.push_front(up_i)
		up_i = sk.get_bone_parent(up_i)
	spine.push_front(b["Hips"])
	st["chain"] = spine
	var torso := spine.duplicate()
	for n: String in ["Neck", "Head"]:
		if b.has(n) and not torso.has(b[n]):
			torso.append(b[n])
	st["torso"] = torso
	var all := torso.duplicate()
	for n: String in b:
		if not all.has(b[n]):
			all.append(b[n])
	for s: String in fingers:
		for chain: Array in fingers[s]:
			all.append_array(chain)
	st["all"] = all
	st["ok"] = true
	return st


static func _turn(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(axis.normalized(), angle) * g.basis
	sk.set_bone_global_pose(bone, g)


## Turn `bone` so that `child` (a bone below it) comes to lie toward `point`.
static func _aim(sk: Skeleton3D, bone: int, child: int, point: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone)
	var cur := sk.get_bone_global_pose(child).origin - g.origin
	var to := point - g.origin
	if cur.length() < 0.0001 or to.length() < 0.0001:
		return
	g.basis = Basis(Quaternion(cur.normalized(), to.normalized())) * g.basis
	sk.set_bone_global_pose(bone, g)


## Shoulder, elbow, wrist (or hip, knee, ankle): bend the middle joint toward `pole` so the
## end lands on `target`. A target out of reach leaves the limb nearly straight toward it.
static func _two_bone(sk: Skeleton3D, upper: int, lower: int, end: int, target: Vector3, pole: Vector3) -> void:
	var p0 := sk.get_bone_global_pose(upper).origin
	var l1 := (sk.get_bone_global_pose(lower).origin - p0).length()
	var l2 := (sk.get_bone_global_pose(end).origin - sk.get_bone_global_pose(lower).origin).length()
	var axis := target - p0
	var d := clampf(axis.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.995)
	axis = axis.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var side := pole - axis * pole.dot(axis)
	if side.length() < 0.001:
		side = axis.cross(Vector3.UP)
	var mid := p0 + axis * a + side.normalized() * h
	_aim(sk, upper, lower, mid)
	_aim(sk, lower, end, p0 + axis * d)


## The back leaned forward by `deg`, shared between the hips and the spine, and rolled.
static func _torso(sk: Skeleton3D, chain: Array, right: Vector3, fwd: Vector3, deg: float, roll: float) -> void:
	var rad := deg_to_rad(deg)
	for j in chain.size():
		var share := 0.42 if j == 0 else 0.58 / maxf(1.0, chain.size() - 1.0)
		if chain.size() == 1:
			share = 1.0
		_turn(sk, chain[j], right, -rad * share)
		if roll != 0.0:
			_turn(sk, chain[j], fwd, roll * share)

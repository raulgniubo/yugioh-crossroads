class_name RideAI
extends RefCounted
## (0.93.0) The other riders ride. Each one has a runner like yours (RideBike) and holds its bars
## with this: a line through the corners (wide in, tight at the middle, wide out), a speed for every
## bend that it brakes down to in time, room left for whatever is in the way, a move to the side to
## pass something slower, and, for the good ones, a move to cover the side you are trying.
## They used to keep a set speed and change lanes every seven seconds by the clock.

var skill := 0.8                 # how much of the tyres it dares to use, 0.6 to 0.98
var lane := 0.0                  # where across the road it likes to be when nothing asks otherwise
var pace := 40.0                 # the speed it holds on the open road
var nerve := 0.5                 # how readily it covers your line, 0 to 1
var _side := 0.0                 # the move to the side it is making now
var _side_t := 0.0
var _slip_t := 0.0               # a mistake: carrying too much speed in, for this long
var _next_slip := 6.0
var _rng := RandomNumberGenerator.new()


func setup(seed_n: int, skill_n: float, lane_n: float) -> void:
	_rng.seed = seed_n
	skill = skill_n
	lane = lane_n
	_next_slip = _rng.randf_range(8.0, 20.0)


## The bars for this step: [throttle, brake, steer, slide]. `others`: [[gap along the ring, d, speed], ...]
## for whatever is near (riders, traffic, you); `me`: [your gap along, your d, your speed] or [].
func drive(dt: float, bike: RideBike, circ: RideCircuit, others: Array, me: Array, racing: bool) -> Array:
	_side_t = maxf(0.0, _side_t - dt)
	_next_slip -= dt
	if _next_slip <= 0.0:
		# Now and then one of them gets it wrong: the weaker ones more often.
		_next_slip = _rng.randf_range(10.0, 26.0) * (0.5 + skill)
		if racing and _rng.randf() > skill * 0.9:
			_slip_t = _rng.randf_range(0.6, 1.2)
	_slip_t = maxf(0.0, _slip_t - dt)
	var v := bike.v
	# ---- the speed: the open road's, or what the bends ahead allow with the brakes it has
	var want := pace
	var look := 0.0
	var part := skill * (1.12 if _slip_t > 0.0 else 1.0)
	while look < 150.0:
		var k := absf(circ.bend(bike.s + look))
		if k > 0.002:
			var ok := bike.corner_speed(k, part) * 0.97
			want = minf(want, sqrt(ok * ok + 2.0 * 17.0 * skill * look))
		look += 6.0
	# ---- the line: tight at the middle of a bend, wide before and after it
	var here := circ.bend(bike.s + 8.0 + v * 0.25)
	var soon := circ.bend(bike.s + 40.0 + v * 0.9)
	var edge := RideCircuit.HALF - 2.2
	var line := lane * (1.0 - minf(1.0, absf(here) * 90.0))
	if absf(here) > 0.004:
		line += signf(here) * edge * minf(1.0, absf(here) * 75.0) * (0.55 + 0.4 * skill)
	elif absf(soon) > 0.006:
		line -= signf(soon) * edge * 0.7 * skill
	# ---- what is in the way
	var block_gap := 999.0
	var block_v := 0.0
	var block_d := 0.0
	for o in others:
		var g: float = o[0]
		if g > 0.5 and g < 34.0 + v * 0.5 and absf(float(o[1]) - bike.d) < 2.3 and g < block_gap:
			block_gap = g
			block_v = o[2]
			block_d = o[1]
	if block_gap < 900.0 and block_v < v - 0.5:
		if _side_t <= 0.0:
			# Past it on the side with more road.
			var room_r := edge - block_d
			var room_l := block_d + edge
			_side = (block_d + 3.6) if room_r > room_l else (block_d - 3.6)
			_side_t = 2.2
		if block_gap < 7.0 + (v - block_v) * 0.6 and absf(_side - bike.d) > 1.6:
			want = minf(want, block_v + 1.0)      # not round it yet: sit behind
	if _side_t > 0.0:
		line = _side
	# ---- covering your line (the good ones, and only when you are right behind)
	if racing and not me.is_empty() and _side_t <= 0.0:
		var mg: float = me[0]
		if mg < -1.5 and mg > -13.0 and float(me[2]) > v - 1.0:
			line = lerpf(line, float(me[1]), nerve * 0.55)
	line = clampf(line, -edge, edge)
	# ---- the bars
	var reach := 9.0 + v * 0.42
	var aim := atan2(line - bike.d, reach)
	var k_now := circ.bend(bike.s + 4.0)
	var g_lat := RideBike.G_LAT * bike.grip * bike.wet
	var x := clampf((aim - bike.phi) * 3.2 + k_now * v * v / g_lat, -1.0, 1.0)
	var t := 1.0
	var b := 0.0
	if v > want + 1.5:
		t = 0.0
		b = clampf((v - want) / 7.0, 0.15, 1.0)
	elif v > want:
		t = 0.0
	elif v > want - 2.0:
		t = 0.55
	return [t, b, x, false]

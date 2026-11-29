class_name RideBike
extends RefCounted
## (0.93.0) How a runner rides. One of these for you and one for every other rider: the same
## machine, whoever holds the bars.
##
## It lives on the ring's own lines (RideCircuit): `s` meters along, `d` meters across, `phi` the
## way it points against the way the road goes. Leaning is what turns it: the bars ask for a lean,
## the lean comes in at the runner's own rate, and the lean is a pull to that side (the tyres allow
## up to G_LAT). The road bends under it, so a corner has to be ridden: come in too fast and the
## pull is not enough, the runner runs wide and meets the barrier. Braking spends part of what the
## tyres have. Held in a slide (the drift button) the rear steps out, it turns tighter than grip
## allows, loses a little speed, and charges a burst that is let go when the slide ends.
##
## Until now a runner was a number moving toward another number, and steering moved it sideways
## like a cursor (Raul: "de palo").

const G_LAT := 19.0              # the pull to the side at full lean, m/s2 (about two g: this is an arcade)
const LEAN_MAX := 0.86           # 49 degrees
const GEARS := [0.2, 0.36, 0.52, 0.68, 0.84, 1.0]      # each gear's top speed as a part of the runner's own
const BURST := [0.0, 0.9, 1.5, 2.3]                     # seconds of boost a slide gives when let go, by how long it was held
const STAGE_AT := [0.7, 1.6, 2.7]

## What the rider can set in "Handling" (kept with the garage): 1 is as built.
static var tune := {"grip": 1.0, "lean": 1.0, "help": 0.35, "drift": 1.0, "cam": 1.0, "shake": 1.0}

var s := 0.0
var d := 0.0
var v := 0.0
var phi := 0.0
var lean := 0.0                  # + to the right
var y := 0.0                     # height off the road (ramps)
var vy := 0.0
var gear := 0
var rpm := 0.2                   # 0 to 1 across the gear
var shift_t := 0.0
var boost := 0.0                 # seconds of boost left
var boost_age := 9.0
var stun := 0.0
var drift := 0                   # -1 sliding left, 1 right, 0 not
var drift_t := 0.0
var drift_stage := 0
var beta := 0.0                  # how far the rear has stepped out (shown)
var slip := 0.0                  # 0 to 1: how hard the tyres are sliding (sound, smoke)
var wheelie := 0.0
var pitch := 0.0                 # nose down under the brake, up under power
var scraping := 0                # -1 the left barrier, 1 the right
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var ds := 0.0                    # meters along the ring in the last step
var a_long := 0.0                # how hard it is speeding up or slowing (shown, heard)
var a_side := 0.0                # the pull to the side right now
var events: Array = []           # what happened in the last step: "up", "down", "slide", "burst1".."burst3", "land", "crash", "wall"
var hit := 0.0                   # how hard the last crash was, 0 to 1

# The machine (the garage and each rider's own).
var top := 46.0
var grip := 1.0
var pull := 1.0
var weight := 1.0
var crash_k := 1.0
var help := -1.0                 # under 0: what the rider set in Handling; riders run by the game use their own
var wet := 1.0                   # 1 dry, under 1 in the rain


func airborne() -> bool:
	return y > 0.02 or vy > 0.0


## One step. t: throttle 0 to 1, b: brake 0 to 1, x: bars -1 to 1, slide: the drift button held.
func step(dt: float, circ: RideCircuit, t: float, b: float, x: float, slide: bool) -> void:
	events.clear()
	hit = 0.0
	boost = maxf(0.0, boost - dt)
	boost_age += dt
	stun = maxf(0.0, stun - dt)
	shift_t = maxf(0.0, shift_t - dt)
	var grounded := not airborne()
	if stun > 0.0:
		t = 0.0
		x *= 0.35
		slide = false
	throttle = t
	brake = b
	steer = x
	var boosting := boost > 0.0
	var vmax := top * (1.26 if boosting else 1.0)
	# ---- gears: what you hear and how hard it pulls
	rpm = clampf(v / (float(GEARS[gear]) * top), 0.1, 1.06)
	if shift_t <= 0.0 and grounded:
		if rpm > 0.985 and gear < GEARS.size() - 1 and t > 0.2:
			gear += 1
			shift_t = 0.16
			events.append("up")
		elif gear > 0 and v < float(GEARS[gear - 1]) * top * 0.8:
			gear -= 1
			shift_t = 0.09
			events.append("down")
	# ---- speeding up and slowing down
	var a := 0.0
	var gear_pull := 1.5 - 0.11 * gear
	var room := clampf(1.0 - pow(v / vmax, 3.0), 0.0, 1.0)
	var drive := 0.0
	if grounded:
		drive = t * 13.0 * pull * gear_pull * room * (0.25 if shift_t > 0.0 else 1.0) * (1.9 if boosting else 1.0)
		if boosting:
			drive = maxf(drive, 9.0 * room)          # a boost pushes whether you hold the throttle or not
	a += drive
	a -= (1.0 - t) * (2.4 + 0.0016 * v * v) * (1.0 if grounded else 0.3)
	var braking := b * 24.0 * (1.0 if grounded else 0.0)
	a -= braking
	if v > vmax:
		a -= 7.0
	if stun > 0.0 and v > 16.0:
		a -= 20.0
	a -= 9.8 * circ.climb(s) * 0.5
	# ---- the lean, and the pull it gives
	var g_lat := G_LAT * grip * float(tune["grip"]) * wet
	var speed_k := clampf(v / 14.0, 0.2, 1.0)
	var want_lean := x * LEAN_MAX * speed_k
	var sliding := drift != 0
	if sliding:
		want_lean = drift * LEAN_MAX * (0.8 + 0.2 * x * drift)
	var back := signf(want_lean - lean) != signf(lean) or absf(lean) < 0.06      # coming upright or flicking over is quicker than tipping in
	var rate := (5.4 if back else 3.5) * float(tune["lean"]) / weight
	if not grounded:
		rate *= 0.3
	lean = move_toward(lean, want_lean, rate * dt)
	var a_turn := g_lat * lean / LEAN_MAX
	var bend := circ.bend(s)
	var help_k: float = float(tune["help"]) if help < 0.0 else help
	if grounded and not sliding:
		# The road's own bend, part of it taken for you (never more than the tyres have).
		a_turn += clampf(bend * v * v, -g_lat, g_lat) * help_k
	var cap := g_lat
	if sliding:
		# In a slide it turns on the rear tyre: tighter than grip allows when you hold it in,
		# wider when you ease the bars the other way.
		a_turn = drift * g_lat * (0.8 + 0.48 * x * drift) * (0.9 + 0.1 * float(tune["drift"]))
		cap = g_lat * 1.3
		a -= (3.0 + 2.2 * maxf(0.0, x * drift)) / maxf(0.6, float(tune["drift"]))
	else:
		# Braking spends part of what the tyres have.
		cap = sqrt(maxf(g_lat * g_lat - pow(braking * 0.55, 2.0), pow(g_lat * 0.4, 2.0)))
	var asked := absf(a_turn)
	a_turn = clampf(a_turn, -cap, cap)
	var over := maxf(0.0, asked - cap) / g_lat
	slip = lerpf(slip, clampf(over * 2.5 + (0.65 if sliding else 0.0) + (0.35 if b > 0.8 and v > 20.0 else 0.0), 0.0, 1.0), clampf(dt * 10.0, 0.0, 1.0))
	if not grounded:
		a_turn *= 0.15
		slip = 0.0
	a_side = a_turn
	# ---- the slide (drift)
	var can_slide := grounded and v > 16.0 and stun <= 0.0
	if drift == 0:
		if slide and can_slide and absf(x) > 0.25:
			drift = 1 if x > 0.0 else -1
			drift_t = 0.0
			drift_stage = 0
			events.append("slide")
	elif not slide or not can_slide:
		if drift_stage > 0 and can_slide:
			boost = maxf(boost, float(BURST[drift_stage]))
			boost_age = 0.0
			events.append("burst%d" % drift_stage)
		drift = 0
		drift_stage = 0
	else:
		drift_t += dt * (0.65 + minf(1.0, absf(bend) * 70.0) * 0.7)      # it charges faster in a real corner than on a straight
		var st := 0
		for k in STAGE_AT.size():
			if drift_t >= float(STAGE_AT[k]):
				st = k + 1
		if st != drift_stage:
			drift_stage = st
			events.append("stage%d" % st)
	beta = lerpf(beta, (drift * (0.36 + 0.2 * x * drift)) if drift != 0 else signf(a_turn) * over * 0.3, clampf(dt * 7.0, 0.0, 1.0))
	# ---- where it goes
	v = maxf(0.0, v + a * dt)
	a_long = lerpf(a_long, a, clampf(dt * 8.0, 0.0, 1.0))
	var w := a_turn / maxf(v, 8.0)
	var along := v * cos(phi) / maxf(0.25, 1.0 - bend * d)
	phi += (w - bend * along) * dt
	if grounded and not sliding:
		# Bars let go: it comes back to the way the road goes (a runner wants to run straight).
		phi -= phi * clampf(dt * 3.0 * pow(1.0 - minf(1.0, absf(x)), 2.0), 0.0, 1.0)
	phi = clampf(phi, -1.2, 1.2)
	ds = along * dt
	s = fposmod(s + ds, RideCircuit.LAP)
	d += v * sin(phi) * dt
	# ---- the barriers
	scraping = 0
	var lim := RideCircuit.HALF - 0.7
	if absf(d) > lim:
		var side := signf(d)
		var into := v * sin(phi) * side
		d = side * lim
		if into > 0.0:
			if into > 8.5 and v > 26.0:
				hit = clampf(into / 15.0, 0.4, 1.0)
				stun = 0.95 * crash_k
				v *= 0.55
				phi = -side * 0.14
				boost = 0.0
				drift = 0
				drift_stage = 0
				events.append("crash")
			else:
				scraping = int(side)
				v = maxf(v - (9.0 + into * 1.4) * dt, minf(v, 12.0))
				phi = lerpf(phi, -side * 0.02, clampf(dt * 9.0, 0.0, 1.0))
				if into > 3.0:
					events.append("wall")
	# ---- off the ground
	if not grounded:
		vy -= 22.0 * dt
		y += vy * dt
		if y <= 0.0:
			y = 0.0
			vy = 0.0
			events.append("land")
	# ---- how it sits: the front light under power, the nose down on the brake
	var lift := clampf((drive - 13.5) / 9.0, 0.0, 1.0) if gear <= 1 else 0.0
	if boosting and boost_age < 0.55:
		lift = maxf(lift, 0.8)
	wheelie = lerpf(wheelie, lift * 0.3, clampf(dt * (6.0 if lift > wheelie else 9.0), 0.0, 1.0))
	pitch = lerpf(pitch, -b * 0.075 + clampf(drive / 26.0, 0.0, 0.05), clampf(dt * 9.0, 0.0, 1.0))


## The revs as a rider hears and reads them: 0 standing, 1 at the limit, and after each change up
## they fall well back (to about 0.45) however close the gears are, so every gear is a climb you can
## hear. (The true figure only moves between 0.8 and 1 in the top gears: right, and dull.)
func revs() -> float:
	if gear == 0:
		return clampf(rpm, 0.0, 1.06)
	var from := float(GEARS[gear - 1]) / float(GEARS[gear])
	return lerpf(0.45, 1.0, clampf((rpm - from) / maxf(0.05, 1.0 - from), -0.3, 1.1))


## Sent into the air (a ramp).
func jump(up: float) -> void:
	if not airborne():
		vy = up
		y = 0.03


## Hit by something on the road that is not a barrier.
func knock(side: float, hard := 1.0) -> void:
	stun = maxf(stun, 1.2 * crash_k * hard)
	boost = 0.0
	drift = 0
	drift_stage = 0
	v = minf(v, 18.0)
	d += side * 2.2
	phi = side * 0.1
	hit = clampf(hard, 0.4, 1.0)
	events.append("crash")


## The fastest a runner like this can hold a bend of `k` (1 / meters), using `part` of its tyres.
func corner_speed(k: float, part := 1.0) -> float:
	return sqrt(G_LAT * grip * wet * part / maxf(absf(k), 0.0005))

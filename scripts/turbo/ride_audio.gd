class_name RideAudio
extends Node
## (0.93.0) What a runner sounds like. Until now it was one hum made by code whose pitch went up
## with the speedometer. Now the engine is three voices of the same motor (a low growl, the body of
## it, a hard top end) mixed by how fast it is turning and whether the throttle is open, it changes
## gear and you hear the cut, it pops when you shut the throttle at the top of a gear, the tyres
## howl in a slide, the barrier grinds, the wind rises with the speed and a boost has its own roar.
##
## The engine is a real motor held at four speeds (audio/ride/eng_idle, eng_low, eng_mid, eng_high,
## made with ElevenLabs: tools/dev/sound/process_ride.py). Each file holds ONE note (`NOTES`, measured
## there); the game bends each to the note the revs ask for and fades from one to the next, which is
## how racing games have always done an engine. Tyres, barrier, wind and the boost's fire are real
## loops too, and so are the one-off sounds ("ride_shift", "ride_pop", "ride_slide", "ride_crash"...).
## With a file missing, the voice made here by code plays in its place (a four-cylinder's notes added
## up), so a missing file never leaves a hole.

const RATE := 22050
const BASE_HZ := 90.0            # the firing note the voices are built at
## The note each engine file holds (its loudest one, the firing note), in Hz.
const NOTES := {"eng_idle": 153.4, "eng_low": 156.1, "eng_mid": 285.3, "eng_high": 261.1}
const LOOPS := ["eng_idle", "eng_low", "eng_mid", "eng_high", "screech", "scrape", "wind", "roar"]
static var _real: Dictionary = {}      # name -> the real loop, when the game has it
static var _real_seen := false
static var _voices: Array = []   # [AudioStreamWAV low, mid, high, off-throttle]
static var _noise: Dictionary = {}     # name -> AudioStreamWAV (screech, scrape, wind, boost)
static var _shots: Dictionary = {}     # name -> AudioStreamWAV
static var _task := -1

var _eng: Array = []             # the players of the four voices
var _screech: AudioStreamPlayer
var _scrape: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _roar: AudioStreamPlayer
var _rev := 0.3                  # the revs as heard (they lag the real ones a little)
var _load := 0.0
var _cut := 0.0                  # the gap in the drive during a gear change
var _was_throttle := 0.0
var tunnel := false
var master_db := -7.0
const REAL_DB := 6.0             # the real files sit quieter than the made voices (process_ride.py levels them)
var note_hz := 100.0             # the note the motor is on (tests read it)


## The real loops the game has (a file of the player's in "Crossroads Data/ride" wins, like any sound).
static func _find_real() -> void:
	if _real_seen:
		return
	_real_seen = true
	for n in LOOPS:
		var st: AudioStream = Sfx.own_file("ride", n)
		if st == null:
			continue
		st = st.duplicate()
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		elif st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		elif st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(st as AudioStreamWAV).loop_end = int((st as AudioStreamWAV).get_length() * (st as AudioStreamWAV).mix_rate)
		_real[n] = st


static func real_engine() -> bool:
	_find_real()
	return _real.has("eng_idle") and _real.has("eng_low") and _real.has("eng_mid") and _real.has("eng_high")


static func _all_real() -> bool:
	_find_real()
	return _real.size() == LOOPS.size()


## Make the sounds (on another thread; `ready()` says when they are there). Nothing to make when
## the game has every real loop.
static func prepare() -> void:
	if _all_real():
		return
	if not _voices.is_empty() or _task >= 0:
		return
	_task = WorkerThreadPool.add_task(_build_all, false, "the runner's engine")


static func ready() -> bool:
	if _all_real() or not _voices.is_empty():
		return true
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return not _voices.is_empty()


static func _wav(buf: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		var v := buf[i]
		var mag := absf(v)
		if mag > 0.8:
			v = signf(v) * (0.8 + 0.2 * tanh((mag - 0.8) / 0.2))
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


## One voice of the engine: `harm` is how loud each multiple of the firing note is, `rough` how much
## each cylinder differs from the next (that unevenness is the growl), `hiss` the air in it.
static func _voice(harm: Array, rough: float, hiss: float, seed_n: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	# A whole number of engine turns (four firings each), so the end meets the start.
	var turns := 9
	var n := int(round(RATE * turns * 4.0 / BASE_HZ))
	var buf := PackedFloat32Array()
	buf.resize(n)
	var cyl := [1.0, 1.0 - rough * 0.5, 1.0 + rough * 0.35, 1.0 - rough * 0.2]
	var ph: Array = []
	for h in harm.size():
		ph.append(rng.randf() * TAU)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var fire := t * BASE_HZ                      # firings so far
		var which := int(fire) % 4
		var in_fire := fire - floorf(fire)           # 0 to 1 through this firing
		var punch: float = float(cyl[which]) * exp(-in_fire * 3.2)      # each firing is a thump that dies away
		var v := 0.0
		for h in harm.size():
			v += float(harm[h]) * sin(TAU * BASE_HZ * (h + 1) * t + float(ph[h]))
		# the half and quarter notes under it: what makes a motor a motor and not an organ
		v += rough * 0.5 * sin(TAU * BASE_HZ * 0.5 * t) + rough * 0.35 * sin(TAU * BASE_HZ * 0.25 * t + 1.0)
		var air := rng.randf_range(-1.0, 1.0)
		lp += 0.35 * (air - lp)
		buf[i] = (v * (0.55 + 0.45 * punch) + lp * hiss * (0.4 + 0.6 * punch)) * 0.5
	# Level it.
	var peak := 0.001
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	for i in n:
		buf[i] = buf[i] / peak * 0.7
	return _wav(buf, true)


## A length of shaped hiss that loops: `lo` and `hi` are how dull and how sharp it is, `wob` a pulse in it.
static func _hiss(secs: float, lo: float, hi: float, wob: float, tone_hz: float, tone: float, seed_n: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var n := int(RATE * secs)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		a += hi * (x - a)
		b += lo * (a - b)
		var v := (a - b)
		if tone > 0.0:
			v += tone * sin(TAU * tone_hz * t + sin(TAU * 7.0 * t) * 0.8) * (0.6 + 0.4 * sin(TAU * 3.1 * t))
		buf[i] = v * (1.0 - wob * 0.5 + wob * 0.5 * sin(TAU * t * 2.0 / secs * 3.0))
	var fade := int(0.15 * RATE)
	for i in fade:
		var k := float(i) / fade
		buf[i] = buf[i] * k + buf[n - fade + i] * (1.0 - k)
	buf.resize(n - fade)
	var peak := 0.001
	for i in buf.size():
		peak = maxf(peak, absf(buf[i]))
	for i in buf.size():
		buf[i] = buf[i] / peak * 0.7
	return _wav(buf, true)


## A short knock: a thump of `hz` under a burst of hiss, gone in `secs`.
static func _knock(secs: float, hz: float, thump: float, hiss: float, seed_n: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var n := int(RATE * secs)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var a := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / secs
		a += 0.5 * (rng.randf_range(-1.0, 1.0) - a)
		buf[i] = (thump * sin(TAU * hz * t * (1.0 - 0.4 * k)) * exp(-k * 7.0) + hiss * a * exp(-k * 11.0)) * 0.8
	return _wav(buf, false)


static func _build_all() -> void:
	var v: Array = []
	v.append(_voice([1.0, 0.7, 0.42, 0.3, 0.16, 0.1, 0.05], 0.55, 0.1, 11))                           # low: the growl
	v.append(_voice([0.8, 0.9, 0.7, 0.5, 0.38, 0.26, 0.18, 0.12, 0.08], 0.3, 0.18, 12))               # mid: the body
	v.append(_voice([0.45, 0.6, 0.8, 0.75, 0.6, 0.5, 0.42, 0.34, 0.26, 0.2, 0.15, 0.1], 0.16, 0.34, 13))   # high: the scream
	v.append(_voice([0.9, 0.5, 0.3, 0.16, 0.08], 0.85, 0.22, 14))                                      # throttle shut: burbling
	_noise["screech"] = _hiss(1.6, 0.22, 0.75, 0.25, 1180.0, 0.5, 21)
	_noise["scrape"] = _hiss(1.4, 0.3, 0.9, 0.5, 2300.0, 0.25, 22)
	_noise["wind"] = _hiss(3.0, 0.02, 0.2, 0.3, 0.0, 0.0, 23)
	_noise["roar"] = _hiss(2.0, 0.06, 0.5, 0.4, 150.0, 0.3, 24)
	_shots["ride_shift"] = _knock(0.12, 140.0, 0.9, 0.5, 31)
	_shots["ride_pop"] = _knock(0.09, 95.0, 0.7, 1.0, 32)
	_shots["ride_wall"] = _knock(0.3, 70.0, 1.0, 0.9, 33)
	_voices = v


func _ready() -> void:
	_find_real()
	prepare()
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.volume_db = -60.0
		add_child(p)
		_eng.append(p)
	_screech = _extra()
	_scrape = _extra()
	_wind = _extra()
	_roar = _extra()


func _extra() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.volume_db = -60.0
	add_child(p)
	return p


func _db(x: float) -> float:
	return -60.0 if x <= 0.001 else maxf(-60.0, linear_to_db(x))


## A one-off sound: the game's own file if it has one, the one made here if not.
func shot(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if Sfx.play_own(name, volume_db, pitch):
		return
	if _shots.has(name):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.stream = _shots[name]
		p.volume_db = volume_db - 6.0
		p.pitch_scale = pitch
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)


## Every frame, from the runner as it is.
func update(b: RideBike, delta: float, quiet := false) -> void:
	if not ready():
		return
	var real := real_engine()
	if (_eng[0] as AudioStreamPlayer).stream == null:
		var names := ["eng_low", "eng_mid", "eng_high", "eng_idle"]
		for k in 4:
			(_eng[k] as AudioStreamPlayer).stream = _real[names[k]] if real else _voices[k]
			(_eng[k] as AudioStreamPlayer).play(randf() * 0.3)
		for pr in [[_screech, "screech"], [_scrape, "scrape"], [_wind, "wind"], [_roar, "roar"]]:
			(pr[0] as AudioStreamPlayer).stream = _real[pr[1]] if _real.has(pr[1]) else _noise[pr[1]]
			(pr[0] as AudioStreamPlayer).play()
	for ev in b.events:
		match str(ev):
			"up":
				_cut = 0.14
				shot("ride_shift", -9.0, 1.0 + b.gear * 0.05)
			"down":
				_cut = 0.07
				shot("ride_shift", -12.0, 1.25)
	# Shutting the throttle near the top of a gear: it pops on the overrun.
	if _was_throttle > 0.6 and b.throttle < 0.2 and b.revs() > 0.72 and not b.airborne():
		shot("ride_pop", -8.0, randf_range(0.85, 1.2))
		if randf() < 0.6:
			get_tree().create_timer(randf_range(0.09, 0.2)).timeout.connect(func(): shot("ride_pop", -11.0, randf_range(0.9, 1.4)))
	_was_throttle = b.throttle
	_cut = maxf(0.0, _cut - delta)
	# The revs you hear: across the gear, a little behind the real ones; they fall through a change.
	var want_rev := clampf(0.22 + 0.78 * b.revs(), 0.2, 1.08) * (0.9 if _cut > 0.0 else 1.0)
	if b.airborne():
		want_rev = minf(1.08, want_rev + 0.15 * b.throttle)       # wheel off the ground: it spins up
	_rev = lerpf(_rev, want_rev, clampf(delta * 14.0, 0.0, 1.0))
	var open := b.throttle * (0.3 if _cut > 0.0 else 1.0)
	if b.boost > 0.0:
		open = 1.0
	_load = lerpf(_load, open, clampf(delta * 10.0, 0.0, 1.0))
	var shell := 0.0 if quiet else 1.0
	var on := 0.5 + 0.5 * _load          # (throttle shut it still sings: half as loud, not gone)
	if real:
		# The note the motor is on: 3,000 turns a minute (100 Hz) standing, 12,500 (about 415) at the limit.
		note_hz = (100.0 + (_rev - 0.22) / 0.78 * 315.0) * (1.04 if b.boost > 0.0 else 1.0)
		var to_mid := smoothstep(185.0, 270.0, note_hz)          # the deep file hands over to the middle one
		var to_top := smoothstep(300.0, 400.0, note_hz)          # and the scream comes in over it
		var g_low := cos(to_mid * PI * 0.5) * on
		var g_mid := sin(to_mid * PI * 0.5) * (1.0 - 0.35 * to_top) * on
		var g_top := 0.85 * to_top * on * (0.6 + 0.4 * _load)
		var g_idle := (1.0 - _load) * (1.0 - smoothstep(170.0, 300.0, note_hz)) * 0.9
		var set := [[g_low, "eng_low"], [g_mid, "eng_mid"], [g_top, "eng_high"], [g_idle, "eng_idle"]]
		for k in 4:
			var p: AudioStreamPlayer = _eng[k]
			p.pitch_scale = clampf(note_hz / float(NOTES[set[k][1]]), 0.4, 3.0)
			p.volume_db = lerpf(p.volume_db, _db(float(set[k][0]) * shell) + master_db + REAL_DB + (2.5 if tunnel else 0.0), clampf(delta * 16.0, 0.0, 1.0))
	else:
		# 3,000 to 13,000 turns a minute across the note the voices were built at.
		var pitch := lerpf(1.05, 4.3, _rev) * (1.04 if b.boost > 0.0 else 1.0)
		var lows := clampf(1.3 - _rev * 1.6, 0.0, 1.0)
		var highs := clampf((_rev - 0.5) * 2.1, 0.0, 1.0)
		var mids := 1.0 - 0.6 * highs - 0.3 * lows
		var gains := [lows * on, mids * on, highs * on * (0.6 + 0.4 * _load), (1.0 - _load) * (0.35 + 0.3 * _rev)]
		for k in 4:
			var p: AudioStreamPlayer = _eng[k]
			p.pitch_scale = clampf(pitch * (0.5 if k == 0 else 1.0), 0.3, 5.0)
			p.volume_db = lerpf(p.volume_db, _db(float(gains[k]) * shell) + master_db + (2.5 if tunnel else 0.0), clampf(delta * 16.0, 0.0, 1.0))
	# Tyres, barrier, wind, the boost's roar.
	_screech.volume_db = lerpf(_screech.volume_db, _db(clampf(b.slip, 0.0, 1.0) * shell) + master_db - 5.0, clampf(delta * 14.0, 0.0, 1.0))
	_screech.pitch_scale = clampf(0.85 + b.v / 220.0 + absf(b.beta) * 0.2, 0.8, 1.3) if _real.has("screech") else clampf(0.8 + b.v / 90.0 + absf(b.beta) * 0.5, 0.6, 1.8)
	_scrape.volume_db = lerpf(_scrape.volume_db, _db((1.0 if b.scraping != 0 else 0.0) * shell) + master_db - 3.0, clampf(delta * 18.0, 0.0, 1.0))
	_scrape.pitch_scale = clampf(0.85 + b.v / 200.0, 0.8, 1.25) if _real.has("scrape") else clampf(0.7 + b.v / 70.0, 0.6, 1.6)
	_wind.volume_db = lerpf(_wind.volume_db, _db(clampf((b.v - 14.0) / 46.0, 0.0, 1.0) * (0.6 if tunnel else 1.0) * shell) + master_db - 6.0, clampf(delta * 6.0, 0.0, 1.0))
	_wind.pitch_scale = clampf(0.8 + b.v / 150.0, 0.8, 1.4) if _real.has("wind") else clampf(0.7 + b.v / 60.0, 0.6, 2.0)
	_roar.volume_db = lerpf(_roar.volume_db, _db((1.0 if b.boost > 0.0 else 0.0) * shell) + master_db - 4.0, clampf(delta * 10.0, 0.0, 1.0))
	_roar.pitch_scale = clampf(0.9 + b.v / 300.0, 0.85, 1.2) if _real.has("roar") else clampf(0.8 + b.v / 80.0, 0.7, 1.9)


## The voice of the other riders' runners (heard from the road, as they pass): the middle file,
## and the pitch that puts it on the note `rev` (0 to 1) asks for.
static func other_voice() -> AudioStream:
	if real_engine():
		return _real["eng_mid"]
	return _voices[1] if _voices.size() > 1 else null


static func other_pitch(rev: float) -> float:
	if real_engine():
		return clampf((150.0 + rev * 250.0) / float(NOTES["eng_mid"]), 0.5, 1.5)
	return clampf(1.4 + rev * 2.4, 0.5, 4.0)


func hush() -> void:
	for p in get_children():
		if p is AudioStreamPlayer:
			(p as AudioStreamPlayer).volume_db = -60.0

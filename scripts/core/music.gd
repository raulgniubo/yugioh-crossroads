extends Node
## Generated background music (no audio files yet). Tracks are rendered once in a
## background thread, then loop. Music.play("menu") / Music.play("duel")

const RATE := 22050

const TRACKS := {
	"menu": {"bpm": 92.0, "bars": 8, "drums": false, "gain": 0.55,
		"chords": [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62],
			[57, 60, 64], [53, 57, 60], [50, 53, 57], [52, 56, 59]]},
	"duel": {"bpm": 128.0, "bars": 8, "drums": true, "gain": 0.6, "lead": 0.13,
		"chords": [[50, 53, 57], [50, 53, 57], [46, 50, 53], [48, 52, 55],
			[50, 53, 57], [55, 58, 62], [46, 50, 53], [52, 55, 59]]},
	# Someone is nearly out of Life Points: faster, higher, more urgent.
	"duel_tense": {"bpm": 148.0, "bars": 4, "drums": true, "gain": 0.62, "lead": 0.16,
		"chords": [[52, 55, 59], [50, 53, 57], [48, 52, 55], [47, 51, 54]]},
	# Rival themes, picked by who you are facing.
	"duel_rival": {"bpm": 138.0, "bars": 8, "drums": true, "gain": 0.62, "lead": 0.15,
		"chords": [[52, 55, 59], [52, 55, 59], [48, 52, 55], [50, 54, 57],
			[52, 55, 59], [45, 48, 52], [47, 50, 54], [47, 51, 54]]},
	"duel_dark": {"bpm": 116.0, "bars": 8, "drums": true, "gain": 0.6, "lead": 0.12,
		"chords": [[45, 48, 52], [45, 48, 51], [41, 45, 48], [43, 46, 50],
			[45, 48, 52], [44, 47, 51], [41, 45, 48], [40, 44, 47]]},
	"duel_wild": {"bpm": 152.0, "bars": 8, "drums": true, "gain": 0.6, "lead": 0.16,
		"chords": [[57, 61, 64], [57, 61, 64], [53, 57, 60], [55, 59, 62],
			[57, 61, 64], [62, 66, 69], [53, 57, 60], [52, 56, 59]]},
	"victory": {"bpm": 132.0, "bars": 4, "drums": true, "gain": 0.6, "lead": 0.16,
		"chords": [[60, 64, 67], [65, 69, 72], [67, 71, 74], [60, 64, 67]]},
	"defeat": {"bpm": 68.0, "bars": 4, "drums": false, "gain": 0.5,
		"chords": [[57, 60, 64], [53, 56, 60], [55, 58, 62], [52, 55, 59]]},
	# The worlds, each with its own mood.
	"city": {"bpm": 104.0, "bars": 4, "drums": true, "soft": true, "gain": 0.5, "lead": 0.1,
		"chords": [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]},
	"academy": {"bpm": 114.0, "bars": 4, "drums": true, "soft": true, "gain": 0.5, "lead": 0.11,
		"chords": [[62, 66, 69], [59, 62, 66], [55, 59, 62], [57, 61, 64]]},
	"satellite": {"bpm": 96.0, "bars": 4, "drums": true, "gain": 0.52, "lead": 0.09,
		"chords": [[52, 55, 59], [48, 52, 55], [50, 53, 57], [47, 50, 54]]},
	"heartland": {"bpm": 122.0, "bars": 4, "drums": true, "soft": true, "gain": 0.5, "lead": 0.12,
		"chords": [[65, 69, 72], [62, 65, 69], [58, 62, 65], [60, 64, 67]]},
	# Turbo Duels: fast and driving.
	"turbo": {"bpm": 156.0, "bars": 8, "drums": true, "gain": 0.62, "lead": 0.16,
		"chords": [[52, 55, 59], [52, 55, 59], [48, 52, 55], [50, 54, 57],
			[52, 55, 59], [55, 59, 62], [57, 60, 64], [59, 62, 66]]},
	"shop": {"bpm": 84.0, "bars": 4, "drums": false, "gain": 0.5, "lead": 0.08,
		"chords": [[60, 64, 67], [65, 69, 72], [62, 65, 69], [67, 71, 74]]},
	# Story: a memory playing back, the Curator's museum, and the last duel.
	"memory": {"bpm": 66.0, "bars": 4, "drums": false, "gain": 0.5, "lead": 0.1,
		"chords": [[53, 57, 60, 64], [55, 59, 62], [52, 55, 59], [57, 60, 64]]},
	"museum": {"bpm": 58.0, "bars": 4, "drums": false, "gain": 0.5, "lead": 0.06,
		"chords": [[50, 53, 57], [49, 53, 56], [48, 51, 55], [47, 50, 54]]},
	"finale": {"bpm": 132.0, "bars": 8, "drums": true, "gain": 0.62, "lead": 0.16,
		"chords": [[48, 52, 55], [55, 59, 62], [57, 60, 64], [53, 57, 60],
			[48, 52, 55], [55, 59, 62], [53, 57, 60], [55, 59, 62]]},
}
const ORDER := ["menu", "duel", "city", "duel_tense", "victory", "defeat", "academy", "satellite", "heartland", "shop", "turbo", "duel_rival", "duel_dark", "duel_wild", "memory", "museum", "finale"]

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _wanted := ""
var _current := ""
var _thread: Thread


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	if DisplayServer.get_name() == "headless":
		return
	_thread = Thread.new()
	_thread.start(_render_all)


## Your own music: a file named like the track (menu.ogg, duel.mp3, duel_rival.ogg, victory.wav...)
## in a folder called "music" inside your card folder plays instead of the built-in one, on a loop.
var _own := {}


func _own_track(track: String) -> AudioStream:
	if not _own.has(track):
		var s: AudioStream = Sfx.own_file("music", track)
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = not track in ["victory", "defeat"]
		elif s is AudioStreamMP3:
			(s as AudioStreamMP3).loop = not track in ["victory", "defeat"]
		elif s is AudioStreamWAV and not track in ["victory", "defeat"]:
			(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
		_own[track] = s
	return _own[track]


func reload_own() -> void:
	_own.clear()


## A world's own track when there is a file for it ("newdomino" has no generated one), else `fallback`.
func play_place(track: String, fallback: String) -> void:
	if not TRACKS.has(track) and Sfx.own_file("music", track) != null:
		_wanted = track
		_streams[track] = _own_track(track)
		_switch(track)
		return
	play(track if TRACKS.has(track) else fallback)


func play(track: String) -> void:
	if not TRACKS.has(track):
		track = "menu"
	_wanted = track
	if _own_track(track) != null:
		_streams[track] = _own_track(track)
		_switch(track)
		return
	if _streams.has(track):
		_switch(track)


func _render_all() -> void:
	# The track someone is waiting for jumps the queue.
	var todo: Array = ORDER.duplicate()
	while not todo.is_empty():
		var name: String = _wanted if todo.has(_wanted) else todo[0]
		todo.erase(name)
		var stream := _render(TRACKS[name])
		call_deferred("_on_rendered", name, stream)


func _on_rendered(name: String, stream: AudioStreamWAV) -> void:
	if _own_track(name) != null:
		return   # (your own file plays for this one)
	_streams[name] = stream
	if _wanted == name and _current != name:
		_switch(name)


var _boost := 0.0


## Turn the music up (or back down) by this many dB, now and for the tracks that follow.
func set_boost(db: float) -> void:
	_boost = db
	if _players.is_empty():
		return
	if _fade != null and _fade.is_valid() and _fade.is_running():
		_begin_fade(_players[1 - _active], _players[_active])      # a change of track is under way: it ends at the new level
	elif _players[_active].playing:
		if _boost_tw != null and _boost_tw.is_valid():
			_boost_tw.kill()
		_boost_tw = create_tween()
		_boost_tw.tween_property(_players[_active], "volume_db", -3.0 + _boost, 0.6)


## (0.87.0) One change of track at a time. A duel asks for its music twice in the same breath
## (the plain theme, then the one that suits who you face). The first change was still running
## when the second began, and when it finished it stopped the player the NEW track had just
## been given: every duel against someone with a theme of their own went on in silence.
var _fade: Tween
var _boost_tw: Tween


func _begin_fade(old: AudioStreamPlayer, nxt: AudioStreamPlayer) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _boost_tw != null and _boost_tw.is_valid():
		_boost_tw.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(nxt, "volume_db", -3.0 + _boost, 1.2)
	_fade.tween_property(old, "volume_db", -80.0, 1.2)
	_fade.chain().tween_callback(old.stop)


func _switch(track: String) -> void:
	if _current == track:
		return
	_current = track
	var old := _players[_active]
	_active = 1 - _active
	var nxt := _players[_active]
	nxt.stop()          # (it may still be on its way out from the change before this one)
	nxt.stream = _streams[track]
	nxt.volume_db = -40.0
	nxt.play()
	_begin_fade(old, nxt)


## (0.88.0) Quiet, for a loading card: whatever plays fades out, and nothing is "current", so the
## next play() starts its track afresh even if it is the same one.
func hush(secs := 0.6) -> void:
	_wanted = ""
	_current = ""
	if _players.is_empty():
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if _boost_tw != null and _boost_tw.is_valid():
		_boost_tw.kill()
	_fade = create_tween().set_parallel()
	for pl in _players:
		_fade.tween_property(pl, "volume_db", -80.0, secs)
	_fade.chain().tween_callback(func():
		for pl in _players:
			pl.stop())


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


static func _hz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


func _render(t: Dictionary) -> AudioStreamWAV:
	var bpm: float = t["bpm"]
	var beat := 60.0 / bpm
	var bars: int = t["bars"]
	var chords: Array = t["chords"]
	var n := int(bars * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var bar_len := int(4 * beat * RATE)
	var sixteenth := int(beat * RATE / 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	var phases := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var bass_phase := 0.0
	var arp_phase := 0.0
	var lead_phase := 0.0
	var lead_gain: float = float(t.get("lead", 0.0))
	var soft: bool = t.get("soft", false)
	# The tune: one note per 8th (or a rest), picked from the chord with a few steps in between.
	var tune: Array = []
	for bar_i in bars:
		var ch: Array = chords[bar_i]
		var pool := [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[0] + 24, ch[1] + 24, ch[2] + 12 + 2]
		var last := 2
		for e in 8:
			if rng.randf() < 0.22 and e != 0:
				tune.append(0)
			else:
				last = clampi(last + rng.randi_range(-2, 2), 0, pool.size() - 1)
				tune.append(pool[last])
	for i in n:
		var bar := (i / bar_len) % bars
		var chord: Array = chords[bar]
		var in_bar := i % bar_len
		var bar_pos := float(in_bar) / bar_len
		# Pad: two detuned saws per chord note, gently filtered
		var pad := 0.0
		for k in 3:
			var f := _hz(chord[k])
			for d in 2:
				var idx := k * 2 + d
				phases[idx] = fmod(phases[idx] + f * (1.0 + (d * 2 - 1) * 0.004) / RATE, 1.0)
				pad += phases[idx] * 2.0 - 1.0
		pad /= 6.0
		lp += 0.06 * (pad - lp)
		var swell := 0.6 + 0.4 * sin(bar_pos * PI)
		var s := lp * 0.35 * swell
		# Bass: root on 8th notes
		var eighth := int(beat * RATE / 2.0)
		var in_eighth := float(i % eighth) / eighth
		var bf := _hz(chord[0] - 12)
		bass_phase = fmod(bass_phase + bf / RATE, 1.0)
		var bass_env := pow(1.0 - in_eighth, 1.5)
		s += (sin(bass_phase * TAU) + 0.3 * sign(sin(bass_phase * TAU))) * 0.22 * bass_env
		# Arp: chord notes up an octave, 16ths, plucky triangle
		var step := (in_bar / sixteenth) % 8
		var arp_note: int = chord[[0, 1, 2, 1, 0, 2, 1, 2][step]] + 12
		var in_step := float(in_bar % sixteenth) / sixteenth
		arp_phase = fmod(arp_phase + _hz(arp_note) / RATE, 1.0)
		var tri := 1.0 - 4.0 * absf(arp_phase - 0.5)
		s += tri * 0.12 * exp(-in_step * 4.0)
		if lead_gain > 0.0:
			var note: int = tune[((i / eighth) % (bars * 8))]
			if note > 0:
				lead_phase = fmod(lead_phase + _hz(note) / RATE, 1.0)
				var sq := (1.0 if lead_phase < 0.35 else -1.0) * 0.6 + sin(lead_phase * TAU) * 0.6
				s += sq * lead_gain * exp(-in_eighth * 2.2) * minf(1.0, in_eighth * 40.0)
		if t["drums"]:
			var in_beat := float(i % int(beat * RATE)) / (beat * RATE)
			# Kick on every beat
			var kf := 50.0 + 120.0 * exp(-in_beat * 30.0)
			s += sin(TAU * kf * in_beat * beat) * exp(-in_beat * 9.0) * (0.25 if soft else 0.5)
			# Hats on the off-beat 8ths
			if in_eighth < 0.25 and (i / eighth) % 2 == 1:
				s += rng.randf_range(-1.0, 1.0) * 0.06 * (1.0 - in_eighth * 4.0)
			# Snare on 2 and 4
			var beat_idx := (in_bar / int(beat * RATE)) % 4
			if beat_idx == 1 or beat_idx == 3:
				s += rng.randf_range(-1.0, 1.0) * (0.08 if soft else 0.18) * exp(-in_beat * 14.0)
		buf[i] = s * float(t["gain"])
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

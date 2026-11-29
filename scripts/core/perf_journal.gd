class_name PerfJournal
## (0.92.0) What was slow, written down on the machine it was slow on.
##
## The jerks Raul sees on his PC (the start of the game, the loading card, the menu) do not show the
## same way on the machine the game is built on: no graphics card there, and stand-ins for his own
## duelist models. So the game keeps a small journal of its own: every frame that took long, where,
## whether the loading card was up, and what was being made in it (a portrait, a model read from
## its file, a person put into a world). It goes to "Crash reports/performance.txt" in Crossroads
## Data when the place changes and when the game closes. Sent over, it says what to fix.
##
## It costs one clock reading a frame. Nothing here is shown in the game.

const SLOW_MS := 70.0          # a frame this long is seen (under 14 a second)
const GAP_MS := 250.0          # the loading card standing still this long is seen
const KEEP := 700              # lines kept

static var _lines: PackedStringArray = []
static var _notes: PackedStringArray = []      # what took time in this frame, said by whoever did it
static var _last_us := 0
static var _place := ""
static var _frames := 0
static var _slow := 0
static var _worst := 0.0
static var _since := 0
static var _dirty := false
static var _saved_ms := 0
static var on := true


## Whoever does something that can take long says so: it is attached to the frame it fell in.
static func note(what: String, ms: float) -> void:
	if on and ms >= 8.0 and _notes.size() < 12:
		_notes.append("%s %.0f ms" % [what, ms])


## Once a frame (Router).
static func frame(place: String, loading: bool) -> void:
	if not on:
		return
	var now := Time.get_ticks_usec()
	var real := (now - _last_us) / 1000.0 if _last_us != 0 else 0.0
	_last_us = now
	if place != _place:
		_close_place()
		_place = place
		_since = Time.get_ticks_msec()
	_frames += 1
	if real > SLOW_MS and _frames > 3:
		_slow += 1
		_worst = maxf(_worst, real)
		_add("%7.1f s  %5.0f ms  %s%s" % [Time.get_ticks_msec() / 1000.0, real, "behind the card" if loading else "IN FRONT OF YOU", ("  :  " + ", ".join(_notes)) if not _notes.is_empty() else ""])
	_notes.clear()
	# Kept on disk as it goes too (every two minutes, when there is something new: a small file),
	# so a game that is closed in a way nobody hears about has still written it.
	if _dirty and Time.get_ticks_msec() - _saved_ms > 120000:
		save()


## The loading card stood still (Router.pulse sees it).
static func gap(ms: float) -> void:
	if on and ms >= GAP_MS:
		_add("%7.1f s  %5.0f ms  the loading card stood still%s" % [Time.get_ticks_msec() / 1000.0, ms, ("  :  " + ", ".join(_notes)) if not _notes.is_empty() else ""])
		_notes.clear()


static func _add(line: String) -> void:
	_lines.append(line)
	_dirty = true
	if _lines.size() > KEEP:
		_lines = _lines.slice(_lines.size() - KEEP + 100)


static func _close_place() -> void:
	if _place == "" or _frames < 4:
		_frames = 0
		_slow = 0
		_worst = 0.0
		return
	var sec := maxf((Time.get_ticks_msec() - _since) / 1000.0, 0.001)
	_add("   == %s: %d frames in %.0f s (%.0f a second), %d over %d ms, the longest %.0f ms" % [_place, _frames, sec, _frames / sec, _slow, int(SLOW_MS), _worst])
	_frames = 0
	_slow = 0
	_worst = 0.0


static func text() -> String:
	var set_name := ""
	var root: Node = (Engine.get_main_loop() as SceneTree).root if Engine.get_main_loop() is SceneTree else null
	if root != null and root.has_node("Settings") and root.get_node("Settings").has_method("gfx_preset_name"):
		set_name = str(root.get_node("Settings").call("gfx_preset_name"))
	var win := DisplayServer.window_get_size()
	var head := "Yu-Gi-Oh! Crossroads %s, performance journal, %s\n%s, %s, %s (%s), window %d x %d, graphics %s\nA line is one frame that took more than %d ms: when (seconds since the game started), how long, where, and what was being made in it.\n\n" % [
			Replays.game_version(), Time.get_datetime_string_from_system(false, true), OS.get_name(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
			win.x, win.y, set_name, int(SLOW_MS)]
	return head + "\n".join(_lines) + "\n"


## Written when the place changes and when the game closes (a small file, behind the card).
static func save(closing := false) -> void:
	if not on or DisplayServer.get_name() == "headless":
		return
	if closing:
		_close_place()
	if not _dirty:
		return
	_dirty = false
	_saved_ms = Time.get_ticks_msec()
	var base := Saves.data_dir()
	if base == "":
		return
	var dir := base.path_join("Crash reports")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("performance.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string(text())
		f.close()

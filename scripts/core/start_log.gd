class_name StartLog
## (0.96.5) What the game did while it started, written a step at a time and saved at every step.
##
## For a phone that locks up before the menu: the performance journal is only written when a place
## changes, so a start that never finishes left nothing behind to read. This file has the device
## (model, memory, graphics chip) and, for every step of the start, the time and the memory in use
## and still free. The last line that got written is where it stopped.
##
## "Crossroads Data/Crash reports/start_log.txt" (the start before it: start_log_previous.txt).
## Phones and tablets only (and --start-log on a computer).

static var _f: FileAccess
static var _on := -1
static var failed_before := false      # the start before this one never reached the menu
static var _done := false


static func _flag() -> String:
	return OS.get_user_data_dir().path_join("starting.flag")


static func on() -> bool:
	if _on < 0:
		_on = 1 if (Device.real_mobile() or "--start-log" in OS.get_cmdline_user_args()) else 0
	return _on == 1


static func begin() -> void:
	if not on() or _f != null:
		return
	failed_before = FileAccess.file_exists(_flag())
	var fl := FileAccess.open(_flag(), FileAccess.WRITE)
	if fl != null:
		fl.store_string("1")
		fl.close()
	var base := Saves.data_dir()
	if base == "":
		base = OS.get_user_data_dir()
	var dir := base.path_join("Crash reports")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("start_log.txt")
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, dir.path_join("start_log_previous.txt"))
	_f = FileAccess.open(path, FileAccess.WRITE)
	if _f == null:
		return
	var win := DisplayServer.window_get_size()
	_f.store_line("Yu-Gi-Oh! Crossroads %s, start log, %s" % [str(ProjectSettings.get_setting("application/config/version", "")), Time.get_datetime_string_from_system(false, true)])
	_f.store_line("%s %s, %s, memory %.1f GB (free now %.1f GB), %d processors" % [OS.get_name(), OS.get_version(), OS.get_model_name(),
			Device.memory_gb(), Device.free_mb() / 1024.0, OS.get_processor_count()])
	_f.store_line("graphics chip %s, %s (%s), screen %d x %d" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name(), win.x, win.y])
	_f.store_line("pictures sized for this device: %s (places %d, people %d)" % ["yes" if TexFit.on() else "no (as on a computer)", TexFit._cap_places, TexFit._cap_people])
	_f.store_line("level %s, 3D resolution %s, view %d m, %s, at most %d catch-up steps" % [Settings.gfx_preset_name(), str(Settings.RES_NAMES[clampi(Settings.mobile_res, 0, Settings.RES_NAMES.size() - 1)]),
			int(Settings.view_far()), "phone" if Device.phone() else ("tablet" if Device.mobile() else "computer"), Engine.max_physics_steps_per_frame])
	_f.store_line("frame rate chosen %d, limit in force %d, V-Sync %s, screen %.0f Hz" % [Settings.mobile_fps, Engine.max_fps,
			"on" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "off", DisplayServer.screen_get_refresh_rate()])
	var pads: Array = []
	for d in Input.get_connected_joypads():
		pads.append(Input.get_joy_name(d))
	_f.store_line("controllers the system reports: %s" % (", ".join(pads) if not pads.is_empty() else "none"))
	if failed_before:
		_f.store_line("THE START BEFORE THIS ONE DID NOT REACH THE MENU: the opening is left out this time.")
	_f.store_line("")
	_f.flush()
	step("start")
	_last_exits.call_deferred()


## (0.96.7) Android keeps a note of why each of the game's last runs ended: closed by the player,
## ended by the system for memory, a crash, not answering... Written here, newest first, so "it
## starts over when I come back from another app" can be told apart: the system taking the memory
## back while the game waited, or the game falling over as it came back.
const EXIT_REASONS := {0: "not known", 1: "the game closed itself", 2: "ended by a signal (often the system wanting memory)",
	3: "ENDED BY THE SYSTEM: LOW ON MEMORY", 4: "CRASH (game code)", 5: "CRASH (engine or graphics driver)", 6: "NOT ANSWERING (ANR)",
	7: "could not start", 8: "a permission changed", 9: "used too much (processor or battery)", 10: "closed by the player",
	11: "stopped by the player", 12: "something it depends on ended", 13: "other", 14: "frozen by the system", 15: "the app's state changed", 16: "the app was updated"}

static func _last_exits() -> void:
	if _f == null or OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	var rt = Engine.get_singleton("AndroidRuntime")
	if rt == null:
		return
	var act = rt.getActivity()
	if act == null:
		return
	var am = act.getSystemService("activity")
	if am == null:
		_line("how the last runs ended: the system would not say")
		return
	_line("the system allows the game %s MB (%s MB as a large app); short-of-memory phone: %s" % [str(am.getMemoryClass()), str(am.getLargeMemoryClass()), str(am.isLowRamDevice())])
	var list = am.getHistoricalProcessExitReasons(str(act.getPackageName()), 0, 5)
	if list == null:
		_line("how the last runs ended: no list")
		return
	var n := int(list.size())
	_line("how the last %d runs ended (newest first):" % n)
	# (0.97.1) The S22's log had the heading and nothing under it: the list's own get() is also
	# the name of an engine call. Its items are taken as a plain array instead.
	var items: Array = []
	var arr = list.toArray()
	if arr is Array:
		items = arr
	var shown := 0
	for e in items:
		if e == null:
			continue
		shown += 1
		var reason := int(e.getReason())
		_line("   %s UTC  %s  [%s]  it was %s, holding %d MB" % [Time.get_datetime_string_from_unix_time(int(e.getTimestamp()) / 1000, true),
				str(EXIT_REASONS.get(reason, "reason %d" % reason)), str(e.getDescription()),
				"on screen" if int(e.getImportance()) <= 200 else "in the background", int(e.getRss()) / 1024])
	if shown == 0 and n > 0:
		_line("   (the system has them, but they could not be read: %s)" % type_string(typeof(arr)))


static func _line(text: String) -> void:
	if _f == null:
		return
	_f.store_line(text)
	_f.flush()


## (0.97.1) A line of its own, with the time: a setting changed, something the game noticed.
static func say(what: String) -> void:
	_line("%7.1f s  %s" % [Time.get_ticks_msec() / 1000.0, what])


## One line: when, what, and the memory. Saved at once.
static func step(what: String) -> void:
	if _f == null or _done:
		return
	_f.store_line("%7.1f s  %-34s | game %d MB, pictures %d MB, graphics %d MB | phone free %d MB | small pictures made %d, read %d" % [
			Time.get_ticks_msec() / 1000.0, what, int(Device.game_mb()),
			int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
			int(Device.free_mb()), TexFit.made, TexFit.read])
	var heat := Device.heat_text()
	if heat != "":
		_f.store_line("            " + heat)
	_f.flush()


## The menu is up and answering: the start is over (and counted as a good one).
static func reached_menu() -> void:
	if not on():
		return
	step("the menu is up")
	if FileAccess.file_exists(_flag()):
		DirAccess.remove_absolute(_flag())


## Later steps (a world, a duel) still go in the file; `finish` closes it for good.
static func finish() -> void:
	if _f != null:
		step("closing")
		_f.close()
		_f = null
	_done = true

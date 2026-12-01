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
	var mem: Dictionary = OS.get_memory_info()
	_f.store_line("Yu-Gi-Oh! Crossroads %s, start log, %s" % [str(ProjectSettings.get_setting("application/config/version", "")), Time.get_datetime_string_from_system(false, true)])
	_f.store_line("%s %s, %s, memory %.1f GB (free now %.1f GB), %d processors" % [OS.get_name(), OS.get_version(), OS.get_model_name(),
			float(mem.get("physical", 0)) / 1073741824.0, float(mem.get("available", mem.get("free", 0))) / 1073741824.0, OS.get_processor_count()])
	_f.store_line("graphics chip %s, %s (%s), screen %d x %d" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name(), win.x, win.y])
	_f.store_line("pictures sized for this device: %s" % ("yes" if TexFit.on() else "no (as on a computer)"))
	if failed_before:
		_f.store_line("THE START BEFORE THIS ONE DID NOT REACH THE MENU: the opening is left out this time.")
	_f.store_line("")
	_f.flush()
	step("start")


## One line: when, what, and the memory. Saved at once.
static func step(what: String) -> void:
	if _f == null or _done:
		return
	var mem: Dictionary = OS.get_memory_info()
	_f.store_line("%7.1f s  %-34s | game %d MB, pictures %d MB, graphics %d MB | phone free %d MB | small pictures made %d, read %d" % [
			Time.get_ticks_msec() / 1000.0, what, int(OS.get_static_memory_usage() / 1048576.0),
			int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
			int(float(mem.get("available", mem.get("free", 0))) / 1048576.0), TexFit.made, TexFit.read])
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

class_name Device
extends RefCounted
## (0.96.0) What the game is running on: a computer, a tablet or a phone.
##
## Everything that is only for phones and tablets asks here first, so a computer never takes a
## path that was written for a touch screen. On a computer the game can be told to act like a
## tablet or a phone with `-- --as-mobile=tablet` (or `=phone`): that is how the touch parts are
## tried and tested without a device. It changes behaviour and layout only, never where files are.


## A phone or a tablet (or a computer told to act like one).
static func mobile() -> bool:
	return real_mobile() or _pretend() != ""


## Really on a phone or a tablet.
static func real_mobile() -> bool:
	return OS.has_feature("mobile")


static func ios() -> bool:
	return OS.has_feature("ios")


static func android() -> bool:
	return OS.has_feature("android")


## A phone: a small screen, where text and buttons have to be bigger.
static func phone() -> bool:
	var p := _pretend()
	if p != "":
		return p == "phone"
	if not real_mobile():
		return false
	if not Engine.has_meta("dev_phone"):
		var small := inches() < 7.0
		if ios():
			small = OS.get_model_name().to_lower().begins_with("iphone")
		Engine.set_meta("dev_phone", small)
	return bool(Engine.get_meta("dev_phone"))


static func tablet() -> bool:
	return mobile() and not phone()


## The screen's diagonal, in inches (0 when it cannot be told).
static func inches() -> float:
	var dpi := DisplayServer.screen_get_dpi()
	if dpi <= 0:
		return 0.0
	var s := Vector2(DisplayServer.screen_get_size())
	return s.length() / float(dpi)


## "tablet", "phone" or "" (dev: --as-mobile).
static func _pretend() -> String:
	if not Engine.has_meta("dev_pretend"):
		var v := ""
		for a in OS.get_cmdline_user_args():
			if a == "--as-mobile":
				v = "tablet"
			elif a.begins_with("--as-mobile="):
				v = a.trim_prefix("--as-mobile=")
		Engine.set_meta("dev_pretend", v)
	return str(Engine.get_meta("dev_pretend"))


## The device's memory, in GB (0 when it cannot be told).
static var _mem_gb := -1.0

static func memory_gb() -> float:
	if _mem_gb >= 0.0:
		return _mem_gb
	var m: Dictionary = OS.get_memory_info()
	var bytes := float(m.get("physical", 0))
	if bytes <= 0.0:
		# (0.96.6) Android answers -1 (a Galaxy S22's start log read "memory -0.0 GB"): the
		# system's own count, in kB.
		bytes = meminfo_kb("MemTotal") * 1024.0
	_mem_gb = bytes / 1073741824.0
	return _mem_gb


## A line of /proc/meminfo or /proc/self/status (Android, Linux), in kB; 0 where there is none.
## (0.97.0) On Android the game's own file reading may not open /proc (the S22 read 0): there
## it is read through Java's own file reader.
static func meminfo_kb(what: String, file := "/proc/meminfo") -> float:
	if OS.get_name() == "Android":
		return _java_proc_kb(what, file)
	if not FileAccess.file_exists(file):
		return 0.0
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return 0.0
	# (these files say they are 0 bytes long: read line by line, a few dozen at most)
	for i in 80:
		var line := f.get_line()
		if line.begins_with(what + ":"):
			return float(line.trim_prefix(what + ":").strip_edges().get_slice(" ", 0))
		if line == "" and f.eof_reached():
			break
	return 0.0


## What the phone still has free, and what the game itself holds, in MB (0 when it cannot be told).
static func free_mb() -> float:
	var m: Dictionary = OS.get_memory_info()
	var b := float(m.get("available", m.get("free", 0)))
	return b / 1048576.0 if b > 0.0 else meminfo_kb("MemAvailable") / 1024.0


static func game_mb() -> float:
	var b := float(OS.get_static_memory_usage())
	return b / 1048576.0 if b > 0.0 else meminfo_kb("VmRSS", "/proc/self/status") / 1024.0


# ------------------------------------------------------------------ Android: the shared folder

const ANDROID_ALL_FILES := "android.permission.MANAGE_EXTERNAL_STORAGE"


## Android: may the game read and write the phone's shared storage (where "Crossroads Data" is)?
## Asked once, with a screen that says what for (DeviceCheck). Always true anywhere else.
static func files_ok() -> bool:
	if not android():
		return true
	return OS.get_granted_permissions().has(ANDROID_ALL_FILES)


## The top of the shared storage on Android ("Internal storage" when the tablet is plugged into
## a computer): /storage/emulated/0 on nearly every device.
static func android_storage() -> String:
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs != "" and docs.ends_with("/Documents"):
		return docs.get_base_dir()
	return "/storage/emulated/0"


## (0.96.0) A camera's vertical angle made for a 16:9 screen, opened up on a narrower phone or
## tablet screen (an iPad is 4:3) so the same width is in the picture: the whole duel table, not
## its middle. Anything 16:9 or wider, and every computer, keeps the angle as it is.
static func widen_fov(vfov: float) -> float:
	if not mobile():
		return vfov
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return vfov
	var r := tree.root.get_visible_rect().size
	var aspect := r.x / maxf(1.0, r.y)
	if aspect >= 16.0 / 9.0 - 0.01:
		return vfov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vfov) * 0.5) * (16.0 / 9.0) / aspect))


## (0.96.0) A finger on the screen also comes as a mouse click (Godot makes one from it). Code that
## listens for both answers this, so a tap counts once: true only when no click is made from it.
static func own_touch(e: InputEvent) -> bool:
	return e is InputEventScreenTouch and e.pressed \
			and not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true))


static var _java_ok := 1
static var _fr_c = null
static var _br_c = null


static func _java_proc_kb(what: String, file: String) -> float:
	if _java_ok == 0:
		return 0.0
	if _fr_c == null:
		_fr_c = JavaClassWrapper.wrap("java.io.FileReader")      # (wrapped once: it looks the whole class up)
		_br_c = JavaClassWrapper.wrap("java.io.BufferedReader")
	var fr_c = _fr_c
	var br_c = _br_c
	if fr_c == null or br_c == null:
		_java_ok = 0
		return 0.0
	var fr = fr_c.FileReader(file)
	if fr == null:
		_java_ok = 0
		return 0.0
	var br = br_c.BufferedReader(fr)
	if br == null:
		_java_ok = 0
		return 0.0
	var out := 0.0
	for i in 80:
		var line = br.readLine()
		if line == null:
			break
		var t := str(line)
		if t.begins_with(what + ":"):
			out = float(t.trim_prefix(what + ":").strip_edges().get_slice(" ", 0))
			break
	br.close()
	return out


## (0.97.1) Android: how hot the phone says it is, the battery saver, and the battery, in a few
## words for the logs ("" elsewhere). A phone that heats up slows its own chips down, and the
## battery saver holds the processor back: both make the game slow without the game changing.
const HEAT_WORDS := ["cool", "warm (light)", "HOT (moderate: chips slowed)", "VERY HOT (severe: chips slowed a lot)", "CRITICAL", "EMERGENCY", "SHUTTING DOWN"]
static var _power = null
static var _battery = null
static var _heat_tried := false


## (0.97.3) The phone's heat as a number: 0 cool, 1 warm, 2 hot (chips slowed), 3 and up worse;
## -1 when it cannot be read (not Android). Read with heat_text, which keeps it here.
static var heat_level := -1


static func heat_text() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return ""
	if not _heat_tried:
		_heat_tried = true
		var rt = Engine.get_singleton("AndroidRuntime")
		var act = rt.getActivity() if rt != null else null
		if act != null:
			_power = act.getSystemService("power")
			_battery = act.getSystemService("batterymanager")
	var bits: Array = []
	if _power != null:
		var st = _power.getCurrentThermalStatus()
		if st != null:
			heat_level = int(st)
			bits.append("phone heat: %s" % (HEAT_WORDS[clampi(int(st), 0, HEAT_WORDS.size() - 1)]))
		var saver = _power.isPowerSaveMode()
		if saver != null and bool(saver):
			bits.append("BATTERY SAVER ON (slows the game)")
	if _battery != null:
		var lv = _battery.getIntProperty(4)       # (BATTERY_PROPERTY_CAPACITY)
		var ch = _battery.isCharging()
		if lv != null:
			bits.append("battery %d%%%s" % [int(lv), " charging" if ch != null and bool(ch) else ""])
	return ", ".join(bits)

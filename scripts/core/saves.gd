class_name Saves
extends RefCounted
## Everything about where the game keeps its things.
##
## The game folder: a folder called "Crossroads Data" beside the game holds the cards, your
## own models and the saves. If there is none, the folder picked in Settings is used.
## Save slots hold the WHOLE game (story, cards, Duel Points, decks, world progress), because
## all of those belong together. Loading, starting over and admin mode swap the save files and
## restart the game, so every part of it wakes up on the same save.

const FILES := ["story.cfg", "shop.cfg", "roam.cfg", "turbo.cfg", "tourney.cfg", "roam_extras.cfg", "profile.cfg", "opening.cfg", "collection.cfg", "academy.cfg", "knockout.cfg", "stars.cfg", "place.cfg",
	"campus.cfg", "campus_cards.cfg", "legends.cfg"]     # (the Academy story, 0.65.0: its state and its own cards)
const SLOTS := 5
static var RUNNING := u("running.txt")      # there while the game runs; still there at the next start = it did not close properly
static var PENDING := u("pending_save.txt")
const PIN := "1010"
const DATA_NAME := "Crossroads Data"


## (0.74.2) Where the game keeps everything it writes while you play: your game, your settings,
## your Duel Group, its own caches. With "Crossroads Data" beside the game that is
## Crossroads Data/game and nothing else: a copy of the folder is a separate game that shares
## nothing with any other copy (before 0.74.2 the game worked from the system's hidden folder,
## which every copy shared, and only mirrored it into Crossroads Data). Without the folder (a
## locked drive, a test run) it is the system's own place, user://. Always ends in "/".
static func u(rel: String) -> String:
	if not Engine.has_meta("cr_base"):
		var b := "user://"
		if portable():
			b = data_home().path_join("game") + "/"
			DirAccess.make_dir_recursive_absolute(b)
		Engine.set_meta("cr_base", b)
	return str(Engine.get_meta("cr_base")) + rel


## Once, the first time a version with the game inside the folder starts: what only ever lived in
## the hidden folder comes into this one (the Duel Group; the settings when the folder has none).
## The hidden folder itself is left as it is (an older copy of the game may still use it).
static func adopt_hidden() -> void:
	if not portable() or FileAccess.file_exists(u(".adopted")):
		return
	var hid := "user://"
	if DirAccess.dir_exists_absolute(hid + "online") and not DirAccess.dir_exists_absolute(u("online")):
		_copy_tree(hid + "online", u("online"))
	for f in SHARED:
		var in_folder := data_home().path_join("saves").path_join(str(f))
		if not FileAccess.file_exists(in_folder) and not FileAccess.file_exists(u(str(f))) and FileAccess.file_exists(hid + str(f)):
			DirAccess.copy_absolute(hid + str(f), u(str(f)))
	var mark := FileAccess.open(u(".adopted"), FileAccess.WRITE)
	if mark:
		mark.store_string(str(ProjectSettings.get_setting("application/config/version", "")))
		mark.close()
	print("SAVES the game now lives in ", u(""))


static func _copy_tree(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_tree(from.path_join(d), to.path_join(d))


## Where the game itself sits (on a Mac: the folder the app is in). On a phone or a tablet
## (0.96.0) there is no folder beside the game: it is the place on the device where the player
## puts "Crossroads Data" (iPad/iPhone: the game's own folder, seen in the Files app; Android:
## the top of the shared storage, once the game may read it).
static func game_dir() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game-dir="):
			return a.trim_prefix("--game-dir=")      # dev: pretend the game sits in this folder
	if Device.ios():
		return OS.get_user_data_dir()
	if Device.android():
		return Device.android_storage() if Device.files_ok() else OS.get_user_data_dir()
	var exe := OS.get_executable_path().get_base_dir()
	if OS.get_name() == "macOS" and exe.contains(".app/Contents/MacOS"):
		exe = exe.get_base_dir().get_base_dir().get_base_dir()
	return exe


## The "Crossroads Data" folder: beside the game, or the one picked with "Find folder" in
## Settings (0.96.0). With nothing picked it is exactly what it always was.
static func data_home() -> String:
	if not Engine.has_meta("cr_home"):
		var h := game_dir().path_join(DATA_NAME)
		var picked := picked_home()
		if picked != "":
			h = picked
		Engine.set_meta("cr_home", h)
	return str(Engine.get_meta("cr_home"))


## (0.96.0) A "Crossroads Data" folder the player picked to be used instead of the one beside the
## game. Kept in the system's own place (it has to be read before the folder is known); used from
## the next start. "" = none picked, or the picked one is gone.
const PICKED := "user://data_folder.txt"


static func picked_home() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data-folder="):
			return a.trim_prefix("--data-folder=")      # dev: as if this folder had been picked
	if not FileAccess.file_exists(PICKED):
		return ""
	var d := FileAccess.get_file_as_string(PICKED).strip_edges()
	return d if d != "" and DirAccess.dir_exists_absolute(d) else ""


static func pick_home(dir: String) -> void:
	if dir == "":
		if FileAccess.file_exists(PICKED):
			DirAccess.remove_absolute(PICKED)
		return
	var f := FileAccess.open(PICKED, FileAccess.WRITE)
	if f:
		f.store_string(dir)
		f.close()


## A folder that looks like a "Crossroads Data" folder (the base, cards, models or saves in it).
## A folder that holds one is taken to mean that one.
static func as_data_folder(dir: String) -> String:
	dir = dir.rstrip("/")
	if DirAccess.dir_exists_absolute(dir.path_join(DATA_NAME)):
		return dir.path_join(DATA_NAME)
	for f in ["base.pck", "cards.json"]:
		if FileAccess.file_exists(dir.path_join(f)):
			return dir
	for d in ["cards", "characters", "saves", "game"]:
		if DirAccess.dir_exists_absolute(dir.path_join(d)):
			return dir
	return ""


## The game folder, or "" when there is none (then things live in the system's own place).
static func data_dir() -> String:
	var here := data_home()
	if DirAccess.dir_exists_absolute(here):
		return here
	var picked := str(Engine.get_main_loop().root.get_node("Settings").card_folder) if Engine.get_main_loop() and Engine.get_main_loop().root.has_node("Settings") else ""
	if picked != "" and DirAccess.dir_exists_absolute(picked):
		return picked
	return ""


static func saves_dir() -> String:
	var d := data_dir()
	var out := d.path_join("saves") if d != "" else u("saves")
	if not DirAccess.dir_exists_absolute(out):
		if DirAccess.make_dir_recursive_absolute(out) != OK:
			out = u("saves")
			DirAccess.make_dir_recursive_absolute(out)
	return out


static func slot_dir(slot: String) -> String:
	return saves_dir().path_join(slot)


# ------------------------------------------------------------------ the game you are playing, in the folder

## With "Crossroads Data" right beside the game, the game you are playing is kept in that
## folder as well (saves/current), not only in the system's own hidden place. So the folder
## with the game in it is everything: zip it, take it to another computer, and it carries on
## where you were. Without the folder beside the game nothing here does anything.
const LIVE := "current"


## The game's own folder is its home: the save lives right beside the game, so a copy of the
## folder is a copy of the game, and a fresh folder is a fresh game. "Crossroads Data" is made
## next to the game when it is not there yet. Only when that folder cannot be written to (a
## locked drive, a Mac app run from inside a disk image) does the game fall back to the
## system's own hidden place.
static func portable() -> bool:
	# (kept on the Engine, not in a variable of this class: other classes ask for their paths
	# while the classes are still loading, before this one's variables hold anything)
	if not Engine.has_meta("cr_portable"):
		var d := data_home()
		var built: bool = OS.has_feature("template") or Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("--game-dir="))
		var ok := false
		if DirAccess.dir_exists_absolute(d):
			ok = _writable(d)
		elif built and DirAccess.make_dir_recursive_absolute(d.path_join("saves")) == OK:
			ok = true
		Engine.set_meta("cr_portable", ok)
	return bool(Engine.get_meta("cr_portable"))


static func _writable(dir: String) -> bool:
	var probe := dir.path_join(".write_test")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true


## Your own game and the admin game are two different games: each has its own place in the
## folder, so neither ever lands on the other.
static func live_dir() -> String:
	return data_home().path_join("saves").path_join(LIVE + ("_admin" if admin else ""))


## Two files are about you and not about one game: whether admin mode is on (with the story
## difficulty), and your settings. They travel with the folder as well. Read before anything
## asks whether admin is on or loads a setting.
const SHARED := ["admin.cfg", "settings.cfg"]


static func pull_shared() -> void:
	if not portable():
		return
	for f in SHARED:
		var from: String = data_home().path_join("saves").path_join(str(f))
		if not FileAccess.file_exists(from):
			continue
		var note := from + ".stamp"
		var there := int(FileAccess.get_file_as_string(note).strip_edges()) if FileAccess.file_exists(note) else int(FileAccess.get_modified_time(from))
		var mine: String = u("") + str(f)
		var here := int(FileAccess.get_modified_time(mine)) if FileAccess.file_exists(mine) else 0
		if there > here:
			DirAccess.copy_absolute(from, mine)


static func _push_shared() -> void:
	for f in SHARED:
		var mine: String = u("") + str(f)
		if not FileAccess.file_exists(mine):
			continue
		var to: String = data_home().path_join("saves").path_join(str(f))
		DirAccess.make_dir_recursive_absolute(to.get_base_dir())
		if not FileAccess.file_exists(to) or FileAccess.get_modified_time(mine) > FileAccess.get_modified_time(to):
			DirAccess.copy_absolute(mine, to)
			var note := FileAccess.open(to + ".stamp", FileAccess.WRITE)
			if note:
				note.store_string(str(int(FileAccess.get_modified_time(mine))))
				note.close()


static func _newest(dir: String) -> int:
	var t := 0
	for f in FILES:
		var p: String = dir.path_join(str(f))
		if FileAccess.file_exists(p):
			t = maxi(t, int(FileAccess.get_modified_time(p)))
	return t


## At the very start: when the folder's copy of the game you are playing is newer than this
## computer's (or this computer has none yet), that is the game you play.
static func pull_live() -> void:
	if not portable():
		return
	var live := live_dir()
	var in_folder := false
	var on_computer := false
	for f in FILES:
		in_folder = in_folder or FileAccess.file_exists(live.path_join(str(f)))
		on_computer = on_computer or FileAccess.file_exists(u("") + str(f))
	if in_folder:
		# The folder is the game: what is in it is what you play, whatever this computer had.
		for f in FILES:
			var src := live.path_join(str(f))
			if FileAccess.file_exists(src):
				DirAccess.copy_absolute(src, u("") + str(f))
			elif FileAccess.file_exists(u("") + str(f)):
				DirAccess.remove_absolute(u("") + str(f))
		print("SAVES the game in the folder beside the game (", live, ")")
	elif not FileAccess.file_exists(data_home().path_join("saves").path_join("settings.cfg")) or on_computer:
		# A fresh folder starts fresh in every way: settings too (it asks the language and picks
		# the picture again), and not in admin mode.
		if not FileAccess.file_exists(data_home().path_join("saves").path_join("settings.cfg")):
			for sh in SHARED:
				if FileAccess.file_exists(u("") + str(sh)):
					DirAccess.remove_absolute(u("") + str(sh))
			admin = false
		if not on_computer:
			return
		# A fresh folder is a fresh game. A game this computer kept from before is not thrown
		# away: it goes into an empty save slot in the folder, ready to Load from Story.
		var slot := ""
		for i in range(1, SLOTS + 1):
			if not exists("slot%d" % i):
				slot = "slot%d" % i
				break
		if slot == "":
			slot = "from_this_computer"
		_copy_all(u(""), slot_dir(slot))
		var meta := ConfigFile.new()
		meta.set_value("save", "when", Time.get_datetime_string_from_system(false, true))
		meta.set_value("save", "summary", "Found on this computer from an earlier version")
		meta.save(slot_dir(slot).path_join("slot.cfg"))
		for f in FILES:
			if FileAccess.file_exists(u("") + str(f)):
				DirAccess.remove_absolute(u("") + str(f))
			if FileAccess.file_exists(u("") + str(f) + ".bak"):
				DirAccess.remove_absolute(u("") + str(f) + ".bak")
		print("SAVES fresh folder: the old game from this computer is kept in ", slot_dir(slot))


## Keep the folder's copy up to date: every save file that changed since it was last copied.
## (0.88.0) The copy into the game folder runs off the main thread while you play. It used to run
## on it every five seconds: some sixty questions to the disk, one or two files copied and a stamp
## written, each one a chance for the system (or an antivirus looking at every file that is
## closed) to hold the game still for a moment. One at a time: if the last one is still going,
## this round is skipped. Leaving the game, saving to a slot or loading one waits for it.
static var _bg_task := -1

static func push_live_later() -> void:
	if not portable():
		return
	if _bg_task != -1:
		if not WorkerThreadPool.is_task_completed(_bg_task):
			return
		WorkerThreadPool.wait_for_task_completion(_bg_task)
		_bg_task = -1
	_bg_task = WorkerThreadPool.add_task(_push_live_now)


static func settle_background() -> void:
	if _bg_task != -1:
		WorkerThreadPool.wait_for_task_completion(_bg_task)
		_bg_task = -1


static func push_live() -> void:
	settle_background()
	_push_live_now()


static func _push_live_now() -> void:
	if not portable():
		return
	_push_shared()
	var to := live_dir()
	if not DirAccess.dir_exists_absolute(to) and DirAccess.make_dir_recursive_absolute(to) != OK:
		return
	for f in FILES:
		var src: String = u("") + str(f)
		var dst: String = to.path_join(str(f))
		if FileAccess.file_exists(src):
			if not FileAccess.file_exists(dst) or FileAccess.get_modified_time(src) > FileAccess.get_modified_time(dst):
				DirAccess.copy_absolute(src, dst)
		elif FileAccess.file_exists(dst):
			DirAccess.remove_absolute(dst)
	var note := FileAccess.open(to.path_join("stamp.txt"), FileAccess.WRITE)
	if note:
		note.store_string(str(_newest(u(""))))
		note.close()


static func _copy_all(from: String, to: String) -> int:
	DirAccess.make_dir_recursive_absolute(to)
	var n := 0
	for f in FILES:
		var src := from.path_join(f)
		var dst := to.path_join(f)
		if FileAccess.file_exists(src):
			if DirAccess.copy_absolute(src, dst) == OK:
				n += 1
		elif FileAccess.file_exists(dst):
			DirAccess.remove_absolute(dst)
	return n


## Write the game as it is now into a slot ("slot1".."slot3", "autosave").
static func save_to(slot: String) -> bool:
	settle_place()
	settle_background()
	_flush()
	var n := _copy_all(u(""), slot_dir(slot))
	var meta := ConfigFile.new()
	meta.set_value("save", "when", Time.get_datetime_string_from_system(false, true))
	meta.set_value("save", "summary", summary())
	meta.set_value("save", "place", place_text())
	# The same, as plain facts, so a save reads in whatever language the game is in when you look.
	var u: Array = StoryProgress.unlocked()
	var where := "Prologue"
	for ch in StoryData.CHAPTERS:
		if u.has(ch["id"]):
			where = str(ch["title"])
	if StoryProgress.recalls("finished"):
		where = "Story finished"
	var col = Engine.get_main_loop().root.get_node_or_null("Collection")
	var cards := 0
	if col:
		for id in col.owned:
			cards += int(col.owned[id])
	meta.set_value("save", "where", where)
	meta.set_value("save", "cards", cards)
	meta.set_value("save", "dp", int(col.dp) if col else 0)
	var pl := place()
	meta.set_value("save", "place_mode", str(pl.get("mode", "")))
	meta.set_value("save", "place_chapter", str(pl.get("chapter", "")))
	meta.set_value("save", "place_district", str(pl.get("district", "")))
	meta.save(slot_dir(slot).path_join("slot.cfg"))
	return n > 0


## The autosave, at most every 20 seconds (it is a copy of a dozen small files).
static var _auto_at := -100000


## One save file into the folder right now, without waiting for the next round of push_live. The
## Academy's file goes this way at every step it saves, so a game that is closed hard (or a power
## cut) a moment later still continues from that step: at the next start the folder's copy is the
## one that is played.
static func push_file(f: String) -> void:
	settle_place()
	settle_background()
	if not portable():
		return
	var to := live_dir()
	if not DirAccess.dir_exists_absolute(to):
		return      # (the first full copy makes the folder)
	if FileAccess.file_exists(u("") + f):
		DirAccess.copy_absolute(u("") + f, to.path_join(f))


static func autosave(force := false) -> void:
	if admin:
		return
	var now := Time.get_ticks_msec()
	if not force and now - _auto_at < 20000:
		return
	_auto_at = now
	save_to("autosave")


## Wipe a save slot (not the autosave).
static func delete_slot(slot: String) -> void:
	var d := slot_dir(slot)
	for f in FILES + ["slot.cfg"]:
		if FileAccess.file_exists(d.path_join(str(f))):
			DirAccess.remove_absolute(d.path_join(str(f)))


# ------------------------------------------------------------------ where you are, and coming back to it

## Where you are right now (written as you play, and kept with every save): the story chapter,
## or the world and the spot in it. "Go back to where you were" reads it.
## (0.88.0) Written only when you have moved (standing still wrote the same file every five
## seconds), and off the main thread.
static var _place_last := ""
static var _place_task := -1

static func note_place(mode: String, data: Dictionary) -> void:
	var sig := mode
	for k in data:
		var v = data[k]
		sig += "|%s=%s" % [k, str(snappedf(float(v), 0.75 if str(k) != "yaw" else 0.5)) if typeof(v) in [TYPE_FLOAT, TYPE_INT] else str(v)]
	if sig == _place_last:
		return
	if _place_task != -1:
		if not WorkerThreadPool.is_task_completed(_place_task):
			return      # (the last one is still being written: the next round has it)
		WorkerThreadPool.wait_for_task_completion(_place_task)
		_place_task = -1
	_place_last = sig
	var cfg := ConfigFile.new()
	cfg.set_value("place", "mode", mode)
	for k in data:
		cfg.set_value("place", str(k), data[k])
	cfg.set_value("place", "when", Time.get_datetime_string_from_system(false, true))
	var path := u("place.cfg")
	if DisplayServer.get_name() == "headless":
		cfg.save(path)      # (tests read it back at once)
		return
	_place_task = WorkerThreadPool.add_task(func(): cfg.save(path))


static func settle_place() -> void:
	if _place_task != -1:
		WorkerThreadPool.wait_for_task_completion(_place_task)
		_place_task = -1


static func place() -> Dictionary:
	settle_place()
	var cfg := ConfigFile.new()
	if cfg.load(u("place.cfg")) != OK:
		return {}
	var out := {}
	for k in cfg.get_section_keys("place"):
		out[k] = cfg.get_value("place", k)
	return out


## Did the game close properly last time? Called once at the start, before anything else.
static var crashed_last := false
static var crash_report := ""
static var just_loaded := ""


static func session_start() -> void:
	crashed_last = FileAccess.file_exists(RUNNING) and DisplayServer.get_name() != "headless"
	if crashed_last:
		_keep_crash_log()
	var f := FileAccess.open(RUNNING, FileAccess.WRITE)
	if f:
		f.store_string(Time.get_datetime_string_from_system())
		f.close()


## (0.96.0) The game came back to the front after being put away on a phone or a tablet: it is
## running again (no crash check: that was done at the start).
static func mark_running() -> void:
	var f := FileAccess.open(RUNNING, FileAccess.WRITE)
	if f:
		f.store_string(Time.get_datetime_string_from_system())
		f.close()


static func session_end() -> void:
	settle_place()
	settle_background()
	if FileAccess.file_exists(RUNNING):
		DirAccess.remove_absolute(RUNNING)


## The log of the run that went wrong, copied beside the game where it is easy to find and send.
static func _keep_crash_log() -> void:
	var logs := "user://logs"
	if not DirAccess.dir_exists_absolute(logs):
		return
	var newest := ""
	var t := 0
	for fn in DirAccess.get_files_at(logs):
		if not fn.ends_with(".log") or fn == "godot.log":
			continue
		var mt := int(FileAccess.get_modified_time(logs.path_join(fn)))
		if mt > t:
			t = mt
			newest = fn
	if newest == "":
		return
	var base := data_dir() if data_dir() != "" else u("")
	var out := base.path_join("Crash reports")
	DirAccess.make_dir_recursive_absolute(out)
	var name := "crash %s.log" % Time.get_datetime_string_from_system().replace(":", "-")
	if DirAccess.copy_absolute(logs.path_join(newest), out.path_join(name)) == OK:
		crash_report = out.path_join(name)


static func exists(slot: String) -> bool:
	return FileAccess.file_exists(slot_dir(slot).path_join("slot.cfg"))


static func info(slot: String) -> Dictionary:
	var meta := ConfigFile.new()
	if meta.load(slot_dir(slot).path_join("slot.cfg")) != OK:
		return {}
	var out := {"when": str(meta.get_value("save", "when", "")), "summary": str(meta.get_value("save", "summary", "")),
		"place": str(meta.get_value("save", "place", ""))}
	if meta.has_section_key("save", "cards"):
		out["summary"] = "%s  ·  %s  ·  %d DP" % [Loc.t(str(meta.get_value("save", "where", ""))), Loc.t("%d cards") % int(meta.get_value("save", "cards", 0)), int(meta.get_value("save", "dp", 0))]
		out["place"] = _place_words(str(meta.get_value("save", "place_mode", "")), str(meta.get_value("save", "place_chapter", "")), str(meta.get_value("save", "place_district", "")))
		out["story"] = {"where": str(meta.get_value("save", "where", "")), "chapter": str(meta.get_value("save", "place_chapter", "")),
			"mode": str(meta.get_value("save", "place_mode", "")), "district": str(meta.get_value("save", "place_district", ""))}
	# The Academy game kept in this slot (its own, not the one being played now): the dorm, the
	# day and the merits, for the slot's crest and its line.
	var camp := ConfigFile.new()
	if camp.load(slot_dir(slot).path_join("campus.cfg")) == OK and bool(camp.get_value("campus", "started", false)):
		var dorm := clampi(int(camp.get_value("campus", "dorm", 0)), 0, 2)
		out["campus"] = {"dorm": dorm, "day": maxi(1, int(camp.get_value("campus", "day", 1))), "merits": int(camp.get_value("campus", "merits", 0))}
		if str(meta.get_value("save", "place_mode", "")) == "campus":
			out["place"] = "%s: %s  ·  %s %d  ·  %d %s" % [Loc.t("Duel Academy"), Loc.t(Campus.DORM_NAMES[dorm]), Loc.t("Day"), int(out["campus"]["day"]), int(out["campus"]["merits"]), Loc.t("merits")]
	return out


static func _place_words(mode: String, chapter: String, district: String) -> String:
	if mode == "story":
		for ch in StoryData.CHAPTERS:
			if str(ch["id"]) == chapter:
				return "%s: %s" % [Loc.t(str(ch["title"])), Loc.t(str(ch["name"]))]
	if mode == "roam":
		return Loc.t(str(RoamData.district(district).get("name", "")))
	if mode == "campus":
		return "%s: %s" % [Loc.t("Duel Academy"), Campus.summary()]
	return ""


## Where you were, in words: "Chapter 2: Slifer Red, Last of Its Kind" or "Domino City".
static func place_text() -> String:
	var p := place()
	return _place_words(str(p.get("mode", "")), str(p.get("chapter", "")), str(p.get("district", "domino")))


## One line about the game in memory: where the story is and what you own.
static func summary() -> String:
	var u: Array = StoryProgress.unlocked()
	var where := "Prologue"
	for ch in StoryData.CHAPTERS:
		if u.has(ch["id"]):
			where = str(ch["title"])
	if StoryProgress.recalls("finished"):
		where = "Story finished"
	var col = Engine.get_main_loop().root.get_node_or_null("Collection")
	var cards := 0
	if col:
		for id in col.owned:
			cards += int(col.owned[id])
	return "%s  ·  %d cards  ·  %d DP" % [where, cards, int(col.dp) if col else 0]


static func _flush() -> void:
	var root: Node = Engine.get_main_loop().root
	if root.has_node("Collection"):
		root.get_node("Collection").save()
	if root.has_node("Settings"):
		root.get_node("Settings").save_settings()


## Load a slot, start a new game, or leave admin mode: note it down and restart. The swap
## itself happens at the very start of the next run, before anything has read a save file.
static func restart_with(order: String) -> void:
	settle_place()
	settle_background()
	_flush()
	var f := FileAccess.open(PENDING, FileAccess.WRITE)
	if f:
		f.store_string(order)
		f.close()
	var tree: SceneTree = Engine.get_main_loop()
	session_end()
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	tree.quit()


## Called once, first thing, by the first part of the game that starts.
## Save safety: every save file is checked when the game starts. A file that no longer reads
## (the computer lost power while it was being written) is put back from the copy kept at the last
## good start; a good one becomes the new copy. So a crash can cost one session, never the save.
static func guard_files() -> Array:
	var fixed: Array = []
	for f in FILES:
		var path: String = u("") + f
		var bak: String = path + ".bak"
		if not FileAccess.file_exists(path):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(path) == OK:
			DirAccess.copy_absolute(path, bak)
		elif FileAccess.file_exists(bak) and ConfigFile.new().load(bak) == OK:
			DirAccess.copy_absolute(bak, path)
			fixed.append(f)
	if not fixed.is_empty():
		push_warning("Save files restored from the last good copy: %s" % ", ".join(fixed))
	return fixed


static func apply_pending() -> void:
	if not FileAccess.file_exists(PENDING):
		return
	var order := FileAccess.get_file_as_string(PENDING).strip_edges()
	DirAccess.remove_absolute(PENDING)
	if order == "new":
		for f in FILES:
			if FileAccess.file_exists(u("") + f):
				DirAccess.remove_absolute(u("") + f)
			# ...and the folder's copy of it, or the old game would come straight back.
			if portable() and FileAccess.file_exists(live_dir().path_join(str(f))):
				DirAccess.remove_absolute(live_dir().path_join(str(f)))
	elif order.begins_with("load:"):
		var slot := order.trim_prefix("load:")
		if FileAccess.file_exists(slot_dir(slot).path_join("slot.cfg")):
			_copy_all(slot_dir(slot), u(""))
			just_loaded = slot
	print("SAVES applied: ", order)


# ------------------------------------------------------------------ admin

static var admin := false


## Admin mode: everything open, for testing. Your real game is put aside first and comes
## back untouched when you switch admin off.
static func admin_on(pin: String) -> bool:
	if pin != PIN:
		return false
	save_to("_real")
	push_live()      # your own game, as it is right now, into the folder before the admin one starts
	var cfg := ConfigFile.new()
	cfg.load(u("admin.cfg"))
	cfg.set_value("admin", "on", true)
	cfg.set_value("admin", "known", true)
	cfg.save(u("admin.cfg"))
	admin = true
	return true


## Has the right PIN been typed on this computer before? Then the switch needs no PIN again.
static func pin_known() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(u("admin.cfg")) == OK and bool(cfg.get_value("admin", "known", false))


static func admin_off() -> void:
	var cfg := ConfigFile.new()
	cfg.load(u("admin.cfg"))
	cfg.set_value("admin", "on", false)
	cfg.save(u("admin.cfg"))
	admin = false
	restart_with("load:_real")


static func read_admin() -> void:
	var cfg := ConfigFile.new()
	admin = cfg.load(u("admin.cfg")) == OK and bool(cfg.get_value("admin", "on", false))
	if "--admin" in OS.get_cmdline_user_args():
		admin = true


# ------------------------------------------------------------------ story difficulty

## 0 Normal, 1 Hard, 2 Extreme: how opponents think (Settings.cpu_level, one setting for the whole
## game, shown here and in Settings). It also moves how tuned a story opponent's deck is, as before.
static func story_difficulty() -> int:
	return clampi(Settings.cpu_level - 1, 0, 2)


static func set_story_difficulty(d: int) -> void:
	Settings.cpu_level = clampi(d, 0, 2) + 1
	Settings.save_settings()

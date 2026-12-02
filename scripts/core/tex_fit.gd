class_name TexFit
## (0.96.5) Pictures sized for a phone.
##
## Every bundled model (a bench, a street lamp, a car, each duelist) brings a 2048 x 2048 picture
## that sits on the graphics chip uncompressed: about 21 MB each. The main menu alone held over
## 1 GB of them and a world 1.3 GB or more. A computer or a big iPad has that to spare. A phone
## shares its few GB between the game and the graphics chip, and when they run out Android closes
## the game or, worse, the whole phone locks up (Raul's brother's Galaxy S22: frozen at the start,
## had to be forced off).
##
## So on a phone (and a tablet with little memory) a model's pictures are made smaller BEFORE the
## model is read: `before(scene)` looks up which pictures the model uses, puts a small copy of each
## in the engine's cache under the picture's own name, and the model then picks up the small one
## instead of reading the big one. The small copies are made once (the first time a model is
## seen) and kept in the app's own folder, so every later start reads only the small files.
##
## Computers and big iPads: `on()` is false and nothing here runs.

const KEEP_MS := 30000      # (0.97.1: was 90 s; 48 MB of them were still held in a world)

static var _on := -1
static var _cap_places := 512
static var _cap_people := 1024
static var _kept := {}          # picture path -> [small texture, when]: held until its model has it
static var _seen := {}          # model path -> true (this visit)
static var _index := {}         # key -> 0 small enough as it is / 1 a small copy is on the disk
static var _index_read := false
static var _index_dirty := false
static var made := 0            # small copies made this run (for the start log)
static var read := 0            # small copies read from the disk this run


static func on() -> bool:
	if _on < 0 and not Device.mobile() and Settings.desk_level < 0:
		return false      # (a computer: its preset is not read yet; decide once it is)
	if _on < 0:
		_on = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--tex-fit="):
				# (dev) --tex-fit=512,1024: as a phone would, on a computer (places, people)
				var parts := a.trim_prefix("--tex-fit=").split(",")
				_cap_places = maxi(64, int(parts[0]))
				_cap_people = maxi(64, int(parts[1])) if parts.size() > 1 else _cap_places
				_on = 1
		if _on == 0 and Device.real_mobile():
			# (0.97.0) The level says how small: Very Low and Low 256 / 512 ... High 512 / 1024. Ultra
			# keeps everything as it comes on a device with the memory for it (an iPad Pro: 8 GB or
			# more), and holds a phone or a smaller tablet to 1024 / 2048.
			var gb := Device.memory_gb()
			var lv: int = Settings.mobile_level if Settings.mobile_level >= 0 else 2
			var pic: Array = (Settings.MOBILE_LEVELS[clampi(lv, 0, Settings.MOBILE_LEVELS.size() - 1)] as Dictionary)["pic"]
			var full := lv >= Settings.MOBILE_LEVELS.size() - 1 and not Device.phone() and (gb <= 0.0 or gb >= 7.0)
			if not full:
				_on = 1
				_cap_places = int(pic[0])
				_cap_people = int(pic[1])
		if _on == 0 and not Device.mobile():
			# (0.97.9) A computer on Very Low or Low: smaller pictures, as on a phone (a MacBook Air or
			# a basic graphics card shares a few GB with everything else). Medium and up: as they come.
			var dpic = Settings._level().get("pic", [])
			if dpic is Array and (dpic as Array).size() >= 2:
				_on = 1
				_cap_places = int(dpic[0])
				_cap_people = int(dpic[1])
	return _on == 1


## The size a dropped-in character's pictures are held to (Avatars asks 2048 or 1024).
## (0.97.1) A dropped-in building or prop (Crossroads Data/places): its pictures were read at full
## size on phones too (the S22-like test: a 2048 dome, 43 MB). Held to twice a place's own size.
## (0.97.3) A hero's paint mask (which part of the picture is skin, hair, top...), read by the
## look on its own and so at full size on phones too: two of 2048 were 43 MB in every place of
## the S22's log. Held to 1024 (the mask is read through a soft filter anyway).
static func mask(path: String) -> void:
	if on() and path.begins_with("res://"):
		_fit(path, 1024)


static func places_cap() -> int:
	if not on():
		return 0
	return maxi(256, _cap_places)      # (0.97.3: the S22's Academy building was 66 pictures of 512, 88 MB, on Very Low)


static func people_cap(asked: int) -> int:
	if not on() or asked <= 0:
		return asked
	return mini(asked, _cap_people if asked > 1024 else maxi(256, _cap_people / 2))      # (0.97.3: people in the background 256 on Very Low)


static func _dir() -> String:
	return OS.get_user_data_dir().path_join("pictures_small")


static func _stamp() -> String:
	var base := 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("Packs"):
		var bp := str(tree.root.get_node("Packs").get("base_path"))
		if bp != "" and FileAccess.file_exists(bp):
			var f := FileAccess.open(bp, FileAccess.READ)
			if f != null:
				base = f.get_length()
	return "%s|%d|%d|%d" % [str(ProjectSettings.get_setting("application/config/version", "")), base, _cap_places, _cap_people]


static func _read_index() -> void:
	if _index_read:
		return
	_index_read = true
	DirAccess.make_dir_recursive_absolute(_dir())
	var p := _dir().path_join("index.json")
	if FileAccess.file_exists(p):
		var got = JSON.parse_string(FileAccess.get_file_as_string(p))
		if got is Dictionary and str((got as Dictionary).get("stamp", "")) == _stamp() and (got as Dictionary).get("pictures") is Dictionary:
			_index = got["pictures"]
			return
	# Another version of the game or of the base: the small copies are made again.
	var d := DirAccess.open(_dir())
	if d != null:
		for f in d.get_files():
			if f.ends_with(".pic"):
				d.remove(f)
	_index = {}
	_index_dirty = true


static func save_index() -> void:
	if not _index_dirty:
		return
	_index_dirty = false
	var f := FileAccess.open(_dir().path_join("index.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"stamp": _stamp(), "pictures": _index}))
		f.close()


## Call before a bundled model (res://...glb) is read, on the main thread.
static func before(scene_path: String) -> void:
	if not on() or not scene_path.begins_with("res://") or ResourceLoader.has_cached(scene_path):
		return
	_seen[scene_path] = true
	_read_index()
	var cap := _cap_people if ("/people/" in scene_path or "/characters/" in scene_path or "/duelists/" in scene_path) else _cap_places
	for d in ResourceLoader.get_dependencies(scene_path):
		var p := str(d)
		if "::" in p:
			p = p.get_slice("::", p.get_slice_count("::") - 1)
		if p.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
			_fit(p, cap)


static func _fit(p: String, cap: int) -> void:
	if _kept.has(p):
		_kept[p][1] = Time.get_ticks_msec()
		return
	if ResourceLoader.has_cached(p):
		return      # somebody holds it already (the small one, by now, or a picture read some other way)
	var key := "%s_%d" % [p.md5_text(), cap]
	var st := int(_index.get(key, -1))
	if st == 0:
		return
	var file := _dir().path_join(key + ".pic")
	var img: Image = null
	if st == 1:
		img = _read_pic(file)
	if img == null:
		var orig = load(p)
		if not (orig is Texture2D):
			return
		if maxi((orig as Texture2D).get_width(), (orig as Texture2D).get_height()) <= cap:
			_index[key] = 0
			_index_dirty = true
			return
		img = (orig as Texture2D).get_image()
		orig = null
		if img == null or img.is_empty():
			return
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		# Halved (each pixel the mean of four) down to the size, which keeps small print readable.
		while maxi(img.get_width(), img.get_height()) >= cap * 2:
			img.shrink_x2()
		if maxi(img.get_width(), img.get_height()) > cap:
			var k := float(cap) / float(maxi(img.get_width(), img.get_height()))
			img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_BILINEAR)
		_write_pic(file, img)
		_index[key] = 1
		_index_dirty = true
		made += 1
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root.has_node("Router"):
			if made == 1 or made % 8 == 0:
				# The first time a place is seen its pictures are made small, and that takes a while.
				tree.root.get_node("Router").call("card_note", Loc.t("Getting the pictures ready for this device. Only the first time, it is quick after that."))
			tree.root.get_node("Router").call("pulse")
	else:
		read += 1
	img.generate_mipmaps()
	var small := ImageTexture.create_from_image(img)
	small.take_over_path(p)
	_kept[p] = [small, Time.get_ticks_msec()]


static func _write_pic(file: String, img: Image) -> void:
	var f := FileAccess.open_compressed(file, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_32(img.get_width())
	f.store_32(img.get_height())
	f.store_32(img.get_format())
	var data := img.get_data()
	f.store_32(data.size())
	f.store_buffer(data)
	f.close()


static func _read_pic(file: String) -> Image:
	if not FileAccess.file_exists(file):
		return null
	var f := FileAccess.open_compressed(file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var w := f.get_32()
	var h := f.get_32()
	var fmt := f.get_32()
	var n := f.get_32()
	if w <= 0 or h <= 0 or w > 4096 or h > 4096 or n <= 0 or n > 4096 * 4096 * 4:
		return null
	var data := f.get_buffer(n)
	f.close()
	if data.size() != n:
		return null
	return Image.create_from_data(w, h, false, fmt as Image.Format, data)


## The small copies are held here only until the model that wanted them has them (after that
## the model holds them, and they go when the model goes). Called now and then.
static func tidy() -> void:
	if _on != 1:
		return
	var now := Time.get_ticks_msec()
	for p in _kept.keys():
		if now - int(_kept[p][1]) > KEEP_MS:
			_kept.erase(p)
	save_index()


## A new place: models met before may have gone from memory, so they are looked at again.
static func new_place() -> void:
	if _on != 1:
		return
	_seen.clear()
	tidy()


## Everything held only for later is dropped (the game was put away behind another app).
static func let_go() -> void:
	if _on != 1:
		return
	_kept.clear()
	save_index()

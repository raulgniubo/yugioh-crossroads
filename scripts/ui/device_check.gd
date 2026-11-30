class_name DeviceCheck
extends CanvasLayer
## (0.96.0) "What the game found": a page that says where the Crossroads Data folder is, whether
## the base, the cards and your own models were found in it, and what this device is. Each thing
## that is wrong says how to put it right in one sentence. Opened from Settings > Graphics on a
## phone or a tablet, and by itself on the first start there when something is missing. The
## whole page can be copied, to send.

var _lines: Array = []          # [ok (bool or null), title, value, fix]


static func open(parent: Node) -> DeviceCheck:
	var d := DeviceCheck.new()
	if parent is CanvasLayer and (parent as CanvasLayer).layer >= d.layer:
		d.layer = (parent as CanvasLayer).layer + 5      # (over the base notice, not under it)
	parent.add_child(d)
	return d


## Everything the page says, worked out (also used by the tests).
static func findings() -> Array:
	var out: Array = []
	var home := Saves.data_home()
	var have := DirAccess.dir_exists_absolute(home)
	out.append([have, "Crossroads Data folder", home,
		"" if have else _where_to_put()])
	if have:
		out.append([Saves._writable(home), "The game can save there", "",
			"The folder is read-only. Copy it again, or pick another one in Settings > Card art > Find folder."])
	if Device.android():
		out.append([Device.files_ok(), "Permission to read your folders", "",
			"Settings > Apps > Crossroads > Permissions: allow access to manage all files, then open the game again."])
	var packs: Node = Engine.get_main_loop().root.get_node_or_null("Packs") if Engine.get_main_loop() else null
	if packs != null and bool(packs.split):
		var base_ok := str(packs.problem) == ""
		var v := (Loc.t("Base %d") % int(packs.base_found)) if int(packs.base_found) > 0 else Loc.t("not found")
		if str(packs.base_path) != "":
			v += "  ·  " + str(packs.base_path)
		out.append([base_ok, "The base (voices and 3D models)", v,
			Loc.t("Put base.pck (Base %d) inside the Crossroads Data folder.") % int(packs.base_needed)])
	var cards_json := home.path_join("cards.json")
	var cards_ok := FileAccess.file_exists(cards_json) or Cards.has_real_images()
	out.append([cards_ok, "Card pictures", Loc.t("found") if cards_ok else Loc.t("not found, placeholders are used"),
		"Optional. If you play on a computer, copy its Crossroads Data folder here to bring the card pictures."])
	var models := 0
	var chars := home.path_join("characters")
	if DirAccess.dir_exists_absolute(chars):
		for f in DirAccess.get_files_at(chars):
			if f.get_extension().to_lower() in ["glb", "vrm"]:
				models += 1
	out.append([null, "Your own models", str(models), ""])
	out.append([null, "Saves", Saves.saves_dir(), ""])
	var kind := "phone" if Device.phone() else ("tablet" if Device.mobile() else "computer")
	out.append([null, "This device", "%s · %s %s · %s" % [Loc.t(kind), OS.get_name(), OS.get_version(), OS.get_model_name()], ""])
	var s := DisplayServer.screen_get_size()
	out.append([null, "Screen", "%d x %d · %.1f\"" % [s.x, s.y, Device.inches()], ""])
	out.append([null, "Memory", "%.1f GB" % Device.memory_gb(), ""])
	out.append([null, "Graphics", "%s · %s · %s" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(), Loc.t(Settings.gfx_preset_name())], ""])
	out.append([null, "Version", str(ProjectSettings.get_setting("application/config/version", "")), ""])
	return out


static func _where_to_put() -> String:
	if Device.ios() or Device.android():
		return "Put base.pck in the Crossroads Data folder with the Files app. Then tap Check again."
	return "Put the Crossroads Data folder beside the game, or pick it in Settings > Card art > Find folder."


## (0.96.0) The data folder as a player finds it on the device, not as a system path.
static func place_name() -> String:
	if Device.ios():
		return Loc.t("Files app  >  On My %s  >  Yu-Gi-Oh! Crossroads  >  Crossroads Data") % ("iPhone" if Device.phone() else "iPad")
	if Device.android() and Device.files_ok():
		return Loc.t("Files app  >  Internal storage  >  Crossroads Data")
	return Saves.data_home()


## Anything missing that the game needs?
static func all_good() -> bool:
	for l in findings():
		if l[0] is bool and not bool(l[0]):
			return false
	return true


func _init() -> void:
	layer = 115
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_lines = findings()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build()
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 48)
	root.add_child(m)
	SafeArea.fit(m, 48)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	m.add_child(col)
	col.add_child(UITheme.label(Loc.t("What the game found"), 40, UITheme.ACCENT, UITheme.title_font()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	sc.add_child(list)
	for l in _lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		list.add_child(row)
		var mark := UITheme.label("•" if l[0] == null else ("✓" if l[0] else "✗"), 26,
			UITheme.TEXT_DIM if l[0] == null else (Color("3ddc97") if l[0] else UITheme.DANGER))
		mark.custom_minimum_size = Vector2(34, 0)
		row.add_child(mark)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var t := UITheme.label(Loc.t(str(l[1])) + ("" if str(l[2]) == "" else ":  " + str(l[2])), 22, UITheme.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		words.add_child(t)
		if l[0] is bool and not bool(l[0]) and str(l[3]) != "":
			var fix := UITheme.label(Loc.t(str(l[3])), 20, UITheme.GOLD)
			fix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.add_child(fix)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_END
	row2.add_theme_constant_override("separation", 18)
	col.add_child(row2)
	if Device.android() and not Device.files_ok():
		var give := Button.new()
		give.text = Loc.t("Give permission")
		give.custom_minimum_size = Vector2(280, 64)
		UITheme.paint_button(give, UITheme.ACCENT_2)
		give.pressed.connect(func(): OS.request_permissions())
		row2.add_child(give)
	var copy := Button.new()
	copy.text = Loc.t("Copy all")
	copy.custom_minimum_size = Vector2(220, 64)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(text())
		Router.toast(Loc.t("Copied. Paste it in a message to send it.")))
	row2.add_child(copy)
	var close := Button.new()
	close.text = Loc.t("Close")
	close.custom_minimum_size = Vector2(220, 64)
	UITheme.paint_button(close, UITheme.ACCENT, Color.BLACK)
	close.pressed.connect(queue_free)
	row2.add_child(close)
	close.grab_focus.call_deferred()


## The page as plain text, to send.
func text() -> String:
	var out := PackedStringArray()
	for l in _lines:
		out.append("%s %s: %s" % ["-" if l[0] == null else ("OK" if l[0] else "MISSING"), str(l[1]), str(l[2])])
	return "\n".join(out)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()

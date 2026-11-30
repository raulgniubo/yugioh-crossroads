extends CanvasLayer
## What the game shows in place of the menu when the base (base.pck: the voices and the 3D models,
## downloaded once) is not beside it, or is older than the one this version was made for.
## See scripts/core/packs.gd.


var _body: Label = null      # (Android: says what to do once the permission is given)


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var packs: Node = get_node("/root/Packs")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build()
	add_child(root)
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.PANEL_LIGHT, 22, UITheme.EDGE))
	panel.custom_minimum_size = Vector2(1100, 0)
	center.add_child(panel)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 44)
	panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	pad.add_child(col)

	var title := ""
	var text := ""
	var need := int(packs.base_needed)
	match str(packs.problem):
		"old":
			title = Loc.t("This version needs a newer base")
			text = Loc.t("This version was made for Base %d. The one in the folder is Base %d.") % [need, int(packs.base_found)]
			text += "\n\n" + Loc.t("Download Base %d, put its base.pck file in this folder in place of the old one, and open the game again:") % need
		"broken":
			title = Loc.t("The base file cannot be read")
			text = Loc.t("The base.pck file in the folder did not download whole, or is not the game's.")
			text += "\n\n" + Loc.t("Download Base %d again, put its base.pck file in this folder in place of the old one, and open the game again:") % need
		_:
			title = Loc.t("The game's base is missing")
			text = Loc.t("This is the small part of the game. The big part (the voices and the 3D models) comes one time only, in a file called base.pck.")
			text += "\n\n" + Loc.t("Download Base %d, put its base.pck file in this folder, and open the game again:") % need
	var place := str(packs.home())
	if Device.real_mobile() or Device.mobile():
		# (0.96.0) A phone or a tablet. Written for anyone who installed the game, not only for
		# someone who already plays on a computer: what is missing, where it goes, in steps.
		DirAccess.make_dir_recursive_absolute(str(packs.home()))      # the folder is there to drop the file in
		place = DeviceCheck.place_name()
		if Device.android() and not Device.files_ok():
			title = Loc.t("Let Crossroads use a folder")
			text = Loc.t("The game keeps its big file and your things in a folder called Crossroads Data, in your phone's storage. Android asks you first.")
			text += "\n\n" + Loc.t("Tap Give permission, turn on Crossroads in the list, then come back here.")
		elif str(packs.problem) == "old" or str(packs.problem) == "broken":
			title = Loc.t("The game's big file needs replacing")
			if str(packs.problem) == "old":
				text = Loc.t("This version needs Base %d. The base.pck file in the folder is Base %d.") % [need, int(packs.base_found)]
			else:
				text = Loc.t("The base.pck file in the folder did not download whole.")
			text += "\n\n" + (Loc.t("Get base.pck from Base %d, put it in the folder below in place of the old one, then tap Check again.") % need)
		else:
			title = Loc.t("One more file and you're ready")
			text = Loc.t("Crossroads is installed. Its big part, the voices and the 3D models, comes as a separate file called base.pck (Base %d, about 1 GB). It is the same file the game uses on computers.") % need
			text += "\n\n" + (Loc.t("1.  Get base.pck (Base %d). If you already play on a computer, it is next to the game or in its Crossroads Data folder.") % need)
			text += "\n" + Loc.t("2.  Open the Files app and put base.pck in the folder below.")
			text += "\n" + Loc.t("3.  Come back here and tap Check again.")
			text += "\n\n" + Loc.t("Play on a computer too? Copy its whole Crossroads Data folder into the same place instead: your card pictures, your own models and your saves come along.")
	var title_l := UITheme.label(title, 40, UITheme.ACCENT, UITheme.title_font())
	col.add_child(title_l)
	var body := UITheme.label(text, 24, UITheme.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)
	var where := UITheme.label(place, 22, UITheme.GOLD)
	where.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	col.add_child(where)
	if not ((Device.real_mobile() or Device.mobile()) and str(packs.problem) == "missing"):
		var safe := UITheme.label(Loc.t("Your game, your cards and your decks are safe. Nothing of yours was touched."), 20, UITheme.TEXT_DIM)
		safe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(safe)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	if Device.real_mobile() or Device.mobile():
		if Device.android() and not Device.files_ok():
			var give := Button.new()
			give.text = Loc.t("Give permission")
			give.custom_minimum_size = Vector2(280, 64)
			UITheme.paint_button(give, UITheme.ACCENT_2)
			give.pressed.connect(func(): OS.request_permissions())
			row.add_child(give)
			_body = body
		var found := Button.new()
		found.text = Loc.t("What the game found")
		found.custom_minimum_size = Vector2(280, 64)
		found.pressed.connect(func(): DeviceCheck.open(self))
		row.add_child(found)
	else:
		var open := Button.new()
		open.text = Loc.t("Open the folder")
		open.custom_minimum_size = Vector2(280, 64)
		UITheme.paint_button(open, UITheme.ACCENT_2)
		open.pressed.connect(func(): OS.shell_open(str(packs.home())))
		row.add_child(open)
	var mobile := Device.real_mobile() or Device.mobile()
	if mobile and not (Device.android() and not Device.files_ok()):
		# (0.96.0) iOS does not let a game close itself: the base is looked for again right here.
		var again := Button.new()
		again.text = Loc.t("Check again")
		again.custom_minimum_size = Vector2(280, 64)
		UITheme.paint_button(again, UITheme.ACCENT, Color.BLACK)
		again.pressed.connect(func(): _check_again(body, title_l))
		row.add_child(again)
		again.grab_focus.call_deferred()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--packs-again-after="):      # dev: press Check again after this many seconds
				get_tree().create_timer(float(arg.trim_prefix("--packs-again-after="))).timeout.connect(func(): again.pressed.emit())
		print("PACKS notice shown: ", packs.problem)
		return
	var close := Button.new()
	close.text = Loc.t("Close the game")
	close.custom_minimum_size = Vector2(280, 64)
	UITheme.paint_button(close, UITheme.ACCENT, Color.BLACK)
	close.pressed.connect(func(): get_tree().quit())
	row.add_child(close)
	close.grab_focus.call_deferred()
	print("PACKS notice shown: ", packs.problem)


func _notification(what: int) -> void:
	# (0.96.0) Back from Android's settings with the permission given: the folder is read at the start.
	if what == NOTIFICATION_APPLICATION_RESUMED and _body != null and Device.files_ok():
		_body.text = Loc.t("Thanks. Now close the game and open it again: it reads the folder when it starts.")


## (0.96.0) The player put the file in and came back: look again; when it is there, the game
## carries on from the main menu with the base loaded, no restart needed.
func _check_again(body: Label, title_l: Label) -> void:
	var packs: Node = get_node("/root/Packs")
	if packs.retry():
		for bus in AudioServer.bus_count:
			AudioServer.set_bus_mute(bus, false)
		get_tree().change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
		queue_free()
		return
	title_l.text = Loc.t("Still not there")
	match str(packs.problem):
		"old":
			body.text = Loc.t("This version needs Base %d. The base.pck file in the folder is Base %d.") % [int(packs.base_needed), int(packs.base_found)]
		"broken":
			body.text = Loc.t("The base.pck file in the folder did not download whole.")
		_:
			body.text = Loc.t("No base.pck in the folder below yet. Check that the file is called base.pck and that it is inside Crossroads Data, not in a folder within it.")

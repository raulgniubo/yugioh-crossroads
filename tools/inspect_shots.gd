extends Control
## Dev tool: the duel's card panel for one card of each kind, one picture each (/tmp/insp_<n>.png).
##   godot res://tools/inspect_shots.tscn -- --assets=<folder>

const NAMES := ["Red Resonator", "Stardust Dragon", "Dark Magician", "Number 39: Utopia", "Elemental HERO Flame Wingman",
		"Black Luster Soldier", "Absolute Powerforce", "Polymerization", "Mirror Force", "Call of the Haunted",
		"Solemn Judgment", "Axe of Despair", "Yami", "Swords of Revealing Light"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("2f5a2a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	await get_tree().create_timer(2.5).timeout
	var hud := DuelHUD.new()
	add_child(hud)
	await get_tree().create_timer(0.5).timeout
	if "--only-settings" in OS.get_cmdline_user_args():
		# (Raul: "pause, then Settings, in a duel: nothing can be touched".) Open them the way the
		# duel does and press things with a real click, or a real touch with --touch.
		hud.pause_action.connect(func(act):
			if act == "settings":
				SettingsPanel.open(hud))      # (what DuelScene._on_pause_action does)
		hud.show_pause()
		await get_tree().create_timer(0.8).timeout
		var touch := "--touch" in OS.get_cmdline_user_args()
		var press := func(at: Vector2):
			var win: Vector2 = get_viewport().get_final_transform() * at
			for down in [true, false]:
				if touch:
					var t := InputEventScreenTouch.new()
					t.position = win
					t.pressed = down
					Input.parse_input_event(t)
				else:
					var mb := InputEventMouseButton.new()
					mb.button_index = MOUSE_BUTTON_LEFT
					mb.position = win
					mb.global_position = win
					mb.pressed = down
					Input.parse_input_event(mb)
				await get_tree().create_timer(0.12).timeout
		# the pause card's Settings row
		var row: Button = null
		for b in hud.find_children("*", "Button", true, false):
			for l in (b as Node).find_children("*", "Label", true, false):
				if (l as Label).text == Loc.t("Settings"):
					row = b
		print("SET row found=", row != null)
		await press.call(row.get_global_transform() * (row.size / 2.0))
		await get_tree().create_timer(1.5).timeout
		var panels := get_tree().get_nodes_in_group("side_panels")
		print("SET panels open=", panels.size())
		get_viewport().get_texture().get_image().save_png("/tmp/insp_settings1.png")
		if panels.size() > 0:
			var sp: Control = panels[0]
			var btns: Array = sp.find_children("*", "BaseButton", true, false).filter(func(x): return (x as Control).is_visible_in_tree() and not (x as BaseButton).disabled)
			print("SET buttons in it=", btns.size())
			# press the third section on the left, then see whether the panel answered
			var names := []
			for b in btns.slice(0, 8):
				names.append((b as BaseButton).text if "text" in b else "?")
			print("SET first buttons: ", names)
			var target: Control = btns[2]
			var seen := [false]
			(target as BaseButton).pressed.connect(func(): seen[0] = true)
			print("SET hovered before press: ", get_viewport().gui_get_hovered_control())
			print("SET panel rect ", sp.get_global_rect(), " scale ", sp.scale, "  target rect ", target.get_global_rect(), "  index of panel among the HUD's children ", sp.get_index(), " of ", sp.get_parent().get_child_count(), "  overlay index ", hud._overlay.get_index() if hud._overlay != null else -1)
			await press.call(target.get_global_transform() * (target.size / 2.0))
			await get_tree().create_timer(1.0).timeout
			print("SET pressed a section: answered=", seen[0], "  control under it: ", get_viewport().gui_get_hovered_control())
			get_viewport().get_texture().get_image().save_png("/tmp/insp_settings2.png")
		print("INSP settings done")
		get_tree().quit()
		return
	if "--only-new" in OS.get_cmdline_user_args():
		# (the pieces restyled last: the banners before a duel, a question about an effect, the result's buttons)
		hud.name_plate(1, "Seto Kaiba", "Presidente de Kaiba Corp  ·  Deck de Kaiba · Battle City", Color("ff5a6e"), 6.0, "Otra vez tú. Lo de la última vez fue suerte.")
		hud.name_plate(0, "Raul", "Deck de Crimson Powerforce", Color("3fa9ff"), 6.0, "Hagámoslo.")
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/insp_plates.png")
		await get_tree().create_timer(6.0).timeout
		var rid := int(CardData.NAME_TO_ID.get("red dragon archfiend", 0))
		var rc := DuelState.CardInst.new()
		rc.id = rid
		rc.data = CardData.get_card(rid)
		rc.owner = 0
		rc.face_up = true
		hud.ask_choice(Loc.t("Activate the effect of %s?") % "Red Dragon Archfiend", [Loc.t("Yes"), Loc.t("No")], rc, "Después del cálculo de daño, si esta carta atacó a un monstruo en Posición de Defensa de tu adversario: destruye todos los monstruos en Posición de Defensa que controle tu adversario.")
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/insp_ask.png")
		print("INSP new")
		get_tree().quit()
		return
	var k := 0
	for n in NAMES:
		var id := int(CardData.NAME_TO_ID.get(n.to_lower(), 0))
		if id == 0:
			print("INSP missing ", n)
			continue
		var inst := DuelState.CardInst.new()
		inst.id = id
		inst.data = CardData.get_card(id)
		inst.owner = 0
		hud.inspect(inst)
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var sc := float(img.get_width()) / 1920.0
		img = img.get_region(Rect2i(0, 0, int(480 * sc), int(760 * sc)))
		img.save_png("/tmp/insp_%d.png" % k)
		print("INSP ", k, " ", n)
		k += 1
	# A card's own menu (over a hand card), and the Graveyard viewer.
	hud.show_actions(Vector2(960, 760), [["summon", "Summon", true], ["set", "Set", true], ["activate", "Activate", false], ["special", "Special Summon", true]], true)
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/insp_actions.png")
	hud.hide_actions()
	var gy: Array = []
	for n in NAMES.slice(0, 6):
		var gi := DuelState.CardInst.new()
		gi.id = int(CardData.NAME_TO_ID.get(str(n).to_lower(), 0))
		gi.uid = 100 + gy.size()
		gi.data = CardData.get_card(gi.id)
		gi.owner = 0
		gy.append(gi)
	hud.piles[0][0] = gy
	hud.player_names = ["Raul", "Kaiba"]
	hud.pile_usable = func(): return [gy[5], gy[4]]
	hud.show_piles(0)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/insp_piles.png")
	hud.hide_piles()
	# The phase moves menu and the phase card, then the pause card.
	hud.set_phase(DuelState.Phase.MAIN1, true, 1)
	hud.show_phase_menu(Vector2(760, 560), [["phase:battle", Loc.t("Battle Phase"), false, "swords", Loc.t("Attack with your monsters")],
			["phase:end", Loc.t("End turn"), true, "turn_end", Loc.t("Your opponent plays next")]])
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/insp_phase.png")
	hud.hide_actions()
	Saves.admin = true
	hud.show_pause()
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/insp_pause.png")
	print("INSP pause")
	get_tree().quit()

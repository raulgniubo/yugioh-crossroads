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

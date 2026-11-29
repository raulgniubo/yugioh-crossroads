class_name ReplayList
extends Control
## The Replays screen (0.64.0). Every duel you play is kept here by itself (the last 30; a starred
## one stays until you unstar it). Each row is one duel: who, how it ended, how long, when. Watch it,
## make it a favorite, delete it. Each replay is one small file in the Replays folder: send it to a friend and
## it shows up in their list once they put it in theirs.

signal closed

var _list: VBoxContainer
var _count: Label
var _ask: Control

## (0.91.0) Finding one duel among many: a search box, what to show, and the order. Raul had a lot
## of favorites and no way to get to one. What was chosen stays for the session (static), so coming
## back from watching a replay lands on the same list.
const SHOW := ["All replays", "Favorites only", "Not favorites", "Victories", "Defeats", "Turbo Duels", "With a name"]
const SORT := ["Newest first", "Oldest first", "Opponent, A to Z", "Fewest turns", "Most turns"]
static var _query := ""
static var _show := 0
static var _sort := 0
var _search: LineEdit
var _show_pick: OptionButton
var _shown_note: Label


## The rows to show, in order. By itself (no screen needed), so a test can call it.
static func pick(rows: Array, query: String, show: int, sort: int) -> Array:
	var q := _plain(query)
	var words: PackedStringArray = q.split(" ", false)
	var out: Array = []
	for h in rows:
		var res: Dictionary = h.get("result", {})
		var winner := int(res.get("winner", 2))
		match show:
			1:
				if not bool(h.get("keep", false)): continue
			2:
				if bool(h.get("keep", false)): continue
			3:
				if winner != 0: continue
			4:
				if winner != 1: continue
			5:
				if not bool(h.get("turbo", false)): continue
			6:
				if str(h.get("title", "")) == "": continue
		if not words.is_empty():
			var names: Array = h.get("names", ["", ""])
			var dk: Array = h.get("decks", ["", ""])
			var hay := _plain("%s %s %s %s %s %s" % [str(h.get("title", "")), str(names[0]), str(names[1]), str(h.get("date", "")), str(dk[0]), str(dk[1])])
			var all := true
			for w in words:
				if hay.find(w) < 0:
					all = false
					break
			if not all:
				continue
		out.append(h)
	match sort:
		1: out.sort_custom(func(a, b): return int(a["when"]) < int(b["when"]))
		2: out.sort_custom(func(a, b):
			var na := _plain(str(a["names"][1]))
			var nb := _plain(str(b["names"][1]))
			return na < nb if na != nb else int(a["when"]) > int(b["when"]))
		3: out.sort_custom(func(a, b):
			var ta := int((a["result"] as Dictionary).get("turns", 0))
			var tb := int((b["result"] as Dictionary).get("turns", 0))
			return ta < tb if ta != tb else int(a["when"]) > int(b["when"]))
		4: out.sort_custom(func(a, b):
			var ta := int((a["result"] as Dictionary).get("turns", 0))
			var tb := int((b["result"] as Dictionary).get("turns", 0))
			return ta > tb if ta != tb else int(a["when"]) > int(b["when"]))
		_: out.sort_custom(func(a, b): return int(a["when"]) > int(b["when"]))
	return out


## Lower case and without accents, so "jaden" finds "Jaden" and "campeon" finds "Campeón".
static func _plain(t: String) -> String:
	var o := t.to_lower().strip_edges()
	for pair in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]:
		o = o.replace(pair[0], pair[1])
	return o


func _ready() -> void:
	Router.busy()      # (a ring turns in the corner if this screen takes a moment to come up)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--replays-view="):      # dev, for a picture: show,order,search,how many to star first
			var v := a.trim_prefix("--replays-view=").split(",")
			_show = int(v[0])
			_sort = int(v[1]) if v.size() > 1 else 0
			_query = v[2] if v.size() > 2 else ""
			var rows0 := Replays.list()
			for k in mini(int(v[3]) if v.size() > 3 else 0, rows0.size()):
				Replays.set_keep(str(rows0[k * 2 % rows0.size()]["path"]), true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.build()
	add_child(AcademyBackdrop.new(0.5, "res://assets/ui/story_title_newdomino.jpg", Color(0.75, 0.9, 1.0)))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 80)
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 34)
	add_child(m)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	m.add_child(root)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	root.add_child(head)
	var back := Button.new()
	back.text = "◀  Back"
	back.add_theme_font_size_override("font_size", 18)
	back.custom_minimum_size = Vector2(104, 44)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_close)
	head.add_child(back)
	head.add_child(UITheme.label("REPLAYS", 44, Color.WHITE, UITheme.title_font()))
	_count = UITheme.label("", 17, UITheme.TEXT_DIM)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	var folder := Button.new()
	folder.text = "Open the Replays folder"
	folder.custom_minimum_size = Vector2(0, 44)
	folder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	folder.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path(Replays.dir())))
	head.add_child(folder)
	var note := UITheme.label("Every duel is kept here by itself, the last 30. Mark one as a favorite (the star) to keep it for good. To share a duel, send its file from the Replays folder; a friend puts it in their own Replays folder and it appears in this list.", 15, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(note)
	# (0.91.0) Search, what to show, the order.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	root.add_child(bar)
	_search = LineEdit.new()
	_search.placeholder_text = Loc.t("Search by name or duelist")
	_search.text = _query
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(380, 46)
	_search.add_theme_font_size_override("font_size", 18)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(t: String):
		_query = t
		_fill())
	bar.add_child(_search)
	var show_box := _picker("Show", SHOW, _show, func(i: int):
		_show = i
		_fill())
	_show_pick = show_box.get_child(1)
	bar.add_child(show_box)
	bar.add_child(_picker("Order", SORT, _sort, func(i: int):
		_sort = i
		_fill()))
	_shown_note = UITheme.label("", 16, UITheme.TEXT_DIM)
	_shown_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_shown_note.custom_minimum_size = Vector2(150, 0)
	_shown_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_shown_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_shown_note)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.03, 0.05, 0.11, 0.86), 18, Color(UITheme.ACCENT, 0.2)))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_list)
	_fill()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	back.grab_focus()


## A label and its dropdown, side by side.
func _picker(title: String, items: Array, now: int, on_pick: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UITheme.label(title, 16, UITheme.TEXT_DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var o := OptionButton.new()
	for it in items:
		o.add_item(Loc.t(str(it)))
	o.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED      # (already put through Loc above)
	o.select(clampi(now, 0, items.size() - 1))
	o.custom_minimum_size = Vector2(210, 46)
	o.add_theme_font_size_override("font_size", 17)
	o.item_selected.connect(on_pick)
	h.add_child(o)
	return h


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _ask != null and is_instance_valid(_ask):
			_ask.queue_free()
		else:
			_close()


func _close() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	await tw.finished
	closed.emit()
	queue_free()


var _dev_once := false

var _fill_gen := 0


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var every := Replays.list()
	var kept := 0
	for h in every:
		if bool(h["keep"]):
			kept += 1
	_count.text = Loc.t("%d replays  ·  %d favorites") % [every.size(), kept] if not every.is_empty() else ""
	var rows := pick(every, _query, _show, _sort)
	if _shown_note != null:
		_shown_note.text = (Loc.t("Showing %d of %d") % [rows.size(), every.size()]) if rows.size() != every.size() else ""
	if rows.is_empty() and not every.is_empty():
		# Nothing fits what was asked for: say so, and one press brings everything back.
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 14)
		box.custom_minimum_size = Vector2(0, 220)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		var none := UITheme.label("No replay fits that. Change the search or what is shown.", 20, UITheme.TEXT_DIM)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(none)
		var all := Button.new()
		all.text = "Show all replays"
		all.custom_minimum_size = Vector2(240, 48)
		all.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		all.pressed.connect(func():
			_query = ""
			_show = 0
			_search.text = ""
			if _show_pick != null:
				_show_pick.select(0)
			_fill())
		box.add_child(all)
		_list.add_child(box)
		return
	if rows.is_empty():
		var empty := UITheme.label("No replays yet. Play a duel and it will be here when you come back.", 20, UITheme.TEXT_DIM)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(0, 220)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list.add_child(empty)
		return
	# (0.72.3) The first rows now, the rest a frame at a time: a row with a face that is not in memory
	# yet reads a model, and thirty of those in one go was seconds of standing still.
	_fill_gen += 1
	var gen := _fill_gen
	var t0 := Time.get_ticks_msec()
	for k in rows.size():
		if k >= 6 and Time.get_ticks_msec() - t0 > 5:
			await get_tree().process_frame
			if not is_inside_tree() or gen != _fill_gen:
				return
			t0 = Time.get_ticks_msec()
		_list.add_child(_row(rows[k]))
	if "--replay-detail" in OS.get_cmdline_user_args() and not _dev_once:
		_dev_once = true      # dev: the details of the first one, for a picture
		_details(rows[0])
		if "--replay-deck" in OS.get_cmdline_user_args():
			add_child(DeckPeek.of_lists("player", str(rows[0]["names"][0]), "Dragon", (Replays.read(str(rows[0]["path"]))["setup"]["decks"] as Array)[0], (Replays.read(str(rows[0]["path"]))["setup"]["extras"] as Array)[0]))
	if "--replay-rename" in OS.get_cmdline_user_args() and not _dev_once:
		_dev_once = true      # dev: the naming box, for a picture
		_ask_name(str(rows[0]["path"]), "%s vs %s" % [str(rows[0]["names"][0]), str(rows[0]["names"][1])])


func _row(h: Dictionary) -> Control:
	var res: Dictionary = h["result"]
	var winner := int(res.get("winner", 2))
	var won := winner == 0
	var draw := winner > 1
	var col: Color = UITheme.TEXT_DIM if draw else (Color("5fe39a") if won else Color("ff6a7c"))
	var box := PanelContainer.new()
	var sb := UITheme.panel_box(Color(0.055, 0.085, 0.17, 0.95), 14, Color(col, 0.45))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.border_width_left = 6
	box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	# Who it was against.
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(78, 92)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if str(h["opponent"]) != "":
		# (a duelist this version of the game does not have: the stand-in's picture, the replay's name)
		var who_key := str(h["opponent"])
		if str(h.get("looks", "")) != "" and Avatars.has_avatar(str(h["looks"])):
			who_key = str(h["looks"])
		elif Characters.get_char(who_key).is_empty() and not Avatars.has_avatar(who_key):
			who_key = Replays.STAND_IN
		face.texture = Portraits.get_portrait(who_key)
	var clip := PanelContainer.new()
	UITheme.clip_safe(clip)
	clip.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.02, 0.03, 0.07), 10, Color(1, 1, 1, 0.12)))
	clip.add_child(face)
	row.add_child(clip)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 3)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(mid)
	var names: Array = h["names"]
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 10)
	mid.add_child(title)
	if bool(h["keep"]):
		title.add_child(_chip(Loc.t("Favorite"), UITheme.GOLD))
	var given := str(h.get("title", ""))
	var big := UITheme.label(given if given != "" else "%s  vs  %s" % [str(names[0]), str(names[1])], 25, Color.WHITE, UITheme.title_font())
	big.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	big.clip_text = true
	big.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_child(big)
	if bool(h["turbo"]):
		title.add_child(_chip(Loc.t("Turbo Duel"), Color("ffb347")))
	var how := Loc.t("Tied duel") if draw else (Loc.t("Victory") if won else Loc.t("Defeat"))
	if bool(res.get("surrendered", false)):
		how = Loc.t("Surrendered")
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	mid.add_child(line)
	line.add_child(_chip(how, col))
	var lp: Array = res.get("lp", [0, 0])
	# (a replay with a name of its own still says who played)
	var who := ("%s vs %s   ·   " % [str(names[0]), str(names[1])]) if given != "" else ""
	line.add_child(UITheme.label(who + Loc.t("%d turns") % int(res.get("turns", 0)) + "   ·   " + Loc.t("LP %d - %d") % [int(lp[0]), int(lp[1])], 16, UITheme.TEXT))
	# (0.92.0) The decks that were played, said here: no need to open the duel to know.
	var when := UITheme.label(str(h["date"]) + _decks_line(h.get("decks", ["", ""])), 15, UITheme.TEXT_DIM)
	when.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	when.clip_text = true
	when.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mid.add_child(when)
	# What you can do with it.
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 12)
	acts.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(acts)
	var path := str(h["path"])
	var names_label := "%s vs %s, %s" % [str(names[0]), str(names[1]), str(h["date"])]
	if bool(h.get("newer", false)):
		# Written by a later version in a way this one cannot play: it stays in the list, and says so.
		box.modulate = Color(1, 1, 1, 0.62)
		var why := UITheme.label(Loc.t("Made with a newer version of the game (%s). Update the game to watch it.") % str(h.get("game", "?")), 15, UITheme.TEXT_DIM)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(300, 0)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		acts.add_child(why)
		var del2 := RoundButton.new("trash", Comic.RED, 54.0)
		del2.tooltip_text = Loc.t("Delete this replay")
		del2.focus_mode = Control.FOCUS_ALL
		del2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		del2.pressed.connect(func(): _confirm_delete(path, names_label))
		acts.add_child(del2)
		return box
	var watch := Button.new()
	watch.text = "Watch"
	watch.custom_minimum_size = Vector2(150, 54)
	UITheme.paint_button(watch, UITheme.ACCENT)
	watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	watch.pressed.connect(func(): _watch(path))
	acts.add_child(watch)
	# The details: both decks, who went first, how it ended. Read from the file only when asked for.
	var eye := RoundButton.new("eye", Comic.BLUE, 54.0)
	eye.tooltip_text = Loc.t("Details: the decks and how it went")
	eye.focus_mode = Control.FOCUS_ALL
	eye.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eye.pressed.connect(func(): _details(h))
	acts.add_child(eye)
	# Its name: the pencil. The name is the file's name in the Replays folder.
	var pen := RoundButton.new("pencil", Comic.BLUE, 54.0)
	pen.tooltip_text = Loc.t("Name this replay")
	pen.focus_mode = Control.FOCUS_ALL
	pen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pen.pressed.connect(func(): _ask_name(path, given if given != "" else "%s vs %s" % [str(names[0]), str(names[1])]))
	acts.add_child(pen)
	# Favorite: a star, hollow or gold. A favorite is never cleared out by newer duels.
	var keep_now := bool(h["keep"])
	var star := RoundButton.new("star_on" if keep_now else "star", Comic.BLUE, 54.0)
	star.tooltip_text = Loc.t("Remove from favorites") if keep_now else Loc.t("Favorite: keep this replay for good")
	star.focus_mode = Control.FOCUS_ALL
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.pressed.connect(func():
		Replays.set_keep(path, not keep_now)
		_fill())
	acts.add_child(star)
	# Delete: a bin, the same size as the star and right beside it. It asks before it does anything.
	var del := RoundButton.new("trash", Comic.RED, 54.0)
	del.tooltip_text = Loc.t("Delete this replay")
	del.focus_mode = Control.FOCUS_ALL
	del.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	del.pressed.connect(func(): _confirm_delete(path, names_label))
	acts.add_child(del)
	return box


## "   ·   Decks: A vs B" for a row ("" when neither is known: an old replay played with a deck of your own).
static func _decks_line(decks: Array) -> String:
	var a := str(decks[0]) if decks.size() > 0 else ""
	var b := str(decks[1]) if decks.size() > 1 else ""
	if a == "" and b == "":
		return ""
	var own := Loc.t("own deck")
	return "   ·   " + Loc.t("Decks: %s vs %s") % [a if a != "" else own, b if b != "" else own]


## The cards a deck is known by: its strongest monsters first, one of each, `n` at most.
static func top_cards(main: Array, extra: Array, n := 6) -> Array:
	var seen := {}
	var ids: Array = []
	for id in extra + main:
		if not seen.has(int(id)):
			seen[int(id)] = true
			ids.append(int(id))
	var score := func(id: int) -> int:
		var d := CardData.get_card(id)
		if str(d.get("kind", "monster")) != "monster":
			return CardData.rarity(id)
		return 100000 + CardData.rarity(id) * 10000 + int(d.get("atk", 0))
	ids.sort_custom(func(a, b): return score.call(a) > score.call(b))
	return ids.slice(0, n)


## Monsters, Spells, Traps in a list of cards.
static func kinds(main: Array) -> Array:
	var out := [0, 0, 0]
	for id in main:
		match str(CardData.get_card(int(id)).get("kind", "monster")):
			"spell": out[1] += 1
			"trap": out[2] += 1
			_: out[0] += 1
	return out


## (0.92.0) One replay looked at closely, without playing it: how it ended, who went first, and each
## duelist's deck (its name, what it is made of, the cards it is known by, and the whole list one
## press away). Only this one file is read, and only now; twelve small card pictures are shown.
func _details(h: Dictionary) -> void:
	var data := Replays.read(str(h["path"]))
	if data.is_empty():
		Router.toast(Loc.t("That replay could not be opened."))
		return
	if _ask != null and is_instance_valid(_ask):
		_ask.queue_free()
	_ask = Control.new()
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ask)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.66)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(cc)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(1180, 0)
	p.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.05, 0.08, 0.16, 0.98), 18, Color(1, 1, 1, 0.2)))
	cc.add_child(p)
	var pm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pm.add_theme_constant_override("margin_" + side, 26)
	p.add_child(pm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pm.add_child(v)
	var names: Array = h["names"]
	var res: Dictionary = h["result"]
	var winner := int(res.get("winner", 2))
	var col: Color = UITheme.TEXT_DIM if winner > 1 else (Color("5fe39a") if winner == 0 else Color("ff6a7c"))
	var given := str(h.get("title", ""))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var big := UITheme.label(given if given != "" else "%s  vs  %s" % [str(names[0]), str(names[1])], 34, Color.WHITE, UITheme.title_font())
	big.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	big.clip_text = true
	big.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(big)
	if bool(h["keep"]):
		head.add_child(_chip(Loc.t("Favorite"), UITheme.GOLD))
	# How it went, in one line of chips and one of words.
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 10)
	v.add_child(chips)
	var how := Loc.t("Tied duel") if winner > 1 else (Loc.t("Victory") if winner == 0 else Loc.t("Defeat"))
	if bool(res.get("surrendered", false)):
		how = Loc.t("Surrendered")
	chips.add_child(_chip(how, col))
	if bool(h["turbo"]):
		chips.add_child(_chip(Loc.t("Turbo Duel"), Color("ffb347")))
	var lp: Array = res.get("lp", [0, 0])
	var start_lp: Array = data.get("lp", [8000, 8000])
	var setup: Dictionary = data.get("setup", {})
	var first := int(setup.get("first", 0))
	var cfg: Dictionary = data.get("cfg", {})
	var facts: Array = [Loc.t("%d turns") % int(res.get("turns", 0)), Loc.t("LP %d - %d") % [int(lp[0]), int(lp[1])],
			Loc.t("Started at %d LP") % int(start_lp[0]), Loc.t("%s went first") % str(names[clampi(first, 0, 1)])]
	if cfg.has("difficulty") and str(cfg.get("opponent", "")) != "" and not str(cfg.get("opponent", "")).begins_with("net:"):
		facts.append(Loc.t("Difficulty: %s") % Loc.t(["Easy", "Normal", "Hard"][clampi(int(cfg["difficulty"]), 0, 2)]))
	var fl := UITheme.label("   ·   ".join(facts), 17, UITheme.TEXT)
	fl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_child(fl)
	var reason := str(res.get("reason", ""))
	var sub := UITheme.label(((Loc.t(reason) + "   ·   ") if reason != "" else "") + str(h["date"]) + "   ·   " + Loc.t("Version %s") % str(h.get("game", "?")), 15, UITheme.TEXT_DIM)
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	# The two decks, side by side.
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	v.add_child(cols)
	var decks: Array = setup.get("decks", [[], []])
	var extras: Array = setup.get("extras", [[], []])
	var dnames: Array = Replays.deck_names(data)
	var faces: Array = [str(cfg.get("player_char", "player")), str(h.get("opponent", ""))]
	for side in 2:
		var main: Array = decks[side] if decks.size() > side else []
		var extra: Array = extras[side] if extras.size() > side else []
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var won_side := winner == side
		var sb := UITheme.panel_box(Color(0.035, 0.06, 0.13, 0.95), 14, Color(Color("5fe39a") if won_side else Color(1, 1, 1), 0.5 if won_side else 0.14))
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 12
		sb.content_margin_bottom = 14
		box.add_theme_stylebox_override("panel", sb)
		cols.add_child(box)
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 8)
		box.add_child(bv)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		bv.add_child(top)
		var who := UITheme.label(str(names[side]), 24, Color.WHITE, UITheme.title_font())
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		who.clip_text = true
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(who)
		if won_side:
			top.add_child(_chip(Loc.t("Winner"), Color("5fe39a")))
		if first == side:
			top.add_child(_chip(Loc.t("Went first"), UITheme.ACCENT))
		var dn := str(dnames[side]) if str(dnames[side]) != "" else Loc.t("own deck")
		var k := kinds(main)
		var whole_line: String = Loc.t("%s Deck   ·   %d cards: %d monsters, %d Spells, %d Traps   ·   %d in the Extra Deck") % [dn, main.size(), k[0], k[1], k[2], extra.size()]
		var cut := whole_line.find("   ·   ")
		var dname := UITheme.label(whole_line.substr(0, cut) if cut > 0 else dn, 19, UITheme.GOLD, UITheme.semi_font())
		dname.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		dname.clip_text = true
		bv.add_child(dname)
		var dl := UITheme.label(whole_line.substr(cut + 7) if cut > 0 else "", 15, UITheme.TEXT_DIM)
		dl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		dl.clip_text = true
		dl.custom_minimum_size = Vector2(500, 0)
		bv.add_child(dl)
		var strip := HBoxContainer.new()
		strip.add_theme_constant_override("separation", 6)
		bv.add_child(strip)
		for id in top_cards(main, extra, 6):
			var tr := TextureRect.new()
			tr.texture = Cards.get_thumb(int(id))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(80, 117)
			tr.tooltip_text = str(CardData.get_card(int(id)).get("name", ""))
			strip.add_child(tr)
		var whole := Button.new()
		whole.text = Loc.t("See the whole deck")
		whole.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		whole.custom_minimum_size = Vector2(0, 46)
		whole.disabled = main.is_empty()
		var face_key: String = faces[side] if (Avatars.has_avatar(faces[side]) or not Characters.get_char(faces[side]).is_empty()) else Replays.STAND_IN
		var side_name := str(names[side])
		whole.pressed.connect(func():
			var dp := DeckPeek.of_lists(face_key, side_name, dn, main, extra)
			dp.z_index = 20
			add_child(dp))
		bv.add_child(whole)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bar)
	var no := Button.new()
	no.text = "Close"
	no.custom_minimum_size = Vector2(170, 52)
	no.pressed.connect(func(): _ask.queue_free())
	bar.add_child(no)
	if not bool(h.get("newer", false)):
		var yes := Button.new()
		yes.text = "Watch"
		yes.custom_minimum_size = Vector2(200, 52)
		UITheme.paint_button(yes, UITheme.ACCENT)
		var path := str(h["path"])
		yes.pressed.connect(func(): _watch(path))
		bar.add_child(yes)
	no.grab_focus()


func _chip(text: String, col: Color) -> Control:
	var l := UITheme.label(text, 15, col, UITheme.semi_font())
	var sb := UITheme.panel_box(Color(col, 0.14), 9, Color(col, 0.6))
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", sb)
	return l


func _watch(path: String) -> void:
	var data := Replays.read(path)
	if data.is_empty():
		Router.toast(Loc.t("That replay could not be opened."))
		return
	Router.duel_config = Replays.config_for(data)
	Router.menu_open = "replays"
	Router.go(Router.DUEL)


## Deleting is for good, so it asks first.
func _confirm_delete(path: String, label: String) -> void:
	if _ask != null and is_instance_valid(_ask):
		_ask.queue_free()
	_ask = Control.new()
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ask)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.05, 0.08, 0.16, 0.98), 18, Color(1, 1, 1, 0.2)))
	cc.add_child(p)
	var pm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pm.add_theme_constant_override("margin_" + side, 26)
	p.add_child(pm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	pm.add_child(v)
	v.add_child(UITheme.label("Delete this replay?", 28, Color.WHITE, UITheme.title_font()))
	v.add_child(UITheme.label(label, 17, UITheme.TEXT_DIM))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bar)
	var no := Button.new()
	no.text = "Keep it"
	no.custom_minimum_size = Vector2(170, 52)
	no.pressed.connect(func(): _ask.queue_free())
	bar.add_child(no)
	var yes := Button.new()
	yes.text = "Delete"
	yes.custom_minimum_size = Vector2(170, 52)
	yes.add_theme_color_override("font_color", Color("ff8a98"))
	yes.pressed.connect(func():
		Replays.remove(path)
		_ask.queue_free()
		_fill())
	bar.add_child(yes)
	no.grab_focus()


## A name for a replay: typed here, and it becomes the name of the file itself.
func _ask_name(path: String, now: String) -> void:
	if _ask != null and is_instance_valid(_ask):
		_ask.queue_free()
	_ask = Control.new()
	_ask.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_ask)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ask.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.05, 0.08, 0.16, 0.98), 18, Color(1, 1, 1, 0.2)))
	cc.add_child(p)
	var pm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pm.add_theme_constant_override("margin_" + side, 26)
	p.add_child(pm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pm.add_child(v)
	v.add_child(UITheme.label("Name this replay", 28, Color.WHITE, UITheme.title_font()))
	var edit := LineEdit.new()
	edit.text = now
	edit.max_length = 70
	edit.custom_minimum_size = Vector2(560, 52)
	edit.add_theme_font_size_override("font_size", 22)
	v.add_child(edit)
	var note := UITheme.label("This is also the name of its file in the Replays folder, so it is easy to find and to share. A replay with a name is never cleared out by newer duels.", 15, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(560, 0)
	v.add_child(note)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bar)
	var no := Button.new()
	no.text = "Cancel"
	no.custom_minimum_size = Vector2(170, 52)
	no.pressed.connect(func(): _ask.queue_free())
	bar.add_child(no)
	var yes := Button.new()
	yes.text = "Save name"
	yes.custom_minimum_size = Vector2(200, 52)
	UITheme.paint_button(yes, UITheme.ACCENT)
	bar.add_child(yes)
	var done := func():
		if edit.text.strip_edges() == "":
			return
		if Replays.rename(path, edit.text) == "":
			Router.toast(Loc.t("That name could not be used."))
			return
		_ask.queue_free()
		_fill()
	yes.pressed.connect(done)
	edit.text_submitted.connect(func(_t): done.call())
	edit.grab_focus()
	edit.select_all()

class_name PauseCard
extends RefCounted
## (0.99.0, Raul: "this menu should look like the duel's pause, which we redesigned".) The pause
## card of a duel, for any other pause: one framed card, PAUSED between two gold lines, a row per
## choice with its icon. `dress` takes a plain column of Buttons under a title and gives it that
## look, so each pause keeps its own choices and what they do.

const ICONS := {"Resume": "play", "My Decks": "deck", "Save / Load": "book", "Settings": "gear", "Main Menu": "home",
	"Leave": "power", "Quit": "power", "Travel": "pin", "Controls": "hand", "Goals": "target", "Map": "pin"}


## `center` holds `v`; v's first child is the title, the rest its Buttons (their words still in English).
static func dress(center: Control, v: VBoxContainer) -> void:
	center.remove_child(v)
	var card := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.07, 0.12, 0.97)
	csb.border_color = Color("6f8fc0", 0.55)
	csb.set_border_width_all(2)
	csb.border_width_bottom = 3
	csb.set_corner_radius_all(26)
	csb.corner_detail = 1
	csb.content_margin_left = 34
	csb.content_margin_right = 34
	csb.content_margin_top = 26
	csb.content_margin_bottom = 30
	csb.shadow_color = Color(0, 0, 0, 0.5)
	csb.shadow_size = 24
	card.add_theme_stylebox_override("panel", csb)
	center.add_child(card)
	card.add_child(v)
	v.add_theme_constant_override("separation", 12)
	if v.get_child_count() > 0 and v.get_child(0) is Label:
		var old := v.get_child(0) as Label
		var head := DuelHUD.PauseHeading.new()
		head.build(Loc.t(old.text), 44, Color.WHITE)
		head.insert_icon("pause")
		v.remove_child(old)
		old.queue_free()
		v.add_child(head)
		v.move_child(head, 0)
	var first := true
	for ch in v.get_children():
		var b := ch as Button
		if b == null:
			continue
		var words := b.text.strip_edges()
		var tone := "gold" if first else ("red" if words in ["Surrender", "Give up"] else "")
		first = false
		_row(b, str(ICONS.get(words, "")), tone)


static func _row(b: Button, icon: String, tone: String) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(500, 68)
	var base := Color("6a2230") if tone == "red" else (Color("4a3a18") if tone == "gold" else Color("1b2c48"))
	var edge := Color("c0505e") if tone == "red" else (Color("e0b85a") if tone == "gold" else Color("4f6f9f"))
	var mk := func(bg: Color, border: Color, w: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(w)
		sb.set_corner_radius_all(12)
		sb.skew = Vector2(-0.06, 0)
		sb.content_margin_left = 40
		sb.content_margin_right = 24
		return sb
	var normal: StyleBoxFlat = mk.call(Color(base, 0.55), Color(edge, 0.6), 2)
	var lit: StyleBoxFlat = mk.call(Color(base.lightened(0.12), 0.8), Color("ffd27a"), 3)
	lit.shadow_color = Color("e0b85a", 0.3)
	lit.shadow_size = 8
	var down: StyleBoxFlat = mk.call(Color(base.lightened(0.2), 0.9), Color("ffd27a"), 3)
	var off: StyleBoxFlat = mk.call(Color(0.08, 0.1, 0.16, 0.5), Color(1, 1, 1, 0.12), 2)
	for st in [["normal", normal], ["hover", lit], ["focus", lit], ["pressed", down], ["disabled", off]]:
		b.add_theme_stylebox_override(str(st[0]), st[1])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Comic.chunky_font())
	b.add_theme_font_size_override("font_size", 28)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
	if icon != "":
		b.icon = UIIcons.tex(icon, 64)
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_constant_override("h_separation", 28)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())

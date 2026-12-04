class_name SpeechBox
extends Control
## A speech box in the game's new look (0.99.0, Raul: "these are still the shiny old colour"): dark
## navy with a thin gold edge, white words, a small tail toward the speaker, and their name on a
## slim tag in their side's colour.

var side := 0
var _label: Label
var _name := ""
var tail := ""                   # "dl" down-left, "dr" down-right, "ur" up-right; "" = by side


func _init(p: int) -> void:
	side = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	_label = UITheme.label("", 25, Color(0.95, 0.97, 1.0), UITheme.body_font())
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func set_line(who: String, text: String) -> void:
	_name = who.to_upper()
	_label.text = text
	var f := UITheme.body_font()
	var one := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	var w := clampf(one + 6.0, 170.0, 440.0)
	var h := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, 25).y
	_label.position = Vector2(22, 24)
	_label.size = Vector2(w, h)
	size = Vector2(w + 44, h + 42)
	queue_redraw()


func _draw() -> void:
	var col := Color("3fa9ff") if side == 0 else Color("ff5a6e")
	var kind := tail if tail != "" else ("dl" if side == 0 else "ur")
	var tip := PackedVector2Array([Vector2(30, size.y - 2), Vector2(-12, size.y + 22), Vector2(64, size.y - 2)])
	if kind == "dr":
		tip = PackedVector2Array([Vector2(size.x - 64, size.y - 2), Vector2(size.x + 12, size.y + 22), Vector2(size.x - 30, size.y - 2)])
	elif kind == "ur":
		tip = PackedVector2Array([Vector2(size.x - 64, 2), Vector2(size.x + 12, -20), Vector2(size.x - 30, 2)])
	var navy := Color(0.045, 0.065, 0.125, 0.97)
	var gold := Color(UIShell.GOLD, 0.85)
	var sb := StyleBoxFlat.new()
	sb.bg_color = navy
	sb.border_color = gold
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	# (the tail: the box's own colour, its two free sides edged in gold, the side on the box left open)
	draw_colored_polygon(tip, Color(navy, 1.0))
	draw_polyline(PackedVector2Array([tip[0], tip[1], tip[2]]), gold, 2.0, true)
	# The name: a slim dark tag on the top edge, the speaker's side told by its colour.
	var f := Comic.button_font()
	var nw := f.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var tag := Rect2(14 if kind != "ur" and kind != "dr" else size.x - nw - 46, -14, nw + 32, 27)
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.03, 0.045, 0.09, 1.0)
	tsb.border_color = col
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(7)
	tsb.anti_aliasing = true
	draw_style_box(tsb, tag)
	draw_string(f, tag.position + Vector2(16, 20), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col.lightened(0.35))

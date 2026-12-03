class_name HomeRow
extends Button
## (0.99.0) One mode in the home screen's list: an icon, the mode's name and a line under it.
## The one under the pointer or the pad lights up gold and points right, at the big card.

var _icon: TextureRect
var _title: Label
var _sub: Label
var lit_always := false      # (the mode the Continue card is about, while nothing else is lit)


func _init(icon: String, title: String, sub: String, sz: Vector2) -> void:
	flat = true
	custom_minimum_size = sz
	size = sz
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = title
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_icon = UIIcons.rect(icon, 40.0, Color.WHITE)
	_icon.position = Vector2(26, (sz.y - 40.0) / 2.0)
	add_child(_icon)
	_title = Comic.label(title, 31, Color.WHITE, 3)
	_title.position = Vector2(96, sz.y / 2.0 - 34.0)
	_title.size = Vector2(sz.x - 110.0, 40)
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_sub = UITheme.label(sub, 18, Color(0.8, 0.85, 0.95, 0.85))
	_sub.position = Vector2(98, sz.y / 2.0 + 6.0)
	_sub.size = Vector2(sz.x - 110.0, 24)
	_sub.clip_text = true
	_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub)
	for sig in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		sig.connect(_paint)
	_paint.call_deferred()


func lit() -> bool:
	return has_focus() or is_hovered()


func _paint() -> void:
	var on := lit()
	_title.add_theme_color_override("font_color", Color("fff1c4") if on else Color.WHITE)
	_sub.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 0.95) if on else Color(0.8, 0.85, 0.95, 0.85))
	_icon.modulate = Color("ffe08a") if on else Color.WHITE
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if lit():
		# Gold-tinted glass, brightest at the left, with a thin gold line over and under it and a
		# chevron at the right pointing to the big card.
		var pts := PackedVector2Array([Vector2(-6, 2), Vector2(w + 6, 2), Vector2(w + 6, h - 2), Vector2(-6, h - 2)])
		draw_polygon(pts, PackedColorArray([Color("d9a23a", 0.62), Color("d9a23a", 0.2), Color("d9a23a", 0.2), Color("d9a23a", 0.62)]))
		draw_line(Vector2(-6, 2), Vector2(w + 6, 2), Color("ffe08a", 0.9), 2.0)
		draw_line(Vector2(-6, h - 2), Vector2(w + 6, h - 2), Color("ffe08a", 0.9), 2.0)
		draw_rect(Rect2(-8, 2, 5, h - 4), Color("ffd27a"))
		var cx := w - 22.0
		draw_polyline(PackedVector2Array([Vector2(cx, h / 2.0 - 13), Vector2(cx + 11, h / 2.0), Vector2(cx, h / 2.0 + 13)]), Color.WHITE, 3.5, true)
	else:
		draw_line(Vector2(14, h - 1), Vector2(w - 14, h - 1), Color(1, 1, 1, 0.1), 1.0)

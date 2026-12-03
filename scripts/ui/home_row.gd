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
	_title = Comic.label(title, 30, Color.WHITE, 3)
	_title.position = Vector2(96, sz.y / 2.0 - 34.0)
	_title.size = Vector2(sz.x - 110.0, 40)
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_sub = UITheme.label(sub, 17, Color(0.8, 0.85, 0.95, 0.85), UITheme.semi_font())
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
	var ink := Color(0.06, 0.05, 0.02)
	_title.add_theme_color_override("font_color", ink if on else Color.WHITE)
	_title.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.0) if on else Color(0, 0, 0, 0.6))
	_sub.add_theme_color_override("font_color", Color(ink, 0.85) if on else Color(0.8, 0.85, 0.95, 0.85))
	_icon.modulate = ink if on else Color.WHITE
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if lit():
		# Gold, pointing right past the list.
		var pts := PackedVector2Array([Vector2(-6, 3), Vector2(w - 8, 3), Vector2(w + 26, h / 2.0), Vector2(w - 8, h - 3), Vector2(-6, h - 3)])
		draw_colored_polygon(pts, Color("f2b83a"))
		var top := PackedVector2Array([Vector2(-6, 3), Vector2(w - 8, 3), Vector2(w + 10, h * 0.26), Vector2(-6, h * 0.26)])
		draw_colored_polygon(top, Color(1, 0.93, 0.6, 0.35))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4]]), Color("ffe08a"), 2.0, true)
	else:
		draw_line(Vector2(14, h - 1), Vector2(w - 14, h - 1), Color(1, 1, 1, 0.08), 1.0)

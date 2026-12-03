class_name ContinueBanner
extends Button
## (0.99.0) The home screen's big card: where you were last (its picture on the right, fading into
## the dark), what mode that was, its name, when, and one gold button to go back. The whole card is
## the button. It leans like the duel plates, in a gold frame.

const SKEW := 0.16
var _frame: Panel
var _frame_box: StyleBoxFlat
var _frame_lit: StyleBoxFlat


func _init(tag_icon: String, tag: String, title: String, sub: String, pic_path: String, go_word: String) -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = title
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	# The card's shape, which also clips the picture.
	var mask := Panel.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.03, 0.045, 0.1, 0.97)
	msb.set_corner_radius_all(22)
	msb.skew = Vector2(SKEW, 0)
	msb.anti_aliasing = true
	mask.add_theme_stylebox_override("panel", msb)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mask)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.anchor_left = 0.36
	pic.anchor_right = 1.0
	pic.anchor_bottom = 1.0
	# (The card leans: its top right corner reaches past its own box, and the picture ended at the
	# box, leaving a dark sliver in that corner. It runs a little wider now; the card's shape cuts it.)
	pic.offset_right = 60.0
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The small copy at once; the sharp one follows when it has been read (not on a phone or a
	# light machine: the small copy is plenty there, and saves the memory).
	pic.texture = UiPictures.thumb(pic_path)
	_pic = pic
	_pic_path = pic_path
	set_process(pic_path != "" and not (Device.mobile() or Settings.device_lite()))
	mask.add_child(pic)
	# The dark side the words sit on, melting into the picture.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.43, 0.56, 0.74])      # (dark past where the picture begins, so its edge never shows)
	g.colors = PackedColorArray([Color(0.03, 0.045, 0.1, 1.0), Color(0.03, 0.045, 0.1, 0.97), Color(0.03, 0.045, 0.1, 0.5), Color(0.03, 0.045, 0.1, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = -60.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(shade)
	# The gold frame.
	_frame = Panel.new()
	_frame_box = StyleBoxFlat.new()
	_frame_box.draw_center = false
	_frame_box.border_color = Color("e0b85a", 0.9)
	_frame_box.set_border_width_all(3)
	_frame_box.set_corner_radius_all(22)
	_frame_box.skew = Vector2(SKEW, 0)
	_frame_box.anti_aliasing = true
	_frame_lit = _frame_box.duplicate()
	_frame_lit.border_color = Color("ffe08a")
	_frame_lit.set_border_width_all(4)
	_frame_lit.shadow_color = Color("f2b83a", 0.45)
	_frame_lit.shadow_size = 18
	_frame.add_theme_stylebox_override("panel", _frame_box)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	# What it is, its name, when, and the way back in.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.position = Vector2(84, 22)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var pill := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.03, 0.04, 0.09, 0.9)
	psb.border_color = Color("e0b85a")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(4)
	psb.skew = Vector2(0.25, 0)
	psb.content_margin_left = 18
	psb.content_margin_right = 20
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", psb)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pill)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	pill.add_child(ph)
	var pic_icon := UIIcons.rect(tag_icon, 22.0, Color("ffc23a"))
	pic_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(pic_icon)
	ph.add_child(Comic.label(tag.to_upper(), 22, Color("ffc23a"), 2))
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 16)
	col.add_child(trow)
	var bar := ColorRect.new()
	bar.color = Color("f2b83a")
	bar.custom_minimum_size = Vector2(7, 46)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trow.add_child(bar)
	var tl := Comic.label(title, 54, Color.WHITE, 5)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.set_meta("title", true)
	trow.add_child(tl)
	var sl := UITheme.label(sub, 24, Color(0.86, 0.89, 0.97, 0.95), Comic.chunky_font())
	sl.add_theme_constant_override("outline_size", 0)
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sl)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	col.add_child(gap)
	var go := PanelContainer.new()
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color("f2b83a")
	gsb.border_color = Color("ffe08a")
	gsb.set_border_width_all(2)
	gsb.set_corner_radius_all(10)
	gsb.skew = Vector2(0.2, 0)
	gsb.content_margin_left = 44
	gsb.content_margin_right = 52
	gsb.content_margin_top = 3
	gsb.content_margin_bottom = 3
	gsb.shadow_color = Color(0, 0, 0, 0.35)
	gsb.shadow_size = 6
	gsb.shadow_offset = Vector2(0, 4)
	go.add_theme_stylebox_override("panel", gsb)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(go)
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 18)
	go.add_child(gh)
	var play := UIIcons.rect("play", 30.0, Color(0.06, 0.05, 0.02))
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gh.add_child(play)
	gh.add_child(Comic.label(go_word, 36, Color(0.06, 0.05, 0.02), 0))
	for sig in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		sig.connect(_paint)
	resized.connect(_fit_title.bind(tl))


var _pic: TextureRect
var _pic_path := ""

func _process(_d: float) -> void:
	var t := UiPictures.full(_pic_path)
	if t != null:
		_pic.texture = t
		set_process(false)


func _paint() -> void:
	_frame.add_theme_stylebox_override("panel", _frame_lit if (has_focus() or is_hovered()) else _frame_box)


## A long place name gets smaller letters rather than running into the picture.
func _fit_title(tl: Label) -> void:
	var room := size.x * 0.42
	var sz := 54
	var f: Font = tl.get_theme_font("font")
	while sz > 36 and f.get_string_size(tl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > room:
		sz -= 2
	tl.add_theme_font_size_override("font_size", sz)

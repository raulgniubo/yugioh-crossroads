class_name UIShell
## (0.99.0) The look of the new panels, in one place: a dark card with a thin gold edge, the title in
## leaning capitals over a short gold line, a square X to close; headings with a count, small notes
## with an icon, and the two kinds of button (gold to go on, outlined to step back).

const GOLD := Color("f2a93b")
const CYAN := Color("3fd0e0")
const INK := Color(0.06, 0.05, 0.02)
const NAVY := Color(0.04, 0.055, 0.105)


static func frame_box(radius := 18) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(NAVY, 0.98)
	sb.border_color = Color(GOLD, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.set_content_margin_all(26)
	sb.content_margin_top = 22
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 22
	return sb


## A framed panel: {"panel", "body" (put things here), "head" (the title row), "title", "close" (the X)}.
## `on_close` runs when the X is pressed ("" icon: no icon by the title).
static func make(title: String, icon := "", on_close := Callable()) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", frame_box())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	if icon != "":
		var ic := UIIcons.rect(icon, 40.0, GOLD)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(ic)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 4)
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tcol)
	var tl := Comic.label(title, 38, Color.WHITE, 4)
	tcol.add_child(tl)
	var line := ColorRect.new()
	line.color = GOLD
	line.custom_minimum_size = Vector2(120, 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tcol.add_child(line)
	var x := close_button()
	if on_close.is_valid():
		x.pressed.connect(on_close)
	head.add_child(x)
	return {"panel": panel, "body": v, "head": head, "title": tl, "close": x}


## A screen's own title: an icon (if given), the name in leaning capitals, a short gold line under it.
## (The label is kept as meta "label", for a screen that changes its title.)
static func title(text: String, icon := "", size := 46) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	if icon != "":
		var ic := UIIcons.rect(icon, float(size) * 0.92, GOLD)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	h.add_child(col)
	var tl := Comic.label(text, size, Color.WHITE, 4)
	col.add_child(tl)
	var line := ColorRect.new()
	line.color = GOLD
	line.custom_minimum_size = Vector2(maxf(96.0, size * 2.4), 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	h.set_meta("label", tl)
	return h


## The way back out of a screen: outlined, an arrow before the word.
static func back_button(on_press := Callable(), text := "Back", min_size := Vector2(156, 52)) -> Button:
	var b := line_button(Loc.t(text), Color(0.62, 0.7, 0.86, 0.5), min_size, "back", 21)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## A smaller outlined button for a screen's side actions (open a folder, edit, copy), with its icon.
static func tool_button(text: String, icon := "", on_press := Callable(), min_w := 0.0) -> Button:
	var f := UITheme.semi_font()
	var w := maxf(min_w, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + (86.0 if icon != "" else 48.0))
	var b := line_button(text, Color(0.62, 0.7, 0.86, 0.45), Vector2(w, 50), icon, 20)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


static func close_button() -> Button:
	var x := Button.new()
	x.icon = UIIcons.tex("close", 48)
	x.add_theme_constant_override("icon_max_width", 24)
	x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.custom_minimum_size = Vector2(58, 54)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.tooltip_text = Loc.t("Close")
	for st in ["normal", "hover", "pressed", "focus"]:
		var xs := UITheme.button_box(Color(0.09, 0.13, 0.24, 0.95) if st == "normal" else Color(0.14, 0.2, 0.36, 1.0), Color(0.62, 0.7, 0.86, 0.3) if st == "normal" else GOLD, 10)
		x.add_theme_stylebox_override(st, xs)
	return x


## A section heading: the words in leaning capitals in `col`, a count in a small plate, a line to the edge.
static func heading(text: String, count := -1, col := GOLD) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.add_child(Comic.label(text.to_upper(), 28, col, 3))
	if count >= 0:
		var n := UITheme.label(str(count), 20, INK, UITheme.title_font())
		var nb := StyleBoxFlat.new()
		nb.bg_color = col
		nb.set_corner_radius_all(12)
		nb.content_margin_left = 12
		nb.content_margin_right = 12
		n.add_theme_stylebox_override("normal", nb)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
	var line := ColorRect.new()
	line.color = Color(col, 0.4)
	line.custom_minimum_size = Vector2(40, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(line)
	return h


## A small line of help with an icon before it.
static func note(icon: String, text: String, col := Color(0.82, 0.86, 0.95, 0.9)) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var ic := UIIcons.rect(icon, 22.0, col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	h.add_child(UITheme.label(text, 18, col))
	return h


static func divider(col := CYAN, a := 0.7) -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(col, a)
	d.custom_minimum_size = Vector2(0, 2)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


## An icon and words side by side in the middle of a button (a Button's own icon sits at its edge,
## or over the words when centered).
static func _face(b: Button, icon: String, text: String, font: Font, size: int, col: Color) -> void:
	b.tooltip_text = text
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(h)
	if icon != "":
		var ic := UIIcons.rect(icon, float(size) + 4.0, col)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	var l := UITheme.label(text, size, col, font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)


## The button that goes on: gold, dark leaning words (an icon before them if given).
static func gold_button(text: String, icon := "", min_size := Vector2(300, 58)) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	for st in ["normal", "hover", "pressed", "focus"]:
		var os := UITheme.button_box(GOLD if st == "normal" else GOLD.lightened(0.15), Color("ffe08a"), 10)
		os.set_border_width_all(2 if st == "normal" else 3)
		b.add_theme_stylebox_override(st, os)
	_face(b, icon, text, Comic.chunky_font(), 26, INK)
	return b


## The button that steps back or looks: dark, outlined (`edge`: white by default, gold for "see").
static func line_button(text: String, edge := Color(1, 1, 1, 0.6), min_size := Vector2(300, 58), icon := "", font_size := 23) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	for st in ["normal", "hover", "pressed", "focus"]:
		var cs := UITheme.button_box(Color(NAVY, 0.92) if st == "normal" else Color(0.1, 0.14, 0.26, 1.0), edge if st == "normal" else Color("ffe08a"), 10)
		cs.set_border_width_all(2 if st == "normal" else 3)
		b.add_theme_stylebox_override(st, cs)
	_face(b, icon, text, UITheme.semi_font(), font_size, Color.WHITE)
	return b

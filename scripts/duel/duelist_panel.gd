class_name DuelistPanel
extends Control
## The corner panel of one duelist: a slanted glass slab edged in their color, the live 3D
## character, and the Life Points. Yours sits bottom left, theirs top right. Everything on it
## stays inside the slab; the turn marker is drawn behind the character, never across it.

## (0.99.0 revamp) The team's corner: the duelists stand big, side by side, each with their name small
## at their feet, and right under them, as wide as the team, the Life Points: "LP", the number, a thin
## bar, and Destiny Draw as a star that says what it is when touched. Nothing else. One against one
## and Tag Duels look the same (a Tag corner is simply two wide).
const STRIP := 236.0          # one duelist's strip
const LP_H := 96.0            # the Life Points plate under the duelists
const TOP_CH := 250.0         # the duelists' strip (both corners the same), with the Life Points under it
const CUT := 18.0             # the card's cut corners
const SIZE := Vector2(STRIP, TOP_CH + LP_H)
const BAR_W := 200.0          # the bar's own units (it is stretched to the team's width)


static func size_of(p: int) -> Vector2:
	return SIZE


var side := 0
var portrait: TextureRect
var name_label: Label
var lp_label: Label
var lp_bar: ColorRect
var lp_ghost: ColorRect      # the Life Points just lost: they stay lit for a moment, then drain (0.83.0)
var counts: Label             # (no longer shown: the table and the hand say it)
var fate: Label               # "★": gold while this duelist still has a Destiny Draw, dim once it is used
var _front: Control
var _lp_tag: Label
var _bar_bg: ColorRect
var _team: Label
var _team_icon: TextureRect
var _lp_row: HBoxContainer
var _active := false
var _pulse := 0.0
var _plate: Control          # (0.99.0) the Life Points plate, drawn over the foot of the picture


func _init(p: int) -> void:
	side = p
	var sz := size_of(p)
	custom_minimum_size = sz
	size = sz
	mouse_filter = Control.MOUSE_FILTER_STOP if p == 1 else Control.MOUSE_FILTER_IGNORE
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(0, 0)
	clip.size = Vector2(STRIP, TOP_CH)
	add_child(clip)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.size = Vector2(316, 395)
	portrait.position = Vector2(-63, -60)
	portrait.set_meta("home_x", portrait.position.x)
	portrait.pivot_offset = portrait.size / 2.0
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(portrait)
	_plate = Control.new()
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.draw.connect(_draw_plate)
	add_child(_plate)
	# The duelist's name, small, at their feet (the partner's the same way, see _mate_build).
	name_label = _foot_name()
	_plate_holder(name_label, Vector2(0, TOP_CH - 15), STRIP)
	_front = Control.new()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_front)
	_team_icon = UIIcons.rect("person", 20.0, Color(1, 1, 1, 0.85))
	_front.add_child(_team_icon)
	_team = UITheme.label("", 19, Color(1, 1, 1, 0.92), UITheme.title_font())
	_front.add_child(_team)
	_lp_row = HBoxContainer.new()
	_lp_row.alignment = BoxContainer.ALIGNMENT_END
	_lp_row.add_theme_constant_override("separation", 8)
	_lp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(_lp_row)
	_lp_tag = UITheme.label("LP", 22, Color(0.72, 0.76, 0.86, 0.9), UITheme.title_font())
	_lp_tag.size_flags_vertical = Control.SIZE_SHRINK_END
	_lp_tag.add_theme_constant_override("line_spacing", 0)
	fate = UITheme.label("★", 20, Color("ffd76a"), UITheme.semi_font())
	# (0.99.0) A small gold badge on the plate's top edge, clear of the words and the Life Points.
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.03, 0.04, 0.1, 0.95)
	fsb.border_color = Color("e0b85a")
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(16)
	fsb.content_margin_left = 6
	fsb.content_margin_right = 6
	fsb.content_margin_top = 0
	fsb.content_margin_bottom = 1
	fate.add_theme_stylebox_override("normal", fsb)
	fate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fate.custom_minimum_size = Vector2(32, 32)
	fate.visible = false
	fate.mouse_filter = Control.MOUSE_FILTER_STOP
	fate.mouse_default_cursor_shape = Control.CURSOR_HELP
	fate.gui_input.connect(func(e):
		if (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed):
			Router.toast(fate.tooltip_text, 4.0))
	_front.add_child(fate)
	lp_label = UITheme.label("8000", 46, Color.WHITE, Comic.chunky_font())
	lp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	lp_label.add_theme_constant_override("shadow_offset_y", 3)
	var lp_tag_box := VBoxContainer.new()
	lp_tag_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lp_tag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lp_tag_box.add_child(_lp_tag)
	_lp_row.add_child(lp_tag_box)
	_lp_row.add_child(lp_label)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.1)
	_bar_bg.size = Vector2(BAR_W, 10)
	_front.add_child(_bar_bg)
	lp_ghost = ColorRect.new()
	lp_ghost.color = Color(1.0, 0.96, 0.82, 0.92)
	lp_ghost.size = Vector2(BAR_W, 10)
	_bar_bg.add_child(lp_ghost)
	lp_bar = ColorRect.new()
	lp_bar.color = Comic.GREEN
	lp_bar.size = Vector2(BAR_W, 10)
	_bar_bg.add_child(lp_bar)
	counts = UITheme.label("", 14, UITheme.TEXT_DIM, UITheme.semi_font())
	counts.visible = false
	_front.add_child(counts)
	_lay()
	set_process(true)


## The Life Points strip, as wide as the team (two duelists in a Tag Duel).
func _lp_rect() -> Rect2:
	if side == 0:
		return Rect2(0, TOP_CH, STRIP + wide, LP_H)
	return Rect2(-wide, TOP_CH, STRIP + wide, LP_H)


func _lay() -> void:
	var r := _lp_rect()
	var pad := 26.0
	var x0 := r.position.x + pad
	var inner := r.size.x - pad * 2.0
	var y := r.position.y
	# Left: the team's mark and word (and the Destiny Draw star); right: "LP 8000"; under it all, the bar.
	_team_icon.texture = UIIcons.tex("pair" if duo else ("person" if side == 0 else "swords"), 40)
	_team_icon.position = Vector2(x0, y + 35)
	_team.text = (Loc.t("YOUR TEAM") if side == 0 else Loc.t("RIVAL TEAM")) if duo else (Loc.t("YOU") if side == 0 else Loc.t("OPPONENT"))
	_team.position = Vector2(x0 + 28, y + 32)
	fate.position = Vector2(r.position.x + 34.0, y - 16.0)
	_lp_row.position = Vector2(x0, y + 19)
	_lp_row.size = Vector2(inner, 54)
	# The word only where it has room: in a one-on-one corner "RIVAL" ran into "LP" (the mark says it).
	var lp_w := _lp_row.get_combined_minimum_size().x
	_team.visible = x0 + 28.0 + _team.get_combined_minimum_size().x + 22.0 < x0 + inner - lp_w
	_bar_bg.position = Vector2(x0, y + LP_H - 20)
	_bar_bg.scale = Vector2(inner / BAR_W, 1.0)
	queue_redraw()
	if _plate:
		_plate.queue_redraw()


## A name at a duelist's feet: a small dark plate with a thin gold edge, the same for everybody.
func _foot_name() -> Label:
	var l := Comic.label("", 17, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.08, 0.88)
	sb.border_color = Color(Color("d9b45a"), 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.skew = Vector2(0.28, 0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	sb.anti_aliasing = true
	l.add_theme_stylebox_override("normal", sb)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The plate sits centered under its duelist, as wide as the name in it.
func _plate_holder(l: Label, at: Vector2, w: float) -> void:
	var cc := CenterContainer.new()
	cc.position = at
	cc.size = Vector2(w, 28)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	cc.add_child(l)


## The live picture (0.63.0): the real duelist from the board, drawn by a camera of their own, in place
## of the still. The camera does the framing.
## 0.63.1: the strip no longer slices a hand off. Your picture is wider than its strip: above the slab
## it reaches out over the table (a hand held out to the side is whole), and only behind the slab's
## own text does it end at the strip, softly. Every outer edge fades instead of cutting.
var live := false
const LIVE_EXTRA := 80.0      # how far your live picture reaches past its strip on each side

const LIVE_SHADER := """
shader_type canvas_item;
uniform float cut_x = 2.0;      // below cut_y the picture ends here (UV); 2 = it does not
uniform float cut_y = 0.0;
uniform float soft_l = 0.0;
uniform float soft_r = 0.0;
uniform float soft_t = 0.0;
uniform float soft_b = 0.0;
void fragment() {
	float a = 1.0;
	float below = smoothstep(cut_y - 0.004, cut_y + 0.004, UV.y);
	a *= 1.0 - below * smoothstep(cut_x - 0.05, cut_x, UV.x);
	if (soft_l > 0.0) { a *= smoothstep(0.0, soft_l, UV.x); }
	if (soft_r > 0.0) { a *= 1.0 - smoothstep(1.0 - soft_r, 1.0, UV.x) * (1.0 - below); }
	if (soft_t > 0.0) { a *= smoothstep(0.0, soft_t, UV.y); }
	if (soft_b > 0.0) { a *= 1.0 - smoothstep(1.0 - soft_b, 1.0, UV.y); }
	COLOR.a *= a;
}
"""

func live_size() -> Vector2i:
	var clip := portrait.get_parent() as Control
	var w := clip.size.x + ((wide + DUO_FADE) if duo else 0.0)
	return Vector2i(int(w) * 2, int(clip.size.y) * 2)


## (0.99.0) Tag Duels: the corner holds both duelists of the team, side by side, drawn the same way:
## the one in play where they always stand, a step ahead, their partner right beside them. Both
## corners grow wider for the two of them (the name and the numbers move over: yours to the right,
## theirs to the left). The corner's camera films the two together.
var duo := false
var wide := 0.0           # how much wider the slab is for the second duelist
const DUO_W := 200.0      # the room the partner takes beside the duelist in play (arms included)
const DUO_IN := 26.0      # the two stand this much further in from the screen's edge, so no arm is cut by it
const DUO_FADE := 30.0    # theirs: the picture's soft left edge, past the partner

func set_duo(on: bool) -> void:
	if duo == on:
		return
	duo = on
	wide = DUO_W if on else 0.0
	_lay()


## How far off the middle of the live picture the duelist in play stands, as a part of its height
## (the camera aims that much to the partner's side).
func live_pan() -> float:
	if not duo:
		return 0.0
	var clip := portrait.get_parent() as Control
	return ((wide + DUO_FADE) * 0.5 - DUO_IN) / clip.size.y


func go_live(tex: Texture2D) -> void:
	var clip := portrait.get_parent() as Control
	live = true
	portrait.texture = tex
	var sh := Shader.new()
	sh.code = LIVE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	# (both corners the same: the picture fills the duelists' strip, two wide in a Tag Duel, the partner
	# on the side away from the screen's edge; its far side and its foot fade softly)
	if duo:
		clip.clip_contents = false
	portrait.size = Vector2(clip.size.x + ((wide + DUO_FADE) if duo else 0.0), clip.size.y)
	portrait.position = Vector2(0.0 if side == 0 else (-(wide + DUO_FADE) if duo else 0.0), 0)
	mat.set_shader_parameter("soft_l", 0.05)
	mat.set_shader_parameter("soft_r", 0.05)
	mat.set_shader_parameter("soft_t", 0.04)
	if mate != null:
		mate.visible = not duo      # (the partner is in the live picture now: no still of them)
	portrait.material = mat
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.set_meta("home_x", portrait.position.x)
	portrait.pivot_offset = portrait.size / 2.0


# ------------------------------------------------------------------ Tag Duels (0.99.0)
## The team's two duelists share the corner: the one in play in front, their partner a step behind
## them, smaller and in shade, with their name and what they hold. When the team tags they trade
## places: the one behind steps forward into the light as the other one falls back.
var mate: TextureRect
var mate_box: Control
var mate_tag: Label
var mate_name: Label
var mate_counts: Label
var _mate_home := Vector2.ZERO
var _mate_tw: Tween
const MATE_SIZES := [Vector2(292, 365), Vector2(292, 365)]      # (yours stands in the open: a little larger)
const MATE_SHADES := [Color(0.7, 0.75, 0.92), Color(0.6, 0.64, 0.8)]
const MATE_SHADER := """
shader_type canvas_item;
uniform float soft_l = 0.0;
uniform float soft_r = 0.0;
uniform float soft_b = 0.0;
void fragment() {
	float a = 1.0;
	if (soft_l > 0.0) { a *= smoothstep(0.0, soft_l, UV.x); }
	if (soft_r > 0.0) { a *= 1.0 - smoothstep(1.0 - soft_r, 1.0, UV.x); }
	if (soft_b > 0.0) { a *= 1.0 - smoothstep(1.0 - soft_b, 1.0, UV.y); }
	COLOR.a *= a;
}
"""

func _mate_build() -> void:
	if mate != null:
		return
	mate_box = Control.new()
	mate_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mate = TextureRect.new()
	mate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mate.size = MATE_SIZES[side]
	mate.pivot_offset = mate.size / 2.0
	mate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mate.modulate = MATE_SHADES[side]
	var sh := Shader.new()
	sh.code = MATE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mate.material = mat
	if side == 0:
		# (when the corner is not live: a still of the partner in a strip of their own, beside yours)
		mate_box.clip_contents = true
		mate_box.position = Vector2(STRIP - 40, 0)
		mate_box.size = Vector2(40 + DUO_W, TOP_CH)
		_mate_home = Vector2(-52, -22)
		mat.set_shader_parameter("soft_r", 0.1)
	else:
		mate_box.clip_contents = true
		mate_box.position = Vector2(-DUO_W, 0)
		mate_box.size = Vector2(DUO_W + 40, TOP_CH - 2)
		_mate_home = Vector2(-62, -66)
		mat.set_shader_parameter("soft_l", 0.1)
		mat.set_shader_parameter("soft_b", 0.05)
	mate.position = _mate_home
	mate_box.add_child(mate)
	add_child(mate_box)
	move_child(mate_box, 0)      # (under the duelist in play and under the text)
	# Their name at their feet, just like the one in play.
	mate_name = _foot_name()
	_plate_holder(mate_name, Vector2(STRIP if side == 0 else -DUO_W, TOP_CH - 15), DUO_W)
	mate_tag = UITheme.label("", 12, Color.WHITE)
	mate_tag.visible = false
	add_child(mate_tag)
	mate_counts = UITheme.label("", 13, Color.WHITE)
	mate_counts.visible = false
	add_child(mate_counts)


## The duelist who waits behind the one in play. `swap`: they have just traded places (the one who
## was in front falls back into the shade).
func set_mate(tex: Texture2D, shown_name: String, tag: String, swap := false) -> void:
	_mate_build()
	mate_tag.text = tag
	mate_name.text = shown_name.to_upper()
	mate_name.add_theme_color_override("font_color", Color(0.8, 0.84, 0.94))
	mate.visible = not (duo and live)
	if _mate_tw != null and _mate_tw.is_valid():
		_mate_tw.kill()
	if duo and live:
		# (the two of them trade places in the live picture itself: only the name changes here)
		mate.texture = tex
		if swap and is_inside_tree():
			# (the two names trade places too: each fades out and back in under the right one)
			for l in [mate_name, name_label]:
				(l as Label).modulate.a = 0.0
			_mate_tw = create_tween().set_parallel(true)
			_mate_tw.tween_property(mate_name, "modulate:a", 1.0, 0.3).set_delay(0.3)
			_mate_tw.tween_property(name_label, "modulate:a", 1.0, 0.3).set_delay(0.3)
		return
	if not swap or not is_inside_tree():
		mate.texture = tex
		mate.position = _mate_home
		mate.scale = Vector2.ONE
		mate.modulate = MATE_SHADES[side]
		return
	# The one behind steps forward into the light and is gone into the front picture; then the
	# one who was in front comes back out of it, into the shade.
	var front := _mate_home + (Vector2(-96, 34) if side == 0 else Vector2(92, 30))
	_mate_tw = create_tween()
	_mate_tw.tween_property(mate, "position", front, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_mate_tw.parallel().tween_property(mate, "scale", Vector2(1.16, 1.16), 0.22)
	_mate_tw.parallel().tween_property(mate, "modulate", Color(1.15, 1.15, 1.15, 0.0), 0.22)
	_mate_tw.tween_callback(func(): mate.texture = tex)
	_mate_tw.tween_property(mate, "position", _mate_home, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_mate_tw.parallel().tween_property(mate, "scale", Vector2.ONE, 0.34)
	_mate_tw.parallel().tween_property(mate, "modulate", MATE_SHADES[side], 0.34)


func side_color() -> Color:
	return Comic.BLUE if side == 0 else Comic.RED


## The duelist whose turn it is gets a bright edge and a small TURN tab.
func set_active(on: bool) -> void:
	_active = on
	queue_redraw()
	_plate.queue_redraw()


func _process(delta: float) -> void:
	if _active:
		_pulse += delta
		_plate.queue_redraw()
	# The bar goes from green to yellow to red as the Life Points drop.
	var f := clampf(lp_bar.size.x / BAR_W, 0.0, 1.0)
	lp_bar.color = Comic.RED.lerp(Comic.YELLOW, clampf(f * 2.0, 0, 1)) if f < 0.5 else Comic.YELLOW.lerp(Comic.GREEN, clampf(f * 2.0 - 1.0, 0, 1))


func _shape() -> PackedVector2Array:
	# The Life Points plate: a bar with pointed ends, under the duelists (who stand in the open over it).
	var y0 := TOP_CH
	var h := LP_H
	var x0 := 0.0 if side == 0 else -wide
	var x1 := STRIP + wide if side == 0 else STRIP
	return PackedVector2Array([Vector2(x0 + 24, y0), Vector2(x1 - 24, y0), Vector2(x1 + 4, y0 + h * 0.5), Vector2(x1 - 16, y0 + h),
			Vector2(x0 + 16, y0 + h), Vector2(x0 - 4, y0 + h * 0.5)])


## Behind the duelists: only a soft glow of the team's color, so they read on any field.
func _draw() -> void:
	var col := side_color()
	var x0 := 0.0 if side == 0 else -wide
	var x1 := STRIP + wide if side == 0 else STRIP
	var c := Vector2((x0 + x1) * 0.5, TOP_CH * 0.62)
	var rx := (x1 - x0) * 0.55
	draw_set_transform(c, 0.0, Vector2(1.0, (TOP_CH * 0.6) / rx))
	for i in 8:
		var k := 1.0 - float(i) / 8.0
		draw_circle(Vector2.ZERO, rx * k, Color(col, 0.035 + 0.01 * i))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The plate itself, over the foot of the picture: a dark gradient, a thin gold rim, a line under the
## names, a fine divider before the Life Points; on this side's turn the rim glows and a TURN tab shows.
func _draw_plate() -> void:
	var pts := _shape()
	var y0 := TOP_CH
	var top := Color(0.07, 0.11, 0.24, 0.96) if side == 0 else Color(0.22, 0.06, 0.11, 0.96)
	var bot := Color(0.02, 0.035, 0.09, 0.97) if side == 0 else Color(0.07, 0.02, 0.045, 0.97)
	var cols := PackedColorArray()
	for pt in pts:
		cols.append(top.lerp(bot, clampf((pt.y - y0) / LP_H, 0.0, 1.0)))
	_plate.draw_polygon(pts, cols)
	var x0 := pts[5].x
	var x1 := pts[2].x
	_plate.draw_line(Vector2(x0 + 30, y0 + 16), Vector2(x1 - 30, y0 + 16), Color(1, 1, 1, 0.1), 1.0, true)
	var dx := x1 - 30.0 - 150.0
	if dx > x0 + 120.0:
		_plate.draw_line(Vector2(dx + 6, y0 + 30), Vector2(dx - 4, y0 + 62), Color(1, 1, 1, 0.16), 1.2, true)
	var glow := 0.5 + 0.5 * sin(_pulse * 4.0)
	var rim := PackedVector2Array(pts)
	rim.append(pts[0])
	_plate.draw_polyline(rim, Color(Comic.YELLOW, 0.7 + 0.3 * glow) if _active else Color(0.85, 0.71, 0.36, 0.9), 3.0 if _active else 1.8, true)
	if _active:
		var f := Comic.button_font()
		var word := Loc.t("TURN")
		var tw := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var tab := Comic.quad(Rect2(x1 + 16, y0 + 34, tw + 40, 27) if side == 0 else Rect2(x0 - tw - 56, y0 + 34, tw + 40, 27), 8.0)
		Comic.shape(_plate, tab, Comic.YELLOW, Comic.ORANGE, 0.0, Vector2(0, 2))
		_plate.draw_string(f, tab[3] + Vector2(18, -7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Comic.INK)

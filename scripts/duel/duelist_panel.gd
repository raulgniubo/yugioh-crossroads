class_name DuelistPanel
extends Control
## The corner panel of one duelist: a slanted glass slab edged in their color, the live 3D
## character, and the Life Points. Yours sits bottom left, theirs top right. Everything on it
## stays inside the slab; the turn marker is drawn behind the character, never across it.

const SIZE := Vector2(510, 190)
const BAR_W := 240.0

var side := 0
var portrait: TextureRect
var name_label: Label
var lp_label: Label
var lp_bar: ColorRect
var lp_ghost: ColorRect      # the Life Points just lost: they stay lit for a moment, then drain (0.83.0)
var counts: Label
var fate: Label                   # "★ DESTINY": gold while this duelist still has a Destiny Draw, dim once it is used
var _front: Control
var _active := false
var _pulse := 0.0


func _init(p: int) -> void:
	side = p
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP if p == 1 else Control.MOUSE_FILTER_IGNORE
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if p == 0:
		# Yours leans out a little over the top edge.
		clip.position = Vector2(0, -130)
		clip.size = Vector2(190, SIZE.y + 130)
	else:
		clip.position = Vector2(SIZE.x - 190, 0)
		clip.size = Vector2(190, SIZE.y - 2)
	add_child(clip)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# The picture is framed with room for the tallest hair, so it is shown larger than the
	# strip it sits in and placed so the head lands where the strip is.
	portrait.size = Vector2(316, 395)
	portrait.position = Vector2(-63, -41) if p == 0 else Vector2(-63, -85)
	portrait.set_meta("home_x", portrait.position.x)
	portrait.pivot_offset = portrait.size / 2.0
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(portrait)
	_front = Control.new()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_front)
	var x0 := 198.0 if p == 0 else 78.0
	name_label = Comic.label("", 26, Color.WHITE)
	name_label.position = Vector2(x0, 12)
	name_label.size = Vector2(BAR_W, 32)
	name_label.clip_text = true
	_front.add_child(name_label)
	var tag := UITheme.label("LP", 20, Color(side_color().lightened(0.45), 0.95), UITheme.semi_font())
	tag.position = Vector2(x0, 74)
	_front.add_child(tag)
	fate = UITheme.label("★ " + Loc.t("DESTINY"), 13, Color("ffd76a"), UITheme.semi_font())
	fate.position = Vector2(x0, 50)
	fate.visible = false
	_front.add_child(fate)
	lp_label = UITheme.label("8000", 66, Color.WHITE, Comic.chunky_font())
	lp_label.position = Vector2(x0 + 30, 34)
	lp_label.size = Vector2(BAR_W - 30, 76)
	lp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lp_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	lp_label.add_theme_constant_override("shadow_offset_y", 3)
	_front.add_child(lp_label)
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(1, 1, 1, 0.12)
	bar_bg.position = Vector2(x0, 116)
	bar_bg.size = Vector2(BAR_W, 6)
	_front.add_child(bar_bg)
	lp_ghost = ColorRect.new()
	lp_ghost.color = Color(1.0, 0.96, 0.82, 0.92)
	lp_ghost.size = Vector2(BAR_W, 6)
	bar_bg.add_child(lp_ghost)
	lp_bar = ColorRect.new()
	lp_bar.color = Comic.GREEN
	lp_bar.size = Vector2(BAR_W, 6)
	bar_bg.add_child(lp_bar)
	counts = UITheme.label("", 16, UITheme.TEXT_DIM, UITheme.semi_font())
	counts.position = Vector2(x0, 132)
	counts.size = Vector2(BAR_W + 10, 24)
	counts.clip_text = true
	counts.mouse_filter = Control.MOUSE_FILTER_STOP
	counts.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_front.add_child(counts)
	set_process(true)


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
	var w := clip.size.x
	if side == 0:
		w += LIVE_EXTRA + _live_right()
	elif duo:
		w += wide + DUO_FADE
	return Vector2i(int(w) * 2, int(clip.size.y) * 2)


## (0.99.0) Tag Duels: the corner holds both duelists of the team, side by side, drawn the same way:
## the one in play where they always stand, a step ahead, their partner right beside them. Both
## corners grow wider for the two of them (the name and the numbers move over: yours to the right,
## theirs to the left). The corner's camera films the two together.
var duo := false
var wide := 0.0           # how much wider the slab is for the second duelist
const DUO_W := 178.0      # the room the partner takes beside the duelist in play (arms included)
const DUO_IN := 26.0      # the two stand this much further in from the screen's edge, so no arm is cut by it
const DUO_FADE := 30.0    # theirs: the picture's soft left edge, past the partner

func set_duo(on: bool) -> void:
	if duo == on:
		return
	duo = on
	wide = DUO_W if on else 0.0
	_front.offset_left = wide if side == 0 else -wide
	_front.offset_right = wide if side == 0 else -wide
	# (Tag: no Deck / hand / Graveyard numbers in the corners; the table and the hand show them,
	# and the room goes to the two duelists)
	counts.visible = not on
	if mate_counts != null:
		mate_counts.visible = not on
	queue_redraw()


## How far past its strip your live picture reaches on the right.
func _live_right() -> float:
	return (wide + 56.0) if duo else LIVE_EXTRA


## How far off the middle of the live picture the duelist in play stands, as a part of its height
## (the camera aims that much to the partner's side).
func live_pan() -> float:
	if not duo:
		return 0.0
	var clip := portrait.get_parent() as Control
	return (((_live_right() - LIVE_EXTRA) * 0.5 if side == 0 else (wide + DUO_FADE) * 0.5) - DUO_IN) / clip.size.y


func go_live(tex: Texture2D) -> void:
	var clip := portrait.get_parent() as Control
	live = true
	portrait.texture = tex
	var sh := Shader.new()
	sh.code = LIVE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	if side == 0:
		clip.clip_contents = false
		portrait.size = Vector2(clip.size.x + LIVE_EXTRA + _live_right(), clip.size.y)
		portrait.position = Vector2(-LIVE_EXTRA, 0)
		# (below the slab's top edge the picture ends where the duelists' strip does: two wide in a Tag Duel)
		mat.set_shader_parameter("cut_x", (LIVE_EXTRA + clip.size.x + wide) / portrait.size.x)
		mat.set_shader_parameter("cut_y", -clip.position.y / clip.size.y)
		mat.set_shader_parameter("soft_r", 0.06 if duo else 0.08)
		mat.set_shader_parameter("soft_t", 0.035)
	else:
		if duo:
			clip.clip_contents = false      # (the picture is as tall as the slab: only its left side reaches out, and fades)
		portrait.size = Vector2(clip.size.x + ((wide + DUO_FADE) if duo else 0.0), clip.size.y)
		portrait.position = Vector2(-(wide + DUO_FADE) if duo else 0.0, 0)
		mat.set_shader_parameter("soft_l", 0.07 if duo else 0.10)
		mat.set_shader_parameter("soft_b", 0.05)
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
		mate_box.position = Vector2(150, -130)
		mate_box.size = Vector2(40 + DUO_W, SIZE.y + 130)
		_mate_home = Vector2(-52, -22)
		mat.set_shader_parameter("soft_r", 0.1)
	else:
		# (theirs, when not live: a still of the partner in a strip of their own, left of theirs)
		mate_box.clip_contents = true
		mate_box.position = Vector2(SIZE.x - 190 - DUO_W, 0)
		mate_box.size = Vector2(DUO_W + 40, SIZE.y - 2)
		_mate_home = Vector2(-62, -66)
		mat.set_shader_parameter("soft_l", 0.1)
		mat.set_shader_parameter("soft_b", 0.05)
	mate.position = _mate_home
	mate_box.add_child(mate)
	add_child(mate_box)
	move_child(mate_box, 0)      # (under the duelist in play and under the text)
	var col := side_color()
	var cap := Control.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.position = Vector2(208, SIZE.y - 38) if side == 0 else Vector2(SIZE.x - 190 - DUO_W + 6, SIZE.y - 40)      # (at the foot of the partner's strip: their tag and name)
	add_child(cap)
	mate_tag = UITheme.label("", 12, col.lightened(0.55), UITheme.semi_font())
	mate_name = Comic.label("", 15, Color.WHITE)
	mate_counts = UITheme.label("", 13, Color(0.86, 0.9, 1.0), UITheme.semi_font())
	mate_counts.visible = not duo
	var y := 0.0
	for l in [mate_tag, mate_name, mate_counts]:
		(l as Label).position = Vector2(0, y)
		(l as Label).size = Vector2(DUO_W - 18.0, 20)
		(l as Label).clip_text = true
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		(l as Label).add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08, 0.95))
		(l as Label).add_theme_constant_override("outline_size", 6)
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.add_child(l)
		y += 14.0 if l == mate_tag else 18.0


## The duelist who waits behind the one in play. `swap`: they have just traded places (the one who
## was in front falls back into the shade).
func set_mate(tex: Texture2D, shown_name: String, tag: String, swap := false) -> void:
	_mate_build()
	mate_tag.text = tag
	mate_name.text = shown_name.to_upper()
	mate.visible = not (duo and live)
	if _mate_tw != null and _mate_tw.is_valid():
		_mate_tw.kill()
	if duo and live:
		# (the two of them trade places in the live picture itself: only the name changes here)
		mate.texture = tex
		if swap and is_inside_tree():
			var cap := mate_name.get_parent() as Control
			cap.modulate.a = 0.0
			_mate_tw = create_tween()
			_mate_tw.tween_interval(0.3)
			_mate_tw.tween_property(cap, "modulate:a", 1.0, 0.25)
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


func _process(delta: float) -> void:
	if _active:
		_pulse += delta
		queue_redraw()
	# The bar goes from green to yellow to red as the Life Points drop.
	var f := clampf(lp_bar.size.x / BAR_W, 0.0, 1.0)
	lp_bar.color = Comic.RED.lerp(Comic.YELLOW, clampf(f * 2.0, 0, 1)) if f < 0.5 else Comic.YELLOW.lerp(Comic.GREEN, clampf(f * 2.0 - 1.0, 0, 1))


func _shape() -> PackedVector2Array:
	var w := SIZE.x + (wide if side == 0 else 0.0)
	var h := SIZE.y
	if side == 0:
		# Bottom left: the free (right) edge leans out toward the bottom, so every row fits.
		return PackedVector2Array([Vector2(-4, 0), Vector2(w - 60, 0), Vector2(w, h + 4), Vector2(-4, h + 4)])
	w = SIZE.x
	return PackedVector2Array([Vector2(60 - wide, -4), Vector2(w + 4, -4), Vector2(w + 4, h), Vector2(-wide, h)])


## Everything here is drawn under the character and the text.
func _draw() -> void:
	var col := side_color()
	var pts := _shape()
	Comic.shape(self, pts, Color(0.05, 0.075, 0.16, 0.94), Color(0.025, 0.04, 0.09, 0.96), 0.0, Vector2(0, -4 if side == 0 else 4))
	# Their color washes in from the character's side.
	var wash := PackedVector2Array([pts[0], Vector2(pts[0].x + 300, pts[0].y), Vector2(pts[3].x + 230, pts[3].y), pts[3]]) if side == 0 \
			else PackedVector2Array([Vector2(pts[1].x - 300, pts[1].y), pts[1], pts[2], Vector2(pts[2].x - 230, pts[2].y)])
	var c_in := Color(col, 0.55)
	var c_out := Color(col, 0.0)
	draw_polygon(wash, PackedColorArray([c_in, c_out, c_out, c_in]) if side == 0 else PackedColorArray([c_out, c_in, c_in, c_out]))
	# The free slanted edge carries the side's color; it brightens on that duelist's turn.
	var e0 := pts[1] if side == 0 else pts[0]
	var e1 := pts[2] if side == 0 else pts[3]
	var glow := 0.5 + 0.5 * sin(_pulse * 4.0)
	draw_polyline(PackedVector2Array([e0, e1]), Color(Comic.YELLOW, 0.75 + 0.25 * glow) if _active else Color(col.lightened(0.3), 0.9), 4.0 if _active else 3.0, true)
	var top0 := pts[0] if side == 0 else pts[3]
	var top1 := pts[1] if side == 0 else pts[2]
	draw_polyline(PackedVector2Array([top0, top1]), Color(1, 1, 1, 0.18), 1.5, true)
	if _active:
		# The TURN tab sits on the free edge, clear of the character and the numbers.
		var f := Comic.button_font()
		var word := Loc.t("TURN")
		var tw := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var tab := Comic.quad(Rect2(SIZE.x + wide - 168 - tw, -30, tw + 44, 28) if side == 0 else Rect2(84 - wide, SIZE.y + 2, tw + 44, 28), 8.0)
		Comic.shape(self, tab, Comic.YELLOW, Comic.ORANGE, 0.0, Vector2(0, 2))
		draw_string(f, tab[3] + Vector2(20, -7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Comic.INK)

class_name HomeLineup
extends Control
## (0.99.0) The four duelists of the home screen, standing head to toe on the plaza (one from each
## series, changing now and then), each with a name plate at their feet. They are the same standing
## pictures the Free Duel screen uses: live on a computer; on a phone or a light machine each is
## drawn once and held, and they change half as often.

const N := 4
const ERAS := ["Duel Monsters", "GX", "5D's", "ZEXAL"]
var _slots: Array = []       # {key, next, tex, tag, pool, at, cx}
var _feet := 900.0
var _ppm := 265.0
var _top := 0.0      # nobody's picture reaches above this line (the Continue card's lower edge)
var _turn := 0
var paused := Callable()      # true while nobody can see them (a panel is over the menu)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func still() -> bool:
	return Device.mobile() or Settings.device_lite()


## A round soft patch of `col`: as strong as `alphas` at the stops `at` (0 its middle, 1 its edge).
static func _soft(col: Color, alphas: Array, at: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(at)
	var cols := PackedColorArray()
	for a in alphas:
		cols.append(Color(col, float(a)))
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## `centers`: where each of the four stands (x); `feet`: the line their feet are on; `ppm`: pixels to the metre.
func setup(centers: Array, feet: float, ppm: float, top := 0.0) -> void:
	_feet = feet
	_ppm = ppm
	_top = top
	var pools: Array = [[], [], [], []]
	var spare: Array = []
	for key in Characters.ORDER:
		if not Avatars.has_avatar(str(key)):
			continue
		var era := ERAS.find(str(Characters.get_char(str(key)).get("era", "")))
		if era >= 0:
			(pools[era] as Array).append(str(key))
		else:
			spare.append(str(key))
	for pool in pools:
		(pool as Array).shuffle()
		if (pool as Array).is_empty():
			(pool as Array).append_array(spare if not spare.is_empty() else Characters.ORDER.slice(0, 1))
	# (0.99.0, Raul: "something very subtle behind them, so they do not blend with the picture".)
	# A faint dusk haze behind the row, widest and deepest at its middle, and a soft shadow where
	# each of them stands: they read as standing on the plaza, in front of it, and nothing more.
	var haze := TextureRect.new()
	haze.texture = _soft(Color(0.02, 0.03, 0.09), [0.34, 0.26, 0.0], [0.0, 0.55, 1.0])
	haze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	haze.stretch_mode = TextureRect.STRETCH_SCALE
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x0 := float(centers[0]) - 300.0
	var x1 := float(centers[centers.size() - 1]) + 300.0
	haze.position = Vector2(x0, feet - 560.0)
	haze.size = Vector2(x1 - x0, 700.0)
	add_child(haze)
	for cx in centers:
		var sh := TextureRect.new()
		sh.texture = _soft(Color(0.0, 0.0, 0.02), [0.6, 0.3, 0.0], [0.0, 0.5, 1.0])
		sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sh.stretch_mode = TextureRect.STRETCH_SCALE
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.size = Vector2(250.0, 46.0)
		sh.position = Vector2(float(cx) - 125.0, feet - 30.0)
		add_child(sh)
	for i in N:
		var tex := TextureRect.new()
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.modulate.a = 0.0
		add_child(tex)
		var tag := Control.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = Vector2(float(centers[i]), feet - 16.0)
		tag.modulate.a = 0.0
		tag.draw.connect(_draw_tag.bind(tag))
		tag.z_index = 1
		add_child(tag)
		_slots.append({"key": "", "next": str((pools[i] as Array)[0]), "tex": tex, "tag": tag, "pool": pools[i], "at": 0, "cx": float(centers[i]), "busy": false})
	var first: Array = []
	for s in _slots:
		first.append(str(s["next"]))
	Avatars.read_ahead(first)
	_keep()
	var t := Timer.new()
	t.wait_time = 8.0 if still() else 4.2
	t.autostart = true
	t.timeout.connect(_step)
	add_child(t)


func _exit_tree() -> void:
	Avatars.full_keep([], "home")


func _keep() -> void:
	var keys: Array = []
	for s in _slots:
		for k in [str(s["key"]), str(s["next"])]:
			if k != "":
				keys.append(k)
	Avatars.full_keep(keys, "home")


## Somebody new steps in, one slot at a time (a series with one duelist keeps the one it has).
func _step() -> void:
	if (paused.is_valid() and paused.call()) or not is_visible_in_tree():
		return
	for tries in N:
		var s: Dictionary = _slots[[1, 3, 2, 0][_turn % N]]
		_turn += 1
		var pool: Array = s["pool"]
		if pool.size() < 2 or str(s["next"]) != "" or bool(s["busy"]):
			continue
		s["at"] = (int(s["at"]) + 1) % pool.size()
		s["next"] = str(pool[int(s["at"])])
		_keep()
		break


func _process(_d: float) -> void:
	for s in _slots:
		var nk := str(s["next"])
		if nk == "" or bool(s["busy"]):
			continue
		# Their picture comes when the model has been read (on a worker thread) and framed.
		var t := Avatars.full_body(nk)
		if t == null or Avatars.full_view(nk) <= 0.0:
			continue
		_bring(s, nk, t)
		break      # (one a frame)


func _bring(s: Dictionary, key: String, t: Texture2D) -> void:
	s["busy"] = true
	s["next"] = ""
	var tex: TextureRect = s["tex"]
	var tag: Control = s["tag"]
	var d := Characters.get_char(key)
	var tw := create_tween()
	if str(s["key"]) != "":
		tw.set_parallel()
		tw.tween_property(tex, "modulate:a", 0.0, 0.3)
		tw.tween_property(tag, "modulate:a", 0.0, 0.2)
		tw.set_parallel(false)
	tw.tween_callback(func():
		s["key"] = key
		tex.texture = t
		# (a tall duelist is drawn a little smaller, so that his head never goes behind the card above;
		# the top tenth of every picture is air over the head)
		var h := minf(Avatars.full_view(key) * _ppm, (_feet - _top) / 0.9) if _top > 0.0 else Avatars.full_view(key) * _ppm
		var fs := Avatars.full_size()
		var w := h * float(fs.x) / float(fs.y)
		tex.size = Vector2(w, h)
		tex.position = Vector2(float(s["cx"]) - w / 2.0, _feet - h)
		tag.set_meta("name", str(d.get("short", key)).to_upper())
		tag.queue_redraw()
		_keep())
	tw.set_parallel()
	tw.tween_property(tex, "modulate:a", 1.0, 0.4)
	tw.tween_property(tag, "modulate:a", 1.0, 0.3).set_delay(0.15)
	tw.set_parallel(false)
	tw.tween_callback(func():
		s["busy"] = false
		if still():
			# (a phone: the picture is drawn, and held; no more frames are spent on it)
			get_tree().create_timer(0.6).timeout.connect(func(): Avatars.full_still(key)))


## A dark leaning plate with a gold edge, the name in white.
func _draw_tag(c: Control) -> void:
	if not c.has_meta("name"):
		return
	var nm := str(c.get_meta("name"))
	var f := Comic.chunky_font()
	var size := 30
	var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 60.0
	var r := Rect2(-w / 2.0, 0, w, 42)
	var pts := Comic.quad(r, 12.0)
	c.draw_colored_polygon(pts, Color(0.03, 0.04, 0.09, 0.94))
	var edge := PackedVector2Array(pts)
	edge.append(pts[0])
	c.draw_polyline(edge, Color("e0b85a"), 2.0, true)
	c.draw_string_outline(f, Vector2(r.position.x + 30, 31), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.6))
	c.draw_string(f, Vector2(r.position.x + 30, 31), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

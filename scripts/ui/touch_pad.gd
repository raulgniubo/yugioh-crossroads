class_name TouchPad
extends CanvasLayer
## (0.96.0) Playing with your fingers on a phone or a tablet.
##
## The game already plays fully with a keyboard and a controller; this layer only turns fingers
## into what those send, so every screen keeps its own rules:
##   - in the worlds: a stick where the left thumb lands (pushed to the edge it runs), dragging on
##     the right turns the camera, two fingers there zoom, and buttons that press the keys the
##     game knows (Enter to talk or jump, M map, G travel, J quests, B decks, L Lumen, Esc menu);
##   - on the Turbo highway: steering on the left, the pedals and the slide and turbo on the right
##     (the throttle is held for you unless you ask otherwise);
##   - in a story scene: a Skip button;
##   - everywhere: a tap is a click (Godot's own touch-as-mouse), and holding a finger still for
##     a moment is a right click (the duel's phase menu) and shows the help text of what is under it.
## Only made on a phone or a tablet (Router). It hides the moment a real controller is used.

const STICK_R := 120.0         # how far the stick reaches, in the UI's units
const HOLD_SECS := 0.45        # a finger held this long without moving is a long press
const HOLD_SLOP := 14.0
const RUN_AT := 0.93

var mode := ""                 # "walk", "ride", "cut" or ""

var _stick_finger := -1
var _stick_base := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look: Dictionary = {}     # finger -> last position (right side of the screen, in the worlds)
var _pinch := 0.0
var _buttons: Array = []       # {rect, key, hold, label, glyph, modes, down, finger, show}
var _mouse_claimed := false
var _long := {}                # finger -> {at, t, fired}
var _keys_down := {}           # keycode -> true (held by this layer)
var _draw: Control
var _tip: Label
var _tip_t := 0.0
var _kb_shift := 0.0
var _slow := 0.0               # seconds in a row below the frame rate the level is for
var _stepped_down := false
var _scroll := {}              # finger -> {box (ScrollContainer), at, last, on}: dragging a list
const SCROLL_SLOP := 22.0      # a finger that moves this far in a list scrolls it instead of tapping


## Fingers are what is being used (a phone or a tablet, no controller in use).
## (0.96.0) A full-screen menu (Settings, decks, the album...) is open: the stick and the buttons
## step aside. Asked of the screen itself every frame, so no flag can leave them showing over one.
static func menu_up() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	for c in tree.get_nodes_in_group("side_panels"):
		if c is Control and (c as Control).is_visible_in_tree():
			return true
	return false


static func touching() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root.get_node_or_null("/root/Router/TouchPad") == null:
		return false
	return not Pad.connected


func _init() -> void:
	name = "TouchPad"
	layer = 64
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_draw = Control.new()
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)
	_tip = Label.new()
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_font_size_override("font_size", 22)
	_tip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_tip.add_theme_constant_override("outline_size", 8)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(520, 0)
	add_child(_tip)
	_make_buttons()


func _make_buttons() -> void:
	# Places are in the UI's units on a 1920x1080 screen (the UI stretches to any shape); a
	# negative x counts from the right edge, a negative y from the bottom.
	var b := func(at: Vector2, r: float, key: Key, label: String, modes: Array, hold := false, glyph := ""):
		_buttons.append({"at": at, "r": r, "key": key, "hold": hold, "label": label, "glyph": glyph,
			"modes": modes, "down": false, "finger": -1, "show": true})
	# The worlds (the world's own buttons along the top already open the map, worlds, card shop,
	# quests and decks: only what has no button there)
	# (0.96.1) Talk and Jump apart (Raul: talking many times, he jumped without meaning to). Jump
	# sends a key no keyboard has, so it only ever jumps, even next to somebody.
	b.call(Vector2(-200, -200), 96.0, KEY_E, "Talk", ["walk"], false, "")
	b.call(Vector2(-330, -310), 38.0, KEY_F13, "Jump", ["walk"], false, "↑")      # (small: the game hardly needs a jump)
	b.call(Vector2(-380, -110), 50.0, KEY_ESCAPE, "Menu", ["walk"], false, "≡")
	b.call(Vector2(-110, -390), 50.0, KEY_L, "Lumen", ["walk"], false, "✦")
	# The highway
	b.call(Vector2(-150, -170), 84.0, KEY_W, "Throttle", ["ride"], true, "▲")
	b.call(Vector2(-330, -110), 70.0, KEY_S, "Brake", ["ride"], true, "▼")
	b.call(Vector2(-300, -300), 66.0, KEY_SPACE, "Slide", ["ride"], true, "⟲")
	b.call(Vector2(-130, -380), 62.0, KEY_SHIFT, "Turbo", ["ride"], true, "»")
	b.call(Vector2(-470, -250), 58.0, KEY_E, "Duel", ["ride"], false, "⚔")
	b.call(Vector2(-560, -110), 44.0, KEY_R, "Events", ["ride"], false, "☰")
	b.call(Vector2(-660, -110), 44.0, KEY_T, "Garage", ["ride"], false, "⚙")
	b.call(Vector2(-760, -110), 44.0, KEY_ESCAPE, "Menu", ["ride"], false, "≡")
	b.call(Vector2(-860, -110), 44.0, KEY_G, "Grand Prix", ["ride"], false, "★")      # (0.97.1: there was no way to enter it by touch)
	# A story scene
	b.call(Vector2(-110, 110), 52.0, KEY_TAB, "Skip", ["cut"], false, "»»")


# ------------------------------------------------------------------ which screen we are on

func _mode_now() -> String:
	if Pad.connected:
		return ""           # a real controller is in use: it does everything
	var sc := get_tree().current_scene
	if sc == null:
		return ""
	if "story" in sc and sc.story != null and "_cut" in sc.story and bool(sc.story._cut):
		return "cut"
	if not Pad.walk_mode or Pad.overlay or menu_up():
		return ""
	if sc.has_method("_panel_open_now") and bool(sc._panel_open_now()):
		return ""      # (a world's own menus: pause, map, a talk; asked of the world itself, not of a flag)
	if sc.get_script() != null and str(sc.get_script().resource_path).ends_with("turbo_ride.gd"):
		return "ride"
	if "_talking" in sc and bool(sc._talking):
		return ""
	return "walk"


func _process(delta: float) -> void:
	var m := _mode_now()
	if m != mode:
		_set_mode(m)
	for bt in _buttons:
		bt["show"] = mode in bt["modes"] and _wanted(bt)
	if mode == "ride":
		# Held for you, unless you brake (Settings: off to hold it yourself).
		var brake := _keys_down.has(KEY_S)
		var want := Settings.auto_throttle and not brake
		var finger_on := false
		for bt in _buttons:
			if bt["key"] == KEY_W and bt["down"]:
				finger_on = true
		_key(KEY_W, want or finger_on)
	# Long presses
	for f in _long.keys():
		var lp: Dictionary = _long[f]
		lp["t"] = float(lp["t"]) + delta
		if not bool(lp["fired"]) and float(lp["t"]) >= HOLD_SECS:
			lp["fired"] = true
			_long_press(lp["at"])
	if _tip.visible:
		_tip_t -= delta
		if _tip_t <= 0.0:
			_tip.visible = false
	_keyboard_room()
	_draw.queue_redraw()


## A device that cannot keep up on its level (in the worlds or on the highway, for 20 seconds in a
## row well under the frame rate it is set for) goes one level down, once, and says so.
## (0.96.0) No automatic step down of the graphics level: the level the player picks stays
## (Raul: "no me cambies nada solo"). The F3 counter shows the speed; Settings changes the level.
func _wanted(bt: Dictionary) -> bool:
	match int(bt["key"]):
		KEY_G, KEY_J:
			return not Campus.on
	return true


func _set_mode(m: String) -> void:
	# Whatever this layer was holding is let go when the screen changes.
	for k in _keys_down.keys():
		_key(k, false)
	for bt in _buttons:
		bt["down"] = false
		bt["finger"] = -1
	_stick_finger = -1
	_look.clear()
	_set_stick(Vector2.ZERO)
	mode = m


# ------------------------------------------------------------------ fingers

## (0.97.1) One tap, one click. On the S22 a switch in Settings made its sound but stayed as it
## was: the tap came in as two presses, so it went on and straight back off. A second press of the
## left button that comes within a blink of the first, on the same spot, is the same tap and is
## dropped (with its release). A real double tap is slower than that.
const SAME_TAP_MS := 110
const SAME_TAP_PX := 48.0
var _last_press_t := -100000
var _last_press_at := Vector2(-9999, -9999)
var _drop_release := false
var _taps_logged := 0


func _same_tap(event: InputEventMouseButton) -> bool:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not event.pressed:
		if _drop_release:
			_drop_release = false
			return true
		return false
	var now := Time.get_ticks_msec()
	var twice := now - _last_press_t < SAME_TAP_MS and event.position.distance_to(_last_press_at) < SAME_TAP_PX
	if _taps_logged < 16:
		_taps_logged += 1
		StartLog._line("tap %d at %.2f s: device %d, at %s, double %s%s" % [_taps_logged, now / 1000.0, event.device,
				str(event.position.round()), str(event.double_click), "  (the same tap again: dropped)" if twice else ""])
	if twice:
		_drop_release = true
		return true
	_last_press_t = now
	_last_press_at = event.position
	return false


## (0.97.3) The last few presses of any kind, for the log when a switch changes twice in one tap:
## which events came, from which device, so the cause can be seen.
static var recent: Array = []


static func recent_text() -> String:
	return " / ".join(recent)


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction) and event.is_pressed():
		recent.append("%.2fs %s dev %d%s" % [Time.get_ticks_msec() / 1000.0, event.get_class().trim_prefix("InputEvent"), event.device,
				(" at " + str((event as InputEventMouseButton).position.round())) if event is InputEventMouseButton else (" at " + str((event as InputEventScreenTouch).position.round()) + (" double" if (event as InputEventScreenTouch).double_tap else "")) if event is InputEventScreenTouch else ""])
		if recent.size() > 8:
			recent.pop_front()
	if event is InputEventMouseButton and _same_tap(event):
		get_viewport().set_input_as_handled()
		return
	# The click Godot makes from the first finger comes before the finger itself: claimed here
	# when it lands on the stick or a button, so it never reaches what is under them.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_claimed = mode != "" and (_button_at(event.position) >= 0 or _in_stick_zone(event.position))
		if _mouse_claimed:
			get_viewport().set_input_as_handled()
			if not event.pressed:
				_mouse_claimed = false
		return
	if event is InputEventMouseMotion and event.device == InputEvent.DEVICE_ID_EMULATION and _mouse_claimed:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		_drag(event)


func _touch(e: InputEventScreenTouch) -> void:
	var p := _ui(e.position)
	if e.pressed:
		_long[e.index] = {"at": e.position, "t": 0.0, "fired": false}
		if mode == "":
			# (0.96.0) A list under the finger (characters, cards, settings): a drag scrolls it.
			var box := _scroll_box_at()
			if box != null:
				_scroll[e.index] = {"box": box, "at": e.position, "last": e.position, "on": false}
			return
		var bi := _button_at(e.position)
		if bi >= 0:
			var bt: Dictionary = _buttons[bi]
			bt["down"] = true
			bt["finger"] = e.index
			_long.erase(e.index)
			if bt["hold"]:
				_key(bt["key"], true)
			else:
				_tap(bt["key"])
			get_viewport().set_input_as_handled()
			return
		if _in_stick_zone(e.position) and _stick_finger < 0:
			_stick_finger = e.index
			_stick_base = p
			_stick_at = p
			_long.erase(e.index)
			get_viewport().set_input_as_handled()
			return
		if mode == "walk":
			_look[e.index] = p
			if _look.size() == 2:
				_pinch = _pinch_now()
		return
	# Up
	var lp: Dictionary = _long.get(e.index, {})
	_long.erase(e.index)
	var was_scroll: Dictionary = _scroll.get(e.index, {})
	_scroll.erase(e.index)
	if not was_scroll.is_empty() and bool(was_scroll["on"]):
		return      # it was a scroll, not a tap
	if mode == "" and not lp.is_empty() and not bool(lp["fired"]):
		_tap_talk()
	if not lp.is_empty() and bool(lp["fired"]):
		# The finger that made a long press must not also click when it comes up.
		pass
	for bt in _buttons:
		if bt["finger"] == e.index:
			bt["down"] = false
			bt["finger"] = -1
			if bt["hold"]:
				_key(bt["key"], false)
			get_viewport().set_input_as_handled()
	if e.index == _stick_finger:
		_stick_finger = -1
		_set_stick(Vector2.ZERO)
		get_viewport().set_input_as_handled()
	_look.erase(e.index)


func _drag(e: InputEventScreenDrag) -> void:
	var p := _ui(e.position)
	if _long.has(e.index) and (e.position - (_long[e.index]["at"] as Vector2)).length() > HOLD_SLOP:
		_long.erase(e.index)
	if _scroll.has(e.index):
		_scroll_drag(e)
		return
	if e.index == _stick_finger:
		_stick_at = p
		var v := (_stick_at - _stick_base) / STICK_R
		if v.length() > 1.0:
			# The stick follows a thumb that slides past its edge.
			_stick_base = _stick_at - v.normalized() * STICK_R
			v = v.normalized()
		_set_stick(v)
		get_viewport().set_input_as_handled()
		return
	if _look.has(e.index):
		if _look.size() >= 2:
			_look[e.index] = p
			var d := _pinch_now()
			var step := d - _pinch
			if absf(step) > 26.0:
				_wheel(step > 0.0, e.position)
				_pinch = d
			return
		var rel := p - (_look[e.index] as Vector2)
		_look[e.index] = p
		Pad.add_look(rel)


func _pinch_now() -> float:
	var pts: Array = _look.values()
	return (pts[0] as Vector2).distance_to(pts[1] as Vector2) if pts.size() >= 2 else 0.0


func _set_stick(v: Vector2) -> void:
	Pad.touch_axes[JOY_AXIS_LEFT_X] = v.x
	Pad.touch_axes[JOY_AXIS_LEFT_Y] = v.y if mode == "walk" else 0.0
	if mode == "walk":
		_key(KEY_SHIFT, v.length() >= RUN_AT)


# ------------------------------------------------------------------ what a finger sends

func _key(k: Key, down: bool) -> void:
	if down == _keys_down.has(k):
		return
	if down:
		_keys_down[k] = true
	else:
		_keys_down.erase(k)
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)


func _tap(k: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = down
		Input.parse_input_event(ev)


func _wheel(out: bool, at: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if out else MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)


## A finger held still: a right click where it is (the duel's phase menu, a back-out), and the
## help text of what is under it, which a mouse would show by resting on it.
func _long_press(at: Vector2) -> void:
	var under := get_viewport().gui_get_hovered_control()
	var tip := ""
	var c := under
	while c != null and tip == "":
		tip = c.tooltip_text
		c = c.get_parent() as Control
	if tip != "":
		_tip.text = Loc.t(tip)
		_tip.reset_size()
		var p := _ui(at)
		var vis := get_viewport().get_visible_rect().size
		_tip.position = Vector2(clampf(p.x - 260.0, 16.0, vis.x - 540.0), clampf(p.y - 140.0, 16.0, vis.y - 120.0))
		_tip.visible = true
		_tip_t = 3.0
		return
	if mode != "":
		return
	# The click the finger started is taken back first (released away from anything)...
	var off := InputEventMouseButton.new()
	off.button_index = MOUSE_BUTTON_LEFT
	off.pressed = false
	off.position = Vector2(-50, -50)
	off.global_position = off.position
	get_viewport().push_input(off)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)


# ------------------------------------------------------------------ where things are

## Where an event happened, in the UI's units. (The root viewport already hands events over in
## the stretched UI's units: kept as one place in case that ever changes.)
func _ui(p: Vector2) -> Vector2:
	return p


## The UI's units per screen pixel (for what the system reports in pixels: the keyboard's height).
func _k() -> float:
	var s := get_tree().root.get_final_transform().get_scale().y
	return 1.0 / maxf(0.001, s)


func _scale() -> float:
	return 1.0      # (a phone's whole UI is already a third bigger: SafeArea.fit_phone)


func _button_center(bt: Dictionary) -> Vector2:
	var vis := get_viewport().get_visible_rect().size
	var ins := SafeArea.insets()
	var a: Vector2 = bt["at"] * _scale()
	var x := a.x if a.x >= 0.0 else vis.x + a.x - ins.z
	var y := a.y + ins.y if a.y >= 0.0 else vis.y + a.y - ins.w
	if a.x >= 0.0:
		x += ins.x
	return Vector2(x, y)


func _button_at(screen: Vector2) -> int:
	var p := _ui(screen)
	for i in _buttons.size():
		var bt: Dictionary = _buttons[i]
		if not bt["show"]:
			continue
		if p.distance_to(_button_center(bt)) <= float(bt["r"]) * _scale() + 10.0:
			return i
	return -1


func _in_stick_zone(screen: Vector2) -> bool:
	if mode not in ["walk", "ride"]:
		return false
	var p := _ui(screen)
	var vis := get_viewport().get_visible_rect().size
	return p.x < vis.x * 0.42 and p.y > vis.y * 0.28


# ------------------------------------------------------------------ the keyboard of the device

## When the device's keyboard comes up over a text box low on the screen, everything moves up
## until the box can be seen (and back down when it goes).
func _keyboard_room() -> void:
	var want := 0.0
	var kb := DisplayServer.virtual_keyboard_get_height()
	if kb > 0:
		var f := get_viewport().gui_get_focus_owner()
		if f is LineEdit or f is TextEdit:
			var k := _k()
			var bottom := (f as Control).get_global_rect().end.y
			var top_of_kb := get_viewport().get_visible_rect().size.y - kb * k
			want = maxf(0.0, bottom - top_of_kb + 24.0)
	if absf(want - _kb_shift) < 1.0:
		return
	var d := want - _kb_shift
	_kb_shift = want
	for cl in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if cl != self:
			(cl as CanvasLayer).offset.y -= d
	var ct := get_viewport().canvas_transform
	ct.origin.y -= d
	get_viewport().canvas_transform = ct


# ------------------------------------------------------------------ drawing

func _paint() -> void:
	if mode == "":
		return
	var font := ThemeDB.fallback_font
	var s := _scale()
	for bt in _buttons:
		if not bt["show"]:
			continue
		var c := _button_center(bt)
		var r: float = float(bt["r"]) * s
		var big: bool = r > 70.0
		_draw.draw_circle(c, r, Color(0.02, 0.04, 0.09, 0.62 if bt["down"] else 0.42))
		_draw.draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.75 if bt["down"] else 0.38), 3.0, true)
		var g: String = bt["glyph"]
		if g == "":
			_draw.draw_circle(c, r * 0.36, Color(1, 1, 1, 0.85 if bt["down"] else 0.6))
		else:
			var gs := int((40.0 if big else 30.0) * s)
			var gw := font.get_string_size(g, HORIZONTAL_ALIGNMENT_CENTER, -1, gs).x
			_draw.draw_string(font, c + Vector2(-gw / 2.0, gs * 0.35), g, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color(1, 1, 1, 0.9))
		if true:
			var t := Loc.t(str(bt["label"]))
			var ts := int(18 * s)
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, ts).x
			_draw.draw_string_outline(font, c + Vector2(-tw / 2.0, r + 24.0 * s), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, 6, Color(0, 0, 0, 0.8))
			_draw.draw_string(font, c + Vector2(-tw / 2.0, r + 24.0 * s), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(1, 1, 1, 0.85))
	if mode in ["walk", "ride"]:
		var vis := get_viewport().get_visible_rect().size
		var base := _stick_base if _stick_finger >= 0 else Vector2(250.0 * s + SafeArea.insets().x, vis.y - 230.0 * s - SafeArea.insets().w)
		var at := _stick_at if _stick_finger >= 0 else base
		_draw.draw_circle(base, STICK_R * s, Color(0.02, 0.04, 0.09, 0.32))
		_draw.draw_arc(base, STICK_R * s, 0.0, TAU, 56, Color(1, 1, 1, 0.3), 3.0, true)
		_draw.draw_circle(at, 46.0 * s, Color(1, 1, 1, 0.42 if _stick_finger >= 0 else 0.22))


## (0.96.0) Talking to someone in a world: a short tap anywhere moves the talk on, as E does on a
## keyboard (there is no key on a tablet, and the talk box itself takes the click). Not when the
## talk is asking something: then its own buttons are tapped.
func _tap_talk() -> void:
	var sc := get_tree().current_scene
	if sc == null or not ("_talking" in sc) or not bool(sc._talking) or not sc.has_method("_advance"):
		return
	if "_dlg_buttons" in sc and sc._dlg_buttons != null and sc._dlg_buttons.get_child_count() > 0:
		return
	sc._advance()


# ------------------------------------------------------------------ dragging a list (0.96.0)

## The list the finger came down on: the nearest ScrollContainer above the control under it that
## can scroll at all. Null when there is none (then nothing changes: taps work as before).
func _scroll_box_at() -> ScrollContainer:
	var c: Control = get_viewport().gui_get_hovered_control()
	while c != null:
		if c is ScrollContainer:
			var sc := c as ScrollContainer
			var v := sc.get_v_scroll_bar()
			var h := sc.get_h_scroll_bar()
			if (v != null and v.max_value > v.page + 1.0) or (h != null and h.max_value > h.page + 1.0):
				return sc
		c = c.get_parent() as Control
	return null


func _scroll_drag(e: InputEventScreenDrag) -> void:
	var st: Dictionary = _scroll[e.index]
	var box: ScrollContainer = st["box"]
	if not is_instance_valid(box) or not box.is_visible_in_tree():
		_scroll.erase(e.index)
		return
	if not bool(st["on"]):
		if (e.position - (st["at"] as Vector2)).length() < SCROLL_SLOP:
			return
		st["on"] = true
		st["last"] = e.position
		_long.erase(e.index)
		# What the finger pressed must not be clicked when it comes up: the press is let go far
		# away (a button only fires when let go over itself), and the rest of this finger's
		# clicks are kept from the screen.
		var away := InputEventMouseButton.new()
		away.button_index = MOUSE_BUTTON_LEFT
		away.pressed = false
		away.position = Vector2(-9999, -9999)
		away.global_position = away.position
		get_viewport().push_input.call_deferred(away)
		_mouse_claimed = true
	var d := e.position - (st["last"] as Vector2)
	st["last"] = e.position
	var k := box.get_global_transform_with_canvas().get_scale()
	var v := box.get_v_scroll_bar()
	if v != null and v.max_value > v.page + 1.0:
		box.scroll_vertical = int(box.scroll_vertical - d.y / maxf(k.y, 0.01))
	else:
		box.scroll_horizontal = int(box.scroll_horizontal - d.x / maxf(k.x, 0.01))
	get_viewport().set_input_as_handled()

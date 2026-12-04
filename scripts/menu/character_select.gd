class_name CharacterSelect
extends Control
## Free Duel (what "Free Duel" opens). Two big duelist panels face each other across a VS; the
## roster sits underneath, by era; on the right, in glass cards: your deck, their deck (three
## versions: Basic / Strong / Competitive), the field, the difficulty and the rules. Tap a panel
## (YOU / OPPONENT) to say who you are choosing, then tap a duelist. Behind it all, still, the
## world of the rival's era (or of the field you picked), under a dark shade.
## Keys: Q / E (LB / RB) step the eras, Tab (Y) switches the side you choose, Start duels.

signal start(config: Dictionary)
signal closed
signal knockout          # the Knockout button: the menu swaps this screen for the bracket
signal online            # the Online button (0.73.0): the menu swaps this screen for the Online screen
## (0.97.8) Multiplayer: the same screen to choose your side of a duel against a person.
## versus = {peer, name, answer (bool), fixed (their challenge, when answering)}. DUEL! becomes
## CHALLENGE! / ACCEPT! and versus_done gives {char, deck, field, lp, match, destiny}.
signal versus_done(pick: Dictionary)
var versus := {}
var _header: Label
var _theirs_card: Control
var _dif_card: Control
var _field_card: Control
var _rules_card: Control
var _rnd_btn: Button
var _turbo_gv: Control
var _first_b: Button
var _hand_b: Button
var _gauntlet_b: Button
var _match_pair: Array = []
var _turbo_pair: Array = []
var _fate_pair: Array = []
## Who and what may be played: "free" (any duelist, any deck), "own" (your own duelist and your own
## decks, as online used to be) or "anime" (the shows' duelists with their anime decks). `_vs_fl`: the
## Forbidden/Limited list.
var _vs_rule := "free"
var _vs_fl := false
var _vs_paint: Callable
# (0.97.9) the duel room: both pick at once and see each other's pick; the host sets the rules
var _vs_face: TextureRect
var _vs_cover: Control
var _vs_line: Label
var _vs_tag: Label
var _vs_ready := false
var _vs_ready_sig := ""
var _vs_rev := 0
var _vs_rules_json := ""
var _vs_seen_rev := -1
var _vs_sent := ""
var _vs_their := {}
var _vs_their_char := "?"
var _vs_started := false
var _vs_deck_names := {}

const W := 1920.0
const H := 1080.0
const PANEL_SIZE := Vector2(506, 438)
const CELL := Vector2(102, 114)
# (0.99.0 revamp) The stage across the top: every duelist standing, feet on FLOOR_Y of their seat.
const STAGE_TOP := 106.0
const SEAT_H := 546.0
const FLOOR_Y := 380.0
const PX_PER_M := 176.0        # a duelist's height on screen: pixels per meter (one against one)
const PX_PER_M_TAG := 160.0    # (four of them)
const ROSTER_TOP := 658.0
const GRID_COLS := 16
const GRID_X := 82.0
const BAR_TOP := 984.0

var _me := "player"
var _opp := "kaiba"
## (0.99.0) Tag Duel, 2 against 2 (_run == 3): your partner and their second duelist, each a CPU
## with the deck they are known for. Picked on the two small tiles over the big panels.
var _mate := ""
var _opp2 := ""
var _tag_tiles := {}
var _tag_head: Button
var _run_paint: Callable


## (0.99.0) The duel room's Tag Duel, set by the one who invited: "" off; "vs": each of you with a CPU
## partner (_mate is yours, _opp2 theirs); "coop": the two of you against two CPUs (_mate the first
## rival, _opp2 the second).
var _net_tag_mode := ""


func _tag_on() -> bool:
	return _run == 3 or _net_tag_mode != ""


func _set_net_tag(mode: String) -> void:
	_net_tag_mode = mode
	var on := mode != ""
	if on:
		_tag_fix()
		if _match_btn != null:
			_match_btn.button_pressed = false
		if _match_pair.size() == 2:
			(_match_pair[0] as Button).set_pressed_no_signal(true)
			(_match_pair[1] as Button).set_pressed_no_signal(false)
	elif _picking in ["mate", "opp2"]:
		_picking = "me"
	if _match_pair.size() == 2:
		(_match_pair[1] as Button).disabled = on      # (a Tag Duel is one duel at the table)
	_refresh_pick()


## Somebody for a Tag Duel seat who is not in the duel already (and whom you may pick).
func _tag_free(taken: Array) -> String:
	for k in Characters.ORDER:
		if not taken.has(str(k)) and Characters.available(str(k)) and (Unlocks.opponent(str(k)) or not versus.is_empty()):
			return str(k)
	for k in Characters.ORDER:
		if not taken.has(str(k)) and Characters.available(str(k)):
			return str(k)
	return "joey"


## The four seats never hold the same duelist twice (your partner and the second rival give way).
func _tag_fix() -> void:
	if not _tag_on():
		return
	var other := _vs_their_char if not versus.is_empty() else _opp      # (in a room: who the other person plays as)
	if _mate == "" or _mate == "player" or _mate in [_me, other]:
		_mate = _tag_free([_me, other, _opp2])
		_mate_deck = _default_their_deck(_mate)
	if _opp2 == "" or _opp2 == "player" or _opp2 in [_me, other, _mate]:
		_opp2 = _tag_free([_me, other, _mate])
		_opp2_deck = _default_their_deck(_opp2)


func _set_tag(on: bool) -> void:
	_run = 3 if on else 0
	_gauntlet = false
	if on:
		_tag_fix()
		if _turbo_btn != null:
			_turbo_btn.button_pressed = false
		if _match_btn != null:
			_match_btn.button_pressed = false
		for pair in [_match_pair, _turbo_pair]:
			if pair.size() == 2:
				(pair[0] as Button).set_pressed_no_signal(true)
				(pair[1] as Button).set_pressed_no_signal(false)
	elif _picking in ["mate", "opp2"]:
		_picking = "opp"
	for pair in [_match_pair, _turbo_pair]:
		if pair.size() == 2:
			(pair[1] as Button).disabled = on      # (a Tag Duel is one duel at the table)
	if _run_paint.is_valid():
		_run_paint.call()
	_refresh_pick()


func _build_tag_tiles() -> void:
	pass      # (0.99.0 revamp: the partners stand on the stage now, see _build_slots)

func _refresh_tag() -> void:
	var now := ("tag" if _tag_on() else "") if not versus.has("rid") else _net_tag_mode
	for mode in _mode_segs:
		var b: Button = _mode_segs[mode]
		var on: bool = mode == now
		var col := Color("ffc23a")      # (0.99.0: gold for whichever is on, like the rest of the gold marks)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := UITheme.button_box(col if on else (Color(1, 1, 1, 0.08) if st == "hover" else Color(0, 0, 0, 0)), Color(0, 0, 0, 0), 8)
			sb.skew = Vector2(0.16, 0)
			b.add_theme_stylebox_override(st, sb)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(fc, Comic.INK if on else UITheme.TEXT_DIM)
		for ic in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(ic, Comic.INK if on else UITheme.TEXT_DIM)


var _picking := "opp"
var _era := ""
var _difficulty := 1
var _their_pick: OptionButton
var _their_keys: Array = []
var _their_deck := ""
var _lp := 8000
var _first := -1           # -1 play the opening game, 0 me, 1 them
var _gauntlet := false
var _run := 0               # 0 single, 1 gauntlet of three, 2 survival
var _hand_n := 5
var _match_btn: CheckButton
var _turbo_btn: CheckButton
var _fate_off_btn: CheckButton          # Destiny Draw switched off for this duel
var _engine_btn: CheckButton            # the new rules engine for this duel (a test switch while it is being built)
var _my_deck := "yugi"
var _field := "auto"
var _root: Control
var _backdrop: Control
var _grid: GridContainer
var _grid_scroll: ScrollContainer
var _slots := {}
var _tabs: Array[Button] = []
var _diff_btns: Array[Button] = []
var _deck_pick: OptionButton
var _deck_keys: Array = []
var _deck_row: HBoxContainer
var _deck_note: Label
var _diff_note: Label
var _field_name: Label
var _field_swatch: ColorRect
var _quote: Label
var _reward: Label
var _reward2: Label
var _medal_line: Label
var _vs: Label
var _go: Button
var _starting := false
var _t := 0.0
var _pending: Array = []      # [TextureRect, key]: roster portraits still to load, a couple per frame
var _bg: AcademyBackdrop      # the still world picture behind everything
var _bg_path := ""
var _big_wait := {}           # side -> key: a big portrait waiting for its model (read on a worker thread)
var _my_cards: BoxContainer        # the versions of the deck of the duelist you play as, or your own Decks
var _their_cards: BoxContainer     # the versions of the rival's deck
var _mine_side := {}
var _their_side := {}
var _mine_box: VBoxContainer      # your own decks (when you play as yourself)
var _their_other: OptionButton    # or one of your decks for them
var _their_other_keys: Array = []
var _tab_counts := {}

const VERSIONS := ["starter", "standard", "full"]
## What the player sees for the three versions of a deck (the keys stay starter / standard / full).
const VERSION_NAME := {"starter": "Basic", "standard": "Strong", "full": "Competitive", "anime1": "Anime", "anime2": "Anime"}
const VERSION_HOW := {
	"starter": "A simple version: fewer key cards, good to start.",
	"standard": "More of their key cards and combos.",
	"full": "Their full deck, at full power.",
	"anime1": "The deck they played early in the show.",
	"anime2": "The deck they played later in the show.",
}
## The world behind each era (5D's: the two from the Satellite stand over it).
const ERA_PICTURE := {
	"Duel Monsters": "res://assets/ui/story_title_domino.jpg",
	"GX": "res://assets/ui/academy_title.jpg",
	"5D's": "res://assets/ui/story_title_newdomino.jpg",
	"ZEXAL": "res://assets/ui/story_title_heartland.jpg",
}
const SATELLITE := ["crow", "kalin", "trudge"]
## A field picked by hand shows its own world, where there is a big picture of it.
const ARENA_PICTURE := {
	"battlecity": "res://assets/ui/story_title_domino.jpg", "kaibacorp": "res://assets/ui/story_title_domino.jpg",
	"pier": "res://assets/ui/story_title_domino.jpg", "academy": "res://assets/ui/academy_title.jpg",
	"reddorm": "res://assets/ui/academy_title.jpg", "bluehall": "res://assets/ui/academy_title.jpg",
	"satellite": "res://assets/ui/story_title_satellite.jpg", "highway": "res://assets/ui/roam_title_highway.jpg",
	"crossroads": "res://assets/ui/story_title_newdomino.jpg", "heartland": "res://assets/ui/story_title_heartland.jpg",
	"ruins": "res://assets/ui/story_title_museum.jpg", "shadow": "res://assets/ui/story_title_museum.jpg",
}
static var _version_cache := {}   # deck key -> [ace id, monsters, spells/traps, extra] (a version does not change during a run)
var _retouch := false


func _ready() -> void:
	Router.busy()      # (a ring turns in the corner if this screen takes a moment to come up)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cfg: Dictionary = Router.duel_config
	_me = cfg.get("player_char", "player")
	_opp = cfg.get("opponent", "kaiba")
	# Never start on someone you have not unlocked yet: the first one you have.
	if not Characters.available(_opp) or not Unlocks.opponent(_opp):
		for k in Characters.ORDER:
			if Characters.available(k) and Unlocks.opponent(k) and k != _me:
				_opp = k
				break
	_difficulty = Settings.free_difficulty   # Normal unless you picked another one here before
	_my_deck = cfg.get("player_deck", "yugi")
	# Their deck as one of its versions (Free Duel's front screen picks one: "kaiba@standard").
	# Back from a Free Duel: the version you had. Otherwise their last anime deck (see _default_their_deck).
	var od := str(cfg.get("opponent_deck", ""))
	_their_deck = "" if str(cfg.get("opponent_version", "")) == "full" else _default_their_deck(_opp)
	if od.contains("@"):
		var sp: Array = DeckTiers.split(od)
		if str(sp[0]) == str(Characters.get_char(_opp).get("deck", "")) and str(sp[1]) in ["starter", "standard", "anime1", "anime2"]:
			_their_deck = "@" + str(sp[1])
	if not CardData.has_deck(_my_deck):
		_my_deck = "echo" if CardData.has_deck("echo") else "yugi"
	_field = str(cfg.get("field", Settings.field_theme))
	if _field != "auto" and not FieldThemes.THEMES.has(_field):
		_field = "auto"
	# The world of the rival's era, still, under a dark shade so the panels read over it.
	_bg_path = _picture_for()
	_bg = AcademyBackdrop.new(0.12, _bg_path)      # (0.99.0: the world shows; the header and the roster get their own dark bands)
	add_child(_bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.032, 0.075, 0.08)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	_root = Control.new()
	_root.size = Vector2(W, H)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	resized.connect(_center)
	_center()
	# A clear way out, top left.
	var top_back := Button.new()
	top_back.text = "◀  Back"
	top_back.add_theme_font_size_override("font_size", 18)
	top_back.position = Vector2(64, 38)
	top_back.size = Vector2(124, 46)
	top_back.tooltip_text = "Back to the main menu (Esc)"
	top_back.pressed.connect(close)
	for st in ["normal", "hover", "pressed", "focus"]:
		var tbs := StyleBoxFlat.new()
		tbs.bg_color = Color(0.07, 0.1, 0.2, 0.95) if st == "normal" else Color(0.12, 0.16, 0.3, 1.0)
		tbs.border_color = Color(0.62, 0.72, 0.9, 0.4) if st == "normal" else Color("ffc23a")
		tbs.set_border_width_all(2)
		tbs.set_corner_radius_all(8)
		tbs.skew = Vector2(0.18, 0)
		tbs.content_margin_left = 14
		tbs.content_margin_right = 14
		top_back.add_theme_stylebox_override(st, tbs)
	_root.add_child(top_back)
	var header := UITheme.label("FREE DUEL", 64, Color.WHITE, Comic.shout_font())
	_header = header
	header.position = Vector2(226, 22)
	_root.add_child(header)
	var bar := ColorRect.new()
	bar.color = Color("ffc23a")
	bar.position = Vector2(228, 96)
	bar.size = Vector2(118, 4)
	var bar_tail := ColorRect.new()      # (the gold piece, then a quiet line to the end of the title)
	bar_tail.color = Color(1, 1, 1, 0.16)
	bar_tail.position = Vector2(346, 98)
	bar_tail.size = Vector2(maxf(header.get_combined_minimum_size().x - 118.0, 40.0), 2)
	_root.add_child(bar_tail)
	_root.add_child(bar)
	_build_picker()
	_build_slots()
	_build_mode_switch.call_deferred()
	_build_tag_tiles()
	_build_setup()
	_build_tabs()
	if versus.is_empty():
		_build_extras.call_deferred()      # (today's duel works out who is in it: after the first frame)
	_grid = GridContainer.new()
	# Ten across, three rows: the roster owns the bottom left and never reaches the setup
	# column on the right.
	_grid.columns = GRID_COLS      # (0.99.0 revamp: the roster runs the whole width under the stage)
	_grid.add_theme_constant_override("h_separation", 7)
	_grid.add_theme_constant_override("v_separation", 7)
	# (0.80.2) With 43 duelists the roster is five rows: it scrolls (wheel, drag of the bar, and the
	# arrows / controller follow the focused tile), three rows on show, never under the bottom edge.
	_grid_scroll = ScrollContainer.new()
	# (0.99.0) Room around the tiles inside the scrolling area (the glow of a picked tile was cut
	# flat at its edge), and a frame around the whole of it.
	_grid_scroll.size = Vector2(CELL.x * GRID_COLS + 7 * (GRID_COLS - 1) + 18 + 20, CELL.y * 2 + 7 + 14)
	_grid_scroll.position = Vector2(round((W - _grid_scroll.size.x) / 2.0), ROSTER_TOP + 58)
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_grid_scroll.follow_focus = true
	var gframe := Panel.new()
	var gfsb := StyleBoxFlat.new()
	gfsb.bg_color = Color(0.03, 0.05, 0.1, 0.62)
	gfsb.border_color = Color(0.62, 0.72, 0.9, 0.3)
	gfsb.set_border_width_all(2)
	gfsb.set_corner_radius_all(16)
	gfsb.anti_aliasing = true
	gframe.add_theme_stylebox_override("panel", gfsb)
	gframe.position = _grid_scroll.position - Vector2(4, 4)
	gframe.size = _grid_scroll.size + Vector2(8, 8)
	gframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(gframe)
	_root.add_child(_grid_scroll)
	var gpad := MarginContainer.new()
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		gpad.add_theme_constant_override(m, 10)
	_grid_scroll.add_child(gpad)
	gpad.add_child(_grid)
	_refresh_all()
	_enter()
	_focus_opp.call_deferred()
	for arg in OS.get_cmdline_user_args():
		if arg == "--fd-tag" and versus.is_empty():      # dev: Free Duel opens with Tag Duel on
			get_tree().create_timer(0.5).timeout.connect(func(): _set_tag(true))
		elif arg.begins_with("--fd-taps=") and versus.is_empty():      # dev: tap these tiles quickly, one after another
			var taps := arg.trim_prefix("--fd-taps=").split(",")
			get_tree().create_timer(2.0).timeout.connect(func():
				for k in taps:
					if ":" in k:
						_picking = k.get_slice(":", 0)
						k = k.get_slice(":", 1)
					_choose(k)
					await get_tree().create_timer(0.35).timeout)
		elif arg.begins_with("--fd-shots="):      # dev: pictures of each panel of the screen, one after another
			_dev_shots(arg.trim_prefix("--fd-shots="))
		elif arg == "--fd-touch":      # dev: a real finger on the Field and Rules chips (touch, and the click made from it)
			_dev_touch()
		elif arg.begins_with("--fd-pick=") and versus.is_empty():      # dev: ... and choosing for that seat (mate, opp2)
			var seat_pick := arg.trim_prefix("--fd-pick=")
			get_tree().create_timer(0.9).timeout.connect(func():
				_picking = seat_pick
				_refresh_pick())
	if not versus.is_empty():
		_apply_versus()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--vs-pick="):      # dev: tap these tiles one after another (e.g. joey,player)
				for k in arg.trim_prefix("--vs-pick=").split(","):
					await get_tree().create_timer(2.0).timeout
					print("VS PICK TAP ", k)
					for t in _grid.get_children():
						if str(t.get_meta("key", "")) == k:
							(t as Button).pressed.emit()
					print("VS PICK NOW ", _me)


func _dev_touch() -> void:
	await get_tree().create_timer(8.0).timeout
	for chip: Control in [_field_chip, _rules_chip]:
		var at: Vector2 = get_viewport().get_final_transform() * (chip.get_global_transform() * (chip.size / 2.0))
		for down in [true, false]:
			var t := InputEventScreenTouch.new()
			t.index = 0
			t.position = at
			t.pressed = down
			Input.parse_input_event(t)
			await get_tree().create_timer(0.09).timeout
		await get_tree().create_timer(1.2).timeout
		print("FD TOUCH on ", chip.name, " at ", at.round(), ": panel open = ", _pop_layer.visible and _pop_layer.modulate.a > 0.9)
		get_viewport().get_texture().get_image().save_png("/tmp/fd_touch.png")
		_close_pop()
		await get_tree().create_timer(0.8).timeout
	get_tree().quit()


func _dev_shots(prefix: String) -> void:
	var steps := [["main", ""], ["deck_opp", "opp"], ["deck_me", "me"], ["field", "field"], ["difficulty", "difficulty"], ["rules", "rules"]]
	if "--fd-tag" in OS.get_cmdline_user_args():
		steps.insert(2, ["deck_mate", "mate"])
	await get_tree().create_timer(9.0).timeout
	for st in steps:
		var what := str(st[1])
		if what in ["opp", "me", "mate", "opp2"]:
			_open_deck(what)
		elif what != "":
			_open_pop(what, Loc.t(what.to_upper()))
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [prefix, str(st[0])])
		print("FD SHOT ", st[0])
		_close_pop()
		await get_tree().create_timer(0.6).timeout


## The tile of whoever is picked gets the keyboard / controller focus, so arrows start there.
func _focus_opp() -> void:
	var key := _opp if _picking == "opp" else _me
	for c in _grid.get_children():
		if str(c.get_meta("key", "")) == key:
			(c as Control).grab_focus()
			return
	if _grid.get_child_count() > 0:
		(_grid.get_child(0) as Control).grab_focus()


## The picture behind: the field you picked (when there is a big picture of it), else the rival's era.
func _picture_for() -> String:
	if _field != "auto" and ARENA_PICTURE.has(_field):
		return str(ARENA_PICTURE[_field])
	if _opp in SATELLITE:
		return "res://assets/ui/story_title_satellite.jpg"
	var era := str(Characters.get_char(_opp).get("era", "Duel Monsters"))
	return str(ERA_PICTURE.get(era, ERA_PICTURE["Duel Monsters"]))


func _repaint_world() -> void:
	var want := _picture_for()
	if want != _bg_path and _bg != null:
		_bg_path = want
		_bg.fade_to(want, 0.5)


func _center() -> void:
	if _root:
		_root.position = ((size - Vector2(W, H)) / 2.0).max(Vector2.ZERO)
	if _backdrop:
		_backdrop.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _vs:
		var s := 1.0 + sin(_t * 2.4) * 0.04
		_vs.scale = Vector2(s, s)
	# A tile zooms in on the face. How far depends on how wide that duelist's picture had to be
	# for the hair, which is only known a moment after the picture is first asked for.
	for z in _zoom_tiles:
		if is_instance_valid(z):
			_fit_tile(z as TextureRect, str((z as TextureRect).get_meta("key", "")))
	for side in _slots:
		_place_seat(side, delta)
	if _backdrop:
		_backdrop.queue_redraw()      # (the floor lights follow the seats as they slide)
	if _zoom_t < 0.0:
		_zoom_tiles.clear()
	_zoom_t -= delta
	if _zoom_tiles.is_empty():
		_zoom_t = 1.5
	for ak in _arena_wait.keys():
		var at := arena_picture_later(str(_arena_wait[ak]))
		if at != null:
			(_arena_tiles[ak][1] as TextureRect).texture = at
			_arena_wait.erase(ak)
	# The standing pictures come in when their models are read (on a worker thread).
	for side in _big_wait.keys():
		var bk := str(_big_wait[side])
		var bpt: TextureRect = _slots[side]["portrait"]
		var tex: Texture2D = null
		if Avatars.has_avatar(bk):
			tex = Avatars.full_body(bk)
			if tex == null or Avatars.full_view(bk) <= 0.0:
				continue      # (still being read, or not drawn yet: an empty picture shows as white)
			_slots[side]["full"] = true
		else:
			tex = Portraits.get_portrait(bk, true)
			_slots[side]["full"] = false
		_big_wait.erase(side)
		bpt.texture = tex
		_place_seat(side, 0.0)
		bpt.modulate.a = 0.0
		var ftw := create_tween()
		ftw.tween_interval(0.06)
		ftw.tween_property(bpt, "modulate:a", 1.0, 0.25)
		break        # (one a frame: each is a small 3D picture to set up)
	# Roster portraits: one a frame, and only once its model has been read, so the screen opens
	# at once and nothing stops to read a file. The ones still waiting go to the back of the line.
	for i in 2:
		if _pending.is_empty() or not _big_wait.is_empty():
			break
		var job: Array = _pending.pop_front()
		if is_instance_valid(job[0]) and not (Avatars.ready_now(str(job[1])) or Portraits.holds(str(job[1])) or Avatars.baked_ready(str(job[1]))):
			Avatars.warm(str(job[1]))
			_pending.append(job)
			break
		if is_instance_valid(job[0]):
			(job[0] as TextureRect).texture = Portraits.get_portrait(job[1])
			(job[0] as TextureRect).set_meta("key", job[1])
			_zoom_tiles.append(job[0])
			(job[0] as TextureRect).modulate.a = 0.0
			create_tween().tween_property(job[0], "modulate:a", 1.0, 0.2)
		_retouch = true
	if _pending.is_empty() and _retouch:
		_retouch = false
	if _go and not _starting:
		_go.modulate = Color(1, 1, 1).lerp(Color(1.25, 1.25, 1.25), 0.5 + 0.5 * sin(_t * 3.0))
	# The ribbon on the side being chosen breathes, so the eye lands on it.
	for side in _slots:
		var rb2: Control = _slots[side].get("ribbon")
		if rb2 and rb2.visible:
			rb2.modulate = Color(1, 1, 1).lerp(Color(1.3, 1.3, 1.3), 0.5 + 0.5 * sin(_t * 4.0))


## Two tinted halves split by a slash, in each duelist's color.
const WARM := Color("ff8a3a")
const COOL := Color("2f86ff")

func _draw_backdrop() -> void:
	var o := _root.position if _root else Vector2.ZERO
	var teams := _teams()
	# (0.99.0) Your side in warm evening light, theirs in cold blue, the world showing through both.
	var a: Color = WARM
	var b: Color = COOL
	var mid := o.x + W / 2.0
	var top := o.y + STAGE_TOP - 4.0
	var bot := o.y + STAGE_TOP + SEAT_H
	var right := _backdrop.size.x
	# (0.99.0) A dark band for the header and one for everything under the stage; the stage itself
	# keeps the world in sight, in warm evening light on your side and cold night on theirs.
	var navy := Color(0.035, 0.055, 0.115)
	_backdrop.draw_rect(Rect2(0, 0, right, top), Color(navy, 0.94))
	_backdrop.draw_rect(Rect2(0, bot, right, _backdrop.size.y - bot), Color(navy, 0.9))
	var lp := PackedVector2Array([Vector2(0, top), Vector2(mid + 80, top), Vector2(mid - 80, bot), Vector2(0, bot)])
	var rp := PackedVector2Array([Vector2(mid + 80, top), Vector2(right, top), Vector2(right, bot), Vector2(mid - 80, bot)])
	_backdrop.draw_polygon(lp, PackedColorArray([Color(a, 0.16), Color(a.darkened(0.2), 0.12), Color(a.darkened(0.85), 0.66), Color(a.darkened(0.85), 0.7)]))
	_backdrop.draw_polygon(rp, PackedColorArray([Color(b.darkened(0.3), 0.26), Color(b.darkened(0.2), 0.3), Color(b.darkened(0.88), 0.72), Color(b.darkened(0.88), 0.7)]))
	_backdrop.draw_line(Vector2(0, top), Vector2(right, top), Color(0.62, 0.72, 0.9, 0.35), 2.0)
	_backdrop.draw_line(Vector2(0, bot), Vector2(right, bot), Color(0.62, 0.72, 0.9, 0.28), 2.0)
	_backdrop.draw_line(Vector2(mid + 80, top), Vector2(mid - 80, bot), Color("f2a53a", 0.3), 12.0, true)
	_backdrop.draw_line(Vector2(mid + 80, top), Vector2(mid - 80, bot), Color("ffd47a"), 3.0, true)
	# One thin bright ring of light under each duelist; the seat being chosen is the brightest.
	for side in _slots:
		var pb: Control = _slots[side]["button"]
		if not pb.visible:
			continue
		var col: Color = Color("ff9a3d") if side in teams[0] else Color("38c8ff")
		var c := o + pb.position + Vector2(pb.size.x / 2.0, FLOOR_Y + 2.0)
		var rx := minf(pb.size.x * 0.34, 165.0)
		var on: bool = side == _picking
		_backdrop.draw_set_transform(c, 0.0, Vector2(1.0, 0.17))
		_backdrop.draw_circle(Vector2.ZERO, rx * 1.3, Color(col, 0.07))
		_backdrop.draw_circle(Vector2.ZERO, rx * 1.12, Color(col, 0.1))
		_backdrop.draw_circle(Vector2.ZERO, rx * 0.96, Color(col.darkened(0.55), 0.4))
		_backdrop.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(col, 0.3 if on else 0.2), 22.0, true)
		_backdrop.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(col, 0.55), 11.0, true)
		_backdrop.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(col.lightened(0.55), 1.0 if on else 0.85), 5.0 if on else 4.0, true)
		_backdrop.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _enter() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)
	for side in _slots:
		var b: Control = _slots[side]["button"]
		var home := _seat_rect(side).position
		b.position = home + Vector2(-180.0 if side in _teams()[0] else 180.0, 0)
		create_tween().tween_property(b, "position", home, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _vs:
		_vs.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.3)
		tw.tween_property(_vs, "modulate:a", 1.0, 0.18)


# ------------------------------------------------------------------ duelist panels

func _build_slots() -> void:
	# (0.99.0 revamp) The stage: every duelist in this duel standing head to toe, side by side,
	# each with their name, title and Deck under their feet. Two seats in a duel of one against
	# one, four in a Tag Duel. A seat is tapped to choose for it; its Deck to change the Deck.
	for side in ["me", "mate", "opp", "opp2"]:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var none := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, none)
		b.size = Vector2(700, SEAT_H)
		b.position = Vector2(120 if side in ["me", "mate"] else 1100, STAGE_TOP)
		b.visible = side in ["me", "opp"]
		b.pressed.connect(func():
			if _starting:
				return
			if side in ["mate", "opp2"] and not versus.is_empty() and not bool(versus.get("host", false)):
				Router.toast(Loc.t("%s sets the teams of this Tag Duel.") % str(versus.get("name", "")), 3.0)
				return
			_picking = side
			Sfx.play("card", -8.0)
			_refresh_pick())
		_root.add_child(b)
		# A soft light behind them, in their color.
		var glow := TextureRect.new()
		var gg := Gradient.new()
		gg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gg.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = gg
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 128
		gt.height = 128
		glow.texture = gt
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(glow)
		var pt := TextureRect.new()
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_SCALE
		pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pt.flip_h = side in ["opp", "opp2"]
		b.add_child(pt)
		var tag_bg := PanelContainer.new()
		tag_bg.position = Vector2(14, 10)
		tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tag_bg)
		var thb := HBoxContainer.new()
		thb.add_theme_constant_override("separation", 6)
		thb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_bg.add_child(thb)
		var ticon := UIIcons.rect({"me": "person", "mate": "pair", "opp": "swords", "opp2": "swords"}[side], 17.0)
		ticon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		thb.add_child(ticon)
		var tag := UITheme.label("", 17, Color(0.02, 0.04, 0.08), UITheme.title_font())
		thb.add_child(tag)
		# (Their seat only) the medals you hold against them.
		var mbg := PanelContainer.new()
		var msb := UITheme.panel_box(Color(0.02, 0.03, 0.08, 0.72), 10, Color(UITheme.GOLD, 0.55))
		msb.content_margin_left = 10
		msb.content_margin_right = 10
		msb.content_margin_top = 2
		msb.content_margin_bottom = 2
		mbg.add_theme_stylebox_override("panel", msb)
		mbg.mouse_filter = Control.MOUSE_FILTER_PASS
		mbg.visible = side == "opp"
		b.add_child(mbg)
		var medals := UITheme.label("", 19, UITheme.GOLD, UITheme.semi_font())
		medals.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mbg.add_child(medals)
		var name_l := Comic.label("", 44, Color.WHITE)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.clip_text = true
		name_l.add_theme_color_override("font_outline_color", Color(Comic.INK, 0.85))
		name_l.add_theme_constant_override("outline_size", 8)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_l)
		var title_l := UITheme.label("", 20, UITheme.GOLD, UITheme.semi_font())
		title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_l.clip_text = true
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		title_l.add_theme_constant_override("outline_size", 5)
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(title_l)
		# Their Deck: its ace, its name, and a tap opens the choice.
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.add_theme_stylebox_override("normal", UITheme.button_box(Color(0.02, 0.035, 0.08, 0.6), Color(1, 1, 1, 0.2), 23))
		chip.add_theme_stylebox_override("hover", UITheme.button_box(Color(0.06, 0.09, 0.2, 0.9), UITheme.ACCENT, 23))
		chip.add_theme_stylebox_override("pressed", UITheme.button_box(Color(0.06, 0.09, 0.2, 0.9), UITheme.ACCENT, 23))
		chip.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		chip.pressed.connect(func(): _open_deck(side))
		b.add_child(chip)
		var ace := TextureRect.new()
		ace.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ace.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ace.position = Vector2(14, 5)
		ace.size = Vector2(26, 36)
		ace.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(ace)
		var sub := UITheme.label("", 16, Color.WHITE, UITheme.semi_font())
		sub.position = Vector2(48, 11)
		sub.clip_text = true
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(sub)
		var arrow := UITheme.label("▾", 20, UITheme.TEXT_DIM)
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(arrow)
		var rec := UITheme.label("", 14, UITheme.TEXT_DIM)
		rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rec.clip_text = true
		rec.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rec.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		rec.add_theme_constant_override("outline_size", 4)
		rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(rec)
		# The seat being chosen says so, over their head.
		var ribbon := PanelContainer.new()
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ribbon.visible = false
		b.add_child(ribbon)
		var ribbon_l := UITheme.label("", 18, Color.WHITE, UITheme.title_font())
		ribbon_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ribbon.add_child(ribbon_l)
		_slots[side] = {"button": b, "portrait": pt, "name": name_l, "title": title_l, "sub": sub, "tag": tag,
				"tag_bg": tag_bg, "ace": ace, "glow": glow, "key": "", "ribbon": ribbon, "ribbon_l": ribbon_l,
				"medals": medals, "medals_bg": mbg, "chip": chip, "tag_icon": ticon, "arrow": arrow, "rec": rec, "front": 1.0, "full": false}
	_vs = UITheme.label("VS", 112, Color.WHITE, Comic.shout_font())
	_vs.position = Vector2(W / 2.0 - 70.0, STAGE_TOP + 150.0)
	_vs.z_index = 5
	_vs.size = Vector2(140, 120)
	_vs.pivot_offset = Vector2(70, 60)
	_vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vs.add_theme_color_override("font_outline_color", Color(Comic.INK, 0.9))
	_vs.add_theme_constant_override("outline_size", 10)
	_vs.add_theme_color_override("font_shadow_color", Color(UITheme.ACCENT, 0.7))
	_vs.add_theme_constant_override("shadow_offset_x", 0)
	_vs.add_theme_constant_override("shadow_offset_y", 0)
	_vs.add_theme_constant_override("shadow_outline_size", 26)
	_vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_vs)
	_layout_seats(false)


## Who sits where: the seats in this duel, left team then right team, each team's first duelist
## next to the middle. In a duel room played together (coop) the two people are the left team.
func _teams() -> Array:
	if not _tag_on():
		return [["me"], ["opp"]]
	if _net_tag_mode == "coop":
		return [["me", "opp"], ["mate", "opp2"]]
	return [["me", "mate"], ["opp", "opp2"]]


func _seat_rect(side: String) -> Rect2:
	var teams := _teams()
	if teams[0].size() == 1:
		return Rect2(Vector2(150, STAGE_TOP) if side == "me" else Vector2(1070, STAGE_TOP), Vector2(700, SEAT_H))
	for t in 2:
		var i: int = (teams[t] as Array).find(side)
		if i >= 0:
			var x0 := 50.0 if t == 0 else 1030.0
			return Rect2(Vector2(x0 + i * 420.0, STAGE_TOP), Vector2(420, SEAT_H))
	return Rect2(Vector2(-900, STAGE_TOP), Vector2(420, SEAT_H))


## Each seat to its place and size (sliding there when `animated`), and what is inside laid out.
func _layout_seats(animated := true) -> void:
	var teams := _teams()
	var tag: bool = (teams[0] as Array).size() > 1
	for side in _slots:
		var sl: Dictionary = _slots[side]
		var b: Button = sl["button"]
		var shown := false
		for t in teams:
			if side in t:
				shown = true
		b.visible = shown
		if not shown:
			continue
		var r := _seat_rect(side)
		b.size = r.size
		b.pivot_offset = r.size / 2.0
		if animated and b.position.distance_to(r.position) > 2.0:
			create_tween().tween_property(b, "position", r.position, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			b.position = r.position
		var w := r.size.x
		var name_l: Label = sl["name"]
		name_l.position = Vector2(10, FLOOR_Y + 4)
		name_l.size = Vector2(w - 20, 52)
		name_l.set_meta("base", 36 if tag else 48)
		var title_l: Label = sl["title"]
		title_l.position = Vector2(10, FLOOR_Y + 58)
		title_l.size = Vector2(w - 20, 26)
		var cw := minf(w - 60.0, 340.0)
		var chip: Button = sl["chip"]
		chip.position = Vector2((w - cw) / 2.0, FLOOR_Y + 86)
		chip.size = Vector2(cw, 46)
		(sl["sub"] as Label).size = Vector2(cw - 48 - 34, 24)
		(sl["arrow"] as Label).position = Vector2(cw - 30, 10)
		var rec: Label = sl["rec"]
		rec.position = Vector2(10, FLOOR_Y + 138)
		rec.size = Vector2(w - 20, 20)
		(sl["medals_bg"] as Control).position = Vector2(w - 110, 10)
		var glow: TextureRect = sl["glow"]
		glow.size = Vector2(w * 0.95, FLOOR_Y * 0.95)
		glow.position = Vector2(w * 0.025, FLOOR_Y * 0.08)
	if _vs:
		_vs.position = Vector2(W / 2.0 - 70.0, STAGE_TOP + (190.0 if tag else 150.0))
	if _quote:
		# (what the rival says, beside them: one against one only, there is room for it then)
		var orr := _seat_rect("opp")
		_quote.position = Vector2(orr.position.x + orr.size.x * 0.64, STAGE_TOP + 70.0)
		_quote.size = Vector2(orr.size.x * 0.34, 150)
	if _vs_cover != null and is_instance_valid(_vs_cover):
		var crect := _seat_rect("opp")
		_vs_cover.position = crect.position + Vector2(10, 10)
		_vs_cover.size = crect.size - Vector2(20, 20)
	if _backdrop:
		_backdrop.queue_redraw()


## The standing picture in its seat: feet on the floor, at the same scale for everybody; the seat
## being chosen (or a team's first duelist) a step forward and a little bigger.
func _place_seat(side: String, delta: float) -> void:
	var sl: Dictionary = _slots[side]
	var b: Button = sl["button"]
	if not b.visible:
		return
	var pt: TextureRect = sl["portrait"]
	var key := str(sl["key"])
	var tag: bool = (_teams()[0] as Array).size() > 1
	var want := 1.0
	if tag:
		var team: Array = _teams()[0] if side in _teams()[0] else _teams()[1]
		var lead := "me" if "me" in team else ("opp" if "opp" in team else "mate")
		var front := _picking if _picking in team else lead
		want = 1.0 if side == front else 0.86
	sl["front"] = lerpf(float(sl["front"]), want, 1.0 - exp(-delta * 9.0)) if delta > 0.0 else want
	var k := float(sl["front"])
	var w := b.size.x
	if bool(sl["full"]):
		var vh := Avatars.full_view(key)
		if vh <= 0.0:
			vh = 2.15
		var ppm := (PX_PER_M_TAG if tag else PX_PER_M) * k
		var h := vh * ppm
		var fs := Avatars.full_size()
		var pw := h * float(fs.x) / float(fs.y)
		pt.size = Vector2(pw, h)
		pt.position = Vector2((w - pw) / 2.0, FLOOR_Y - h + 6.0)
	else:
		# (no model: their drawn picture, waist up, standing in the same place)
		var hh := (FLOOR_Y - 10.0) * k
		var ww := hh * 512.0 / 640.0
		pt.size = Vector2(ww, hh)
		pt.position = Vector2((w - ww) / 2.0, FLOOR_Y - hh)
	pt.modulate = pt.modulate.lerp(Color.WHITE if k > 0.95 else Color(0.82, 0.84, 0.9), 0.2)
	pt.z_index = 1 if k > 0.95 else 0
func _peek_deck() -> void:
	var deck := _deck_of(_deck_for)
	if not CardData.has_deck(deck):
		Router.toast(Loc.t("Their deck needs the card database."))
		return
	Sfx.play("select", -4.0)
	var dp := DeckPeek.new(_seat_key(_deck_for), deck)
	dp.z_index = 200
	add_child(dp)


func _peek_mine() -> void:
	if not CardData.has_deck(_my_deck):
		return
	Sfx.play("select", -4.0)
	# (One of your own decks carries your name, a duelist's deck theirs.)
	var mine: bool = _my_deck == "custom" or _my_deck.begins_with("slot:")
	var dp := DeckPeek.new("player" if mine else _me, _my_deck)
	dp.z_index = 200
	add_child(dp)


func _deck_of(side: String) -> String:
	if side == "me":
		return _my_deck
	var base := str(Characters.get_char(_seat_key(side)).get("deck", ""))
	var d := _seat_deck(side)
	if d.begins_with("@"):
		return DeckTiers.with_version(base, d.substr(1))
	if d != "":
		return d
	return base


## The strongest monster in a deck: what goes on the panel as the duelist's ace.
func _deck_ace(deck_key: String) -> int:
	var best := 0
	var best_atk := -1
	for id in _unique(CardData.extra_list(deck_key) + CardData.deck_list(deck_key)):
		var d := CardData.get_card(id)
		if d.get("kind", "") in ["spell", "trap"]:
			continue
		if int(d.get("atk", 0)) > best_atk:
			best_atk = int(d.get("atk", 0))
			best = id
	return best


func _unique(ids: Array) -> Array:
	var seen := {}
	var out := []
	for id in ids:
		if not seen.has(id):
			seen[id] = true
			out.append(id)
	return out


## A long name ("Maximillion Pegasus") gets a smaller font instead of being cut off.
func _fit_font(l: Label, base: int) -> void:
	var f: Font = l.get_theme_font("font")
	var sz := base
	while sz > 24 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > l.size.x:
		sz -= 2
	l.add_theme_font_size_override("font_size", sz)


func _seat_key(side: String) -> String:
	return {"me": _me, "opp": _opp, "mate": _mate, "opp2": _opp2}.get(side, _opp)


func _refresh_slots() -> void:
	_layout_seats()
	var tag := _tag_on()
	for side in _slots:
		var sl: Dictionary = _slots[side]
		if not (sl["button"] as Control).visible:
			# (0.99.0) A seat out of sight forgets who was in it: its standing picture is let go
			# below, and when the seat comes back it must ask for a new one (it showed a white block).
			sl["key"] = ""
			(sl["portrait"] as TextureRect).texture = null
			_big_wait.erase(side)
			continue
		var key := _seat_key(side)
		if key == "":
			continue
		var info := Portraits.info(key)
		var col: Color = info.get("color", UITheme.ACCENT)
		var changed: bool = sl["key"] != key
		# The same duelist, but their picture was let go meanwhile (they left another seat): ask again.
		if not changed and bool(sl["full"]) and not _big_wait.has(side) and not Avatars.full_has(key):
			changed = true
		sl["key"] = key
		if changed or (sl["portrait"] as TextureRect).texture == null:
			_big_wait[side] = key
			if changed:
				# (the old picture goes at once: its stage may be let go below, and a picture whose
				# stage is gone shows as a white block)
				(sl["portrait"] as TextureRect).texture = null
				(sl["portrait"] as TextureRect).modulate.a = 0.0
		(sl["name"] as Label).text = str(info.get("short" if tag else "name", info.get("name", ""))).to_upper()
		_fit_font(sl["name"], int((sl["name"] as Label).get_meta("base", 48)))
		(sl["title"] as Label).text = Loc.t(str(info.get("title", "")))
		var deck_key := _deck_of(side)
		(sl["sub"] as Label).text = _deck_words(deck_key)
		(sl["chip"] as Button).tooltip_text = Loc.t("Change the Deck")
		var rec_bits: Array = []
		if side == "opp" and versus.is_empty():
			var rec := Collection.versus(key)
			if rec[0] + rec[1] > 0:
				rec_bits.append(Loc.t("%d W  %d L") % [rec[0], rec[1]])
			if rec[0] < 3 and not Collection.decks_owned.has(str(info.get("deck", ""))):
				rec_bits.append(Loc.t("Win %d more for their Deck") % (3 - rec[0]))
			var held: Array = Collection.medals(key)
			var mtext := ""
			for i in 3:
				mtext += "★" if held[i] else "☆"
			(sl["medals"] as Label).text = mtext
			var tips: Array = [Loc.t("Medals against %s") % str(info.get("short", key))]
			for i in 3:
				tips.append("%s %s: %s  (+%d DP)" % ["★" if held[i] else "☆", Loc.t(str(Collection.MEDALS[i]["name"])), Loc.t(str(Collection.MEDALS[i]["how"])), int(Collection.MEDALS[i]["dp"])])
			(sl["medals_bg"] as Control).tooltip_text = "\n".join(tips)
		elif side == "me":
			(sl["rec"] as Label).text = ""
			# (0.99.0, Raul: "it says Crossroads under my Deck and I do not know why".) It is the series
			# a duelist comes from; for your own duelist that is the game's name, which says nothing.
			var era := str(info.get("era", ""))
			if era != "" and era.to_lower() != "crossroads":
				rec_bits.append(era)
		(sl["rec"] as Label).text = "  ·  ".join(rec_bits)
		var ace := 0
		if side != "me":
			ace = int(Characters.get_char(key).get("ace", 0))
		if ace == 0 or CardData.get_card(ace).is_empty():
			ace = _deck_ace(deck_key)
		_card_pic(sl["ace"], ace)
		var active: bool = side == _picking
		(sl["glow"] as TextureRect).modulate = Color(col.lightened(0.1), 0.95 if active else 0.6)
		var rival: bool = side in _teams()[1]
		var tag_col: Color = Color("43d9ff") if rival else (Color("ffc23a") if active else Color(0.9, 0.92, 0.96))
		var tsb := UITheme.button_box(tag_col, Color(0, 0, 0, 0), 8)
		tsb.content_margin_left = 12
		tsb.content_margin_right = 12
		tsb.content_margin_top = 2
		tsb.content_margin_bottom = 2
		(sl["tag_bg"] as PanelContainer).add_theme_stylebox_override("panel", tsb)
		var tcol: Color = Color(0.02, 0.04, 0.08)
		(sl["tag"] as Label).add_theme_color_override("font_color", tcol)
		(sl["tag_icon"] as TextureRect).modulate = tcol
		(sl["tag"] as Label).text = _seat_word(side)
		if changed and _shown_once:
			var pb: Control = sl["button"]
			pb.scale = Vector2(0.97, 0.97)
			create_tween().tween_property(pb, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			# (a new face in the seat strikes their pose)
			get_tree().create_timer(0.35).timeout.connect(func():
				if is_instance_valid(self) and str(sl["key"]) == key:
					Avatars.full_act(key, ["challenge", "agree", "chat"][randi() % 3]))
	_shown_once = true
	# Pictures nobody shows any more are let go (and their models with them).
	var keep: Array = []
	for side in _slots:
		if (_slots[side]["button"] as Control).visible:
			keep.append(_seat_key(side))
	Avatars.full_keep(keep)
	_backdrop.queue_redraw()
	_repaint_world()


var _shown_once := false


## The word over a seat: YOU, PARTNER, OPPONENT, 2ND RIVAL (in a duel room, who is who).
func _seat_word(side: String) -> String:
	if _net_tag_mode == "coop":
		return {"me": Loc.t("YOU"), "opp": str(versus.get("name", Loc.t("PARTNER"))).to_upper(), "mate": Loc.t("1ST RIVAL"), "opp2": Loc.t("2ND RIVAL")}[side]
	if _net_tag_mode == "vs":
		return {"me": Loc.t("YOU"), "opp": str(versus.get("name", Loc.t("OPPONENT"))).to_upper(), "mate": Loc.t("YOUR PARTNER"), "opp2": Loc.t("THEIR PARTNER")}[side]
	if _tag_on():
		return {"me": Loc.t("YOU"), "mate": Loc.t("PARTNER"), "opp": Loc.t("1ST RIVAL"), "opp2": Loc.t("2ND RIVAL")}[side]
	return Loc.t("YOU") if side == "me" else Loc.t("OPPONENT")


## "Red-Eyes Deck" for a deck named "Red-Eyes"; a name that already says deck stays as it is.
func _deck_words(deck_key: String) -> String:
	var nm := Loc.t(CardData.deck_name(deck_key))
	if nm.to_lower().contains("deck") or nm.to_lower().contains("mazo"):
		return nm
	return Loc.t("%s Deck") % nm


## A line that would not fit gets a smaller font (down to `low`), then is cut.
func _shrink(l: Label, base: int, low: int) -> void:
	var f: Font = l.get_theme_font("font")
	var w := l.size.x if l.size.x > 10.0 else PANEL_SIZE.x - 44.0
	var sz := base
	while sz > low and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		sz -= 1
	l.add_theme_font_size_override("font_size", sz)


# ------------------------------------------------------------------ roster

var _pick_btns := {}
var _pick_title: Label


## Who the roster is choosing for, said loudly: two big switches over the roster.
func _build_picker() -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(1100, ROSTER_TOP)
	# (Its right end lines up with the roster's, whatever the language makes it measure.)
	box.resized.connect(func(): box.position.x = W - GRID_X - 18.0 - box.size.x)
	box.add_theme_constant_override("separation", 10)
	_root.add_child(box)
	_pick_title = UITheme.label("", 20, UITheme.TEXT_DIM, UITheme.semi_font())
	_pick_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(_pick_title)
	for side in ["me", "mate", "opp", "opp2"]:
		var b := Button.new()
		b.icon = UIIcons.tex({"me": "person", "mate": "pair", "opp": "swords", "opp2": "swords"}[side], 36)
		b.add_theme_constant_override("icon_max_width", 17)
		b.add_theme_constant_override("h_separation", 7)
		b.custom_minimum_size = Vector2(140, 42)
		b.visible = side in ["me", "opp"]
		b.focus_mode = Control.FOCUS_NONE       # (Tab / Y switches it; arrows stay in the roster)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func():
			_picking = side
			Sfx.play("card", -8.0)
			_refresh_pick())
		box.add_child(b)
		_pick_btns[side] = b


func _refresh_picker() -> void:
	if _pick_title == null:
		return
	_pick_title.text = Loc.t("You are picking:")
	_pick_title.visible = not _tag_on()      # (four switches in a Tag Duel: no room for the words)
	var seat_key := {"me": _me, "opp": _opp, "mate": _mate, "opp2": _opp2}
	for side in _pick_btns:
		var b: Button = _pick_btns[side]
		var on: bool = side == _picking
		b.visible = side in ["me", "opp"] or (_tag_on() and versus.is_empty())
		if not versus.is_empty() and side == "opp":
			b.visible = false
		b.custom_minimum_size.x = 116 if _tag_on() else 140
		b.add_theme_font_size_override("font_size", 15 if _tag_on() else 18)
		var col: Color = Portraits.info(str(seat_key[side])).get("color", UITheme.ACCENT)
		b.text = Loc.t({"me": "My duelist", "opp": "My opponent", "mate": "My partner", "opp2": "2nd rival"}[side])
		if _tag_on() and side == "opp":
			b.text = Loc.t("1st rival")
		var sb := UITheme._chip_box(col if on else Color(0.09, 0.13, 0.25, 0.94))
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(fc, (Comic.INK if col.get_luminance() > 0.45 else Color.WHITE) if on else UITheme.TEXT)
		for ic in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			b.add_theme_color_override(ic, (Comic.INK if col.get_luminance() > 0.45 else Color.WHITE) if on else UITheme.TEXT)
		b.tooltip_text = "Choose who you play as" if side == "me" else "Choose who you duel against"
	for side in _slots:
		var sl: Dictionary = _slots[side]
		var pb: Button = sl["button"]
		var on2: bool = side == _picking and pb.visible
		# The seat being chosen is lit, a ribbon over it says so; the others are a shade darker.
		pb.create_tween().tween_property(pb, "modulate", Color.WHITE if on2 or side == _picking else Color(0.8, 0.82, 0.9), 0.18)
		var col2: Color = Color("43d9ff") if side in _teams()[1] else Color("ffc23a")      # (0.99.0: the team's light, not the duelist's own color)
		var rb: PanelContainer = sl["ribbon"]
		rb.visible = on2
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = col2
		rsb.set_corner_radius_all(12)
		rsb.anti_aliasing = true
		rsb.content_margin_top = 4
		rsb.content_margin_bottom = 4
		rsb.content_margin_left = 14
		rsb.content_margin_right = 14
		rsb.shadow_color = Color(col2, 0.45)
		rsb.shadow_size = 12
		rb.add_theme_stylebox_override("panel", rsb)
		var rl: Label = sl["ribbon_l"]
		rl.text = "▼  " + Loc.t({"me": "PICKING YOUR DUELIST", "opp": "PICKING YOUR OPPONENT", "mate": "PICKING YOUR PARTNER", "opp2": "PICKING THE 2ND RIVAL"}[side]) + "  ▼"
		rl.add_theme_color_override("font_color", Comic.INK if col2.get_luminance() > 0.45 else Color.WHITE)
		var rw := minf(pb.size.x - 30.0, 380.0)
		rb.size = Vector2(rw, 34)
		rb.position = Vector2((pb.size.x - rw) / 2.0, 6)
		_fit_line_w(rl, 18, rw - 28.0)
		var tg: Control = sl["tag_bg"]
		tg.reset_size()
		tg.position = Vector2(14, 46.0 if on2 else 10.0)
		(sl["medals_bg"] as Control).position.y = 48.0 if on2 else 10.0


## A label's letters made smaller until its line fits `w`.
func _fit_line_w(l: Label, base: int, w: float) -> void:
	var f: Font = l.get_theme_font("font")
	var sz := base
	while sz > 11 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		sz -= 1
	l.add_theme_font_size_override("font_size", sz)


## Next to the title: today's set duel, and the way into the Knockout.
static var _daily := {}


func _build_extras() -> void:
	# (0.99.0 revamp) The other ways to play, small, together at the top right: today's set duel and
	# the Knockout. Their details are in their tips.
	if not is_inside_tree():
		return
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.position = Vector2(1200, 30)
	box.resized.connect(func(): box.position.x = W - 64.0 - box.size.x)
	_root.add_child(box)
	if str(_daily.get("day", "")) != Time.get_date_string_from_system():
		_daily = Knockout.daily()
	var day := _daily
	if not day.is_empty():
		var done := Knockout.daily_done()
		var opp := str(Characters.get_char(str(day["opponent"])).get("short", ""))
		var tw: Dictionary = day["twist"]
		var text := Loc.t(str(day["text"]))
		if text.contains("%s"):
			text = text % str(Characters.get_char(str(day["lender"])).get("short", ""))
		var b := _top_pill(Loc.t("Duel of the day"), "✓" if done else "+%d" % Knockout.DAILY_REWARD, UITheme.GOLD, "star")
		b.tooltip_text = "%s  ·  %s\n%s\n%s" % [Loc.t("vs %s") % opp, Loc.t(str(tw["name"])), text, (Loc.t("Already won today: you can play it again, it pays once a day.") if done
				else Loc.t("Win it for %d Duel Points. It pays once a day, and it changes at midnight.") % Knockout.DAILY_REWARD)]
		b.pressed.connect(func():
			if _starting:
				return
			_starting = true
			Router.match_state = {}
			Sfx.play("quest", -6.0)
			start.emit((Knockout.daily()["cfg"] as Dictionary).duplicate(true)))
		box.add_child(b)
	var held: Dictionary = Collection.record.get("trophies", {})
	var cups := int(held.get("1", 0)) + int(held.get("2", 0)) + int(held.get("3", 0))
	var k := _top_pill(Loc.t("Knockout"), "▸", UITheme.ACCENT, "trophy")
	var kline := Loc.t("Open the bracket") if not Knockout.running() else Loc.t("%s next") % Loc.t(Knockout.round_name())
	k.tooltip_text = kline + "\n" + ((Loc.t("Cups: %d") % cups + "\n") if cups > 0 else "") + Loc.t("Another mode: eight duelists, three rounds. Lose once and you are out. Opens the bracket screen.")
	k.pressed.connect(func():
		if _starting:
			return
		Sfx.play("click")
		knockout.emit())
	box.add_child(k)


## A small rounded button of the top row: what it is, and a little mark in its color.
func _top_pill(text: String, mark: String, col: Color, icon := "") -> Button:
	var b := Button.new()
	if icon != "":
		b.icon = UIIcons.tex(icon, 36)
		b.add_theme_constant_override("icon_max_width", 18)
		b.add_theme_color_override("icon_normal_color", col)
		b.add_theme_color_override("icon_hover_color", Color.WHITE)
		b.add_theme_constant_override("h_separation", 8)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text + "   " + mark
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, 48)
	var tpn := UITheme.button_box(Color(0.03, 0.05, 0.11, 0.86), Color("e0b85a", 0.75), 10)
	tpn.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", tpn)
	for st in ["hover", "pressed", "focus"]:
		var tph := UITheme.button_box(Color(0.1, 0.1, 0.18, 0.96), Color("ffd27a"), 10)
		tph.set_border_width_all(2)
		b.add_theme_stylebox_override(st, tph)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	return b


## (0.99.0 revamp) The kind of duel, by the title, where it is seen: 1 vs 1 or 2 vs 2 (Tag Duel). In a
## duel room the one who invited also has "2 vs CPU": the two of you as one team.
var _mode_segs := {}

func _build_mode_switch() -> void:
	if not versus.is_empty() and not versus.has("rid"):
		return
	var pill := PanelContainer.new()
	var psb := UITheme.button_box(Color(0.02, 0.035, 0.08, 0.9), Color(0.62, 0.72, 0.9, 0.35), 12)
	psb.set_border_width_all(2)
	psb.skew = Vector2(0.16, 0)
	psb.set_content_margin_all(5)
	psb.content_margin_left = 10
	psb.content_margin_right = 10
	pill.add_theme_stylebox_override("panel", psb)
	pill.position = Vector2(_header.position.x + _header.get_combined_minimum_size().x + 36.0, 30)
	_root.add_child(pill)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	pill.add_child(hb)
	var modes: Array = [["", "1 VS 1"], ["tag", "2 VS 2"]]
	if versus.has("rid"):
		modes = [["", "1 VS 1"], ["vs", "2 VS 2"], ["coop", Loc.t("2 VS CPU")]]
	for m in modes:
		var b := Button.new()
		b.text = str(m[1])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(124, 44)
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_font_override("font", UITheme.title_font())
		var mode := str(m[0])
		b.icon = UIIcons.tex("person" if mode == "" else "pair", 40)
		b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_constant_override("h_separation", 8)
		b.set_meta("icon_seg", true)
		b.pressed.connect(func():
			if _starting:
				return
			Sfx.play("click")
			if versus.has("rid"):
				if not bool(versus.get("host", false)):
					Router.toast(Loc.t("%s sets the teams of this Tag Duel.") % str(versus.get("name", "")), 3.0)
					return
				_set_net_tag(mode)
				return
			_set_tag(mode == "tag"))
		hb.add_child(b)
		_mode_segs[mode] = b
		if mode in ["tag", "vs"]:
			_tag_head = b
	# Two gold strokes leaning with it, running off the header (Raul's concept).
	var stripes := Control.new()
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripes.draw.connect(func():
		var x0 := pill.position.x + pill.size.x + 34.0
		for k in 2:
			var xx := x0 + k * 16.0
			stripes.draw_line(Vector2(xx + 20.0, 0), Vector2(xx - 2.0, STAGE_TOP - 4.0), Color("e0b85a", 0.85 - 0.35 * k), 4.0 - k, true))
	pill.resized.connect(stripes.queue_redraw)
	_root.add_child(stripes)
	pill.tooltip_text = Loc.t("A Tag Duel: you and a partner against two duelists. Each team shares its Life Points and its field; each duelist has their own Deck and hand, and the turns go round the four of you.")
	_refresh_tag()


func _extra_button(at: Vector2, sz: Vector2, col: Color, head: String, mid: String, foot: String, filled := false) -> Button:
	var b := Button.new()
	b.position = at
	b.size = sz
	UITheme.clip_safe(b)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus"]:
		var bg := Color(0.05, 0.08, 0.15, 0.96) if st != "hover" else Color(col.darkened(0.7), 0.98)
		if filled:
			bg = Color(col.darkened(0.5), 0.98) if st != "hover" else Color(col.darkened(0.3), 1.0)
		var sb := UITheme.button_box(bg, col if (filled or st in ["hover", "focus"]) else Color(col, 0.5), 14)
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override(st, sb)
	var rows := [[head, 15, Color.WHITE if filled else col, UITheme.semi_font(), 7.0], [mid, 21, Color.WHITE, UITheme.title_font(), 25.0], [foot, 14, Color(1, 1, 1, 0.8) if filled else UITheme.TEXT_DIM, null, 54.0]]
	for r in rows:
		var l := UITheme.label(str(r[0]), int(r[1]), r[2], r[3])
		l.position = Vector2(14, float(r[4]))
		l.size = Vector2(sz.x - 24.0, 24)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_meta("full_size", int(r[1]))
		b.add_child(l)
		_fit_line(l)
	_root.add_child(b)
	return b


## (0.99.0) A line on a small card shrinks its letters to fit its width (longer in Spanish) rather than
## being cut off; past the smallest size it ends in "...".
func _fit_line(l: Label) -> void:
	var full := int(l.get_meta("full_size", l.get_theme_font_size("font_size")))
	var font := l.get_theme_font("font")
	var size := full
	while size > 10 and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x - 2.0:
		size -= 1
	l.add_theme_font_size_override("font_size", size)


func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(GRID_X, ROSTER_TOP)
	row.add_theme_constant_override("separation", 6)
	_root.add_child(row)
	var tabs := [["", "ALL"]]
	for e in Characters.ERAS:
		tabs.append([e, e.to_upper()])
	for t in tabs:
		var era: String = t[0]
		var n := 0
		for k in Characters.ORDER:
			if era == "" or str(Characters.DATA[k]["era"]) == era:
				n += 1
		if era == "":
			n += 1        # (you, the first tile)
		_tab_counts[era] = n
		# The era's name, and how many duelists it has beside it, smaller and dimmer: "GX (9)".
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = Loc.t("%d duelists") % n
		var ec: Color = UITheme.ACCENT if era == "" else StoryEmblem.era_color(era)
		b.add_theme_stylebox_override("normal", UITheme.panel_box(Color(0.03, 0.05, 0.12, 0.78), 10, Color(ec, 0.4)))
		b.add_theme_stylebox_override("hover", UITheme.panel_box(Color(0.07, 0.1, 0.2, 0.92), 10, ec.lightened(0.2)))
		var lit := UITheme.panel_box(Color(ec.darkened(0.35), 0.96), 10, ec.lightened(0.35))
		lit.set_border_width_all(2)
		for st in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, lit)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 5)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(hb)
		var nl := UITheme.label(Loc.t(str(t[1])), 16, Color.WHITE, UITheme.title_font())
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(nl)
		var cl := UITheme.label("(%d)" % n, 13, Color(1, 1, 1, 0.55), UITheme.semi_font())
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(cl)
		var f1: Font = nl.get_theme_font("font")
		var f2: Font = cl.get_theme_font("font")
		b.custom_minimum_size = Vector2(f1.get_string_size(nl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				+ f2.get_string_size(cl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 30.0, 42)
		b.pressed.connect(func():
			Sfx.play("click", -6.0)
			_era = era
			_refresh_all())
		row.add_child(b)
		_tabs.append(b)


## Q / E (LB / RB): the era before or after.
func _step_era(d: int) -> void:
	var all: Array = [""] + Characters.ERAS
	_era = str(all[posmod(all.find(_era) + d, all.size())])
	Sfx.play("click", -6.0)
	_refresh_all()
	_focus_opp.call_deferred()


var _grid_keys: Array = []


func _cell_sig(key: String) -> String:
	return "%s|%s|%s|%s|%s|%s" % [key == _me, key == _opp, _picking, Collection.medals(key), _tag_on() and key == _mate, _tag_on() and key == _opp2]


func _refresh_grid() -> void:
	# Your own duelist is always the first tile, whoever you are choosing for.
	var keys: Array = ["player"]
	for k in Characters.ORDER:
		if _era == "" or Characters.DATA[k]["era"] == _era:
			keys.append(k)
	if keys == _grid_keys and _grid.get_child_count() == keys.size():
		# Same roster: only the tiles whose badge or frame changed are swapped. A pick is instant.
		for i in keys.size():
			var cell := _grid.get_child(i)
			var sig := _cell_sig(str(keys[i]))
			if str(cell.get_meta("sig", "")) != sig:
				var fresh := _roster_card(str(keys[i]))
				fresh.set_meta("sig", sig)
				_grid.remove_child(cell)
				cell.queue_free()
				_grid.add_child(fresh)
				_grid.move_child(fresh, i)
		return
	_grid_keys = keys
	_pending.clear()
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for key in keys:
		var card := _roster_card(key)
		card.set_meta("sig", _cell_sig(str(key)))
		_grid.add_child(card)


var _zoom_tiles: Array = []
var _zoom_t := 1.5


## Fill a roster tile with the duelist's head and shoulders. The portrait itself is framed wide
## enough for the tallest hair, which left most faces small in a tile this size; here the
## picture is scaled up so about 0.92 m shows top to bottom, with the head just above the middle.
func _fit_tile(pt: TextureRect, key: String) -> void:
	if not Avatars.has_avatar(key):
		pt.size = Vector2(CELL.x, CELL.x * 640.0 / 512.0)
		pt.position = Vector2(0, 2)
		return
	# Every duelist at the same scale (190 px to the metre) with the head at the same height,
	# so the grid reads as a line-up: faces big, level with each other, whatever the hair.
	var h := Avatars.portrait_view(key) * 190.0
	var w := h * 512.0 / 640.0
	pt.size = Vector2(w, h)
	pt.position = Vector2((CELL.x - w) / 2.0, 64.0 - h * 0.5)


## The two big pictures: head and shoulders, the same size and the same place for everybody.
func _fit_slot(pt: TextureRect, key: String) -> void:
	if not Avatars.has_avatar(key):
		pt.size = Vector2(PANEL_SIZE.x, PANEL_SIZE.x * 640.0 / 512.0)
		pt.position = Vector2(0, 6)
		return
	var h := Avatars.portrait_view(key) * PANEL_SIZE.y / 1.0
	var w := h * 512.0 / 640.0
	pt.size = Vector2(w, h)
	pt.position = Vector2((PANEL_SIZE.x - w) / 2.0, PANEL_SIZE.y * 0.47 - h * 0.5)


func _roster_card(key: String) -> Control:
	var info := Portraits.info(key)
	var has_deck := key == "player" or Characters.available(key)
	var met := Unlocks.opponent(key) or not versus.is_empty()      # (Multiplayer: everyone, as nothing is won)
	var ok := has_deck and met
	var b := Button.new()
	b.custom_minimum_size = CELL
	b.flat = true      # (no square clip: it would cut the picked card's glow into dark square corners)
	b.set_meta("key", key)
	b.tooltip_text = "%s\n%s" % [info.get("name", ""), Loc.t(str(info.get("title", "")))] if met else Unlocks.opponent_why(key)
	if met and key != "player":
		var held: Array = Collection.medals(key)
		for i in 3:
			b.tooltip_text += "\n%s  %s: %s" % ["★" if held[i] else "☆", Loc.t(str(Collection.MEDALS[i]["name"])), Loc.t(str(Collection.MEDALS[i]["how"]))]
	var is_me := key == _me
	var is_opp := key == _opp
	var chosen := (is_me and _picking == "me") or (is_opp and _picking == "opp") or (_tag_on() and ((key == _mate and _picking == "mate") or (key == _opp2 and _picking == "opp2")))
	var col: Color = info.get("color", UITheme.ACCENT)
	# (0.99.0 revamp) A rounded card: everything inside is cut to its shape, a soft wash of their
	# color behind them, the name on a fade at the foot; the one picked glows in its color.
	var none := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, none)
	# Everyone in this duel is marked: your side in your team's color, theirs in red; the seat being
	# chosen glows brightest. (The glow is a piece of its own behind the card: on the card itself the
	# card's cut would reach into it and let the inside spill past the rounded edge.)
	var seat_of := ""
	for sd in (["me", "mate", "opp", "opp2"] if _tag_on() else ["me", "opp"]):
		if _seat_key(sd) == key and seat_of == "":
			seat_of = sd
	var in_duel := seat_of != ""
	var mark: Color = (Color("43d9ff") if seat_of in ["me", "mate"] else Color("ff5a6e")) if in_duel else col
	if chosen:
		mark = col.lightened(0.2)
	if in_duel:
		var halo := Panel.new()
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(mark, 0.9)
		hsb.set_corner_radius_all(16)
		hsb.anti_aliasing = true
		hsb.shadow_color = Color(mark, 0.75 if chosen else 0.5)
		hsb.shadow_size = 10 if chosen else 7
		halo.add_theme_stylebox_override("panel", hsb)
		halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		halo.offset_left = -3
		halo.offset_top = -3
		halo.offset_right = 3
		halo.offset_bottom = 3
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(halo)
	var card := Panel.new()
	var cmask := StyleBoxFlat.new()
	cmask.bg_color = Color(0.05, 0.075, 0.15, 1)
	cmask.set_corner_radius_all(14)
	cmask.anti_aliasing = true
	card.add_theme_stylebox_override("panel", cmask)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(card)
	var tint := TextureRect.new()
	var tg := Gradient.new()
	tg.colors = PackedColorArray([Color(col.darkened(0.25), 0.85), Color(col.darkened(0.75), 0.9)])
	var tgt := GradientTexture2D.new()
	tgt.gradient = tg
	tgt.fill_from = Vector2(0.5, 0)
	tgt.fill_to = Vector2(0.5, 1)
	tint.texture = tgt
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tint.stretch_mode = TextureRect.STRETCH_SCALE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tint)
	var pt := TextureRect.new()
	if Portraits._cache.has(key):
		pt.texture = Portraits.get_portrait(key)
	else:
		_pending.append([pt, key])
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_SCALE
	pt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pt.set_meta("key", key)
	_fit_tile(pt, key)
	_zoom_tiles.append(pt)
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (0.99.0) Cut to the card's own box too: tall hair came out over the card's top edge.
	var pbox := Control.new()
	pbox.clip_contents = true
	pbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pbox)
	pbox.add_child(pt)
	var band := TextureRect.new()
	var bg2 := Gradient.new()
	bg2.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	bg2.colors = PackedColorArray([Color(Comic.INK, 0.0), Color(Comic.INK, 0.7), Color(Comic.INK, 0.95)])
	var bgt := GradientTexture2D.new()
	bgt.gradient = bg2
	bgt.fill_from = Vector2(0.5, 0)
	bgt.fill_to = Vector2(0.5, 1)
	band.texture = bgt
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.anchor_top = 1.0
	band.anchor_right = 1.0
	band.anchor_bottom = 1.0
	band.offset_top = -44
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(band)
	var n := UITheme.label(("YOU" if key == "player" else str(info.get("short", ""))).to_upper(), 18, Color.WHITE, UITheme.title_font())
	n.position = Vector2(6, 18)
	n.size = Vector2(CELL.x - 12, 26)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = false      # (a long name may run to the card's edge: the card itself cuts it)
	n.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	n.add_theme_constant_override("outline_size", 5)
	# (0.80.0) A long name (HASSLEBERRY) gets a smaller size instead of being cut off.
	var nf: Font = UITheme.title_font()
	var fs := 18
	while fs > 9 and nf.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > CELL.x - 20:
		fs -= 1
	if fs != 18:
		n.add_theme_font_size_override("font_size", fs)
		n.position.y += (18 - fs) * 0.5
	band.add_child(n)
	# A thin line of their color under the name, and the rim on top of it all.
	var stripe := ColorRect.new()
	stripe.color = col
	stripe.anchor_top = 1.0
	stripe.anchor_right = 1.0
	stripe.anchor_bottom = 1.0
	stripe.offset_top = -3
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stripe)
	var rim := Panel.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0, 0, 0, 0)
	rsb.set_corner_radius_all(14)
	rsb.anti_aliasing = true
	rsb.border_color = Color(1, 1, 1, 0.55) if chosen else (Color(1, 1, 1, 0.25) if in_duel else Color(1, 1, 1, 0.1))
	rsb.set_border_width_all(1)
	rim.add_theme_stylebox_override("panel", rsb)
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(rim)
	b.focus_entered.connect(func():
		rsb.border_color = col.lightened(0.25)
		rsb.set_border_width_all(3))
	b.focus_exited.connect(func():
		rsb.border_color = Color(1, 1, 1, 0.55) if chosen else (Color(1, 1, 1, 0.25) if in_duel else Color(1, 1, 1, 0.1))
		rsb.set_border_width_all(1))
	# The medals you hold against them: three pips over the name band.
	if key != "player" and met:
		var got: Array = Collection.medals(key)
		for i in 3:
			var pip := Panel.new()
			var on: bool = got[i]
			var mc: Color = Collection.MEDALS[i]["color"]
			var ps := StyleBoxFlat.new()
			ps.bg_color = mc if on else Color(0, 0, 0, 0.55)
			ps.border_color = Color(0, 0, 0, 0.85) if on else Color(1, 1, 1, 0.28)
			ps.set_border_width_all(1)
			ps.set_corner_radius_all(6)
			pip.add_theme_stylebox_override("panel", ps)
			pip.size = Vector2(11, 11)
			pip.position = Vector2(CELL.x - 18 - (2 - i) * 14, 8)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(pip)
	var badges := []
	if is_me:
		badges.append(["YOU", UITheme.ACCENT])
	if is_opp:
		badges.append(["RIVAL", UITheme.DANGER])
	if _tag_on() and key == _mate and not is_me:
		badges.append(["ALLY", Color("5cf08a")])      # (0.99.0: "TAG" read as "RELEVO", which said nothing)
	if _tag_on() and key == _opp2 and not is_opp:
		badges.append(["RIVAL", UITheme.DANGER])
	var bx := 6.0
	for bd in badges:
		var chip := PanelContainer.new()
		var csb := UITheme.button_box(bd[1], Color(0, 0, 0, 0), 6)
		csb.content_margin_left = 7
		csb.content_margin_right = 7
		csb.content_margin_top = 0
		csb.content_margin_bottom = 0
		chip.add_theme_stylebox_override("panel", csb)
		chip.position = Vector2(bx, 6)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(UITheme.label(Loc.t(str(bd[0])), 14, Color(0.02, 0.04, 0.08), UITheme.title_font()))
		b.add_child(chip)
		bx += chip.get_combined_minimum_size().x + 4.0
	if not ok:
		pt.modulate = Color(0.3, 0.3, 0.36)
		card.modulate = Color(0.62, 0.62, 0.7)
		# Two different reasons, said as what they are. (Everybody you had not beaten yet used
		# to say "Needs the card database", with the database sitting right there.)
		var why := "Needs the\ncard database"
		if has_deck:
			why = "LOCKED"      # (0.99.0 revamp: how to win them is in the tip)
		var lock := UITheme.label(why, 13, Color(0.92, 0.94, 1.0, 0.85), UITheme.semi_font())
		lock.position = Vector2(0, 6 if badges.is_empty() else 26)
		lock.size = Vector2(CELL.x, 20)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		lock.add_theme_constant_override("outline_size", 4)
		lock.add_theme_constant_override("line_spacing", -3)
		b.add_child(lock)
	b.pressed.connect(func():
		if not ok:
			if has_deck:
				Router.toast("%s  ·  %s" % [str(info.get("short", "")), Unlocks.opponent_why(key)], 3.2)
			else:
				Router.toast(Loc.t("Download the full card database to unlock %s") % info.get("short", ""))
			return
		_choose(key))
	b.mouse_entered.connect(func():
		b.pivot_offset = b.size / 2.0
		b.z_index = 2
		create_tween().tween_property(b, "scale", Vector2(1.08, 1.08), 0.1))
	b.mouse_exited.connect(func():
		b.z_index = 0
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	return b


func _choose(key: String) -> void:
	if not versus.is_empty():
		StartLog.say("multiplayer: picked %s (was %s)" % [key, _me])      # (0.97.9: the iPad would not go back to YOU)
		_picking = "me"      # (Multiplayer: the other side is a person, who picks for themselves)
		if _vs_rule == "own" and key != "player":
			Sfx.play("error", -8.0)
			Router.toast(Loc.t("This duel is with your own duelist and your own decks."), 3.0)
			return
		if _vs_rule == "anime":
			var picks := _anime_picks(key)
			if picks.is_empty():
				Sfx.play("error", -8.0)
				Router.toast(Loc.t("Anime decks only: pick a duelist from the shows."), 3.0)
				return
			_me = key
			if not picks.has(_my_deck):
				_my_deck = str(picks[0])
			Sfx.play("card", -6.0)
			_refresh_pick()
			return
	if _tag_on() and _picking in ["mate", "opp2"]:
		# (0.99.0) A Tag Duel seat: your partner, or their second duelist. Nobody sits twice.
		if key == "player":
			Sfx.play("error", -8.0)
			Router.toast(Loc.t("That seat is for another duelist: you are already in this duel."), 3.0)
			return
		if key in [_me, _opp] or (_picking == "mate" and key == _opp2) or (_picking == "opp2" and key == _mate):
			Sfx.play("error", -8.0)
			Router.toast(Loc.t("%s is already in this duel. Pick somebody else.") % str(Portraits.info(key).get("short", key)), 3.0)
			return
		if _picking == "mate":
			_mate = key
			_mate_deck = _default_their_deck(key)
		else:
			_opp2 = key
			_opp2_deck = _default_their_deck(key)
		Sfx.play("card", -6.0)
		_refresh_pick()
		return
	if key == "player":
		# Tapping your own duelist always puts you back in the YOU seat, with your own deck.
		_me = "player"
		_my_deck = Collection.active_deck()
		if not CardData.has_deck(_my_deck):
			_my_deck = "echo"
		_picking = "opp" if versus.is_empty() else "me"
	elif _picking == "me":
		_me = key
		if key != "player":
			_my_deck = Characters.get_char(key)["deck"]
		_picking = "opp" if versus.is_empty() else "me"
	else:
		_opp = key
		if _their_deck == "" or _their_deck.begins_with("@"):
			_their_deck = _default_their_deck(_opp)
	Sfx.play("card", -6.0)
	_refresh_pick()


## After a pick: just the two big slots, the tiles that changed, and what depends on who is
## dueling. Nothing is rebuilt, so the tap answers at once.
func _refresh_pick() -> void:
	_tag_fix()
	_refresh_tag()
	_refresh_slots()
	_refresh_picker()
	_refresh_grid()
	_fill_my_decks()
	_refresh_deck_row()
	_refresh_setup()
	_refresh_versions()


## YOUR DECK: the deck of the duelist you play as (when that is not you), and your own saved
## decks. Nothing else: no list of every deck in the game.
func _fill_my_decks() -> void:
	if _deck_pick == null:
		return
	if _me != "player":
		# Playing as a duelist: one of the three versions of their own deck (the cards above).
		if _version_in(_me, _my_deck) == "":
			_my_deck = _base_of(_me)
		return
	_deck_pick.clear()
	_deck_keys.clear()
	if _me != "player":
		var own := str(Characters.get_char(_me).get("deck", ""))
		if CardData.has_deck(own):
			_deck_keys.append(own)
			_deck_pick.add_item(Loc.t("%s's own deck") % str(Characters.get_char(_me).get("short", _me)))
	# The deck you have open first (side-decking in a Match works with that one), then the others.
	if CardData.has_deck("custom"):
		_deck_keys.append("custom")
		_deck_pick.add_item(Loc.t("My deck: %s") % CardData.deck_name("custom"))
	for md in Collection.my_decks():
		if not md["open"]:
			_deck_keys.append(str(md["key"]))
			_deck_pick.add_item(Loc.t("My deck: %s") % str(md["name"]))
	if _deck_keys.is_empty() and CardData.has_deck("echo"):
		_deck_keys.append("echo")
		_deck_pick.add_item(CardData.deck_name("echo"))
	if not _deck_keys.has(_my_deck) and not _deck_keys.is_empty():
		_my_deck = _deck_keys[0]
	_deck_pick.select(maxi(0, _deck_keys.find(_my_deck)))


func _random_opponent() -> void:
	var pool := []
	for k in Characters.ORDER:
		if Characters.available(k) and Unlocks.opponent(k) and k != _opp:
			pool.append(k)
	if pool.is_empty():
		return
	_picking = "opp"
	_opp = pool[randi() % pool.size()]
	if _their_deck == "" or _their_deck.begins_with("@"):
		_their_deck = _default_their_deck(_opp)
	Sfx.play("card", -6.0)
	_refresh_pick()


# ------------------------------------------------------------------ match setup

func _section(v: VBoxContainer, text: String) -> Label:
	var l := UITheme.label(Loc.t(text), 15, UITheme.ACCENT, UITheme.semi_font())
	v.add_child(l)
	return l


## A glass card on the right: a clean section with its heading.
func _glass_card(parent: Control, head: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := UITheme.panel_box(Color(0.03, 0.05, 0.12, 0.74), 16, Color(1, 1, 1, 0.14))
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", sb)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	pc.add_child(v)
	if head != "":
		var hrow := HBoxContainer.new()
		hrow.name = "Head"
		hrow.add_theme_constant_override("separation", 10)
		v.add_child(hrow)
		var hl := UITheme.label(Loc.t(head), 15, UITheme.ACCENT, UITheme.semi_font())
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hrow.add_child(hl)
	return v


func _small_button(text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = Loc.t(text)
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(0, 30)
	for st in ["normal", "hover", "focus", "pressed"]:
		var sb := UITheme.panel_box(Color(0.06, 0.09, 0.18, 0.9) if st == "normal" else Color(0.09, 0.13, 0.25, 0.95), 10,
				Color(1, 1, 1, 0.2) if st == "normal" else UITheme.ACCENT)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(act)
	return b


func _build_setup() -> void:
	# (0.99.0 revamp) What the duel is played with lives in a slim bar along the bottom: the
	# difficulty, the rules and the field at a glance (each opens its own panel), and DUEL!.
	# The Decks are chosen under each duelist (their chip opens the Deck panel).
	_quote = UITheme.label("", 18, Color.WHITE)
	_quote.clip_text = true
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.max_lines_visible = 5
	_quote.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quote.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_quote.add_theme_constant_override("outline_size", 6)
	_quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote.z_index = 3
	_root.add_child(_quote)
	_build_pop()
	var v: VBoxContainer = _pop_pages["mine"]

	# ---- (0.99.0, Raul's Deck panel) The choices as a column of cards on the left (the ace, how
	# strong, what it is called; the one picked is outlined and ticked), and on the right the ace
	# big, the name and "See deck". The same panel for a CPU's Deck and for yours.
	_deck_pick = OptionButton.new()      # (kept out of sight: the list of your Decks is filled through it)
	_deck_pick.visible = false
	v.add_child(_deck_pick)
	var mine_ui := _deck_panel(v, _peek_mine)
	_my_cards = mine_ui["list"]
	_mine_side = mine_ui
	_mine_box = VBoxContainer.new()
	_mine_box.add_theme_constant_override("separation", 6)
	(mine_ui["extra"] as VBoxContainer).add_child(_mine_box)
	_deck_row = HBoxContainer.new()
	_deck_row.add_theme_constant_override("separation", 6)
	_deck_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_deck_row.custom_minimum_size = Vector2(0, 62)
	_mine_box.add_child(_deck_row)
	_deck_note = UITheme.label("", 15, UITheme.TEXT_DIM)
	_deck_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deck_note.custom_minimum_size = Vector2(520, 0)
	_mine_box.add_child(_deck_note)

	var theirs_ui := _deck_panel(_pop_pages["theirs"], _peek_deck)
	_their_cards = theirs_ui["list"]
	_their_side = theirs_ui
	_theirs_card = _pop_pages["theirs"]
	_their_other = OptionButton.new()
	_their_other.add_theme_font_size_override("font_size", 19)
	_their_other.custom_minimum_size = Vector2(400, 54)
	_their_other.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_their_other.fit_to_longest_item = false
	_their_other.tooltip_text = Loc.t("Or give them one of your own decks (to see how it plays from the other side).")
	for st in ["normal", "hover", "pressed", "focus"]:
		var obs := UITheme.button_box(Color(0.09, 0.125, 0.22, 0.95) if st == "normal" else Color(0.14, 0.19, 0.33, 1.0), Color(0.62, 0.7, 0.86, 0.3) if st == "normal" else POP_GOLD, 10)
		obs.content_margin_left = 22
		obs.content_margin_right = 14
		_their_other.add_theme_stylebox_override(st, obs)
	_their_other_keys = [""]
	_their_other.add_item(Loc.t("Their own deck"))
	for md in Collection.my_decks():
		_their_other_keys.append(str(md["key"]))
		_their_other.add_item(Loc.t("My deck: %s") % str(md["name"]))
	_their_other.item_selected.connect(func(i):
		if i == 0:
			if not _seat_deck(_deck_for).begins_with("@"):
				_set_seat_deck(_deck_for, "")
		else:
			_set_seat_deck(_deck_for, str(_their_other_keys[i]))
		Sfx.play("card", -8.0)
		_refresh_slots()
		_refresh_versions())
	_their_other.visible = false
	_pop_head.add_child(_their_other)
	_pop_head.move_child(_their_other, _pop_head.get_child_count() - 2)      # (before the X)

	# ---- THE FIELD (0.99.0, Raul's panel): the chosen one big on the left, all of them on the right.
	var fpage: VBoxContainer = _pop_pages["field"]
	fpage.add_theme_constant_override("separation", 16)
	_field_card = fpage
	_field_swatch = ColorRect.new()
	var fcols := HBoxContainer.new()
	fcols.add_theme_constant_override("separation", 26)
	fpage.add_child(fcols)
	var fl := VBoxContainer.new()
	fl.add_theme_constant_override("separation", 14)
	fl.custom_minimum_size = Vector2(600, 0)
	fcols.add_child(fl)
	var pmask := Panel.new()
	var pmsb := StyleBoxFlat.new()
	pmsb.bg_color = Color.WHITE
	pmsb.set_corner_radius_all(14)
	pmsb.anti_aliasing = true
	pmask.add_theme_stylebox_override("panel", pmsb)
	pmask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	pmask.custom_minimum_size = Vector2(600, 338)
	pmask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(pmask)
	_field_big = TextureRect.new()
	_field_big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_field_big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_field_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pmask.add_child(_field_big)
	var atag := PanelContainer.new()
	var atsb := StyleBoxFlat.new()
	atsb.bg_color = POP_GOLD
	atsb.set_corner_radius_all(18)
	atsb.content_margin_left = 14
	atsb.content_margin_right = 18
	atsb.content_margin_top = 5
	atsb.content_margin_bottom = 5
	atag.add_theme_stylebox_override("panel", atsb)
	atag.position = Vector2(18, 18)
	atag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pmask.add_child(atag)
	var ath := HBoxContainer.new()
	ath.add_theme_constant_override("separation", 8)
	atag.add_child(ath)
	ath.add_child(UIIcons.rect("gear", 24.0, Color(0.06, 0.05, 0.02)))
	ath.add_child(Comic.label(Loc.t("Automatic").to_upper(), 19, Color(0.06, 0.05, 0.02), 0))
	_field_auto_tag = atag
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 14)
	fl.add_child(nrow)
	var nbar := ColorRect.new()
	nbar.color = POP_GOLD
	nbar.custom_minimum_size = Vector2(6, 40)
	nbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nrow.add_child(nbar)
	_field_big_name = Comic.label("", 36, Color.WHITE, 4)
	nrow.add_child(_field_big_name)
	_pop_divider(fl, Color(1, 1, 1, 0.2))
	var irow := HBoxContainer.new()
	irow.add_theme_constant_override("separation", 12)
	fl.add_child(irow)
	var iic := UIIcons.rect("info", 26.0, Color(0.8, 0.85, 0.95, 0.9))
	iic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	irow.add_child(iic)
	_field_blurb = UITheme.label("", 19, Color(0.82, 0.86, 0.95, 0.95))
	_field_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_field_blurb.custom_minimum_size = Vector2(540, 56)
	irow.add_child(_field_blurb)
	var fr := VBoxContainer.new()
	fr.add_theme_constant_override("separation", 10)
	fcols.add_child(fr)
	var fhead := HBoxContainer.new()
	fr.add_child(fhead)
	fhead.add_child(Comic.label(Loc.t("FIELD"), 21, Color.WHITE, 2))
	_field_name = UITheme.label("", 17, UITheme.TEXT, UITheme.semi_font())
	_field_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_field_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhead.add_child(_field_name)
	var asc := ScrollContainer.new()
	asc.custom_minimum_size = Vector2(1030, 500)
	asc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	fr.add_child(asc)
	var agrid := GridContainer.new()
	agrid.columns = 5
	agrid.add_theme_constant_override("h_separation", 10)
	agrid.add_theme_constant_override("v_separation", 10)
	asc.add_child(agrid)
	for key in ["auto"] + FieldThemes.ORDER:
		agrid.add_child(_arena_tile(str(key)))
	_pop_divider(fpage, Color(0.62, 0.7, 0.86, 0.35))
	var fbtns := HBoxContainer.new()
	fbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	fbtns.add_theme_constant_override("separation", 36)
	fpage.add_child(fbtns)
	var fcancel := UIShell.line_button(Loc.t("Cancel"), Color(1, 1, 1, 0.6), Vector2(340, 62))
	fcancel.pressed.connect(_close_pop)
	fbtns.add_child(fcancel)
	var fok := UIShell.gold_button(Loc.t("Confirm field"), "check", Vector2(430, 62))
	fok.pressed.connect(func():
		_field = _field_pending
		Sfx.play("card", -10.0)
		_refresh_setup()
		_close_pop())
	fbtns.add_child(fok)

	# ---- THE BAR along the bottom.
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())      # (no box: a few light things on the floor of the screen)
	bar.position = Vector2(GRID_X, BAR_TOP)
	bar.size = Vector2(W - 2.0 * GRID_X, 80)
	_root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(row)
	# Each chip shows what is set now; a tap opens the choice.
	var dchip := _bar_chip("DIFFICULTY", 0, func(): _open_pop("difficulty", Loc.t("DIFFICULTY")), "gear")
	_dif_card = dchip
	row.add_child(dchip)
	var dpage: VBoxContainer = _pop_pages["difficulty"]
	dpage.add_theme_constant_override("separation", 16)
	var dbar: Array = _seg_bar(3, 76.0, 30)
	dpage.add_child(dbar[0])
	for i in 3:
		var db: Button = dbar[1][i]
		db.text = ["Easy", "Normal", "Hard"][i]
		db.pressed.connect(func():
			_difficulty = i + 1
			Settings.free_difficulty = _difficulty
			Settings.save_settings()
			_refresh_setup()
			_close_pop())
		db.mouse_entered.connect(func(): _diff_hint(i + 1))
		db.focus_entered.connect(func(): _diff_hint(i + 1))
		_diff_btns.append(db)
	_diff_note = UITheme.label("", 21, UITheme.TEXT)
	_diff_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_note.custom_minimum_size = Vector2(960, 64)
	dpage.add_child(_diff_note)
	_pop_divider(dpage)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 22)
	dpage.add_child(prow)
	var pic_i := UIIcons.rect("cards", 40.0, POP_CYAN)
	pic_i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(pic_i)
	var pdv := ColorRect.new()
	pdv.color = Color(POP_CYAN, 0.7)
	pdv.custom_minimum_size = Vector2(2, 50)
	pdv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(pdv)
	var pl := UITheme.label(Loc.t("DUEL POINTS"), 24, Color.WHITE, UITheme.title_font())
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(pl)
	var pbox := PanelContainer.new()
	var pbs := UITheme.button_box(Color(0.05, 0.07, 0.135, 0.92), Color(0.62, 0.7, 0.86, 0.35), 10)
	pbs.set_border_width_all(2)
	pbs.content_margin_left = 40
	pbs.content_margin_right = 40
	pbs.content_margin_top = 10
	pbs.content_margin_bottom = 10
	pbox.add_theme_stylebox_override("panel", pbs)
	prow.add_child(pbox)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 40)
	pbox.add_child(ph)
	_reward = UITheme.label("", 25, POP_GOLD, UITheme.title_font())
	ph.add_child(_reward)
	var pmid := ColorRect.new()
	pmid.color = Color(POP_CYAN, 0.6)
	pmid.custom_minimum_size = Vector2(2, 26)
	pmid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(pmid)
	_reward2 = UITheme.label("", 25, POP_GOLD, UITheme.title_font())
	ph.add_child(_reward2)
	_rules_chip = _bar_chip("RULES", 0, func(): _open_pop("rules", Loc.t("DUEL RULES")), "cards")
	row.add_child(_rules_chip)
	# The field: its picture (they are good to look at), its name on it; a tap opens them all.
	_field_chip = Button.new()
	_field_chip.custom_minimum_size = Vector2(290, 76)
	_field_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_field_chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_field_chip.tooltip_text = Loc.t("Choose the field")
	for st in ["normal", "pressed"]:
		_field_chip.add_theme_stylebox_override(st, _bar_box(false))
	for st in ["hover", "focus"]:
		_field_chip.add_theme_stylebox_override(st, _bar_box(true))
	_field_chip.pressed.connect(func(): _open_pop("field", Loc.t("SELECT FIELD")))
	var fmask := Panel.new()
	var fmsb := StyleBoxFlat.new()
	fmsb.bg_color = Color.WHITE
	fmsb.set_corner_radius_all(10)
	fmsb.anti_aliasing = true
	fmask.add_theme_stylebox_override("panel", fmsb)
	fmask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	fmask.position = Vector2(2, 2)
	fmask.size = Vector2(286, 72)
	fmask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_chip.add_child(fmask)
	var fpic := TextureRect.new()
	fpic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fpic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fpic.size = fmask.size
	fpic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fmask.add_child(fpic)
	var fshade := TextureRect.new()
	var fg := Gradient.new()
	fg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	fg.colors = PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.15), Color(0.01, 0.02, 0.05, 0.85)])
	var fgt := GradientTexture2D.new()
	fgt.gradient = fg
	fgt.fill_from = Vector2(0.5, 0)
	fgt.fill_to = Vector2(0.5, 1)
	fshade.texture = fgt
	fshade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fshade.stretch_mode = TextureRect.STRETCH_SCALE
	fshade.size = fmask.size
	fshade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fmask.add_child(fshade)
	var fic := UIIcons.rect("arena", 16.0, Color.WHITE)
	fic.position = Vector2(12, 51)
	_field_chip.add_child(fic)
	var fname := UITheme.label("", 15, Color.WHITE, UITheme.semi_font())
	fname.position = Vector2(34, 48)
	fname.size = Vector2(220, 22)
	fname.clip_text = true
	fname.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fname.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	fname.add_theme_constant_override("outline_size", 5)
	fname.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_chip.add_child(fname)
	var far := UITheme.label("▾", 18, Color.WHITE)
	far.position = Vector2(264, 46)
	far.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	far.add_theme_constant_override("outline_size", 5)
	far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_chip.add_child(far)
	_field_chip.set_meta("pic", fpic)
	_field_chip.set_meta("line", fname)
	row.add_child(_field_chip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)

	# ---- RULES: how the duel is played, then the house rules (each button steps through its choices).
	var rul: VBoxContainer = _pop_pages["rules"]
	rul.add_theme_constant_override("separation", 12)
	_rules_card = rul
	_match_btn = CheckButton.new()
	_turbo_btn = CheckButton.new()
	_fate_off_btn = CheckButton.new()
	_fate_off_btn.button_pressed = not Settings.destiny_draw
	_engine_btn = CheckButton.new()
	# (The rules engine runs every duel now; Settings has the switch back to the classic rules.)
	_engine_btn.button_pressed = true
	var groups: Array = [[_turbo_btn, "TYPE", ["Standard", "Turbo Duel"], ["A normal duel at the table.", "Both duelists ride runners. Spells need Speed Counters."], "layers"],
			[_match_btn, "LENGTH", ["1 duel", "Best of 3"], ["One duel decides it.", "First to win two duels. You can swap Side Deck cards between duels."], "clock"],
			[_fate_off_btn, "DESTINY DRAW", ["On", "Off"], ["Once per duel, at 2000 Life Points or less (or under half of your opponent's), you choose the card you draw. Hard opponents can do it too.", "Every draw is the top card, as usual."], "shuffle"]]
	for grp in groups:
		var cb: CheckButton = grp[0]
		var bar2: Array = _seg_bar(2, 58.0, 22)
		var rowp := _rule_row(rul, str(grp[4]), str(grp[1]), bar2[0])
		if cb == _turbo_btn:
			_turbo_gv = rowp
		var pair: Array = bar2[1]
		for k in 2:
			var ob: Button = pair[k]
			ob.text = str(grp[2][k])
			ob.tooltip_text = str(grp[3][k])
			ob.button_pressed = (k == 1) == cb.button_pressed
		if cb == _turbo_btn:
			_turbo_pair = pair
		if cb == _match_btn:
			_match_pair = pair
		elif cb == _fate_off_btn:
			_fate_pair = pair
		for k in 2:
			(pair[k] as Button).pressed.connect(func():
				cb.button_pressed = k == 1
				(pair[0] as Button).set_pressed_no_signal(k == 0)
				(pair[1] as Button).set_pressed_no_signal(k == 1)
				_paint_chips())
	_pop_divider(rul)
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 14)
	rul.add_child(rrow)
	var lp_b := Button.new()
	var first_b := Button.new()
	var g_b := Button.new()
	var hand_b := Button.new()
	_first_b = first_b
	_hand_b = hand_b
	_gauntlet_b = g_b
	var paint := func():
		lp_b.text = Loc.t("%d Life Points") % _lp
		first_b.text = Loc.t(["Rock-paper-scissors", "I go first", "They go first"][_first + 1])
		g_b.text = Loc.t(["Single opponent", "Gauntlet: 3 in a row", "Survival: endless", "Tag Duel: 2 vs 2"][_run])
		g_b.add_theme_color_override("font_color", UITheme.GOLD if _run > 0 else UITheme.TEXT)
		hand_b.text = Loc.t("Hand of %d") % _hand_n
		_paint_chips()
	var pill_icons := {lp_b: "heart", hand_b: "cards", first_b: "hand", g_b: "pair"}
	for rb in [lp_b, hand_b, first_b, g_b]:
		_rule_pill(rb, str(pill_icons[rb]))
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.clip_text = true
		rrow.add_child(rb)
	lp_b.tooltip_text = "Starting Life Points for both duelists."
	first_b.tooltip_text = "Who takes the first turn."
	g_b.tooltip_text = "Single opponent, a Gauntlet of three in a row, Survival (opponents keep coming until you lose; your Life Points carry over), or a Tag Duel: you and a partner against two."
	hand_b.tooltip_text = "How many cards each duelist starts with."
	lp_b.pressed.connect(func():
		_lp = {4000: 8000, 8000: 16000, 16000: 4000}[_lp]
		paint.call())
	first_b.pressed.connect(func():
		_first = (_first + 2) % 3 - 1
		paint.call())
	hand_b.pressed.connect(func():
		_hand_n = {5: 6, 6: 7, 7: 4, 4: 5}[_hand_n]
		paint.call())
	g_b.pressed.connect(func():
		_run = (_run + 1) % 4
		_gauntlet = _run in [1, 2]
		_set_tag(_run == 3)
		_gauntlet = _run in [1, 2]
		paint.call())
	_run_paint = paint
	paint.call()

	# ---- DUEL! (and a random rival beside it), at the right end of the bar.
	var rnd := Button.new()
	rnd.text = "Random rival"
	rnd.icon = UIIcons.tex("dice", 36)
	rnd.add_theme_constant_override("icon_max_width", 18)
	rnd.add_theme_constant_override("h_separation", 8)
	rnd.custom_minimum_size = Vector2(190, 54)
	rnd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rnd.add_theme_font_size_override("font_size", 18)
	rnd.add_theme_font_size_override("font_size", 19)
	rnd.add_theme_constant_override("icon_max_width", 24)
	rnd.add_theme_stylebox_override("normal", _bar_box(false))
	for st in ["hover", "focus", "pressed"]:
		rnd.add_theme_stylebox_override(st, _bar_box(true))
	rnd.pressed.connect(_random_opponent)
	_rnd_btn = rnd
	row.add_child(rnd)
	_go = Button.new()
	_go.text = "DUEL!"
	_go.icon = UIIcons.tex("duel", 72)
	_go.add_theme_constant_override("icon_max_width", 38)
	_go.add_theme_constant_override("h_separation", 12)
	_go.custom_minimum_size = Vector2(360, 76)
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_go.add_theme_font_size_override("font_size", 50)
	_go.add_theme_font_override("font", Comic.shout_font())
	_go.tooltip_text = Loc.t("Start the duel (Start on a controller)")
	UITheme.paint_button(_go, UITheme.ACCENT)
	_go.pressed.connect(_start_duel)
	row.add_child(_go)


## ---- (0.99.0 revamp) The panel that opens over the screen: a Deck, the rules or the field.
const POP_GOLD := Color("f2a93b")
const POP_CYAN := Color("3fd0e0")
var _pop_icon: TextureRect
var _pop_head: HBoxContainer
var _pop_layer: Control
var _pop_opened := 0      # when the panel last opened (ms)
var _pop_panel: PanelContainer
var _pop_title: Label
var _pop_pages := {}
var _deck_for := "opp"        # whose Deck the CPU Deck panel shows: opp, mate or opp2
var _mate_deck := ""          # the partner's Deck, as _their_deck is the rival's ("" their own, "@v" a version, else a Deck key)
var _opp2_deck := ""
var _rules_chip: Button
var _field_chip: Button


func _build_pop() -> void:
	_pop_layer = Control.new()
	_pop_layer.size = Vector2(W, H)
	_pop_layer.z_index = 60
	_pop_layer.visible = false
	_pop_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_pop_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.62)
	dim.position = Vector2(-2000, -2000)
	dim.size = Vector2(W + 4000, H + 4000)
	dim.gui_input.connect(func(e):
		# (0.99.0, later, Raul on the iPad: "the menu starts to come out and closes by itself".) A
		# finger arrives twice, as the click Godot makes from it and then as the touch itself. The
		# click opened this panel (buttons answer on the press); the touch, a moment later, fell on
		# this dark layer, which now really lies on top, and closed it. So: a touch counts only
		# where no click is made from it, and nothing closes the panel in the instant it opens.
		if Time.get_ticks_msec() - _pop_opened < 350:
			return
		if (e is InputEventMouseButton and (e as InputEventMouseButton).pressed) or Device.own_touch(e):
			_close_pop())
	_pop_layer.add_child(dim)
	_pop_panel = PanelContainer.new()
	# (0.99.0) Raul's panels: dark, a thin gold edge, the title in leaning capitals over a short
	# gold line, a square X to close.
	var sb := UITheme.panel_box(Color(0.04, 0.055, 0.105, 0.98), 18, Color(POP_GOLD, 0.85))
	sb.set_content_margin_all(26)
	sb.content_margin_top = 22
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 22
	_pop_panel.add_theme_stylebox_override("panel", sb)
	_pop_panel.custom_minimum_size = Vector2(1040, 0)
	_pop_layer.add_child(_pop_panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	_pop_panel.add_child(pv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	pv.add_child(head)
	_pop_icon = UIIcons.rect("cards", 40.0, POP_GOLD)
	_pop_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pop_icon.visible = false
	head.add_child(_pop_icon)
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 4)
	tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tcol)
	_pop_title = Comic.label("", 38, Color.WHITE, 4)
	tcol.add_child(_pop_title)
	var tline := ColorRect.new()
	tline.color = POP_GOLD
	tline.custom_minimum_size = Vector2(120, 4)
	tline.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tcol.add_child(tline)
	_pop_head = head
	var x := Button.new()
	x.icon = UIIcons.tex("close", 48)
	x.add_theme_constant_override("icon_max_width", 24)
	x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.custom_minimum_size = Vector2(58, 54)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.tooltip_text = Loc.t("Close")
	for st in ["normal", "hover", "pressed", "focus"]:
		var xs := UITheme.button_box(Color(0.09, 0.13, 0.24, 0.95) if st == "normal" else Color(0.14, 0.2, 0.36, 1.0), Color(0.62, 0.7, 0.86, 0.3) if st == "normal" else POP_GOLD, 10)
		x.add_theme_stylebox_override(st, xs)
	x.pressed.connect(_close_pop)
	head.add_child(x)
	for page in ["mine", "theirs", "field", "rules", "difficulty"]:
		var pg := VBoxContainer.new()
		pg.add_theme_constant_override("separation", 10)
		pg.visible = false
		pv.add_child(pg)
		_pop_pages[page] = pg
	_pop_panel.resized.connect(_center_pop)


func _center_pop() -> void:
	if _pop_panel:
		_pop_panel.position = ((Vector2(W, H) - _pop_panel.size) / 2.0).round()


func _open_pop(page: String, title: String) -> void:
	for k in _pop_pages:
		(_pop_pages[k] as Control).visible = k == page
	_pop_title.text = title
	_pop_icon.visible = page == "field"
	if _their_other != null:
		_their_other.visible = page == "theirs"
	if page == "field":
		_field_pending = _field
		_paint_field_pick()
	_pop_panel.reset_size()
	_center_pop()
	# (0.99.0, Raul: Cancel and Confirm could not be pressed, the roster behind took the press.)
	# z_index only decides what is drawn on top; a press goes to whatever comes last among its
	# siblings, and the roster is built after this layer. So the layer goes to the very end.
	_root.move_child(_pop_layer, _root.get_child_count() - 1)
	_pop_opened = Time.get_ticks_msec()
	_pop_layer.visible = true
	_pop_layer.modulate.a = 0.0
	_pop_panel.scale = Vector2(0.96, 0.96)
	_pop_panel.pivot_offset = _pop_panel.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_pop_layer, "modulate:a", 1.0, 0.14)
	tw.tween_property(_pop_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("select", -6.0)
	# (the keyboard / controller lands on what is picked now, else the first thing in it)
	var first: Control = null
	for c in (_pop_pages[page] as Control).find_children("*", "BaseButton", true, false):
		if (c as Control).is_visible_in_tree() and (c as Control).focus_mode != Control.FOCUS_NONE and not (c as BaseButton).disabled:
			if (c as BaseButton).toggle_mode and (c as BaseButton).button_pressed:
				first = c
				break
			if first == null:
				first = c
	if first != null:
		first.grab_focus.call_deferred()


func _close_pop() -> void:
	if _pop_layer == null or not _pop_layer.visible:
		return
	Sfx.play("click", -8.0)
	var tw := create_tween()
	tw.tween_property(_pop_layer, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func(): _pop_layer.visible = false)
	_focus_opp.call_deferred()


## The Deck under a seat was tapped: yours (your own Decks, or that duelist's versions), or a
## CPU's (their versions, or one of your Decks for them).
func _open_deck(side: String) -> void:
	if _starting:
		return
	var key := _seat_key(side)
	var nm := str(Portraits.info(key).get("name", key)).to_upper()
	if side == "me":
		_refresh_versions()
		_open_pop("mine", Loc.t("YOUR DECK") + "  ·  " + nm)
		return
	if not versus.is_empty():
		# (a duel room: the other person's Deck is theirs, the CPU partners play their own)
		if side == "opp":
			return
		var dk := _deck_of(side)
		if CardData.has_deck(dk):
			var dp := DeckPeek.new(key, dk)
			dp.z_index = 200
			add_child(dp)
		return
	_deck_for = side
	_refresh_versions()
	_open_pop("theirs", Loc.t("DECK") + "  ·  " + nm)


func _seat_deck(side: String) -> String:
	return {"opp": _their_deck, "mate": _mate_deck, "opp2": _opp2_deck}.get(side, "")


func _set_seat_deck(side: String, d: String) -> void:
	if side == "mate":
		_mate_deck = d
	elif side == "opp2":
		_opp2_deck = d
	else:
		_their_deck = d


## The line on the rules chip: how this duel is played, in a few words.
## The difficulty panel tells what a level does as the pointer (or the controller) is on it.
func _diff_hint(level: int) -> void:
	var keep := _difficulty
	_difficulty = level
	_refresh_setup()
	_difficulty = keep
	for i in _diff_btns.size():
		_diff_btns[i].set_pressed_no_signal(i + 1 == maxi(1, _difficulty))
	_paint_chips()


func _rules_summary() -> String:
	var bits: Array = []
	if not versus.is_empty():
		bits.append(Loc.t({"free": "Any duelist, any deck", "own": "Own duelist and decks", "anime": "Anime decks only"}.get(_vs_rule, "")))
	else:
		if _run in [1, 2]:
			bits.append(Loc.t(["Single opponent", "Gauntlet: 3 in a row", "Survival: endless", "Tag Duel: 2 vs 2"][_run]))
		if _turbo_btn != null and _turbo_btn.button_pressed:
			bits.append(Loc.t("Turbo Duel"))
	if _match_btn != null and _match_btn.button_pressed:
		bits.append(Loc.t("Best of 3"))
	bits.append("%d LP" % _lp)
	if versus.is_empty():
		bits.append(Loc.t("Hand of %d") % _hand_n)
	if _fate_off_btn != null and _fate_off_btn.button_pressed:
		bits.append(Loc.t("Destiny Draw off"))
	return "  ·  ".join(bits)


func _paint_chips() -> void:
	if _rules_chip != null:
		(_rules_chip.get_meta("line") as Label).text = _rules_summary()
	if _field_chip != null and _field_name != null:
		(_field_chip.get_meta("line") as Label).text = _field_name.text
		var th := FieldThemes.resolve(_field, _opp)
		var fp: TextureRect = _field_chip.get_meta("pic")
		var at := arena_picture_later(str(th["key"]))
		if at != null:
			fp.texture = at
	if _dif_card is Button and _dif_card.has_meta("line"):
		((_dif_card as Button).get_meta("line") as Label).text = Loc.t(Settings.LEVEL_NAMES[maxi(1, _difficulty) - 1])


## The bottom bar's boxes: dark, a little rounded, a warm edge that lights up gold.
func _bar_box(lit: bool) -> StyleBoxFlat:
	var sb := UITheme.button_box(Color(0.04, 0.06, 0.12, 0.86) if not lit else Color(0.08, 0.1, 0.2, 0.95), Color("e0b85a", 0.42) if not lit else Color("ffc23a"), 12)
	sb.set_border_width_all(2)
	return sb


## A chip of the bottom bar: a small heading over a line, and ▾ (it opens a panel).
func _bar_chip(head: String, _w: float, act: Callable, icon := "") -> Button:
	# (0.99.0 revamp: a slim pill, "Difficulty  Normal ▾", as wide as what it says)
	var b := Button.new()
	b.custom_minimum_size = Vector2(120, 54)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _bar_box(false))
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, _bar_box(true))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.position = Vector2(18, 0)
	b.add_child(hb)
	if icon != "":
		var ic := UIIcons.rect(icon, 22.0, Color("ffc23a"))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(ic)
	var hl := UITheme.label(Loc.t(head).capitalize() if Loc.t(head) == Loc.t(head).to_upper() else Loc.t(head), 17, UITheme.TEXT_DIM, UITheme.semi_font())
	hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(hl)
	var ll := UITheme.label("", 19, Color.WHITE, UITheme.semi_font())
	ll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ll)
	var ar := UITheme.label("▾", 16, UITheme.TEXT_DIM)
	ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ar)
	hb.resized.connect(func():
		hb.size.y = 54
		b.custom_minimum_size.x = hb.size.x + 36)
	b.set_meta("line", ll)
	b.pressed.connect(act)
	return b


# ------------------------------------------------------------------ deck versions

func _base_of(key: String) -> String:
	return str(Characters.get_char(key).get("deck", ""))


func _version_key_of(key: String, v: String) -> String:
	var base := _base_of(key)
	return base if v == "full" else DeckTiers.with_version(base, v)


## Which version of `key`'s own deck `deck_key` is ("" when it is not one of theirs).
func _version_in(key: String, deck_key: String) -> String:
	var base := _base_of(key)
	if base == "":
		return ""
	if deck_key == base:
		return "full"
	if deck_key.contains("@"):
		var sp: Array = DeckTiers.split(deck_key)
		if str(sp[0]) == base and str(sp[1]) in DeckTiers.versions_of(base):
			return str(sp[1])
	return ""


## The version a rival starts on: their last anime deck (the middle step), else their full deck.
## The Competitive one is a pick, not the default (Raul, 0.78.2).
func _default_their_deck(key: String) -> String:
	var vs: Array = DeckTiers.versions_of(_base_of(key))
	for v in ["anime2", "anime1"]:
		if v in vs:
			return "@" + v
	return ""


func _their_version() -> String:
	var d := _seat_deck(_deck_for)
	if d == "":
		return "full"
	if d.begins_with("@"):
		return d.substr(1)
	return ""


## What is in one version of a deck: its ace (or strongest monster), monsters, Spells and Traps, Extra.
func _version_facts(key: String, deck_key: String) -> Array:
	if _version_cache.has(deck_key):
		return _version_cache[deck_key]
	var main: Array = CardData.deck_list(deck_key)
	var extra: Array = CardData.extra_list(deck_key)
	var best := 0
	var best_atk := -1
	var mons := 0
	for id in main:
		if not (CardData.get_card(id).get("kind", "") in ["spell", "trap"]):
			mons += 1
	var seen := {}
	for id in extra + main:
		if seen.has(id):
			continue
		seen[id] = true
		var d := CardData.get_card(id)
		if d.get("kind", "") in ["spell", "trap"]:
			continue
		if int(d.get("atk", 0)) > best_atk:
			best_atk = int(d.get("atk", 0))
			best = int(id)
	var ace := int(Characters.get_char(key).get("ace", 0)) if Characters.get_char(key).get("ace", 0) is int else 0
	if ace != 0 and seen.has(ace):
		best = ace
	var out := [best, mons, main.size() - mons, extra.size()]
	_version_cache[deck_key] = out
	return out


## One version of a deck as a small card: its ace, 1-2-3 bars, the name, one plain line.
func _version_card(key: String, v: String, on: bool, col: Color, pick: Callable) -> Button:
	var dk := _version_key_of(key, v)
	var ok := CardData.has_deck(_base_of(key))
	var facts: Array = _version_facts(key, dk) if ok else [0, 0, 0, 0]
	var steps := {"starter": 1, "standard": 2, "full": 3, "anime1": 1, "anime2": 2}
	var lines: Array = [Loc.t("%d monsters") % int(facts[1])]
	if int(facts[3]) > 0:
		lines.append(Loc.t("%d Extra") % int(facts[3]))
	lines.append(Loc.t("%d Spells and Traps") % int(facts[2]))
	var b := _deck_card(int(facts[0]), int(steps[v]), Loc.t(str(VERSION_NAME[v])), _version_how(key, v), on, col)
	b.tooltip_text = "%s: %s\n%s" % [Loc.t(str(VERSION_NAME[v])), Loc.t(str(VERSION_HOW[v])), "  ·  ".join(lines)]
	b.pressed.connect(func():
		Sfx.play("card", -8.0)
		pick.call(v))
	return b


## What a version is called under its kind: the part of the show for an anime one ("Crash Town").
func _version_how(key: String, v: String) -> String:
	var how := Loc.t(str(VERSION_HOW[v]))
	if v in DeckTiers.ANIME_VERSIONS:
		var dn := Loc.t(CardData.deck_name(DeckTiers.anime_key(_base_of(key), v)))
		how = dn.get_slice(" · ", 1) if dn.contains(" · ") else dn
	return how


## One choice in the Deck panel's column: the ace, three bars for how strong (0: none), a name in
## leaning capitals and a line under it. The one picked is outlined in `col` and ticked.
func _deck_card(ace: int, bars: int, title: String, sub: String, on: bool, col: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(560, 150)
	b.toggle_mode = true
	b.button_pressed = on
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lite := col.lightened(0.3)
	var nb := UITheme.panel_box(Color(0.045, 0.06, 0.12, 0.9), 16, Color(0.62, 0.7, 0.86, 0.22))
	nb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", nb)
	for st in ["hover", "focus"]:
		var hb := UITheme.panel_box(Color(0.075, 0.1, 0.19, 0.96), 16, Color(1, 1, 1, 0.65))
		hb.set_border_width_all(2)
		b.add_theme_stylebox_override(st, hb)
	var lit := UITheme.panel_box(Color(0.075, 0.085, 0.19, 0.98), 16, lite)
	lit.set_border_width_all(3)
	lit.shadow_color = Color(col, 0.35)
	lit.shadow_size = 10
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, lit)
	var art := TextureRect.new()
	_card_pic(art, ace)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(22, 12)
	art.size = Vector2(86, 126)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var y := 30.0
	if bars > 0:
		var pips := HBoxContainer.new()
		pips.position = Vector2(138, 22)
		pips.add_theme_constant_override("separation", 6)
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pips)
		for i in 3:
			var p := ColorRect.new()
			p.color = lite if i < bars else Color(1, 1, 1, 0.2)
			p.custom_minimum_size = Vector2(40, 9)
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pips.add_child(p)
		y = 40.0
	var vn := Comic.label(title.to_upper(), 30, Color.WHITE, 3)
	vn.position = Vector2(138, y)
	vn.size = Vector2(360, 40)
	vn.clip_text = true
	vn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vn)
	var st2 := UITheme.label(sub, 20, Color(0.86, 0.89, 0.96))
	st2.position = Vector2(138, y + 44.0)
	st2.size = Vector2(400, 28)
	st2.clip_text = true
	st2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	st2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(st2)
	if on:
		var tick := UIIcons.rect("check", 34.0, lite)
		tick.position = Vector2(506, 26)
		b.add_child(tick)
	return b


## The Deck panel's two halves: {"list": the column of choices, "big": the ace, "glow", "cap": its
## name, "extra": room under it, "see": the See deck button}.
func _deck_panel(page: Control, peek: Callable) -> Dictionary:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	page.add_child(cols)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(590, 500)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	cols.add_child(sc)
	var pad := MarginContainer.new()
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(m, 10)
	sc.add_child(pad)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	pad.add_child(list)
	var side := PanelContainer.new()
	var ssb := UITheme.panel_box(Color(0.055, 0.06, 0.13, 0.85), 16, Color(0.62, 0.7, 0.86, 0.14))
	ssb.set_content_margin_all(18)
	side.add_theme_stylebox_override("panel", ssb)
	side.custom_minimum_size = Vector2(600, 500)
	cols.add_child(side)
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 14)
	side.add_child(sv)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(236, 344)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sv.add_child(holder)
	var glow := Panel.new()
	glow.position = Vector2(4, 4)
	glow.size = Vector2(228, 336)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(glow)
	var big := TextureRect.new()
	big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	big.size = Vector2(236, 344)
	big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(big)
	var cap := Comic.label("", 34, Color.WHITE, 4)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(560, 0)
	cap.clip_text = true
	sv.add_child(cap)
	var see := Button.new()
	see.text = Loc.t("See deck")
	see.custom_minimum_size = Vector2(300, 56)
	see.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	see.add_theme_font_override("font", Comic.chunky_font())
	see.add_theme_font_size_override("font_size", 24)
	for st in ["normal", "hover", "pressed", "focus"]:
		var es := UITheme.button_box(Color(0.06, 0.075, 0.14, 0.95) if st == "normal" else Color(0.14, 0.13, 0.1, 1.0), POP_GOLD if st == "normal" else Color("ffe08a"), 10)
		es.set_border_width_all(2 if st == "normal" else 3)
		see.add_theme_stylebox_override(st, es)
	see.pressed.connect(peek)
	sv.add_child(see)
	var extra := VBoxContainer.new()
	extra.add_theme_constant_override("separation", 6)
	sv.add_child(extra)
	return {"list": list, "big": big, "glow": glow, "cap": cap, "extra": extra, "see": see}


## The right half of a Deck panel: this ace, lit in this color, under this name.
func _paint_deck_side(ui: Dictionary, ace: int, caption: String, col: Color) -> void:
	if ui.is_empty():
		return
	_card_pic(ui["big"], ace)
	(ui["cap"] as Label).text = caption.to_upper()
	_fit_line_w(ui["cap"], 34, 540.0)
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(col, 0.5)
	gs.set_corner_radius_all(8)
	gs.shadow_color = Color(col, 0.55)
	gs.shadow_size = 26
	(ui["glow"] as Panel).add_theme_stylebox_override("panel", gs)


## The two rows of version cards, drawn again for whoever is picked.
func _refresh_versions() -> void:
	if _their_cards == null:
		return
	var focus_owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var refocus := ""
	if focus_owner != null and (_their_cards.is_ancestor_of(focus_owner) or _my_cards.is_ancestor_of(focus_owner)):
		refocus = "their" if _their_cards.is_ancestor_of(focus_owner) else "mine"
	for row in [_their_cards, _my_cards]:
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
	var tk := _seat_key(_deck_for)
	var ocol: Color = Portraits.info(tk).get("color", UITheme.DANGER)
	var tv := _their_version()
	if not tv in DeckTiers.versions_of(_base_of(tk)) and _seat_deck(_deck_for).begins_with("@"):
		_set_seat_deck(_deck_for, "")
		tv = "full"
	for v in DeckTiers.versions_of(_base_of(tk)):
		_their_cards.add_child(_version_card(tk, str(v), str(v) == tv, ocol, func(pv: String):
			_set_seat_deck(_deck_for, "" if pv == "full" else "@" + pv)
			_their_other.select(0)
			_refresh_slots()
			_refresh_versions()))
	var sd := _seat_deck(_deck_for)
	_their_other.select(maxi(0, _their_other_keys.find(sd)) if not sd.begins_with("@") else 0)
	var their_dk := _deck_of(_deck_for)
	if sd != "" and not sd.begins_with("@"):
		_paint_deck_side(_their_side, _deck_ace(their_dk), CardData.deck_name(their_dk), ocol)      # (one of your Decks in their hands)
	else:
		_paint_deck_side(_their_side, int(_version_facts(tk, _version_key_of(tk, tv))[0]) if CardData.has_deck(_base_of(tk)) else 0,
				Loc.t(str(VERSION_NAME.get(tv, tv))) + "  ·  " + _version_how(tk, tv), ocol)
	# As yourself: your own decks. As a duelist: the three versions of their deck.
	var as_char := _me != "player"
	_mine_box.visible = not as_char
	var mcol: Color = Portraits.info(_me).get("color", UITheme.ACCENT)
	_my_cards.visible = true
	if as_char:
		var mv := _version_in(_me, _my_deck)
		for v in DeckTiers.versions_of(_base_of(_me)):
			_my_cards.add_child(_version_card(_me, str(v), str(v) == mv, mcol, func(pv: String):
				_my_deck = _version_key_of(_me, pv)
				_refresh_slots()
				_refresh_versions()))
		if mv != "":
			_paint_deck_side(_mine_side, int(_version_facts(_me, _my_deck)[0]), Loc.t(str(VERSION_NAME.get(mv, mv))) + "  ·  " + _version_how(_me, mv), mcol)
	else:
		# Your own Decks, each a card of the column.
		for i in _deck_keys.size():
			var dkey := str(_deck_keys[i])
			if dkey == "":
				continue
			var n_cards := CardData.deck_list(dkey).size()
			var dc := _deck_card(_deck_ace(dkey), 0, CardData.deck_name(dkey), Loc.t("%d cards") % n_cards, dkey == _my_deck, mcol)
			dc.pressed.connect(func():
				Sfx.play("card", -8.0)
				_my_deck = dkey
				_deck_pick.select(i)
				_refresh_slots()
				_refresh_deck_row()
				_refresh_versions())
			_my_cards.add_child(dc)
		_paint_deck_side(_mine_side, _deck_ace(_my_deck), CardData.deck_name(_my_deck), mcol)
	if refocus != "":
		var row2: BoxContainer = _their_cards if refocus == "their" else _my_cards
		for c in row2.get_children():
			if (c as Button).button_pressed:
				(c as Button).grab_focus.call_deferred()


## A choice button: the picked one is filled bright so it is obvious which is on.
func _pick_style(b: Button) -> void:
	var on := UITheme.button_box(POP_GOLD, POP_GOLD, 8)
	on.content_margin_left = 8
	on.content_margin_right = 8
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, on)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color(0.02, 0.05, 0.08))


## (0.99.0) A joined bar of choices: one outline, and the chosen one fills gold from edge to edge.
## Returns [the bar, its buttons].
func _seg_bar(n: int, h := 58.0, font := 22) -> Array:
	var holder := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.075, 0.105, 0.19, 0.96)
	hsb.border_color = Color(0.62, 0.7, 0.86, 0.5)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(10)
	hsb.set_content_margin_all(2)
	holder.add_theme_stylebox_override("panel", hsb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 0)
	holder.add_child(hb)
	var btns: Array = []
	for i in n:
		var b := Button.new()
		b.toggle_mode = true
		b.clip_text = true
		b.custom_minimum_size = Vector2(0, h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UITheme.title_font())
		b.add_theme_font_size_override("font_size", font)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var bs := StyleBoxFlat.new()
			bs.bg_color = POP_GOLD if st in ["pressed", "hover_pressed"] else (Color(1, 1, 1, 0.07) if st == "hover" else Color(0, 0, 0, 0))
			if st == "focus":
				bs.draw_center = false
				bs.border_color = Color(1, 0.95, 0.75, 0.9)
				bs.set_border_width_all(2)
			bs.corner_radius_top_left = 8 if i == 0 else 0
			bs.corner_radius_bottom_left = 8 if i == 0 else 0
			bs.corner_radius_top_right = 8 if i == n - 1 else 0
			bs.corner_radius_bottom_right = 8 if i == n - 1 else 0
			bs.content_margin_left = 10
			bs.content_margin_right = 10
			b.add_theme_stylebox_override(st, bs)
		for c in ["font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, Color(0.06, 0.05, 0.02))
		for c in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
		hb.add_child(b)
		btns.append(b)
		if i < n - 1:
			var sep := ColorRect.new()
			sep.color = Color(0.62, 0.7, 0.86, 0.3)
			sep.custom_minimum_size = Vector2(2, 0)
			sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(sep)
	return [holder, btns]


## One rule of the rules panel: a framed row with its icon, a thin line, its name, and its choices.
func _rule_row(parent: Control, icon: String, label: String, bar: Control) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.135, 0.92)
	sb.border_color = Color(0.62, 0.7, 0.86, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 28
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	pc.add_child(h)
	var ic := UIIcons.rect(icon, 34.0, POP_CYAN)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var dv := ColorRect.new()
	dv.color = Color(POP_CYAN, 0.6)
	dv.custom_minimum_size = Vector2(2, 40)
	dv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(dv)
	var l := UITheme.label(Loc.t(label).to_upper(), 22, Color.WHITE, UITheme.title_font())
	l.custom_minimum_size = Vector2(280, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	bar.custom_minimum_size.x = 600
	h.add_child(bar)
	return pc


func _pop_divider(parent: Control, col := POP_CYAN) -> void:
	var d := ColorRect.new()
	d.color = Color(col, 0.7)
	d.custom_minimum_size = Vector2(0, 2)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(d)


## A pill of the rules panel that steps through its choices: an icon and what is set now.
func _rule_pill(b: Button, icon: String) -> void:
	b.icon = UIIcons.tex(icon, 48)
	b.add_theme_constant_override("icon_max_width", 24)
	b.add_theme_constant_override("h_separation", 10)
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "pressed", "focus"]:
		var ps := UITheme.button_box(Color(0.09, 0.125, 0.22, 0.95) if st == "normal" else Color(0.14, 0.19, 0.33, 1.0), Color(0.62, 0.7, 0.86, 0.28) if st == "normal" else POP_GOLD, 10)
		ps.content_margin_left = 16
		ps.content_margin_right = 16
		b.add_theme_stylebox_override(st, ps)


# ---- the field panel (0.99.0): what is chosen big on the left, every field on the right, and a
# button to confirm (a tap in the grid only shows it).
var _field_pending := "auto"
var _field_big: TextureRect
var _field_big_name: Label
var _field_blurb: Label
var _field_auto_tag: Control

func _paint_field_pick() -> void:
	if _field_big == null:
		return
	var th := FieldThemes.resolve(_field_pending, _opp)
	_field_big.texture = arena_picture(str(th["key"]))
	_field_big_name.text = Loc.t(str(th["name"]))
	_field_auto_tag.visible = _field_pending == "auto"
	var blurb := Loc.t(str(th.get("blurb", "")))
	_field_blurb.text = (Loc.t("Field chosen automatically") + ("  ·  " + blurb if blurb != "" else "")) if _field_pending == "auto" else blurb
	for k in _arena_tiles:
		(_arena_tiles[k][0] as Button).set_pressed_no_signal(str(k) == _field_pending)


## The arena picker: a real picture of each place (made by tools/arena_shots), its name under
## it. "Auto" shows whichever place the opponent calls home.
var _arena_tiles := {}           # key -> [Button, TextureRect]
static var _arena_pics := {}


static func arena_picture(key: String) -> Texture2D:
	if not _arena_pics.has(key):
		var path := "res://assets/arenas/%s.jpg" % key
		_arena_pics[key] = load(path) if ResourceLoader.exists(path) else null
	return _arena_pics[key]


## The same, read on another thread: null until it is in (the tile asks again each frame).
static func arena_picture_later(key: String) -> Texture2D:
	if _arena_pics.has(key):
		return _arena_pics[key]
	var path := "res://assets/arenas/%s.jpg" % key
	if not ResourceLoader.exists(path):
		_arena_pics[key] = null
		return null
	var tex := UiPictures.full(path)
	if tex != null:
		_arena_pics[key] = tex
	return tex


## A card's picture on a TextureRect, read on another thread (a small copy: these are all small).
func _card_pic(tr: TextureRect, id: int) -> void:
	tr.set_meta("card", id)
	if id == 0:
		tr.texture = null
		return
	Cards.thumb_later(id, func(t: Texture2D):
		if is_instance_valid(tr) and int(tr.get_meta("card", 0)) == id:
			tr.texture = t)


var _arena_wait := {}      # arena tile key -> the picture it waits for


func _arena_tile(key: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(196, 140)
	b.toggle_mode = true
	UITheme.clip_safe(b)
	var nb := UITheme.button_box(Color(0.06, 0.085, 0.16, 0.95), Color(0.62, 0.7, 0.86, 0.25), 10)
	nb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", nb)
	var hb := UITheme.button_box(Color(0.1, 0.14, 0.26, 0.98), Color(1, 1, 1, 0.7), 10)
	hb.set_border_width_all(2)
	b.add_theme_stylebox_override("hover", hb)
	b.add_theme_stylebox_override("focus", hb)
	var on := UITheme.button_box(Color(0.1, 0.12, 0.2, 0.98), POP_GOLD, 10)
	on.set_border_width_all(3)
	on.shadow_color = Color(POP_GOLD, 0.35)
	on.shadow_size = 8
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UITheme.clip_safe(pic)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	pic.position = Vector2(5, 5)
	pic.size = Vector2(186, 92)
	if key == "auto":
		# (Auto has no picture of its own in the grid: a dark plate with a gear and AUTO in gold.)
		var cover := ColorRect.new()
		cover.color = Color(0.05, 0.07, 0.13, 1.0)
		cover.position = pic.position
		cover.size = pic.size
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cover)
		var ac := CenterContainer.new()
		ac.position = pic.position
		ac.size = pic.size
		ac.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ac)
		var ah := HBoxContainer.new()
		ah.add_theme_constant_override("separation", 10)
		ac.add_child(ah)
		ah.add_child(UIIcons.rect("gear", 32.0, POP_GOLD))
		ah.add_child(Comic.label("AUTO", 32, POP_GOLD, 2))
	var l := UITheme.label("", 15, UITheme.TEXT, UITheme.semi_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -4)
	l.max_lines_visible = 2
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	l.position = Vector2(6, 98)
	l.size = Vector2(184, 38)
	l.name = "Name"
	b.pressed.connect(func():
		_field_pending = key
		Sfx.play("card", -10.0)
		_paint_field_pick())
	_arena_tiles[key] = [b, pic]
	return b


func _paint_arena(key: String) -> void:
	var th := FieldThemes.resolve(key, _opp)
	var apic := arena_picture_later(str(th["key"]))
	(_arena_tiles[key][1] as TextureRect).texture = apic
	if apic == null and ResourceLoader.exists("res://assets/arenas/%s.jpg" % str(th["key"])):
		_arena_wait[key] = str(th["key"])
	else:
		_arena_wait.erase(key)
	var b: Button = _arena_tiles[key][0]
	var nl := b.get_node("Name") as Label
	nl.text = Loc.t("Automatic") if key == "auto" else Loc.t(str(th["name"]))
	b.tooltip_text = (Loc.t("The opponent's home field") + ":  " if key == "auto" else "") + Loc.t(str(th["name"])) + "\n" + Loc.t(str(th.get("blurb", "")))
	b.set_pressed_no_signal(key == (_field_pending if (_pop_layer != null and _pop_layer.visible and (_pop_pages["field"] as Control).visible) else _field))


func _step_field(dir: int) -> void:
	var opts: Array = ["auto"] + FieldThemes.ORDER
	_field = opts[posmod(opts.find(_field) + dir, opts.size())]
	Sfx.play("card", -10.0)
	_refresh_setup()


## The five cards that best show what a deck is about: its biggest monsters.
var _row_for := ""   # the deck the row of thumbnails was last drawn for


func _refresh_deck_row() -> void:
	# Picking an opponent redraws the screen: your deck's row only moves when your deck changed.
	var row_key := str(_my_deck) + "|" + str(str(CardData.deck_list(_my_deck)).hash()) + "|" + str(str(CardData.extra_list(_my_deck)).hash())
	if row_key == _row_for and _deck_row.get_child_count() > 0:
		return
	_row_for = row_key
	for c in _deck_row.get_children():
		_deck_row.remove_child(c)
		c.queue_free()
	var mons := []
	var others := 0
	var all := CardData.deck_list(_my_deck)
	for id in _unique(CardData.extra_list(_my_deck) + all):
		var d := CardData.get_card(id)
		if d.get("kind", "") in ["spell", "trap"]:
			continue
		mons.append([int(d.get("atk", 0)), id])
	for id in all:
		if CardData.get_card(id).get("kind", "") in ["spell", "trap"]:
			others += 1
	mons.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(8, mons.size()):
		var id: int = mons[i][1]
		var tr := TextureRect.new()
		_card_pic(tr, id)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(42, 62)
		tr.tooltip_text = Loc.t("%s\nATK %d") % [CardData.get_card(id).get("name", ""), mons[i][0]]
		tr.modulate.a = 0.0
		_deck_row.add_child(tr)
		create_tween().tween_property(tr, "modulate:a", 1.0, 0.2).set_delay(i * 0.04)
	_deck_note.text = Loc.t("%d cards  ·  %d monsters  ·  %d Spells and Traps  ·  %d in the Extra Deck") % [
			all.size(), all.size() - others, others, CardData.extra_list(_my_deck).size()]


func _refresh_setup() -> void:
	for i in _diff_btns.size():
		_diff_btns[i].set_pressed_no_signal(i + 1 == maxi(1, _difficulty))
	var new_engine: bool = _engine_btn != null and _engine_btn.button_pressed
	for i in _diff_btns.size():
		_diff_btns[i].text = Loc.t(Settings.LEVEL_NAMES[i])
	if new_engine:
		_diff_note.text = Loc.t(["", "Plays well but simply: no long combos, and it does not play around your face-down cards.",
				"Looks further ahead, keeps its Traps for the right moment and plays around yours. Tuned deck.",
				"The strongest: it tries the most plays, looks the furthest and always hunts for the win. Tuned deck. It never looks at your hand or face-down cards."][_difficulty])
	else:
		_diff_note.text = ["Plays sensibly and attacks when it can.", "Plays sensibly and attacks when it can.",
				"Thinks ahead, brings a tuned deck and starts with one extra card.",
				"Plans two plays ahead and sees your counterattack coming. Tuned deck, one extra card."][_difficulty]
	var th := FieldThemes.resolve(_field, _opp)
	_field_name.text = (Loc.t("Auto  ·  %s") % Loc.t(str(th["name"]))) if _field == "auto" else Loc.t(str(th["name"]))
	_repaint_world()
	for ak in _arena_tiles:
		_paint_arena(str(ak))
	var o := Characters.get_char(_opp)
	var said := Characters.line(_opp, "intro")
	_quote.text = "\u201c%s\u201d" % said if said != "" else ""
	_quote.visible = not _tag_on() and versus.is_empty()
	_paint_chips()
	_reward.text = Loc.t("Win +%d") % (120 + 60 * _difficulty)
	_reward2.text = Loc.t("Lose +%d") % 40
	if _medal_line:
		var held: Array = Collection.medals(_opp)
		var parts: Array = []
		for i in 3:
			parts.append(("★ " if held[i] else "☆ ") + Loc.t(str(Collection.MEDALS[i]["name"])))
		_medal_line.text = Loc.t("Medals against %s:   %s") % [str(o.get("short", _opp)), "     ".join(parts)]
		_medal_line.tooltip_text = "\n".join(Collection.MEDALS.map(func(m): return "%s: %s  (+%d)" % [Loc.t(str(m["name"])), Loc.t(str(m["how"])), int(m["dp"])]))


func _refresh_all() -> void:
	_refresh_slots()
	_refresh_picker()
	_refresh_grid()
	for i in _tabs.size():
		var era: String = "" if i == 0 else Characters.ERAS[i - 1]
		_tabs[i].set_pressed_no_signal(era == _era)
	_fill_my_decks()
	_refresh_deck_row()
	_refresh_setup()
	_refresh_versions()


# ------------------------------------------------------------------ start / close

func _start_duel() -> void:
	if _starting:
		return
	if not versus.is_empty():
		_versus_go()
		return
	# (0.94.0) A deck with Speed Spells in it is for Turbo Duels: it is not started at a table.
	var turbo_on: bool = _turbo_btn != null and _turbo_btn.button_pressed
	if not turbo_on and (_my_deck == "custom" or _my_deck.begins_with("slot:")) and Collection.has_speed(CardData.deck_list(_my_deck)):
		Sfx.play("error", -6.0)
		Router.toast(Loc.t("That is a Turbo deck (it carries Speed Spells). Turn Turbo Duel on, or pick another deck."), 4.0)
		return
	_starting = true
	Sfx.play("summon", -4.0)
	var me_b: Control = _slots["me"]["button"]
	var opp_b: Control = _slots["opp"]["button"]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(me_b, "position:x", me_b.position.x + 46.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(opp_b, "position:x", opp_b.position.x - 46.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_vs, "scale", Vector2(2.2, 2.2), 0.22)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw2 := create_tween()
	tw2.tween_interval(0.16)
	tw2.tween_property(flash, "color:a", 1.0, 0.14)
	tw2.tween_property(flash, "color", Color(0, 0, 0, 1), 0.2)
	await tw2.finished
	var is_match: bool = _match_btn != null and _match_btn.button_pressed
	Router.match_state = {"wins": [0, 0], "game": 1, "last_loser": -1,
		"orig": {"main": Collection.main.duplicate(), "side": Collection.side.duplicate()}} if is_match else {}
	var cfg := {"player_char": _me, "opponent": _opp, "player_deck": _my_deck, "difficulty": _difficulty, "field": _field, "match": is_match and not _gauntlet,
		"turbo": _turbo_btn != null and _turbo_btn.button_pressed, "lp": _lp, "hand": _hand_n,
		"destiny": not (_fate_off_btn != null and _fate_off_btn.button_pressed),
		"cpu_level": _difficulty}
	if _their_deck == "":
		cfg["opponent_version"] = "full"          # (so coming back keeps Competitive picked)
	if _their_deck.begins_with("@"):
		cfg["opponent_deck"] = _deck_of("opp")    # one of the smaller versions of their own deck
	elif _their_deck != "":
		cfg["opponent_deck"] = _their_deck
		cfg["opponent_deck_full"] = true   # a deck you picked for them is the real one, aces included
	if _first >= 0:
		cfg["first"] = _first
	if _tag_on():
		cfg["tag"] = {"mate": _mate, "opp2": _opp2, "mate_deck": _deck_of("mate"), "opp2_deck": _deck_of("opp2"),
			"opp2_full": _opp2_deck != "" and not _opp2_deck.begins_with("@")}
		cfg["match"] = false
		cfg["turbo"] = false
	if _gauntlet:
		# The duelist you picked first, then two more drawn from everyone else.
		var others: Array = []
		for k in Characters.ORDER:
			if str(k) != _opp and str(k) != _me and CardData.has_deck(str(Characters.DATA[k].get("deck", ""))):
				others.append(str(k))
		others.shuffle()
		var run: Array = [_opp] + others.slice(0, 2)
		cfg["gauntlet"] = {"all": run.duplicate(), "left": run.slice(1), "stage": 1, "total": run.size(), "endless": _run == 2}
		Router.match_state = {}
	start.emit(cfg)


func _unhandled_input(event: InputEvent) -> void:
	for n in get_children():
		if n is DeckPeek:
			return        # (the deck on show takes the keys until it closes)
	if _starting:
		return
	if _pop_layer != null and _pop_layer.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause"):
			get_viewport().set_input_as_handled()
			_close_pop()
		return
	var key: InputEventKey = event as InputEventKey
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	if (key and key.pressed and not key.echo and key.keycode in [KEY_Q, KEY_E]) \
			or (pad and pad.pressed and Pad.b(pad) in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
		get_viewport().set_input_as_handled()
		if _t < 1.0:
			return      # (0.98.3: a key still on its way from the screen before, or the iPad's, opened it on Duel Monsters instead of All)
		StartLog.say("free duel: era tab stepped by a %s" % ("key" if key else "controller"))
		_step_era(-1 if (key and key.keycode == KEY_Q) or (pad and Pad.b(pad) == JOY_BUTTON_LEFT_SHOULDER) else 1)
		return
	# Tab / Y: choose for the other side.
	if (key and key.pressed and not key.echo and key.keycode == KEY_TAB and not key.shift_pressed) \
			or (pad and pad.pressed and Pad.b(pad) == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		var order: Array = (_teams()[0] + _teams()[1]).filter(func(sd): return versus.is_empty() or sd != "opp")
		_picking = str(order[(order.find(_picking) + 1) % order.size()])
		Sfx.play("card", -8.0)
		_refresh_pick()
		_focus_opp.call_deferred()
		return
	# Start (or F on the keyboard): the duel.
	if (pad and pad.pressed and Pad.b(pad) == JOY_BUTTON_START) or (key and key.pressed and not key.echo and key.keycode == KEY_F):
		get_viewport().set_input_as_handled()
		_start_duel()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause"):
		get_viewport().set_input_as_handled()
		close()


## However the screen goes (back, or into a duel), the standing pictures and their models go with it.
func _exit_tree() -> void:
	Avatars.full_keep([])


func close() -> void:
	if _starting:
		return
	if versus.has("rid") and str(Net.room.get("rid", "")) == str(versus["rid"]):
		Net.room_leave()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw.finished
	closed.emit()
	Avatars.full_keep([])
	queue_free()


# ------------------------------------------------------------------ multiplayer (0.97.8)

## The screen as one side of a duel against a person: you choose your duelist and your deck (any of
## Free Duel's: no cards to own, no prizes); the one who challenges also chooses the field and the
## rules, and the one who answers sees them as they were set.
func _apply_versus() -> void:
	var answering := bool(versus.get("answer", false))
	var fixed: Dictionary = versus.get("fixed", {})
	_header.text = Loc.t("MULTIPLAYER")
	_picking = "me"
	for c in [_theirs_card, _dif_card, _rnd_btn, _turbo_gv, _first_b, _hand_b, _gauntlet_b]:
		if c != null:
			(c as Control).visible = false
	if _turbo_btn != null:
		_turbo_btn.button_pressed = false
	_gauntlet = false
	_run = 0
	# Their side: a card that says who it is.
	var ob: Control = _slots["opp"]["button"]
	ob.disabled = true
	if _pick_btns.has("opp"):
		(_pick_btns["opp"] as Control).visible = false
	var cover := PanelContainer.new()
	cover.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.02, 0.04, 0.1, 0.94), 18, Color("2de2e6")))
	var crect := _seat_rect("opp")
	cover.position = crect.position + Vector2(10, 10)      # (where their seat rests, not where it is sliding in from)
	cover.size = crect.size - Vector2(20, 20)
	_vs_cover = cover
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(cover)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 10)
	cover.add_child(cv)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(0, 230)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var their_char := str(fixed.get("char", ""))
	face.texture = Portraits.get_portrait(their_char if answering and their_char != "" and their_char != "player" else "net:" + str(versus.get("peer", "")), true)
	_vs_face = face
	if face.texture != null or versus.has("rid"):
		cv.add_child(face)
	var nm := UITheme.label(str(versus.get("name", "")).to_upper(), 34, Color.WHITE, UITheme.title_font())
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(nm)
	var line := Loc.t("Chooses their own duelist and deck.")
	if answering:
		var who := Loc.t("their own duelist") if their_char in ["", "player"] else str(Characters.get_char(their_char).get("name", their_char))
		line = Loc.t("Plays as %s, with %s.") % [who, str(fixed.get("deck_name", ""))]
	if versus.has("rid"):
		line = Loc.t("Choosing their duelist and deck...")
	var ll := UITheme.label(line, 18, Color("2de2e6"))
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(ll)
	_vs_line = ll
	_vs_tag = UITheme.label("", 30, Color("5cf08a"), UITheme.title_font())
	_vs_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(_vs_tag)
	if answering:
		_vs_rule = str(fixed.get("rule", "anime" if bool(fixed.get("anime", false)) else "free"))
		_vs_fl = bool(fixed.get("fl", false))
	_build_vs_rules(answering)
	_vs_fit_rule()
	if answering and not versus.has("rid"):
		_vs_take(fixed)
	elif answering:
		for c in [_field_card, _rules_card]:
			if c != null:
				_lock(c as Control)
	_go.text = Loc.t("ACCEPT!") if answering else Loc.t("CHALLENGE!")
	_go.add_theme_font_size_override("font_size", 52)
	_go.tooltip_text = ""
	if versus.has("rid"):
		_room_setup()


## The field and the rules are the challenger's (or the room host's): shown, not changed.
func _vs_take(fixed: Dictionary) -> void:
	if true:
		_vs_rule = str(fixed.get("rule", "anime" if bool(fixed.get("anime", false)) else "free"))
		_vs_fl = bool(fixed.get("fl", false))
		if _vs_paint.is_valid():
			_vs_paint.call()
		_vs_fit_rule()
		_field = str(fixed.get("field", "auto"))
		if _field != "auto" and not FieldThemes.THEMES.has(_field):
			_field = "auto"
		_lp = int(fixed.get("lp", 8000))
		var is_match := str(fixed.get("mode", "single")) == "match"
		if _match_btn != null:
			_match_btn.button_pressed = is_match
		if _match_pair.size() == 2:
			(_match_pair[0] as Button).set_pressed_no_signal(not is_match)
			(_match_pair[1] as Button).set_pressed_no_signal(is_match)
		# (0.99.0) The room's Tag Duel, as the one who invited set it. In "vs" the first CPU is theirs.
		var tg: Dictionary = fixed.get("tag", {}) if fixed.get("tag") is Dictionary else {}
		var tmode := str(tg.get("mode", ""))
		if tmode in ["vs", "coop"] and versus.has("rid"):
			_mate = str(tg.get("b" if tmode == "vs" else "a", ""))
			_opp2 = str(tg.get("a" if tmode == "vs" else "b", ""))
			_set_net_tag(tmode)
		elif _net_tag_mode != "":
			_set_net_tag("")
		var dd := bool(fixed.get("destiny", true))
		if _fate_off_btn != null:
			_fate_off_btn.button_pressed = not dd
		if _fate_pair.size() == 2:
			(_fate_pair[0] as Button).set_pressed_no_signal(dd)
			(_fate_pair[1] as Button).set_pressed_no_signal(not dd)
		_refresh_all()
		for c in [_field_card, _rules_card]:
			if c != null:
				_lock(c as Control)


func _lock(c: Control) -> void:
	c.modulate = Color(1, 1, 1, 0.75)
	for n in c.find_children("*", "BaseButton", true, false):
		(n as BaseButton).disabled = true


## (Anime decks only) This duelist's anime decks, as this screen names them ("yugi@anime1").
func _anime_picks(key: String) -> Array:
	var out: Array = []
	if key == "player":
		return out
	var base := _base_of(key)
	for v in DeckTiers.versions_of(base):
		if str(v) in DeckTiers.ANIME_VERSIONS and DeckTiers.anime_key(base, str(v)) != "" and CardData.has_deck(DeckTiers.anime_key(base, str(v))):
			out.append(DeckTiers.with_version(base, str(v)))
	return out


## (Multiplayer) A rule was changed: your side is put back inside it.
func _vs_fit_rule() -> void:
	if _vs_rule == "own" and _me != "player":
		_choose("player")
	elif _vs_rule == "anime" and _anime_picks(_me).is_empty():
		for a in Net.anime_decks():
			if not _anime_picks(str(a[0])).is_empty():
				_me = str(a[0])
				_my_deck = str(_anime_picks(_me)[0])
				break
	elif _vs_rule == "anime" and not _anime_picks(_me).has(_my_deck):
		_my_deck = str(_anime_picks(_me)[0])
	_refresh_pick()


## The MULTIPLAYER card: the rule for duelists and decks, and the Forbidden/Limited list.
func _build_vs_rules(answering: bool) -> void:
	var holder: Control = _pop_pages.get("rules")
	if holder == null:
		return
	var card := _glass_card(holder, "MULTIPLAYER RULES")
	holder.move_child(card.get_parent(), 0)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 6)
	card.add_child(r1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	card.add_child(r2)
	var note := UITheme.label("", 13, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(note)
	var rule_bs := {}
	for rk in [["free", "Any duelist, any deck"], ["own", "Own duelist and decks"], ["anime", "Anime decks only"]]:
		var b := Button.new()
		b.text = Loc.t(str(rk[1]))
		b.toggle_mode = true
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		_pick_style(b)
		r1.add_child(b)
		rule_bs[rk[0]] = b
		var key := str(rk[0])
		b.pressed.connect(func():
			_vs_rule = key
			_vs_paint.call()
			_vs_fit_rule())
	var fl_bs: Array = []
	for k in 2:
		var b2 := Button.new()
		b2.text = Loc.t(["Forbidden/Limited: off", "Forbidden/Limited: on"][k])
		b2.toggle_mode = true
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.add_theme_font_size_override("font_size", 14)
		_pick_style(b2)
		r2.add_child(b2)
		fl_bs.append(b2)
		b2.pressed.connect(func():
			_vs_fl = k == 1
			_vs_paint.call())
	_vs_paint = func():
		for rk2 in rule_bs:
			(rule_bs[rk2] as Button).set_pressed_no_signal(rk2 == _vs_rule)
		(fl_bs[0] as Button).set_pressed_no_signal(not _vs_fl)
		(fl_bs[1] as Button).set_pressed_no_signal(_vs_fl)
		note.text = Loc.t({"free": "Both pick any duelist and any deck in the game. No cards to own.",
			"own": "Both play as their own duelist, with one of their own decks.",
			"anime": "Both play as a duelist from the shows, with one of the decks they had in the anime."}[_vs_rule])
		_paint_chips()
	_vs_paint.call()
	if answering:
		_lock(card.get_parent())


func _versus_go() -> void:
	if versus.has("rid") and _vs_ready:
		_room_ready(false)      # (pressed again: not ready, to change something)
		return
	if _vs_rule == "own" and _me != "player":
		Router.toast(Loc.t("This duel is with your own duelist and your own decks."), 3.0)
		return
	var send_deck := _my_deck
	if _vs_rule == "anime":
		var ver := _version_in(_me, _my_deck)
		send_deck = DeckTiers.anime_key(_base_of(_me), ver) if ver in DeckTiers.ANIME_VERSIONS else ""
		if send_deck == "" or not Net.anime_pick_ok(_me, send_deck):
			Sfx.play("error", -6.0)
			Router.toast(Loc.t("Anime decks only: pick a duelist from the shows and one of their anime decks."), 4.0)
			return
	if _vs_fl:
		var bad := Net.deck_problem(Net.deck_lists(_my_deck), true)
		if bad != "":
			Sfx.play("error", -6.0)
			Router.toast(bad, 5.0)
			return
	if (_my_deck == "custom" or _my_deck.begins_with("slot:")) and Collection.has_speed(CardData.deck_list(_my_deck)):
		Sfx.play("error", -6.0)
		Router.toast(Loc.t("That is a Turbo deck (it carries Speed Spells). Pick another deck."), 4.0)
		return
	if CardData.deck_list(_my_deck).size() < 40:
		Sfx.play("error", -6.0)
		Router.toast(Loc.t("That deck has fewer than 40 cards. Pick another deck."), 4.0)
		return
	if versus.has("rid"):
		_room_ready(true)
		return
	_starting = true
	Sfx.play("summon", -4.0)
	versus_done.emit({"char": _me, "deck": send_deck, "field": _field, "lp": _lp, "rule": _vs_rule, "fl": _vs_fl,
		"match": _match_btn != null and _match_btn.button_pressed,
		"destiny": not (_fate_off_btn != null and _fate_off_btn.button_pressed)})


# ------------------------------------------------------------------ the duel room (0.97.9)

## Open the room's screen for the room you are in (both sides call this once the other came in,
## and again when you come back from a duel together).
static func open_room() -> void:
	var r: Dictionary = Net.room
	var tree := Engine.get_main_loop() as SceneTree
	if r.is_empty() or tree == null:
		return
	for n in tree.root.find_children("*", "CharacterSelect", true, false):
		if str((n as CharacterSelect).versus.get("rid", "")) == str(r["rid"]) and not n.is_queued_for_deletion():
			return
	var peer := str(r["peer"])
	var cs := CharacterSelect.new()
	cs.versus = {"peer": peer, "name": str(Net.person(peer).get("name", "")), "answer": not bool(r["host"]), "rid": str(r["rid"]),
		"host": bool(r["host"]), "fixed": {}}
	cs.z_index = 120
	tree.root.add_child(cs)
	StartLog.say("multiplayer: in the duel room with %s (%s)" % [str(cs.versus["name"]), "host" if bool(r["host"]) else "guest"])


func _room_setup() -> void:
	_go.text = Loc.t("READY!")
	Net.room_event.connect(_on_room_event)
	Net.answered.connect(_on_room_answered)
	_vs_tag.text = Loc.t("Choosing...")
	_vs_tag.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	var t := Timer.new()
	t.wait_time = 0.2
	t.autostart = true
	t.timeout.connect(_room_tick)
	add_child(t)
	if not (Net.room.get("their", {}) as Dictionary).is_empty():
		_room_take(Net.room["their"])
	_room_tick()
	for arg in OS.get_cmdline_user_args():
		if arg == "--room-ready":      # dev: press READY! by itself after a moment
			get_tree().create_timer(3.0).timeout.connect(func():
				if not _vs_ready:
					_versus_go()
				print("ROOM ready pressed: ", _vs_ready, " as ", _me, " / ", _my_deck))
		elif arg.begins_with("--room-tag=") and bool(versus.get("host", false)):      # dev: the room's Tag Duel ("vs" or "coop")
			var md := arg.trim_prefix("--room-tag=")
			get_tree().create_timer(1.0).timeout.connect(func(): _set_net_tag(md))
		elif arg.begins_with("--room-shot="):      # dev: a picture of the room a moment after it opens
			var path := arg.trim_prefix("--room-shot=")
			get_tree().create_timer(6.0).timeout.connect(func():
				get_viewport().get_texture().get_image().save_png(path)
				print("ROOM shot ", path))


func _on_room_answered(a: Dictionary) -> void:
	if _vs_started and str(a.get("from", "")) == str(versus.get("peer", "")) and not a.get("cancelled", false):
		_vs_started = false
		_room_ready(false)
		Router.toast(Loc.t("The duel did not start. Press READY! again."), 4.0)


func _vs_rules() -> Dictionary:
	return {"rule": _vs_rule, "fl": _vs_fl, "field": _field, "lp": _lp,
		"mode": "match" if (_match_btn != null and _match_btn.button_pressed and _net_tag_mode == "") else "single",
		"destiny": not (_fate_off_btn != null and _fate_off_btn.button_pressed),
		"tag": {"mode": _net_tag_mode, "a": _mate, "b": _opp2} if _net_tag_mode != "" else {}}


func _vs_sig() -> String:
	var a := [_me, _my_deck]
	if bool(versus.get("host", false)):
		a.append(_vs_rules())
	return JSON.stringify(a)


func _vs_deck_name() -> String:
	if not _vs_deck_names.has(_my_deck):
		_vs_deck_names[_my_deck] = str(Net.deck_lists(_my_deck).get("name", ""))
	return str(_vs_deck_names[_my_deck])


## The deck as it is sent for the duel (Anime decks only: the anime deck's own key).
func _vs_send_deck() -> String:
	if _vs_rule == "anime":
		var ver := _version_in(_me, _my_deck)
		return DeckTiers.anime_key(_base_of(_me), ver) if ver in DeckTiers.ANIME_VERSIONS else ""
	return _my_deck


func _room_ready(on: bool) -> void:
	print("ROOM ready ", on)
	_vs_ready = on
	_vs_ready_sig = _vs_sig() if on else ""
	_go.text = Loc.t("READY ✓") if on else Loc.t("READY!")
	_go.add_theme_font_size_override("font_size", 46 if on else 52)
	Sfx.play("summon" if on else "card", -8.0)
	if on:
		Router.toast(Loc.t("Ready. The duel starts when %s is ready too. Press again to change something.") % str(versus.get("name", "")), 4.0)
	_room_tick()


func _room_tick() -> void:
	if Net.session != null:
		queue_free()      # (the duel is starting: this screen is done)
		return
	if str(Net.room.get("rid", "")) != str(versus.get("rid", "")) or _vs_started:
		return
	var host := bool(versus.get("host", false))
	if host:
		var rj := JSON.stringify(_vs_rules())
		if rj != _vs_rules_json:
			_vs_rules_json = rj
			_vs_rev += 1
	if _vs_ready and _vs_sig() != _vs_ready_sig:
		_room_ready(false)
	var st := {"char": _me, "deck_name": _vs_deck_name(), "ready": _vs_ready, "rev": _vs_rev if host else _vs_seen_rev}
	if host:
		st["rules"] = _vs_rules()
	var js := JSON.stringify(st)
	if js != _vs_sent:
		_vs_sent = js
		Net.room_send(st)
	if host and _vs_ready and bool(_vs_their.get("ready", false)) and int(_vs_their.get("rev", -1)) == _vs_rev:
		_room_start()


## The other side's pick (and, from the host, the rules) came in.
func _room_take(st: Dictionary) -> void:
	_vs_their = st
	var c := str(st.get("char", ""))
	if c != _vs_their_char and _vs_face != null:
		_vs_their_char = c
		var key := c if c != "" and c != "player" else "net:" + str(versus.get("peer", ""))
		_vs_face.texture = Portraits.get_portrait(key, true)
	if _vs_line != null:
		var who := Loc.t("their own duelist") if c in ["", "player"] else str(Characters.get_char(c).get("name", c))
		_vs_line.text = Loc.t("Plays as %s, with %s.") % [who, str(st.get("deck_name", ""))]
	if _vs_tag != null:
		_vs_tag.text = Loc.t("READY!") if bool(st.get("ready", false)) else Loc.t("Choosing...")
		_vs_tag.add_theme_color_override("font_color", Color("5cf08a") if bool(st.get("ready", false)) else UITheme.TEXT_DIM)
	if not bool(versus.get("host", false)) and st.has("rules") and int(st.get("rev", -1)) != _vs_seen_rev:
		var first := _vs_seen_rev < 0
		_vs_seen_rev = int(st.get("rev", -1))
		_vs_take(st["rules"])
		if _vs_ready:
			_room_ready(false)
		if not first:
			Router.toast(Loc.t("%s changed the rules.") % str(versus.get("name", "")), 3.0)
		_vs_sent = ""      # (say again which rules this side has seen)


func _on_room_event(ev: Dictionary) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion():
		return
	match str(ev.get("kind", "")):
		"state":
			_room_take(ev.get("state", {}))
		"left":
			Router.toast(Loc.t("%s left the duel room.") % str(versus.get("name", "")) if not bool(ev.get("gone", false)) else Loc.t("The line to %s dropped.") % str(versus.get("name", "")), 4.0)
			versus.erase("rid")
			_starting = false
			close()
		"start":
			# (the guest: the host says go; the answer is what was picked here)
			var ch: Dictionary = ev.get("challenge", {})
			_vs_started = true
			_go.text = Loc.t("Starting...")
			StartLog.say("multiplayer: room duel starts as %s with %s" % [_me, _my_deck])
			Net.accept(str(ch.get("cid", "")), _vs_send_deck(), _me)


## The host: both ready on the same rules. The usual challenge goes out with the room's mark, and
## the guest answers it by itself with its pick.
func _room_start() -> void:
	_vs_started = true
	_go.text = Loc.t("Starting...")
	var r := _vs_rules()
	var opts := {"deck": _vs_send_deck(), "mode": str(r["mode"]), "fl": bool(r["fl"]), "lp": int(r["lp"]), "destiny": bool(r["destiny"]),
		"free": true, "char": _me, "field": str(r["field"]), "rule": str(r["rule"]), "anime": str(r["rule"]) == "anime", "rid": str(versus["rid"]),
		"tag": r.get("tag", {})}
	StartLog.say("multiplayer: room duel starts as %s with %s on %s" % [_me, _my_deck, str(r["field"])])
	if not Net.challenge(str(versus["peer"]), opts):
		_vs_started = false
		_room_ready(false)
		Router.toast(Loc.t("They could not be reached. Try again in a moment."), 4.0)

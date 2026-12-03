extends Node
## Runs a duel: turn loop, player input, AI turns, and plays state events
## through the board (3D) and the HUD (2D).

const ME := 0
const AI := 1

var state := DuelState.new()
var ocg: OcgTable = null     # set when the new rules engine runs this duel (see OcgTable)
var board: DuelBoard
var hud: DuelHUD
var busy := false
var mode := ""  # "", "tribute", "attack"
var _shown = null                 # the monster whose arrival show just played
var _puzzle := {}                 # a duel puzzle: win this turn (see Puzzles)
var _menu_card = null
var _turn_done := false
var _finished := false
var _surrendered := false
var _autoplay := "--autoplay" in OS.get_cmdline_user_args() or "--auto-story" in OS.get_cmdline_user_args()
var _shows := not _autoplay or "--shows" in OS.get_cmdline_user_args()   # (dev: the big summon shows in autoplay too)
var _opp_key := "kaiba"
var _me_key := "player"
## (0.99.0) A Tag Duel: {"keys": [[you, your partner], [their first, their second]], "names": the same shape}.
## _me_key and _opp_key are always the two duelists in play: they change when a team tags.
var _tag := {}
var _said_low_me := false
var _tag_shots := 0


## Is your partner the one in play for your team right now? (Their hand is theirs: not on your screen.)
func _mate_now() -> bool:
	return ocg != null and ocg.d.tag and not ocg.mine_now()


## A card reaches your team's hand: onto your screen only when it is your own hand.
func _hand_gets(card) -> void:
	if not _mate_now():
		hud.add_hand_card(card)
var _pending_tributes := 0
var _said_low := false
var _won := false
var _ai_level := 1
var _start_lp: Array = [8000, 8000]
var _my_low := 99999          # the least Life Points you had in this duel (for the medals)
var _my_directs := 0          # direct attacks you made (a Practice class may ask for none)
var _my_summons_now := 0      # monsters you put on the field this turn, Normal and Special
var _my_summons_most := 0     # ... the most in any one of your turns
var _my_turns := 0            # turns of your own so far
var _theme := "duel"          # the music for this opponent
var _materials: Array = []
var _opened := false             # the opening already played on the field
var _vs_key := ""                # who this duelist is on your record (how the last duel with them went)
## Dev: the AI plays your side too, but through the human path, with prompts answered at random.
var _human_test := "--human-test" in OS.get_cmdline_user_args()
var _asked := {}

signal _turn_finished


## (0.97.1) The aces of both decks: their art is read now, off to one side, so their big scenes
## do not stop the duel to read it.
func _warm_shows() -> void:
	var ids: Array = []
	for p in 2:
		for c in state.players[p].deck + state.players[p].extra:
			var d: Dictionary = c.data
			if (SummonShow.wants(d) or SummonShow.attack_name(d) != "") and not ids.has(c.id):
				ids.append(c.id)
	Cards.warm_art(ids)
	if Settings.big_shows:
		SummonShow.warm(self)


func _ready() -> void:
	# Before every duel, the autosave: if anything goes wrong in it, you lose a minute at most.
	if not _autoplay:
		Saves.autosave(true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--caption="):
			# Dev: the activation line at the top, for a screenshot (by card id).
			var capid := int(a.get_slice("=", 1))
			get_tree().create_timer(5.0).timeout.connect(func():
				var fake := {"data": CardData.get_card(capid), "id": capid}
				var nm := str(fake["data"].get("name", ""))
				hud.action_caption("⚠  " + Loc.t("%s activates %s") % [str(Characters.get_char(_opp_key).get("name", "")), nm], CardText.gist(nm, str(fake["data"].get("desc", ""))), Color("ff4dd2"), false))
		if a.begins_with("--show=") or a.begins_with("--strike="):
			# Dev: hold a card's arrival or attack show on screen for a screenshot (by card id).
			var cid := int(a.get_slice("=", 1))
			var strike := a.begins_with("--strike=")
			get_tree().create_timer(4.0).timeout.connect(func():
				var cd: Dictionary = Cards.get_card(cid).duplicate()
				cd["id"] = cid
				SummonShow.dev_hold = 30.0
				if strike:
					SummonShow.strike(self, cd, true)
				else:
					SummonShow.play(self, cd, true))
	# Backs of the cards: your own sleeve, and the opponent's ace on theirs.
	var cfg0: Dictionary = Router.duel_config
	var me0 := str(cfg0.get("player_char", "player"))
	Cards.duel_backs = [Cards.player_back() if (me0 == "player" or Settings.sleeve != "default") else Cards.back_for_char(me0),
			Cards.back_for_char(str(cfg0.get("opponent", "kaiba")))]
	get_viewport().physics_object_picking = true
	Pad.walk_mode = false
	Pad.both_sticks = true
	Pad.hint("X  next phase     Y Y  end turn")
	Music.play("duel")
	DuelAudio.reset()
	# A duel is the loud part of the game: music and effects come up, the crowd is in the room.
	Sfx.boost_db = 4.0
	Music.set_boost(3.5)
	if str(cfg0.get("opponent_model", "")) != "" and str(cfg0.get("opponent", "")) != "":
		Avatars.look_as[str(cfg0["opponent"])] = str(cfg0["opponent_model"])      # (a duelist of the worlds: see Avatars.look_as)
	board = DuelBoard.new()
	board.theme = FieldThemes.resolve(str(cfg0.get("field", Settings.field_theme)), str(cfg0.get("opponent", "kaiba")))
	if cfg0.get("turbo", false):
		board.turbo = true
		board.theme = {"key": "highway", "name": "New Domino Highway", "base": Color("05070d"), "accent": Color("ff8a3a"), "accent2": Color("2de2e6"),
			"pattern": 1, "sky_top": Color("03040a"), "sky_horizon": Color("26163a"), "fog": Color("0c0a18")}
		Music.play("turbo")
		Sfx.ambience("wind", -24.0)      # (0.74.1: the engines are the runners' own now; the air rushing past stays)
	add_child(board)
	if board.track != null:
		# (0.74.0) The weather on the road: the same as the highway you rode in from, otherwise
		# any hour, sometimes rain.
		var w: Dictionary = Router.roam.get("ride_weather", {}) if str(cfg0.get("return_to", "")) == Router.RIDE else {}
		if w.is_empty():
			w = {"mood": ["dusk", "dusk", "night", "dawn"][randi() % 4], "rain": randf() < 0.25}
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--weather="):
				w = {"mood": a.trim_prefix("--weather=").get_slice(",", 0), "rain": "rain" in a}
		board.track.set_weather(str(w["mood"]), bool(w["rain"]), board.camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = DuelHUD.new()
	hud.theme = UITheme.build()
	layer.add_child(hud)
	board.card_clicked.connect(_on_board_card_clicked)
	board.card_hovered.connect(_on_board_card_hovered)
	board.finisher_hit.connect(func(at: Vector3, col: Color):
		var cam := get_viewport().get_camera_3d()
		var sp: Vector2 = hud.get_viewport_rect().size * 0.5
		if cam and not cam.is_position_behind(at):
			sp = cam.unproject_position(at)
		ScreenFx.flash(hud, Color.WHITE.lerp(col, 0.25), 0.4, 0.9)
		ScreenFx.shatter(hud, sp, 1.25)
		ScreenFx.speed_lines(hud, sp, Color(1, 1, 1, 0.8), 0.7))
	board.direct_clicked.connect(_on_direct_attack)
	board.ace_summoned.connect(func(inst):
		Sfx.play("gong", -9.0, 1.2)
		Sfx.play("rare", -8.0)
		if inst == _shown:
			return   # it already had its own arrival (SummonShow)
		hud.summon_cinematic(inst.cname(), int(inst.data.get("atk", 0)), int(inst.data.get("def", 0)),
			board._frame_color(inst), inst.owner == ME))
	hud.hand_card_pressed.connect(_on_hand_card_pressed)
	# A duelist's mouth moves for as long as their line takes to say (about 15 letters a second).
	hud.said.connect(func(sp: int, text: String): board.duelist_mouth(sp, clampf(text.length() * 0.065, 0.7, 4.0)))
	hud.hand_drag.connect(_on_hand_drag)
	hud.can_drag = func(inst): return _my_turn() and mode == "" and not _drop_plan(inst).is_empty()
	hud.drop_handler = _on_hand_drop
	board.deck_clicked.connect(_on_deck_clicked)
	board.pile_clicked.connect(func(p): hud.show_piles(p))
	hud.pile_usable = func(): return ocg.pile_effects() if ocg != null else []
	hud.pile_chosen.connect(func(inst):
		hud.hide_piles()
		if ocg != null:
			ocg.use_pile_card(inst))
	hud.hand_card_hovered.connect(func(inst): hud.inspect(inst))
	hud.equip_note = func(inst): return DuelBoard.equip_note(state, inst)
	hud.phase_button.connect(_on_phase_button)
	hud.action_chosen.connect(_on_action)
	hud.cancel_pressed.connect(_cancel_mode)
	hud.direct_attack_pressed.connect(_on_direct_attack)
	hud.pause_action.connect(_on_pause_action)
	hud.extra_pressed.connect(_on_extra_pressed)
	board.extra_clicked.connect(_on_extra_pressed)
	hud.speed_pressed.connect(_on_speed_pressed)
	hud.extra_chosen.connect(_on_extra_chosen)
	_start()


func _debug_cine() -> void:
	await get_tree().create_timer(4.0).timeout
	var inst = state._make(89631139, ME)
	if "--battle-demo" in OS.get_cmdline_user_args():
		# Two monsters on the field, ours attacks theirs and it shatters.
		var foe = state._make(89631139, AI)
		await board.anim_summon(ME, inst, 2, false)
		await board.anim_summon(AI, foe, 2, false)
		await board.anim_declare(ME, inst, foe)
		await board.anim_battle(ME, inst, foe)
		await board.anim_destroy(foe)
		if "--fx-demo" in OS.get_cmdline_user_args():
			# Every strike kind, then the signature card effects, one after another.
			for id in [6368038, 70781052, 46986414, 89631139, 13039848]:
				StrikeFx.play(board, state._make(id, ME), board.monster_zone_pos(ME, 2), board.monster_zone_pos(AI, 2))
				await get_tree().create_timer(1.0).timeout
			for nm in ["Raigeki", "Dark Hole", "Mirror Force", "Swords of Revealing Light", "Monster Reborn", "Magic Cylinder"]:
				StrikeFx.card(board, nm, ME)
				await get_tree().create_timer(1.3).timeout
		return
	board.hologram(inst, board.monster_zone_pos(ME, 2))


func _start() -> void:
	print("DUEL START vs ", Router.duel_config.get("opponent", "?"), " cfg keys ", Router.duel_config.keys())
	if "--cine" in OS.get_cmdline_user_args() or "--battle-demo" in OS.get_cmdline_user_args():
		_debug_cine()
	if FxDemo.wanted() != "":
		FxDemo.run(self)
	DuelFx.warm(board)
	ElementFx.warm(board)
	CardFx.warm(board)
	StrikeFx.warm(board)
	CutIn.warm(hud, hud.portrait_keys)
	var opp_ace_id := int(Characters.get_char(_opp_key).get("ace", 0))
	if opp_ace_id != 0:
		board.ace_ids[opp_ace_id] = true
	var cfg: Dictionary = Router.duel_config
	if not OcgTable.wanted(cfg):
		# The rules engine runs every duel. If its library did not load here, there is no duel.
		print("DUEL ENGINE not loaded: ", OcgCore.why_not())
		Router.toast(Loc.t("The rules engine did not load on this computer, so duels cannot start. Send the file engine_status.txt from the saves folder."), 9.0)
		Router.go(cfg.get("return_to", Router.MAIN_MENU))
		return
	state = OcgMirror.new()
	ocg = OcgTable.new(self)
	# A recorded duel being played back (see Replays): the table takes everything from the recording.
	_replay = Router.duel_config.get("replay", {})
	ocg.replay = _replay
	if not _replay.is_empty():
		# (again here for "watch it again": the cards a replay brings with it are settled per table)
		Replays.settle(_replay, Router.duel_config)
		_replay_ui()
	else:
		Replays.last_saved = ""
		CardData.GUEST.clear()
	ocg.level = OcgTable.level_for(cfg)
	print("DUEL ENGINE new, opponent level ", ocg.level)
	if cfg.get("net", false):
		await _start_net(cfg)
		return
	_opp_key = cfg.get("opponent", "kaiba")
	Avatars.dress = {}
	if str(cfg.get("opponent_coat", "")) != "":
		Avatars.dress[_opp_key] = str(cfg["opponent_coat"])
	if str(cfg.get("player_coat", "")) != "":
		Avatars.dress[str(cfg.get("player_char", "player"))] = str(cfg["player_coat"])
	_ai_level = int(cfg.get("difficulty", 1))
	# Who you face decides how they play and what you hear.
	var mood := str(Characters.get_char(_opp_key).get("personality", ""))
	var opp_ace := int(Characters.get_char(_opp_key).get("ace", 0))
	if opp_ace == 0:
		opp_ace = int(CardData.NAME_TO_ID.get(str(Characters.get_char(_opp_key).get("ace_name", "")).to_lower(), 0))
	if not cfg.get("turbo", false):
		_theme = {"cocky": "duel_rival", "cool": "duel_rival", "dark": "duel_dark", "wild": "duel_wild"}.get(mood, "duel")
		# A boss brings their own music.
		if cfg.has("music"):
			_theme = str(cfg["music"])
		Music.play(_theme)
		DuelAudio.theme = _theme
	var opp: Dictionary = Characters.get_char(_opp_key)
	var my_deck: String = cfg.get("player_deck", "yugi")
	var opp_deck: String = cfg.get("opponent_deck", opp.get("deck", "kaiba"))
	var opp_name: String = str(cfg.get("opponent_name", opp.get("name", "Rival")))
	_vs_key = "%s|%s" % [_opp_key, opp_name]
	_me_key = cfg.get("player_char", "player")
	var me_info := Portraits.info(_me_key)
	var me_name: String = me_info.get("name", Profile.duelist_name)
	if not _replay.is_empty():
		# (the names the duel was played under, whoever is watching)
		me_name = str(_replay["setup"]["names"][0])
		opp_name = str(_replay["setup"]["names"][1])
	hud.set_names(me_name, opp_name)
	hud.set_portraits(_me_key, _opp_key)
	var first := randi() % 2
	_puzzle = Puzzles.by_id(str(cfg.get("puzzle", "")))
	if not _puzzle.is_empty():
		cfg["first"] = ME
		opp_name = Loc.t("Puzzle")
		hud.set_names(me_name, opp_name)
	var ms: Dictionary = Router.match_state if cfg.get("match", false) else {}
	if not _autoplay and not ms.is_empty() and int(ms.get("last_loser", -1)) >= 0:
		# In a Match the loser of the last duel decides who starts.
		hud.banner(Loc.t("MATCH  ·  DUEL %d") % int(ms["game"]), UITheme.GOLD)
		if int(ms["last_loser"]) == ME:
			first = ME if await hud.ask_choice("You lost the last duel, so you choose", ["Go first", "Go second"]) == 0 else AI
		else:
			first = AI
	elif not _autoplay and not cfg.has("first"):
		# A coin toss or rock-paper-scissors, played out: the winner decides who starts.
		if _human_test or "--end-test" in OS.get_cmdline_user_args() or "--skip-opening" in OS.get_cmdline_user_args():
			first = int(cfg.get("first_turn", randi() % 2))
		else:
			# The opening plays on the field itself: a look at each duelist with their name
			# across the bottom, the two of them squared up, VS, and the game for the first turn
			# right there between them.
			board.add_duelists(_me_key, _opp_key)
			# (0.99.0) A Tag Duel opens with all four on the field: each team's two side by side.
			var tg0: Dictionary = cfg.get("tag", {})
			var duo_open := not tg0.is_empty() and not bool(cfg.get("turbo", false))
			var mate_keys := ["", ""]
			var mate_names := ["", ""]
			if duo_open:
				mate_keys = [str(tg0.get("mate", "joey")), str(tg0.get("opp2", "bakura"))]
				mate_names = [str(tg0.get("mate_name", Portraits.info(mate_keys[0]).get("name", mate_keys[0]))),
					str(tg0.get("opp2_name", Characters.get_char(mate_keys[1]).get("name", mate_keys[1])))]
				_tag = {"keys": [[_me_key, mate_keys[0]], [_opp_key, mate_keys[1]]], "names": [[me_name, mate_names[0]], [opp_name, mate_names[1]]]}
				board.add_mates(mate_keys[0], mate_keys[1])
				Avatars.read_ahead(mate_keys)
			_go_live()
			hud.set_chrome(false)
			var dz := DuelBoard.DUELIST_Z
			var opp_col := Color(opp.get("color", UITheme.DANGER))
			var me_col: Color = me_info.get("color", Profile.color())
			var opp_sub: String = Loc.t("%s Deck") % CardData.deck_name(opp_deck)
			if str(opp.get("title", "")) != "":
				opp_sub = "%s  ·  %s" % [Loc.t(str(opp["title"])), opp_sub]
			if duo_open:
				# (the pair, nearly head on: the one who starts a step ahead, their partner beside them)
				opp_sub = Loc.t("Tag team with %s") % mate_names[1]
				board.cam_cut(Vector3(-1.0, 1.35, -dz + 5.4), Vector3(-0.3, 1.4, -dz - 0.2))
				board.cam_drift(Vector3(-0.55, 1.45, -dz + 4.1), 5.4)
			else:
				board.cam_cut(Vector3(2.4, 1.25, -dz + 4.8), Vector3(0.0, 1.5, -dz))
				board.cam_drift(Vector3(1.3, 1.5, -dz + 3.4), 2.6)
			# The face-off: the music steps back while the two of them have their say.
			Voices.focus(true)
			await get_tree().create_timer(0.3).timeout
			# Each of them gets as long as their line takes out loud, so nobody talks over the other.
			var opp_line := _opp_intro()
			var opp_len := maxf(2.5, Voices.length(_opp_key, Characters.last_en, false) + 0.5)
			hud.name_plate(1, opp_name, opp_sub, opp_col, opp_len - 0.6, opp_line)
			_dev_snap("lead1", 1.0)
			Voices.say_kind(_opp_key, "intro", Characters.last_en, false)
			board.duelist_gesture(1, "intro")
			if duo_open:
				get_tree().create_timer(0.7).timeout.connect(func(): board.mate_act(1, "listen"))
			await get_tree().create_timer(opp_len).timeout
			if duo_open:
				await _mate_intro(1, mate_keys[1], mate_names[1], opp_name, Color(Characters.get_char(mate_keys[1]).get("color", opp_col)))
				board.cam_cut(Vector3(-1.3, 1.35, dz - 5.4), Vector3(-0.25, 1.4, dz + 0.2))
				board.cam_drift(Vector3(-0.8, 1.45, dz - 4.1), 5.4)
			else:
				board.cam_cut(Vector3(-2.4, 1.25, dz - 4.8), Vector3(0.0, 1.5, dz))
				board.cam_drift(Vector3(-1.3, 1.5, dz - 3.4), 2.2)
			var my_line := Loc.t(Characters.line(_me_key, "intro"))
			var my_len := maxf(2.0, Voices.length(_me_key, Characters.last_en, true) + 0.5)
			var my_sub := (Loc.t("Tag team with %s") % mate_names[0]) if duo_open else (Loc.t("%s Deck") % CardData.deck_name(my_deck))
			hud.name_plate(0, me_name, my_sub, me_col, my_len - 0.5, my_line)
			_dev_snap("lead0", 1.0)
			Voices.say_kind(_me_key, "intro", Characters.last_en, true)
			board.duelist_gesture(0, "intro")
			if duo_open:
				get_tree().create_timer(0.7).timeout.connect(func(): board.mate_act(0, "listen"))
			await get_tree().create_timer(my_len).timeout
			if duo_open:
				await _mate_intro(0, mate_keys[0], mate_names[0], me_name, Color(Portraits.info(mate_keys[0]).get("color", me_col)))
			# Over your shoulder, the whole field between you and them.
			board.cam_cut(Vector3(3.0, 2.5, dz + 3.9), Vector3(-2.4, 1.2, -dz))
			board.cam_drift(Vector3(2.6, 2.7, dz + 3.5), 8.0)
			Voices.focus(false)
			await hud.vs_slam(me_col, opp_col)
			if cfg.has("first_turn"):
				# Already settled on the road (the ride into a Turbo Duel): no game for it.
				first = int(cfg["first_turn"])
				await get_tree().create_timer(0.5).timeout
			else:
				var og := OpeningGame.new()
				og.board = board
				og.me_key = _me_key
				og.opp_key = _opp_key
				og.me_name = me_name
				og.opp_name = str(opp.get("short", opp_name)) if str(opp.get("short", "")) != "" else opp_name
				og.me_color = me_info.get("color", Profile.color())
				og.opp_color = Color(opp.get("color", Color("ff5a6e")))
				if "--shown-coin" in OS.get_cmdline_user_args():      # dev: the online toss, played out offline
					og.shown_first = 0
				hud.add_child(og)
				_dev_snap("game", 2.0)
				_dev_snap("game2", 5.2)
				first = ME if await og.finished else AI
			_opened = true
			board.cam_release(1.1)
			hud.set_chrome(true)
			_dev_snap("corners", 9.0)
	if _autoplay and cfg.has("first_turn"):
		first = int(cfg["first_turn"])
	if cfg.has("first") and int(cfg["first"]) in [0, 1] and _puzzle.is_empty() and ms.is_empty():
		first = int(cfg["first"])      # (0.99.0: Free Duel's "I go first / They go first" skipped the opening game and then tossed a coin anyway)
	if "--first=me" in OS.get_cmdline_user_args():
		first = ME
	state.defer_fx = true
	state.turbo = cfg.get("turbo", false)
	if state.turbo:
		hud.enable_turbo()
		hud.speed_need = func(inst): return state.speed_need(inst)
	state.manual = [not _autoplay, false]
	hud.auto_answer = _human_test
	# (A street duelist with "Yusei's deck" plays the plain version; only Yusei plays his own.)
	# (In Free Duel, a deck you hand the opponent yourself is the real one.)
	var opp_plain := SignatureDecks.borrowed(str(DeckTiers.split(opp_deck)[0]), _opp_key) and not bool(cfg.get("opponent_deck_full", false))
	# (A few duelists have a list the CPU can pilot: SignatureDecks.cpu picks it for the opponent only.)
	SignatureDecks.cpu = true
	var opp_list := CardData.legend_deck(opp_deck, opp_plain) if _ai_level >= 2 else CardData.deck_list(opp_deck, opp_plain)
	var opp_extra: Array[int] = CardData.extra_list(opp_deck, opp_plain)
	SignatureDecks.cpu = false
	var extra_hand := int(cfg.get("hand", 5)) - 5
	state.bonus_cards = [extra_hand, extra_hand]   # (the opponent's edge is how it thinks, not an extra card)
	# Destiny Draw: as the Free Duel screen says, else as Settings says. Never in a puzzle.
	# You always have it; of your opponents, the strong ones do: 4 and 5 stars, and story bosses.
	state.destiny = bool(cfg.get("destiny", Settings.destiny_draw)) and str(cfg.get("puzzle", "")) == ""
	state.destiny_who = [true, bool(cfg.get("destiny_opp", _ai_level >= 3 or (_ai_level >= 2 and bool(cfg.get("rare", false)))))]
	if "--destiny-all" in OS.get_cmdline_user_args():
		state.destiny_who = [true, true]   # dev: both sides may, whatever the difficulty
	board.state_ref = state
	var my_list: Array[int] = CardData.deck_list(my_deck)
	var my_extra: Array[int] = CardData.extra_list(my_deck)
	# Decks handed over as plain lists of cards (the Deck Building class): no Extra Deck.
	if cfg.has("player_list"):
		my_list.clear()
		my_extra.clear()
		for id in cfg["player_list"]:
			my_list.append(int(id))
	if cfg.has("opponent_list"):
		opp_list.clear()
		opp_extra.clear()
		for id in cfg["opponent_list"]:
			opp_list.append(int(id))
	# (0.94.0) YOUR deck is ridden as you built it: nothing is added to it any more (seven Speed
	# Spells you did not own used to be put on top of it). See Collection.duel_lists.
	Collection.duel_lists(my_list, opp_list, state.turbo)
	var events: Array
	if not _puzzle.is_empty():
		# The position is handed to the engine as it stands: your hand, both fields, the Graveyards.
		first = ME
		var lay := {"hand": [Puzzles.hand_ids(_puzzle), []], "mons": [[], []], "gy": [[], []]}
		for side in 2:
			for pair in _puzzle.get("mine" if side == 0 else "theirs", []):
				(lay["mons"][side] as Array).append([Puzzles._id(str(pair[0])), str(pair[1])])
			for n in _puzzle.get("my_gy" if side == 0 else "their_gy", []):
				(lay["gy"][side] as Array).append(Puzzles._id(str(n)))
		ocg.puzzle = true
		ocg.prepare([], Puzzles.filler_ids(), [], [], me_name, opp_name, first, [0, 5], lay, {"flags": OcgCore.ATTACK_FIRST_TURN})
		events = []
		cfg["my_lp"] = int(_puzzle.get("my_lp", 4000))
		cfg["opp_lp"] = int(_puzzle.get("opp_lp", 4000))
	else:
		var speed0 := [0, 0]
		if state.turbo:
			var tune0 := int(Collection.record.get("runner_tune", 0))
			if cfg.has("speed_start"):
				speed0 = [int((cfg["speed_start"] as Array)[0]), int((cfg["speed_start"] as Array)[1])]
			elif tune0 > 0 and not _autoplay:
				speed0 = [tune0, 0]
		var lay := {"turbo": state.turbo}
		# (0.99.0) A Tag Duel: your partner and their second duelist, each with a Deck of their own.
		var tg: Dictionary = cfg.get("tag", {})
		if not tg.is_empty() and not state.turbo:
			var mate_key := str(tg.get("mate", "joey"))
			var opp2_key := str(tg.get("opp2", "bakura"))
			var mate_deck := str(tg.get("mate_deck", Characters.get_char(mate_key).get("deck", "joey")))
			var opp2_deck := str(tg.get("opp2_deck", Characters.get_char(opp2_key).get("deck", "bakura")))
			SignatureDecks.cpu = true
			var mate_list: Array = Array(CardData.deck_list(mate_deck))
			var mate_extra: Array = Array(CardData.extra_list(mate_deck))
			var opp2_plain := SignatureDecks.borrowed(str(DeckTiers.split(opp2_deck)[0]), opp2_key) and not bool(tg.get("opp2_full", false))
			var opp2_list: Array = Array(CardData.legend_deck(opp2_deck, opp2_plain) if _ai_level >= 2 else CardData.deck_list(opp2_deck, opp2_plain))
			var opp2_extra: Array = Array(CardData.extra_list(opp2_deck, opp2_plain))
			SignatureDecks.cpu = false
			if tg.has("mate_list"):      # (online: your partner is a person, with the deck they sent)
				mate_list = (tg["mate_list"] as Array).duplicate()
				mate_extra = (tg.get("mate_extra", []) as Array).duplicate()
			var mate_name := str(tg.get("mate_name", Portraits.info(mate_key).get("name", mate_key)))
			var opp2_name := str(tg.get("opp2_name", Characters.get_char(opp2_key).get("name", opp2_key)))
			lay["tag"] = {"decks": [mate_list, opp2_list], "extras": [mate_extra, opp2_extra], "names": [mate_name, opp2_name]}
			_tag = {"keys": [[_me_key, mate_key], [_opp_key, opp2_key]], "names": [[me_name, mate_name], [opp_name, opp2_name]]}
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--lay="):
				# Dev: cards already in place, by name, from a JSON file:
				#   {"hand": [[..], [..]], "mons": [[[name, "atk"|"def"|"set"]], []], "st": [[name | [name, "up"]], []], "gy": [[..], [..]]}
				var lj = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--lay=")))
				if lj is Dictionary:
					for k in lj:
						var sides: Array = []
						for side in lj[k]:
							var row: Array = []
							for x in side:
								row.append([Puzzles._id(str(x[0])), str(x[1])] if x is Array else (int(x) if str(x).is_valid_int() else Puzzles._id(str(x))))
							sides.append(row)
						lay[k] = sides
		ocg.prepare(my_list, opp_list, my_extra, opp_extra, me_name, opp_name, first,
				[5 + int(state.bonus_cards[ME]), 5 + int(state.bonus_cards[AI])], lay,
				{"speed": speed0, "destiny": [state.destiny and state.destiny_who[ME], state.destiny and state.destiny_who[AI]]})
		events = []
	# House rules from Free Duel: starting Life Points (and what a Gauntlet carried over).
	_start_lp = [int(cfg.get("lp", DuelState.START_LP)), int(cfg.get("lp", DuelState.START_LP))]
	if cfg.has("my_lp"):
		_start_lp[ME] = int(cfg["my_lp"])
	if cfg.has("opp_lp"):
		_start_lp[AI] = int(cfg["opp_lp"])
	if "--destiny-low" in OS.get_cmdline_user_args():
		_start_lp[ME] = 1500   # dev: you start in trouble, so the Destiny Draw offer comes on your first draw
	# A burger set from Burger World: 500 extra Life Points, once.
	if Router.roam.get("fed", false) and not _autoplay and _replay.is_empty():
		Router.roam["fed"] = false
		_start_lp[ME] += 500
		get_tree().create_timer(3.0).timeout.connect(func(): Router.toast(Loc.t("Well fed: +500 Life Points.")))
	for p in 2:
		if _start_lp[p] != DuelState.START_LP:
			state.players[p].lp = _start_lp[p]
			hud.set_lp(p, _start_lp[p], 0)
	for p in 2:
		board.set_deck_count(p, state.players[p].deck.size())
	_update_counts()
	hud.set_phase_buttons("", false, false)
	hud.set_extra_button(state.players[ME].extra.size(), 0, false)
	board.set_extra_count(ME, state.players[ME].extra.size(), 0)
	_warm_shows()
	board.set_extra_count(AI, state.players[AI].extra.size())
	if not _opened:
		board.add_duelists(_me_key, _opp_key)
		_go_live()
	if not ocg.d.tag:
		_tag = {}
	elif not _replay.is_empty():
		# (a recorded Tag Duel: the names it was played under)
		var rn: Array = (_replay["setup"]["lay"]["tag"] as Dictionary).get("names", ["", ""])
		_tag["names"] = [[me_name, str(rn[0])], [opp_name, str(rn[1])]]
	await _tag_seats()
	var fly := "--no-fly" not in OS.get_cmdline_user_args()
	_bring_spirit()
	if _opened:
		await get_tree().create_timer(0.7).timeout
	elif not _autoplay:
		if fly:
			board.intro_hold()
		hud.name_plate(1, opp_name, (Loc.t("Tag team with %s") % str(_tag["names"][AI][1])) if not _tag.is_empty() else (Loc.t("%s Deck") % CardData.deck_name(opp_deck)), Color(opp.get("color", UITheme.DANGER)), 1.4)
		board.duelist_gesture(1, "intro")
		_talk(AI, "intro", 1.0, 0.0)
		if not _tag.is_empty() and board.has_mate(AI):
			# (their partner steps up too, with their own plate)
			var t2: Array = _tag["names"][AI]
			var k2 := str(_tag["keys"][AI][1])
			get_tree().create_timer(1.5).timeout.connect(func():
				if is_inside_tree():
					hud.name_plate(1, str(t2[1]), Loc.t("Tag team with %s") % str(t2[0]), Color(Characters.get_char(k2).get("color", UITheme.DANGER)), 1.3)
					board.mate_gesture(AI, "intro"))
		if fly:
			await board.intro_duelists()
		# Boss rules are said out loud before the first draw.
		if cfg.has("rule"):
			hud.effect_text(Loc.t(str(cfg["rule"])))
			await hud.banner("SPECIAL RULE", UITheme.GOLD, true)
		get_tree().create_timer(2.5).timeout.connect(func(): _lumen("start" if randf() < 0.6 else ("first" if state.current == ME else "second")))
	else:
		if fly:
			board.intro_flyover(2.5)
		await get_tree().create_timer(0.5).timeout
		_talk(AI, "intro", 1.0, 0.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rider-shot="):
			var rs := int(a.substr(13))
			board.duelist_shot(rs, 0.1)
			for k in 40:
				var pose := ""
				for pa in OS.get_cmdline_user_args():
					if pa.begins_with("--pose="):      # dev: look at one motion, slowed down (--rider-shot=0 --pose=draw --shots=x)
						pose = pa.substr(7)
				if pose != "":
					# (several motions, one after the other: --pose=draw,play,point)
					var list := pose.split(",")
					if k >= list.size():
						break
					var one := str(list[k])
					if one.begins_with("act:"):      # (a moment of the duel, with everything that goes with it: --pose=act:draw)
						print("POSE ", one, " ", board.duelist_act(rs, one.substr(4)))
					else:
						print("POSE ", one, " ", (board._duelists[rs] as RoamFigure).gesture(one, 0.25))
					await get_tree().create_timer(4.6).timeout
				elif "--pose-lose" in OS.get_cmdline_user_args():
					(board._duelists[rs] as RoamFigure).play_once("lose")
				else:
					board.duelist_gesture(rs, "intro")
				if pose == "":
					if k >= 12:
						break
					await get_tree().create_timer(2.5).timeout
	if not _autoplay and _puzzle.is_empty():
		# A held breath, then both of them shout it as the word lands and the music comes back up.
		Voices.focus(true)
		await get_tree().create_timer(0.35).timeout
		Voices.shout(_me_key, _opp_key, Voices.DUEL)
		Voices.focus(false)
	await hud.banner("DUEL!", Comic.YELLOW)
	if "--handtest" in OS.get_cmdline_user_args():
		# Dev: move the hand around with the mouse and print what happened (see DuelHud.dev_hand_test).
		get_tree().create_timer(9.0).timeout.connect(hud.dev_hand_test)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cutin="):
			# Dev: hold a cut-in on screen for a screenshot. me | opp | big | hit
			var what := a.trim_prefix("--cutin=")
			get_tree().create_timer(5.0).timeout.connect(func():
				if what == "say":
					hud.say(0, "My turn. Draw!")
					hud.say(1, "You're wasting my time. Let's get this over with.")
				elif what == "hit":
					hud.impact(Vector3(0, 0.3, -1.5), Color("ff5a7a"), 1.0)
					hud._float_number(1, -2400)
				elif what == "opp":
					hud.cut_in(1, "BLUE-EYES WHITE DRAGON", "Attack!", Color("ff5a7a"), 30.0)
				elif what == "big":
					hud.cut_in(0, "DARK MAGICIAN", "ATK 2500   ·   DEF 2100", Color("a070ff"), 30.0, true)
				else:
					hud.cut_in(0, "TRAP CARD!", "Mirror Force", Color("ff4dd2"), 30.0))
	if "--level-demo" in OS.get_cmdline_user_args():
		# Dev: two monsters of yours on the field, then the Level of one is lowered by an effect:
		# its star must say the new Level (0.72.5).
		await _play(events)
		var lv_a = state._make(89631139, ME)
		var lv_b = state._make(70781052, ME)
		state.players[ME].field[1] = lv_a
		state.players[ME].field[2] = lv_b
		lv_a.face_up = true
		lv_b.face_up = true
		await board.anim_summon(ME, lv_a, 1, false)
		await board.anim_summon(ME, lv_b, 2, false)
		board.refresh_stats(state)
		await get_tree().create_timer(1.0).timeout
		lv_a.lv_set = maxi(1, lv_a.level() - 1)
		lv_b.lv_set = lv_b.level() + 2
		board.refresh_stats(state)
		hud.inspect(lv_a)
		return
	if "--extra-demo" in OS.get_cmdline_user_args():
		# Dev: the Extra Deck list with a full Extra Deck (15), two of them ready.
		await _play(events)
		var demo: Array = []
		var n := 0
		for cid in Collection.all_cards():
			if CardData.is_extra(int(cid)) and n < 15:
				var inst := DuelState.CardInst.new()
				inst.id = int(cid)
				inst.uid = 9000 + n
				inst.data = CardData.get_card(int(cid))
				inst.owner = ME
				demo.append([inst, "Synchro Summon" if n in [6, 11] else "Needs its materials", n in [6, 11]])
				n += 1
		hud.show_extra(demo)
		return
	if "--why-demo" in OS.get_cmdline_user_args() or "--why-log" in OS.get_cmdline_user_args():
		# Dev: the reasons on screen (DuelWhy): a reason card, what is in force by each Life Points, the log.
		await _play(events)
		var w := DuelWhy.new()
		w.names = [state.players[ME].name, state.players[AI].name]
		var ev2: Array = []
		var peace := 33782437
		var roar := 36361633
		for m in [{"t": 40, "p": 0}, {"t": 70, "card": {"code": peace, "con": 0}, "n": 1}, {"t": 72, "n": 1}, {"t": 73, "n": 1}, {"t": 74},
				{"t": 70, "card": {"code": roar, "con": 0}, "n": 1}, {"t": 72, "n": 1}, {"t": 73, "n": 1}, {"t": 74},
				{"t": 40, "p": 1}, {"t": 110, "a": {"con": 1, "loc": 4, "seq": 0}, "b": {"con": 1, "loc": 0, "seq": 0}},
				{"t": 111, "a": {"con": 1, "loc": 4, "seq": 0}, "aa": 4400, "b": {"con": 1, "loc": 0, "seq": 0, "pos": 0}}, {"t": 10}]:
			w.read(m, ev2, ocg.d)
		for e in ev2:
			if e["type"] == "log":
				hud.log_line(int(e["player"]), str(e["icon"]), str(e["text"]))
		hud.why_ui.set_status(0, w.statuses(0))
		hud.why_ui.set_status(1, w.statuses(1))
		if "--why-demo" in OS.get_cmdline_user_args():
			await get_tree().create_timer(10.5).timeout
		hud.why_ui.show_why(0, Loc.t("NO DAMAGE"), Loc.t("You take no damage from this battle (%d): %s.") % [4400, "One Day of Peace"], peace)
		if "--why-log" in OS.get_cmdline_user_args():
			hud.log_line(1, "⚔", Loc.t("%s attacks you directly") % "Cyber Twin Dragon")
			hud.log_line(0, "−", Loc.t("Paid %d Life Points") % 1000 + " · Hope for Escape")
			hud.log_line(1, "+", Loc.t("Gained %d Life Points") % 3000 + " · Gift Card")
			hud.show_log()
		return
	if "--ask-test" in OS.get_cmdline_user_args():
		await _play(events)
		var lab := {}
		for h in state.players[ME].hand:
			lab[h.uid] = "Your hand"
		if "--ask-gy" in OS.get_cmdline_user_args():
			# Dev: a full graveyard and a couple of banished cards, with the viewer open.
			var mine: DuelState.PlayerState = state.players[ME]
			for k in mini(7, mine.deck.size()):
				mine.gy.append(mine.deck.pop_back())
			for k in mini(2, mine.deck.size()):
				mine.banished.append(mine.deck.pop_back())
			_refresh()
			hud.show_piles(ME)
			return
		if "--ask-respond" in OS.get_cmdline_user_args():
			# Dev: the question you get when a Trap can answer an attack.
			hud.ask_why = Loc.t("Your opponent declared an attack. A Trap or Quick-Play Spell can answer it before it lands. Pick a card to use it, or let the attack go through.")
			await hud.ask_response("Your opponent attacks. Respond?", state.players[ME].hand.slice(0, 2))
			return
		if "--ask-name" in OS.get_cmdline_user_args() or "--ask-name-typed" in OS.get_cmdline_user_args():
			# Dev: "declare 1 card name", first as it opens, then with a word typed in.
			var quick: Array = []
			for c in state.players[ME].hand:
				quick.append([c.id, c.cname()])
			var all: Array = []
			for id in Collection.all_cards():
				if OcgCore.announce_ok([0x7, 0x4000010200000000], int(id)):
					all.append([int(id), OcgCore.card_name(int(id))])
			all.sort_custom(func(x, y): return str(x[1]) < str(y[1]))
			if "--ask-name-typed" in OS.get_cmdline_user_args():
				get_tree().create_timer(1.5).timeout.connect(func():
					for n in hud.find_children("", "LineEdit", true, false):
						var word := OS.get_environment("ASK_WORD") if OS.has_environment("ASK_WORD") else "toon d"
						(n as LineEdit).text = word
						(n as LineEdit).text_changed.emit(word))
			print("ASK NAME got ", await hud.ask_name(Loc.t("Declare 1 card name"), quick, all))
			return
		if "--ask-mode" in OS.get_cmdline_user_args():
			# Dev: a card with two effects asks which one you want.
			await hud.ask_choice(Loc.t("%s: choose an effect") % "Enemy Controller", ["Change a monster's battle position", "Tribute 1 monster: take control of a monster until the End Phase"], state.players[ME].hand[0])
			return
		if "--ask-choice" in OS.get_cmdline_user_args():
			await hud.ask_choice(Loc.t("Special Summon %s in:") % state.players[ME].hand[0].cname(), ["Attack Position", "Defense Position"], state.players[ME].hand[0])
		else:
			await hud.ask_pick("Hand limit: discard 2 cards   (1 of 2)", state.players[ME].hand, "Select", "", [], lab)
		return
	if "--end-test" in OS.get_cmdline_user_args():
		state.winner = AI if "--lose" in OS.get_cmdline_user_args() else ME
		state.win_reason = "Test finish."
		for wa in OS.get_cmdline_user_args():
			# Dev: --end-test --win=destiny_board | countdown | deckout | card:<id> [--lose]
			if wa.begins_with("--win="):
				state.win_kind = wa.substr(6)
		if "--exodia" in OS.get_cmdline_user_args():
			# Dev: the duel ends with the five pieces (--end-test --exodia [--lose]).
			state.win_kind = "exodia"
			state.win_reason = OcgCore.victory(16)
		if "--blow" in OS.get_cmdline_user_args() and board.track != null:
			# Dev: the slow motion last hit of a Turbo Duel, a few seconds in so a picture can catch it.
			await get_tree().create_timer(4.0).timeout
			board.track.finish(Color(1.0, 0.82, 0.3))
			board.turbo_blow(AI if state.winner == ME else ME)
		_finish()
		return
	events = ocg.begin()
	await _play(events)
	if not _puzzle.is_empty():
		# The position is laid out, then it is your move: this turn is the only one you get.
		_update_counts()
		hud.effect_text(Loc.t(str(_puzzle.get("hint", ""))))
		await hud.banner("WIN THIS TURN", UITheme.GOLD, true)
		_loop()
		return
	await hud.banner("You go first" if first == ME else Loc.t("%s goes first") % opp.get("short", opp_name), UITheme.TEXT)
	_loop()


func _speaker(p: int) -> String:
	return _me_key if p == ME else _opp_key


## (0.99.0) The four of a Tag Duel take their places: the partners by the duelists, the tiles of the
## ones who wait, and whoever starts in play (see OcgDuel: the team that goes second starts with
## its second duelist, who answers during the first turn; that team's first turn is the other one's).
func _tag_seats() -> void:
	if _tag.is_empty():
		return
	board.add_mates(str(_tag["keys"][ME][1]), str(_tag["keys"][AI][1]))
	Avatars.read_ahead([str(_tag["keys"][ME][1]), str(_tag["keys"][AI][1])])
	if not board.turbo and not hud.is_duo():
		# (the corners went live before the duel knew it was a Tag Duel: they widen for two now,
		# and their pictures are drawn again at the new size)
		hud.set_duo(true)
		board.portrait_pan = [hud.live_pan(0), hud.live_pan(1)]
		for tp in 2:
			if hud.is_live(tp):
				var tex := board.resize_live(tp, hud.live_size(tp))
				if tex != null:
					hud.go_live(tp, tex)
	for tp in 2:
		hud.tag_chip(tp, str(_tag["keys"][tp][1]), str(_tag["names"][tp][1]), false, _tag_label(tp, 1))
		if int(ocg.d.seat[tp]) == 1:
			await _tag_event(tp, 1, true)
	hud.set_hand_waiting(_mate_now())
	_update_counts()


## (0.99.0) In a Tag Duel's opening, after each team's first duelist: their partner's own line, plate and pose.
func _mate_intro(p: int, key: String, shown: String, lead: String, col: Color) -> void:
	var line := Loc.t(Characters.line(key, "intro"))
	var secs := maxf(2.0, Voices.length(key, Characters.last_en, false) + 0.4)
	hud.name_plate(p, shown, Loc.t("Tag team with %s") % lead, col, secs - 0.5, line)
	Voices.say_kind(key, "intro", Characters.last_en, false)
	board.mate_mouth(p, secs - 0.6)
	board.mate_gesture(p, "intro")
	# (the one beside them turns to listen and nods along: two people, not one and a statue)
	get_tree().create_timer(0.5).timeout.connect(func(): board.lead_act(p, "listen"))
	get_tree().create_timer(minf(2.2, secs - 0.8)).timeout.connect(func(): board.lead_act(p, "agree"))
	_dev_snap("mate%d" % p, 1.0)
	await get_tree().create_timer(secs).timeout


## Dev (--open-shots=<prefix>): a picture of the opening at a moment, to /tmp/<prefix>_<what>.png.
func _dev_snap(what: String, delay: float) -> void:
	var prefix := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--open-shots="):
			prefix = a.substr(13)
	if prefix == "":
		return
	await get_tree().create_timer(delay).timeout
	if is_inside_tree():
		get_viewport().get_texture().get_image().save_png("/tmp/%s_%s.png" % [prefix, what])


## What the tile of a team's waiting duelist says over their name.
func _tag_label(p: int, waiting_seat: int) -> String:
	if p == ME:
		return Loc.t("YOU") if ocg != null and waiting_seat == ocg.my_seat else Loc.t("PARTNER")
	return Loc.t("TAG")


## (0.99.0) In a Tag Duel a team in danger and a team that wins say so as a team.
func _tag_kind(kind: String) -> String:
	if _tag.is_empty():
		return kind
	return kind      # (the team's own lines are the partner's to say: see _mate_say)


## (0.99.0, Tag) The duelist who waits speaks too, from their corner: their name on the bubble, their
## own voice, their mouth. `last`: also after the duel is decided (the words of a team that won).
func _mate_say(p: int, kind: String, last := false) -> bool:
	if _tag.is_empty() or _autoplay or ocg == null or ((_decided or _finished) and not last):
		return false
	var seat := 1 - int(ocg.d.seat[p])
	var key := str(_tag["keys"][p][seat])
	var line := Characters.line(key, kind)
	if line == "":
		return false
	var en := Characters.last_en
	var mine: bool = p == ME and seat == ocg.my_seat
	hud.say(p, line, str(_tag["names"][p][seat]))
	var secs := maxf(Voices.length(key, en, mine), 1.2)
	Voices.say_kind(key, kind, en, mine, kind in ["tag_win", "tag_low"])
	board.mate_mouth(p, secs)
	board.mate_act(p, "chat")
	_last_talk[p] = Time.get_ticks_msec() / 1000.0
	return true


## (0.99.0) A team's two duelists trade places: the one coming in takes the corner panel, the plate
## on the field and the team's voice; the other one goes to the small tile and waits.
## `quiet`: before the duel starts, with no show.
func _tag_event(p: int, seat: int, quiet := false) -> void:
	if _tag.is_empty():
		return
	var key := str(_tag["keys"][p][seat])
	var out_key := str(_tag["keys"][p][1 - seat])
	if not (quiet or _autoplay or _finished):
		# The one going out hands over (while the corner still says who they are).
		var bye := Characters.line(out_key, "tag_out")
		if bye != "" and randf() < 0.6:
			hud.say(p, bye)
			Voices.say_kind(out_key, "tag_out", Characters.last_en, p == ME)
	if p == ME:
		_me_key = key
	else:
		_opp_key = key
	hud.set_seat(p, key, str(_tag["names"][p][seat]))
	hud.tag_chip(p, out_key, str(_tag["names"][p][1 - seat]), not quiet, _tag_label(p, 1 - seat))
	if p == ME:
		hud.set_hand_waiting(_mate_now())
		_cancel_mode()
	_update_counts()
	if quiet or _autoplay or _finished:
		board.tag_swap(p, true)
		return
	# The one coming in calls it.
	var col: Color = Comic.SKY if p == ME else Color("ff7a8a")
	Sfx.play_or("tag", "turn", -3.0)
	board.tag_swap(p)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag-shots=") and _tag_shots < 5:      # dev: pictures of the swap and of what follows it
			_tag_shots += 1
			var path := "%s_%d" % [arg.trim_prefix("--tag-shots="), _tag_shots]
			for when in [[0.5, "a"], [4.0, "b"], [9.0, "c"]]:
				get_tree().create_timer(float(when[0])).timeout.connect(func():
					if when[1] == "b" and "--phase-menu" in OS.get_cmdline_user_args():
						_open_phase_menu(Vector2(700, 520))      # (dev: the phase moves in the picture)
						await get_tree().create_timer(0.4).timeout
					if when[1] == "c" and "--phase-menu" in OS.get_cmdline_user_args():
						hud.hide_actions()
					if when[1] == "c" and "--inspect-hand" in OS.get_cmdline_user_args() and not state.players[ME].hand.is_empty():
						hud.inspect(state.players[ME].hand[0])      # (dev: the card panel in the picture too)
						await get_tree().create_timer(0.4).timeout
					get_viewport().get_texture().get_image().save_png("%s%s.png" % [path, str(when[1])])
					print("TAG SHOT ", path, when[1]))
	await hud.banner(Loc.t("TAG!"), col, false)
	var hi := Characters.line(key, "tag_in")
	if hi != "":
		hud.say(p, hi)
		Voices.say_kind(key, "tag_in", Characters.last_en, p == ME, true)
		board.duelist_gesture(p, "intro")
	_last_talk[p] = Time.get_ticks_msec() / 1000.0


# ------------------------------------------------------------------ online duels (0.73.0)

var net = null                    # the NetDuel this duel is part of (see NetDuel)
var _net_bar: Control             # the quick reactions
var _net_wait: Control            # "Waiting for ..." while the line is down
const REACTIONS := ["Good game!", "Nice move!", "Hmm...", "Oops!", "Good luck!", "Wow!"]

## An online duel. The host runs the engine; the guest plays what the host sends. Both screens get the
## whole show: the two duelists with their own looks, the cards, the animations.
func _start_net(cfg: Dictionary) -> void:
	net = Net.session
	if net == null:
		Router.toast(Loc.t("That online duel is not there any more."))
		Router.go(Router.MAIN_MENU)
		return
	ocg.net = net
	net.ended.connect(_net_ended)
	net.line_changed.connect(_net_line)
	_opp_key = str(cfg.get("opponent", "net:" + str(net.peer)))
	_me_key = str(cfg.get("player_char", "player"))      # (a show duelist under the "Anime decks only" rule)
	Avatars.dress = {}
	_theme = "duel_rival"
	Music.play(_theme)
	DuelAudio.theme = _theme
	var opp: Dictionary = Characters.get_char(_opp_key)
	var opp_name := str(opp.get("name", net.their_name()))
	var me_name := Profile.duelist_name if _me_key == "player" else str(Characters.get_char(_me_key).get("name", Profile.duelist_name))
	_vs_key = _opp_key
	hud.set_names(me_name, opp_name)
	hud.set_portraits(_me_key, _opp_key)
	_net_reactions()
	state.defer_fx = true
	state.turbo = false
	state.manual = [not _autoplay, false]
	state.bonus_cards = [0, 0]
	state.destiny = bool(cfg.get("destiny", true))
	state.destiny_who = [true, true]
	board.state_ref = state
	var my_deck := str(cfg.get("player_deck", "custom"))
	var mine: Dictionary = net.deck
	var my_list: Array[int] = []
	var my_extra: Array[int] = []
	for id in mine.get("main", []):
		my_list.append(int(id))
	for id in mine.get("extra", []):
		my_extra.append(int(id))
	var lp := int(cfg.get("lp", DuelState.START_LP))
	_start_lp = [lp, lp]
	var ms: Dictionary = Router.match_state if cfg.get("match", false) else {}
	var first := ME
	if net.host:
		hud.set_coach(Loc.t("Waiting for %s's deck...") % opp_name)
		if not await net.wait_deck():
			hud.set_coach("")
			return
		hud.set_coach("")
		var gd: Dictionary = net.guest_deck
		var bad := Net.deck_problem(gd, bool(net.opts.get("fl", true)))
		if bad != "":
			net.host_end("deck", 0, bad)
			Router.toast(Loc.t("%s's deck can't be used: %s") % [opp_name, bad], 6.0)
			net.leave()
			Router.go(Router.MAIN_MENU)
			return
		var opp_list: Array[int] = []
		var opp_extra: Array[int] = []
		for id in gd.get("main", []):
			opp_list.append(int(id))
		for id in gd.get("extra", []):
			opp_extra.append(int(id))
		# Who goes first: the loser of the last duel of a Match decides; otherwise a coin.
		if not ms.is_empty() and int(ms.get("last_loser", -1)) >= 0:
			hud.banner(Loc.t("MATCH  ·  DUEL %d") % int(ms["game"]), UITheme.GOLD)
			if int(ms["last_loser"]) == ME:
				first = ME if (_autoplay or await hud.ask_choice("You lost the last duel, so you choose", ["Go first", "Go second"]) == 0) else AI
			else:
				hud.set_coach(Loc.t("%s lost the last duel and chooses who goes first...") % opp_name)
				first = AI if await net.ask_first() == 1 else ME
				hud.set_coach("")
		else:
			first = randi() % 2
		net.first_pick = first
		var names := [me_name, opp_name]
		var destiny := [state.destiny, state.destiny]
		if net.tag_on():
			# (0.99.0) A Tag Duel on the line. This side runs the engine and every CPU.
			var tg: Dictionary = net.opts["tag"]
			var a_key := str(tg.get("a", "joey"))
			var b_key := str(tg.get("b", "kaiba"))
			var cd := func(k: String) -> Array:
				SignatureDecks.cpu = true
				var dk := str(Characters.get_char(k).get("deck", k))
				var r := [Array(CardData.deck_list(dk)), Array(CardData.extra_list(dk)), str(Characters.get_char(k).get("name", k))]
				SignatureDecks.cpu = false
				return r
			var da: Array = cd.call(a_key)
			var db: Array = cd.call(b_key)
			var mine_d := [Array(my_list), Array(my_extra), me_name]
			var them_d := [Array(opp_list), Array(opp_extra), opp_name]
			var cnt := func(x: Array) -> Array: return [(x[0] as Array).size(), (x[1] as Array).size()]
			var t0: Array      # this side's team, in seat order: [[main, extra, name], ...]
			var t1: Array      # the other team
			var k0: Array
			var k1: Array
			if str(tg.get("mode", "vs")) == "coop":
				ocg.my_seat = net.my_seat()
				ocg.mate_net = true
				t0 = [mine_d, them_d] if ocg.my_seat == 0 else [them_d, mine_d]
				k0 = [_me_key, _opp_key] if ocg.my_seat == 0 else [_opp_key, _me_key]
				t1 = [da, db]
				k1 = [a_key, b_key]
				# (what the guest is told: its own team in seat order, then the rivals)
				net.send_start(first, [lp, lp], [str(t0[0][2]), str(da[2])], [0, 0], destiny,
					{"counts": [[cnt.call(t0[0]), cnt.call(t0[1])], [cnt.call(da), cnt.call(db)]]})
			else:
				var mine_cpu: Array = da if net.challenger else db
				var their_cpu: Array = db if net.challenger else da
				ocg.foe_net_seat = 0
				t0 = [mine_d, mine_cpu]
				k0 = [_me_key, a_key if net.challenger else b_key]
				t1 = [them_d, their_cpu]
				k1 = [_opp_key, b_key if net.challenger else a_key]
				net.send_start(first, [lp, lp], names, [my_list.size(), my_extra.size()], destiny,
					{"counts": [[cnt.call(them_d), cnt.call(their_cpu)], [cnt.call(mine_d), cnt.call(mine_cpu)]]})
			ocg.prepare(t0[0][0], t1[0][0], t0[0][1], t1[0][1], str(t0[0][2]), str(t1[0][2]), first, [5, 5],
					{"tag": {"decks": [t0[1][0], t1[1][0]], "extras": [t0[1][1], t1[1][1]], "names": [str(t0[1][2]), str(t1[1][2])]}}, {"destiny": destiny})
			_tag = {"keys": [k0, k1], "names": [[str(t0[0][2]), str(t0[1][2])], [str(t1[0][2]), str(t1[1][2])]]}
		else:
			ocg.prepare(my_list, opp_list, my_extra, opp_extra, me_name, opp_name, first, [5, 5], {},
					{"destiny": destiny})
			net.send_start(first, [lp, lp], names, [my_list.size(), my_extra.size()], destiny)
	else:
		hud.set_coach(Loc.t("Waiting for %s...") % opp_name)
		net.ask_first_in.connect(_net_choose_first)
		if not await net.wait_start():
			hud.set_coach("")
			return
		hud.set_coach("")
		var st0: Dictionary = net.start
		first = int(st0.get("first", 0))
		var counts: Array = st0.get("counts", [40, 0])
		if net.tag_on():
			# (0.99.0) A Tag Duel: this side knows its own cards and how many the other three hold.
			var tg: Dictionary = net.opts["tag"]
			var a_key := str(tg.get("a", "joey"))
			var b_key := str(tg.get("b", "kaiba"))
			var tc: Array = (st0.get("tag", {}) as Dictionary).get("counts", [[[40, 0], [40, 0]], [[40, 0], [40, 0]]])
			var blank := func(c) -> Array:
				var m: Array = []
				m.resize(int(c[0]))
				m.fill(0)
				var x: Array = []
				x.resize(int(c[1]))
				x.fill(0)
				return [m, x]
			var nm := func(k: String) -> String: return str(Characters.get_char(k).get("name", k))
			var coop := str(tg.get("mode", "vs")) == "coop"
			ocg.my_seat = net.my_seat() if coop else 0
			var mine_t: Array = [blank.call(tc[0][0]), blank.call(tc[0][1])]
			mine_t[ocg.my_seat] = [Array(my_list), Array(my_extra)]
			var their_t: Array = [blank.call(tc[1][0]), blank.call(tc[1][1])]
			var k0: Array
			var k1: Array
			var n0: Array
			var n1: Array
			if coop:
				k0 = [_me_key, _opp_key] if ocg.my_seat == 0 else [_opp_key, _me_key]
				n0 = [me_name, opp_name] if ocg.my_seat == 0 else [opp_name, me_name]
				k1 = [a_key, b_key]
				n1 = [nm.call(a_key), nm.call(b_key)]
			else:
				var my_cpu := a_key if net.challenger else b_key
				var their_cpu := b_key if net.challenger else a_key
				k0 = [_me_key, my_cpu]
				n0 = [me_name, nm.call(my_cpu)]
				k1 = [_opp_key, their_cpu]
				n1 = [opp_name, nm.call(their_cpu)]
			ocg.prepare_guest_tag(mine_t, their_t, [n0, n1], first)
			_tag = {"keys": [k0, k1], "names": [n0, n1]}
		else:
			ocg.prepare_guest(my_list, my_extra, int(counts[0]), int(counts[1]), me_name, opp_name, first)
		lp = int((st0.get("lp", [lp, lp]) as Array)[0])
		_start_lp = [lp, int((st0.get("lp", [lp, lp]) as Array)[1])]
		if not ms.is_empty():
			ms["game"] = int(st0.get("game", 1))
			ms["wins"] = (st0.get("wins", [0, 0]) as Array).duplicate()
	for p in 2:
		state.players[p].lp = _start_lp[p]
		hud.set_lp(p, _start_lp[p], 0)
	for p in 2:
		board.set_deck_count(p, state.players[p].deck.size())
	_update_counts()
	hud.set_phase_buttons("", false, false)
	hud.set_extra_button(state.players[ME].extra.size(), 0, false)
	board.set_extra_count(ME, state.players[ME].extra.size(), 0)
	board.set_extra_count(AI, state.players[AI].extra.size())
	if not _tag.is_empty():
		# (a Tag Duel: the corners start with each team's first duelist, whoever that is)
		_me_key = str(_tag["keys"][ME][0])
		_opp_key = str(_tag["keys"][AI][0])
		opp = Characters.get_char(_opp_key)
		opp_name = str(_tag["names"][AI][0])
		hud.set_names(str(_tag["names"][ME][0]), opp_name)
		hud.set_portraits(_me_key, _opp_key)
	board.add_duelists(_me_key, _opp_key)
	_go_live()
	await _tag_seats()
	_bring_spirit()
	if not _autoplay:
		board.intro_hold()
		var sub := Loc.t("Online  ·  %s Deck") % str(net.opts.get("their_deck", "")) if str(net.opts.get("their_deck", "")) != "" else Loc.t("Online duel")
		if not _tag.is_empty():
			sub = Loc.t("Tag team with %s") % str(_tag["names"][AI][1])
		hud.name_plate(1, opp_name, sub, Color(opp.get("color", UITheme.DANGER)), 1.6, Characters.line(_opp_key, "intro"))
		board.duelist_gesture(1, "intro")
		await board.intro_duelists()
		Voices.focus(true)
		await get_tree().create_timer(0.35).timeout
		Voices.shout(_me_key, _opp_key, Voices.DUEL)
		Voices.focus(false)
		if ms.is_empty():
			# (0.99.0) Who starts is seen on both screens: the coin the host tossed, played out
			# the same way here and there (in a Match the loser of the last duel chose instead).
			var og := OpeningGame.new()
			og.board = board
			og.me_key = _me_key
			og.opp_key = _opp_key
			og.me_name = str(_tag["names"][ME][0]) if not _tag.is_empty() else me_name
			og.opp_name = opp_name
			og.me_color = Profile.color()
			og.opp_color = Color(opp.get("color", Color("ff5a6e")))
			og.shown_first = 1 if first == ME else 0
			og.heads_mine = net.host
			hud.set_chrome(false)
			hud.add_child(og)
			_dev_snap("netcoin", 4.6)
			await og.finished
			hud.set_chrome(true)
	await hud.banner("DUEL!", Comic.YELLOW)
	var events: Array = await ocg.begin_guest() if not net.host else ocg.begin()
	await _play(events)
	if not _autoplay:
		var who := Loc.t("You go first") if first == ME else Loc.t("%s goes first") % opp_name
		await hud.banner(who, UITheme.TEXT)
	_loop()


## (guest) You lost the last duel of the Match: you choose who starts.
func _net_choose_first() -> void:
	var me_first := true
	if not _autoplay:
		me_first = await hud.ask_choice("You lost the last duel, so you choose", ["Go first", "Go second"]) == 0
	net.answer_first(me_first)


## The quick reactions: a small row of buttons by your panel. What you pick shows over your duelist on
## both screens.
func _net_reactions() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--net-leave-after="):      # dev: give up and go back after this many seconds
			get_tree().create_timer(float(arg.trim_prefix("--net-leave-after="))).timeout.connect(func():
				print("NET dev: leaving the duel")
				_on_pause_action("net_leave"))
	if _autoplay:
		return
	# One button by the corner icons; it opens the quick reactions above it (they stay out of the hand's way).
	var root := Control.new()
	root.anchor_left = 1.0
	root.anchor_right = 1.0
	root.anchor_top = 1.0
	root.anchor_bottom = 1.0
	root.offset_left = -352
	root.offset_right = -276
	root.offset_top = -74
	root.offset_bottom = -22
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (0.97.9) On its own layer above the HUD: on an iPad the hand's touch area, added after it,
	# took the tap and Say did nothing. Hidden while a menu or the results are up.
	var lay := CanvasLayer.new()
	lay.layer = 12
	add_child(lay)
	var full := Control.new()
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.theme = hud.theme
	lay.add_child(full)
	full.add_child(root)
	_net_bar = root
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.position = Vector2(-60, -6 - REACTIONS.size() * 46)
	col.custom_minimum_size = Vector2(150, 0)
	col.visible = false
	root.add_child(col)
	var say := Button.new()
	say.text = Loc.t("Say")
	say.focus_mode = Control.FOCUS_NONE
	say.size = Vector2(76, 52)
	say.add_theme_font_size_override("font_size", 17)
	say.add_theme_stylebox_override("normal", UITheme.button_box(Color(0.06, 0.09, 0.18, 0.9), Color(UITheme.ACCENT, 0.7), 26))
	say.tooltip_text = Loc.t("Quick reactions the other duelist sees")
	say.pressed.connect(func():
		col.visible = not col.visible
		if col.visible:
			col.modulate.a = 0.0
			col.create_tween().tween_property(col, "modulate:a", 1.0, 0.12))
	root.add_child(say)
	for i in REACTIONS.size():
		var b := Button.new()
		b.text = Loc.t(REACTIONS[i])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 40)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", UITheme.button_box(Color(0.06, 0.09, 0.18, 0.94), Color(UITheme.ACCENT, 0.5)))
		b.pressed.connect(func():
			col.visible = false
			net_reaction(i, true)
			net.react(i)
			# (a moment before the next one: nobody floods the other screen)
			say.disabled = true
			get_tree().create_timer(2.5).timeout.connect(func():
				if is_instance_valid(say):
					say.disabled = false))
		col.add_child(b)


## A reaction shows as a speech bubble over whoever sent it.
func net_reaction(r: int, mine: bool) -> void:
	if r < 0 or r >= REACTIONS.size() or hud == null:
		return
	hud.say(ME if mine else AI, Loc.t(REACTIONS[r]))
	Sfx.play("card", -10.0, 1.4)


## The line to them dropped or came back.
func _net_line(up: bool) -> void:
	if up:
		if _net_wait != null and is_instance_valid(_net_wait):
			_net_wait.queue_free()
		_net_wait = null
		if not _finished:
			Router.toast(Loc.t("%s is back.") % net.their_name())
		return
	if _finished or (_net_wait != null and is_instance_valid(_net_wait)):
		return
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.03, 0.05, 0.11, 0.94), 18, Color(UITheme.GOLD, 0.6)))
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.0
	box.offset_left = -320
	box.offset_right = 320
	box.offset_top = 120
	box.z_index = 74
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)
	var l := UITheme.label(Loc.t("Waiting for %s... (reconnecting)") % net.their_name(), 22, UITheme.GOLD, UITheme.semi_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var sub := UITheme.label(Loc.t("The duel goes on where it was the moment the line is back."), 16, UITheme.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var end_b := Button.new()
	end_b.text = Loc.t("End it as a no-contest")
	end_b.visible = false
	end_b.pressed.connect(func():
		net.call_off()
		_net_ended("nocontest_me"))
	v.add_child(end_b)
	hud.add_child(box)
	_net_wait = box
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(box) and not _finished:
		await get_tree().create_timer(1.0).timeout
		if not is_instance_valid(box):
			return
		var secs := (Time.get_ticks_msec() - t0) / 1000
		sub.text = Loc.t("The duel goes on where it was the moment the line is back.") + "  (%d:%02d)" % [secs / 60, secs % 60]
		if secs >= 180:
			end_b.visible = true


## The other side left, surrendered, or the duel was called off.
func _net_ended(why: String) -> void:
	if _finished:
		_net_result_update()
		return
	var name: String = net.their_name()
	match why:
		"surrender":
			_net_surrendered_them = true
			state._set_winner(ME, Loc.t("%s surrendered.") % name)
		"left":
			_net_surrendered_them = true
			state._set_winner(ME, Loc.t("%s left the duel.") % name)
		"nocontest", "nocontest_me":
			state._set_winner(DuelState.DRAW, Loc.t("No contest: the line to %s was gone too long.") % name)
		_:
			return
	_turn_finished.emit()
	if not busy:
		_finish()


var _net_surrendered_them := false
var _net_again_btn: Button


## After an online duel: your record against them, the host's replay to the guest, no prizes.
func _net_finish(won: bool, tied: bool) -> void:
	var res := 0 if tied else (1 if won else -1)
	if not net.record_done:
		net.record_done = true
		Net.record_result(str(net.peer), net.their_name(), res)
	if net.host and ocg != null and not ocg.rec.is_empty():
		net.send_replay(ocg.rec, {"winner": int(state.winner), "reason": str(state.win_reason), "kind": str(state.win_kind),
			"turns": int(state.turn), "lp": [int(state.players[ME].lp), int(state.players[AI].lp)], "surrendered": _surrendered, "hash": int(ocg.ev_hash)})
	if net.host and (_surrendered or _net_surrendered_them):
		net.host_end("surrender" if _surrendered else "them", 1 if won else (-1 if not tied else 0), str(state.win_reason))


## The result screen of an online duel says how often you two have played, and the buttons say
## whether the other side wants another.
func _net_result_update() -> void:
	if _net_again_btn == null or not is_instance_valid(_net_again_btn):
		return
	if net.gone in ["left", "me"]:
		_net_again_btn.disabled = true
		_net_again_btn.text = Loc.t("%s left") % net.their_name()
	elif net.again_me:
		_net_again_btn.disabled = true
		_net_again_btn.text = Loc.t("Waiting for %s...") % net.their_name()
	elif not net.again_them.is_empty():
		_net_again_btn.text = Loc.t("%s wants another! Go") % net.their_name()


# ------------------------------------------------------------------ Destiny Draw

const DestinyShow := preload("res://scripts/duel/destiny_show.gd")
var _destiny_card = null          # the card the show has already drawn: its draw event is quiet


## Dev: the Destiny Draw offer ("--demo-destiny=ask") or the moment itself, stopped at a stage
## ("deck", "lift", "title", "face"; "opp..." for the opponent's).
func _demo_destiny(stage: String) -> void:
	await get_tree().create_timer(1.0).timeout
	if stage == "ask":
		hud.ask_destiny()
		return
	var theirs := stage.begins_with("opp")
	var dc = state.players[AI if theirs else ME].deck[0]
	for c in state.players[ME].deck:
		if c.is_monster() and c.level() >= 7:
			dc = c
	var dp := AI if theirs else ME
	DestinyShow.play(hud, {"side": dp, "key": str(hud.portrait_keys[dp]), "who": state.players[dp].name, "color": UITheme.ACCENT if dp == ME else Comic.RED,
		"back": Cards.duel_back(dp), "face": null if theirs else Cards.get_face(dc.id), "name": dc.cname(),
		"spirit": null if theirs else LumenSpirit.portrait(self), "freeze": stage.trim_prefix("opp")})


func _loop() -> void:
	if "--count-meshes" in OS.get_cmdline_user_args():
		# Dev: what the duel scene is made of, by branch (each MeshInstance3D is at least one draw call).
		var tally := {}
		for mi in find_children("*", "GeometryInstance3D", true, false):
			if not (mi as GeometryInstance3D).is_visible_in_tree():
				continue
			var path := str(get_path_to(mi)).split("/")
			var key := "/".join(path.slice(0, mini(3, path.size() - 1)))
			tally[key] = int(tally.get(key, 0)) + 1
		var keys := tally.keys()
		keys.sort_custom(func(a, b): return int(tally[a]) > int(tally[b]))
		var all_n := 0
		for k in keys:
			all_n += int(tally[k])
		print("MESHES TOTAL ", all_n, " in ", keys.size(), " branches")
		var kinds := {}
		var mats := {}
		for mi in find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh != null and mi.get_parent().name == "Arena":
				var kc := (mi as MeshInstance3D).mesh.get_class() + ("+kids" if mi.get_child_count() > 0 else "")
				var mm: Material = (mi as MeshInstance3D).material_override if (mi as MeshInstance3D).material_override else (mi as MeshInstance3D).mesh.surface_get_material(0)
				kc += " " + (mm.get_class() if mm else "nomat") + (" glow" if mm is BaseMaterial3D and (mm as BaseMaterial3D).emission_enabled else "") + (" alpha" if mm is BaseMaterial3D and (mm as BaseMaterial3D).transparency != 0 else "")
				kinds[kc] = int(kinds.get(kc, 0)) + 1
				if mm:
					mats[mm.get_instance_id()] = true
		print("MESHES in Arena by kind ", kinds, " distinct materials ", mats.size())
		for k in keys.slice(0, 8):
			print("MESHES ", tally[k], "  ", k)
		get_tree().quit()
		return
	for da in OS.get_cmdline_user_args():
		if da.begins_with("--demo-destiny"):
			_demo_destiny(da.trim_prefix("--demo-destiny").trim_prefix("="))
			return
		if da == "--demo-chain":
			await _demo_chain()
			await get_tree().create_timer(600.0).timeout
			return
	await ocg.loop()
	if not _replay.is_empty() and not state.is_over() and not _finished:
		# The recording ends before the engine names a winner: a surrender, or the game was closed.
		# Or this version of the game could not follow it: then it still ends the way the duel ended.
		var res: Dictionary = _replay.get("result", {})
		var unread: bool = ocg._replay_at + 1 < (_replay.get("tape", []) as Array).size() and ocg._replay_at < (_replay.get("answers", []) as Array).size()
		if unread or ocg.replay_broken != "":
			_r_bailed = true
			if ocg.replay_broken == "":
				ocg.replay_broken = "stopped at step %d of %d" % [ocg._replay_at, (_replay.get("tape", []) as Array).size()]
			print("REPLAY BAIL: ", ocg.replay_broken)
		_surrendered = bool(res.get("surrendered", false))
		state._set_winner(int(res.get("winner", DuelState.DRAW)), str(res.get("reason", "")))
	_finish()


# ------------------------------------------------------------------ running the rules


func _where(c) -> String:
	# (whole phrases, so each one can be said properly in Spanish: it used to glue "Your" to a translated word)
	for q in 2:
		var ps: DuelState.PlayerState = state.players[q]
		var mine := q == ME
		if ps.hand.has(c): return Loc.t("Your hand") if mine else Loc.t("Their hand")
		if ps.field.has(c) or ps.spells.has(c) or ps.field_spell == c: return Loc.t("Your field") if mine else Loc.t("Their field")
		if ps.gy.has(c): return Loc.t("Your Graveyard") if mine else Loc.t("Their Graveyard")
		if ps.deck.has(c): return Loc.t("Your Deck") if mine else Loc.t("Their Deck")
		if ps.banished.has(c): return Loc.t("Your banished cards") if mine else Loc.t("Their banished cards")
		if ps.extra.has(c): return Loc.t("Your Extra Deck") if mine else Loc.t("Their Extra Deck")
	return ""


func _finish() -> void:
	if _finished:
		return
	_finished = true
	# The duel is written down the moment it is decided (0.64.0), so it is there even if the game is
	# closed during the ending. Watching a replay writes nothing and costs nothing.
	if _replay.is_empty() and not _autoplay and ocg != null and not ocg.rec.is_empty():
		var rp := Replays.save(ocg.rec, {"winner": int(state.winner), "reason": str(state.win_reason), "kind": str(state.win_kind),
			"turns": int(state.turn), "lp": [int(state.players[ME].lp), int(state.players[AI].lp)], "surrendered": _surrendered, "hash": int(ocg.ev_hash)})
		print("REPLAY saved ", rp.get_file(), " answers ", (ocg.rec["answers"] as Array).size(), " hash ", ocg.ev_hash)
	# A duel takes an hour of the day (puzzles are off the clock; online duels are not in the world).
	if _puzzle.is_empty() and _replay.is_empty() and net == null:
		WorldClock.add_minutes(WorldClock.DUEL_COST)
		WorldClock.save_data()
	_cancel_mode()
	hud.set_phase_buttons("", false, false)
	hud.set_playable([])
	await get_tree().create_timer(0.6).timeout
	# A Turbo Duel's last hit plays out in slow motion first.
	while board.track != null and board.track.blow_busy:
		await get_tree().process_frame
	var won := state.winner == ME
	var tied := state.winner == DuelState.DRAW
	# (0.60.0) The five pieces of Exodia: the win gets its show before anything else.
	# (0.61.0) So do the other special endings: Destiny Board, Final Countdown, an empty Deck,
	# any card that wins by its own effect.
	var wk := str(state.win_kind)
	if wk != "" and not tied and not board.turbo and not _surrendered:
		if wk == "exodia":
			await ExodiaShow.play(self, board, hud, int(state.winner))
		else:
			await WinShow.play(self, board, hud, int(state.winner), wk)
	if not _replay.is_empty():
		await _replay_end(won, tied, wk)
		return
	if "--auto-story" in OS.get_cmdline_user_args():
		get_tree().create_timer(2.0).timeout.connect(func():
			Router.story_result = "won" if state.winner == ME else "lost"
			Router.go(Router.duel_config.get("return_to", Router.STORY)))
	if _human_test:
		print("PROMPTS: ", _asked)
	print("DUEL OVER: winner %d (%s) LP %d vs %d turn %d" % [state.winner, state.win_reason, state.players[0].lp, state.players[1].lp, state.turn])
	Router.last_stats = {"won": won and not _surrendered, "lp": int(state.players[ME].lp), "turns": int(state.turn), "low": int(_my_low),
			"directs": _my_directs, "summons": _my_summons_most,
			"field": state.players[ME].monsters().map(func(c): return c.cname())}      # (0.75.0: Legendary Duels' stars)
	var earned := 0
	if net != null:
		_net_finish(won, tied)      # (no prizes online: your record against them instead)
	elif not _puzzle.is_empty():
		# A puzzle is not a duel on your record: solving it pays once, and that is all.
		if won:
			earned = Puzzles.mark(str(_puzzle["id"]))
			Collection.last_reward = [["Puzzle solved", earned]] if earned > 0 else []
	elif not _autoplay:
		# (0.99.0) A Tag Duel pays like a Free Duel against the rivals' first duelist. It is a team
		# result: it does not go on your record against either of them, and there are no medals.
		var tagd := not _tag.is_empty()
		var rk := str(_tag["keys"][AI][0]) if tagd else _opp_key
		Profile.record_result(won, "" if tagd else _vs_key)
		var my_lp: int = state.players[ME].lp
		var rinfo := {}
		if Router.duel_config.has("stake"):
			rinfo["stake"] = int(Router.duel_config["stake"])   # what they put on the line when they challenged you
		earned = Collection.reward(won and not _surrendered, _ai_level, rinfo.merged({"opponent": rk, "lp": my_lp,
			"flawless": my_lp >= int(_start_lp[ME]), "turns": state.turn,
			"deck": str(DeckTiers.split(str(Router.duel_config.get("opponent_deck", Characters.get_char(rk).get("deck", ""))))[0]), "rare": bool(Router.duel_config.get("rare", false))}))
		if won:
			Router.duel_config.erase("stake")   # it changed hands: a rematch is not for the same card
		# Free Duel: the medals this win earned against them (each pays once).
		if won and not _surrendered and not tagd and not Router.duel_config.has("return_to") and not Router.duel_config.get("story", false):
			earned += Collection.award_medals(_opp_key, {"low": _my_low, "my_turns": _my_turns, "my_start": int(_start_lp[ME]), "their_start": int(_start_lp[AI])})
		# The duel of the day pays the first time it is won that day.
		if won and not _surrendered and Router.duel_config.has("daily"):
			earned += Knockout.daily_win(str(Router.duel_config["daily"]))
		var g_lines := Goals.after_duel(won and not _surrendered and not tied, _ai_level, {"flawless": my_lp >= int(_start_lp[ME]),
				"turbo": board.track != null, "opponent": rk, "draw": tied}, _tally)
		for line in g_lines:
			earned += int(line[1])
		Collection.last_reward.append_array(g_lines)
		var got := "" if tagd else Collection.note_result(_opp_key, won and not _surrendered)
		if got != "":
			Router.toast(Loc.t("Third win over %s: their deck is now in My Decks.") % str(Characters.get_char(_opp_key).get("short", _opp_key)))
	Sfx.play("win" if won else "lose")
	Music.play("victory" if won else "defeat")
	if not _tag.is_empty() and not tied:
		# (0.99.0) The two who wait take it in too.
		board.mate_act(ME, "cheer" if won else "lose")
		board.mate_act(AI, "lose" if won else "cheer")
	if won and board.arena != null:
		# Yours: fireworks over the arena, confetti over the field, the house on its feet.
		board.arena.celebrate([Color(board.theme["accent"]), Color("ff5a7a"), Color("ffd84a"), Color(board.theme["accent2"]), Color("5affc0")])
	elif not won and not tied and board.arena != null:
		board.arena.hush()
	elif won and board.track != null:
		board.track.celebrate([Color(board.theme["accent"]), Color("ff5a7a"), Color("ffd84a"), Color(board.theme["accent2"]), Color("5affc0")])
	elif not won and not tied and board.track != null:
		board.track.hush()
	Sfx.play("cheer", -4.0 if won else -12.0)
	# The winner gets the camera.
	var champ := ME if won else AI
	if not tied and board.track == null and not _autoplay and board.has_duelist(ME) and board.has_duelist(AI):
		await _outro(won, wk != "" and not _surrendered)
	else:
		_last_words(won, tied)
		# The loser drops their head first, then the winner gets the camera and celebrates.
		if not tied and not board.track:
			var loser := AI if won else ME
			var lf = board._duelists.get(loser)
			if lf is RoamFigure:
				(lf as RoamFigure).play_once("lose")
			board.duelist_shot(loser, 0.5, false, 0.8)
			await get_tree().create_timer(1.3).timeout
		board.duelist_shot(champ, 0.9, not tied, 1.0)
		await get_tree().create_timer(1.5).timeout
		board.duelist_orbit(champ)
	var cfg: Dictionary = Router.duel_config
	var why: String = "You surrendered." if _surrendered else state.win_reason
	# (0.99.0) The engine says what happened without saying to whom ("LP reached 0" under VICTORY
	# read as if it were yours): said from your side.
	if not _surrendered and not tied:
		var team := not _tag.is_empty()
		if why == OcgCore.victory(1):
			why = (("Their team's Life Points hit 0." if team else "Their Life Points hit 0.") if won
				else ("Your team's Life Points hit 0." if team else "Your Life Points hit 0."))
		elif why == OcgCore.victory(2):
			why = "They had no cards left to draw." if won else "You had no cards left to draw."
		elif why == OcgCore.victory(0) and won:
			why = "They surrendered."
	var match_info := {}
	if cfg.get("match", false) and not Router.match_state.is_empty() and (not _autoplay or net != null):
		var ms: Dictionary = Router.match_state
		if not tied:
			ms["wins"][0 if won else 1] += 1
			ms["last_loser"] = AI if won else ME
		ms["game"] = int(ms["game"]) + 1
		var over: bool = ms["wins"][0] >= 2 or ms["wins"][1] >= 2
		var can_side: bool = (not (net.deck.get("side", []) as Array).is_empty()) if net != null \
				else (cfg.get("player_deck", "") == "custom" and not (Collection.side.is_empty() and Collection.main == ms["orig"]["main"]))
		match_info = {"wins": ms["wins"], "over": over, "won": ms["wins"][0] >= 2, "side": can_side}
		if net != null:
			net.game = int(ms["game"])
		if over and net == null:
			if ms["wins"][0] >= 2:
				Collection.dp += 200
				why += Loc.t("
Match won: +%d Duel Points") % 200
			_restore_match_deck()
	# Gauntlet: three duelists in a row on one pool of Life Points.
	var g: Dictionary = cfg.get("gauntlet", {})
	var g_next := false
	if not g.is_empty() and not _autoplay:
		var left: Array = g.get("left", [])
		if g.get("endless", false):
			# Survival: there is always someone next, until you lose.
			g_next = won
			var best := int(Collection.record.get("survival_best", 0))
			var streak := int(g.get("stage", 1)) - (0 if won else 1)
			if streak > best:
				Collection.record["survival_best"] = streak
				Collection.save()
			if won:
				Collection.dp += 60 * int(g.get("stage", 1))
				Collection.save()
			else:
				Router.toast(Loc.t("Survival over: %d wins in a row.  Best: %d") % [streak, maxi(best, streak)])
		elif won and not left.is_empty():
			g_next = true
		elif won:
			Collection.dp += 400
			Collection.save()
			Router.toast(Loc.t("Gauntlet cleared!  +400 Duel Points"))
	hud.gauntlet_next = g_next
	hud.gauntlet_label = "" if g.is_empty() else ((Loc.t("SURVIVAL  ·  duel %d") % int(g.get("stage", 1))) if g.get("endless", false) else (Loc.t("GAUNTLET  ·  duel %d of %d") % [int(g.get("stage", 1)), int(g.get("total", 3))]))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--result-action="):
			# Dev: press one of the result buttons by itself.
			var act := a.trim_prefix("--result-action=")
			get_tree().create_timer(1.0).timeout.connect(func():
				print("RESULT action ", act, " gauntlet_next=", hud.gauntlet_next, " vs=", Collection.versus(_opp_key), " decks=", Collection.decks_owned.size())
				_on_pause_action(act))
	if "--result-long" in OS.get_cmdline_user_args():
		# dev: the longest results there can be (a card handed over, every bonus), to see that it fits
		for extra in [["First win against this duelist", 100], ["First win of the day", 150], ["Medal: Victory", 60], ["Medal: Standing", 120], ["Medal: Swift", 120], ["Win streak x7", 70]]:
			Collection.last_reward.append(extra)
		Collection.last_prize = 99267150
		earned = maxi(earned, 1)
	if "--result-replay" in OS.get_cmdline_user_args() and Replays.last_saved == "" and not Replays.list().is_empty():
		Replays.last_saved = str(Replays.list()[0]["path"])      # dev: a results screen with a replay to its name, for a picture
	var net_info := {}
	if net != null:
		var rec := Net.record_of(str(net.peer))
		net_info = {"name": net.their_name(), "w": int(rec.get("w", 0)), "l": int(rec.get("l", 0)), "d": int(rec.get("d", 0)),
			"gone": net.gone in ["left", "me"]}
		if _autoplay and Net.auto != "":
			_net_auto_again(match_info)
	hud.show_result(won, why, cfg.get("story", false), cfg.get("lose_ok", false), cfg.get("continue_label", "Continue Story"),
			{"net": net_info, "turns": state.turn, "lp": [state.players[ME].lp, state.players[AI].lp], "names": [state.players[ME].name, state.players[AI].name],
			"reward": Collection.last_reward.duplicate() if earned > 0 else [], "earned": earned,
			"prize": Collection.last_prize if (earned > 0 and won) else 0,
			"free": not cfg.has("return_to") and not cfg.get("story", false), "draw": tied, "match": match_info,
			"replay": Replays.last_saved != "", "replay_path": Replays.last_saved,
			"task": cfg.get("task", false)})
	_won = won
	if net != null:
		_net_again_btn = hud.net_again_btn
		if not net.again_in.is_connected(_net_result_update):
			net.again_in.connect(_net_result_update)
		_net_result_update()


## Dev (--net-auto): the two copies go on to the next duel of a Match by themselves, then stop.
func _net_auto_again(mi: Dictionary) -> void:
	if mi.is_empty() or bool(mi.get("over", true)):
		print("NET AUTO done: ", "match over " if not mi.is_empty() else "", "record ", Net.record_of(str(net.peer)))
		get_tree().create_timer(3.0).timeout.connect(func():
			net.leave()
			get_tree().quit())
		return
	get_tree().create_timer(2.0).timeout.connect(func(): net.again())


# ------------------------------------------------------------------ events

func _play(events: Array) -> void:
	busy = true
	_refresh()
	# (0.57.0) The attack that ends the duel is played as the finishing blow.
	for i in events.size():
		var fe: Dictionary = events[i]
		if str(fe["type"]) == "lp" and int(fe.get("delta", 0)) < 0 and int(fe.get("lp", 1)) <= 0:
			for k in range(i - 1, -1, -1):
				if str(events[k]["type"]) == "battle":
					events[k]["finisher"] = true
					fe["finished"] = true
					break
			break
	for ev in events:
		await _play_event(ev)
		board.refresh_stats(state)
	busy = false
	_update_counts()
	_sync_field()
	_refresh()
	# A win can happen mid-turn (an attack or a burn spell). Release the turn wait.
	if state.is_over() and not _finished:
		_turn_finished.emit()


var _field_seq := {}       # Field Spell uid -> the order it came into force in
var _field_n := 0
var _field_uid := -1       # the one whose place the field is showing


## The field shows the place of the Field Spell in force: the one played last, if each duelist
## has one. When it leaves, the other one's place takes over, or the field is itself again.
func _sync_field() -> void:
	if board == null or board.turbo or state.players.size() < 2:
		return
	var best = null
	var best_seq := -1
	var owner := 0
	for p in 2:
		var f = state.players[p].field_spell
		if f == null or not f.face_up:
			continue
		if not _field_seq.has(f.uid):
			_field_n += 1
			_field_seq[f.uid] = _field_n
		if int(_field_seq[f.uid]) > best_seq:
			best_seq = int(_field_seq[f.uid])
			best = f
			owner = p
	var uid: int = best.uid if best != null else -1
	if uid == _field_uid:
		return
	_field_uid = uid
	if best == null:
		board.clear_field_look()
		hud.set_field_strip(null, [], Color.WHITE, "")
		board.refresh_stats(state)
		return
	var look := FieldLooks.look_for(best)
	var whose := Loc.t("yours") if owner == ME else state.players[owner].name
	board.set_field_look(look, board.field_pos(owner))
	hud.field_banner(best.cname(), whose, look["glow"])
	hud.set_field_strip(best, FieldLooks.says(best), look["glow"], whose)
	board.refresh_stats(state)


## A duelist says a line and acts it out at the table. `chance` keeps chatter from piling up.
var _last_talk := [-10.0, -10.0]


## Lumen, your partner, has an opinion about the duel. Each kind of remark once per duel.
const LUMEN_SAYS := {
	"start": ["I'm in your deck! Draw me, draw me!", "Okay. Deep breath. I believe in you. Also in me. Mostly you.", "New duel, new us! Well. Same us. But ready!", "I shuffled myself extra well this time. You're welcome."],
	"me": ["That's me! Hi! One monster for your hand, coming right up!", "I'm on the field! Don't look at my ATK. Look at my heart.", "Ta-da! It's me! Try to look impressed.", "Lumen, reporting for duty! Small but mighty!"],
	"my_ace": ["Ooh, the big one! Get them!", "THERE it is! I love this part!", "Yes! YES! That's the one I was hoping for!", "Your ace is here! Everybody look busy!"],
	"their_ace": ["That's their best monster. Don't panic. I'm panicking, but you shouldn't.", "Uh oh. Big. Very big. You have a plan, right?", "Okay, that one has a LOT of teeth. We've handled worse. Probably.", "Their ace. Great. Fine. We planned for this. Did we plan for this?"],
	"ace_down": ["You took down their ace! Did you see their face?!", "Their best monster is GONE! Keep going!", "Boom! Their ace is history!", "That was their best card! Not anymore!"],
	"ace_lost": ["Your ace... okay. Okay! We can still do this.", "It's fine! We have more cards! ...We have more cards, right?", "They got your ace... Shake it off! The duel isn't over.", "Ouch. Okay, new plan. I like new plans."],
	"my_low": ["Your Life Points are low. I'm not worried. *bzzt* I'm a little worried.", "Careful! One more hit like that and we're done!", "We're hanging by a thread. A very brave thread!", "Life Points are getting low. Time for something clever!"],
	"their_low": ["They're almost out! One more push!", "They're on the ropes! Finish it!", "They're wobbling! One good hit!", "Look at their Life Points! We're so close!"],
	"hit": ["Ow! That one hurt just to watch.", "Okay, that was a lot of Life Points. We still have the rest!", "Yikes! Okay, we felt that.", "That stung. We're still standing!"],
	"direct": ["Right through! Nothing in the way!", "Direct hit! They felt that one!", "Wide open! Go, go, go!", "Straight to their Life Points! Beautiful!"],
	"trap": ["A Trap! I KNEW that card looked shifty.", "They were waiting for that. Sneaky.", "A Trap! Of course there was a Trap.", "Sneaky! I should have seen that coming."],
	"topdeck": ["No cards in hand... so the next one has to count. No pressure!", "Empty hand. This is where the good draws happen. Right? Right.", "Nothing in hand. Everything rides on the next draw!", "One card at a time. That's all we need."],
	"comeback": ["You're back in it! I never doubted you. *bzzt* Much.", "From almost nothing to THIS? That's my duelist!", "And we're back! I knew it the whole time!", "What a turnaround! Do that again!"],
	"destiny": ["{player}. The Deck is listening. Ask it for the one card you need!", "This is it. One card can turn this around. Reach for it!", "I can feel it. The next card is the one. Draw!", "Deep breath... now reach for it!"],
	"their_destiny": ["They can do that too?! Okay. Okay. Stay sharp.", "That was THEIR big draw. Whatever it is, we can take it.", "Uh oh. Their deck answered them. Heads up!", "A big draw for them. Stay calm. Stay very calm."],
	"first": ["We go first! First is good. I like first.", "First turn! No pressure. Okay, a little pressure."],
	"second": ["They go first. Fine! We get to see their plan.", "Second is okay! Second gets to draw."],
	"long": ["This is a long one! I'm not tired. Are you tired?", "Still going! This is the good kind of long."],
	"thin_deck": ["Um. The Deck is getting thin. Just saying!", "Only a few cards left in there. Make them count!"],
	"win": ["We won! I knew it! I mostly knew it!", "Victory! High five! I don't have hands. Imagine it!"],
	"close_win": ["We won! By THIS much! I'm shaking!", "That was so close! Never do that to me again. Okay, do it again."],
	"flawless": ["Not a scratch on us! Did they even play?", "A perfect duel! Frame it!"],
	"lose": ["Hey. We lost. It happens to the best. That's us.", "It's okay. I saw three things we do better next time."],
}
var _lumen_box: LumenBubble
var _lumen_said := {}
var _lumen_3d: LumenSpirit        # her, floating by your panel (only when you duel as your own duelist)
var _lumen_at := -100.0
var _me_was_low := false


## Your spirit comes to the duel with you: she floats by your panel and talks from there.
func _bring_spirit() -> void:
	if _autoplay or _me_key != "player" or not LumenBubble.with_you() or _lumen_3d != null:
		return
	var got: Array = LumenSpirit.floating(self)
	_lumen_3d = got[1]
	hud.show_spirit((got[0] as SubViewport).get_texture())


# ---------------------------------------------------------------- watching a replay
const ReplayBar := preload("res://scripts/duel/replay_bar.gd")
var _rbar: Control
var _r_speed := 1.0
var _r_paused := false
var _r_hands := false
var _r_skip_from := -1       # the turn a "to the next turn" started on (-1: not skipping)

func _replay_ui() -> void:
	var res: Dictionary = _replay.get("result", {})
	var title := "%s  ·  %s" % [str(_replay.get("date", "")), Loc.t("%d turns") % int(res.get("turns", 0))]
	_rbar = ReplayBar.new(title)
	hud.replay_controls(_rbar)
	_rbar.pause_toggled.connect(func(on): _r_paused = on)
	_rbar.speed_picked.connect(func(x): _r_speed = x)
	_rbar.skip_turn.connect(func():
		if _r_skip_from < 0 and not _finished:
			_r_skip_from = int(state.turn)
			_rbar.skipping(true))
	_rbar.hands_toggled.connect(func(on):
		_r_hands = on
		if state != null and state.players.size() > 1:
			hud.set_opp_hand(state.players[AI].hand, on))
	_rbar.leave.connect(func(): _on_pause_action("replay_back"))
	# What this version of the game does not have (a replay from a later version, or from someone
	# with other cards): said once, and the replay plays anyway.
	var lost: Dictionary = Router.duel_config.get("replay_lost", {})
	var said: Array = []
	if int(lost.get("cards", 0)) > 0:
		said.append(Loc.t("This replay has %d cards that this version of the game does not have. They are shown by name.") % int(lost["cards"]))
	if bool(lost.get("duelist", false)):
		said.append(Loc.t("Its duelist is not in this version of the game, so someone else stands in."))
	if not said.is_empty():
		print("REPLAY missing here: ", lost)
		get_tree().create_timer(1.2).timeout.connect(func(): Router.toast(" ".join(said)))
	for a in OS.get_cmdline_user_args():
		if a == "--replay-hands":
			_rbar._eye_btn.pressed.emit()      # dev: start with both hands shown (for a picture)
		elif a.begins_with("--replay-speed="):
			_r_speed = float(a.substr(15))     # dev: a quick run to the end


## Every frame of a replay: its speed, its pause, the rush to the next turn, the rival's hand.
func _replay_tick() -> void:
	if _human_test:
		return      # (a test runs the clock itself)
	if _finished and _r_skip_from >= 0:
		_r_skip_from = -1
	if _r_skip_from >= 0 and int(state.turn) != _r_skip_from:
		_r_skip_from = -1
		if is_instance_valid(_rbar):
			_rbar.skipping(false)
	var want := _r_speed
	if _r_skip_from >= 0:
		want = 12.0
	if _r_paused:
		want = 0.0001      # (not zero: a few things divide by the time a frame took)
	Voices.muted = want > 1.01
	# (a slow-motion moment of the duel itself is left alone: it sets the clock below 1 and back to 1)
	if _r_paused or _finished:
		Engine.time_scale = want if not _finished else 1.0
	elif Engine.time_scale >= 0.99 or Engine.time_scale < 0.001:
		Engine.time_scale = want
	if _r_hands and not _finished and state != null and state.players.size() > 1:
		hud.set_opp_hand(state.players[AI].hand, true)
	# A replay never leaves you stuck: if nothing has moved for a long while (a recording this
	# version of the game cannot follow), it goes to its end and shows how the duel ended.
	var now := Time.get_ticks_msec()
	var dt := clampf((now - _r_last_ms) / 1000.0, 0.0, 0.25) if _r_last_ms > 0 else 0.0
	_r_last_ms = now
	if ocg != null and not _finished and not _r_paused:
		if ocg._replay_at != _r_seen:
			_r_seen = ocg._replay_at
			_r_stall = 0.0
		else:
			_r_stall += dt * maxf(1.0, Engine.time_scale)
			if _r_stall > REPLAY_STALL:
				_replay_bail("nothing moved after step %d" % ocg._replay_at)


const REPLAY_STALL := 100.0      # seconds of the duel's own time
var _r_seen := -1
var _r_stall := 0.0
var _r_last_ms := 0
var _r_bailed := false

func _replay_bail(why: String) -> void:
	if _finished:
		return
	print("REPLAY BAIL: ", why)
	ocg.replay_broken = why
	_r_bailed = true
	var res: Dictionary = _replay.get("result", {})
	state.winner = int(res.get("winner", DuelState.DRAW))
	state.win_reason = str(res.get("reason", ""))
	state.win_kind = ""
	_surrendered = bool(res.get("surrendered", false))
	Engine.time_scale = 1.0
	_finish()


## A replay is over: the ending plays like the duel's own, then the way out. Nothing is won, lost
## or written. (Also prints what a test compares with the original.)
var _replay := {}

func _replay_end(won: bool, tied: bool, wk: String) -> void:
	var res: Dictionary = _replay.get("result", {})
	var same: bool = ocg.replay_broken == "" and int(res.get("hash", 0)) == int(ocg.ev_hash) and int(res.get("winner", -9)) == int(state.winner) and int(res.get("turns", -9)) == int(state.turn)
	print("REPLAY END: winner %d turn %d LP %d vs %d hash %d | recorded winner %d turn %d hash %d | %s" % [state.winner, state.turn, state.players[ME].lp, state.players[AI].lp,
		ocg.ev_hash, int(res.get("winner", -9)), int(res.get("turns", -9)), int(res.get("hash", 0)), "MATCH" if same else ("BROKEN " + ocg.replay_broken)])
	replay_same = same
	if not _r_bailed and not tied and not _surrendered and not _autoplay and board.track == null and board.has_duelist(ME) and board.has_duelist(AI):
		await _outro(won, wk != "")
	replay_over.emit()
	if _autoplay or _human_test:
		return
	var who := str(state.players[int(state.winner)].name) if int(state.winner) in [0, 1] else ""
	var turns := int(res.get("turns", state.turn)) if _r_bailed else int(state.turn)
	var line := Loc.t("A draw.") if who == "" else (Loc.t("%s surrendered.") % str(state.players[ME].name) if _surrendered else Loc.t("%s won in %d turns.") % [who, turns])
	if _r_bailed:
		line = Loc.t("This version of the game could not show this replay to the end.") + "\n" + line
	hud.show_replay_over(Loc.t("REPLAY OVER"), line, UITheme.GOLD if int(state.winner) == ME else Color.WHITE, str(_replay.get("path", "")))

signal replay_over
var replay_same := false


## How fast a chain is shown (Settings > Gameplay > Chain pace): Normal, Slower, Fast.
func _chain_pace() -> float:
	if "--demo-slow" in OS.get_cmdline_user_args():
		return 5.0      # dev: long enough to photograph each moment under a slow renderer
	return float([1.0, 1.7, 0.5][clampi(int(Settings.chain_pace), 0, 2)])


## Dev: a chain of four with one negated, played through the real event code ("--demo-chain").
func _demo_chain() -> void:
	await get_tree().create_timer(2.5).timeout
	var ids := [[83968380, ME], [37576645, AI], [30461781, ME], [98444741, ME]]
	var cards: Array = []
	for pair in ids:
		cards.append(state._make(int(pair[0]), int(pair[1])))
	for i in cards.size():
		await _play_event({"type": "chain_link", "n": i + 1, "player": int(ids[i][1]), "card": cards[i]})
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(1.2).timeout
	for n in [4, 3, 2, 1]:
		await _play_event({"type": "chain_solving", "n": n, "player": int(ids[n - 1][1])})
		if n == 2:
			await _play_event({"type": "chain_negated", "n": n, "player": int(ids[n - 1][1]), "card": cards[n - 1]})
		await get_tree().create_timer(0.6).timeout
		await _play_event({"type": "chain_solved", "n": n, "player": int(ids[n - 1][1])})
	await _play_event({"type": "chain_end", "player": 0})


## The sound of taking a hit, from the one who took it. Small ones are not repeated back to back
## (a burn deck chipping away every second would be a lot of grunting).
var _ouch_at := [-99.0, -99.0]

func _ouch(p: int, kind: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if kind == "small" and now - float(_ouch_at[p]) < 4.0:
		return
	var secs := Voices.pain(_speaker(p) if p == ME else _opp_key, kind, p == ME)
	if secs > 0.0:
		_ouch_at[p] = now
		board.duelist_mouth(p, minf(secs, 1.2))


## Once the duel is decided (a hit took someone to 0, or it ended any other way) the only words
## left are the ending's: the winner's, the loser's and Lumen's last one.
var _decided := false
var _lead_sign := 0       # Turbo Duels: who led on Life Points last (1 you, -1 them, 0 nobody yet)
const LAST_WORDS := ["win", "lose", "flawless", "close_win"]

func _lumen(kind: String) -> void:
	if _autoplay or _lumen_said.has(kind) or not LumenBubble.with_you() or not LUMEN_SAYS.has(kind):
		return
	if (_decided or _finished) and not kind in LAST_WORDS:
		return
	# The big moments always get a word; the small ones leave her some quiet in between.
	var now := Time.get_ticks_msec() / 1000.0
	var small: bool = kind in ["hit", "direct", "trap", "topdeck"]
	if small and now - _lumen_at < 14.0:
		return
	if _lumen_box == null:
		_lumen_box = LumenBubble.new(26.0, -380.0 if _lumen_3d != null else -330.0)
		add_child(_lumen_box)
	if _lumen_box.showing():
		return
	_lumen_said[kind] = true
	_lumen_at = now
	var lines: Array = LUMEN_SAYS[kind]
	var said := str(lines[randi() % lines.size()])
	# Her bubble stays up for as long as she is talking (her voice may start a moment late, after a duelist's).
	_lumen_box.say(said, maxf(2.6 + said.length() * 0.055, Voices.length("lumen", said) + 1.2))
	Voices.say("lumen", said, true, true)
	if _lumen_3d != null:
		_lumen_3d.speak(2.4)
		if kind in ["my_ace", "ace_down", "their_low", "destiny", "direct", "me", "comeback"]:
			_lumen_3d.hop()
		hud.spirit_pop()


## "Kaiba activates Mirror Force" and what it does, at the top of the screen, while the card goes
## straight into its animation.
func _announce(p: int, card, trap: bool) -> void:
	var nm := str(card.data.get("name", ""))
	var txt := str(card.data.get("desc", card.data.get("text", "")))
	if txt == "":
		txt = str(CardData.EXT.get(int(card.id), {}).get("desc", ""))
	var who := Loc.t("You") if p == ME else str(state.players[AI].name)
	var title := (Loc.t("%s activate %s") if p == ME else Loc.t("%s activates %s")) % [who, nm]
	hud.action_caption(("✦  " if not trap else "⚠  ") + title, CardText.gist(nm, txt), Color("ff4dd2") if trap else Color("3fd9a8"), p == ME)


## What the opponent opens with: their own intro or, two times out of three when you have met
## before, a word about how the last duel went. Leaves the English in Characters.last_en.
func _opp_intro() -> String:
	var line := Characters.line(_opp_key, "intro")
	var rem := Voices.rematch_line(_opp_key, Profile.last_vs(_vs_key))
	if rem != "" and randf() < 0.67:
		Characters.last_en = rem
		return Loc.t(rem)
	return line


## A duelist says a line of a kind (a bubble, a gesture, and their voice when they have one).
## `card_id`: the monster that just hit the field; a duelist with a call-out for it names it instead.
## The last words of a duel: the winner first, then the loser, then Lumen. Each one waits for the
## one before, so nobody talks over anybody. (Runs beside the ending; it does not hold it up.)
func _last_words(won: bool, tied: bool) -> void:
	if tied:
		hud.say(AI, Characters.line(_opp_key, "win"))
		Voices.say_kind(_opp_key, "win", Characters.last_en, false)
		return
	for p in ([ME, AI] if won else [AI, ME]):
		var who := _speaker(p) if p == ME else _opp_key
		var kind := _tag_kind("win" if (p == ME) == won else "lose")
		var line := Characters.line(who, kind)
		if line == "":
			continue
		hud.say(p, line)
		var n := Voices.length(who, Characters.last_en, p == ME)
		Voices.say_kind(who, kind, Characters.last_en, p == ME)
		await get_tree().create_timer(maxf(1.5, n + 0.35)).timeout
		if not is_inside_tree():
			return
		if not _tag.is_empty() and kind == "win" and _mate_say(p, "tag_win", true):
			await get_tree().create_timer(2.2).timeout
			if not is_inside_tree():
				return
	_lumen_last(won)


## The ending scene (0.63.0): the loser takes it in, the winner has their moment and their line, the
## loser answers, and the camera pulls back over the arena before the results. About 7 seconds; any key
## or button skips it. short: after a special win's own show (Exodia, Destiny Board...) only the winner,
## the lines and the pull back.
var _outro_on := false
var _outro_skip := false

func _outro(won: bool, short: bool) -> void:
	var champ := ME if won else AI
	var loser := 1 - champ
	_outro_on = true
	_outro_skip = false
	if "--pose-debug" in OS.get_cmdline_user_args():
		print("OUTRO start short=", short, " t=", Time.get_ticks_msec())
	if not short:
		board.duelist_lose(loser)
		board.duelist_shot(loser, 0.5, false, 0.8)
		await _outro_wait(1.6)
	# The winner: their pose and their line.
	if not _outro_skip:
		board.duelist_shot(champ, 0.6 if short else 0.0, true, 1.0)
		var n := _say_last(champ, "win")
		await _outro_wait(maxf(1.8, n + 0.3))
	# The loser answers.
	if not short and not _outro_skip:
		board.duelist_shot(loser, 0.0, false, 0.8, 3.0)
		var n2 := _say_last(loser, "lose")
		await _outro_wait(maxf(1.5, n2 + 0.3))
	# Back over the arena, the house still on its feet; Lumen has the last word.
	board.outro_pullback(champ, 2.0 if not _outro_skip else 0.6)
	_lumen_last(won)
	await _outro_wait(1.8)
	_outro_on = false
	if "--pose-debug" in OS.get_cmdline_user_args():
		print("OUTRO end skip=", _outro_skip, " t=", Time.get_ticks_msec())


func _outro_wait(secs: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until and not _outro_skip and is_inside_tree():
		await get_tree().process_frame


## A duelist's last line of the duel (the bubble and the voice). Returns how long the voice takes.
func _say_last(p: int, kind: String) -> float:
	var who := _speaker(p) if p == ME else _opp_key
	kind = _tag_kind(kind)
	var line := Characters.line(who, kind)
	if line == "":
		return 0.0
	hud.say(p, line)
	var n := Voices.length(who, Characters.last_en, p == ME)
	Voices.say_kind(who, kind, Characters.last_en, p == ME)
	if not _tag.is_empty() and kind == "win":
		# (a team that wins: the partner has the last word)
		get_tree().create_timer(maxf(1.7, n + 0.4)).timeout.connect(func(): _mate_say(p, "tag_win", true))
		n += 2.2
	return n


func _lumen_last(won: bool) -> void:
	var lp := int(state.players[ME].lp)
	if not won:
		_lumen("lose")
	elif lp >= int(_start_lp[ME]):
		_lumen("flawless")
	elif lp <= 1000:
		_lumen("close_win")
	else:
		_lumen("win")


## The calls of a turn (0.63.0). How often each one is said goes by Settings.talk:
## [big moments only, the normal amount, every action].
const CALLS := {"turn": [0.0, 1.0, 1.0], "first": [0.0, 1.0, 1.0], "battle": [0.0, 1.0, 1.0], "direct": [0.0, 1.0, 1.0],
	"hurt_big": [0.0, 1.0, 1.0], "end": [0.0, 0.5, 1.0], "summon": [0.0, 0.55, 1.0], "set_mon": [0.0, 0.3, 1.0],
	"attack": [0.3, 0.6, 1.0], "set": [0.25, 0.35, 1.0], "spell": [0.3, 0.55, 1.0], "hurt": [1.0, 0.7, 1.0]}


## Says a call of the turn, as often as the "How much they talk" setting asks for.
## The duelists in the corners go live (0.63.0): each still picture is swapped for the real duelist from
## the board as soon as their model is in. (Not in a Turbo Duel: there they are on their runners.)
func _go_live() -> void:
	if not _tag.is_empty() and not board.turbo:
		# (0.99.0) A Tag Duel: each corner's live picture holds both duelists of the team.
		hud.set_duo(true)
		board.portrait_pan = [hud.live_pan(0), hud.live_pan(1)]
	if not Settings.live_portraits or _autoplay:
		return
	for p in 2:
		_live_when_ready(p)


func _live_when_ready(p: int) -> void:
	for i in 240:
		if not is_inside_tree():
			return
		if board.duelist_ready(p):
			break
		await get_tree().process_frame
	if not board.duelist_ready(p):
		return
	var tex := board.live_portrait(p, hud.live_size(p))
	await get_tree().process_frame
	await get_tree().process_frame
	if tex != null and is_inside_tree():
		hud.go_live(p, tex)


## The director (0.63.0): a short look at a duelist at a set moment, so what they do with their body
## is seen. The caller awaits it: the table waits for the look to end. Never more than one every few
## seconds, never in a Turbo Duel, never when the setting says no. big = the moments "Fewer" keeps.
var _last_cut := -99.0

func _cut(p: int, moment: String, secs: float, big := false) -> bool:
	if _autoplay or _finished or board.track != null or not board.has_duelist(p):
		return false
	if Settings.cam_cuts == 2 or (Settings.cam_cuts == 1 and not big):
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now < _last_cut + (4.0 if Settings.cam_cuts == 0 else 8.0):
		return false
	_last_cut = now + secs
	board.duelist_shot(p, 0.28, false, 0.0, 2.9)
	board.duelist_act(p, moment)
	_acted[p] = [moment, now + secs + 3.0]
	if _cut_log:
		print("CUT p%d %s %.2f t=%d" % [p, moment, secs, Time.get_ticks_msec()])
	await get_tree().create_timer(Settings.t(secs)).timeout
	board.cam_release(0.35)
	return true

var _cut_log := "--pose-debug" in OS.get_cmdline_user_args()
var _acted := {}        # player -> [moment, until]: the motion a look at the duelist has just played
var _beat_drew := -1    # the turn whose beat already played the draw motion (counted by turn, not by the clock: a slow computer must not see it twice)
var _turn_seen := false # the first turn has begun (before it, the opening hands are being dealt)
var _dealt := {}        # player -> true once their opening hand has had its one pull of the arm


## A duelist's motion for a moment of the duel, unless a look at them has just played that same one.
func _act(p: int, moment: String, strength := 1.0) -> void:
	var a: Array = _acted.get(p, ["", 0.0])
	if str(a[0]) == moment and Time.get_ticks_msec() / 1000.0 < float(a[1]):
		_acted.erase(p)
		return
	board.duelist_act(p, moment, strength)


## The turn beat: how long the camera stays on the duelist as their turn opens (0 = it does not go).
func _beat_secs(p: int) -> float:
	if _autoplay or _finished or board.track != null or not board.has_duelist(p) or Settings.turn_beat == 2:
		return 0.0
	if state.turn <= 1:
		return 0.0      # (the face-off has only just shown them both)
	return 1.25 if (Settings.turn_beat == 0 and state.turn <= 3) else 0.8


## `about`: the card the line is about (the one attacking), when it is not one to call by name.
func _call(p: int, kind: String, card_id := 0, about := 0) -> void:
	var odds: Array = CALLS.get(kind, [1.0, 1.0, 1.0])
	_talk(p, kind, float(odds[Settings.talk]), 2.5 if Settings.talk == 0 else (1.6 if Settings.talk == 1 else 0.9), card_id, about)


## `card_id`: a card to call out by name when this duelist has that call; `about`: the card the line
## is about either way. A line that names a card is only ever said about that card (Characters.LINE_NEEDS).
func _talk(p: int, kind: String, chance := 1.0, min_gap := 2.5, card_id := 0, about := 0) -> void:
	if _autoplay or randf() > chance:
		return
	if (_decided or _finished) and not kind in LAST_WORDS:
		return
	if about <= 0:
		about = card_id
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_talk[p]) < min_gap:
		return
	var who := _speaker(p) if p == ME else _opp_key
	if not _tag.is_empty() and kind in ["react", "taunt", "big_hit", "destroyed", "comeback"] and randf() < 0.38:
		# (0.99.0) Two against two: the partner has things to say as well.
		if _mate_say(p, kind):
			_mate_react(1 - p, "listen", 0.4)
			return
	if kind == "attack" and card_id > 0:
		# Your duelist sends a famous monster in by name.
		var cry: Array = Voices.call_line(who, card_id, true)
		if not cry.is_empty() and Voices.say(who, str(cry[1]), p == ME, false):
			_last_talk[p] = now
			hud.say(p, str(cry[0]))
			board.duelist_gesture(p, "attack")
			return
		card_id = 0
	if card_id > 0 and (kind == "ace" or randf() < 0.5):
		var call: Array = Voices.call_line(who, card_id)
		if not call.is_empty() and Voices.say(who, str(call[1]), p == ME, true):
			_last_talk[p] = now
			hud.say(p, str(call[0]))
			board.duelist_gesture(p, "ace")
			return
	if kind == "low":
		kind = _tag_kind(kind)
	var line := _opp_intro() if (p == AI and kind == "intro") else Characters.line(who, kind, about)
	if line == "":
		return
	_last_talk[p] = now
	hud.say(p, line)
	# (What they say about a hit comes after the sound they made taking it, not instead of it.)
	Voices.say_kind(who, kind, Characters.last_en, p == ME, kind in ["hurt", "hurt_big"] and now - float(_ouch_at[p]) < 1.5)
	board.duelist_gesture(p, kind)
	# (0.99.0) The partner beside them is in it too, and so is the one across the table.
	if kind in ["ace", "big_hit", "comeback", "fusion", "synchro", "xyz", "ritual", "direct"]:
		_mate_react(p, "cheer", 0.7)
		_mate_react(1 - p, "worry", 0.4)
	elif kind in ["negate", "chain", "trap"]:
		_mate_react(p, "agree", 0.6)
	elif kind in ["low", "tag_low", "hurt_big"]:
		_mate_react(p, "worry", 0.8)
	elif kind in ["ace_lost", "destroyed", "negated"]:
		_mate_react(p, "ouch", 0.7)
	elif kind in ["turn", "draw", "taunt", "react", "battle", "end"]:
		_mate_react(p, "listen", 0.45)


## (0.99.0, Tag) The duelist who waits beside their partner reacts to what happens: a cheer for the
## big moments, a nod, a start when the team is hit, an ear when their partner speaks. One thing at
## a time, never over a gesture of their own, and not more often than every few seconds.
var _mate_last := [0.0, 0.0]
const MATE_MOVES := {"cheer": ["fist_pump", "cheer", "cheer2"], "agree": ["agree"], "worry": ["alert", "back_off"],
	"ouch": ["back_off", "head_hold"], "listen": ["listen", "agree"]}

func _mate_react(p: int, what: String, chance := 1.0) -> void:
	if _tag.is_empty() or _autoplay or _finished or randf() > chance:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_mate_last[p]) < 2.5:
		return
	var pool: Array = MATE_MOVES.get(what, [])
	if pool.is_empty():
		return
	_mate_last[p] = now
	board.mate_act(p, str(pool[randi() % pool.size()]))


func _play_event(ev: Dictionary) -> void:
	var p: int = ev.get("player", 0)
	# One line per step in the log (it is written out at once, see project.godot), so if the game
	# ever closes in a duel the log shows the last thing it was doing.
	if not _autoplay:
		var evc = ev.get("card")
		print("EV ", ev["type"], " p", p, " ", str(evc.cname()) if evc != null and evc.has_method("cname") else "")
		# Every card you see face-up in a duel goes in the Card Album as "seen".
		if evc != null and "face_up" in evc and evc.face_up and "id" in evc:
			Collection.meet(int(evc.id))
	DuelAudio.on_event(ev, state)
	_feed_event(ev, p)
	match ev["type"]:
		"turn":
			var mine := p == ME and not _mate_now()
			var mates := p == ME and _mate_now()
			hud.pill_who = Loc.t("PARTNER'S TURN") if mates else ""
			_turn_seen = true
			_my_summons_now = 0
			_fate[p] = state.turn if _fate_draw(p) else -1
			if mine:
				_my_turns += 1
			Sfx.play("turn")
			if mine and state.players[ME].hand.is_empty() and state.turn > 2:
				_lumen("topdeck")
			if Settings.talk == 0:
				if randf() < 0.45:
					_talk(p, "turn", 1.0, 0.0)
			elif state.turn <= 1 or randf() < 0.35:
				_talk(p, "turn", 1.0, 0.0)      # (nobody draws on the very first turn)
			else:
				_talk(p, "draw", 1.0, 0.0)
			if mine and state.turn == 16:
				_lumen("long")
			# The turn beat: a moment on the duelist whose turn it is, calling it and drawing.
			var beat := _beat_secs(p)
			if beat > 0.0:
				_last_cut = Time.get_ticks_msec() / 1000.0 + beat
				board.duelist_shot(p, 0.3, false, 0.0, 2.9)
				board.duelist_act(p, "draw" if state.turn > 1 else "ready")
				if state.turn > 1:
					_beat_drew = state.turn      # (the turn's own draw is this same pull of the arm)
				if _cut_log:
					print("CUT p%d beat %.2f t=%d" % [p, beat, Time.get_ticks_msec()])
				get_tree().create_timer(Settings.t(beat)).timeout.connect(func(): board.cam_release(0.35))
			await hud.banner("YOUR TURN" if mine else Loc.t("%s'S TURN") % state.players[p].name.to_upper(),
					Comic.SKY if p == ME else Color("ff7a8a"), beat > 0.0, 0.27 if beat > 0.0 else -1.0)
			if beat > 1.15:
				await get_tree().create_timer(Settings.t(beat - 1.15)).timeout
		"phase":
			var ph: int = ev["phase"]
			hud.set_phase(ph, state.current == ME, state.turn)
			board.set_battle_mode(ph == DuelState.Phase.BATTLE)
			if ph == DuelState.Phase.MAIN1 and p == AI and not _autoplay:
				board.duelist_act(AI, "think")      # (they look their hand over before the first move)
			var names := {DuelState.Phase.BATTLE: "BATTLE PHASE", DuelState.Phase.MAIN2: "MAIN PHASE 2", DuelState.Phase.END: "END PHASE"}
			if names.has(ph):
				var col: Color = UITheme.DANGER if ph == DuelState.Phase.BATTLE else (Comic.BLUE if state.current == ME else Comic.RED)
				await hud.phase_sweep(names[ph], col)
				if ph == DuelState.Phase.BATTLE:
					_call(p, "battle")
				elif ph == DuelState.Phase.END and p == AI and randf() < 0.3:
					_talk(AI, "taunt")
				elif ph == DuelState.Phase.END:
					# (p, not state.current: the rules are already a step ahead of what is on screen)
					_call(p, "end")
					_act(p, "end")
		"tag":
			await _tag_event(p, int(ev.get("seat", 0)))
		"draw":
			if p == ME and _mate_now():
				# (0.99.0, Tag) Your partner draws: a card back goes their way; what it is stays theirs.
				if ev["card"] == _destiny_card:
					_destiny_card = null
				_update_counts()
				Sfx.play("draw", -6.0)
				board.deal_fast = state.turn <= 0
				if _turn_seen and _beat_drew != state.turn:
					_act(p, "draw")
				await board.anim_draw_hidden(p, ev["card"], ev["deck"])
				return
			if _destiny_card != null and ev["card"] == _destiny_card:
				# The show already took this card off the Deck: it just lands in the hand.
				_destiny_card = null
				_update_counts()
				if p == ME:
					board.set_deck_count(p, int(ev["deck"]))
					_hand_gets(ev["card"])
				else:
					board.deal_fast = true
					await board.anim_draw(p, ev["card"], ev["deck"])
				return
			_update_counts()
			Sfx.play("draw", -6.0)
			# The opening hands are dealt briskly; a draw during the duel takes its moment.
			board.deal_fast = state.turn <= 0
			if _turn_seen:
				if _beat_drew == state.turn:
					_beat_drew = -1
				else:
					_act(p, "draw")
			elif not _dealt.has(p):
				_dealt[p] = true      # (the opening hand: one pull of the arm for the five cards)
				board.duelist_act(p, "draw")
			if _fate[p] == state.turn and not _autoplay:
				# (0.83.0) The draw everything rides on: it takes its moment.
				_fate[p] = -1
				_fated[p] = true
				ScreenFx.letterbox(hud, 1.9)
				if p == ME:
					hud.effect_text(Loc.t("Everything rides on this draw"), Color("ffd76a"))
					Pad.rumble(0.25, 0.35, 0.3)
				await board.anim_draw_fate(p, ev["card"], ev["deck"])
			else:
				await board.anim_draw(p, ev["card"], ev["deck"])
			if p == ME and state.turn > 4 and int(ev["deck"]) <= 3:
				_lumen("thin_deck")
			if p == ME:
				_hand_gets(ev["card"])
		"summon", "set":
			_summoned_card = ev["card"]
			_summoned_ms = Time.get_ticks_msec()
			if p == ME:
				_leave_hand(ev["card"])
				if ev["type"] == "summon":
					_my_summons_now += 1
					_my_summons_most = maxi(_my_summons_most, _my_summons_now)
			Sfx.play("card")
			var is_ace: bool = ev["type"] == "summon" and (ev["card"].level() >= 7 or ev["card"].id == Characters.get_char(_opp_key).get("ace", 0))
			if ev["type"] == "summon" and p == ME and int(ev["card"].id) in Voices.PLAYER_CALLS:
				is_ace = true
			if ev["type"] == "summon":
				get_tree().create_timer(Settings.t(0.5)).timeout.connect(func(): Sfx.play("summon", -4.0))
			# A big monster arrives: its own show, in its own colors (see SummonShow).
			if is_ace:
				await _cut(p, "ace", 1.1, true)      # (the duelist first, then the monster)
			if ev["type"] == "summon" and _shows and Settings.big_shows and SummonShow.wants(ev["card"].data):
				var sd: Dictionary = (ev["card"].data as Dictionary).duplicate()
				sd["id"] = ev["card"].id
				_shown = ev["card"]
				SummonShow.play(self, sd, p == ME)
				await _ace_arrives(p, sd, int(ev["zone"]))
			if is_ace:
				_talk(p, "ace", 1.0, 0.0, int(ev["card"].id))
				hud.react(p, "ace")
				_lumen("my_ace" if p == ME else "their_ace")
			elif p == ME and ev["type"] == "summon" and ev["card"].id == CardData.LUMEN:
				_lumen("me")
			elif ev["type"] == "summon":
				_call(p, "summon")
			elif ev["type"] == "set":
				_call(p, "set_mon")
			if ev["type"] == "summon" and _pending_tributes > 0:
				hud.banner("TRIBUTE SUMMON", UITheme.GOLD, true)
			_pending_tributes = 0
			if ev["type"] == "summon":
				_act(p, "ace" if is_ace else "summon", 1.4 if is_ace else 1.0)
			else:
				_act(p, "set")
			await board.anim_summon(p, ev["card"], ev["zone"], ev["type"] == "set")
			if p == ME and ev["type"] == "summon" and ev["card"].atk() >= 2000:
				_talk(AI, "react", 0.65)
			elif p == AI and ev["type"] == "summon" and ev["card"].atk() >= 2000:
				_talk(ME, "react", 0.4)
		"tribute":
			_pending_tributes += 1
			Sfx.play("spell", -4.0, 0.8)
			board.hide_stats_for(ev["card"])
			await board.anim_tribute(ev["card"])
		"flip", "reveal":
			await board.anim_flip(p, ev["card"], ev["zone"])
		"position":
			await board.anim_position(p, ev["card"], ev["zone"])
		"activate":
			if p == ME:
				_leave_hand(ev["card"])
			elif ev["card"].is_trap():
				_lumen("trap")
			hud.inspect(ev["card"])
			Sfx.play("spell")
			_call(p, "spell")
			_act(p, "spell")
			if SpellRules.kind(ev["card"]) in ["field", "equip", "cont", "ritual", "quick"]:
				var titles := {"field": "FIELD SPELL", "equip": "EQUIP SPELL", "cont": "CONTINUOUS SPELL", "ritual": "RITUAL SPELL", "quick": "QUICK-PLAY SPELL"}
				hud.effect_text("%s  ·  %s" % [titles[SpellRules.kind(ev["card"])], ev["card"].cname()], Color("7dffc8"))
			var sig_name := str(ev["card"].data.get("name", ""))
			if not _autoplay:
				_announce(p, ev["card"], false)
			if p == AI and not _autoplay and Settings.card_showcase:
				# Their Spell lands on the field, then it is held up to be read before it does anything.
				await board.anim_activate(p, ev["card"], int(ev.get("zone", 2)))
				await hud.showcase(ev["card"], Loc.t("SPELL CARD"), Color("3fd9a8"), state.players[AI].name)
				_card_look(p, ev["card"], str(ev.get("label", "")))
				await get_tree().create_timer(Settings.t(0.3)).timeout
			else:
				var act_card = ev["card"]
				var act_label := str(ev.get("label", ""))
				get_tree().create_timer(Settings.t(0.45)).timeout.connect(func(): _card_look(p, act_card, act_label))
				await board.anim_activate(p, ev["card"], int(ev.get("zone", 2)))
		"st_settle":
			await board.anim_settle(p, ev["card"], int(ev["zone"]))
		"st_reset":
			await board.anim_reset(p, ev["card"], int(ev["zone"]))
		"chain_link":
			# (0.57.0) A numbered link over every card on the chain, joined by a chain of light.
			var cn := int(ev["n"])
			board.chain_link(cn, p, ev.get("card"))
			# (0.63.2) ...and the chain itself in a strip beside the card panel, where it can be read.
			var enter := 0.0
			if not _autoplay:
				enter = hud.chain_strip().link(cn, p, ev.get("card"), Settings.t(0.75) * _chain_pace())
			if cn >= 2:
				hud.effect_text(Loc.t("CHAIN %d") % cn, Color("ffd23a"))
				if cn == 2 or randf() < 0.5:
					_talk(p, "chain", 0.7)
				await get_tree().create_timer(maxf(enter, Settings.t(0.42))).timeout
		"chain_solving":
			if board.chain_fx != null:
				board.chain_fx.solving(int(ev["n"]))
			var strip_on: bool = not _autoplay and hud.chain_strip().showing()
			if strip_on:
				# One card at a time: it steps out, you read what it is, then its effect plays.
				var fwd: float = hud.chain_strip().solving(int(ev["n"]), Settings.t(0.8) * _chain_pace())
				await get_tree().create_timer(fwd).timeout
			elif board.chain_fx != null:
				await get_tree().create_timer(Settings.t(0.3)).timeout
		"chain_negated":
			if board.chain_fx == null:
				board.chain_link(0, p, null)
			board.chain_fx.negated(int(ev["n"]), ev.get("card"))
			if not _autoplay:
				hud.chain_strip().negated(int(ev["n"]))
			board.anim_negated(ev.get("card"))
			hud.effect_text(Loc.t("Negated!"), Color("ff5a6a"))
			var nc = ev.get("card")
			if nc != null:
				# (the one who stopped it has the word; sometimes the one who was stopped)
				if randf() < 0.7:
					_talk(1 - int(nc.owner), "negate", 1.0)
				else:
					_talk(int(nc.owner), "negated", 1.0)
			await get_tree().create_timer(Settings.t(0.5)).timeout
		"chain_solved":
			if board.chain_fx != null:
				board.chain_fx.solved(int(ev["n"]))
			if not _autoplay and hud.chain_strip().showing():
				# (a beat on what it did before the card steps back and the next one comes forward)
				await get_tree().create_timer(Settings.t(0.35) * _chain_pace()).timeout
				hud.chain_strip().solved(int(ev["n"]))
				await get_tree().create_timer(Settings.t(0.25) * _chain_pace()).timeout
			elif board.chain_fx != null:
				await get_tree().create_timer(Settings.t(0.12)).timeout
		"chain_end":
			if board.chain_fx != null:
				board.chain_fx.end()
			if not _autoplay:
				hud.chain_strip().clear()
			_fx_card = null
			_fx_kind = ""
		"targets":
			# The effect that was just activated picked these: a line of its kind runs to each.
			if _fx_kind != "" and not _autoplay:
				var aimed := 0
				var fx_name := str(_fx_card.data.get("name", "")) if _fx_card != null else ""
				for tcard in ev.get("cards", []):
					var t3 := board.card_for(tcard)
					if t3 != null and is_instance_valid(t3) and tcard != _fx_card and t3.position.y < 0.7 and aimed < 3:
						CardFx.aim(board, _fx_at, t3.position, _fx_kind)
						if StrikeFx.aims(fx_name):
							StrikeFx.card_on(board, fx_name, _fx_p, t3.position)      # (0.84.0: its own look, on the card it was aimed at)
						aimed += 1
				if aimed > 0:
					await get_tree().create_timer(Settings.t(0.3)).timeout
		"control":
			Sfx.play("special", -3.0)
			board.hide_stats_for(ev["card"])
			hud.effect_text(Loc.t("%s changes sides!") % ev["card"].cname(), Color("ff8ad8"))
			await board.anim_control(p, ev["card"], int(ev["zone"]))
		"bounce":
			board.hide_stats_for(ev["card"])
			Sfx.play("card", -2.0)
			await board.anim_bounce(ev["card"])
			if not ev.get("extra", false):
				if p == ME:
					_hand_gets(ev["card"])
				else:
					await board.anim_add_to_opp_hand(ev["card"])
		"gy_to_deck":
			board.remove_from_gy(ev["card"])
			await board.anim_travel("gy_to_deck", p, ev["card"])
			board.set_deck_count(p, ev["deck"])
		"spell_done":
			await board.anim_spell_done(ev["card"])
		"attack":
			var atk_card = ev["card"]
			var direct: bool = ev["target"] == null
			_attack_card = atk_card
			_attack_target = ev["target"]
			_attack_p = p
			_attack_ms = Time.get_ticks_msec()
			if direct and p == ME:
				_my_directs += 1
				_lumen("direct")
			# Big swings get a cut-in instead of a bubble: the attacker's name, shouted.
			# A signature monster calls its attack by name, with its own picture across the screen.
			if _shows and Settings.big_shows and SummonShow.attack_name(atk_card.data) != "":
				var ad: Dictionary = (atk_card.data as Dictionary).duplicate()
				ad["id"] = atk_card.id
				SummonShow.strike(self, ad, p == ME)
				board.duelist_gesture(p, "attack")
				await get_tree().create_timer(Settings.t(0.75)).timeout
			elif not _autoplay and (direct or int(atk_card.atk()) >= 2400):
				hud.cut_in(p, str(atk_card.cname()).to_upper(), Loc.t("Direct attack!") if direct else Loc.t("Attack!"), Comic.BLUE if p == ME else Color("ff5a7a"), 0.45)
				board.duelist_gesture(p, "attack")
				if Settings.talk > 0:
					_call(p, "direct" if direct else "attack", 0 if direct or p != ME else int(atk_card.id), int(atk_card.id))
			elif direct:
				_call(p, "direct", 0, int(atk_card.id))
			else:
				_call(p, "attack", int(atk_card.id) if p == ME and int(atk_card.id) in Voices.PLAYER_CALLS else 0, int(atk_card.id))
			if direct:
				await _cut(p, "direct", 0.7, true)      # (the one who sends it in; the strike then goes into the other duelist)
			_act(p, "direct" if direct else "attack", 1.3 if direct or int(atk_card.atk()) >= 2400 else 1.0)
			Sfx.play("attack")
			if board.track:
				board.track.surge(p)
				if hud.speed_fx:
					hud.speed_fx.kick(0.5)
			await board.anim_declare(p, ev["card"], ev["target"])
		"battle":
			if ev.get("finisher", false) and not _autoplay and not board.turbo:
				ScreenFx.letterbox(hud, 2.6)
				board.duelist_gesture(p, "attack")
				await board.anim_finisher(p, ev["card"], ev["target"])
				return
			var hit_in: float = board.battle_hit_time(ev["card"])      # (a strong monster winds up longer)
			var hit_at: Vector3 = board._attack_goal(p, ev["target"])
			var heavy: bool = ev["target"] == null or int(ev["card"].atk()) >= 2400
			get_tree().create_timer(Settings.t(hit_in + 0.05)).timeout.connect(func():
				hud.impact(hit_at + Vector3(0, 0.3, 0), Comic.SKY if p == ME else Color("ff5a7a"), 1.0 if heavy else 0.55))
			if ev["target"] != null and ev.has("atk") and not _autoplay:
				var defending: bool = bool(ev.get("t_defending", false))
				ClashFx.play(hud, int(ev["atk"]), int(ev["t_def"] if defending else ev["t_atk"]), p == ME, defending, hit_in)
			if ev["target"] != null:
				_spill_at = hit_at      # (damage from this clash flies on from here: see "lp")
				_spill_until = Time.get_ticks_msec() + 4000
			else:
				_spill_at = Vector3.INF
			_hit = {}
			if ev["target"] != null:
				var a3 := board.card_for(ev["card"])
				var t3b := board.card_for(ev["target"])
				if a3 != null and t3b != null:
					_hit = {"a": ev["card"], "t": ev["target"], "a_at": a3.get_meta("home", a3.transform).origin, "t_at": t3b.position, "until": 0}
			await board.anim_battle(p, ev["card"], ev["target"])
			if not _hit.is_empty():
				_hit["until"] = Time.get_ticks_msec() + 3500      # (whatever this fight destroys, in the next moments)
		"attack_stopped":
			await board.anim_attack_stopped(ev["card"])
		"set_st":
			if p == ME:
				_leave_hand(ev["card"])
			_call(p, "set")
			_act(p, "set")
			Sfx.play("card")
			await board.anim_set_st(p, ev["card"], ev["zone"])
		"trap":
			Sfx.play("spell", 0.0, 0.8)
			hud.inspect(ev["card"])
			if not _autoplay:
				await _cut(p, "trap", 0.75)      # (a quick look at the one who sprang it)
				_act(p, "trap")
			# The card turns face-up on the field first (and, with the setting on, is held up to be read).
			if not _autoplay:
				_announce(p, ev["card"], true)
			await board.anim_trap(p, ev["card"], ev["zone"])
			if not _autoplay and p == AI and Settings.card_showcase:
				await hud.showcase(ev["card"], Loc.t("TRAP CARD"), Color("ff4dd2"), state.players[AI].name)
			elif not _autoplay and Settings.card_showcase:
				hud.banner(str(ev["card"].data["name"]).to_upper(), Color("ff4dd2"), true)
				await get_tree().create_timer(Settings.t(0.45)).timeout
			_card_look(p, ev["card"], str(ev.get("label", "")))
			await get_tree().create_timer(Settings.t(0.35)).timeout
		"st_done":
			await board.anim_spell_done(ev["card"])
		"destroy_st":
			Sfx.play("destroy", -4.0)
			await board.anim_destroy(ev["card"], [], _destroyed_by(ev["card"]))
		"hand_effect":
			if p == ME:
				_leave_hand(ev["card"])
			hud.effect_text(ev["text"])
			await board.anim_hand_effect(p, ev["card"])
		"speed":
			hud.set_speed(p, ev["speed"], ev["delta"])
			if board.track:
				board.track.target_speed = 22.0 + 3.2 * float(state.players[ME].speed + state.players[AI].speed) / 2.0
				board.road_rush = clampf(float(maxi(state.players[ME].speed, state.players[AI].speed)) / 12.0, 0.0, 1.0)
				board.track.set_rev(p, float(ev["speed"]) / 12.0)
				if int(ev["speed"]) >= 10 and int(ev["speed"]) - int(ev["delta"]) < 10 and not _autoplay:
					# (0.74.0) Top speed: the road opens up, the runner surges and the screen says so.
					board.track.surge(p)
					board.track.react(1.0, Color("ffd23a") if p == ME else Color("2de2e6"))
					ScreenFx.flash(hud, Color(1.0, 0.95, 0.8), 0.25, 0.5)
					hud.effect_text(Loc.t("TOP SPEED!") if p == ME else Loc.t("%s hits top speed!") % str(Characters.get_char(_opp_key).get("name", "")), Color("ffd23a"))
					if hud.speed_fx:
						hud.speed_fx.kick(1.0)
				Sfx.ambience_pitch(0.8 + 0.045 * float(state.players[ME].speed + state.players[AI].speed) / 2.0)
				if hud.speed_fx:
					hud.speed_fx.amount = 0.12 + 0.035 * float(state.players[ME].speed + state.players[AI].speed) / 2.0
					if ev["delta"] > 0:
						hud.speed_fx.kick(0.35)
			Sfx.play("charge" if ev["delta"] > 0 else "error", -9.0, 1.0 + 0.05 * float(ev["speed"]))
		"why":
			if not _autoplay:
				if ev.get("quiet", false):
					hud.effect_text(str(ev["text"]), Color("5fd0ff"))
				else:
					hud.why_ui.show_why(p, str(ev["title"]), str(ev["text"]), int(ev.get("id", 0)))
					Sfx.play("error", -12.0, 1.4)
					await get_tree().create_timer(Settings.t(0.9)).timeout
		"status":
			if not _autoplay:
				hud.why_ui.set_status(p, ev["list"])
		"log":
			hud.log_line(p, str(ev["icon"]), str(ev["text"]))
		"effect":
			var on_field: bool = ev["card"] != null and board.card_for(ev["card"]) != null and (state.players[0].field.has(ev["card"]) or state.players[1].field.has(ev["card"]))
			# (0.61.0) What kind of effect it is shows in its colour and its emblem.
			var fx_src = ev["card"] if ev["card"] != null else ev.get("src")
			var fx_kind := CardFx.kind(fx_src, str(ev.get("label", "")))
			_fx_card = fx_src
			_fx_kind = fx_kind
			_fx_ms = Time.get_ticks_msec()
			_fx_p = p
			if on_field:
				board.effect_burst(ev["card"], CardFx.color(fx_kind))
				_fx_at = board.card_for(ev["card"]).position
				CardFx.emblem(board, _fx_at + Vector3(0, 2.0, 0), fx_kind)
			elif fx_src != null and not _autoplay:
				if ev["card"] != null:
					board.pulse(ev["card"], CardFx.color(fx_kind))
				_fx_at = board.chain_spot(fx_src, p)
				CardFx.play(board, _fx_at, fx_kind, 1.25)
			hud.effect_text(ev["text"])
			Sfx.play("effect", -3.0)
			Sfx.play("sparkle", -10.0, 1.2)
			await get_tree().create_timer(Settings.t(0.75 if on_field else 0.5)).timeout
		"search":
			await board.anim_travel("search", p, ev["card"])
			if p == ME:
				_hand_gets(ev["card"])
			else:
				await board.anim_add_to_opp_hand(ev["card"])
			board.set_deck_count(p, ev["deck"])
		"detach":
			board.set_overlays(ev["card"])
		"swords_end":
			hud.effect_text("Swords of Revealing Light fades")
		"destroy":
			var gone = ev["card"]
			var ace_id: int = int(Characters.get_char(_opp_key).get("ace", 0)) if p == AI else 0
			if gone != null and gone.is_monster() and gone.face_up and (gone.level() >= 7 or (ace_id != 0 and gone.id == ace_id)):
				# Their best monster just went down: that gets a real reaction.
				_talk(p, "ace_lost", 1.0, 0.0)
				hud.react(p, "hurt")
				_lumen("ace_down" if p == AI else "ace_lost")
			elif randf() < (0.5 if p == AI else 0.3):
				_talk(p, "destroyed")
			board.hide_stats_for(ev["card"])
			Sfx.play("destroy", -3.0)
			await board.anim_destroy(ev["card"], ev.get("overlays", []), _destroyed_by(ev["card"]))
		"material":
			board.hide_stats_for(ev["card"])
			if ev["from"] == "hand" and p == ME:
				_leave_hand(ev["card"])
			_materials.append(ev["card"])
			Sfx.play("card", -4.0)
			await board.anim_material(p, ev["card"], ev["from"], board.monster_zone_pos(p, 2))
		"special":
			var method: String = ev["method"]
			_summoned_card = ev["card"]
			_summoned_ms = Time.get_ticks_msec()
			if p == ME:
				_leave_hand(ev["card"])
				_my_summons_now += 1
				_my_summons_most = maxi(_my_summons_most, _my_summons_now)
			if method == "puzzle":
				Sfx.play("card", -6.0)
				await board.anim_special(p, ev["card"], ev["zone"], method, [])
				return
			var titles := {"fusion": "FUSION SUMMON", "synchro": "SYNCHRO SUMMON", "xyz": "XYZ SUMMON", "reborn": "REVIVED", "ritual": "RITUAL SUMMON"}
			Sfx.play("special")
			# (a monster brought back or sent out by an effect is only "the ace" when it is a big one)
			var sp_big: bool = ev["card"].level() >= 7 or int(ev["card"].id) == int(Characters.get_char(_speaker(p)).get("ace", 0)) or (p == ME and int(ev["card"].id) in Voices.PLAYER_CALLS)
			if method in ["fusion", "synchro", "xyz", "ritual"] or sp_big:
				_talk(p, method if method in ["fusion", "synchro", "xyz", "ritual"] else "ace", 1.0, 0.0, int(ev["card"].id))
			else:
				_call(p, "summon", 0, int(ev["card"].id))
			if method in ["fusion", "synchro", "xyz", "ritual"]:
				await _cut(p, "summon_big", 0.9, true)
			_act(p, "summon_big", 1.5)
			hud.react(p, "ace")
			hud.banner(titles.get(method, "SPECIAL SUMMON"), board.METHOD_COLORS.get(method, UITheme.ACCENT), true)
			if _shows and Settings.big_shows and SummonShow.wants(ev["card"].data):
				var sd2: Dictionary = (ev["card"].data as Dictionary).duplicate()
				sd2["id"] = ev["card"].id
				_shown = ev["card"]
				SummonShow.play(self, sd2, p == ME)
				await _ace_arrives(p, sd2, int(ev["zone"]))
			var mats := _materials.duplicate()
			_materials.clear()
			await board.anim_special(p, ev["card"], ev["zone"], method, mats, int(ev.get("origin", 0)))
		"discard":
			if p == ME:
				_leave_hand(ev["card"])
			await board.anim_discard(p, ev["card"])
		"banish":
			board.hide_stats_for(ev["card"])
			if str(ev.get("from", "")) == "hand" and int(ev.get("side", p)) == ME:
				_leave_hand(ev["card"])
			Sfx.play("destroy", -6.0)
			hud.effect_text(Loc.t("%s is banished") % ev["card"].cname(), Color("c9a0ff"))
			await board.anim_banish(ev["card"], str(ev.get("from", "")), int(ev.get("side", p)))
		"unbanish":
			board.remove_from_banished(ev["card"])
			if ev.get("to", "gy") == "gy":
				board._add_to_gy(ev["card"])
			await get_tree().create_timer(Settings.t(0.2)).timeout
		"gy_to_hand":
			board.remove_from_gy(ev["card"])
			await board.anim_travel("gy_to_hand", p, ev["card"])
			if p == ME:
				_hand_gets(ev["card"])
			else:
				await board.anim_add_to_opp_hand(ev["card"])
		"mill":
			board.set_deck_count(p, ev["deck"])
			await board.anim_travel("mill", p, ev["card"])
		"redraw":
			if p == ME:
				for e in hud._hand.duplicate():
					hud.remove_hand_card(e["inst"])
			board.set_deck_count(p, ev["deck"])
		"lp":
			# (0.61.0) Damage and healing from a card effect go from the card to the duelist.
			if _fx_kind == "burn" and int(ev["delta"]) < 0 and not _autoplay:
				CardFx.to_duelist(board, _fx_at, p, "burn")
				await get_tree().create_timer(Settings.t(0.2)).timeout
			elif int(ev["delta"]) < 0 and not _autoplay and _spill_at != Vector3.INF and Time.get_ticks_msec() < _spill_until:
				# (0.63.0) Battle damage carries on past the monster that lost and reaches the duelist;
				# the Life Points drop when it lands.
				CardFx.to_duelist(board, _spill_at, p, "burn")
				_spill_at = Vector3.INF
				await get_tree().create_timer(Settings.t(0.2)).timeout
			elif int(ev["delta"]) > 0 and not _autoplay:
				CardFx.bless(board, p)
			hud.set_lp(p, ev["lp"], ev["delta"])
			if board.track != null:
				# (0.74.0) The road tells the duel: whoever leads on Life Points rides ahead.
				var lead := clampf(float(state.players[ME].lp - state.players[AI].lp) / 4000.0, -1.0, 1.0) * 1.5
				board.track.set_lead(ME, lead)
				board.track.set_lead(AI, -lead)
				# (0.74.1) The rider who takes the lead goes past for real: a burst of speed, the two
				# runners side by side for a moment, and a word as they go by.
				var lsign := signi(state.players[ME].lp - state.players[AI].lp)
				if lsign != 0 and lsign != _lead_sign and _lead_sign != 0 and not _autoplay and int(ev["lp"]) > 0:
					var ahead := ME if lsign > 0 else AI
					board.track.surge(ahead)
					board.track.alongside(1 - ahead, 2.2)
					var said := Characters.line(_speaker(ME) if ahead == ME else _opp_key, "comeback")
					if said != "":
						hud.say(ahead, said)
				if lsign != 0:
					_lead_sign = lsign
				# Badly hurt: the runner trails smoke until the Life Points come back up.
				for q in 2:
					board.track.low_smoke(q, state.players[q].lp > 0 and state.players[q].lp <= 2000)
			if p == ME:
				_my_low = mini(_my_low, int(ev["lp"]))
			if ev["delta"] < 0 and int(ev["lp"]) <= 0 and not _autoplay and not ev.get("finished", false) and not board.turbo:
				# (a last hit that was not an attack: the picture breaks all the same)
				var lsp: Vector2 = hud.get_viewport_rect().size * Vector2(0.5, 0.32 if p == AI else 0.68)
				ScreenFx.flash(hud, Color.WHITE, 0.35, 0.8)
				ScreenFx.shatter(hud, lsp, 1.2)
			if int(ev["lp"]) <= 0:
				# The hit that ends the duel (0.63.1). From here nobody comments as if the duel went on
				# ("they are almost out!" after they were out), and a line that was waiting its turn is
				# dropped. The only words left are the ending's own.
				_decided = true
				Voices.hush()
			if ev["delta"] < 0 and int(ev["lp"]) <= 0 and not _autoplay:
				# The last hit of the duel: the one who took it cries out, then the winner gets the screen.
				_ouch(p, "last")
				hud.cut_in(1 - p, Loc.t("FINISHING BLOW!"), Characters.line(_speaker(ME) if p == AI else _opp_key, "win"), UITheme.GOLD, 0.8, true)
				Voices.say_kind(_speaker(ME) if p == AI else _opp_key, "win", Characters.last_en, p == AI)
			elif ev["delta"] < 0 and not _autoplay:
				# A hit that lands is heard (0.63.1): a grunt for a small one, a cry for a big one.
				if int(ev["delta"]) <= -2000:
					_ouch(p, "big")
				elif int(ev["delta"]) <= -300 and Settings.talk > 0:
					_ouch(p, "small")
			if ev["delta"] < 0:
				# The house: a roar for a hit on the other side, a gasp (and red light) for one on yours.
				var hit_col := Color(1.0, 0.82, 0.3) if p == AI else Color(1.0, 0.3, 0.26)
				if int(ev["lp"]) <= 0 and board.arena != null:
					board.arena.finish(hit_col)
				elif int(ev["lp"]) <= 0 and board.track != null:
					board.track.finish(hit_col)
					if not _autoplay and not _finished:
						board.turbo_blow(p)
				else:
					board.house(clampf(float(-ev["delta"]) / 3000.0, 0.25, 0.9), hit_col, Vector3(0, 0, -3.0 if p == AI else 3.0), 0.6)
				board.duelist_act(p, "hurt_big" if int(ev["delta"]) <= -2000 else "hurt", float(-ev["delta"]) / 1500.0)
				if not _autoplay:
					board.duelist_hit(p, int(ev["delta"]) <= -2000)
				board.shake(0.5 if ev["delta"] > -2000 else 0.8)
				# You feel it in your hands when you take the hit, a little when you land one.
				if not _autoplay:
					if p == ME:
						Pad.rumble(0.4, 0.8 if ev["delta"] <= -2000 else 0.45, 0.35)
					else:
						Pad.rumble(0.25, 0.0, 0.15)
				if board.track:
					board.track.wobble(p, ev["delta"] <= -2000)
				# A heavy hit cuts to the one who took it for a moment.
				if ev["delta"] <= -2000 and int(ev["lp"]) > 0 and not _autoplay and not board.track:
					board.duelist_gesture(p, "hurt")
					board.duelist_shot(p, 0.35, false, 0.6)
					# ...and then to the people watching, on their feet, before the table again.
					get_tree().create_timer(Settings.t(1.1)).timeout.connect(func():
						if not board.crowd_shot(1.2):
							board.cam_release(0.5))
				Sfx.play("damage")
				hud.react(p, "hurt")
				_mate_react(p, "worry", 0.6)      # (the partner starts when the team is hit)
				_mate_react(1 - p, "cheer", 0.35)
				if _decided:
					pass
				elif p == ME and not _tag.is_empty() and ev["lp"] <= 2000 and not _said_low_me:
					_said_low_me = true
					_talk(ME, "low", 1.0, 0.0)
					get_tree().create_timer(2.0).timeout.connect(func(): _mate_say(ME, "tag_low"))
				elif p == AI and ev["lp"] <= 2000 and not _said_low:
					_said_low = true
					_talk(AI, "low", 1.0, 0.0)
					get_tree().create_timer(2.0).timeout.connect(func(): _mate_say(AI, "tag_low"))
					_lumen("comeback" if _me_was_low else "their_low")
				if _decided:
					pass
				elif p == ME and int(ev["lp"]) <= 2000:
					_me_was_low = true
					_lumen("my_low")
				elif p == ME and ev["delta"] <= -2000:
					if Settings.talk > 0:
						_call(ME, "hurt_big")
					_lumen("hit")
				elif ev["delta"] <= -2000 and Settings.talk > 0:
					_call(p, "hurt_big")
					_talk(1 - p, "big_hit", 0.55)
				elif ev["delta"] <= -1000:
					_call(p, "hurt")
					_talk(1 - p, "big_hit", 0.55)
			else:
				Sfx.play("heal")
			await get_tree().create_timer(Settings.t(0.45)).timeout
	_update_counts()


## One line in the play-by-play for what the other side does (and for what happens to you).
var _tally := {}


func _feed_event(ev: Dictionary, p: int) -> void:
	if _autoplay:
		return
	var c = ev.get("card")
	var cn := str(c.cname()) if c != null and c.has_method("cname") else ""
	var theirs := p == AI
	if p == ME and _puzzle.is_empty() and c != null and c.has_method("frame"):
		# What you did this duel, for your goals (Goals.after_duel).
		match str(ev["type"]):
			"special":
				if c.frame() in ["fusion", "synchro", "xyz", "ritual"]:
					_tally["extra"] = int(_tally.get("extra", 0)) + 1
				elif c.level() >= 5:
					_tally["tribute"] = int(_tally.get("tribute", 0)) + 1
			"summon":
				if c.level() >= 5:
					_tally["tribute"] = int(_tally.get("tribute", 0)) + 1
			"trap":
				_tally["trap"] = int(_tally.get("trap", 0)) + 1
			"attack":
				if ev.get("target") == null:
					_tally["direct"] = int(_tally.get("direct", 0)) + 1
	# Every line goes in the card log; what the other side does also shows as a line on screen.
	var line: Array = []
	match str(ev["type"]):
		"destiny":
			line = ["★", Loc.t("Destiny Draw: chose the card they drew") if theirs else Loc.t("Destiny Draw: you chose your card")]
		"summon":
			line = ["▲", Loc.t("Summoned %s  (%d ATK)") % [cn, int(c.atk())]]
		"set":
			line = ["▣", Loc.t("Set a monster face-down")]
		"set_st":
			line = ["▣", Loc.t("Set a card face-down")]
		"activate":
			line = ["✦", Loc.t("Activated %s") % cn]
		"trap":
			line = ["!", Loc.t("Trap: %s") % cn]
		"special":
			line = ["★", Loc.t("Special Summoned %s") % cn]
		"flip":
			line = ["↻", Loc.t("Flipped %s face-up") % cn]
		"attack":
			var tg = ev.get("target")
			if tg == null:
				line = ["⚔", Loc.t("%s attacks you directly") % cn if theirs else Loc.t("%s attacks directly") % cn]
			elif theirs:
				line = ["⚔", Loc.t("%s attacks %s") % [cn, str(tg.cname()) if tg.face_up else Loc.t("your face-down monster")]]
			else:
				line = ["⚔", Loc.t("%s attacks %s") % [cn, str(tg.cname()) if tg.face_up else Loc.t("a face-down monster")]]
		"destroy":
			if c != null and cn != "":
				if c.owner == ME:
					hud.feed(AI, "✕", Loc.t("Your %s was destroyed") % cn)
				else:
					hud.log_line(ME, "✕", Loc.t("%s was destroyed") % cn)
		"effect":
			if cn != "":
				line = ["✦", Loc.t("Effect: %s") % cn]
	if not line.is_empty():
		if theirs:
			hud.feed(p, str(line[0]), str(line[1]))
		else:
			hud.log_line(p, str(line[0]), str(line[1]))


func _update_counts() -> void:
	board.sync_holos(state)
	if not _tag.is_empty() and ocg != null:
		for tp in 2:
			var wc: Array = ocg.d.seat_counts(tp, 1 - int(ocg.d.seat[tp]))
			hud.tag_chip_counts(tp, int(wc[1]), int(wc[0]))
	for p in 2:
		var ps := state.players[p]
		hud.set_counts(p, ps.deck.size(), ps.hand.size(), ps.gy.size(), ps.banished.size())
		hud.piles[p] = [ps.gy, ps.banished]
		# (what a card effect makes them keep revealed: their hand, their Set cards)
		var shown: Array = []
		for c in ps.hand + ps.field + ps.spells:
			if c != null and c.tags.has("public") and (not c.face_up or ps.hand.has(c)):
				shown.append(c)
		if p == AI and not shown.is_empty() and (hud.revealed[p] as Array).is_empty():
			hud.feed(AI, "✦", Loc.t("Their cards are revealed. Click their Graveyard to look at them."))
		if "--ocg-log" in OS.get_cmdline_user_args() and shown.size() != (hud.revealed[p] as Array).size():
			print("REVEALED p", p, " ", shown.map(func(c): return c.cname()))
		hud.revealed[p] = shown
		hud.set_destiny(p, 0 if not (state.destiny and state.destiny_who[p]) else (2 if state.destiny_used[p] else 1))
		board.set_gy_count(p, ps.gy.size())


# ------------------------------------------------------------------ player input

var _flow := false   # true while a chain / target prompt is running


func _my_turn() -> bool:
	if _flow:
		return false
	return ocg.active() and not hud.overlay_visible()


func _refresh() -> void:
	ocg.refresh()


func _clear_glows() -> void:
	board.clear_picks()
	for p in 2:
		for m in state.players[p].monsters():
			var c := board.card_for(m)
			if c:
				c.set_glow(false)


func _on_phase_button(action: String) -> void:
	ocg.on_phase_button(action)


## Whether a hand card can be dragged onto the table right now (see OcgTable.drop_plan).
func _drop_plan(inst) -> Dictionary:
	return ocg.drop_plan(inst)


## A card leaves your hand to be played: the table is told where it was on the screen, so its
## flight starts from there.
func _leave_hand(inst) -> void:
	var at: Vector2 = hud.hand_card_center(inst)
	if at.x >= 0.0:
		board.fly_from = at
		board.fly_at = Time.get_ticks_msec()
	hud.remove_hand_card(inst)


func _on_hand_drag(inst, on: bool) -> void:
	ocg.on_hand_drag(inst, on)


## A hand card let go over the table. True when it lands on a zone that takes it.
func _on_hand_drop(inst, at: Vector2) -> bool:
	if not _my_turn() or mode != "":
		return false
	return ocg.on_hand_drop(inst, at)


## Your own deck: the things you would reach for it to do.
func _on_deck_clicked() -> void:
	if _finished or hud.overlay_visible():
		return
	if hud.actions_visible() and _menu_card == null and _deck_menu:
		hud.hide_actions()
		_deck_menu = false
		return
	_cancel_mode()
	_menu_card = null
	_deck_menu = true
	var deck_opts := [["piles", "Graveyards", true], ["pause", "Duel menu", true], ["surrender", "Surrender", true]]
	if not ocg.pile_effects().is_empty():
		# A card in your Graveyard can use its effect from there (Destiny HERO - Malicious).
		deck_opts.push_front(["gyfx", "Effect from the Graveyard", true])
	hud.show_actions(board.camera.unproject_position(board.deck_pos(ME)) + Vector2(-420, -60), deck_opts)


var _deck_menu := false
var _closed_card = null          # the card whose menu this very tap just closed
var _closed_at := 0


func _input(event: InputEvent) -> void:
	if _outro_on and not _outro_skip and event.is_pressed() and not event.is_echo() \
			and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		_outro_skip = true      # (any key or button: straight to the results)
		get_viewport().set_input_as_handled()
		return
	if ocg != null and not _finished and not hud.overlay_visible() and ocg.on_input(event):
		get_viewport().set_input_as_handled()


func _on_hand_card_pressed(inst, at: Vector2) -> void:
	ocg.on_hand_card_pressed(inst, at)


func _on_action(action: String) -> void:
	if action.begins_with("phase:"):
		hud.hide_actions()
		_on_phase_button(action.trim_prefix("phase:"))
		return
	if action == "gyfx":
		_deck_menu = false
		ocg.on_pile_effects()
		return
	if ocg.on_action(action):
		return
	_deck_menu = false
	match action:
		"surrender":
			var sure := await hud.ask_choice(Loc.t("Surrender this duel?"), [Loc.t("Keep dueling"), Loc.t("Surrender")])
			if sure == 1:
				_on_pause_action("surrender")
		"piles":
			hud.show_piles(ME)
		"pause":
			_on_pause_action("open")


func _on_board_card_clicked(card: Card3D) -> void:
	ocg.on_board_card_clicked(card)


## Speed World 2: pick which of its effects to pay for.
func _on_speed_pressed() -> void:
	ocg.on_speed_pressed()


func _on_extra_pressed() -> void:
	ocg.on_extra_pressed()




func _on_extra_chosen(inst) -> void:
	ocg.on_extra_chosen(inst)


## Their side of the field tapped while an attack is aimed, or the Confirm button of a pick on the table.
func _on_direct_attack() -> void:
	if mode == "attack":
		ocg.on_direct()
	else:
		ocg.on_prompt_button()


func _cancel_mode() -> void:
	if ocg != null and ocg.cancel():
		return
	board.stop_aim()
	board.show_direct_target(false)
	mode = ""
	hud.hide_prompt()
	hud.hide_actions()
	_refresh()


func _on_board_card_hovered(card: Card3D, inside: bool) -> void:
	if mode == "attack" and card.inst != null and state.players[AI].field.has(card.inst):
		board.set_aim_target(card if inside else null)
	if not inside or card.inst == null:
		if not inside:
			board.clear_equip_links()
		return
	var inst = card.inst
	board.show_equip_links(DuelBoard.equip_pairs(state, inst))
	# Anything of theirs that is face-down (monsters, Set Spells and Traps) or in their hand stays secret.
	var theirs: bool = state.players[AI].field.has(inst) or state.players[AI].spells.has(inst) or state.players[AI].field_spell == inst
	var hidden: bool = ((theirs and not inst.face_up) or state.players[AI].hand.has(inst)) and not inst.tags.has("public")
	hud.inspect(inst, hidden)


var _end_armed := 0.0
var _btn_watch := 0.0


## A safety net: when something finished while the screen was busy (an attack and its replies)
## and nothing redrew the phase buttons, End turn stayed grey until a right-click. If it is your
## turn, nothing is in progress and the buttons are off, they are put right.
func _process(delta: float) -> void:
	_tick_hold(delta)
	if not _replay.is_empty():
		_replay_tick()
	_btn_watch -= delta
	if _btn_watch > 0.0:
		return
	_btn_watch = 0.3
	if _my_turn() and mode == "" and not _finished and hud.end_button_off() \
			and state.phase in [DuelState.Phase.MAIN1, DuelState.Phase.BATTLE, DuelState.Phase.MAIN2]:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_L and not _finished:
		hud.show_log()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and _my_turn():
		if Pad.b(event) == JOY_BUTTON_X:
			_on_phase_button("battle")
			get_viewport().set_input_as_handled()
			return
		if Pad.b(event) == JOY_BUTTON_Y:
			# Twice, so a slip of the thumb does not end your turn.
			var now := Time.get_ticks_msec() / 1000.0
			if now - _end_armed < 1.4:
				_on_phase_button("end")
			else:
				_end_armed = now
				Router.toast(Loc.t("Press %s again to end your turn") % Pad.g("Y"))
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_pause"):
		if mode != "" or hud.actions_visible():
			_cancel_mode()
		elif not hud.overlay_visible() and not _finished:
			hud.show_pause()
		elif hud.overlay_visible() and not _finished:
			hud.hide_overlay()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if mode != "" or hud.actions_visible() or busy or not _my_turn() or hud.overlay_visible() or _finished:
			_cancel_mode()
			if hud.actions_visible():
				hud.hide_actions()
				_menu_card = null
		else:
			# Right-click on the table: the phase moves open right where the pointer is.
			_open_phase_menu(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not hud.actions_visible():
		# (0.99.0) A finger held on the table opens the same phase moves (phones have no right-click).
		_hold_at = event.position if event.pressed else Vector2.INF
		_hold_t = 0.0
	elif event is InputEventMouseMotion and _hold_at != Vector2.INF and event.position.distance_to(_hold_at) > 26.0:
		_hold_at = Vector2.INF
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and hud.actions_visible():
		# A tap anywhere else puts the card's menu away. Cards on the table still get the tap.
		_closed_card = _menu_card
		_closed_at = Time.get_ticks_msec()
		hud.hide_actions()
		_menu_card = null
		_deck_menu = false


var _hold_at := Vector2.INF
var _hold_t := 0.0


## The phase moves, as one small menu where the pointer (or finger) is.
func _open_phase_menu(at: Vector2) -> void:
	var opts := []
	var rq: Dictionary = ocg.req
	if int(rq.get("t", 0)) == 10:
		opts.append(["phase:battle", Loc.t("Main Phase 2"), int(rq.get("to_m2", 0)) != 0, "cards", Loc.t("Back to playing cards")])
	elif state.phase == DuelState.Phase.MAIN1:
		opts.append(["phase:battle", Loc.t("Battle Phase"), int(rq.get("to_bp", 0)) != 0, "swords", Loc.t("Attack with your monsters")])
	opts.append(["phase:end", Loc.t("End turn"), int(rq.get("to_ep", 0)) != 0, "turn_end", Loc.t("Your opponent plays next")])
	_menu_card = null
	hud.show_phase_menu(at, opts)


## Called every frame: a still finger on the table for half a second opens the phase moves.
func _tick_hold(delta: float) -> void:
	if _hold_at == Vector2.INF:
		return
	_hold_t += delta
	if _hold_t < 0.55:
		return
	var at := _hold_at
	_hold_at = Vector2.INF
	if mode != "" or hud.actions_visible() or busy or not _my_turn() or hud.overlay_visible() or _finished or ocg == null:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	_open_phase_menu(at)


func _on_pause_action(action: String) -> void:
	match action:
		"open":
			if not _finished and not hud.overlay_visible():
				_cancel_mode()
				hud.show_pause()
		"resume":
			hud.hide_overlay()
			_refresh()
		"settings":
			SettingsPanel.open(hud)
		"surrender":
			hud.hide_overlay()
			_surrendered = true
			state.winner = AI
			state.win_reason = "You surrendered."
			if net != null and not net.host:
				net.surrender()
			_turn_finished.emit()
			if state.current == AI or busy:
				_finish()
		"report_play":
			hud.hide_overlay()
			var where := PlayReport.write(self)
			hud.set_coach(Loc.t("Saved. Send this file: %s") % where if where != "" else Loc.t("The report could not be saved."))
			get_tree().create_timer(6.0).timeout.connect(func(): hud.set_coach(""))
		"admin_win", "admin_lose":
			hud.hide_overlay()
			state.winner = ME if action == "admin_win" else AI
			state.win_reason = "Ended from the admin menu."
			_turn_finished.emit()
			if state.current == AI or busy:
				_finish()
		"net_again":
			if net != null and net.gone == "":
				net.again()
				_net_result_update()
		"net_side":
			if net != null:
				var sw := SideSwap.new()
				var dk: Dictionary = net.deck
				sw.use_lists(dk["main"], dk["side"])
				hud.add_child(sw)
				sw.done.connect(func():
					net.again()
					_net_result_update())
		"net_leave":
			if net != null:
				if not _finished:
					_on_pause_action("surrender")
				net.leave()
			Router.menu_open = "online"
			Router.go(Router.MAIN_MENU)
		"rematch":
			if Router.duel_config.has("gauntlet"):
				# Start the whole run again from the first duelist.
				var rg: Dictionary = Router.duel_config["gauntlet"]
				var order: Array = rg.get("all", []).duplicate()
				Router.duel_config["opponent"] = order.pop_front()
				Router.duel_config.erase("opponent_coat")
				rg["left"] = order
				rg["stage"] = 1
				Router.duel_config.erase("my_lp")
			if Router.duel_config.get("match", false):
				_restore_match_deck()
				Router.match_state = {"wins": [0, 0], "game": 1, "last_loser": -1,
					"orig": {"main": Collection.main.duplicate(), "side": Collection.side.duplicate()}}
			Router.go(Router.DUEL)
		"next_game":
			Router.go(Router.DUEL)
		"gauntlet_next":
			var gc: Dictionary = Router.duel_config
			var gg: Dictionary = gc["gauntlet"]
			var rest: Array = gg["left"]
			if rest.is_empty() and gg.get("endless", false):
				# Survival: draw the next opponent from everyone, and they get tougher as you go.
				for k in Characters.ORDER:
					if str(k) != str(gc.get("opponent", "")) and CardData.has_deck(str(Characters.DATA[k].get("deck", ""))):
						rest.append(str(k))
				rest.shuffle()
				gc["difficulty"] = clampi(1 + int(gg.get("stage", 1)) / 3, 1, 3)
			if rest.is_empty():
				return
			gc["opponent"] = rest.pop_front()
			gc.erase("opponent_deck")
			gc["my_lp"] = maxi(1000, state.players[ME].lp)
			gg["stage"] = int(gg.get("stage", 1)) + 1
			gc["field"] = "auto"
			Router.go(Router.DUEL)
		"side_deck":
			var sw := SideSwap.new()
			hud.add_child(sw)
			sw.done.connect(func(): Router.go(Router.DUEL))
		"select":
			_restore_match_deck()
			Router.menu_open = "select"
			Router.go(Router.MAIN_MENU)
		"story_continue":
			Router.story_result = "won" if _won else "lost"
			Router.go(Router.duel_config.get("return_to", Router.STORY))
		"menu":
			if net != null:
				_on_pause_action("net_leave")
				return
			_restore_match_deck()
			if not _replay.is_empty():
				Router.menu_open = "replays"
			Router.go(Router.MAIN_MENU)
		"watch_replay":
			# The duel that just ended, from its file.
			var wd := Replays.read(Replays.last_saved)
			if wd.is_empty():
				Router.toast(Loc.t("That replay could not be opened."))
			else:
				_restore_match_deck()
				Router.duel_config = Replays.config_for(wd)
				Router.go(Router.DUEL)
		"replay_again":
			Router.go(Router.DUEL)
		"replay_back":
			Router.menu_open = "replays"
			Router.go(Router.MAIN_MENU)
		"decks":
			# Lost a duel the story needs: straight to your decks. The story waits at this duel.
			_restore_match_deck()
			Router.menu_open = "decks"
			Router.go(Router.MAIN_MENU)


## Side Deck swaps only last for the Match: put the deck back the way it was built.
func _restore_match_deck() -> void:
	var ms: Dictionary = Router.match_state
	if ms.has("orig"):
		Collection.main = (ms["orig"]["main"] as Array).duplicate()
		Collection.side = (ms["orig"]["side"] as Array).duplicate()
		Collection.save()
	Router.match_state = {}


# ------------------------------------------------------------------ AI


func _ai_wait(sec: float) -> void:
	await get_tree().create_timer(Settings.t(sec)).timeout


func _exit_tree() -> void:
	if not _replay.is_empty():
		Engine.time_scale = 1.0
		Voices.muted = false
	Voices.hush(true)
	Settings.pace = 1.0
	Sfx.boost_db = 0.0
	Music.set_boost(0.0)
	if Engine.time_scale < 1.0:
		Engine.time_scale = 1.0
	if board and board.turbo:
		Sfx.ambience_pitch(1.0)
		Sfx.ambience("")


var _fx_card = null        # the card whose effect was just activated (CardFx)
var _fx_ms := 0             # when it was activated
var _attack_card = null     # the monster whose attack is in the air (Magic Cylinder, Mirror Force answer it)
var _attack_ms := 0
var _attack_target = null   # ...what it is attacking (null: the duelist), and who sent it
var _attack_p := 0
var _summoned_card = null   # the monster that just hit the table (Bottomless Trap Hole, Torrential answer it)
var _summoned_ms := 0
var _fate := [-1, -1]       # the turn whose own draw is "the draw everything rides on" for each duelist (-1: none)
var _fated := [false, false]      # ...which each of them gets once a duel


## Is this duelist's coming draw the one everything rides on? Asked as their turn begins: 2000 Life
## Points or fewer, a card in hand at most, and either nothing of theirs on the field or a monster
## across the table strong enough to end it.
func _fate_draw(p: int) -> bool:
	if _autoplay or board.turbo or board.track != null or _fated[p] or state.turn <= 2 or not _puzzle.is_empty():
		return false
	var me = state.players[p]
	if int(me.lp) > 2000 or me.hand.size() > 1 or me.deck.is_empty():
		return false
	var mine := 0
	for m in me.field:
		if m != null and m.is_monster():
			mine += 1
	var worst := 0
	for m in state.players[1 - p].field:
		if m != null and m.is_monster() and m.face_up:
			worst = maxi(worst, int(m.atk()))
	return mine == 0 or worst >= int(me.lp)
var _hit := {}              # the last battle: {"a": attacker, "t": target, "a_at", "t_at", "until"} (how a card it destroys goes)


## The wait on a big monster's entrance (SummonShow), and what goes with it on the table: a boss
## gets the black bars and shakes the table as it lands, and for every one the light of its
## entrance comes down onto the zone it is about to stand on, so the two are one moment.
func _ace_arrives(p: int, card: Dictionary, zone: int) -> void:
	var boss := SummonShow.is_boss(card)
	var hold := SummonShow.hold_for(card)
	if boss and not _autoplay:
		ScreenFx.letterbox(hud, hold + 0.1)
		get_tree().create_timer(0.62).timeout.connect(func(): board.shake(0.7))
		get_tree().create_timer(0.86).timeout.connect(func(): board.shake(0.45))
		Pad.rumble(0.5, 0.7, 0.5)
	await get_tree().create_timer(Settings.t(hold - 0.3)).timeout
	if not _autoplay:
		var cols := SummonShow.colors_of(card)
		board.ace_lands(p, zone, cols[0], cols[1], boss)
	await get_tree().create_timer(Settings.t(0.3)).timeout


## What took this card down, for how it goes (board.anim_destroy): the monster it just fought, or
## the card whose effect is resolving. Empty when nothing is known: it breaks the plain way.
func _destroyed_by(gone) -> Dictionary:
	if gone == null or _autoplay:
		return {}
	var now := Time.get_ticks_msec()
	if not _hit.is_empty() and now < int(_hit["until"]) and (gone == _hit["t"] or gone == _hit["a"]):
		var other = _hit["a"] if gone == _hit["t"] else _hit["t"]
		return {"kind": "battle", "from": _hit["a_at"] if gone == _hit["t"] else _hit["t_at"], "attr": ElementFx.attr_of(other)}
	if _fx_card != null and _fx_card != gone and now - _fx_ms < 6000:
		var d: Dictionary = _fx_card.data
		var k := str(d.get("kind", "monster"))
		return {"kind": "effect", "from": _fx_at, "attr": ElementFx.attr_of(_fx_card) if k == "monster" else "", "st": k if k != "monster" else ""}
	return {}
var _fx_kind := ""
var _spill_at := Vector3.INF      # where the last clash between two monsters landed
var _spill_until := 0
var _fx_p := 0
var _fx_at := Vector3.ZERO


## A Spell or Trap was just activated: its own signature look if it has one, and the emblem
## and flourish of what kind of card it is.
func _card_look(p: int, card, label: String) -> void:
	if card == null or board == null:
		return
	var atk_at := Vector3.INF
	if _attack_card != null and Time.get_ticks_msec() - _attack_ms < 12000:
		var ac3 := board.card_for(_attack_card)
		if ac3 != null and is_instance_valid(ac3):
			atk_at = ac3.get_meta("home", ac3.transform).origin
	var sum_at := Vector3.INF
	if _summoned_card != null and Time.get_ticks_msec() - _summoned_ms < 12000:
		var sc3 := board.card_for(_summoned_card)
		if sc3 != null and is_instance_valid(sc3):
			sum_at = sc3.get_meta("home", sc3.transform).origin
	# (whose monster in the fight is the one who played this card's own: Honest opens its wings on that one)
	var mine_at := Vector3.INF
	if atk_at != Vector3.INF:
		if _attack_p == p:
			mine_at = atk_at
		elif _attack_target != null:
			var tg3 := board.card_for(_attack_target)
			if tg3 != null and is_instance_valid(tg3):
				mine_at = tg3.position
	var sig := StrikeFx.card(board, str(card.data.get("name", "")), p, {"attacker": atk_at, "summoned": sum_at, "mine": mine_at})
	var k := CardFx.kind(card, label)
	_fx_card = card
	_fx_kind = k
	_fx_ms = Time.get_ticks_msec()
	_fx_p = p
	_fx_at = board.chain_spot(card, p)
	if not _autoplay:
		CardFx.play(board, _fx_at, k, 1.25, sig)

# Card plan part 2: where it stands and how a build is made

Branch `main` (ocgcore was merged in 0.50.0). Card plan part 2 is done: build 1 shipped as 0.46.0, builds 2 to 5 shipped together as **0.51.0**.

## Done
- Build 1 shipped as **0.46.0**: Amazoness + Dark Scorpion, Crystal Beast, Vampire, Morphtronic, Scrap, Chronomaly. 214 new cards, 2,704 total.

## Builds 2 to 5 (all shipped together in 0.51.0; kept for the record)
- **Build 2 (0.47.0):** Guardian (the weapon Guardians and Gate Guardian only, about 35, sorted by hand because set code "Guardian" is a name grab bag), Alien, Volcanic, X-Saber, Gimmick Puppet, Battlin' Boxer.
  First add the mechanic: in Heartland and at the Academy **one ordinary duelist carries up to three family decks and plays a different one each day**. No new characters. Heartland has no free duelist left, so Gimmick Puppet and Battlin' Boxer need this.
- **Build 3 (0.48.0):** Exodia + Gadget + Batteryman, Koa'ki Meiru, Arcana Force, Ice Barrier, Ninja.
- **Build 4 (0.49.0):** Kuriboh + Magnet Warrior + Harpie, Cloudian + Fossil + Venom, Naturia, T.G., Fire Fist.
- **Build 5 (0.49.5 or similar, not 0.50.0):** Dark Magician, Blue-Eyes, Red-Eyes, Armed Dragon and the LV monsters, Nordic, Bujin.
- Famous-name families (Kuriboh, Magnet Warrior, Harpie, Dark Magician, Blue-Eyes, Red-Eyes, Armed Dragon/LV) go in as **packs and a shop deck only**. Duelists' own decks stay unchanged.

## Rules that always apply
- Never skip a card or change its effect because an engine piece is missing: build the piece. Only skip Links, Pendulums and cards from animes not planned. Full families.
- No new street duelists: an ordinary NPC of the family's era gets the deck. Theme decks open with their era. Every card must be obtainable.
- Reports: casual direct English, no em dashes, cards added and the new total, honest about what was not checked.
- No deleting on Raul's Mac. Replace the app in place, exe + dll into the Windows folder.

## One family, step by step
1. Scan: `tools/dev/scan.sh <key> <hex set codes> '<name regex>' [-t]` (set codes: probe/CardScripts/archetype_setcode_constants.lua). Extra adds/drops in `/tmp/fam_extra_<key>.json` as `{"add":[...],"drop":[...]}`.
2. Spanish card text: `tools/dev/cardes/<key>.py` with `ES = {...}`, then `python3 merge.py <key>.py`.
3. Family: `tools/dev/families/mk.py` `make(spec, strings)` (see chronomaly.json for a spec). Deck must be exactly 40.
4. `tools/cards.sh` (ids, engine data, script refs, card check, hand-made positions).
5. Sweep: `godot --headless res://tests/ocg_sweep.tscn -- 80 1 /tmp/sweep_<key>.txt <key>`. Every "NO POSITION YET" card gets an entry in `tests/card_positions.json`.

## One build
1. All families as above, then `godot --headless res://tests/ocg_sim.tscn -- all x 20 1` (about 6 minutes, run in the background), `tools/dev/parse.sh`, the classic test runner, and one on-screen duel per new deck with `tools/dev/scr.sh`.
2. Bump `project.godot` and `export_presets.cfg`, README section on top, commit, `tools/dev/ship.sh <version> ocgcore`.
3. Send both zips, copy them to `Old builds/Crossroads-latest*.zip` on the Mac, unzip. **Never copy over the app in place:** once macOS has run an app, overwriting its files makes it die at launch with "Code Signature Invalid" (this happened with 0.47.0). Instead `mv` the old app into `_to_delete/` under a new name, then `cp -Rp` the freshly unzipped app into the Mac folder, and `diff -rq` the two. Exe + dll to the Windows folder.
4. Mark the rows Shipped in the part 2 plan doc and add an entry to the migration plan doc.

The copies here were saved from /tmp and /home/claude/work so they survive a restart; the working copies still live there.

## Before build 2: competitive character decks (waiting for Raul's go)
Plan doc "Crossroads: competitive character decks" (https://claude.ai/artifact/U6hs873oskdBTZRj1x1Wxy). All 24 character decks rebuilt, 403 new cards (2,704 to 3,107), one build, 0.47.0, before build 2 of the card plan.
The lists are in `tools/dev/character_decks/decks.py` (checked by `check.py` there against the card database: names, no Links or Pendulums, 40 cards, at most 3 copies). They go into `SignatureDecks.TUNE` "main" and "extra". Borrowed (plain) versions stay as they are.
Not built yet. Do not start until Raul says go. His answers to the three questions at the bottom of the doc decide: gods out or one copy, Vector with Numeron or not, one build or two.

## 0.47.0 shipped: competitive character decks (done)
402 new cards, 3,106 total. Lists in `tools/dev/character_decks/decks.py` and `SignatureDecks.TUNE`.
- Six decks have a second list the CPU plays (`cpu_main`/`cpu_extra` or `cpu_swap` in TUNE; `SignatureDecks.cpu` is set while the opponent's deck is dealt). The player always gets the real list.
- When a family from the card plan is added later and some of its cards are already in `CardPool.ADDED` (Harpie, Dark Magician, Blue-Eyes, Red-Eyes, Armed Dragon, Blackwing and others), take them out of ADDED so they are not listed twice.
- Benchmark tools used: `DUEL_LOG=1` on ocg_sim, `-- deck all`, and 20 duels against deck_monarchs and deck_amazoness per character.
- Next: build 2 of the card plan (see above). Version numbers move up by one: build 2 is 0.48.0.

## Batch after 0.47.0 (Raul, Nov 18): engine-only, duel interactions, intro. Ships as 0.50.0, merged into main.
Raul's words: old engine out, merge ocgcore into main as the default; fresh look at the duel INTERACTIONS (not the look: duelist panels, names, LP stay); intro hitch. New card families wait until this is done. One batch, report at the end.

Done so far:
- Intro: bands + duelist portraits prepared in the dark (`_prepare_bands`), worlds freed one at a time (`_take_down`) in scripts/menu/first_start.gd.
- Classic rules can no longer run: Settings switch, Free Duel fallback and `--classic` are gone; without the engine a duel refuses to start. The classic rules CODE (effect_runner, spell_rules, duel_ai, card_effects, card_exact, most of duel_state, tests) is still in the repo as dead code; many menus still call SpellRules/CardExact for "does this card work". Deleting it is a separate careful job.

Duel interaction plan (engine path lives in scripts/ocg/ocg_table.gd; HUD in scripts/duel/duel_hud.gd; board in duel_board.gd):
1. Action menu on a tapped card: animated pop-in, icons, hover (hud.show_actions).
2. One panel to pick several cards (Tributes, Synchro/Xyz materials, sums): toggle cards, counter, Confirm. On the field when every candidate is on the field.
3. Choose the zone: drop a dragged card on the zone you want; from the menu, free zones glow and you click one (engine message 18).
4. Attack by dragging from your monster to the target with an arrow; drop on the opponent for a direct attack. Click flow stays.
5. Animations for summon, set, special summon, attack, direct attack.
6. Remove the stale note "Not in this game yet: this card plays with its ATK and DEF only." (duel_hud.gd ~1066, 1102).
Dev tools: `/tmp/shot.sh <name> <seconds> args` takes a screenshot of a duel (xvfb + opengl3); `--ux=menu|pick|choice` opens one interaction (OcgTable._ux_demo).

### Where that batch ended (0.50.0)

Shipped as 0.50.0 and merged into `main` (the default branch from now on; `ocgcore` is the same commit).

How the duel is played now (all in scripts/ocg/ocg_table.gd unless said otherwise):
- `acts[uid]` entries are `[word, answer, kind, second line, can attack directly]`. Kinds: summon, tribute, special, mset, sset, act, repos, flipsummon, attack. `_menu_for(card, only)` builds the menu; hud.show_actions takes `[id, word, enabled, kind, second line]`.
- `want` = what the player already said before the engine asks: `zone` (a hand card dropped on a zone), `target` / `direct` (an aimed attack), `attacker` (an attack dragged out of Main Phase 1). `_ask_place`, `_ask_cards` and message 13 (desc 31, "attack directly?") read it.
- `aim` = an attack being aimed (`_aim_start`, `_aim_go`, `on_input` for the drag). Nothing is sent to the engine until the target is chosen.
- Picks: `hud.ask_cards()` (scripts/duel/card_picker.gd, class CardPicker) for anything not on the table; `_pick_on_board`, `_pick_many_on_board`, `_pick_live_on_board` when every candidate is on the field. Message 26 (materials one at a time) is "live": the box or the markers stay up between the engine's steps (`_live`, `_live_end`).
- Zones: `board.show_zone_picks(zones, word)`, `board.zone_at(screen, zones)`; zone = [player, location, sequence].
- Engine events: a Tribute for a Normal Summon carries RELEASE + SUMMON + MATERIAL. ocg_duel.gd sends it as "tribute" (not "material"), and the loop clears `s._materials` at every free moment (messages 10 / 11). Before, such cards floated over the table for the whole turn.

Dev tools:
- `tools/dev/shot.sh <name> <game seconds> args` : a screenshot of a duel (software rendering is about 4x slower than the clock; never run two at once, and take a snapshot of the scripts first if you keep editing).
- `--ux=menu|menu2|pick|pick1|choice|pos|drag|zone|aim|many|tsummon|tsummon2` opens one interaction (OcgTable._ux_demo). Puzzles are the quick way to a board with monsters: `--puzzle=tribute --ux=aim`, `--puzzle=mage --ux=aim` (direct attack), `--puzzle=tribute --ux=tsummon2` (a whole Tribute Summon).
- `tools/dev/ht.sh <name> <deck> <opp deck>` : a headless duel where the boxes, the picks on the table and the zones are answered at random (`--human-test --human-board`). It finds script errors in the interaction code.
- `--lay=<json file>` puts cards in place at the start of a normal duel (see duel_scene.gd `_start`).

Still open:
- The classic rules files are dead weight but not deleted: duel_state.gd is the base of the table's view model (OcgMirror) and has 500+ calls into effect_runner / spell_rules; collection.gd, card_data.gd, signature_decks.gd and deck_builder.gd read CardExact / SpellRules.FX / CardEffects for card facts. Plan for a later cleanup: move the few facts the menus need (spell kind, "is this card in the game") to CardPool / card data, cut DuelState down to the fields and helpers the table reads, then delete effect_runner.gd, spell_rules.gd, duel_ai.gd, card_effects.gd, card_exact.gd and the classic tests in tests/test_runner.gd.
- Controller support for aiming an attack and for choosing a zone.
- Intro fix and every animation: not seen on a real GPU yet.
- Card plan part 2, builds 2 to 5 (Raul will switch to Opus 5.5 medium for those). Next card build is 0.51.0.

### After 0.50.0: 0.50.1 and 0.50.2 (same day), and the parked cleanup

Raul played 0.50.0 and sent fixes one after another; they shipped as 0.50.1 and 0.50.2 (see the README). main is at 0.50.2.

**The old-rules cleanup is PARKED on purpose. Raul said: do not continue it until he says so.** Its first step is on the branch `cleanup-old-rules` (pushed), cut from the 0.50.0 commit:
- `scripts/core/card_facts.gd` (class CardFacts) holds the few facts menus still read (Spell/Trap kind, Field Spell boosts, which of the game's own cards work, Speed Spell costs) and every outside caller of SpellRules / CardExact / CardEffects / DuelAI / EffectRunner uses it instead. Nothing is deleted yet.
- `tests/facts_gen.gd` made the tables and a baseline of every answer for all 14,339 known cards and every deck (`tools/dev/facts/base.json`); `tests/facts_check.gd` + `tools/dev/facts/cmp.sh` compare the new code against it ("FACTS SAME" when identical). It was identical.
- Left to do when he says go: rebase that branch on main (0.50.1 / 0.50.2 touched ocg_table.gd, duel_hud.gd, duel_scene.gd), cut `duel_state.gd` down to what the table reads (OcgMirror extends it; it has 500+ calls into the old files), delete effect_runner.gd, spell_rules.gd, duel_ai.gd, card_effects.gd, card_effects_auto.gd, card_exact.gd and the classic tests in tests/test_runner.gd, then: parse, cmp.sh, tools/cards.sh, the 1,260-duel sim, ht.sh duels.

Things learned on the way:
- The loading card (scripts/ui/load_card.gd) must `remove_child` its old labels before adding new ones with the same names.
- A forced chain question (message 16, forced = 1) can list mandatory steps together with optional Set cards. The table answers with the first entry that is mandatory-looking (mode != 0, or face-up on the field) and never shows a box for it.
- `Router.toast` holds messages while a place is loading.
- Software rendering here is about 4x slower than the clock: screenshot time limits must allow for it (tools/dev/shot.sh does).

## 0.51.0 shipped: card plan part 2, builds 2 to 5 in one build (done)
763 new cards, 3,869 total. 22 families (29 sub-families), each with pack, theme deck and duelist; see the README table.
- Build scripts: `tools/dev/families/b2.py` .. `b5.py` (specs + Spanish UI strings, run with `python3 bN.py [key]`), scans in `fam_specs.txt` + `extra/`, Spanish card text in `tools/dev/cardes/<key>.py` (+ `extra3.py`, `extra4.py` for the five helper cards).
- **Rotation mechanic** (`RoamData.district` / `deck_today`, `add_family.py` npc `rotate: true`): a world duel may carry `"decks"` (max 3) and `"intros"`; the deck of the day comes from the real date. Used by ac_beach, ac_ghost, night_heartland, hl_boy (3 decks), hl_jeweler, hl_girl.
- Cards that moved into families were taken out of `CardPool.ADDED` (`/tmp/dedup_added.py` logic: any ADDED name that is in a family). Cross-family duplicates kept in the first family (Chronicle Sorceress/Magician, Strength in Unity, Destined Rivals, Red-Eyes Dark Dragoon in Dark Magician; Winged Kuriboh LVs, Magnet Circle LV2, Multiplying Kuriboh!, Magikuriboh in Kuriboh). Cards already in older families were dropped from the new ones.
- Before shipping a family, list the cards its texts name that the game lacks (tokens aside) and add them: that is how The Claw of Hermos, Rise of the Snake Deity, Shining Sarcophagus, White Veil and Fairy Tale Prologue came in.
- `native/custom/c39163598.lua`: fixed copy of Planet Pollutant Virus (official script errors on a deleted effect). `native/custom/c43582229.lua`: Freezing Chains of the Ice Barrier (immunity condition recursed through set-code effects; seen in deck_ice_barrier vs deck_ninja, sim seed 4901). Files in native/custom override official scripts of the same name.
- Hand-made positions added for 12 cards. Counter Traps with a "reveal from hand" cost need a hand the AI cannot empty first (Snake Deity's Command uses two Venom Boa).
- No card plan is queued after this. Next is whatever Raul asks; the old-rules cleanup stays parked until he says go.

## Card plan part 3
Plan doc: https://claude.ai/artifact/1UfohMDpMZddGeut9ACkXb (project 03dcff0c-47fa-45ee-a7b2-821ed9925a02, node a1da7b6f-7154).
About 975 cards: 21 families (~650) and ~330 single cards, even across the eras, plus deck strength by stars
(Starter 1-2 stars / Standard 3 / Full 4-5; stars pick the deck, stars + Settings.cpu_level pick the play).
Lists: `tools/dev/plan3/plan.json` (families per era and singles per era, all checked missing from the game; Uria and Hamon
belong to the Sacred Beast family, not the singles). Build 1 = 0.52.0 (stars + singles), build 2 = 0.53.0 (families).
Raul's answers (Nov 18): keep the 21 families; stars 1-2 Starter, 3 Standard, 4-5 Full; characters always keep their own deck
(Free Roam, Free Duel); two builds. Mid-build he added: Story gets simpler character decks early, whole decks for the bosses,
and the story difficulty moves it. All of that is build 1. Build 2 is only the families (cards, packs, decks, duelists).

### Build 1 shipped as 0.52.0
- 334 singles in CardPool.ADDED (comment "0.52.0: card plan part 3"). 4,203 cards. Dropped: Raidraptor RUMs and Number 8
  (unplanned archetypes), NEX and the two Neo-Spacians not in the card folder, Uria/Hamon (Sacred Beast family, build 2).
- **Deck versions** (`scripts/core/deck_tiers.gd`): a key "deck_x@starter" / "@standard" asks CardData for that version; it is
  built at deal time from the Full list, so it follows the deck. Standard = no TOP staples (swapped for MID), 3rd copies of its own
  cards cut to 2 (plain Normals / MID fill), no GENERIC_EXTRA. Starter = own Level 4 or lower monsters (2 each, ~14), 1-2 bigger,
  plain Normals that share its Type/Attribute to 18, 6 own Spells/Traps (1 each), BASICS to 40, 3 weakest own extras.
  Prize cards still come from the whole deck (duel_scene passes the base key).
- Who gets which: `DeckTiers.for_duel(deck, who, stars)` in roam_scene, tournament, academy, turbo_ride. Unlocks.SERIES_STARS
  characters, DECKS keys and starter_* decks are always whole. NOTE: the engine's thinking is Settings.cpu_level everywhere; the
  per-duel "difficulty" only picks legend_deck and Destiny Draw, so the deck version is the main thing stars change.
- Story: every story duel has "deck_tier" in story_data; StoryDirector shifts it by Saves.story_difficulty() (Hard +1, Extreme +2).
  The hunter plays deck_shadow (was Yusei's deck).
- Full decks: `tools/dev/tiers/make_tiers.py --write` swapped up to 3 weak generics for era singles in 8 family decks
  (not Exodia or Kuriboh, stall decks).
- ocg_sim: `-L1 -B` makes both sides think in the engine (needed to see deck differences; the plain policy can't use staples).

### Build 2 shipped as 0.53.0
- 19 families (specs in `tools/dev/families/b6.py`, Spanish card text in `tools/dev/cardes/`): legends_king (pack renamed
  "Swords of Legend"), jurrac, darklord, spirit (+ Elemental Lords), union, hero, sacred_beast, cyber (+ Roids), meklord,
  synchron, karakuri, fabled, fortune_lady, gusto, mermail, wind_up, spellbook (+ Charmers), ghostrick, dragon_ruler.
  661 cards, 4,864 total. Dropped: Speedroids, Cyberse, Rokket Synchron, Cybersal Cyclone (unplanned shows); A Legendary Ocean
  (not in the card folder). The Shop Regular has "chats", not "lines", so add_family's rotate step fails on him: done by hand.
- **Volumes** (`Collection`: VOLUME_SIZE 150, volumes(), all_volumes(), shop_packs(), pack_title(), base_key()). The big
  SERIES sets are sold as "Duel Monsters#1".."#9" etc. pool("X#n") is the n-th slice of pool("X") sorted by
  `data/release_order.json` (card id -> Konami database number, made by `tools/dev/release/make_release_order.py` from
  yaml-yugi's aggregate cards.json on GitHub). PACKS still lists the whole sets: the album, album goals and pack covers keep
  using them. Unlocks.pack strips "#n". card_check checks the volumes cover each set exactly once.
- **Multi-open**: Collection.open_packs(key, n) (MULTI 5 -> 4.5x, 10 -> 8.5x the price), PackOpening.counter/last/skip_rest,
  `scripts/menu/pack_summary.gd` for the end screen. Dev: `--open=packmulti`, `packmulti10`, `packmulti10s` (skips to the end).
- Pack shop shelf is inside a ScrollContainer; album set names shrink to fit; Duel Dome solid (collide 0.92) with its sign on
  the rim's front; Kame Game back-left shelf removed for the vending machine.
- To see a prop that only lives on Raul's Mac in a test shot: copy its .glb from the staged uploads into
  `<test assets>/places/<name>.glb` (CityBuilder.own_place) and pass that folder as --assets. Don't commit it.

### Next: card plan parts 4 and 5 (doc aeb9ec09-f61b-428c-a4e7-235e63dc3e90, "Crossroads: card plan parts 4 and 5")
- Build 1 = 0.54.0: Duel Monsters and GX years (~1,390 cards, Konami id < 7734), mostly singles; 6 small group decks with packs
  (D.D., Goblins, Masks, Toys/Puppets, Barrier Statues/Counter Fairies, Frogs/Penguins) + 4 Type decks (Rock, Insect, Zombie,
  Machine); Chrysalis joins hero. Build 2 = 0.55.0: 5D's and ZEXAL years (~1,640), 19 families (table in the doc).
- Missing list: /tmp/missing.json (from yaml-yugi aggregate cards.json minus /tmp/ocg_ids.txt, no Link/Pendulum). Era by
  Konami id: GX starts 6310, 5D's 7734, ZEXAL 9575, Arc-V 11213.

### Build 1 of parts 4-5 shipped as 0.54.0
- Singles live in `data/singles.json` (CardPool.singles(), joined into era pools and added_names). 1,272 names, era by Konami id.
- Groups (`tools/dev/families/b7.py`, lists in `tools/dev/families/groups.py`): dd, goblin, mask, toy (DM), barrier, frog (GX).
- Type decks (`tools/dev/families/typedecks.py`): deck_rock, deck_machina (NOT deck_machine: that key is the old Gear Works
  deck), deck_insect, deck_zombie. add_family.py takes `"no_pack": true` for a theme deck with no family/pack.
- Spanish card text for new cards: official Spanish from yaml-yugi (`tools/dev/cardes/b54_official_es.json`), quoted names
  mapped back to English (es->en name map, then positional match with the English text's quotes). 8 hand-written.
- CardFinder (`scripts/core/card_finder.gd`): album card view lists packs (+ which world shops), theme decks (+ worlds),
  ordinary duelists (npcs + shop_npcs). Album search finds unknown cards from 3 letters (picture stays hidden).
  Dev: `ALBUM_SEARCH="name" ... --menu-open=album`.
- Engine fix (native/ocgcore/processor.cpp, processor_unit.h): ForcedBattle keeps the attacker/target it interrupted and
  restores them; BattleCommand steps 9-13 end the attack if core.attacker is null. Repro was Last Turn in a staged position
  (`SWEEP_ONLY=28566710 ... ocg_sweep.tscn -- 0 1 out added`). When rebuilding native, delete the non-l_*.o objects in every
  build/<target> dir first: build.sh skips objects that exist, and a changed header otherwise leaves stale objects.
- Sweep focus "singles" = data/singles.json only. SWEEP_TRACE=1 prints each staged card to stderr.
- deck_mask was retuned by hand after the sim (5 weak curses out, staple traps in); b7.py still has the first list.

### Build 2 of parts 4-5 shipped as 0.55.0
- 19 families via `tools/dev/families/b8.py` (5D's: worm swarm vylon gishki watt laval ally_justice flamvell reptilianne; ZEXAL:
  evol phantom_beast noble_knight gears inzektor sylvan hazy hieratic artifact heraldic). ZEXAL duelists are new Heartland
  Lounge regulars (MoreRooms.PEOPLE["hl_lounge"], 2 decks each); add_family.py accepts npc: None now.
- Singles for 5D's/ZEXAL years in data/singles.json. Spanish: tools/dev/cardes/b55_official_es.json.
- Bundles: Collection.BUNDLES (18), shop_packs() replaces every family pack with its bundle; family packs stay in PACKS for the
  album, goals and covers. unlock_key() (static) maps a volume to its set and a bundle to its first family. card_check prints
  every shop pack's size and fails a family that is in no bundle or two. A new family must be added to a bundle by hand.
- BIG_PACKS (Type/Element/Beyond/spells/traps) come in volumes of up to BIG_VOLUME (280).
- The tab-3 pack "spellbook" (Sorcerer's Library) is now "spells": its key had collided with the Spellbook family's.
- native/custom/c53334471.lua (Gozen Match): tp nil guard.
- Fixed in 0.55.1: the bridge's Duel never called OCG_DestroyDuel (only Sim did), so every played duel leaked its engine.
  Duel now frees it in its destructor (non-copyable), Sim relies on that, and OcgDuel.close() also runs on PREDELETE.
  Check: `godot --headless res://tests/leak_check.tscn -- 200` prints growth per duel (0 KB now, ~800 KB before).

### 0.55.2 and 0.55.3: finding cards
- 0.55.2: album search lists every matching card with its picture.
- 0.55.3: the album never shows "?" for a real card any more: AlbumSlot state is owned | seen | missing, and anything not owned
  is drawn with AlbumSlot.gray_material() plus a TE FALTA (Loc "MISSING") pill.
- CardWhere (scripts/menu/card_where.gd): the "Where to find it" window, from the album's side panel (W/Enter, pad A).
  Data from CardFinder.places(id) / summary(id); every pack or deck in it is clickable and opens CardListView. It shows
  information only, by Raul's rule: no button that takes you to a shop. If packs or decks move, CardFinder follows
  shop_packs(), THEME_DECKS, deck_catalog() and the roam/room people, so it updates by itself.
- CardListView (scripts/menu/card_list_view.gd): every card in a pack (Collection.pool) or deck (deck_list + extra_list),
  from the pack shop and deck shop (button, C key, pad X). Filters have/missing (F/Y) and rarity (R/X); faces load 10 a frame.
- Dev env: ALBUM_SEARCH, ALBUM_WHERE, WHERE_SCROLL, WHERE_LIST, PACK_CARDS=<shelf index>, DECK_CARDS=<index>,
  LIST_FILTER=all|have|missing|<rarity>, LIST_SEL=<index>.

### 0.56.0: card plan part 6 (doc 58a967cf-f14c-4403-9370-ec56132562b3, "Crossroads: card plan part 6")
- Raul chose a picked set from after ZEXAL instead of all ~4,500. Picks: `tools/dev/plan6/` (pick.py with RELAX=1,
  staples.txt, fam_extra.txt, drop.txt -> picked.json; apply.py --write places them; decks.py --write adds the 7 decks).
  Rule: no Link/Pendulum monsters and no text that needs them; "Fusion, Synchro, Xyz, or Link Monster" lists are fine.
- Four-show cards: into their FAMILIES list when the game has one (apply.py FAMKEY), else data/singles.json by era.
- "frontier" is a SERIES set (singles.json era "frontier"), PACKS tab 0, price 200, Heartland only, PACK_STAGE 6 (end of
  story; pack_why says so). pool() keeps frontier ids out of the themed packs; trader and claw skip it until it opens.
  THEME_DECKS entries can carry "stage": the deck shop shows them locked until Unlocks.stage() reaches it.
- data/cards_extra.json (tools/dev/make_cards_extra.py <game ids> <reference cards.json> <player's cards.json>): Raul's
  cards.json renames cards and has some only under reprint ids; CardData._load_extra adds/renames them and IMAGE_ALT points
  the picture at the reprint. Regenerate it after adding cards (game ids from tools/dev/dump_ids.tscn).
  Test card folder /tmp/testassets3 now uses Raul's cards.json (staged from his Mac); the old one is /tmp/cards_old_14321.json.
- Spanish: tools/dev/cardes/official_es.py (official text, quotes back to English) + b56_hand.py (11 written here).
- ocg_sweep focus "list:<json of names>".

### 0.57.0 and 0.58.0: duels feel alive (Raul asked for two builds back to back, overnight)
- Kit: `scripts/duel/duel_fx.gd` (DuelFx: ring, glyph, pillar, spiral, pit, glow, rect, rays, sparks, embers, orb, chain;
  all shader quads, additive, self-freeing, Settings.t speed; warm(board) pre-builds the shaders), `fx_orb.gd` (trail),
  `fx_orbit.gd` (Xyz Materials circling a card), `summon_fx.gd` (SummonFx.play per method, returns when the monster
  should appear), `chain_fx.gd` (ChainFx: link/solving/negated/solved/end), `screen_fx.gd` (flash, letterbox, speed lines,
  shatter: a canvas shader over the screen texture).
- Engine events added in ocg_duel.gd: "chain_link" (after the card's own activate/trap/effect event), "chain_solving",
  "chain_solved" (both only for chains of 2+), "chain_negated" (messages 75/76), "chain_end"; "special" carries "origin"
  (the engine location the card came from). The old "chain" banner event is gone.
- DuelBoard: anim_summon/slam(), anim_special(..., origin), set_overlays -> FxOrbit, chain_spot/chain_link, anim_finisher +
  signal finisher_hit. duel_scene._play marks the last "battle" before a lethal "lp" in the same batch as "finisher".
  hologram() emits ace_summoned 0.4 s after the art is up (the name band used to hide the arrival).
- A tweened shader parameter must be set when the material is made (a null start value makes tween_property return null).
- Looking at an animation without playing to it: `--fxdemo=<name>[:frames[:gap]]` (scripts/duel/fx_demo.gd; names: summon,
  set, oppsummon, synchro, xyz, fusion, ritual, battle, finish, chain, effects, kit). /tmp/fx.sh in the session made a
  contact sheet from the frames (1280x720 xvfb, FX_WAIT default 16 s so the deal is over, clock at 0.2x).
  A whole duel on screen with the test player: `--duel --skip-opening --human-test --speed=2 --deck=.. --oppdeck=..`.
- Two renders at once is the most this machine does in time.
- 0.58.0 (part 2):
  - `scripts/duel/clash_fx.gd` (ClashFx.play(host, a, b, a_mine, b_is_def, hit_in)): 2D, over the HUD. The loser's
    number is two copies of the Label under a shader that keeps one side of a jagged line (varying = VERTEX). The
    "battle" event now carries "atk", "t_atk", "t_def", "t_defending" straight from engine message 111 (aa/da/dd and
    the target's position bits), so the clash shows what the engine fought with. The clash starts 0.41 s before the hit
    (anim_battle: 0.26 wait + 0.15 dash); change both together.
  - DuelBoard: soul(from, to, color) is the light with a trail that carries a card between piles; _pile_arrives hides
    the card on the pile until the light lands; hand_pos(p); anim_travel(kind, p, inst) for search / gy_to_hand /
    gy_to_deck / mill; pile_flare, _deck_fan; anim_negated(inst) (seal at chain_spot); _stat_pop from refresh_stats
    (tracks _last_stats per uid); anim_destroy / anim_banish / anim_bounce / anim_discard / effect_burst redone on DuelFx.
  - MonsterHolo: CODE (the picture, + ace gleam), AURA (one shader for the back plane and the front plane: `front`,
    `depth`, `mode` 0-8 = how its Attribute or signature figure moves), POOL (floor light + the ace's circle).
    render_priority: back 0, picture 1, front 2 (stat labels are 2 with no depth test). height_for(data) sets the size.
    setup(..., ace): signature cards (SummonShow.SIGNATURE) are aces on their own; board.ace_ids adds the opponent's.
    Settings.gfx.detail 0 drops the front plane.
  - Camera: cam_punch(deg, roll) (field of view kick + roll, decays in _process), _battle_follow, the whip to the
    duelist on a direct attack (duelist_shot), the low swing in hologram() for big monsters (cam_shot then cam_drift).
  - set_overlays / sync_holos / holo_for read their dictionaries untyped: a freed node cannot go into a typed variable
    (that was 71 script errors in one duel after an Xyz card was redrawn; the lights never came back).
  - fxdemo names added: looks, holo, direct, oppbattle, ace. Env: FX_CASE=lose|tie|wall for "battle", FX_SKIP=<seconds>
    to start filming later. Deck names for --deck / --oppdeck carry the "deck_" prefix (deck_chaos).

### 0.59.0: the sea, and search in both languages
- 31 cards in CardPool.ADDED (marked "0.59.0: the sea"). A WATER check against yaml-yugi found only 3 cards up to
  ZEXAL's end missing (A Legendary Ocean, Lemuria, Neo-Spacian Marine Dolphin); the rest is the newer support for
  families already in the game (Umi, Kairyu-Shin, Fortress Whale, Legendary Fisherman, Deep Sea, Phantasm Spiral).
  Spanish text: tools/dev/cardes/official_es.py. Sweep of the 31: all played, 0 complaints.
- `scripts/core/card_search.gd` (CardSearch): fold(), score(id, english, folded query), matches(), es_name(),
  other_name(). Spanish names in data/card_names_es.json, made by tools/dev/cardes/names_es.py (needs
  /tmp/game_ids.txt from dump_ids and /tmp/dl_ygo/yy/cards.json); tools/cards.sh now runs it at the end.
  Used by the Card Album, the deck builder (_found: names, and card text in both languages via CardText.spanish)
  and the duel's "declare a card name" (ask_name). Dev: ASK_WORD="..." with --ask-test --ask-name-typed.
- A missing Spanish name (no official one yet, ~290 cards) just means that card is found by its English name only.
- 0.59.1: card_album._input sends any printable key (and Backspace) to the search box when it isn't focused; letter
  shortcuts are gone. Searches are debounced (0.15 s Timer) in the album and the deck builder. CardSearch also
  matches when every typed word is in the name. Dev: `--shots=<prefix>` (router) saves a screenshot every 0.5 s and
  logs slow frames; ALBUM_TYPE="word" times each search; for real keyboard input, run on a manual Xvfb display and
  drive it with xdotool (screen coords x1.2 = viewport coords at 1280x720).

### 0.63.0 IN PROGRESS: duelists come alive (plan doc a6c08700-2d6b-4c3e-a04f-8d0eb126e125, approved Nov 20)
Plan: https://claude.ai/artifact/MbHyzqSj3uSpMSELcQBKit . Two builds: 0.63.0 (motions + duel moments + more talking in
Spanish), 0.64.0 (all English voices). **Raul's rule: a build never waits on voices.** If a voice limit stops the
generation, ship with everything else and the missing voices come in their own build. He will not upgrade ElevenLabs
($100 plan not worth it): generate whenever the rolling daily limit has room. Spending limits he accepted: 300 Meshy
credits, 50,000 ElevenLabs credits. New Spanish text is neutral Latin American.
- **Part C (more talking): lines written and hooked, NOT generated yet.** `Characters.PLAYER_LINES` (every moment),
  `Characters.MORE_LINES` (per personality, joined to a duelist's own lines in `line()`, which also never repeats a
  line twice in a row), `LUMEN_SAYS` kinds first/second/long/thin_deck/win/close_win/flawless/lose. Attack calls by
  name: key `atk:<card id>` (`Voices.call_line(who, id, true)`), your duelist only. `duel_scene.gd`: `CALLS` table +
  `_call(p, kind)` (odds by `Settings.talk` 0/1/2 = Some/Normal/A lot, Settings > Audio "How much they talk"),
  `_last_words()` (winner, loser, Lumen in turn). `Voices.PLAYER_KINDS` covers every moment now.
  To do in C: generate (todo.json: 626 Spanish, 1,306 English = 680 old + 626 new; `batch.py` takes Spanish first),
  list and redo the old Spanish lines with Spain-only words ("Vale", "Menuda"), test with `--voicelog`.
- **Part A (motions): not started.** Today: `Avatars.gesture()` fits clips of `assets/models/anim/gestures.glb` to any
  skeleton (MADE_POSES are keyed in code); duels map moments to everyday clips (`DuelBoard.TALK_MOVES`) and
  `duelist_body()` tilts the WHOLE figure as one rigid piece for attack/hurt/summon/draw (that is the robotic look).
  Meshy: `meshy_animate` 3 credits per preset action (up to 10 per call, `post_process extract_armature` gives the
  skeleton without the mesh), `meshy_text_to_motion` 10 credits (prime). Useful preset ids seen: 377 battle pose,
  403 fist pump, 412/59 victory, 409 finger wag, 391 head hold, 404 crouch and step back, 31 catching breath,
  51 angry shout, 178/179/171 hit reactions, idles 0, 11, 12, 243-254, 599. Balance was 537 on Nov 20.
  **Meshy tasks made Nov 20 (66 credits so far):** test dummy text-to-3d `01a1f963-5122-73b8-9ef5-6047dd7083a7`
  (a plain robot dummy, not a character), its rig `01a1f963-f5a4-7491-a3c3-141005099d8d` (use this rig_task_id for
  every animate call), animation batch 1 `01a1f964-3fcf-73e0-abe8-b72b16a82018` (actions 377, 403, 409, 178, 179,
  171, 391, 31, 51, 315 in that order), text-to-motion "draw a card" `01a1f964-61ae-7002-9a53-551b8b06c9e1` applied
  as `01a1f965-bfbd-7770-a539-979ab69e3fd7`, text-to-motion "play a card and point" `01a1f964-66ec-753a-b3ae-70ab5b87dd77`
  applied as `01a1f965-c320-775a-9503-7725afd65ea8` (motion clips expire after 3 days). Next batch planned: 412, 59,
  404, 317, 318, 308, 311, 313, 306, 376, then idles 243-250. Merge tool: /home/claude/work/anim/merge.py (it merged
  lib_a.glb + lib_b.glb from his Mac's `Yu-Gi-Oh! Crossroads/meshy/anim/` into gestures.glb, mesh stripped).
  **Motion pipeline that works without Blender (custom motions):** `meshy_text_to_motion` (prime, 10 credits) ->
  `meshy_download_model(task_type "text-to-motion", save_to ".../Yu-Gi-Oh! Crossroads/meshy/anim/<name>.fbx")` saves the
  FBX on his Mac (SMPL-H skeleton: Pelvis, L_Hip, ...) -> `device_stage_files` -> copy into the scratch project
  `/tmp/fbxtest/in/` (project.godot + a copy of gestures.glb there), `godot --headless --path /tmp/fbxtest --import`,
  then `godot --headless --path /tmp/fbxtest -s tools/dev/motions/import_motions.gd -- <jobs.json> <repo>/assets/models/anim/clips`
  (jobs: src, name "g_<motion>", map "smplh" for these files or "same" for a Meshy rig file, optional from/to seconds).
  Clips land in `assets/models/anim/clips/g_<motion>.res`; `Avatars.gesture(model, "<motion>")` loads them by name.
  Made so far: `g_draw`, `g_play` (looked right on a test duelist: left forearm up, right hand to it; needs a closer
  look and trimming). Preview one motion slowed down: `--duel --skip-opening --first=me --rider-shot=0 --pose=<motion>
  --shots=<prefix>` (frames in /tmp/<prefix>_NNN.png).
  Text-to-motion batch 2 (Nov 20, 80 credits, total 146): set `01a1f973-6db3-71cc-80e5-2d2573bd24ac`, spell
  `01a1f973-729b-708d-ab1f-4dd0eb465886`, trap `01a1f973-7746-73c7-a879-2fbdb7d573fd`, point
  `01a1f973-7c0d-7709-8324-166e41297dff`, direct `01a1f973-80b8-7236-aeba-7f74bc316fab`, think
  `01a1f973-8550-7715-802e-4f4f3df6bb8b`, summon (arm up, then thrown forward) `01a1f973-8a86-714d-b10f-4ef55cefed74`,
  endturn `01a1f973-9005-7748-8ad3-3ac6bba225cd`. Saved on his Mac as `meshy/anim/motion_<name>.fbx`.
  **Preset animations are only download links** (assets.meshy.ai is blocked from his Mac's shell and from here).
  Asked Raul on Nov 20 whether Blender may download them like the audio; WAIT for his yes, do not use Blender for
  this before it. Until then only text-to-motion clips can come in.
- **Part B (duel moments): not started.** Turn beat, cards leave the duelist's hand, hits reach the body, camera cuts,
  thinking, the outro scene; settings "Camera cuts" and "Turn beat".

### 0.62.0: voices (Voices), face-off, narrated opening, hand reorder
- `scripts/core/voices.gd` (`Voices`): every spoken line is a file `res://voices/<lang>/<voice>/<key>.ogg`, key =
  first 12 hex of the md5 of the ENGLISH line (`"call:<card id>"` for monster call-outs). No file = no voice, the
  text bubble still shows. `voice_for(who)`: "narrator", "lumen" (Settings.voice_lumen: lumen_b warm, lumen bright,
  lumen_c calm, none), "player" (Settings.voice_me or the look: player_m, player_m2, player_f, player_f2), any other
  key by `Characters` personality + FEMALE (kind/cocky/cool/wild/dark _m/_f; wild and dark have no _f).
  `say(who, text, mine, must)`, `say_kind`, `call_line`, `rematch_line`, `hello_line`, `shout` (both voices, the only
  overlap), `length(who, text)` (seconds, 0 when nobody will say it: scenes use it to give a line room), `focus(on)`
  (music further down for the face-off), `hush`. Dev: `--voicelog` prints every line and what became of it.
- `Voices.Speaker` (a Node under root, made at start by `Voices.warm`): ONE voice at a time, 0.22 s of quiet after
  each line, a queue of 2 for `must` lines (valid 4 s), other lines are dropped while somebody talks. Ducks the
  Music bus (-5 dB, -11 dB under `focus`). Bus "Voice". Test: `godot --headless --path . res://tests/voice_overlap.tscn`
  must print `VOICE OVERLAP: PASS` (30 lines in 3 s never overlap; nothing gets on top of the shout).
- Hooks: `duel_scene.gd` (`_talk`, `_lumen`, the face-off with `_opp_intro()` and the "Duel!" shout before the
  DUEL banner, win/lose), `first_start.gd` (`_room()` times each line by its voice; narrator WORLD_SAY / TITLE_SAY /
  TITLE_SHORT), `main_menu.gd` `_lumen_hello()` (once per launch). `Profile.vs` / `last_vs()` / `last_won` remember
  the last result against each duelist for the rematch lines and the greeting.
- Settings: `voices_on`, `voice_volume`, `voice_opp`, `voice_lumen` (0 warm 1 bright 2 calm 3 none), `voice_me`
  (0 look, 1 male A, 2 male B, 3 female A, 4 female B, 5 none).
- The lines: `tools/voices/build_lines.py tools/voices/lines_src.json tools/voices/names_out.json` writes
  `lines.json` (1,792: 896 per language) and `todo.json` (what has no file, by `made.json`). New lines live in
  `new_lines.json` (with their Spanish). Voice ids of Raul's ElevenLabs account: `voices.json`.
- **State of the audio:** Spanish is complete (896 + 7 narrator lines in `voices/es`). English: 216 lines made and
  parked in `tools/voices/wip/en` (outside the build, `.gdignore`), 680 to go (`todo.json`), plus the 7 English
  narrator lines already cut (in `wip/en/narrator`). When English is done: move `wip/en` to `voices/en`, import,
  ship as 0.62.1. Do not ship English half-voiced.
- How the audio was made (ElevenLabs connector, model eleven_v4, about 1 credit per character): a flow with 20
  speech nodes, 20 lines per run, files collected and joined in the connector's sandbox with a 1 kHz beep between
  lines, the pack downloaded on Raul's Mac through Blender (he approved that use), split at the beeps, trimmed,
  levelled to -17 LUFS, saved as mono ogg. Things that bit: a DAILY generation cap (429
  daily_generation_limit_reached) separate from the monthly credits. It is a ROLLING 24 hours, not a reset at
  midnight UTC: after about 1,100 lines in one afternoon it closed, let 38 more through at 00:01 UTC and closed
  again. Plan a big batch for when the previous day's lines are a day old; the voice library is full at 30 of 30, so
  the narrator is NOT a saved voice: his 7 lines per language were cut from one voice-design take (seed 6262, the
  whole script as the sample text) at the pauses. To add narrator lines, a slot must be freed first or the same
  trick repeated (he will not sound exactly the same). Never transcribe a pack to check it (1,509 credits once).
  I cannot hear: voices were picked by description and measured pitch, lines were checked by length only.
- **Shipping got a size limit:** one file to the chat or to Raul's Mac can be at most 400 MiB. 0.62.0: the Windows
  zip fits with `zip -9` (396.7 MiB; /tmp/ship.sh now uses -9). The Mac zip (420 MiB) does not: `split -b 220m`,
  send the two parts with SendUserFile, commit them to `Old builds/`, join them there with `cat` in device_bash
  into `Crossroads-latest.zip`, check the md5, move the parts to `Old builds/_to_delete`, then `inst.sh`. With
  English voices (+27 MB) the Windows zip will need the same.
- Dev: `--open=settings --tab=3` opens Settings on Audio (for pictures). `--opening-auto` plays the first-turn
  game by itself, so the face-off and the shout can be watched in a test: `--duel --opening-auto --voicelog`.
- Hand reorder: `duel_hud.gd` `_hand_band` / `_hand_move` (a sideways drag inside the hand moves the card, up
  plays it). Dev check: `--handtest` with `--duel --first=me`. Exodia: the star pairs in `exodia_show.gd`.

### 0.61.0: effect looks (CardFx), special wins (WinShow), Field Spell floors
- `scripts/duel/card_fx.gd`: CardFx.kind(inst, label) picks one of 24 kinds (KINDS: emblem number, colour, second
  colour). Order: the effect's script label (LABELS); for a Spell/Trap the first thing its text does after a
  first-sentence cost, else the tags; for a monster the tags, then the text. Tags are `data/card_cats.json`
  (BabelCDB datas.category, built by tools/dev/make_card_cats.py from /tmp/game_ids.txt, which
  tools/dev/dump_ids.tscn writes). play(board, spot, k, high, quiet), aim(board, from, to, k),
  to_duelist(board, from, p, k), bless(board, p), emblem(), warm(board). The emblem is one shader with 24 SDF
  pictograms (blend_mix, no depth test, billboard).
- `scripts/ocg/ocg_duel.gd`: "activate" / "trap" / "effect" carry "label" (English script description), "effect" also
  "src"; engine message 83 becomes {"type": "targets", "cards": [...]}. Win kinds: 16 exodia, 21 destiny_board,
  17 countdown, 2 deckout, any other reason above 16 is "card:<id>".
- `scripts/duel/duel_scene.gd`: _card_look(p, card, label) plays StrikeFx.card then CardFx.play (quiet when the card
  has a signature look); "targets" calls CardFx.aim (up to 3); "lp" sends burn damage with to_duelist and any gain
  with bless; _fx_card / _fx_kind / _fx_p / _fx_at remember the effect that is resolving and are cleared on
  chain_end. _finish() plays ExodiaShow or WinShow.play(scene, board, hud, winner, kind).
- `scripts/duel/win_show.gd`: _destiny, _countdown, _deckout, _card. Same skip rule as ExodiaShow (_w()).
- Field floors (`field_themes.gd` GROUND_GLSL): the blocky floors came from value noise on a square grid plus a
  sine hash that loses precision on some GPUs. Now g_hash has no sine, g_noise is gradient noise and g_fbm rotates
  each octave. ground_lit(p, kind, t) adds relief from the slope of the luminance plus grain; the mat shader in
  duel_board uses it for both surfaces. Surface 3 (Mountain) repainted, surface 23 (brass and gears) is new
  (look "gears"). field_looks.gd: about 30 more names in BY_NAME, and BY_WORD reads the first Attribute or Type
  word of the text before falling back to "plasma".
- The air particles of a place (_field_air) need billboard_keep_scale = true: without it every particle that has
  not been emitted yet is drawn at the emitter, full size and black (default Color). The arena's particles already
  had it. Additive particles never showed it.
- Renderers: the Mac runs Forward+ (Vulkan). `--rendering-driver vulkan` reproduces it here on lavapipe (minutes per
  run); opengl3 is the fast one for everything else.
- Dev: `--fxdemo=emblems`, `cardfx` (FX_CARD), `win` (FX_KIND=destiny_board|countdown|deckout|card:<id>, FX_OPP=1),
  `fieldlooks` (FX_SCALE=1 FX_SKIP=2.2, 14 frames, gap 2.4), `fieldspell` (FX_CARD, FX_ZOOM=1);
  `--duel --end-test --win=<kind>`; `--menu-open=decks` opens My Decks.
- Not checked: a real GPU with real card art (the floor fix was checked on a software Vulkan renderer), sound mix,
  controller, Turbo Duels with the new looks, a real Destiny Board or Final Countdown win played to the end (the
  shows were triggered directly).

### 0.60.0: Attribute attacks (ElementFx) and the Exodia win (ExodiaShow)
- `scripts/duel/element_fx.gd`: gather(board, inst, at, tier) from anim_declare, travel(board, inst, from, to, tier, dur)
  with the dash in anim_battle, impact(board, inst, from, at, tier) on the hit. tier_of(inst): 0 under 1500 ATK, 1 from
  1500, 2 from 2400 or Level 7+. ranged(inst) = StrikeFx kind is beam or blast: those stop at 30% of the way and fire.
  Pieces: ribbon (one shader, modes 0 fire 1 water 2 wind 3 light 4 dark 5 earth crack 6 divine; world_vertex_coords,
  faces the camera or lies flat), puff (0 fireball 1 flame 2 mist 3 smoke 4 dark flame), decal (0 scorch 1 ripples
  2 shadow pool 3 cracks), twister, crown, wave, spike (rock or fang), lance, light. Fire, water and dark pieces use
  blend_mix (they keep their colour; additive washed out to white), the rest are additive. warm(board) at duel start.
  anim_battle timings by tier are BATTLE_WAIT / BATTLE_DASH; duel_scene asks board.battle_hit_time(inst) so the clash
  numbers and the speed lines land with the hit. _attr_hit is no longer called.
- `scripts/duel/exodia_show.gd`: ExodiaShow.play(scene, board, hud, winner), awaited in duel_scene._finish when
  state.win_kind == "exodia" (set by ocg_duel on victory reason 16, and by the old engine's own check). The figure
  always faces the loser and the camera sits at the loser's end; the opponent's hand cards and the HUD hand are hidden
  while it plays. Every wait goes through _w(), which returns true once any key or button was pressed.
- Dev: `--fxdemo=elem` (FX_CARD="name", FX_OPP=1, FX_DIRECT=1, FX_GATHER=1), `--fxdemo=exodia` (FX_OPP=1),
  `--duel --end-test --exodia [--lose]` for the show at the end of a real duel, FX_TAG to name the frames,
  `--parse-all` to list scripts that do not compile.
- This box's saved settings have anim_speed=2.0, so every demo here runs twice as fast as a default install:
  what takes 4.3 s in a demo takes about 8.5 s for a player on normal speed.
#### 0.63.0 notes of Nov 20, late morning (read after a context break)
- Part C Spanish: DONE. All 626 new Spanish lines are in `voices/es` (1,529 files), `made.json` has 1,752, Spanish
  to-do 0, overlap test PASS, a Spanish duel with `--voicelog` found every line. English: 1,266 left; the daily limit
  closed about 10:55 AM after 666 lines (see /home/claude/work/voices/PROCEDURE.md). Packs 88-89 (26 English lines)
  are still to be packed. ALWAYS read the clock with the time tool before telling Raul a time (I guessed 2 h off once).
- FOUND: with the table camera nobody sees the duelists' bodies. Their motions show only when the camera goes to
  them. So Part B's looks are what make Part A visible. Asked Raul (11:15 AM) whether he wants LIVE PORTRAITS (the two
  pictures by the Life Points become the 3D duelist from the chest up, all the time). NEW IDEA: wait for his yes.
- Part B written (compiles; turn beat, a Trap look and the ending seen in pictures, the rest not yet):
  `duel_scene.gd`: `_cut(p, moment, secs, big)` (awaited look at a duelist; gap 4 s Full / 8 s Fewer; `Settings.cam_cuts`
  0 Full 1 Fewer 2 Off), `_beat_secs(p)` + the beat in the "turn" event (`Settings.turn_beat` 0 Full 1 Brief 2 Off; 1.25 s
  on turns 1-3, 0.8 s after; banner moved to 27% of the height), `_act(p, moment)` (skips a motion a look has just
  played), opening hand = one pull of the arm (`_turn_seen`, `_dealt`), END/BATTLE calls use the event's player (state
  is a step ahead), battle damage flies on to the duelist (`_spill_at`, "lp" event) and `board.duelist_hit(p, big)`,
  `_outro(won, short)` (loser, winner + line, loser's answer, `board.outro_pullback`, Lumen; any key skips;
  `_outro_wait`, `_say_last`, `_lumen_last`). `duel_board.gd`: `duelist_shot(..., dist)` (dur 0 = a cut),
  `has_duelist`, `duelist_hit`, `outro_pullback`, `ACTS["ready"]`, no restart of a motion still playing (`_act_last`).
  Settings rows under Gameplay: "Camera cuts" (Full/Fewer/Off), "Turn beat" (Full/Brief/Off). Dev: `--pose-debug`
  prints ACT / CUT / OUTRO lines; `--duel --skip-opening --end-test [--lose]` goes straight to the ending.
- Meshy Nov 20 (second round, +80 = 226 of the 300 mark): preset batch 2 `01a1f9c2-6ca3-7262-82dd-1f3d10583d68`
  (412 victory, 59 victory cheer, 365 kneel on one knee and stand, 317 shrug, 318 scheming hand rub, 404 crouch and
  step back, 417 hop arms raised, 306 cheer one hand, 313 talk hands open, 376 punch pose); stances by personality
  (text-to-motion, 5 s): cocky `01a1f9c2-7115-77c7-8972-3a210d419b46`, wild `01a1f9c2-77ef-74dc-b344-1cd1ce9c9d3c`,
  dark `01a1f9c2-7e31-75eb-8625-f9b120622e24`, cool and kind: see the next lines.
  cool `01a1f9c2-8d77-70c3-a802-48b133a4cd52`, kind `01a1f9c2-9568-702a-b6ea-f63fabcea682`. Saved on his Mac as
  `meshy/anim/motion_st_<pers>.fbx` (cocky is `motion_st_cocky2.fbx`, same file twice) and `lib_d.glb` (preset batch 2).
- Converter (`tools/dev/motions/import_motions.gd`) new job keys: `"loop": secs` (the end eases back into the first
  frame, loop on), `"hips": true` (the hips travel too: a kneel, a hop, a stance with bent knees; for the SMPL-H files the
  hips' height is measured from the highest point of the whole clip). Job files: /tmp/fbxtools/jobs_st.json (stances),
  jobs_d.json + jobs_d2.json + jobs_d3.json (preset batch 2). New clips: g_st_cocky/wild/dark/cool/kind (stances, seen:
  good), g_win_a, g_win_b, g_kneel, g_kneel_down (first 1.1 s: ends kneeling), g_shrug, g_scheme, g_back_off, g_hop,
  g_cheer_one, g_talk_open, g_punch_pose (NOT all looked at yet).
- Personalities: `DuelBoard.style_of(key)` (named duelist: their personality; anybody else: one from their name; you:
  `Profile.style`, 0 = "Pick for me" = kind), `_style[p]`, `fig.stand_as("st_<style>")` (RoamFigure.stand_as waits
  for the model), `STYLE_WIN` / `STYLE_LOSE`, `duelist_win(p)` / `duelist_lose(p)` (used by the ending).
  Profile editor > You: "STYLE" (Pick for me, Friendly, Confident, Cool, Fired up, Dark).
- Card in the hand: `RoamFigure.hold_card(secs, delay)` (a card back on the RightHand bone; CARD_AT / CARD_TURN are
  guesses, NOT seen yet), `DuelBoard.CARD_IN_HAND` (which moments, when). Preview a whole moment: `--pose=act:draw`.
- Looking at the action: `DuelBoard.duelist_look(at, secs, only)` moves each duelist's `_focus` marker (their
  `watch`, `watch_far`); hooked in anim_summon, anim_special, anim_trap, anim_declare. NOT seen yet.
- Thinking: the opponent plays "think" as their Main Phase 1 opens.
- Spanish redo (Spain-only words): 11 Lumen lines reworded in extras.tsv and new_lines.json (Vale -> Bueno/Okey,
  Menuda -> Qué, a por -> por, lo han notado -> sí lo sintieron, hemos vuelto -> volvimos), 33 files to record again
  (they are in todo.json; copy them over the old files, do NOT use --update=none for these). Backup of the old text:
  /tmp/extras_before_latam.tsv.
- Signature moves (Nov 20, +140 Meshy credits = 366 used in all, 171 left): text-to-motion tasks, to be saved on his Mac as
  `meshy/anim/motion_<name>.fbx` and converted to `g_<name>`:
  face-off: fo_glove `01a1f9d0-037d-7676-94d1-8eb61b16f4dc`, fo_knuckles `01a1f9d0-09b9-70da-9ec4-0c9ede9284ce`,
  fo_chest `01a1f9d0-0ef8-77d0-8b59-12e0357ad3c8`, fo_bow `01a1f9d0-1488-71c8-9a40-f9f4ef36f727`,
  fo_hair `01a1f9d0-1a4a-7338-a81e-a65b98f970f2`, fo_salute `01a1f9d0-1ef0-70f1-ac5e-c738d08a22b6`,
  fo_beckon `01a1f9d0-240c-71b9-95d6-1bc7b839da46`, fo_open `01a1f9d0-2961-7148-bf84-e09bcbbe57c5`;
  ace: ace_sky `01a1f9d0-37e4-7480-8f41-5db2f09673db`, ace_both `01a1f9d0-3fb1-70aa-850e-b0d680d3361b`,
  ace_slam `01a1f9d0-4518-7758-83bf-99bc52b14bd9`, ace_sweep `01a1f9d0-4c4a-7285-a296-c90256193893`,
  ace_snap `01a1f9d0-5182-736d-989f-4a14fa35bc14`, ace_fist `01a1f9d0-5666-7457-b0d9-57dcf59cbc2f`.
  He has models for 25 characters (akiza alexis aster bakura chazz crow grandpa jack jaden joey kaiba kalin kite mai
  marik pegasus rex shark syrus vector weevil yugi yuma yusei zane). Plan: each gets their own pair (face-off pose,
  ace gesture) out of these 14 plus the library (challenge, battle_pose, punch_pose, hip, shout, scheme, summon_big).
  Original moves, not poses from the shows. TELL RAUL the Meshy total passed the 300 I first named (366).
- **LIVE PORTRAITS (Raul said yes, Nov 20 ~12:10):** `DuelBoard.live_portrait(p, px)` makes a SubViewport that shares
  the board's world, with a Camera3D that only sees render layer 10 (`PORTRAIT_LAYER`); the duelist figures are put on
  that layer too (`RoamFigure.show_on_layers`, `_apply_layers`, `ready_to_show`). The camera follows the Head bone
  softly (`_update_portrait`, framing in `PORTRAIT_FRAME`: [distance, lens, aim under the head, side] for you and for
  them) and has its own Environment (flat ambient light, so the face reads in any arena). `duel_scene._go_live()` (after
  both `add_duelists` calls) swaps each still for the live texture when the model is in: `hud.go_live(p, tex)` ->
  `DuelistPanel.go_live` (the TextureRect fills its clip strip; `live_size()` = strip x 2). `Settings.live_portraits`
  (Gameplay row "Live duelists in the corners"). Not in Turbo Duels, not for a figure with no model (the still stays).
  SEEN in a duel: stance, draw, Spell with the card in the hand, set, thinking, on both sides.
- Signature moves are in (`DuelBoard.SIGNATURE`, `STYLE_FACEOFF`, `STYLE_TAUNT`, moment "ace"); face-off and ace clips
  seen on the test body. fo_knuckles and ace_fist were too faint and are not used; back_off is not used (it walks off).
- Seen on screen so far: stances (5), win_a, kneel_down, shrug, scheme, hop, cheer_one, 8 face-off poses, 6 ace gestures,
  card in the hand (summon, Spell), turn beat, Trap look, the ending (winner, loser's answer; the pull back only a few
  frames of it), opening face-off with a signature pose. NOT seen: ace look, direct-attack look, hit sparks on the body,
  battle damage flying on, duelist_look head turns (too small to judge in pictures), Style choice in the profile editor,
  the new settings rows, tall/short/female bodies (the test models are stand-ins).

#### 0.63.0 notes of Nov 20, early afternoon (ship day)
- Raul: "I want it today. Like, as soon as you have it." Nothing is parked on a date; only what the voice limit blocks waits.
  He will keep sending requests; they go into the next build as they come.
- His report: a duelist named the wrong card (Zane, Kaiba's fusion). Cause: each character's "ace" line names their
  monster and played for ANY Level 7+ summon and for every Special Summon that was not Fusion/Synchro/Xyz/Ritual.
  Fix: `Characters.LINE_NEEDS` (34 lines -> the exact card name, a "Name*" family, "*text*", or "ace" = the speaker's
  own ace), `Characters.line(key, kind, card_id)` filters by it and falls back to the personality's lines;
  `duel_scene._talk/_call` take `about` (the card the line is about; attacks pass the attacker). Yugi's
  "Go, attack directly!" moved to kind "direct"; Jaden's fusion line moved to kind "fusion". A monster brought out
  by an effect is "ace" only when big (Level 7+, the speaker's ace, or one of PLAYER_CALLS), otherwise a "summon" call.
  Test: `godot --headless --path . res://tests/line_names.tscn` -> "LINE NAMES: PASS" (in /tmp/alltests.sh too).
  NOT changed: "ace_lost" lines still play for any Level 7+ destroyed (they say "my ace", no name).
- Live portraits: the portrait camera steps back when a hand is lifted or thrown out past the frame
  (`_pwide`, `PORTRAIT_WIDE_MAX` 1.5, in `_update_portrait`), seen in pictures. Talking: `hud.said` signal ->
  `board.duelist_mouth` -> `RoamFigure.mouth_for` (mouth shapes when the model has them, head nods always).
  The test stand-in models have 0 face parts, so the mouth itself was never seen moving.
- The turn's draw motion is guarded by turn number now (`_beat_drew`), not by the clock.
- Spanish redos done (33, batches 90-91), Spanish to-do 0, voices/es 1,529 files. English: batches 88-93 made
  (b89 and b93 partial), about 1,225 to go, parked in tools/voices/wip/en. Limit closed again about 12:50.
- Meshy 366 used / 171 left, told Raul (it passed the 300 named first). ElevenLabs about 63,900 of 131,000.
- **0.63.0 SHIPPED and installed on the Mac at about 1:10 PM Nov 20** (commit f1b614b; md5 of both zips checked on the
  Mac; `inst.sh 0.62.0` -> "mac identical", 0.63.0, "windows identical"). Only the exe changed on Windows.
  Tests at ship: failures 0, cards 8415 problems 0, positions 206 pass / 6 none, VOICE OVERLAP PASS, LINE NAMES PASS.
  A Zane duel on screen after the fix: 0 script errors, one draw motion per turn.
  Next: English voices (0.64.0) whenever the limit has room, plus whatever Raul asks for.
- **Windows delivery from now on (Raul, Nov 20, 1:16 PM: "always give me that then, the files and the script"):** he is
  often at the Windows PC (same monitor as the Mac), so with EVERY build also send the Windows zip in the chat:
  `split -b 215m --numeric-suffixes=1 --suffix-length=1 Crossroads-vX-windows.zip Crossroads-X-windows.part` ->
  SendUserFile part1 + part2, and give him this one line to paste in Windows key + R:
  `cmd /c "cd /d %USERPROFILE%\Downloads && copy /b Crossroads-X-windows.part1+Crossroads-X-windows.part2 Crossroads-X-windows.zip"`
  A .bat cannot be downloaded from the chat ("this file type cannot be downloaded"), so no .bat. One file must stay
  under 400 MiB; the Windows zip is 410 MiB. The Mac install (inst.sh) and the Windows folder on the Mac stay as before.
- The GitHub repo is PUBLIC (checked with `gh api`), told Raul; his call whether to switch it.
- English: batch 94 made (18 of 20). Next batch 95. The limit gives room back a little at a time through the afternoon.

#### FIX LIST for the next build (Raul sends items; DO NOT START until he says go)
1. (Nov 20, 1:19 PM, photos c972c10e-image.jpg and 357bada5-image.jpg in /mnt/user-data/uploads) On his real models
   the duelists cover their face with their hand: his own duelist (bottom left) and the opponent (top right) both
   hold the right hand flat over the face at 8000 LP / Mano 5, turn 1. Looks like a stance or the opening pose landing
   the hand on the face on his bodies (the motions were only checked on the stand-in models here). To check when
   told: which clip is playing there (st_<style>, "ready"/battle_pose, face-off pose, think) and the arm retarget.
2. (Nov 20, 1:21 PM, photo 12adbee6-image.jpg) The card info panel on the left (name, picture, chips, ATK/DEF, effect
   text with its scroll) reaches down over the head of his duelist in the bottom-left corner. He thought this was
   already fixed (it was fitted to the old still picture; the live portrait is taller). His words: "Play with the
   scroll view, maybe make that smaller... make it really nice. Don't make it ugly... somehow so that it doesn't
   cover the characters." So: the panel must end above the live portrait's head (shorter effect area that scrolls,
   or a smaller card picture), and still look good. Check with a tall duelist and with the camera stepped back.
3. (Nov 20, 1:21 PM, photo 0570c8a7-image.jpg) In his live portrait (bottom left) the raised hand is cut off at the
   right edge of the portrait strip: the fingers end in a straight vertical line where the strip is clipped. The
   camera's step-back did not keep it in (the hand is raised beside the shoulder, outside the narrow strip). To do
   when told: let the portrait draw wider than its strip (no hard clip on the table side) or step back sooner/further
   for hands out to the side, so a hand is never sliced by the edge.
4. (Nov 20, 1:22 PM, photo b8440651-image.jpg) "I'm not sure what it is trying to do here": his duelist with the
   right forearm swung across the chest, open palm facing out at the left side, left hand low at the hip, head dipped
   forward (Mano 4, so right after a card left the hand). Best read: the "play a card"/"set" motion caught mid-sweep
   with the card already gone, and the arm crossing further than it should on his body. Probably the SAME root cause
   as item 1 (arms swing too far inward on his real models: check the arm/shoulder retarget against his rigs, A-pose
   vs T-pose rest, before touching single clips). Also check: head dips too low, and the pose reads as nothing once
   the card prop is gone (keep the card in the hand until the hand reaches the table side, or shorten the hold).
5. (Nov 20, 1:23 PM, photo 1552aa4d-image.jpg) Another pose that covers the face: his duelist turned to the side,
   right arm swung up across the body with the open hand in front of the face/cheek, wide stance (Mano 3, Cem. 3,
   so mid-turn after a Spell or a summon). Same family as items 1 and 4 (arms crossing too far on his real models).
   Rule to hold after the fix: in NO motion may a hand sit in front of the face as seen from the portrait camera
   (check every clip on a real rig from the portrait camera, both sides). The card panel also still overlaps the
   hair here (item 2).
   3b. (1:25 PM, photo 4313fcd0-image.jpg) Same edge problem: a hand reaching toward the camera is sliced by the
   right edge of his portrait AND looks oversized (it is very close to the portrait camera, wide lens). Fix with 3:
   no hard clip on the table side, and keep the camera far enough / the lens long enough that a forward hand does
   not balloon (a longer lens from further back for his side: now 40 deg at 1.75 m).
6. (1:24-1:25 PM) IDEA, test first: pain sounds when a hit lands (a grunt for a normal hit, a cry for a big one, a
   long one for the last hit), one set per voice (about 4 x 15 voices, no words, so both languages share them),
   played at the moment the hit lands, skipped if that duelist is mid-sentence. Raul: "try to generate one and send
   it to me, and if it's good, I'll tell you it's good, and then you can put it in." Test made 1:27 PM with the
   Spanish player_m voice (three sizes in one file). WAIT for his verdict.
   6 -> APPROVED 1:26 PM ("they sound pretty good... you can add them"). He heard the three test takes (Spanish
   player_m; prompts: "[grunts in pain] ¡Ngh!", "[shouting] [in pain] ¡Aaagh!", "[cries out in pain] ¡Aaaaaagh...! [gasps]";
   generation ids 0zvphV0cEnEPda7G9J5B, xRLDOuWm8KKaURphehxH, cjlYSPCNhbJcZs0PhEZn; copies in the sandbox folder pain/).
   Build it with the rest when he says go. Plan: 12 duelist voices (not Lumen's three) x 4 sounds (two small, one big,
   one last hit) = 48 for Spanish through the normal batch pipeline (add them to new_lines.json so todo.json picks
   them up; English voices are different voice ids, so English gets its own 48 with the English lines).
   Nodes 0-2 of the flow now hold the Spanish player_m voice (state.json node_voice updated).
7. (Nov 20, 1:27 PM) After HIS final blow (he won), Lumen said her "they are almost out" line ("ya casi no le queda
   nada..."). Wrong moment: the opponent is at 0. To fix when told: no "their_low"/"my_low" (or any mid-duel Lumen or
   duelist line: big_hit, hurt, low, comeback, react) once the hit takes Life Points to 0 or the duel is finished;
   also drop lines still WAITING in the voice queue when the duel ends, so nothing mid-duel plays over the ending.
   Check the same for the losing side (his LP to 0 -> no "we're hanging on" line).
8. (Nov 20, 1:28 PM, photo cecd0c41-image.jpg) Victory screen: his duelist (wild style: should hop, then hold the
   long cheer `win_a` with the arms up) stands with both forearms crossed in an X in front of the chest/face.
   Not intended. More proof for the root cause of 1, 4, 5: on his real rigs the arms end up rotated inward/crossed
   (a cheer with arms UP becomes arms CROSSED). So FIRST job when told to go: load one of his real models' skeleton
   (rest pose, bone names, arm bone roll) and compare with the stand-in used for import_motions.gd ("same"/"smplh"
   maps); fix the retarget, then re-check every clip from the portrait camera AND the wide ending camera.
   Note: his model files stay on his Mac (only skeleton data may come here): read the rest pose with Blender there.
9. (Nov 20, 1:45 PM) His brother: the world runs fine, then after about 5 duels going back to the world gives 15-20
   FPS. Check for a leak: things of each duel that stay alive after it ends (live portrait SubViewports, figures on
   the portrait layer, cached retargeted clips, voice players, timers, the ocgcore engine). Unknown which version he has.
10. (1:46 PM) "We might be missing Five-Headed Dragon / FGD": it IS in the game (id 99267150; Legend of the King Vol. 6,
   Chaos and Other Dimensions, Beyond the Limit Vol. 1, Dragon's Roar Vol. 1; Dragon's Den theme deck). To do: the
   card search should understand the old name "FGD" / "F.G.D." (`tests/find_card.tscn -- "<name>"` answers these).
GO GIVEN 1:32 PM for 1-8 ("please do all of that... make a good review of all the poses and how the characters move
... all the animations ... spot on ... amazing ... even voices"). Build: 0.63.1.
ROOT CAUSE of 1, 4, 5, 8 (measured, tools/dev/motions/skel.py run on the Mac -> meshy_work/skeleton_report.json,
numbers only): his 25 models have arms about 45% longer than the donor/stand-ins (upper+fore 0.47 m vs 0.33 m),
hands 0.22 m long, and heads 0.41 m tall with the chin AT shoulder height. Turning bones the same amount overshoots.
Fix in `Avatars._retarget`: the arm pass (`_arm_frame`, `_body_stats`, `_arm_wants`, `_arm_solve`): hands placed
relative to the body, two-bone IK, straight arms keep direction, and the hand+forearm kept out of the face (cone
along the face and along the corner camera's line) and out of the head. Mannequins with his exact skeletons:
`python3 tools/dev/motions/build_proxy.py /home/claude/work/rig/real.json /tmp/realproxy/characters`.
Review tool: `tests/pose_review.tscn` (--mode=check numbers for all 25; --mode=sheet pictures).
Baseline: 38 of 60 motions hid more than 12% of a face; after the pass: 12, all brief. st_wild (a boxer's guard,
fists at the chin) is what he saw as "crossed arms" at the start and on the victory screen: replace that stance.
11. (1:50 PM) His brother: buying a deck that has a card you already own did not add it. Confirmed in
   `Collection.buy_deck` (it took the larger of the two counts). FIXED: the deck's copies are added to yours, up to 3.
   (`_grant_decks` on load still only makes sure you have at least what the decks you own need.) Add a unit test.
12. (2:07 PM, photo e057fe36-image.jpg, his brother, Windows) On the "TODO LO QUE TE SALIÓ" screen after opening 10
   packs (50 cards), about 22 of the cards are blank white rectangles (the rarity and ¡NUEVA! labels are there, the
   picture is not). Suspect the same cause as item 9: pictures held in memory without limit (texture cache), so the
   card pictures stop loading and the frame rate drops. Check scripts/core/cards.gd (cache, eviction), the pack
   summary's loading, and what a missing/failed picture shows (it should never be a white box).
13. (2:23 PM, his brother) Picking a card from the Deck in a duel (a search): with two copies of a card in the Deck
   the pop-up shows it once. Raul: "if you have two, it's nice that it shows two". Show every copy (or at least the
   count). Look at duel_hud.gd (options grid about line 2100), card_picker.gd, and where the list is made unique.
MEMORY (items 9, 12, and Raul 2:10 PM "check for any leaks"): three real causes found.
 a. card_db.gd kept every card face forever at 813x1185 (4 MB each): now 512 wide, the last 200 only; full size
    (`get_face(id, true)`) for the five large views, the last 12. Made-here faces once each (`_made_faces`).
 b. Avatars._stages kept a whole model behind every portrait ever shown (3 x 2048 textures each, 50-60 MB): now
    `_trim_stages` (the 4 most recent keep theirs, others let go after 12 s unasked; `_restage` brings one back).
 c. dropped-in model textures: `_fit_textures` (figures 1024, portraits 2048 color, 1024 the rest).
 Test: `godot --headless --path . res://tests/duel_leak.tscn -- --autoplay --duels=5 --assets=/tmp/realfit`
 BEFORE: nodes 42 -> 1745 after 5 duels, static memory 146 -> 650 MB. (after: see below)


#### 0.63.1 notes of Nov 20, late afternoon (what was done, how it was checked, what was NOT)
- Items 1-5, 8 (poses): arm pass + hand-made motions (see above). Final `pose_review --mode=check` on the 25 real skeletons:
  6 motions still hide more than 12% of a face on at least one model for a moment (stomp 69% pegasus, cheer_one 34% jack,
  agree 31% kaiba, punch_pose 20% alexis, head_hold 14%, scratch 14%). stomp and agree are OUT of duels (TALK_MOVES:
  destroyed/negated -> back_off, second -> nod, chain -> "-"). cheer_one (kind win), punch_pose (joey, yuma, wild face-off),
  head_hold (meant to hold the head) and scratch stay. They are still used in the world (star_life, street_duels).
- Item 6 pain sounds: Voices.pain + duel_scene._ouch (small needs talk > 0, 300+ damage, 4 s apart; big 2000+; last = lethal).
  A duelist's "hurt" line waits for their own cry (say_kind wait). 48 Spanish files in voices/es; English: in todo.json.
- Item 7: `_decided` (set in the "lp" event when LP <= 0) + Voices.hush(); _lumen/_talk refuse everything but LAST_WORDS.
- Item 9/12 + "check for leaks": card_db caps (FACE 130 at 512 wide, THUMB 240 at 256, FULL 6, ART 48), Avatars._trim_stages
  (STAGE_MODELS 4, idle 12 s, not shown), _fit_textures. Tests: tests/duel_leak.tscn (--keep=1 --rest --blame --orphans),
  tests/screens_leak.tscn (every big screen + the world, 4 rounds: flat), tests/editor_open.tscn. Stand-in pictures for tests:
  /tmp/fakecards (48 made-up jpgs of the real size hard-linked to card ids), /tmp/realfit/cards.
  One true leak found and fixed: a Label never added to the tree (duel_hud _inspect_stats), one per duel.
  NOT measured: a real graphics card (all numbers are headless RAM), and Windows.
  Still held on purpose after leaving the world: its model and mesh caches (about 560 MB headless; flat across reloads).
- Item 10: CardSearch NICKNAMES + initials (3 to 6 letters). Item 11: Collection.buy_deck + test in test_runner (_test_0631).
- Item 13 (deck search shows a card once): NOT reproduced. `--pick-debug` prints what the engine offers; a card with 3 copies
  came up 3 times and the picker draws one tile per entry. Waiting for the card name if it happens again.
- Item 14: deck_builder tiles are shells; _grid_tick fills near the view (Cards.thumb_later on worker threads), empties far ones.
- Extra reports the same afternoon: Destiny Draw skipped a turn (NOT reproduced: `--destiny-debug` says no three times and
  the offer came back every turn); Accumulated Fortune (engine right; ocg_table CHAIN_CARDS asks at every link; the brother
  had the switch ON, so his case is most likely the opponent's own Jar of Greed in the chain; chains are now printed to the
  log as "CHAIN n links [...] | you may add [...]"); Exodia show cut off (skip was any key/click/wheel; now Esc/Enter/Space/pad
  after 1 s, in exodia_show.gd and win_show.gd).
- A 0.6 s hitch about 2 s after the game starts shows in every headless test (not from any screen; not looked into).
- SHIPPED 0.63.1 at 4:50 PM Nov 20 (commit 35fb90e, pushed). Installed on the Mac with inst.sh (mac identical, 0.63.1, windows
  identical). Windows zip is 431 MB now: sent in the chat as Crossroads-0.63.1-windows.part1/.part2 (split -b 215m) with the
  copy /b line. device_commit_files needs a fileUuid from SendUserFile (a stagedPath under outputs was refused with HTTP 400).
  Suite: TESTS DONE failures 0, CARD CHECK 8415 problems 0, positions 206 pass (6 with none), VOICE OVERLAP PASS, LINE NAMES
  PASS, CHAIN CHECK PASS. Next: English voices (1,243 left, next batch 98), 0.64.0 when complete.
- CI (GitHub build.yml) runs tests/test_runner.tscn with NO card data folder: a test must not look cards up by name there (NAME_TO_ID is nearly empty). Check with HOME=/tmp/cihome XDG_DATA_HOME=/tmp/cihome/.local/share before pushing a new test.

#### 0.63.2 (Nov 20, evening): the chain strip
- Asked for by Raul's brother ("like Master Duel": chains go by too fast to read). Raul said go at 5:14 PM.
- scripts/duel/chain_strip.gd (a Control made by hud.chain_strip()), driven from duel_scene._play_event: chain_link ->
  link(n, p, card, hold) (big in the middle, then into the strip), chain_solving -> solving(n, hold), chain_negated ->
  negated(n), chain_solved -> solved(n), chain_end -> clear(). Settings.chain_pace (0 Normal, 1 Slower, 2 Fast).
  Not shown for a chain of one, nor in autoplay. Yours left / rival's right (ZIG), newest glows gold (halo).
- Dev: `--demo-chain` plays a 4-card chain with link 2 negated through the real event code; add `--demo-slow` to photograph
  it under xvfb. Preview sent to Raul: work/out/chain_strip_preview.png.
- From the brother's notes (written with another AI, taken with a grain of salt): zigzag by owner, strong glow on the new
  card, text that updates as each card is chained. NOT taken: giant cards sitting in the middle the whole time (the table
  must stay visible to decide a response).
- SHIPPED 0.63.2 at 5:50 PM Nov 20 (commit 2087fd6, pushed, installed on the Mac, Windows parts in the chat). Suite all pass.

#### 0.64.0 (Nov 20, night): Replays
- Raul's idea at 6:25 PM ("save them, replay later, share with a friend"), go at 6:27 PM. 0.64.0 is now REPLAYS; the
  English voices come in whatever build is next when they are all made (1,143 left after batch 102, next batch 103).
- Raul's rules for it: (1) "favorito", not the word "estrella" (it is a drawn star icon button, RoundButton "star"/"star_on");
  (2) the game version must NOT matter: "las versiones cambian constantes, el objetivo no es encontrar bugs sino ver la
  repetición"; (3) delete asks first and stands apart from the favorite; (4) a replay from a later version may name cards,
  characters or effects this version does not have: "ten algo in place para eso".
- HOW: a replay is a RECORD, not a re-run. OcgDuel.tape = one entry per engine step ({"m": normalized messages, "s": status,
  and "q"/"c" = the table snapshot, only when it changed}). Playback: OcgDuel.playback = true, no engine handle at all;
  OcgTable.loop() calls _replay_answer(m) (pacing, the Destiny Draw show) then d.feed(tape[n]) -> _apply() (the same code a
  live step goes through). The recorded answers are still in the file but only used for pacing.
- scripts/core/replays.gd (class Replays): FORMAT 3. File = <Crossroads Data>/Replays/*.cxr (user://Replays with no data
  folder), zstd, TWO store_var: first the HEAD (format, game, when, date, keep, names, result, cfg, lp, steps), then the
  body (setup, answers, tape, cards). list() reads heads only. KEEP 30 non-favorites. EVERY FUTURE FORMAT MUST KEEP THE
  HEAD AS THE FIRST VAR: an older game lists a newer file from it (grey row, "made with a newer version").
- Other versions (Replays.settle, called by config_for and again at the table): "cards" in the file = OcgDuel.book, every
  card the duel saw as Replays.slim(data) (+ "es" Spanish text). A card this game does not know goes into CardData.GUEST
  (get_card reads it after CARDS/EXT; cleared at the next live duel) and CardText.guest(). Unknown duelist -> Replays.STAND_IN
  ("street_duelist") with the replay's name; bad coat/deck key erased; field and music already fall back by themselves.
  Unknown/broken messages in a tape are skipped (_apply checks each one). If playback stops with steps unread, or nothing
  moves for REPLAY_STALL (100 s of duel time; duel_scene._replay_tick), _replay_bail(): the recorded result, no outro, and
  the end panel says this version could not show it to the end.
- Table: duel_scene._replay_ui / _replay_tick / _replay_end / _replay_bail, scripts/duel/replay_bar.gd (pause, 1x/2x/4x,
  to the next turn = 12x until the turn changes, both hands = hud.set_opp_hand, leave). Engine.time_scale does the speed;
  Voices.muted above 1x. A replay writes nothing: no save, no rewards, no WorldClock, no records (_finish returns into
  _replay_end before any of it). Results screen "Watch the replay" only in the plain ending (not story/match/gauntlet).
- Screen: scripts/menu/replay_list.gd (ReplayList), main menu round button "replay", Router --open=replays / replay-last.
- Tests: tests/replay_check.tscn (`-- --human-test --duels=N --speed=10 --assets=/tmp/realfit`, every 5th duel is
  surrendered; plays each duel, replays it from its file, compares winner, turn and a hash of every event), and
  tests/replay_mangle.tscn (makes "a replay from another version": unknown duelist/field/song, six unknown cards, junk in
  the tape, a later-format file, a rubbish file). Dev flags: --replay-hands, --replay-speed=N.
  NOT in CI's test_runner (they need the card data folder). Back up the profile before replay_check (it plays real duels).
- Looks, after Raul's notes: favorite = round star button; delete = round "trash" RoundButton (red on hover) right beside
  it with the same gap ("that space there" between star and Delete did not look good); delete still asks first.
- ocg_table.prepare writes the opponent and player keys into rec["cfg"] outright (a duel started without naming the
  opponent had no picture in the list).
- Checked: replay_check 7/7 (old code), 6/6 with 3 surrenders, 4/4 in the suite, 2/2 Turbo Duels, 5 duels with the same
  pairing = nodes flat at 154 (memory still creeps ~10 MB a duel while the capped picture caches fill); the mangled
  "other version" replay plays to its end with 0 script errors; watching from the results screen (--result-action=
  watch_replay) MATCH; profile files identical before/after watching (only settings.cfg's card_folder from the dev flag).
  NOT checked: a special-win (Exodia) replay, a Match with side decking, a story duel's replay, a replay on Windows
  played from a Mac file (same format, no reason to differ), the stall bail-out on a real stuck recording (only the
  "steps left unread" path and the code review), real GPU, real card pictures.
- SHIPPED 0.64.0 at about 8:15 PM Nov 20 (commits 65b7d4e + c10d850, pushed). Installed on the Mac (mac identical, 0.64.0,
  windows identical). Windows parts in the chat (only the .exe changed). Suite: TESTS DONE failures 0 (also with an
  empty HOME, as on GitHub), CARD CHECK 8415 problems 0, positions 206 pass (6 with none), VOICE OVERLAP PASS, LINE NAMES
  PASS, CHAIN CHECK PASS, REPLAY CHECK 4 of 4 PASS, OTHER-VERSION REPLAY ended with 0 script errors.
  Voice check-in scheduled for 8:30 PM (trig_01GfKEAnw8gHGQaqqFmJAZ4y): batch 103 onward.

#### 0.64.1 (Nov 20, night): favorite at the end of a duel, name a replay
- Raul at 8:28 PM: a way to favorite the replay on the screen at the end of ANY duel; at 8:29 PM: rename them, and the
  name must be the actual file's name on the computer (to share it with a name).
- hud.favorite_toggle(path, watch) = star RoundButton + words (a clickable label); in show_result for every branch when
  stats["replay_path"] != "", and in show_replay_over. With watch = true (the plain ending only) it also holds the
  "Watch the replay" button: FOUR buttons in the results bar ran off the right edge in 0.64.0 (found in a picture).
- Replays.rename(path, name): renames the FILE (DirAccess.rename_absolute), cleans what a file name cannot hold, " (2)"
  when taken. Replays.title_of(file): "" when the name is the game's own pattern (date time vs X (won|lost|draw)),
  else the file's base name, so a rename in Finder/Explorer shows too. _trim keeps named replays like favorites.
  replay_list: RoundButton "pencil" -> _ask_name (LineEdit, Enter saves). Dev: --replay-rename, --result-replay.
- test_runner _test_0640 covers file round trip, other-version settle, later format, rubbish, title_of and rename.
- SHIPPED 0.64.1 at about 9:08 PM Nov 20 (commit a1dda47, pushed). Installed on the Mac (mac identical, 0.64.1, windows
  identical). Windows parts in the chat (only the .exe changed). Suite all pass (same lines as 0.64.0, REPLAY CHECK 4 of 4,
  test_runner also with an empty HOME). Seen in pictures: the results screen with the star + Watch (plain ending only),
  the Replays screen with the pencil, the naming box. NOT seen: the star on a Story/Match results screen (same code path,
  added for every branch), typing a name by hand in the box (the rename itself is covered by test_runner).
  Voices: batch 103 taken, waits to be packed; next 104; check-in trig_015LL1C4Qx5PTSKg274jW2ig at 10:01 PM.

#### 0.64.2 (Nov 20, late night): seven fixes Raul sent one by one, go at 9:41 PM (list: /home/claude/work/next_build_list.md)
1. Photo of his own duelist with the arms in the body = `g_st_kind` (the "kind" stance, hands at the belly; default
   style "Pick for me"). Reproduced here: `--look=0,1,1,1,2 --duel --skip-opening --first=me --rider-shot=0 --pose=st_kind`
   (/tmp/poserun.sh <prefix> <look> <poses> makes a sheet of the plate portrait). DuelBoard no longer calls stand_as for
   "kind" (the calm stand).
2. Jaden "holding something" = the made stance `g_st_wild`. ALL held stances are now made motions with NO hand keys
   (arms hang as in the calm stand; chest twist/lean + head only): g_st_wild, g_st_cocky, g_st_dark, g_st_cool in
   Avatars.MADE_MOTIONS (the recorded g_st_*.res files are no longer used). Rule: a HELD pose never puts hands in front
   of the body.
   Body clearance for every motion: Avatars._body_stats measures the trunk from the skin (12 rows from the shoulders
   to below the hips: front, side-front, back, half width; arms and head left out), `_off_body` pushes the wrist so
   wrist/palm/fingertips/two forearm points are out of it (forward; backward behind the back; a little sideways when
   hanging beside the hips), called in `_arm_wants` (recorded clips; not while the chest is bent over) and in
   `_made_motion`; `_off_face` runs again after it. `Avatars.body_clear = false` turns it off.
   Outside check: `tests/pose_review.tscn --mode=check [--clear=off]` now also prints BODY CHECK (hand/forearm points
   against the REAL models' trunk boxes from rig/real.json). Off: 22 motions deeper than 3 cm, st_kind 13.5 cm in 100%
   of its frames. On: 16 motions, all brief (st_kind 8% and no longer used; fo_bow 22% is a bow, left alone).
3. RoundButton "star_on": dark fill + gold rim, also hovered. hud.favorite_toggle sits on a dark strip.
4. "RIVAL" + drawn face: roam_scene._start_duel used the npc id as the opponent key; 39 of 69 world duelists have no
   character sheet. Now: cfg "opponent_name" (their own name) + "opponent_model"; Avatars.look_as[id] = model (path_for
   reads it), set in duel_scene before the board and in Replays.settle; CFG_KEEP has opponent_model.
   `tests/world_duelists.tscn` = WORLD DUELISTS: 69 duelists, 0 unknown. Dev: `--opp=student_a --oppmodel=student_girl`.
5. main_menu: credit line starts after the row of round buttons (_rounds_end).
6. roam_extras "ON YOUR LIST": Tab/R3 always toggles; small form is a chip; Settings.roam_list_small. Dev: `--errands=dom_card:1`.
7. hud.show_result: fit runs on every v.resized (deferred), shrinks around the point that centers the column in the
   SCREEN (the CenterContainer grows with its child and pins a too-tall child to its top). Dev: `--result-long`,
   `--result-replay`, `--fit-debug`.
- SHIPPED 0.64.2 at about 11:00 PM Nov 20 (commit 928f843, pushed). Installed on the Mac (mac identical, 0.64.2, windows
  identical). Windows parts in the chat with the join+unzip line (tar; untested on Windows). Only the .exe changed.
  Suite: TESTS DONE failures 0 (also with an empty HOME), CARD CHECK 8415 problems 0, positions 206 pass (6 with none),
  VOICE OVERLAP PASS, LINE NAMES PASS, CHAIN CHECK PASS, REPLAY CHECK 4 of 4, OTHER-VERSION REPLAY ended 0 errors,
  WORLD DUELISTS 69/0 unknown, POSE CHECK 7 motions hide >12% of a face (was 6: fo_glove on a body that never uses it),
  BODY CHECK 16 motions deeper than 3 cm, all brief (was 22, with the held kind stance in 100% of its frames).
  Seen in pictures here: the hero (Academy Blazer, Teen and Kid) standing and in think/draw; results long case fits;
  list box open + chip; menu credit; a world duelist's plate. NOT seen: his 25 real models (numbers only, from their
  trunk boxes); the new stances on anyone but the hero; the star hovered; rooms' duelists (more_rooms) in a duel.
  Raul also asked: replays = favorites + 30 (yes, already; named ones are kept too); what "En tu lista" is (an errand).
  Voices: batch 103 taken, waits to be packed; next 104.
- RULE from Raul (11:28 PM Nov 20): "script for windows? please always include it". The join+unzip line goes in the
  TEXT of the final report of every build, in a code block (not only in the caption of the files): he missed it there.

#### NEXT BIG THING (plan sent 11:55 PM Nov 20, NO GO YET): "Academia de Duelos", a second full story
- Plan doc (Spanish): doc 3534f9ac-5c2d-40e4-a3c0-56baa12a70e3, https://claude.ai/artifact/7a5DbXFPyc47zxYXD7BQhg
  ("Crossroads: Academia de Duelos, el plan"; body node 2a29b44e-9fa3). Raul's ask (11:39 PM): a whole GX-style
  story mode of its own (new student, entrance exam, Red -> Yellow -> Blue -> best of the Academy -> pro), with
  freedom (classes, points, missions, exam when you choose), CINEMATICS + dialogues with voices and captions, original
  characters plus the GX ones he has; plan in Spanish for him to review. 11:43 PM: keep today's Academy mode reachable
  as "classic", a little hidden, with a "going away soon" note.
- Plan in short: 4 acts (Rojo, Amarillo, Azul, Liga Pro), 22 chapters; mystery of a class erased ten years ago, villain
  Silas Crane (Liga Apex) and his masked "Sin Rostro"; originals Nico, Mika, Bruno, Dante, Octavia, Sato, Brandt, Holt,
  Vera Lux, Dona Remedios. Five builds 0.65.0 (foundations + prologue + ch.1) to 0.69.0. Voices: Spanish first, by act
  (about 84,000 credits per language, estimates). Existing scripts/core/academy.gd (448 lines: dorms, class duels,
  Friday exam, assignments, merit, standings, tournament) is the "classic" mode.
- WAITING for his yes before building anything. His open decisions are the checklist at the end of the doc.
- PLAN CHANGED with Raul, 11:47 PM to midnight (the doc is the truth; the short summary above is the FIRST version):
  * Story is now COMPETITION, not a mystery: "the Academy was number one and is now last of four". Liga de Academias by
    teams (Academia de Duelos, Boreal, del Sol, Apex = Crane's private academy that buys the best with scholarships).
    Red: save the dorm in the Dorm Cup + team tryouts (you are the reserve). Yellow: first League match vs Boreal (Irina
    Volkova), Crane's offer, Dante leaves for Apex. Blue: captain, match vs del Sol (Leo Brasa), Torneo de la Corona vs
    Zane, final vs Apex (Selene Varga, Dante). Pro: ladder, Aster, Zane, Vera Lux. No masked duelists, no "apagados".
    The Old Dorm is an OPTIONAL night side story of 5 duels.
  * 4 more GX characters as slots with generic stand-ins (he drops his own Meshy models into characters/ as crowler,
    dorothy, sheppard, bastion): Crowler (Theory teacher, head of Blue, Ancient Gear; does the ENTRANCE exam and every
    promotion exam: Raul asked for that, "not the same as the anime but similar"), Dorothy (shop), Sheppard (headmaster),
    Bastion (team strategist). Originals now: Nico, Mika, Bruno, Dante, Octavia, Sato, Crane, Irina, Leo, Selene, Vera.
  * BIGGEST EFFORT = cinematics, conversations, voices ("eso le da vida al juego"); cinematics also explain how the
    world works on day one (no text tutorials); about 45 cinematics; voices from the first build (Spanish), about
    96,000 credits per language (estimate).
  * Everything new belongs to the WORLD (interiors, students, classes also in Free Roam and the main Story).
  * In the Academy you always wear your dorm's uniform (red, yellow, blue); own clothes again in the Pro League.
  * Today's Academy mode stays reachable as "Academia clasica", a little hidden, with a "going away soon" note.
  STILL NO GO to build (asked four times; he kept refining the plan). Do not start 0.65.0 without his yes.
- PLAN, THIRD REVISION (midnight to 12:20 AM Nov 21, doc rev 128; the doc is the truth):
  * 28 chapters (Rojo 1-7, Amarillo 8-15, Azul 16-23, Liga Pro 24-28), about 75 story duels, about 60 cinematics.
    New chapters: 4 Torneo de Novatos (final vs Dante can be lost), 10 Festival de las Linternas (lightning tourney,
    choose who you watch the lanterns with), 11 Aster's exhibition (can be lost), 17 the trip to the city (Selene first
    time), 19 playable flashback (you play Sato's old deck vs young Crane: the Corona final of ten years ago, for the
    single pro seat), 26 "La mala racha" (choose your second). Chazz is fought three times (8, 16, 20). Final (22):
    Bastion gives his seat to Jaden; your duel is Dante best of three, or Selene if Dante left Apex at the lighthouse.
    Losing to del Sol (18) leads to an extra tie-break chapter vs Boreal. Only the League champion gets a direct pro
    seat (Zane goes pro through the qualifiers).
  * Subplots table + "what changes with what you do" (losable duels, who you train in ch.14 = Mika / Octavia / Syrus,
    the lighthouse, three threads per act in any order). A LITTLE romance: quiet scenes with whoever you are closest to,
    ONLY between classmates, never adults, nothing more than that; can stay friendship.
  * Night story REPLACED (he found the ghost-dorm one weak; approved the new one): "el Circulo de Medianoche", a secret
    student league at night in the Old Dorm, masks and nicknames, no jackets, a different house rule each night
    (4,000 LP, three-card hand, random lent deck, swap decks), 12 duels in three ranks (Vela, Farol, Medianoche), one
    rank per act. Nico is its secret announcer, Mika plays masked, Octavia under a nickname, an Apex scout in Act 2,
    Crowler hunts it, Sato founded it, and the unbeaten champion "Don Nadie" is Bruno the cook.
  * NEW SECTION Decks y dificultad (his ask): every duelist is as strong as he IS, not as the chapter needs. Stars 1-5
    map to DeckTiers versions (starter / standard / full). Elite (Zane, Jaden, Aster, Sato, Vera Lux, Don Nadie) play
    Full and think at Extreme from day one, whenever you challenge them (beating Zane early = trophy + he remembers).
    Your year's students go up a version per act. GX character decks stay as they are. Crowler has three decks (exam
    deck, exam deck + a rule against you, his real one). Story difficulty setting moves versions like the main Story.
    PROPOSAL waiting for his answer: you start from zero in the Academy (one of three novice decks picked on the
    ferry, an Academy collection of its own that joins the main one at graduation), with a switch to bring the full
    collection (rivals one step up). Tuning by the auto-player: 20 runs per story duel, win-rate targets.
  * NEW SECTION Guardado (his ask): inside the normal save (same 5 slots, same Crossroads Data, same autosave; one more
    file in Saves.FILES). Autosave on sleeping, after each duel and story scene, merits, missions, entering places,
    quitting. Worst case you lose the scene in progress. Write-aside-then-replace with the previous copy kept. Old
    saves open the new Academy at the prologue; Academia clasica progress untouched. Tests: 30 forced kills.
  * YOUR CHARACTER SPEAKS normally, voiced (decided 12:15 AM): chosen answers are said aloud. About 250 lines x the four
    player voices.
  * VOICES: his ElevenLabs account is now PRO: 662,211 credits, 0 used, resets Dec 21 2026, 160 voice slots (was 30
    and full). ORDER HE SET: (1) finish the English of the normal duels, (2) the Academy in Spanish CHAPTER BY CHAPTER
    with each build (make the chapter, then try its voices at once; if the daily cap closes, keep going in rounds as
    before and the build does not wait), (3) the Academy in English only when ALL the Spanish is done. Estimates per
    language: 2,720 lines / 196,000 credits (cinematics 52k, dialogues 64k, Circulo 6k, duel lines 4k, player 70k).
    Whether the daily line cap changed with the new plan is NOT known yet: only generating shows it.
  * Asked him at 12:15 AM whether "ahora el capitulo 1" is the yes for 0.65.0. Do not start without it.
  * 12:16 AM (doc rev 132): LUMEN gets a proper introduction and her own thread (his ask: "nothing left unexplained,
    everything spoken, a game that looks like a series"): a blank card in your novice deck on the ferry, she appears on
    the railing and says who she is; Jaden explains spirits in ch.1; Sheppard's History class tells the legend; one of
    her blank cards fills in per act and joins your deck; her last blank card goes to the new student in the epilogue.
    New rules in "Cinematicas y dialogos": every character and every system gets a spoken introduction scene, nothing
    happens off screen, every chapter is an episode (opening scene + title, free play, big duel, closing scene).
    About 70 cinematics. FREE CHAT IS VOICED TOO now. Voice estimate per language: 3,420 lines / 244,000 credits;
    with the pending English (26,000) about 514,000 of the 662,211.
  * 12:18 AM (doc rev 134): DECK DECIDED by Raul: at the start of an Academy game you pick "Academia" (recommended:
    novice deck, everything bought and improved inside the Academy, shop packs at the act's level) or "Libre" (your
    own decks and main collection, build a deck in any other world and bring it; rivals one step up). Can be switched
    from your room. NEW SECTION "Modo admin" (his ask: plan what admin does here): with the existing admin mode
    (Saves.admin, PIN, real save put aside) a panel in your room: jump to any chapter, watch any cinematic, any deck,
    set dorm / merits / day / time of day, end the duel won or lost, change the choices (lighthouse, who you trained,
    Dante, your second), bonds, any Circulo rank and house rule, skip requirements, a mark on lines with no voice yet.
    Outside admin none of it exists.
- **GO GIVEN, 12:23 AM Nov 21** ("Arranca con todo... no hagas un solo build y pares, sigue haciendo todo sin parar... trata
  de no poner ningun prompt que necesite yo dar algun permiso... puedes usar Blender en la Mac... te doy permiso para usar
  todo"). He went to sleep. Work NON-STOP: 0.65.0, then 0.66.0 and on, each build shipped (Mac install + Windows parts in
  the chat + the join line in the report), no stopping between builds, NO tool that raises a permission prompt
  (no folder-access or delete-permission requests). Meshy: 5,171 credits, allowed for the 11 ORIGINAL characters and
  interior pieces (never the shows' characters). ElevenLabs Pro. Voices order: English backlog, then Academy Spanish
  chapter by chapter, then Academy English. Batch 105 taken whole at 12:27 AM (next 106; nothing packed since 104).
  0.65.0 design decisions (mine, see the code): Academy chapters are StoryDirector scripts with ids "ac_*" in
  scripts/story/campus_data.gd; their progress + the campus state live in campus.cfg (CampusProgress / Campus).

#### 0.65.0 IN PROGRESS (started 12:25 AM Nov 21; state at 1:15 AM). READ THIS FIRST AFTER A CONTEXT BREAK.
Raul sleeps; work non-stop; finish each piece COMPLETELY (polished, with audio) before the next; his extra asks tonight:
always a small card on screen with the next step + an agenda/calendar (done: CampusLife), New game / Continue / Load
(done: CampusGate), admin "win / lose this duel" in the duel's Esc menu (done), decks+difficulty by who the duelist is.
WRITTEN AND COMPILING (commit 550b524 + later local work, NOT pushed yet: push only when the test suite passes):
- scripts/core/campus.gd (Campus: campus.cfg state, enter/leave/go/island/new_game, merits + feed, time, bonds, missions)
- scripts/story/campus_progress.gd (the director's place + memory for ac_* chapters, same file, section "story")
- scripts/story/campus_data.gd (CHAPTERS, WEEK_PLAN, MISSIONS, places, SCRIPTS ac_prologue + ac_ch1, English source)
- scripts/core/es_campus.gd (Spanish, generated by /home/claude/work/campus: need.json + es_list.py -> es_all.json; Loc loads it)
- scripts/roam/campus_life.gd (HUD card under the DP purse, N / d-pad down = agenda with week calendar, bed, mission
  board, admin block), scripts/menu/campus_gate.gd (the Academy door; classic hub via the small link at the bottom)
- story_director.gd: static `campus`, `_prog()` / `_book()`, voiced lines in `_say` (Voices.say, auto-advance when
  `_cine` or "auto"), steps "cine", "merits", "campus" {sleep, part, dorm, bond, trophy, card}, "pick_deck", shot "vo",
  `_end_campus` (end step keys: "pay" merits, "then": "next", "wake"); choices are said aloud by the player in campus.
  NOTE: a step with key "merits" IS a merits step, so an "end" step must use "pay".
- collection.gd: `path` + `switch_file()` (Academy collection = campus_cards.cfg); Saves.FILES has both campus files.
- voices.gd: OWN voices list (nico, mika, bruno, sato, crowler, sheppard, dorothy, bastion, dante...), Voices.talking().
- characters.gd STORY_CAST + avatars STANDINS/UNIFORMS for nico, mika, bruno, sato, crowler, sheppard, dorothy, bastion,
  dante. academy_builder.gd `_build_ferry()` at (0,0,230). roam_scene: CampusLife, Campus tod, `_dress_player` jacket.
- duel pause menu: "Admin: win / lose this duel" (duel_hud.show_pause, duel_scene._on_pause_action).
- router dev flags: --campus=new|libre|go|island|ac_ch1[:step], --open=campus. Auto-play test:
  `HOME=/tmp/ph XDG_DATA_HOME=/tmp/ph/.local/share godot --headless --path . -- --assets=/tmp/realfit --lang=es
  --skip-opening --campus=new --story-auto --story-quit` (save files of that profile: /tmp/ph/.local/share/Crossroads/).
  Both chapters auto-play to STORY END with no script errors. Pictures: xvfb 800x450 is VERY slow on the island
  (4-6 min to the first frame): run in the background with a long timeout (/tmp/pi profile, --story-shots=all).
STILL TO DO for 0.65.0: look at the story pictures (ferry, exam, dorm, assembly, cliff) and fix staging; residents in
free roam (Sato, Bruno, Nico, Mika, Dorothy as people on the island, with duels); island default spawn = your room;
NPC duel difficulty by stars and +1 in "libre"; voices (see PROCEDURE.md: 8 Spanish voices saved; lines of prologue +
ch1 = about 130 others + 17 player x4 + 20 Lumen x3: build campus todo, generate AFTER the English backlog, pack,
split into voices/es/<voice>/); Meshy models for nico, mika, bruno, sato; tests (forced-kill save test, old save load,
replay of an Academy duel, CI suite, memory); README "What is in 0.65.0"; bump; ship; report in Spanish with the
Windows join line. Then 0.66.0 (Act 1: chapters 2-7, classes, Dorm Cup, Torneo de Novatos, Circulo rank 1).

#### 0.65.0 STATE AT 4:00 AM Nov 21 (read after the block above; this is newer)
- VOICES: English duel voices COMPLETE and built in (voices/en, 1,577 files; wip/en gone). Academy prologue + ch1 in
  Spanish complete (238 files, voices/es now 1,815; folders bruno, crowler, dante, dorothy, mika, nico, sato, sheppard).
  How: work/voices/PROCEDURE.md (last notes). Next batch number 173. `_test_campus` fails if a written Academy line has
  no Spanish file ("UNVOICED" lines in the log name them). Overlap test PASS.
- MODELS (Meshy, 6 x 29 = 174 credits: image nano-banana-pro t-pose 9, image-to-3d meshy-t2.5 smart-topology 15000 +
  meshy-n1 15, rig 5; ids in work/meshy_ids.md): nico, mika, bruno, sato, dante (originals) and elder_m (a generic
  older gentleman: the stand-in for the `sheppard` slot, deliberately not a lookalike) are bundled in
  assets/models/people. Rigged GLBs were downloaded with Blender's urllib on his Mac into
  Downloads/Yu-Gi-Oh! Crossroads/meshy_work/<key>.glb (+ <key>.png design), staged, copied.
  Avatars.PAINTED = nico, mika, bruno, dante: bundled models drawn in plain clothes that take the painted dorm
  jacket like a stand-in (`takes_jacket`). Sato wears her own clothes. A plain-clothes portrait has its own cache
  key ("<key>@plain").
- STAGING checked in pictures with the new models: ferry, dock, exam in the hall (crowler/sato/dante/nico), Red common
  room (Bruno clear of the TV), assembly, cliff, room. Both chapters auto-play to the end with every line "said".
- SAVES: campus.cfg is written atomically; killed with -9 in the middle of chapter 1, the next start carries on at the
  same step and finishes (test profile /tmp/pk).
- Plan doc rev 141: merits are never spent (packs cost Duel Points), six GX duelists keep their duel voice, Lumen x3.
- CI note: the single SCRIPT ERROR in `_test_vault` ('number 39: utopia') is the test profile having no card database
  (NAME_TO_ID is filled from the downloaded cards.json); it was there before tonight and is not a game error.
- NOT DONE in 0.65.0 (say so in the report): rival decks by dorm stars / +1 in "libre"; Academy English voices;
  models for crowler, dorothy, sheppard, bastion are Raul's.

#### 0.65.1 STATE (Nov 21, morning; newer than the block above)
- CHAPTER 2 "Last of Four" (ac_ch2) is written, voiced and staged: room -> breakfast -> free walk (Dorothy, Mika,
  optional) -> the League assembly in ac_hall (Sheppard, Crane, Octavia reads the council's vote, Dante vs Nico as a
  `clash`) -> outside the main building (a Blue student mocks: the chapter's duel, must be won) -> Red common room
  (Sato's plan) -> room at night (Crane's card, a choice) -> sleep. ac_ch3 "Mika Cannot" is named in CHAPTERS, no script yet.
- NEW STORY KEYS: {"campus": {"morning": true}} (a chapter that opens in the morning, started later in the day, moves
  to the next morning) and {"campus": {"cup": true}} (opens the Dorm Cup). `_clash` now SPEAKS each beat's line with
  the duelist's voice and holds the band for the line's length.
- DORM CUP (scripts/core/campus.gd, "the Dorm Cup"): campus.cfg "cup" = {"open", "pts": [red, yellow, blue], "since"}.
  CUP_START [2, 5, 9]; every new day CUP_DAILY adds [1|2, 3|4, 5|6|5]; `duel_result(won, stars, their)` -> `cup_score`
  adds clamp(stars, 1, 5) to your dorm when `their` is another dorm (roam_scene passes the NPC's "dorm", or the
  jacket of its "char" from Avatars.UNIFORMS). Agenda section + HUD line (`cup_line`) + pop ("cup" kind in Campus.feed)
  + two missions (kind "cup"). The Saturday final and what the table means for the story are chapter 6's job:
  read `Campus.cup_points()` there. CampusData.CLASSES_OPEN = false keeps the agenda saying "free time".
- PEOPLE: octavia and crane are in Characters, Voices.OWN (Spanish voices designed: tools/voices/voices.json) and have
  bundled models (Meshy, originals, ids in work/meshy_ids.md; 2 x 29 credits). Octavia is in Avatars.PAINTED (blue
  jacket painted on). Octavia has NO deck or duel lines yet: give her both (and record her duel lines in her own
  voice: add her to new_lines.json "own_duelists") before she is ever an opponent (chapter 6).
- The mocking Blue student is the generic `blue_student` (voice cocky_m), on purpose: no new named character.
- SPANISH: Sheppard is "el director" everywhere (never "Canciller").
- VOICES: 358 duel lines for nico/crowler/mika/bruno/sato (own_duelists in tools/voices/new_lines.json; build_lines
  gives an OWN duelist's lines to their own voice and skips languages the voice was not designed in) + 146 chapter 2
  files. voices/es = 2,319. Batches 173-199 (199 = four lines redone with "director"). cbuild.py now also reads the
  `clash` beats and choices whose flag has a digit. `_test_campus` checks scene lines, task lines, "vo", choices and
  clash beats for a Spanish voice file AND a Spanish text. Next batch number: 200.

#### 0.65.2 STATE (Nov 21, later that morning; newer than the block above)
- CHAPTER 3 "Mika Cannot" (ac_ch3): the outdoor duel field (CampusData.FIELD = the ground in front of the stage at
  (19, 0, 30); nobody can stand on the stage itself, it is solid) -> Mika forfeits -> your duel against the Yellow
  (generic `yellow_student`, deck_dark_world, must be won) -> free walk (Nico, Bruno optional) -> the beach
  (CampusData.BEACH) -> practice duel against Mika (lose_ok) -> the rematch as a `clash` (Mika wins) -> Crowler
  notices -> room -> Lumen's second card (99200013 Echo Veil). ac_ch4 "The Rookie Tournament" is named, no script.
- NEW: {"campus": {"cup_add": [dorm, n]}} gives Cup points from the story. CampusData.GROWTH {who: [chapters]} +
  Campus.growth(who): one more star on the island per finished chapter (roam_scene._start_duel). Mika grows with ch3.
- VOICES: batches 200-205 (110 files). voices/es = 2,429. Next batch number: 206.
- Magician's Valkyria is only a story beat (Nico's gift, played in the clash): deck_arcane itself was not changed.
- NEW step {"room": pos, "r": 7.5}: bystanders (ambient pairs, island stars) inside that circle step out until the
  camera lets go (StoryDirector._make_room with a radius). Chapter 3's two field scenes use it: an ambient pair
  stood right behind the Yellow. The duel line moved 2 m north (FIELD + (+-2.9, 0, -2.0)) to clear the bench.
- Already in the director, used from 0.65.3 on (chapter 4): {"bracket": {...}} (scripts/story/story_bracket.gd, a
  16-name board between rounds) and {"prize": title, "head", "card", "text"} (the bond banner for a card you won).

#### 0.65.3 STATE (Nov 21, mid-morning; newer than the block above)
- CHAPTER 4 "The Rookie Tournament" (ac_ch4): room -> free walk to the plaza (Bruno, Mika, Jaden optional; CampusData.PLAZA
  = the origin) -> the draw (board) -> round 1 vs `gus` (deck_goblin, diff 0) -> board -> quarterfinal vs `felix`
  (deck_archfiend) -> Mika vs Dante as a `clash` (Dante wins, she leaves him at 1100) -> board -> semifinal vs `nico`
  (deck_warrior) -> board -> final vs `dante` (deck_dragon, standard tier, diff 2, lose_ok, boss) -> branches on
  flags "won"/"lost": trophy rookie_champion / rookie_finalist, `remember` of the same name (chapter 5 on: Dante wants a
  rematch / ignores you), prize card 44095762 / 56120475 -> Octavia announces the tryouts -> Red dorm dinner -> room.
  ac_ch5 "The Tryouts" is named, no script.
- After every duel a bare {"scene": ...} step puts you back among the public (PLAZA + (0.6, 0, 6.2)); without it you
  stayed in the ring and the next duelists walked into you.
- CampusData.ROOKIES = the 16 names in bracket order (character keys, "player", or [name, dorm]); boards are
  {"bracket": {"title", "round", "names": ROOKIES, "wins": [[8], [4], [2], [1]]}} (StoryBracket draws them; the test
  checks they are real brackets). CampusData.TROPHIES names the trophies; the agenda lists them.
- NEW characters `gus`, `felix`, `ivo` (Characters, Avatars.STANDINS + UNIFORMS; voices by personality: wild_m, cocky_m,
  cool_m). Chapter 2's mocking Blue is now `felix` and chapter 3's Yellow is `ivo` (same voice files: a line's file
  depends on its text and voice, not on who says it). cbuild.py's VOICE map has them.
- {"room": ...} now lasts for the scene: it is applied again every time the cutscene camera comes back (after a choice,
  a goal...), and a new scene clears it. {"prize": ...} and {"bracket": ...} are used here for the first time.
- `dante` is in new_lines.json "own_duelists": 73 duel lines in his voice. Octavia still is not (chapter 6).
- GROWTH: nico grows with ac_ch4. Spanish lines must not depend on the player's gender ("mi compañero de cuarto",
  "el campeón" were rewritten); "quiero a Dante" read as romantic and was changed before it was voiced.
- VOICES: batches 206-218 (225 files; 218 = one Octavia line reworded). voices/es = 2,654. Next batch number: 219.

#### 0.65.4 STATE (Nov 21, late morning; newer than the block above)
- CHAPTER 5 "The Tryouts" (ac_ch5): Red dorm breakfast -> free walk to the main building (Mika's notes on the three
  opponents, Syrus on the captain: both optional) -> the arena (ac_hall) -> three duels, ALL lose_ok: `bruno`
  (deck_rock), `bastion` (deck_water), `chazz` (his own deck), standard tier, difficulty 1 -> the list
  ({"roster": {...}}, scripts/story/story_roster.gd: rows [role, key] + "out" rows under a line) -> Sato explains ->
  Octavia (choice) -> Red dorm night -> room. `remember` league_reserve. Lines with "if": "rookie_champion" /
  "rookie_finalist" read what chapter 4 remembered. ac_ch6 "The Cup" is named, no script.
- THE HALL (ac_hall), in STAGE coordinates: columns stand at x = +-3.2, z = 1, 7, 13 (radius 0.5); the indoor duel
  stage is at (-6.2, 5.4) radius 4; benches fill x -13.4..1.0, z 9.4..11.7. Free floor: the middle strip
  (|x| < 2.4) and the east side (x 3.9..8, z 2..9). The audit catches a spot inside a column.
- Bastion: voice qVkoHk0N8IiaTpsfBFzF (tools/voices/voices.json), in "own_duelists". His body is still the stand-in
  duelist_m4 (the same one Ivo wears; they never share a scene) until Raul drops `bastion` into characters.
- batch.py's voice order list needs every own voice (it crashed on "bastion" until it was added there).
- VOICES: batches 219-226 (151 files). Next batch number: 227.

#### 0.65.5 STATE (Nov 21, midday; newer than the block above)
- CHAPTER 6 "The Cup" (ac_ch6): Red dorm morning -> free walk (Mika on Octavia's deck, Jaden asleep on the cliff:
  both optional) -> the arena -> Cup table -> two duels you watch ({"clash"}: jaden beats felix, alexis beats
  syrus) -> you vs `octavia` (deck_barrier, standard, difficulty 2, boss, MUST be won) -> cup_add red 15 + the rule
  -> Cup table -> Sheppard ("if"/"unless": "cup_first") -> Crane, Octavia's motion, choice, a card (32296881) ->
  Red dorm night (Dorothy, Sato "Once.", Crowler announces the exam) -> room. `remember` cup_final_won.
  ac_ch7 "The Exam" is named, no script.
- NEW STORY PIECES: {"cup_table": {"title","sub","gain": {"red": 15},"mark": "red"}} (scripts/story/story_cup.gd,
  reads Campus.cup_points(); snap "cupN"); `_board_step(panel, tag)` is the shared waiting loop for roster and Cup
  table (a panel needs shown_after() and leave()); actor "as": a nameless figure wearing another character's body
  ({"actor": "cup_b1", "as": "blue_student", ...}); campus ops "weekday": 0..6 (jumps to that weekday's morning),
  "cup_floor": dorm (Campus.cup_not_last: lifts a last-placed dorm to one above the next), "cup_flags": true
  (sets flag "cup_first"). TROPHIES cup_final, dorm_cup. WEEK_PLAN: Saturday afternoon is "Dorm Cup final".
- THE HALL, more: something solid stands around STAGE (6.2..7.5, 8) (the audit said so); the Cup cast is in
  /home/claude/work/campus/ch6_apply.py (SPOT list). Ambient students are sent out with
  {"room": STAGE + Vector3(6.5, 0, 6.0), "r": 5.5}.
- Octavia: deck_barrier, ace Voltanis the Adjudicator, own lines, in "own_duelists" (69 duel files). After a change
  to Characters lines: `godot --headless --path . -s tools/voices/dump_lines.gd -- /tmp/x.json`, copy it over
  tools/voices/lines_src.json, then build_lines.py.
- Voice lists can be built before a chapter is in the repo: /tmp/w6/cbuild6.py pattern (a scratch copy of
  campus_data.gd with the chapter applied, es_all merged with the chapter's json).
- VOICES: batches 227-238 (219 files). Next batch number: 239.
- Open: the Cup goes on counting after the "end of term" (no second term yet); the island's generic "Blue Dorm
  Prefect" still stands next to Octavia the prefect.

#### 0.75.0 STATE (Nov 24 night; NEWEST, read this first): Legendary Duels (one GX matchup)
- Raul's idea: famous show matchups with the decks of that moment, pick a side, short scenes before/after, solo and
  online. RULE kept: the scenes and lines are written for this game, never the show's own (no one-to-one recreation).
- scripts/story/legend_data.gd (LegendData): LEGENDS (one now: gx_jaden_chazz_y1), stars per side (win / ace on field /
  by turn N), progress in Saves.u("legends.cfg") (in Saves.FILES). Decks: CardData.NAMED_DECKS legend_jaden_y1,
  legend_chazz_y1 (40 main each; anime-only cards swapped for real ones).
- scripts/menu/legends_gate.gd (LegendsGate, home tile row 1, Router.menu_open "legends"), scripts/menu/legend_scene.gd
  (LegendScene: picture, two portraits, typed lines, Skip/Esc). Duel: story:true, return_to MAIN_MENU,
  Router.legend_pending {id, side}; back in the gate: closing scene for the winner, LegendData.award(Router.last_stats),
  first win of a side puts its deck in Collection.decks_owned (Free Duel and online deck lists).
- Router.last_stats gains "field" (names of your monsters when the duel ended). HomeTile titles shrink to fit.
- Dev: --menu-open=legends --legend-test[=scene|play|after].
- No voices yet (ElevenLabs credits reset Dec 21). Next if Raul likes it: more matchups per era.

#### 0.74.3 STATE (Nov 24 night; previous): small fixes from play
- CardPicker sits right of the card panel (hud._inspect_panel.offset_right + 18) and drops columns until it fits.
- Avatars.apply_uniform (dorm jacket on stand-ins): past_wrist() keeps hands out of the jacket (they were painted blue).
- Story task box: "R  Guide to another task" chip whenever 2+ tasks are open (R starts guiding when none is).
- tests/tri_dump.gd adds the dominant bone name per triangle (10th field).

#### 0.74.2 STATE (Nov 24 night; previous): the folder is the game, mouse look
- Saves.u(rel): every file the game writes goes to Crossroads Data/game/ when the folder is beside the game (portable),
  else user://. All former "user://..." constants are `static var X := Saves.u("...")`. portable() and the base are
  cached with Engine.set_meta("cr_portable"/"cr_base") because classes ask while they are still loading (circular class
  loads left static vars empty and sent paths to user://). Only the engine's own log stays in user://logs.
- Saves.adopt_hidden() (first thing in Settings._ready, once, marker game/.adopted): copies user://online (the Duel
  Group) and settings/admin when the folder has none. The old hidden copy is left alone. Checked with --game-dir: two
  copies of a folder keep their own settings.
- Mouse look (Settings.mouse_look, default on, toggle in Settings > Controls): roam_scene._mouse_look_step captures the
  mouse while walking; pointer back with pause, talk, overlays, map, bench wait box, story cut/dialog box, any SidePanel
  (group "ui_modal"), Alt held, window unfocused. Story task box: R moves the beacon to the next open task (rows were
  click-only). Not seen running here (software rendering never got past the world's loading card).
- Home tile Online: "Group: <name>" (one line).

#### 0.74.1 STATE (Nov 24 evening; previous): Turbo top 5 + Raul's fixes
- Runners back at the two ends (TURBO_RIDER (0,0,6.7)/(0,0,-7.3), camera as before, fov 47): 0.74.0's left-edge spot hid
  them under the card panel, the intro looked at empty road, the opponent's hand floated. Your runner is in your corner
  picture now: live portraits run in Turbo too (_has_fig, the runner's meshes on PORTRAIT_LAYER, camera ahead of the
  rider). duelist_shot and outro_pullback have turbo framings (rider_at).
- Sound: Sfx.weather(kind) second loop ("rain" built in _ambience), Sfx.loop(kind); TurboTrack.engine_on(i, base, db) /
  set_rev(i, 0-1): a 3D engine per runner (duel: both; ride: the five rivals). Duel ambience is now "wind".
- 12 new Speed Spells 99100011-99100022 (native/custom, CardData, SpellRules speed, QUICK_ORIGINALS 12/13/17, Spanish in
  data/card_text_es.json); album uses CardData.SPEED_SPELLS. Checked in duels: all but Chequered Flag were played.
  --lay takes card ids as strings; --ux=useall plays Speed Spells from hand.
- First corner: _challenge on the highway starts _corner_start (CORNER_LEN 340 m vs the rival's race pace x0.97);
  the winner takes the first turn; --no-corner skips; --corner-test.
- Speed World 2 button: chips 4 / 7 / 10 lit by what can be paid now (set_speed_button(enabled, costs)).
- Rivals react: lead flip -> surge + "comeback" line; low_smoke(i) under 2000 LP; alongside() only when close.
- Router.go(DUEL) shows the LoadCard while the duel builds (no black screen).
- (done in 0.74.2) mouse look while walking.
- ALSO NEXT: a copied game folder is not a separate game. user:// (custom dir "Crossroads", shared by every copy) and
  Crossroads Data sync newest-wins (Saves.pull_shared / live_dir). Raul duplicated the folder to keep an older version
  for online with his brother: the copy came up in English. Make a folder with Crossroads Data beside it fully its own
  (its own user dir), and find why the language did not carry. Old builds still use the shared place.

#### 0.74.0 STATE (Nov 24 afternoon; previous): Turbo Duels look and feel
- Speed World 2 starting counters (GP place, Momentum, runner_tune, --speed-start) were LOST: the global EVENT_STARTUP
  effect set up while scripts loaded never fired. Now an EVENT_STARTUP effect on the card itself (native/custom/c99100000.lua,
  s.startup). tools/dev/patch_scripts.py puts native/custom/*.lua into data/ocg/scripts.bin without a full repack.
- Turbo table: DuelBoard.TURBO_RIDER both runners left of the field, side by side (-6.9, 0, 1.5 / -2.0); camera
  (-0.45, 7.3, 9.7) fov 50; rider_at(p). TurboTrack.set_lead(i, x): the LP leader rides up to 1.5 m ahead (duel_scene lp event).
- Turbo attacks: _battle_shot/_battle_follow have turbo shots (behind the attacker's runner, then alongside the blow);
  ElementFx and cam_punch now also in Turbo; a direct attack lands on the other runner (_attack_goal).
- Speed feel: DuelBoard.road_rush (0-1 from the higher Speed Counters) widens the fov up to +6 and adds a road hum shake.
  10+ counters: "TOP SPEED!" moment (surge, react, flash, speed lines). Hand Spells wear "⚡ n" (green) or "⚡ n · m to go"
  (grey): DuelHUD._speed_badges.
- TurboTrack: set_weather(mood dusk|night|dawn, rain, host camera) (dome uniforms night/dawn/rain, road wet + sky_ref,
  GPU rain on the camera when Settings.gfx.detail >= 1, wheel spray when >= 2); road shader mirrors up to 8 lights
  (refl/refl_col/refl_n: the runners' glow + set_lights from ride traffic tail lights); scrape(i, on) sparks on the barrier;
  set_tuck(i, 0-1) bends the rider at the hips (boost / high speed). Ride: weather picked once per visit
  (Router.roam.ride_weather, kept into its duels); traffic gets CAR_PAINTS overlays and a little size spread.
- Dev: --weather=night,rain | dawn | dusk; --ride-tuck; --ux=hit (the first attack goes through), --ux=fakehit (direct
  attack picture loop, nothing in the duel changes). Picture of a blow: --shots=prefix and pick frames.
- Not done: hair/jacket moving in the wind, wheel glow rings, new runner models (Meshy, original designs only).

#### 0.73.2 STATE (Nov 24 morning; previous): open items closed, menus
- EVERY BUILD (Raul, Nov 24): add a row to the Google Doc "Yu-Gi-Oh! Crossroads - Release Notes"
  (id 179K-mhdp_04e5-8coMF_1GnEQYDWRzwWGSfvLeIzmdo, Google Docs connector): a table Versión | Fecha | Cartas | Lo nuevo,
  newest first (insertTableRow below row 0, then fill the 4 cells; version in bold). "Lo nuevo" is BULLETS (Raul, Nov 24):
  one short Spanish line per item, "Tema: qué cambió", joined by \n, then createParagraphBullets BULLET_DISC_CIRCLE_SQUARE. Write "online", never "en línea", in the doc.
- Campus.go: an open, unplayed chapter starts even after free_days (the agenda wait is gone); CampusGate shows
  "Free time on the island" under Continue when a chapter waits.
- Cup: Campus.cup_over() (cup "over" flag set by {"campus": {"cup_end": true}} after the ch6 final table, or ac_ch6 done for
  old saves); _cup_day, cup_score, cup_add stop; Cup missions close (a done-but-unpaid one stays to claim); cup_line says who won.
- Masks: tools/dev/mend_mask.py (needs tests/tri_dump.tscn output in /tmp/masktool/tris/<m>.json). Finds the two eyes as a pair,
  marks irises, stray eye bits -> streak, hair by color, hanging locks, brows; mouth zone -> skin (all 42 outfit masks got the
  mouth step: --only-mouth). hero_f6_hair is HeroLook.FLAT_PAINT (skin and hair one tone in the shader). Originals of the
  masks are NOT kept in the repo (git has them). After a mask change: --import in the repo.
- HeroLook shader: paint_cloth for top/bottom/shoes (keeps other hues, greys, trims), unmarked head texels read at lod 0,
  greyed, flat normals; face skin * face_lift 1.06.
- DuelHud.show_piles: z 72, right of _inspect_panel (lifted to 73), wheel to the card text (shift+wheel left for the row),
  ACTIVATE on cards in DuelHud.pile_usable (ocg.pile_effects) -> pile_chosen -> OcgTable.use_pile_card. `--ux=piles` /
  `--ux=piles-use` with --lay (gy) show and use it; verified with Stardust Illumination (chain_link + banish).
- Count line: "Deck: %d  ·  Hand: %d  ·  GY: %d" + "  ▸".
- Menus on AcademyBackdrop pictures: replay_list, deck_menu, deck_builder, card_album, deck_shop, save_menu, bracket_panel,
  knockout_screen, academy_hub. MenuBackdrop is no longer used by any screen (kept).

#### 0.73.0 STATE (Nov 24 night): online duels (the plan in the "Crossroads: online duels for anyone" doc)
- Pieces: tools/netlink (Go, tsnet from tailscale v1.86.5; `tools/netlink/build.sh` builds netbin/crossroads-link-*.bin,
  which are .gitignored: build them before exporting, the presets include them per platform). Proxy/vanity Go domains are
  blocked here: build.sh clones from GitHub and adds replace lines; wintun is a local stub (tools/netlink/wintunstub).
  Run `go clean -cache` after a build (the disk is small).
- Crossroads Link: tsnet ephemeral node, memory store, no logs to Tailscale. Listens on the tailnet :41213 and pipes to
  the game's 127.0.0.1 port with a "FROM ip host" line; the game dials others through its dial port ("DIAL token ip").
  Control HTTP (X-Token): /status, /ping?ip=, /quit. Quits by itself 25 s after the game stops polling.
- Net (autoload, scripts/net/net.gd): groups in user://online/groups.json, invite codes "XR1-" + base64url JSON (the key
  is inside: the code is the way in), link start/stop, status → link_state/link_why (offline / expired / bad_key, read
  from Tailscale's "last login error"), members, one NetConn per member (the smaller name dials), hello (duelist look),
  status idle/away/busy/duel (_auto_status: away when not on the main menu; challenges only reach idle people),
  challenges, host choice (more ways in = host; challenger on a tie), record.json per member.
- NetDuel: host runs OcgDuel, OcgDuel.net_out → filtered (_for_guest_msgs, _for_guest_table) and turned around
  (Replays._turn_around) → numbered steps; guest OcgDuel is blind (unknown cards id 0, revealed when known); answers
  back as bytes; resume after a drop. Match of 3 with Side Deck, rematch, surrender/leave/no-contest, replay sent to the guest.
- Screens: OnlineScreen (first time cards / connecting / lobby / modals), OnlineWizard (make 1-5, renew 2,3,5),
  ChallengeCard (global CanvasLayer), QrCode (byte mode, level M; identical to Nayuki's encoder, tests/qr_check.tscn +
  tools/dev/qr_check.py). Home tile ONLINE (row 3), ONLINE button in Free Duel, Router.menu_open "online".
- Tests on one computer: `--net-local=41301 --net-peers=41302` (a fake group "Raul's Table", never saved), `--net-auto=
  challenge|accept`, `--net-match`, NET_DECK=<deck key>, NET_LOG=1, NET_LEAK=1 (host prints any host-only card sent while
  not public), NET_LAG / NET_JITTER / NET_DROP (bad line). Dev screens: `--open=online[:wizard:N|:renew|:help|:qr|
  :groups|:challenge|:card|:waiting]`. This machine has 2 cores and 8 GB: two godots at a time at most (OOM otherwise).
- Tried on Raul's Mac (arm64, macOS 27): the helper starts as a child process (no Gatekeeper stop), reaches Tailscale, and a
  made-up key gives "invalid key: API key does not exist" (read as bad_key). Installed as .new48. The Go module cache was
  cleared for disk room: the next build.sh fetches everything again from GitHub (slow, works).
- NOT tested for real: an actual Tailscale key/tailnet with two people (no account here),
  Windows firewall prompt, Defender on the helper, macOS prompts for the helper (local network), real latency.
- Not done from the plan: the optional turn timer (off by default in the plan anyway). Later per the plan: spectating,
  typed chat, own server.

#### 0.72.5 STATE (Nov 23 late night): four reports from play
- Level star: DuelBoard.refresh_stats writes m.level() into the star each time (OcgDuel sets lv_set from the core's query, so it is
  right with the real engine), colors it when it differs from the print, _level_pop when it changes. `--level-demo` shows it.
  DuelHud.inspect: the Level chip says "(was N)". The ATK/DEF in that panel are still the printed ones (not asked; the field shows the live ones).
- Extra Deck list (DuelHud.show_extra): z_index 72 (hand cards go up to 60, Lumen 4, the pause screen 75); placed right of
  _inspect_panel, which is lifted to 73 while the list is open; DuelHud._input sends the wheel to the card text while it is open.
- Hero skin (HeroLook shader, the id 40 branch): after the even paint, each FACE pixel (mask g > 0.75, or `all_face` on a borrowed
  head) is compared with the lightest skin texel on three rings around it (line_r 7/20/44 texels); 9% to 30% darker (line_w) = drawn,
  and that much darkness is put back (luminance only: carrying the hue over made orange blotches on Swept Back).
  DO NOT compare against one reference tone for the whole face (skin_ref, the cheeks): hero_m12's face is painted chalk white
  and a whole-face reference turned it white; tried twice. Not on bodies: knee and knuckle lines read as scratches.
  `face_lines` 0 = the old way. tests/face_shot.tscn got --eyes= --rawskin --lines= --dbg=2.
- Mask of hero_m12_hair mended by where the triangles sit: tests/tri_dump.tscn writes every triangle's UVs + place on the body,
  /tmp/masktool/where.py (not kept: 40 lines, rasterizes triangle numbers into the texture, lists mask components with their
  place) and then components are renamed by place. AFTER CHANGING A MASK: `godot --headless --path <REPO> --import` (the test copy
  links the repo's .godot/imported; importing in yc_test is undone by the next synctest).
- OTHER HEADS WITH THE SAME KIND OF MASK FAULTS, seen on the sheet (hair Red, eyes Violet, `--colors=5:0:0:0 --eyes=7`), not mended:
  m6 Buzz Cut (irises not marked: eye color does not take), m8 Messy Shag (same), m5 Curly Top (grey unmarked hair pieces by
  the right eye), m10 Tied Back (right brow + a strand grey), m11 Layered Fringe (left brow grey), f6 Pixie Cut (the worst:
  the face is a patchwork), f3/f5 irises partly unmarked. Same recipe as m12.
- Raul also said recoloring CLOTHES "a veces pierde un poco el detalle". Not looked at: paint() carries light and dark over but
  everything in the region takes the one hue (stripes, logos). Ask him for a picture of a case before changing it.

#### 0.72.4 STATE (Nov 23 night): dropped-in models are read once
- Raul asked for point 1 of the list after 0.72.3 ("los modelos se leen del archivo cada vez"). About point 2 (portraits) he said:
  "no me gusta que se vaya a la pantalla y que las cosas no se vean bien... prefiero que todo se cargue anteriormente y ya cuando
  se vaya pues todo esté cargado". So: NO pop-in fixes. Read ahead, wait behind a card or the ring, then show everything at once.
- Avatars._tpl: kept models. A dropped-in .glb: "<file>|<sharp>" -> the finished scene (never in the tree); every use is
  `duplicate()` of it (shares meshes, materials, the AnimationLibrary: a gesture fitted for one copy is there for all).
  A bundled one: "<res path>" -> its PackedScene. Budget TPL_BUDGET_MB (700) by rough weight, oldest use goes first.
  Two per file at most: the street one (color texture 1024) and the portrait one (2048, `sharp`).
  A file replaced while the game runs is read again (its date is in the entry).
- THE LEAK that was there since even_light: `_even_mats` (material -> no-shadow twin) held every material of every model ever
  loaded. For bundled models that worked as an accidental cache (which is why the kept PackedScenes exist now: without them a
  bundled model is read from disk again each time its last person goes). The twin now lives in the material's own meta.
- scripts/core/model_tex_fit.gd: a GLTFDocumentExtension that makes the textures smaller as they are decoded (in the worker for a
  warmed read). Only for a read that sets "yc_cap" in the GLTFState. Tells images apart by byte length (the engine does not say
  which image it hands over). _fit_textures still runs after as a net. NEVER call Texture.get_image() from a worker: it waits for
  the main thread, and the main thread may be waiting for that worker (_load_glb waits for a read in progress).
- Avatars.warm(key, sharp := true): portraits by default; a world asks with false. _warm is keyed "<file>|<cap>". A read nobody
  came for is let go after a minute. Avatars.reading(): RoamScene._build_npcs waits for the reads with the card moving.
  Avatars.read_ahead(keys): warm + wait (pulse, busy ring) before several faces are made (home lineup, duel HUD, bracket,
  story cast). Avatars.prepare_face(key): whoever you stand next to (RoamScene._update_near) gets their portrait model finished.
- Fit cache key: data/fit_rev.json instead of the game version. It is the md5 of avatars.gd from "const DONOR :=" to
  "func anim_player(" + the motion files + every bundled body and its .import. The unit tests FAIL when it is stale:
  `godot --headless --path . res://tests/fit_rev.tscn -- --write` (in the repo, or in yc_test and copy data/fit_rev.json back).
  The star grid (user://star_grid_*.bin) still goes by the game version.
- Measured (tests/model_cost.tscn, a 33 MB test model with three 2048 PNGs in /tmp/realheavy): first use 410-470 ms on the main
  thread before; 5 ms when read ahead, <1 ms after. 30 loads: 3.8 s and +143 MB before, 0.4 s and +0 MB now.
- NOT done: .vrm files still go the old way every time (nobody has one). A person spawned in the middle of a world whose
  bundled model was not loaded yet still costs its disk read there (0.1-0.35 s here, 4 in the first minutes of Domino):
  RoamFigure.setup would have to wait for the read, and the callers use the model right after setup. First-ever fits of rare
  motions (stomp, defeat, cheer2, checkout, challenge) still happen in the world, once per model, 60-120 ms each here.
  Points 3, 5, 6 of the list (duel entry not profiled, pack lists at start, the scene change frame) are open.

#### 0.72.3 STATE (Nov 23 late): the performance pass
- HOW TO FIND A STUTTER (do this before guessing): headless, nothing is drawn, so every slow frame is the game's own work.
  `tools/dev/roam_bisect.sh <district> [ROAM_SKIP list]` (frames over 60 ms in the first 8 s of a world);
  `--frame-log` + `FRAME_LOG_MS=35` prints SLOWFRAME by the clock (delta is capped by the engine, never trust it);
  `LOADING_HEADLESS=1` makes the loading card's logic run headless and prints DRAWGAP (time between drawn frames while loading);
  `tests/open_cost.tscn` (every menu screen: open time, worst frame after, what is left behind after 3 rounds).
  For WHO takes the time: /tmp/prof_inject.py wrapped every _process in the TEST COPY with a timer (class Prof) and
  /tmp/lap_inject.py prints laps per statement of a function. They are not in the repo (rewrite them: 40 lines each); after
  using them run synctest and `diff -rq repo/scripts yc_test/scripts` before exporting.
- Fixed: StarLife._build_grid (7,000 physics probes on arrival, every time) -> cached per district in memory + user://star_grid_*.bin,
  budgeted (22 ms/frame while Router.loading, else 2 ms). Avatars: fitted motions (gestures, made motions, g_rest, borrowed clips)
  kept on disk in user://fit_cache (key has the game version; cleared on a new version); Avatars.warm_gestures queue instead of
  a timer per RoamFigure; _borrow_clips was retargeting for every copy of a model. RoamScene._ready is a coroutine sliced by
  _breath() (only while Router.loading; headless stays synchronous), Router.building keeps the card up, root 3D off while building.
  Router.pulse(): from inside long sync work, moves the card's ring and RenderingServer.force_draw (only what is ALREADY drawn can
  move: transforms/modulate, never text or _draw). Called from CityBuilder.box/cyl/prop, Avatars.load_model, UITheme.label,
  Collection.pool, PerfPass loops, CardFinder._build. Router.busy(): the corner ring for 2 frames (in _ready of the big screens).
  Router.boot_begin/prepare/boot_end from MainMenu._ready (first menu only, not headless; `--no-boot-card`).
  CardAlbum._sorted: text keys + native sort. PackShop/ReplayList fill over frames.
- Measured here (slow container), after: worlds 1 to 3 frames over 60 ms in 25 s (was 55+ and a 5 s crawl); longest gap without a
  drawn frame while loading 0.7 s (was the whole build, 8 to 17 s); album 0.4 s (was 10.3 s).
- NOT done / ideas: portraits still load their model on the main thread (Avatars.portrait/_restage: make them wait for
  warm()/ready_now and enter the stage later); CityBuilder.build per world is one piece of ~1 s; the first frame after a scene
  change (~0.7 s here) is the old scene being freed; KnockoutScreen's first drawing loads 8 portraits (1.5 s here, ring shows).
  Not measurable here: shader/pipeline compiles on Raul's Vulkan card.

#### 0.72.2 STATE (Nov 23 night)
- 0.72.1: drawn card faces (cards with no picture) are baked to a plain ImageTexture and their SubViewport freed
  (Cards._bake_face/_bake_step, LRU MADE_KEEP 140); before, every one kept a live viewport and the game crawled after
  browsing. tests/leak_ui.tscn scrolls all cards twice and prints nodes/VRAM. Admin button in the editor
  (Collection.admin_fill_missing). Duel status chips are compact (open on hover / when new). Academy island: no Worlds/Quests.
- 0.72.2: top_level Controls are drawn at their OWN z (not the parent's): the editor's dragged card/glow were at 200/150
  while the editor opened from CardsGate sits at 100+110, so they were hidden. Now CANVAS_ITEM_Z_MAX-2/-6/-5.
  tests/drag_check.tscn nests the editor the same way and saves a picture mid-drag (DRAG_SHOT=prefix). ALWAYS look at
  that picture before saying a drag works. No dimming of owned tiles any more.
- Raul's Mac ran out of disk during install: the _to_delete folders were emptied with his permission (47 GB). Next Mac
  .new number: 45.
- Open: Academy "lands on the island, press agenda to start the chapter" not looked into (Campus.go: free_days).

#### 0.72.0 STATE (Nov 23 evening)
- Cards: 12,745 (was 8,415). Every card of Raul's cards.json (/tmp/testassets3) with BabelCDB data and a script, not Link/Pendulum,
  no Link/Pendulum text (pick.py LP rule), not already in under another name/id/alias. 9 RDA support cards into FAMILIES["archfiend"];
  the rest into data/singles.json by Konami id (37 into the four eras, 4,283 into "frontier"; 6 generic Synchros in 5D's).
  Spanish: tools/dev/cardes/b72_es.py (yaml-yugi aggregate + per-card files of yaml-yugi master, sparse clone in /tmp/yym),
  b72_hand.py and b72_hand2.py (written here). names_es.py also reads /tmp/yym. 258 cards have no BabelCDB data (newest) and stay out.
  data/ocg/scripts.bin is now 4.3 MB. Run tools/cards.sh steps with `--assets=/tmp/testassets3` (with an empty HOME the card folder is
  empty and the pack shrinks to 84 cards: never commit that).
- Deck editor: Collection.can_add/add/add_side take `plan`; deck_ok/slot_ok reject missing cards; missing_cards(). deck_builder
  "Every card in the game" toggle, class filter (CLASSES), level/rank exact, unowned grey + padlock, CardWhere button, apply_code puts
  every card. deck_menu: MAIN/EXTRA/SIDE sections, "missing" pill. Dev: --builder-all/-empty/-plan, --decks-plan (deck_menu).
- HeroLook: Natural skin = skin_nat on face and body (shader no longer skips part 2); own-head bodies measure their own cheeks via
  _cut(role 2). Check with /tmp/fs_test.sh "0:0:0,0:2:1,1:0:2" --full --dist=2.6 --dy=0.25.
- Not run: ocg_sweep on the new cards (a list sweep plays every deck first and took over 15 min); card_check loads every script.
- NEXT (Raul said): multiplayer over Tailscale built into the game (libtailscale), Free Duel first, ship as 0.73.0.
  For ANYONE, not just Raul and his brother: Duel Groups (an owner makes a game-only Tailscale account once, guided steps
  in the game; members join with an invite code; lobby, challenges, auto host). Rules decided: no prizes, F/L on, only complete
  decks, quick reactions only. WAIT for Raul's go (he is checking 0.72.0 first).
  Plan doc (title now "Crossroads: online duels for anyone"; first named "Crossroads: multiplayer with your brother") https://claude.ai/artifact/ArUx4fcu8qnxJNuB2gwJJz (doc 4fcaeac5-a6f6-4910-a319-d41ba353ce77).

#### 0.71.0 STATE (Nov 23 afternoon)
- DuelWhy (scripts/ocg/duel_why.gd) reads every engine message in OcgDuel._one (why.read) and adds events "why" (reason card, DuelWhyUI.show_why), "status" (chips by the LP plates, DuelWhyUI.set_status) and "log" (HUD log_line). Lasting effects come from the English text of resolved Spells/Traps (card_text: EXT desc, "can't" normalized); face-up Continuous/Field cards are scanned when the field changes; a monster destroyed by battle whose text says "no battle damage this turn" (Lumen) counts too. Battles: expected damage from MSG_BATTLE vs MSG_DAMAGE, settled at the next attack / phase / request. The replay hash skips these events (old replays still match).
- Tests: tests/why_unit.tscn (-- --assets=<full cards.json folder>), tests/why_replay.tscn -- <file.cxr> (prints what DuelWhy says over a saved duel), --why-demo / --why-log duel flags for pictures. Brother's 0.67 replay vs Syrus: One Day of Peace explains the missing Power Bond damage and the 4400 attacks; Lumen explains turn 5.
- Not done: "why can't I" for an action the engine simply does not offer (only the chips say it).

#### 0.70.0 STATE (Nov 23 morning; NEWEST, read this first)
- Customization merged (d3912268): HeroLook OUTFITS 16 (append only), HAIRS 12 per body, head swap cuts whole triangles once per model (~100 ms each, cached), NECK_CUT / HAIR_DEPTH / BASES per body, borrowed face tinted toward NATURAL_NECK. HIDDEN_HAIRS = [[], [4, 6, 11]] (f5 Side Braid, f7 High Bun, f12 Half-Up): their faces have teal marks / blush blocks; v2 Meshy models (ids in /tmp/cust/PROGRESS.md round 4, rigged glbs in Mac meshy_work/r4_hero_f*_hair.glb) still to wire and check. f6 Pixie Cut is the v3 model.
- Shelf fixes from the UI worker (yc_ui3): CardListView builds slots in steps + thumb_later, AlbumSlot.load_face_later, PackWrapper redraws only when lit, weakref callbacks; UITheme.clip_safe() (clip_contents without shadow) at 19 sites. cards_gate: pack click picks, second click / A opens (_open_on_up decided at button_down).
- Tests for 0.70.0: unit 0 failures, 12 story walks passed with the new looks; the full 67-walk run was NOT redone (story code unchanged since 0.69.2's full pass). tests/shelf_times.gd measures the shelves (xvfb numbers are software rendering, only the build times mean anything).

#### 0.69.2 STATE (Nov 23 early morning; NEWEST, read this first)
- Fix fork commits a5641dfd..6ae23f96: Free Duel = CharacterSelect restyled (free_duel_gate.gd deleted), shops fast (pack cover disk cache user://pack_covers.cfg, threaded pictures), deck fan fits, end-of-chapter card (Continue / Free time / Menu) in story_director + campus, Academy-only HUD, roam_scene.panel_open() hides HUD, red_room_2 fan, room 3 posters, tests/overlap_scan.gd, name tag fade, UiPictures.rounded, arrival toast.
- Face lines fix d9e2da0e (hero_look lod cap + tools/hero_seams.py). WARNING: copies made with /tmp/synccopy2.py hard-link assets; a fork running hero_masks.py in its copy rewrote main's masks. Break links before writing assets in copies.
- Customization (many hairs/outfits per series) is being built in /home/claude/yc_cust (progress /tmp/cust/PROGRESS.md), merges for 0.70.0.
- Not verified: real GPU first-draw cost of Free Duel, face fix on Vulkan, overlap scan for classmates / shop staff / free-day cast, mission board vs agenda separation.

#### 0.69.1 STATE (Nov 22 evening; NEWEST, read this first)
- New full-screen screens: main menu (main_menu._build_home, HomeTile), StoryGate, FreeDuelGate (free_duel_gate.gd),
  RoamGate, TurboGate, CardsGate (cards_gate.gd), profile editor and settings full screen (side_panel _build_full).
  Backdrops: AcademyBackdrop is still (fade_to only on player action); pictures 3840x2160 in assets/ui (*_title*.jpg),
  rendered with --tile=ix,iy,n tiles + --gfxset=res:4,aa:3 (see /tmp/ui/vis_PROGRESS.md recipe), import lossy webp 0.92.
- Crowler/Sheppard/Bastion in Characters.ORDER (Free Duel) and StarLife on the island; Dorothy = ac_vendor (char dorothy).
- Academy HUD: task box views (Settings.story_task_view), guide only on request (F / click; _guide saved), task spots
  win the E prompt, restore_npcs after talk tasks, wheel blocked by panels (roam_scene._wheel_for_ui), leads queued.
- Work was done in copies (/home/claude/yc_*) and merged with /tmp/mergecopy.sh (never take es_strings.gd from a copy:
  their /tmp/ui/<x>_es.tsv go to extras.tsv + build.py). Orchestration notes: /home/claude/work/acts/ORCHESTRA.md.
- English Academy story voices wait for credits (~330k needed, ~86k left until Dec 21);
  /home/claude/work/voices/todo_academy_en_later.json holds the cast's English duel lines.

#### 0.69.0 STATE (Nov 22 noon)
- 0.69.0 = the whole Academy story: Acts 3 and 4 + epilogue merged (branches act3, act4, acts34), the story polish
  (no "duelar", neutral player lines, ch12 fix, Lumen's goodbye, after-story card), all Spanish voices (Acts 2-4 + polish).
- Walk audit: 67 walks (47 scripts won, 20 lost), 178 goals reached, 0 blocked, 0 actor blocked, 0 script errors.
- In other copies, not merged yet: /home/claude/yc_feat (Crowler, Sheppard, Bastion in Free Duel + island; Dorothy runs
  the island shop; voice queue /tmp/feat/voice_todo.json), /home/claude/yc_menu (full-screen main story menu).
- English: open-world English voices being made (world_todo.json); the Academy story in English waits for credits.
  English voice ids now exist for the whole own-voice cast (tools/voices/voices.json "en").

#### 0.68.0 STATE (Nov 22 morning)
- 0.68.0 = Act 2 of the Academy (ac_ch8..ac_ch15, circle_5..8), Spanish voices complete for it, bystanders hidden by a
  "room" step no longer collide (StoryDirector._solid, _unsolid; StoryCamera.crowding(hidden)).
- Acts 3 and 4 are integrated on branch acts34 (main + act3 + act4 merges); test copy /home/claude/yc_m34. Their voices
  are still being generated (queue /home/claude/work/acts/vo/todo_now.json, loop in /home/claude/work/voices).
- Orchestration notes: /home/claude/work/acts/ORCHESTRA.md. Story bible: /home/claude/work/acts/BIBLE.md.
- Walk audit list (/tmp/walkall_copy.sh) has 43 walks now, -P 2, memwait (the container's memory group is 6,144 MB).

#### 0.67.1 STATE (Nov 22, small hours)
- WHY: Raul played the start of Act 1 on Windows on the evening of Nov 21 and sent six things. All fixed here.
- HE GAVE PERMISSION FOR SUBAGENTS (Nov 21, 11:02 PM: "utiliza tus medios si es necesario para ir más rápido... Tienes permiso a todo"),
  and asked for everything to go faster: write a whole act, test once, one build per act. The content boundaries did not change.
- WORLD VOICES: all six worlds are voiced in Spanish (769 files this build). `WorldLines.collect` now also lists shop_npcs, WorldLife.RIVALS,
  WorldLife.GHOST, favors (ERRANDS ask/wait/done, in the giver's voice), walkers you talk to (roam_scene WALK_LINES, every walker voice), and
  the lines with a blank filled in every way (`_blanks`: bout_won/bout_lost per MEETS pair, invite per stop with StarMeets.invite_text /
  place_say / hour_text; "ace" lines are one file each, said with "esa carta"). Entries carry "tpl" + "args" | "place"+"hour" | "say";
  /home/claude/work/world/wbuild.py builds the Spanish from them. Spanish place names with their article are es keys "@Main Hall" etc.
  Runtime: StarLife notes the English source of a filled line with Voices.note_src so the dialog finds the file.
  `Voices.world_voice` falls back to the model's voice when a cast character has no duel voice (the shopkeeper).
- CENSUS: `--roam --district=<d> --voice-census` lists every line of every person standing in the built scene with no voice file ("MUTE ...",
  "CENSUS <d> people N lines M mute K"). 0 in all worlds. New .ogg files need one `godot --headless --import` before any run sees them.
  Lines that turn up mute while playing (Spanish) are appended to "Crossroads Data/Crash reports/lines without a voice.txt".
- DORM ROOMS: `AcademyRooms.UPSTAIRS` + `inner_door(room)`: the closed doors on each dorm hall's gallery are the doors of red_room_N /
  yel_room_N / blue_room_N (numbers 1-4 over the doors). RoamScene: a spot at each; `_entered` ("out" | "in" | "") and `leave_to(room, entered)`
  decide where Leave puts you (a bedroom you were spawned in lets you out on the gallery). The outside walkway doors still work.
- GUIDE: `RoamExtras.place_chain` / `reach_point` route through doors (way out, next door in, foot of the stairs when the door is upstairs),
  `_wp_note` names the leg, `_place_beacon` makes the beam short indoors and stands it at the door's height. StoryDirector `_where_words`
  says where a task is in words; `_walk_check` walks the same route (legs listed after "via").
- DIFFICULTY: `Campus.deck_steps()`: with the Academy's own cards the tier written in the script is what they bring on Normal and Hard
  (Settings.cpu_level defaults to 2 = Hard, which used to shift every deck up a tier); Extreme +1; "libre" = setting + 1 as before.
  Entrance exam: "deck_exam_gear" (CardData, not sold), "fair": true (no Destiny Draw for him). Promotion duel: "opp_lp": 4000 was missing
  (he had 8000), deck tier starter. Measured with tests/test_runner ACT_SIM (needs STRESS_FOLDER=/tmp/realfit): the machine on Hard with
  a plain novice deck wins 85% of entrance exams (was 36% with the default setting), nico 94, syrus 83, felix 68, ivo 76, mika 61,
  gus 92, nico semi 74, dante 40 (may lose), bruno 71, bastion 35 (may lose), octavia 74, promotion duel 36 with a novice deck.
  ACT_SIM=<games> [ACT_EXTRA="label,deck,tier,level,my_lp,opp_lp;..."] [ACT_LIST=deck@tier,...] [ACT_MINE=deck,...].
- TITLE SCREEN: scripts/ui/academy_backdrop.gd (assets/ui/academy_title.jpg, taken with /tmp/ishot.sh: `--no-ui --dry --eye=`),
  scripts/ui/dorm_crest.gd, campus_gate.gd rebuilt (left column), SaveMenu.open(host, saving, academy_look) with crests;
  Saves.info reads each slot's own campus.cfg. Dev: `--open=campus`, `--open=campus-load`, `--open=welcome`.
- SIDE PANELS grow to the left and are capped to the window (the Spanish "welcome back" button had pushed the panel off screen).
- TESTS ON A COPY: /tmp/synctest.py makes /home/claude/yc_test (hard links for assets/voices/import cache, real copies of scripts/tests/
  tools/scenes/project files). /tmp/alltests_copy.sh runs everything there; /tmp/ship_copy.sh exports from the copy (the tested state)
  and pushes from the repo. The walk audit runs three Godots (about 5 GB of the 8 GB): no pictures or simulators at the same time
  (an OOM kill ends a walk silently: "20 of 23 walks ended").
- VOICE PIPELINE: the flow has 40 tts nodes now (set A + /home/claude/work/voices/nodes_b.json); `python3 batch.py 2` draws two batches,
  one update call (40 entries), two run calls, two takes. A fork ran the loop end to end for 337 lines without trouble.
- ACTS 2-4: /home/claude/work/acts/BIBLE.md (story bible written from the plan doc), writers' output in act2/ act3/ act4/ (one .gd per
  chapter, chapters_*.json, es_*.json, needs_*.md). Four new voices designed (irina, leo, selene, vera) in tools/voices/voices.json.

#### 0.67.0 STATE (Nov 21, night)
- ACT 1 "ROJO" IS COMPLETE WITH EVERYTHING: prologue + ch1-7, classes, the Midnight Circle's Candle rank, rival decks that grow.
  0.66.1 (voices in the world) was committed and pushed but never shipped by itself: 0.67.0 is the build that carries both.
  Raul asked for a note when Act 1 was complete "con todo todo": it went out with this build's report.
- CLASSES (scripts/core/campus_classes.gd `CampusClasses`, scripts "class_theory|practice|build|history" in CampusData.SCRIPTS,
  `CampusData.CLASSES_OPEN = true`): Monday-Thursday mornings, open after ac_ch1, one a day, 10/20/30 merits for 1/2/3 stars, the
  morning is spent. Theory = puzzle duel "@class" (Puzzles class_1..5, "real_only", "exam", "class": off the puzzle board), two
  attempts (flags "solved", "second"). Practice = PRACTICE conditions, `condition_met(Router.last_stats)` ("directs", "summons" are
  counted in duel_scene). Build = scripts/ui/class_build.gd `ClassBuild` (60 cards from `CampusClasses.pool(seed)`, pick 40,
  `player_list`/`opponent_list` in the duel config). History = lent decks (`my_deck`, `opp_deck`, full).
  New story steps: {"class": kind} (sets flag v<N>), {"flag": name}, {"class_check": "practice"}, {"build": true}, {"class_end": kind},
  {"circle_end": n}, {"mask_player": true}; actor options "mask", "called" (the name on their lines), "sit". Duel keys "class",
  "circle", "puzzle"/"rule": "@class".
- WHERE: classes are in the LECTURE HALL (MoreRooms "ac_class", CampusData.LECT = (800,0,-400); board at -z, door at +z). In the story
  the room's own people/spots step aside: "class_prof" is in CampusData.AWAY and MoreRooms.add_spots skips the free-roam class duel and
  quiz when Campus.on; CampusLife puts "Today's class" at LECT + (0,0,3.0). Five seated extras (cls_a..e) in every class scene.
- THE CIRCLE (scripts/core/campus_circle.gd `CampusCircle`, scripts circle_0..4): opens after ac_ch2, night only, one duel a night,
  state in campus "circle" {met, wins, night}. Night rules: 1 = 4000 LP each, 2 = hand 3, 3 = both decks out of BOX, 4 = swap decks
  (`opp_deck_exact`). Fourth win: trophy circle_candle + CANDLE_PRIZE. Nicknames: remember nick_echo|nick_static|nick_ash.
  Cast under masks, with "called": nico = The Voice, mika = Margin, octavia = Verdict; moth and ink are new characters.
  ROOM: MoreRooms "ac_old" (CampusData.CELLAR = (880,0,-400)), a "dim" room (Interiors._build: no wall strip, no ceiling panels,
  weak warm lights), dressed by MoreRooms._cellar (chalk circle, candles, the wall of names from WALL_NAMES + your nickname, the box,
  masks, house rules). Island door: slanted cellar doors at the foot of the Old Dorm (MoreRooms.build_outside), spot at
  (-43.6, 47.3). Free Roam: you walk in ("Read the wall"). Campus: CampusLife swaps that spot's label/action for `knock`.
  Masks: Avatars.add_mask (a band of 14 segments on a BoneAttachment "Mask"), RoamFigure.wear_mask().
- RIVAL DECKS: Campus.stars_now(who, base) (+growth, +dorm for CampusData.CLASSMATES), Campus.deck_now(key) (difficulty and libre shift
  the version), Campus.ELITE + beat_elite(who) (trophy beat_elite, remembered "beat_<who>").
- VOICES: batches 272-278, 125 files (crowler, nico, lumen x3, sato, sheppard, wild_m = gus/moth, cocky_m, cool_m, cool_f = ink, mika,
  octavia), made.json 5,087. NEXT BATCH NUMBER: 279. pack2.py uses one temp file (_t.wav): run packs ONE AFTER ANOTHER in a sandbox
  call (`a; b`), never with `&` (the second one died reading the first one's temp file).
- TESTS: /tmp/walkall.sh now runs 23 walks (8 chapters, 4 classes, 5 nights, 6 lost runs) three at a time through /tmp/walkone.sh
  (own HOME each), about 17 minutes; lowest free RAM seen 2.2 GB. New dev tools: `--reach=x,z,x,z,r[;...]` (WalkCheck from A to B, in
  roam), `--inside=<any room>[,x,z,yaw]`, `--class-desk`, `--faces=keys:mk` (masks), /tmp/shot.sh out.png args, /tmp/sheet.py (contact
  sheet), /tmp/realduel.sh <script> (a real duel inside a story script: --story-duel --human-test; the run does not come back from the
  result screen by itself, read DUEL START / DUEL OVER in /tmp/rd_<script>.log).
- SAVES IN A RELEASE BUILD (found by /tmp/killside.sh <script> <step> /tmp/linrel/Crossroads.x86_64): the portable folder copy
  (Saves.push_live) ran every 15 s and pull_live at start prefers the FOLDER's copy, so a hard kill lost up to 15 s of Academy
  progress (a class restarted at step 0). Now Campus.write() calls Saves.push_file("campus.cfg") every time, and the timer is 5 s
  (settings.gd). The dev build (no "Crossroads Data" beside it) never showed this. LinuxTest preset recipe: copy the Windows
  preset's include_filter/exclude_filter ("data/*.json, data/ocg/*" / "tests/*, tools/*, native/*"), or the build has no card data.
- The CI profile (no big card set) has no theme decks: tests that need them are guarded with `CardData.NAME_TO_ID.has("number 39: utopia")`.
  `_test_vault` itself stops with a script error at that card on the CI profile (old, not counted as a failure): worth guarding.
- NOT DONE: classes/Circle in Free Roam (only the rooms are), a mask in the duel scene, a cellar duel field (Circle duels use the
  "academy" field), win rates per class, Lantern and Midnight ranks (Acts 2 and 3). Other worlds' voices: about 720 lines / 37,000
  characters for domino, satellite, newdomino, heartland (`dump_world.tscn -- out.json domino,satellite,newdomino,heartland`).
- SHIPPED 0.67.0 about 9:55 PM Nov 21 (commit bd50e8e, pushed). Suite at ship: TESTS DONE failures 0 (both profiles), CARD CHECK
  8415 problems 0, positions 206 pass / 6 none, VOICE OVERLAP PASS, LINE NAMES PASS, CHAIN CHECK PASS, REPLAY CHECK 4 of 4,
  WALK 54 reached / 0 blocked / 23 of 23 ended. Kill-and-continue in a Linux release build: class_theory, class_build, circle_1,
  circle_4 all continued at the saved step. dll crc 545646ff (unchanged: only the exe changed). md5: mac zip
  07237c063a92785259378792878eee13, windows zip f4a623153af801ba7c2f7afb4a458e7c. Windows sent in the chat as
  Crossroads-0.67.0-windows.part1..3 (uuids 35aaabcc-911b-42b3-b630-bdc3b76ab97e, c0b5c437-7dab-4817-ad08-861a3616d8a9,
  645d00a8-7633-4fa1-9d1f-5bcc7c23d5e0), mac parts 36a4e937-66f6-4058-b6b2-b97354834617, 409321bc-2097-452d-925e-cbc3f8128adc,
  179c7d4b-deb9-4d17-95d2-aa0326af79b2.
- THE MAC HAS SPACE AGAIN (27 GB free) and 0.67.0 IS INSTALLED THERE (it had 0.65.5). device_bash was DOWN (EIO on its socket,
  twice; the desktop app's VM probably needs a restart), so the install was done with Blender's Python on the Mac, the same steps
  inst.sh did: join the parts in `Old builds/` into Crossroads-latest.zip / Crossroads-latest-windows.zip (md5 checked), parts moved
  to `Old builds/_to_delete`, `/usr/bin/ditto -x -k` into `(Mac)/.new32`, old app renamed into `(Mac)/_to_delete/Yu-Gi-Oh! Crossroads
  0.65.5.app`, new app renamed into place (Info.plist 0.67.0, codesign --verify ok, no quarantine), exe + dll written into
  `(Windows)/` through a temp name. Not launched on the Mac. device_commit_files takes at most 1024 MB a call (five parts, then one).
- SHIP SCRIPT: /tmp/ship.sh now writes the zips to /tmp/shipout (disk), not /mnt/user-data/outputs (RAM-backed). Split there, delete
  the zips, SendUserFile the parts from there, delete the folder. Disk here is tight (about 3 GB free): delete /tmp/linrel/Crossroads.pck
  before a ship.
- Plan doc (Claude Docs 3534f9ac-..., body node 2a29b44e-9fa3) is at rev 150: three "Hecho en 0.67.0" notes (Circle, classes, decks).
- NEXT: voices for the other worlds (fix gendered "Bienvenido..." lines as each gets voices), then Act 2 (chapter 8 "A Room of Your Own").

#### 0.66.1 STATE (Nov 21, evening; committed, shipped inside 0.67.0)
- 0.66.0 (chapter 7 + the fixes from Raul's first playthrough) is shipped: Windows parts are in the chat. Its MAC INSTALL DID NOT HAPPEN:
  his Mac disk is full (0.76 GB free of 995). With his say-so ("Puedes borrar lo q se puede en la mac?", delete permission approved for
  the game folder, this session only) the two `_to_delete` folders were emptied (78 items) and that was not enough. He was told to restart
  and look at System Settings > Storage; about 3 GB are needed. While it is full, device_bash and device_commit_files of big files fail;
  Blender's Python and device_stage_files of small files (the voice packs) still work. When he has space: install the NEWEST build, not 0.66.0.
- 0.66.1 = VOICES IN THE WORLD, Academy first (his ask: people greet you as you walk, whoever you talk to has a voice, far = quieter,
  not constant, "tipo anime", and Lumen too). How it is built:
  - `Voices.world_voice(id, model, char, pers)`: a main character -> their duel voice; anybody else -> _f/_m by model, personality
    (kind/cocky/cool, +wild for men) from a hash of id+model, or fixed with "pers" in the NPC's data ("dark" on the two ghosts).
  - `Voices.say_as(voice, english line, at, pitch)`: one of the Speaker's players is an AudioStreamPlayer3D (`_far`): inverse distance,
    unit_size 4.5, max 32 m. Never starts while anything is talking (`Voices.busy()`), is never queued. Gated by Settings.voice_opp.
  - The world shows lines already translated, a file is named after the ENGLISH line: `Loc.back(shown)` (inverse of es_strings,
    es_campus, es_world) and `Voices.note_src(shown, english)` for lines with {player} in them (spoken without the name).
  - roam_extras `_street_life`: every 11-19 s, a walker within 13 m; within 9 m 65% a GREET line (40% of those a GREET_WHEN topic:
    night, rain, red/yellow jacket, Cup final), else a BARK. Indoor chatter 7-12 s. Not while talking, in a cutscene, or busy.
  - roam_scene `_show_line`: hush(true) then say_as(npc_voice(npc), src(line)); `_end_talk` hushes. star_life passes src + voice to
    `_say_over`. partner.gd `say()` speaks Lumen's remark.
  - `Speaker.hush(true)` now also clears the 0.22 s breath and a pending second shout voice (a talk line right after a cut was swallowed).
  - `WorldLines.collect(districts)` (scripts/roam/world_lines.gd) is THE list of what can be said in a district; tools/voices/dump_world.tscn
    writes it out, /home/claude/work/world/wbuild.py [districts] [lang] pairs it with the Spanish and writes world_todo.json (what has no
    file), /home/claude/work/voices/batch.py reads that after todo.json and campus_todo.json. For the next world: `python3 wbuild.py domino`
    (or several, comma separated), then the usual batch loop. English: `wbuild.py academy en`.
  - Test: `_test_world_voices` (every Academy world line has its Spanish file and text, nobody assumes your gender, voices are stable);
    tests/voice_overlap.tscn has a third phase with world voices.
- Voice batches 247-271 (464 files, about 23,300 characters). Batch 271 = 13 lines re-made after their Spanish was made gender-neutral
  (work/i18n/es/*.tsv + tools/dev/i18n_extras.tsv edited, es_strings.gd rebuilt with work/i18n/build.py). Split order mattered: 271 last.
  made.json has 4,962 entries. NEXT BATCH NUMBER: 272. Packs came back through the Mac as before (Blender urllib -> voice_work -> stage).
  A sandbox command must finish in 180 s: TWO packs per call (three timed out and lost all three).
- MEMORY: /mnt/user-data/outputs is an rclone mount whose write cache is in RAM (/dev/shm/rclone-vfscache). Seven build zips sat there
  (3.6 GB of 8) and that is what was killing godot runs ("Killed"). After splitting a build into parts, DELETE THE ZIPS from outputs
  (parts stay, their file uuids keep working) and check `du -sh /dev/shm/rclone-vfscache`.
- The other Spanish "Bienvenido..." lines in the other worlds are still gendered: fix them when each world gets its voices.
- STILL OPEN for "Act 1 with everything" (Raul wants a note when it is ALL done): classes (CLASSES_OPEN), Círculo de Medianoche rank 1,
  rival decks that grow with your dorm. Then voices for the other worlds, then Act 2.

#### 0.66.0 STATE (Nov 21, afternoon; newer than the block above)
- CHAPTER 7 "The Exam" (ac_ch7), END OF ACT 1: Room Two morning (weekday 4) -> Red dorm breakfast -> free walk
  (octavia at the school door, jaden on the cliff: both optional) -> the hall -> three exam problems (puzzle duels,
  lose_ok, 20 merits each when won, {"tally": "exam", "if": "won"}) -> {"tally_flags": "exam"} -> Crowler reads the
  score (if exam_is_3/2/1/0) -> duel `crowler` (deck_ancient_gear, standard, difficulty 1, boss, "my_lp": 2000, MUST
  be won) -> {"campus": {"dorm": 1, "trophy": "promotion_yellow"}} + remember yellow_dorm -> Red dorm night (Sato)
  -> Room Two "The last night" (Nico, choice, he leaves) -> sleep -> dawn -> the pier (Nico, choice, bond +2) ->
  end, unlock ac_ch8 ("A Room of Your Own", act 2: named, no script), wake on the pier.
- NEW STORY PIECES: duel "puzzle": id (a Puzzles problem as a story duel: no versus screen, opponent_name
  "Exam problem", difficulty 0; flags won/lost as always); {"tally": name} adds one to flags["_n_name"] (use with
  "if"); {"tally_flags": name} sets flag "<name>_is_<count>".
- PUZZLES: exam_1..3 are marked "exam" (the puzzle board skips them). exam_2 and exam_3 are "real_only": the old
  small engine in tools/puzzle_check.gd cannot play Creature Swap or Enemy Controller's tribute, so it skips them.
  Check those in the real engine: `godot --headless --path . res://tests/ocg_sim.tscn -- puzzles exam_2 3 1`
  (wants "solved by the Extreme CPU").
- ROOMS: Campus.ROOM is ["red_room_2", "yel_room_2", "blue_room_1"] (the old "yellow_room_1" did not exist).
  CampusLife._build_spots places bed and mission board by dorm: Red as before; Yellow/Blue bed at the back-left
  bed of the "fine bedroom", board on the LEFT wall at z 0.2 (the right wall has the wardrobe). Room header
  "Your room. A door that closes." for a promoted player's own room.
- CampusData.ACT_CLOSERS (["ac_ch6"]): the agenda's "Moving up" line "The chapter that closes this act".
- DEV ARGS: `--campus=island --dorm=1 --inside=yel_room_2[,x,z,yaw] --shot=/tmp/x.png --after=9` (a photo of a
  room as a promoted player).
- Spanish rule kept: Crowler says "tu" to the player; no line depends on the player's gender.
- VOICES: batches 239-246 (149 files). Next batch number: 247.
- Open: Nico's wide shot on the pier printed CAM BAD in the --story-lose audit only; the exam problems and the
  2000 LP duel were not played by hand; the Cup goes on counting after the end of term.

- RAUL PLAYED THE PROLOGUE FOR THE FIRST TIME (Nov 21, noon) AND FOUND, all fixed in 0.66.0:
  * PIER WALL: AcademyBuilder._build_walls put two 14.5 m wall pieces across the pier (ring of 34, the two at
    |x| 6.4 were not skipped by "absf(p.x) < 4"). Now those two are 10.4 wide and pushed 2.05 outward. The
    holographic fence shader has a `gap` uniform (roam_extras) so it does not draw across the pier.
  * RELEASE-ONLY HANG: `while ...: await get_tree().process_frame` in a node whose scene was lifted out of the
    tree by change_scene (alive, not in the tree, for one frame): in a DEBUG run get_tree() is null -> one SCRIPT
    ERROR and the function ends. In a RELEASE build the error does not stop the function: it loops forever
    without yielding (and writes the error to godot.log millions of times: 1.4 GB in 4 minutes here). Seen by Raul
    as: pause menu -> Main Menu during a goal = black screen, music playing. Router.go now queue_frees the old
    scene and waits a frame BEFORE change_scene_to_file, so it is deleted while still in the tree. Proven both
    ways with a Linux RELEASE export of the game (old code: hang; new code: menu). _do_goal also returns when out
    of the tree.
  * HOW TO TEST IN A RELEASE BUILD HERE: add a temporary preset "LinuxTest" (platform "Linux", export_path
    /tmp/linrel/Crossroads.x86_64, embed_pck false) to export_presets.cfg, `godot --headless --export-release
    "LinuxTest" ...` (4 min, 540 MB), restore export_presets.cfg, run under xvfb with --rendering-driver opengl3
    and the dev args after `--`. Its log goes to $HOME/.local/share/Crossroads/logs (watch the disk).
  * `--esc-test` (Router._esc_test): at a story's first goal presses Esc, clicks Resume, Esc, clicks Main Menu
    with real key and mouse events and prints "ESC TEST: ..." lines. Start it at a goal step:
    `--campus=ac_prologue:71 --esc-test` (a profile.cfg with created=true keeps the opening out of the way).
  * PAUSE MENU: its own CanvasLayer (60). The story's _choice_box (a VBox in the middle of the screen) ignores the
    mouse: empty, it swallowed the clicks meant for Resume.
  * FACES: Avatars.even_light(model): BaseMaterial3D -> a copy with disable_receive_shadows (works in both
    renderers, checked in a small scene); the hero, uniform and hero-look shaders have render_mode
    shadows_disabled. tools/models/smooth_head.py in.glb out.glb [normal rounds 12] [shape rounds 6]: averages the
    head's normals and relaxes the face (shape rounds 0 for models with glasses: mika, octavia, elder_m). Run on
    sato, nico, mika, bruno, dante, crane, octavia, elder_m (the GLBs in assets/models/people are the smoothed
    ones; the originals are in git history).
  * FORWARD+ CAN BE RUN HERE for small scenes: VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run
    godot --rendering-driver vulkan --rendering-method forward_plus --path . -s script.gd (the whole island runs
    out of memory: 7 GB). /tmp/glbview.sh (heads side by side), /tmp/skyview.sh (the sky alone), both renderers.
  * SKY IN SQUARES ON A MAC: the sine hash (fract(sin(dot)) * 43758) in the lattice noise. city_builder's h1/h/h3
    are now whole-number hashes (uvec multiply and xor). 20-odd other shaders still use the sine hash (duel
    field, turbo track, weather...): change them the same way if squares show up there. NOT CONFIRMED ON A MAC.
  * `--faces=sato,nico:tag` (roam dev arg): four close-ups per character as the game draws them, to
    /tmp/face_<tag>_<key>_<n>.png; /tmp/faces.sh and /tmp/facesheet.py make the sheet.
  * WALK CHECK: scripts/roam/walk_check.gd (WalkCheck.reach: breadth-first over half-metre steps with
    PhysicsServer3D.body_test_motion and the player's body; a step may climb 0.5 m and must land on a floor; the
    cell key includes a height band). StoryDirector._walk_check runs it in --story-audit before each goal and
    each task, leg by leg through the doors (_place_of, _place_chain: scene._rooms door/out/at/half).
    /tmp/walkall.sh runs every chapter; "WALK BLOCKED" is a failure to look at.
  * Day card: CampusLife._place_chip puts it 12 px under scene._purse. Welcome sign: board + sign facing +z.
    In Campus mode there is no ferry pad and extras.travel_world refuses with a toast.
- HE ASKED FOR (next build, his words in the plan doc): voices in the open world. People greet you as you walk by
  (quieter from far away: positional audio), everything that is text when you talk to somebody gets a voice,
  Lumen's world remarks too, sparse, never on top of another voice. Start with the Academy, then the other worlds.
- He asked whether the game can make money: answered (not as it is; the original parts could, with its own card
  game; YouTube ads on videos are the tolerated route). He said it was only a question: change nothing.


### STATE 0.75.1: Legendary Duels, one matchup per era + voices + new scene look
- `legend_data.gd` LEGENDS: dm_yugi_kaiba_dk (battlecity, legend_yugi_dk / legend_kaiba_dk), gx_jaden_chazz_y1,
  5ds_yusei_jack_s1 (highway, legend_yusei_s1 / legend_jack_s1), zexal_yuma_shark_early (heartland,
  legend_yuma_early / legend_shark_early). All decks 40 main, every name checked against cards.json.
  The gate opens on the Duel Monsters tab. Lines are written for this game; Spanish in extras.tsv.
- Voices: all 47 speaking lines in Spanish AND English (batches 613-617, pack 613_617, made.json 11,568), with the
  personality voice each character already uses in duels (kind_m Yugi, cocky_m Kaiba/Chazz/Jack, wild_m Jaden/Yuma,
  cool_m Yusei/Shark). Narrator lines (speaker "") have no voice. Builder: /home/claude/work/legends/lbuild.py.
- `legend_scene.gd` rewritten: figures 1.32x screen height with the bottom 14 % off screen, a dark ground
  gradient, a slanted slab and a glow (AURA_SHADER) in the character's color, slide-in, breathing, the speaker
  lit/forward. `LegendScene.new(lines, l, r, picture, versus)`: versus=true (the scene before a duel) opens with a
  "NAME VS NAME" card for 1.7 s (click skips). Voices.say per line, Voices.hush(true) on next/finish.
- Dev: `--legend-n=<index>` picks the matchup for --legend-test runs, `--legend-era=<era>` opens that tab,
  `--legend-vs-hold` keeps the VS card up. replay_check: `--pairs=deckA:deckB,...` (the three new pairs: 3 of 3 SAME).
- Scene polish (same build): name tab on the speaker's side in their color; the listener goes dark, smaller and
  back, the speaker gets full light + glow. Portraits MOVE: `Avatars.portrait_act(key, motion)` plays a library
  gesture on the live portrait (avatar_stage.gd `act`: once, then the looping g_rest idle); speaker "chat",
  listener "listen" (not "agree": the nod showed a neck seam on one stand-in). `--legend-line=N` jumps to line N.

### STATE 0.75.2: Legendary Duels scenes shot like a film
- Raul: the glow looked cheap and the gray listener looked bad. `legend_scene.gd` now: black bars top and bottom,
  the backdrop blurred/darkened/cooled with a vignette (BG_SHADER, a screen-reading ColorRect; AcademyBackdrop's dark
  left side hidden), each figure with SHADOW_SHADER (soft dark shadow behind) and FIG_SHADER (rim light in the
  character's color on the edges facing the middle/top, plus focus/bright/sat). Speaker: sharp, full color, rim,
  a soft additive light of their color behind. Listener: 0.66 bright, 0.82 saturation, softly out of focus,
  small rim. No slab, no outer glow. Text box: dark glass with a top line in the speaker's color; name tab filled
  with their color. Old version kept in /tmp/legend_scene_prev.gd only (not in the repo).

### STATE 0.76.0: the opponent's common sense (difficulty pass)
- Raul + his brother saw it (on Hard too): Typhoon on its own Set card, no attack on an open field, a bigger
  monster that does not attack, an ATK boost put on YOUR monster. Causes found: Normal took its 2nd idea 20% of
  the time even when far worse; picks took "theirs first" always (Equips/buffs went to you); the GDScript
  placeholder (OcgCpu) took over in long turns and used every effect blindly; "go to the Battle Phase" was
  weighed with the steady policy's all-out attack, so traps in the re-dealt worlds scared it off attacking at all.
- native/ai.hpp "common sense" section: cs_command (board-only checks), cs_settle (an answer played to the end
  of its chain with the other side passing, their hidden cards re-dealt: never peeks), cs_outcome (SELF_HARM:
  my side loses > 700 and theirs < 250; HELP_FOE: their monster gains ATK/DEF or mine loses ATK; cs_meant() allows
  Forbidden Chalice/Dress/Lance and Book of Moon), cs_veto per candidate. Hard bans: self_harm, help_foe,
  leave_free (leave BP with a direct attack open), skip_bp (End Phase with a monster that could fight: going to
  BP costs nothing), suicide (attack into a known bigger monster with no card that could turn it), bad_pick
  (a pick 500 worse than the best pick, by settle). Soft (value down): risky_attack -800, missed_hit -700.
  Activation vetoes retry the settle with its own picks flipped (PMemo.flip) before banning. Steady policy:
  an Equip (hint 518) goes on its own strongest monster. Normal's slip only between answers within 150.
  Setting a plain Spell gets no "do something" bias. Very long turns (140+ asks) think at level 1, 200 ms,
  instead of the old placeholder (game: ocg_table _cpu_answer; matches: play_match). OcgCpu.blind=false for the
  opponent (it no longer activates blindly as a last resort; your side in test duels still does).
- OCG_BASELINE=1 (env) = the opponent as before 0.76.0, for measuring. play_match counts every common-sense
  mistake per level (MatchResult.cs, cs_ex with the decision notes); tests/ocg_match.gd prints "CS L<n>:<kind> n".
- tests/ocg_boards.gd: 7 new "Sense:" boards (Typhoon on own card, Typhoon on theirs, Equip on own, Rush
  Recklessly on own, two attackers on an open field, attack the weaker monster, Shrink then attack). KNOWN table
  for card names outside the pools. Baseline: all 3 levels used Typhoon on their own Set card; Normal also threw
  Raigeki at nothing and attacked into a higher DEF. Now: 38 of 38 at levels 1, 2 and 3.
- Main menu: a "Difficulty: Hard" tag right of the title (colored by level), click opens Settings
  (main_menu._build_difficulty / _refresh_difficulty). Settings names the levels in Spanish now.
- Native libs rebuilt for linux, macos, windows (native/build.sh linux macos windows).

### STATE 0.77.0: the show's decks in Free Duel
- Raul: instead of Basic / Strong / Competitive for the characters of the show, two decks from the show
  (early and late) and the competitive one; 1, 2 and 3 bars. 43 new decks in CardData.NAMED_DECKS
  (anime_<who>_1/_2), plus the 8 Legendary Duels decks reused as the early one (yugi, kaiba, jaden, chazz, yusei,
  jack, yuma, shark). Sheppard, Bastion and Vector have one deck from the show only (anime1 + full).
- DeckTiers.ANIME (base deck -> [anime1 key, anime2 key]), ANIME_VERSIONS, anime_key(), versions_of(). A key
  "joey@anime2" reads the named deck (CardData.deck_list/extra_list/deck_name follow it). Crowler, Sheppard and
  Bastion are keyed by their deck (deck_ancient_gear, deck_cyber, deck_water).
- character_select: the version cards come from DeckTiers.versions_of(); an anime card says which part of the
  show (the deck name after " · "). VERSION_NAME "Anime: early"/"Anime: late" (es: "Anime: inicio/final").
- The decks were written in /home/claude/work/anime (dm.py, gx.py, fds.py, zx.py, adds.py; all.py checks every
  name against cards.json, 40 main, nothing from the Extra Deck in the Main, gen.py writes the GDScript).
  tests/anime_decks.tscn -- --assets=<cards>: 51 of 51 fine. tests/ocg_match.gd now takes --assets= too.
  One AI-vs-AI duel per deck (43 duels, level 1, 150 ms): all ended with a winner, no refused answers.
- Fixed two Legendary Duels decks: Shark's had Cat Shark (an Xyz) in the Main Deck; Jaden's had 4 Polymerization.

### STATE 0.78.0: Story, Academy and the worlds bring the show's decks
- Raul: with the show's decks in the game, most duels should use them; the competitive deck for the hard ones.
- DeckTiers.shift_in(base, tier, steps, allow_full): for a deck with the show's versions the ladder is
  anime1 -> anime2 -> full; "starter" is the early deck, "standard" the later one (Bastion/Sheppard/Vector: the one
  they have). Story difficulty still moves a duel up, but only a duel written as "full" (bosses, finals, the
  Circle's Midnight rank) brings the competitive deck, except on Extreme (allow_full = story_difficulty >= 2).
  StoryDirector and Campus.deck_now use it. Decks without the show's versions work as before (shift()).
- DeckTiers.for_duel (worlds, tournaments, Turbo rides, Academy schedule): a show duelist of 1-2 stars brings the
  early deck, 3 stars the later one, 4-5 stars the competitive deck (before: always the whole deck).
- Duels pointed at a deck by their era: Story's Battle City Weevil and Joey use "anime2"; the Academy tryout with
  Chazz uses "anime1". Table of every Story/Academy duel per level: see the 0.78.0 report (all bosses stay full).
- tests/anime_decks.tscn also checks the ladder (9 cases) and the worlds' choice. test_runner accepts anime1/anime2
  as a duel's deck_tier; the trio's worlds check expects the show's deck at 1 star and the whole one at 5.

### STATE 0.78.1: the levels are called Easy, Normal, Hard
- Raul's call: the old "Normal" plays like an easy opponent and the default was "Hard". Only the names changed:
  Easy = old Normal (cpu_level 1), Normal = old Hard (2, still the default), Hard = old Extreme (3).
  Settings.LEVEL_NAMES is the one list; Settings, the main-menu tag, Free Duel's buttons and notes, the Story
  door, the saves screen, ocg_table.NAMES and the engine report use it (es: Fácil, Normal, Difícil).

## STATE 0.78.2
- Main menu difficulty tag removed (Raul: difficulty lives in Settings and in each mode). _build_difficulty/_refresh_difficulty gone.
- Free Duel rival quote moved to (1384,22) 472x80, wraps up to 3 lines beside the Knockout/Online buttons, never under them.
- Anime deck versions both read "ANIME"; the arc name (from the deck name) under it tells them apart; the bars say which is stronger.
- Spanish: every "en línea" is now "online" (Raul's choice). Edit /home/claude/work/i18n/es/extras.tsv, never write "en línea".
- Free Duel rival default = their last anime deck (_default_their_deck); Competitive is remembered only if you picked it (cfg opponent_version="full").
- ATK/DEF of "?" cards (stored -1: Slifer, Ra) show "?" via CardData.stat_text (duel inspect, deck builder, deck peek, street duels, summon show).
- ocg_boards: two Sense boards added in 0.78.1 (spells with no use stay in hand; weak monster goes to Defense). 9/9 Sense pass at levels 1-3.

## STATE 0.79.0
- LEGENDARY DUELS: 12 matchups, 3 per era (LegendData.LEGENDS, grouped by era). New: dm_yugi_pegasus_dk, dm_yugi_marik_bc,
  gx_jaden_zane_grad, gx_jaden_aster_y2, 5ds_yusei_kalin_ds, 5ds_yusei_akiza_fc, zexal_yuma_kite_hunt, zexal_yuma_vector_barian.
  Decks are the existing anime / legend decks (no new deck lists). Lines are original. Data + Spanish: /home/claude/work/legends2/new.py
  (new.json, rows.tsv). Voices es+en: lbuild2.py -> world_todo.json, batches 618-626, pack 618_626 landed (176, flags []).
  Next batch number 627. (Batch 620 was drawn twice by mistake and undone: b620_undrawn.json; state backup in legends2/.)
- legends_gate: an era's three matchups side by side (compact _matchup/_side).
- ONLINE "Anime decks only" rule (check in the challenge form, off by default): Net.anime_decks() / anime_pick_ok();
  challenge msg carries anime + char; accept carries char + deck_key (the challenger checks it, cancels with why "rule");
  NetDuel cfg player_char/opponent = the picked show duelists; duel_scene _start_net uses cfg player_char.
  F/L list is off under that rule. Dev: NET_ANIME=<index> (challenger) NET_ANIME_ME=<index> (accepter) with /tmp/nettest.sh.
- New duelists plan (NOT started, waits for Raul's models): tools/dev/CHARACTERS_PLAN.md.

## STATE 0.79.1
- Graveyard hint: board.set_gy_ready(n) (green ring + "EFFECT READY" over your Graveyard, like SUMMON READY) from
  ocg_table refresh = pile_effects().size(); coach line says to tap the Graveyard. The Graveyard list puts the cards that
  can activate first (newest-first otherwise). Raul: do NOT dim the other cards there (he opens it to read cards too).
- CHARACTERS_PLAN.md: Team Ragnarok (halldor, dragan, broder) added.
- BUILDS (Raul, Nov 25 1:10 PM): export BOTH (Windows + Mac) and send the parts here as always, but NEVER copy or install
  a build onto his Mac (it eats his disk). The Mac install step is gone for good unless he asks.

## STATE 0.79.2
- No floating words on the table (Raul: like Master Duel): "SUMMON READY" and "EFFECT READY" labels are never shown.
  Extra Deck ready = gold ring + gold glow on its top card (purple on hover); Graveyard ready = green ring + green glow on
  its top card (_light_gy_top, checked every frame). The coach line above still explains both.

## STATE 0.80.0 (Nov 25 evening): 15 new show duelists
- mako, jesse, hassleberry, atticus, yubel, leo5ds, luna, trudge, sherry, goodwin, halldor, dragan, broder, bronk, tori.
  Characters entries + ORDER, 45 decks (competitive in card_data.gd, anime_<key>_1/_2 in DeckTiers.ANIME), Free Duel tiles
  (locked until beaten in their world: Unlocks.opponent), worlds (roam_data, star_life day plans, star_meets), Academy
  classes (academy.gd), knockout pools (tournament.gd), Turbo rivals (turbo_ride.gd), Spanish in es_strings.gd.
  No 3D models yet: Raul makes characters/<key>.glb himself; until then Avatars uses the stand-in body in avatars.gd.
- VOICES: their world + duel lines in their personality voice (wild_m, kind_m/kind_f, cool_*, cocky_*, dark_m). Luna,
  Sherry and Tori are women: Voices.FEMALE and new_lines.json "female" (build_lines.py needs both to agree).
  World queue /home/claude/work/world/world_todo.json (1030 files) + batch 679 (2 ace calls x2 langs, 1 Lumen line x3).
  Batches 627-679, last packs 667_678 and 679_679 landed. made.json 12,778. build_lines todo = 426 = only the English
  own-cast lines parked in /home/claude/work/voices/todo_academy_en_later.json (waiting for credits, on purpose).
  wbuild.py over all five districts: 0 files to make in es and en. Next batch number: 680.
  NOTE: batch.py reads tools/voices/todo.json, which now lists those 426 parked lines: do NOT run batch.py/next2.py
  until they are moved out (or credits are there), or it will draw them.
- DECK SHOP (Raul, Nov 25 5 PM): a duelist's box now sells every version: Anime (early), Anime (later), Competitive,
  each its own deck key and price (Collection.deck_versions(e), anime_price(): 58% / 79% of the full price, 700/950 next
  to 1200, 500/700 next to a 900 theme deck). DeckTiers.anime_owner(key) maps an anime key back; deck_info/deck_price
  know anime keys. Box says OWNED only when every version is owned; the version buttons say "✓ Tuyo". Opens on the later
  anime deck like Free Duel. World shops sell their era's duelists (the new ones included).
- PORTRAIT TILE FIX: a live portrait drops out of Avatars._live on an "off" frame (UPDATE_DISABLED) and was never drawn
  again; with 43 tiles a tile could stay empty (Jack/Crow in the 5D's tab). _touch now sets UPDATE_ALWAYS before
  _freeze_later, and the blank check keeps it drawing (up to 80 checks).
- TEXT THAT DOES NOT FIT: `--shot=... --clip-scan` prints CLIPPED lines (labels cut / trimmed / more lines than shown /
  off the window, clipped buttons). Free Duel tile names shrink (HASSLEBERRY), field names shrink, rival line min 12.
- Dev: --open=freeduel-opp:<key>[:<version>] picks that rival (pictures).

## 0.80.1 (shipped Nov 25 night): smoothness pass (Raul Nov 25 evening: "da tirones" in every world at 100 FPS,
## people talking while the loading card is up, the card freezing now and then)
- CAMERA/PLAYER JUDDER (the big one): the camera pivot (position AND mouse-look rotation) and your figure were only moved
  in _physics_process (60 Hz). At 100-144 FPS some drawn frames moved and the next did not. RoamScene._process now places
  the pivot, its rotation and your figure every drawn frame, between the last two physics positions
  (_phys_prev/_phys_now, Engine.get_physics_interpolation_fraction; a move outside physics resets them). The body still
  moves in physics. NPC walkers (_move_walkers/_move_wanderers) still step at 60 Hz (less visible).
- Hitches found with a timer on every _process in the TEST COPY (/tmp/prof_inject.py + /tmp/prof_inject2.py wrap them;
  Router prints "PARTS" under each SLOWFRAME; NEVER inject city_builder/academy_builder: subclass recursion) and
  /tmp/walkperf.sh <copy> <district> <tag> (walks through the NPC spots, LOADING_HEADLESS=1, PROF=<name> keeps the profile
  so the second run has the caches). Fixed:
  a. street duels read two card pictures from disk on the main thread per monster put down (35-60 ms): Cards.prefetch(id)
     reads face+art on worker threads, Cards.pictures_ready(id); a street duel uses 6 monsters a side, only ready ones.
  b. stars fitted a motion the first time they used it (40-80 ms, again and again): StarLife._warm_day queues today's
     stop motions + ALWAYS_MOTIONS at setup (behind the loading card: Router._settle waits for Avatars._warm_q) and on a
     new day; street duel figures warm their five motions.
  c. MapArt.face (mini map, big map, Knockout) read models synchronously: now never blocks (Avatars.warm, token shows its
     color until ready, 2 new pictures a frame at most, redraw by 0.2 s timer). Knockout first frame 2.7-3 s -> 30 ms.
     (Do NOT queue_redraw.call_deferred from inside a draw: it loops inside the same frame.)
  d. Voices.say_as refuses while Router.loading; roam_extras barks and StarLife._hail wait for the card to go.
  e. Loading card stood still in Collection.pool (whole card list without a pulse) and _cover_for's sort: pulses every 250
     cards, the cover sort is one Int64 key per card. Domino load (headless fake) 22.9 s (0.80.0) -> 18.8 s.
- Measured, headless, warm profile, walking 85 s through New Domino: frames over 40 ms 54 (first run) / 17 (0.80.0
  warm) -> 0-4 now. Not measurable here: GPU-side hitches (shader compiles) and a real Mac/Windows.
- Still open: the first frame after the scene change (~0.9 s headless, ~0.25 s real?) and shop counters' build gap
  (box/counter ~0.4 s headless); Knockout still has one 1.3 s frame headless while 22 heavy test models finish (engine side,
  not found); the deck shop keeps a portrait for every duelist (+285 MB headless with 15 more duelists, flat, not a leak).

## 0.80.2 (Nov 25, 11:30 PM): Raul's two reports on 0.80.1
- Free Duel roster (43 tiles, 5 rows) ran off the bottom with no scroll: _grid now sits in _grid_scroll (ScrollContainer,
  3 rows on show, follow_focus).
- His new models in Games\Yu-Gi-Oh! Crossroads\Crossroads Data\characters (names were right: atticus.glb, broder.glb...)
  were not read. Likely cause: Settings kept a card_folder from an older install that still exists, and the folder beside
  the game only won when that one was missing. Now the Crossroads Data beside the game always wins (settings.gd).
  Also: a portrait made before a model was dropped in kept the stand-in all session: Avatars._stage_path +
  file_changed(key) (checked every 4 s per key in Portraits.get_portrait) remakes it and emits Portraits.flushed.
- 0.80.3 (Nov 25, 11:50 PM): deck shop side panel ran off the bottom on Raul's screen (the name wrapped to two lines,
  plus the version buttons). Name is one line, shrunk to fit 380 px (40 -> 22); version buttons 88 px; key cards 96x140;
  buy 60, use 52, leave 50, see-all 44; separation 8. At 1600x900 about 80 px are left over.

## PARKED (Raul, Nov 27 morning): iPad / iPhone / Android port
- Plan doc: https://claude.ai/artifact/FoxMprZWxn9Md7yesVXGBJ (Claude Docs, "Crossroads en iPad, iPhone y Android: plan").
  NOT approved, NOT started. Raul wants some things in the game polished first; he will send fixes one by one.
- Facts found: Android + iOS export templates are installed here; Android SDK/NDK downloads are blocked by the proxy
  (dl.google.com 403); iOS must be compiled/signed on his Mac (needs his OK: his rule is no builds on the Mac).

## 0.81.0 (Nov 27): Lumen's cards (Raul: "vamos a hacer todo esto de Lumen", and "usa Meshy para los dibujos si mejora")
14 new cards of this game (CR-031 to CR-044), 12,759 total. Everything of Lumen's is `CardData.LUMEN_CARDS` (22 ids).
- **Cards**: forms 99200006 Lumen, Echo Aurora (Ritual) and 99200007 Lumen, Echo Nova (Fusion); Spells/Traps 99200014
  Echo Dawn Rite (Ritual Spell), 15 Echo Bond (Continuous), 16 Hall of Echoes (Field), 17 Echo Merge, 18 Echo Memory
  (Quick-Play), 19 Echo Return, 20 Echo Silence (Counter); monsters 21 Echo Wisp, 22 Echo Lantern Keeper, 23 Echo Twin,
  24 Echo Messenger, 25 Echo Sentinel. Scripts in native/custom (then `python3 tools/dev/patch_scripts.py`).
- **"Lumen" / "Echo" are set codes now** (OcgCore.SET_LUMEN 0xfe0, SET_ECHO 0xfe1, written by register_originals from
  CardData.LUMEN_FORMS / LUMEN_CARDS). The old scripts no longer list card codes. Echo Call now finds any "Echo" monster.
  Echo Bond reads your bonds from its own card data (register_originals writes mini(5, bonds) where ATK would be;
  the script reads GetTextAttack). Lumen herself can be the whole Tribute for Aurora (Ritual.AddWholeLevelTribute).
- Changed from the ideas Raul saw: Echo Wisp is NOT a Tuner (Comet needs Lumen as the Tuner; Wisp draws when used as
  material for any "Lumen" Summon); Echo Sentinel Tributes any "Echo" monster; Echo Bond is +300 and +100 per bond.
- **Art**: paintings (Meshy text-to-image nano-banana-pro, cut out) in assets/originals/<id>.png for Aurora, Nova, Wisp,
  Lantern Keeper, Messenger, Sentinel; originals kept on his Mac in `Yu-Gi-Oh! Crossroads/meshy_work/lumen_art/`. The
  bird and the knight came back with holes from the cutout: repaired here (alpha rebuilt, the bird's eye and threads
  redrawn). Everything else (skies, Twin, all Spells and Traps) is drawn in scripts/core/echo_art.gd (EchoArt.build).
  `Cards.get_figure(id)`: the cut-out painting (Lumen alive for her own card) for holograms and SummonShow.
- **Where they come from**: CardData.ECHO_SUPPORT is in the Echo Pack from day one (PACK_STAGE echo 0); forms and the
  Rite by LUMEN_GIFTS (Aurora + Rite stage 3, Nova stage 5). Deck shops: Collection.LUMEN_DECKS echo / echo_2 / echo_3
  ("Basic", "Support", "Complete"; echo_3 opens at stage 5), a catalog entry with "lumen" and "everywhere".
- **Animations** (scripts/duel/echo_fx.gd, preloaded as EchoFx in duel_board): echoes gather on a summon, trail and
  strike again on an attack, gather for a finishing blow; bonds as threads into Lumen (her summon, Echo Bond);
  SummonFx.play(..., look) with palettes "chorus/comet/zenith/aurora/nova"; SummonShow figures "aurora" and "nova" and
  echo copies; Card3D._set_echo (edge of light, face side only); Foil.apply(tr, rarity, id) for the 2D edge;
  FieldLooks "echo" (surface 24, props "echo_pillars") for Hall of Echoes.
- **Tests**: tests/lumen_cards.tscn (19 positions on the engine: all pass), test_runner `_test_lumen_081`,
  tests/card_sheet.tscn (card faces to a PNG), FxDemo cases lumen_summon / lumen_battle / lumen_finish / lumen_field /
  lumen_aurora / lumen_nova / lumen_chorus / lumen_comet / lumen_zenith.
- tests/card_positions (op 35) plays nothing at all here since before this build (old copy too): not looked into.
- Also in this build (Raul Nov 27 morning): deck editor lists every card by default with "Only cards I have"
  (the "Every card in the game" switch is gone) and finds Lumen's cards; "Cargando" label moved off the ring.
- OPEN: his brother lost Lumen's deck and some cards going 0.73.1 -> 0.80.2; no cause found in code; waiting for his
  `Crossroads Data/saves` and `%APPDATA%\Godot\app_userdata\Yu-Gi-Oh! Crossroads`.

## 0.82.0 (Nov 27): the base and the small update (Raul: his brother has 5 Mbps; "vamos a hacer eso")
A build is two packs now, so an update is one small file in the chat and not 1 GB in five parts.
- **Crossroads.pck** (about 40 MB, 34 MB zipped): the game. Code, cards, menus, and every voice or model that is new
  or changed since the base. The program opens it by itself (Windows: `embed_pck=false`, the exe is the bare engine).
  This file IS the update, and it is cumulative: good from any older version on the same base.
- **base.pck** (1.05 GB): voices/ and assets/models/ as they were when the base was made. Downloaded once. The same
  file for Windows and Mac (nothing in it is platform specific: the textures are plain ctex).
- **How they are made**: `addons/crossroads_packs/export_split.gd` (an EditorExportPlugin, on in project.godot),
  driven by `CR_PACK`: not set = one pack as before; `base` (+ `CR_BASE_ID=N`, preset "Base") = only the base files,
  writes `tools/dev/base_manifest.json` (path -> md5 of the file and of its .import); `main` = skips every base file
  whose stamp still matches the manifest and adds `res://pack_info.json` {split, base, base_bytes, version, gone}.
  A main export takes 20 seconds (the base one 6 minutes).
- **In the game**: `Packs` (scripts/core/packs.gd) is the FIRST autoload. In `_init` it finds base.pck (beside the
  game; on a Mac beside the app; in Crossroads Data; beside the program) and opens it with
  `load_resource_pack(path, false)`: the game pack wins. No base, an older base than `pack_info.base`, or a file of
  the wrong size: scripts/ui/packs_notice.gd stands in place of the menu and says which Base to get and where to
  put it. `Packs.has(path)` is ResourceLoader.exists minus the files removed from the game since the base (they are
  still inside base.pck): Voices.has and the bundled-model lookups in Avatars use it. Use it for any new "is this
  voice or model there" check.
- **Shipping**: `tools/dev/make_release.sh <out dir>` = the update (Crossroads-X-windows-update.zip: Crossroads.pck,
  plus the exe / dll only when they differ from what the base shipped with; Crossroads-X-mac.zip: the whole app,
  small). `--base N` also makes Crossroads-BaseN.partK (base.pck + the whole Windows game) and rewrites the
  manifest: COMMIT the manifest with it, every later update is measured against it.
  Make a new base when the update has grown heavy (150 MB or so of new voices and models) or the engine changes.
- **The brother's steps**: close the game, unzip the update into the game folder (where Crossroads.exe is), say yes
  to replace, open the game. Mac: replace the app; base.pck sits in Crossroads Data (or beside the app).
- **Tested** on a real Linux export (preset "Linux", only for this): base + game pack opens, a whole duel with
  voices, the menu with its 3D figure; an update with a changed voice, a new voice, a new model, a changed model and
  a removed voice on top of the OLD base (the new ones play, the removed one is left alone); no base, an older base
  and a cut-off base each show the notice. NOT run: Windows and Mac themselves (no way to run them here).
- /tmp/synctest.py used to delete build/ in the test copy (it took a fresh base.pck with it): fixed, copy kept in
  tools/dev/synctest.py. `--packs-check=res://a;res://b` prints what a running build sees and quits.
- **0.82.1** (Nov 27, the first small update, 42.5 MB): Alt+F4 closes the game (Router._input: the close request is
  passed round first, so it saves like the window's X). F4 alone is still the performance report. Raul tests on
  Windows himself.
- **0.82.2** (Nov 27, Raul testing on Windows, all sent as photos):
  - **Every card of Lumen's can be bought from the first day** ("si no quiero jugar la historia no tengo dónde
    conseguirla"): `Collection.lumen_pool()` is all of CardData.LUMEN_CARDS (the story still hands the forms over as
    gifts), the Complete deck (echo_3) has no story lock, and the Echo Pack is on every world's shelf (pack_shop).
  - **"Where to find it" knows Lumen's cards**: CardFinder.places returns `everywhere_decks` and `story` too
    (`_lumen_places`); CardWhere shows the Echo Pack and her decks under "Every card shop" and a line for the story
    gift. The button shows for her cards in the deck editor and the album.
  - **The whole card is the color of its kind** (card_db._make_original_face + _frame_shine): Effect orange, Fusion
    purple, Synchro white (dark lettering), Xyz dark, Ritual blue, Spell green, Trap magenta; a light text plate
    tinted with the color, dark lettering. Before, only a 9 px line and the name bar had the color.
  - **No card over Lumen's eye**: `LumenSpirit.picture` (set by portrait / portrait_form): the blank cards circling
    her shrink away in front of her and only pass behind.
  - **Deck editor**: with one card tapped and the pointer on another, the line and buttons under the big picture
    were the tapped card's ("You own 2" under a card you had none of). Now they follow the card shown (`_peek`),
    with "Click the card to pick it". The English "IN THIS GAME" note is not shown in Spanish when the card has
    Spanish text. Dev: BUILDER_DEV="pin=<id>;peek=<id>;where=<id>".
- **0.82.3** (Nov 27, Raul: "they look kinda plain", "si está en español pon los efectos en español", "chequea todas"):
  - The game's own cards have a worked frame (card_db._make_original_face): the color is a shader surface
    (FRAME_GLSL: gradient, a pattern per kind, bands of light, grain, sunk edges), a double gold edge, a cut name
    plate, the Attribute as a jewel, stars on a ribbon, gold corner pieces on the picture, ATK/DEF on a plate.
  - In Spanish the card says what it does in Spanish (CardText.shown) and its kinds too ("Hada / Sincronía /
    Efecto", "CONTRATRAMPA", "MÁGICA DE VELOCIDAD"). Changing the language clears the face cache.
  - All 44 originals (22 of Lumen's, 22 Speed Spells) checked on sheets in Spanish: every one has its text and it fits.
- **0.82.4** (Nov 27, Raul on the frame: "un poco opaco", "moderna y bonita", then, showing the first dark cards,
  "tenían mejor contraste y color estas"): the card is its kind's color in full, bright tones (spell 0fbf7c, trap
  e0268f, effect f58a1f, fusion 9a45ee, ritual 2b7dff, xyz 2b2a55, synchro white), and the text sits as on the
  first cards: WHITE on a deep plate, gold kinds and gold ATK/DEF. The name plate and the ATK plate run from deep
  into the card's color; a soft glow of the color round the picture; a breath of rainbow in the sheen.
  `pale` is the Synchro only (orange once counted as pale by its luminance and got slate plates).
  LESSON: he likes dark plates + white/gold lettering + strong color. No pale plates with dark lettering.
- Cards with Lumen on them stop redrawing only when she holds still with her eyes open
  (card_db._hold_when_still, LumenSpirit.pictures_still): a face frozen two seconds in could keep her mid-blink.
- **0.82.5** (Nov 27): **the card design is back to the 0.81.0 one, whole** (Raul, after seeing the three colored
  versions: "ese diseño que teníamos me gustaba mucho más. Volvemos a ese y ya está"). Dark card, the kind's color
  round it and behind the name, white and gold lettering. The frame shader and the gold pieces of 0.82.2 to 0.82.4
  are gone from the code (they are in git: 6c03cfc1, 3985fd8b). DO NOT redesign the frame again unless he asks.
  Kept from today: the cards' text and kinds in Spanish when the game is in Spanish, no card across Lumen's eye,
  no card frozen mid-blink, and everything of 0.82.2 that is not the frame (Echo Pack with every card, "Where to
  find it", the deck editor's line under the big picture).
- **0.82.6** (Nov 27): Hall of Echoes' floor holds still (surface 24: the rings are set into the floor, the light
  only breathes; Raul: the travelling rings "gets annoying since it doesn't stop"). The blank cards stay behind
  Lumen beside your duelist too (LumenSpirit.floating sets `picture`). Deck shop: "See all N cards" is the whole
  deck (40), not its different cards (24). Raul asked for ideas for duel animations: a list was given, nothing
  started. He likes: white/gold on dark, calm fields, things that stop.

## 0.83.0 (Nov 27 evening): duel animations (Raul: "trabaja en todo, que quede espectacular")
I gave Raul eight ideas WITHOUT reading the code first, and five of them were already in the game: the damage number
flying to the Life Points and the counter rolling (hud._float_number), the camera following an attack and whipping
to the duelist on a direct one (board._battle_follow), "+300" over a monster (board._stat_pop), the chain's links
snapping as it resolves (ChainFx), a Trap's burst and the line to its targets (anim_trap, CardFx.aim). He was told.
READ WHAT EXISTS BEFORE PROPOSING: the duel is far along (ElementFx, StrikeFx, ClashFx, ChainFx, CardFx, DuelFx,
SummonShow, DestinyShow, ScreenFx).
What is new:
- **How a destroyed card goes depends on what took it down** (board.anim_destroy(inst, overlays, how),
  DESTROY_LOOKS; the scene's `_destroyed_by`): in battle a cut across it (`_slash`) and the pieces thrown the way
  the blow went; by Attribute of the monster that did it: FIRE burns, WATER goes under, WIND is blown off, EARTH
  crumbles, LIGHT rises in a shaft, DARK sinks into a pit; a Spell / Trap alone: a burst in its color. Nothing
  known: the old shatter. All under half a second.
- **The draw everything rides on** (board.anim_draw_fate; scene `_fate_draw`): 2000 LP or fewer, a card in hand at
  most, and nothing on your field or a monster across that can end it. Once a duel per duelist. Not Destiny Draw
  (that lets you choose the card and has its own show).
- **27 more aces with an entrance of their own** (SummonShow.SIGNATURE, 56 in all): the three Gods, Dark Paladin,
  Jinzo, Rainbow Dragon, Yubel, Ancient Gear Golem, Shooting Star Dragon, Red Nova Dragon, Utopia Ray, Tachyon
  Dragon... Lines in Spanish. An ace with "" for its attack has no named strike.
- **The Life Points bar keeps what was just lost lit for a moment** (DuelistPanel.lp_ghost), then it drains.
- FxDemo: gone_fire / water / wind / earth / light / dark / battle / spell / trap, fate_draw, fate_draw_opp,
  fate_scene, lp_hit, ace_new (FX_ACE=<name>). /tmp/fxbatch.sh films several without syncing; /tmp/fxsheet.py (CROP).
- Filmed: battle, fire, dark, wind, light, the draw (board and through the scene). NOT filmed: water, earth, spell,
  trap, the opponent's fate draw, the LP bar, any of the 27 entrances.

## 0.84.0 (Nov 27 night): the aces' entrance reworked, 87 more aces, set pieces for the famous Spells and Traps
Raul: "haz todo eso de golpe, que quede super bien y beautiful y fluido... tamb a cartas como magic cilinder,
mirror force, cartas como esas y otras les podemos hacer animaciones buenas".
- **The entrance (SummonShow)**: the picture has a shader (ART_GLSL: a white flash that dies and one sweep of
  light across it), comes in from small with a turn and two after-images, then drifts very slowly; behind it a
  soft glow and turning shafts in the ace's two colors, a burst ring, a slanted band under the name; the tagline
  is bigger and outlined. Six new figures: wings, slash, runes, storm, bloom, photon (21 in all).
- **Two sizes**: `SummonShow.is_boss(card)` (4000 ATK or more, or in BOSSES) plays 2.55 s with the letterbox, two
  shakes, a rumble and three burst rings; the rest 1.5 s hold. `hold_for`, `colors_of`.
- **It lands on the table**: scene `_ace_arrives(p, card, zone)` (both entrance call sites) waits the hold, then
  `board.ace_lands(p, zone, a, b, boss)`: two pillars in its colors, rings, embers on its zone.
- **143 aces** (SIGNATURE; 87 new, all with a Spanish line): Neo Blue-Eyes Ultimate, Quintet Magician, Black Skull
  Dragon, Dragoon, Shooting Quasar, Cosmic Blazar, the three Aesir, Ruddy Rose, Cipher Dragon, Utopia Beyond...
  14 older ones moved to the new figures.
- **Spells and Traps (StrikeFx)**: `card(board, name, p, ctx)` now gets ctx {"attacker", "summoned"} (the scene
  keeps `_attack_card` and `_summoned_card`). Set pieces: `_magic_cylinder` (two tubes; the attack goes into
  one, crosses, leaves the other at the attacker's duelist), `_mirror_force` (a wall of mirror with its own shader
  MIRROR, the hit lands on it, a blade for each of theirs in ATTACK position (state_ref), then it shatters),
  `_torrent`, `_solemn` (Judgment / Warning / Strike), `_bottomless` (under the monster just summoned),
  `_burst_stream`, `_dark_magic_attack`, `_burn` (Hinotama, Ookazi, Tremendous Fire...), `_heal` (Dian Keto...).
- **On the card they aim at**: `StrikeFx.aims(name)` + `card_on(board, name, p, at)`, called from the scene's
  "targets" event (only the OCG engine sends it): Ring of Destruction, Spellbinding Circle / Shadow Spell /
  Fiendish Chain, Change of Heart / Brain Control / Mind Control / Snatch Steal / Enemy Controller, Book of Moon,
  Compulsory Evacuation Device, Dimensional Prison, Thousand Knives, MST / Twister / Dust Tornado.
- A ShaderMaterial uniform must be SET before a tween can find "shader_parameter/x" (Mirror Force taught this).
- FxDemo: `st_card` with FX_CARD="A|B|C" (a reel, 2.1 s each); /tmp/stbatch.sh "tag|Card|Card". Under llvmpipe
  game time runs far behind real time: FX_SCALE=0.2 for one card, 0.5 and TMO=1100 for a reel.
- Filmed (0.84.0): entrances of Neo Blue-Eyes Ultimate (wings, boss), Odin (runes, boss), Ruddy Rose (bloom);
  Magic Cylinder, Mirror Force, Torrential Tribute (before the water was made bluer), Solemn Judgment, Bottomless,
  Ring of Destruction, Spellbinding Circle, Change of Heart (before it was strengthened), Book of Moon, Dimensional
  Prison, Burst Stream, Dark Magic Attack, Thousand Knives, Dian Keto. NOT seen: Compulsory Evacuation and
  Hinotama (the reel's frames fell between them; no script errors), slash / storm / photon figures, the other 84
  entrances, any of it inside a real duel (the films use the demo, with placeholder card art), Windows and Mac.

## 0.84.1 (Nov 27 night): two things Raul saw while playing 0.84.0
- **The monster arriving is drawn in front** (board.hologram): its Sprite3D drew at priority 0 and the standing
  MonsterHolos at 0 / 1 / 2 with no depth written, so the pictures of monsters already on the field showed
  THROUGH the big one. Now the arriving picture is 4 (its glow and Lumen's echoes 3). FxDemo `holo_front` films
  it (FX_SCALE=0.2, skip 1.45, gap 0.13: later frames catch the name banner).
- **A Graveyard flickering between its two top cards**: `_add_to_gy` put a card at gy_pos.y (0.01) + 0.02 + n *
  0.015 while the restack used 0.02 + k * 0.015, and `remove_from_gy` did not restack: after one card left, the
  next landed at the exact height of the card on top and the two faces fought. `_restack(pile)` now runs after
  every arrival and departure, for Graveyard and banished, and a card is never in a pile twice. Test
  `_test_piles_0841` builds a DuelBoard headless (it works without the card database).
- The opponent's Deck showing a picture on top is their sleeve (Cards.back_for_char), not a face-up card.

## 0.85.0 (Nov 28, overnight): difficulty, decks without the generic block, named attacks, a second batch of looks
Raul left a list for the night: (1) the three levels play as well as each should and never do stupid things,
(2) the decks stop carrying the same ten generic cards, (3) the next batch of animations, (4) Tribute / Synchro / Xyz.
### The opponent (native/ai.hpp, rebuilt for linux, macos, windows)
- **What was wrong with Easy**: its "slip" (20% of the time the second idea, if within 150) Set a Raigeki with
  nothing to hit and turned an attacker to Defense on an open field. It failed 3 of 40 boards one run in three.
- **Levels now** (level_of): Easy = 1 deal, 5 answers, ONE turn ahead, no slip, a little noise (60) between answers
  that come out the same. Normal = as before (6 deals, 10 answers, 2 turns, finishing blow 350 ms). Hard = 12
  deals, 16 answers, 2 turns, second look at its 3 best, finishing blow 900 ms, and deal flag 32:
  `OCG_DuelDeterminize` (ocgcore/ocgapi.cpp, a Crossroads addition) leaves in place the hand cards you have shown
  (back from field / Graveyard / banished, or added from the Deck by an effect that is not a draw).
- **Measured** (tests/ocg_match, mirror = the same deck on both sides, 4 decks x 6 duels): with different decks
  the deck decides (all four old / new pairings came out 7-5: the same pairs won). Mirror: Normal vs Easy 12-12;
  a trial Normal three turns ahead vs Normal 5-7 (dropped); a trial Hard (3 turns ahead, second look at 4) beat
  Normal 17-7 BUT failed two boards (no attack on a weaker monster, Raigeki Set at nothing): NOT shipped. The
  second look takes max(value, best next) and undoes the soft penalties; start there. The shipped Hard's edge
  over Normal is NOT measured. In Story and the Academy the level also moves the deck version
  (Saves.story_difficulty = cpu_level - 1 steps), which is the bigger part of the difference.
  `pkill -f ocg_match` from a script whose own text holds "ocg_match" kills that script: use pgrep / kill by pid.
- **evaluate(b, me, next)**: `fight_edge` = what the side whose turn starts can take in battle as the table stands
  (so a one-turn-ahead Easy still sees its weak monster in Attack under a bigger one); +110 / -130 for a face-up
  effect monster. OCG_BASELINE=1 still gives the 0.76.0 opponent.
- **Common sense** (all levels): CS_IDLE (soft, -450): a plain Spell Set with fewer than 6 in hand; a Battle
  Phase entered with nothing that could fight. CS_LEAVE_FREE also for turning an attacker to Defense with their
  field open. play_match counts "idle" too.
- ocg_table: Hard's turn budget 28 -> 42 s; past 140 asks in a turn Hard thinks as Normal (380 ms), not as Easy.
- tests/ocg_boards.gd: 52 boards (12 new "Floor:" ones); BOARD_LOG=1 prints the failing runs; OCG_TRACE=1 prints
  every decision's candidates. 52 of 52 at levels 1, 2, 3 (3 runs each). "Typhoon is not used on its own Set card"
  now accepts the Typhoon being Set (a Quick-Play).
- **Report this play** (duel menu, not online): PlayReport.write -> <saves>/play_reports/play_<date>.txt with the
  two fields, your hand, counts, the last 30 log lines and the opponent's notes on its last 14 decisions
  (OcgDuel.cpu_notes, from the "9:" log lines). Turn one into a board in tests/ocg_boards.gd.
- The line "Plays aggressive / defensive / Sets traps" in Free Duel is gone: it came from the old DuelAI and
  the rules engine has no styles.
### Decks (/home/claude/work/decks85/regen.py, report.txt, card_data.before.gd)
- Measured before: of 73 show decks Monster Reborn was in 73, Pot of Greed 70, Call of the Haunted 70, Mirror
  Force 67, Magic Cylinder 66, Negate Attack 66, Sakuretsu Armor 63; about 10 generic cards of 40 per deck.
- Now: a show deck keeps at most 4 (a theme deck 5): the ones its duelist is known for (KEEP), then the ones the
  fewest other decks kept (none in more than a fifth of the show decks). Freed places: a second copy of the
  deck's own Spells / Traps, then a card of its era from a wide pool (POOLS), least used first. 174 of 229 decks
  changed; totals unchanged; starters and the 10 competitive DECKS untouched. Raul: a generic card a deck really
  needs may stay; what he does not want is the same block in all of them.
### Animations
- **SigFx** (scripts/duel/sig_fx.gd): the named attacks of 49 main monsters as shapes of light (stream, orb,
  thunder, fist, slash, dive, sonic, petals, multi, jaws); board's attack, finisher and old attack path ask
  SigFx.has(inst) first and skip the element's travel / the Type's strike for those.
- **StrikeFx second batch**: Feather Duster / Heavy Storm / Giant Trunade / Cold Wave over the whole back row,
  Super Polymerization, De-Fusion (it used to play the Fusion look: its name contains "fusion"), Power Bond,
  Limiter Removal, the Virus cards, Sakuretsu Armor (spikes on the attacker), Negate Attack, Threatening Roar,
  Gravity Bind family, Scapegoat, Card of Sanctity, Skill Drain, Royal Decree / Imperial Order, Final Countdown,
  Destiny Board; from the hand: Honest (ctx "mine": your monster in the fight), Kuriboh, Battle Fader, Swift
  Scarecrow, Ash Blossom; on the target: Effect Veiler, Shrink, Raigeki Break, Phoenix Wing Wind Blast, Offerings
  to the Doomed. A `match` with several lines cannot sit inside a lambda (parse error): bind a method.
- **Tribute** (board.anim_tribute / _consume_orbs): the card lifts in its Attribute's color and bursts; its light
  (FxOrb, with a tail) waits over the field; the lights spiral into the zone; 1 quiet, 2 shake, 3 light the hall.
- **Synchro**: the camera looks up the column of rings from the floor; each ring has a soft wider one round it.
  **Xyz**: the lights that went into the galaxy climb back out round the monster's place.
- New class_name scripts (SigFx, PlayReport) need `godot --headless --import` in the repo and the
  .godot/global_script_class_cache.cfg copied to yc_test, or the test copy does not know them.
- FxDemo: sig_reel (FX_CARD="A|B"), tribute_show (FX_N), st_card reels. /tmp/stbatch.sh takes DEMO=.
- Checks: test_runner 0 failures, replay check 3 of 3, boards 52 of 52 at levels 1 and 3 with the shipped engine
  (level 2's settings did not change after its 52 of 52). Filmed and looked at: named attacks (two reels of
  seven; the first again after the rings were toned down), Tribute x3, the first Spell / Trap reel (Feather
  Duster, Heavy Storm, Super Polymerization, De-Fusion, Power Bond, Virus), the Synchro's low camera, the Xyz.
  Filmed, no script errors, NOT looked at: the reels with Sakuretsu Armor, Negate Attack, Threatening Roar,
  Gravity Bind, Scapegoat, Card of Sanctity, Skill Drain, Royal Decree, Final Countdown, Destiny Board, Honest,
  Kuriboh, Battle Fader, Swift Scarecrow, Ash Blossom, Effect Veiler, Shrink. NOT run: Windows, Mac, a duel by
  hand, the Report button on a real duel (its text is tested on a made-up table), the decks one by one in duels
  (24 CPU duels over the rewritten decks ended with a winner and no refused answers).
- The update zip now carries ocgbridge.windows.x86_64.dll (the engine changed): it must be extracted over the
  game folder like the .pck.

## 0.86.0 (Nov 28 morning): Hard looked at again, the table shade, an attack for every ace, a first look at three worlds
- **Hard** (Raul: "pon difícil más difícil"). Fixed in decide(): the second look took max(value, best next) and so
  undid the soft common-sense penalties, and it over-rated whatever it looked at twice (a Raigeki Set at nothing
  came out 2000 over ending the turn): now an answer that was marked down gets no second look, and what the
  second look may add is capped at 600. cs_command: leaving a fight it wins with NO Set card across is a hard
  mistake (was soft). Hard is now 3 turns ahead with a second look at 4; 52 of 52 boards at all three levels.
  **Measured: 36 mirror duels Hard vs Normal = 19-17 (6-6, 8-4, 5-7). Hard is NOT measurably harder.** The 17-7
  of the first trial was luck plus the over-rated second look. All levels share the same steady policy and
  evaluation; more search adds little. What would really do it: card-specific play (lines per archetype), a
  better opening for Hard (best of two hands: a hidden edge, Raul must agree), or Hard always on the strongest
  deck version. Raul was told; waiting for his pick.
- **board.shade(dur, depth)**: a dark veil over the table under big effects (named attacks, the set pieces,
  2+ Tributes), so their colors show on a pale table. The veil must sit at y 0.018: at 0.011 / 0.012 it is UNDER
  the table, which is why `_dim_field` (big summons) never showed either; fixed too.
- **SigFx._look** falls back to SummonShow.SIGNATURE: every ace with an entrance has an attack (its two colors,
  the shape that goes with its figure: FROM_FIGURE). Xyz: the returning lights start after the burst, bigger.
- **Worlds, looked at only** (/tmp/tour.sh <district> <tag>: four free-camera shots where you arrive; nothing
  changed): Academy looks the most finished (empty lawns and beach, flat water, plain sky); Satellite is the
  weakest (one flat gray slab, junk piles of flat colored panels, nothing beyond the fence); New Domino has plain
  gray towers, an empty highway and no wet look in the rain. Domino and Heartland not looked at.
- Checks: test_runner 0 failures and replay check 3 of 3 (before the veil height changed, a constant); the shade
  seen in one film (Torrential Tribute); the fallback attacks filmed without errors, frames caught their ends.

## 0.87.0 (Nov 28): real sound for the whole game (ElevenLabs), and Satellite rebuilt
Raul approved the doc "Plan de sonido" and lifted the credit cap. How it all works: `tools/dev/sound/README.md`.
- **Made**: 140 short sounds, 10 loops of air (30 s), 18 music tracks (2 x 110 s, 14 x 90 s, 2 x 20 s endings).
  24,443 credits (sounds 475, air 1,000, music 22,800, sandbox 168); 111,282 left of 783,423 until about Dec 21.
  Music costs 15 credits a second (the estimate call says double). 28 MB of ogg in `audio/`.
- **In the game**: every name the game already played has a real file (`Sfx.bundled`); with no file the old tone
  plays. New moments with a sound of their own: ace_enter / boss_enter (SummonShow), fate_draw, attack_stopped,
  gone_<style> (anim_destroy), sig_<shape> (named attacks), st_<key> (32 Spell / Trap looks), notify (a toast that
  comes with no other sound), purchase, deck_save, star_chip, unlock. The air of each place is a real loop through
  the old `Sfx.ambience` / `Sfx.weather`, on its own "Ambience" bus with a slider in Settings (default 0.8).
  A hard limiter on Master. Real loops play 5 dB over the built ones' level (REAL_LOOP_DB): at the same level they
  were lost under the music.
- **Found by recording the game's own sound** (`tools/dev/sound/movie.sh` + `match.py`): every duel against an
  opponent with a theme (cocky, cool, dark, wild) had NO music. The duel asks for "duel" and, a moment later, for
  the theme; the first change of track was still running and, when it finished, stopped the player the second
  track had just been given. It was like this before 0.87.0 too (same code with the generated tracks). Fixed:
  `Music._begin_fade` keeps one change of track at a time. Test `_test_music_switch_087`.
- **Satellite** (`scripts/roam/sat_scrap.gd`, class SatScrap): heaps of things with a shape (tyres, drums, pipes,
  corrugated sheets, beams, fridges, washers, wrecked cars and vans, broken concrete), each kind ONE mesh drawn
  many times with its own colour (Kit -> MultiMesh; the shared painted material of BoxBatch). The old
  `_sat_heaps` is still rolled and thrown away so the dice after it do not move. `broken_ground`: worn patches,
  holes down to the dirt with rubble, 26 heaved slabs with their iron showing, wide cracks; it keeps off roads,
  the ring, the walking routes, NPC spots and every collision body on the floor (`note_solids`), and it runs
  LAST. `outskirts`: seven sheds with saw-tooth roofs (a few panes lit after dark), two yard cranes, tanks, a line
  of pylons, heaps out to the horizon, dirt and wheel tracks, and the half-built bridge over the water toward the
  far city (x 62, z -24 to -102). Smoke from three heaps and two sheds. **Haze**: `ArenaDistrict._apply_look`
  (smog = true) browns the horizon, the fog and the clouds on top of whatever hour it is; `_look_now` is put back
  to what the clock asked so `refresh_look` cannot stack it. Tests `_test_satellite_087`.
  Measured in the same four views before / after (software renderer, counters only, NO frame rate): draw calls
  1142/1577/1302/807 -> 1118/1590/1294/806; triangles 442k/872k/612k/609k -> 570k/997k/720k/722k (+14 % to
  +18 % where you walk, +29 % from above). The "detail" setting scales the number of pieces (0.45 / 0.7 / 1).
- **Dev**: `ONLY_TEST=_test_x godot --headless --path . res://tests/test_runner.tscn` runs one test; the tour
  prints draws / triangles at each shot; `/tmp/tour2.sh <tag> "<shots>" [--tod=sunset]`.
- **NOT checked**: nobody has HEARD any of it (I cannot): lengths, levels, silence, loop seams and presence in
  recordings of the running game were checked, not how it sounds or whether a music track fits its place.
  Not run on Windows or Mac. No real frame-rate number for Satellite. The other worlds' rain and night loops were
  not recorded in a session. Turbo duel mix not recorded.

## 0.88.0 (Nov 28, 2026): the hitching found, a quiet loading card, Lumen in 3D, 514 more card looks, a new crowd

Raul's list, one build: the jerking in the first seconds of a world ("aunque vaya a 100 FPS"), music and Lumen
starting behind the loading card, gray Lumen cards on his brother's PC, Lumen's monsters in 3D on the field,
100 to 200 more famous cards with their own animation, better people watching duels, New Domino and the Academy
polished.

- **The hitching. Five causes, all measured headless (`/tmp/walkperf.sh`, `--frame-log`, `LOADING_HEADLESS=1`):**
  1. `RoamScene._panel_open_now` searched the WHOLE tree for SidePanels (`find_children`) on every frame: 12 ms a
     frame in the Academy (12,400 nodes), 6 in Domino, for as long as you were in a world. Now a group
     (`side_panels`, joined in `SidePanel._init`). Academy walk, same 14 legs: 297 frames over 25 ms -> 4.
     **Never search the tree per frame; if you add a per-frame question, time it in the Academy.**
  2. `Router._settle` counted its limits from when the card came up, so a world that takes longer than 9 s to
     build (Academy, Domino) dropped the card the instant it was built. Limits now count from the end of the build.
  3. StarLife's walkway grid in the Academy: 43 s of work done in 2 ms slices while you walked, thrown away at
     every update (the version was in its cache signature). `StoryCamera.blocked_at` now looks only at the props in
     the spot's 4 m cell (294 ms for the whole grid) and the signature is `GRID_REV|district|solids`.
  4. Every 5 s on the main thread the shipped game (with its "Crossroads Data" folder) asked the disk some sixty
     questions, copied `place.cfg` and wrote a stamp (`Saves.push_live`), after `note_place` had rewritten
     `place.cfg` whether you had moved or not. Now `push_live_later` on the WorkerThreadPool (one at a time), and
     `note_place` / `Campus.note` only when you have moved. `settle_background()` / `settle_place()` wait for them
     before a slot save, a restart and on the way out. **Not measurable here** (no Windows, no antivirus): this
     one is reasoning, not a number.
  5. First drawings: `RoamScene._look_round()` turns a temporary camera every way (and into each room) behind
     the card so pipelines compile there. On lavapipe (Forward+, Satellite): 67 draw-time pipeline compiles
     behind the card, 0 after it.
  All five worlds after: 1 to 9 frames over 25 ms in a whole walk (Academy 1, Satellite 1, Heartland 3, New
  Domino 5, Domino 9), isolated, none attributable to script time in the log.
  Dev: `--frame-log` now prints `PHYS ...` with where a slow physics step went, `PIPES`, `LOADING begins/ends`,
  `SETTLE`, `LOOKROUND`. `/tmp/allworlds.sh <tag>` walks all five (run it ALONE: a rendered job at the same time
  ruins the numbers; that cost me a wrong reading once).
- **Loading card**: silent of the world. `Router.go` hushes music (`Music.hush`), air and weather and mutes the
  SFX and Voice buses; `Router.when_shown(f)` is where a place starts its music, air and Lumen's first line; the
  card has its own quiet air (`Sfx._loading_pad`, made by code, on the Music bus, -15 dB) and a soft "arrive"
  chime. The next scene is read with `ResourceLoader.load_threaded_request` while the card turns. One `_settle`
  at a time (`_settling`).
- **Gray cards** (reproduced: `/tmp/mtool/gray.gd`, GRAY_MODE=pulse): a face drawn on a viewport asked for
  UPDATE_ONCE; a drawing forced by `Router.pulse` (busy ring, loading card) before the face's Controls were laid
  out used that one drawing on an empty viewport. `CardDB._new_viewport` now draws for 3 real frames, checks the
  picture is not one flat colour (`_drawn`), then stops; `_bake_step` counts real frames. **The same bug was in
  MapPhoto** (black minimap when the look-round forced a draw): fixed the same way, and the photo is awaited.
  **Rule: never UPDATE_ONCE for something made in the same frame as a possible forced draw.**
- **Lumen in 3D on the field**: `MonsterHolo.LUMEN_3D` (her seven monsters). `_setup_spirit` hangs a
  `LumenSpirit` from a pivot instead of the picture planes: arrives turning out of a point of light, hops or turns
  now and then, turns once and darts forward when her card lifts to attack, tears and recoils when hit, goes up
  and out when she leaves. `LumenSpirit.bright` (0.3 on the table) + shader uniform `own_light`: lit by herself,
  or the table's lamps make her a white blot. Forms 8 (Aurora) and 9 (Nova) are new shapes; 5 to 7 stay the card
  pictures of three Spells (CardDB.LUMEN_FORMS). The lowest "detail" setting keeps the picture. Demo:
  `--fxdemo=lumen3d`.
- **CardShows** (`scripts/duel/card_shows.gd`): 338 Spells / Traps -> [piece, style, colour A, colour B], 23
  pieces (draw, revive, bury, search, call, fuse, equip, weaken, counter, strike). Aimed pieces play a first beat
  where the card is played and land on the target through `StrikeFx.card_on`. Hooked at the end of
  `StrikeFx.card` (the older one-by-one set pieces win). **SummonShow.SIGNATURE: +176 monsters** (319) with
  entrance, line (Spanish in es_strings) and attack name. Reels: `FX_CARD="A|B|C" /tmp/fxdemo.sh st_card 12 2.1 0.8`.
- **Crowd**: `DuelArena._fan_parts()`: shoulders, flat chest, neck, hair (part 5: short / bob / long by
  instance), arms bent with hands on the lap, legs in the seat. 424 triangles (old 420), 508 standing (old 564).
  The shader: breathing, head turning and nodding, leaning, clapping; arms go up through the front. "people" 0
  keeps the old figure (`OLD_FANS=1` forces it for a before / after picture). `/tmp/crowdshot.sh <tag>`.
- **CityPolish** (`scripts/roam/city_polish.gd`): the same idea as SatScrap for clean places, nothing solid.
  New Domino: kerbs, inlaid bands, slabs of other tones, rings round the plaza, arrows, stop lines, manholes,
  grates, bollards; the highway ring got girders, cross beams, pillar heads, parapets and lamps. The Academy:
  shells, pebbles, starfish, driftwood, weed on the tide line, beach grass, patches in the lawn, edging stones.
- **NOT checked**: nothing was run on Windows or on a real GPU: every timing is headless or software-rendered.
  Nobody has heard the loading air or the chime. The CardShows pieces were looked at one frame each (two reels),
  not card by card, and not inside a real duel with a real target. Lumen 3D was looked at in the demo, not in a
  played duel, and not in Defense Position. Domino and Heartland were measured, not redecorated. The threaded scene
  load and the background save copy were not exercised on Windows.

## 0.89.0 (Nov 28, 2026): the loading card keeps moving, street pieces in every world, the card looks reviewed

Raul, after 0.88.0: "del 1 al 5 ahora en el proximo build", and the isolated slow frames if their cause turns up.

- **The loading card's stalls** (Academy, headless, frames the card stood still over 80 ms: 31 -> 8; build 12.9 s
  -> 10.4 s):
  - `CityBuilder.read_ahead(district)` / `remember(district)`: the prop models a place used the last time are
    asked for on other threads the moment it starts loading (`<user>/props_<district>.txt`, written when the place
    is built). `prop()` takes the threaded one; if it is not read yet it WAITS WITH `Router.pulse()`, so the card
    turns while it waits (a plain `load()` stands still). The first visit ever is as before.
  - The scene itself is read on a thread (0.88.0) and that is now measured: the 690 ms stop at the scene change
    is gone.
  - What is left: one 450 ms stop before the card shop's counter in the Academy's hall (not found: not the
    counter's own boxes) and 110 to 160 ms for each person's model (`Avatars.load_model`, on the main thread).
- **The isolated slow frames** (item 6). An empty Godot project on this machine has none in a minute, so they are
  the game's. Found one for sure: **on the main menu**, every 3.4 s the line-up of duelists swaps one bust, and
  building a duelist's portrait for the first time (`Avatars.portrait`) takes 75 to 140 ms on the main thread
  (`PORTRAIT ... made in N ms` under `--frame-log`). Not fixed: it stops by itself once everybody in the pools
  has been shown, and building them all ahead would keep some twenty live viewports. **In the worlds** the three
  or four slow frames per walk do NOT line up with figures, portraits or the physics step (all timed now: `FIGURE`,
  `PORTRAIT`, `PHYS` lines), and the engine reports 3 to 7 ms of script time for them. My reading, not proven:
  the loader threads fighting the main thread for this machine's two cores. `DEV_FREEZE=Avatars,scene,...` (stops
  those nodes' processing 24 s in) and `/tmp/idle.sh <tag> "<list>"` are the tools; freezing each group alone did
  not single one out.
- **CityPolish, round two** (`RoamScene._polish_world`, run last, when doors, seats and where people stand are
  known; skipped in story chapters):
  - `along_walls(scene, c, radius, roads, clear, look)`: finds the buildings by their collision boxes
    (`buildings()`), and sets planters, pots, flowers, crates, vents, A-boards, hydrants and bins along their
    foot, facing out, in the world's tones ("planter#c9783e": the piece and the colour of its painted part).
    Never on a road, within 2.6 m of a door / seat / person, or where the way past is under 1.5 m. Not solid.
  - `domino()`: repairs and seams in the tar, manholes, drains, relaid slabs. `heartland()`: rings of pastel
    paving round the fountain, spokes, stars set in the floor.
  - It is still small things. A world does not change character with them the way Satellite did with its
    heaps and outskirts: for that a world needs pieces of its own (facades, a skyline), one world at a time.
- **CardShows reviewed** three frames a piece (`--fxdemo=shows_reel`, `/tmp/showsreel.sh <from> <to>`).
  Ten of the 23 were weak on the table (the three equips, the three weakens, bolt / blast / cross strikes, bury;
  and any card with dark colours, since the pieces are drawn by adding light). Now: `_vis()` lifts a dark colour
  to something that shows, `_land()` puts a lit base (glow, ring, glyph) under every piece that lands on a card,
  and the equips have a shaft / column / seal of their own.
- **Lumen 3D** checked with two of her forms in Defense Position (demo `lumen3d`). Two whole autoplay duels with
  the Echo deck ran without script errors, but the log does not say whether she was summoned in them, so that is
  not a check of her in a played duel.
- **NOT checked**: nothing on Windows or a real GPU. The read-ahead of models and the threaded scene load were
  measured headless only. The wall-side pieces were looked at in New Domino and Domino from one or two views each,
  not walked past; the Academy was not re-toured after they were added. The strengthened pieces were re-filmed
  only in part. The menu's 3.4 s hitch is still there.

## 0.90.0 (Nov 28, 2026): every Echo monster is the figure on its card, in 3D, facing the opponent

Raul, minutes after 0.89.0, with photos from his PC (225 FPS, Vulkan): Echo Messenger was still a flat picture
("esa tambien es echo"), the 3D ones looked at him instead of at the opponent, and "Lumen Echo Aurora luce como
Lumen normal, no como la foto de la carta: tienen que ser los mismos 3D". He took it that models of the card
figures existed. They did not: the card pictures are paintings (0.81.0). **What I had built in 0.88.0, the little
spirit with rings and rays added for each form, was not what he asked for.**

- **Ten models made from the ten paintings**: Meshy image-to-3D (meshy-t2.5 smart topology, 8 to 12 k triangles,
  texture meshy-n1 from the same image; 15 credits each, 150 in all; task ids in the session). Input:
  `assets/originals/<id>.png`. Kept on his Mac in `Yu-Gi-Oh! Crossroads/meshy_work/echo3d/` (png + glb, 3 to 5 MB
  each). In the game: `assets/models/echo/<id>.glb` with the texture brought down to 1024 px JPEG by
  `/tmp/glbshrink.py` (rewrites the GLB's image in place; 0.5 to 0.85 MB each, 7.3 MB in all). These are our own
  original figures: the rule against feeding official art to Meshy is untouched.
- `MonsterHolo`: `ECHO_MODEL`, `_fit_model` (height from the card's Level and ATK, feet on the floor, UNSHADED
  with its own texture: lit by the table's lamps it washes white), its own float / sway / breathing / hop / turn /
  tear by code (`_hop3`, `_turn3`, `_tear3`), no rig and no animation clips. Lumen, Echo Spirit is still
  `LumenSpirit`; Echo Twin is two of them (the second rose). `LUMEN_3D` (the code shapes, forms 1 to 4, 8, 9) is
  now only the fallback when a model file is missing.
- **Facing**: yours face away from you (toward the opponent), theirs toward you; all are tipped away from the
  camera by 0.42 rad so the figure shows, not the top of its head.
- Demo: `FX_IDS=id,id,... /tmp/fxdemo.sh lumen3d 4 1.0 0` (first five yours, the rest theirs; `FX_DEF=1` puts two
  in Defense Position). Test `_test_090`.
- **NOT checked**: only looked at in the demo, one view; not in a played duel, not on Windows. The backs of the
  models are what the generator guessed from a front painting. Echo Twin and Echo Spirit were not re-filmed after
  the change of facing (their creation and facing are tested, not looked at).

## 0.91.0 (Nov 28, 2026): which monster an Equip card is on, and a Replays screen you can search

Two asks from Raul. His brother: two turns after equipping, nothing on the table says which monster the Equip
Spell is on. Raul: with many favorites, the Replays screen has no way to search, narrow or sort.

- **Equip links** (`DuelBoard`): static `equips_now(state)`, `equip_pairs(state, inst)`, `equip_note(state, inst)`
  read `inst.equipped_to` (kept by the ocgcore bridge: messages 93 / 95 and the field refresh). While the pointer
  is on an Equip card: a line of light to its monster and a ring at each end (`show_equip_links`, cleared by
  `clear_equip_links` when the pointer leaves; a few beats then it holds). On a monster: lines to every card
  equipped to it, the opponent's too. `DuelScene._on_board_card_hovered` calls both.
- **Card panel** (`DuelHUD.inspect`, hook `hud.equip_note`): "Equipped to: X" on the Equip card, "Equipped with:
  A, B" on the monster, in the gold note line (after Xyz Materials if there are any).
- **Replays screen** (`ReplayList`): a search box (name of the replay, either duelist, the date; any word, no
  accents or capitals needed), "Show" (all, favorites only, not favorites, victories, defeats, Turbo Duels, with a
  name), "Order" (newest, oldest, opponent A to Z, fewest turns, most turns), "Showing N of M", and a "Show all
  replays" button when nothing fits. `ReplayList.pick(rows, query, show, sort)` is static and tested. The choice
  stays for the session (static vars), so coming back from watching a replay lands on the same list.
- Dev: `/tmp/fxdemo.sh equip_link 2 0.8 0.3` (`FX_DEF=1`: pointer on the monster); `--open=replays
  --replays-view=<show>,<order>,<search>,<stars>` for a picture. Test `_test_091`.
- **NOT checked**: the equip link was looked at with cards placed by the demo, not in a played duel with the
  engine doing the equipping (the field it reads is the one the equip beam of 0.6 s already used); with a
  monster's hologram standing on the card; with a controller. The Replays screen was looked at in three pictures;
  typing in the box and the dropdowns were not operated by hand. Nothing on Windows.

## 0.92.0 (Nov 29, 2026): the start of the game and the loading card looked at again, big pieces for New Domino and the Academy, a replay's decks

Raul, after 0.91.0: of the things I offered he wanted the big pieces for New Domino and the Academy and the jerks
that were left. In the worlds the walking is fine now ("1 o 2 así random"). What he still sees: the loading card
"a veces baja un poco y se nota como que se traba", and at the start of the game, before the flight over the
four worlds, "baja como a 2 FPS, a 5" for a few seconds. While I worked he added: the Replays screen should say
more without having to watch the duel (the decks' names, maybe the cards).

**The start of the game.** Measured headless with `--frame-log`: with the studio's name on screen the opening
built its four worlds (`IntroCinema.build_all`, one frame each of half a second to a second here) and then made
a dozen portraits one frame after another (100 to 180 ms each: models read on the main thread). That is his
2 to 5 FPS.
- `FirstStart.hold` / `prepare()` / `begin()`: `MainMenu._ready` now decides which opening is due BEFORE the
  boot card goes, makes it early, awaits `prepare()` (the four worlds, the faces) behind the card, and calls
  `begin()` after `Router.boot_end()`. The card stays up a little longer; the show then starts whole.
- `prepare()` first asks for every face with `Avatars.prepare_face` (their files are read on threads while the
  worlds are built).

**Portraits (the menu's jerk every 3.4 s, and any face shown for the first time).** `Avatars.ahead(key)`,
`eased(key)`, `_ahead_step()`: a face is made ready one step a frame (file on a thread, then the model, then each
borrowed motion in a frame of its own: `_borrow_clips(g, file, one := true)`). `prepare_face` is now `ahead`.
The menu's lineup uses `ahead` / `eased`. Here: 50 to 80 ms per new face before, 1 to 2 ms after (16 ms for one
that changes into a dorm jacket). `_own_kept` takes a model made ahead (`made`).
**Not solved, and I cannot measure it here**: one of his OWN duelist files (50 MB with its textures) is still
built on the main thread (`GLTFDocument.generate_scene`) the first time; my stand-ins are small, so I do not
know what that costs on his PC. That is what the journal is for.

**The loading card.** `GAP_SITES=1` with `--frame-log` prints `STALL n ms FROM <site> TO <site>`: the stretch
between two calls of `Router.pulse()` (the old DRAWGAP only said where it ended). `/tmp/loadgaps.sh <tag>
<districts>` runs a world headless and sums the gaps. Found and fixed:
- `ShopInterior._dress`: the best card of three sets was found by SORTING each whole set (0.33 to 0.47 s each,
  three times, in every card shop). Now one pass.
- `ShopFittings.faces()`: went through all 12,759 cards to set the monsters apart, then made twenty faces, no
  pulse (0.4 s: the "stall before the shop counter" of 0.89.0). Now picks straight from the list, a pulse a face.
- `Avatars._scene_now`: a person's bundled model that nobody had read ahead was `load()`ed on the spot (0.15 to
  0.2 s each, several per world). Behind the card it is now read on a thread and waited for with pulses.
- Second visit, longest stretch without the card moving: Academy 413 → 127 ms, Domino 466 → 103 ms (this
  machine, headless). What is left is around 100 ms here: `PerfPass.settle`'s start, one person at a time in
  `WorldLife`, the Academy hall's furniture.

**PerfJournal** (`scripts/core/perf_journal.gd`, new class): always on, one clock reading a frame. Every frame
over 70 ms and every stand-still of the loading card over 250 ms becomes a line (when, how long, behind the
card or in front of you, and what was being made: `PerfJournal.note()` is called for portraits, models, scenes,
people). A sum per place. Written to `Crossroads Data/Crash reports/performance.txt` when the place changes and
when the game closes. **Ask Raul for that file**: it is the first real measurement from his PC.

**Replays.** A replay's first lines now keep `deck_names` (as the decks were called when it was played);
`Replays.deck_names(d)` falls back to the deck keys for older files ("" for a deck of your own). The row says
"Decks: A vs B" and the search matches them. The eye button opens `_details(h)`: result, turns, LP, starting LP,
who went first, difficulty, date and version; for each duelist the deck's name, its make-up, six cards it is
known by (`top_cards`, thumbnails) and "See the whole deck" (`DeckPeek.of_lists`, the existing deck viewer given
a list). Only that one file is read, when asked.

**The big pieces** (`scripts/roam/world_marks.gd`, `WorldMarks`; `scripts/roam/loop_train.gd`, `LoopTrain`). Each
is ONE mesh with a colour on every corner (`SatScrap.MB`) plus one per colour of light; all our own designs.
- New Domino (`WorldMarks.new_domino`, called at the end of `NewDominoBuilder.build`): the highway ring dressed
  (flared pillars with a collar of light, parapets and posts, a line of light under the deck, portals over the
  lanes every 13 m, lane signs on every other one); the Skyline, a three-car train on a beam above the highway
  (it goes round, slows into its station on the south road, waits six seconds, leaves); three towers beyond the
  backdrop, at the end of the long views: the Spire (north, 176 m), the Twins (east), the Sail (west).
- The Academy (`WorldMarks.academy`, in `_build_street_furniture` before the polish): a harbour west of the
  pier (boardwalk with a rope rail, boathouse and slip, rowing boats on the sand, three boats at moorings that
  ride the swell with the ferry, a breakwater of boulders with a beacon, flag mast in the three dorm colours);
  the Champions' Walk on the south-west lawn (paved round, dais, three banners, seven plinths each with a card
  of light turning: frames of light, no pictures); the Observatory Rock in the sea to the west (a crag, a domed
  observatory, a jetty and steps: scenery, not reachable) and eight rocks standing in the water.
- Dev: `/tmp/topview.sh <district> <tag> "<name:x,y,z,lookx,looky,lookz;...>"` for pictures from any point.
- Tests: `_test_092`. CI: 0 failures, 3 of 3 replays matched.
- **NOT checked**: nothing was run on Windows or on a real graphics card, so how the start of the game FEELS now
  is not something I have seen: the claim is where the work happens (behind the card), seen in the log and in
  screenshots of the sequence (card, studio name, worlds). The whole opening of a brand-new duelist
  (`opening == 1`) and the language-pick start were not run after the change. The loading card was measured
  without drawing (headless). His own duelist models are not on this machine. The big pieces were looked at in
  daylight with rain only, not at night; the train was seen standing at its platform (held there for the
  picture), its going round is tested by numbers, not watched. The Observatory Rock was seen from the pier and
  from the Champions' Walk, not close up. The replay details were looked at in one picture; "See the whole deck"
  from it was tested (the viewer builds with the right number of cards) but not looked at.

## 0.93.0 (Nov 29, 2026): the Turbo ride rebuilt as a game of its own (a real ring, a runner with weight, riders that race, real sound)

Raul: the highway "felt wooden, far from fun": the handling, the look at speed, the curve, passing, challenging.
He approved a four-part plan (handling on a real track, rivals, graphics, sound) and asked for all of it in one
build. He did not answer arcade or realistic, nor keyboard or pad: it is arcade (slide and turbo), and both work.

**What it was.** A treadmill: a straight strip, the bend drawn by a shader, speed moving toward a number, the
bars moving you across like a cursor, riders changing lane by the clock, one hum made by code.

**What it is.** Everything on the ring lives in track coordinates: `s` (meters along the lap, 0 to 2600) and
`d` (meters across, + to the right).
- `scripts/turbo/ride_circuit.gd` (`RideCircuit`): the ring as a closed curve through 22 points (`CONTROL`),
  scaled so the lap is exactly 2600 m, sampled every 2 m: position, direction, how hard it bends (`kappa`, + to
  the right), slope, banking. `frame(s)`, `at(s, d, y)`, `bend(s)`, `gap(a, b)`, `next_corner`, `corners()`,
  `report()`. Ten corners, radius 43 m (the hairpins) to 196 m (the sweepers), both ways, 25 m of climb. The
  zones are where they were (Satellite 0-500, tunnel 500-800, bridge 800-1500, Tops 1500-2300, tunnel to 2600).
- `scripts/turbo/ride_bike.gd` (`RideBike`): the runner. Six gears with a cut in the drive at each change, a
  drive curve that tails off toward the top speed, engine braking, a brake, LEAN (the bars ask for a lean, the
  lean takes time, the lean is what turns it), road help (part of a bend taken for you, a slider), grip shared
  between braking and turning, the slide (hold it in a bend: it turns on the rear tyre, charges in three stages
  and pays out a burst of boost when let go), barriers (a scrape, or a crash when hit square), air off the
  ramps, wheelie and nose-dive. `RideBike.tune` are the player's Handling sliders (saved in `[handling]`).
- `scripts/turbo/ride_ai.gd` (`RideAI`): the other riders drive the same runner with the same bars. They brake
  for what is ahead, take a line (wide, tight, wide), go round slower things, cover your line by `nerve`, and
  now and then get one wrong. Skill by the duelist's difficulty (0.74 / 0.84 / 0.93).
- `scripts/turbo/ride_world.gd` (`RideWorld extends TurboTrack`) and `ride_scenery.gd`: the road as real
  geometry (asphalt shader with lane dashes, edge lines, kerbs in the corners, wet look, pools of lamp light),
  barriers with a line of light, supports, lamps, two tunnels, the sea, Satellite (containers, sheds, cranes,
  chimneys), the bridge (two towers, cables, ships), the Tops (lit towers, frames of light over the road), a far
  skyline. It inherits the riders, trails and sparks from the Turbo Duel's track; `place_bike(i, bike, delta)`
  puts a runner where its RideBike is (heading, slide angle, lean from the pull it is really making, wheelie,
  wheels turning, rider tucking). `tyre_fx` (smoke and sparks in the colour of the charge), `boost_fx` (a
  pointed flame), `mark` (260 pooled tyre marks), `_soft_trails` (the trail seen from the saddle: thin streaks).
- `scripts/turbo/ride_audio.gd` (`RideAudio`): the engine is a real motor held at four speeds (ElevenLabs; see
  tools/dev/sound/README.md, "The Turbo ride's sounds"), each file bent to the note the revs ask for and faded
  into the next; gear cut, pops on the overrun, tyres, barrier, wind, the boost's fire, all real loops. The
  other riders' engines are the middle file, heard from where they are. The voices made by code remain as the
  fallback for a missing file.
- `scripts/turbo/turbo_ride.gd` was rewired in place, not rewritten: events, Grand Prix, garage, duels, exits and
  the save are the code they were, fed from the new pieces. New: chase camera in the world (it stays close at
  speed, looks into the bend, rolls a little with the lean, FOV with speed), speed / rev / gear gauge with the
  TURBO bar and the slide's charge, a map of the ring, the Handling panel (H, or R3 on a pad: grip, quickness,
  road help, slide, camera distance, camera shake), a turbo you fill by riding well and spend with Shift / LB,
  races that start with you IN the pack (8th of 11; a sprint is a line abreast), a race to the next real bend
  as the challenge before a duel. Space no longer answers prompts (it is the slide). On a pad B no longer
  slides (B is "back" and left the ride). The stick only steers (throttle and brake are the triggers).
- Six more runners (`assets/models/vehicles/runner_c..h.glb`, Meshy from our own pictures, 24 k triangles, 1 k
  texture): Apex, Brute, Phantom, Marshal, Classic, Scrambler. The garage lists eight frames; each rival rides
  its own (Trudge the Marshal). All original designs.
- Save: `turbo/ring = 2`. An older save keeps riders beaten, chips, wins, garage; best lap, time-trial best,
  ghost and medals start again (they were times on a straight road). Medals: 56 / 61 / 68 s.
- Dev flags: `--ride-auto` (the autopilot rides at the game's speed), `--ride-slide`, `--ride-boost`,
  `--handling`, plus the old ones. `/tmp/rideshot.sh`, `/tmp/shots093.sh` for pictures.
- Tests: `_test_093` (the ring's length and corners, gears, brake, lean, a slide through the hairpin and its
  burst, a rider of skill 0.72 and one of 0.95 lapping clean, the world's pieces, eight runners, the real
  engine's note across the revs, the sounds, the Spanish).
- Measured here: the autopilot (a RideAI of skill 0.9 in your seat) wins a sprint from the front row, finishes
  2nd in a circuit from 8th on the grid (1:04), bronze in the time trial (1:03), 3rd of 11 in an elimination;
  the corner race and the Grand Prix both end in their duel. A rider fed like a keyboard (keys eased in, a
  decision eight times a second) laps clean with road help at 0, 0.35 and 0.6. Pictures: 250 to 300 draws, 110 k
  to 480 k triangles (the grid with eleven runners is the heavy one). The recorded mix (`--write-movie`): no
  clipping, the engine at about -17 dB with the throttle open and -22 shut, its note climbing through each
  gear and falling at each change. CI: 0 failures, 3 of 3 replays matched.
- Found on the way: an old prism of solid light was still being drawn as the boost's flame (a slab of cyan
  behind the runner); the trails hung from the runner and tipped into the road on every wheelie; the chase
  camera trailed twice as far back at top speed, leaving the runner a speck; on a pad B was both "slide" and
  "leave the ride"; the stick pulled back braked; the true revs only move between 0.8 and 1 in the top gears
  (`RideBike.revs()` is what is heard and shown now); names over riders filled the screen when close.
- **NOT checked, and it matters here**: how it FEELS to ride. Nobody has held the bars: the numbers say it can be
  ridden and raced, not that it is fun. Expect a round of tuning from Raul's first ride (the Handling panel is
  there so he can try values himself and say which felt right; make those the defaults). Nothing was HEARD:
  the engine is real recordings bent by measured notes, but whether the fades between the four files sound
  like one motor is for ears. Nothing was run on Windows or on a real graphics card, nor with a controller
  plugged in (the pad code reads any connected pad through the player's own button mapping; untested).
  The rain was seen in one picture at night; dawn in one. The six new runners were looked at with a rider
  seated from the side, not from every angle. Exits were tested to the prompt and the leaving, not the arrival
  in each city after the change. The Turbo Duel itself (the duel on the move) still uses the old `TurboTrack`
  road: its tests pass, it was not looked at again.

## 0.94.0 (Nov 29, 2026): the start of the game stops standing still, the ride's camera steps back, Speed Spells become cards you own

Raul after riding 0.93.0: the races are "much better"; the camera is too close and feels abrupt; the game
still stutters for 4 to 6 seconds when it opens (2, 4, 8 FPS on the start card); and Turbo Duels put Speed
Spells he does not own into his deck, all with the same picture. He approved a plan for the four.

**The start of the game.** In 0.92.0 the opening's work was moved behind the start card and measured with
nothing drawn: the card then stood still instead of the logo. What that work was, on this machine, with
`/tmp/bootwork.sh` (the start run headless with `LOADING_HEADLESS=1 GAP_SITES=1 --frame-log`; `STALL` is a
stretch of work between two redraws of the card): 34 stretches over 60 ms, about twenty of them a tenth of a
second each (a model read with a plain `load()` in the middle of building a world), one of a full second (the
rules engine reading its cards), half a second for the first portrait (asked for before its face was ready).
- `CityBuilder.read_ahead_start(districts)` at the first frame: every model the start used last time
  (`props_start.txt`, written by `start_done()`; failing that the districts' own lists) is read on other
  threads, and so are the two runners on show in New Domino and the model that lends its motions to the faces.
- `OcgCore.load_ahead()`: the rules engine loads on a worker thread; `ensure_loaded()` waits for it if it is
  needed sooner; `settled()` never waits. The "engine did not load" toast is said once it is known.
- `FirstStart._prepare_bands` waits for each face to be ready (`Avatars.is_ahead` / `eased`) before asking for
  its portrait; the world titles are measured once and scaled (every size from 110 down used to be drawn).
- Redraw points (`Router.pulse()`) between the menu's building steps, inside the opening's world loop, the face
  steps, the posters' walk through every card (now done once, `CityBuilder._poster_ids`).
- After: 9 stretches over 60 ms, the worst 97 ms (three of those are frames spent waiting for a file, not
  work). The time before the first frame (the engine starting, the card lists: 7 s here) is as it was.
- **NOT measured: his machine.** The numbers are this one's, with nothing drawn. What a redraw costs on his
  graphics card while four worlds are drawn for the first time is not known here. `performance.txt` from his PC
  after this build says whether the start card still stops, and for how long (lines "the loading card stood
  still"). Ask for it.

**The ride's camera** (`turbo_ride.gd _place_camera`): a third further back (5.6 m standing, 7.1 at top speed,
was 4.2 and 5.2), higher, and it no longer hangs on a fixed length of string: the distance never lags, while
the direction it looks from, its place across the road, its height over a jump, where it looks, its roll and
its field of view all ease (`_cam_back`, `_cam_dir`, `_cam_d`, `_cam_y`, `_cam_roll`). Roll with the lean is
half what it was, the field of view moves less and slower, the shake is smaller. The slider is unchanged.

**Speed Spells.** Until now `duel_scene` appended seven of them to both decks in a Turbo Duel. Now:
- `Collection.duel_lists(mine, theirs, turbo)`: your list is never added to; the rider you face still carries
  seven (unless their list has some); at a table any Speed Spell is taken out (a safety net).
- They are owned like any card (up to three): `speed_gift()` (two Full Throttle and a Tailwind, once),
  `speed_pool()`, `speed_copy()`; the Turbo Pack (`PACKS` key "speed", 250 DP, three cards you still lack, one at
  a time, on every shop's shelf like the Echo Pack); a Speed Spell for beating a rider on the highway, for
  winning a race, for each new time-trial medal (`TurboRide._speed_prize`).
- A deck with one in it is a Turbo deck (`slot_is_turbo`). `active_deck()` never returns it: with a Turbo deck
  open, table duels use the deck you last chose with "Duel with this deck" (`table_slot`, a flag on the slot),
  else the fallback. `turbo_deck()` is what Turbo Duels ask (the highway, the Grand Prix, the story's two Turbo
  Duels): the deck picked to ride with (`ride_slot`, a flag), else the open Turbo deck, else `active_deck()`.
  Free Duel refuses to start a Turbo deck with Turbo off.
- Deck list: Turbo and Table filters, a TURBO tag (RIDING on the picked one), "Ride with this deck" /
  "Use in Turbo Duels". Deck builder: a "Speed Spell (Turbo)" class filter, a line under the count the moment
  the deck becomes a Turbo deck, the use button rides instead of duels.
- Each has a picture of its own: `assets/originals/speed/<id>.jpg` (656x600, Meshy text-to-image,
  nano-banana-2-1, 88 credits, anonymous riders in plain suits and full helmets, no show characters; prompts by
  task in `tools/dev/art/speed_spells_meshy_tasks.json`, originals on his Mac in
  `meshy_work/speed_spells/`). `Cards.speed_picture(id)`; the card shows it with the Speed Counters it asks for
  on a plate in the corner; `get_art` returns it (pack cover, deck box).
- Tests: `_test_094`.
- Seen in pictures: the 22 cards with their pictures and plates; a Turbo Pack opened (three new Speed Spells);
  the deck list with a Turbo deck tagged RIDING and the new filters; the camera on the grid, the bridge and a
  hairpin; the menu after a drawn start (no script errors in the drawn run).
- Played: one whole Turbo Duel with the real card list (`replay_check.tscn -- --human-test --duels=1 --turbo`):
  your side drew no Speed Spell, the other side drew theirs, the replay matched. CI: 0 failures, 3 of 3 replays.
- **NOT checked**: a Turbo Duel played through with a deck that carries the player's own Speed Spells (the
  lists are tested and a Turbo Duel was played, but not with Speed Spells in the player's own list); the deck builder with a Speed Spell being added by hand
  (the filter and the warning are code, seen only as a compile and a test); the Turbo Pack picked on the shop's
  shelf (it was opened by the dev flag, not found by scrolling to it); the camera in motion (pictures only:
  whether "a third further back and eased" is the right amount is Raul's call, the slider is there); nothing on
  Windows. Old Turbo replays were recorded with the seven added cards and will not play back the same.
- Dev: `/tmp/bootwork.sh <tag>` (KEEP=1 for a second start with the lists written), `--turbo-deck-demo`,
  `--open=packs:speed!`, `--card-sheet=<ids>`.

## 0.95.0 (Nov 29, 2026): the rider sits on each runner as that runner asks

Raul, after 0.94.0, with three photos of the garage (Street frame, Apex, Phantom): "con muchos modelos de motos
no se ve bien", and "las manos igual quedan estiradas y tiesas y en muchos se notan cantidad". Every frame used
one seat (`fig.position = (-0.2, 0, 0)`, scale 1.08) and one pose (`RoamFigure.ride_pose`: fixed directions for
the arms and legs), so the arms stood straight out with the hands in the air and the legs went through the
taller frames. The eight models' saddles are between 0.59 m and 1.04 m off the ground.

- **`RiderFit`** (`scripts/turbo/rider_fit.gd`). `FITS`: for each frame, in the runner's own space at its 2.55 m
  length (+X the way it rides, +Y up, +Z the rider's right): `seat` (top of the saddle), `grip` and `peg`
  (x, y, half the spacing), `knee` (how far out a knee must stay to clear the tank), `lean` (least forward lean,
  degrees), `fore` (how far forward of `seat` the saddle still lets a short-armed rider sit). Read off flat
  pictures of each model over a 10 cm grid (the dev view below).
- `RiderFit.pose(fig, model, fit, tuck, roll, slide)`: the hips onto the saddle, the back leaned (shared between
  the hip bone and the spine bones, taken from the skeleton's own hierarchy), the head lifted back to look down
  the road, each arm solved shoulder-elbow-wrist to the grip (elbow down and out), the hand laid palm down along
  the grip (told from the rig's rest pose, so it works with or without finger bones; fingers, where a rig has
  them, are closed on the grip), each leg solved hip-knee-ankle to the peg with the knee picked outside the tank,
  the foot level. All in real transforms (holder to skeleton), so a model turned by `_face_plus_z` or scaled
  by the profile's height is fine.
- Once per rider and runner (`ride_state` meta on the model): the size (every rider is brought near one height
  and leg length, `TALL` 1.8 and `LEG` 0.98 in the runner's meters, figure scale kept between about 1.08 and
  1.34: the runners are drawn about 1.24 times life size), then the cheapest way to have the elbows bent
  (lean a little more, sit a little forward), and for drawn people with short arms: arms up to 1.28 times
  longer (bone pose scale on the upper arm, undone on the hand), then the whole rider up to 4% larger, then the
  back on down. `RiderFit.measure()` gives the result in numbers.
- While riding: `RoamFigure.ride_move(tuck, lean)` poses again (0.07 ms) instead of tipping the whole figure,
  so the hands stay on the grips and the feet on the pegs in a tuck and in a corner (`RideWorld.place_bike`,
  `TurboTrack._process`). A figure with no bones to pose keeps the old crouch and the old tipping.
- `RiderFit.add_bike(holder, frame)` is the one place a runner's model is put down (ride, Turbo Duel track,
  the Turbo screen's stand). A runner file of the player's own gets a fit measured from its shape
  (`RiderFit.guess`: the dip in the top line is the saddle, the lower of the widest things up front are the bar
  ends); tried on our eight it lands within about 10 cm of the written fits.
- Dev: `-- --rider-fit="<frame>[:key[:tuck[:lean]]]+..." --fit-out=/tmp/x` saves one flat picture per shot (side,
  behind, above, 10 cm grid, the fit's points marked; key `none` for the bare runner). `/tmp/fit.sh <tag> <spec>`.
- Tests: `_test_095` (8 people on 8 frames, each still, tucked, and leaned both ways: hands within 3 cm of the
  grips, feet within 3 cm of the pegs, elbows bent, hips on the saddle, knees outside the tank, size and lean
  within bounds; a hand-made rig with fingers closes its hands; the measured fit against the written ones).
- Seen in pictures: all eight frames with the player's figure flat over the grid; five other people on five
  frames; the garage in the ride on Street frame, Apex and Phantom (the three in Raul's photos); riding close up
  in a hard corner on Apex, Phantom and Long frame; the Turbo screen; a Turbo Duel's start.
- **NOT checked**: Raul's own duelist model (red spiky hair, white jacket) is not on this machine: the fit is
  solved from any rig's bones and was tried on eight different people here, but his was not seen; a rig with
  finger bones exists here only as the hand-made test skeleton (no model on this machine has fingers), so
  closed hands were measured, never seen; a runner file of his own, if he has one, gets the measured fit, which
  was only tried on our eight; the tuck and the corner lean in motion (pictures only); the arms drawn longer
  (up to 28%) were seen on two people and looked right, not on all; nothing on Windows.

## 0.96.0 (Nov 29, 2026): Crossroads on iPad, iPhone and Android (first mobile build), PC and Mac unchanged

The plan is the Claude Doc "Crossroads en iPad, iPhone y Android: plan revisado y guía para Opus 5.5", phases 0
to 3. Raul's rule while it was built: "no modificar lo que hoy funciona bien en PC y Mac". Everything new is
behind `Device.mobile()` / `Device.real_mobile()` or `TouchPad.touching()`; the only thing a computer gains is
"Find folder" in Settings (used only if pressed). Desktop export presets only gained `assets/mobile/*` in their
exclude list.

- **Engine.** `native/build.sh android|ios`; the cloud workflow `.github/workflows/mobile-native.yml` (push to
  branch `mobile-native`) builds both and pushes them to the branches `native-android` / `native-ios` (the
  Actions API is blocked from the sandbox; fetch with `+refs/heads/native-ios:refs/remotes/origin/native-ios`).
  In `bin/`: `libocgbridge.android.arm64.so` (static libc++, 16 KB pages) and `ocgbridge.ios.xcframework`.
- **Building.** `tools/dev/make_mobile.sh <out>` exports `Crossroads-<V>-android.apk` (signed, verified, engine
  checked inside) and `Crossroads-<V>-ios-xcode.zip` (Xcode project, `CR_PACK=main` so only the small pack). The
  sandbox Android SDK is a stand-in made by `tools/dev/android/setup.sh` (apksigner = our Python v2 signer).
  Android version code = major*100000 + minor*100 + patch.
- **Signing key (Android).** `crossroads.keystore`, alias `crossroads`, PKCS12 RSA 4096, NOT in the repo. In the
  sandbox at /home/claude/keys; a copy with its password was put in Raul's folder "Yu-Gi-Oh! Crossroads/Android
  signing key". Every future APK must be signed with this same key or Android refuses the update.
- **iOS.** Bundle `com.atlaspeakgames.crossroads`, iOS 15+, iPhone and iPad, increased memory limit, the app's
  Documents folder visible in Files and in Finder. Team id in the preset is a placeholder: Raul picks his team in
  Xcode. `tools/dev/mobile/ios_check.sh <export dir>` builds it unsigned on a cloud Mac (result branch
  `ios-check-result`). The engine dylib's install name is `@rpath/libocgbridge.ios.framework/libocgbridge.ios`
  (Godot wraps it as that framework; with the old `@rpath/libocgbridge.ios.dylib` the app died at launch with
  "Library not loaded", found by Raul on his device). The check now fails if any @rpath library is missing.
- **The data folder.** iOS: the app's Documents (`OS.get_user_data_dir()`), shown as "Crossroads" in Files.
  Android: `/storage/emulated/0/Crossroads Data` once "All files access" is given, otherwise the app's own
  folder. `Saves.data_home()` is the one place; "Find folder" (`Saves.pick_home`, kept in
  `user://data_folder.txt`) works on Windows, Mac and Android. `Packs.places()` on a device looks only there.
- **Graphics on devices.** Mobile renderer. Three levels (Battery 30 FPS, Balanced, Quality), first pick from the
  memory size; one automatic step down after 20 s well under target. No SSAO, SDFGI, SSIL, fog volumes or TAA.
- **Put away / Back.** Paused: journal, place and session saved. Android Back = Esc. Memory warning: card picture
  caches cleared (`Cards.trim()`).
- **Touch.** `TouchPad` (scripts/ui/touch_pad.gd): floating stick (run when pushed to the edge), swipe to look,
  pinch to zoom, thumb buttons per mode (walk, ride, cut scene), long press = tooltip or right click in menus,
  keyboard room for text fields. The Turbo ride on touch moves the speedometer under the minimap and Momentum
  beside it. Key names in prompts are dropped on touch ("Press E" becomes "Tap"); loading tips have touch
  wording (`LoadCard.TOUCH_TIPS`), the minimap says "Map", Lumen's box in the worlds sits above the stick.
- **Screens.** canvas_items/expand at 1920x1080 as before. Phones with a notch get a 16:9 picture with black
  bars (`SafeArea.fit_phone`); a bigger UI scale on phones was tried and dropped (menus did not fit). Duel camera
  wider on 4:3 (`Device.widen_fov`). "What the game found" (`DeviceCheck`) lists folder, permission, base, cards,
  saves, screen, memory and graphics.
- **Online** stays on computers for now (menu says so; `Net.link_start` refuses on a device).
- Tests: `_test_096` (desktop unchanged, picked folder, levels, pause, Back, DeviceCheck) and `_test_096_touch`.

Not checked (no device here): the game on a real iPhone, iPad or Android; touch feel; the mobile renderer's look
in duels and worlds (llvmpipe too slow to run them); whether base.pck from the computers loads on a device;
the Android all-files permission screen and the folder picker there; Files/Finder showing the folder on iOS.

### 0.96.0 after Raul's first hour on an iPad Pro 13 (M4)
- Ran from Xcode once the engine library name was fixed. Fixed from his photos: a tap moves a world talk
  on (`TouchPad._tap_talk`); Settings opened from the world's pause counts as a menu (stick, buttons and
  Lumen step aside); a tap reached hand cards, the card picker and field cards twice (finger + the click
  Godot makes from it) and closed the menu it opened (`Device.own_touch`); a finger drag scrolls lists
  and does not pick what it started on (`TouchPad._scroll_*`, test `_touch_scroll_check`, windowed only);
  device levels keep the resolution (1440 lines / full screen) and use FSR on the light renderer
  (the first build drew 720-1080 lines stretched); the missing-base notice is written for anyone, shows
  the Files app path, and has Check again (`Packs.retry()`) since iOS apps cannot close themselves.
- Reinstalling from Xcode keeps the app's Documents (Crossroads Data); deleting the app removes it.


## 0.96.1 (Nov 30, 2026): Apple on Vulkan, districts welded, the speed written down

Raul, with numbers from his own machines (Crash reports/performance_<driver>.txt, a STATS line every 5 s:
fps, game code, drawing on the processor and on the graphics chip, draw calls, triangles, nodes):
- **macOS and iOS run on Vulkan (MoltenVK), not Metal** (`rendering_device/driver.macos/.ios="vulkan"`). On his
  M4 Max, Metal felt slow with a click delay at any setting; with `--rendering-driver vulkan` the duel held 60 FPS
  at 2K with the graphics chip at 10 to 13 ms a frame and no click delay ("nada que ver"). iPad Pro M4 was at
  ~50 FPS on Metal at full resolution. Metal cannot measure the graphics chip in Godot (it reports 0).
- **Three swapchain images on macOS and mobile** (`swapchain_image_count.macos/.mobile=3`; Windows keeps 2 for
  latency). With 2 and VSync the iPad fell to 30 whenever a frame missed 16.7 ms.
- **No automatic graphics step-down on devices** (Raul: "no me cambies nada solo").
- **Any open full-screen menu puts the touch controls away** (`TouchPad.menu_up()`, the "side_panels" group),
  asked every frame instead of trusting a flag.
- **PerfPass.weld** (after the small-things rule): in every CityBuilder district, plain pieces of one material,
  shadow, layer and "not drawn beyond" distance are joined per 24 m patch into one mesh; heavy models used twice
  or more (1500+ triangles) become a MultiMesh. Domino 3,658 -> ~2,200 drawn surfaces, Academy 8,889 -> 4,438;
  pictures identical. Never joined: anything with a script on it or above it (up to the builder), any meta other
  than WELD_SAFE_META, any group, see-through or shader materials, local triplanar textures, skeletons, blend
  shapes, anything the builder keeps in a variable (its spinners, signals, screens: scanned from its script
  variables), anything with a name of its own (it may be looked up), and anything that moves: every looping tween
  now marks its node `moves` (New Domino's turning runners and light streaks, the shop's spinning cases, the
  prize and cup in the rooms). Welded originals are hidden, not freed (collisions and lookups keep working).
  `--no-weld` to compare. Test `_weld_check`.
- **PerfJournal.mark(name)**: duel effects (summon fx, strike, clash, signature attack, cut-in, card show, ace
  entrance and strike, destiny, exodia) name themselves in the slow-frame lines, so the next journal says which
  effect is behind a jump. Unanswered so far: the 0.3-3.4 s jumps in duels and the 8-27 s first-time loading
  stalls on Vulkan (likely shaders and pipelines made the first time; the pipeline cache should keep them for the
  next start: check a second run's journal).
- Dev: `--census-after=N` prints the triangle census and the draw-call reasons of the screen on show.

## 0.96.2 (Nov 30, 2026): people animate from afar, resolution on its own, rain switch, iOS back on Metal
- **iOS back on Metal.** On the iPad Vulkan (MoltenVK) was slow even in the menu. Only `driver.macos="vulkan"`
  stays (on the M4 Max it is far better than Metal).
- **People far away froze on the Mac** (they moved only within ~7 m): RoamFigure paused anyone past 7 m that a
  VisibleOnScreenNotifier3D called off screen, and on the Mac it said so for people in plain view. Now
  `RoamFigure.in_view_at()` checks a ball around the body against the camera's frustum (planes once a frame).
  It was not the welding: `--no-weld` froze them the same way.
- **3D resolution is its own setting everywhere.** `set_gfx_preset` keeps `gfx["res"]`; preset matching ignores
  `res`; saved and loaded on its own; a new machine starts from its preset's resolution. Devices:
  `Settings.mobile_res` (default 4 = Native), `set_mobile_res()`, a row under Quality.
- **Rain:** `Settings.rain_fx` (computers on, devices off to start: "mobile"/"rain_fx"); off = darker sky and
  sound only. Half the drops (450). `WorldClock.RAIN` about 40% lower.
- Touch: Talk (E) and a small Jump (KEY_F13, a jump only) apart. Device level reads "Battery (30 FPS)" (Raul's
  "drop to 30" in duels was Battery's cap). Journal marks stay on the next three frames.

## 0.96.3 (Nov 30, 2026): people stop freezing on a repeated motion, Field Spells cheaper, iPad fixes
- **People stood still ~10 s at a time** (Bastion reading his cards, crossed arms): a STEADY motion asked for
  again while its clip sat at its end. `AnimationPlayer.play()` of the current clip carries on from where it is,
  so it ran out at once and the figure held a dead pose for the whole `_hold`. Happened most after a moment
  out of view (pace 3, no switch to idle in between). `RoamFigure._play_fresh()` (gesture, act, duel motions)
  restarts a repeated clip. Dev: `--star-watch=<id>` prints a star's state, clip and position every second.
  The head turn (within 5.5 m) and the hail (8-12 m) are by design; those were the "they react when I come".
- **Field Spells on the iPad:** the journal showed a duel going from ~150 to ~950 draws and 60 to ~32 fps once
  a Field Spell was up. `DuelBoard._merge_parts()` joins a prop's pieces per material and `_fmat` shares
  identical materials: all 12 looks 1122 pieces -> 455 (a city tower 22 -> 3), same triangles. `--no-field-merge`.
  Not measured on a device yet (software rendering here is 1 fps).
- **First-use stalls:** `StrikeFx.warm` (slash shader, additive material, a glowing field material, a faint
  omni light for a moment) and `CutIn.warm` (its four shaders, the shout letters at 104/76, both portraits) at
  duel start. The journal named "strike fx" 750 ms and "cut-in player" 392 ms.
- iPad: the Field Spell sign anchored to the middle like the phase box (it covered the turn buttons); DejaVu
  Sans as a symbol fallback on devices (`UITheme.add_symbol_fallbacks`, Battle Phase and Settings Game icons).
- Still open: loading stalls behind the card (0.5-2 s frames), unnamed 0.6-0.7 s duel stalls.

## 0.96.4 (Nov 30, 2026): phones and tablets: the opening as pictures, lighter starting level and crowd
- **Android closed at the opening** (Raul's brother, Galaxy S22: heated up and closed right after the language,
  every start, since the short opening plays on every start). The opening built four whole worlds at once,
  each in its own live SubViewport. `IntroCinema.light()` (any real phone or tablet; `--intro-light`,
  `--intro-full`): each world is built alone, photographed (`_snap`; Domino and New Domino have their own
  `still` spot, the flight's start had a sign or a highway in front), freed before the next; the show glides
  and zooms over the five pictures (`_still`). Computers keep the live flight. `--intro-dump=<dir>` saves them.
  Not yet confirmed on the S22 itself: ask for `Crossroads Data/Crash reports/performance.txt` if it still closes.
- `Settings.mobile_suggest`: a phone starts on Balanced at most (the S22 has 8 GB and started on Quality).
  Only the first start; nothing changes on its own after that.
- Duel crowd: on a phone or tablet with people 0 (Battery, Balanced) about half the seats are filled.
- FPS counter on devices: below the safe area and clear of the round corner, no "(F3)". "Tap to skip".
- Inspector: a Continuous Trap the rules engine plays read "Continuous Spell" (SpellRules.kind gives "cont").
- Android version code 97 (it was 96 for 0.96.0 to 0.96.3).

## 0.96.5 (Nov 30, 2026): phones run out of memory: pictures sized for the device, a start log
- **The Galaxy S22 locked up at the start (had to be forced off), also on 0.96.4.** Not the opening as such:
  memory. Every bundled model (props and people) brings a 2048 x 2048 picture, imported lossless, so it sits
  uncompressed on the graphics chip: ~21 MB each. Measured (GL, 720p): the menu 1,095 MB of pictures, Domino
  1,297 MB, on top of ~450 MB of game memory. A phone shares its RAM with its graphics chip.
- **`TexFit`** (scripts/core/tex_fit.gd). `on()`: every real phone; tablets under 7 GB (512 under 5 GB, else
  1024); never a computer or an 8 GB+ iPad. `TexFit.before(scene_path)` before a res:// model is read: for each
  picture the model depends on, a small copy (512 places, 1024 people) is put in the resource cache under the
  picture's own path (`take_over_path`), so the model picks that up and the big one is never read. Small copies
  are made once (load, read back, halve, ZSTD file in `user://pictures_small/`, index stamped with version,
  base size and caps) and read from there afterwards. The loading card says so while they are made. Hooked in
  CityBuilder (read_ahead, read_ahead_start, _model), Avatars (warm, _scene_now, DONOR), NewDominoBuilder,
  MonsterHolo, TurboRide, TurboTrack, RiderFit, HeroLook. A load site without the hook simply stays big.
  Dropped-in characters: `TexFit.people_cap()` on the yc_cap. Dev: `--tex-fit=512,1024` on a computer.
- With TexFit on also: `CityBuilder.forget_models()` and `TexFit.new_place()` at every scene change (the model
  cache was never emptied), Avatars' kept models 160 MB (700), card picture caches a third, sharp portraits
  640x800 and three of them (1024x1280, six), portrait views without MSAA. Menu background: the level's MSAA
  on devices (it was 4x everywhere).
- Measured as a phone (`--as-mobile=phone --tex-fit=512,1024`): menu pictures 1,095 -> 325 MB, Domino 1,297 -> 442.
- **`StartLog`** (devices, `--start-log`): `Crossroads Data/Crash reports/start_log.txt`, flushed at every step
  of the start with game / pictures / graphics memory and the phone's free memory; the one before is kept as
  `start_log_previous.txt`. `user://starting.flag` until the menu is up: if it is still there at the next
  start, `StartLog.failed_before` and the opening shows its words without building the worlds.
- Journal STATS lines end with memory, pictures, graphics (all platforms). `--tex-census-after=N` (PerfPass.pictures).
- NOT confirmed on the S22: nobody here has one. If it still locks up, the start log's last line says where.

## 0.96.6 (Dec 1, 2026): phones, from the Galaxy S22's own logs: nothing built for the opening, portraits as pictures
The S22 (SM-S906U, Adreno 730, Vulkan mobile) opened on 0.96.5 but was slow and died going into a duel. Its
start_log.txt and performance.txt:
- the opening's four worlds (built one at a time for their pictures) left ~700 MB behind: 325 MB of pictures
  when the menu was built, 1,023 MB when it came up;
- Free Duel made a stage (off-screen view + model) per duelist, ~100 ms each ("model X motions"), and the menu's
  line of duelists a new one every 3.4 s; none were ever freed: 1,702 MB of pictures / 2,006 MB graphics at
  "going to duel", and the duel on top closed the game;
- the graphics chip draws a frame in 8-14 ms: the phone is not short of GPU. (STATS "game code" is
  Performance.TIME_PROCESS, which is the whole frame, not scripts: do not read it as script time.)
- `OS.get_memory_info()` is -1 on Android and static memory 0 in a release build; the level was stuck on
  Battery (30 FPS) from 0.96.0's automatic step-down.
What changed (all behind `TexFit.on()` / `Device.mobile()` / `IntroCinema.light()`; computers untouched):
- **Opening:** `assets/mobile/intro/*.jpg` (domino, academy, newdomino, heartland, finale), made with
  `--open=intro --intro-light --intro-build --intro-dump=<dir>` at 1600x900 and saved as JPG. `_shipped_stills()`
  loads them; nothing is built. (`--intro-build` forces the old picture-taking.)
- **Portraits (`Avatars`, phone only):** a portrait asked for without `hi` is an ImageTexture: read from
  `user://portraits_small/` (index.json: stamp = key, model path and date, game version) or drawn once on a
  stage (`_bake_q`, one new stage a frame, three at a time), copied (`_bake_copy`), written, and the stage
  forgotten. `hi` portraits (duel HUD, cut-ins, menu line, the two big ones in Free Duel) stay live;
  `Portraits` does not cache on a phone. `_sweep_stages()` every 90 ticks forgets any stage nothing shows.
  `Avatars.baked_ready(key)` lets Free Duel and the opening skip reading the model. Free Duel as a phone: 43
  stages -> 6. Dev: `--bake-log`.
- Menu line of duelists on devices: every 7 s, and not while a panel or Free Duel covers it.
- `Device.memory_gb()/free_mb()/game_mb()` fall back to /proc/meminfo and /proc/self/status. StartLog and STATS
  use them (STATS adds "phone free" on devices). Android, once (`mobile/repicked`): a level of Battery is
  picked again from the real memory.
- People on a phone: full rate within 15 m, half to 34 m (26 / 55 elsewhere). Card caches trimmed at every
  scene change.
- Measured as a phone (`--as-mobile=phone --tex-fit=512,1024`, GL 720p): menu 325 MB of pictures, Free Duel
  491, deck builder 315, album 329, duel 272, Domino 442.
- Dev: `--proc-census-after=N` with --headless (PerfPass.proc_census): frame time with each kind of busy node
  switched off in turn. Domino: 6.6 ms a frame here, no kind above 0.3 ms.
- STILL NOT SEEN ON A PHONE: worlds and duels on the S22 (it never got that far). Ask for performance.txt after
  a world and a duel: the STATS lines now carry memory and the phone's free memory.

## 0.96.7 (Dec 1, 2026): Android: why the game starts over after a visit to another app (finding out)
- On 0.96.6 the S22 plays a whole duel. New report: switch to another app for 3 seconds, come back, and the game
  starts from the beginning. Not known yet whether the system ends it for memory while it waits or it falls over
  on the way back. Nothing here reproduces it (no device).
- `StartLog._last_exits()` (Android, deferred from begin): through the `AndroidRuntime` singleton,
  `ActivityManager.getHistoricalProcessExitReasons(package, 0, 5)`: reason (EXIT_REASONS: 3 low memory, 4/5 crash,
  6 ANR, 2 signal, 10 user), description, on screen or background, RSS. Also getMemoryClass / isLowRamDevice.
  Untested JNI: it is in its own deferred function so a failed call only loses those lines.
- start_log.txt now also has "PUT AWAY", "CAME BACK", "THE SYSTEM ASKED FOR MEMORY BACK", each with memory.
- Put away on a phone: Cards.trim(), CityBuilder.forget_models(), TexFit.let_go().
- Next step depends on the log: LOW_MEMORY / signal in the background -> cut what the game holds (the 264 MB it
  holds before the menu is mostly card data; graphics 300-550 MB); CRASH_NATIVE on return -> the Vulkan surface
  coming back (try swapchain_image_count.mobile, or the Compatibility renderer on Android); ANR -> the pause handler.

## 0.97.0 (Dec 1, 2026): phones and tablets get their own graphics: five levels, frame rate and 720p apart
Raul: phones need a real mobile version ("como la Switch, 720p"), levels "muy bajo, bajo, medio, alto, ultra"
(no "Battery": a lower level simply uses less battery), and people who want 60/90 fps over detail. PC and Mac
untouched (everything behind `Device.mobile()` / `TexFit.on()` / `Settings.device_*`).
- **Settings.MOBILE_LEVELS** (phones and tablets): Very Low, Low, Medium, High, Ultra. Each: effects, "far"
  (world drawn to 60/90/130/220 m, Ultra all of it), "pic" (model pictures: 256/512 ... 1024/2048; Ultra on an
  8 GB+ tablet: as they come, so the iPad Pro is as before), "lod" (mesh_lod_threshold 8/6/4/2/1), "lite" (the
  plainer surf shader on the three lower). Very Low: people -1 (one in five passers-by, a quarter of the duel
  seats), no smoothing. `mobile_fps` on its own: 30/60/90/120 (`mobile_fps_choices()` by the screen's refresh).
  `mobile_res`: phones start at 720p (PHONE_RES 0), tablets at Native. Saved as mobile/gfx, mobile/fps; old
  mobile/level moved over (phone: Battery->Low at 30, Balanced->Medium, Quality->High; tablet: ->Low, High,
  Ultra). Phones re-pick once (mobile/repicked 3). `mobile_suggest()`: by memory (<3.5 Very Low, <5.5 Low,
  <7 Medium, else Ultra), a phone at most Medium, a budget graphics chip (`weak_chip()`: Mali, Adreno 5xx/60x-64x,
  PowerVR) at most Low. Dev: `--mobile-gfx=N`.
- Worlds on devices: `RoamScene._phone_far()` (camera far + depth fog; city_builder and weather keep density 1
  in depth mode). Surf shader `#define PHONE` when `Settings.device_lite()`.
- Devices: arena surf / shared-glow pieces welded (duel 700 -> 434 draws); world weld takes surf pieces; one
  surf material per look. Menu city shot once into user://menu_city.pic (by Profile.look_sig) and freed.
  `Engine.max_physics_steps_per_frame = 3`. Android memory via Java readers (/proc through JavaClassWrapper).
- Everywhere (no visual change): PerfPass.share memoizes material/shape keys (Domino share 3.0 -> 1.3 s).
- Vulkan -> OpenGL fallback: already on by default (rendering/rendering_device/fallback_to_opengl3).
- Dev: `--build-laps` (world build steps), `--roam-stroll`, `PerfPass.arena_left` in --census-after.
- Not seen on a phone yet. Godot caps process time with physics steps: on llvmpipe (3 fps) game time runs at a
  tenth, so screenshot timers take long; use --write-movie --fixed-fps for films.

## 0.97.1 (Dec 1, 2026): S22 logs on 0.97.0, clear restart notices, no keys on touch, much more logging

From the brother's 0.97.0 logs (Very Low, Vulkan): worlds at 4-13 fps, frames of 100-600 ms, the chip
reporting 17-30 ms; 900 MB of pictures; loading cards standing still for seconds (shark.glb: 3 s to
read, 2.5 s for its motions, every visit); Settings switches that click but do not change.

- Settings (devices): a level that differs from the one the game started with shows an amber strip
  under Graphics ("close the game and open it again...") and a toast (`SettingsPanel.RESTART_NOTE`,
  `Settings.level_at_start`). The view distance now changes live (`roam_scene._phone_far` listens to
  `gfx_changed`; Ultra restores the world's own fog from `_far0`). Computer preset hint says ground
  detail and people wait for the next place.
- Touch wording: `scripts/core/touch_words.gd` holds [computer line, touch line, its Spanish]. Loc
  adds an "en" Translation and overrides the Spanish on a device only, so every screen that shows
  one of those lines says "tap ..." (F3, Esc, Enter, click, press G, etc. gone). Card album / card
  list key lists hidden on touch, the big map closes on a tap, the quest list toggles on a tap,
  the mouse-camera switch hidden. New touch button on the highway: Grand Prix (G).
- Switches on Android: one tap arrived as two presses (toggle on, toggle off). `TouchPad._same_tap`
  drops a second left press within 110 ms and 48 px (and its release). Not reproduced here: the
  start log records the first 16 taps (device id, position, dropped or not) to confirm.
- FPS counter: kept inside the visible rect on devices; its position, the safe area and the screen
  are written once to the start log.
- Android graphics engine choice: project.godot has `application/config/project_settings_override.android
  = "user://engine.cfg"`; Settings > Graphics > Graphics engine writes/removes that file
  (`rendering_method.mobile = "gl_compatibility"`). Takes effect next start (amber note + toast).
  Checked on Linux with a `.linuxbsd` copy of the same mechanism: the renderer switches. The perf
  journal goes to performance_opengl3.txt under OpenGL, so both runs can be compared.
- Dropped-in character models are saved once finished (`Avatars._kept_write`, user://models_small,
  .scn + a .txt stamp of file times, motion files, picture size and game version) and loaded from
  there on later visits on devices. Computers unchanged.
- Duel: the aces' art (SummonShow.wants / attack_name) is read on a worker thread as the duel opens
  (`Cards.warm_art`), and the ace scene's shader is drawn once, tiny (`SummonShow.warm`).
- Logs: each slow frame now says `[code, physics (steps), drawing, chip, waiting/other | draws, NEW
  PIPELINES, +nodes]` (two `Router._Tick` nodes at priority ±1e6 time the code and physics).
  STATS lines: real per-frame code time (the old "game code" was the engine's worst-in-a-second
  process time, which includes waiting on the renderer), new pipelines, and on Android the phone's
  heat (PowerManager.getCurrentThermalStatus), battery saver and battery. Journal keeps 4000 lines.
  Start log: controllers the system reports, every settings change (`StartLog.say`), the world or
  duel opponent on each step, heat on each step, and the exit-reason list read via toArray() (the
  0.97.0 list's get() clashed with Object.get and printed nothing).

Not checked on a device: all of the above. Next logs should say whether the S22 is held by the
chip (then OpenGL vs Vulkan decides), by heat, or by the code.

## 0.97.2 (Dec 1, 2026): phones' light levels measured and cut: fewer things drawn, smaller pictures, cheaper sky

Measured here as a phone on Very Low (GL, software drawing, Domino), with two new dev tools:
`--gfx-ab=<s>` (s seconds of real time after a world is up: `PerfPass.draws_near` lists what the
camera draws by size and distance, `PerfPass.ab_test` turns each part off and prints its cost) and
`--world-hops=a,b,c` (goes world to world and prints the picture holders after each).

- Before: 662 draws; 501 surfaces in view, 188 of them under 1 m and 196 past 45 m. Pictures 326 MB.
- Small and middling pieces on Very Low/Low/Medium (`PerfPass._phone_k` 1 / 1.25 / 1.6) stop being
  drawn much sooner (under 3.2 m: 12-30 m; up to 9 m: 32-70 m; snapped to 6 m steps so they still
  weld), with no fade (a fade draws them see-through first). After: 427 draws, 282 surfaces.
- Cards hung up in worlds use the 256-wide picture on light levels (`Cards.get_face_world`):
  85 MB -> 21 MB in Domino. Dropped-in buildings (Crossroads Data/places) are held to
  `TexFit.places_cap()` (2048 dome -> 512). Kept models 80 MB on light levels (they come back fast
  from the saved copy), pictures waiting for their model 30 s instead of 90. Pictures 326 -> 255 MB.
  Between worlds pictures do not pile up here (Domino 324, Satellite 284, Heartland 290).
- Sky on light levels: one 3-step cloud layer instead of three 5-step ones (`#define PHONE`).
- Start log: a few seconds after each place is up, its pictures by size (with an example) and the
  picture holders outside the scene (`PerfPass.tree_pictures_lines`, `PerfPass.holders`), so the
  brother's own content (his cards and characters) can be seen in his log.
- Still the heaviest in that measure: the world's buildings (about 70%), then people, the screen's
  buttons (184 canvas draws) and the sky. Not checked on a device.

## 0.97.3 (Dec 1, 2026): OpenGL standard on Android, frame cap that holds, sizes per level

From the brother's 0.97.2 logs (Vulkan, then OpenGL, both Very Low): OpenGL ran worlds at 42-84 fps
(Vulkan 30-38), duels 50-106 (Vulkan 45-77), far fewer slow frames, faster loads. Both runs reached
"VERY HOT" within minutes: the game ran at 76-117 fps with 60 chosen.

- Android renders with OpenGL (Compatibility) unless Vulkan is picked: project.godot
  `rendering/renderer/rendering_method.android="gl_compatibility"` (Godot takes the first platform
  override that fits; project lines are read before the engine adds its own ".mobile" default;
  checked in core/config/project_settings.cpp and main/main.cpp). The user file user://engine.cfg
  now always writes `.android`, `.mobile` and the base key. iOS unchanged (Mobile renderer).
- `Settings.apply_fps` on devices always uses `mobile_fps` and V-Sync on; load calls it on devices
  too (it returned before it on non-desktops, so the computers' cap of 0 stayed). The start log
  header prints the chosen rate, the limit in force, V-Sync and the screen's Hz.
- Each phone level has "card", "big", "art", "stage" and "fps" (`Settings.device_pick`): card faces
  256/320/384/512/512, art 320/384/512/full, portraits 320x400 up to 512x640 (baked-portrait stamp
  includes the size), background people 256 on Very Low and Low (`TexFit.people_cap` floor 256;
  VL people deps 384), dropped-in buildings held to the place size (`TexFit.places_cap`) and freed
  between worlds (`CityBuilder.forget_models`), hero paint masks at 1024 (`TexFit.mask`). The frame
  rate follows the level unless it was picked by hand; all levels default to 60 (Raul: Very Low
  should be smooth too; 30 stays a choice).
- Domino on Very Low here: pictures of the place 86 -> 52 MB, card faces 47 -> 13 MB, portraits
  70 -> 2 MB.
- Switches: `Router._one_toggle` puts back a second change within 250 ms (deferred, after every
  listener), and logs it with `TouchPad.recent_text()` (the last eight presses of any kind).
- Behind the loading card on devices, a second camera turns all the way round where you stand
  (`Router._look_around`, 8 directions x 3 frames) so pipelines are prepared before the card goes.
- Start log per place: node count by kind and by the script they hang under (`PerfPass.node_census`).
  The Academy has about 12,800 nodes (9,640 MeshInstance3D under academy_builder.gd): the next
  candidate for phones. Duels and screen layers were measured (`--gfx-ab`, now also in duels):
  small gains, left as they are.

- 0.97.3 (later the same day): battery tip under Frame rate on phones (BATTERY_TIP in settings_panel.gd, Spanish in es_strings.gd):
  30 FPS keeps the phone cooler and the battery longer. Device.heat_level keeps Android's thermal status (-1 elsewhere);
  PerfJournal's STATS line shows HOT_TOAST once a run when heat_level >= 2 and the frame rate is above 30.

## 0.97.4 (Dec 2, 2026): lighter copies of heavy own models, quicker starts, fewer jerks on phones
The S22's 0.97.3 logs (Medium, OpenGL): Academy fell from ~48 to 20-30 fps whenever the main building
was in view, and duels on the island never got above ~40. Cause: the player's own places/academy_main.glb
has 1,228,802 triangles in one mesh (the game's own was 13k), drawn whole whenever any corner showed.
- ModelSlim (scripts/core/model_slim.gd): on phones and tablets, own models (places and people) are
  simplified with ImporterMesh.generate_lods (meshoptimizer, present in the release templates) to the
  level's "tris" limit in Settings.MOBILE_LEVELS ([places, people]: VL 40k/8k, L 80k/8k, M 150k/16k,
  H 300k/16k, U 0/0 = untouched), unused corners dropped, the plainer versions kept as LODs (the
  Compatibility renderer uses mesh LODs; checked). The level the game started with decides (restart).
  Academy main building: 1.23M -> 153k on Medium, 38k on Very Low (shots: looks the same at play range).
- Own places now have a saved copy like people (CityBuilder.own_instance -> Avatars._kept_read/_write,
  key "place|<path>", stamp with mtime, picture cap, triangle cap, version). Start log: one line per own
  place with its triangle count, and one per lighter copy made.
- Saved copies of people are read on a worker thread when asked ahead (Avatars._kept_ahead from warm();
  ready_now/_ahead_step/_faces_step know about it). They were 100-250 ms main-thread reads each.
- Pack card lists kept on disk (Collection.load_pool_cache/save_pool_cache, user://pack_lists.bin,
  stamp: version, card count, cards.json mtime, folder). Router.prepare took ~11 s on the hot S22.
  CardFinder._build: deck lists remembered per build and seen-sets instead of any() scans.
- Duel crowd on the three lower phone levels: 180-triangle figures (were ~320). Start log line per crowd.
- Graphics hint and restart note now say models' detail also changes after a restart (EN/ES).
- Dev: PerfPass.draws_near prints TRISNEAR (triangles by owner, multimeshes too) and VPTRIS (every
  SubViewport's triangles) with --gfx-ab.
Not done: Academy still has ~12,800 nodes (9,600 MeshInstance3D from academy_builder); merging static
meshes per material would cut draws and load time further.

## 0.97.5 (Dec 2, 2026): cooler duels, rest mode, phone look, map, stars, portraits, PC building copy
From the S22's 0.97.3 logs (Medium, 60 FPS: duels at 20-28 fps, the phone very hot within minutes).
- Duel key light (DuelBoard) cast shadows on every level: on a phone level without shadows it is off now
  (measured: 430k of a duel's 620k triangles were the shadow pass, for the table and each live portrait).
  Computers unchanged. The two live HUD portraits render every other frame on phones (_half_vps).
- Rest mode (Settings.idle_save, "Save battery at rest", on by default, phones): Router._rest_tick drops
  Engine.max_fps to 30 in MainMenu, and in a Duel that is not busy, after 2.5 s without a touch; any
  touch puts the chosen rate back (Router._input). STATS lines say "at rest: 30 FPS".
- Phone look on Android OpenGL: CityBuilder.GL_PHONE_LOOK (amb 0.82, exp 0.9, con 1.1, sat 1.04) through
  fplus_look() and Settings.fplus_env (duels); a haze from 14 m (RoamScene.PHONE_HAZE, --phfog= to try)
  on every phone level with a view limit; the phone sky has as much cloud as the full one.
- Places/map screen (CityGuide) on phones: solid background and the world's 3D off while open
  (viewport.disable_3d), map redrawn 10 times a second and on touch.
- Star Chips: meta "keep" so the phone loading pass (PerfPass.weld) does not join them into scenery
  (they stopped spinning and stayed after pickup).
- Portraits (Avatars._bake_step): the model is warmed on a thread before a portrait is drawn; the
  bake stamp uses BAKE_LOOK instead of the game version (every update redrew every portrait).
- Places on computers and Ultra: ModelSlim.COMPUTER_PLACE 600k (Academy building 1.23M -> 614k) with
  far versions; computers keep the lighter mesh on disk (ModelSlim._to_cache/_from_cache, shape only).

## 0.97.6 (Dec 2, 2026): Nearby Duel on phones and tablets (Wi-Fi or hotspot, no internet)
- Net.nearby_start/stop: the online duel machinery with no Duel Group. Listens on TCP 41871 (up to
  +7) on every address; says "here I am" by UDP broadcast on 41870 every 0.7 s (to 255.255.255.255
  and each network's .255, iPhone hotspots' 172.20.10.15) and lists who answers (_near_peers);
  _reach_out dials them (smaller id calls). Short code = the last two numbers of this copy's Wi-Fi
  or hotspot address (cellular interfaces skipped), typed on the other phone when broadcasts do not
  get through (iOS needs the multicast entitlement to send them). Android: MulticastLock through
  AndroidRuntime; permissions access_wifi_state and change_wifi_multicast_state. iOS:
  NSLocalNetworkUsageDescription added to Crossroads-Info.plist by make_mobile.sh.
- OnlineScreen.near (set by MainMenu on phones): title NEARBY DUEL, the people list, Your code, a box
  for the other phone's code, its own Help. Leaving it stops nearby unless a duel is starting.
- Test on one computer: two copies with --as-mobile=phone --open=online --near-tcp=41871
  --near-udp=41880,41881 (and 41872, 41881,41880), --net-auto=challenge / accept: found, hello,
  challenge, accept, deck, start, first steps (checked).
Not done: Bluetooth (needs native code on both systems: an Android plugin and CoreBluetooth on iOS).

## 0.97.7-0.97.8 (Dec 2, 2026): Multiplayer = Free Duel against a person, Local or Online
- 0.97.7: the phone tile and screen are called Multiplayer / Local multiplayer ("No internet required").
- 0.97.8: the main menu's MULTIPLAYER tile (every platform) asks LOCAL (Net.nearby, same Wi-Fi or a
  hotspot) or ONLINE (Duel Groups; disabled on phones: no Crossroads Link there). MainMenu._on_online
  is the chooser, _open_multiplayer(local) opens OnlineScreen. Free Duel no longer has its Online button.
- A challenge is set up on CharacterSelect with `versus` = {peer, name, answer, fixed}: your duelist
  (anyone: Unlocks ignored), any Free Duel deck, the field, LP, 1 duel / best of 3, Destiny Draw, and the
  MULTIPLAYER RULES card: rule "free" (any duelist, any deck), "own" (your duelist, your decks) or
  "anime" (show duelists with anime decks; sent as DeckTiers.anime_key), Forbidden/Limited on/off.
  versus_done -> OnlineScreen._free_challenge -> Net.challenge(..., free, char, field, rule). The other
  side's ChallengeCard shows the rule, field and their pick; "Choose my duelist and deck" opens the same
  screen with the field and rules locked; ACCEPT! -> Net.accept(cid, deck, char).
- NetDuel: free challenges play as the chosen duelists ("player" = yourself; the other's own duelist is
  "net:<id>") on the chosen field. Dev: NET_FREE=1 with --net-auto (checked: Kaiba vs Yugi started);
  --open=local / --open=multiplayer; --vs-test=challenge | answer | answer-anime.

## 0.97.9: computers get the phones' savings (PC/Mac plan)
- Presets are six now: Very Low, Low, Medium, High, Ultra, Max (`GFX_PRESET_NAMES`). Old saves move up one once (`graphics/six_presets`). `suggest_preset()` numbers moved up one too. High/Ultra/Max unchanged.
- `Settings.DESKTOP_LITE` (one row per preset, same keys as `MOBILE_LEVELS`): VL far 110, pic 512/1024, lod 6, lite, card 384, stage 384x480, tris 150k/8k; Low far 170, pic 1024, lod 3, lite, tris 300k/16k; Medium far 260 only. `desk_level` = the preset the run started with (set at the end of `load_settings`); `_level()` returns that row on a computer, so `view_far`, `device_lod`, `device_lite`, `device_pick` now work on computers too.
- Following them: TexFit (desktop branch, waits for `desk_level`), ModelSlim.cap, roam haze (`_phone_far` no longer phone-only), perf_pass small-thing distance and surface welding, duel crowd density, half-rate portraits, kept copies of people and places (when TexFit is on), portrait stage size.
- For everyone: duel key light shadows follow the Shadows setting; the map screen rests the 3D world on all platforms; GL_PHONE_LOOK applies to any OpenGL run.
- `desk_restart_needed()` drives the orange "close and reopen" note under Preset.
- Engine on computers: `project_settings_override.windows/.macos/.linuxbsd` = user://engine.cfg; `Settings.set_engine("forward_plus"|"mobile"|"gl_compatibility")`, `engine_picked()`. Row "Graphics engine" with the restart note. Checked on Linux that the file switches the renderer at start.
- Rest on computers: `desk_rest` (display/desk_rest), default on for Very Low/Low, turned on when picking those; any key, mouse motion or pad input wakes it.
- Dev: `--preset=N` (computer preset for the run, also sets desk_level).
- Measured (llvmpipe, OpenGL, Domino downtown): High 1302 draws / 1.35M tris / pictures 1354 MB / 1453 ms a frame -> Very Low 352 / 321k / 328 MB / 330 ms. Main menu (Forward+): High 520k tris, pictures 963 MB -> Very Low 233k, 277 MB.

## 0.98.0: the duel room (connect first, pick together, stay connected)
- Retar in Multiplayer (Local and Online) now sends `room_invite`; the other sees "X INVITES YOU TO DUEL!" (ChallengeCard._room_invite) and Join sends `room_join`. Net.room = {rid, peer, host, waiting, their}; status "busy" while in a room (also in `_auto_status`).
- Both sides open `CharacterSelect.open_room()` (tree root, z 120): the versus screen in room mode. Every 0.2 s `_room_tick` sends `room_state` {char, deck_name, ready, rev, rules (host only)} when it changed. The other side's panel shows their duelist live, "Choosing..." / "READY!". The guest takes the host's rules (`_vs_take`, locked cards) when `rev` changes and loses its ready.
- READY! toggles ready (after the usual checks). Changing your pick (or the host's rules) clears it. Host with both ready on the same rev: `Net.challenge` with `rid`; the guest's Net answers that challenge by itself (room_event "start" -> Net.accept with its pick). Then the usual go / NetDuel.
- The room stays during the duel (`their` cleared). Leaving the duel -> menu_open "online" -> MainMenu opens the Multiplayer list (nearby when nearby) and the room again: another duel without connecting. Back in the room screen = `room_leave`; the other gets "X left the duel room." A dropped line closes it too.
- Duel "Say" button: on its own CanvasLayer (12) above the HUD (on the iPad the hand's area took the tap).
- Local screen says "device" instead of "phone". Settings: `desk_rest` read without the config error.
- Dev: NET_ROOM=1 with --net-auto (invite instead of challenge), --room-ready, --room-shot=path, --net-leave-after=S. Checked headless (two copies, /tmp/room2.sh): invite, join, both ready, duel, leave, back in the room, 6 duels in a row.
- Not reproduced: the iPad not going back to YOU after picking another duelist (works in tests and as a tablet); `multiplayer: picked X (was Y)` is in the start log now.
- (after 0.98.0, for the next build) Lobby: a player's picture is kept when the same look comes again (`_guest_look` only forgets on a changed look; it was a white square after typing a code). Nearby players not heard from for 9 s with no line are dropped, and code-dialed ones when their line closes (the iPad restarted left an old "Connecting..." Raul). Same save on two devices is fine: each run gets its own id.

## 0.98.2: online on iPhone, iPad and Android
- Crossroads Link (tools/netlink) also builds as a library (lib.go, -tags xroadslib; `libMode`: nothing ends the process, `stopAll()` closes what the run opened; the idle watch is off). tools/netlink/build_mobile.sh builds it in the cloud (mobile-native workflow): Android c-shared `bin/libcrossroadslink.android.arm64.so` (with anet for Android 11+ interfaces, -checklinkname=0), iOS c-archive linked into `ocgbridge.ios.xcframework`.
- native/bridge.cpp: op 900 start (args joined by 0x1f), 901 stop, 902 "is it here". Android dlopens the Go library (a [dependencies] entry in bin/ocgbridge.gdextension packs it into the APK); iOS calls it directly (XROADS_LINK_STATIC).
- net.gd: `online_here()`; on a phone `link_start` uses the bridge (`_link_native`, link_pid 1), `link_stop` op 901. The Multiplayer chooser enables ONLINE on phones that carry it. Help rewritten (joining, making a group from any device, nothing to install, the room, phone tips) with Spanish.
- Not tested on a real phone here (no device). Desktop unchanged (the program; its netbin binaries were not rebuilt: lib-mode changes do nothing there).

## 0.98.3: tap to read, never to act; backing out of a Summon; blind random picks
- CardPicker: a tap chooses and shows the card (hud.inspect); only Confirm sends (the second-tap-confirms is gone). Live picks (materials one at a time): a tap marks the card (_pend, blue rim) and "Choose it" / "Take it back" sends it.
- Extra Deck tray and pile viewer (Graveyard...): a tap reads the card and frames it (`_mark_read`); only the button under it summons / activates. The Extra Deck opens read only when it is not your moment (a pick open, their turn).
- Single picks on the table (`_pick_on_board`): tap chooses (and shows), Confirm sends, another tap changes it. Any table tap during a pick shows the card.
- Material picks (SelectUnselect): Cancel shows once something is chosen; it takes the chosen ones back one by one (`_backing`) and then calls the Summon off when the rules allow (-1 is only sent with nothing chosen and cancel allowed: with finish allowed, -1 would mean "done").
- "Your opponent randomly picks": native/custom/utility.lua overrides Group.RandomSelect: a random pick among the OTHER player's cards becomes a Select for the picker with hint 0x7fff0001 (OcgTable.BLIND_PICK): shown face down, shuffled; the CPU answers at random (`_blind_cpu`). Own-card random picks stay the engine's. (Power Tool Dragon.)
- Pause screen: kept last among the HUD's children so it also gets the clicks (a question that came up behind it took them).
- Free Duel: era keys (Q/E, shoulders) ignored for the first second (it opened on Duel Monsters on the iPad); logged.

## 0.98.4 (blocker fix)
- `_backing` is now a count (-1 off): it stops on any other question (`_ask` with t != 26) or when the chosen count is not the expected one. In 0.98.3 it stuck on after a Cancel and took back every material chosen later (Synchro impossible).
- Single table picks answer on the tap again (Raul: that part was fine); the tap still shows the card. Only the Cancel while choosing materials stays.
- Extra Deck / pile lists: the card reader is moved last among the HUD's children and catches touches while a list is open (scrolling its text closed the list on the iPad).

## 0.99.0 / 0.99.1 TAG DUELS (2 vs 2), work of Dec 2 2026. READ AFTER A CONTEXT BREAK
Raul approved: Build 1 = Tag vs CPU in Free Duel, Build 2 = Tag in Multiplayer's duel room; both delivered together,
with pictures, unattended. At 18:16 he asked that the waiting partner NOT be a small tile: both duelists of a team
stand in the corner (one in play in front, partner behind in shade), like Duel Links. Done in DuelistPanel
(set_mate, MATE_* consts; duel_hud.tag_chip now calls it). CHECK THE PICTURES before shipping.
- Engine: native OCG_DuelTagHand (op 20), bridge msg 161 (tag swap) + made-up msg 900 (bench opening hands);
  all five native libs rebuilt and in bin/ (from commit 665c846). ocg_duel.gd: tag, seat, bench, _tag_swap, seat_counts,
  seat_lists, _fate_used (Destiny Draw per duelist). destiny.lua keyed per duelist.
- Table/scene: ocg_table my_seat, mate_net, foe_net_seat, mine_now(), my_hand(); duel_scene _tag {"keys","names"},
  _tag_seats(), _tag_event(), _tag_label(), _tag_kind() (low -> tag_low, win -> tag_win), results: DP like a Free Duel,
  no medals, no record against them. Free Duel picker: _run == 3, _mate, _opp2, tiles, TAG DUEL header button.
- Lines: Characters.TAG_LINES / TAG_PLAYER_LINES (tag_in, tag_out, tag_low, tag_win), Spanish in es_strings.gd.
  VOICES: see /home/claude/work/voices/PROCEDURE.md (last section): 680-685 taken, 680-683 landed; 144 lines left
  (mostly Spanish). tests/_test_097 fails on "voice file missing" until they are all in.
- Multiplayer (Build 2): opts["tag"] = {"mode": "vs"|"coop", "a", "b"} travels in the challenge (net.gd challenge/accept).
  NetDuel: tag_on(), my_seat(), g_team, g_seat, seats, _g_sees(); _for_guest_msgs/_for_guest_table generalized;
  send_start(..., tag_info with counts); no replay sent to the guest in Tag. duel_scene._start_net: host and guest
  Tag branches; ocg_table.prepare_guest_tag; guest loop answers only when mine_now(). Room UI: character_select
  _net_tag_mode, _set_net_tag, header button cycles off/vs/coop for the inviter, _vs_rules()["tag"], _vs_take.
  Dev: --room-tag=vs|coop ; two-copy test /tmp/room3.sh (MODE=vs|coop, both sides --autoplay). NOT RUN YET.
- Tests: tests/_test_097 (lines, voices, engine mirror), replay_check.tscn takes --tag. Autoplay tag duel:
  godot --headless --path /home/claude/yc_test -- --assets=/tmp/realfit --skip-opening --duel --autoplay --tag=joey,bakura --first=opp
- Still to do: run room3 vs + coop and fix; full ci73 + replay check with --tag; phone/tablet pictures; in-game help
  ES/EN; version bump 0.99.0 (code 116) / notes; finish voices; builds (make_mobile, make_release), Mac install,
  release notes row, iOS check, pictures to Raul, report in Spanish with the not-checked list.
- 19:30 Dec 2: ALL 264 Tag voice lines are in voices/ (flags [] on the three packs). audio/sounds/tag.ogg made (numpy).
  Two-copy room Tag Duels pass headless in all four cases (/tmp/room3.sh MODE=vs|coop, with and without NET_THEY_HOST=1,
  which makes the accepting side run the duel); ordinary 1v1 room (/tmp/room2.sh) still fine. Version is 0.99.0, code 116.
  ONE build carries both parts (vs CPU and Multiplayer): say so to Raul. Corner look: DuelistPanel MATE_SIZES/_mate_home
  (yours 330x412 at (60,-257), theirs inside the slab at (46,-60)); nameplate at (176,-54). Picture runs are SLOW since
  the container restart (the duel starts ~210 s in): give mshot AFTER >= 400 and TMO >= 420, or use --tag-shots.
- Still to do: full ci (/tmp/ci_tag.sh -> /tmp/ci73_out.txt), room picture (A windowed, B headless), phone/tablet
  pictures, builds, Mac install, release notes row, iOS check, pictures + report to Raul.
- 20:20 Dec 2: 0.99.0 committed and pushed (b272cc65). Release notes row for 0.99.0 ADDED to the Google Doc. Builds
  started: tools/dev/make_mobile.sh /tmp/out990 (log /tmp/mk_mobile.log, ends with MOBILE_DONE) then make_release.sh
  /tmp/rel990 (/tmp/mk_release.log, RELEASE_DONE). The cloud environment restarted twice today: long background runs
  die with it; check the logs and start again. Pictures so far: /tmp/fotos/tag_pc_turno_rival.png (+ /tmp/tgs_1a.png =
  the rivals' TAG! swap). Not got yet: your own team's swap, the phone layout, the room with Tag on.
- 19:35-20:45 Dec 2: Raul rejected the still picture of the partner ("una fotico atrás"): he wants BOTH CHARACTERS,
  side by side, the one whose turn it is in front. REDONE: the partner's 3D figure stands at the duelist's shoulder
  (duel_board MATE_AT = (-0.64, 0, 0.72), both teams toward -x) and each corner's camera films the two together:
  DuelistPanel.set_duo / live_pan / DUO_R / DUO_L (wider live picture: yours to the right over the slab's top edge,
  theirs to the left behind the numbers; the rival's LP number moves 34 px left), board.portrait_pan, scene._go_live.
  All four figures have always_live = true (out of the table camera's view the partner stood frozen in a T-pose).
  The partner is drawn on every graphics level now. The still (set_mate's picture) only shows when a corner is not live.
  Builds of the old look were stopped: REBUILD after the pictures are right (make_mobile + make_release), then Mac
  install, iOS check, pictures to Raul. Release notes row is already in the doc (text still right).
- 21:10 Dec 2: 0.99.0 BUILT from c2bfafdc and DELIVERED (mac zip, windows update, apk, ios xcode zip sent in the chat),
  installed on Raul's Mac (old app in _to_delete/0.98.4). iOS check pushed (run "iOS check 2026-12-02-1958").
  Left: read the iOS check result, final pictures (/tmp/tgs_*.png from run tg9) to Raul, final report in Spanish.
- 21:55 Dec 2: Raul asked again (20:04-20:07): BOTH corners, both duelists FULL BODY side by side, drawn the same, the
  one in play a step ahead; animations must not get in each other's way. DONE in 275807c1: DuelistPanel.wide / DUO_W
  (both slabs grow 124 px, _front shifts), live picture uncut over the wider strip (cut_x), partner name at the foot of
  their strip, board._mate_pos (0.56 m / 0.68 m to -x, 0.5 back), _mate_step only for a much shorter partner, a nod
  ("agree") at the hand-over, board.mate_act at the end. Checked in pictures at 1280x720 and in the phone layout
  (/tmp/fotos/tag_1..4, tag_esquinas_zoom.png: sent to Raul). The FIRST 0.99.0 builds (sent 21:10, installed on the
  Mac) have the old corner: REBUILDING now (/tmp/mk_mobile.log, /tmp/mk_release.log); then send, reinstall on the Mac,
  iOS check, final report.
- 22:50 Dec 2: FOUND: the new voice .ogg files and audio/sounds/tag.ogg had NO .import (the exports did not carry them).
  New assets need `godot --headless --path /home/claude/yugioh-crossroads --import` IN THE REPO (its .godot is the import
  cache, hard-linked into yc_test by synctest), then commit the .ogg.import files. Done (265 files), test_097 now also
  wants the .import. Also since 20:30: wider strips (DUO_W 152, DUO_IN 26) so no arm is cut; the waiting partner SPEAKS
  (scene._mate_say: tag_low, tag_win, and 38% of react/taunt/big_hit/destroyed/comeback; hud.say(p, text, as_name);
  board.mate_mouth) and REACTS (scene._mate_react + MATE_MOVES; board.mate_act). Third round of 0.99.0 builds started
  22:50 from d9e4dcb2 + the test change. The two earlier rounds of builds are superseded (the Mac has the first one).
- 23:05 Dec 2: FINAL 0.99.0 builds (third round, from d9e4dcb2/61ed5389, voices checked inside the pck) sent to Raul and
  installed on his Mac (first round's app in _to_delete/0.99.0-primera). iOS check pushed again. Raul asked for "el video":
  no smooth video can be made here (software rendering, about 3 fps): pictures only.

### 0.99.0, fourth round (Dec 2, 21:30)
- Corner strip for the two duelists is wider (`DUO_W` 178): the partner's arm no longer runs into the name panel.
- The one waiting is sized against the one in play (`_pair_size` in duel_board.gd, from the skeletons' rest head height):
  the one in play always stands about a tenth taller, whoever the pair is (clamped 0.76 to 1.0). `_mate_step` eases it, `tag_swap` tweens it.
- Checked in pictures on the computer layout and the phone layout (lowest level). Full CI passed after this change
  (tests 0 failures, replays 3/3 and 3/3 with --tag), and one two-copy Tag room duel (vs).
- Known and left as is: in the table's own view the partner stands behind and to the side of the duelist (seen in close-ups).

### 0.99.0, fifth round (Dec 2, 23:30)
- Bug found from Raul's photos: with the real opening (coin / rock-paper-scissors) the corners went live BEFORE
  `_tag` was set, so they never widened for two: the still partner picture showed (a "ghost" over the LP) and the
  partner overlapped the name. Fix: the opening sets `_tag` from cfg["tag"] first; `_tag_seats` also widens late
  corners and redraws them (`board.resize_live`). My earlier pictures used --human-test, which skips the opening:
  use `/tmp/oshot.sh <prefix> <secs> ... [--opening-auto] [--shown-coin]` with `--open-shots=` (dev snaps in duel_scene).
- The opening of a Tag Duel shows all four: each team's pair framed nearly head on, the partner's own plate, line,
  voice and pose (`_mate_intro`, `board.mate_gesture`). The fly-in intro frames the pair too.
- Tag corners: no Deck / hand / GY numbers (Raul's call); the partner caption is tag + name at the strip's foot.
- Setup screen: partner tiles clipped to their rounded shape; small card lines shrink to fit (`_fit_line`).
- Online and nearby duels: the host's coin is played out on both screens (`OpeningGame.shown_first`, heads = host);
  in a Match the loser of the last duel still chooses. Checked headless with both copies off autoplay (room5b) and
  offline with `--shown-coin`. Two drawn copies at once run out of memory here.

### 0.99.0, sixth round (Dec 3): Free Duel screen revamp, corners redone, Tag battle rule
- Free Duel / room setup (`character_select.gd`): a stage on top with every duelist standing head to toe
  (`Avatars.full_body/full_view/full_act/full_keep`, AvatarStage `full`), two or four seats (`_teams`,
  `_seat_rect`, `_layout_seats`, `_place_seat`), Deck chip under each seat opening a panel (`_open_deck`,
  `_open_pop`, pages mine/theirs/field/rules/difficulty). Partner and 2nd rival have their own Deck
  (`_mate_deck`, `_opp2_deck`, `_deck_for`, cfg tag mate_deck/opp2_deck/opp2_full). Roster runs the full width
  (16 columns), rounded tiles. Bottom: slim pills (difficulty, rules), field picture card, random, DUEL!.
  Top: 1 VS 1 | 2 VS 2 switch (rooms: + 2 VS CPU for the host; it was not reachable in rooms before),
  Duel of the day and Knockout as small pills. Icons: `scripts/ui/ui_icons.gd` (SVG strings).
  Dev: `--open=vs-preview[:tag|:coop]`, `--fd-shots=/tmp/prefix` (pictures of every panel).
- Duel corners (`duelist_panel.gd`): both corners the same box: the duelists' strip (TOP_CH 240) with name
  plates at their feet, and the Life Points row under it (team mark and word, Destiny star with a tip, "LP 8000",
  bar). Counts gone. Cut corner and thin gold rim. `DuelistPanel.size_of(p)`; PORTRAIT_FRAME the same for both.
- Tag rule: the first three turns have no Battle Phase (ocg_duel `_apply` clears to_bp; ocg_table turns the
  thinker's "to Battle Phase" into "end turn"). Checked: 0 attacks before turn 4 in the --tag replay run.
- Online and nearby: the host's coin toss is shown on both screens; partners act while the other talks in the
  opening and fidget while waiting; texts: waiting hand line, the results reason said from your side.
- (later the same day) The corners became floating cards after Raul's concept: cut corners, thin gold rim,
  blue (you) / dark red (them) gradient, STRIP 236 (one against one fits "TÚ  LP 8000"), DUO_W 200, TOP_CH 250,
  LP row 80 (LP 46 px, bar 10 px), name plates, 12-14 px in from the screen's edges.
- (final for this round) Raul picked the open design: the duelists stand in the open (a faint glow of the
  team color behind them, picture soft on its sides and top), over a pointed Life Points plate with a gold rim
  (`_plate`, drawn over the foot of the picture by `_draw_plate`); name plates straddle the plate's top edge.

## 0.99.0, seventh round (Raul's designs)

- **UIShell** (`scripts/ui/ui_shell.gd`): the frame, headings, notes and buttons of the new panels.
  New panels and dialogs should start from `UIShell.make()` / `frame_box()`.
- **UIIcons**: line icons from SVG strings; add an icon there, never as a font glyph.
- **Home screen**: backdrop is a painting (`assets/ui/home_bg*.jpg`: 4K on PC at High+, 1080p on
  phones and lower presets, the thumb on light machines). `HomeLineup` shows four standing
  duelists (the same pictures as Free Duel: `Avatars.full_body`, kept per screen with
  `full_keep(keys, tag)`; held still on phones with `full_still`). `--open=oldmenu` shows the old one.
- **Free Duel panels** (field / rules / difficulty / Deck) live in `character_select.gd`
  (`_seg_bar`, `_rule_row`, `_deck_panel`, `_deck_card`). The field is chosen in the grid and
  applied with Confirm.
- **Duel HUD**: `_menu_card` draws both the card's menu and the phase menu; a long press on the
  table opens the phase menu (`_tick_hold`). Lasting-effect chips sit beside the LP plates.
- **Fields**: `FieldThemes.GROUND_GLSL` now ends with `ground_detail` (textures in `assets/ground`,
  baked by `tools/dev/bake_grounds.py`; table `DETAIL`) and `ground_sun` (table `DAPPLE`).
  `FieldThemes.with_shadows()` turns a ground shader from unshaded to shadow-receiving when the
  level has shadows. The frame, center line, emblem and zone plates are in `DuelBoard._build_mat`
  and `_zone`; `DuelBoard.trim(p)` is their colour (gold in "day" themes). `_stone_rim` is off
  (`--old-rim` brings it back). Cloud sky: `DuelBoard.SKY_GLSL` (PC only; `--plain-sky`).
  After changing a field's look run `tools/arena_shots.tscn` to redo `assets/arenas/*.jpg`.
- `tools/inspect_shots.tscn`: pictures of the card panel for every card kind, the card menu, the
  phase menu, the Graveyard viewer and the pause card (fast: no duel is played).

## 0.99.0, eighth round: every field a place (Raul: "que tenga personalidad, que indique un lugar")

- The duel camera only ever sees the ground and about two units round the mat, so a field's place
  has to be INSIDE that picture. Two layers do it:
  1. Art on the ground: `tools/dev/bake_places.py` draws each field's markings (16 x 10 units) into
     `assets/places/<key>.jpg` + `<key>_k.jpg` (red water, green light, blue cover) and `_m` halves.
     `FieldThemes.GROUND_GLSL` `ground_art()` lays it on the mat and on the land; `FieldThemes.place_key`
     says whose (set by DuelBoard._ready, cleared on exit). After baking: `godot --headless --import`
     and set `mipmaps/generate=true` in new `.import` files.
  2. Real pieces in frame, in `DuelArena`: `_pier_slips` (water either side, boat, posts, rope),
     `_street` (Battle City at street level), `_wild_place(kind)`, `_shadow_place`, `_signpost`,
     and blocks guarded by `FieldThemes.has_place(key)` in the junkyard, Heartland and the Red Dorm.
- Free corners no card ever goes (props may stand there, low): (5.07, 2.35), (5.07, -1.05), (5.07, -2.35),
  (-5.07, 1.05), (-5.07, 2.35), (-5.07, -2.35).
- True duel framing: `tools/arena_shots.tscn -- --preset=3 --top-only` with `--rendering-driver opengl3`
  (wait 90 frames). The pictures taken before with 40 frames under Vulkan were mid fly-in, too close.
- `--no-places` turns the art and the place pieces off. `FieldThemes.shader_for(code)`: one Shader per text.
- Not done: Meshy props, the menu sweep (note 16), the lava Field Spell keeps the field's own grain.

## RULE (Raul, Dec 4 2026): every build that is sent gets its own version number

- "No me des la misma versión": he keeps builds and passes them to his brother, so two different builds
  must never carry the same number. Any build sent after a fix bumps at least the last digit
  (0.99.0 -> 0.99.1 -> 0.99.2 ...): `config/version` in project.godot and the five version lines in
  export_presets.cfg (make_mobile.sh works out Android's version/code from it).
- 0.99.1 (Dec 4): everything after the last 0.99.0 build: fields as places, menu sweep, effect lines,
  Tag turn fix, Graveyard cards inside the slabs, pre-duel banners, Free Duel panels on touch screens,
  Settings from the duel's pause (the pause overlay took its clicks since 0.98.3), Side Deck screen likewise.

class_name EffectLine
extends RefCounted
## (0.99.0, Raul: "it asks whether I want to respond and gives me the card's name, not what it is
## doing"; "it asks me in English, and does not say which card is asking".)
##
## The engine names an effect with a short English line of the card's script ("Destroy all your
## opponent's Attack Position monsters"). There are ten thousand of those and none in Spanish. But
## every card's full text is in the game in both languages, sentence for sentence. So: find the
## sentence of the English text that the short line stands for, and give the same sentence of
## the text the player reads. In English the short line itself is the answer.

static var _cache := {}
static var _now := {}      # card instance id -> the effect of it that is on the chain right now

const SKIP := ["the", "a", "an", "of", "to", "from", "your", "this", "card", "cards", "it", "and", "or", "1", "in", "on", "that", "you", "its", "s", "is", "as", "with", "by", "for", "if", "can"]
const SAME := {"search": "add", "gy": "graveyard", "grave": "graveyard", "gain": "gains", "atk": "atk", "increase": "gains", "decrease": "loses", "opponent's": "opponent", "monsters": "monster", "spells": "spell", "traps": "trap"}


## What `v` (the engine's description number: card id << 20 | line) says, in the player's language.
static func from_desc(v: int, effect_only := false) -> String:
	if v <= 0:
		return ""
	var code := v >> 20
	var en := OcgCore.desc(v)
	if code == 0:
		return en
	return of(code, en, effect_only)


## The sentence of `code`'s text that `desc` stands for. `effect_only`: without the condition
## before the colon ("If this card attacks: destroy it" gives "destroy it").
static func of(code: int, desc: String, effect_only := false) -> String:
	if desc == "":
		return ""
	if Loc.lang() != "es":
		return desc
	var key := "%d|%s|%s" % [code, desc, effect_only]
	if _cache.has(key):
		return str(_cache[key])
	var out := Loc.t(desc)
	var d: Dictionary = CardData.get_card(code)
	var en_text := str(d.get("text", d.get("desc", "")))
	var es_text := CardText.shown(str(d.get("name", "")), en_text)
	if en_text != "" and es_text != en_text:
		var a := _sentences(en_text)
		var b := _sentences(es_text)
		if a.size() == b.size() and not a.is_empty():
			var want := _words(desc)
			var best := -1
			var best_s := 0.0
			for i in a.size():
				var have := _words(str(a[i]))
				var hit := 0
				for w in want:
					if have.has(w):
						hit += 1
				var sc := float(hit) / maxf(1.0, float(want.size()))
				if sc > best_s + 0.001:
					best_s = sc
					best = i
			if best >= 0 and best_s >= 0.5:
				out = str(b[best])
				if effect_only and out.contains(": "):
					out = out.substr(out.rfind(": ") + 2)
				out = out.strip_edges()
				if out.length() > 190:
					out = out.substr(0, 187).strip_edges() + "..."
	_cache[key] = out
	return out


## What a card does, when the engine gave its effect no line of its own (a Spell or Trap being
## activated: the whole card is the effect): the first sentences of its text that fit.
static func whole(card) -> String:
	if card == null:
		return ""
	var d: Dictionary = card.data
	var text := CardText.shown(str(d.get("name", "")), str(d.get("text", d.get("desc", ""))))
	var out := ""
	for sn in _sentences(text):
		if out != "" and out.length() + str(sn).length() > 180:
			break
		out += ("" if out == "" else " ") + str(sn)
	if out.length() > 200:
		out = out.substr(0, 197).strip_edges() + "..."
	return out


## The effect of `card` that is on the chain now (told by the engine as it was activated).
static func note(card, v: int) -> void:
	if card == null:
		return
	var line := from_desc(v)
	_now[card.get_instance_id()] = line if line != "" else whole(card)


static func current(card) -> String:
	return str(_now.get(card.get_instance_id(), "")) if card != null else ""


static func forget() -> void:
	_now.clear()


static func _sentences(text: String) -> Array:
	var out: Array = []
	var t := text.replace("\r", "\n").replace("●", "\n")
	for para in t.split("\n", false):
		var cur := ""
		var p := str(para).strip_edges()
		var i := 0
		while i < p.length():
			var ch := p[i]
			cur += ch
			# (a full stop ends a sentence when a space and a capital, or the end, follow: not "1.5", not "No.")
			if ch == "." and (i + 1 >= p.length() or (p[i + 1] == " " and i + 2 < p.length() and p[i + 2] == p[i + 2].to_upper() and not p[i + 2].is_valid_int())):
				if cur.strip_edges().length() > 3:
					out.append(cur.strip_edges())
				cur = ""
			i += 1
		if cur.strip_edges().length() > 3:
			out.append(cur.strip_edges())
	return out


static func _words(s: String) -> Array:
	var out: Array = []
	var clean := ""
	for ch in s.to_lower():
		clean += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "'" else " "
	for w in clean.split(" ", false):
		var x := str(w).trim_suffix("'s")
		x = str(SAME.get(x, x))
		if SKIP.has(x) or x.length() < 2:
			continue
		if x.length() > 5:
			x = x.substr(0, 5)
		if not out.has(x):
			out.append(x)
	return out

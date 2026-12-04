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

const SKIP := ["the", "a", "an", "of", "to", "from", "your", "this", "card", "cards", "it", "and", "or", "in", "on", "that", "you", "its", "s", "is", "as", "with", "by", "for", "if", "can"]
const SAME := {"search": "add", "gy": "graveyard", "grave": "graveyard", "gain": "gains", "atk": "atk", "increase": "gains", "decrease": "loses", "opponent's": "opponent", "monsters": "monster", "spells": "spell", "traps": "trap"}


## The short lines that come up again and again, by hand (lower case, no question mark). These are
## exact, so they can always be trusted. (0.99.0, later: Raul, "that it can be relied on matters most".)
const LABELS := {
	"special summon": "Invocar de Modo Especial", "destroy": "Destruir", "search": "Buscar en el Deck", "special summon this card": "Invocar esta carta de Modo Especial",
	"special summon this card from your hand": "Invocar esta carta de Modo Especial desde tu mano", "inflict damage": "Infligir daño", "add to hand": "Añadir a la mano",
	"activate 1 of these effects": "Activar 1 de estos efectos", "return to hand": "Devolver a la mano", "banish": "Desterrar", "equip": "Equipar",
	"increase atk": "Aumentar ATK", "draw": "Robar", "draw 1 card": "Robar 1 carta", "draw card": "Robar carta", "gain attack": "Ganar ATK",
	"send to graveyard": "Mandar al Cementerio", "special summon it": "Invocarlo de Modo Especial", "negate": "Negar", "negate effect": "Negar el efecto",
	"destroy 1 card on the field": "Destruir 1 carta en el Campo", "gain atk": "Ganar ATK", "return to deck": "Devolver al Deck", "gain lp": "Ganar LP",
	"fusion summon": "Invocar por Fusión", "send to gy": "Mandar al Cementerio", "negate attack": "Negar el ataque", "change battle position": "Cambiar la posición de batalla",
	"activate": "Activar", "place counter": "Poner un contador", "set": "Colocar", "take control": "Tomar el control", "add this card to your hand": "Añadir esta carta a tu mano",
	"normal summon without tribute": "Invocar de Modo Normal sin Sacrificio", "change atk": "Cambiar el ATK", "destroy 1 card your opponent controls": "Destruir 1 carta que controle tu adversario",
	"damage": "Infligir daño", "add card": "Añadir una carta", "change level": "Cambiar el Nivel", "set this card": "Colocar esta carta", "excavate": "Excavar",
	"negate the activation": "Negar la activación", "select the card to add to your hand or special summon": "Elegir la carta para añadir a tu mano o Invocar de Modo Especial",
	"negate that effect": "Negar ese efecto", "attach": "Acoplar como material", "change to face-down defense position": "Cambiar a Posición de Defensa boca abajo",
	"change position": "Cambiar la posición", "place this card in your pendulum zone": "Poner esta carta en tu Zona de Péndulo", "special summon from hand": "Invocar de Modo Especial desde la mano",
	"increase level": "Aumentar el Nivel", "change to defense position": "Cambiar a Posición de Defensa", "inflict damage to your opponent": "Infligir daño a tu adversario",
	"draw 2 cards": "Robar 2 cartas", "coin toss": "Lanzar una moneda", "negate activation": "Negar la activación", "destroy 1 monster your opponent controls": "Destruir 1 monstruo que controle tu adversario",
	"reduce atk": "Reducir ATK", "special summon this card from your gy": "Invocar esta carta de Modo Especial desde tu Cementerio", "negate and destroy": "Negar y destruir",
	"return this card to the hand": "Devolver esta carta a la mano", "select effect": "Elegir efecto", "destroy all monsters your opponent controls": "Destruir todos los monstruos que controle tu adversario",
	"special summon itself": "Invocarse a sí mismo de Modo Especial", "special summon 1 monster from your hand": "Invocar de Modo Especial 1 monstruo de tu mano", "synchro summon": "Invocar por Sincronía",
	"normal summon": "Invocar de Modo Normal", "negate the activation and destroy that card": "Negar la activación y destruir esa carta", "destroy this card": "Destruir esta carta",
	"place in pendulum zone": "Poner en la Zona de Péndulo", "equip this card": "Equipar esta carta", "apply 1 of these effects": "Aplicar 1 de estos efectos", "target 1 card to destroy": "Seleccionar 1 carta para destruirla",
	"special summon this card from your hand or gy": "Invocar esta carta de Modo Especial desde tu mano o Cementerio", "flip into face-down defense position": "Voltear a Posición de Defensa boca abajo",
	"fusion summon 1 fusion monster from your extra deck": "Invocar por Fusión 1 Monstruo de Fusión de tu Deck Extra", "return to the hand": "Devolver a la mano", "ritual summon": "Invocar por Ritual",
	"destroy 1 monster on the field": "Destruir 1 monstruo en el Campo", "token": "Invocar una Ficha", "special summon it to your field": "Invocarlo de Modo Especial en tu Campo",
	"destroy 1 spell/trap on the field": "Destruir 1 Mágica/Trampa en el Campo", "decrease atk": "Reducir ATK", "attack again": "Atacar otra vez", "back to hand": "Devolver a la mano",
	"special summon this card in defense position": "Invocar esta carta de Modo Especial en Posición de Defensa", "normal summon without tributing": "Invocar de Modo Normal sin Sacrificar",
	"shuffle": "Barajar", "copy effect": "Copiar el efecto", "special summon this card as an effect monster": "Invocar esta carta de Modo Especial como Monstruo de Efecto", "search card": "Buscar una carta en el Deck",
	"halve atk": "Reducir el ATK a la mitad", "special summon it to your opponent's field": "Invocarlo de Modo Especial en el Campo de tu adversario", "negate effects": "Negar los efectos",
	"reduce damage to 0": "Reducir el daño a 0", "select the card to add to your hand or send to the gy": "Elegir la carta para añadir a tu mano o mandar al Cementerio",
	"increase its level by 1": "Aumentar su Nivel en 1", "banish 1 card your opponent controls": "Desterrar 1 carta que controle tu adversario", "direct attack": "Atacar directamente",
	"reduce level": "Reducir el Nivel", "recover": "Recuperar LP", "lower attack": "Reducir ATK", "increase level by 1": "Aumentar el Nivel en 1", "self-destruct": "Destruirse a sí misma",
	"self destruct": "Destruirse a sí misma", "destroy all cards on the field": "Destruir todas las cartas en el Campo", "apply effects": "Aplicar los efectos", "banish 1 card on the field": "Desterrar 1 carta en el Campo",
	"destroy and inflict damage": "Destruir e infligir daño", "destroy all cards your opponent controls": "Destruir todas las cartas que controle tu adversario", "xyz summon": "Invocar por Xyz",
	"discard hand": "Descartar la mano", "increase atk and def": "Aumentar ATK y DEF", "apply these effects in sequence": "Aplicar estos efectos en secuencia", "decrease its level by 1": "Reducir su Nivel en 1",
	"negate and destroy spell card": "Negar y destruir la Carta Mágica", "negate the activation, and if you do, destroy that card": "Negar la activación y, si lo haces, destruir esa carta",
	"place spell counter": "Poner un Contador Mágico", "shuffle it into the deck": "Barajarla al Deck", "top of the deck": "Poner en la parte superior del Deck", "double atk": "Duplicar el ATK",
	"special summon from the deck": "Invocar de Modo Especial desde el Deck", "special summon token": "Invocar una Ficha de Modo Especial", "destroy and special summon": "Destruir e Invocar de Modo Especial",
	"return this card to the extra deck": "Devolver esta carta al Deck Extra", "special summon this card as a normal monster": "Invocar esta carta de Modo Especial como Monstruo Normal",
	"send it to the gy": "Mandarla al Cementerio", "special summon from graveyard": "Invocar de Modo Especial desde el Cementerio", "destroy 1 spell/trap your opponent controls": "Destruir 1 Mágica/Trampa que controle tu adversario",
	"search or special summon": "Buscar o Invocar de Modo Especial", "discard": "Descartar", "search and set": "Buscar y Colocar", "negate the attack": "Negar el ataque", "attack twice": "Atacar dos veces",
	"shuffle to deck": "Barajar al Deck", "monster destruction": "Destruir un monstruo", "send to the gy": "Mandar al Cementerio", "send this card to the gy": "Mandar esta carta al Cementerio",
	"increase atk/def": "Aumentar ATK/DEF", "draw 1": "Robar 1 carta", "destroy spell/trap": "Destruir una Mágica/Trampa", "bottom of deck": "Poner en el fondo del Deck",
	"discard 1 random card from your opponent's hand": "Descartar 1 carta al azar de la mano de tu adversario", "return to hand and special summon": "Devolver a la mano e Invocar de Modo Especial",
	"cannot be destroyed by battle": "No puede ser destruida en batalla", "place it on the top of the deck": "Ponerla en la parte superior del Deck", "place it on the bottom of the deck": "Ponerla en el fondo del Deck",
	"place counters": "Poner contadores", "change name": "Cambiar el nombre", "take control of 1 monster your opponent controls": "Tomar el control de 1 monstruo que controle tu adversario",
	"negate the effect": "Negar el efecto", "destroy 1 spell/trap": "Destruir 1 Mágica/Trampa", "special summon from the gy": "Invocar de Modo Especial desde el Cementerio", "loses atk and def": "Pierde ATK y DEF",
	"destroy monster": "Destruir un monstruo", "change levels": "Cambiar los Niveles", "banish and special summon": "Desterrar e Invocar de Modo Especial", "increase this card's level by 1": "Aumentar en 1 el Nivel de esta carta",
	"return to extra deck": "Devolver al Deck Extra", "take 1000 damage": "Recibir 1000 de daño", "multiple attacks": "Atacar varias veces", "recover lp": "Recuperar LP",
	"destroy 1 face-up card on the field": "Destruir 1 carta boca arriba en el Campo", "change atk/def": "Cambiar ATK/DEF", "shuffle into the deck": "Barajar al Deck", "apply an effect": "Aplicar un efecto",
	"destroy 1 card": "Destruir 1 carta", "discard 1 card": "Descartar 1 carta", "destroy and damage": "Destruir e infligir daño", "s/t destruction": "Destruir una Mágica/Trampa",
	"set this card from your gy": "Colocar esta carta desde tu Cementerio", "special summon a token": "Invocar una Ficha de Modo Especial", "take damage": "Recibir daño", "flip face-down": "Voltear boca abajo",
	"set 1 spell/trap from your hand": "Colocar 1 Mágica/Trampa de tu mano", "banish 1 card": "Desterrar 1 carta", "prevent destruction": "Evitar la destrucción", "special summon tokens": "Invocar Fichas de Modo Especial",
	"switch control": "Intercambiar el control", "destroy that monster": "Destruir ese monstruo", "toss a coin": "Lanzar una moneda", "lp recovery": "Recuperar LP", "send from deck to the gy": "Mandar del Deck al Cementerio",
	"return 1 card your opponent controls to the hand": "Devolver a la mano 1 carta que controle tu adversario", "add this card from your gy to your hand": "Añadir esta carta de tu Cementerio a tu mano",
	"special summon this card from your hand in defense position": "Invocar esta carta de Modo Especial desde tu mano en Posición de Defensa", "draw 2": "Robar 2 cartas",
	"special summon 1 monster from your opponent's gy": "Invocar de Modo Especial 1 monstruo del Cementerio de tu adversario", "destroy spells/traps on the field": "Destruir Mágicas/Trampas en el Campo",
	"look at your opponent's extra deck": "Mirar el Deck Extra de tu adversario", "attach as xyz material": "Acoplar como material Xyz", "send 1 monster your opponent controls to the gy": "Mandar al Cementerio 1 monstruo que controle tu adversario",
	"place in pend zone": "Poner en la Zona de Péndulo", "special summon to your field": "Invocar de Modo Especial en tu Campo", "special summon the drawn monster": "Invocar de Modo Especial el monstruo robado",
	"target to destroy": "Seleccionar para destruir", "increase this card's atk": "Aumentar el ATK de esta carta", "change attack target": "Cambiar el objetivo del ataque",
	"return this card from the field to the hand": "Devolver esta carta del Campo a la mano", "change scale": "Cambiar la Escala", "special summon this card from the gy": "Invocar esta carta de Modo Especial desde el Cementerio",
	"special summon this card to your opponent's field": "Invocar esta carta de Modo Especial en el Campo de tu adversario", "destroy cards on the field": "Destruir cartas en el Campo", "activate 1 effect": "Activar 1 efecto",
	"special summon this banished card": "Invocar de Modo Especial esta carta desterrada", "special summon from deck": "Invocar de Modo Especial desde el Deck", "add to hand or special summon": "Añadir a la mano o Invocar de Modo Especial",
	"select the card to send to the gy or special summon": "Elegir la carta para mandar al Cementerio o Invocar de Modo Especial", "add 1 monster from your gy to your hand": "Añadir a tu mano 1 monstruo de tu Cementerio",
	"special summon 1 monster from your deck": "Invocar de Modo Especial 1 monstruo de tu Deck", "destroy that card": "Destruir esa carta", "increase level by 2": "Aumentar el Nivel en 2", "apply effect": "Aplicar el efecto",
	"roll dice": "Lanzar un dado", "change the battle position of 1 monster on the field": "Cambiar la posición de batalla de 1 monstruo en el Campo", "apply both effects, in sequence": "Aplicar ambos efectos, en secuencia",
	"summon": "Invocar", "negate special summon": "Negar la Invocación Especial", "negate the effects of an opponent's monster": "Negar los efectos de un monstruo de tu adversario",
	"destroy all other cards on the field": "Destruir todas las demás cartas en el Campo", "end the battle phase": "Terminar la Battle Phase", "inflict 1000 damage to your opponent": "Infligir 1000 de daño a tu adversario",
	"tribute summon with 1 tribute": "Invocar por Sacrificio con 1 Sacrificio", "destroy and set": "Destruir y Colocar", "destroy 1 monster": "Destruir 1 monstruo", "send 1 card on the field to the gy": "Mandar al Cementerio 1 carta en el Campo",
	"reveal": "Mostrar", "switch atk and def": "Intercambiar ATK y DEF", "negate the summon": "Negar la Invocación", "destroy all cards": "Destruir todas las cartas", "draw 2 cards, then discard 1 card": "Robar 2 cartas y luego descartar 1 carta",
	"destroy and search": "Destruir y buscar", "decrease level by 1": "Reducir el Nivel en 1", "lose attack": "Perder ATK", "special summon self": "Invocarse a sí mismo de Modo Especial",
	"special summon the monster": "Invocar el monstruo de Modo Especial", "return it to the hand": "Devolverla a la mano", "decrease level": "Reducir el Nivel", "place as a continuous trap": "Poner como Trampa Continua",
	"destroy all spells/traps your opponent controls": "Destruir todas las Mágicas/Trampas que controle tu adversario", "destroy cards your opponent controls": "Destruir cartas que controle tu adversario",
	"add 1 ritual monster from your deck to your hand": "Añadir a tu mano 1 Monstruo de Ritual de tu Deck", "change attribute": "Cambiar el Atributo", "return to top of deck": "Devolver a la parte superior del Deck",
	"place on top of deck": "Poner en la parte superior del Deck", "negate that opponent's effect": "Negar ese efecto de tu adversario", "detach 1 xyz material instead": "Desacoplar 1 material Xyz en su lugar",
	"reduce atk to 0": "Reducir el ATK a 0", "special summon it in defense position": "Invocarlo de Modo Especial en Posición de Defensa", "piercing damage": "Infligir daño de penetración",
	"return to the extra deck": "Devolver al Deck Extra", "make a second attack in a row": "Hacer un segundo ataque seguido", "negate the activation, and if you do, destroy it": "Negar la activación y, si lo haces, destruirla",
	"destroy 1 face-up card your opponent controls": "Destruir 1 carta boca arriba que controle tu adversario", "halve atk/def": "Reducir ATK/DEF a la mitad", "treat as tuner": "Tratar como Cantante",
	"mill": "Mandar cartas del Deck al Cementerio", "change to face-up defense position": "Cambiar a Posición de Defensa boca arriba", "negate and destroy spell/trap card": "Negar y destruir la Carta Mágica/de Trampa",
	"reduce its level by 1": "Reducir su Nivel en 1", "make this card gain atk": "Hacer que esta carta gane ATK", "cannot be destroyed": "No puede ser destruida", "destroy all monsters on the field": "Destruir todos los monstruos en el Campo",
	"1000 damage": "Infligir 1000 de daño", "add it to your hand": "Añadirla a tu mano", "special summon from the extra deck": "Invocar de Modo Especial desde el Deck Extra", "add from gy to hand": "Añadir del Cementerio a la mano",
	"set 1 trap from your gy": "Colocar 1 Trampa de tu Cementerio", "special summon 1 monster from either gy": "Invocar de Modo Especial 1 monstruo de cualquier Cementerio",
	"destroy all other monsters on the field": "Destruir todos los demás monstruos en el Campo", "destroy all your opponent's attack position monsters": "Destruir todos los monstruos en Posición de Ataque de tu adversario",
	"special summon 1 monster from your gy": "Invocar de Modo Especial 1 monstruo de tu Cementerio", "send 1 card your opponent controls to the gy": "Mandar al Cementerio 1 carta que controle tu adversario",
	"tribute": "Sacrificar", "detach": "Desacoplar un material", "declare 1 card name": "Declarar 1 nombre de carta", "return to hand ": "Devolver a la mano",
}

# How a line was told: a sentence of the card's own text, a hand translation of the short line, the
# short line as the engine has it (English), or nothing worth showing (a set code, a dash).
enum {NONE, RAW, LABEL, SENTENCE}


## What `v` (the engine's description number: card id << 20 | line) says, in the player's language.
static func from_desc(v: int, effect_only := false) -> String:
	if v <= 0:
		return ""
	var code := v >> 20
	var en := OcgCore.desc(v)
	if code == 0:
		return en
	return of(code, en, effect_only)


## What `desc`, a short line of `code`'s script, says. `effect_only`: when it is told with a
## sentence of the card, without the condition before the colon.
static func of(code: int, desc: String, effect_only := false) -> String:
	return str(resolve(code, desc, effect_only)[1])


## [how it was told (NONE, RAW, LABEL, SENTENCE), the words].
##
## A sentence of the card's own text is given only when it cannot be the wrong one: the texts in
## the two languages line up sentence for sentence, exactly one sentence of the card carries the
## short line's words, and that sentence and its Spanish twin name the same numbers and the same
## cards. Anything less and the short line itself is given (by hand in Spanish if it is a common
## one), which says less but is never about another effect.
static func resolve(code: int, desc: String, effect_only := false) -> Array:
	var line := desc.strip_edges()
	if line == "" or _junk(line):
		return [NONE, ""]
	if Loc.lang() != "es":
		return [RAW, line]
	var key := "%d|%s|%s" % [code, line, effect_only]
	if _cache.has(key):
		return _cache[key]
	var out: Array = [RAW, line]
	var norm := line.trim_suffix(".").trim_suffix(";").trim_suffix("?").strip_edges().to_lower()
	if LABELS.has(norm):
		out = [LABEL, str(LABELS[norm])]
	elif Loc.t(line) != line:
		out = [LABEL, Loc.t(line)]
	var d: Dictionary = CardData.get_card(code)
	var en_text := str(d.get("text", d.get("desc", "")))
	var es_text := CardText.shown(str(d.get("name", "")), en_text)
	# ("Affected by ...", "Effect already used": a mark the engine hangs on a card, not something a card does)
	var a_mark := norm.begins_with("affected by") or norm.contains("already") or norm.begins_with("can be activated") or norm.begins_with("cannot")
	if en_text != "" and es_text != en_text and not a_mark:
		var a := _sentences(en_text)
		var b := _sentences(es_text)
		var want := _words(line)
		if a.size() == b.size() and not a.is_empty() and not want.is_empty():
			var need := 1.0 if want.size() <= 3 else 0.75
			var hits: Array = []
			for i in a.size():
				var sent := str(a[i])
				if _rule_only(sent):
					continue      # ("You can only use this effect once per turn": a rule about the effects, never one of them)
				# What comes before the colon is when it happens ("If this card is destroyed: ..."),
				# not what it does; the short line names what it does.
				var have := _words(sent.substr(sent.find(": ") + 2) if sent.contains(": ") else sent)
				var hit := 0
				var numbers_ok := true
				for w in want:
					if have.has(w):
						hit += 1
					elif str(w).is_valid_int():
						numbers_ok = false      # ("Draw 2 cards" is not the sentence that draws 1)
				if numbers_ok and float(hit) / float(want.size()) >= need - 0.001:
					hits.append(i)
			if hits.size() == 1 and _same_facts(str(a[hits[0]]), str(b[hits[0]])):
				var text := str(b[hits[0]])
				if effect_only and text.contains(": "):
					text = text.substr(text.rfind(": ") + 2)
				text = text.strip_edges()
				if text.length() > 230:
					text = text.substr(0, 227).strip_edges() + "..."
				out = [SENTENCE, text]
	_cache[key] = out
	return out


static func _rule_only(sent: String) -> bool:
	var t := sent.strip_edges().to_lower()
	if t.contains(": ") or t.contains("; "):
		return false
	for start in ["you can only", "you cannot", "this card cannot", "cannot be", "must be", "must first be", "(this card", "(quick effect", "each player can only"]:
		if t.begins_with(start):
			return true
	return false


## A set code or a dash where a line should be ("RIRA-JP", "DP22", "-"): nothing to tell.
static func _junk(line: String) -> bool:
	if line.length() < 2:
		return true
	if line.length() > 9:
		return false
	for ch in line:
		if not ((ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "-"):
			return false
	return true


## Two sentences that are each other's translation name the same numbers and the same cards.
static func _same_facts(en: String, es: String) -> bool:
	if _numbers(en) != _numbers(es) or _quoted(en) != _quoted(es):
		return false
	var r := float(es.length()) / maxf(1.0, float(en.length()))
	return r > 0.55 and r < 2.2


static func _numbers(s: String) -> Array:
	var out: Array = []
	var cur := ""
	for ch in s + " ":
		if ch >= "0" and ch <= "9":
			cur += ch
		elif cur != "":
			out.append(cur)
			cur = ""
	out.sort()
	return out


static func _quoted(s: String) -> Array:
	var out: Array = []
	var parts := s.split("\"")
	for i in range(1, parts.size(), 2):
		out.append(str(parts[i]).strip_edges().to_lower())
	out.sort()
	return out


## What a card does, when the engine gave its effect no line of its own (a Spell or Trap being
## activated: the whole card is the effect): the first sentences of its text that fit.
static func whole(card) -> String:
	if card == null:
		return ""
	var d: Dictionary = card.data
	# (a monster's text opens with its materials or with another of its effects: saying that here
	# would be telling the wrong effect. Better to say nothing.)
	if card.has_method("is_monster") and card.is_monster():
		return ""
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
	# (no line of its own: a Spell or Trap being activated, where the card itself is the effect)
	_now[card.get_instance_id()] = line if line != "" else (whole(card) if v <= 0 else "")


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

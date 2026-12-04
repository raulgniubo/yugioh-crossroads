extends Node
## Dev tool: how often EffectLine finds the sentence of a card's text that the engine's short
## English line stands for (run with -- --lang=es). Prints the share and a few samples.

func _ready() -> void:
	var txt := FileAccess.get_file_as_string("res://data/ocg/strings.json")
	var all: Dictionary = (JSON.parse_string(txt) as Dictionary).get("card", {})
	var keys: Array = all.keys()
	var n := [0, 0, 0, 0]
	var seen := 0
	var out := FileAccess.open("/tmp/effect_lines.txt", FileAccess.WRITE)
	var raws := {}
	for k in keys.size():
		var code := int(keys[k])
		var d: Dictionary = CardData.get_card(code)
		if str(d.get("name", "Unknown")) == "Unknown":
			continue
		var lines: Array = all[keys[k]]
		for i in lines.size():
			var en := str(lines[i])
			if en.strip_edges() == "":
				continue
			seen += 1
			var got: Array = EffectLine.resolve(code, en)
			n[int(got[0])] += 1
			if int(got[0]) == EffectLine.SENTENCE and en.strip_edges().trim_suffix("?").to_lower() in ["activate", "set", "summon", "token", "damage", "move", "place", "reveal", "confirm", "shuffle", "discard", "return", "recover", "draw", "banish", "tribute", "detach", "attack", "search", "equip", "add card", "change position"] and seen % 3 == 0:
				out.store_line("GEN %s | %s\n    => %s\n" % [str(d.get("name", "")), en, str(got[1])])
			if int(got[0]) == EffectLine.SENTENCE and seen % 23 == 0:
				out.store_line("%s | %s\n    => %s\n" % [str(d.get("name", "")), en, str(got[1])])
			elif int(got[0]) == EffectLine.RAW:
				var key := en.strip_edges().trim_suffix("?").to_lower()
				raws[key] = int(raws.get(key, 0)) + 1
	print("EFFECT LINES: %d lines of cards in the game. sentence %d (%d%%), short line in Spanish %d (%d%%), short line in English %d (%d%%), nothing to say %d" % [seen,
		n[3], int(100.0 * n[3] / seen), n[2], int(100.0 * n[2] / seen), n[1], int(100.0 * n[1] / seen), n[0]])
	var top: Array = raws.keys()
	top.sort_custom(func(x, y): return int(raws[x]) > int(raws[y]))
	for i in mini(60, top.size()):
		out.store_line("RAW %d  %s" % [int(raws[top[i]]), str(top[i])])
	out.close()
	get_tree().quit()

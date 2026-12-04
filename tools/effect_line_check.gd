extends Node
## Dev tool: how often EffectLine finds the sentence of a card's text that the engine's short
## English line stands for (run with -- --lang=es). Prints the share and a few samples.

func _ready() -> void:
	var txt := FileAccess.get_file_as_string("res://data/ocg/strings.json")
	var all: Dictionary = (JSON.parse_string(txt) as Dictionary).get("card", {})
	var keys: Array = all.keys()
	var seen := 0
	var found := 0
	var no_es := 0
	var samples: Array = []
	var misses: Array = []
	for k in range(0, keys.size(), 7):
		var code := int(keys[k])
		var d: Dictionary = CardData.get_card(code)
		if str(d.get("name", "Unknown")) == "Unknown":
			continue
		var lines: Array = all[keys[k]]
		for i in lines.size():
			var en := str(lines[i])
			if en.strip_edges() == "" or en.begins_with("Affected by"):
				continue
			seen += 1
			var body := str(d.get("text", d.get("desc", "")))
			if CardText.shown(str(d.get("name", "")), body) == body:
				no_es += 1
				continue
			var out := EffectLine.of(code, en)
			if out != en and out != Loc.t(en):
				found += 1
				if samples.size() < 14 and seen % 9 == 0:
					samples.append("%s | %s  =>  %s" % [str(d.get("name", "")), en, out])
			elif misses.size() < 8 and seen % 11 == 0:
				misses.append("%s | %s" % [str(d.get("name", "")), en])
	print("EFFECT LINES: %d lines looked at, %d found their sentence (%d%%), %d cards without Spanish text" % [seen, found, int(100.0 * found / maxf(1.0, seen)), no_es])
	for s in samples:
		print("  OK   ", s)
	for s in misses:
		print("  MISS ", s)
	get_tree().quit()

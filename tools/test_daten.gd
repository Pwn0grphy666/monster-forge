extends SceneTree
## Checks the data and the rules without a window:
## godot --headless --path . -s res://tools/test_daten.gd

var fails := 0


func _init() -> void:
	var d = load("res://scripts/daten.gd").new()
	d.laden()
	pruefe(d.fehler.is_empty(), "teile.json ohne Fehler: %s" % [d.fehler])

	# Every tag a synergy needs must exist on some part, otherwise it can never trigger.
	var alle_tags := {}
	for kat in d.teile:
		for t in d.teile[kat]:
			for tag in t["tags"]:
				alle_tags[tag] = true
	for s in d.synergien:
		for tag in s["braucht"]:
			pruefe(alle_tags.has(tag), "Synergie '%s': Tag '%s' kommt an einem Teil vor" % [s["name"], tag])

	# Example from the plan: three tentacle arms + acid blood = bonus damage.
	var e = d.berechne({"koerper": "wurm", "kopf": "kieferspalt", "arme": "ranken", "beine": "masse",
		"mutationen": ["saeureblut"], "fluch": "hunger"})
	var namen = e["synergien"].map(func(s): return s["name"])
	pruefe("Säureregen" in namen, "Säureregen aktiv bei Ranken + Säureblut (%s)" % [namen])
	pruefe(e["name"] == "Schlundwurm, ewig hungernd", "Name: %s" % e["name"])
	# wucht: 3 wurm + 5 kiefer + 3 ranken + 1 masse + 2 säure + 3 hunger + 4 säureregen = 21
	pruefe(int(e["werte"]["wucht"]) == 21, "Wucht 21 (ist %s)" % e["werte"]["wucht"])

	# Bad data must give a readable error, not a crash.
	pruefe(d._pruefe("kopf", {"id": "x", "name": "X", "form": "drache", "werte": {}, "tags": []}) != "", "unbekannte Form wird gemeldet")
	pruefe(d._pruefe("kopf", {"id": "x", "name": "X", "form": "ziege", "tags": []}).contains("werte"), "fehlendes Feld wird gemeldet")

	d.free()
	print("FERTIG: %d Fehler" % fails)
	quit(1 if fails > 0 else 0)


func pruefe(ok: bool, was: String) -> void:
	print(("ok    " if ok else "FAIL  ") + was)
	if not ok:
		fails += 1

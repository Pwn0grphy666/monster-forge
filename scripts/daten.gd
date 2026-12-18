extends Node
## Autoload "Daten": reads data/teile.json and turns a selection of parts into stats.
## This file contains the RULES. The CONTENT (parts, numbers, synergies) lives in the JSON.

const PFAD := "res://data/teile.json"
const Zeichner := preload("res://scripts/monster.gd")

var werte: Array = []          # ["wucht", "panzer", ...]
var klassen: Dictionary = {}   # stat -> class name
var kategorien: Dictionary = {}
var teile: Dictionary = {}     # kategorie -> Array of valid parts
var synergien: Array = []
var fehler: Array[String] = [] # problems found in the JSON, shown in the app


func _ready() -> void:
	laden()


func laden() -> void:
	fehler.clear()
	teile = {}
	if not FileAccess.file_exists(PFAD):
		fehler.append("data/teile.json fehlt.")
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PFAD)) != OK:
		fehler.append("teile.json kaputt, Zeile %d: %s" % [json.get_error_line(), json.get_error_message()])
		return
	var d = json.data
	if typeof(d) != TYPE_DICTIONARY:
		fehler.append("teile.json muss mit { anfangen.")
		return
	werte = d.get("werte", [])
	klassen = d.get("klassen", {})
	kategorien = d.get("kategorien", {})
	synergien = d.get("synergien", [])
	var roh: Dictionary = d.get("teile", {})
	for kat in kategorien:
		teile[kat] = []
		var ids := {}
		for t in roh.get(kat, []):
			var problem := _pruefe(kat, t)
			if problem != "":
				fehler.append("%s: %s" % [kategorien[kat].get("titel", kat), problem])
			elif ids.has(t["id"]):
				fehler.append("%s: id '%s' gibt es doppelt." % [kat, t["id"]])
			else:
				ids[t["id"]] = true
				teile[kat].append(t)


## Returns "" if the part is fine, otherwise a sentence that says what is wrong.
func _pruefe(kat: String, t) -> String:
	if typeof(t) != TYPE_DICTIONARY:
		return "Ein Eintrag ist kein { ... }-Block."
	var wer: String = str(t.get("name", t.get("id", "?")))
	for feld in ["id", "name", "form", "werte", "tags"]:
		if not t.has(feld):
			return "Bei '%s' fehlt das Feld \"%s\"." % [wer, feld]
	var erlaubt: Array = Zeichner.FORMEN.get(kat, [])
	if not t["form"] in erlaubt:
		return "'%s' hat die Form \"%s\". Die kann der Zeichner nicht. Erlaubt: %s" % [wer, t["form"], ", ".join(erlaubt)]
	if typeof(t["werte"]) != TYPE_DICTIONARY:
		return "Bei '%s' muss \"werte\" ein { ... }-Block sein." % wer
	for w in t["werte"]:
		if not w in werte:
			return "'%s' hat den unbekannten Wert \"%s\". Bekannt: %s" % [wer, w, ", ".join(werte)]
		if typeof(t["werte"][w]) != TYPE_FLOAT and typeof(t["werte"][w]) != TYPE_INT:
			return "Bei '%s' ist \"%s\" keine Zahl." % [wer, w]
	if typeof(t["tags"]) != TYPE_ARRAY:
		return "Bei '%s' muss \"tags\" eine Liste [ ... ] sein." % wer
	return ""


func teil(kat: String, id) -> Dictionary:
	for t in teile.get(kat, []):
		if t["id"] == id:
			return t
	return {}


## auswahl: { "koerper": "glocke", ..., "mutationen": ["saeureblut"] }
func berechne(auswahl: Dictionary) -> Dictionary:
	var summe := {}
	for w in werte:
		summe[w] = 0.0
	var tags := {}
	var gewaehlt := {}
	for kat in kategorien:
		var ids = auswahl.get(kat, [])
		if typeof(ids) == TYPE_STRING:
			ids = [ids]
		gewaehlt[kat] = []
		for id in ids:
			var t := teil(kat, id)
			if t.is_empty():
				continue
			gewaehlt[kat].append(t)
			for w in t["werte"]:
				summe[w] += float(t["werte"][w])
			for tag in t["tags"]:
				tags[tag] = tags.get(tag, 0) + 1

	# Synergies: a synergy is active when every tag it needs is there often enough.
	var aktiv := []
	for s in synergien:
		var ok := true
		for tag in s.get("braucht", {}):
			if tags.get(tag, 0) < s["braucht"][tag]:
				ok = false
		if ok:
			aktiv.append(s)
			for w in s.get("bonus", {}):
				if summe.has(w):
					summe[w] += float(s["bonus"][w])

	var bedrohung := 0
	var beste := ""
	for w in werte:
		summe[w] = maxf(0.0, summe[w])
		bedrohung += int(summe[w])
		if beste == "" or summe[w] > summe[beste]:
			beste = w

	var kopf: Dictionary = _erstes(gewaehlt, "kopf")
	var leib: Dictionary = _erstes(gewaehlt, "koerper")
	var fluch: Dictionary = _erstes(gewaehlt, "fluch")
	var name: String = str(kopf.get("vor", "Namen")) + str(leib.get("nach", "los"))
	if fluch.has("titel"):
		name += ", " + str(fluch["titel"])

	return {
		"name": name,
		"klasse": klassen.get(beste, beste),
		"bedrohung": bedrohung,
		"werte": summe,
		"tags": tags,
		"synergien": aktiv,
		"teile": gewaehlt,
		"aura": Color.from_string(str(fluch.get("aura", "")), Color(0, 0, 0, 0)),
	}


func _erstes(gewaehlt: Dictionary, kat: String) -> Dictionary:
	var l: Array = gewaehlt.get(kat, [])
	return l[0] if l.size() > 0 else {}

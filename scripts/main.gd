extends Control
## The window: part buttons on the right, the creature on the left.
## It only SHOWS what Daten computes. Keys: R = roll, F5 = reload teile.json, D = data view.

const Zeichner := preload("res://scripts/monster.gd")

const BG := Color("0d0a0a")
const TEXT := Color("d9cfb8")
const MATT := Color("8f8273")
const GLUT := Color("e2721b")
const BLUT := Color("b3261e")

var auswahl: Dictionary = {}
var buehne: Control
var name_lbl: Label
var klasse_lbl: Label
var text_lbl: Label
var fehler_lbl: Label
var knopf_box: VBoxContainer
var werte_box: VBoxContainer
var syn_box: VBoxContainer
var daten_edit: TextEdit
var titel_font: SystemFont
var _ganzzahlen := RegEx.create_from_string("(\\d)\\.0\\b")


func _ready() -> void:
	theme = _theme()
	titel_font = SystemFont.new()
	titel_font.font_names = PackedStringArray(["Constantia", "Georgia", "Times New Roman", "serif"])
	_bauen()
	_wuerfeln()
	var vorgabe := OS.get_environment("MONSTER_AUSWAHL")
	if vorgabe != "":
		auswahl = JSON.parse_string(vorgabe)
	_neu_laden()
	var shot := OS.get_environment("MONSTER_SHOT")
	if shot != "":
		if OS.get_environment("MONSTER_DATENBLICK") != "":
			daten_edit.visible = true
		await get_tree().create_timer(float(OS.get_environment("MONSTER_WARTEN")) if OS.get_environment("MONSTER_WARTEN") != "" else 2.0).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _bauen() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var spalten := HBoxContainer.new()
	spalten.set_anchors_preset(Control.PRESET_FULL_RECT)
	spalten.add_theme_constant_override("separation", 28)
	add_child(spalten)

	# Left: the 3D stage with name and texts laid over it.
	var links := Control.new()
	links.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	links.size_flags_stretch_ratio = 1.5
	spalten.add_child(links)
	buehne = Zeichner.new()
	buehne.set_anchors_preset(Control.PRESET_FULL_RECT)
	links.add_child(buehne)
	var oben := VBoxContainer.new()
	oben.set_anchors_preset(Control.PRESET_TOP_WIDE)
	oben.offset_left = 28
	oben.offset_top = 24
	oben.mouse_filter = Control.MOUSE_FILTER_IGNORE
	links.add_child(oben)
	fehler_lbl = _label("", 16, Color("ff6b5b"))
	oben.add_child(fehler_lbl)
	name_lbl = _label("", 46, TEXT)
	name_lbl.add_theme_font_override("font", titel_font)
	oben.add_child(name_lbl)
	klasse_lbl = _label("", 19, GLUT)
	oben.add_child(klasse_lbl)
	text_lbl = _label("", 15, MATT)
	text_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	text_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	text_lbl.offset_left = 28
	text_lbl.offset_bottom = -22
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	links.add_child(text_lbl)

	var rechts_rand := MarginContainer.new()
	rechts_rand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["right", "top", "bottom"]:
		rechts_rand.add_theme_constant_override("margin_" + s, 28)
	spalten.add_child(rechts_rand)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rechts_rand.add_child(scroll)
	var rechts := VBoxContainer.new()
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rechts.add_theme_constant_override("separation", 10)
	scroll.add_child(rechts)

	var leiste := HBoxContainer.new()
	leiste.add_theme_constant_override("separation", 8)
	rechts.add_child(leiste)
	leiste.add_child(_knopf("Würfeln  [R]", _wuerfeln_und_zeigen))
	leiste.add_child(_knopf("Daten neu laden  [F5]", _neu_laden))
	leiste.add_child(_knopf("Datenblick  [D]", _datenblick))

	daten_edit = TextEdit.new()
	daten_edit.editable = false
	daten_edit.custom_minimum_size = Vector2(0, 340)
	daten_edit.visible = false
	rechts.add_child(daten_edit)

	knopf_box = VBoxContainer.new()
	knopf_box.add_theme_constant_override("separation", 6)
	rechts.add_child(knopf_box)
	rechts.add_child(_ueberschrift("Werte"))
	werte_box = VBoxContainer.new()
	rechts.add_child(werte_box)
	rechts.add_child(_ueberschrift("Synergien"))
	syn_box = VBoxContainer.new()
	syn_box.add_theme_constant_override("separation", 4)
	rechts.add_child(syn_box)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R: _wuerfeln_und_zeigen()
			KEY_F5: _neu_laden()
			KEY_D: _datenblick()


# ---------- actions ----------

func _neu_laden() -> void:
	Daten.laden()
	fehler_lbl.text = "Fehler in teile.json:\n• " + "\n• ".join(Daten.fehler) if not Daten.fehler.is_empty() else ""
	fehler_lbl.visible = not Daten.fehler.is_empty()
	# Keep what is still valid, fill the rest.
	for kat in Daten.kategorien:
		var liste: Array = Daten.teile.get(kat, [])
		if _max(kat) > 1:
			var alt = auswahl.get(kat, [])
			if typeof(alt) != TYPE_ARRAY:
				alt = [alt]
			auswahl[kat] = alt.filter(func(id): return not Daten.teil(kat, id).is_empty())
		elif Daten.teil(kat, auswahl.get(kat, "")).is_empty():
			auswahl[kat] = liste[0]["id"] if liste.size() > 0 else ""
	_aktualisieren()


func _wuerfeln() -> void:
	for kat in Daten.kategorien:
		var ids: Array = Daten.teile.get(kat, []).map(func(t): return t["id"])
		if ids.is_empty():
			continue
		if _max(kat) > 1:
			ids.shuffle()
			auswahl[kat] = ids.slice(0, randi_range(0, _max(kat)))
		else:
			auswahl[kat] = ids.pick_random()


func _wuerfeln_und_zeigen() -> void:
	_wuerfeln()
	_aktualisieren()


func _waehle(kat: String, id: String) -> void:
	if _max(kat) > 1:
		var l: Array = auswahl.get(kat, []).duplicate()
		if id in l:
			l.erase(id)
		else:
			l.append(id)
		while l.size() > _max(kat):
			l.pop_front()
		auswahl[kat] = l
	else:
		auswahl[kat] = id
	_aktualisieren()


func _datenblick() -> void:
	daten_edit.visible = not daten_edit.visible


# ---------- show the result ----------

func _aktualisieren() -> void:
	var e := Daten.berechne(auswahl)
	name_lbl.text = e["name"]
	klasse_lbl.text = "%s   ·   Bedrohung %d" % [e["klasse"], e["bedrohung"]]

	var zeilen := []
	var formen := {}
	for kat in Daten.kategorien:
		var l: Array = e["teile"][kat]
		formen[kat] = l.map(func(t): return t["form"]) if _max(kat) > 1 else (l[0]["form"] if l.size() > 0 else "")
		for t in l:
			zeilen.append("%s: %s" % [t["name"], t.get("text", "")])
	text_lbl.text = "\n".join(zeilen)
	buehne.zeige(formen, e["aura"])

	_knoepfe()
	_werte(e)
	_synergien(e)
	daten_edit.text = "# Diese Einträge aus data/teile.json sind gerade gewählt.\n# Das Programm liest nur diese Daten und rechnet daraus alles andere.\n\n" + _ganzzahlen.sub(JSON.stringify(e["teile"], "  ", false), "$1", true)


func _knoepfe() -> void:
	for c in knopf_box.get_children():
		c.queue_free()
	for kat in Daten.kategorien:
		var titel: String = Daten.kategorien[kat].get("titel", kat)
		if _max(kat) > 1:
			titel += "  (bis zu %d)" % _max(kat)
		knopf_box.add_child(_ueberschrift(titel))
		var fluss := HFlowContainer.new()
		fluss.add_theme_constant_override("h_separation", 6)
		fluss.add_theme_constant_override("v_separation", 6)
		knopf_box.add_child(fluss)
		var gewaehlt = auswahl.get(kat, [])
		for t in Daten.teile.get(kat, []):
			var b := Button.new()
			b.text = t["name"]
			b.toggle_mode = true
			b.tooltip_text = "%s\nTags: %s" % [t.get("text", ""), ", ".join(t["tags"])]
			b.set_pressed_no_signal(t["id"] in gewaehlt if typeof(gewaehlt) == TYPE_ARRAY else t["id"] == gewaehlt)
			b.pressed.connect(_waehle.bind(kat, t["id"]))
			fluss.add_child(b)


func _werte(e: Dictionary) -> void:
	for c in werte_box.get_children():
		c.queue_free()
	for w in Daten.werte:
		var v: float = e["werte"][w]
		var zeile := HBoxContainer.new()
		var lbl := _label(str(w).capitalize(), 16, TEXT)
		lbl.custom_minimum_size.x = 120
		zeile.add_child(lbl)
		var spur := ColorRect.new()
		spur.color = Color("1f1616")
		spur.custom_minimum_size = Vector2(0, 14)
		spur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := ColorRect.new()
		fill.color = BLUT
		fill.anchor_bottom = 1.0
		fill.anchor_right = clampf(v / 25.0, 0.0, 1.0)
		spur.add_child(fill)
		zeile.add_child(spur)
		var zahl := _label(str(int(v)), 16, TEXT)
		zahl.custom_minimum_size.x = 36
		zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		zeile.add_child(zahl)
		werte_box.add_child(zeile)


func _synergien(e: Dictionary) -> void:
	for c in syn_box.get_children():
		c.queue_free()
	var tags := []
	for tag in e["tags"]:
		tags.append("%s ×%d" % [tag, e["tags"][tag]])
	syn_box.add_child(_label("Tags gezählt: " + ", ".join(tags), 14, MATT))
	if e["synergien"].is_empty():
		syn_box.add_child(_label("Keine aktiv. Kombiniere Teile mit gleichen Tags.", 15, MATT))
	for s in e["synergien"]:
		var bonus := []
		for w in s.get("bonus", {}):
			bonus.append("%+d %s" % [int(s["bonus"][w]), str(w).capitalize()])
		syn_box.add_child(_label("» %s   (%s)" % [s["name"], ", ".join(bonus)], 17, GLUT))
		syn_box.add_child(_label(s.get("text", ""), 15, TEXT))


# ---------- building blocks ----------

func _max(kat: String) -> int:
	return int(Daten.kategorien[kat].get("max", 1))


func _label(text: String, groesse: int, farbe: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return l


func _ueberschrift(text: String) -> Label:
	var l := _label(text, 20, TEXT)
	l.add_theme_font_override("font", titel_font)
	return l


func _knopf(text: String, aktion: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(aktion)
	return b


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("1a1212")
	normal.border_color = Color("3a2424")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := normal.duplicate()
	hover.border_color = Color("7a2a20")
	var gedrueckt := normal.duplicate()
	gedrueckt.bg_color = Color("3a1410")
	gedrueckt.border_color = GLUT
	gedrueckt.set_border_width_all(2)
	var fokus := normal.duplicate()
	fokus.draw_center = false
	fokus.border_color = GLUT
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", gedrueckt)
	t.set_stylebox("hover_pressed", "Button", gedrueckt)
	t.set_stylebox("focus", "Button", fokus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("ffd2a8"))
	t.set_color("font_hover_pressed_color", "Button", Color("ffd2a8"))
	var feld := normal.duplicate()
	feld.bg_color = Color("140e0e")
	t.set_stylebox("normal", "TextEdit", feld)
	t.set_stylebox("read_only", "TextEdit", feld)
	t.set_color("font_readonly_color", "TextEdit", TEXT)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "TooltipLabel", TEXT)
	var tip := normal.duplicate()
	t.set_stylebox("panel", "TooltipPanel", tip)
	return t

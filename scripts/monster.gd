extends Control
## Draws the creature from simple shapes. Coordinates are a 320 x 360 canvas, scaled to fit.
## Every "form" in teile.json needs a drawing here. New numbers = JSON only. New look = code here.

const FORMEN := {
	"koerper": ["kadaver", "kaefig", "glocke", "wurm"],
	"kopf": ["ziege", "augen", "kerze", "kiefer"],
	"arme": ["sense", "ranken", "ketten", "keine"],
	"beine": ["spinne", "masse", "stelzen", "galgen"],
	"mutationen": ["saeure", "dornen", "augen", "beulen", "maul", "motten"],
	"fluch": ["hunger", "namenlos", "asche", "spiegel"],
}

const O := Color("120b0b")       # outline
const FL := Color("8c4a43")      # flesh
const FLD := Color("5e2c29")     # dark flesh
const KN := Color("d8ccb0")      # bone
const ME := Color("8a6a35")      # bronze
const WA := Color("e8dcc0")      # wax
const KETTE := Color("7d7468")
const BLUT := Color("b01e1e")
const GLUT := Color("e2721b")
const AUGE := Color("e9dcc8")

var formen: Dictionary = {}       # kategorie -> form (mutationen: Array of forms)
var aura := Color(0, 0, 0, 0)
var _t := 0.0
var _tint := Color.WHITE
var _basis := Transform2D()


func zeige(neue_formen: Dictionary, neue_aura: Color) -> void:
	formen = neue_formen
	aura = neue_aura
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x / 320.0, size.y / 360.0)
	var atem := 1.0 + sin(_t * 1.6) * 0.012
	var off := (size - Vector2(320, 360) * s) / 2.0
	var basis := Transform2D(0.0, Vector2(s, s * atem), 0.0, off + Vector2(0, 360.0 * s * (1.0 - atem)))
	_basis = basis
	_tint = Color.WHITE
	_spiegeln(false)
	_aura()
	var fluch: String = formen.get("fluch", "")
	if fluch == "spiegel":
		_basis = basis * Transform2D(0.0, Vector2(22 + sin(_t) * 4, 6))
		_tint = Color(0.35, 0.05, 0.05, 0.45)
		_spiegeln(false)
		_kreatur()
		_basis = basis
	_tint = Color(0.75, 0.82, 0.95, 0.72) if fluch == "namenlos" else Color.WHITE
	_spiegeln(false)
	_kreatur()
	_tint = Color.WHITE
	if fluch == "asche":
		_glut()


func _kreatur() -> void:
	var muts: Array = formen.get("mutationen", [])
	var beine: String = formen.get("beine", "")
	if beine != "galgen":
		_flaeche(_ell(Vector2(160, 338), 80, 8), Color(0, 0, 0, 0.5), 0)
	_beine(beine)
	_koerper(formen.get("koerper", ""))
	_arme(formen.get("arme", ""))
	for m in muts:
		if m != "motten":
			_mutation(m)
	if formen.get("kopf", "") != "":
		_flaeche(_ell(Vector2(160, 146), 13, 14), FLD, 2)  # neck
	_kopf(formen.get("kopf", ""))
	if "motten" in muts:
		_motten()


# ---------- body parts ----------

func _koerper(f: String) -> void:
	match f:
		"kadaver":
			_flaeche(_ell(Vector2(160, 200), 70, 58), FL)
			_strich(_quad(Vector2(108, 230), Vector2(160, 205), Vector2(212, 230)), FLD, 4)
			_strich(PackedVector2Array([Vector2(126, 172), Vector2(146, 206)]), O, 2)
			for i in 4:
				var p := Vector2(126, 172).lerp(Vector2(146, 206), (i + 0.5) / 4.0)
				_strich(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(6, -3)]), O, 2)
		"kaefig":
			_flaeche(_ell(Vector2(160, 202), 46, 52), Color("1d1212"), 0)
			_knochen(PackedVector2Array([Vector2(160, 150), Vector2(160, 255)]), 8)
			for i in 5:
				var y := 162.0 + i * 20
				for sx in [-1.0, 1.0]:
					_knochen(_quad(Vector2(160, y), Vector2(160 + sx * 60, y + 4), Vector2(160 + sx * 52, y + 26)), 5)
			_knochen(_quad(Vector2(134, 254), Vector2(160, 272), Vector2(186, 254)), 8)
		"glocke":
			var p := _pfad([_quad(Vector2(112, 255), Vector2(112, 165), Vector2(160, 148)), _quad(Vector2(160, 148), Vector2(208, 165), Vector2(208, 255))])
			_flaeche(p, ME)
			_strich(_quad(Vector2(130, 180), Vector2(160, 166), Vector2(190, 180)), Color("c99a4b"), 3)
			_strich(PackedVector2Array([Vector2(160, 188), Vector2(160, 232)]), Color("4a3818"), 4)
			_strich(PackedVector2Array([Vector2(145, 202), Vector2(175, 202)]), Color("4a3818"), 4)
			var schwing := sin(_t * 2.2) * 8
			_kreis(Vector2(160 + schwing, 270), 9, Color("3a2a14"))
			_flaeche(PackedVector2Array([Vector2(100, 250), Vector2(220, 250), Vector2(220, 262), Vector2(100, 262)]), Color("6b5028"), 2)
		"wurm":
			var segs := [[245.0, 46.0, 20.0], [220.0, 50.0, 22.0], [193.0, 46.0, 21.0], [168.0, 38.0, 18.0]]
			for i in segs.size():
				var sg: Array = segs[i]
				var c := Vector2(160 + sin(_t * 2 + i) * 4, sg[0])
				_flaeche(_ell(c, sg[1], sg[2]), FL)
				_strich(_quad(c + Vector2(-sg[1] * 0.7, 0), c + Vector2(0, sg[2] * 0.8), c + Vector2(sg[1] * 0.7, 0)), FLD, 3)


func _kopf(f: String) -> void:
	match f:
		"ziege":
			for sp in [false, true]:
				_spiegeln(sp)
				_flaeche(_pfad([_kubik(Vector2(140, 100), Vector2(108, 66), Vector2(88, 96), Vector2(110, 122)), _kubik(Vector2(110, 122), Vector2(112, 100), Vector2(124, 94), Vector2(140, 110))]), KN)
			_spiegeln(false)
			_flaeche(_pfad([_quad(Vector2(138, 88), Vector2(160, 72), Vector2(182, 88)), _quad(Vector2(180, 130), Vector2(160, 152), Vector2(140, 130))]), KN)
			var gluehen := 0.6 + sin(_t * 3) * 0.4
			for x in [150.0, 170.0]:
				_flaeche(_ell(Vector2(x, 106), 6, 8), Color("1a0d0d"), 0)
				_kreis(Vector2(x, 107), 2.2, Color(BLUT, gluehen), 0)
			_strich(PackedVector2Array([Vector2(156, 124), Vector2(160, 130), Vector2(164, 124)]), O, 2)
		"augen":
			_kreis(Vector2(160, 110), 32, FLD, 3)
			var augen := [[160, 100, 11], [142, 112, 8], [178, 114, 9], [152, 128, 6], [170, 88, 6], [145, 94, 5], [174, 131, 5]]
			for i in augen.size():
				_auge(Vector2(augen[i][0], augen[i][1]), augen[i][2], i)
		"kerze":
			for x in [130.0, 190.0]:
				_flaeche(_rect(x - 7, 114, 14, 28), WA, 2)
				_flamme(Vector2(x, 112), 14)
			_flaeche(_rect(142, 88, 36, 54), WA, 3)
			_flaeche(_ell(Vector2(147, 96), 4, 10), Color("f6eedb"), 0)
			_flaeche(_ell(Vector2(170, 99), 3, 13), Color("f6eedb"), 0)
			for x in [152.0, 168.0]:
				_flaeche(_ell(Vector2(x, 114), 3, 6), Color("2a1a10"), 0)
			_strich(PackedVector2Array([Vector2(160, 88), Vector2(160, 80)]), O, 2)
			_flamme(Vector2(160, 82), 26)
		"kiefer":
			_flaeche(_ell(Vector2(160, 110), 26, 38), FL)
			var auf := 1.0 + sin(_t * 1.3) * 0.15
			_flaeche(_ell(Vector2(160, 110), 12 * auf, 30), Color("1a0808"), 0)
			for i in 6:
				var y := 86.0 + i * 9
				_flaeche(PackedVector2Array([Vector2(146, y), Vector2(156, y + 3), Vector2(146, y + 7)]), KN, 1)
				_flaeche(PackedVector2Array([Vector2(174, y), Vector2(164, y + 3), Vector2(174, y + 7)]), KN, 1)


func _arme(f: String) -> void:
	for sp in [false, true]:
		_spiegeln(sp)
		var w := sin(_t * 1.5 + (2.0 if sp else 0.0))
		match f:
			"sense":
				var hand := Vector2(72, 250 + w * 3)
				var arm := PackedVector2Array([Vector2(115, 172), Vector2(82, 212), hand])
				_strich(arm, O, 16)
				_strich(arm, FL, 12)
				_flaeche(_pfad([_quad(hand, hand + Vector2(-42, -20), hand + Vector2(-32, -80)), _quad(hand + Vector2(-32, -80), hand + Vector2(-17, -35), hand + Vector2(6, -6))]), KN, 2)
			"ranken":
				if not sp:
					_ranke(_kubik(Vector2(115, 175), Vector2(80, 170 + w * 8), Vector2(70, 210), Vector2(48, 200 + w * 6)), 9)
					_ranke(_kubik(Vector2(118, 198), Vector2(90, 220), Vector2(92, 250 + w * 8), Vector2(60, 262)), 8)
				else:
					_ranke(_kubik(Vector2(118, 185), Vector2(85, 160 + w * 8), Vector2(75, 130), Vector2(55, 135 + w * 6)), 9)
			"ketten":
				var ende := Vector2(62 + w * 4, 252)
				var bogen := _quad(Vector2(115, 175), Vector2(78, 228), ende, 9)
				for p in bogen:
					draw_arc(p, 5, 0, TAU, 12, _k(KETTE), 3, true)
				_strich(_pfad([_quad(ende, ende + Vector2(-4, 24), ende + Vector2(14, 22)), PackedVector2Array([ende + Vector2(18, 10)])]), Color("a09a90"), 4)
			"keine":
				_kreis(Vector2(114, 176), 9, FLD)
				_strich(PackedVector2Array([Vector2(109, 171), Vector2(119, 181)]), O, 2)
				_strich(PackedVector2Array([Vector2(119, 171), Vector2(109, 181)]), O, 2)
	_spiegeln(false)


func _beine(f: String) -> void:
	for sp in [false, true]:
		_spiegeln(sp)
		match f:
			"spinne":
				for i in 3:
					var a := Vector2(140, 235 + i * 8)
					var knie := Vector2(95 - i * 8, 200 + i * 22)
					var fuss := Vector2(80 - i * 12 + sin(_t * 3 + i + (1.5 if sp else 0.0)) * 4, 322 + i * 6)
					var bein := PackedVector2Array([a, knie, fuss])
					_strich(bein, O, 8)
					_strich(bein, Color("3a2424"), 5)
					_kreis(knie, 4, Color("2a1a1a"), 0)
			"stelzen":
				_knochen(PackedVector2Array([Vector2(146, 250), Vector2(132, 334)]), 10)
				_kreis(Vector2(132, 334), 7, KN)
			"galgen":
				var ende := Vector2(124, 150)
				for i in 12:
					draw_arc(Vector2(122, 0).lerp(ende, i / 11.0), 5, 0, TAU, 12, _k(KETTE), 3, true)
	_spiegeln(false)
	if f == "masse":
		_flaeche(_pfad([_quad(Vector2(95, 240), Vector2(80, 330), Vector2(70, 336)), _quad(Vector2(250, 336), Vector2(240, 330), Vector2(225, 240))]), FLD)
		for i in 3:
			_flaeche(_ell(Vector2(90 + i * 60, 342), 12, 3), Color(FLD, 0.6), 0)


func _mutation(f: String) -> void:
	match f:
		"saeure":
			_flaeche(_ell(Vector2(160, 338), 60, 6), Color(0.6, 0.82, 0.23, 0.45), 0)
			for i in 4:
				var x := 128.0 + i * 22
				var y := 245.0 + fmod(_t * 40.0 + i * 23.0, 90.0)
				_tropfen(Vector2(x, 238 + (i % 2) * 8))
				_tropfen(Vector2(x + 3, y))
		"dornen":
			for d in [[118, 162, -40], [132, 150, -20], [160, 146, 0], [188, 150, 20], [202, 162, 40], [110, 215, -80], [210, 215, 80]]:
				var tr := Transform2D(deg_to_rad(d[2]), Vector2(d[0], d[1]))
				_flaeche(PackedVector2Array([tr * Vector2(-6, 0), tr * Vector2(0, -26), tr * Vector2(6, 0)]), KN, 2)
		"augen":
			var augen := [[134, 200, 7], [184, 190, 6], [166, 232, 5]]
			for i in augen.size():
				_auge(Vector2(augen[i][0], augen[i][1]), augen[i][2], i + 10)
		"beulen":
			for b in [[128, 214, 9], [190, 204, 11], [150, 178, 7], [176, 240, 6]]:
				var p := Vector2(b[0], b[1])
				var r: float = b[2] * (1.0 + sin(_t * 2 + b[0]) * 0.06)
				draw_circle(p, r, _k(Color("c9b25a")))
				draw_arc(p, r, 0, TAU, 24, _k(Color("6b5a20")), 2, true)
				draw_circle(p + Vector2(-r, -r) * 0.3, r * 0.3, _k(Color(1, 1, 0.85, 0.6)))
		"maul":
			_flaeche(_ell(Vector2(160, 214), 22, 9 + sin(_t * 2) * 3), Color("1a0808"), 2)
			for i in 5:
				var x := 147.0 + i * 6
				_flaeche(PackedVector2Array([Vector2(x, 207), Vector2(x + 3, 213), Vector2(x + 6, 207)]), KN, 0)


func _motten() -> void:
	for i in 6:
		var a := _t * 0.8 + i * TAU / 6.0
		var p := Vector2(160, 115) + Vector2(cos(a) * 75, sin(a * 1.3) * 48)
		var flug := absf(sin(_t * 12 + i)) * 5 + 1
		_flaeche(_ell(p + Vector2(-4, 0), flug, 4), Color("cfc6b0"), 0)
		_flaeche(_ell(p + Vector2(4, 0), flug, 4), Color("cfc6b0"), 0)


func _aura() -> void:
	if aura.a <= 0.0:
		return
	var puls := 1.0 + sin(_t * 1.2) * 0.04
	for i in 9:
		draw_circle(Vector2(160, 195), (155 - i * 15) * puls, Color(aura, 0.06))


func _glut() -> void:
	for i in 16:
		var x := 50.0 + fmod(i * 37.0, 220.0) + sin(_t + i) * 6
		var y := 340.0 - fmod(_t * 28.0 + i * 53.0, 340.0)
		draw_circle(Vector2(x, y), 1.5 + (i % 3) * 0.7, Color(GLUT, clampf(y / 340.0, 0.0, 1.0)))


# ---------- small pieces ----------

func _auge(p: Vector2, r: float, i: int) -> void:
	_kreis(p, r, AUGE, 2)
	var blick := Vector2(sin(_t * 0.7 + i), cos(_t * 0.5 + i * 1.7)) * r * 0.25
	_kreis(p + blick, r * 0.45, BLUT, 0)
	_kreis(p + blick, r * 0.18, Color.BLACK, 0)


func _flamme(fuss: Vector2, h: float) -> void:
	var flacker := 1.0 + sin(_t * 9 + fuss.x) * 0.1
	var spitze := fuss + Vector2(sin(_t * 5 + fuss.x) * 2, -h * flacker)
	draw_circle(fuss + Vector2(0, -h * 0.4), h * 0.9, Color(GLUT, 0.12))
	_flaeche(_pfad([_quad(fuss, fuss + Vector2(-h * 0.4, -h * 0.4), spitze), _quad(spitze, fuss + Vector2(h * 0.4, -h * 0.4), fuss)]), Color("f4a63a"), 0)
	var innen := fuss + (spitze - fuss) * 0.55
	_flaeche(_pfad([_quad(fuss, fuss + Vector2(-h * 0.18, -h * 0.25), innen), _quad(innen, fuss + Vector2(h * 0.18, -h * 0.25), fuss)]), Color("fff0b0"), 0)


func _tropfen(p: Vector2) -> void:
	_flaeche(_pfad([_quad(p, p + Vector2(-6, 10), p + Vector2(0, 14)), _quad(p + Vector2(0, 14), p + Vector2(6, 10), p)]), Color("9bd13a"), 0)


func _knochen(p: PackedVector2Array, w: float) -> void:
	_strich(p, O, w + 3)
	_strich(p, KN, w)


func _ranke(p: PackedVector2Array, w: float) -> void:
	_strich(p, O, w + 4)
	_strich(p, FL, w)


# ---------- drawing helpers ----------

## Applies the base transform, optionally mirrored left <-> right around x = 160.
func _spiegeln(an: bool) -> void:
	var m := _basis
	if an:
		m = _basis * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(320, 0))
	draw_set_transform_matrix(m)


func _k(c: Color) -> Color:
	return Color(c.r * _tint.r, c.g * _tint.g, c.b * _tint.b, c.a * _tint.a)


func _flaeche(p: PackedVector2Array, farbe: Color, rand := 3.0) -> void:
	draw_colored_polygon(p, _k(farbe))
	if rand > 0.0:
		var q := p.duplicate()
		q.append(p[0])
		draw_polyline(q, _k(O), rand, true)


func _strich(p: PackedVector2Array, farbe: Color, w: float) -> void:
	draw_polyline(p, _k(farbe), w, true)


func _kreis(c: Vector2, r: float, farbe: Color, rand := 2.0) -> void:
	draw_circle(c, r, _k(farbe))
	if rand > 0.0:
		draw_arc(c, r, 0, TAU, 32, _k(O), rand, true)


func _ell(c: Vector2, rx: float, ry: float, n := 36) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _quad(a: Vector2, c: Vector2, b: Vector2, n := 14) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		p.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return p


func _kubik(a: Vector2, c1: Vector2, c2: Vector2, b: Vector2, n := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		p.append(a.bezier_interpolate(c1, c2, b, float(i) / n))
	return p


## Joins several point lists into one outline, dropping repeated corner points.
func _pfad(teile: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for t in teile:
		for v in t:
			if p.is_empty() or p[p.size() - 1].distance_to(v) > 0.01:
				p.append(v)
	if p.size() > 2 and p[0].distance_to(p[p.size() - 1]) < 0.01:
		p.remove_at(p.size() - 1)
	return p

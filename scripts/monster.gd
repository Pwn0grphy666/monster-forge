extends SubViewportContainer
## The stage: a dark crypt in 3D with the creature in a summoning circle.
## Every "form" in teile.json needs a builder here. New numbers = JSON only. New look = code here.
## Units: metres. y is up, the camera looks from +z. Ground is y = 0.

const FORMEN := {
	"koerper": ["kadaver", "kaefig", "glocke", "wurm"],
	"kopf": ["ziege", "augen", "kerze", "kiefer"],
	"arme": ["sense", "ranken", "ketten", "keine"],
	"beine": ["spinne", "masse", "stelzen", "galgen"],
	"mutationen": ["saeure", "dornen", "augen", "beulen", "maul", "motten"],
	"fluch": ["hunger", "namenlos", "asche", "spiegel"],
}

# Torso as an ellipsoid (centre, radii): mutations sit on its surface.
const LEIB := {
	"kadaver": [Vector3(0, 1.15, 0), Vector3(0.62, 0.55, 0.55)],
	"kaefig": [Vector3(0, 1.15, 0), Vector3(0.45, 0.55, 0.4)],
	"glocke": [Vector3(0, 1.1, 0), Vector3(0.55, 0.5, 0.55)],
	"wurm": [Vector3(0, 1.1, 0), Vector3(0.48, 0.6, 0.45)],
}
# How far the legs lift the body.
const HUB := {"spinne": 0.12, "masse": 0.0, "stelzen": 0.55, "galgen": 0.45}

const FLEISCH := Color("7a3a34")
const FLEISCH_D := Color("4a1f1c")
const KNOCHEN := Color("cbbd9e")
const HORN := Color("5a4c3c")
const BRONZE := Color("8a6a35")
const EISEN := Color("4a4644")
const CHITIN := Color("1c1517")
const WACHS := Color("e4d8bc")
const AUGWEISS := Color("e9dcc8")
const BLUT := Color("ff2a1a")
const GLUT := Color("ff8a2a")
const SAEURE := Color("8fe03a")

var formen: Dictionary = {}
var aura := Color(0, 0, 0, 0)

var _vp: SubViewport
var _kamera: Camera3D
var _kreatur: Node3D
var _kreis: Array[StandardMaterial3D] = []
var _rimlicht: OmniLight3D
var _fackeln: Array[OmniLight3D] = []
var _flammen: Array = []
var _statisch := 0
var _anim: Array[Callable] = []
var _t := 0.0
var _normal: NoiseTexture2D
var _tint := Color.WHITE
var _geist := false


func _ready() -> void:
	stretch = true
	stretch_shrink = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sh := ShaderMaterial.new()
	sh.shader = load("res://scripts/dunkel.gdshader")
	material = sh
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	_normal = NoiseTexture2D.new()
	_normal.width = 256
	_normal.height = 256
	_normal.seamless = true
	_normal.as_normal_map = true
	_normal.bump_strength = 4.0
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.04
	n.fractal_octaves = 3
	_normal.noise = n
	_gruft()
	_statisch = _flammen.size()
	_kreatur = Node3D.new()
	_vp.add_child(_kreatur)


func zeige(neue_formen: Dictionary, neue_aura: Color) -> void:
	formen = neue_formen
	aura = neue_aura
	if _kreatur == null:
		return
	for c in _kreatur.get_children():
		c.queue_free()
	_anim.clear()
	_flammen.resize(_statisch)
	var a := aura if aura.a > 0.0 else Color("8a1a12")
	_rimlicht.light_color = a
	for m in _kreis:
		m.emission = a
	var fluch: String = formen.get("fluch", "")
	if fluch == "spiegel":
		_tint = Color(0.5, 0.06, 0.06, 0.45)
		_geist = true
		var schatten := _baue(0.9)
		schatten.position = Vector3(0.75, 0, -0.7)
		_kreatur.add_child(schatten)
	_tint = Color(0.75, 0.85, 1.0, 1.0) if fluch == "namenlos" else Color.WHITE
	_geist = fluch == "namenlos"
	_kreatur.add_child(_baue(0.0))
	_tint = Color.WHITE
	_geist = false
	if fluch == "asche":
		_asche()


func _process(delta: float) -> void:
	_t += delta
	if _kamera:
		var w := sin(_t * 0.15) * 0.38
		_kamera.position = Vector3(sin(w) * 6.3, 2.0, cos(w) * 6.3)
		_kamera.look_at(Vector3(0, 1.45, 0))
	for i in _fackeln.size():
		_fackeln[i].light_energy = 2.2 + sin(_t * 11.0 + i * 3.0) * 0.25 + sin(_t * 23.0 + i) * 0.15
	for i in _flammen.size():
		var f = _flammen[i]
		if is_instance_valid(f):
			f.scale = Vector3(1, 1.0 + sin(_t * 13.0 + i * 1.7) * 0.18, 1)
	for f in _anim:
		f.call(_t)


# ---------- the crypt (built once) ----------

func _gruft() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("060405")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3a2620")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("140b0a")
	env.fog_density = 0.07
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	_kamera = Camera3D.new()
	_kamera.fov = 38
	_vp.add_child(_kamera)

	var boden := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	boden.mesh = pm
	var stein := _mat(Color("2a2220"), 0.95)
	stein.uv1_scale = Vector3(0.6, 0.6, 0.6)
	boden.material_override = stein
	_vp.add_child(boden)

	# Pillars in the back.
	for p in [Vector3(-3.2, 0, -3.0), Vector3(3.4, 0, -2.6), Vector3(-5.5, 0, -0.5), Vector3(5.8, 0, -0.2), Vector3(0.6, 0, -6.5)]:
		_zylinder(_vp, p, p + Vector3(0, 7, 0), 0.42, 0.38, _mat(Color("2e2624"), 0.9))
		_zylinder(_vp, p, p + Vector3(0, 0.35, 0), 0.6, 0.55, _mat(Color("251e1c"), 0.9))

	# Summoning circle on the floor.
	for r in [1.55, 1.25]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.025
		ring.outer_radius = r + 0.025
		ring.rings = 96
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.position.y = 0.01
		mi.scale = Vector3(1, 0.2, 1)
		var m := _leucht(Color("8a1a12"), 2.5)
		_kreis.append(m)
		mi.material_override = m
		_vp.add_child(mi)
	var stern := []
	for i in 5:
		var a := -PI / 2 + i * TAU / 5
		stern.append(Vector3(cos(a) * 1.25, 0.012, sin(a) * 1.25))
	for i in 5:
		var a: Vector3 = stern[i]
		var b: Vector3 = stern[(i + 2) % 5]
		var linie := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.005, a.distance_to(b))
		linie.mesh = bm
		var m := _leucht(Color("8a1a12"), 2.5)
		_kreis.append(m)
		linie.material_override = m
		_vp.add_child(linie)
		linie.look_at_from_position((a + b) / 2, b, Vector3.UP)

	# Candles around the circle.
	for i in 7:
		var a := i * TAU / 7 + 0.3
		var p := Vector3(cos(a) * 1.85, 0, sin(a) * 1.85)
		var h := 0.18 + fmod(i * 0.37, 0.25)
		_zylinder(_vp, p, p + Vector3(0, h, 0), 0.05, 0.045, _mat(WACHS, 0.5))
		_flamme(_vp, p + Vector3(0, h + 0.05, 0), 0.6)

	# Light: two torches, a coloured rim light behind, faint cold moonlight.
	for p in [Vector3(-2.6, 2.4, 1.2), Vector3(2.4, 1.9, 1.6)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color("ff8a3a")
		l.omni_range = 7.0
		l.omni_attenuation = 1.2
		l.shadow_enabled = true
		_vp.add_child(l)
		_fackeln.append(l)
		_flamme(_vp, p, 1.6)
	_rimlicht = OmniLight3D.new()
	_rimlicht.position = Vector3(0, 1.6, -1.3)
	_rimlicht.light_energy = 4.0
	_rimlicht.omni_range = 4.0
	_vp.add_child(_rimlicht)
	var mond := DirectionalLight3D.new()
	mond.light_color = Color("7088b0")
	mond.light_energy = 0.25
	mond.rotation_degrees = Vector3(-55, 160, 0)
	_vp.add_child(mond)


# ---------- the creature ----------

## Builds one complete creature. zv (Zeitversatz) delays its animation (used by the mirror curse).
func _baue(zv: float) -> Node3D:
	var wurzel := Node3D.new()
	var koerper: String = formen.get("koerper", "")
	var beine: String = formen.get("beine", "")
	var hub: float = HUB.get(beine, 0.0)
	var k := Node3D.new()
	k.position.y = hub
	wurzel.add_child(k)
	if beine == "galgen":
		_anim.append(func(t: float) -> void:
			k.rotation.z = sin((t - zv) * 0.7) * 0.06
			k.position.y = hub + sin((t - zv) * 1.1) * 0.03)
	else:
		_anim.append(func(t: float) -> void:
			k.scale = Vector3(1, 1.0 + sin((t - zv) * 1.6) * 0.015, 1))
	_beine(k, beine, hub, zv)
	_koerper(k, koerper, zv)
	_zylinder(k, Vector3(0, 1.55, 0), Vector3(0, 1.95, 0.03), 0.13, 0.11, _mat(FLEISCH_D))
	for sx in [-1.0, 1.0]:
		_arm(k, formen.get("arme", ""), sx, zv)
	var leib: Array = LEIB.get(koerper, LEIB["kadaver"])
	for m in formen.get("mutationen", []):
		_mutation(k, m, leib[0], leib[1], hub, zv)
	_kopf(k, formen.get("kopf", ""), Vector3(0, 2.08, 0.04), zv)
	return wurzel


func _koerper(k: Node3D, f: String, zv: float) -> void:
	match f:
		"kadaver":
			_kugel(k, Vector3(0, 1.15, 0), 1.0, _mat(FLEISCH, 0.55), Vector3(0.62, 0.55, 0.55))
			_kugel(k, Vector3(0.25, 1.35, 0.2), 1.0, _mat(FLEISCH_D, 0.6), Vector3(0.3, 0.25, 0.3))
			for i in 5:
				var p := Vector3(-0.32 + i * 0.07, 1.42 - i * 0.09, 0.47)
				_zylinder(k, p + Vector3(-0.06, -0.03, 0), p + Vector3(0.06, 0.03, 0.02), 0.012, 0.012, _mat(Color("1a1010")))
		"kaefig":
			_zylinder(k, Vector3(0, 0.55, -0.28), Vector3(0, 1.8, -0.22), 0.06, 0.05, _mat(KNOCHEN, 0.6))
			for i in 6:
				var y := 1.62 - i * 0.18
				var r := 0.42 - absf(i - 2.0) * 0.04
				var ring := _ring(k, Vector3(0, y, 0), r, 0.03, _mat(KNOCHEN, 0.6))
				ring.scale = Vector3(1, 1, 0.85)
				ring.rotation.x = 0.25
			_ring(k, Vector3(0, 0.6, -0.05), 0.3, 0.05, _mat(KNOCHEN, 0.6))
			var herz := _kugel(k, Vector3(0, 1.25, -0.05), 0.16, _leucht(BLUT, 3.0))
			var licht := _licht(k, Vector3(0, 1.25, 0.1), BLUT, 1.5, 1.6)
			_anim.append(func(t: float) -> void:
				var s := 1.0 + pow(maxf(0.0, sin((t - zv) * 4.5)), 8.0) * 0.35
				herz.scale = Vector3.ONE * s
				licht.light_energy = 1.0 + s * 0.8)
		"glocke":
			var m := _mat(BRONZE, 0.35, 0.85)
			_zylinder(k, Vector3(0, 0.6, 0), Vector3(0, 1.55, 0), 0.6, 0.3, m)
			_kugel(k, Vector3(0, 1.55, 0), 0.3, m, Vector3(1, 0.6, 1))
			_ring(k, Vector3(0, 0.62, 0), 0.62, 0.05, m)
			_ring(k, Vector3(0, 1.2, 0), 0.47, 0.025, _mat(Color("5a4320"), 0.4, 0.8))
			var kloeppel := Node3D.new()
			kloeppel.position = Vector3(0, 0.9, 0)
			k.add_child(kloeppel)
			_zylinder(kloeppel, Vector3.ZERO, Vector3(0, -0.4, 0), 0.03, 0.03, _mat(EISEN, 0.5, 0.7))
			_kugel(kloeppel, Vector3(0, -0.42, 0), 0.09, _mat(EISEN, 0.5, 0.7))
			_anim.append(func(t: float) -> void:
				kloeppel.rotation.z = sin((t - zv) * 2.2) * 0.35)
		"wurm":
			var segs := [[0.72, 0.48, 0.3], [1.02, 0.52, 0.3], [1.32, 0.46, 0.28], [1.6, 0.36, 0.24]]
			for i in segs.size():
				var s: Array = segs[i]
				var seg := _kugel(k, Vector3(0, s[0], 0), 1.0, _mat(FLEISCH, 0.45), Vector3(s[1], s[2], s[1] * 0.9))
				_ring(k, Vector3(0, s[0] - s[2] * 0.6, 0), s[1] * 0.82, 0.03, _mat(FLEISCH_D, 0.5)).scale = Vector3(1, 1, 0.9)
				var phase := i * 0.8
				_anim.append(func(t: float) -> void:
					seg.position.x = sin((t - zv) * 2.0 + phase) * 0.04)


func _kopf(k: Node3D, f: String, h: Vector3, zv: float) -> void:
	match f:
		"ziege":
			_kugel(k, h, 0.27, _mat(KNOCHEN, 0.55), Vector3(0.85, 1.0, 0.95))
			_kugel(k, h + Vector3(0, -0.16, 0.17), 0.14, _mat(KNOCHEN, 0.55), Vector3(0.8, 0.75, 1.35))
			for sx in [-1.0, 1.0]:
				_kugel(k, h + Vector3(sx * 0.1, 0.03, 0.2), 0.075, _mat(Color("0a0505")))
				_kugel(k, h + Vector3(sx * 0.1, 0.03, 0.25), 0.025, _leucht(BLUT, 6.0))
				var mitte := h + Vector3(sx * 0.22, 0.06, -0.06)
				for i in 28:
					var t := i / 27.0
					var a := PI * 0.5 - t * PI * 1.6
					var r := 0.24 * (1.0 - 0.45 * t)
					var p := mitte + Vector3(sx * cos(a) * r, sin(a) * r, -0.12 * t + 0.03)
					_kugel(k, p, 0.08 * (1.0 - 0.65 * t), _mat(HORN, 0.5))
			_licht(k, h + Vector3(0, 0, 0.45), BLUT, 0.6, 1.0)
		"augen":
			_kugel(k, h, 0.3, _mat(FLEISCH_D, 0.5))
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 10:
				var d := Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.8, 0.9), rng.randf_range(0.2, 1.0)).normalized()
				_auge(k, h + d * 0.27, d, rng.randf_range(0.05, 0.1), i, zv)
		"kerze":
			_zylinder(k, h + Vector3(0, -0.2, 0), h + Vector3(0, 0.25, 0), 0.16, 0.15, _mat(WACHS, 0.45))
			for i in 6:
				var a := i * TAU / 6 + 0.4
				_kugel(k, h + Vector3(cos(a) * 0.15, 0.2 - fmod(i * 0.13, 0.2), sin(a) * 0.15), 0.035, _mat(Color("f2e8d0"), 0.4), Vector3(1, 2.2, 1))
			for sx in [-1.0, 1.0]:
				_kugel(k, h + Vector3(sx * 0.06, 0.02, 0.14), 0.03, _mat(Color("1a0c06")), Vector3(1, 1.8, 1))
				var p := h + Vector3(sx * 0.27, -0.12, 0)
				_zylinder(k, p, p + Vector3(0, 0.22, 0), 0.06, 0.055, _mat(WACHS, 0.45))
				_flamme(k, p + Vector3(0, 0.28, 0), 0.6)
			_flamme(k, h + Vector3(0, 0.33, 0), 1.0)
			var licht := _licht(k, h + Vector3(0, 0.45, 0.1), GLUT, 2.0, 3.0)
			_anim.append(func(t: float) -> void:
				licht.light_energy = 1.8 + sin((t - zv) * 15.0) * 0.3)
		"kiefer":
			_kugel(k, h + Vector3(0, 0.02, 0), 0.26, _mat(FLEISCH, 0.5), Vector3(0.85, 1.35, 0.8))
			var schlitz := _kugel(k, h + Vector3(0, 0.02, 0.15), 0.26, _mat(Color("120404")), Vector3(0.25, 1.15, 0.3))
			for i in 7:
				var y := -0.24 + i * 0.08
				for sx in [-1.0, 1.0]:
					_zylinder(k, h + Vector3(sx * 0.1, y, 0.18), h + Vector3(sx * 0.02, y - 0.02, 0.21), 0.022, 0.0, _mat(KNOCHEN, 0.4))
			_anim.append(func(t: float) -> void:
				schlitz.scale.x = 0.25 * (1.0 + sin((t - zv) * 1.3) * 0.25))


func _arm(k: Node3D, f: String, sx: float, zv: float) -> void:
	var gelenk := Node3D.new()
	gelenk.position = Vector3(sx * 0.48, 1.5, 0)
	k.add_child(gelenk)
	var phase := 0.0 if sx < 0 else 2.0
	match f:
		"sense":
			var fl := _mat(FLEISCH, 0.5)
			var ell := Vector3(sx * 0.35, -0.45, 0.15)
			var hand := Vector3(sx * 0.45, -0.85, 0.3)
			_zylinder(gelenk, Vector3.ZERO, ell, 0.1, 0.08, fl)
			_kugel(gelenk, ell, 0.085, fl)
			_zylinder(gelenk, ell, hand, 0.08, 0.06, fl)
			var klinge := _mat(Color("c8c0b4"), 0.2, 0.75)
			var vor := hand
			for i in 10:
				var t := (i + 1) / 10.0
				var p := hand + Vector3(sx * 0.45 * sin(t * PI * 0.55), 1.0 * t, 0.12 * t)
				var seg := _zylinder(gelenk, vor, p, 0.09 * (1.0 - t * 0.85) + 0.01, 0.09 * (1.0 - t * 0.85), klinge)
				seg.scale.z = 0.18
				vor = p
			_anim.append(func(t: float) -> void:
				gelenk.rotation.z = sin((t - zv) * 1.4 + phase) * 0.08)
		"ranken":
			var anzahl := 2 if sx < 0 else 1
			for j in anzahl:
				var kugeln := []
				for i in 18:
					var r := 0.1 * (1.0 - i / 18.0) + 0.02
					kugeln.append(_kugel(gelenk, Vector3.ZERO, r, _mat(FLEISCH, 0.35)))
				var ph := phase + j * 2.4
				var hoch := 0.25 if j == 0 else -0.35
				_anim.append(func(t: float) -> void:
					var tt := t - zv
					for i in kugeln.size():
						var u := i / 17.0
						kugeln[i].position = Vector3(sx * (0.05 + 0.85 * u), hoch * u + 0.22 * sin(u * 3.0 + tt * 1.8 + ph) * u, 0.15 + 0.25 * sin(u * 4.0 + tt * 1.3 + ph) * u))
		"ketten":
			var eisen := _mat(EISEN, 0.45, 0.8)
			var ende := Vector3(sx * 0.32, -0.95, 0.3)
			for i in 11:
				var t := i / 10.0
				var p := Vector3.ZERO.lerp(ende, t) + Vector3(sx * 0.18 * sin(t * PI), 0, 0)
				var g := _ring(gelenk, p, 0.05, 0.014, eisen)
				g.rotation = Vector3(PI / 2, 0, (PI / 2 if i % 2 == 0 else 0.0))
			var haken := ende + Vector3(0, -0.06, 0)
			_zylinder(gelenk, haken, haken + Vector3(0, -0.2, 0), 0.025, 0.025, eisen)
			_zylinder(gelenk, haken + Vector3(0, -0.2, 0), haken + Vector3(sx * 0.1, -0.28, 0), 0.025, 0.025, eisen)
			_zylinder(gelenk, haken + Vector3(sx * 0.1, -0.28, 0), haken + Vector3(sx * 0.16, -0.12, 0), 0.025, 0.0, eisen)
			_anim.append(func(t: float) -> void:
				gelenk.rotation.z = sin((t - zv) * 1.2 + phase) * 0.12)
		"keine":
			_kugel(gelenk, Vector3(sx * 0.02, 0, 0), 0.13, _mat(FLEISCH_D, 0.5))
			for i in 3:
				var p := Vector3(sx * 0.05, 0.08 - i * 0.07, 0.11)
				_zylinder(gelenk, p + Vector3(-0.04, 0, 0), p + Vector3(0.04, 0, 0.01), 0.008, 0.008, _mat(Color("1a1010")))


func _beine(k: Node3D, f: String, hub: float, zv: float) -> void:
	match f:
		"spinne":
			var m := _mat(CHITIN, 0.2, 0.3)
			for sx in [-1.0, 1.0]:
				for i in 3:
					var z := 0.25 - i * 0.25
					var o := _zylinder(k, Vector3.ZERO, Vector3.UP, 0.05, 0.04, m)
					var u := _zylinder(k, Vector3.ZERO, Vector3.UP, 0.04, 0.01, m)
					var knie := _kugel(k, Vector3.ZERO, 0.055, m)
					var ph := i * 2.1 + (0.0 if sx < 0 else 1.0)
					_anim.append(func(t: float) -> void:
						var tt := t - zv
						var hl := Vector3(sx * 0.25, 0.75, z)
						var kn := Vector3(sx * 0.95, 1.1 + sin(tt * 6.0 + ph) * 0.05, z * 2.0)
						var fu := Vector3(sx * 1.25, -hub + maxf(0.0, sin(tt * 6.0 + ph)) * 0.08, z * 3.2)
						_setze(o, hl, kn)
						_setze(u, kn, fu)
						knie.position = kn)
		"masse":
			_kugel(k, Vector3(0, 0.38, 0), 1.0, _mat(FLEISCH_D, 0.12), Vector3(0.85, 0.45, 0.75))
			for i in 4:
				var a := i * 1.7
				_kugel(k, Vector3(cos(a) * 0.95, 0.02, sin(a) * 0.7), 0.15, _mat(FLEISCH_D, 0.1), Vector3(1.2, 0.15, 1))
		"stelzen":
			var m := _mat(KNOCHEN, 0.55)
			for sx in [-1.0, 1.0]:
				var a := Vector3(sx * 0.2, 0.65, 0)
				var kn := Vector3(sx * 0.3, 0.05, 0.12)
				var fu := Vector3(sx * 0.33, -hub + 0.05, 0.05)
				_zylinder(k, a, kn, 0.06, 0.05, m)
				_zylinder(k, kn, fu, 0.05, 0.04, m)
				_kugel(k, kn, 0.08, m)
				_kugel(k, fu, 0.07, m)
				_kugel(k, a, 0.08, m)
		"galgen":
			var eisen := _mat(EISEN, 0.45, 0.8)
			for sx in [-1.0, 1.0]:
				for i in 28:
					var g := _ring(k, Vector3(sx * 0.3, 1.7 + i * 0.12, 0), 0.05, 0.014, eisen)
					g.rotation = Vector3(0, PI / 2 if i % 2 == 0 else 0.0, PI / 2)


func _mutation(k: Node3D, f: String, c: Vector3, r: Vector3, hub: float, zv: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = f.hash()
	var punkt := func(d: Vector3) -> Vector3:
		return c + Vector3(d.x * r.x, d.y * r.y, d.z * r.z)
	match f:
		"saeure":
			var gift := _leucht(SAEURE, 2.5)
			var pfuetze := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.55
			cm.bottom_radius = 0.55
			cm.height = 0.01
			pfuetze.mesh = cm
			pfuetze.position = Vector3(0, -hub + 0.02, 0.1)
			pfuetze.material_override = _leucht(SAEURE.darkened(0.5), 1.2)
			k.add_child(pfuetze)
			_licht(k, Vector3(0, -hub + 0.3, 0.4), SAEURE, 1.2, 1.5)
			for i in 6:
				var d := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.9, -0.3), rng.randf_range(0.3, 1.0)).normalized()
				_kugel(k, punkt.call(d), 0.035, gift, Vector3(1, 1.6, 1))
				var tropfen := _kugel(k, Vector3.ZERO, 0.03, gift, Vector3(1, 1.8, 1))
				var start: Vector3 = punkt.call(d)
				var ph := rng.randf()
				_anim.append(func(t: float) -> void:
					var u := fmod((t - zv) * 0.8 + ph, 1.0)
					tropfen.position = start.lerp(Vector3(start.x, -hub + 0.02, start.z), u * u))
		"dornen":
			for i in 12:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1), rng.randf_range(-0.4, 1)).normalized()
				var p: Vector3 = punkt.call(d)
				_zylinder(k, p - d * 0.05, p + d * rng.randf_range(0.25, 0.45), 0.05, 0.0, _mat(KNOCHEN, 0.5))
		"augen":
			for i in 5:
				var d := Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.7), rng.randf_range(0.5, 1)).normalized()
				_auge(k, punkt.call(d) - d * 0.02, d, rng.randf_range(0.06, 0.1), i + 20, zv)
		"beulen":
			for i in 8:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.9), rng.randf_range(0, 1)).normalized()
				var b := _kugel(k, punkt.call(d), rng.randf_range(0.06, 0.13), _mat(Color("a8923a"), 0.15))
				var ph := rng.randf() * TAU
				_anim.append(func(t: float) -> void:
					b.scale = Vector3.ONE * (1.0 + sin((t - zv) * 2.0 + ph) * 0.08))
		"maul":
			var m: Vector3 = punkt.call(Vector3(0, -0.15, 1).normalized()) + Vector3(0, 0, 0.02)
			var loch := _kugel(k, m, 0.22, _mat(Color("120404")), Vector3(1, 0.35, 0.3))
			for i in 6:
				var x := -0.15 + i * 0.06
				_zylinder(k, m + Vector3(x, 0.08, 0.02), m + Vector3(x, 0.0, 0.06), 0.022, 0.0, _mat(KNOCHEN, 0.4))
				_zylinder(k, m + Vector3(x + 0.03, -0.08, 0.02), m + Vector3(x + 0.03, -0.01, 0.06), 0.02, 0.0, _mat(KNOCHEN, 0.4))
			_anim.append(func(t: float) -> void:
				loch.scale.y = 0.35 + sin((t - zv) * 2.0) * 0.1)
		"motten":
			var fl := _mat(Color("cfc6b0"), 0.8)
			fl.cull_mode = BaseMaterial3D.CULL_DISABLED
			fl.emission_enabled = true
			fl.emission = Color("cfc6b0")
			fl.emission_energy_multiplier = 0.25
			for i in 9:
				var motte := Node3D.new()
				k.add_child(motte)
				var fluegel := []
				for sx in [-1.0, 1.0]:
					var q := MeshInstance3D.new()
					var qm := QuadMesh.new()
					qm.size = Vector2(0.07, 0.05)
					q.mesh = qm
					q.material_override = fl
					q.position.x = sx * 0.035
					motte.add_child(q)
					fluegel.append(q)
				var ph := i * TAU / 9.0
				_anim.append(func(t: float) -> void:
					var tt := t - zv
					var a := tt * 0.7 + ph
					motte.position = Vector3(cos(a) * 0.9, 2.0 + sin(a * 1.7) * 0.4, sin(a) * 0.7)
					var flap := sin(tt * 25.0 + ph) * 0.9
					fluegel[0].rotation.y = flap
					fluegel[1].rotation.y = -flap)


func _auge(k: Node3D, p: Vector3, d: Vector3, r: float, i: int, zv: float) -> void:
	_kugel(k, p, r, _mat(AUGWEISS, 0.15))
	var pupille := _kugel(k, p + d * r * 0.8, r * 0.45, _leucht(BLUT, 2.5))
	_anim.append(func(t: float) -> void:
		var tt := t - zv
		var w := Vector3(sin(tt * 0.7 + i), cos(tt * 0.5 + i * 1.7), 0) * 0.25
		pupille.position = p + (d + w).normalized() * r * 0.8)


func _asche() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.6, 0.1, 1.2)
	p.direction = Vector3.UP
	p.spread = 25
	p.gravity = Vector3(0.1, 0.25, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.material = _leucht(GLUT, 6.0)
	p.mesh = sm
	_kreatur.add_child(p)


# ---------- building blocks ----------

func _mat(farbe: Color, rauh := 0.7, metall := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(farbe.r * _tint.r, farbe.g * _tint.g, farbe.b * _tint.b, _tint.a * (0.55 if _geist else 1.0))
	m.roughness = rauh
	m.metallic = metall
	m.normal_enabled = true
	m.normal_texture = _normal
	m.normal_scale = 0.7
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(2.5, 2.5, 2.5)
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	if _geist:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _leucht(farbe: Color, energie: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.emission_enabled = true
	m.emission = farbe
	m.emission_energy_multiplier = energie
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _kugel(eltern: Node, pos: Vector3, r: float, m: Material, skala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = skala
	eltern.add_child(mi)
	return mi


## A cylinder (or cone if r_b = 0) from point a to point b.
func _zylinder(eltern: Node, a: Vector3, b: Vector3, r_a: float, r_b: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r_a
	cm.top_radius = r_b
	cm.height = 1.0
	cm.radial_segments = 16
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	eltern.add_child(mi)
	_setze(mi, a, b)
	return mi


func _setze(mi: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var laenge := maxf(d.length(), 0.001)
	var dicke := mi.scale.z if mi.scale.z > 0.0 else 1.0
	mi.basis = Basis(Quaternion(Vector3.UP, d / laenge))
	mi.scale = Vector3(1, laenge, dicke)
	mi.position = (a + b) / 2.0


func _ring(eltern: Node, pos: Vector3, r: float, dicke: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - dicke
	tm.outer_radius = r + dicke
	tm.rings = 32
	tm.ring_segments = 8
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	eltern.add_child(mi)
	return mi


func _licht(eltern: Node, pos: Vector3, farbe: Color, energie: float, weite: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = weite
	eltern.add_child(l)
	return l


func _flamme(eltern: Node, pos: Vector3, groesse: float) -> void:
	var f := Node3D.new()
	f.position = pos
	eltern.add_child(f)
	_kugel(f, Vector3(0, 0.03 * groesse, 0), 0.03 * groesse, _leucht(GLUT, 5.0), Vector3(1, 2.2, 1))
	_kugel(f, Vector3(0, 0.02 * groesse, 0), 0.016 * groesse, _leucht(Color("fff0b0"), 8.0), Vector3(1, 2.0, 1))
	_flammen.append(f)

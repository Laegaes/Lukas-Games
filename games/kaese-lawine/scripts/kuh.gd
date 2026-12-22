class_name Kuh
extends MeshInstance3D
## Eine Kuh auf dem Hof. Bewegt wird sie im Shader (tier.gdshader), hier entsteht nur, was sie gerade tut und fühlt.

const NAH := 12.0              # näher dran: feines Modell
const WACH := 45.0             # weiter weg rechnet sie nicht, dann lebt sie allein im Shader

static var _stille := 0.0      # damit nie alle auf einmal muhen

var nr := 0
var rasse := 0
var zug := 0.0                 # Fortschritt des Handgriffs beim Melken, 0..1
var m: ShaderMaterial
var tut := "kauen"
var _t := 0.0
var _uhr := 0.0
var _klein := true
var _wach := false
var _kopf := Vector3.ZERO
var _tempo := Vector3.ZERO
var _blick := Vector2.ZERO
var _blickziel := Vector2.ZERO
var _druck := 0.0
var _drucktempo := 0.0
var _euter := 0.0
var _froh := 0.0
var _griffe := 0
var _kau := 1.0
var _muh := 0.0
var _zu := 0.0
var _lid := 2.0
var _hub := 0.0
var _ohr := Vector2.ZERO
var _wedel := 0.0
var _gesehen := false
var _schreck := 0.0
var _seite := 0.0
var herz := false              # will gerade ein Herz zeigen (Hofleben holt es ab)
var _herzt := 0.0
var _kuschel := 0.0            # wie lange der Spieler schon bei ihr steht
static var _rufer := Vector3.ZERO
static var _rufnr := 0
var _gehoert := 0
var _rng := RandomNumberGenerator.new()

func baue(i: int, r: int) -> void:
	nr = i
	rasse = r
	_rng.seed = i * 77 + 5
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	m = Tiere.stoff("kuh", "kuh_tier").duplicate()
	var werte := Tiere._sorte(r)
	werte.seed = float(i * 3 % 11)
	for k: String in werte: m.set_shader_parameter(k, werte[k])
	material_override = m
	_netz()
	_t = _rng.randf_range(1.0, 6.0)
	_uhr = _rng.randf() * 50.0

func _netz() -> void:
	lod_bias = 1.0 if _klein else 4.0          # von nah keine groben Fernstufen
	mesh = Tiere.kuh_netz("raum" if Maps.cur == 3 else Tiere.RASSEN[rasse % Tiere.RASSEN.size()][2], _klein)

## Ein Handgriff am Euter: kurz zusammengedrückt, dann federt sie nach
func gemolken(gold := false) -> void:
	_drucktempo += 9.0 if gold else 6.0
	_tempo += Vector3(-2.2, _rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5)) * (2.0 if gold else 1.0)
	_griffe += 1
	_ohr = Vector2(1, 1) if gold else Vector2(_rng.randf(), _rng.randf())
	if gold: _schreck = 0.7
	if _griffe >= 3: _froh = 3.5            # jetzt läuft es: Augen zu und genießen

func _neu() -> void:
	var d := _rng.randf()
	tut = "kauen" if d < 0.42 else "gucken" if d < 0.62 else "schnuppern" if d < 0.76 else "doesen" if d < 0.86 else "scharren" if d < 0.93 else "muhen"
	if tut == "muhen" and _stille > 0.0: tut = "schuetteln"
	_t = {"kauen": 5.0, "gucken": 3.0, "schnuppern": 3.2, "doesen": 5.0, "scharren": 1.8, "muhen": 1.5, "schuetteln": 0.9}[tut] * _rng.randf_range(0.8, 1.4)
	_seite = _rng.randf_range(-0.7, 0.7)

## held = Spieler in Weltkoordinaten. Rückgabe: true, wenn sie gerade zu muhen beginnt
func lebe(dt: float, held: Vector3, kamera: Vector3) -> bool:
	var weit := global_position.distance_to(kamera)
	if _klein != (weit > NAH + (2.0 if _klein else 4.0) - 2.0):
		_klein = not _klein
		_netz()
	if (weit < WACH) != _wach:
		_wach = weit < WACH
		m.set_shader_parameter("eigen", 1.0 if _wach else 0.0)
	if not _wach: return false
	_uhr += dt
	_t -= dt
	_stille -= dt / 14.0
	_froh -= dt
	_schreck -= dt
	var ruft := false
	if _t <= 0.0:
		_neu()
		ruft = tut == "muhen"
		if ruft:
			_stille = 11.0
			_rufer = global_position
			_rufnr += 1
			_gehoert = _rufnr
	if _gehoert != _rufnr:                       # eine andere hat gemuht: hinschauen
		_gehoert = _rufnr
		var z := global_transform.affine_inverse() * _rufer
		if z.length() < 9.0 and tut != "doesen":
			tut = "gucken"
			_t = _rng.randf_range(1.2, 2.2)
			_seite = clampf(atan2(z.x, z.z), -1.0, 1.0)
			_ohr = Vector2.ONE
	var ziel := Vector3(0.04 * sin(_uhr * 0.9), 0.18 * sin(_uhr * 0.5), 0.05 * sin(_uhr * 0.7))
	var kau := 0.0
	var muh := 0.0
	var zu := 0.0
	var hub := 0.0
	var wedel := 0.3 * sin(_uhr * 2.3) * (0.6 + 0.4 * sin(_uhr * 0.37))
	match tut:
		"kauen": kau = 1.0
		"gucken": ziel.y = _seite * 1.2
		"schnuppern":
			ziel.x = 0.55 + 0.07 * sin(_uhr * 9.0)
			ziel.y = _seite * 0.5
			kau = 1.0 if _t < 1.2 else 0.0
		"doesen":
			ziel.x = 0.28 + 0.05 * sin(_uhr * 1.6)
			zu = 1.0
		"scharren": hub = absf(sin(_uhr * 6.0))
		"schuetteln":
			ziel.z = 0.45 * sin(_uhr * 24.0)
			_ohr = Vector2.ONE * (0.5 + 0.5 * sin(_uhr * 24.0))
			zu = 1.0
		"muhen":
			var a := smoothstep(0.0, 0.25, 1.5 - _t) * smoothstep(0.0, 0.3, _t)
			muh = a
			ziel.x = -0.42 * a
	# Spieler in der Nähe: Ohren hoch, hinschauen
	var h := global_transform.affine_inverse() * held
	var d := Vector2(h.x, h.z).length()
	var dreh := atan2(h.x, h.z)
	if d < 6.0 and absf(dreh) < 2.3 and tut != "muhen":
		if not _gesehen:
			_gesehen = true
			_ohr = Vector2.ONE
			_schreck = 0.5
			_tempo.x -= 2.0
		ziel = Vector3(clampf((2.0 - h.y - 1.0) / maxf(d, 1.2), -0.3, 0.35), clampf(dreh, -1.05, 1.05), 0.14 * sin(_uhr * 0.8))
		_blickziel = Vector2(clampf(dreh - _kopf.y, -0.5, 0.5), 0.05)
		zu = 0.0
		kau = 1.0 if fmod(_uhr, 5.0) > 1.6 else 0.0
		_kuschel = _kuschel + dt if d < 2.7 else 0.0
		if d < 2.7: wedel *= 2.2                 # sie mag dich
		if _kuschel > 2.2 and nr > 0:            # bleibst du stehen, schmiegt sie sich an
			_froh = 2.2
			_kuschel = -5.0
	else:
		_kuschel = 0.0
		if d > 9.0: _gesehen = false
		if _rng.randf() < dt * 0.6: _blickziel = Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.2, 0.2))
	if zug > 0.0:
		ziel += Vector3(-0.12 * sin(zug * PI), 0.0, 0.1 * sin(zug * PI))
		if _griffe > 2: kau = 1.0
	else: _griffe = maxi(_griffe - 1, 0) if _rng.randf() < dt * 0.4 else _griffe
	if _froh > 0.0:                              # genießt
		zu = 1.0
		ziel.x = -0.22
		ziel.z = 0.16 * sin(_uhr * 3.0)
		wedel = 0.75 * sin(_uhr * 6.5)
		_herzt -= dt
		if _herzt <= 0.0:
			_herzt = 0.75
			herz = true
	# Federn statt Überblenden: Kopf schwingt nach
	_tempo += ((ziel - _kopf) * 46.0 - _tempo * 8.5) * dt
	_kopf += _tempo * dt
	_drucktempo += (-_druck * 260.0 - _drucktempo * 11.0) * dt
	_druck = clampf(_druck + _drucktempo * dt, -0.7, 1.2)
	_euter = lerpf(_euter, sin(zug * PI), minf(dt * 18.0, 1.0))
	_lid -= dt
	if _lid < -0.14: _lid = _rng.randf_range(1.5, 5.0) if _rng.randf() > 0.25 else 0.12
	if _lid < 0.0: zu = 1.0
	if _schreck > 0.0: zu = -0.12
	_zu = lerpf(_zu, zu, minf(dt * (26.0 if zu < 0.5 or _lid < 0.0 else 7.0), 1.0))
	_kau = lerpf(_kau, kau, minf(dt * 5.0, 1.0))
	_muh = lerpf(_muh, muh, minf(dt * 12.0, 1.0))
	_hub = lerpf(_hub, hub, minf(dt * 14.0, 1.0))
	_wedel = lerpf(_wedel, wedel, minf(dt * 6.0, 1.0))
	_ohr = _ohr.move_toward(Vector2.ZERO, dt * 2.2)
	if _rng.randf() < dt * 0.25: _ohr[_rng.randi() % 2] = 1.0
	_blick = _blick.lerp(_blickziel, minf(dt * 11.0, 1.0))
	m.set_shader_parameter("kopf", _kopf)
	m.set_shader_parameter("kau", _kau)
	m.set_shader_parameter("muh", _muh)
	m.set_shader_parameter("druck", _druck)
	m.set_shader_parameter("euter", _euter)
	m.set_shader_parameter("zu", _zu)
	m.set_shader_parameter("wedel", _wedel)
	m.set_shader_parameter("ohr", _ohr)
	m.set_shader_parameter("blick", _blick)
	m.set_shader_parameter("hub", _hub)
	return ruft

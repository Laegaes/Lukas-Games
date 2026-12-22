class_name Sfx
extends Node
## Alle Geräusche und die Musik. Die Dateien erzeugt tools/make_audio.py selbst und bringt sie auf gleiche Lautheit.

## Name -> Anzahl der Varianten (name1.wav, name2.wav ...). 0 = nur name.wav. Bei jedem Abspielen kommt eine andere.
const SOUNDS := {"thud": 0, "smash": 0, "coin": 0, "gate": 0, "moo": 3, "cash": 0, "buy": 0, "whoosh": 0, "milch": 4, "blubb": 3, "jodel": 0, "schrei": 0, "aua": 0,
	"juhu": 0, "quak": 0, "ufo": 0, "pups": 0, "fieps": 0, "klopf": 0, "rakete": 0, "fanfare": 0, "schnarch": 0, "geheim": 0,
	"hammer": 3, "saege": 0, "fertig": 0, "etappe": 0, "robo": 3, "glocke": 3, "schritt": 3, "nein": 0}
const PURE := ["fanfare", "fertig", "etappe", "geheim", "buy"]       # Melodien nicht verstimmen
## Musik auf der Alm: [Datei, ab dieser Größe voll zu hören]. Alle Schichten laufen gleichzeitig, nur die Lautstärke ändert sich.
const LAYERS := [["musik_alm", 0.0], ["alm_akkord", 0.15], ["alm_melodie", 0.35], ["alm_schlag", 0.6], ["alm_blech", 0.85]]
const FADE := 0.12            # so weit vor der Schwelle beginnt das Einblenden
const MUSIC_DB := -11.0
const OFF := -80.0
const SCALE := [0, 2, 4, 7, 9]

var muted := false
var size := 0.0               # Größe des Imperiums, 0..1: mehr Schichten, volleres Orchester
var music_pitch := 1.0
var roll: AudioStreamPlayer
var wind: AudioStreamPlayer
var _s := {}                  # Name -> Varianten
var _last := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _tracks := {}             # Stück -> Array von [Spieler, Schwelle]
var _music := {}              # Stück -> Hauptstimme
var _track := ""
var _t := 0.0
var _combo := -1              # Kaufserie
var _combo_t := -9.0
var _later: Array = []        # [Zeitpunkt, Name, db, pitch]
var _build_at := -1.0
var _robo_in := 3.0
var _bell_in := 2.0

func _ready() -> void:
	for b in ["Musik", "Effekte"]:      # gleiche Namen wie in den Einstellungen
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for id: String in SOUNDS:
		var l: Array = []
		if SOUNDS[id] == 0: l.append(load("res://audio/%s.wav" % id))
		for i in SOUNDS[id]: l.append(load("res://audio/%s%d.wav" % [id, i + 1]))
		_s[id] = l
	_tracks.alm = LAYERS.map(func(l): return [_loop(l[0]), l[1]])
	_tracks.fahrt = [[_loop("musik_fahrt"), 0.0]]
	for id: String in _tracks: _music[id] = _tracks[id][0][0]
	for i in 14: _pool.append(_player())
	roll = _loop("rollen", "Effekte")
	wind = _loop("wind", "Effekte")

func _player(to := "Effekte") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = to
	add_child(p)
	return p

func _loop(file: String, to := "Musik") -> AudioStreamPlayer:
	var p := _player(to)
	p.stream = load("res://audio/%s.wav" % file)
	p.volume_db = OFF
	return p

func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if muted or not _s.has(id):
		return
	if id == "buy": pitch *= _series()
	var l: Array = _s[id]
	var n := randi() % l.size()
	if l.size() > 1 and n == _last.get(id, -1): n = (n + 1) % l.size()
	_last[id] = n
	var p := _pool[_i]
	for k in _pool.size():            # lieber einen freien Spieler nehmen als einen abwürgen
		if not _pool[(_i + k) % _pool.size()].playing:
			p = _pool[(_i + k) % _pool.size()]
			break
	_i = (_i + 1) % _pool.size()
	p.stream = l[n]
	p.volume_db = db - 6.0
	p.pitch_scale = pitch * (1.0 if id in PURE else randf_range(0.94, 1.06))
	p.play()

func later(wait: float, id: String, db := 0.0, pitch := 1.0) -> void:
	if not muted: _later.append([_t + wait, id, db, pitch])

## Kaufserie: Jeder schnelle Kauf klingt einen Ton höher (Pentatonik, höchstens zwei Oktaven).
func _series() -> float:
	_combo = mini(_combo + 1, 10) if _t - _combo_t < 1.3 else 0
	_combo_t = _t
	return pow(2.0, (SCALE[_combo % 5] + 12 * (_combo / 5)) / 12.0)

## Baustelle: hämmert, sobald eine Kaufserie vorbei ist, dann ist es fertig.
func build() -> void:
	_build_at = _t + 0.55

func music(id: String) -> void:
	if muted or _track == id:
		return
	_track = id
	if id != "":
		for l in _tracks[id]: l[0].play()       # alle im selben Bild, damit die Schichten zusammenbleiben

## Lautstärke einer Schicht in dB, abhängig von size
func layer_db(from: float) -> float:
	var v := clampf((size - from + FADE) / FADE, 0.0, 1.0) if from > 0.0 else 1.0
	return OFF if v <= 0.0 else MUSIC_DB + linear_to_db(v)

func _process(dt: float) -> void:
	_t += dt
	for id: String in _tracks:
		for l in _tracks[id]:
			var m: AudioStreamPlayer = l[0]
			var want := layer_db(l[1]) if id == _track else OFF
			m.volume_db = move_toward(m.volume_db, want, dt * (90.0 if want > m.volume_db else 60.0))
			m.pitch_scale = lerpf(m.pitch_scale, music_pitch, minf(dt * 4.0, 1.0))
			if id != _track and m.playing and _tracks[id].all(func(x): return x[0].volume_db <= OFF + 1.0):
				for x in _tracks[id]: x[0].stop()
	if _build_at > 0.0 and _t >= _build_at:
		_build_at = -1.0
		later(0.0, "saege", -3.0)
		for i in 3: later(0.55 + 0.17 * i, "hammer", -4.0, 1.0 + 0.06 * i)
		later(1.15, "fertig", -1.0)
	for e in _later.duplicate():
		if _t >= e[0]:
			_later.erase(e)
			play(e[1], e[2], e[3])

## Leben auf der Alm: Kuhglocken und Melkroboter, je mehr davon, desto öfter
func life(dt: float, cows: int, robots: int) -> void:
	_bell_in -= dt
	if _bell_in <= 0.0:
		_bell_in = randf_range(2.5, 6.0) / (1.0 + minf(cows, 14) * 0.08)
		play("glocke", randf_range(-14.0, -8.0))
	if robots > 0:
		_robo_in -= dt
		if _robo_in <= 0.0:
			_robo_in = randf_range(4.0, 8.0) / (1.0 + minf(robots, 10) * 0.12)
			play("robo", randf_range(-10.0, -6.0))

func _hum(p: AudioStreamPlayer, db: float, pitch: float) -> void:
	p.volume_db = lerpf(p.volume_db, db, 0.25)       # weich, sonst knackst es beim Hüpfen
	p.pitch_scale = pitch
	if db <= -60.0 and p.volume_db < -55.0:
		if p.playing: p.stop()
	elif not p.playing: p.play()

func set_roll(speed: float, size_: float) -> void:
	if not muted: _hum(roll, -60.0 if speed < 1.0 else lerpf(-24.0, -9.0, clampf(speed / 40.0, 0, 1)), clampf(0.5 + speed / 35.0 - size_ * 0.08, 0.3, 2.0))

## Fahrtwind: unter 6 m/s still, danach lauter und heller (auch in der Luft)
func set_wind(speed: float) -> void:
	if not muted: _hum(wind, -60.0 if speed < 6.0 else lerpf(-30.0, -9.0, clampf((speed - 6.0) / 40.0, 0, 1)), clampf(0.7 + speed / 70.0, 0.7, 1.6))

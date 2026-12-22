class_name Sfx
extends Node
## Kurze, im Code erzeugte Platzhalter-Geräusche.

const RATE := 22050
var muted := false
var roll: AudioStreamPlayer
var _s := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _music := {}
var _track := ""
var music_pitch := 1.0

func _ready() -> void:
	_s.thud = _gen(0.28, func(t, n): return (sin(TAU * (70.0 - 90.0 * t) * t) * 0.9 + n * 0.25) * exp(-t * 14.0))
	_s.smash = _gen(0.3, func(t, n): return (n * 0.7 + sin(TAU * 170.0 * t) * 0.3) * exp(-t * 15.0))
	_s.coin = _gen(0.22, func(t, _n): return sin(TAU * (990.0 if t < 0.06 else 1320.0) * t) * 0.4 * exp(-t * 11.0))
	_s.gate = _gen(0.5, func(t, _n): return (sin(TAU * 660.0 * t) + sin(TAU * 880.0 * t) + sin(TAU * 1100.0 * t)) * 0.2 * exp(-t * 6.0))
	_s.moo = _gen(0.7, func(t, _n): return tanh(sin(TAU * (150.0 * t - 45.0 * t * t)) * 3.0) * 0.4 * sin(PI * t / 0.7))
	_s.cash = _gen(0.55, func(t, n): return (sin(TAU * 1500.0 * t) * 0.3 + sin(TAU * 2010.0 * t) * 0.3 + n * 0.3 * exp(-t * 40.0)) * exp(-t * 7.0))
	_s.buy = _gen(0.2, func(t, _n): return sin(TAU * (440.0 + 1600.0 * t) * t) * 0.4 * exp(-t * 9.0))
	_s.whoosh = _gen(0.4, func(t, n): return n * 0.45 * sin(PI * t / 0.4))
	_s.milch = _gen(0.16, func(t, n): return n * 1.6 * sin(PI * t / 0.16) * (0.6 + 0.4 * sin(TAU * 60.0 * t)), 0.9)
	_s.blubb = _gen(0.22, func(t, _n): return sin(TAU * (180.0 + 900.0 * t) * t) * 0.5 * exp(-t * 12.0))
	for id in ["jodel", "schrei", "aua", "juhu", "quak", "ufo", "pups", "fieps", "klopf", "rakete", "fanfare", "schnarch", "geheim"]:
		_s[id] = load("res://audio/%s.wav" % id)
	for id in ["alm", "fahrt"]:
		var m := AudioStreamPlayer.new()
		m.stream = load("res://audio/musik_%s.wav" % id)
		m.volume_db = -80.0
		add_child(m)
		_music[id] = m
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	var st := _gen(1.0, func(t, n): return n * 1.5 * (0.7 + 0.3 * sin(TAU * 8.0 * t)), 0.06)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = RATE
	roll = AudioStreamPlayer.new()
	roll.stream = st
	roll.volume_db = -60.0
	add_child(roll)

func _gen(length: float, f: Callable, lowpass := 0.5) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var data := PackedByteArray()
	var count := int(length * RATE)
	data.resize(count * 2)
	var n := 0.0
	for i in count:
		n = lerpf(n, rng.randf_range(-1, 1), lowpass)
		data.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE, n), -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func play(id: String, db := 0.0, pitch := 1.0) -> void:
	if muted:
		return
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _s[id]
	p.volume_db = db - 6.0
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()

func music(id: String) -> void:
	if muted or _track == id:
		return
	_track = id
	if id != "":
		_music[id].play()

func _process(dt: float) -> void:
	for id: String in _music:
		var m: AudioStreamPlayer = _music[id]
		m.volume_db = move_toward(m.volume_db, -15.0 if id == _track else -80.0, dt * (90.0 if id == _track else 60.0))
		m.pitch_scale = lerpf(m.pitch_scale, music_pitch, minf(dt * 4.0, 1.0))
		if m.playing and id != _track and m.volume_db <= -79.0:
			m.stop()

func set_roll(speed: float, size: float) -> void:
	if muted:
		return
	if not roll.playing:
		roll.play()
	roll.volume_db = -60.0 if speed < 1.0 else lerpf(-28.0, -8.0, clampf(speed / 40.0, 0, 1))
	roll.pitch_scale = clampf(0.5 + speed / 35.0 - size * 0.08, 0.3, 2.0)

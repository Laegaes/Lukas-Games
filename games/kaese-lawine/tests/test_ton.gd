# godot --headless --fixed-fps 60 --path . --script res://tests/test_ton.gd
# Prüft Geräusche (alle da, Varianten, Kaufserie), Musikschichten, Baustelle und das Speichern während der Fahrt.
extends SceneTree

var failed := 0

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Test abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func last_player(s: Sfx) -> AudioStreamPlayer: return s._pool[posmod(s._i - 1, s._pool.size())]

func run() -> bool:
	var s := Sfx.new()
	root.add_child(s)
	await wait(2)
	ok(s._s.values().all(func(l): return l.size() > 0 and l.all(func(w): return w is AudioStreamWAV and w.get_length() > 0.05)), "%d Geräusche geladen" % s._s.size())
	# Jeder Name, den der Code abspielt, muss es geben
	var rx := RegEx.create_from_string("(?:sfx\\.play|sfx\\.later|sound\\.emit)\\((?:[0-9.]+, )?\"([a-z]+)\"")
	var lost := []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for m in rx.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				if not s._s.has(m.get_string(1)): lost.append(m.get_string(1))
	ok(lost.is_empty(), "kein Aufruf ohne Datei %s" % [lost])
	s.play("gibtsnicht")
	var same := 0
	var prev = null
	for i in 40:
		s.play("milch")
		if s._last.milch == prev: same += 1
		prev = s._last.milch
	ok(same == 0, "Melken klingt nie zweimal hintereinander gleich")
	var pitches := []
	for i in 14:
		s.play("buy")
		pitches.append(s._pool.map(func(p): return p.pitch_scale if p.stream == s._s.buy[0] else 0.0).max())
		await wait(6)
	ok(pitches[0] == 1.0 and pitches[5] == 2.0 and pitches[13] == 4.0, "Kaufserie steigt: %s" % [pitches.map(func(x): return snappedf(x, 0.01))])
	await wait(90)
	ok(s._series() == 1.0, "nach einer Pause fängt die Serie unten an")
	s.build()
	await wait(20)
	ok(s._later.is_empty(), "Baustelle wartet auf das Ende der Kaufserie")
	await wait(20)
	ok(s._later.size() == 4, "Hammer und Fanfare sind geplant")
	await wait(80)
	ok(s._later.is_empty(), "Baustelle fertig")
	ok(Net.stamp("") == -1.0 and Net.stamp("kaputt{") == -1.0 and Net.stamp("[1]") == -1.0 and Net.stamp('{"farm":{"stamp":12}}') == 12.0, "zweite Kopie: Alter lesbar, Kaputtes zählt nicht")
	# Schichten
	ok(s.wind.bus == &"Effekte" and s._pool[0].bus == &"Effekte" and s._tracks.alm.all(func(l): return l[0].bus == &"Musik"), "Busse Musik und Effekte")
	s.music("alm")
	var full := []
	for v in [0.0, 0.2, 0.4, 0.7, 1.0]:
		s.size = v
		await wait(90)
		full.append(s._tracks.alm.filter(func(l): return l[0].volume_db > Sfx.MUSIC_DB - 0.5).size())
	ok(full == [1, 2, 3, 4, 5], "Musik wird voller: %s Schichten" % [full])
	var len0: float = s._tracks.alm[0][0].stream.get_length()
	ok(s._tracks.alm.all(func(l): return l[0].playing and l[0].stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and is_equal_approx(l[0].stream.get_length(), len0)), "Schichten laufen gemeinsam, gleich lang, in Schleife")
	s.music("fahrt")
	await wait(120)
	ok(s._tracks.alm.all(func(l): return not l[0].playing) and s._tracks.fahrt[0][0].playing, "auf der Fahrt nur die Fahrtmusik")
	for i in 60: s.set_wind(40.0); s.set_roll(40.0, 1.0)
	var loud_: float = s.wind.volume_db
	for i in 60: s.set_wind(10.0)
	ok(s.wind.playing and s.roll.playing and loud_ > s.wind.volume_db + 10.0, "Wind wächst mit dem Tempo")
	for i in 60: s.set_wind(0.0); s.set_roll(0.0, 1.0)
	ok(not s.wind.playing and not s.roll.playing, "im Stand ist Ruhe")
	s.free()

	# Fahrt: Speichern verliert keine Ladung, Bergwechsel wartet
	Farm.reset()
	Farm.stock = 5.0
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(5)
	ok(g.empire() >= 0.0 and g.empire() < 0.2, "kleines Imperium, leise Kapelle")
	g.start_round()
	ok(g.cargo == 5.0 and Farm.stock == 0.0, "Ladung unterwegs")
	g.save_now()
	ok(Farm.stock == 0.0 and g.cargo == 5.0, "Speichern verändert die Fahrt nicht")
	g.party.map_asked.emit(1)
	ok(Maps.cur == 0 and g._map_next == 1, "Bergwechsel wartet das Ende der Fahrt ab")
	g.queue_free()
	return true

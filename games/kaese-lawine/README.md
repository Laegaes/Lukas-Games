# Käse-Lawine (Prototyp)

Mit einer selbst eingekleideten Figur auf Käselaiben den Berg hinunterreiten, alles plattwalzen, im Tal verkaufen, aufrüsten. Eine Runde dauert 5 Minuten.
Jede Kalenderwoche gibt es einen neuen Berg, der für alle gleich ist. Ziel des Prototyps: siehe `BRIEF.md`.

**Zu Fuß:** WASD laufen, Umschalt rennen, Leertaste springen, C Bauchrutscher, E benutzen, K Kleiderschrank, R zurück zur Hütte, Maus ziehen = umsehen.

**Auf dem Käse:** Leertaste halten/loslassen = anschieben, A/D oder Pfeile = lenken, Leertaste = hüpfen, 1–6 = aufrüsten, F3 = Messwerte.
Am Handy (Querformat): links/rechts drücken, Knopf zum Hüpfen.

**Engine:** Godot 4.8. Kleidung und Figuren stehen in `scripts/looks.gd`, Geheimnisse in `scripts/secrets.gd` und `scripts/profile.gd` (Achtung, Spoiler). Alle Balance-Zahlen stehen in `scripts/economy.gd`, das Rollgefühl in `scripts/cheese.gd`.

```bash
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . --script res://tests/test_runner.gd   # Bot spielt eine ganze Runde
godot --headless --fixed-fps 60 --path . --script res://tests/test_welt.gd     # Figuren, Schrank, Speichern, Geheimnisse
python3 tools/make_audio.py                                                   # Musik und Stimmen neu erzeugen
python3 tools/build_single.py                                                  # -> dist/kaese-lawine.html
```

**Fehlt absichtlich:** Koop, Online-Rangliste (nur eine Dorf-Rangliste mit erfundenen Gegnern), fertige Grafik, aufgenommene Sounds.

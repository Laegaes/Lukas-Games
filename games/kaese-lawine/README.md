# Käse-Lawine (Prototyp)

Käselaibe den Berg hinunterrollen, alles plattwalzen, im Tal verkaufen, aufrüsten. Eine Runde dauert 5 Minuten.
Jede Kalenderwoche gibt es einen neuen Berg, der für alle gleich ist. Ziel des Prototyps: siehe `BRIEF.md`.

**Steuerung:** Leertaste halten/loslassen = anschieben, A/D oder Pfeile = lenken, Leertaste = hüpfen, 1–6 = aufrüsten, F3 = Messwerte.
Am Handy (Querformat): links/rechts drücken, Knopf zum Hüpfen.

**Engine:** Godot 4.8. Alle Balance-Zahlen stehen in `scripts/economy.gd`, das Rollgefühl in `scripts/cheese.gd`.

```bash
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . --script res://tests/test_runner.gd   # Bot spielt eine ganze Runde
python3 tools/build_single.py                                                  # -> dist/kaese-lawine.html
```

**Fehlt absichtlich:** Koop, Online-Rangliste (nur lokale Bestenliste), fertige Grafik, echte Sounds, Musik.

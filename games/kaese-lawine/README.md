# Käse-Lawine (Prototyp)

Mit einer selbst eingekleideten Figur auf Käselaiben den Berg hinunterreiten, alles plattwalzen, im Tal verkaufen, aufrüsten. Eine Runde dauert 5 Minuten.
Jede Kalenderwoche gibt es einen neuen Berg, der für alle gleich ist. Ziel des Prototyps: siehe `BRIEF.md`.

**Zu Fuß:** WASD laufen, Umschalt rennen, Leertaste springen, C Bauchrutscher, E benutzen, B Shop, K Kleiderschrank, J Erfolge, ESC Einstellungen, R zurück zur Hütte, Maus ziehen = umsehen.

**Extras:** F Freunde, T jodeln. Am Käsomaten Shiny-Käse gegen Skins tauschen, an der Bergkarte den Berg wählen. Nach dem Verkauf E für Roulette.

**Auf dem Käse:** Leertaste (oder LOS!) im grünen Bereich = anschieben, A/D oder Pfeile = lenken, Leertaste = hüpfen, E = loslassen, F3 = Messwerte.
Am Handy (Querformat): links/rechts drücken, Knopf zum Hüpfen.

**Engine:** Godot 4.8. Kleidung und Figuren stehen in `scripts/looks.gd`, Geheimnisse in `scripts/secrets.gd` und `scripts/profile.gd` (Achtung, Spoiler). Alle Balance-Zahlen stehen in `scripts/economy.gd`, das Rollgefühl in `scripts/cheese.gd`.

```bash
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . --script res://tests/test_runner.gd   # Bot spielt eine ganze Runde
godot --headless --fixed-fps 60 --path . --script res://tests/test_welt.gd     # Figuren, Schrank, Speichern, Geheimnisse
godot --headless --fixed-fps 60 --path . --script res://tests/test_hud.gd      # Anzeige in allen Auflösungen, Shop, Einstieg, Erfolge, Speichern
godot --headless --fixed-fps 60 --path . --script res://tests/test_neu.gd      # Roulette, Käsomat, Aufträge, Berge, Mitspieler
godot --headless --fixed-fps 60 --path . --script res://tests/test_strecke.gd  # Strecken-Baukasten und alle Fahrt-Arten
python3 tools/make_audio.py                                                   # Musik und Stimmen neu erzeugen
python3 tools/build_single.py                                                  # -> dist/kaese-lawine.html
```

**Fehlt absichtlich:** Koop, Online-Rangliste (nur eine Dorf-Rangliste mit erfundenen Gegnern), fertige Grafik, aufgenommene Sounds.

## Glücksspiel im Spiel
Roulette (37 Felder, Hausvorteil 2,7 %) und Käsomat nutzen nur Spielwährung. Es gibt keinen Kauf mit echtem Geld, und das soll so bleiben.
Vor dem Verkauf prüfen: Alterseinstufung (simuliertes Glücksspiel) und Angaben im Steam-Inhaltsfragebogen.

## Koop
Browser zu Browser über PeerJS (`lib/net.js`, `scripts/net.gd`, `scripts/party.gd`), Vermittlung über den öffentlichen PeerJS-Server. Hindernisse rechnet jeder Spieler für sich.
Für die Steam-Version muss `net.gd` auf Steam-Lobbys umgestellt werden.

## Fremde Teile
Schrift Fredoka (SIL OFL 1.1, `fonts/OFL.txt`), PeerJS (MIT, `lib/PEERJS-LICENSE`).

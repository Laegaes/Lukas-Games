# Käse-Lawine

Eine Kuh, ein Eimer, ein Ziel: **1 Million Käse** loswerden. Du melkst, rührst Käse, reitest auf dem Laib ins Tal, walzt alles platt und verkaufst. Zuerst wirst du von Hand besser, dann verdienst du dir den Bauhammer und stellst Maschinen, KI-Fahrer und ein riesiges Käse-Imperium selbst hin, wo du willst. Dabei läuft die Wette gegen Graf Gouda, und unten im Tal wacht das Dorf Unterkäsingen auf.

Es gibt keine Uhr: Gefahren wird, wann du willst, und der Betrieb läuft auch weiter, wenn du weg bist (bis zu 8 Stunden). Jede Kalenderwoche gibt es einen neuen Berg, der für alle gleich ist.

## Steuerung

| Wo | Taste | Was |
|---|---|---|
| Alm | WASD oder Pfeile | laufen (Umschalt: rennen, C: Bauchrutscher, Leertaste: springen) |
| Alm | Maus ziehen, Mausrad | umsehen, Abstand |
| Alm | E oder Enter | benutzen; an Kuh, Kessel und Presse gedrückt halten (im grünen Bereich neu drücken geht schneller) |
| Alm | B, K, F, J, G | Shop, Kleiderschrank, Freunde, Erfolge, Geschichte |
| Alm | H | Baumenü (sobald du den Bauhammer hast) |
| Bauen | Maus, Klick | Vorschau bewegen, hinstellen oder ein Ding auswählen |
| Bauen | Q/R oder Umschalt+Mausrad | drehen |
| Bauen | WASD, Pfeile, rechte Maustaste, Mausrad | Kamera schieben, Zoom |
| Bauen | Strg oder Alt halten | ohne Einrasten |
| Bauen | Esc | einen Schritt zurück |
| Alm | R | zurück zur Hütte |
| Fahrt | Leertaste oder Klick | anschieben, wenn der Zeiger im Grünen steht |
| Fahrt | A/D oder Pfeile, Leertaste | lenken, hüpfen |
| Fahrt | E | loslassen, eine Maus rettet einen Teil der Ladung |
| Im Tal | E, Leertaste | Roulette, zurück zur Alm |
| Immer | T, F11, F3 | jodeln, Vollbild, Messwerte |
| Immer | ESC | Fenster zu, auf der Alm: Einstellungen |

Handy (Querformat): links ziehen = laufen, rechts ziehen = umsehen, auf der Fahrt links oder rechts drücken = lenken, dazu Knöpfe. Beim Bauen: Vorschau mit dem Finger ziehen, daneben ziehen schiebt die Kamera, zwei Finger zoomen.
Gamepad: Sticks, A springen, X benutzen, B rutschen, rechte Schultertaste rennen, Y Shop, Steuerkreuz hoch Baumenü. Beim Bauen: linker Stick Vorschau, rechter Stick Blick, Schultertasten drehen, Trigger zoomen, A hinstellen, B zurück.

## Wo steht was
Godot 4.8, alles im Code. `handwork.gd` ist die Handarbeit auf der Alm, `hofdinge.gd` alles Verschiebbare auf dem Hof samt Shop, `hof.gd` der Besuch, das Bauschild und die Begrüßung nach einer Pause, `farm.gd` und `empire.gd` sind Wirtschaft und Gebäude, `economy.gd` die Fahrt-Zahlen, `bau.gd` sagt, was wo steht (Regeln, Preise, Verkauf), `bauen.gd` ist der Baumodus, `works.gd` und `wege.gd` sind Maschinen und Förderbänder, `kapitel.gd` und `geschichte.gd` die Geschichte, `dorf.gd` das Dorf, `cheese.gd` das Rollgefühl, `riders.gd` die KI-Fahrer, `sfx.gd` der Ton, `looks.gd` die Kleidung. `secrets.gd` und `profile.gd` verraten die Geheimnisse (Achtung, Spoiler).

```bash
godot --headless --path . --import            # einmal vorab
for t in farm hand hof fabrik welt neu runner hud ki imperium strecke ton geschichte bau dorf; do godot --headless --fixed-fps 60 --path . --script res://tests/test_$t.gd; done
python3 tools/build_single.py                 # -> dist/kaese-lawine.html, läuft per Doppelklick
```

| Test | Prüft |
|---|---|
| `test_farm` | Milch, Käse, Preise, Reifen, Spielstand |
| `test_hand` | die Handarbeits-Kette, jede Maschine einzeln, nichts geht verloren |
| `test_hof` | Besuch, Bauschild, Postkarte, Begrüßung, sanfter Einstieg |
| `test_welt` | Figuren, Schrank, Speichern, Geheimnisse |
| `test_neu` | Roulette, Käsomat, Aufträge, Berge, Mitspieler |
| `test_runner` | ein Bot wirtschaftet und fährt mehrere Minuten |
| `test_durchlauf` | ein ganzes Spiel vom ersten Melken bis zur vollen Fabrik, dabei gut 25 Mal gespeichert und neu geladen |
| `test_hud` | Anzeige in allen Auflösungen, Shop, Einstieg, Erfolge |
| `test_ki` | KI-Fahrer |
| `test_imperium` | Gebäude an freien Plätzen, verschieben, verkaufen, Trampelpfade, Bau-Szene |
| `test_strecke` | Strecken-Baukasten, alle Fahrt-Arten |
| `test_ton` | Geräusche, Musikschichten, Speichern während der Fahrt |
| `test_bau` | freie Plätze, Verkauf für 75 %, alte und kaputte Spielstände |
| `test_dorf` | alle Dorfstufen auf allen Bergen, freie Bahn bis ins Tal |
| `test_geschichte` | Kapitel, Szenen, Post, Zielanzeige, Käsefest |

`sim_imperium.gd` spielt drei Spielertypen mit allen Handgriffen und Wegen bis zur Million durch.

## Postkarte
Die Postmaus bringt einmal ein Bild der fertigen Fabrik (`bilder/zukunft.jpg`). Nach Änderungen an der Grafik neu fotografieren:
`xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --script res://tools/postkarte.gd`, danach `--import`.

## Ton
`python3 tools/make_audio.py` (braucht numpy und scipy) erzeugt alles selbst und bringt es auf einheitliche Lautheit, mit `messen` werden nur die Dateien gemessen. Die Musik auf der Alm hat fünf Schichten, die mit `Sfx.size` (0..1, Größe des Imperiums) dazukommen. Neue Musikschleifen brauchen in der `.import`-Datei `edit/loop_mode=2`.

## Speichern
Der Stand liegt in `user://profil.json`. Im Browser gibt es dazu eine zweite Kopie im `localStorage`, weil die Datei beim Schließen des Tabs sonst zu spät ankommt. Die neuere gewinnt. Ein versteckter Tab ist still und holt die Zeit beim Zurückkommen nach.

## Glücksspiel im Spiel
Roulette (37 Felder, Hausvorteil 2,7 %) und Käsomat nutzen nur Spielwährung. Es gibt keinen Kauf mit echtem Geld, und das soll so bleiben.
Vor dem Verkauf prüfen: Alterseinstufung (simuliertes Glücksspiel) und Angaben im Steam-Inhaltsfragebogen.

## Koop
Bis zu 6 Leute, Browser zu Browser über PeerJS (`lib/net.js`, `scripts/net.gd`, `scripts/party.gd`), Vermittlung über den öffentlichen PeerJS-Server. Einer lädt ein, die anderen geben den Code ein.
Jeder hat seine eigene Wirtschaft und fährt, wann er will. Freunde sieht man auf der Alm und auf der Strecke, nah beieinander gibt es +25 %. Hindernisse rechnet jeder für sich. Den Berg wählt der Gastgeber; wer gerade fährt, wechselt erst danach. Geht der Gastgeber, spielen alle allein weiter.
Für die Steam-Version muss `net.gd` auf Steam-Lobbys umgestellt werden.

**Fehlt noch:** Online-Rangliste, aufgenommene Sounds, englische Texte.

## Fremde Teile
Schrift Fredoka (SIL OFL 1.1, `fonts/OFL.txt`), PeerJS (MIT, `lib/PEERJS-LICENSE`).

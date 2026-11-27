# Quellen und Herkunft

## Illustrationen (`assets/*.webp`)

- **Art:** KI-generiert, keine von Hand gemalten oder fremden Werke.
- **Dienst:** pollinations.ai, freier Bild-Endpunkt, Modell `sana`.
- **Entstehung:** `tools/gen_art.py` enthält jeden Prompt und Seed. Figuren werden mit `rembg` freigestellt,
  Karten- und Hintergrundbilder zugeschnitten (dabei fällt der Bildrand mit dem Logo des Dienstes weg).
- **Stilvorgabe:** eigener, beschreibender Stil (handgemalte, düstere Fantasy mit kräftigen Konturen);
  keine Namen von Künstlern, Spielen oder Marken in den Prompts.
- **Personen:** Die Helden-Prompts enthalten nur Aussehen, keine Namen.
- **Hinweis für eine Veröffentlichung:** Vor einem Release die aktuellen Nutzungsbedingungen von pollinations.ai
  prüfen und die KI-Herkunft angeben (z. B. im Steam Content Survey).

## Icons, Musik, Soundeffekte

- Icons und die gezeichneten Ersatzfiguren: selbst erstellt (`art.js`).
- Musik und Soundeffekte: werden zur Laufzeit im Browser erzeugt (`audio.js`), keine Audiodateien.

## Schriften (`fonts/`)

- Kreon und Grenze Gotisch, beide unter der SIL Open Font License 1.1 (Lizenztexte liegen im Ordner).

## Werkzeuge

- `rembg` (MIT) mit dem Modell `u2net` zum Freistellen, Pillow zum Zuschneiden, OpenCV für den Comic-Filter.

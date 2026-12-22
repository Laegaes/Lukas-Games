# Lukas' Games

Hier baue ich mit Claude Games.

- Die Game-Dev-Skills liegen in `.claude/skills/` (Quelle: github.com/gamedev-skills/awesome-gamedev-agent-skills, Apache-2.0).
- Bei jeder Game-Anfrage zuerst den Skill `router` nutzen, der wählt die passenden Skills.
- Der Router nennt Pfade wie `skills/godot/...`: Hier liegen alle Skills flach unter `.claude/skills/<name>/`.
- Jedes Game bekommt einen eigenen Ordner unter `games/`.
- Antworten auf Deutsch, kurz und direkt.
- Godot (4.8 stable) in der Cloud-Umgebung: `/usr/local/bin/godot`. Fehlt es in einer neuen Sitzung, von github.com/godotengine/godot/releases neu laden.
- Godot auf dem PC: noch nicht eingetragen.

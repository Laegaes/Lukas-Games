class_name Net
extends RefCounted
## Verbindung zu Freunden im Browser (PeerJS, siehe lib/net.js). Stern: Alle hängen am Gastgeber (Nummer 0).
## Der Zustand liegt in JavaScript und überlebt deshalb das Neuladen der Szene.

static var id := -1           # -1 = allein, 0 = Gastgeber
static var code := ""
static var fake: Array = []   # Test: gesendete Nachrichten statt Netz
static var testing := false
static var _tab: Callable
static var _tab_js: JavaScriptObject          # muss am Leben bleiben, sonst ruft der Browser ins Leere

static func available() -> bool:
	return OS.has_feature("web")

static func on() -> bool:
	return id >= 0

static func _js(call: String) -> Variant:
	return JavaScriptBridge.eval("window.KLNet ? KLNet.%s : ''" % call, true) if available() else ""

## Meldet, wenn der Browser-Tab versteckt (true) oder wieder gezeigt wird (false).
static func watch_tab(f: Callable) -> void:
	_tab = f
	if not available() or _tab_js != null: return
	_tab_js = JavaScriptBridge.create_callback(func(_a: Array) -> void:
		if _tab.is_valid(): _tab.call(bool(JavaScriptBridge.eval("document.hidden", true))))     # kommt als 1 oder 0 an
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _tab_js)

## Zweite Kopie des Spielstands. user:// landet erst ein Bild später im Browser; beim Schließen gibt es kein nächstes Bild mehr.
static func keep(text: String) -> void:
	if available(): JavaScriptBridge.eval("try { localStorage.setItem('kaese-lawine', %s) } catch (e) {}" % JSON.stringify(text), true)

## Vor dem Laden: Ist die zweite Kopie neuer als die Datei, gilt sie.
static func restore(path: String) -> void:
	if not available(): return
	var raw = JavaScriptBridge.eval("(() => { try { return localStorage.getItem('kaese-lawine') || '' } catch (e) { return '' } })()", true)
	if not raw is String or stamp(raw) <= stamp(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""): return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f: f.store_string(raw)

static func stamp(text: String) -> float:
	var d = JSON.parse_string(text) if text != "" else null
	if not d is Dictionary or not d.get("farm") is Dictionary: return -1.0
	var v = d.farm.get("stamp")
	return float(v) if v is float or v is int else 0.0

static func host() -> void:
	code = ""
	var abc := "ABCDEFGHJKLMNPQRSTUVWXYZ"
	for i in 5: code += abc[randi() % abc.length()]
	_js("host('%s')" % code)

static func join(c: String) -> void:
	code = ""
	for ch in c.to_upper():
		if ch >= "A" and ch <= "Z": code += ch
	_js("join('%s')" % code)

static func leave() -> void:
	id = -1
	_js("close()")

static func send(d: Dictionary) -> void:
	if not on(): return
	if testing: fake.append(d)
	elif available(): _js("send(%s)" % JSON.stringify(JSON.stringify(d)))

## Liste von Ereignissen: {ev: "ready"|"join"|"leave"|"error"|"msg", id, d}
static func poll() -> Array:
	if not available(): return []
	var raw = _js("poll()")
	if not raw is String or raw == "": return []
	var l = JSON.parse_string(raw)
	return l if l is Array else []

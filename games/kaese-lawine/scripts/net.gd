class_name Net
extends RefCounted
## Verbindung zu Freunden im Browser (PeerJS, siehe lib/net.js). Stern: Alle hängen am Gastgeber (Nummer 0).
## Der Zustand liegt in JavaScript und überlebt deshalb das Neuladen der Szene.

static var id := -1           # -1 = allein, 0 = Gastgeber
static var code := ""
static var fake: Array = []   # Test: gesendete Nachrichten statt Netz
static var testing := false

static func available() -> bool:
	return OS.has_feature("web")

static func on() -> bool:
	return id >= 0

static func _js(call: String) -> Variant:
	return JavaScriptBridge.eval("window.KLNet ? KLNet.%s : ''" % call, true) if available() else ""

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

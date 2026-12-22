class_name Figure
extends Node3D
## Gelenkfigur mit Bewegung per Code. Blickrichtung -Z, Füße bei y = 0.

var look: Dictionary
var pose := "idle"          # idle run air push ride fly lie slide dance sleep wave sit, bei der Arbeit: milk stir lever pour lift
var speed := 0.0            # m/s, steuert Schrittfrequenz
var lean := 0.0
var work := 0.0             # Fortschritt des Handgriffs, 0..1
var carry := 0              # 1 = Eimer in der rechten Hand, 2 = Laibe auf dem Kopf
var wobble := 0.0
var _t := 0.0
var _phase := 0.0
var _j := {}                # Gelenke
var _m := {}                # MeshInstances
var _mouth: MeshInstance3D
const REST := {"torso": Vector3(0, 0.88, 0), "head": Vector3(0, 0.66, 0), "armL": Vector3(-0.32, 0.5, 0), "armR": Vector3(0.32, 0.5, 0),
	"foreL": Vector3(0, -0.28, 0), "foreR": Vector3(0, -0.28, 0), "legL": Vector3(-0.14, 0, 0), "legR": Vector3(0.14, 0, 0),
	"shinL": Vector3(0, -0.38, 0), "shinR": Vector3(0, -0.38, 0)}
const PARENT := {"torso": "", "head": "torso", "armL": "torso", "armR": "torso", "foreL": "armL", "foreR": "armR",
	"legL": "torso", "legR": "torso", "shinL": "legL", "shinR": "legR"}

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	for j: String in REST:
		var n := Node3D.new()
		n.position = REST[j]
		(self if PARENT[j] == "" else _j[PARENT[j]]).add_child(n)
		_j[j] = n
		var m := MeshInstance3D.new()
		n.add_child(m)
		_m[j] = m
	_mouth = MeshInstance3D.new()
	_mouth.mesh = Meshes.merge([[Meshes.ball(0.07, 10), Transform3D.IDENTITY, Color("5a1f1c")]])
	_mouth.position = Vector3(0, 0.145, -0.265)
	_j.head.add_child(_mouth)

func dress(l: Dictionary) -> void:
	look = l.duplicate()
	var p := Looks.build(l)
	for j: String in p:
		_m[j].mesh = Meshes.merge(p[j])
		_m[j].material_override = Meshes.inked()

func head_scale(k: float) -> void:
	_j.head.scale = Vector3.ONE * k

func _process(dt: float) -> void:
	_t += dt
	_phase += dt * clampf(4.0 + speed * 1.15, 4.0, 26.0)
	wobble = maxf(wobble - dt, 0.0)
	var a := {"torso": Vector3.ZERO, "head": Vector3.ZERO, "armL": Vector3(0, 0, -0.12), "armR": Vector3(0, 0, 0.12), "foreL": Vector3(0.2, 0, 0), "foreR": Vector3(0.2, 0, 0),
		"legL": Vector3.ZERO, "legR": Vector3.ZERO, "shinL": Vector3.ZERO, "shinR": Vector3.ZERO}
	var y := 0.88
	var mouth := 0.25
	var s := sin(_phase)
	var c := cos(_phase)
	match pose:
		"idle":
			a.torso.x = sin(_t * 2.0) * 0.02
			a.head = Vector3(sin(_t * 0.9) * 0.05, sin(_t * 0.6) * 0.35, 0)
			a.armL.z -= sin(_t * 2.0) * 0.04
			a.armR.z += sin(_t * 2.0) * 0.04
			y += sin(_t * 2.0) * 0.008
		"run", "push":
			var k := clampf(0.35 + speed * 0.075, 0.35, 1.15)
			a.legL.x = s * k
			a.legR.x = -s * k
			a.shinL.x = -maxf(c, 0.0) * k * 1.5 - 0.1
			a.shinR.x = -maxf(-c, 0.0) * k * 1.5 - 0.1
			a.torso.x = -0.05 - speed * 0.02
			y += absf(c) * 0.07 * k
			if pose == "push":
				a.torso.x = -0.5
				a.head.x = 0.35
				a.armL = Vector3(1.75, 0, 0.1)
				a.armR = Vector3(1.75, 0, -0.1)
			else:
				a.armL.x = -s * k * 1.1
				a.armR.x = s * k * 1.1
				a.foreL.x = 1.2
				a.foreR.x = 1.2
				a.torso.y = s * 0.12
		"ride":        # rennt oben auf dem Käse, Arme rudern
			var k := 0.75
			var w := 0.35 + wobble * 1.4
			a.legL.x = s * k + 0.35
			a.legR.x = -s * k + 0.35
			a.shinL.x = -0.75 - c * 0.5
			a.shinR.x = -0.75 + c * 0.5
			a.torso = Vector3(-0.22 + sin(_t * 9.0) * 0.1 * w, 0, -lean * 0.7 + sin(_t * 7.0) * 0.16 * w)
			a.head = Vector3(0.2, sin(_t * 5.0) * 0.1, lean * 0.4)
			a.armL = Vector3(0.2, 0, -1.45 - lean * 0.8 + sin(_t * 8.0) * 0.45 * w)
			a.armR = Vector3(0.2, 0, 1.45 - lean * 0.8 + sin(_t * 8.0 + 1.0) * 0.45 * w)
			y = 0.74 + absf(c) * 0.05
			mouth = 0.4 + clampf(speed / 40.0, 0.0, 0.8) + wobble
		"air":
			a.armL.z = -2.3 + sin(_t * 16.0) * 0.25
			a.armR.z = 2.3 - sin(_t * 16.0) * 0.25
			a.legL.x = 0.6
			a.legR.x = -0.25
			a.shinL.x = -0.9
			a.shinR.x = -0.5
			mouth = 0.7
		"fly":         # Sturz: strampelt wild
			a.armL = Vector3(sin(_t * 19.0) * 1.2, 0, -1.9)
			a.armR = Vector3(cos(_t * 17.0) * 1.2, 0, 1.9)
			a.legL.x = sin(_t * 18.0) * 0.9
			a.legR.x = cos(_t * 16.0) * 0.9
			a.shinL.x = -0.8
			a.shinR.x = -0.8
			mouth = 1.5
		"slide", "lie":
			a.torso.x = -PI / 2 + 0.05
			a.head.x = 0.9 if pose == "slide" else 0.1
			a.armL.z = -2.7
			a.armR.z = 2.7
			a.legL.z = -0.2
			a.legR.z = 0.2
			if pose == "lie":
				a.armL.z = -1.6
				a.armR.z = 1.6
				a.shinL.x = -0.9 - sin(_t * 9.0) * 0.4
			y = 0.27
			mouth = 1.0
		"dance":
			var d := _t * 8.0
			a.torso = Vector3(0, sin(d * 0.5) * 0.5, sin(d) * 0.18)
			a.head.z = -sin(d) * 0.25
			a.armL = Vector3(0, 0, -2.4 - sin(d) * 0.7)
			a.armR = Vector3(0, 0, 2.4 - sin(d) * 0.7)
			a.legL.x = maxf(sin(d), 0.0) * 0.9
			a.legR.x = maxf(-sin(d), 0.0) * 0.9
			a.shinL.x = -maxf(sin(d), 0.0) * 1.2
			a.shinR.x = -maxf(-sin(d), 0.0) * 1.2
			y += absf(sin(d)) * 0.1
			mouth = 0.9
		"wave":
			a.armR = Vector3(0, 0, 2.6 + sin(_t * 9.0) * 0.4)
			a.head.z = 0.1
			mouth = 0.7
		"sleep", "sit":
			a.legL = Vector3(1.5, 0, -0.2)
			a.legR = Vector3(1.5, 0, 0.2)
			a.torso.x = 0.1
			a.head = Vector3(-0.45 + sin(_t * 1.5) * 0.08, 0, 0.2) if pose == "sleep" else Vector3.ZERO
			y = 0.24
			mouth = 0.3 + (sin(_t * 1.5) + 1.0) * 0.25
		"milk":        # auf dem Schemel, Hände ziehen abwechselnd
			var w := sin(work * TAU)
			a.legL = Vector3(1.45, 0, -0.35)
			a.legR = Vector3(1.45, 0, 0.35)
			a.shinL.x = -1.45
			a.shinR.x = -1.45
			a.torso.x = -0.25
			a.head = Vector3(0.1, sin(_t * 0.7) * 0.15, 0)
			a.armL = Vector3(1.0 + w * 0.35, 0, 0.12)
			a.armR = Vector3(1.0 - w * 0.35, 0, -0.12)
			a.foreL.x = 0.45 - w * 0.3
			a.foreR.x = 0.45 + w * 0.3
			y = 0.5
		"stir":        # rührt mit dem ganzen Körper
			var w := work * TAU
			a.torso = Vector3(-0.22 - cos(w) * 0.14, sin(w) * 0.3, sin(w) * 0.12)
			a.armL = Vector3(1.85 + cos(w) * 0.25, 0, 0.3 + sin(w) * 0.25)
			a.armR = Vector3(1.85 + cos(w) * 0.25, 0, -0.3 + sin(w) * 0.25)
			a.legL.z = -0.18
			a.legR.z = 0.18
			mouth = 0.3 + absf(sin(w)) * 0.3
		"lever":       # hängt sich an den Hebel: hoch, dann mit Schwung in die Knie
			var w := sin(work * PI)
			a.torso.x = lerpf(0.12, -0.75, w)
			a.head.x = lerpf(0.25, 0.3, w)
			a.armL = Vector3(lerpf(2.7, 1.5, w), 0, 0.12)
			a.armR = Vector3(lerpf(2.7, 1.5, w), 0, -0.12)
			a.legL = Vector3(0.7 * w, 0, -0.15)
			a.legR = Vector3(0.7 * w, 0, 0.15)
			a.shinL.x = -0.9 * w
			a.shinR.x = -0.9 * w
			y -= 0.12 * w
			mouth = 0.4 + w
		"pour":        # Eimer hochwuchten und kippen
			var w := smoothstep(0.0, 0.4, work)
			a.torso.x = 0.12 - 0.3 * work
			a.armL = Vector3(2.0 * w, 0, 0.15)
			a.armR = Vector3(2.0 * w, 0, -0.15)
			mouth = 0.7
		"lift":        # bücken und hochstemmen
			var w := sin(work * PI)
			a.torso.x = -0.9 * w
			a.armL.x = 1.2 + w * 0.4
			a.armR.x = 1.2 + w * 0.4
			mouth = 0.4 + w * 0.6
	if pose in ["idle", "run", "sleep"]:
		if carry & 1:
			a.armR = Vector3(0.05, 0, 0.3)
			a.foreR.x = 0.05
			a.torso.z += 0.13
		if carry & 2:
			a.armL = Vector3(0, 0, -2.75)
			a.foreL = Vector3(0, 0, 0.35)
			if not carry & 1:
				a.armR = Vector3(0, 0, 2.75)
				a.foreR = Vector3(0, 0, -0.35)
			a.head = Vector3.ZERO
			mouth = 0.6
	var k2 := minf(dt * 16.0, 1.0)
	for j: String in a:
		var n: Node3D = _j[j]
		var sc := n.scale
		n.quaternion = n.quaternion.slerp(Quaternion.from_euler(a[j]), k2).normalized()
		n.scale = sc
	_j.torso.position.y = lerpf(_j.torso.position.y, y, k2)
	_mouth.scale = Vector3(1.0 - mouth * 0.15, clampf(mouth, 0.15, 1.6), 0.6)

class_name Figure
extends Node3D
## Spielfigur: ein Netz mit Skelett (Teile aus Looks), bewegt per Code. Blickrichtung -Z, Füße bei y = 0.
## Jede Haltung gibt nur Zielwinkel vor. Federn ziehen die Knochen dorthin, dadurch holen sie aus, schwingen nach und gehen weich ineinander über.

var look: Dictionary
var pose := "idle"          # idle run air push ride fly lie slide dance sleep wave sit, bei der Arbeit: milk stir lever pour lift drop
var speed := 0.0            # m/s, steuert Schrittfrequenz
var lean := 0.0
var work := 0.0             # Fortschritt des Handgriffs, 0..1
var carry := 0              # 1 = Eimer in der rechten Hand, 2 = Laibe auf dem Kopf
var wobble := 0.0
var top := 0.78             # Höhe über dem Halsgelenk, auf der etwas auf dem Kopf (samt Hut) stehen kann

const LIMBS := ["hips", "torso", "head", "armR", "armL", "foreR", "foreL", "handR", "handL", "legR", "legL", "shinR", "shinL", "footR", "footL", "braidR", "braidL", "tip", "cape1", "cape2", "bell"]
enum {HIPS, TORSO, HEAD, ARM_R, ARM_L, FORE_R, FORE_L, HAND_R, HAND_L, LEG_R, LEG_L, SHIN_R, SHIN_L, FOOT_R, FOOT_L, BRAID_R, BRAID_L, TIP, CAPE1, CAPE2, BELL, COUNT}
## Federn: [Tempo (rad/s), Dämpfung]. Unter 1 schwingt es nach.
const SPRING := [[15.0, 0.75], [15.0, 0.7], [13.0, 0.5], [19.0, 0.6], [19.0, 0.6], [17.0, 0.5], [17.0, 0.5], [14.0, 0.35], [14.0, 0.35], [30.0, 0.85], [30.0, 0.85], [30.0, 0.85], [30.0, 0.85], [24.0, 0.7], [24.0, 0.7],
	[11.0, 0.22], [11.0, 0.22], [10.0, 0.16], [8.0, 0.4], [7.0, 0.3], [9.0, 0.12]]
const THIGH := 0.288
const SHIN := 0.27
const ANKLE := 0.112

static var star: Figure     # die eigene Figur: alle anderen schauen ihr nach

## Greifen: Weltpunkte für [rechte, linke] Hand, leer = Arme frei. Setzt handwork.gd.
var grips: Array[Vector3] = []
var raise := 0.0            # so hoch stehen die Füße über dem Boden (Schemel, am Hebel hängen)
var hold: Node3D            # hängt lotrecht in der rechten Faust (Eimer)
var _grip := [Vector3.ZERO, Vector3.ZERO]
var _hold_w := 0.0          # 0..1, wie fest die Hände am Griff sind

var _t := randf() * 20.0
var _phase := 0.0
var _j := {}                # Aufhängepunkte: head, foreR, handR, handL (für Eimer, Laibe)
var _sk := Skeleton3D.new()
var _mesh := MeshInstance3D.new()
var _ix := PackedInt32Array()
var _id := {}
var _a: Array[Vector3] = []  # Ziele
var _x: Array[Vector3] = []  # jetzt
var _v: Array[Vector3] = []  # Schwung
var _y := 0.74               # Höhe der Hüfte
var _yv := 0.0
var _ground := 1.0           # 1 = Füße stehen auf dem Boden, 0 = Höhe kommt aus der Haltung
var _sq := 0.0               # Stauchen und Strecken
var _sqv := 0.0
var _last := ""
var _since := 0.0            # Sekunden in dieser Haltung
var _was_wob := 0.0
var _reach := 1.0            # Arme strecken sich ein bisschen, Comic darf das
var _spin := 0.0
var _mood: Array = [0.0, 0.0, 0.0, 0.0, 1.0, 0.5]
var _face := {"open": 0.1, "wide": 1.0, "smile": 0.5, "lid": 0.0, "brow": 0.0, "angry": 0.0, "eye": Vector2.ZERO}
var _blink := 1.0
var _gaze := Vector2.ZERO
var _gaze_in := 1.0
var _fidget := 0
var _fidget_t := -4.0
var _seen := 0.0             # 0..1, wie sehr jemand angeschaut wird
var _wow := 0.0              # Überraschung, wenn jemand dazukommt
var _wink := 0.0
var _admire := Vector2.ZERO  # Blick aufs neue Kleidungsstück
var _admire_t := 0.0

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sk)
	for b: String in Looks.BONES:
		var i := _sk.add_bone(b)
		_id[b] = i
		var e: Array = Looks.BONES[b]
		if e[0] != "": _sk.set_bone_parent(i, _id[e[0]])
		_rest(b, Looks.pivot(b))
	_sk.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	for b in ["head", "foreR", "handR", "handL"]:
		var h := BoneAttachment3D.new()
		h.bone_name = b
		_sk.add_child(h)
		_j[b] = h
	for b in LIMBS: _ix.append(_id[b])
	for q: Array[Vector3] in [_a, _x, _v]:
		q.resize(COUNT)
		q.fill(Vector3.ZERO)

func _rest(b: String, p: Vector3) -> void:
	var par: String = Looks.BONES[b][0]
	var q := p - (Looks.pivot(par) if par != "" else Vector3.ZERO)
	_sk.set_bone_rest(_id[b], Transform3D(Basis.IDENTITY, q))
	_sk.set_bone_pose_position(_id[b], q)

func dress(l: Dictionary) -> void:
	if not look.is_empty() and is_inside_tree():
		for s: String in ["hat", "hair", "top", "legs", "shoes", "back"]:
			if look[s] == l[s] and look["c_" + s] == l["c_" + s]: continue
			_admire = {"hat": Vector2(0.1, -1.0), "hair": Vector2(0.2, -0.9), "back": Vector2(1.5, 0.1)}.get(s, Vector2(0.0, 1.1))
			_admire_t = 1.3
	look = l.duplicate()
	if Looks.TIP.has(l.hat): _rest("tip", Looks.fit(Looks.TIP[l.hat] + Vector3(0, Looks.perch(l), 0), "tip"))
	_mesh.mesh = Looks.dressed(l)
	_mesh.material_override = Meshes.inked()
	_mesh.skin = _sk.create_skin_from_rest_transforms()
	_mood = Looks.mood(l)
	top = 0.79 + Looks.perch(l)
	for e: Array in Looks.build(l).get("head", []):
		top = maxf(top, Looks.summit(e[0]) + e[1].origin.y - 1.34)
	top *= Looks.HEAD

func head_scale(k: float) -> void:
	_sk.set_bone_pose_scale(_id.head, Vector3.ONE * k)

## Anstoß von außen: s > 0 staucht, s < 0 streckt
func bump(s: float) -> void: _sqv += s * 9.0

func _process(dt: float) -> void:
	if dt <= 0.0: return
	_t += dt
	_since += dt
	wobble = maxf(wobble - dt, 0.0)
	if wobble > _was_wob + 0.05: bump(clampf(wobble, 0.2, 0.9))
	_was_wob = wobble
	if pose != _last: _switch()
	_pose(dt)
	var n := ceili(dt * 60.0 - 0.01)
	n = clampi(n, 1, 8)
	var h := minf(dt / n, 1.0 / 60.0)      # längere Schritte schaukeln die Beinfedern auf, unter 13 Bildern je Sekunde war die Figur dann weg
	for k in n: _step(h)
	_show(dt)
	_mimic(dt)

func _switch() -> void:
	var air := ["air", "fly"]
	if _last in air and not pose in air: bump(1.0 if _last == "air" else 1.5)
	elif pose in air and _last != "": bump(-0.9)
	elif pose in ["dance", "wave", "lift", "drop"]: bump(0.45)
	if _last == "": _x.fill(Vector3.ZERO)
	_last = pose
	_since = 0.0
	_fidget = 0
	_fidget_t = -randf_range(3.0, 7.0)

func _step(h: float) -> void:
	var fast := 1.0 + clampf(speed - 6.0, 0.0, 10.0) * 0.06 if pose in ["run", "ride", "push"] else 1.0
	for i in COUNT:
		var w: float = SPRING[i][0] * fast
		_v[i] += ((_a[i] - _x[i]) * w * w - _v[i] * 2.0 * SPRING[i][1] * w) * h
		_x[i] += _v[i] * h
	_sqv += (-_sq * 420.0 - _sqv * 15.0) * h
	_sq = clampf(_sq + _sqv * h, -0.28, 0.32)
	# loses Zeug wippt mit, wenn sich der Körper hebt und senkt
	var up := clampf(_yv, -4.0, 4.0) * h
	_v[TIP].x += up * 9.0 + _v[HEAD].x * h * 5.0
	_v[TIP].z += _v[HEAD].z * h * 6.0 - _v[HEAD].y * h * 3.0
	_v[BRAID_R].z -= up * 9.0 - _v[HEAD].y * h * 4.0
	_v[BRAID_L].z += up * 9.0 + _v[HEAD].y * h * 4.0
	_v[BELL].x += up * 14.0
	_v[BELL].z -= _v[TORSO].y * h * 5.0
	_v[CAPE1].x += up * 5.0

## Wie weit reicht das Bein nach unten (Ferse oder Zehen)
func _reach_down(leg: int, shin: int, foot: int) -> float:
	var a := _x[HIPS].x + _x[leg].x
	var b := a + _x[shin].x
	var f := b + _x[foot].x
	return (THIGH * cos(a) + SHIN * cos(b)) * cos(_x[leg].z) + ANKLE * maxf(cos(f), 0.2) + maxf(-0.24 * sin(f), 0.09 * sin(f))

var _hop := 0.0              # Extrahöhe über dem Boden
var _want_ground := 1.0
var _want_y := 0.74

func _show(dt: float) -> void:
	_ground = move_toward(_ground, _want_ground, dt * 7.0)
	var stand := maxf(_reach_down(LEG_R, SHIN_R, FOOT_R), _reach_down(LEG_L, SHIN_L, FOOT_L)) + 0.02 + _hop
	var y := lerpf(_want_y, stand, _ground)
	var ny := lerpf(_y, y, minf(dt * 26.0, 1.0))
	_yv = lerpf(_yv, (ny - _y) / dt, 0.5)
	_y = ny
	for i in COUNT: _sk.set_bone_pose_rotation(_ix[i], Quaternion.from_euler(_x[i]))
	_sk.set_bone_pose_position(_id.hips, Vector3(0, _y, 0))
	_sk.scale = Vector3(1.0 + _sq * 0.55, 1.0 - _sq, 1.0 + _sq * 0.55)
	var r := Vector3(1, _reach, 1)
	_sk.set_bone_pose_scale(_id.armR, r if not carry & 1 else Vector3.ONE)
	_sk.set_bone_pose_scale(_id.armL, r)
	_sk.position.y = raise
	if grips.size() == 2: _grip = grips.duplicate()
	_hold_w = move_toward(_hold_w, float(grips.size() == 2), dt * 6.0)
	if _hold_w > 0.0:
		_grab("R", _grip[0])
		_grab("L", _grip[1])
	if hold and hold.visible:
		var fist := _sk.transform * (_sk.get_bone_global_pose(_id.handR) * Vector3(0, -0.06, 0))
		hold.position = fist - Vector3(0, 0.69 * hold.scale.y, 0)
		hold.rotation = Vector3(sin(_phase * 2.0) * minf(speed * 0.02, 0.12), 0, sin(_phase) * minf(speed * 0.03, 0.16))
	_spin += dt * (3.0 + speed * 1.6 + (14.0 if pose in ["air", "fly"] else 0.0))
	if look.get("hat") == "propeller": _sk.set_bone_pose_rotation(_id.prop, Quaternion(Vector3(0, cos(0.157), sin(0.157)), _spin))
	match look.get("back"):
		"schluessel": _sk.set_bone_pose_rotation(_id.key, Quaternion(Vector3.BACK, floorf(_spin * 0.6) * 0.8 + smoothstep(0.0, 0.5, fposmod(_spin * 0.6, 1.0)) * 0.8))
		"fluegel":
			var f := sin(_t * (16.0 if pose in ["air", "fly", "ride"] else 2.2)) * (0.45 if pose in ["air", "fly"] else (0.2 if pose == "ride" else 0.1))
			_sk.set_bone_pose_rotation(_id.wingR, Quaternion.from_euler(Vector3(0, -0.15 + f, f * 0.4)))
			_sk.set_bone_pose_rotation(_id.wingL, Quaternion.from_euler(Vector3(0, 0.15 - f, -f * 0.4)))
		"jetpack":
			var k := (1.5 if pose in ["air", "fly", "ride"] else 0.45 + minf(speed * 0.06, 0.6)) * (1.0 + sin(_t * 37.0) * 0.12 + sin(_t * 23.0) * 0.1)
			_sk.set_bone_pose_scale(_id.flame, Vector3(0.8 + k * 0.15, k, 0.8 + k * 0.15))

## Zwei-Knochen-IK: Schulter und Ellbogen so drehen, dass die Faust auf dem Weltpunkt liegt
func _grab(side: String, at: Vector3) -> void:
	var arm: int = _id["arm" + side]
	var fore: int = _id["fore" + side]
	var body := _sk.get_bone_global_pose(_id.torso)
	var p := (_sk.global_transform * body).affine_inverse() * at - _sk.get_bone_rest(arm).origin
	var a := _sk.get_bone_rest(fore).origin.length()
	var b := _sk.get_bone_rest(_id["hand" + side]).origin.length() + 0.06
	var d := maxf(p.length(), 0.08)
	var k := clampf(d / ((a + b) * 0.97), 1.0, 1.6)      # Gummiarme, wenn es nicht reicht
	a *= k
	b *= k
	var bend := PI - acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	bend = maxf(bend, 0.06)
	var line := (Vector3(0, -a, 0) + Quaternion(Vector3.RIGHT, bend) * Vector3(0, -b, 0)).normalized()
	var out := (Vector3(0, -1, 0) - line * line.dot(Vector3(0, -1, 0))).normalized()      # wohin der Ellbogen zeigt
	var pn := p / d
	var hint := Vector3(0.7 if side == "R" else -0.7, -1.0, 0.35)
	hint = (hint - pn * hint.dot(pn)).normalized()
	var q := (Basis(pn, hint, pn.cross(hint)) * Basis(line, out, line.cross(out)).transposed()).get_rotation_quaternion()
	_sk.set_bone_pose_rotation(arm, _sk.get_bone_pose_rotation(arm).slerp(q, _hold_w))
	_sk.set_bone_pose_rotation(fore, _sk.get_bone_pose_rotation(fore).slerp(Quaternion(Vector3.RIGHT, bend), _hold_w))
	_sk.set_bone_pose_scale(arm, Vector3(1, lerpf(1.0, k, _hold_w), 1))

## Ein Bein im Laufkreis: s = vor/zurück, c > 0 = schwingt nach vorn
func _stride(leg: int, shin: int, foot: int, s: float, c: float, k: float) -> void:
	var swing := maxf(c, 0.0)
	_a[leg].x = s * k * 0.95 + 0.12 * k + swing * 0.28 * k
	_a[shin].x = -(0.12 + swing * 1.75 * k + maxf(-s, 0.0) * 0.35 * k)
	_a[foot].x = 0.35 * maxf(s, 0.0) * k - 0.75 * maxf(-s, 0.0) * maxf(c + 0.5, 0.0) * k + 0.12 - swing * 0.2

func _pose(dt: float) -> void:
	var a := _a
	a.fill(Vector3.ZERO)
	var spread := 0.2 if look.get("top") == "muskel" else 0.13
	if look.get("back") == "ring": spread = 0.62
	elif look.get("legs") == "tutu": spread = 0.5
	elif look.get("legs") == "rock": spread = 0.36
	a[ARM_R] = Vector3(0.05, 0, spread)
	a[ARM_L] = Vector3(0.05, 0, -spread)
	a[FORE_R] = Vector3(0.28, 0, -0.08)
	a[FORE_L] = Vector3(0.28, 0, 0.08)
	_hop = 0.0
	_want_ground = 1.0
	_reach = lerpf(_reach, 1.0, minf(dt * 10.0, 1.0))
	var f := {"open": maxf(_mood[5] - 0.4, 0.0) * 0.45, "wide": _mood[4], "smile": _mood[5], "lid": _mood[0], "brow": 0.0, "angry": _mood[3], "eye": _gaze}
	var wind := speed
	_phase += dt * clampf(5.0 + speed * 1.05, 5.0, 21.0)
	var s := sin(_phase)
	var c := cos(_phase)
	match pose:
		"idle":
			var b := sin(_t * 2.1)
			var w := sin(_t * 0.55)                  # Gewicht von einem Bein aufs andere
			a[HIPS] = Vector3(0, w * 0.05, w * 0.07)
			a[LEG_R] = Vector3(maxf(w, 0.0) * 0.12, -0.12, -w * 0.07 + 0.05)
			a[LEG_L] = Vector3(maxf(-w, 0.0) * 0.12, 0.12, -w * 0.07 - 0.05)
			a[SHIN_R].x = -maxf(w, 0.0) * 0.28 - 0.03
			a[SHIN_L].x = -maxf(-w, 0.0) * 0.28 - 0.03
			a[FOOT_R].x = -a[LEG_R].x - a[SHIN_R].x
			a[FOOT_L].x = -a[LEG_L].x - a[SHIN_L].x
			a[TORSO] = Vector3(0.03 + b * 0.025, 0, -w * 0.09)
			a[HEAD] = Vector3(-_gaze.y * 0.25 - b * 0.02, -_gaze.x * 0.75, w * 0.05)
			a[ARM_R].z += b * 0.035
			a[ARM_L].z -= b * 0.035
			_fidgets(dt, f)
		"run":
			var k := clampf(0.42 + speed * 0.052, 0.42, 1.0)
			var r := smoothstep(4.0, 9.0, speed)     # 0 = gehen, 1 = rennen
			_stride(LEG_L, SHIN_L, FOOT_L, s, c, k)
			_stride(LEG_R, SHIN_R, FOOT_R, -s, -c, k)
			_hop = absf(s) * 0.085 * r
			a[HIPS] = Vector3(-0.05 - 0.1 * r, -s * 0.22 * k, c * 0.07)
			a[TORSO] = Vector3(-0.06 - 0.14 * r + absf(c) * 0.05, s * 0.5 * k, -c * 0.1)
			a[HEAD] = Vector3(0.1 + 0.2 * r - absf(c) * 0.08, -s * 0.26 * k, c * 0.05)
			a[ARM_L] = Vector3(-s * k * 1.15, 0, -spread - 0.05)
			a[ARM_R] = Vector3(s * k * 1.15, 0, spread + 0.05)
			a[FORE_L] = Vector3(0.45 + 1.1 * r - s * 0.4 * k, 0, 0.25 * r)
			a[FORE_R] = Vector3(0.45 + 1.1 * r + s * 0.4 * k, 0, -0.25 * r)
			f.open = 0.12 + 0.35 * r + s * c * 0.1
			f.brow = 0.012 * r
		"push":                                      # stemmt sich mit dem ganzen Gewicht dagegen
			var k := clampf(speed * 0.13, 0.0, 0.75)
			var e := sin(_t * 5.0) * 0.5 + 0.5
			_stride(LEG_L, SHIN_L, FOOT_L, s, c, k)
			_stride(LEG_R, SHIN_R, FOOT_R, -s, -c, k)
			if k < 0.1:                                # Startstellung: ein Bein vorn, wippt sich ein
				a[LEG_L] = Vector3(0.95 + e * 0.1, 0, -0.06)
				a[SHIN_L].x = -1.0 - e * 0.16
				a[FOOT_L].x = 0.5
				a[LEG_R] = Vector3(-0.12, 0, 0.06)
				a[SHIN_R].x = -0.35 - e * 0.1
				a[FOOT_R].x = -0.25
			a[HIPS] = Vector3(-0.42 - 0.12 * k, -s * 0.16 * k, c * 0.06 * k)
			a[LEG_L].x += 0.34
			a[LEG_R].x += 0.34
			a[TORSO] = Vector3(-0.28 - e * 0.06, s * 0.2 * k, 0)
			a[HEAD] = Vector3(0.52 - e * 0.1, 0, s * 0.06 * k)
			a[ARM_L] = Vector3(2.05 + e * 0.05, 0, 0.05)
			a[ARM_R] = Vector3(2.05 + e * 0.05, 0, -0.05)
			a[FORE_L] = Vector3(0.12 + e * 0.2, 0, 0)
			a[FORE_R] = Vector3(0.12 + e * 0.2, 0, 0)
			a[HAND_L].x = 1.0
			a[HAND_R].x = 1.0
			f.merge({"open": 0.3 + 0.12 * e, "wide": 1.15, "smile": -0.3, "angry": 0.32, "lid": 0.24, "brow": -0.012, "eye": Vector2.ZERO}, true)
		"ride":        # rennt oben auf dem Käse, Arme rudern
			var w := 0.3 + wobble * 1.3
			var hot := clampf(speed / 32.0, 0.0, 1.0)
			_stride(LEG_L, SHIN_L, FOOT_L, s, c, 0.62)
			_stride(LEG_R, SHIN_R, FOOT_R, -s, -c, 0.62)
			for i in [LEG_L, LEG_R]: a[i].x += 0.42
			for i in [SHIN_L, SHIN_R]: a[i].x -= 0.5
			a[LEG_L].z = -0.14
			a[LEG_R].z = 0.14
			a[HIPS] = Vector3(-0.12 - 0.1 * hot, -s * 0.12, -lean * 0.45)
			a[TORSO] = Vector3(-0.2 - 0.14 * hot + sin(_t * 9.0) * 0.12 * w, s * 0.16, -lean * 0.4 + sin(_t * 7.0) * 0.18 * w)
			a[HEAD] = Vector3(0.34 + 0.16 * hot, -lean * 0.5 + sin(_t * 5.0) * 0.12 * w, lean * 0.6)
			a[ARM_L] = Vector3(0.15 + cos(_t * 8.0) * 0.35 * w, 0, -1.5 - lean * 0.75 + sin(_t * 8.0) * 0.5 * w)
			a[ARM_R] = Vector3(0.15 + cos(_t * 8.0 + 1.0) * 0.35 * w, 0, 1.5 - lean * 0.75 + sin(_t * 8.0 + 1.0) * 0.5 * w)
			a[FORE_L] = Vector3(0.15, 0, -0.25 - sin(_t * 8.0 - 0.8) * 0.4 * w)
			a[FORE_R] = Vector3(0.15, 0, 0.25 - sin(_t * 8.0 + 0.2) * 0.4 * w)
			f.merge({"open": 0.42 + 0.3 * hot, "wide": 1.1, "smile": 0.9, "lid": 0.0, "brow": 0.012 + 0.012 * hot, "eye": Vector2(lean * 0.5, -0.12)}, true)
			if wobble > 0.0: f.merge({"open": 0.95, "wide": 0.68, "smile": -0.6, "brow": 0.035, "angry": -0.3}, true)
		"air":
			var fl := _t * 17.0
			a[HIPS].x = -0.08
			a[TORSO] = Vector3(-0.12 + sin(_t * 6.0) * 0.05, 0, sin(_t * 5.0) * 0.08)
			a[HEAD] = Vector3(0.22, 0, 0)
			a[ARM_L] = Vector3(0.2, 0, -2.0 + sin(fl) * 0.42)
			a[ARM_R] = Vector3(0.2, 0, 2.0 - sin(fl) * 0.42)
			a[FORE_L].z = -0.3 - sin(fl - 0.9) * 0.3
			a[FORE_R].z = 0.3 + sin(fl - 0.9) * 0.3
			a[HAND_L].z = -sin(fl - 1.6) * 0.5
			a[HAND_R].z = sin(fl - 1.6) * 0.5
			a[LEG_L] = Vector3(0.95 + sin(_t * 9.0) * 0.16, 0, -0.12)
			a[LEG_R] = Vector3(-0.2 - sin(_t * 9.0) * 0.16, 0, 0.12)
			a[SHIN_L].x = -1.25
			a[SHIN_R].x = -0.8
			a[FOOT_L].x = -0.4
			a[FOOT_R].x = -0.6
			_hop = 0.03
			f.merge({"open": 0.75, "wide": 1.05, "smile": 1.0, "lid": 0.0, "brow": 0.028, "eye": Vector2(0, -0.35)}, true)
			wind = maxf(speed, 9.0)
		"fly":         # Sturz: strampelt wild
			a[ARM_L] = Vector3(sin(_t * 19.0) * 1.3, 0, -1.9 + cos(_t * 19.0) * 0.5)
			a[ARM_R] = Vector3(cos(_t * 17.0) * 1.3, 0, 1.9 + sin(_t * 17.0) * 0.5)
			a[FORE_L].x = 0.6 + sin(_t * 23.0) * 0.5
			a[FORE_R].x = 0.6 + cos(_t * 21.0) * 0.5
			a[LEG_L] = Vector3(0.3 + sin(_t * 18.0) * 1.0, 0, -0.25)
			a[LEG_R] = Vector3(0.3 + cos(_t * 16.0) * 1.0, 0, 0.25)
			a[SHIN_L].x = -0.9 + cos(_t * 18.0) * 0.5
			a[SHIN_R].x = -0.9 - sin(_t * 16.0) * 0.5
			a[TORSO] = Vector3(0.12 + sin(_t * 8.0) * 0.15, sin(_t * 7.0) * 0.3, 0)
			a[HEAD] = Vector3(0.2, sin(_t * 11.0) * 0.4, sin(_t * 9.0) * 0.2)
			_want_ground = 0.0
			_want_y = 0.8
			f.merge({"open": 1.25, "wide": 0.9, "smile": -0.5, "lid": 0.0, "brow": 0.045, "angry": -0.45, "eye": Vector2(sin(_t * 13.0), cos(_t * 11.0)) * 0.7}, true)
			wind = 14.0
		"slide", "lie":
			var out := pose == "slide"
			a[HIPS].x = -PI / 2 + 0.12
			a[TORSO].x = 0.22 if out else 0.03
			a[HEAD] = Vector3(0.85, sin(_t * 6.0) * 0.12, 0) if out else Vector3(0.1, 1.15, 0)
			a[ARM_L] = Vector3(0.1, 0, -2.75 + sin(_t * 9.0) * 0.1)
			a[ARM_R] = Vector3(0.1, 0, 2.75 - sin(_t * 9.0) * 0.1)
			a[LEG_L] = Vector3(-0.1, 0, -0.24)
			a[LEG_R] = Vector3(-0.1, 0, 0.24)
			a[SHIN_L].x = -0.5 - sin(_t * 8.0) * 0.35
			a[SHIN_R].x = -0.5 + sin(_t * 8.0) * 0.35
			a[FOOT_L].x = -0.8
			a[FOOT_R].x = -0.8
			f.merge({"open": 0.85, "wide": 1.15, "smile": 1.0, "brow": 0.02, "lid": 0.0, "eye": Vector2(0, -0.4)}, true)
			if not out:                                # platt: ein Fuß zuckt, Augen kreiseln
				a[ARM_L] = Vector3(0.0, 0, -1.5)
				a[ARM_R] = Vector3(0.0, 0, 1.9)
				a[FORE_L] = Vector3(0, 0, -0.5)
				a[FORE_R] = Vector3(0, 0, 0.7)
				a[SHIN_L].x = -0.15 - maxf(sin(_t * 2.3), 0.0) * absf(sin(_t * 17.0)) * 0.7
				a[SHIN_R].x = -0.2
				f.merge({"open": 0.3, "wide": 0.8, "smile": -0.7, "lid": 0.42, "eye": Vector2(cos(_t * 5.0), sin(_t * 5.0)) * 0.8, "angry": -0.3}, true)
			_want_ground = 0.0
			_want_y = 0.26
			wind = speed * 0.4
		"dance": _dance(f)
		"wave":
			var w := sin(_t * 9.0)
			var b := sin(_t * 2.6)
			a[HIPS] = Vector3(0, 0, b * 0.09)
			a[LEG_L].z = -b * 0.09 - 0.06
			a[LEG_R].z = -b * 0.09 + 0.06
			a[TORSO] = Vector3(0.05, 0.1, -b * 0.08 - 0.1)
			a[HEAD] = Vector3(0.06, -_gaze.x * 0.3, 0.14 + b * 0.05)
			a[ARM_R] = Vector3(0.15, 0, 2.25 + w * 0.16)
			a[FORE_R] = Vector3(0.1, 0, 0.35 + w * 0.55)
			a[HAND_R].z = sin(_t * 9.0 - 0.9) * 0.5
			a[ARM_L] = Vector3(-0.15, 0, -0.55)         # andere Hand in die Hüfte
			a[FORE_L] = Vector3(0.7, 0, 1.35)
			f.merge({"open": 0.55 + 0.15 * sin(_t * 3.0), "wide": 1.12, "smile": 1.0, "brow": 0.02, "eye": Vector2.ZERO}, true)
		"sleep", "sit":
			var b := sin(_t * 1.5)
			a[HIPS].x = 0.12
			a[LEG_L] = Vector3(1.42, 0, -0.24)
			a[LEG_R] = Vector3(1.42, 0, 0.24)
			a[SHIN_L].x = -0.12
			a[SHIN_R].x = -0.12
			a[FOOT_L].x = 0.1 + sin(_t * 2.0) * 0.12
			a[FOOT_R].x = 0.1 + sin(_t * 2.0 + 0.7) * 0.12
			_want_ground = 0.0
			_want_y = 0.2
			if pose == "sleep":                        # sackt langsam weg und schreckt kurz auf
				var nod := fposmod(_t * 0.19, 1.0)
				var d := smoothstep(0.0, 0.86, nod) - smoothstep(0.9, 0.95, nod)
				a[TORSO] = Vector3(-0.1 - d * 0.18 + b * 0.05, 0, 0.06 + d * 0.1)
				a[HEAD] = Vector3(-0.12 - d * 0.42 + b * 0.05, 0, 0.12 + d * 0.22)
				a[ARM_L] = Vector3(0.45, 0, -0.12)
				a[ARM_R] = Vector3(0.45, 0, 0.12)
				f.merge({"open": 0.28 + b * 0.2, "wide": 0.6, "smile": -0.3, "lid": 1.0 if nod < 0.9 or nod > 0.985 else 0.45, "brow": 0.0 if nod < 0.9 else 0.02, "angry": -0.2}, true)
			else:
				a[TORSO] = Vector3(0.06, 0, sin(_t * 1.1) * 0.05)
				a[HEAD] = Vector3(0.05 - _gaze.y * 0.2, -_gaze.x * 0.7, b * 0.04)
				a[ARM_L] = Vector3(-0.5, 0, -0.35)      # hinten abgestützt
				a[ARM_R] = Vector3(-0.5, 0, 0.35)
				a[FORE_L].x = 0.0
				a[FORE_R].x = 0.0
			wind = 0.0
		"milk":        # auf dem Schemel, Hände ziehen abwechselnd
			var w := sin(work * TAU)
			var l := maxf(w, 0.0)
			var r := maxf(-w, 0.0)
			a[HIPS] = Vector3(-0.1, 0, w * 0.05)
			a[LEG_L] = Vector3(1.55, 0.0, -0.42)
			a[LEG_R] = Vector3(1.55, 0.0, 0.42)
			a[SHIN_L].x = -1.5
			a[SHIN_R].x = -1.5
			a[TORSO] = Vector3(-0.24 - absf(w) * 0.05, w * 0.12, -w * 0.07)
			a[HEAD] = Vector3(0.0, -w * 0.12 + sin(_t * 0.7) * 0.12, w * 0.1)
			a[ARM_L] = Vector3(1.25 - l * 0.38 + r * 0.12, 0, 0.14)
			a[ARM_R] = Vector3(1.25 - r * 0.38 + l * 0.12, 0, -0.14)
			a[FORE_L].x = 0.32 + l * 0.5
			a[FORE_R].x = 0.32 + r * 0.5
			a[HAND_L].x = -l * 0.5
			a[HAND_R].x = -r * 0.5
			_want_ground = 0.0
			_want_y = 0.43
			f.merge({"open": 0.06, "wide": 0.8, "smile": 0.5, "lid": 0.22, "eye": Vector2(w * 0.25, 0.75), "angry": 0.05}, true)
		"stir":        # rührt mit dem ganzen Körper, die Hüfte läuft voraus
			var w := work * TAU
			a[HIPS] = Vector3(-0.08 - cos(w + 0.5) * 0.08, sin(w + 0.5) * 0.26, sin(w + 0.5) * 0.12)
			a[LEG_L] = Vector3(0.26 + cos(w) * 0.12, 0, -0.2 - sin(w + 0.5) * 0.12)
			a[LEG_R] = Vector3(0.26 + cos(w) * 0.12, 0, 0.2 - sin(w + 0.5) * 0.12)
			a[SHIN_L].x = -0.4 - maxf(sin(w), 0.0) * 0.3
			a[SHIN_R].x = -0.4 - maxf(-sin(w), 0.0) * 0.3
			a[FOOT_L].x = 0.2
			a[FOOT_R].x = 0.2
			a[TORSO] = Vector3(-0.16 - cos(w) * 0.2, sin(w) * 0.3, sin(w) * 0.12)
			a[HEAD] = Vector3(0.12 + cos(w) * 0.12, -sin(w) * 0.35, -sin(w) * 0.1)
			a[ARM_L] = Vector3(1.75 + cos(w) * 0.3, 0, 0.3 + sin(w) * 0.32)
			a[ARM_R] = Vector3(1.95 + cos(w) * 0.3, 0, -0.3 + sin(w) * 0.32)
			a[FORE_L].x = 0.35 - cos(w) * 0.3
			a[FORE_R].x = 0.35 - cos(w) * 0.3
			f.merge({"open": 0.12 + absf(sin(w)) * 0.25, "wide": 1.0, "smile": 0.3, "angry": 0.12, "eye": Vector2(sin(w) * 0.5, 0.45)}, true)
		"lever":       # hängt sich an den Hebel: hoch auf die Zehen, dann mit Schwung in die Knie
			var w := sin(work * PI)
			var p := smoothstep(0.0, 0.18, work) * (1.0 - smoothstep(0.18, 0.4, work))      # Vorholen
			a[HIPS] = Vector3(lerpf(0.05, 0.12, w), 0, 0)
			a[TORSO] = Vector3(lerpf(0.05, -0.06, w) + p * 0.1, 0, 0)
			a[HEAD] = Vector3(lerpf(0.25, 0.1, w), 0, sin(_t * 24.0) * 0.03 * w)
			a[ARM_L] = Vector3(lerpf(2.75, 1.45, w), 0, 0.1)
			a[ARM_R] = Vector3(lerpf(2.75, 1.45, w), 0, -0.1)
			a[FORE_L].x = lerpf(0.05, 0.9, w)
			a[FORE_R].x = lerpf(0.05, 0.9, w)
			a[LEG_L] = Vector3(1.25 * w - p * 0.1, 0, -0.16 - w * 0.2)
			a[LEG_R] = Vector3(1.25 * w - p * 0.1, 0, 0.16 + w * 0.2)
			a[SHIN_L].x = -1.5 * w
			a[SHIN_R].x = -1.5 * w
			a[FOOT_L].x = 0.55 * w - (1.0 - w) * 0.55
			a[FOOT_R].x = 0.55 * w - (1.0 - w) * 0.55
			_reach = 1.0 + 0.22 * (1.0 - w)
			f.merge({"open": 0.25 + 0.4 * w, "wide": 1.2, "smile": -0.4, "lid": 0.1 + 0.55 * w, "angry": 0.42 * w, "brow": 0.02 * (1.0 - w) - 0.012 * w, "eye": Vector2(0, -0.5 * (1.0 - w))}, true)
		"pour":        # Eimer hochwuchten, Schwung holen und kippen
			var h := smoothstep(0.0, 0.4, work)
			var k := smoothstep(0.35, 0.75, work)
			var down := smoothstep(0.0, 0.12, work) * (1.0 - smoothstep(0.12, 0.35, work))
			a[HIPS].x = 0.1 * h - 0.12 * k - down * 0.15
			a[TORSO] = Vector3(0.16 * h - 0.42 * k - down * 0.3, 0, 0.05 * sin(_t * 11.0) * h)
			a[HEAD] = Vector3(-0.05 + 0.1 * k, 0, 0.1 * k)
			a[LEG_L] = Vector3(0.4 + down * 0.5, 0, -0.14)
			a[LEG_R] = Vector3(-0.12 + down * 0.5, 0, 0.14)
			a[SHIN_L].x = -0.45 - down * 0.7
			a[SHIN_R].x = -0.15 - down * 0.7
			a[FOOT_L].x = 0.05 + down * 0.2
			a[FOOT_R].x = 0.25 + down * 0.2
			a[ARM_L] = Vector3(0.3 + 1.75 * h, 0, 0.16)
			a[ARM_R] = Vector3(0.3 + 1.75 * h, 0, -0.16)
			a[FORE_L].x = 0.75 - 0.35 * k
			a[FORE_R].x = 0.75 - 0.35 * k
			a[HAND_L].x = k * 0.9
			a[HAND_R].x = k * 0.9
			f.merge({"open": 0.2 + 0.4 * k, "wide": 1.1, "smile": 0.2 + 0.7 * k, "lid": 0.12, "angry": 0.25 * h - 0.3 * k, "eye": Vector2(0, 0.2)}, true)
		"lift", "drop":                             # in die Hocke, zupacken, hochstemmen, oben ausbalancieren
			var q := work if pose == "lift" else 1.0 - work
			var bend := smoothstep(0.0, 0.3, q) * (1.0 - smoothstep(0.42, 0.78, q))
			var high := smoothstep(0.48, 0.88, q)
			var shake := sin(_t * 26.0) * 0.05 * bend + sin(_t * 9.0) * 0.06 * high
			a[HIPS].x = -0.42 * bend + 0.04 * high
			a[TORSO] = Vector3(-0.6 * bend + 0.12 * high, 0, shake)
			a[HEAD] = Vector3(0.55 * bend, 0, -shake)
			a[LEG_L] = Vector3(1.6 * bend + 0.1, 0, -0.16 - 0.22 * bend)
			a[LEG_R] = Vector3(1.6 * bend + 0.1, 0, 0.16 + 0.22 * bend)
			a[SHIN_L].x = -1.75 * bend - 0.2
			a[SHIN_R].x = -1.75 * bend - 0.2
			a[FOOT_L].x = 0.55 * bend + 0.1
			a[FOOT_R].x = 0.55 * bend + 0.1
			a[ARM_L] = Vector3(0.35 + 0.85 * bend + 2.35 * high, 0, 0.12 - 0.3 * high)
			a[ARM_R] = Vector3(0.35 + 0.85 * bend + 2.35 * high, 0, -0.12 + 0.3 * high)
			a[FORE_L].x = 0.35 + 0.8 * smoothstep(0.35, 0.6, q) * (1.0 - high)
			a[FORE_R].x = a[FORE_L].x
			a[HAND_L].x = 0.7 * high
			a[HAND_R].x = 0.7 * high
			_reach = 1.0 + 0.3 * high
			f.merge({"open": 0.2 + 0.45 * bend, "wide": 1.15, "smile": -0.3 + high, "lid": 0.1 + 0.6 * bend * float(q > 0.3), "angry": 0.4 * bend, "brow": 0.02 * high, "eye": Vector2(0, 0.6 * bend - 0.7 * high)}, true)
	if pose in ["idle", "run", "sleep"] and carry: _carry(f)
	_react(f)
	_loose(wind)
	_looks_around(dt)
	_notice(dt)
	var q2 := minf(dt * 13.0, 1.0)
	for k: String in f: _face[k] = lerp(_face[k], f[k], q2)

func _carry(f: Dictionary) -> void:
	var a := _a
	var sway := sin(_phase) * minf(speed * 0.05, 0.3)
	if carry & 1:                          # der Eimer zieht nach rechts, links rudert dagegen
		a[ARM_R] = Vector3(sway * 0.5, 0, 0.3)
		a[FORE_R] = Vector3(0.3, 0, 0)
		a[HAND_R] = Vector3.ZERO
		a[HIPS].z -= 0.05
		a[TORSO].z += 0.2 + absf(sway) * 0.15
		a[HEAD].z -= 0.1
		a[ARM_L] = Vector3(0, 0, -0.95 + sway * 0.6)
		a[FORE_L] = Vector3(0.1, 0, -0.35)
		f.merge({"open": 0.18 + absf(sway) * 0.4, "smile": 0.0, "angry": 0.12}, true)
	if carry & 2:                          # Laibe auf dem Kopf: der Kopf bleibt ruhig, der Körper schlenkert drunter
		a[ARM_L] = Vector3(0.0, 0, -2.62)
		a[FORE_L] = Vector3(0, 0, 0.62)
		if not carry & 1:
			a[ARM_R] = Vector3(0.0, 0, 2.62)
			a[FORE_R] = Vector3(0, 0, -0.62)
		_reach = 1.5
		a[HIPS].z += sin(_phase) * 0.08
		a[HEAD] = -(a[HIPS] + a[TORSO])
		a[HEAD].x += 0.05
		f.merge({"open": 0.2, "wide": 0.9, "smile": 0.2, "brow": 0.02, "lid": 0.0, "eye": Vector2(sin(_t * 1.7) * 0.4, -0.75)}, true)

## Umhang, Zöpfe, Hutspitze, Glocke: hängen nach unten und wehen im Fahrtwind
func _loose(wind: float) -> void:
	var a := _a
	var pitch := a[HIPS].x + a[TORSO].x
	var gust := minf(wind * 0.05, 1.15)
	var fl := sin(_t * (5.0 + wind * 0.55))
	a[CAPE1] = Vector3(-0.04 - gust - minf(pitch, 0.0) * -0.9 - fl * 0.05 * (0.4 + gust), 0, sin(_t * 3.1) * 0.03)
	a[CAPE2] = Vector3(-gust * 0.35 + sin(_t * (5.0 + wind * 0.55) - 1.1) * (0.05 + gust * 0.28), 0, sin(_t * 4.3) * 0.04)
	if pose in ["slide", "lie"]:
		a[CAPE1] = Vector3(-0.06 - gust * 0.3 + fl * 0.04, 0, 0)
	elif pose in ["sit", "sleep"]:
		a[CAPE1].x = -0.35
		a[CAPE2].x = -1.1
	elif pose == "milk":
		a[CAPE1].x = -0.45
		a[CAPE2].x = -0.35
	elif pose in ["lift", "drop", "lever"]: a[CAPE1].x = minf(-pitch * -0.75, -0.05)
	var hang := -(pitch + a[HEAD].x) * 0.85
	for i in [BRAID_R, BRAID_L]: a[i] = Vector3(hang - gust * 0.9 + fl * 0.12 * gust, 0, (0.06 + gust * 0.12) * (1.0 if i == BRAID_R else -1.0) - a[HEAD].z * 0.8)
	a[TIP] = Vector3((0.05 + gust * 0.4) * (1.0 if look.get("hat") != "zwerg" else -0.4) + fl * 0.05, 0, -a[HEAD].z * 0.5 + sin(_t * 2.3) * 0.03)
	if look.get("hat") == "klorolle": a[TIP].x = -(0.05 + gust * 0.9) - fl * 0.1 * (0.5 + gust)
	a[BELL] = Vector3(maxf(-pitch, 0.0) + fl * 0.03, 0, sin(_phase) * minf(speed * 0.03, 0.25))

## Kleine Marotten beim Rumstehen: gähnen, am Kopf kratzen, auf den Zehen wippen, umschauen
func _fidgets(dt: float, f: Dictionary) -> void:
	_fidget_t += dt
	if _fidget == 0:
		if _fidget_t < 0.0 or carry: return
		_fidget = randi_range(1, 5 if star == self else 4)
		_fidget_t = 0.0
	var a := _a
	var u: float = _fidget_t / ([2.6, 2.2, 1.8, 2.4, 2.2][_fidget - 1] as float)
	if u >= 1.0 or carry:
		_fidget = 0
		_fidget_t = -randf_range(5.0, 11.0)
		return
	var on := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u))
	match _fidget:
		1:                                     # strecken und gähnen
			a[ARM_R] = a[ARM_R].lerp(Vector3(0.2, 0, 2.7), on)
			a[ARM_L] = a[ARM_L].lerp(Vector3(-0.1, 0, -2.3), on)
			a[FORE_L] = a[FORE_L].lerp(Vector3(0, 0, 1.3), on)
			a[TORSO].x += 0.22 * on
			a[HEAD].x += 0.25 * on
			_hop = 0.0
			f.merge({"open": 1.1 * on, "wide": lerpf(1.0, 0.7, on), "lid": maxf(_mood[0], on * 0.95), "brow": 0.02 * on}, true)
		2:                                     # am Kopf kratzen
			a[ARM_R] = a[ARM_R].lerp(Vector3(0.5, 0, 2.2), on)
			a[FORE_R] = a[FORE_R].lerp(Vector3(0.6, 0, -1.35 + sin(_t * 22.0) * 0.18), on)
			a[HEAD].z += 0.2 * on
			f.merge({"smile": -0.4 * on, "eye": Vector2(0.4, -0.7) * on, "brow": 0.015 * on}, true)
		3:                                     # auf den Zehen wippen, Hände hinten
			var up := absf(sin(u * PI * 3.0)) * on
			a[FOOT_R].x -= up * 0.55
			a[FOOT_L].x -= up * 0.55
			a[ARM_R] = a[ARM_R].lerp(Vector3(-0.55, 0, 0.1), on)
			a[ARM_L] = a[ARM_L].lerp(Vector3(-0.55, 0, -0.1), on)
			f.smile = lerpf(f.smile, 1.0, on)
		4:                                     # Hand über die Augen, ins Tal spähen
			var turn := sin(u * PI * 2.0) * 0.55
			a[ARM_R] = a[ARM_R].lerp(Vector3(1.75, 0, 0.75), on)
			a[FORE_R] = a[FORE_R].lerp(Vector3(1.55, 0, -1.0), on)
			a[HEAD] = a[HEAD].lerp(Vector3(-0.06, turn, 0), on)
			a[TORSO].y += turn * 0.4 * on
			f.merge({"lid": maxf(_mood[0], 0.3 * on), "eye": Vector2(-turn, 0.1)}, true)

		5:                                     # dreht sich zum Spieler um, winkt kurz und zwinkert
			var c := _to(get_viewport().get_camera_3d())
			var turn := clampf(c.x, -1.5, 1.5) * on
			a[HIPS].y -= turn * 0.15
			a[TORSO].y -= turn * 0.35
			a[HEAD] = a[HEAD].lerp(Vector3(0.08, -turn * 0.6, 0.12), on)
			a[ARM_R] = a[ARM_R].lerp(Vector3(0.25, 0, 2.0), on)
			a[FORE_R] = a[FORE_R].lerp(Vector3(0.3, 0, 0.35 + sin(_t * 12.0) * 0.5), on)
			if u > 0.45 and u < 0.5: _wink = 0.35
			f.merge({"open": 0.5 * on, "smile": 1.0, "wide": 1.15, "eye": Vector2(clampf(turn, -1.0, 1.0), -0.15), "brow": 0.015 * on}, true)

## Richtung zu etwas: x = Winkel nach rechts, y = Entfernung
func _to(n: Node3D) -> Vector2:
	if n == null or not is_inside_tree() or not n.is_inside_tree(): return Vector2(0, 999)
	var p := to_local(n.global_position)
	return Vector2(atan2(p.x, -p.z), n.global_position.distance_to(global_position))

## Wer rumsteht, bemerkt den Spieler: kurz staunen, dann mit den Augen folgen
func _notice(dt: float) -> void:
	_wow = maxf(_wow - dt, 0.0)
	_wink = maxf(_wink - dt, 0.0)
	_admire_t = maxf(_admire_t - dt, 0.0)
	if star == null or not is_instance_valid(star) or star == self or not pose in ["idle", "sit", "wave", "sleep"]:
		_seen = 0.0
		return
	var d := _to(star)
	var see := d.y < 7.0 * scale.x and absf(d.x) < 2.0
	if see and _seen <= 0.0 and pose != "sleep":
		_wow = 0.7
		bump(-0.6)
	_seen = move_toward(_seen, float(see), dt * 3.0)
	if _seen > 0.0: _gaze = _gaze.lerp(Vector2(clampf(d.x, -0.9, 0.9), 0.0), _seen)

func _react(f: Dictionary) -> void:
	if _seen > 0.0:
		if pose == "sleep":                    # schläft gar nicht richtig
			if _to(star).y < 3.5 * scale.x: f.merge({"smile": 0.8, "eye": _gaze}, true)
		else:
			_a[HEAD].y -= _gaze.x * 0.3 * _seen
			f.eye = _gaze
			f.smile = maxf(f.smile, 0.7 * _seen)
			if _wow > 0.0: f.merge({"brow": 0.04, "open": 0.7, "lid": 0.0, "wide": 0.85}, true)
	if _admire_t > 0.0 and pose in ["idle", "dance", "wave", "sit"]:
		var k := smoothstep(0.0, 0.25, _admire_t)
		_a[HEAD] += Vector3(-_admire.y * 0.3, -_admire.x * 0.6, 0) * k
		f.merge({"eye": _admire, "lid": 0.0, "brow": 0.025, "smile": 1.0, "open": 0.55}, true)

func _dance(f: Dictionary) -> void:
	var a := _a
	var d := _t * 8.0
	var s := sin(d)
	var c := cos(d)
	var step := int(_t * 8.0 / TAU / 4.0) % 3
	_hop = maxf(-cos(d * 2.0), 0.0) * 0.05
	a[HEAD] = Vector3(0.06 + cos(d * 2.0) * 0.12, 0, -s * 0.2)
	f.merge({"open": 0.6 + 0.2 * cos(d * 2.0), "wide": 1.18, "smile": 1.0, "brow": 0.025, "lid": 0.75 if step == 1 else 0.0, "eye": Vector2.ZERO}, true)
	match step:
		0:                                     # Arme hoch, Hüfte links, Hüfte rechts
			a[HIPS] = Vector3(0, s * 0.35, s * 0.2)
			a[TORSO] = Vector3(0.05, -s * 0.5, -s * 0.24)
			a[LEG_L] = Vector3(maxf(s, 0.0) * 0.95, 0, -0.14 - s * 0.2)
			a[LEG_R] = Vector3(maxf(-s, 0.0) * 0.95, 0, 0.14 - s * 0.2)
			a[SHIN_L].x = -maxf(s, 0.0) * 1.35 - 0.12
			a[SHIN_R].x = -maxf(-s, 0.0) * 1.35 - 0.12
			a[ARM_L] = Vector3(0.1, 0, -2.35 - s * 0.55)
			a[ARM_R] = Vector3(0.1, 0, 2.35 - s * 0.55)
			a[FORE_L].z = -0.2 - c * 0.45
			a[FORE_R].z = 0.2 - c * 0.45
		1:                                     # Schuhplattler: Knie hoch, Hand drauf
			var l := maxf(s, 0.0)
			var r := maxf(-s, 0.0)
			a[HIPS] = Vector3(0.05, 0, s * 0.1)
			a[TORSO] = Vector3(-0.12, s * 0.25, -s * 0.12)
			a[LEG_L] = Vector3(l * 1.75, 0, -0.1 - l * 0.3)
			a[LEG_R] = Vector3(r * 1.75, 0, 0.1 + r * 0.3)
			a[SHIN_L].x = -l * 1.9 - 0.12
			a[SHIN_R].x = -r * 1.9 - 0.12
			a[ARM_R] = Vector3(0.35 + l * 0.9, 0, 0.5 - l * 0.7 + r * 1.6)
			a[ARM_L] = Vector3(0.35 + r * 0.9, 0, -0.5 + r * 0.7 - l * 1.6)
			a[FORE_R].x = 0.4
			a[FORE_L].x = 0.4
		2:                                     # Rührlöffel: Fäuste kreisen vor dem Bauch, Knie federn
			var b := absf(s)
			a[HIPS] = Vector3(-0.12, sin(d * 0.5) * 0.55, s * 0.12)
			a[TORSO] = Vector3(-0.08, sin(d * 0.5) * 0.3, -s * 0.14)
			for i in [LEG_L, LEG_R]: a[i] = Vector3(0.35 + b * 0.35, 0, -0.18 if i == LEG_L else 0.18)
			for i in [SHIN_L, SHIN_R]: a[i].x = -0.5 - b * 0.55
			for i in [FOOT_L, FOOT_R]: a[i].x = 0.24 + b * 0.2
			a[ARM_L] = Vector3(1.05 + sin(d * 1.5) * 0.4, 0, 0.2)
			a[ARM_R] = Vector3(1.05 - sin(d * 1.5) * 0.4, 0, -0.2)
			a[FORE_L] = Vector3(1.25 + cos(d * 1.5) * 0.45, 0, 0.35)
			a[FORE_R] = Vector3(1.25 - cos(d * 1.5) * 0.45, 0, -0.35)

func _looks_around(dt: float) -> void:
	_gaze_in -= dt
	if _gaze_in <= 0.0:
		_gaze_in = randf_range(0.7, 2.8)
		_gaze = Vector2(randf_range(-0.9, 0.9), randf_range(-0.35, 0.3)) if randf() < 0.62 else Vector2.ZERO
	_blink -= dt
	if _blink < -0.16: _blink = randf_range(1.6, 4.8) if randf() < 0.82 else 0.09

## Gesicht: Lider, Pupillen, Brauen, Mund
func _mimic(_dt: float) -> void:
	var shut := sin(clampf(-_blink / 0.16, 0.0, 1.0) * PI) if _blink < 0.0 else 0.0
	var lid := maxf(clampf(_face.lid, 0.0, 1.0), shut)
	var eye := Quaternion.from_euler(Vector3(-_face.eye.y * 0.3, -_face.eye.x * 0.34, 0))
	for s in ["R", "L"]:
		var m := 1.0 if s == "R" else -1.0
		var l := lid
		if s == "L" and _wink > 0.0: l = 1.0
		elif s == "R" and pose == "sleep" and _seen > 0.0: l = 0.35
		_sk.set_bone_pose_scale(_id["lid" + s], Vector3(1, lerpf(0.03, 1.0, l), lerpf(0.88, 1.0, l)))
		_sk.set_bone_pose_rotation(_id["eye" + s], eye)
		_sk.set_bone_pose_position(_id["brow" + s], _sk.get_bone_rest(_id["brow" + s]).origin + Vector3(0, 0.02 + _face.brow * 1.12 + _mood[1 if s == "R" else 2] - lid * 0.012 - absf(_face.angry) * 0.012 * float(_face.angry > 0.0), 0))
		_sk.set_bone_pose_rotation(_id["brow" + s], Quaternion.from_euler(Vector3(0, 0, _face.angry * m)))
	var o: float = _face.open
	var up := 0.112 * (0.93 - clampf(o, 0.0, 1.4) * 0.93)         # Kiefer zu = Unterlippe hoch
	var base := _sk.get_bone_rest(_id.mouth).origin
	var w: float = _face.wide
	_sk.set_bone_pose_position(_id.mouth, base)
	_sk.set_bone_pose_position(_id.jaw, base + Vector3(0, up, -up * 0.2))
	_sk.set_bone_pose_position(_id.grin, base - Vector3(0, (1.0 - clampf(_face.smile, -1.0, 1.0)) * 0.038, 0))
	_sk.set_bone_pose_scale(_id.grin, Vector3(w, 1, 1))
	_sk.set_bone_pose_scale(_id.mouth, Vector3(w, 1, 1))
	_sk.set_bone_pose_scale(_id.jaw, Vector3(w * lerpf(1.0, 0.92, clampf(o, 0.0, 1.0)), 1, 1))

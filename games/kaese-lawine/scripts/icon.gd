class_name Icon
extends Control
## Kleine Bilder aus Grundformen, gezeichnet auf einem Feld von 64 x 64.

const Y := Color("ffd25a")
const W := Color("f7f3ea")
const K := Color("2b2430")
const G := Color("8d94a3")
const R := Color("e0523f")
const B := Color("5aa9e8")
const N := Color("66c266")
const H := Color("b5793f")
const P := Color("ff9fb5")
var id := ""
var dim := false:
	set(v):
		if v != dim:
			dim = v
			queue_redraw()

static func make(i: String, px: float) -> Icon:
	var n := Icon.new()
	n.id = i
	n.custom_minimum_size = Vector2(px, px)
	n.size = Vector2(px, px)
	n.pivot_offset = Vector2(px, px) / 2
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.size_flags_vertical = SIZE_SHRINK_CENTER
	return n

func _c(x: float, y: float, r: float, c: Color) -> void: draw_circle(Vector2(x, y), r, c, true, -1.0, true)
func _r(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(x, y, w, h), c)
func _l(a: float, b: float, c: float, d: float, w: float, col: Color) -> void: draw_line(Vector2(a, b), Vector2(c, d), col, w, true)
func _p(a: Array, c: Color) -> void:
	var v := PackedVector2Array()
	for i in a.size() / 2: v.append(Vector2(a[i * 2], a[i * 2 + 1]))
	draw_colored_polygon(v, c)
func _e(x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var v := PackedVector2Array()
	for i in 24: v.append(Vector2(x + cos(i * TAU / 24) * rx, y + sin(i * TAU / 24) * ry))
	draw_colored_polygon(v, c)
func _arc(x: float, y: float, r: float, a: float, b: float, w: float, c: Color) -> void: draw_arc(Vector2(x, y), r, deg_to_rad(a), deg_to_rad(b), 24, c, w, true)

func _cow(c: Color, spot: Color) -> void:
	_e(10, 24, 8, 5, c)
	_e(54, 24, 8, 5, c)
	_p([17, 14, 14, 4, 24, 12], Y)
	_p([47, 14, 50, 4, 40, 12], Y)
	_e(32, 29, 17, 19, c)
	_e(24, 21, 7, 8, spot)
	_e(32, 45, 15, 10, P)
	_c(26, 45, 2.5, K)
	_c(38, 45, 2.5, K)
	_c(25, 28, 3, K)
	_c(39, 28, 3, K)

func _wedge(c: Color) -> void:
	_p([5, 34, 48, 14, 59, 34], c.lightened(0.25))
	_r(5, 34, 54, 18, c)
	for h in [[17, 42, 4], [34, 45, 3], [47, 40, 4.5]]: _c(h[0], h[1], h[2], c.darkened(0.25))

func _house(x: float, w: float, top: float, wall: Color, roof: Color) -> void:
	_r(x, top + 14, w, 56 - top - 14, wall)
	_p([x - 4, top + 15, x + w / 2, top, x + w + 4, top + 15], roof)

func _bot(c: Color) -> void:
	_l(32, 6, 32, 16, 3, G)
	_c(32, 6, 4, R)
	_r(14, 15, 36, 26, c)
	_r(19, 21, 26, 11, K)
	_c(26, 26.5, 3.5, Color("7dffb0"))
	_c(38, 26.5, 3.5, Color("7dffb0"))

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / 64.0)
	match id:
		"kuh": _cow(W, K)
		"rasse":
			_cow(Color("ffcf4a"), Color("e09a1e"))
			_p([20, 13, 18, 0, 27, 6, 32, -2, 37, 6, 46, 0, 44, 13], Y)
		"eimer":
			_arc(32, 24, 19, 180, 360, 3, G)
			_p([10, 22, 54, 22, 47, 58, 17, 58], G)
			_e(32, 22, 22, 7, W)
			_l(20, 38, 45, 38, 3, G.darkened(0.3))
		"robo":
			_bot(G)
			_r(20, 41, 24, 14, G.darkened(0.2))
			_p([48, 44, 60, 44, 58, 58, 50, 58], W)
		"kessel":
			_l(4, 24, 60, 24, 4, G)
			_c(32, 34, 22, Color("4a4654"))
			_e(32, 23, 22, 7, Color("fff0b0"))
			_l(38, 24, 50, 4, 5, H)
			for i in 3: _p([18 + i * 10, 62, 23 + i * 10, 48, 28 + i * 10, 62], Color("ff8a2a"))
		"senn":
			_c(15, 18, 11, G)
			_c(49, 18, 11, G)
			_c(15, 18, 6, P)
			_c(49, 18, 6, P)
			_e(32, 36, 19, 18, G)
			_c(25, 33, 3, K)
			_c(39, 33, 3, K)
			_c(32, 43, 4, P)
			_r(20, 6, 24, 13, W)
			_e(32, 6, 15, 6, W)
		"sort", "cheese": _wedge(Y)
		"rezept":
			_r(12, 6, 38, 50, W)
			_r(12, 6, 7, 50, R)
			for i in 4: _l(24, 17 + i * 9, 44, 17 + i * 9, 3, G)
			_c(44, 50, 9, Y)
		"extra":
			for a in [[20, 44, 16], [46, 46, 12], [36, 20, 13]]:
				_c(a[0], a[1], a[2], R)
				_c(a[0], a[1], a[2] - 3.5, Y)
		"size":
			_c(32, 32, 27, R)
			_c(32, 32, 22, Y)
			for h in [[24, 24, 5], [42, 30, 6], [28, 43, 4]]: _c(h[0], h[1], h[2], Y.darkened(0.25))
		"speed":
			for i in 3: _l(4, 20 + i * 12, 20 - i * 3, 20 + i * 12, 4, B)
			_c(40, 32, 20, R)
			_c(40, 32, 16, Y)
			_c(34, 28, 4, Y.darkened(0.25))
			_c(46, 38, 4, Y.darkened(0.25))
		"rind":
			_p([32, 4, 56, 13, 52, 40, 32, 60, 12, 40, 8, 13], R)
			_p([32, 11, 49, 18, 46, 37, 32, 51, 18, 37, 15, 18], Y)
		"helper":
			_bot(Color("6fb3f0"))
			_c(32, 54, 14, Y)
			_c(28, 52, 3, Y.darkened(0.25))
		"kitempo":
			_p([32, 2, 46, 20, 46, 42, 18, 42, 18, 20], W)
			_c(32, 24, 6, B)
			_p([18, 30, 8, 48, 18, 44], R)
			_p([46, 30, 56, 48, 46, 44], R)
			_p([22, 43, 42, 43, 32, 62], Color("ff9a2e"))
		"kihirn", "fahrschule":
			_p([32, 10, 62, 24, 32, 38, 2, 24], K.lightened(0.15))
			_p([16, 32, 32, 40, 48, 32, 48, 46, 32, 53, 16, 46], B)
			_l(56, 26, 56, 46, 3, Y)
			_c(56, 48, 4, Y)
		"leitung":
			_l(6, 14, 34, 14, 11, G)
			_l(33, 9, 33, 40, 11, G)
			_l(8, 12, 32, 12, 3, W)
			_r(24, 36, 18, 6, G.darkened(0.3))
			_r(25, 4, 16, 6, R)
			_e(33, 48, 4, 7, W)
			_e(33, 58, 17, 5, W)
		"presse":
			_r(8, 6, 7, 52, G)
			_r(49, 6, 7, 52, G)
			_r(6, 4, 52, 10, G.darkened(0.25))
			_r(28, 12, 8, 18, W)
			_r(17, 28, 30, 7, R)
			_r(18, 37, 28, 13, Y)
			_r(6, 52, 52, 8, G.darkened(0.25))
			for x in [14, 32, 50]: _c(x, 5, 5, W)
		"hebel":
			_r(8, 52, 48, 8, H)
			_r(12, 14, 7, 40, H)
			_r(24, 38, 24, 14, Y)
			_r(22, 31, 28, 6, G)
			_l(36, 32, 36, 20, 6, G)
			_l(15, 22, 60, 12, 6, H)
			_c(58, 12, 6, R)
		"band":
			_r(12, 40, 40, 16, G.darkened(0.35))
			for x in [12, 32, 52]:
				_c(x, 48, 9, K)
				_c(x, 48, 4.5, G)
			_l(8, 38, 56, 38, 4, G)
			for x in [20, 44]:
				_c(x, 25, 11, R)
				_c(x, 25, 8, Y)
		"tragen":
			_c(32, 20, 16, R)
			_c(32, 20, 12, Y)
			_c(28, 17, 3, Y.darkened(0.25))
			_c(37, 24, 3.5, Y.darkened(0.25))
			_l(10, 60, 14, 38, 8, B)
			_l(54, 60, 50, 38, 8, B)
			_c(16, 34, 6, Color("f2c49b"))
			_c(48, 34, 6, Color("f2c49b"))
		"linien":
			for i in 3:
				_l(6, 16 + i * 18, 58, 16 + i * 18, 6, G)
				_c(18 + i * 13, 9 + i * 18, 8, R)
				_c(18 + i * 13, 9 + i * 18, 5.5, Y)
		"auto":
			_gear(32, 32, 21, Color("7dffb0"))
			_c(32, 32, 8, Color("26242f"))
		"hand":
			var s := Color("f2c49b")
			for x in [[20, 18], [29, 12], [38, 14], [46, 22]]: _l(x[0], x[1], x[0], 40, 8, s)
			for x in [[20, 18], [29, 12], [38, 14], [46, 22]]: _c(x[0], x[1], 4, s)
			_c(33, 44, 17, s)
			_l(12, 32, 22, 46, 8, s)
			_c(12, 32, 4, s)
		"raw":
			_p([10, 30, 54, 30, 48, 56, 16, 56], H)
			for a in [[20, 28, 8], [33, 24, 10], [45, 28, 8]]: _c(a[0], a[1], a[2], W)
		"done":
			_c(32, 32, 26, R)
			_c(32, 32, 20, Y)
			for h in [[24, 24, 4], [42, 30, 5], [28, 42, 4]]: _c(h[0], h[1], h[2], Y.darkened(0.25))
		"stall":
			_house(10, 44, 6, R, W)
			_r(24, 34, 16, 22, W)
			_l(24, 34, 40, 56, 3, R)
			_l(40, 34, 24, 56, 3, R)
		"molkerei":
			_p([24, 6, 40, 6, 40, 18, 48, 30, 48, 58, 16, 58, 16, 30, 24, 18], W)
			_r(16, 36, 32, 13, B)
			_r(23, 3, 18, 6, B)
		"windrad":
			_p([29, 28, 35, 28, 38, 60, 26, 60], W)
			for i in 3:
				var a := deg_to_rad(-90.0 + i * 120.0)
				_l(32, 26, 32 + cos(a) * 24, 26 + sin(a) * 24, 6, B)
			_c(32, 26, 5, Y)
		"keller":
			_c(32, 34, 25, G)
			_r(7, 34, 50, 24, G)
			_c(32, 36, 17, K)
			_r(15, 36, 34, 22, K)
			_c(32, 46, 11, Y)
		"seilbahn":
			_l(2, 18, 62, 6, 3, K.lightened(0.3))
			_l(32, 12, 32, 26, 3, G)
			_r(12, 25, 40, 28, R)
			_r(17, 30, 13, 11, B)
			_r(34, 30, 13, 11, B)
		"fabrik":
			_r(44, 8, 9, 30, G)
			_c(50, 6, 6, W)
			_p([6, 58, 6, 28, 20, 36, 20, 28, 34, 36, 34, 28, 58, 40, 58, 58], H)
			for i in 3: _r(12 + i * 15, 44, 9, 8, Y)
		"boerse":
			_l(8, 6, 8, 58, 3, W)
			_l(6, 57, 60, 57, 3, W)
			for i in 3: _r(15 + i * 14, 44 - i * 9, 9, 12 + i * 9, N)
			_l(12, 34, 28, 26, 4, Y)
			_l(28, 26, 54, 6, 4, Y)
		"wellness":
			_cow(W, H)
			_c(25, 28, 7, N)
			_c(39, 28, 7, N)
			_c(25, 28, 4.5, Color("d8f5b8"))
			_c(39, 28, 4.5, Color("d8f5b8"))
		"bahnhof":
			_r(14, 6, 36, 42, R)
			_r(20, 12, 24, 14, B)
			_c(22, 38, 4, Y)
			_c(42, 38, 4, Y)
			_l(18, 48, 8, 61, 4, G)
			_l(46, 48, 56, 61, 4, G)
			_l(12, 55, 52, 55, 3, G)
		"labor":
			_p([26, 6, 38, 6, 38, 24, 56, 56, 8, 56, 26, 24], W)
			_p([19, 38, 45, 38, 53, 54, 11, 54], N)
			_c(28, 46, 3, W)
			_c(38, 49, 2.5, W)
		"roboter":
			_bot(Color("d98a4a"))
			_gear(32, 50, 13, G)
		"tempel":
			_p([32, 4, 60, 22, 4, 22], Y)
			for i in 4: _r(9 + i * 13, 24, 7, 26, W)
			_r(5, 50, 54, 8, Y)
		"rakete":
			_p([32, 0, 43, 16, 43, 44, 21, 44, 21, 16], Y)
			_c(32, 22, 5, B)
			_p([21, 30, 10, 48, 21, 44], R)
			_p([43, 30, 54, 48, 43, 44], R)
			_p([25, 45, 39, 45, 32, 63], Color("ff7a2a"))
		"hammer":
			_l(14, 58, 40, 24, 8, H)
			_p([20, 14, 32, 2, 58, 28, 46, 40], G)
			_p([20, 14, 32, 2, 37, 7, 25, 19], G.lightened(0.35))
			_c(14, 58, 4, H)
		"griff":
			_e(32, 12, 18, 13, P)
			_l(24, 20, 24, 40, 9, P)
			_l(40, 20, 40, 34, 9, P)
			_l(6, 40, 24, 38, 9, Color("f2c49b"))
			_l(6, 48, 24, 46, 9, Color("f2c49b"))
			_c(24, 57, 5, W)
			_c(24, 47, 3, W)
		"loeffel":
			_l(16, 56, 40, 24, 7, H)
			_e(44, 18, 14, 14, H)
			_e(44, 18, 9, 9, H.darkened(0.3))
			_c(16, 56, 3.5, H)
		"trage":
			_arc(32, 30, 20, 180, 360, 5, H)
			_c(24, 26, 10, Y)
			_c(40, 26, 10, Y.darkened(0.12))
			_p([8, 32, 56, 32, 49, 58, 15, 58], H)
			_l(12, 41, 52, 41, 3, H.darkened(0.3))
			_l(14, 50, 50, 50, 3, H.darkened(0.3))
		"stiefel":
			_p([18, 6, 38, 6, 38, 34, 58, 42, 58, 52, 16, 52], H)
			_r(14, 52, 46, 7, K)
			_r(16, 4, 24, 8, R)
			for i in 3: _l(30, 20 + i * 8, 40, 20 + i * 8, 3, W)
		"polster":
			_e(32, 40, 28, 16, B)
			_e(32, 32, 24, 12, B.lightened(0.25))
			_l(12, 44, 52, 44, 3, W)
			_c(32, 14, 11, R)
			_c(32, 14, 8, Y)
		"laterne":
			_r(29, 24, 6, 34, K)
			_r(20, 56, 24, 6, K)
			_p([20, 8, 44, 8, 40, 28, 24, 28], Y)
			_p([17, 9, 32, 0, 47, 9], K)
		"kuebel":
			for a in [[20, 20, R], [44, 20, P], [32, 12, Y]]:
				_l(a[0], a[1], 32, 38, 3, N)
				_c(a[0], a[1], 9, a[2])
				_c(a[0], a[1], 3.5, W)
			_p([12, 36, 52, 36, 45, 60, 19, 60], H)
		"zaun":
			for i in 4: _p([8 + i * 14, 58, 8 + i * 14, 16, 12 + i * 14, 9, 16 + i * 14, 16, 16 + i * 14, 58], H)
			_l(2, 26, 62, 26, 5, H.darkened(0.25))
			_l(2, 46, 62, 46, 5, H.darkened(0.25))
		"weg":
			_p([22, 4, 42, 4, 60, 60, 4, 60], G.darkened(0.2))
			for a in [[32, 13, 7], [25, 28, 8], [41, 30, 7], [18, 49, 9], [34, 48, 7], [48, 50, 7]]: _e(a[0], a[1], a[2], a[2] * 0.6, W.darkened(0.12))
		"tor":
			_r(6, 18, 9, 42, W)
			_r(49, 18, 9, 42, W)
			_arc(32, 26, 22, 180, 360, 9, R)
			_c(32, 8, 8, Y)
		"denkmal":
			_r(10, 50, 44, 10, G)
			_r(18, 40, 28, 10, G.lightened(0.2))
			_c(32, 22, 18, G.lightened(0.35))
			for h in [[26, 17, 3.5], [39, 24, 4], [28, 30, 3]]: _c(h[0], h[1], h[2], G.darkened(0.2))
		"coin", "gold":
			_c(32, 32, 26, Color("d98a1e"))
			_c(32, 32, 21, Y)
			_c(26, 27, 4.5, Color("d98a1e"))
			_c(39, 35, 5.5, Color("d98a1e"))
		"milk":
			_p([22, 4, 42, 4, 42, 14, 50, 26, 50, 60, 14, 60, 14, 26, 22, 14], W)
			_r(14, 34, 36, 14, B)
		"goal":
			_l(14, 4, 14, 60, 4, H)
			_p([16, 6, 56, 16, 16, 30], R)
		"shop":
			_r(10, 28, 44, 30, W)
			_r(26, 38, 12, 20, H)
			for i in 5: _p([6 + i * 10.4, 28, 16.4 + i * 10.4, 28, 15 + i * 9, 8, 8 + i * 9, 8], R if i % 2 == 0 else W)
		"shirt": _p([22, 8, 42, 8, 60, 20, 52, 32, 46, 28, 46, 58, 18, 58, 18, 28, 12, 32, 4, 20], B)
		"friends":
			for a in [[20, 24, N], [44, 24, B]]:
				_c(a[0], a[1], 10, a[2])
				_e(a[0], 50, 15, 14, a[2])
		"trophy":
			_arc(32, 20, 21, 0, 180, 5, Color("d98a1e"))
			_p([16, 6, 48, 6, 44, 32, 32, 40, 20, 32], Y)
			_r(29, 38, 6, 12, Color("d98a1e"))
			_r(18, 50, 28, 8, Y)
		"gear": _gear(32, 32, 24, Color("c4cad6"))
		"star":
			var v: Array = []
			for i in 10:
				var a := deg_to_rad(-90.0 + i * 36.0)
				v.append_array([32 + cos(a) * (28 if i % 2 == 0 else 12), 33 + sin(a) * (28 if i % 2 == 0 else 12)])
			_p(v, Y)
		"lock":
			_arc(32, 26, 13, 180, 360, 6, G)
			_r(14, 28, 36, 28, G)
			_c(32, 40, 5, K)
		"down": _p([6, 14, 58, 14, 32, 54], Y)
		_: _wedge(Y)
	draw_set_transform(Vector2.ZERO)
	self_modulate = Color(0.45, 0.45, 0.5, 0.7) if dim else Color.WHITE

func _gear(x: float, y: float, r: float, c: Color) -> void:
	for i in 4:
		var a := i * PI / 4
		_l(x - cos(a) * r * 1.2, y - sin(a) * r * 1.2, x + cos(a) * r * 1.2, y + sin(a) * r * 1.2, r * 0.4, c)
	_c(x, y, r, c)
	_c(x, y, r * 0.42, K)

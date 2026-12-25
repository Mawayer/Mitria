class_name City
extends World
## Parasol, the first city, under the last great umbrella: a round square, houses with umbrella roofs, a market street
## up from the quay, the shrine on its hill, a green for the washing, half a boat in a yard. Nothing here can hurt him.

const RISE := 5.5             ## how high Shrine Hill is
const HILL := Vector2(0, -35)
const GREAT := 17.5           ## the top of the great umbrella
const QUAY := Rect2(-5.2, 36.0, 10.4, 20.5)
const WALLS := ["fbeed2", "fde2c8", "dcebf2", "e6f0d6", "f8dbd8", "f3e7f3"]
const WOOD := Color("7d4d2e")
const STONE := Color("cdc4b6")
const DARK := Color("8d857c")
const RUST := Color("d8452e")

var _yards: Array[Clay] = []  ## what stands still, in four meshes: one for each quarter of the city


func _init() -> void:
	id = "city"
	title = "Parasol"
	line = "Under the last great umbrella"
	song = "city"
	ground_paint = "ground_paved"
	mood = Color(1.0, 0.90, 0.76, 0.30)
	calm = 0.06
	arena = 40.0


func _out(x: float, z: float, r: float, a: float) -> float:
	var q := Vector2(absf(x) - QUAY.size.x * 0.5, absf(z - QUAY.get_center().y) - QUAY.size.y * 0.5)
	return minf(r - edge(a), maxf(q.x, q.y))


func _shape(x: float, z: float, r: float, a: float) -> float:
	var y := (0.16 * _noise.get_noise_2d(x * 0.06, z * 0.06) + 0.05) * smoothstep(13.0, 20.0, r)
	y += smoothstep(35.0, 43.0, r) * (0.5 + 0.5 * _noise.get_noise_2d(x * 0.08 + 9.0, z * 0.08)) * smoothstep(5.0, 9.0, absf(x))
	var hill := RISE * smoothstep(16.5, 9.5, Vector2(x, z).distance_to(HILL))
	if z < -13.0:
		hill = lerpf(RISE * clampf((-16.0 - z) / 10.5, 0.0, 1.0), hill, smoothstep(3.3, 4.6, absf(x)))
	return y * (1.0 if hill < 0.1 else 0.3) + hill


func _paved(x: float, z: float, r: float) -> float:
	var v := smoothstep(14.8, 14.2, r)
	if z > 8.0:
		v = maxf(v, smoothstep(4.2, 3.6, absf(x)) if z < 35.0 else 1.0 if absf(x) < 6.5 else 0.0)
	v = maxf(v, smoothstep(2.7, 2.1, absf(z)) * float(r < 40.5) * float(absf(x) > 8.0))
	v = maxf(v, smoothstep(3.5, 3.0, absf(x)) * float(z < -8.0 and z > -30.0))
	return maxf(v, smoothstep(7.6, 7.0, Vector2(x, z).distance_to(HILL)))


func _asleep(_x: float, _z: float, _r: float, v: float) -> float:
	return clampf(v * 1.3, 0.0, 0.95)


func _place() -> void:
	for k in 4:
		_yards.append(Clay.new())
	_great()
	_houses()
	_market()
	_quay()
	_shrine()
	_washing()
	_boatyard()
	_green()
	_people()
	_gate(-37.5, 0.0, PI * 0.5, "meadow", "Puddle Meadow", BLUE, Color("fff2a8"), Color("5cc6ff"))
	_gate(37.5, 0.0, -PI * 0.5, "grove", "The Grove", TEAL, Color("b8f0a0"), Color("1f8f6e"))
	_paths.clear()  # his streets are of stone
	for c: Clay in _yards:
		show_mesh(c.mesh(mats.thin))


## The mesh for things at (x, z), told to put them there. `turn` 0 looks south, to +z.
func _at(x: float, z: float, turn := 0.0, size := 1.0, up := 0.0) -> Clay:
	var c := _yards[(1 if x > 0.0 else 0) + (2 if z > 0.0 else 0)]
	c.place = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), on_land(x, z) + Vector3(0, up, 0))
	return c


func _roof(top: Vector3, r: float, col: Array, pattern := 1, throws := 20.5, ribs := 12, turn := 0.0) -> MeshInstance3D:
	var node := Umbrella.roof(r, col[0], col[1], col[2], pattern, ribs)
	add_child(node)
	node.transform = Transform3D(Basis(Vector3.UP, turn), top)
	pads.append([top, r * 0.97, throws, node, 0.0, 0.0])
	return node


static func _lit(col: Color) -> Color:
	return Color(col, 0.0)


# ---------------------------------------------------------------- the last great umbrella
func _great() -> void:
	var c := _at(0, 0)
	var bark := Color("6e4229")
	var pale := Color("b27a4c")
	# its foot: two rings of stone to sit on, and a root of carved wood
	c.lathe([[3.7, -0.5, DARK], [3.7, 0.30, STONE], [3.55, 0.36, STONE.lightened(0.15)], [2.7, 0.37, STONE]], 32)
	c.lathe([[2.75, 0.30, DARK], [2.75, 0.78, STONE], [2.62, 0.86, STONE.lightened(0.15)], [1.9, 0.87, STONE], [1.75, 0.7, DARK]], 28)
	isles.append([0.0, 0.0, 0.36, 3.6])
	c.lathe([[1.75, 0.6, bark], [1.50, 1.1, bark], [1.18, 2.2, pale], [1.02, 3.6, pale], [0.95, 4.6, bark]], 18)
	for y: float in [2.35, 4.7, 9.7]:
		var r := 1.22 if y < 3.0 else (1.02 if y < 6.0 else 0.80)
		c.lathe([[r - 0.1, y - 0.16, Color("e0a83e")], [r + 0.06, y - 0.12, Color("f2c256")], [r + 0.06, y + 0.12, Color("f2c256")], [r - 0.1, y + 0.16, Color("e0a83e")]], 18)
	c.lathe([[0.95, 4.6, pale], [0.80, 9.0, pale], [0.66, 13.5, bark], [0.44, GREAT - 0.3, bark]], 16)
	# a rope of straw with paper in it
	var rope := []
	for k in 19:
		var a := TAU * k / 18.0
		rope.append(Vector3(cos(a) * 1.28, 3.15 + 0.07 * sin(a * 6.0), sin(a) * 1.28))
	c.tube(rope, [0.12], Color("e8cf8c"), Color("d9b868"), 7)
	for k in 9:
		var a := TAU * k / 9.0
		c.box(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 1.36, 2.78, sin(a) * 1.36)), Vector3(0.03, 0.52, 0.20), Color("fffaf0"), Color("e8e4f0"))
	# the runner and the stretchers, as in every umbrella
	c.lathe([[0.82, 9.9, WOOD], [1.25, 10.2, WOOD], [1.25, 10.6, WOOD.lightened(0.1)], [0.78, 10.8, WOOD]], 18)
	for k in 12:
		var a := TAU * k / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		c.tube([out * 1.15 + Vector3(0, 10.4, 0), out * 4.4 + Vector3(0, 12.75, 0), out * 8.0 + Vector3(0, 14.95, 0)], [0.16, 0.13, 0.11], bark, pale, 6)
	rounds.append([0.0, 0.0, 1.75, -1.0, 15.0])
	rounds.append([0.0, 0.0, 2.65, -1.0, 0.86])
	_roof(Vector3(0, GREAT, 0), 15.5, [Color("f2694a"), Color("c33a3a"), Color("ffd98a")], 5, 24.0, 12, TAU / 24.0)
	_shades.append([0.0, 0.0, 14.5, 13.0, 0.62])
	# strings of lanterns from the shaft to the houses round the square
	var glow := [Color("ffd27a"), Color("ff9a6a"), Color("ffe9b0"), Color("9fe0ff"), Color("ffb3c8"), Color("b8f0b0")]
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var from := Vector3(cos(a) * 1.0, 8.6, sin(a) * 1.0)
		var to := Vector3(cos(a) * 17.4, 4.7, sin(a) * 17.4)
		var path := []
		for j in 11:
			var t := j / 10.0
			path.append(from.lerp(to, t) - Vector3(0, 1.5 * sin(PI * t), 0))
		c.tube(path, [0.022], Color("5a3a28"), Color("5a3a28"), 4)
		for j in range(1, 10):
			var p: Vector3 = path[j] - Vector3(0, 0.34, 0)
			var g: Color = glow[(j + k) % 6]
			c.lathe([[0.06, -0.24, WOOD], [0.17, -0.18, _lit(g)], [0.235, 0.0, _lit(g.lightened(0.35))], [0.17, 0.18, _lit(g)], [0.06, 0.24, WOOD], [0.0, 0.33, WOOD]], 8, Transform3D(Basis.IDENTITY, p))
		# the post the string ends at
		if k != 2 and k != 7:
			var foot := on_land(to.x, to.z)
			c.tube([foot - Vector3(0, 0.3, 0), foot + Vector3(0, 2.6, 0), Vector3(to.x, 4.9, to.z)], [0.11, 0.08, 0.06], WOOD, WOOD.lightened(0.15), 7)
			rounds.append([to.x, to.z, 0.2, -1.0, 4.0])


# ---------------------------------------------------------------- houses
func _houses() -> void:
	# round the square; the streets go through between them
	for a: Array in [[24, 22.5, 1.0, 0, RED, 0], [53, 24.0, 1.12, 1, GOLD, 1], [127, 24.0, 1.12, 1, TEAL, 2], [156, 22.5, 1.0, 0, PINK, 3], [203, 22.5, 1.05, 0, BLUE, 1], [232, 23.0, 1.0, 1, RED, 0], [308, 23.0, 1.0, 1, PLUM, 5], [337, 22.5, 1.05, 0, GOLD, 4]]:
		var t := deg_to_rad(a[0])
		_home(cos(t) * a[1], sin(t) * a[1], Vector3.ZERO, a[2], a[3], a[4], a[5])
	# and a second row behind them
	for a: Array in [[142, 35.0, 0.95, 2, RED, 0], [17, 35.0, 0.80, 0, BLUE, 3], [163, 35.5, 0.80, 0, GOLD, 1], [343, 35.5, 0.85, 1, TEAL, 0], [322, 36.5, 0.9, 2, BLUE, 2], [198, 35.5, 0.85, 1, PLUM, 4]]:
		var t := deg_to_rad(a[0])
		_home(cos(t) * a[1], sin(t) * a[1], Vector3.ZERO, a[2], a[3], a[4], a[5])


## A house: `floors` 0 is one round room, 1 has an upper room with a roof of its own, 2 is a tower.
func _home(x: float, z: float, looks_at: Vector3, size: float, floors: int, col: Array, paint_: int) -> void:
	var d := Vector2(looks_at.x - x, looks_at.z - z)
	var turn := atan2(d.x, d.y)
	var c := _at(x, z, turn + PI, size)
	var at := on_land(x, z)
	var wall := Color(WALLS[paint_])
	var low := wall.darkened(0.16)
	var trim: Color = col[1]
	var high := 2.6 if floors < 2 else 3.2
	c.lathe([[2.75, -0.8, DARK], [2.75, 0.30, STONE], [2.50, 0.36, STONE.darkened(0.1)], [2.45, 1.1, wall], [2.32, high, wall]], 22)
	c.lathe([[2.47, 0.95, trim], [2.50, 1.0, trim], [2.46, 1.10, trim], [2.40, 1.12, trim]], 22)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0 + PI * 0.5
		c.tube([Vector3(cos(a) * 2.50, 0.28, sin(a) * 2.50), Vector3(cos(a) * 2.35, high, sin(a) * 2.35)], [0.10], WOOD, WOOD, 5)
	_arch(c, 0.0, 2.53, 0.66, 1.72, WOOD.darkened(0.3), 0.05)
	_arch(c, 0.0, 2.59, 0.54, 1.57, trim.lerp(Color("a5673a"), 0.35), 0.08)
	_arch(c, 0.0, 2.63, 0.20, 0.42, _lit(Color("ffd98a")), 0.98)
	c.ball(Vector3(0.32, 0.85, -2.66), Vector3.ONE * 0.055, Color("f0c25a"))
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -2.95)), Vector3(1.6, 0.30, 0.7), STONE, DARK)
	for s: float in [-0.95, 0.95, 2.2, -2.2]:
		_arch(c, s, 2.50, 0.40, 0.80, WOOD, 1.02)
		_arch(c, s, 2.55, 0.29, 0.65, _lit(Color(1.0, 0.82, 0.46)), 1.09)
		c.box(Transform3D(Basis(Vector3.UP, -s), Vector3(sin(s) * 2.62, 1.0, -cos(s) * 2.62)), Vector3(0.95, 0.20, 0.26), WOOD.lightened(0.1), WOOD)
		for k in 4:
			var o := (k - 1.5) * 0.2
			c.ball(Vector3(sin(s) * 2.66 + cos(s) * o, 1.16, -cos(s) * 2.66 + sin(s) * o), Vector3(0.13, 0.11, 0.13), [Color("ff8aa4"), Color("fff2f0"), Color("ffcf4a"), Color("ff6a5a")][(k + paint_) % 4], Color("4f9a3e"), 6, 4)
	# a lantern by the door
	c.tube([Vector3(0.95, 2.12, -2.3), Vector3(1.0, 2.25, -2.75), Vector3(1.0, 2.12, -2.82)], [0.03], WOOD, WOOD, 5)
	c.lathe([[0.05, 1.62, WOOD], [0.15, 1.68, _lit(Color("ffb35a"))], [0.19, 1.85, _lit(Color("ffdf9a"))], [0.15, 2.02, _lit(Color("ffb35a"))], [0.05, 2.08, WOOD]], 8, Transform3D(Basis.IDENTITY, Vector3(1.0, 0, -2.82)))
	c.tube([Vector3(1.2, high - 0.5, 0.9), Vector3(1.35, high + 1.9, 1.0)], [0.24, 0.20], Color("a89a8a"), Color("c0b2a0"), 8)
	var ribs := 10 if floors == 0 else 12
	var top := high + 1.55
	if floors == 0:
		_roof(at + Vector3(0, top * size, 0), 4.1 * size, col, 1 + paint_ % 3, 20.5, ribs, turn)
	else:
		# the upper room stands through the first roof
		var up := high + 1.0
		var tall := 1.7 if floors == 1 else 2.6
		c.lathe([[1.62, high - 0.1, wall], [1.58, up + 0.5, wall], [1.50, up + tall, wall]], 18)
		for k in 6:
			var a := TAU * (k + 0.5) / 6.0 + PI * 0.5
			c.tube([Vector3(cos(a) * 1.62, high, sin(a) * 1.62), Vector3(cos(a) * 1.53, up + tall, sin(a) * 1.53)], [0.075], WOOD, WOOD, 5)
		for s: float in [0.0, 1.55, -1.55, 3.1]:
			_arch(c, s, 1.62, 0.34, 0.78, WOOD, up + tall - 1.05)
			_arch(c, s, 1.67, 0.24, 0.63, _lit(Color(1.0, 0.82, 0.46)), up + tall - 0.98)
		var other: Array = {RED: GOLD, GOLD: RED, TEAL: PINK, PINK: TEAL, BLUE: GOLD, PLUM: PINK}[col]
		_roof(at + Vector3(0, (high + 1.35) * size, 0), 3.9 * size, col, 1 + paint_ % 3, 20.5, ribs, turn)
		_roof(at + Vector3(0, (up + tall + 1.05) * size, 0), 2.9 * size, other, 1 + (paint_ + 1) % 3, 20.5, 10, turn)
		rounds.append([x, z, 1.7 * size, at.y + high * size, at.y + (up + tall) * size])
	rounds.append([x, z, 2.7 * size, at.y - 1.0, at.y + high * size])
	_shades.append([x, z, 3.9 * size, 3.0 * size, 0.30])


# ---------------------------------------------------------------- the market street
func _market() -> void:
	for a: Array in [[-6.4, 20.0, 1, GOLD, "buns"], [6.4, 20.5, -1, TEAL, "cloth"], [-6.4, 27.0, 1, PINK, "lanterns"], [6.4, 27.5, -1, RED, "umbrellas"], [6.4, 33.5, -1, PLUM, "fruit"]]:
		_stall(a[0], a[1], PI * 0.5 * a[2], a[3], a[4])
	# flags along the street
	for z: float in [16.8, 23.6, 30.6]:
		for s: float in [-1.0, 1.0]:
			_flag(4.75 * s, z, [RED, BLUE, GOLD, TEAL, PINK, PLUM][int(z + 3.0 * s) % 6][0], -s)


func _stall(x: float, z: float, turn: float, col: Array, sells: String) -> void:
	var c := _at(x, z, turn)
	var at := on_land(x, z)
	var side := Vector3(cos(turn), 0, -sin(turn))
	if sells != "buns":  # Daikichi has a counter of his own
		# a table with a cloth over it, looking to the street (+z)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0.55)), Vector3(2.9, 0.9, 0.85), WOOD.lightened(0.18), WOOD)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.93, 0.57)), Vector3(3.05, 0.08, 1.0), Color("e8c890"), Color("c89a5a"))
		for k in 7:
			c.box(Transform3D(Basis.IDENTITY, Vector3((k - 3) * 0.42, 0.68, 1.0)), Vector3(0.42, 0.46 + 0.10 * (k % 2), 0.03), (col[0] if k % 2 else col[2]) as Color)
		for k in 3:
			rounds.append([x + side.x * (k - 1) * 0.95 + sin(turn) * 0.5, z + side.z * (k - 1) * 0.95 + cos(turn) * 0.5, 0.6, at.y - 1.0, at.y + 1.2])
	c.tube([Vector3(0, 0, -0.55), Vector3(0, 3.1, -0.55)], [0.09, 0.07], WOOD, WOOD.lightened(0.15), 7)
	match sells:
		"cloth":
			for k in 8:
				var q: Color = [RED, GOLD, PINK, BLUE, TEAL, PLUM][k % 6][0]
				c.tube([Vector3(-1.2 + 0.34 * k, 1.06, 0.22), Vector3(-1.2 + 0.34 * k, 1.06, 0.95)], [0.13], q, q.lightened(0.15), 8)
				if k < 7:
					c.tube([Vector3(-1.03 + 0.34 * k, 1.28, 0.24), Vector3(-1.03 + 0.34 * k, 1.28, 0.93)], [0.12], q.lightened(0.3), q, 8)
		"lanterns":
			for k in 6:
				var g: Color = [Color("ffb35a"), Color("ff8a6a"), Color("9fe0ff"), Color("ffd98a"), Color("b8f0b0"), Color("ffb3c8")][k]
				var y := 1.30 if k < 3 else 2.05
				var p := Vector3((k % 3 - 1) * 0.95 + (0.0 if k < 3 else 0.35), y, 0.55 if k < 3 else 0.95)
				c.lathe([[0.08, -0.30, WOOD], [0.22, -0.22, _lit(g)], [0.30, 0.0, _lit(g.lightened(0.4))], [0.22, 0.22, _lit(g)], [0.08, 0.30, WOOD], [0.0, 0.36, WOOD]], 10, Transform3D(Basis.IDENTITY, p))
		"umbrellas":
			for k in 9:
				var q: Color = [BLUE, GOLD, RED, PLUM, TEAL, PINK][k % 6][0]
				_folded(c, Vector3(-1.25 + 0.31 * k, 0.95, 0.55 + 0.12 * (k % 2)), Vector3(0.14 * sin(k * 2.0), 1, 0.12 * cos(k * 1.7)), q)
		"fruit":
			for k in 3:
				c.box(Transform3D(Basis.IDENTITY, Vector3((k - 1) * 0.95, 1.05, 0.6)), Vector3(0.82, 0.20, 0.68), Color("c89a5a"), WOOD)
				for j in 9:
					c.ball(Vector3((k - 1) * 0.95 - 0.24 + 0.24 * (j % 3), 1.20, 0.38 + 0.22 * (j / 3)), Vector3.ONE * 0.115, [Color("ff7a3a"), Color("e8384a"), Color("a8d84a")][k], [Color("d8541a"), Color("a81a30"), Color("6aa82a")][k], 7, 5)
	var node := _roof(at + Vector3(sin(turn) * 0.1, 3.25, cos(turn) * 0.1), 2.15, col, 2 if sells != "buns" else 1, 18.0, 10, turn)
	node.basis = Basis(Vector3(cos(turn), 0, -sin(turn)), 0.10) * node.basis
	_shades.append([x, z, 2.0, 2.4, 0.35])
	# what stands beside it
	_barrel(x - side.x * 2.0, z - side.z * 2.0, col[0])


## A folded umbrella, from where its grip is.
func _folded(c: Clay, at: Vector3, up: Vector3, col: Color, size := 1.0) -> void:
	var y := up.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	var t := Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * size), at)
	c.lathe([[0.022, 0.0, WOOD], [0.022, 0.25, WOOD], [0.075, 0.28, col.darkened(0.2)], [0.10, 0.42, col], [0.06, 0.75, col.lightened(0.15)], [0.02, 1.0, col.darkened(0.15)], [0.0, 1.14, Color("f0c25a")]], 7, t)


func _barrel(x: float, z: float, col: Color) -> void:
	var c := _at(x, z)
	c.lathe([[0.30, -0.1, WOOD], [0.38, 0.35, WOOD.lightened(0.15)], [0.32, 0.78, WOOD], [0.27, 0.78, WOOD.darkened(0.4)], [0.0, 0.70, WOOD.darkened(0.5)]], 12)
	for y: float in [0.16, 0.60]:
		c.lathe([[0.36, y - 0.03, DARK], [0.385, y, DARK], [0.36, y + 0.03, DARK]], 12)
	for k in 3:
		_folded(c, Vector3(0.10 * cos(k * 2.1), 0.42, 0.10 * sin(k * 2.1)), Vector3(0.28 * cos(k * 2.1), 1, 0.28 * sin(k * 2.1)), [col, Color("ffd98a"), Color("7fb8e8")][k])
	rounds.append([x, z, 0.38, on_land(x, z).y - 1.0, on_land(x, z).y + 0.9])


## A tall flag of cloth on a pole, its edge toward `out`.
func _flag(x: float, z: float, col: Color, out: float) -> void:
	var c := _at(x, z)
	c.tube([Vector3(0, -0.2, 0), Vector3(0, 4.3, 0)], [0.06, 0.04], WOOD, WOOD.lightened(0.2), 6)
	c.ball(Vector3(0, 4.38, 0), Vector3.ONE * 0.10, Color("f0c25a"))
	c.tube([Vector3(0, 4.05, 0), Vector3(0.85 * -out, 4.05, 0)], [0.03], WOOD, WOOD, 5)
	rounds.append([x, z, 0.12, -1.0, 4.0])
	_hang(on_land(x, z) + Vector3(0.45 * -out, 4.02, 0), 0.0, 0.72, 2.4, col, col.lightened(0.55))


## A sheet of cloth by its upper edge. `turn` 0 hangs across, seen from the south.
func _hang(at: Vector3, turn: float, wide: float, long: float, col: Color, stripe: Color, parent: Node = self) -> MeshInstance3D:
	return show_mesh(cloth(wide, long, col, stripe), Transform3D(Basis(Vector3.UP, turn), at), parent)


static func cloth(wide: float, long: float, col: Color, stripe: Color) -> ArrayMesh:
	var c := Clay.new()
	for j in 9:
		for i in 4:
			var s := j / 8.0
			var band := stripe if j in [6, 7] or i == 0 and j < 2 else col
			c.point(Vector3((i / 3.0 - 0.5) * wide, -s * long, 0), Vector3.BACK, band, Vector2(i / 3.0, s))
	for j in 8:
		for i in 3:
			c.quad(j * 4 + i, j * 4 + i + 1, j * 4 + i + 4, j * 4 + i + 5)
	return c.mesh(World.paint.cloth)


# ---------------------------------------------------------------- Haru's Landing
func _quay() -> void:
	var c := _at(0, 46)
	c.place = Transform3D.IDENTITY
	# bollards with rope between them, planks over the stone at the end
	for s: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		for k in 5:
			var p := on_land(3.9 * s, 39.0 + 3.7 * k)
			c.lathe([[0.26, -0.4, WOOD], [0.24, 0.72, WOOD.lightened(0.1)], [0.30, 0.78, WOOD], [0.30, 0.92, WOOD.lightened(0.15)], [0.0, 0.98, WOOD]], 9, Transform3D(Basis.IDENTITY, p))
			rounds.append([p.x, p.z, 0.3, p.y - 1.0, p.y + 1.0])
			if k > 0:
				c.tube([prev + Vector3(0, 0.62, 0), (prev + p) * 0.5 + Vector3(0, 0.28, 0), p + Vector3(0, 0.62, 0)], [0.05], Color("e8cf8c"), Color("d9b868"), 6)
			prev = p
	for k in 9:
		c.box(Transform3D(Basis(Vector3.UP, 0.02 * sin(k * 3.0)), Vector3(0, 0.05, 52.0 + 0.46 * k)), Vector3(7.4, 0.10, 0.40), Color("b98a58") if k % 2 else Color("a87848"), WOOD)
	# lamps like small umbrellas
	for p: Vector2 in [Vector2(-4.4, 37.4), Vector2(4.4, 37.4), Vector2(-3.4, 55.0), Vector2(3.4, 55.0)]:
		lamp(p.x, p.y, RED)
	# crates and bags from the last boat
	for a: Array in [[-3.0, 41.6, 0.3, 0.8], [-3.2, 42.7, 0.9, 0.62], [-2.9, 41.8, 1.1, 0.5]]:
		var up := 0.8 if a[3] == 0.5 else 0.0
		c.box(Transform3D(Basis(Vector3.UP, a[2]), on_land(a[0], a[1]) + Vector3(0, a[3] * 0.5 + up, 0)), Vector3.ONE * float(a[3]), Color("c89a5a"), WOOD)
	rounds.append([-3.05, 42.1, 0.85, -1.0, 1.2])
	# three boats: umbrellas upside down
	for a: Array in [[9.2, 47.0, 3.3, BLUE, 0.4, 1.0], [-10.5, 53.0, 2.8, GOLD, 2.2, 1.0], [-14.5, 45.5, 2.3, PINK, 4.0, 1.0]]:
		_boat(a[0], a[1], a[2], a[3], a[4])


func _boat(x: float, z: float, r: float, col: Array, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	var at := Transform3D(Basis(Vector3.UP, phase), Vector3(x, -0.38 * r - 0.1, z))
	root.transform = at
	var node := Umbrella.roof(r, col[0], col[1], col[2], 2, 10)
	root.add_child(node)
	node.rotation.x = PI
	var c := Clay.new()
	c.tube([Vector3(0, -0.1, 0), Vector3(0, 2.2 * r * 0.6, 0), Vector3(0, r * 1.75, 0)], [0.10, 0.08, 0.05], WOOD, WOOD.lightened(0.2), 7)
	c.lathe([[0.62 * r, 0.24 * r, WOOD.lightened(0.15)], [0.66 * r, 0.28 * r, WOOD.lightened(0.25)], [0.40 * r, 0.29 * r, WOOD.lightened(0.2)], [0.38 * r, 0.24 * r, WOOD]], 18)
	c.tube([Vector3(0, r * 1.45, 0), Vector3(0.42, r * 1.55, 0), Vector3(0.5, r * 1.42, 0)], [0.035], WOOD, WOOD, 5)
	c.lathe([[0.06, -0.28, WOOD], [0.17, -0.2, _lit(Color("ffb35a"))], [0.22, 0.0, _lit(Color("ffe6ac"))], [0.17, 0.2, _lit(Color("ffb35a"))], [0.06, 0.28, WOOD]], 9, Transform3D(Basis.IDENTITY, Vector3(0.5, r * 1.42 - 0.32, 0)))
	show_mesh(c.mesh(mats.thin), Transform3D.IDENTITY, root)
	var flag := cloth(0.9, 0.55, col[2], col[0])
	show_mesh(flag, Transform3D(Basis.IDENTITY, Vector3(-0.48, r * 1.72, 0)), root)
	_bobbing.append([root, at, phase, 1.0])


## A street lamp: a little umbrella with a light under it.
func lamp(x: float, z: float, col: Array) -> void:
	var c := _at(x, z)
	c.lathe([[0.24, -0.3, DARK], [0.22, 0.18, STONE], [0.09, 0.26, DARK]], 9)
	c.tube([Vector3(0, 0.2, 0), Vector3(0, 2.0, 0), Vector3(0, 2.95, 0)], [0.07, 0.055, 0.045], Color("4a3a52"), Color("6a5470"), 7)
	c.lathe([[0.86, 2.62, col[1]], [0.88, 2.66, col[2]], [0.70, 2.84, col[0]], [0.40, 3.00, col[0]], [0.0, 3.10, (col[0] as Color).lightened(0.15)]], 10)
	c.lathe([[0.84, 2.62, col[1]], [0.0, 2.98, _lit(Color("ffcf7a"))]], 10)
	c.ball(Vector3(0, 3.14, 0), Vector3.ONE * 0.07, Color("f0c25a"))
	c.lathe([[0.07, 2.10, WOOD], [0.18, 2.17, _lit(Color("ffc46a"))], [0.23, 2.35, _lit(Color("fff0c0"))], [0.18, 2.52, _lit(Color("ffc46a"))], [0.07, 2.60, WOOD]], 9)
	rounds.append([x, z, 0.22, on_land(x, z).y - 1.0, on_land(x, z).y + 2.6])


# ---------------------------------------------------------------- Shrine Hill
func _shrine() -> void:
	var c := _at(0, -20)
	c.place = Transform3D.IDENTITY
	for k in 17:
		var z := -16.3 - 0.62 * k
		var y := RISE * clampf((-16.0 - z) / 10.5, 0.0, 1.0)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.13, z)), Vector3(6.4, 0.42, 0.66), STONE.lightened(0.08), DARK)
	for s: float in [-1.0, 1.0]:
		c.box(Transform3D(Basis(Vector3.RIGHT, 0.482), Vector3(3.45 * s, RISE * 0.5 + 0.12, -21.2)), Vector3(0.42, 0.55, 12.2), STONE, DARK)
	_torii(c, -14.4, 5.4, 4.7)
	_torii(c, -28.0, 4.2, 3.9)
	# stone lanterns up the steps
	var lights := []
	for k in 3:
		for s: float in [-1.0, 1.0]:
			var p := on_land(4.6 * s, -17.0 - 5.0 * k)
			lights.append([Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 1.0), p)])
			rounds.append([p.x, p.z, 0.4, p.y - 1.0, p.y + 1.8])
	many(pieces.StoneLight, lights)
	# the hall: red posts, a low rail, a bell, an umbrella for a roof
	var o := on_land(0, -40.0)
	c = _at(0, -40)
	c.place = Transform3D(Basis.IDENTITY, o)
	c.lathe([[4.3, -0.8, DARK], [4.3, 0.34, STONE], [4.1, 0.40, STONE.lightened(0.1)], [0.0, 0.41, Color("b98a58")]], 24)
	isles.append([o.x, o.z, o.y + 0.40, 4.2])
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var p := Vector3(cos(a) * 3.3, 0.38, sin(a) * 3.3)
		c.lathe([[0.27, 0.0, DARK], [0.25, 0.18, DARK], [0.17, 0.22, RUST], [0.15, 3.3, RUST.lightened(0.08)]], 9, Transform3D(Basis.IDENTITY, p))
		rounds.append([o.x + p.x, o.z + p.z, 0.24, o.y - 1.0, o.y + 3.4])
		var b := TAU * (k + 1.5) / 8.0
		if k != 1:  # the way in, to the south
			for y: float in [0.62, 1.05]:
				c.tube([Vector3(cos(a) * 3.3, 0.38 + y, sin(a) * 3.3), Vector3(cos(b) * 3.3, 0.38 + y, sin(b) * 3.3)], [0.06], RUST, RUST, 5)
		c.tube([Vector3(cos(a) * 3.35, 3.45, sin(a) * 3.35), Vector3(cos(b) * 3.35, 3.45, sin(b) * 3.35)], [0.14], RUST.darkened(0.1), RUST.darkened(0.1), 6)
	c.lathe([[1.15, 0.4, WOOD], [1.15, 1.3, Color("a5673a")], [1.25, 1.36, Color("e0b060")], [0.9, 1.42, WOOD]], 12, Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.1)))
	c.lathe([[0.42, 1.95, Color("d8a23c")], [0.40, 2.35, Color("f2c256")], [0.24, 2.70, Color("f2c256")], [0.0, 2.78, Color("d8a23c")]], 12, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.9)))
	c.tube([Vector3(0, 1.95, 0.9), Vector3(0, 1.15, 0.95)], [0.045], Color("fff2e0"), RUST, 6)
	rounds.append([o.x, o.z - 1.1, 1.2, o.y - 1.0, o.y + 1.4])
	_roof(o + Vector3(0, 6.0, 0), 5.4, [Color("e8472f"), Color("a5202a"), Color("fff4e4")], 2, 20.5, 12, TAU / 24.0)
	_shades.append([0.0, -40.0, 5.0, 4.0, 0.35])


## A gate for whoever lives up here.
func _torii(c: Clay, z: float, wide: float, tall: float) -> void:
	c.place = Transform3D(Basis.IDENTITY, on_land(0, z))
	for s: float in [-1.0, 1.0]:
		c.lathe([[0.42, -0.5, DARK], [0.40, 0.34, DARK], [0.30, 0.40, RUST], [0.25, tall, RUST.lightened(0.08)]], 12, Transform3D(Basis(Vector3.BACK, 0.035 * s), Vector3(wide * 0.5 * s, 0, 0)))
		var p := on_land(wide * 0.5 * s, z)
		rounds.append([p.x, p.z, 0.42, p.y - 1.0, p.y + tall])
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.80, 0)), Vector3(wide + 1.1, 0.30, 0.26), RUST, RUST.darkened(0.2))
	for k in 9:
		var t := k / 4.0 - 1.0
		c.box(Transform3D(Basis(Vector3.BACK, 0.16 * t * absf(t)), Vector3(t * (wide * 0.5 + 0.75), tall + 0.12 + 0.24 * t * t, 0)), Vector3(wide * 0.128 + 0.24, 0.30, 0.46), RUST, RUST.darkened(0.15))
		c.box(Transform3D(Basis(Vector3.BACK, 0.16 * t * absf(t)), Vector3(t * (wide * 0.5 + 0.85), tall + 0.36 + 0.26 * t * t, 0)), Vector3(wide * 0.140 + 0.26, 0.20, 0.62), Color("3a3440"), Color("2a2430"))
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.90, 0)), Vector3(0.62, tall * 0.17, 0.20), Color("3a3440"))
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.90, 0)), Vector3(0.44, tall * 0.13, 0.24), Color("f2c256"))


# ---------------------------------------------------------------- Yuzu's green, Ren's yard
func _washing() -> void:
	var cols := [Color("fffaf2"), RED[0], Color("cfe6f6"), GOLD[0], Color("fffaf2"), PINK[0], TEAL[0], Color("e8e0f8")]
	for a: Array in [[-31.5, -20.5, 0.9, 7.0], [-28.0, -24.0, 0.9, 6.4]]:
		var side := Vector3(cos(a[2]), 0, -sin(a[2]))
		var mid := on_land(a[0], a[1])
		var c := _at(a[0], a[1])
		c.place = Transform3D.IDENTITY
		var ends := []
		for s: float in [-1.0, 1.0]:
			var p := mid + side * float(a[3]) * 0.5 * s
			p.y = ground(p.x, p.z)
			c.tube([p - Vector3(0, 0.3, 0), p + Vector3(0, 2.75, 0)], [0.09, 0.07], WOOD, WOOD.lightened(0.15), 7)
			c.tube([p + Vector3(0, 2.6, 0) - Basis(Vector3.UP, a[2]).z * 0.5, p + Vector3(0, 2.6, 0) + Basis(Vector3.UP, a[2]).z * 0.5], [0.05], WOOD, WOOD, 5)
			rounds.append([p.x, p.z, 0.2, p.y - 1.0, p.y + 2.6])
			ends.append(p + Vector3(0, 2.62, 0))
		for o: float in [-0.42, 0.42]:
			var off := Basis(Vector3.UP, a[2]).z * o
			c.tube([ends[0] + off, (ends[0] + ends[1]) * 0.5 + off - Vector3(0, 0.22, 0), ends[1] + off], [0.018], Color("fff2d8"), Color("fff2d8"), 4)
			for k in 5:
				if (k + int(a[1])) % 5 == (2 if o > 0.0 else 4):
					continue  # something is always missing
				var t := (k + 0.6) / 5.2
				var p: Vector3 = (ends[0] as Vector3).lerp(ends[1], t) + off - Vector3(0, 0.20 * sin(PI * t), 0)
				_hang(p, a[2], 0.95, 1.15 + 0.35 * (k % 2), cols[(k * 3 + int(o > 0.0)) % 8], cols[(k * 5 + 3) % 8])
	for p: Vector2 in [Vector2(-25.2, -21.0), Vector2(-33.5, -16.5)]:
		var c := _at(p.x, p.y)
		c.lathe([[0.55, -0.1, WOOD], [0.70, 0.55, WOOD.lightened(0.18)], [0.60, 0.55, WOOD], [0.58, 0.44, Color("bfe6ff")], [0.0, 0.46, Color("e8f8ff")]], 14)
		for k in 7:
			c.ball(Vector3(cos(k * 1.7) * 0.36, 0.52 + 0.05 * (k % 3), sin(k * 1.7) * 0.36), Vector3.ONE * (0.10 + 0.03 * (k % 3)), Color("ffffff"), Color("d6ecff"), 7, 5)
		rounds.append([p.x, p.y, 0.65, -1.0, 1.0])


## Half a boat: the ribs of a very large umbrella on trestles, half of them already covered.
func _boatyard() -> void:
	var x := 27.5
	var z := 24.5
	var c := _at(x, z, 0.7)
	var r := 5.0
	var hull := func(u: float, s: float) -> Vector3:
		var phi := 1.30 * s
		return Vector3(cos(u) * sin(phi) * r, 0.75 + r * 0.95 * (1.0 - cos(phi)), sin(u) * sin(phi) * r)
	for k in 14:
		var u := TAU * k / 14.0
		var rib := []
		for j in 8:
			rib.append(hull.call(u, j / 7.0))
		c.tube(rib, [0.12, 0.10, 0.08], WOOD, WOOD.lightened(0.25), 6)
	for s: float in [0.55, 1.0]:
		var hoop := []
		for k in 29:
			hoop.append(hull.call(TAU * k / 28.0, s))
		c.tube(hoop, [0.09], WOOD.lightened(0.1), WOOD.lightened(0.1), 6)
	for k in 7:  # the half that is covered
		var o := c.v.size()
		for j in 7:
			for i in 4:
				var u := TAU * (k + i / 3.0) / 14.0
				var s := 0.06 + 0.94 * j / 6.0
				var p: Vector3 = hull.call(u, s)
				var out: Vector3 = (hull.call(u, s) - Vector3(0, r * 0.95 + 0.75, 0)).normalized()
				c.point(p * 1.0 + out * 0.06, out, (BLUE[0] as Color) if (k + (1 if j > 3 else 0)) % 2 else (GOLD[2] as Color))
		for j in 6:
			for i in 3:
				c.quad(o + j * 4 + i, o + j * 4 + i + 1, o + j * 4 + i + 4, o + j * 4 + i + 5)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		c.tube([Vector3(cos(a) * 3.6, -0.3, sin(a) * 3.6), Vector3(cos(a) * 2.5, 1.75, sin(a) * 2.5)], [0.14, 0.11], WOOD, WOOD.lightened(0.1), 6)
	for k in 5:
		c.box(Transform3D(Basis(Vector3.UP, 0.1 * k), Vector3(-6.0, 0.10 + 0.13 * k, 1.5)), Vector3(0.5, 0.12, 3.4), Color("c89a5a"), WOOD)
	rounds.append([x, z, 3.9, -1.0, 3.0])
	_shades.append([x, z, 4.6, 1.0, 0.4])


# ---------------------------------------------------------------- what grows between the houses
func _green() -> void:
	for a: Array in [[-13.0, -31.0, 0, 1.1], [13.5, -32.0, 1, 1.15], [-9.5, -38.5, 2, 1.0], [9.8, -40.0, 0, 0.95], [-31.0, 14.0, 1, 1.05], [30.0, 11.5, 2, 1.0], [18.0, 34.0, 0, 1.0], [-19.5, 34.5, 1, 1.05], [-39.0, -10.0, 2, 0.95], [38.5, -11.5, 0, 0.95], [24.5, -27.0, 1, 1.1], [-22.0, -31.0, 0, 0.9]]:
		var at := on_land(a[0], a[1])
		var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(a[3])), at)
		show_mesh(pieces["SakuraT%d" % a[2]], t)
		var leaves := show_mesh(pieces["SakuraL%d" % a[2]], t)
		if a[2] != 2:
			leaves.material_override = paint.Blush
		rounds.append([at.x, at.z, 0.45, at.y - 1.0, at.y + 5.0])
		_shades.append([at.x, at.z, 3.6 * a[3], 5.0 * a[3], 0.35])
	for a: Array in [[-16.2, 3.4], [-16.2, -3.4], [16.2, 3.4], [16.2, -3.4], [-27.0, 3.3], [27.0, 3.3], [-5.0, -13.6], [5.0, -13.6], [5.2, 14.6], [-5.2, 14.6]]:
		lamp(a[0], a[1], [RED, GOLD, BLUE, TEAL, PINK][int(absf(a[0] + a[1])) % 5])
	var bush := [[], []]
	for k in 150:
		var a := TAU * k / 150.0 + _rng.randf_range(-0.02, 0.02)
		var r := _rng.randf_range(27.0, 42.5)
		var at := on_land(cos(a) * r, sin(a) * r)
		if _paved(at.x, at.z, r) > 0.0 or not _free(at, 1.3) or at.distance_to(Vector3(-29, 0, -21)) < 7.5:
			continue
		if Vector2(at.x, at.z).distance_to(Vector2(26, 23)) < 8.5 or normal(at.x, at.z).y < 0.85:
			continue
		bush[k % 2].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.25)), at)])
		_shades.append([at.x, at.z, 1.4, 0.6])
	for k in 2:
		many(pieces["Bush%d" % k], bush[k])


# ---------------------------------------------------------------- who lives here
const HOMES := {"haru": [2.9, 44.4, -1.75], "daikichi": [-6.3, 20.0, PI * 0.5], "issei": [-32.0, 4.6, 2.0], "sachi": [31.6, -4.8, -1.1],
	"yuzu": [-26.6, -17.4, 1.0], "ren": [21.0, 20.6, -2.3], "shiori": [2.3, -33.4, -0.35]}


func _people() -> void:
	for id: String in HOMES:
		var f := Folk.make(id, on_land(HOMES[id][0], HOMES[id][1]), HOMES[id][2])
		add_child(f)
		folk.append(f)
		rounds.append_array(f.rounds())

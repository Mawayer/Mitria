class_name Clothes
extends RefCounted
## What each class wears over the coat, made in code: a hat, shoulder plates, buns and flowers, a bow. Each class must be
## known from behind and from afar, because that is how he is seen.

const SILVER := Color("c3cfdf")
const STEEL := Color("7f8fae")
const NAVY := Color("33487c")
const GOLD := Color("f2b63c")
const HAIR := Color("e6bd6c")
const HAIR_LOW := Color("b27a38")
const PETAL := Color("fff4f6")
const ROSE := Color("ff9db4")
const LEAF := Color("6cc06a")


static func put_on(rig: Rig) -> void:
	match rig.dress:
		"novice":
			rig.wear(Clay.kept("sprout", _sprout), "Head", Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0.0, 1.215, -0.010)))
		"guardian":
			rig.wear(Clay.kept("war_hat", _hat), "Head", Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 1.035, -0.015)))
			for s: float in [-1.0, 1.0]:
				rig.wear(Clay.kept("plate", _plate), "LeftArm" if s > 0.0 else "RightArm", Transform3D(Basis(Vector3.BACK, -0.62 * s), Vector3(0.158 * s, 0.683, 0.008)))
		"maiden":
			for s: float in [-1.0, 1.0]:
				rig.wear(Clay.kept("bun", _bun), "Head", Transform3D(Basis(Vector3.BACK, -0.55 * s), Vector3(0.205 * s, 1.150, -0.045)))
			rig.wear(Clay.kept("bow", _bow), "Spine01", Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.560, -0.140)))
			rig.wear(Clay.kept("blossom", _blossom), "Head", Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.RIGHT, -0.10), Vector3(0.175, 0.985, 0.215)))


static func _done(c: Clay) -> ArrayMesh:
	var m := Clay.prop_mat()
	var line := ShaderMaterial.new()
	line.shader = load("res://shaders/line.gdshader")
	m.next_pass = line
	return c.outward().mesh(m)


## Two young leaves, one green and one yellow: the sign of a beginner.
static func _sprout() -> ArrayMesh:
	var c := Clay.new()
	c.tube([Vector3(0, -0.04, 0), Vector3(0.004, 0.05, 0), Vector3(0, 0.115, 0)], [0.018, 0.014, 0.011], Color("6fae4a"), Color("8fcc5a"), 6)
	for s: float in [-1.0, 1.0]:
		var col := Color("7ccf57") if s < 0.0 else Color("ffd84f")
		c.place = Transform3D(Basis(Vector3.BACK, 0.42 * s), Vector3(0.010 * s, 0.108, 0))
		c.ball(Vector3(0.098 * s, 0, 0), Vector3(0.104, 0.017, 0.066), col.lightened(0.12), col.darkened(0.08), 14, 7)
		c.tube([Vector3(0.02 * s, 0.014, 0), Vector3(0.10 * s, 0.021, 0), Vector3(0.185 * s, 0.011, 0)], [0.007], col.darkened(0.22), col.darkened(0.12), 4)
	c.place = Transform3D.IDENTITY
	return _done(c)


## A foot soldier's hat of beaten silver: it is an umbrella too, with eight ribs and a gold rim.
static func _hat() -> ArrayMesh:
	var c := Clay.new()
	var ribs := 8
	var across := 6
	var rings := [[0.0, 0.245], [0.10, 0.225], [0.21, 0.165], [0.315, 0.085], [0.40, 0.010], [0.43, -0.022], [0.418, -0.038]]
	for under in 2:
		var o := c.v.size()
		for j in rings.size():
			for i in ribs * across + 1:
				var u := float(i) / across
				var b := 1.0 - absf(fposmod(u, 1.0) * 2.0 - 1.0)
				var a := TAU * u / ribs
				var out := Vector3(cos(a), 0, sin(a))
				var r: float = rings[j][0] * (1.0 - 0.055 * b * (1.0 if j > 1 else 0.0))
				var y: float = rings[j][1] + 0.016 * b * float(j) / rings.size() - 0.012 * under
				var col := (SILVER if int(floorf(u)) % 2 == 0 else Color("9fb0cc")) if j < 5 else GOLD
				if j > 0 and j < 5 and b < 0.13:
					col = NAVY
				if under:
					col = NAVY.lerp(Color("1d2a50"), 0.4)
				c.point(out * r + Vector3(0, y, 0), (out * 0.55 + Vector3(0, 0.85, 0)).normalized() * (-1.0 if under else 1.0), col)
		var w := ribs * across + 1
		for j in rings.size() - 1:
			for i in ribs * across:
				var p := o + j * w + i
				c.quad(p, p + 1, p + w, p + w + 1)
	c.lathe([[0.0, 0.235, GOLD], [0.055, 0.238, GOLD], [0.050, 0.262, GOLD], [0.022, 0.275, GOLD], [0.040, 0.305, Color("ffd97a")], [0.0, 0.345, Color("fff0b0")]], 10)
	# a flash of lightning on the brow
	var z := 0.332
	var bolt := [Vector2(0.025, 0.150), Vector2(-0.050, 0.070), Vector2(-0.004, 0.074), Vector2(-0.030, 0.005), Vector2(0.052, 0.094), Vector2(0.006, 0.090)]
	var k := c.v.size()
	for q: Vector2 in bolt:
		c.point(Vector3(q.x, q.y, z - (q.y - 0.02) * 0.95), Vector3(0, 0.5, 0.85), Color("ffe27a"))
	c.idx.append_array([k, k + 1, k + 2, k, k + 2, k + 5, k + 5, k + 2, k + 4, k + 2, k + 3, k + 4])
	c.tube([Vector3(0.265, 0.04, 0.02), Vector3(0.262, -0.14, 0.06), Vector3(0.12, -0.30, 0.17), Vector3(0, -0.325, 0.20), Vector3(-0.12, -0.30, 0.17), Vector3(-0.262, -0.14, 0.06), Vector3(-0.265, 0.04, 0.02)], [0.011], Color("d8472f"), Color("d8472f"), 5)
	return _done(c)


## Three plates over each other, like roof tiles.
static func _plate() -> ArrayMesh:
	var c := Clay.new()
	for k in 3:
		var y := 0.050 - 0.062 * k
		var r := 0.088 + 0.020 * k
		c.lathe([[0.0, y + 0.050, SILVER], [r * 0.55, y + 0.043, SILVER], [r * 0.90, y + 0.010, SILVER.lerp(STEEL, 0.35)], [r, y - 0.022, STEEL], [r * 1.05, y - 0.030, GOLD], [r * 1.02, y - 0.044, GOLD], [r * 0.9, y - 0.030, NAVY]], 14)
	c.ball(Vector3(0, 0.108, 0), Vector3(0.024, 0.018, 0.024), GOLD, Color(0, 0, 0, -1), 8, 5)
	return _done(c)


static func _bun() -> ArrayMesh:
	var c := Clay.new()
	# wound like a snail
	c.ball(Vector3.ZERO, Vector3(0.118, 0.108, 0.118), HAIR, HAIR_LOW, 16, 10)
	var turn := []
	for i in 17:
		var a := i * 0.62
		var r := 0.108 - 0.0052 * i
		turn.append(Vector3(cos(a) * r, 0.030 + 0.0056 * i, sin(a) * r))
	c.tube(turn, [0.030, 0.030, 0.028, 0.024, 0.018], HAIR.lightened(0.12), HAIR, 7)
	c.lathe([[0.090, -0.080, ROSE], [0.112, -0.066, ROSE.lightened(0.2)], [0.090, -0.052, ROSE]], 14)
	return _done(c)


static func _flower(c: Clay, at: Transform3D, r: float, col: Color) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		c.ball(at * (Vector3(cos(a), sin(a), 0) * r * 0.62), (at.basis * Vector3(r * 0.46, r * 0.46, r * 0.16)).abs(), col, col.lerp(ROSE, 0.35), 9, 6)
	c.ball(at * Vector3(0, 0, r * 0.12), Vector3.ONE * r * 0.27, Color("ffd45a"), Color("f0a030"), 8, 6)


static func _blossom() -> ArrayMesh:
	var c := Clay.new()
	for s: float in [-1.0, 1.0]:
		c.ball(Vector3(0.085 * s, -0.045, -0.02), Vector3(0.065, 0.030, 0.014), LEAF, LEAF.darkened(0.25), 9, 6)
	_flower(c, Transform3D(Basis.IDENTITY, Vector3.ZERO), 0.098, PETAL)
	_flower(c, Transform3D(Basis.IDENTITY, Vector3(-0.105, -0.050, -0.006)), 0.056, ROSE.lightened(0.25))
	return _done(c)


## The bow on her back: two great loops and two tails.
static func _bow() -> ArrayMesh:
	var c := Clay.new()
	for s: float in [-1.0, 1.0]:
		var o := c.v.size()
		for side in 2:
			for i in 9:
				for j in 5:
					var u := i / 8.0
					var w := j / 4.0 * 2.0 - 1.0
					var open := sin(PI * pow(u, 0.75))
					var p := Vector3(s * (0.02 + 0.245 * u), 0.070 * u + w * (0.022 + 0.118 * open) - 0.03 * u * u, (-0.012 - 0.060 * open) * (1.0 if side == 0 else -0.35) - 0.03 * u)
					c.point(p, Vector3(0.25 * s, 0.25 * w, -1.0 if side == 0 else 1.0).normalized(), ROSE.lightened(0.18).lerp(ROSE.darkened(0.18), (1.0 - open) * 0.8) if side == 0 else ROSE.darkened(0.12))
		for side in 2:
			for i in 8:
				for j in 4:
					var p := o + side * 45 + i * 5 + j
					c.quad(p, p + 1, p + 5, p + 6)
		var tail := c.v.size()
		for side in 2:
			for i in 8:
				var u := i / 7.0
				for w: float in [-1.0, 1.0]:
					c.point(Vector3(s * (0.03 + 0.105 * u) + w * (0.022 + 0.030 * u), -0.03 - 0.30 * u - 0.035 * float(i == 7) * w * s, -0.045 - 0.07 * u - 0.02 * sin(u * 5.0)), Vector3(0, 0.15, -1.0 if side == 0 else 1.0), ROSE.lightened(0.10).lerp(ROSE.darkened(0.10), u))
		for side in 2:
			for i in 7:
				var p := tail + side * 16 + i * 2
				c.quad(p, p + 1, p + 2, p + 3)
	c.ball(Vector3(0, 0, -0.045), Vector3(0.044, 0.052, 0.036), ROSE.lightened(0.05), ROSE.darkened(0.2), 10, 7)
	return _done(c)

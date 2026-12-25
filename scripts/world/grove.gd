class_name Grove
extends World
## The Grove, the second field: old cedars that are half-closed umbrellas, green light, caps that shine and throw you up.
## Five lamps went out here, and somebody very old sits at the end of the path.

const WAY_IN := Vector2(-38, 0)
const LAMPS := [Vector2(-20, 5), Vector2(-13, -20), Vector2(-4, 21), Vector2(13, 8), Vector2(31, 9)]
const LAIR := Vector2(17, -20)
const TRAILS := [[WAY_IN, Vector2(-20, 5)], [Vector2(-20, 5), Vector2(-13, -20)], [Vector2(-20, 5), Vector2(-4, 21)], [Vector2(-4, 21), Vector2(13, 8)], [Vector2(13, 8), Vector2(31, 9)], [Vector2(-13, -20), Vector2(17, -20)], [Vector2(13, 8), Vector2(17, -20)], [Vector2(-20, 5), Vector2(13, 8)]]
const GLOW := Color("ffe08a")
## who lives on the trails once the lamps burn
const LATER := [[-16.5, -8.0, ["hopper", "sower", "spitter"]], [5.0, 17.0, ["sower", "hopper", "hopper", "spitter"]], [15.5, -5.5, ["whirler", "sower", "hopper"]]]

var lamps: Array = []         ## [where, the umbrella over it, its light, lit, how far open]


func _init() -> void:
	id = "grove"
	title = "The Grove"
	line = "The lamps went out, and somebody moved in"
	song = "grove"
	mood = Color(0.40, 0.66, 0.56, 0.62)
	mist = 2.3
	calm = 0.52
	turf = Color(0.62, 0.86, 0.92)
	tough = 1.05
	packs = [[-20.0, 5.0, ["hopper", "sower", "hopper"]], [-13.0, -20.0, ["spitter", "sower", "hopper"]], [-4.0, 21.0, ["hopper", "sower", "sower"]], [13.0, 8.0, ["whirler", "sower"]], [31.0, 9.0, ["spitter", "sower", "spitter"]]]


func _shape(x: float, z: float, r: float, _a: float) -> float:
	var y := 2.6 * _noise.get_noise_2d(x * 0.028 + 5.0, z * 0.028) + 0.5 * _noise.get_noise_2d(x * 0.10, z * 0.10 + 3.0)
	y *= 1.0 - 0.75 * smoothstep(12.0, 5.0, Vector2(x, z).distance_to(LAIR))
	return y * smoothstep(-0.2, 1.0, (46.0 - r) / 10.0) + smoothstep(34.0, 43.0, r) * 0.8


func _asleep(_x: float, _z: float, _r: float, v: float) -> float:
	return clampf((v - 0.62) * 1.4, 0.0, 0.35)


## How far this is from the nearest trail, lamp or the lair: trees keep clear of them.
func _off_trail(p: Vector2) -> float:
	var d := p.distance_to(LAIR) - 9.0
	d = minf(d, p.distance_to(WAY_IN) - 4.5)
	for l: Vector2 in LAMPS:
		d = minf(d, p.distance_to(l) - 6.5)
	for t: Array in TRAILS:
		var along: Vector2 = t[1] - t[0]
		var k := clampf((p - (t[0] as Vector2)).dot(along) / along.length_squared(), 0.0, 1.0)
		d = minf(d, p.distance_to((t[0] as Vector2) + along * k) - 3.9)
	return d


func _place() -> void:
	_gate(WAY_IN.x, WAY_IN.y, PI * 0.5, "city", "Parasol", RED, Color("ffd9a0"), Color("ff8f6a"))
	_paths.clear()
	for t: Array in TRAILS:
		_paths.append(t)
		_paths.append([t[1], t[0]])
	for l: Vector2 in LAMPS:
		_lamp(l.x, l.y)
	_lair()
	_caps()
	_cedars()
	_under()


# ---------------------------------------------------------------- the trees
## A cedar: a tall trunk with three to five half-closed canopies on it, one over the other.
static func _cedar(rows: int, col: Color, tip: Color, seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var c := Clay.new()
	var bark := Color("4a3328")
	var tall := 5.4 + 1.9 * rows
	c.tube([Vector3(0, -0.8, 0), Vector3(0, 0.3, 0), Vector3(0.12, tall * 0.45, 0.05), Vector3(0, tall, 0)], [0.75, 0.42, 0.30, 0.10], bark, Color("7a5a44"), 8)
	for k in 5:
		var a := TAU * k / 5.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		c.tube([out * 0.25 + Vector3(0, 0.55, 0), out * 0.75 + Vector3(0, 0.12, 0), out * 1.35 + Vector3(0, -0.35, 0)], [0.24, 0.17, 0.05], bark, bark, 5)
	var gores := 9
	for row in rows:
		var t := float(row) / maxf(rows - 1, 1)
		var y := lerpf(4.3, tall + 0.5, t)
		var r := lerpf(2.75, 1.25, t) * rng.randf_range(0.93, 1.07)
		var deep := lerpf(2.5, 2.2, t)
		var turn := rng.randf() * TAU
		var o := c.v.size()
		var round_ := gores * 4
		for j in 6:
			var s := j / 5.0
			for i in round_ + 1:
				var u := fposmod(i / 4.0, 1.0)
				var fold := sin(PI * u)  # 0 on a rib, 1 between two
				var a := turn + TAU * i / round_
				var wide := r * (0.10 + 0.90 * pow(s, 0.80)) * (1.0 - 0.17 * fold * s)
				var h := y - deep * (0.62 * s + 0.38 * s * s) + 0.34 * fold * s * s
				var shade := lerpf(0.72, 1.06, s) * lerpf(1.10, 0.80, fold * s)
				var q := col.lerp(tip, 0.75 * smoothstep(0.80, 1.0, s)) * shade
				c.point(Vector3(cos(a) * wide, h, sin(a) * wide), Vector3(cos(a), 0.62 - 0.25 * s, sin(a)).normalized(), Color(q, 1.0))
		for j in 5:
			for i in round_:
				var p := o + j * (round_ + 1) + i
				c.quad(p, p + 1, p + round_ + 1, p + round_ + 2)
		# the dark inside, so that nobody looks through it from below
		var under := c.v.size()
		c.point(Vector3(0, y - deep * 0.45, 0), Vector3.DOWN, Color("16302c"))
		for i in round_ + 1:
			var p: Vector3 = c.v[o + 5 * (round_ + 1) + i]
			c.point(p, Vector3.DOWN, Color("2c5548"))
		for i in round_:
			c.idx.append_array([under, under + 1 + i, under + 2 + i, under, under + 2 + i, under + 1 + i])
	return c.mesh(Clay.prop_mat(true))


func _cedars() -> void:
	var kinds := [_cedar(3, Color("2f7a58"), Color("8fd08a"), 1), _cedar(4, Color("256a5c"), Color("74c0a0"), 2), _cedar(3, Color("4a8a4a"), Color("c0dc7a"), 3), _cedar(5, Color("1f5c58"), Color("60b0a0"), 4)]
	var spots := [[], [], [], []]
	var taken: Array = []
	var tries := 0
	while taken.size() < 96 and tries < 3000:
		tries += 1
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 42.5
		var p := Vector2(cos(a), sin(a)) * r
		if _off_trail(p) < 0.0 or _out(p.x, p.y, r, a) > -2.5 or not _free(Vector3(p.x, 0, p.y), 1.6):
			continue
		if taken.any(func(o: Vector2) -> bool: return o.distance_to(p) < 3.7):
			continue
		taken.append(p)
		var at := on_land(p.x, p.y)
		var size := _rng.randf_range(0.82, 1.22)
		var k := _rng.randi() % 4 if r > 20.0 else _rng.randi() % 3
		spots[k].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.95, 1.15), size)), at)])
		rounds.append([at.x, at.z, 0.46 * size, at.y - 1.0, at.y + 5.0])
		crowns.append([at.x, at.z, 2.5 * size, at.y + 1.9 * size, at.y + 13.0 * size])
		_shades.append([at.x, at.z, 2.7 * size, 4.6 * size, 0.38])
	for k in 4:
		many(kinds[k], spots[k])


# ---------------------------------------------------------------- caps that shine, and throw you up
func _cap(x: float, z: float, r: float, tall: float, col: Color, throws: float) -> void:
	var at := on_land(x, z)
	var c := Clay.new()
	var pale := Color("f4ecd8")
	c.lathe([[r * 0.34, -0.3, pale.darkened(0.25)], [r * 0.24, 0.12, pale.darkened(0.1)], [r * 0.15, tall * 0.55, pale], [r * 0.20, tall - r * 0.12, Color(col.lightened(0.55), 0.0)]], 12)
	c.lathe([[r * 0.20, tall - r * 0.30, Color(col.lightened(0.6), 0.0)], [r * 0.86, tall - r * 0.36, Color(col.lightened(0.25), 0.0)]], 20)
	show_mesh(c.mesh(mats.thin), Transform3D(Basis.IDENTITY, at))
	var node := Umbrella.roof(r, col, col.darkened(0.25), col.lightened(0.65), 1, 9, true, 0.80)
	add_child(node)
	var top := at + Vector3(0, tall, 0)
	node.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), top)
	node.set_instance_shader_parameter("glow", Color(col.lightened(0.2), 0.45))
	pads.append([top, r * 0.97, throws, node, 0.0, 0.0])
	if r > 2.0:
		rounds.append([x, z, r * 0.24, at.y - 1.0, at.y + tall - 0.7])
	_shades.append([x, z, r, tall, 0.55])


func _caps() -> void:
	var rose := Color("ff7fa8")
	var aqua := Color("4fd8d0")
	var gold := Color("ffc050")
	for a: Array in [[-27.5, 8.5, 1.8, 1.6, aqua, 17.5], [-15.0, 10.5, 2.7, 3.4, rose, 19.5], [-19.0, -14.5, 1.8, 1.6, rose, 17.5], [-6.5, -23.0, 2.9, 3.6, aqua, 20.5], [3.0, 24.5, 1.8, 1.6, gold, 17.5], [5.5, 13.0, 2.6, 3.2, aqua, 19.5],
			[18.0, 14.0, 1.8, 1.6, rose, 17.5], [35.0, 14.0, 2.8, 3.6, gold, 20.5], [25.0, 3.0, 1.7, 1.5, aqua, 17.5], [9.5, -13.0, 1.9, 1.7, gold, 17.5], [26.5, -17.0, 2.6, 3.4, rose, 19.5], [-31.0, -6.0, 2.5, 3.0, gold, 19.5]]:
		_cap(a[0], a[1], a[2], a[3], a[4], a[5])
	# little ones, by the trails and round the trees
	var c := Clay.new()
	for k in 3:
		var o := [Vector3(0, 0, 0), Vector3(0.24, 0, 0.10), Vector3(-0.12, 0, 0.22)][k] as Vector3
		var s: float = [1.0, 0.65, 0.5][k]
		var t := Transform3D(Basis.from_scale(Vector3.ONE * s), o)
		c.lathe([[0.035, -0.05, Color("e8dcc4")], [0.028, 0.22, Color("fff6e0")]], 6, t)
		c.lathe([[0.17, 0.17, Color(0.62, 1.0, 0.92, 0.0)], [0.15, 0.24, Color(0.30, 0.82, 0.78, 0.0)], [0.08, 0.30, Color(0.22, 0.66, 0.70, 0.0)], [0.0, 0.32, Color(0.22, 0.66, 0.70, 0.0)]], 9, t)
		c.lathe([[0.17, 0.17, Color(0.8, 1.0, 0.95, 0.0)], [0.0, 0.20, Color(0.8, 1.0, 0.95, 0.0)]], 9, t)
	var spots := []
	for k in 400:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 41.0
		var p := Vector2(cos(a), sin(a)) * r
		var off := _off_trail(p)
		if spots.size() < 110 and off > -1.9 and off < 1.6:
			spots.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.9)), on_land(p.x, p.y))])
	many(c.mesh(mats.prop), spots)


## Bushes and stones where nobody walks.
func _under() -> void:
	var bush := [[], []]
	for k in 260:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 42.0
		var p := Vector2(cos(a), sin(a)) * r
		var at := on_land(p.x, p.y)
		if bush[0].size() + bush[1].size() < 70 and _off_trail(p) > -0.6 and _free(at, 0.9):
			bush[k % 2].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.5, 1.0)), at)])
	for k in 2:
		many(pieces["Bush%d" % k], bush[k])
	for a: Array in [[-24.0, -3.5, 0, 0.7], [-8.0, -12.0, 1, 0.8], [2.0, 2.5, 2, 0.9], [20.0, 20.0, 3, 0.8], [-12.0, 27.0, 0, 0.7], [24.5, 13.5, 1, 0.6]]:
		var at := on_land(a[0], a[1])
		show_mesh(pieces["Rock%d" % a[2]], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(a[3])), at))
		rounds.append([at.x, at.z, 1.4 * a[3], at.y - 1.0, at.y + 0.8])


# ---------------------------------------------------------------- the five lamps
## A lantern on a carved post. The umbrella over it is folded while it is dark, and opens when it burns.
func _lamp(x: float, z: float) -> void:
	var at := on_land(x, z)
	var c := Clay.new()
	var stone := Color("aab4a8")
	var dark := Color("5e6e68")
	var wood := Color("5a3d30")
	c.lathe([[1.5, -0.6, dark], [1.5, 0.10, stone], [1.35, 0.18, stone], [0.95, 0.20, stone], [0.90, 0.42, stone], [0.55, 0.48, dark]], 14)
	c.lathe([[0.34, 0.45, wood], [0.24, 0.9, wood.lightened(0.12)], [0.20, 2.1, wood], [0.42, 2.28, dark], [0.46, 2.38, stone], [0.0, 2.40, stone]], 10)
	for k in 6:
		var a := TAU * k / 6.0
		c.tube([Vector3(cos(a) * 0.40, 2.36, sin(a) * 0.40), Vector3(cos(a) * 0.44, 2.85, sin(a) * 0.44), Vector3(cos(a) * 0.30, 3.28, sin(a) * 0.30)], [0.035], wood, wood, 5)
	c.lathe([[0.46, 3.24, dark], [0.40, 3.38, stone], [0.10, 3.52, dark], [0.07, 4.35, wood]], 10)
	show_mesh(c.mesh(mats.thin), Transform3D(Basis.IDENTITY, at))
	var l := Clay.new()
	l.lathe([[0.12, 2.42, Color(GLOW, 0.0)], [0.30, 2.60, Color(1.0, 0.86, 0.50, 0.0)], [0.34, 2.84, Color(1.0, 0.97, 0.80, 0.0)], [0.28, 3.08, Color(1.0, 0.86, 0.50, 0.0)], [0.10, 3.22, Color(GLOW, 0.0)]], 12)
	var light := show_mesh(l.mesh(mats.prop), Transform3D(Basis.IDENTITY, at))
	light.visible = false
	var col: Array = [TEAL, GOLD, PINK, BLUE, RED][lamps.size()]
	var node := Umbrella.roof(2.5, col[0], col[1], col[2], 1, 10)
	add_child(node)
	node.position = at + Vector3(0, 4.45, 0)
	node.set_instance_shader_parameter("open", 0.04)
	rounds.append([x, z, 0.95, at.y - 1.0, at.y + 3.6])
	lamps.append([at, node, light, false, 0.0])


## It burns again. `now`: it already did when he came.
func light(k: int, now := false) -> void:
	var l: Array = lamps[k]
	if l[3]:
		return
	l[3] = true
	l[4] = 1.0 if now else 0.0
	l[2].visible = true
	l[1].set_instance_shader_parameter("open", 1.0 if now else 0.04)
	l[1].set_instance_shader_parameter("glow", Color(GLOW, 0.30))
	bloom(l[0], 11.0)
	_mood()


func dark() -> void:
	for l: Array in lamps:
		l[3] = false
		l[2].visible = false
		l[1].set_instance_shader_parameter("open", 0.04)
		l[1].set_instance_shader_parameter("glow", Color(0, 0, 0, 0))
	wilt()
	_mood()


func lit() -> int:
	return lamps.reduce(func(n: int, l: Array) -> int: return n + int(l[3]), 0)


## Every lamp makes the wood a little lighter.
func _mood() -> void:
	var k := lit() / 5.0
	calm = lerpf(0.52, 0.14, k)
	mist = lerpf(2.3, 1.5, k)
	mood = Color(0.40, 0.66, 0.56, 0.62).lerp(Color(0.80, 0.92, 0.66, 0.42), k)
	if visible:
		storm_want = calm


func step(delta: float) -> void:
	super(delta)
	for l: Array in lamps:
		if l[3] and l[4] < 1.0:
			l[4] = minf(l[4] + delta * 0.9, 1.0)
			var k: float = l[4]
			l[1].set_instance_shader_parameter("open", 0.04 + 0.96 * (1.0 - pow(1.0 - k, 3.0) * cos(k * 9.0)))
	# the air takes the new colour slowly
	var now: Vector4 = _air.lerp(Vector4(mood.r, mood.g, mood.b, mood.a), 1.0 - exp(-1.5 * delta))
	if not now.is_equal_approx(_air):
		_air = now
		_thick = lerpf(_thick, mist, 1.0 - exp(-1.5 * delta))
		RenderingServer.global_shader_parameter_set("mood", _air)
		RenderingServer.global_shader_parameter_set("mist", _thick)
	# fireflies: more of them where a lamp burns
	_fly -= delta
	if _fly < 0.0 and G.hero:
		_fly = 0.10 if lit() > 2 else 0.16
		var at := G.hero.global_position + Vector3(randf_range(-13, 13), 0, randf_range(-13, 13))
		at.y = ground(at.x, at.z) + randf_range(0.4, 3.4)
		if at.y > -5.0:
			G.fx.spark(at, Vector3(randfn(0, 0.5), randf_range(0.1, 0.6), randfn(0, 0.5)), randf_range(1.8, 3.2), randf_range(0.05, 0.10), [Color("d8ff8a"), Color("ffe58a"), Color("9affdc")][randi() % 3], Fx.STAR, -0.1, 0.3)
var _air := Vector4.ZERO
var _thick := 1.0
var _fly := 0.0


func enter(was: World = null) -> void:
	super(was)
	_air = Vector4(mood.r, mood.g, mood.b, mood.a)
	_thick = mist


# ---------------------------------------------------------------- where Old Tatters sits
## The oldest tree there is, an old well, and umbrellas that others left.
func _lair() -> void:
	var at := on_land(22.5, -29.5)
	var t := Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * 1.0), at)
	show_mesh(pieces.GreatT, t)
	show_mesh(pieces.GreatL, t)
	_crown(pieces.GreatL, t)
	rounds.append([at.x, at.z, 1.9, at.y - 1.0, at.y + 9.0])
	_shades.append([at.x, at.z, 9.0, 8.0, 0.40])
	at = on_land(11.0, -26.5)
	var c := Clay.new()
	var stone := Color("a4aca4")
	c.lathe([[1.15, -0.4, stone.darkened(0.3)], [1.10, 0.75, stone], [1.18, 0.82, stone.lightened(0.1)], [1.16, 0.95, stone.lightened(0.15)], [0.86, 0.95, stone], [0.84, 0.35, Color("24303a")], [0.0, 0.34, Color("3a6a78")]], 16)
	for s: float in [-1.0, 1.0]:
		c.tube([Vector3(1.05 * s, 0.6, 0), Vector3(1.0 * s, 2.5, 0)], [0.09], Color("5a3d30"), Color("7a5a44"), 6)
	c.tube([Vector3(-1.15, 2.35, 0), Vector3(1.15, 2.35, 0)], [0.08], Color("5a3d30"), Color("7a5a44"), 6)
	c.tube([Vector3(0.1, 2.35, 0), Vector3(0.1, 1.45, 0)], [0.025], Color("e0cfa0"), Color("e0cfa0"), 4)
	c.lathe([[0.16, 1.05, Color("7a5a44")], [0.21, 1.42, Color("9a7a5a")], [0.17, 1.40, Color("3a2a22")]], 9, Transform3D(Basis.IDENTITY, Vector3(0.1, 0, 0)))
	show_mesh(c.mesh(mats.thin), Transform3D(Basis(Vector3.UP, 0.9), at))
	rounds.append([at.x, at.z, 1.2, at.y - 1.0, at.y + 1.0])
	c = Clay.new()
	for k in 9:
		var a := -2.4 + 0.42 * k
		var p := on_land(LAIR.x + cos(a) * 7.6, LAIR.y + sin(a) * 7.6)
		var col: Color = [Color("8a6a7a"), Color("6a7a8a"), Color("8a8a5a")][k % 3]
		var lean := Basis(Vector3(cos(k * 2.0), 0, sin(k * 2.0)).normalized(), 0.35)
		var g := Transform3D(lean, p)
		c.lathe([[0.035, 1.5, Color("5a4636")], [0.035, 1.1, Color("5a4636")], [0.13, 1.0, col], [0.17, 0.75, col], [0.09, 0.3, col.darkened(0.2)], [0.02, -0.1, col.darkened(0.3)]], 7, g)
	show_mesh(c.mesh(mats.thin))

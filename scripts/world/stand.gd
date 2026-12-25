class_name Stand
extends City
## The Umbrella Stand, where everybody starts: a narrow isle with one way over it. A jetty, a gap, three paper doors, a
## ring to practise in, and steps up to the court, where a great pot holds the umbrellas nobody has taken yet. Nothing
## here can hurt him, and whoever falls off is brought back. What happens on it is in scripts/core/school.gd.

const JETTY := Vector3(0, 0, 48)
const STONE_ISLE := Vector3(0, 0, 31.6)   ## a stone in the gap, with an umbrella to bounce on
const DOORS := [14.0, 9.0, 4.0]           ## where the paper doors stand
const RING_AT := Vector3(0, 0, -11.0)
const WIDE := 12.6                        ## the ring's isle
const COURT := Vector3(0, 0, -39.0)
const UP := 2.6                           ## how high the court lies
## the three umbrellas that can be taken: whose, where, its colours
const TAKE := {"duelist": Vector2(-6.4, -40.0), "guardian": Vector2(0.0, -43.4), "maiden": Vector2(6.4, -40.0)}
## the isle: round pieces, and bridges of land between them: [from, to, how wide to each side]
const LAND := [
	[Vector2(0, 48), Vector2(0, 48), 8.6],
	[Vector2(0, 31.6), Vector2(0, 31.6), 3.5],
	[Vector2(0, 14.2), Vector2(0, 0), 4.6],
	[Vector2(0, -11), Vector2(0, -11), 12.6],
	[Vector2(0, -20), Vector2(0, -30), 5.4],
	[Vector2(0, -39), Vector2(0, -39), 13.4],
]

var doors: Array = []         ## [paper, what is left of it, its rounds, torn, z]
var shown := {}               ## whose -> [umbrellas over the stone, where it stands]
var cranes: Array = []        ## paper cranes over the jetty: [node, where, there, wing, wing]
var _turning := 0.0


func _init() -> void:
	id = "stand"
	ground_paint = "ground_paved"
	title = "The Umbrella Stand"
	line = "Everybody starts here, with a plain one"
	song = "city"
	mood = Color(1.0, 0.88, 0.90, 0.30)
	calm = 0.03
	inner = 0.0
	arena = 60.0
	blossoms = 1100


func _ground() -> void:
	super()
	mats.ground.set_shader_parameter("middle", Vector2(COURT.x, COURT.z))
	mats.ground.set_shader_parameter("square", 9.3)
	mats.ground.set_shader_parameter("sand", Vector3(RING_AT.x, RING_AT.z, 10.0))


func _out(x: float, z: float, _r: float, _a: float) -> float:
	var p := Vector2(x, z)
	var least := 99.0
	for l: Array in LAND:
		least = minf(least, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])) - float(l[2]))
	return least + 0.55 * _noise.get_noise_2d(x * 0.16, z * 0.16)


func _shape(x: float, z: float, _r: float, _a: float) -> float:
	var y := 0.14 * _noise.get_noise_2d(x * 0.09, z * 0.09)
	y *= smoothstep(9.0, 12.0, Vector2(x, z).distance_to(Vector2(RING_AT.x, RING_AT.z))) * smoothstep(2.0, 5.0, absf(x))
	return y + UP * clampf((-22.6 - z) / 5.4, 0.0, 1.0)


func _paved(x: float, z: float, _r: float) -> float:
	var ring := Vector2(x, z).distance_to(Vector2(RING_AT.x, RING_AT.z))
	var v := smoothstep(10.2, 9.7, ring)
	v = maxf(v, smoothstep(2.5, 2.0, absf(x)) * float(z < 18.0 and z > -30.0) * float(ring > 9.0))
	v = maxf(v, smoothstep(2.3, 1.9, absf(x)) * float(z > 39.0))
	return maxf(v, smoothstep(9.2, 8.7, Vector2(x, z).distance_to(Vector2(COURT.x, COURT.z))))


func _asleep(_x: float, _z: float, _r: float, v: float) -> float:
	return clampf(v * 1.3, 0.0, 0.95)


func _place() -> void:
	for k in 4:
		_yards.append(Clay.new())
	_jetty()
	_cranes()
	_springs()
	_doors()
	_ring()
	_court()
	_trees()
	for a: Array in [[2.7, 43.6, -1.9], [-3.6, -31.6, 0.75]]:  # Old Haru, and Old Haru again
		var f := Folk.make("haru", on_land(a[0], a[1]), a[2])
		add_child(f)
		folk.append(f)
		rounds.append_array(f.rounds())
	_paths.clear()
	for c: Clay in _yards:
		show_mesh(c.mesh(mats.thin))


# ---------------------------------------------------------------- the jetty
func _jetty() -> void:
	var c := _at(0, 50)
	c.place = Transform3D.IDENTITY
	for k in 8:
		c.box(Transform3D(Basis(Vector3.UP, 0.02 * sin(k * 3.0)), Vector3(0, 0.07, 52.6 + 0.46 * k)), Vector3(6.0, 0.12, 0.40), Color("b98a58") if k % 2 else Color("a87848"), WOOD)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var p := on_land(3.3 * s, 47.6 + 3.5 * k)
			c.lathe([[0.24, -0.4, WOOD], [0.22, 0.70, WOOD.lightened(0.1)], [0.28, 0.76, WOOD], [0.28, 0.90, WOOD.lightened(0.15)], [0.0, 0.95, WOOD]], 9, Transform3D(Basis.IDENTITY, p))
			rounds.append([p.x, p.z, 0.3, p.y - 1.0, p.y + 1.0])
	lamp(-2.9, 40.9, RED)
	lamp(2.9, 40.9, RED)
	_boat(7.6, 57.4, 3.0, TEAL, 0.4)
	for a: Array in [[-5.2, 45.8, 0.3, 0.8], [-5.5, 46.9, 0.9, 0.62], [-5.1, 46.0, 1.1, 0.5]]:
		var up := 0.8 if a[3] == 0.5 else 0.0
		c.box(Transform3D(Basis(Vector3.UP, a[2]), on_land(a[0], a[1]) + Vector3(0, a[3] * 0.5 + up, 0)), Vector3.ONE * float(a[3]), Color("c89a5a"), WOOD)
	rounds.append([-5.3, 46.3, 0.9, -1.0, 1.2])
	# the stone in the gap, and the umbrella on it that throws him over
	_parasol(STONE_ISLE.x, STONE_ISLE.z, 1.9, 1.25, GOLD, 1, 16.5)
	for s: float in [-1.0, 1.0]:
		lamp(3.4 * s, 16.4, GOLD)


## Folded of paper, and they fly: five to catch, two of them for whoever finds out that he can jump twice.
const CRANES := [[-4.6, 50.6, 1.1], [4.9, 48.6, 1.1], [-0.6, 45.4, 2.7], [-5.2, 44.6, 2.9], [1.6, 50.4, 4.5]]
## and six high over the ring, for whoever lets himself be thrown up and glides
const HIGH := [[0.0, -5.6, 4.5], [-5.0, -13.8, 4.3], [5.0, -13.8, 4.3], [-2.6, -9.4, 5.6], [2.6, -9.4, 5.6], [0.0, -14.2, 6.2]]
## three umbrellas that open in the ring for that one lesson
const SPRINGS := [[6.4, -7.6], [-6.4, -7.6], [0.0, -18.2]]

var springs: Array = []       ## [pad, its nodes]


func _springs() -> void:
	for k in SPRINGS.size():
		var had := get_child_count()
		_parasol(SPRINGS[k][0], SPRINGS[k][1], 1.9, 1.25, [TEAL, PINK, GOLD][k], 1, 17.0)
		springs.append([pads.pop_back(), get_children().slice(had)])
		_shades.pop_back()  # they are only there for one lesson, and their shade is painted for good
	springs_open(false)


func springs_open(yes: bool) -> void:
	for s: Array in springs:
		pads.erase(s[0])
		if yes:
			pads.append(s[0])
		for n: Node3D in s[1]:
			n.visible = yes


func _cranes() -> void:
	for k in CRANES.size() + HIGH.size():
		var col := [Color("f0503c"), Color("ffb93a"), Color("4f9ae8"), Color("48bfa0"), Color("ff8ab4")][k % 5] as Color
		var high := k >= CRANES.size()
		var p: Array = HIGH[k - CRANES.size()] if high else CRANES[k]
		var at := on_land(p[0], p[1]) + Vector3(0, p[2], 0)
		var body := Clay.new()
		var pale := Color("fffaf0")
		body.box(Transform3D(Basis(Vector3.RIGHT, 0.12).scaled(Vector3(0.42, 0.7, 1.0)), Vector3.ZERO), Vector3(0.20, 0.20, 0.42), pale, col)
		body.tube([Vector3(0, 0.02, 0.18), Vector3(0, 0.30, 0.42), Vector3(0, 0.27, 0.56)], [0.05, 0.026, 0.004], pale, col, 5)
		body.tube([Vector3(0, 0.02, -0.18), Vector3(0, 0.26, -0.52)], [0.05, 0.004], col, pale, 5)
		var node: MeshInstance3D = show_mesh(body.mesh(paint.thin), Transform3D(Basis.IDENTITY, at))
		var c := [node, at, true]
		for s: float in [-1.0, 1.0]:
			var w := Clay.new()
			for back: float in [1.0, -1.0]:
				var o := w.point(Vector3(0, 0, 0.17), Vector3(0, back, 0), pale)
				w.point(Vector3(0, 0, -0.17), Vector3(0, back, 0), pale)
				w.point(Vector3(0.36 * s, 0.05, -0.06), Vector3(0, back, 0), col.lerp(pale, 0.35))
				w.point(Vector3(0.62 * s, 0.0, -0.20), Vector3(0, back, 0), col)
				w.idx.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2] if back * s > 0.0 else [o, o + 2, o + 1, o + 1, o + 2, o + 3])
			c.append(show_mesh(w.mesh(paint.thin), Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), node))
		c.append(high)
		cranes.append(c)


## All of them are there again: those over the jetty, or those high over the ring, or none.
func cranes_there(low: bool, high := false) -> void:
	for c: Array in cranes:
		c[2] = high if c[5] else low
		c[0].visible = c[2]


## The crane he touches flies on, or null.
func caught(at: Vector3) -> Variant:
	for c: Array in cranes:
		if c[2] and at.distance_to(c[0].global_position) < 1.25:
			c[2] = false
			c[0].visible = false
			return c[0].global_position
	return null


func _flutter() -> void:
	for k in cranes.size():
		var c: Array = cranes[k]
		if not c[2]:
			continue
		var t := _turning + k * 1.7
		c[0].transform = Transform3D(Basis(Vector3.UP, t * 0.9).scaled(Vector3.ONE * 1.25), c[1] + Vector3(cos(t * 0.9), 0.35 * sin(t * 1.9), -sin(t * 0.9)) * 0.45)
		for i in 2:
			c[3 + i].rotation.z = (0.55 * sin(t * 7.0) + 0.25) * (1.0 if i else -1.0)


# ---------------------------------------------------------------- doors of paper
func _doors() -> void:
	for k in DOORS.size():
		var z: float = DOORS[k]
		var c := _at(0, z)
		c.place = Transform3D(Basis.IDENTITY, on_land(0, z))
		for s: float in [-1.0, 1.0]:
			c.box(Transform3D(Basis.IDENTITY, Vector3(3.35 * s, 1.9, 0)), Vector3(0.34, 4.1, 0.34), RUST, RUST.darkened(0.2))
			c.box(Transform3D(Basis.IDENTITY, Vector3(3.35 * s, 0.1, 0)), Vector3(0.62, 0.5, 0.62), DARK)
			# and a fence of bamboo out to the edge
			for i in 6:
				var x := (3.75 + 0.30 * i) * s
				c.tube([Vector3(x, -0.5, 0.03 * sin(i * 4.0)), Vector3(x, 2.9 - 0.10 * i, 0)], [0.10, 0.085], Color("8fa04a"), Color("c0c46a"), 6)
			c.tube([Vector3(3.5 * s, 2.0, 0.12), Vector3(5.3 * s, 1.85, 0.12)], [0.05], Color("7a5a30"), Color("7a5a30"), 5)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 3.72, 0)), Vector3(7.6, 0.26, 0.30), RUST, RUST.darkened(0.2))
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 4.12, 0)), Vector3(8.4, 0.24, 0.62), Color("3a3440"), Color("2a2430"))
		var at := Transform3D(Basis.IDENTITY, on_land(0, z))
		var paper: MeshInstance3D = show_mesh(_paper(false, k), at)
		var rag: MeshInstance3D = show_mesh(_paper(true, k), at)
		rag.visible = false
		var walls := []
		for i in 15:
			walls.append([(i - 7) * 0.80, z, 0.42, -4.0, 9.0])
		rounds.append_array(walls)
		doors.append([paper, rag, walls, false, z])


## The paper of a door, or the rags of it that stay in the frame.
static func _paper(torn: bool, k: int) -> ArrayMesh:
	var c := Clay.new()
	var w := 3.2
	var tall := 3.58
	var sheet := Color("fff6e0")
	var col := [Color("ea5a4a"), Color("f0b63e"), Color("4f8fd0")][k] as Color
	if torn:
		var rim := []
		for i in 33:
			var t := i / 32.0 * 2.0 * (w * 2.0 + tall)
			var p := Vector2.ZERO
			if t < w * 2.0:
				p = Vector2(-w + t, 0.12)
			elif t < w * 2.0 + tall:
				p = Vector2(w, 0.12 + (t - w * 2.0) * (tall - 0.12) / tall)
			elif t < w * 4.0 + tall:
				p = Vector2(w - (t - w * 2.0 - tall), tall)
			else:
				p = Vector2(-w, tall - (t - w * 4.0 - tall) * (tall - 0.12) / tall)
			rim.append(p)
		for i in 32:
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[i + 1]
			var mid := (a + b) * 0.5
			var tip := mid.lerp(Vector2(0, tall * 0.5), 0.10 + 0.13 * fposmod(sin(i * 12.9) * 43.7, 1.0))
			for back: float in [1.0, -1.0]:
				var o := c.point(Vector3(a.x, a.y, 0), Vector3(0, 0.2, back), sheet)
				c.point(Vector3(b.x, b.y, 0), Vector3(0, 0.2, back), sheet)
				c.point(Vector3(tip.x, tip.y, 0.16 * sin(i * 2.0)), Vector3(0, 0.2, back), sheet.darkened(0.12))
				c.idx.append_array([o, o + 1, o + 2] if back > 0.0 else [o, o + 2, o + 1])
		return c.mesh(World.paint.thin)
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.5 + 0.06, 0)), Vector3(w * 2.0, tall - 0.12, 0.05), sheet, sheet.darkened(0.06))
	for i in 5:
		c.box(Transform3D(Basis.IDENTITY, Vector3((i - 2) * w * 0.5, tall * 0.5, 0)), Vector3(0.07, tall, 0.10), Color("6a4a34"))
	for i in 3:
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.55 + 1.25 * i, 0)), Vector3(w * 2.0, 0.07, 0.10), Color("6a4a34"))
	# an open umbrella painted over the whole of it, on both sides
	for back: float in [1.0, -1.0]:
		var o := c.point(Vector3(0, 1.72, 0.062 * back), Vector3(0, 0, back), col.lightened(0.25))
		for i in 33:
			var a := TAU * i / 32.0
			var r := 1.32 * (1.0 - 0.07 * absf(sin(a * 4.0)))
			c.point(Vector3(cos(a) * r, 1.72 + sin(a) * r, 0.062 * back), Vector3(0, 0, back), col)
		for i in 32:
			c.idx.append_array([o, o + 1 + i, o + 2 + i] if back > 0.0 else [o, o + 2 + i, o + 1 + i])
		for i in 8:
			var a := TAU * i / 8.0
			var d := Vector3(cos(a), sin(a), 0)
			c.tube([Vector3(0, 1.72, 0.07 * back), Vector3(0, 1.72, 0.07 * back) + d * 1.30], [0.028], sheet, sheet, 4)
	return c.mesh(World.paint.thin)


## He went through it.
func tear(k: int) -> void:
	var d: Array = doors[k]
	d[3] = true
	d[0].visible = false
	d[1].visible = true
	for c: Array in d[2]:
		c[4] = -99.0  # nothing stands there any more
	var at := on_land(0, d[4])
	for i in 7:
		G.fx.petals(at + Vector3((i - 3) * 0.85, 1.7, 0), Color("fff6e0"), 9, 8.0, 0.8, 1.3)
	G.fx.petals(at + Vector3(0, 1.7, 0), [Color("ea5a4a"), Color("f0b63e"), Color("4f8fd0")][k], 26, 9.0, 1.0, 1.2)


## Whole again, for the next one who starts here.
func mend_doors() -> void:
	for d: Array in doors:
		d[3] = false
		d[0].visible = true
		d[1].visible = false
		for c: Array in d[2]:
			c[4] = 9.0


# ---------------------------------------------------------------- the ring
func _ring() -> void:
	var c := _at(0, RING_AT.z)
	c.place = Transform3D.IDENTITY
	var cols := [RED, GOLD, BLUE, TEAL, PINK]
	var prev := Vector3.INF
	for k in 21:
		var a := TAU * k / 20.0 + PI * 0.05
		var p := on_land(cos(a) * 11.2, RING_AT.z + sin(a) * 11.2)
		var way_through: bool = absf(p.x) < 3.4
		if way_through:
			prev = Vector3.INF
			continue
		if k < 20:
			c.lathe([[0.17, -0.4, WOOD], [0.15, 1.05, WOOD.lightened(0.15)], [0.21, 1.10, Color("d8b45a")], [0.0, 1.30, Color("f2d27a")]], 8, Transform3D(Basis.IDENTITY, p))
			rounds.append([p.x, p.z, 0.22, p.y - 1.0, p.y + 1.2])
		if prev != Vector3.INF:
			c.tube([prev + Vector3(0, 0.95, 0), (prev + p) * 0.5 + Vector3(0, 0.62, 0), p + Vector3(0, 0.95, 0)], [0.045], Color("e8cf8c"), Color("d9b868"), 6)
			var mid := (prev + p) * 0.5 + Vector3(0, 0.60, 0)
			_hang(mid, -a + PI * 0.5, 0.52, 0.44, cols[k % 5][0], cols[(k + 2) % 5][2])
		prev = p
	lamp(-3.6, -1.2, BLUE)
	lamp(3.6, -1.2, BLUE)


# ---------------------------------------------------------------- the court with the great pot
func _court() -> void:
	var c := _at(0, -30)
	c.place = Transform3D.IDENTITY
	for k in 14:
		var z := -22.75 - 0.39 * k
		var y := UP * clampf((-22.6 - z) / 5.4, 0.0, 1.0)
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.10, z)), Vector3(5.4, 0.42, 0.42), STONE.lightened(0.08), STONE.darkened(0.16))
	for s: float in [-1.0, 1.0]:
		c.box(Transform3D(Basis(Vector3.RIGHT, atan2(UP, 5.4)), Vector3(2.95 * s, UP * 0.5 + 0.10, -25.3)), Vector3(0.40, 0.50, 6.4), STONE, DARK)
	_torii(c, -28.9, 5.0, 4.6)
	var lights := []
	for p: Vector2 in [Vector2(-3.9, -21.8), Vector2(3.9, -21.8), Vector2(-9.6, -33.0), Vector2(9.6, -33.0), Vector2(-11.0, -41.0), Vector2(11.0, -41.0)]:
		var at := on_land(p.x, p.y)
		lights.append([Transform3D(Basis.IDENTITY, at)])
		rounds.append([at.x, at.z, 0.4, at.y - 1.0, at.y + 1.8])
	many(pieces.StoneLight, lights)
	# the great pot: white, with blue waves round it, and the umbrellas nobody has taken yet
	var o := on_land(0, -48.6)
	c = _at(0, -48.6)
	c.place = Transform3D(Basis.IDENTITY, o)
	var white := Color("f8f5ee")
	var blue := Color("2f62b8")
	c.lathe([[2.5, -0.6, DARK], [2.5, 0.28, STONE], [2.3, 0.34, STONE.lightened(0.1)], [1.5, 0.35, STONE]], 24)
	c.lathe([[1.35, 0.30, blue], [1.42, 0.55, blue], [1.62, 0.62, white], [2.02, 1.5, white], [2.16, 2.5, white], [2.02, 3.3, white], [1.72, 3.85, white], [1.70, 3.95, blue], [1.92, 4.18, blue], [1.96, 4.30, white], [1.74, 4.32, white], [1.60, 3.90, Color("8a8494")], [0.0, 3.80, Color("4a4454")]], 30)
	for row in 3:
		for k in 12:
			var a := TAU * (k + 0.5 * (row % 2)) / 12.0
			var y := 1.35 + 0.62 * row
			var r: float = [1.97, 2.13, 2.13][row]
			var wave := []
			for i in 9:
				var b := a + (i / 8.0 - 0.5) * TAU / 12.0
				wave.append(Vector3(cos(b) * r, y + 0.30 * sin(PI * i / 8.0), sin(b) * r))
			c.tube(wave, [0.055], blue, blue.lightened(0.2), 5)
	rounds.append([o.x, o.z, 2.3, o.y - 1.0, o.y + 6.0])
	_shades.append([o.x, o.z, 2.6, 2.5, 0.35])
	var i := 0
	for a: Array in [["sun", 0.9, 0.5], ["lantern", -0.95, 0.4], ["dome", 0.05, 0.9], ["pike", -0.45, -0.55], ["wand", 0.55, -0.5], ["rain", -0.15, 0.1], ["fork", 1.25, -0.1], ["plain", -1.3, -0.1]]:
		var u := Umbrella.make(a[0])
		add_child(u)
		u.wakes_at = 9.0
		u.global_transform = Umbrella.pointing(o + Vector3(a[1] * 0.75, 3.1, a[2] * 0.75), Vector3(float(a[1]) * 0.42, 1.0, float(a[2]) * 0.42), 3.3 + 0.25 * (i % 3))
		i += 1
	# the three that can be taken, each over a stone of its own, with its colours behind it
	for who: String in TAKE:
		var p := on_land(TAKE[who].x, TAKE[who].y)
		var col: Color = Skills.JOBS[who].col
		c = _at(p.x, p.z)
		c.place = Transform3D(Basis.IDENTITY, p)
		c.lathe([[1.15, -0.3, DARK], [1.15, 0.20, STONE], [1.02, 0.26, STONE.lightened(0.12)], [0.66, 0.28, STONE], [0.52, 0.60, STONE], [0.66, 0.86, STONE.lightened(0.1)], [0.62, 0.94, col.darkened(0.1)], [0.0, 0.95, col]], 20)
		rounds.append([p.x, p.z, 0.95, p.y - 1.0, p.y + 1.2])
		var away := (p - on_land(0, -38.0)) * Vector3(1, 0, 1)
		away = away.normalized() if who != "guardian" else Vector3(0, 0, -1)
		var turn := atan2(-away.x, -away.z)
		var side := Vector3(cos(turn), 0, -sin(turn))
		if who != "guardian":
			for s: float in [-1.0, 1.0]:
				var q := p + away * 1.9 + side * 1.05 * s
				q.y = ground(q.x, q.z)
				c.place = Transform3D(Basis.IDENTITY, q)
				c.tube([Vector3(0, -0.4, 0), Vector3(0, 3.5, 0)], [0.07, 0.05], WOOD, WOOD.lightened(0.2), 7)
				c.ball(Vector3(0, 3.55, 0), Vector3.ONE * 0.10, Color("f2c256"), Color("d8963a"), 8, 6)
				rounds.append([q.x, q.z, 0.15, q.y - 1.0, q.y + 3.0])
				_hang(q + side * (-s) * 0.45 + Vector3(0, 3.3, 0), turn, 0.72, 2.1, col, Color("fff6e6"))
		var us := []
		for what: String in ([Skills.JOBS[who].left, Skills.JOBS[who].right] if Skills.JOBS[who].left else [Skills.JOBS[who].right]):
			var u := Umbrella.make(what)
			add_child(u)
			us.append(u)
		shown[who] = [us, p]
	_float(0.0)


## The three turn slowly over their stones.
func _float(delta: float) -> void:
	_turning += delta
	for who: String in shown:
		var us: Array = shown[who][0]
		var p: Vector3 = shown[who][1]
		var near: bool = G.hero != null and G.hero.visible and Vector2(G.hero.global_position.x - p.x, G.hero.global_position.z - p.z).length() < 5.0
		for i in us.size():
			var u: Umbrella = us[i]
			var lean := 0.0 if us.size() == 1 else (0.62 if i else -0.62)
			var up := Vector3(sin(_turning * 0.7) * 0.05, 1.0, cos(_turning * 0.7) * 0.05)
			var b := Basis(Vector3.UP, _turning * 0.5) * Basis(Vector3.BACK, lean)
			u.global_transform = Transform3D(b.scaled(Vector3.ONE * (1.25 if who != "guardian" else 1.4)), p + Vector3(0, (1.32 if us.size() == 1 else 1.45) + 0.08 * sin(_turning * 1.6), 0) + b * Vector3(0, -0.1, 0) + up * 0.02)
			u.visible = G.game == null or G.game.school == null or not G.game.school.stands_before(who)  # he has it in his hands
			u.want = 1.0 if near else 0.35
			u.glow_want = 0.6 if near else 0.25
			if delta > 0.0:
				u.tick(delta)


func step(delta: float) -> void:
	super(delta)
	if visible:
		_float(delta)
		_flutter()


# ---------------------------------------------------------------- what grows here
func _trees() -> void:
	for a: Array in [[-5.4, 51.5, 0, 0.8], [-10.4, -4.5, 1, 1.0], [10.6, -5.6, 0, 1.05], [-10.2, -18.0, 2, 0.9], [10.0, -18.6, 1, 0.95], [-9.4, -46.6, 0, 1.15], [9.6, -46.8, 1, 1.15], [-11.4, -36.6, 1, 0.9], [11.6, -36.8, 0, 0.9]]:
		var at := on_land(a[0], a[1])
		var leaves := _tree(a[2], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(a[3])), at))
		if a[2] != 2:
			leaves.material_override = paint.Blush

		rounds.append([at.x, at.z, 0.45, at.y - 1.0, at.y + 5.0])
		if Vector2(at.x - RING_AT.x, at.z - RING_AT.z).length() > 16.0:  # a dark patch in the ring looks like something is about to land
			_shades.append([at.x, at.z, 3.4 * a[3], 5.0 * a[3], 0.4])
	var bush := [[], []]
	for k in 420:
		var at := on_land(_rng.randf_range(-13.5, 13.5), _rng.randf_range(-52.0, 56.0))
		var out := _out(at.x, at.z, 0, 0)
		if out > -0.5 or out < -2.4 or absf(at.x) < 3.4 or not _free(at, 0.9) or _paved(at.x, at.z, 0) > 0.0 or absf(at.z - 9.0) < 9.0:
			continue
		if bush[0].size() + bush[1].size() > 44:
			break
		bush[k % 2].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.45, 0.9)), at)])
		_shades.append([at.x, at.z, 1.0, 0.5])
	for k in 2:
		many(pieces["Bush%d" % k], bush[k])

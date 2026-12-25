class_name Meadow
extends World
## Puddle Meadow, the first field: wet grass in a ring of stones, houses and trees that are umbrellas. Small packs hop
## about in it, and the Drum Stone calls the storm.

const DRUM := Vector3(-7.5, 0, 17.0)

var drum: MeshInstance3D


func _init() -> void:
	id = "meadow"
	title = "Puddle Meadow"
	line = "Sun and rain at once. Every roof throws you up"
	song = "meadow"
	tough = 0.85
	packs = [[-13.0, 2.0, ["hopper", "hopper", "hopper"]], [12.0, -3.0, ["hopper", "spitter", "hopper"]], [-7.0, -16.0, ["spitter", "hopper", "spitter"]], [18.0, 14.0, ["hopper", "hopper"]], [9.0, -20.0, ["whirler", "hopper"]]]


func _shape(x: float, z: float, r: float, a: float) -> float:
	var y := 0.30 * _noise.get_noise_2d(x * 0.055, z * 0.055) + 0.10 * _noise.get_noise_2d(x * 0.21, z * 0.21)
	y *= smoothstep(4.0, 24.0, r) * 1.6 + 0.4
	return y + smoothstep(27.0, 41.0, r) * (1.3 + 1.2 * sin(2.0 * a + 0.6) + 0.8 * _noise.get_noise_2d(x * 0.07 + 40.0, z * 0.07))


func _place() -> void:
	_gate(1.5, 33.0, PI, "city", "Parasol", RED, Color("ffd9a0"), Color("ff8f6a"))
	_drum_stone()
	# the great parasols: trees of this land, and every one of them throws you up
	for a: Array in [[-27.0, -22.0, 6.4, 9.4, RED, 1], [-34.5, -13.0, 5.0, 6.8, BLUE, 1], [-15.0, -35.0, 4.2, 6.2, GOLD, 1], [-36.0, 1.0, 3.6, 5.0, PINK, 0], [27.0, -31.0, 4.4, 6.0, GOLD, 1],
			[36.0, -17.0, 3.4, 4.8, TEAL, 1], [33.0, 15.0, 5.2, 7.4, PINK, 1], [-30.0, 21.0, 5.6, 8.0, TEAL, 1], [13.0, 36.0, 4.0, 5.6, BLUE, 0], [-12.0, 37.0, 3.4, 4.6, PLUM, 1], [6.0, -39.5, 3.0, 4.4, PLUM, 0]]:
		_parasol(a[0], a[1], a[2], a[3], a[4], a[5], 20.5)
	# small ones at the edge of the meadow, to start from
	for a: Array in [[-20.5, -14.5, 1.9, 1.75, GOLD], [21.5, -12.5, 1.9, 1.75, TEAL], [22.0, 13.0, 1.9, 1.75, PLUM], [-21.5, 12.5, 1.9, 1.75, PINK], [0.5, -25.5, 1.9, 1.75, RED]]:
		_parasol(a[0], a[1], a[2], a[3], a[4], 1, 17.5)
	for a: Array in [[-21.0, -31.5, 0.45, 1.0, RED, 1], [16.5, -33.5, -0.35, 0.85, BLUE, 1], [35.5, -3.0, -1.35, 0.9, PINK, 1], [-37.5, 11.0, 1.4, 0.8, GOLD, 1]]:
		_house(a[0], a[1], a[2], a[3], a[4])
	# trees
	for a: Array in [[33.5, -25.0, 0, 1.0], [38.0, 6.0, 1, 0.95], [27.0, 27.5, 2, 1.0], [-24.0, 32.0, 0, 0.9], [-38.0, -21.0, 1, 1.05], [2.0, 40.0, 1, 0.8], [-5.0, -38.0, 2, 0.85], [-40.5, 6.0, 2, 0.7]]:
		var at := on_land(a[0], a[1])
		var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * float(a[3])), at)
		show_mesh(pieces["SakuraT%d" % a[2]], t)
		show_mesh(pieces["SakuraL%d" % a[2]], t)
		rounds.append([at.x, at.z, 0.45, at.y - 1.0, at.y + 5.0])
		_shades.append([at.x, at.z, 3.6 * a[3], 5.0 * a[3]])
	# the hedge: bushes and stones behind the ring
	var bush := [[], []]
	for k in 74:
		var a := TAU * k / 74.0 + _rng.randf_range(-0.03, 0.03)
		var r := _rng.randf_range(31.0, 41.0)
		var at := on_land(cos(a) * r, sin(a) * r)
		if _free(at, 1.4):
			bush[k % 2].append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.75, 1.35)), at)])
			_shades.append([at.x, at.z, 1.5, 0.6])
	for k in 2:
		many(pieces["Bush%d" % k], bush[k])
	for k in 9:
		var a := TAU * (k + 0.4) / 9.0
		var r := _rng.randf_range(36.0, 42.0)
		var at := on_land(cos(a) * r, sin(a) * r)
		if _free(at, 1.6):
			show_mesh(pieces["Rock%d" % (k % 4)], Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * 0.8), at))
			rounds.append([at.x, at.z, 1.2, at.y - 1.0, at.y + 1.0])
	_stones()
	_near_isles()


## Three isles you can glide to, each with an umbrella still asleep.
func _near_isles() -> void:
	var i := 0
	for a: Array in [[-58.0, -46.0, 9.0, "fork", TEAL], [62.0, -40.0, 10.0, "pike", GOLD], [54.0, 44.0, 9.5, "wand", PINK]]:
		_isle(a[0], a[1], a[2], 1.25, i)
		isles.append([a[0], a[1], a[2], 6.6])
		var in_ := Vector2(a[0], a[1]).normalized()
		_parasol(a[0] + in_.x * 3.6, a[1] + in_.y * 3.6, 2.6, 4.2, a[4], 1, 21.0, a[2])
		var c := Clay.new()
		c.lathe([[1.0, -0.1, Color("9d968c")], [0.95, 0.22, Color("c9c0b0")], [0.72, 0.26, Color("b0a698")], [0.66, 0.58, Color("d8cfbf")], [0.0, 0.60, Color("d8cfbf")]], 12)
		var at := Vector3(a[0] - in_.x * 1.2, a[2], a[1] - in_.y * 1.2)
		show_mesh(c.mesh(mats.prop), Transform3D(Basis.IDENTITY, at))
		var u := Umbrella.make(a[3])
		add_child(u)
		u.global_transform = Umbrella.pointing(at + Vector3(0, 1.0, 0), Vector3(0.10, 1, 0.06), 1.25)
		sleepers.append([at + Vector3(0, 0.6, 0), a[3], u])
		i += 1


func _stones() -> void:
	var c := Clay.new()
	c.ball(Vector3.ZERO, Vector3(0.62, 0.30, 0.36), Color("d6cbb8"), Color("8f867a"), 10, 6)
	var spots := []
	for k in 150:
		var a := TAU * k / 150.0
		var r := RING + 0.5 * sin(a * 7.0)
		var at := on_land(cos(a) * r, sin(a) * r)
		var skip := false
		for p: Array in _paths:
			skip = skip or Vector2(at.x, at.z).distance_to((p[0] as Vector2).normalized() * RING) < 2.0
		if not skip:
			spots.append([Transform3D(Basis(Vector3.UP, -a + PI * 0.5 + _rng.randf_range(-0.12, 0.12)).scaled(Vector3(_rng.randf_range(0.85, 1.1), _rng.randf_range(0.8, 1.35), _rng.randf_range(0.85, 1.2))), at + Vector3(0, 0.10, 0))])
	many(c.mesh(mats.prop), spots)


## A drum of stone on a foot, under an umbrella of its own. Whoever strikes it calls the storm.
func _drum_stone() -> void:
	var at := on_land(DRUM.x, DRUM.z)
	var c := Clay.new()
	var stone := Color("b9b2a8")
	var dark := Color("7f7a78")
	var skin := Color("f3e3c0")
	c.lathe([[1.25, -0.4, dark], [1.25, 0.16, stone], [1.05, 0.22, stone], [0.95, 0.46, stone], [0.55, 0.52, dark], [0.45, 0.80, stone]], 14)
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.62, 0))
	c.lathe([[0.0, -0.52, skin], [0.78, -0.52, skin], [0.86, -0.50, Color("6a3a24")], [0.98, -0.30, Color("a34a34")], [1.02, 0.0, Color("b9543a")], [0.98, 0.30, Color("a34a34")], [0.86, 0.50, Color("6a3a24")], [0.78, 0.52, skin], [0.0, 0.52, skin]], 18, lie)
	for k in 12:
		var a := TAU * k / 12.0
		for z: float in [-0.48, 0.48]:
			c.ball(lie * Vector3(cos(a) * 0.86, z, sin(a) * 0.86), Vector3.ONE * 0.045, Color("ffcf6a"), Color("d8963a"), 6, 4)
	# a bolt painted on both skins
	for z: float in [-0.545, 0.545]:
		var o := c.v.size()
		for q: Vector2 in [Vector2(0.14, 0.42), Vector2(-0.26, -0.06), Vector2(-0.02, -0.06), Vector2(-0.14, -0.42), Vector2(0.26, 0.08), Vector2(0.03, 0.08)]:
			c.point(Vector3(q.x, 1.62 + q.y, z), Vector3(0, 0, signf(z)), Color("f2a92c"))
		c.idx.append_array([o, o + 1, o + 5, o + 1, o + 2, o + 5, o + 2, o + 3, o + 4, o + 2, o + 4, o + 5])
	c.tube([Vector3(0, 2.5, 0.0), Vector3(0, 3.55, 0)], [0.07], Color("7a4c30"), Color("a8764c"), 6)
	drum = show_mesh(c.mesh(mats.thin), Transform3D(Basis(Vector3.UP, 0.5), at))
	var node := Umbrella.roof(1.7, PLUM[0], PLUM[1], GOLD[2], 2, 10)
	add_child(node)
	var top := at + Vector3(0, 3.6, 0)
	node.transform = Transform3D(Basis.IDENTITY, top)
	pads.append([top, 1.6, 18.5, node, 0.0, 0.0])
	rounds.append([at.x, at.z, 1.0, at.y - 1.0, at.y + 2.6])
	_shades.append([at.x, at.z, 1.6, 3.0])

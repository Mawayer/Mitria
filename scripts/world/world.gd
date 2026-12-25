class_name World
extends Node3D
## Parasol Isle, made in code when the game starts: the meadow, the houses and trees that are umbrellas, the isles
## round it and the weather over it. It is also the one place that answers "what is under these feet". No physics
## bodies: the ground is a table of heights, the rest are circles, discs and bouncing canopies.

const VOID_Y := -14.0
const N := 121
const HALF := 60.0
const RING := 28.5            ## the stones round the meadow
const SLANT := Vector2(0.62, 0.36)

var h := PackedFloat32Array()
var height_tex: ImageTexture
var plot_tex: ImageTexture
var bloom_tex: ImageTexture
var tex := {}
var isles: Array = []         ## [x, z, y, r]
var rounds: Array = []        ## [x, z, r, bottom, top]
var pads: Array = []          ## canopies that throw you up: [top, radius, speed, node, pressed, wobble]
var updrafts: Array = []
var sleepers: Array = []      ## [Vector3, kind, umbrella]
var pieces := {}
var mats := {}
var storm := 0.35
var storm_want := 0.35
var rainbow := 0.0
var rainbow_want := 0.25
var rain := 0.35
var bolt := 0.0
var _rng := RandomNumberGenerator.new()
var _bloom := PackedByteArray()
var _soft := PackedFloat32Array()
var _patches: Array = []      ## [x, z, r, amount, age]
var _bloom_in := 0.0
var _drifters: Array = []
var _noise := FastNoiseLite.new()


func _init() -> void:
	name = "World"


func build() -> void:
	_rng.seed = 7
	_noise.seed = 3
	_noise.frequency = 1.0
	for t: String in ["noise", "leaves", "atlas"]:
		tex[t] = load("res://tex/%s.png" % t)
	_heights()
	_materials()
	_read_pieces()
	_place()
	_plot()
	_ground()
	_grass()
	_flowers()
	_sky()


# ---------------------------------------------------------------- what is where
static func edge(a: float) -> float:
	return 45.0 + 2.4 * sin(3.0 * a + 1.0) + 1.6 * sin(5.0 * a + 2.2) + 0.7 * sin(11.0 * a)


func _heights() -> void:
	h.resize(N * N)
	for j in N:
		for i in N:
			var x := i - HALF
			var z := j - HALF
			var r := sqrt(x * x + z * z)
			var a := atan2(z, x)
			var y := 0.30 * _noise.get_noise_2d(x * 0.055, z * 0.055) + 0.10 * _noise.get_noise_2d(x * 0.21, z * 0.21)
			y *= smoothstep(4.0, 24.0, r) * 1.6 + 0.4
			y += smoothstep(27.0, 41.0, r) * (1.3 + 1.2 * sin(2.0 * a + 0.6) + 0.8 * _noise.get_noise_2d(x * 0.07 + 40.0, z * 0.07))
			var out := r - edge(a)
			if out > -2.0:
				y -= 0.10 * (out + 2.0) * (out + 2.0) if out < 0.0 else 0.4 + 44.0 * pow(smoothstep(0.0, 9.0, out), 0.7)
			h[j * N + i] = y
	height_tex = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array()))


func ground(x: float, z: float) -> float:
	var u := clampf(x + HALF, 0.0, N - 1.001)
	var v := clampf(z + HALF, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * N + i
	return (h[k] * (1.0 - u) + h[k + 1] * u) * (1.0 - v) + (h[k + N] * (1.0 - u) + h[k + N + 1] * u) * v


func normal(x: float, z: float) -> Vector3:
	return Vector3(ground(x - 0.6, z) - ground(x + 0.6, z), 1.2, ground(x, z - 0.6) - ground(x, z + 0.6)).normalized()


## The highest thing to stand on at (x, z) no more than `step` above `y`. The second value says what it is:
## 0 ground, 1 an isle, 2 and more: a canopy (2 + its number).
func floor_at(x: float, y: float, z: float, step := 0.6) -> Vector2:
	var best := ground(x, z)
	var kind := 0.0
	for a: Array in isles:
		var dx: float = x - a[0]
		var dz: float = z - a[1]
		if a[2] <= y + step and a[2] > best and dx * dx + dz * dz < a[3] * a[3]:
			best = a[2]
			kind = 1.0
	for k in pads.size():
		var p: Array = pads[k]
		var dx: float = x - p[0].x
		var dz: float = z - p[0].z
		var d2: float = (dx * dx + dz * dz) / (p[1] * p[1])
		if d2 < 1.0:
			var top: float = p[0].y - d2 * p[1] * 0.42
			if top <= y + step and top > best:
				best = top
				kind = 2.0 + k
	return Vector2(best, kind)


func push_out(p: Vector3, r: float) -> Vector3:
	for c: Array in rounds:
		var dx: float = p.x - c[0]
		var dz: float = p.z - c[1]
		var want: float = c[2] + r
		var d2 := dx * dx + dz * dz
		if d2 < want * want and p.y < c[4] - 0.3 and p.y + 1.4 > c[3]:
			var d := sqrt(d2)
			if d < 0.001:
				p.x += want
			else:
				p.x += dx / d * (want - d)
				p.z += dz / d * (want - d)
	return p


func walk(p: Vector3, move: Vector3, r: float, in_air := false) -> Vector3:
	var to := p + move
	if absf(to.x) > 130.0 or absf(to.z) > 130.0:
		return p
	if in_air and ground(to.x, to.z) > p.y + 0.45:
		return p
	return push_out(to, r)


## How far the eye may stand from `from` toward `to` before something solid is between them (0 to 1).
func sight(from: Vector3, to: Vector3) -> float:
	for k in range(1, 9):
		var t := k / 8.0
		var p := from.lerp(to, t)
		if ground(p.x, p.z) > p.y + 2.6:
			return maxf(t - 0.12, 0.3)
		for c: Array in rounds:
			if c[2] > 1.6 and p.y < c[4] and Vector2(p.x - c[0], p.z - c[1]).length() < c[2] + 0.4:
				return maxf(t - 0.12, 0.3)
	return 1.0


func over_void(x: float, z: float) -> bool:
	return ground(x, z) < -8.0


## A canopy gives and throws back. Returns the speed it throws with.
func bounce(k: int) -> float:
	pads[k][4] = 1.0
	return pads[k][2]


# ---------------------------------------------------------------- flowers follow the umbrellas
func bloom(at: Vector3, r: float, amount := 1.0) -> void:
	if _patches.size() < 40:
		_patches.append([at.x, at.z, r, amount, 0.0])


func bloom_at(x: float, z: float) -> float:
	return _soft[clampi(roundi(z + HALF), 0, N - 1) * N + clampi(roundi(x + HALF), 0, N - 1)]


## The share of the meadow that is in flower.
func in_bloom() -> float:
	var sum := 0.0
	var c := 0
	for z in range(-26, 27, 2):
		for x in range(-26, 27, 2):
			if x * x + z * z < 676:
				c += 1
				sum += 1.0 if bloom_at(x, z) > 0.45 else 0.0
	return sum / c


## The flowers close again: a new storm begins.
func wilt() -> void:
	_patches.clear()
	_first_bloom()
	_send_bloom()


func _first_bloom() -> void:
	_soft.resize(N * N)
	_bloom.resize(N * N)
	for j in N:
		for i in N:
			var x := i - HALF
			var z := j - HALF
			var r := sqrt(x * x + z * z)
			var v := 0.5 + 0.9 * _noise.get_noise_2d(x * 0.11 + 9.0, z * 0.11)
			_soft[j * N + i] = clampf(v * 1.15, 0.0, 0.85) if r > RING - 1.5 else clampf((v - 0.72) * 2.0, 0.0, 0.5)


func _send_bloom() -> void:
	for k in _soft.size():
		_bloom[k] = int(_soft[k] * 255.0)
	var img := Image.create_from_data(N, N, false, Image.FORMAT_R8, _bloom)
	if bloom_tex:
		bloom_tex.update(img)
	else:
		bloom_tex = ImageTexture.create_from_image(img)


func _grow(delta: float) -> void:
	_bloom_in -= delta
	if _patches.is_empty() or _bloom_in > 0.0:
		return
	_bloom_in = 0.07
	for p: Array in _patches:
		p[4] += 0.07
		var r: float = p[2] * minf(p[4] / 0.7 + 0.15, 1.0)
		for j in range(maxi(floori(p[1] - r + HALF), 0), mini(ceili(p[1] + r + HALF), N - 1) + 1):
			for i in range(maxi(floori(p[0] - r + HALF), 0), mini(ceili(p[0] + r + HALF), N - 1) + 1):
				var d := Vector2(i - HALF - p[0], j - HALF - p[1]).length() / r
				if d < 1.0:
					var k := j * N + i
					var goal: float = p[3] * smoothstep(1.0, 0.55, d)
					if goal > _soft[k]:
						_soft[k] = minf(_soft[k] + 0.22, goal)
						_bloom[k] = int(_soft[k] * 255.0)
	_patches = _patches.filter(func(p: Array) -> bool: return p[4] < 1.1)
	bloom_tex.update(Image.create_from_data(N, N, false, Image.FORMAT_R8, _bloom))


# ---------------------------------------------------------------- setting it up
func _mat(id: String, shader: String, textures := {}, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in textures:
		m.set_shader_parameter(k, textures[k])
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	mats[id] = m
	return m


func _materials() -> void:
	_mat("kit", "kit", {"atlas": tex.atlas})
	_mat("lid", "lid", {"noise": tex.noise, "height": height_tex})
	_mat("Tree", "leaf", {"leaves": tex.leaves}, {"deep": Color("1f6a3c"), "full": Color("6fc24a"), "other": Color("c6e86a")})
	_mat("Blush", "leaf", {"leaves": tex.leaves}, {"deep": Color("cf5f8f"), "full": Color("ffa3c6"), "other": Color("ffd9e6")})
	_mat("Bush", "leaf", {"leaves": tex.leaves}, {"deep": Color("1c5e3a"), "full": Color("58ad45"), "other": Color("a9d95a"), "sway": 0.6})
	mats["prop"] = Clay.prop_mat()
	mats["thin"] = Clay.prop_mat(true)


func _read_pieces() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pieces.json"))
	var f := FileAccess.open("res://data/pieces.bin", FileAccess.READ)
	for id: String in table:
		var t: Dictionary = table[id]
		f.seek(int(t.at))
		var c := int(t.verts)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(c * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(c * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(c * 8).to_vector2_array()
		var tone := f.get_buffer(c * 4).to_float32_array()
		var col := PackedColorArray()
		col.resize(c)
		for i in c:
			col[i] = Color(tone[i] * 0.8, 0, 0)
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(t.indices) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mats.Bush if id.begins_with("Bush") else (mats.Tree if t.kind == "leaf" else mats[t.kind]))
		pieces[id] = m


func show_mesh(m: Mesh, at := Transform3D.IDENTITY, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(node)
	return node


func many(m: Mesh, spots: Array, colours := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # without it the renderer multiplies every corner's shade by black
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = spots.size()
	for k in spots.size():
		mm.set_instance_transform(k, spots[k][0])
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, spots[k][1] if colours else Color(_rng.randf(), 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func on_land(x: float, z: float) -> Vector3:
	return Vector3(x, ground(x, z), z)


const RED := [Color("f0543c"), Color("c22a2c"), Color("ffd98a")]
const BLUE := [Color("3f9ad0"), Color("1f5f9e"), Color("ffe6a0")]
const GOLD := [Color("f6b83e"), Color("d9822a"), Color("fff0c4")]
const PINK := [Color("f58fb6"), Color("d25a92"), Color("fff0f4")]
const TEAL := [Color("4cc4b0"), Color("1f8a8c"), Color("fff2b8")]
const PLUM := [Color("a184e6"), Color("6c4bbd"), Color("ffe2f0")]
var _shades: Array = []       ## what darkens the grass: [x, z, r, height]


func _place() -> void:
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
	_far_isles()


func _free(at: Vector3, r: float) -> bool:
	for c: Array in rounds:
		if Vector2(at.x - c[0], at.z - c[1]).length() < c[2] + r:
			return false
	return true


func _parasol(x: float, z: float, r: float, tall: float, col: Array, pattern: int, throws: float, base := -999.0) -> void:
	var at := on_land(x, z) if base < -900.0 else Vector3(x, base, z)
	var small := r < 2.5
	var bend := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * tall * 0.055
	var trunk := Clay.new()
	var bark := Color("7a4c30")
	var pale := Color("a8764c")
	if small:
		trunk.tube([Vector3(0, -0.3, 0), Vector3(0, tall * 0.6, 0), Vector3(0, tall - 0.05, 0)], [0.10, 0.075, 0.06], bark, pale, 8)
	else:
		var w := 0.075 * r + 0.10
		trunk.tube([Vector3(0, -0.6, 0), Vector3(0, 0.25, 0), bend * 0.4 + Vector3(0, tall * 0.35, 0), bend + Vector3(0, tall * 0.65, 0), Vector3(0, tall - 0.1, 0)], [w * 2.0, w * 1.25, w * 0.92, w * 0.7, w * 0.42], bark, pale, 9)
		for k in 5:
			var a := TAU * k / 5.0 + _rng.randf_range(-0.3, 0.3)
			var out := Vector3(cos(a), 0, sin(a))
			var from := bend * 0.8 + Vector3(0, tall * 0.60, 0)
			trunk.tube([from, from + out * r * 0.20 + Vector3(0, tall * 0.12, 0), Vector3(0, tall - r * 0.20, 0) + out * r * 0.50], [w * 0.5, w * 0.36, w * 0.2], bark, pale, 6)
		for k in 4:
			var a := TAU * k / 4.0 + 0.5
			trunk.tube([Vector3(0, 0.30, 0), Vector3(cos(a), 0, sin(a)) * w * 1.7 + Vector3(0, 0.05, 0), Vector3(cos(a), 0, sin(a)) * w * 2.8 + Vector3(0, -0.3, 0)], [w * 0.65, w * 0.45, w * 0.15], bark, bark, 6)
		rounds.append([x, z, w * 1.15, at.y - 1.0, at.y + tall - 0.8])
	show_mesh(trunk.mesh(mats.thin), Transform3D(Basis.IDENTITY, at))
	var node := Umbrella.roof(r, col[0], col[1], col[2], pattern, 8 if small else 12)
	add_child(node)
	var top := at + Vector3(0, tall, 0)
	node.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), top)
	pads.append([top, r * 0.97, throws, node, 0.0, 0.0])
	if base < -900.0:
		_shades.append([x, z, r * 0.95, tall - r * 0.2])


func _house(x: float, z: float, turn: float, size: float, col: Array) -> void:
	var at := on_land(x, z)
	var c := Clay.new()
	var wall := Color("fbeed2")
	var low := Color("d9c096")
	var wood := Color("7d4d2e")
	c.lathe([[2.62, -0.6, Color("9a948c")], [2.62, 0.28, Color("b8b0a4")], [2.45, 0.32, low], [2.42, 1.1, wall], [2.28, 2.6, wall]], 22)
	# beams, a round door and two windows, all on the side it faces (-Z)
	for k in 7:
		var a := TAU * (k + 0.5) / 7.0 + PI * 0.5
		c.tube([Vector3(cos(a) * 2.46, 0.25, sin(a) * 2.46), Vector3(cos(a) * 2.30, 2.6, sin(a) * 2.30)], [0.10], wood, wood, 5)
	_arch(c, 0.0, 2.50, 0.62, 1.62, wood.darkened(0.25), 0.05)
	_arch(c, 0.0, 2.56, 0.50, 1.48, Color("a5673a"), 0.08)
	c.ball(Vector3(0.28, 0.85, -2.62), Vector3.ONE * 0.05, Color("f0c25a"))
	for s: float in [-0.92, 0.92]:
		_arch(c, s, 2.48, 0.36, 0.72, wood, 1.02)
		_arch(c, s, 2.53, 0.26, 0.58, Color(1.0, 0.80, 0.42, 0.0), 1.09)
	c.tube([Vector3(1.1, 2.2, 0.8), Vector3(1.3, 4.35, 0.9)], [0.24, 0.20], Color("a89a8a"), Color("c0b2a0"), 8)
	show_mesh(c.mesh(mats.thin), Transform3D(Basis(Vector3.UP, turn + PI).scaled(Vector3.ONE * size), at))
	var node := Umbrella.roof(4.0 * size, col[0], col[1], col[2], 1, 12)
	add_child(node)
	var top := at + Vector3(0, 4.15 * size, 0)
	node.transform = Transform3D(Basis(Vector3.UP, turn), top)
	pads.append([top, 3.9 * size, 20.5, node, 0.0, 0.0])
	rounds.append([x, z, 2.6 * size, at.y - 1.0, at.y + 2.6 * size])
	_shades.append([x, z, 3.9 * size, 3.0 * size])
	_paths.append([Vector2(x, z), Vector2(x, z) * 0.70])
var _paths: Array = []


## A flat arched panel bent round the wall: `angle` to the side of the front, `r` from the middle.
func _arch(c: Clay, angle: float, r: float, half: float, tall: float, col: Color, from: float) -> void:
	var o := c.v.size()
	var pts := [Vector2(-half, 0), Vector2(half, 0)]
	for k in 7:
		var a := PI * k / 6.0
		pts.append(Vector2(cos(a) * half, tall - half + sin(a) * half))
	for p: Vector2 in pts:
		var a := angle + p.x / r
		var d := Vector3(sin(a), 0, -cos(a))
		c.point(d * r + Vector3(0, from + p.y, 0), d, col)
	for k in range(1, pts.size() - 1):
		c.idx.append_array([o, o + k, o + k + 1])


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


func _isle(x: float, z: float, y: float, size: float, k: int) -> void:
	var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, y, z))
	show_mesh(pieces["Isle%d" % k], t)
	show_mesh(pieces["Lid%d" % k], t)


func _far_isles() -> void:
	# three you can reach, each with an umbrella still asleep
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
	# and some you cannot
	for k in 9:
		var a := TAU * k / 9.0 + 0.32
		var far := _rng.randf_range(125.0, 210.0)
		var at := Vector3(cos(a) * far, _rng.randf_range(8.0, 46.0), sin(a) * far)
		var s := _rng.randf_range(1.6, 3.0)
		_isle(at.x, at.z, at.y, s, k % 6)
		var col: Array = [RED, GOLD, PINK, BLUE, TEAL][k % 5]
		var c := Clay.new()
		c.tube([Vector3.ZERO, Vector3(0, 3.2 * s, 0)], [0.32 * s, 0.16 * s], Color("7a4c30"), Color("a8764c"), 6)
		show_mesh(c.mesh(mats.prop), Transform3D(Basis.IDENTITY, at))
		var node := Umbrella.roof(2.8 * s, col[0], col[1], col[2], 1, 10, false)
		add_child(node)
		node.position = at + Vector3(0, 3.2 * s, 0)
		var t := Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.55 * s), at + Vector3(sin(a) * 3.0, 0, cos(a) * 3.0) * s)
		show_mesh(pieces["SakuraT%d" % (k % 3)], t)
		show_mesh(pieces["SakuraL%d" % (k % 3)], t)
	# umbrellas that sail through the sky, some the right way up and some as boats
	for k in 13:
		var a := TAU * k / 13.0 + _rng.randf_range(-0.2, 0.2)
		var far := _rng.randf_range(42.0, 105.0)
		var r := _rng.randf_range(1.4, 2.6)
		var col: Array = [RED, BLUE, GOLD, PINK, TEAL, PLUM][k % 6]
		var root := Node3D.new()
		add_child(root)
		var node := Umbrella.roof(r, col[0], col[1], col[2], 1 if k % 2 == 0 else 0, 8, false)
		root.add_child(node)
		var c := Clay.new()
		c.tube([Vector3(0, 0, 0), Vector3(0, -1.65 * r, 0), Vector3(0.10 * r, -1.85 * r, 0), Vector3(0.30 * r, -1.80 * r, 0), Vector3(0.32 * r, -1.66 * r, 0)], [0.030 * r], Color("7a4a2a"), Color("a8764c"), 5)
		show_mesh(c.mesh(mats.prop), Transform3D.IDENTITY, root)
		root.rotation = Vector3(PI + _rng.randf_range(-0.2, 0.2) if k % 3 == 0 else _rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0)
		_drifters.append([root, Vector3(cos(a) * far, _rng.randf_range(15.0, 38.0), sin(a) * far), _rng.randf() * TAU, root.rotation])


## Sun, grass and bare earth of the meadow, drawn once on a small sheet.
func _plot() -> void:
	var s := 242
	var data := PackedByteArray()
	data.resize(s * s * 3)
	for j in s:
		for i in s:
			var x := (i + 0.5) * 0.5 - 60.5
			var z := (j + 0.5) * 0.5 - 60.5
			var r := sqrt(x * x + z * z)
			var wob := _noise.get_noise_2d(x * 0.16, z * 0.16)
			var earth := smoothstep(0.36, 0.62, wob - 0.02 * maxf(0.0, r - 24.0)) * (1.0 if r < 27.0 else 0.4)
			for p: Array in _paths:
				var a: Vector2 = p[0]
				var b: Vector2 = p[1]
				var q := Vector2(x, z) - a
				var t := clampf(q.dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				earth = maxf(earth, smoothstep(1.5, 0.8, q.distance_to((b - a) * t) + wob * 1.2) * (1.0 - 0.7 * t))
			var out := r - edge(atan2(z, x))
			var grass := (1.0 - smoothstep(0.35, 0.6, earth)) * smoothstep(-0.4, -2.0, out)
			var k := (j * s + i) * 3
			data[k] = 255
			data[k + 1] = int(255.0 * grass)
			data[k + 2] = int(255.0 * earth)
	for c: Array in _shades:
		var at := Vector2(c[0], c[1]) + SLANT * float(c[3])
		var r: float = c[2] * 1.12
		for j in range(maxi(int((at.y - r + 60.5) * 2.0), 0), mini(int((at.y + r + 60.5) * 2.0) + 1, s)):
			for i in range(maxi(int((at.x - r + 60.5) * 2.0), 0), mini(int((at.x + r + 60.5) * 2.0) + 1, s)):
				var d := Vector2((i + 0.5) * 0.5 - 60.5, (j + 0.5) * 0.5 - 60.5).distance_to(at) / r
				var k := (j * s + i) * 3
				data[k] = int(data[k] * lerpf(0.12, 1.0, smoothstep(0.80, 1.0, d)))
	plot_tex = ImageTexture.create_from_image(Image.create_from_data(s, s, false, Image.FORMAT_RGB8, data))
	_first_bloom()
	_send_bloom()


func _land_textures() -> Dictionary:
	return {"height": height_tex, "noise": tex.noise, "plot": plot_tex, "bloom": bloom_tex}


func _ground() -> void:
	_mat("ground", "ground", _land_textures())
	var step := 30
	for cj in range(0, N - 1, step):
		for ci in range(0, N - 1, step):
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var idx := PackedInt32Array()
			for j in step + 1:
				for i in step + 1:
					var a := ci + i
					var b := cj + j
					verts.append(Vector3(a - HALF, h[b * N + a], b - HALF))
					norms.append(Vector3(h[b * N + maxi(a - 1, 0)] - h[b * N + mini(a + 1, N - 1)], 2.0, h[maxi(b - 1, 0) * N + a] - h[mini(b + 1, N - 1) * N + a]).normalized())
			var w := step + 1
			for j in step:
				for i in step:
					var o := j * w + i
					if maxf(maxf(verts[o].y, verts[o + 1].y), maxf(verts[o + w].y, verts[o + w + 1].y)) < -34.0:
						continue
					if absf(verts[o].y - verts[o + w + 1].y) < absf(verts[o + 1].y - verts[o + w].y):
						idx.append_array([o, o + 1, o + w + 1, o, o + w + 1, o + w])
					else:
						idx.append_array([o, o + 1, o + w, o + 1, o + w + 1, o + w])
			if idx.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = verts
			arr[Mesh.ARRAY_NORMAL] = norms
			arr[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, mats.ground)
			show_mesh(m)


func _grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := TAU * k / 5.0 + _rng.randf_range(-0.4, 0.4)
		var root := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.03, 0.17)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.042
		var tall := _rng.randf_range(0.42, 0.72)
		var lean := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.08, 0.24)
		var mid := root + lean * 0.35 + Vector3(0, tall * 0.55, 0)
		for v: Vector3 in [root - side, root + side, mid - side * 0.75, root + side, mid + side * 0.75, mid - side * 0.75, mid - side * 0.75, mid + side * 0.75, root + lean + Vector3(0, tall, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	st.index()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 7600
	var span := 50.0
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.35)), Vector3(_rng.randf() * span, 0, _rng.randf() * span)))
	mm.mesh.surface_set_material(0, _mat("grass", "grass", _land_textures(), {"span": span}))
	_everywhere(mm)


func _everywhere(mm: MultiMesh) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	add_child(node)
	return node


func _flowers() -> void:
	var c := Clay.new()
	var stem := Color(0.20, 0.46, 0.14, 1.0)
	c.idx.append_array([c.point(Vector3(-0.016, 0, 0), Vector3.UP, stem), c.point(Vector3(0.016, 0, 0), Vector3.UP, stem), c.point(Vector3(0, 0.26, 0), Vector3.UP, stem)])
	var leaf := Color(0.28, 0.56, 0.17, 1.0)
	c.idx.append_array([c.point(Vector3(0, 0.02, 0), Vector3.UP, leaf), c.point(Vector3(0.10, 0.10, 0.05), Vector3.UP, leaf), c.point(Vector3(0.03, 0.12, -0.04), Vector3.UP, leaf)])
	var heart := c.point(Vector3(0, 0.262, 0), Vector3.UP, Color(0.62, 1, 1, 0))
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var rim := []
		for q: Vector2 in [Vector2(0.060, 0.040), Vector2(0.105, 0.046), Vector2(0.138, 0.024), Vector2(0.138, -0.024), Vector2(0.105, -0.046), Vector2(0.060, -0.040)]:
			rim.append(c.point(d * q.x + side * q.y + Vector3(0, 0.292 - q.x * 0.05, 0), Vector3.UP, Color(1.0 if q.x > 0.1 else 0.88, 1, 1, 0)))
		for j in 5:
			c.idx.append_array([heart, rim[j], rim[j + 1]])
	var gold := Color(1.0, 0.80, 0.25, 1.0)
	for k in 6:
		var a := TAU * k / 6.0
		c.idx.append_array([c.point(Vector3(cos(a), 0, sin(a)) * 0.035 + Vector3(0, 0.292, 0), Vector3.UP, gold), c.point(Vector3(cos(a + PI / 3), 0, sin(a + PI / 3)) * 0.035 + Vector3(0, 0.292, 0), Vector3.UP, gold), c.point(Vector3(0, 0.305, 0), Vector3.UP, gold)])
	var spots := []
	while spots.size() < 2600:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 43.0
		var at := on_land(cos(a) * r, sin(a) * r)
		var kind := fposmod(_noise.get_noise_2d(at.x * 0.10 + 70.0, at.z * 0.10) * 1.6 + 0.5 + _rng.randf_range(-0.16, 0.16), 1.0)
		if r < edge(a) - 2.0:
			spots.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.75)), at), Color(_rng.randf(), _rng.randf_range(0.02, 0.60), kind, 0)])
	var node := many(c.mesh(_mat("flower", "flower", _land_textures())), spots, true)
	node.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 20, 100))


func _sky() -> void:
	var ball := SphereMesh.new()
	ball.radius = 900.0
	ball.height = 1800.0
	ball.radial_segments = 32
	ball.rings = 16
	ball.material = _mat("sky", "sky", {"noise": tex.noise})
	mats.sky.render_priority = -100
	show_mesh(ball).custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var sea := PlaneMesh.new()
	sea.size = Vector2(1700, 1700)
	sea.subdivide_width = 90
	sea.subdivide_depth = 90
	sea.material = _mat("clouds", "clouds", {"noise": tex.noise})
	show_mesh(sea, Transform3D(Basis.IDENTITY, Vector3(0, -24, 0))).extra_cull_margin = 40.0
	# round clouds, three shapes many times
	var puffs := []
	for k in 3:
		var c := Clay.new()
		for i in 9:
			var x := (i - 4) * 5.2 + _rng.randf_range(-1.5, 1.5)
			var size := (11.0 - absf(i - 4) * 1.7) * _rng.randf_range(0.8, 1.15)
			c.ball(Vector3(x, size * 0.45, _rng.randf_range(-4, 4)), Vector3(size, size * 0.9, size * 0.9), Color.WHITE, Color(0, 0, 0, -1), 12, 8)
		c.ball(Vector3(_rng.randf_range(-6, 6), 11.0, 0), Vector3.ONE * _rng.randf_range(7.5, 10.0), Color.WHITE, Color(0, 0, 0, -1), 12, 8)
		puffs.append(c.mesh(_mat("puff", "puff")))
	for k in 20:
		var a := TAU * k / 20.0 + _rng.randf_range(-0.10, 0.10)
		var far := _rng.randf_range(170.0, 420.0)
		var s := far / 210.0 * _rng.randf_range(0.75, 1.5)
		show_mesh(puffs[k % 3], Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.2), s)), Vector3(cos(a) * far, _rng.randf_range(-24.0, 14.0) * s, sin(a) * far)))
	# shafts of sun, falling along the light
	var beam := Clay.new()
	for k in 5:
		var foot := Vector3(-30.0 + k * 21.0, -12.0, -92.0 - 7.0 * (k % 2))
		var along := Vector3(-0.62, 0.78, 0.0) * 150.0
		var wide := Vector3(5.0 + 3.5 * (k % 3), 0, 0)
		var i := [beam.point(foot - wide, Vector3.UP, Color.WHITE, Vector2(0, 1)), beam.point(foot + wide, Vector3.UP, Color.WHITE, Vector2(1, 1)), beam.point(foot + along - wide * 0.6, Vector3.UP, Color.WHITE, Vector2(0, 0)), beam.point(foot + along + wide * 0.6, Vector3.UP, Color.WHITE, Vector2(1, 0))]
		beam.quad(i[0], i[1], i[2], i[3])
	show_mesh(beam.mesh(_mat("shaft", "shaft")))
	mats.shaft.render_priority = 5
	# rain
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.material = _mat("rain", "rain")
	q.material.render_priority = 40
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 900
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * 26.0))
		mm.set_instance_custom_data(k, Color(float(k) / mm.instance_count, 0, 0, 0))
	_everywhere(mm)


# ---------------------------------------------------------------- each frame
func step(delta: float) -> void:
	storm = move_toward(storm, storm_want, delta * 0.30)
	rainbow = move_toward(rainbow, rainbow_want, delta * 0.35)
	rain = lerpf(rain, 0.30 + 0.62 * storm, 1.0 - exp(-1.5 * delta))
	bolt = maxf(bolt - delta * 3.5, 0.0)
	_grow(delta)
	for p: Array in pads:
		if p[4] > 0.0 or absf(p[5]) > 0.002:
			p[4] = maxf(p[4] - delta * 1.4, 0.0)
			p[5] = sin(p[4] * 22.0) * p[4] * 0.22
			p[3].set_instance_shader_parameter("open", 1.0 - p[5])
	for d: Array in _drifters:
		var t: float = G.fx.clock * 0.10 + d[2]
		d[0].position = d[1] + Vector3(cos(t) * 5.0, sin(t * 2.3) * 1.6, sin(t) * 5.0)
		d[0].rotation = d[3] + Vector3(sin(t * 3.1) * 0.10, t * 0.6, cos(t * 2.7) * 0.10)
	for s: Array in sleepers:
		s[2].tick(delta)


func follow(eye: Vector3, hero: Vector3) -> void:
	mats.grass.set_shader_parameter("eye", eye.lerp(hero, 0.7) if hero.y > -90 else eye)
	mats.grass.set_shader_parameter("hero", hero)
	mats.rain.set_shader_parameter("eye", eye)
	mats.rain.set_shader_parameter("much", rain)
	mats.sky.set_shader_parameter("rainbow", rainbow)
	mats.sky.set_shader_parameter("bolt", bolt)
	RenderingServer.global_shader_parameter_set("storm_now", storm)
	RenderingServer.global_shader_parameter_set("hero_at", hero + Vector3(0, 1.0, 0) if G.cam == null or G.cam.fixed.is_empty() else Vector3(0, -999, 0))

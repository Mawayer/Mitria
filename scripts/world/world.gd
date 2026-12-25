class_name World
extends Node3D
## One place of Mitria, made in code: an isle of its own, with what stands on it. The city, the meadow and the grove
## are each one of these (city.gd, meadow.gd, grove.gd) and only one of them is there at a time. It also answers "what
## is under these feet". No physics bodies: the ground is a table of heights, the rest are circles, discs and bouncing
## canopies. What hangs over every place, the clouds, the far isles, the rain, is in skies.gd.

const VOID_Y := -11.0         ## whoever falls as far as this is brought back
const N := 121
const HALF := 60.0
const RING := 28.5            ## the stones round the meadow
const SLANT := Vector2(0.62, 0.36)

static var tex := {}          ## what all places share: pictures, ready-made pieces, their paint
static var pieces := {}
static var paint := {}
static var height_tex: ImageTexture  ## the heights of the place he is in: shadows and warnings lie on them
static var _tufts: MultiMesh

var id := ""
var title := ""               ## what the city calls it
var line := ""                ## and what is said of it on arriving
var song := "meadow"
var arena := 27.0             ## how far out they fight
var inner := 38.0             ## nearer to the middle than this there is land everywhere
var mood := Color(0, 0, 0, 0) ## the colour its distance takes, and how much
var mist := 1.0               ## how near the distance begins: 1 is a clear day
var calm := 0.2               ## how dark its sky is when nothing happens
var turf := Color.WHITE       ## over the grass
var packs: Array = []         ## [x, z, who lives there]: they mind their own business until somebody comes close
var tough := 1.0              ## how strong they are
var folk: Array = []          ## who lives here: Folk
var gates: Array = []         ## [middle, which way out, where to, its label]
var h := PackedFloat32Array()
var height_img: Image
var plot_tex: ImageTexture
var bloom_tex: ImageTexture
var isles: Array = []         ## [x, z, y, r]
var rounds: Array = []        ## [x, z, r, bottom, top]
var pads: Array = []          ## canopies that throw you up: [top, radius, speed, node, pressed, wobble]
var crowns: Array = []        ## leaves nobody wants to look out of: [x, z, r, bottom, top]
var giant := 0                ## the one of `rounds` that is kept for somebody too big to walk through
var sleepers: Array = []      ## [Vector3, kind, umbrella]
var mats := {}
var storm := 0.35
var storm_want := 0.35
var rainbow := 0.0
var rainbow_want := 0.25
var rain := 0.35
var bolt := 0.0
var ground_paint := "ground"
var blossoms := 2600          ## how many flowers grow on it
var _rng := RandomNumberGenerator.new()
var _bloom := PackedByteArray()
var _soft := PackedFloat32Array()
var _patches: Array = []      ## [x, z, r, amount, age]
var _bloom_in := 0.0
var _bobbing: Array = []      ## boats and the like: [node, transform, phase, how much]
var _noise := FastNoiseLite.new()


func build() -> void:
	name = id.capitalize()
	_rng.seed = 7
	_noise.seed = 3
	_noise.frequency = 1.0
	if tex.is_empty():
		for t: String in ["noise", "leaves", "atlas", "paving"]:
			tex[t] = load("res://tex/%s.png" % t)
		_materials()
		_read_pieces()
	_heights()
	mats["prop"] = paint.prop
	mats["thin"] = paint.thin
	_place()
	_sort_out()
	giant = rounds.size()
	rounds.append([0.0, 0.0, 0.0, -60.0, -60.0])
	_plot()
	_ground()
	_grass()
	_flowers()


## This is where he is now: its heights are the ones every shadow reads, and the air takes its colour.
func enter(was: World = null) -> void:
	visible = true
	height_tex.update(height_img)
	RenderingServer.global_shader_parameter_set("mood", Vector4(mood.r, mood.g, mood.b, mood.a))
	RenderingServer.global_shader_parameter_set("mist", mist)
	if was and was != self:
		was.visible = false
		storm = was.storm
		rainbow = was.rainbow
		rain = was.rain
	storm_want = calm
	rainbow_want = 0.0


# ---------------------------------------------------------------- what each place says for itself
## How high the land is at (x, z); r and a are the same spot seen from the middle.
func _shape(_x: float, _z: float, _r: float, _a: float) -> float:
	return 0.0


## Everything that stands on it.
func _place() -> void:
	pass


## 0 to 1: laid with stone.
func _paved(_x: float, _z: float, _r: float) -> float:
	return 0.0


## How open the flowers are before any umbrella has opened there.
func _asleep(_x: float, _z: float, r: float, v: float) -> float:
	return clampf(v * 1.15, 0.0, 0.85) if r > RING - 1.5 else clampf((v - 0.72) * 2.0, 0.0, 0.5)


# ---------------------------------------------------------------- what is where
func edge(a: float) -> float:
	return 45.0 + 2.4 * sin(3.0 * a + 1.0) + 1.6 * sin(5.0 * a + 2.2) + 0.7 * sin(11.0 * a)


func _heights() -> void:
	h.resize(N * N)
	for j in N:
		for i in N:
			var x := i - HALF
			var z := j - HALF
			var r := sqrt(x * x + z * z)
			var a := atan2(z, x)
			var y := _shape(x, z, r, a)
			var out := _out(x, z, r, a)
			if out > -2.0:
				y -= 0.10 * (out + 2.0) * (out + 2.0) if out < 0.0 else 0.4 + 44.0 * pow(smoothstep(0.0, 9.0, out), 0.7)
			h[j * N + i] = y
	height_img = Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array())
	if height_tex == null:
		height_tex = ImageTexture.create_from_image(height_img)


## How far beyond the edge of the isle this is; below 0 is land.
func _out(_x: float, _z: float, r: float, a: float) -> float:
	return r - edge(a)


## Beyond the edge. The cliff is there to look at: nobody stands on it, whoever steps out there falls.
func off_edge(x: float, z: float, by := 0.3) -> bool:
	var r2 := x * x + z * z
	if r2 < inner * inner:
		return false
	return _out(x, z, sqrt(r2), atan2(z, x)) > by


## Someone who falls close to the cliff slides down along it instead of into it.
func slip(p: Vector3) -> Vector3:
	for k in 10:
		if ground(p.x, p.z) <= p.y + 0.2:
			break
		var n := normal(p.x, p.z)
		p += Vector3(n.x, 0, n.z).normalized() * 0.3
	return p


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
	var best := ground(x, z) if not off_edge(x, z) else -60.0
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


## Which rounds can touch somebody in each square of 6 m, so that a wood full of trees costs no more than a meadow.
func _sort_out() -> void:
	for c: Array in rounds:
		if c[2] > 1.6:
			_walls.append(c)
		var reach: float = c[2] + 2.6
		for j in range(floori((c[1] - reach) / 6.0), floori((c[1] + reach) / 6.0) + 1):
			for i in range(floori((c[0] - reach) / 6.0), floori((c[0] + reach) / 6.0) + 1):
				var k := Vector2i(i, j)
				if not _near.has(k):
					_near[k] = []
				_near[k].append(c)
var _near := {}
var _walls: Array = []


func push_out(p: Vector3, r: float) -> Vector3:
	p = _push(p, r, _near.get(Vector2i(floori(p.x / 6.0), floori(p.z / 6.0)), []))
	return _push(p, r, [rounds[giant]]) if rounds[giant][2] > 0.0 else p


func _push(p: Vector3, r: float, list: Array) -> Vector3:
	for c: Array in list:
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
	# the canopies near him: the eye stays on his side of them
	var hangs := []
	var side := []
	for p: Array in pads:
		if p[1] > 2.0 and Vector2(from.x - p[0].x, from.z - p[0].z).length() < p[1] + 9.0:
			hangs.append(p)
			side.append(_which_side(p, from))
	var open := 1.0
	for k in range(1, 13):
		var t := k / 12.0
		var p := from.lerp(to, t)
		var shut := ground(p.x, p.z) > p.y + 2.6
		for c: Array in _walls:
			shut = shut or p.y < c[4] and p.y > c[3] and Vector2(p.x - c[0], p.z - c[1]).length() < c[2] + 0.4
		for i in hangs.size():
			var now := _which_side(hangs[i], p)
			shut = shut or now * side[i] < 0
			side[i] = now
		if shut:
			open = maxf(t - 0.12, 0.3)
			break
	# and never out of the middle of a tree
	while open > 0.36 and _in_leaves(from.lerp(to, open)):
		open -= 0.08
	return open


## 1 above this canopy (or too near to its paper), -1 under it, 0 beside it.
func _which_side(p: Array, at: Vector3) -> int:
	var dx: float = at.x - p[0].x
	var dz: float = at.z - p[0].z
	var d2: float = (dx * dx + dz * dz) / (p[1] * p[1])
	if d2 >= 1.0:
		return 0
	return 1 if at.y > p[0].y - d2 * p[1] * 0.42 - 0.45 else -1


func _in_leaves(at: Vector3) -> bool:
	for c: Array in crowns:
		if at.y > c[3] and at.y < c[4]:
			var dx: float = at.x - c[0]
			var dz: float = at.z - c[1]
			if dx * dx + dz * dz < c[2] * c[2]:
				return true
	return false


## A spot to be put back to: firm, and not on the very edge.
func safe(p: Vector3, kind: int) -> bool:
	if kind == 1:
		return true
	if p.y < -4.0:
		return false
	for d: Vector2 in [Vector2(2.2, 0), Vector2(-2.2, 0), Vector2(0, 2.2), Vector2(0, -2.2)]:
		if off_edge(p.x + d.x, p.z + d.y) or ground(p.x + d.x, p.z + d.y) < p.y - 2.5:
			return false
	return true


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
			_soft[j * N + i] = _asleep(x, z, r, v)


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
func _mat(what: String, shader: String, textures := {}, values := {}, shelf := mats) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k: String in textures:
		m.set_shader_parameter(k, textures[k])
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	shelf[what] = m
	return m


func _materials() -> void:
	_mat("kit", "kit", {"atlas": tex.atlas}, {}, paint)
	_mat("lid", "lid", {"noise": tex.noise}, {}, paint)
	_mat("Tree", "leaf", {"leaves": tex.leaves}, {"deep": Color("1f6a3c"), "full": Color("6fc24a"), "other": Color("c6e86a")}, paint)
	_mat("Blush", "leaf", {"leaves": tex.leaves}, {"deep": Color("cf5f8f"), "full": Color("ffa3c6"), "other": Color("ffd9e6")}, paint)
	_mat("Bush", "leaf", {"leaves": tex.leaves}, {"deep": Color("1c5e3a"), "full": Color("58ad45"), "other": Color("a9d95a"), "sway": 0.6}, paint)
	_mat("cloth", "cloth", {}, {}, paint)
	paint["prop"] = Clay.prop_mat()
	paint["thin"] = Clay.prop_mat(true)


func _read_pieces() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pieces.json"))
	var f := FileAccess.open("res://data/pieces.bin", FileAccess.READ)
	for what: String in table:
		var t: Dictionary = table[what]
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
		m.surface_set_material(0, paint.Bush if what.begins_with("Bush") else (paint.Tree if t.kind == "leaf" else paint[t.kind]))
		pieces[what] = m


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


## A tree with leaves of its own, and the room its leaves take up.
func _tree(k: int, t: Transform3D) -> MeshInstance3D:
	show_mesh(pieces["SakuraT%d" % k], t)
	var leaves := show_mesh(pieces["SakuraL%d" % k], t)
	_crown(leaves.mesh, t)
	return leaves


func _crown(leaves: Mesh, t: Transform3D) -> void:
	var box: AABB = t * leaves.get_aabb()
	var c := box.get_center()
	crowns.append([c.x, c.z, maxf(box.size.x, box.size.z) * 0.38, box.position.y + box.size.y * 0.42, box.end.y])
var _shades: Array = []       ## what darkens the grass: [x, z, r, height]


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


func _isle(x: float, z: float, y: float, size: float, k: int) -> void:
	var t := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, y, z))
	show_mesh(pieces["Isle%d" % k], t)
	show_mesh(pieces["Lid%d" % k], t)


## A gate to another place: a ring of stone with an umbrella over it, and what lies behind it shimmering inside.
## `turn` is the way he looks when he walks out through it.
func _gate(x: float, z: float, turn: float, to: String, label: String, col: Array, sheen: Color, sheen2: Color) -> void:
	var at := on_land(x, z)
	var c := Clay.new()
	var stone := Color("cfc6b8")
	var dark := Color("8f877e")
	var ring := []
	for k in 25:
		var a := TAU * k / 24.0
		ring.append(Vector3(cos(a) * 2.05, 2.02 + sin(a) * 2.05, 0))
	c.tube(ring, [0.30], stone, stone, 9)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		c.box(Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 2.06, 2.02 + sin(a) * 2.06, 0)), Vector3(0.70, 0.12, 0.72), dark, dark)
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0)), Vector3(3.6, 0.34, 1.7), stone, dark)
	for s: float in [-1.0, 1.0]:
		c.lathe([[0.55, -0.3, dark], [0.55, 0.30, stone], [0.40, 0.36, stone], [0.34, 1.6, stone], [0.30, 1.75, stone]], 12, Transform3D(Basis.IDENTITY, Vector3(2.45 * s, 0, 0)))
		c.tube([Vector3(2.45 * s, 1.7, 0), Vector3(2.35 * s, 3.4, 0), Vector3(1.3 * s, 4.75, 0), Vector3(0, 5.35, 0)], [0.13, 0.11, 0.09, 0.08], Color("7a4c30"), Color("a8764c"), 7)
		c.tube([Vector3(2.45 * s, 3.0, 0), Vector3(2.95 * s, 3.25, 0), Vector3(3.0 * s, 3.05, 0)], [0.05], Color("7a4c30"), Color("7a4c30"), 6)
		c.lathe([[0.08, 2.40, Color("7a3a2a")], [0.20, 2.46, col[0].lightened(0.35) * Color(1, 1, 1, 0)], [0.24, 2.66, col[0].lightened(0.55) * Color(1, 1, 1, 0)], [0.20, 2.86, col[0].lightened(0.35) * Color(1, 1, 1, 0)], [0.08, 2.92, Color("7a3a2a")], [0.0, 3.05, Color("7a3a2a")]], 10, Transform3D(Basis.IDENTITY, Vector3(3.0 * s, 0, 0)))
	show_mesh(c.mesh(mats.thin), Transform3D(Basis(Vector3.UP, turn), at))
	var node := Umbrella.roof(3.3, col[0], col[1], col[2], 1, 12)
	add_child(node)
	var top := at + Vector3(0, 6.15, 0)
	node.transform = Transform3D(Basis(Vector3.UP, turn), top)
	pads.append([top, 3.2, 20.5, node, 0.0, 0.0])
	_shades.append([x, z, 3.1, 5.4])
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.9, 3.9)
	sheet.material = _mat("gate_" + to, "gate", {"noise": tex.noise}, {"near": sheen, "far": sheen2})
	sheet.material.render_priority = 4
	show_mesh(sheet, Transform3D(Basis(Vector3.UP, turn), at + Vector3(0, 2.02, 0)))
	var side := Vector3(cos(turn), 0, -sin(turn))
	for s: float in [-1.0, 1.0]:
		var p := at + side * 2.35 * s
		rounds.append([p.x, p.z, 0.62, at.y - 1.0, at.y + 3.0])
	gates.append([at, Vector3(-sin(turn), 0, -cos(turn)), to, label])
	_paths.append([Vector2(x, z), Vector2(x, z) * 0.70])


## Sun, grass and bare earth of the meadow, drawn once on a small sheet.
func _plot() -> void:
	var s := 242
	var data := PackedByteArray()
	data.resize(s * s * 4)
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
			var out := _out(x, z, r, atan2(z, x))
			var laid := _paved(x, z, r)
			var grass := (1.0 - smoothstep(0.35, 0.6, earth)) * smoothstep(-0.4, -2.0, out) * (1.0 - smoothstep(0.1, 0.4, laid))
			var k := (j * s + i) * 4
			data[k] = 255
			data[k + 1] = int(255.0 * grass)
			data[k + 2] = int(255.0 * earth)
			data[k + 3] = int(255.0 * laid)
	for c: Array in _shades:
		var at := Vector2(c[0], c[1]) + SLANT * float(c[3])
		var r: float = c[2] * 1.12
		for j in range(maxi(int((at.y - r + 60.5) * 2.0), 0), mini(int((at.y + r + 60.5) * 2.0) + 1, s)):
			for i in range(maxi(int((at.x - r + 60.5) * 2.0), 0), mini(int((at.x + r + 60.5) * 2.0) + 1, s)):
				var d := Vector2((i + 0.5) * 0.5 - 60.5, (j + 0.5) * 0.5 - 60.5).distance_to(at) / r
				var k := (j * s + i) * 4
				data[k] = int(data[k] * lerpf(c[4] if c.size() > 4 else 0.12, 1.0, smoothstep(0.80, 1.0, d)))
	plot_tex = ImageTexture.create_from_image(Image.create_from_data(s, s, false, Image.FORMAT_RGBA8, data))
	_first_bloom()
	_send_bloom()


func _land_textures() -> Dictionary:
	return {"height": height_tex, "noise": tex.noise, "plot": plot_tex, "bloom": bloom_tex}


func _ground() -> void:
	_mat("ground", ground_paint, _land_textures(), {"turf_tint": turf})
	if ground_paint != "ground":
		mats.ground.set_shader_parameter("paving", tex.paving)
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
	var span := 50.0
	if _tufts == null:
		_tufts = _tuft_field(span)
	_everywhere(_tufts).material_override = _mat("grass", "grass", _land_textures(), {"span": span, "turf_tint": turf})


func _tuft_field(span: float) -> MultiMesh:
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
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.35)), Vector3(_rng.randf() * span, 0, _rng.randf() * span)))
	return mm


func _everywhere(mm: MultiMesh, parent: Node = self) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	parent.add_child(node)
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
	var tries := 0
	while spots.size() < blossoms:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 43.0
		var at := on_land(cos(a) * r, sin(a) * r)
		var kind := fposmod(_noise.get_noise_2d(at.x * 0.10 + 70.0, at.z * 0.10) * 1.6 + 0.5 + _rng.randf_range(-0.16, 0.16), 1.0)
		if _paved(at.x, at.z, r) > 0.05:
			tries += 1
			if tries > 4000:
				break
		elif _out(at.x, at.z, r, a) < -2.0 and not folk.any(func(f: Folk) -> bool: return f.position.distance_to(at) < 1.7):
			spots.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.75)), at), Color(_rng.randf(), _rng.randf_range(0.02, 0.60), kind, 0)])
	var node := many(c.mesh(_mat("flower", "flower", _land_textures())), spots, true)
	node.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 20, 100))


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
	for b: Array in _bobbing:
		var t: float = G.fx.clock * 0.55 + b[2]
		b[0].transform = b[1] * Transform3D(Basis.from_euler(Vector3(sin(t * 1.3) * 0.045, sin(t * 0.4) * 0.06, cos(t) * 0.045) * float(b[3])), Vector3(0, sin(t * 1.7) * 0.16 * float(b[3]), 0))
	for s: Array in sleepers:
		s[2].tick(delta)


func follow(eye: Vector3, hero: Vector3) -> void:
	mats.grass.set_shader_parameter("eye", eye.lerp(hero, 0.7) if hero.y > -90 else eye)
	mats.grass.set_shader_parameter("hero", hero)
	RenderingServer.global_shader_parameter_set("storm_now", storm)
	RenderingServer.global_shader_parameter_set("hero_at", hero + Vector3(0, 1.0, 0) if G.cam == null or G.cam.fixed.is_empty() else Vector3(0, -999, 0))

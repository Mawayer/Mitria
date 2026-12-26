class_name Fx
extends Node3D
## Effects, all from pools: sparks and petals are one MultiMesh moved by its shader, the rest are a few shared
## meshes whose shaders read the clock. Nothing here decides who is hit.

const SPARKS := 1400
enum { STREAK, PETAL, PUFF, STAR, RING, GASH }
enum { WAVE, ROUND, FAN, LANE, SIGN, CRACK, AIM, RIPPLE, CANOPY, WHIRL, FLOWER, SHELTER, PUDDLE }

const PACE := 1.5             ## effects play this much faster than the game; warnings never do
const DANGER := Color("ff2f9a")  ## the one colour that hurts: nothing of his own wears it

var clock := 0.0              ## moved on by the game, so it slows and stops with it
var _mm: MultiMesh
var _next := 0
var _mesh := {}
var _pool := {}
var _live: Array = []   ## [node, end, pool name]
var drift_mat: ShaderMaterial
var _trail_mat: ShaderMaterial
var _steel_mat: ShaderMaterial
var shake := 0.0


func _init() -> void:
	name = "Fx"


func build() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = _mat("spark")
	quad.material.render_priority = 30
	_mm.mesh = quad
	_mm.instance_count = SPARKS
	for i in SPARKS:
		_mm.set_instance_custom_data(i, Color(-99, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_mesh = {"slash": _arc_mesh(), "mark": _sheet(26), "beam": _tube(), "orb": _orb()}
	_mesh.slash.surface_set_material(0, _mat("slash", 20))
	_mesh.mark.surface_set_material(0, _mat("mark", -3))
	_mesh.beam.surface_set_material(0, _mat("beam", 15))
	_mesh["under"] = _sheet(26)
	_mesh.under.surface_set_material(0, _mat("mark", -6))
	_mesh["zap"] = _ribbon()
	_mesh.zap.surface_set_material(0, _mat("zap", 28))
	_trail_mat = _mat("trail", 22)
	_steel_mat = _mat("trail", 22)
	_steel_mat.set_shader_parameter("steel", 1.0)
	_drift()


func _mat(id: String, order := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % id)
	m.render_priority = order
	if id in ["slash", "mark", "beam", "trail"]:
		m.set_shader_parameter("noise", G.world.tex.noise)
	if id == "mark":
		m.set_shader_parameter("height", G.world.height_tex)
	return m


func _arc_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 33:
		for w: float in [0.0, 1.0]:
			st.set_uv(Vector2(i / 32.0, w))
			st.add_vertex(Vector3(i / 16.0 - 1.0, 0, w))
		if i > 0:
			var o := i * 2
			for v: int in [o - 2, o - 1, o, o - 1, o + 1, o]:
				st.add_index(v)
	return st.commit()


func _ribbon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		for w: float in [0.0, 1.0]:
			st.set_uv(Vector2(i / 14.0, w))
			st.add_vertex(Vector3(i / 14.0, 0, w * 0.01))
		if i > 0:
			var o := i * 2
			for v: int in [o - 2, o - 1, o, o - 1, o + 1, o]:
				st.add_index(v)
	return st.commit()


func _sheet(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			st.add_vertex(Vector3(2.0 * i / n - 1.0, 0, 2.0 * j / n - 1.0))
	for j in n:
		for i in n:
			var o := j * (n + 1) + i
			for v: int in [o, o + 1, o + n + 1, o + 1, o + n + 2, o + n + 1]:
				st.add_index(v)
	return st.commit()


func _tube() -> ArrayMesh:
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 14
	c.rings = 1
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
	return st.commit()


func _orb() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.material = _mat("orb", 25)
	return q


func _drift() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	drift_mat = _mat("drift")
	q.material = drift_mat
	mm.mesh = q
	mm.instance_count = 130
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf(), randf(), randf()) * 34.0))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _process(delta: float) -> void:
	var i := _live.size() - 1
	while i >= 0:
		var l: Array = _live[i]
		if clock > l[1]:
			_put(l[0], l[2])
			_live.remove_at(i)
		i -= 1
	shake = maxf(shake - delta * 3.2 * maxf(shake, 0.25), 0.0)


func _take(id: String) -> MeshInstance3D:
	if not _pool.has(id):
		_pool[id] = []
	var node: MeshInstance3D
	if _pool[id].is_empty():
		node = MeshInstance3D.new()
		node.mesh = _mesh[id]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 3.0
		if id == "slash":
			node.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 0.6, 2.4))
		if id in ["mark", "under"]:
			node.custom_aabb = AABB(Vector3(-1, -8, -1), Vector3(2, 16, 2))
		if id == "zap":
			node.custom_aabb = AABB(Vector3(0, -1, -1), Vector3(1, 2, 2))
		add_child(node)
	else:
		node = _pool[id].pop_back()
	node.visible = true
	return node


func _put(node: MeshInstance3D, id: String) -> void:
	if is_instance_valid(node):
		node.visible = false
		_pool[id].append(node)


## Takes back a mark, beam or orb before its time.
func drop(node: MeshInstance3D) -> void:
	for i in _live.size():
		if _live[i][0] == node:
			_put(node, _live[i][2])
			_live.remove_at(i)
			return


# ---------------------------------------------------------------- sparks
const NO_FOOT := -900.0

## The ground under this place: a ring or a star that knows it fades into the grass.
func _foot(at: Vector3) -> float:
	return G.world.ground(at.x, at.z) if G.world != null else NO_FOOT


func spark(at: Vector3, v: Vector3, life: float, size: float, col: Color, kind := STREAK, fall := 0.0, drag := 3.0, spin := 6.0, wait := 0.0, foot := NO_FOOT) -> void:
	var i := _next
	_next = (_next + 1) % SPARKS
	_mm.set_instance_transform(i, Transform3D(v, Vector3(life, size, fall), Vector3(maxf(drag, 0.05), spin, kind), at))
	_mm.set_instance_color(i, col)
	_mm.set_instance_custom_data(i, Color(clock + wait, randf(), foot, 1.0) if foot > NO_FOOT else Color(clock + wait, randf(), 0, 0))


func burst(at: Vector3, col: Color, count := 12, speed := 9.0, size := 0.16, life := 0.35, up := 0.3, fall := 12.0) -> void:
	for i in count:
		var d := Vector3(randfn(0, 1), randfn(up, 0.8), randfn(0, 1)).normalized()
		spark(at + d * 0.1, d * speed * randf_range(0.45, 1.25), life * randf_range(0.6, 1.2), size * randf_range(0.6, 1.3), col, STREAK, fall, 3.5)


func petals(at: Vector3, col: Color, count := 14, speed := 5.0, spread := 0.5, life := 1.1) -> void:
	for i in count:
		var d := Vector3(randfn(0, 1), randfn(0.5, 0.6), randfn(0, 1)).normalized()
		spark(at + d * spread * randf(), d * speed * randf_range(0.4, 1.2), life * randf_range(0.7, 1.3), randf_range(0.06, 0.12), col.lerp(Color.WHITE, randf() * 0.4), PETAL, 1.6, 2.2, randf_range(4, 11))


func dust(at: Vector3, count := 6, wide := 0.4, col := Color(0.93, 0.86, 0.80, 0.5), speed := 2.6) -> void:
	var foot := _foot(at)
	for i in count:
		var a := randf() * TAU
		spark(at + Vector3(cos(a) * wide * randf(), 0.12, sin(a) * wide * randf()), Vector3(cos(a), 0.35, sin(a)) * speed * randf_range(0.5, 1.2), randf_range(0.35, 0.7), randf_range(0.16, 0.34), col, PUFF, -0.6, 3.0, 6.0, 0.0, foot)


func star(at: Vector3, col: Color, size := 1.0, life := 0.14) -> void:
	spark(at, Vector3.ZERO, life, size, col, STAR, 0.0, 3.0, 6.0, 0.0, _foot(at))


func ring(at: Vector3, col: Color, size := 0.6, life := 0.3, grow := 1.8) -> void:
	spark(at, Vector3.ZERO, life, size, col, RING, 0.0, 1.0, grow, 0.0, _foot(at))


## A thin line of light along `long`, for a blink: where an edge went through something.
func gash(at: Vector3, long: Vector3, col: Color, wide := 0.12, life := 0.16) -> void:
	spark(at, long, life, wide, col, GASH)


## A blow landing: a star, a line where the edge went through, sparks that fly the way it went (or away from him).
func hit(at: Vector3, from: Vector3, col: Color, heavy := false, crit := false, way := Vector3.ZERO) -> void:
	var away := (at - from)
	away.y = 0.1
	away = away.normalized()
	var big := heavy or crit
	star(at, col, 1.5 if big else 0.85, 0.16 if big else 0.11)
	if way != Vector3.ZERO:
		if absf(way.y) < 0.95:  # straight down is the last cut, and he draws its cross himself
			gash(at, way * (2.3 if big else 1.55), col, 0.15 if big else 0.095, 0.20 if big else 0.15)
		away = (away * 0.55 + way).normalized()
	for i in (14 if big else 7):
		var d := (away + Vector3(randfn(0, 0.45), randfn(0.12, 0.40), randfn(0, 0.45))).normalized()
		spark(at, d * randf_range(7, 17), randf_range(0.16, 0.34), randf_range(0.10, 0.2), col, STREAK, 14.0, 4.0)
	if big:
		ring(at, col, 0.8, 0.25, 1.6)


# ---------------------------------------------------------------- shapes
## The crescent of a swing. `yaw` is where it points, `tilt` turns it about that line (0 = flat), arc in radians.
func slash(at: Vector3, yaw: float, radius: float, col: Color, arc := 2.6, tilt := 0.0, life := 0.24, flip := false, thick := 0.5, pitch := 0.0) -> void:
	var n := _take("slash")
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, tilt)
	n.global_transform = Transform3D(b.scaled_local(Vector3(-radius if flip else radius, radius, radius)), at)
	n.set_instance_shader_parameter("col", col)
	n.set_instance_shader_parameter("how", Vector4(clock, life, arc, thick))
	_live.append([n, clock + life, "slash"])


## What an edge painted (Moves.paint). Whoever swings it moves it on with stroke() and gives it back with drop().
func trail(sheet: Mesh, at: Transform3D, col: Color) -> MeshInstance3D:
	# every sheet has nodes of its own: a node never changes its mesh or material, which the engine finds costly
	var id := "trail%d" % sheet.get_instance_id()
	if not _mesh.has(id):
		sheet.surface_set_material(0, _steel_mat if sheet.has_meta("steel") else _trail_mat)
		_mesh[id] = sheet
	var n := _take(id)
	n.global_transform = at
	n.set_instance_shader_parameter("col", col)
	_live.append([n, INF, id])
	return n


func stroke(n: MeshInstance3D, t: float, long: float, stays: float, seed_: float) -> void:
	n.set_instance_shader_parameter("how", Vector4(t, long, stays, seed_))


func mark(kind: int, at: Vector3, radius: float, col: Color, life := 0.5, angle := 0.0, yaw := 0.0, stand := -999.0, long := 0.0) -> MeshInstance3D:
	var id := "under" if kind >= CANOPY else "mark"  # what is his own lies below every warning
	var n := _take(id)
	if kind in [ROUND, FAN, LANE, RIPPLE, SHELTER, PUDDLE]:
		life *= PACE
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(radius, 1, long if long > 0.0 else radius)), at)
	n.set_instance_shader_parameter("col", col)
	n.set_instance_shader_parameter("how", Vector4(clock, life, kind, angle))
	n.set_instance_shader_parameter("stand", stand)
	_live.append([n, clock + life, id])
	return n


func wave(at: Vector3, radius: float, col: Color, life := 0.45) -> void:
	mark(WAVE, at, radius, col, life, 0.0, 0.0, _stand(at))


## His own great blows open a canopy of paper on the ground.
func canopy(at: Vector3, radius: float, col: Color, life := 0.75) -> void:
	mark(CANOPY, at, radius, col, life, 0.0, randf() * TAU, _stand(at))


func crack(at: Vector3, radius: float, col: Color, life := 1.4) -> void:
	mark(CRACK, at, radius, col, life, 0.0, 0.0, _stand(at))


func _stand(at: Vector3) -> float:
	return at.y if at.y > G.world.ground(at.x, at.z) + 0.8 and G.world.floor_at(at.x, at.y, at.z, 0.6).y > 0.5 else -999.0


func beam(at: Vector3, radius: float, tall: float, col: Color, life := 0.0, strength := 1.0, kind := 0) -> MeshInstance3D:
	var n := _take("beam")
	n.global_transform = Transform3D(Basis.from_scale(Vector3(radius, tall, radius)), at)
	n.set_instance_shader_parameter("col", col)
	n.set_instance_shader_parameter("how", Vector4(clock, life, kind, strength))
	_live.append([n, clock + life if life > 0.0 else INF, "beam"])
	return n


func orb(at: Vector3, size: float, col: Color, life := INF) -> MeshInstance3D:
	var n := _take("orb")
	n.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	n.set_instance_shader_parameter("col", col)
	_live.append([n, clock + life, "orb"])
	return n


## Lightning from one place to another.
func zap(a: Vector3, b: Vector3, col := Color("ffdc5a"), wide := 0.20, life := 0.24) -> void:
	var d := b - a
	if d.length() < 0.05:
		return
	var n := _take("zap")
	var x := d.normalized()
	var y := x.cross(Vector3.RIGHT if absf(x.x) < 0.8 else Vector3.UP).normalized()
	n.global_transform = Transform3D(Basis(d, y, x.cross(y)), a)
	n.set_instance_shader_parameter("col", col)
	n.set_instance_shader_parameter("how", Vector4(clock, life, wide, randf()))
	_live.append([n, clock + life, "zap"])


## A flower of light opens on the ground.
func flower(at: Vector3, radius: float, col: Color, life := 1.1) -> void:
	mark(FLOWER, at, radius, col, life, randf() * TAU, 0.0, _stand(at))


func quake(v: float) -> void:
	shake = minf(maxf(shake, v), 1.2)


func follow(eye: Vector3) -> void:
	drift_mat.set_shader_parameter("eye", eye)
	drift_mat.set_shader_parameter("gale", G.world.storm * 0.8)


## Water thrown up: feet, dashes, blades.
func splash(at: Vector3, count := 8, speed := 4.0) -> void:
	for i in count:
		var a := randf() * TAU
		var v := Vector3(cos(a), randf_range(0.6, 1.7), sin(a)) * speed * randf_range(0.35, 1.0)
		spark(at + Vector3(cos(a), 0.3, sin(a)) * 0.2, v, randf_range(0.28, 0.6), randf_range(0.045, 0.10), Color("cfeaff") if i % 3 else Color("7cc0ff"), STREAK, 15.0, 1.2)

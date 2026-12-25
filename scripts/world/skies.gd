class_name Skies
extends Node3D
## What is over every place: the dome, the sea of clouds below, isles nobody can reach, umbrellas adrift, the rain.

var mats := {}
var w: World                  ## who makes things for it
var _rng := RandomNumberGenerator.new()
var _adrift: Array = []


func build(maker: World) -> void:
	name = "Sky"
	w = maker
	_rng.seed = 11
	_isles()
	_weather()


func _show(m: Mesh, at := Transform3D.IDENTITY, parent: Node = self) -> MeshInstance3D:
	return w.show_mesh(m, at, parent)


func _mat(what: String, shader: String, textures := {}) -> ShaderMaterial:
	return w._mat(what, shader, textures, {}, mats)


func _isles() -> void:
	for k in 9:
		var a := TAU * k / 9.0 + 0.32
		var far := _rng.randf_range(125.0, 210.0)
		var at := Vector3(cos(a) * far, _rng.randf_range(8.0, 46.0), sin(a) * far)
		var s := _rng.randf_range(1.6, 3.0)
		var lies := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), at)
		_show(World.pieces["Isle%d" % (k % 6)], lies)
		_show(World.pieces["Lid%d" % (k % 6)], lies)
		var col: Array = [World.RED, World.GOLD, World.PINK, World.BLUE, World.TEAL][k % 5]
		var c := Clay.new()
		c.tube([Vector3.ZERO, Vector3(0, 3.2 * s, 0)], [0.32 * s, 0.16 * s], Color("7a4c30"), Color("a8764c"), 6)
		_show(c.mesh(World.paint.prop), Transform3D(Basis.IDENTITY, at))
		var node := Umbrella.roof(2.8 * s, col[0], col[1], col[2], 1, 10, false)
		add_child(node)
		node.position = at + Vector3(0, 3.2 * s, 0)
		var t := Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.55 * s), at + Vector3(sin(a) * 3.0, 0, cos(a) * 3.0) * s)
		_show(World.pieces["SakuraT%d" % (k % 3)], t)
		_show(World.pieces["SakuraL%d" % (k % 3)], t)
	# umbrellas that sail through the sky, some the right way up and some as boats
	for k in 13:
		var a := TAU * k / 13.0 + _rng.randf_range(-0.2, 0.2)
		var far := _rng.randf_range(42.0, 105.0)
		var r := _rng.randf_range(1.4, 2.6)
		var col: Array = [World.RED, World.BLUE, World.GOLD, World.PINK, World.TEAL, World.PLUM][k % 6]
		var root := Node3D.new()
		add_child(root)
		var node := Umbrella.roof(r, col[0], col[1], col[2], 1 if k % 2 == 0 else 0, 8, false)
		root.add_child(node)
		var c := Clay.new()
		c.tube([Vector3(0, 0, 0), Vector3(0, -1.65 * r, 0), Vector3(0.10 * r, -1.85 * r, 0), Vector3(0.30 * r, -1.80 * r, 0), Vector3(0.32 * r, -1.66 * r, 0)], [0.030 * r], Color("7a4a2a"), Color("a8764c"), 5)
		_show(c.mesh(World.paint.prop), Transform3D.IDENTITY, root)
		root.rotation = Vector3(PI + _rng.randf_range(-0.2, 0.2) if k % 3 == 0 else _rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0)
		_adrift.append([root, Vector3(cos(a) * far, _rng.randf_range(15.0, 38.0), sin(a) * far), _rng.randf() * TAU, root.rotation])


func _weather() -> void:
	var ball := SphereMesh.new()
	ball.radius = 900.0
	ball.height = 1800.0
	ball.radial_segments = 32
	ball.rings = 16
	ball.material = _mat("sky", "sky", {"noise": World.tex.noise})
	mats.sky.render_priority = -100
	_show(ball).custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var sea := PlaneMesh.new()
	sea.size = Vector2(1700, 1700)
	sea.subdivide_width = 90
	sea.subdivide_depth = 90
	sea.material = _mat("clouds", "clouds", {"noise": World.tex.noise})
	_show(sea, Transform3D(Basis.IDENTITY, Vector3(0, -24, 0))).extra_cull_margin = 40.0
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
		_show(puffs[k % 3], Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.2), s)), Vector3(cos(a) * far, _rng.randf_range(-24.0, 14.0) * s, sin(a) * far)))
	# shafts of sun, falling along the light
	var beam := Clay.new()
	for k in 5:
		var foot := Vector3(-30.0 + k * 21.0, -12.0, -92.0 - 7.0 * (k % 2))
		var along := Vector3(-0.62, 0.78, 0.0) * 150.0
		var wide := Vector3(5.0 + 3.5 * (k % 3), 0, 0)
		var i := [beam.point(foot - wide, Vector3.UP, Color.WHITE, Vector2(0, 1)), beam.point(foot + wide, Vector3.UP, Color.WHITE, Vector2(1, 1)), beam.point(foot + along - wide * 0.6, Vector3.UP, Color.WHITE, Vector2(0, 0)), beam.point(foot + along + wide * 0.6, Vector3.UP, Color.WHITE, Vector2(1, 0))]
		beam.quad(i[0], i[1], i[2], i[3])
	_show(beam.mesh(_mat("shaft", "shaft")))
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
	w._everywhere(mm, self)


func step(_delta: float) -> void:
	for d: Array in _adrift:
		var t: float = G.fx.clock * 0.10 + d[2]
		d[0].position = d[1] + Vector3(cos(t) * 5.0, sin(t * 2.3) * 1.6, sin(t) * 5.0)
		d[0].rotation = d[3] + Vector3(sin(t * 3.1) * 0.10, t * 0.6, cos(t * 2.7) * 0.10)


func follow(eye: Vector3, now: World) -> void:
	mats.rain.set_shader_parameter("eye", eye)
	mats.rain.set_shader_parameter("much", now.rain)
	mats.sky.set_shader_parameter("rainbow", now.rainbow)
	mats.sky.set_shader_parameter("bolt", now.bolt)

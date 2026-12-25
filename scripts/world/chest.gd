class_name Chest
extends Node3D
## A chest that came down in Puddle Meadow. It had a small umbrella tied to it, so it came down softly. Mostly.
## In it lies one glyph: a scrap of the First Canopy with a word on it.

const WOOD := Color("9a5f34")
const DARK := Color("5b3a26")
const BRASS := Color("f0b840")

var shut := true
var word := "rain"
var _lid: Node3D
var _brolly: MeshInstance3D
var scrap_at := Vector3.ZERO  ## what comes up out of it, drawn on the glass (`Hud._out_of_the_chest`)
var scrap_big := 0.0
var _out := false
var _t := 0.0


static func put(at: Vector3, turned: float, open_ := false) -> Chest:
	var c := Chest.new()
	G.world.add_child(c)
	c.global_position = at
	c.rotation = Vector3(0.05, turned, -0.07)
	var body := MeshInstance3D.new()
	body.mesh = Clay.kept("chest_body", _body)
	c.add_child(body)
	c._lid = Node3D.new()
	c._lid.position = Vector3(0, 0.62, -0.42)
	var lid := MeshInstance3D.new()
	lid.mesh = Clay.kept("chest_lid", _lid_mesh)
	c._lid.add_child(lid)
	c.add_child(c._lid)
	# the umbrella it came down with, tipped over beside it
	c._brolly = Umbrella.roof(0.95, World.PINK[0], Color("fffaf2"), World.PINK[1], 1, 8, false)
	c._brolly.transform = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, -0.95)), Vector3(1.02, 0.50, -0.30))
	c.add_child(c._brolly)
	if open_:
		c.shut = false
		c._t = 9.0
		c._lid.rotation.x = -1.9
	return c


static func _body() -> ArrayMesh:
	var c := Clay.new()
	for k in 3:  # planks
		c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.12 + 0.20 * k, 0)), Vector3(1.28 + 0.03 * (k % 2), 0.19, 0.84 + 0.03 * (k % 2)), WOOD.lightened(0.10 if k % 2 else 0.0), WOOD.darkened(0.25))
	for x: float in [-0.60, 0.60]:
		for z: float in [-0.38, 0.38]:
			c.box(Transform3D(Basis.IDENTITY, Vector3(x, 0.31, z)), Vector3(0.17, 0.66, 0.17), BRASS, BRASS.darkened(0.35))
	c.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.52, 0.45)), Vector3(0.26, 0.24, 0.07), BRASS.lightened(0.15), BRASS.darkened(0.25))
	c.ball(Vector3(0, 0.50, 0.49), Vector3(0.045, 0.06, 0.03), DARK)
	# what it threw up when it landed
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		c.ball(Vector3(cos(a) * 1.0, -0.02, sin(a) * 0.78), Vector3(0.22, 0.10, 0.18), Color("8a6a44"), Color("6d5236"), 8, 5)
	return c.mesh(World.paint.prop)


static func _lid_mesh() -> ArrayMesh:
	var c := Clay.new()
	for k in 5:  # a round lid, plank by plank
		var a := PI * (k + 0.5) / 5.0
		c.box(Transform3D(Basis(Vector3.RIGHT, a - PI * 0.5), Vector3(0, sin(a) * 0.27, 0.42 - cos(a) * 0.40)), Vector3(1.30, 0.10, 0.29), WOOD.lightened(0.14 if k % 2 else 0.04), WOOD.darkened(0.18))
	for x: float in [-0.60, 0.0, 0.60]:
		for k in 6:
			var a := PI * (k + 0.5) / 6.0
			c.box(Transform3D(Basis(Vector3.RIGHT, a - PI * 0.5), Vector3(x, sin(a) * 0.31, 0.42 - cos(a) * 0.44)), Vector3(0.15, 0.09, 0.26), BRASS, BRASS.darkened(0.3))
	return c.mesh(World.paint.prop)


func open_up() -> void:
	shut = false
	_t = 0.0
	_out = true
	Snd.play("mallet_01", global_position, -2.0, 0.8)


func _process(delta: float) -> void:
	if G.game.paused:
		return
	_t += delta
	if shut:
		# it wobbles now and then: something in there would like to come out
		var beat := fposmod(_t, 2.6)
		var k := sin(beat * 34.0) * 0.05 * smoothstep(0.42, 0.0, beat)
		_lid.rotation = Vector3(-absf(k) * 1.4, 0, k)
		return
	_lid.rotation = Vector3(-1.9 * (1.0 - pow(1.0 - clampf(_t / 0.45, 0.0, 1.0), 3.0)) - 0.12 * sin(_t * 16.0) * exp(-_t * 4.0), 0, 0)
	if not _out:
		return
	# the scrap comes up, turns once in the light, and goes to him
	var up := smoothstep(0.2, 1.1, _t)
	var home := smoothstep(1.7, 2.2, _t)
	scrap_at = (global_position + Vector3(0, 0.5 + 2.1 * up + 0.05 * sin(_t * 5.0), 0)).lerp(G.hero.middle(), home)
	scrap_big = (0.25 + 0.75 * up) * (1.0 - 0.8 * home) if _t > 0.2 else 0.0
	if randf() < delta * 40.0 and _t < 1.9:
		G.fx.spark(scrap_at + Vector3(randfn(0, 0.3), randf_range(-0.6, 0.0), randfn(0, 0.3)), Vector3(0, -1.2, 0), 0.6, 0.08, Glyphs.WATER, Fx.STREAK, 6.0, 0.4)
	if _t > 2.2:
		G.fx.splash(G.hero.middle(), 18, 5.0)
		Snd.play("mend", G.hero.global_position, -3.0, 1.2)
		scrap_big = 0.0
		_out = false

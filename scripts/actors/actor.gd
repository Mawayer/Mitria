class_name Actor
extends Node3D
## Anyone with a body: feet at global_position, facing along -Z turned by `yaw`. Moves on the world's own ground.

const GRAVITY := 30.0

var hp := 100.0
var max_hp := 100.0
var alive := true
var radius := 0.45
var tall := 1.5
var rig: Rig
var vel := Vector3.ZERO     ## what he wills (flat) and how he falls (y)
var shove := Vector3.ZERO   ## what others do to him; it dies out
var yaw := 0.0
var turn_speed := 14.0
var face_yaw := 0.0
var grounded := true
var stand := -999.0         ## the floor's height when it is an isle or a canopy
var stand_kind := 0
var step_up := 0.6
var untouchable := 0.0      ## seconds
var freeze := 0.0           ## hit stop: the pose holds, the world does not
var age := 0.0
var soaked := 0.0           ## seconds he stays wet: sun on him now makes a rainbow
var marked := 0.0           ## seconds of Twin Mark on him: the Duelist's own blades hit him harder
var edge := 0.0             ## seconds of Sacred Edge: he strikes harder himself
var heavy := false          ## small blows do not move him
var careful := false        ## does not step over the edge by itself


func setup(kind: String, height: float, colour := Color.WHITE) -> void:
	tall = height
	rig = Rig.make(kind, height, colour)
	add_child(rig)


func dir() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func middle() -> Vector3:
	return global_position + Vector3(0, tall * 0.55, 0)


func face(d: Vector3, now := false) -> void:
	if d.x * d.x + d.z * d.z < 0.0001:
		return
	face_yaw = atan2(-d.x, -d.z)
	if now:
		yaw = face_yaw


func flat_to(o: Vector3) -> Vector3:
	var d := o - global_position
	d.y = 0.0
	return d


## Carries the body for a moment: will, shove, gravity, ground.
func carry(delta: float, falls := true) -> void:
	var p := global_position
	var flat := Vector3(vel.x, 0, vel.z) + shove
	shove = shove.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	var move := flat * delta
	var steps := maxi(1, ceili(move.length() / 0.55))
	for i in steps:
		var was := p
		p = G.world.walk(p, move / steps, radius, not grounded)
		if careful and grounded and G.world.off_edge(p.x, p.z, -0.6) and not G.world.off_edge(was.x, was.z, -0.6):
			p = was
		if grounded:
			var f: Vector2 = G.world.floor_at(p.x, p.y, p.z, step_up)
			if f.y < 1.5 and p.y - f.x < 0.9 + move.length() / steps * 1.6 and vel.y <= 0.0:
				p.y = f.x
				_on(f)
			else:
				grounded = false
				left_ground()
	if not grounded and G.world.off_edge(p.x, p.z):
		p = G.world.slip(p)
	if not grounded and falls:
		vel.y -= GRAVITY * delta
		p.y += vel.y * delta
		var f: Vector2 = G.world.floor_at(p.x, p.y - minf(vel.y * delta, 0.0), p.z, 0.35)
		if vel.y <= 0.0:
			_on(f)
		if p.y <= f.x and vel.y <= 0.0:
			var speed := -vel.y
			p.y = f.x
			vel.y = 0.0
			grounded = true
			global_position = p
			landed(speed)
			return
	global_position = p


## Can a skill draw him along?
func pullable() -> bool:
	return grounded


func _on(f: Vector2) -> void:
	stand_kind = int(f.y)
	stand = f.x if f.y > 0.5 else -999.0


func left_ground() -> void:
	pass


func landed(_speed: float) -> void:
	pass


## Time passes for the body: turning and the pose.
func pose(delta: float) -> void:
	age += delta
	untouchable = maxf(untouchable - delta, 0.0)
	soaked = maxf(soaked - delta, 0.0)
	marked = maxf(marked - delta, 0.0)
	edge = maxf(edge - delta, 0.0)
	yaw = lerp_angle(yaw, face_yaw, 1.0 - exp(-turn_speed * delta))
	rotation.y = yaw
	var d := delta
	if freeze > 0.0:
		freeze -= delta
		d *= 0.06
	if rig:
		rig.tick(d)


## A blow: {amount, heavy, knock (Vector3), lift, sun, wet, by, at}. Returns what it took.
func hurt(blow: Dictionary) -> float:
	if not alive or untouchable > 0.0:
		return 0.0
	hp = maxf(hp - float(blow.amount), 0.0)
	if hp <= 0.0:
		alive = false
		died(blow)
	return blow.amount


func died(_blow: Dictionary) -> void:
	pass

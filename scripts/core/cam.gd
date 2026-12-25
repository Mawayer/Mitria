class_name Cam
extends Node3D
## The eye behind the hero: turned by the mouse, pulled in by walls, widened by speed.

var yaw := 0.0
var pitch := -0.16
var far := 6.0
var caught := false          ## the mouse belongs to the camera
var kick := 0.0              ## a great skill: the view opens for a moment
var fixed := {}              ## a scene: {eye, at, fov}
var eye: Camera3D
var _pivot := Vector3.ZERO
var _now := 5.3
var _fov := 60.0
var _t := 0.0
var speed_lines := 0.0
var _give := Vector3.ZERO    ## a cut drags the view along a little (x, y in the picture, z its roll), and it comes back
var _give_v := Vector3.ZERO
var _lift := 0.0
var _dip := 0.0
var _look_at: Node3D         ## something worth a look: the view turns there by itself for a moment
var _look_for := 0.0
var _from := Transform3D()   ## where a scene ended: the eye comes back from there
var _mix := 0.0


func _ready() -> void:
	eye = Camera3D.new()
	eye.near = 0.12
	eye.far = 1600.0
	eye.fov = 60.0
	add_child(eye)
	eye.make_current()


func ahead() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func sees(at: Vector3) -> bool:
	if eye.is_position_behind(at):
		return false
	var p := eye.unproject_position(at) / get_viewport().get_visible_rect().size
	return p.x > 0.0 and p.x < 1.0 and p.y > -0.1 and p.y < 1.05


func grab(on: bool) -> void:
	caught = on
	if not G.automated:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func glance(at: Node3D, seconds: float) -> void:
	_look_at = at
	_look_for = seconds


func turn(by: Vector2) -> void:
	if by.length() > 25.0:
		_look_for = 0.0  # his own hand comes first
	var s: float = 0.0026 * G.settings.mouse
	yaw = wrapf(yaw - by.x * s, -PI, PI)
	pitch = clampf(pitch - by.y * s * (-1.0 if G.settings.flip_y else 1.0), -1.25, 0.75)


## `way`: how far it gives at most, metres right and up in the picture; `roll` in radians.
func give(way: Vector2, roll := 0.0) -> void:
	_give_v = Vector3(way.x, way.y, roll) * 18.0 * 2.718 * float(G.settings.shake)


## A scene is over: back behind him, but not at once.
func let_go() -> void:
	_from = eye.global_transform
	_mix = 1.0
	fixed = {}


func behind(h: Actor) -> void:
	yaw = h.yaw
	_pivot = h.global_position + Vector3(0, 2.15, 0)


func frame(delta: float) -> void:
	_t += delta
	kick = maxf(kick - delta * 0.6, 0.0)
	if not fixed.is_empty():
		eye.global_position = fixed.eye
		eye.look_at(fixed.at)
		eye.fov = fixed.get("fov", 50.0)
		return
	var h: Hero = G.hero
	if h == null:
		return
	if _look_for > 0.0 and is_instance_valid(_look_at):
		_look_for -= delta
		var to_it := _look_at.global_position + Vector3(0, 3, 0) - _pivot
		var flat := Vector2(to_it.x, to_it.z).length()
		yaw = lerp_angle(yaw, atan2(-to_it.x, -to_it.z), 1.0 - exp(-4.5 * delta))
		pitch = lerpf(pitch, clampf(atan2(to_it.y, maxf(flat, 6.0)) * 0.7 - 0.10, -0.16, 0.5), 1.0 - exp(-4.5 * delta))
	elif is_instance_valid(h.locked):
		var d := h.flat_to(h.locked.global_position)
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	var goal := h.global_position + Vector3(0, 2.15, 0)  # over his head, not into it: what he fights stands above him in the picture
	var big := 0.0
	for m: Actor in G.game.foes:
		if m is Boss and m.alive:
			big = 1.0
		elif m is Foe and m.kind == "tatters" and not m.idle and m.alive:
			big = maxf(big, 0.55)
	goal.y += big * 0.9
	_pivot.x = lerpf(_pivot.x, goal.x, 1.0 - exp(-22.0 * delta))
	_pivot.z = lerpf(_pivot.z, goal.z, 1.0 - exp(-22.0 * delta))
	_pivot.y = lerpf(_pivot.y, goal.y, 1.0 - exp(-13.0 * delta))
	if _pivot.distance_to(goal) > 12.0:
		_pivot = goal
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var want := far + big * 4.2 + kick * 2.6 + (1.6 if h.gliding else 0.0)
	var side := b.x * 0.62 * (1.0 - big * 0.6)
	var to := _pivot + side + b.z * want
	var open: float = G.world.sight(_pivot, to)
	var dip := 0.0
	if open < 0.9:  # first it ducks under what hangs there, and only then it comes nearer
		for k: float in [0.7, 1.4]:
			var o: float = G.world.sight(_pivot, to - Vector3(0, k, 0))
			if o > open + 0.12:
				open = o
				dip = k
	_dip = lerpf(_dip, dip, 1.0 - exp(-7.0 * delta))
	var d := want * open
	_now = d if d < _now else lerpf(_now, d, 1.0 - exp(-5.0 * delta))
	var p := _pivot + side + b.z * _now - Vector3(0, _dip * _now / want, 0)
	# a slope behind him lifts the eye instead of pushing it into his neck
	var low := -99.0
	for o: Vector3 in [Vector3.ZERO, b.x * 0.9, b.x * -0.9, b.z * -1.6]:
		low = maxf(low, G.world.ground(p.x + o.x, p.z + o.z) + 0.6 - p.y)
	_lift = maxf(low, lerpf(_lift, maxf(low, 0.0), 1.0 - exp(-8.0 * delta)))
	if _lift > 0.01:
		p.y += _lift
		b = Basis.looking_at(_pivot + side - b.z * 14.0 - p)
	var fast := clampf((Vector2(h.vel.x, h.vel.z).length() - 9.0) / 6.0, 0.0, 1.0)
	if h.dash_t > 0.0 or h.lunge_t > 0.0:
		fast = 1.0
	speed_lines = lerpf(speed_lines, fast if h.speed_now > 11.0 else 0.0, 1.0 - exp(-6.0 * delta))
	_fov = lerpf(_fov, G.settings.fov + fast * 9.0 + kick * 12.0, 1.0 - exp(-7.0 * delta))
	var s: float = G.fx.shake * G.fx.shake * G.settings.shake
	var j := _give_v + _give * 18.0
	var e := exp(-18.0 * delta)
	_give = (_give + j * delta) * e
	_give_v = (_give_v - j * 18.0 * delta) * e
	eye.global_position = p + (b.x * sin(_t * 71.0) + b.y * sin(_t * 83.0 + 1.0)) * s * 0.30 + b.x * _give.x + b.y * _give.y
	eye.global_basis = b * Basis(Vector3.BACK, sin(_t * 63.0) * s * 0.035 + _give.z)
	eye.fov = _fov
	if _mix > 0.0:
		_mix = maxf(_mix - delta * 2.4, 0.0)
		eye.global_transform = eye.global_transform.interpolate_with(_from, smoothstep(0.0, 1.0, _mix))
	# too near: he thins out instead of filling the view
	h.rig.every("veil", clampf(1.0 - (_now - 1.2) / 1.0, 0.0, 0.85))

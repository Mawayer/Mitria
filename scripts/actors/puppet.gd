class_name Puppet
extends RefCounted
## Moves his whole body by hand, over whatever clip plays below: hips, chest, head, both arms down to how the
## umbrella lies in the fist, and feet that stay where they were put until they step.
## A pose is a row of numbers (see the list below). Poses never jump: when the goal changes, the difference to where
## he is now, and the speed he has, die away (so any move may break off any other at any moment).
## Space: metres in front of his own figure; right is +X, up +Y, ahead -Z.

enum { TURN, TILT, BANK, HX, HY, HZ, HYAW, HPITCH, HROLL, CYAW, CPITCH, CROLL, NYAW, NPITCH, NROLL,
	RX, RY, RZ, RBX, RBY, RBZ, ROPEN, LX, LY, LZ, LBX, LBY, LBZ, LOPEN,
	HOLD, GAP, SIZE }  ## HOLD 1: the left fist is on the right one's shaft too, GAP metres further up it
const HALF_TURN := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))  ## the model looks along +Z
const BONES := ["Hips", "Spine02", "Spine01", "Spine", "neck", "Head",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase"]
enum { HIPS, S1, S2, S3, NECK, HEAD, R_SHOULDER, R_ARM, R_FORE, R_HAND, L_SHOULDER, L_ARM, L_FORE, L_HAND,
	R_THIGH, R_SHIN, R_FOOT, R_TOE, L_THIGH, L_SHIN, L_FOOT, L_TOE }
const UP_TO := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]

var rig: Rig
var skel: Skeleton3D
var scale := 0.0129
var size := 1.0                      ## how long his arms and steps are: the tables are written for someone 1.55 m tall
var now := PackedFloat32Array()      ## the pose as it is
var upper := 0.0                     ## how much of it shows, above the belt and below it
var lower := 0.0
var tuck := 0.0                      ## 1: his knees are drawn up to him (a roll), wherever the ground is
var feet := {}                       ## "R", "L" -> where each stands: at (world), yaw, heel, lift and the step it is taking
var _off := PackedFloat32Array()     ## what is left of the last change, and its speed
var _off_v := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _id: Array[int] = []
var _ro: Array[Vector3] = []         ## as made: where each bone starts, and how it is turned
var _rb: Array[Basis] = []
var _o: Array[Vector3] = []          ## the same, posed
var _b: Array[Basis] = []


func _init(of: Rig) -> void:
	rig = of
	skel = of.skel
	scale = of._bone_scale() * of.model.scale.x
	size = of.tall / 1.55
	for id: String in BONES:
		var b := skel.find_bone(id)
		_id.append(b)
		var g := skel.get_bone_global_rest(b)
		_ro.append(HALF_TURN * g.origin * scale)
		_rb.append(HALF_TURN * g.basis.orthonormalized())
	_o = _ro.duplicate()
	_b = _rb.duplicate()
	now.resize(SIZE)
	_off.resize(SIZE)
	_off_v.resize(SIZE)
	_speed.resize(SIZE)
	for side: String in ["R", "L"]:
		feet[side] = {"at": Vector3.ZERO, "yaw": 0.0, "heel": 0.0, "lift": 0.0, "step": [], "floats": false}


# ---------------------------------------------------------------- from pose to pose
## Time passes. `fresh`: the goal is another one than before; `half`: seconds until half the difference is gone.
func follow(goal: PackedFloat32Array, delta: float, fresh: bool, half: float) -> void:
	if delta <= 0.0:
		return
	if fresh:
		for i in SIZE:
			_off[i] = now[i] - goal[i]
			_off_v[i] = clampf(_speed[i] * 0.55, -absf(_off[i]) * 30.0 - 4.0, absf(_off[i]) * 30.0 + 4.0)
		_off[TURN] = wrapf(_off[TURN], -180.0, 180.0)
		_off[TILT] = wrapf(_off[TILT], -180.0, 180.0)
	var y := 1.3863 / maxf(half, 0.001)
	var e := exp(-y * delta)
	for i in SIZE:
		var j := _off_v[i] + _off[i] * y
		_off[i] = e * (_off[i] + j * delta)
		_off_v[i] = e * (_off_v[i] - j * y * delta)
		var v := goal[i] + _off[i]
		_speed[i] = lerpf(_speed[i], (v - now[i]) / delta, 0.7)
		now[i] = v
	_speed[TURN] = wrapf(_speed[TURN] * delta, -180.0, 180.0) / delta
	_speed[TILT] = wrapf(_speed[TILT] * delta, -180.0, 180.0) / delta


## At once.
func jump_to(goal: PackedFloat32Array) -> void:
	now = goal.duplicate()
	_off.fill(0.0)
	_off_v.fill(0.0)
	_speed.fill(0.0)


## How the whole figure is turned and leans.
static func stand(p: PackedFloat32Array) -> Basis:
	return Basis(Vector3.RIGHT, -deg_to_rad(p[TILT])) * Basis(Vector3.BACK, -deg_to_rad(p[BANK])) * Basis(Vector3.UP, deg_to_rad(p[TURN]))


static func way(az: float, el: float) -> Vector3:
	var a := deg_to_rad(az)
	var e := deg_to_rad(el)
	return Vector3(-sin(a) * cos(e), sin(e), -cos(a) * cos(e))


static func _bend(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, -deg_to_rad(pitch)) * Basis(Vector3.BACK, -deg_to_rad(roll))


static func _toward(from: Vector3, to: Vector3) -> Basis:
	var d := from.dot(to)
	if d > 0.99999:
		return Basis.IDENTITY
	if d < -0.9995:
		to = (to + Vector3(0.05, 0.03, 0.04)).normalized()
	return Basis(Quaternion(from, to))


# ---------------------------------------------------------------- above the belt
## Works out the upper body for a pose, on hips that are already placed (_o and _b of HIPS).
func _solve_upper(p: PackedFloat32Array, hips: Basis) -> void:
	var chest := _bend(p[CYAW], p[CPITCH], p[CROLL])
	var head := _bend(p[NYAW], p[NPITCH], p[NROLL])
	var qh := hips.get_rotation_quaternion()
	var qc := chest.get_rotation_quaternion()
	var turned := hips
	for i: int in [S1, S2, S3]:
		_o[i] = _o[UP_TO[i]] + turned * (_ro[i] - _ro[UP_TO[i]])
		turned = Basis(qh.slerp(qc, i / 3.0))
		_b[i] = turned * _rb[i]
	_o[NECK] = _o[S3] + chest * (_ro[NECK] - _ro[S3])
	var mid := Basis(qc.slerp(head.get_rotation_quaternion(), 0.5))
	_b[NECK] = mid * _rb[NECK]
	_o[HEAD] = _o[NECK] + mid * (_ro[HEAD] - _ro[NECK])
	_b[HEAD] = head * _rb[HEAD]
	_arm(R_SHOULDER, chest, Vector3(p[RX], p[RY], p[RZ]) * size, Vector3(p[RBX], p[RBY], p[RBZ]), 1.0)
	var to := Vector3(p[LX], p[LY], p[LZ]) * size
	var blade := Vector3(p[LBX], p[LBY], p[LBZ])
	_arm(L_SHOULDER, chest, to, blade, -1.0)
	var hold := clampf(p[HOLD], 0.0, 1.0)
	if hold < 0.01:
		return
	# both hands on one shaft. How the fist is turned moves it a little, so it is worked out twice
	var along := _b[R_HAND].z
	var spot := _grip_at(R_HAND, "RightHand") + along * p[GAP] * size
	var from := _o[S3] + chest * (_ro[L_ARM] - _ro[S3])
	for i in 2:
		var off := _b[L_HAND] * (Hero.GRIP.LeftHand[0] as Vector3) * rig.tall / 1.2
		_arm(L_SHOULDER, chest, to.lerp(spot - off - from, hold), blade.lerp(along, hold), -1.0)


## Where a fist holds its shaft.
func _grip_at(hand: int, side: String) -> Vector3:
	return _o[hand] + _b[hand] * (Hero.GRIP[side][0] as Vector3) * rig.tall / 1.2


## One arm: the fist at `to` from where the shoulder is, the shaft along `blade`; elbow down and out.
func _arm(first: int, chest: Basis, to: Vector3, blade: Vector3, side: float) -> void:
	var arm := first + 1
	var fore := first + 2
	var hand := first + 3
	_o[first] = _o[S3] + chest * (_ro[first] - _ro[S3])
	var bone := chest * (_ro[arm] - _ro[first])
	var fist := _o[first] + bone + to
	# the collar bone gives a little
	var give := Basis(Quaternion.IDENTITY.slerp(_toward(bone.normalized(), (fist - _o[first]).normalized()).get_rotation_quaternion(), 0.20))
	_b[first] = give * chest * _rb[first]
	_o[arm] = _o[first] + give * bone
	var a := (_ro[fore] - _ro[arm]).length()
	var b := (_ro[hand] - _ro[fore]).length()
	var pole := chest * Vector3(side * 0.75, -0.75, 0.40)
	var elbow := _joint(_o[arm], fist, a, b, pole)
	fist = elbow[1]
	_o[fore] = elbow[0]
	_o[hand] = fist
	var base := give * chest
	var d0 := base * (_ro[fore] - _ro[arm]).normalized()
	var turned := _toward(d0, (_o[fore] - _o[arm]).normalized()) * base
	_b[arm] = turned * _rb[arm]
	var d1 := turned * (_ro[hand] - _ro[fore]).normalized()
	var along := (fist - _o[fore]).normalized()
	turned = _toward(d1, along) * turned
	# the fist: thumb along the shaft, knuckles the way the arm points
	var z := blade.normalized()
	var y := along - z * along.dot(z)
	var weak := 0.45 - y.length()
	if weak > 0.0:
		var other := Vector3(0, -1, -0.3) - z * Vector3(0, -1, -0.3).dot(z)
		y += other.normalized() * weak
	y = y.normalized()
	_b[hand] = Basis(y.cross(z), y, z)
	# half the twist of the wrist belongs to the forearm
	var plain := turned * _rb[hand]
	var twist := 0.0
	var px := plain.z - along * plain.z.dot(along)
	var hx := z - along * z.dot(along)
	if px.length() > 0.2 and hx.length() > 0.2:
		twist = px.normalized().signed_angle_to(hx.normalized(), along)
	_b[fore] = Basis(along, twist * 0.5) * turned * _rb[fore]


## Two bones from one point to another: where the joint between them goes, and how far the end gets.
static func _joint(from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Array[Vector3]:
	var d := to - from
	var l := clampf(d.length(), absf(a - b) + 0.02, (a + b) * 0.998)
	var n := d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var out := pole - n * pole.dot(n)
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var x := (a * a - b * b + l * l) / (2.0 * l)
	return [from + n * x + out * sqrt(maxf(a * a - x * x, 0.0)), from + n * l]


## Where both umbrellas are in a pose, with nothing of the world in it: [grip, way, grip, way] (right, left).
## The path of a cut is painted from this.
func blades(p: PackedFloat32Array) -> Array[Vector3]:
	var hips := _bend(p[HYAW], p[HPITCH], p[HROLL])
	_o[HIPS] = _ro[HIPS] + Vector3(p[HX], p[HY], p[HZ]) * size
	_b[HIPS] = hips * _rb[HIPS]
	_solve_upper(p, hips)
	var out: Array[Vector3] = []
	var whole := stand(p)
	for h: int in [R_HAND, L_HAND]:
		var side := "RightHand" if h == R_HAND else "LeftHand"
		out.append(whole * _grip_at(h, side))
		out.append(whole * _b[h].z)
	return out


# ---------------------------------------------------------------- the whole body, on the bones
## Sets the bones, after the clip has. `own_legs`: his feet are planted by us, not by the clip.
func pose(delta: float, show_upper: float, own_legs: bool, quick := 14.0) -> void:
	upper = move_toward(upper, show_upper, delta * quick)
	var was := lower
	lower = move_toward(lower, 1.0 if own_legs else 0.0, delta * (14.0 if own_legs else 9.0))
	if upper <= 0.0 and lower <= 0.0:
		return
	if own_legs and was <= 0.0:
		_feet_from_clip()
	# the hips: from the clip, from the pose, or between
	var g := skel.get_bone_global_pose(_id[HIPS])
	var o := HALF_TURN * g.origin * scale
	var q := (HALF_TURN * g.basis.orthonormalized() * _rb[HIPS].inverse()).get_rotation_quaternion()
	var hips := Basis(q)
	if lower > 0.0:
		hips = Basis(q.slerp(_bend(now[HYAW], now[HPITCH], now[HROLL]).get_rotation_quaternion(), lower))
		var at := _ro[HIPS] + Vector3(now[HX], now[HY], now[HZ]) * size
		at.y -= _sink(at, hips)
		o = o.lerp(at, lower)
	_o[HIPS] = o
	_b[HIPS] = hips * _rb[HIPS]
	if lower > 0.0:
		skel.set_bone_pose_position(_id[HIPS], HALF_TURN * o / scale)
		skel.set_bone_pose_rotation(_id[HIPS], (HALF_TURN * _b[HIPS]).get_rotation_quaternion())
	if upper > 0.0:
		_solve_upper(now, hips)
		for i in range(S1, L_HAND + 1):
			_turn(i, upper)
	if lower > 0.0:
		_leg("R", R_THIGH, hips)
		_leg("L", L_THIGH, hips)
		for i in range(R_THIGH, L_TOE + 1):
			_turn(i, lower)


func _turn(i: int, w: float) -> void:
	var local := (_b[UP_TO[i]].inverse() * _b[i]).get_rotation_quaternion()
	skel.set_bone_pose_rotation(_id[i], local if w >= 1.0 else skel.get_bone_pose_rotation(_id[i]).slerp(local, w))


# ---------------------------------------------------------------- feet
func _feet_from_clip() -> void:
	for side: String in feet:
		var f: Dictionary = feet[side]
		var toe := HALF_TURN * skel.get_bone_global_pose(_id[R_TOE if side == "R" else L_TOE]).origin * scale
		f.at = rig.global_transform * Vector3(toe.x, 0.0, toe.z)
		f.lift = maxf(toe.y - _ro[R_TOE].y, 0.0)
		f.yaw = rig.global_rotation.y
		f.heel = 0.0
		f.step = []


## Puts a foot somewhere: [side, from, to (seconds), x, z, yaw, heel, lift] in his own space, once the time comes.
func step_to(side: String, seconds: float, x: float, z: float, yaw := 0.0, heel := 0.0, lift := 0.05) -> void:
	var f: Dictionary = feet[side]
	f.step = [0.0, maxf(seconds, 0.02), f.at, x * size, z * size, yaw, heel, lift, f.yaw, f.heel, f.lift]


## The feet go on: steps are taken, a foot left too far behind is dragged along. `floats`: nothing to stand on.
func walk(delta: float, floats := false) -> void:
	var t := rig.global_transform
	var flat := Transform3D(Basis(Vector3.UP, rig.global_rotation.y), t.origin)
	for side: String in feet:
		var f: Dictionary = feet[side]
		f.floats = floats
		if not (f.step as Array).is_empty():
			var s: Array = f.step
			s[0] += delta
			var k := clampf(s[0] / s[1], 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			f.at = (s[2] as Vector3).lerp(flat * Vector3(s[3], 0, s[4]), e)
			f.yaw = lerp_angle(s[8], flat.basis.get_euler().y + deg_to_rad(s[5]), e)
			f.heel = lerpf(s[9], s[6], e)
			f.lift = lerpf(s[10], s[7], e) if floats else lerpf(s[10], 0.0, minf(k * 2.0, 1.0)) + float(s[7]) * sin(PI * k)
			if k >= 1.0 and not floats:
				f.step = []
		var d: Vector3 = f.at - t.origin
		d.y = 0.0
		if d.length() > 0.46 * size:
			f.at = t.origin + d.normalized() * 0.46 * size


## How far a planted foot is from where a pose wants it, metres.
func astray(side: String, x: float, z: float) -> float:
	var d: Vector3 = feet[side].at - rig.global_transform * Vector3(x * size, 0, z * size)
	return Vector2(d.x, d.z).length()


## Where the ankle goes and how the foot is turned, in his own space.
func _ankle(side: String) -> Array:
	var f: Dictionary = feet[side]
	var foot := R_FOOT if side == "R" else L_FOOT
	var y := rig.global_position.y
	if not f.floats:
		var under: float = G.world.ground(f.at.x, f.at.z)
		if absf(y - under) < 0.28:
			y = clampf(under, y - 0.20, y + 0.20)
	var back := rig.global_transform.affine_inverse()
	var turned := back.basis.orthonormalized() * Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, -deg_to_rad(f.heel))
	var ball := back * Vector3(f.at.x, y + _ro[foot + 1].y + f.lift, f.at.z)
	var at := ball - turned * (_ro[foot + 1] - _ro[foot])
	if tuck > 0.0:
		var side_ := 1.0 if side == "R" else -1.0
		at = at.lerp(Vector3(0.10 * side_, 0.27, -0.10) * size, tuck)
		turned = Basis(turned.get_rotation_quaternion().slerp(Basis(Vector3.RIGHT, -deg_to_rad(38.0)).get_rotation_quaternion(), tuck))
	return [at, turned]


## How much lower the hips must be for both feet to reach the ground.
func _sink(at: Vector3, hips: Basis) -> float:
	var most := 0.0
	for side: String in feet:
		var thigh := R_THIGH if side == "R" else L_THIGH
		var long := ((_ro[thigh + 1] - _ro[thigh]).length() + (_ro[thigh + 2] - _ro[thigh + 1]).length()) * 0.985
		var j := at + hips * (_ro[thigh] - _ro[HIPS])
		var a: Vector3 = _ankle(side)[0]
		var wide := minf(Vector2(j.x - a.x, j.z - a.z).length(), long * 0.92)
		most = maxf(most, j.y - a.y - sqrt(long * long - wide * wide))
	return minf(most, 0.24)


func _leg(side: String, thigh: int, hips: Basis) -> void:
	var shin := thigh + 1
	var foot := thigh + 2
	var goal := _ankle(side)
	_o[thigh] = _o[HIPS] + hips * (_ro[thigh] - _ro[HIPS])
	var toes: Basis = goal[1]
	var ahead := (hips * Vector3.FORWARD * 0.5 + Basis(Vector3.UP, toes.get_euler().y) * Vector3.FORWARD).normalized()
	var pole := ahead + hips * Vector3(0.22 if side == "R" else -0.22, 0.12, 0)
	var knee := _joint(_o[thigh], goal[0], (_ro[shin] - _ro[thigh]).length(), (_ro[foot] - _ro[shin]).length(), pole)
	_o[shin] = knee[0]
	_o[foot] = knee[1]
	var turned := _toward(hips * (_ro[shin] - _ro[thigh]).normalized(), (_o[shin] - _o[thigh]).normalized()) * hips
	_b[thigh] = turned * _rb[thigh]
	turned = _toward(turned * (_ro[foot] - _ro[shin]).normalized(), (_o[foot] - _o[shin]).normalized()) * turned
	_b[shin] = turned * _rb[shin]
	_b[foot] = toes * _rb[foot]
	_b[foot + 1] = Basis(Vector3.UP, toes.get_euler().y) * _rb[foot + 1]

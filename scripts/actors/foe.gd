class_name Foe
extends Actor
## An umbrella that woke up in the storm: one big eye, a cheeky mouth, two feet. They come down on their own canopies
## and leave the way umbrellas do in a gale: inside out and up into the sky.

const KINDS := {
	"hopper": {"name": "Hopper", "look": "kid_gold", "size": 1.18, "hp": 58.0, "speed": 4.4, "near": 3.6, "rest": 1.5, "foot": Color("8a4a26"), "iris": Color("8a4a1c")},
	"spitter": {"name": "Spitter", "look": "kid_teal", "size": 1.08, "hp": 44.0, "speed": 3.8, "near": 9.5, "rest": 1.7, "foot": Color("2d4f8a"), "iris": Color("1f6fd0")},
	"whirler": {"name": "Whirler", "look": "kid_plum", "size": 2.0, "hp": 190.0, "speed": 3.4, "near": 7.0, "rest": 2.0, "foot": Color("4a2a78"), "iris": Color("e0901c")},
	"sower": {"name": "Sower", "look": "kid_leaf", "size": 1.14, "hp": 50.0, "speed": 3.6, "near": 8.0, "rest": 2.1, "foot": Color("5a4a22"), "iris": Color("c0386a")},
	"straw": {"name": "Straw Man", "look": "straw", "size": 1.22, "hp": 46.0, "speed": 0.0, "near": 3.0, "rest": 2.0, "foot": Color("9a7434"), "iris": Color("6a5030")},
	"tatters": {"name": "Old Tatters", "look": "tatters", "size": 3.3, "hp": 1040.0, "speed": 2.7, "near": 7.5, "rest": 2.0, "foot": Color("3a2a30"), "iris": Color("e8b030")},
}
const HOP := 0.52

var kind := "hopper"
var about := {}
var u: Umbrella
var pivot: Node3D
var rock: Node3D            ## tips over the way he was cut, and springs back
var _tip := Vector2.ZERO
var _tip_v := Vector2.ZERO
var face_: Node3D
var eye: Node3D
var gaze: Node3D
var feet: Array = []
var state := "arrive"
var t := 0.0
var turn := false             ## it is his go to attack
var wait := 0.0
var from := Vector3.ZERO
var to := Vector3.ZERO
var way := Vector3.FORWARD
var spins := 0
var fired := 0
var squash := 0.0
var _hop := 0.0
var _circle := 1.0
var _mark: MeshInstance3D
var _flash := 0.0
var _hit_in := 0.0
var _drip := 0.0
var _blink := 1.0
var _thinned := 0.0
var _between := 0.0
var _unseen := 0.0            ## out of his view for so long: they wait a while before they jump at his back
var tame := 0                 ## the lesson: 1 dozes, 2 only jumps, and neither can be beaten; 3 the yard: it can be tired out; 4 straw: it stands there until it falls
var prey: Actor               ## who it is after: the hero, or a friend of his who is nearer
var ink := Fx.DANGER          ## the colour of its warnings
var slowed := 0.0             ## seconds
var taunted := 0.0            ## seconds it goes for the hero and nobody else (the Guardian's Low Pressure)
var touched := -9.0           ## when it was last hit
var _choose_in := 0.0
var rolls := false            ## the big ones, which run down a lane
var idle := false             ## one of a pack nobody has come close to: it hops about at home and hurts nobody
var home := Vector3.ZERO      ## what it stays near
var leash := 27.0             ## and how near
var _stroll_to := Vector3.INF
var _late := 0.0
var plan := "leap"            ## what it is about to do: leap, spit, spin, sow
var _shed_at := [0.72, 0.38]  ## Old Tatters: how tired it is when others drop out of its cloth
var _brood: Array = []        ## and those: while one of them is here it keeps itself shut
var _said_shut := -9.0
var _dazed_at := -9.0         ## it does not let itself be stunned over and over


static func call_down(what: String, at: Vector3, strength := 1.0) -> Foe:
	var f := Foe.new()
	f.kind = what
	f.about = KINDS[what]
	f.prey = G.hero
	f.careful = true
	G.game.add_child(f)
	f._build()
	f.max_hp = f.about.hp * strength
	f.hp = f.max_hp
	f.global_position = at + Vector3(0, 13.0 + randf() * 4.0, 0)
	f.grounded = false
	f.face(G.hero.global_position - at, true)
	return f


## One that was here before he came: it stands on the ground and minds its own business.
static func wait_at(what: String, at: Vector3, strength: float, home_: Vector3, leash_: float) -> Foe:
	var f := call_down(what, at, strength)
	f.global_position = at
	f.grounded = true
	f.vel = Vector3.ZERO
	f.idle = true
	f.home = home_
	f.leash = leash_
	f.face(Vector3(randfn(0, 1), 0, randfn(0, 1)), true)
	f.go("roam")
	return f


func _build() -> void:
	var size: float = about.size
	tall = 1.32 * size
	radius = 0.42 * size
	rolls = kind in ["whirler", "tatters"]
	heavy = rolls
	rock = Node3D.new()
	add_child(rock)
	pivot = Node3D.new()
	rock.add_child(pivot)
	u = Umbrella.make(about.look)
	pivot.add_child(u)
	u.rotation.y = PI
	u.scale = Vector3.ONE * size
	u.wakes_at = 0.0
	u.set_open(1.0)
	face_ = Node3D.new()
	u.add_child(face_)
	var mouth := MeshInstance3D.new()
	mouth.mesh = Clay.kept("mouth", _mouth)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face_.add_child(mouth)
	# the eye: a ball set into the paper, with what looks out of it in front
	eye = Node3D.new()
	u.add_child(eye)
	gaze = Node3D.new()
	for pair: Array in [[eye, Clay.kept("eye", _eyeball)], [gaze, Clay.kept("iris" + kind + about.look, _iris)]]:
		var m := MeshInstance3D.new()
		m.mesh = pair[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair[0].add_child(m)
	eye.add_child(gaze)
	for s: float in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		leg.mesh = Clay.kept("leg" + kind + about.look, _leg)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leg.position = Vector3(0.12 * s, 0.45, 0)
		u.add_child(leg)
		feet.append(leg)
	_circle = 1.0 if randf() < 0.5 else -1.0


func _mouth() -> ArrayMesh:
	var c := Clay.new()
	c.ball(Vector3(0, 0, 0), Vector3(0.150, 0.062, 0.03), Color("4a1420"))
	c.ball(Vector3(0.0, 0.030, 0.018), Vector3(0.11, 0.022, 0.02), Color("fff6e8"))
	c.ball(Vector3(0.035, -0.085, 0.030), Vector3(0.062, 0.105, 0.026), Color("ff7f92"), Color("ff9aa8"))
	return c.mesh(Clay.prop_mat())


func _eyeball() -> ArrayMesh:
	var e := Clay.new()
	e.ball(Vector3.ZERO, Vector3(0.215, 0.215, 0.11), Color("2a1218"), Color(0, 0, 0, -1), 20, 10)
	e.ball(Vector3(0, 0, 0.022), Vector3(0.190, 0.190, 0.115), Color("fffaf0"), Color("d8d4e8"), 20, 12)
	return e.mesh(Clay.prop_mat())


func _iris() -> ArrayMesh:
	var i := Clay.new()
	var iris: Color = about.iris
	i.ball(Vector3(0, 0, 0.108), Vector3(0.112, 0.112, 0.036), iris.darkened(0.45), Color(0, 0, 0, -1), 18, 8)
	i.ball(Vector3(0, 0, 0.114), Vector3(0.096, 0.096, 0.036), iris, iris.lightened(0.35), 18, 8)
	i.ball(Vector3(0, 0, 0.122), Vector3(0.056, 0.056, 0.036), Color("1c0e14"), Color(0, 0, 0, -1), 14, 8)
	i.ball(Vector3(-0.038, 0.042, 0.146), Vector3(0.024, 0.024, 0.014), Color(1, 1, 1, 0), Color(0, 0, 0, -1), 10, 6)
	return i.mesh(Clay.prop_mat())


func _leg() -> ArrayMesh:
	var l := Clay.new()
	var col: Color = about.foot
	l.tube([Vector3(0, 0.52 if rolls else 0.32, 0), Vector3(0, 0.10, 0), Vector3(0, -0.12, 0.01), Vector3(0, -0.36, 0)], [0.050, 0.062, 0.050, 0.048], col.lightened(0.12), col, 7)
	l.ball(Vector3(0, -0.385, 0.05), Vector3(0.085, 0.055, 0.135), col.darkened(0.2))
	l.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.435, 0.05)), Vector3(0.15, 0.03, 0.28), Color("e8c88a"))
	return l.mesh(Clay.prop_mat())


func go(s: String) -> void:
	state = s
	t = 0.0


func step(delta: float) -> void:
	if idle and state == "roam" and flat_to(G.hero.global_position).length() > 17.0:
		_late += delta  # far off and at peace: a few steps a second are enough
		if _late < 0.07:
			return
		delta = _late
		_late = 0.0
	t += delta
	_choose_in -= delta
	if _choose_in <= 0.0 or not is_instance_valid(prey):
		_choose_in = 0.4
		if state in ["roam", "rest", "arrive"] or not is_instance_valid(prey):
			prey = whom()
	if taunted > 0.0:
		taunted -= delta
		prey = G.hero
		_cross -= delta
		if _cross <= 0.0 and state != "gone":
			_cross = 0.24
			var top := global_position + Vector3(0, tall + 0.72, 0)  # a mark of exclamation, as long as it lasts
			G.fx.gash(top, Vector3(0, 0.24, 0), Color("ff5a2a"), 0.10, 0.5)
			G.fx.gash(top - Vector3(0, 0.36, 0), Vector3(0, 0.07, 0), Color("ff5a2a"), 0.08, 0.5)
	var h: Actor = prey
	if slowed > 0.0:
		slowed -= delta
		delta *= 0.5
	var d := flat_to(h.global_position)
	if d.length() < 0.05:
		d = -h.dir() * 0.05  # right on top of him: any way out is a way out
	var dist := d.length()
	vel.x = 0.0
	vel.z = 0.0
	if freeze > 0.0:
		freeze -= delta
		_look(delta * 0.1)
		return
	match state:
		"arrive":
			vel.y = -4.4
			global_position += Vector3(sin(age * 2.0) * 0.8, vel.y, 0) * delta
			u.want = 1.0
			pivot.rotation.z = sin(age * 2.0) * 0.16
			face(d)
			var g: float = G.world.ground(global_position.x, global_position.z)
			if global_position.y <= g:
				global_position.y = g
				vel.y = 0.0
				grounded = true
				squash = 0.5
				pivot.rotation.z = 0.0
				wait = randf_range(0.5, 1.3)
				Snd.play("footstep_02", global_position, -2.0, 1.3)
				go("roam")
		"roam":
			u.want = 0.42
			wait -= delta
			if idle:
				_stroll(delta)
			else:
				face(d)
				_roam(delta, d, dist)
			_unseen = 0.0 if G.cam.sees(middle()) else _unseen + delta
			if idle:
				pass
			elif tame > 0:
				if tame == 2 and wait <= 0.0 and grounded and h.alive and dist < 9.0:
					turn = true
					_wind(d, dist)
			elif wait <= 0.0 and grounded and h.alive and dist < 16.0 and (_unseen <= 0.0 or _unseen > 3.0) and may():
				turn = true
				_wind(d, dist)
		"wind":
			_winding(d)
		"shut":
			u.want = 0.03
			u.spin = 0.0
			pivot.rotation.z = sin(t * 13.0) * 0.05
			_brood = _brood.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.alive)
			if t > 1.2 and (_brood.is_empty() or t > 15.0):
				pivot.rotation.z = 0.0
				squash = 0.7
				G.fx.wave(global_position, 6.0, Color("ffe0a0"), 0.5)
				G.fx.petals(middle(), Color("c8a070"), 26, 8.0, 1.0)
				Snd.play("paper_great", global_position, 0.0, 0.7)
				wait = 0.5
				go("roam")
		"leap":
			var k := clampf(t / _leap_long(), 0.0, 1.0)
			var p := from.lerp(to, k)
			p.y = lerpf(from.y, G.world.ground(to.x, to.z), k) + sin(PI * k) * (2.3 if kind != "tatters" else 5.2)
			global_position = p
			u.want = 0.85 if k > 0.45 else 0.25
			if k >= 1.0:
				squash = 0.6
				_land_on()
				if state == "leap":  # when something has stunned it meanwhile, it stays stunned
					_rest()
		"spit":
			u.want = 1.0 + 0.2 * sin(t * 30.0)
			face(d)
			if fired < 3 and t > fired * 0.30:
				fired += 1
				u.open = 0.7
				squash = 0.25
				var mouth := global_position + Vector3(0, 0.75 * float(about.size), 0) + dir() * 0.8
				_spit(mouth, (h.middle() + Vector3(h.vel.x, 0, h.vel.z) * 0.22 - mouth).normalized())
				Snd.play("spit", global_position, -7.0, 1.25)
			if t > 1.05:
				_rest()
		"sow":
			u.want = 1.0 + 0.2 * sin(t * 26.0)
			face(d)
			var many_ := 3 if kind != "tatters" else 9
			if fired < many_ and t > fired * (0.22 if kind != "tatters" else 0.10):
				squash = 0.25
				_sow(h, fired)
				fired += 1
			if t > (0.95 if kind != "tatters" else 1.3):
				_rest()
		"spin":
			u.want = 1.05
			u.spin = 4.2
			vel.x = way.x * 11.5
			vel.z = way.z * 11.5
			_hit_in -= delta
			if _hit_in <= 0.0 and dist < 1.5 * float(about.size) * 0.62 + h.radius + 0.55 and absf(h.global_position.y - global_position.y) < 1.7:
				_hit_in = 0.6
				_touch(1.0, 9.0)
			if randf() < delta * 40.0:
				G.fx.splash(global_position, 2, 5.0)
			if state == "spin" and (t > 0.95 or flat_to(home).length() > leash and flat_to(home).dot(way) < 0.0):
				spins += 1
				if spins < (2 if kind == "whirler" else 3):
					_lane(d)
					go("wind")
					t = 0.35
				else:
					_rest()
		"rest":
			u.want = 0.42
			u.spin = 0.0
			if rolls:
				pivot.rotation.z = sin(t * 7.0) * 0.16 * clampf(1.0 - t / 1.6, 0.0, 1.0)
			if t > float(about.rest) / G.game.haste:
				wait = randf_range(0.8, 2.2)
				go("roam")
		"dazed":
			u.want = 0.30
			u.spin = 0.0
			pivot.rotation.z = sin(t * 9.0) * 0.22
			if randf() < delta * 9.0:
				G.fx.star(global_position + Vector3(cos(t * 6.0) * 0.5, tall + 0.25, sin(t * 6.0) * 0.5), Color("ffe27a"), 0.32, 0.25)
			if t > wait:
				pivot.rotation.z = 0.0
				wait = randf_range(0.3, 0.9)
				go("roam")
		"gone":
			u.want = 1.35
			u.spin = 2.6
			vel.y += 16.0 * delta
			global_position += (Vector3(0, vel.y, 0) + shove) * delta
			u.every("dissolve", clampf((t - 0.55) / 0.55, 0.0, 1.0))
			if t > 1.15:
				G.game.left(self)
				return
			_look(delta)
			return
	if state != "arrive" and state != "leap":
		carry(delta)
		if flat_to(home).length() > leash + 13.0:
			shove = flat_to(home).normalized() * 6.0
		if global_position.y < World.VOID_Y:
			hp = 0.0
			alive = false
			_blow_away({})
	pose(delta)
	_look(delta)


func _roam(delta: float, d: Vector3, dist: float) -> void:
	if tame in [1, 3, 4]:
		pivot.position.y = 0.0
		return
	var near: float = about.near
	var go_ := Vector3.ZERO
	if dist > near + 1.2:
		go_ = d / dist
	elif dist < near - 1.4:
		go_ = -d / dist
	go_ += Vector3(-d.z, 0, d.x) / maxf(dist, 0.1) * _circle * 0.55
	for o: Actor in G.game.foes + G.game.pals:
		if o != self and o.alive:
			var away := global_position - o.global_position
			away.y = 0.0
			var l := away.length()
			if l < radius + o.radius + 0.9 and l > 0.01:
				go_ += away / l * 1.4
	if not prey.alive:
		go_ = Vector3.ZERO
	_hop += delta
	if _hop > HOP:
		_hop = 0.0
		squash = maxf(squash, 0.16)
		if randf() < 0.12:
			_circle = -_circle
	var air := sin(PI * clampf(_hop / (HOP * 0.82), 0.0, 1.0))
	var v: Vector3 = go_.limit_length(1.0) * float(about.speed) * G.game.haste * (0.25 + 1.1 * air)
	vel.x = v.x
	vel.z = v.z
	pivot.position.y = air * (0.42 if go_.length() > 0.2 else 0.14)


## At home, with nobody to be cross with: a few hops here, a look round, a few hops there.
func _stroll(delta: float) -> void:
	if _stroll_to == Vector3.INF:
		pivot.position.y = 0.0
		if wait <= 0.0:
			_stroll_to = home + Vector3(randf_range(-3.6, 3.6), 0, randf_range(-3.6, 3.6))
		return
	var d := flat_to(_stroll_to)
	if d.length() < 0.5 or wait < -7.0:
		_stroll_to = Vector3.INF
		wait = randf_range(1.2, 4.0)
		return
	face(d)
	_hop += delta
	if _hop > HOP:
		_hop = 0.0
	var air := sin(PI * clampf(_hop / (HOP * 0.82), 0.0, 1.0))
	var v := d.normalized() * float(about.speed) * (0.75 if d.length() > 6.0 else 0.38) * (0.25 + 1.1 * air)
	vel.x = v.x
	vel.z = v.z
	pivot.position.y = air * 0.36


## In the lesson: one hop to where he is looking.
func hop_to(at: Vector3) -> void:
	from = global_position
	to = G.world.push_out(at, radius)
	pivot.position.y = 0.0
	go("leap")


func _wind(d: Vector3, dist: float) -> void:
	go("wind")
	pivot.position.y = 0.0
	fired = 0
	spins = 0
	plan = {"hopper": "leap", "spitter": "spit", "whirler": "spin", "sower": "sow", "tatters": plan}[kind]
	if kind == "tatters":  # never the same twice: it runs, it shakes its cloth out, it comes down on him
		var others := ["spin", "sow", "leap"]
		others.erase(plan)
		plan = "spin" if _fresh else (others[randi() % 2] as String)
		_fresh = false
	match plan:
		"leap":
			from = global_position
			to = global_position + d.normalized() * clampf(dist - (0.8 if kind == "hopper" else 0.0) + Vector2(prey.vel.x, prey.vel.z).length() * 0.12, 0.3, 7.0 if kind == "hopper" else 13.0)
			to = G.world.push_out(to, radius)
			if G.world.off_edge(to.x, to.z, -0.5):
				to = from
			_mark = G.fx.mark(Fx.ROUND, to, _leap_wide(), ink, _need() + _leap_long())
		"spin":
			_lane(d)
	Snd.play("spirit_windup_0%d" % randi_range(1, 2), global_position, -8.0, 1.5 if not heavy else 1.0)


var _fresh := true


func _need() -> float:
	if kind == "tatters":
		return {"spin": 1.0, "sow": 0.85, "leap": 1.0}[plan] / G.game.haste
	return {"leap": 0.62, "spit": 0.65, "spin": 0.90, "sow": 0.70}[plan] / G.game.haste


func _leap_long() -> float:
	return 0.50 if kind != "tatters" else 0.75


func _leap_wide() -> float:
	return 1.75 if kind != "tatters" else 4.0


func _lane(d: Vector3) -> void:
	way = d.normalized()
	face(way, true)
	_mark = G.fx.mark(Fx.LANE, global_position + way * 5.6, 0.95 * float(about.size), ink, 0.85 / G.game.haste + 0.25, 1.0, atan2(-way.x, -way.z), -999.0, 6.2)


func _winding(d: Vector3) -> void:
	var need := _need()
	squash = lerpf(squash, 0.42, 0.2)
	if plan == "spin":
		u.want = 1.0
		u.spin = 4.0 * clampf(t / need, 0.0, 1.0)
	elif plan in ["spit", "sow"]:
		u.want = 0.75
		face(d)
	else:
		u.want = 0.20
		face(to - global_position)
	pivot.position.x = sin(t * 70.0) * 0.025
	if t < need:
		return
	pivot.position.x = 0.0
	from = global_position
	_hit_in = 0.0
	go(plan)
	if plan == "spin":
		Snd.play("whirl", global_position, -2.0, 0.8)
	else:
		Snd.play("step_back_01", global_position, -6.0, 1.3)


func _land_on() -> void:
	var great := kind == "tatters"
	G.fx.splash(global_position, 14 if not great else 30, 4.5 if not great else 9.0)
	G.fx.wave(global_position, _leap_wide() + 0.15, Color(1.0, 0.98, 0.92), 0.3)
	Snd.play("footstep_01", global_position, 0.0, 0.8 if not great else 0.5)
	if great:
		G.fx.quake(0.45)
		G.fx.dust(global_position, 22, 3.0)
		G.fx.petals(global_position + Vector3(0, 0.6, 0), Color("c8a070"), 24, 9.0, 1.4)
		Snd.play("drum_slam", global_position, -4.0, 1.2)
	for h: Actor in G.game.ours():
		if h.alive and flat_to(h.global_position).length() < _leap_wide() + h.radius * 0.5 and absf(h.global_position.y - global_position.y) < 1.2:
			_touch(0.5 if not great else 1.0, 6.0 if not great else 9.0, h)


func _touch(hearts: float, knock: float, who: Actor = prey) -> void:
	var d := flat_to(who.global_position)
	who.hurt({"what": "spin" if plan == "spin" else "hop", "amount": hearts, "knock": (d.normalized() if d.length() > 0.1 else dir()) * knock, "lift": 3.0 if hearts >= 1.0 else 0.0, "by": self, "at": global_position})


## From now on it means him.
func taunt(seconds: float) -> void:
	taunted = maxf(taunted, seconds)
	prey = G.hero
	touched = age
	G.hud.number(middle() + Vector3(0, 0.9, 0), "!", Color("ff6a4a"), 1.4, true)
var _cross := 0.0


## Who it goes for next.
func whom() -> Actor:
	if taunted > 0.0 and G.hero.alive:
		return G.hero
	if is_instance_valid(G.game.ward) and age - touched > 4.0 and tame == 0:
		return G.game.ward  # they are after the little one, until somebody hits them
	var best: Actor = G.hero
	var far := flat_to(G.hero.global_position).length() if G.hero.alive else 60.0
	for f: Actor in G.game.pals:
		if f.alive and flat_to(f.global_position).length() + 1.5 < far:
			best = f
			far = flat_to(f.global_position).length() + 1.5
	return best


func may() -> bool:
	return G.game.my_turn(self)


func _spit(mouth: Vector3, aim: Vector3) -> void:
	G.game.drop(mouth, aim * 9.5, 0.34, self)


## A seed in the air. Where it comes down the pink grows, and then it opens.
func _sow(h: Actor, k: int) -> void:
	var spot := h.global_position + Vector3(h.vel.x, 0, h.vel.z) * (0.35 + 0.25 * k)
	if kind == "tatters" and k > 2:  # the rest falls in a ring round itself
		spot = global_position + Vector3.RIGHT.rotated(Vector3.UP, yaw + TAU * k / 6.0) * 4.4
	elif k > 0:
		spot += Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(1.6, 3.0)
	G.game.sow(global_position + Vector3(0, tall, 0), spot, 1.55, 1.15 / G.game.haste)
	Snd.play("spit", global_position, -8.0, 1.5)


func pullable() -> bool:
	return grounded and state not in ["arrive", "leap", "gone"] and kind != "tatters"


func _rest() -> void:
	turn = false
	go("rest")


## Seconds until this one hurts someone standing at p (the check's own player and the film look at this).
func danger(p: Vector3) -> float:
	if state == "wind" and plan == "leap" and Vector2(p.x - to.x, p.z - to.z).length() < _leap_wide() + 0.45:
		return _need() - t + _leap_long()
	if state == "leap" and Vector2(p.x - to.x, p.z - to.z).length() < _leap_wide() + 0.45:
		return _leap_long() - t
	if plan == "spin" and state in ["wind", "spin"]:
		var d := p - global_position
		var along := d.dot(way)
		if along > -1.0 and along < 12.5 and (d - way * along).length() < 1.3 * float(about.size):
			return maxf(_need() - t, 0.0) * (1.0 if state == "wind" else 0.0) + maxf(along - 1.6, 0.0) / 11.5
	return INF


func hurt(blow: Dictionary) -> float:
	if not alive or state == "arrive" and global_position.y > G.world.ground(global_position.x, global_position.z) + 5.0:
		return 0.0
	if state == "shut" and float(blow.amount) < 9000.0:
		squash = maxf(squash, 0.22)
		if age - _said_shut > 1.3:
			_said_shut = age
			G.hud.number(middle() + Vector3(0, 1.6, 0), "SHUT TIGHT", Color("ffe0a0"), 1.0)
			G.hud.say("It has pulled itself shut. The ones that fell out first")
			Snd.play("block_02", global_position, -4.0, 0.7)
		return 0.0
	if tame in [1, 2]:
		hp = max_hp + float(blow.amount)
	elif tame == 3:
		hp = maxf(hp, max_hp * 0.2 + float(blow.amount))
	var by := super(blow)
	_flash = 0.8
	touched = age
	squash = 0.55
	if blow.get("way", Vector3.ZERO) != Vector3.ZERO:
		var way: Vector3 = global_basis.orthonormalized().inverse() * (blow.way as Vector3)
		_tip_v += Vector2(way.x, way.z) * (15.0 if blow.get("heavy", false) else 9.0) * (0.5 if heavy else 1.0)
	if not alive:
		return by
	if kind == "tatters" and not _shed_at.is_empty() and hp < max_hp * float(_shed_at[0]):
		_shed_at.pop_front()
		_shed()
		return by
	var big: bool = blow.get("heavy", false)
	var push: Vector3 = blow.get("knock", Vector3.ZERO)
	shove += push * (0.35 if heavy else 1.0)
	if blow.get("lift", 0.0) > 0.0 and not heavy:
		vel.y = blow.lift
		grounded = false
	var steady: bool = kind == "tatters" and age - _dazed_at < 7.0
	var set_: bool = state == "spin" or kind == "tatters" and state == "wind"  # what a great one has begun it finishes
	if blow.has("daze") and not steady and (not heavy or not set_):
		_dazed_at = age
		_stop()
		wait = blow.daze
		go("dazed")
	elif big and not heavy and state in ["roam", "wind", "rest"]:
		_stop()
		wait = 0.7
		go("dazed")
	elif not heavy and state == "roam":
		wait = maxf(wait, 0.45)
	return by


## Others live in its cloth. When it tires they fall out, and they are cross.
func _shed() -> void:
	G.fx.petals(middle(), Color("c8a070"), 40, 9.0, 1.0)
	G.fx.wave(global_position, 5.0, Color("ffe0a0"), 0.5)
	Snd.play("paper_01", global_position, 2.0, 0.7)
	if state == "leap":
		global_position.y = G.world.ground(global_position.x, global_position.z)
	_stop()
	go("shut")
	_brood.clear()
	for k in 3:
		var a := TAU * k / 3.0 + yaw
		var f: Foe = G.game.add_foe(["hopper", "sower", "hopper"][k], global_position + Vector3(cos(a), 0, sin(a)) * 3.4)
		f.global_position.y = global_position.y + 3.6
		f.home = home
		f.leash = leash
		_brood.append(f)


func _stop() -> void:
	turn = false
	u.spin = 0.0
	pivot.position = Vector3.ZERO
	if is_instance_valid(_mark) and state == "wind":
		G.fx.drop(_mark)
	_mark = null


func died(blow: Dictionary) -> void:
	_blow_away(blow)


func _blow_away(blow: Dictionary) -> void:
	_stop()
	go("gone")
	vel = Vector3(0, 5.0, 0)
	shove = (blow.get("knock", Vector3.ZERO) as Vector3).normalized() * 4.0
	u.wakes_at = 9.0
	G.fx.petals(middle(), u.colour.lightened(0.25), 22 if not heavy else 46, 7.0, 0.6)
	G.fx.ring(middle(), u.colour.lightened(0.3), 0.8, 0.35, 2.0)
	G.world.bloom(global_position, 4.0 if not heavy else 7.0)
	Snd.play("spirit_off", global_position, -4.0, 1.5 if not heavy else 1.1)
	Snd.play("small_bell_0%d" % randi_range(1, 3), global_position, -6.0, 1.4)
	G.game.fell(self)


## Close to the eye he thins out instead of filling the view.
func _thin() -> void:
	var eye_at := G.cam.eye.global_position
	var near := 1.0 - (eye_at.distance_to(middle()) - 0.55 * tall - 0.9) / 1.1
	# between the eye and the hero he thins out as well: nobody fights behind a curtain
	var line := G.hero.middle() - eye_at
	var along := (middle() - eye_at).dot(line.normalized())
	if G.cam.fixed.is_empty() and along > 0.0 and along < line.length() - 0.35:
		var off := (middle() - eye_at - line.normalized() * along).length()
		near = maxf(near, (0.62 * tall - off) / (0.30 * tall))
	_between = lerpf(_between, clampf(near, 0.0, 0.86 if kind != "tatters" else 0.50), 0.25)
	var v := snappedf(_between, 0.05)
	if v == _thinned:
		return
	_thinned = v
	for m: GeometryInstance3D in pivot.find_children("*", "GeometryInstance3D", true, false):
		m.set_instance_shader_parameter("dissolve", v)


func _look(delta: float) -> void:
	if state != "gone":
		_thin()
	squash = lerpf(squash, 0.0, 1.0 - exp(-9.0 * delta))
	if _tip != Vector2.ZERO or _tip_v != Vector2.ZERO:
		var left := delta
		while left > 0.0:
			var d := minf(left, 0.012)
			left -= d
			_tip_v += (-_tip * 330.0 - _tip_v * 15.0) * d
			_tip += _tip_v * d
		if _tip.length() + _tip_v.length() * 0.05 < 0.004:
			_tip = Vector2.ZERO
			_tip_v = Vector2.ZERO
		rock.rotation = Vector3(_tip.y, 0, -_tip.x)
	var s := squash * sin(minf(squash * 9.0, PI * 0.5))
	pivot.scale = Vector3(1.0 + s * 0.45, 1.0 - s * 0.45, 1.0 + s * 0.45)
	if kind in ["spitter", "sower", "tatters"]:
		pivot.rotation.x = lerpf(pivot.rotation.x, -0.95 if state in ["spit", "sow"] else (-0.35 if state == "wind" and plan != "spin" else 0.0), 1.0 - exp(-9.0 * delta))
	u.glow_want = 0.0 if soaked <= 0.0 else 0.42
	u.colour = Color("4fa8ff") if soaked > 0.0 else u.about.cloth
	if soaked > 0.0:
		_drip -= delta
		if _drip <= 0.0:
			_drip = 0.12
			G.fx.spark(global_position + Vector3(randfn(0, 0.35), tall * randf_range(0.3, 0.9), randfn(0, 0.35)), Vector3(0, -0.5, 0), 0.4, 0.07, Color("a8dcff"), Fx.STREAK, 12.0, 0.5)
	u.tick(delta)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	u.every("flash", snappedf(_flash, 0.02))
	var at := u.on_cloth(0.86)
	var a := u.on_cloth(0.78)
	var b := u.on_cloth(0.94)
	var down := (b - a).normalized()
	face_.position = at + Vector3(0, 0, 0.012)
	face_.rotation.x = -atan2(down.z, -down.y)
	face_.visible = u.open < 0.8 and state != "gone"
	var c := u.on_cloth(0.40)
	var d := u.on_cloth(0.60)
	down = (d - c).normalized()
	eye.position = u.on_cloth(0.51) + Vector3(0, 0.02, -0.015)
	eye.rotation.x = -atan2(down.z, -down.y) * 0.8
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.0)
		gaze.position = Vector3(randf_range(-0.03, 0.03), randf_range(-0.015, 0.02), 0)
	var lid := 1.0 if _blink > 0.0 else 0.12
	if state == "dazed":
		lid = 0.45
		gaze.position = Vector3(cos(t * 11.0), sin(t * 11.0), 0) * 0.05
	elif state == "wind":
		lid = 1.18
	eye.scale = Vector3(1.0, lerpf(eye.scale.y, lid, 1.0 - exp(-30.0 * delta)), 1.0)
	var go_ := vel.length() > 0.5 and state == "roam"
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var air := pivot.position.y > 0.05 or state in ["leap", "arrive", "gone"]
		feet[k].rotation.x = lerpf(feet[k].rotation.x, (0.7 * side if air else 0.0) + (0.4 if go_ else 0.0), 1.0 - exp(-16.0 * delta))

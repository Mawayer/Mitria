class_name Boss
extends Actor
## Gorogoro, the thundercloud nobody shares an umbrella with. He drums, and everything he does is on a beat:
## rings to jump, circles to leave, a mallet to throw back with a POP. His second bar is his temper; lose it and he sulks.

const KIDS := [["hopper", "hopper"], ["hopper", "spitter", "hopper"]]
const GOLD := Color(1.0, 0.78, 0.25)

var state := "arrive"
var t := 0.0
var temper := 100.0
var second := false           ## the second half of the fight
var beats := 0
var beat := 0
var rings: Array = []         ## [from, born, speed, far, hearts, hit]
var drum: MeshInstance3D
var mallets: Array = []
var called := 0
var from := Vector3.ZERO
var to := Vector3.ZERO
var last := ""
var turn := false
var _pose := {"Left": [Vector3(-0.6, -0.6, -0.5), Vector3(0.2, 0.0, -1), Vector3(0.2, 0.7, -0.6)], "Right": [Vector3(0.6, -0.6, -0.5), Vector3(-0.2, 0.0, -1), Vector3(-0.2, 0.7, -0.6)]}
var _mark: MeshInstance3D
var _flash := 0.0
var _shake := 0.0
var _hum := 0.0
var _sit := 0.0
var _spark := 0.0
var _hand := "Right"
var _struck := false
var _small: MeshInstance3D


func begin(strength := 1.0) -> void:
	setup("gorogoro", 6.2)
	rig.idle_clip = "walk"
	radius = 1.75
	step_up = 1.2
	heavy = true
	turn_speed = 4.0
	max_hp = 1900.0 * strength
	hp = max_hp
	rig.mat.set_shader_parameter("tint", Color(2.05, 1.95, 1.85))
	rig.mat.set_shader_parameter("cloudy", 1.0)
	drum = MeshInstance3D.new()
	drum.mesh = Clay.kept("drum", _drum)
	drum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum.scale = Vector3.ONE * 0.84
	add_child(drum)
	for k in 2:
		var m := MeshInstance3D.new()
		var c := Clay.new()
		c.tube([Vector3(0, -0.35, 0), Vector3(0, 1.75, 0)], [0.10, 0.075], Color("8a5230"), Color("b87c46"), 8)
		c.ball(Vector3(0, 1.95, 0), Vector3(0.34, 0.38, 0.34), Color("ffe9b8"), Color("e0b070"))
		c.lathe([[0.09, 1.50, Color("c0392b")], [0.12, 1.58, Color("e04a35")], [0.09, 1.66, Color("c0392b")]], 10)
		m.mesh = c.mesh(Clay.prop_mat())
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.top_level = true
		mallets.append(m)
	global_position = Vector3(0, 34, -10)
	grounded = false
	face(G.hero.global_position - global_position, true)


func _drum() -> ArrayMesh:
	var c := Clay.new()
	var red := Color("b8442a")
	var skin := Color("f8ecd2")
	var stud := Color("f2c14e")
	var lay := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	c.lathe([[0.0, -1.32, skin], [0.80, -1.31, skin], [0.88, -1.26, Color("e6cfa4")], [0.90, -1.12, Color("6d2a1a")], [1.10, -0.55, red], [1.17, 0.0, Color("cf5434")], [1.10, 0.55, red], [0.90, 1.12, Color("6d2a1a")], [0.88, 1.26, Color("e6cfa4")], [0.80, 1.31, skin], [0.0, 1.32, skin]], 22, lay)
	for e: float in [-1.15, 1.15]:
		for k in 16:
			var a := TAU * k / 16.0
			c.ball(Vector3(e, cos(a) * 0.93, sin(a) * 0.93), Vector3.ONE * 0.065, stud, Color(0, 0, 0, -1), 6, 4)
	# three commas and a ring in front
	for k in 3:
		var a := TAU * k / 3.0
		var p := []
		for j in 6:
			var r := 0.30 - 0.035 * j
			var b := a + j * 0.42
			p.append(Vector3(cos(b) * r, sin(b) * r, -1.19))
		c.tube(p, [0.10, 0.09, 0.075, 0.055, 0.035, 0.01], stud, stud, 6)
	# the strap round his neck
	c.tube([Vector3(-1.05, 0.45, 0.2), Vector3(-1.45, 1.25, 1.1), Vector3(-1.25, 1.75, 2.0)], [0.11], Color("7a3a24"), Color("7a3a24"), 6)
	c.tube([Vector3(1.05, 0.45, 0.2), Vector3(1.45, 1.25, 1.1), Vector3(1.25, 1.75, 2.0)], [0.11], Color("7a3a24"), Color("7a3a24"), 6)
	return c.mesh(Clay.prop_mat())


func go(s: String) -> void:
	state = s
	t = 0.0
	_struck = false


func pace() -> float:
	return (1.18 if second else 1.0) * G.game.haste


func step(delta: float) -> void:
	t += delta
	var h: Hero = G.hero
	var d := flat_to(h.global_position)
	var dist := d.length()
	vel.x = 0.0
	vel.z = 0.0
	if freeze > 0.0:
		freeze -= delta
	match state:
		"arrive":
			_arms("up", "up")
			if not grounded:
				vel.y -= 46.0 * delta
				global_position.y += vel.y * delta
				var g: float = G.world.ground(global_position.x, global_position.z)
				if global_position.y <= g:
					global_position.y = g
					grounded = true
					vel.y = 0.0
					_thump(7.0)
					G.world.bolt = 1.0
					Snd.play("horn", global_position, 3.0, 0.7)
			elif t > 2.6:
				go("roam")
		"roam":
			face(d)
			_arms("ready", "ready")
			if not h.alive:
				_sway()
			elif dist > 7.0:
				var v := d / dist * 3.4 * pace()
				vel.x = v.x
				vel.z = v.z
			if t > (1.1 if not second else 0.75) / pace() and h.alive:
				_choose(dist)
		"drum":
			face(d)
			var gap := (0.95 if beats <= 3 else 0.66) / pace()
			var k := t / gap
			var other := "Left" if _hand == "Right" else "Right"
			_arm(_hand, "up" if fposmod(k, 1.0) < 0.80 else "hit")
			_arm(other, "ready")
			if fposmod(k, 1.0) > 0.88 and not _struck:
				_struck = true
				_drumbeat()
				_shock(global_position, 13.5 if beats <= 3 else 15.5, 27.0, 0.5)
				beat += 1
			if k >= 1.0:
				t -= gap
				_struck = false
				_hand = other
				if beat >= beats:
					go("rest")
		"leap":
			if t < 0.85 / pace():
				_arms("up", "up")
				rig.lean.x = lerpf(rig.lean.x, 0.30, 0.1)
				face(to - global_position)
				from = global_position
			else:
				var k := clampf((t - 0.85 / pace()) / 0.75, 0.0, 1.0)
				var p := from.lerp(to, k)
				p.y = lerpf(from.y, G.world.ground(to.x, to.z), k) + sin(PI * k) * 8.0
				global_position = p
				_arms("up" if k < 0.8 else "hit", "up" if k < 0.8 else "hit")
				if k >= 1.0:
					rig.lean.x = 0.0
					_thump(5.6)
					if dist < 5.6 + h.radius and h.global_position.y < global_position.y + 1.6:
						_hurt_hero(1.0, 12.0, 5.0)
					_shock(global_position, 13.0, 24.0, 0.5)
					go("rest")
		"storm":
			_arms("up", "up")
			_sway()
			var n := 5 if not second else 8
			if beat < n and t > 0.45 + beat * 0.34 / pace():
				beat += 1
				var spot := h.global_position + Vector3(h.vel.x, 0, h.vel.z) * 0.35
				if beat % 2 == 0:
					spot += Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
				G.game.call_bolt(spot, 2.1, 1.05 / pace())
			if t > 0.45 + n * 0.34 / pace() + 1.0:
				go("rest")
		"swipe":
			var wind := 0.80 / pace()
			if t < wind:
				_arm(_hand, "back")
				if t < wind * 0.6:
					face(d)
			else:
				_arm(_hand, "across")
				if not _struck:
					_struck = true
					G.fx.slash(global_position + Vector3(0, 1.5, 0), yaw, 6.0, GOLD, 2.7, 0.0, 0.30, _hand == "Left", 0.5)
					G.fx.quake(0.35)
					Snd.play("mallet_0%d" % randi_range(1, 2), global_position, 0.0, 0.85)
					if dist < 6.4 + h.radius and dir().angle_to(d) < 1.35 and h.global_position.y < global_position.y + 2.4:
						_hurt_hero(1.0, 13.0, 4.0)
			if state == "swipe" and t > wind + 0.55:
				if second and beat == 0:
					beat = 1
					_hand = "Left" if _hand == "Right" else "Right"
					_begin_swipe()
				else:
					go("rest")
		"call":
			_arms("up" if fposmod(t * 5.0, 1.0) < 0.5 else "hit", "hit" if fposmod(t * 5.0, 1.0) < 0.5 else "up")
			_hum -= delta
			if _hum <= 0.0:
				_hum = 0.2
				_drumbeat(-6.0)
			if t > 1.3:
				for id: String in KIDS[mini(called - 1, 1)]:
					var a := randf() * TAU
					G.game.add_foe(id, Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 15.0))
				go("rest")
		"rest":
			_arms("ready", "ready")
			face(d)
			if t > (1.5 if not second else 1.05) / pace():
				go("roam")
		"sulk":
			_arms("down", "down")
			temper = move_toward(temper, 100.0, delta * 100.0 / 6.5)
			if randf() < delta * 5.0:
				G.fx.spark(rig.at("Head") + dir() * 1.3 + Vector3(randf_range(-0.7, 0.7), 0.2, 0), Vector3(0, 1.0, 0), 0.9, 0.16, Color("9fdcff"), Fx.STREAK, 11.0, 0.3)
			if t > 6.5:
				temper = 100.0
				go("angry")
				G.game.storm_to(1.0)
		"angry":
			_arms("up", "up")
			_shake = 0.6
			if t > 0.7 and not _struck:
				_struck = true
				_drumbeat(3.0)
				_shock(global_position, 14.0, 26.0, 0.5)
				Snd.play("horn", global_position, 1.0, 0.75)
			if t > 1.4:
				go("roam")
		"gone":
			_going(delta)
			return
	if state not in ["arrive", "leap"]:
		G.world.rounds[G.game.boss_round][4] = -60.0  # he does not stand in his own way
		carry(delta)
	_rings(delta)
	pose(delta)
	_look(delta)


# ---------------------------------------------------------------- what he does
func _choose(dist: float) -> void:
	var part := hp / max_hp
	if (called == 0 and part < 0.70) or (called == 1 and part < 0.34):
		called += 1
		go("call")
		return
	var bag := []
	if dist < 7.5:
		bag.append_array(["swipe", "swipe"])
	if dist > 5.0:
		bag.append("leap")
	bag.append_array(["drum", "storm"])
	bag = bag.filter(func(x: String) -> bool: return x != last)
	last = bag.pick_random() if not bag.is_empty() else "drum"
	beat = 0
	match last:
		"swipe":
			_hand = ["Left", "Right"].pick_random()
			_begin_swipe()
		"leap":
			to = G.hero.global_position
			var l := Vector2(to.x, to.z).length()
			if l > 25.0:
				to *= 25.0 / l
			_mark = G.fx.mark(Fx.ROUND, to, 5.6, Fx.DANGER, 0.85 / pace() + 0.75)
			Snd.play("drum_windup", global_position, 0.0, 0.8)
			go("leap")
		"drum":
			beats = 3 if not second else [3, 5].pick_random()
			G.game.call_out("Jump the rings!" if G.game.drums == 0 else "")
			G.game.drums += 1
			go("drum")
		"storm":
			Snd.play("horn", global_position, 0.0, 0.9)
			G.world.bolt = 0.6
			go("storm")


func _begin_swipe() -> void:
	go("swipe")
	_mark = G.fx.mark(Fx.FAN, global_position, 6.4, Fx.DANGER, 0.80 / pace(), 2.7, atan2(-flat_to(G.hero.global_position).x, -flat_to(G.hero.global_position).z))
	face(G.hero.global_position - global_position, true)
	Snd.play("drum_windup", global_position, -3.0, 1.0)


func _drumbeat(db := 0.0) -> void:
	_shake = 0.5
	Snd.play("drum_slam", global_position, db - 2.0, 0.62)
	Snd.play("quake", global_position, db - 5.0, 0.7)
	G.fx.ring(drum.global_position + dir() * 0.4, GOLD, 1.6, 0.3, 2.2)
	G.fx.quake(0.22)


func _thump(r: float) -> void:
	_shake = 1.0
	G.fx.wave(global_position, r, Color(1.0, 0.98, 0.92), 0.4)
	G.fx.crack(global_position, r * 0.8, GOLD)
	G.fx.splash(global_position, 40, 11.0)
	G.fx.dust(global_position, 14, 2.0, Color(0.95, 0.96, 1.0, 0.6), 8.0)
	G.fx.quake(0.8)
	Snd.play("drum_slam", global_position, 3.0, 0.5)


## A ring of thunder rolls out along the ground: be in the air when it passes, or behind the red canopy.
func _shock(at: Vector3, speed: float, far: float, hearts: float) -> void:
	rings.append([at, 0.0, speed, far, hearts, false])
	G.fx.mark(Fx.RIPPLE, at, far, Fx.DANGER, far / speed)


func _rings(delta: float) -> void:
	var h: Hero = G.hero
	for r: Array in rings:
		var was: float = r[1]
		r[1] += r[2] * delta
		var l := Vector2(h.global_position.x - r[0].x, h.global_position.z - r[0].z).length()
		if not r[5] and l > was - 0.3 and l <= r[1]:
			r[5] = true
			if h.global_position.y < G.world.ground(h.global_position.x, h.global_position.z) + 0.55:
				h.hurt({"what": "ring", "amount": r[4], "knock": (h.global_position - r[0]).normalized() * 6.0, "lift": 5.0, "by": null, "at": r[0]})
	rings = rings.filter(func(r: Array) -> bool: return r[1] < r[3])


func _hurt_hero(hearts: float, knock: float, lift: float) -> void:
	G.hero.hurt({"what": state, "amount": hearts, "knock": flat_to(G.hero.global_position).normalized() * knock, "lift": lift, "by": self, "at": global_position})


func danger(p: Vector3) -> float:
	var soon := INF
	for r: Array in rings:
		var l := Vector2(p.x - r[0].x, p.z - r[0].z).length()
		if not r[5] and l > r[1] - 0.2:
			soon = minf(soon, (l - r[1]) / r[2])
	return soon


## Where he must not be stood on, and for how long: [middle, radius, seconds].
func bad_ground() -> Array:
	var out := []
	for s: Array in G.game.strikes:
		out.append([s[0], s[2] + 0.6, s[1] - G.game.clock_all])
	if state == "leap":
		out.append([to, 6.3, 0.85 / pace() + 0.75 - t])
	return out


# ---------------------------------------------------------------- what is done to him
func hurt(blow: Dictionary) -> float:
	if not alive or state == "arrive":
		return 0.0
	var sulking := state == "sulk"
	blow = blow.duplicate()
	if sulking:
		blow.amount *= 1.5
	var done := super(blow)
	_flash = 0.55
	if not alive or sulking:
		return done
	var cost: float = blow.amount * 0.10 + (3.5 if blow.get("heavy", false) else 0.0) + (9.0 if blow.has("daze") else 0.0) + (26.0 if blow.get("popped", false) else 0.0)
	temper -= cost
	if temper <= 0.0:
		_sulk()
	elif blow.get("popped", false) and state == "swipe":
		beat = 1
		go("rest")
		t = -0.6
		_shake = 1.0
	if not second and hp < max_hp * 0.5:
		second = true
		G.game.storm_to(1.0)
		G.banner.emit("He is really cross now", "Faster beats, more lightning", GOLD)
	return done


func pullable() -> bool:
	return false


func _sulk() -> void:
	temper = 0.0
	if is_instance_valid(_mark):
		G.fx.drop(_mark)
	rings.clear()
	G.game.strikes.clear()
	if state == "leap":
		global_position.y = G.world.ground(global_position.x, global_position.z)
	go("sulk")
	_thump(3.0)
	G.game.storm_to(0.25)
	G.world.bloom(global_position, 9.0)
	G.banner.emit("He is sulking!", "Now: everything you have", Color("8fd8ff"))
	Snd.play("guard_break", global_position, 3.0, 0.8)


func died(_blow: Dictionary) -> void:
	go("gone")
	rings.clear()
	G.game.strikes.clear()
	G.game.bend(0.25, 0.9)
	G.fx.quake(0.9)
	G.fx.star(middle(), Color("fff0b8"), 7.0, 0.35)
	for k in 7:
		G.fx.ring(middle(), Color.from_hsv(k / 7.0, 0.55, 1.0), 1.5 + k * 0.5, 0.7 + k * 0.08, 3.5)
	G.fx.petals(middle(), Color.WHITE, 70, 13.0, 2.0, 2.4)
	Snd.play("spirit_off", global_position, 2.0, 0.7)
	G.game.boss_fell()


## All that thunder was one small cloud that wanted to be asked in.
func _going(delta: float) -> void:
	var k := smoothstep(0.0, 1.5, t)
	if _small == null:
		_small = MeshInstance3D.new()
		_small.mesh = little_cloud()
		_small.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_small)
	rig.scale = Vector3.ONE * maxf(1.0 - k, 0.01)
	rig.position.y = k * 1.6
	rig.every("flash", k)
	rig.visible = k < 0.96
	drum.visible = k < 0.4
	for m: MeshInstance3D in mallets:
		m.visible = k < 0.2
	_small.scale = Vector3.ONE * (0.01 + smoothstep(0.55, 1.0, k) * (1.0 + 0.05 * sin(age * 3.0)))
	_small.position = Vector3(0, 1.6 + 0.18 * sin(age * 1.8), 0)
	if t > 2.0:
		# it follows him about
		var goal: Vector3 = G.hero.global_position + G.hero.global_basis.x * 1.3 + G.hero.global_basis.z * 0.8 + Vector3(0, 0.3, 0)
		global_position = global_position.lerp(goal, 1.0 - exp(-1.8 * delta))
		face(G.hero.global_position + G.hero.dir() * 3.0 - global_position)
	age += delta
	yaw = lerp_angle(yaw, face_yaw, 1.0 - exp(-4.0 * delta))
	rotation.y = yaw
	if state == "gone" and t < 1.6:
		rig.tick(delta)
		_look(delta)
		rig.every("flash", k)


static func little_cloud() -> ArrayMesh:
	var c := Clay.new()
	for p: Array in [[Vector3(0, 0, 0), 0.34], [Vector3(-0.30, -0.06, 0), 0.24], [Vector3(0.30, -0.06, 0), 0.24], [Vector3(-0.13, 0.21, 0.02), 0.22], [Vector3(0.16, 0.18, 0.03), 0.20], [Vector3(0, -0.05, 0.16), 0.26]]:
		c.ball(p[0], Vector3.ONE * p[1], Color("ffffff"), Color("cfe0ff"), 14, 9)
	for s: float in [-0.12, 0.12]:
		c.ball(Vector3(s, 0.05, -0.325), Vector3(0.034, 0.050, 0.02), Color("2a2338"))
		c.ball(Vector3(s * 1.7, -0.045, -0.292), Vector3(0.045, 0.026, 0.02), Color("ffb3c4"))
	c.tube([Vector3(-0.05, -0.03, -0.342), Vector3(0, -0.055, -0.345), Vector3(0.05, -0.03, -0.342)], [0.011], Color("2a2338"), Color("2a2338"), 5)
	return c.mesh(Clay.prop_mat())


# ---------------------------------------------------------------- how he looks
func _arms(l: String, r: String) -> void:
	_arm("Left", l)
	_arm("Right", r)


func _arm(side: String, how: String) -> void:
	var s := -1.0 if side == "Left" else 1.0
	var want: Array
	match how:
		"up": want = [Vector3(0.85 * s, 0.55, -0.15), Vector3(0.10 * s, 1.0, -0.10), Vector3(-0.10 * s, 0.9, -0.45)]
		"hit": want = [Vector3(0.85 * s, -0.45, -0.45), Vector3(0.05 * s, -0.45, -0.95), Vector3(-0.95 * s, -0.10, -0.25)]
		"back": want = [Vector3(1.0 * s, 0.10, 0.35), Vector3(0.75 * s, 0.35, 0.45), Vector3(0.9 * s, 0.6, 0.3)]
		"across": want = [Vector3(0.10 * s, -0.25, -1.0), Vector3(-0.75 * s, -0.25, -0.75), Vector3(-0.9 * s, -0.35, -0.5)]
		"down": want = [Vector3(0.55 * s, -0.85, -0.10), Vector3(0.20 * s, -0.9, -0.30), Vector3(0.55 * s, -0.75, -0.35)]
		_: want = [Vector3(0.80 * s, -0.45, -0.35), Vector3(0.12 * s, 0.10, -1.0), Vector3(0.30 * s, 0.95, -0.30)]
	_want[side] = [want, 26.0 if how in ["hit", "across"] else 9.0]
var _want := {}


func _sway() -> void:
	rig.lean.y = sin(age * 5.0) * 0.06


func _look(delta: float) -> void:
	_flash = maxf(_flash - delta * 5.0, 0.0)
	_shake = maxf(_shake - delta * 2.4, 0.0)
	rig.every("flash", snappedf(_flash * 0.5, 0.02))
	if state != "gone":
		var pulse := 0.10 + 0.10 * sin(age * 9.0) * float(second) + _shake * 0.25
		rig.glow(Color("ffd36a") if soaked <= 0.0 else Color("5fb0ff"), snappedf(0.35 if soaked > 0.0 else (pulse if second else _shake * 0.3), 0.02))
	if state == "roam" and Vector2(vel.x, vel.z).length() > 0.5:
		rig.play("walk", 1.25, 0.2)
	elif state not in ["gone"]:
		rig.play("walk", 0.0, 0.25, 0.0 if rig.current == "stand" else -1.0)
	rig.position.x = sin(age * 60.0) * _shake * 0.07
	_sit = move_toward(_sit, 1.0 if state == "sulk" else 0.0, delta * 3.0)
	var sit := smoothstep(0.0, 1.0, _sit)
	rig.position.y = -sit * 1.05 * tall / 6.2 + sin(age * 2.4) * 0.04
	for side: String in _want:
		var p: Array = _pose[side]
		var w: Array = _want[side]
		for i in 3:
			p[i] = (p[i] as Vector3).lerp(w[0][i], 1.0 - exp(-float(w[1]) * pace() * delta))
		rig.reach(side, p[0], p[1])
	if sit > 0.01:
		for s: float in [-1.0, 1.0]:
			var side := "Left" if s < 0.0 else "Right"
			rig.point(side + "UpLeg", side + "Leg", Vector3(0.35 * s, -0.10, -1.0), sit)
			rig.point(side + "Leg", side + "Foot", Vector3(0.10 * s, -0.25, -1.0), sit)
		rig.twist("Head", Quaternion(Vector3.RIGHT, -0.30 * sit))
	var spine: Vector3 = rig.at("Spine")
	var local := global_transform.affine_inverse() * spine
	drum.position = Vector3(local.x * 0.6, local.y - 1.05 * tall / 6.2, local.z - 1.95 * tall / 6.2)
	drum.rotation = Vector3(-0.12 - rig.lean.x, 0.10 * sin(age * 1.3), 0.03 * sin(age * 2.0) + _shake * 0.08 * sin(age * 50.0))
	for k in 2:
		var side := "Left" if k == 0 else "Right"
		var hand := rig.at(side + "Hand")
		var fore := (global_basis * (_pose[side][1] as Vector3)).normalized()
		var along := global_basis * (_pose[side][2] as Vector3)
		mallets[k].global_transform = Umbrella.pointing(hand + fore * 0.30, along, 1.0)
	# he crackles
	_spark -= delta
	if _spark <= 0.0 and state not in ["sulk", "gone"]:
		_spark = randf_range(0.10, 0.5) * (0.5 if second else 1.0)
		var a := randf() * TAU
		var p := global_position + Vector3(cos(a) * 1.7, tall * randf_range(0.45, 0.95), sin(a) * 1.7)
		G.game.lightning(p, p + Vector3(randf_range(-1, 1), randf_range(-1, 1.2), randf_range(-1, 1)), 0.10)
	G.world.rounds[G.game.boss_round] = [global_position.x, global_position.z, 1.2 if alive and grounded and state != "leap" else 0.0, -50.0, global_position.y + 4.0 if alive else -60.0]

class_name Friend
extends Foe
## A spirit that changed sides: leaf green, a flower on its head. It fights like the others, only for her, and as long
## as its light burns. A blow costs it light; her healing gives it back.

var light := 12.0             ## seconds left
var most := 12.0
var giant := 0.0
var _size := 1.0
var _bud: MeshInstance3D
var _ring := 0.0


static func call_up(what: String, at: Vector3, seconds: float) -> Friend:
	var f := Friend.new()
	f.kind = what
	f.about = Foe.KINDS[what].duplicate()
	f.about.look = "pal"
	f.about.iris = Color("2f9a4e")
	f.about.foot = Color("7a4a2c")
	f.ink = Hero.LEAF
	f.light = seconds
	f.most = seconds
	f.prey = G.hero
	G.game.add_child(f)
	f._build()
	f.max_hp = 1.0
	f.hp = 1.0
	at.y = maxf(G.world.ground(at.x, at.z), at.y if at.y > -20.0 else 0.0)
	f.global_position = at
	f.grounded = false
	f.vel.y = 6.0
	f.wait = 0.2
	f.go("roam")
	f.face(G.hero.dir(), true)
	f._bud = MeshInstance3D.new()
	f._bud.mesh = Clay.kept("palbud", Friend._flower)
	f._bud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.u.add_child(f._bud)
	f._bud.position = Vector3(0, float(Umbrella.KINDS.pal.top) + 0.04, 0)
	G.fx.petals(f.middle(), Color("ffc4d0"), 22, 6.0, 0.4)
	G.fx.flower(at, 2.0, Hero.LEAF, 0.9)
	G.world.bloom(at, 4.0)
	return f


static func _flower() -> ArrayMesh:
	var c := Clay.new()
	for k in 6:
		var a := TAU * k / 6.0
		c.ball(Vector3(cos(a) * 0.13, 0.05, sin(a) * 0.13), Vector3(0.10, 0.035, 0.10), Color("fff2f6"), Color("ff9db8"), 9, 6)
	c.ball(Vector3(0, 0.08, 0), Vector3(0.075, 0.055, 0.075), Color("ffd45a"), Color("f0a030"), 9, 6)
	c.tube([Vector3(0, -0.10, 0), Vector3(0, 0.05, 0)], [0.022], Color("58a85a"), Color("6cc06a"), 6)
	return c.mesh(Clay.prop_mat())


func whom() -> Actor:
	var best: Actor = null
	var least := 24.0
	for m: Actor in G.game.foes:
		if m is Foe and (m as Foe).idle:
			continue  # a pack that means no harm is left in peace: she would have the whole meadow on her
		if m.alive and m.get("state") != "arrive":
			var l := flat_to(m.global_position).length() + G.hero.flat_to(m.global_position).length() * 0.35
			if l < least:
				least = l
				best = m
	return best if best else G.hero


func may() -> bool:
	return prey != G.hero


func step(delta: float) -> void:
	if not alive:
		super(delta)
		return
	light -= delta
	giant = maxf(giant - delta, 0.0)
	if light <= 0.0:
		_off()
		return
	if is_instance_valid(prey) and prey is Hero and state == "roam":
		wait = 0.4
	super(delta)
	_size = lerpf(_size, 1.75 if giant > 0.0 else 1.0, 1.0 - exp(-6.0 * delta))
	rock.scale = Vector3.ONE * _size
	# what is left of its light: a ring that goes out bit by bit, and blinks at the end
	_ring -= delta
	if _ring <= 0.0:
		_ring = 0.5 if light > 3.0 else 0.25
		G.fx.spark(global_position + Vector3(randfn(0, 0.4), 0.3, randfn(0, 0.4)), Vector3(0, 1.4, 0), 0.8, 0.09, Hero.LEAF.lerp(Color.WHITE, 0.4), Fx.STAR, -0.4, 0.8)
	_bud.scale = Vector3.ONE * (1.0 if light > 3.0 or fmod(light, 0.4) > 0.2 else 0.6)


func power() -> float:
	return (1.7 if giant > 0.0 else 1.0)


func _hit(m: Actor, strength: float, knock: float, heavy_ := false) -> void:
	G.hero.strike_one(m, strength * power(), {"from": global_position, "knock": knock, "heavy": heavy_, "col": Hero.LEAF, "friend": self})


func _land_on() -> void:
	var wide := 1.75 * _size
	G.fx.wave(global_position, wide * 1.1, Hero.LEAF, 0.35)
	G.fx.petals(global_position + Vector3(0, 0.3, 0), Color("ffc4d0"), 8, 4.0)
	Snd.play("footstep_01", global_position, 0.0, 0.8)
	for m: Actor in G.game.foes.duplicate():
		if m.alive and flat_to(m.global_position).length() < wide + m.radius:
			_hit(m, 1.3, 3.0, true)


func _touch(_hearts: float, _knock: float, _who: Actor = null) -> void:
	for m: Actor in G.game.foes.duplicate():
		if m.alive and flat_to(m.global_position).length() < 1.9 * _size + m.radius:
			_hit(m, 1.5, 6.0, true)


func _spit(mouth: Vector3, aim: Vector3) -> void:
	if G.hero.job is ShrineMaiden:
		(G.hero.job as ShrineMaiden).light_from(mouth, aim, prey, 0.55 * power(), self)


## What it sows comes up under them, and in leaf green.
func _sow(h: Actor, k: int) -> void:
	_spit(global_position + Vector3(0, tall, 0), (h.middle() - global_position - Vector3(0, tall, 0)).normalized().rotated(Vector3.UP, (k - 1) * 0.22))


## A blow it takes puts out some of its light.
func hurt(blow: Dictionary) -> float:
	if not alive or untouchable > 0.0:
		return 0.0
	untouchable = 0.4
	light -= 3.5 * float(blow.get("amount", 0.5))
	squash = 0.6
	_flash = 0.8
	shove += (blow.get("knock", Vector3.ZERO) as Vector3) * 0.7
	G.fx.petals(middle(), Hero.LEAF, 8, 4.0)
	return 0.1


func give_light(seconds: float) -> void:
	light = minf(light + seconds, most)


func _off() -> void:
	alive = false
	_stop()
	go("gone")
	vel = Vector3(0, 4.0, 0)
	u.wakes_at = 9.0
	G.fx.petals(middle(), Color("ffd0dc"), 26, 5.0, 0.5, 1.4)
	G.fx.ring(middle(), Hero.LEAF, 0.7, 0.35, 1.8)
	Snd.play("small_bell_0%d" % randi_range(1, 3), global_position, -8.0, 1.1)
	G.game.pals.erase(self)
	G.game.leaving.append(self)


func _blow_away(_blow: Dictionary) -> void:
	if state != "gone":
		_off()


func _look(delta: float) -> void:
	super(delta)
	if soaked <= 0.0:
		u.glow_want = 0.35 + 0.25 * clampf(light / 4.0, 0.0, 1.0)

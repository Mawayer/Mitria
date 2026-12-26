class_name ShrineMaiden
extends Job
## A long lantern staff. Her lights find their way by themselves, and every third spirit she brings down comes over to her:
## it fights beside her while its light burns, and what mends her gives it light. She cannot block: she mends.

const RANGE := 12.0
const BLOOM := Color("bdf09a")  ## what flowers for her on the ground. Not pink: pink there is where it is about to hurt
const PETAL := Color("f2ffd8")
const BLESS := Color("dbe67e")  ## Sacred Edge: green of a friend and gold of the light
const COMES := 3              ## of so many she brings down, one comes along
const TOUCH_FAR := 16.0       ## how far Mending Touch reaches
const FALL_FAR := 14.0        ## and Sunfall Pillar
const FALL_IN := 0.55         ## seconds from the sign on the ground to the light

var lights: Array = []        ## in the air: {at, v, whom, strength, great, node, t, by}
var cloud := {}               ## the small cloud: {at, left, long, node, r, hit, mend, level}
var ground: Array = []        ## where a pillar came down and it still burns: {at, r, left, next}
var downs := 0                ## how many she has brought down since the last one came along
var _drifted := -9.0
var _look := 0.0
var _ally: Actor              ## the friend she looks at, for the HUD and for Mending Touch


func begin() -> void:
	waits = {"e": 11.0, "r": 10.0, "c": 20.0, "shift": 2.8, "rmb": 7.0}
	floats = true
	lands_wide = 0.85
	gives = 1.1


func clean() -> void:
	super()
	downs = 0
	ground.clear()
	_ally = null
	for l: Dictionary in lights:
		G.fx.drop(l.node)
	lights.clear()
	if not cloud.is_empty():
		(cloud.node as Node).queue_free()
		cloud = {}


func busy() -> bool:
	return super() or not lights.is_empty()


func most_dashes() -> int:
	return 2 if h.lv("shift") >= 2 else 1


func most_friends() -> int:
	return 2 if h.lv("q") < 4 else 3


func burns() -> float:
	return 14.0


func wait(k: String) -> float:
	return 17.0 if k == "c" and h.lv("c") >= 4 else float(waits[k])


func pips() -> Array:
	return [downs, COMES, Hero.LEAF]


func lasts(k: String) -> float:
	match k:
		"e": return 0.0 if cloud.is_empty() else clampf(cloud.left / cloud.long, 0.0, 1.0)
		"c": return clampf(h.edge / _edge_long(), 0.0, 1.0)
	return 0.0


## Hearts for her, light for them.
func soothe(hearts: float, seconds: float) -> void:
	h.mend(hearts)
	for f: Friend in G.game.pals:
		f.give_light(seconds)
	if is_instance_valid(G.game.ward) and h.flat_to(G.game.ward.global_position).length() < 9.0:
		G.game.ward.give_light(minf(seconds, 3.0))


# ---------------------------------------------------------------- the lights
func strike() -> void:
	var n := h.chain % 4
	var m: Dictionary = Moves.R["m_%d" % (n + 1)]
	var great := n == 3
	h.face(h.aim, true)
	var go := func() -> void:
		var from := h.right.tip()
		var way := (h.target.middle() - from).normalized() if is_instance_valid(h.target) and h.target != null and h.target.alive else h.aim
		var bend: Vector3 = way.cross(Vector3.UP).normalized() * [0.35, -0.35, 0.0, 0.0][n] + Vector3(0, [0.10, 0.10, 0.45, 0.25][n], 0)
		light_from(from, (way + bend).normalized(), h.target, 1.0 if not great else 1.9, null, great)
		G.fx.star(from, Hero.LIGHT, 1.0 if not great else 2.0, 0.14)
		snd("light_0%d" % randi_range(1, 3), -5.0, [1.0, 1.12, 1.26, 0.84][n])
	# it gathers on the lantern first
	var bud: MeshInstance3D = G.fx.orb(h.right.tip(), 0.05, Hero.LIGHT, m.hit * Fx.PACE)
	var gather := func(_d: float) -> void:
		if h.act.t < m.hit - 0.01:
			bud.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.06, 0.30 if not great else 0.46, h.act.t / m.hit)), h.right.tip())
	h.start("strike", m.len, {"pose": str(n + 1), "free": m.free, "tick": gather, "events": [[m.hit, go]], "move": 0.62, "legs": h.want.length() > 0.3 and not great, "jumps": true})
	h.chain += 1
	h.chain_until = h.age + m.len + 0.9


## A light that finds its way.
func light_from(at: Vector3, way: Vector3, whom: Actor, strength: float, by: Friend = null, great := false) -> void:
	lights.append({"at": at, "v": way * (12.5 if not great else 12.0), "whom": whom, "strength": strength, "great": great, "t": 0.0, "by": by, "node": G.fx.orb(at, 0.32 if not great else 0.48, Hero.LIGHT if by == null else Hero.LEAF)})


func _fly(l: Dictionary, delta: float) -> void:
	l.t += delta
	var whom: Variant = l.whom
	if not is_instance_valid(whom) or whom == null or not whom.alive:
		var around := near(l.at, 6.0)
		l.whom = around[0] if not around.is_empty() else null
		whom = l.whom
	var v: Vector3 = l.v
	if whom != null:
		var to: Vector3 = (whom.middle() - (l.at as Vector3)).normalized() * v.length()
		v = v.lerp(to, 1.0 - exp(-(5.0 + 16.0 * float(l.t)) * delta))
		v = v.normalized() * minf(v.length() + 16.0 * delta, 26.0)
	l.v = v
	l.at += v * delta
	(l.node as Node3D).global_position = l.at
	G.fx.spark(l.at, -v * 0.06 + Vector3(randfn(0, 0.5), randfn(0, 0.5), randfn(0, 0.5)), randf_range(0.25, 0.5), 0.10 if not l.great else 0.16, Hero.LIGHT if l.by == null else Hero.LEAF, Fx.STAR if randf() < 0.6 else Fx.PETAL, 0.0, 1.0)
	if G.fx.clock - float(l.get("last", 0.0)) > 0.03:
		G.fx.gash(l.at - v.normalized() * 0.30, v.normalized() * 0.42, Hero.LIGHT if l.by == null else Hero.LEAF, 0.09 if not l.great else 0.15, 0.12)
		l["last"] = G.fx.clock
	var over := false
	for m: Actor in near(l.at, 0.35):
		if absf(m.middle().y - l.at.y) < m.tall * 0.75:
			_meets(l, m)
			over = true
			break
	if over or l.t > 1.15 or l.at.y < G.world.floor_at(l.at.x, l.at.y + 0.5, l.at.z, 0.5).x:
		if not over:
			G.fx.star(l.at, Hero.LIGHT, 0.7)
			if l.great:
				_flowers(l.at, l.strength)
		if l.by == null:
			h.glyph.fell(l.at)
		G.fx.drop(l.node)
		l.t = 99.0


func _meets(l: Dictionary, m: Actor) -> void:
	if l.great:
		_flowers(m.global_position, l.strength)
		return
	h.strike_one(m, l.strength, {"from": l.at - l.v * 0.1, "knock": 1.4, "col": Hero.LIGHT if l.by == null else Hero.LEAF, "way": (l.v as Vector3).normalized(), "soft": true, "friend": l.by})
	G.fx.ring(l.at, Hero.LIGHT if l.by == null else Hero.LEAF, 0.35, 0.24, 1.8)
	G.fx.petals(l.at, Color("fff2c4"), 5, 4.0, 0.2, 0.7)


## The fourth light: it flowers where it falls.
func _flowers(at: Vector3, strength: float) -> void:
	at.y = G.world.floor_at(at.x, at.y + 0.5, at.z, 1.0).x
	h.count("combo")
	G.fx.flower(at, 2.6, BLOOM, 0.95)
	G.fx.petals(at + Vector3(0, 0.5, 0), PETAL, 20, 7.0, 0.5, 1.0)
	G.world.bloom(at, 3.4)
	snd("bloom_01", -3.0, randf_range(0.95, 1.08), at)
	if h.sweep(2.3, 360.0, strength, {"at": at, "heavy": true, "knock": 2.0, "col": Color("ffb0c4"), "stop": 0.06}) > 0:
		soothe(0.25, 1.5)


## A blow from the air and no more than that: it mends nobody.
func dived(r: float, fell_: float) -> void:
	G.fx.flower(h.global_position, r * 1.15, BLOOM, 1.1)
	G.fx.petals(h.middle(), PETAL, 30, 9.0, 0.8)
	snd("bloom_02", -1.0)
	h.sweep(r, 360.0, 1.2 + fell_ * 0.08, {"heavy": true, "lift": 4.0, "knock": 3.0, "col": Color("ffb0c4"), "stop": 0.08})


# ---------------------------------------------------------------- the skills
func use(k: String) -> void:
	match k:
		"q": _sunrise()
		"e": _warm_rain()
		"r": _sunfall()
		"c": _sacred_edge()
		"rmb": _mending_touch()


# ---------------------------------------------------------------- right button: a hand held out
## The friend she looks at: whoever of hers stands nearest to the middle of her view, a little leeway round it. Null: nobody.
func looked_at() -> Actor:
	var from: Vector3 = G.cam.eye.global_position
	var look: Vector3 = -G.cam.eye.global_basis.z
	if not h.auto.is_empty() and h.auto.has("aim"):
		from = h.middle()
		look = (h.auto.aim as Vector3).normalized()
	var best: Actor = null
	var least := 1.0
	for m: Actor in G.game.pals + ([G.game.ward] if is_instance_valid(G.game.ward) else []):
		if not is_instance_valid(m) or not m.alive or h.flat_to(m.global_position).length() > TOUCH_FAR:
			continue
		var to := m.middle() - from
		if to.length() < 0.5:
			continue
		var off := look.angle_to(to) / (deg_to_rad(5.0) + atan2(m.radius + 0.55, to.length()))
		if off < least:
			least = off
			best = m
	return best


func _mending_touch() -> void:
	var who := looked_at()
	h.face(h.flat_to(who.global_position) if who != null else h.aim, true)
	var give := func() -> void:
		var hand := h.rig.at("LeftHand")
		h.count("touched")
		if who == null or not is_instance_valid(who) or not who.alive:
			h.mend(1.0)
			_mended(h.global_position, h.middle(), 1.5)
			return
		G.fx.gash(hand.lerp(who.middle(), 0.5), (who.middle() - hand) * 0.5, Hero.LEAF, 0.15, 0.32)
		for i in 10:
			G.fx.spark(hand.lerp(who.middle(), i / 9.0) + Vector3(0, 0.5 * sin(PI * i / 9.0), 0), Vector3(randfn(0, 0.3), 0.5, randfn(0, 0.3)), 0.4 + 0.03 * i, 0.13, Hero.LEAF if i % 2 else Hero.LIGHT, Fx.STAR if i % 3 else Fx.PETAL, 0.0, 1.0, 6.0, 0.02 * i)
		if who is Ward:
			(who as Ward).give_light(7.0)  # a heart and a half
		elif who is Friend:
			(who as Friend).give_light(8.0)
		_mended(who.global_position, who.middle(), 1.0 + who.radius)
	var m: Dictionary = Moves.R.m_touch
	h.start("touch", m.len, {"free": m.free, "events": [[m.hit, give]], "move": 0.7, "legs": h.want.length() > 0.3, "jumps": true})
	h.chain_until = maxf(h.chain_until, h.age + 1.2)
	snd("light_02", -5.0, 1.2)


func _mended(foot: Vector3, middle: Vector3, r: float) -> void:
	G.fx.flower(foot, r * 1.25, Hero.LEAF, 0.9)
	G.fx.ring(middle, Hero.LEAF, 0.8, 0.36, 2.0)
	for i in 12:
		var a := TAU * i / 12.0
		G.fx.spark(foot + Vector3(cos(a), 0.1, sin(a)) * r * 0.7, Vector3(0, randf_range(1.6, 3.0), 0), randf_range(0.5, 0.8), 0.10, Hero.LEAF if i % 2 else Hero.LIGHT, Fx.STAR, -0.4, 1.0)
	snd("mend", -3.0, 1.15, foot)


# ---------------------------------------------------------------- C: Sacred Edge
func _edge_long() -> float:
	return [8.0, 8.0, 10.0, 10.0, 12.0][h.lv("c")]


## Everybody near her strikes 15% harder for a while (Hero.EDGE): her friends, she herself, and later whoever plays with her.
func _sacred_edge() -> void:
	var far := 12.0 if h.lv("c") < 3 else 18.0
	var long := _edge_long()
	var bless := func() -> void:
		h.count("edged")
		G.fx.wave(h.global_position, far * 0.7, BLESS, 0.7)
		G.fx.canopy(h.global_position, 3.0, BLESS, 1.1)
		for m: Actor in [h] + G.game.pals:
			if m.alive and h.flat_to(m.global_position).length() < far:
				m.edge = long
				G.fx.star(m.middle() + Vector3(0, m.tall * 0.7, 0), Hero.LIGHT, 1.8, 0.24)
		snd("chime", -1.0, 1.35)
		snd("awaken", -5.0, 1.25)
	var m: Dictionary = Moves.R.m_edge
	h.start("edge", m.len, {"free": m.free, "events": [[m.hit, bless]], "move": 0.45})
	snd("light_01", -4.0, 0.9)


## Who has the edge shows it: two little swords of light go round it, points up, as long as it lasts.
func _show_edge(delta: float) -> void:
	var n := 0
	for m: Actor in [h] + G.game.pals:
		if not is_instance_valid(m) or not m.alive or m.edge <= 0.0 or n >= 8:
			continue
		for i in 2:
			if n >= _swords.size():
				var new_ := Umbrella.make("edge")
				h.add_child(new_)
				new_.top_level = true
				_swords.append(new_)
			var u: Umbrella = _swords[n]
			n += 1
			var k := minf(clampf((_edge_long() - m.edge) / 0.25, 0.0, 1.0), clampf(m.edge / 0.3, 0.0, 1.0))
			u.visible = k > 0.02
			var a := h.age * 2.6 + PI * i
			var o := Vector3(cos(a), 0, sin(a)) * (0.66 + m.radius) * lerpf(2.0, 1.0, k)
			var size := 0.98 * k + 0.01
			u.global_transform = Umbrella.pointing(m.middle() + o + Vector3(0, 0.30 + 0.08 * sin(h.age * 3.0 + i) - 0.45 * size, 0), Vector3(o.x * 0.10, 1.0, o.z * 0.10), size, a)
			u.colour = BLESS
			u.glow_want = 0.85
			u.tick(delta)
	for i in range(n, _swords.size()):
		(_swords[i] as Umbrella).visible = false
var _swords: Array = []


# ---------------------------------------------------------------- R: Sunfall Pillar
## A sign on the ground, a breath, and the light comes down on it. It only hurts: whoever wants mending has the right button.
func _sunfall() -> void:
	var l := h.lv("r")
	var who := sighted(FALL_FAR)
	h.face(h.flat_to(who.global_position) if who != null else h.aim, true)
	var r := 3.4 if l < 2 else 4.4
	var call_ := func() -> void:
		var spot := h.global_position + h.dir() * 7.5
		if is_instance_valid(who) and who.alive:
			spot = who.global_position
		_falls_at(spot, r, 5.5, l >= 3)
		if l >= 4:
			var others := near(spot, 9.0).filter(func(o: Actor) -> bool: return o != who and o.global_position.distance_to(spot) > r * 0.8)
			for i in 2:
				var next: Vector3 = others[i].global_position if i < others.size() else spot + h.dir().rotated(Vector3.UP, (1.0 if i == 0 else -1.0) * 1.9) * r * 1.35
				later(0.24 * (i + 1), _falls_at.bind(next, r * 0.8, 3.4, true))
	var m: Dictionary = Moves.R.m_fall
	h.start("fall", m.len, {"free": m.free, "events": [[m.hit, call_]], "move": 0.35})
	snd("light_03", -3.0, 0.75)


func _falls_at(spot: Vector3, r: float, strength: float, burns_on: bool) -> void:
	spot.y = G.world.floor_at(spot.x, spot.y + 0.6, spot.z, 1.5).x
	if spot.y < -5.0:
		return
	G.fx.mark(Fx.SIGN, spot, r, Color("ffe2c4"), (FALL_IN + 0.05) * Fx.PACE)  # white gold: yellow is thunder
	G.fx.beam(spot, r * 0.14, 30.0, Color("fff0d8"), FALL_IN * Fx.PACE, 0.9, 3)
	for i in 14:  # light is drawn up to where it will come from
		var a := TAU * i / 14.0
		G.fx.spark(spot + Vector3(cos(a), 0.1, sin(a)) * r, Vector3(-cos(a) * r * 1.2, randf_range(4.0, 7.0), -sin(a) * r * 1.2), FALL_IN, 0.11, Hero.WARM, Fx.STREAK, -4.0, 0.6)
	snd("draw_in", -5.0, 1.6, spot)
	later(FALL_IN, _crash.bind(spot, r, strength, burns_on))


func _crash(spot: Vector3, r: float, strength: float, burns_on: bool) -> void:
	h.count("pillar")
	G.fx.beam(spot, r * 0.92, 34.0, Hero.WARM, 0.75, 0.62, 2)
	G.fx.beam(spot, r * 0.34, 34.0, Color("fff6dc"), 0.55, 0.95, 2)
	G.fx.wave(spot, r * 1.35, Hero.LIGHT, 0.5)
	G.fx.star(spot + Vector3(0, 1.0, 0), Color("fff0c4"), 2.2, 0.14)
	G.fx.burst(spot + Vector3(0, 0.3, 0), Hero.WARM, 30, 15.0, 0.18, 0.5, 0.9)
	G.fx.dust(spot, 12, r * 0.6, Color(1.0, 0.95, 0.82, 0.55), 6.0)
	G.fx.quake(0.5)
	G.world.bloom(spot, r + 1.0)
	h.sweep(r, 360.0, strength, {"at": spot, "heavy": true, "knock": 1.5, "lift": 5.0, "col": Hero.WARM, "stop": 0.10})
	snd("bloom_02", 1.0, 0.75, spot)
	snd("quake", -3.0, 1.15, spot)
	if burns_on:
		ground.append({"at": spot, "r": r * 0.9, "left": 3.0, "next": 0.3})
		G.fx.mark(Fx.SHELTER, spot, r * 0.9, Hero.WARM, 3.0)


func _burn(g: Dictionary, delta: float) -> void:
	g.left -= delta
	g.next -= delta
	if randf() < delta * 26.0:
		var a := randf() * TAU
		G.fx.spark(g.at + Vector3(cos(a), 0.1, sin(a)) * sqrt(randf()) * float(g.r), Vector3(0, randf_range(1.4, 3.0), 0), 0.6, 0.12, Hero.WARM if randf() < 0.6 else Hero.SUN, Fx.STAR, -0.5, 1.0)
	if g.next <= 0.0:
		g.next = 0.5
		h.sweep(g.r, 360.0, 0.45, {"at": g.at, "col": Hero.WARM, "stop": 0.0})


## Q: the staff goes into the ground, and the sun comes up out of it.
func _sunrise() -> void:
	var l := h.lv("q")
	h.untouchable = 1.5
	G.cam.kick = 0.8
	var open := func() -> void:
		var at := h.global_position
		var r := 7.5
		G.game.sunshine = 3.5
		G.fx.flower(at, r * 1.12, Color("ffb648"), 1.7)
		G.fx.beam(at, 1.6, 26.0, Hero.WARM, 1.0, 1.0)
		G.fx.wave(at, r * 1.2, Hero.LIGHT, 0.7)
		G.fx.petals(h.middle(), Color("ffe0a8"), 60, 13.0, 1.4, 1.8)
		for i in 26:
			var a := TAU * i / 26.0
			G.fx.spark(at + Vector3(cos(a), 0.1, sin(a)) * randf_range(1.0, r), Vector3(0, randf_range(2.5, 6.0), 0), randf_range(0.7, 1.2), 0.12, Hero.LIGHT, Fx.STAR, -0.5, 1.2)
		G.fx.quake(0.5)
		G.world.bloom(at, r + 3.0)
		soothe(2.0, 99.0 if l >= 3 else 6.0)
		if l >= 3:
			for f: Friend in G.game.pals:
				f.giant = 8.0
				G.fx.flower(f.global_position, 2.4, Hero.LEAF, 1.0)
		h.sweep(r, 360.0, 7.6, _q_opts({"knock": 5.0, "lift": 5.0, "stop": 0.12}))
		snd("bloom_02", 2.0, 0.8)
		snd("awaken", 0.0, 1.05)
		if l >= 2:
			later(0.38, _more_flowers.bind(at, 5, 6.5, 2.8))
			later(0.76, _more_flowers.bind(at, 7, 10.0, 3.1))
	var m: Dictionary = Moves.R.m_sun
	h.start("sun", m.len, {"free": m.free, "firm": true, "events": [[m.hit, open]], "move": 0.15})
	snd("chime", 0.0, 1.15)


func _q_opts(o: Dictionary) -> Dictionary:
	o.merge({"heavy": true, "col": Hero.WARM, "turn": h.lv("q") >= 4})
	return o


func _more_flowers(at: Vector3, n: int, far: float, r: float) -> void:
	var turned := randf() * TAU
	for i in n:
		var a := turned + TAU * i / n
		var spot := at + Vector3(cos(a), 0, sin(a)) * far
		spot.y = G.world.ground(spot.x, spot.z)
		if spot.y < -5.0:
			continue
		G.fx.flower(spot, r, BLOOM if i % 2 else Color("ffc45a"), 1.1)
		G.fx.petals(spot + Vector3(0, 0.4, 0), Color("ffd8c0"), 8, 6.0, 0.5, 1.0)
		G.world.bloom(spot, r)
		h.sweep(r * 0.92, 360.0, 2.4, _q_opts({"at": spot, "knock": 2.0, "lift": 4.0, "stop": 0.0}))
	snd("bloom_01", 0.0, 0.9)


## E: a small cloud, the friendly kind.
func _warm_rain() -> void:
	var l := h.lv("e")
	var call_ := func() -> void:
		if not cloud.is_empty():
			(cloud.node as Node).queue_free()
		var node := MeshInstance3D.new()
		node.mesh = Clay.kept("warmcloud", ShrineMaiden._cloud)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(node)
		node.top_level = true
		var r := 3.3 if l < 2 else 4.6
		cloud = {"at": h.global_position, "left": 6.0, "long": 6.0, "node": node, "r": r, "hit": 0.0, "mend": 0.5, "level": l, "t": 0.0, "mark": null, "ring": 0.0}
		G.fx.petals(h.global_position + Vector3(0, 3.2, 0), Color.WHITE, 16, 4.0, 0.6)
		G.fx.wave(h.global_position, r * 1.2, Color("a8ecd8"), 0.5)
		snd("friend_yes", -3.0, 1.2)
		_rain(0.0)
	var m: Dictionary = Moves.R.m_rain
	h.start("rain", m.len, {"free": m.free, "events": [[m.hit, call_]], "move": 0.45})
	snd("light_01", -4.0, 0.7)


static func _cloud() -> ArrayMesh:
	return Boss.little_cloud()


func _rain(delta: float) -> void:
	cloud.t += delta
	cloud.left -= delta
	var r: float = cloud.r
	if cloud.level >= 3:
		var to := h.global_position
		cloud.at = (cloud.at as Vector3).lerp(to, 1.0 - exp(-2.6 * delta))
	var at: Vector3 = cloud.at
	at.y = G.world.floor_at(at.x, at.y + 0.6, at.z, 1.5).x
	if at.y < -20.0:
		at.y = h.global_position.y
	cloud.at.y = at.y
	var node: MeshInstance3D = cloud.node
	var k := clampf(cloud.t / 0.35, 0.0, 1.0) * clampf(cloud.left / 0.3, 0.0, 1.0)
	node.global_transform = Transform3D(Basis(Vector3.UP, h.yaw).scaled(Vector3(1.15, 0.9, 1.0) * r * 0.62 * maxf(k, 0.02) * (1.0 + 0.04 * sin(cloud.t * 4.0))), at + Vector3(0, 3.9 + 0.12 * sin(cloud.t * 2.0), 0))
	for i in 3:
		var a := randf() * TAU
		var f := sqrt(randf()) * r * 0.9
		G.fx.spark(at + Vector3(cos(a) * f, 3.5, sin(a) * f), Vector3(0, -9.0, 0), 0.38, 0.085, [Color("bff5e0"), Color("d8f6ff"), Color("ffe9a8")][i], Fx.STREAK, 0.0, 0.1)
	if randf() < delta * 14.0:
		var a := randf() * TAU
		G.fx.spark(at + Vector3(cos(a), 0.1, sin(a)) * sqrt(randf()) * r, Vector3(0, 1.2, 0), 0.9, 0.09, Color("ffc4d4"), Fx.PETAL, -0.4, 0.8)
	cloud.ring -= delta
	if cloud.ring <= 0.0:
		cloud.ring = 0.7
		G.fx.mark(Fx.WAVE, at, r * 1.05, Color("8fe8d0"), 1.2)
	if Vector2(h.global_position.x - at.x, h.global_position.z - at.z).length() < r:
		cloud.mend -= delta
		if cloud.mend <= 0.0:
			cloud.mend = 1.5
			h.mend(0.5)
	for f: Friend in G.game.pals:
		if Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < r:
			f.give_light(delta * 2.0)
	var little := G.game.ward
	if is_instance_valid(little) and Vector2(little.global_position.x - at.x, little.global_position.z - at.z).length() < r + 0.5:
		little.give_light(delta * 3.0)
	cloud.hit -= delta
	if cloud.hit <= 0.0:
		cloud.hit = 0.5
		for m: Actor in near(at, r):
			if cloud.level >= 2 and m is Foe:
				(m as Foe).slowed = 0.8
			h.strike_one(m, 0.38, {"from": at, "col": Color("9ff0dc")})
	if cloud.left <= 0.0:
		var last: int = cloud.level
		node.queue_free()
		cloud = {}
		if last >= 4:
			G.fx.flower(at, 5.8, BLOOM, 1.2)
			G.fx.petals(at + Vector3(0, 0.6, 0), Color("ffc4d4"), 36, 9.0, 1.0)
			G.world.bloom(at, 6.0)
			h.sweep(5.4, 360.0, 2.2, {"at": at, "heavy": true, "knock": 4.0, "lift": 5.0, "col": Color("ffb0c4"), "stop": 0.08})
			soothe(0.5, 3.0)
			snd("bloom_02", 0.0, 1.0, at)


# ---------------------------------------------------------------- who comes along
## One of them changes sides, where it stands.
func turn(m: Foe) -> void:
	G.fx.gash(h.middle().lerp(m.middle(), 0.5), m.middle() - h.middle(), Hero.LEAF, 0.16, 0.3)
	var kind := m.kind
	var at := m.global_position
	G.game.turned(m)
	befriend(kind, at)


func befriend(kind: String, at: Vector3) -> Friend:
	while G.game.pals.size() >= most_friends():
		var least: Friend = G.game.pals[0]
		for f: Friend in G.game.pals:
			if f.light < least.light:
				least = f
		least._off()
	var f := Friend.call_up(kind, at, burns())
	f.edge = h.edge
	G.game.pals.append(f)
	h.count("friend")
	say("FRIEND!", Hero.LEAF, 1.2)
	snd("friend_yes", 0.0, randf_range(0.95, 1.05), at)
	return f


## Every third one that she or a friend of hers brings down has had enough of the storm and stays. The great one never does.
func struck(m: Actor, _done: float, opts: Dictionary) -> void:
	if m.alive or not m is Foe or (m as Foe).kind == "tatters":
		return
	downs += 1
	if opts.get("turn", false) and G.game.pals.size() < most_friends() or downs >= COMES:
		downs = 0
		turn(m as Foe)


## Shift: the wind takes her.
func dash(d: Vector3) -> void:
	h.dash_v = d * 14.5
	h.dash_t = 0.46
	h.untouchable = maxf(h.untouchable, 0.60)
	G.fx.petals(h.middle(), Color("ffc4d4"), 16, 5.0, 0.5, 1.0)
	G.fx.ring(h.middle(), Color("ffd8e0"), 0.9, 0.3, 1.8)
	snd("dash_02", -5.0, 0.8)
	snd("paper_01", -6.0, 1.1)
	if h.lv("shift") >= 3:
		var at := h.global_position
		G.fx.flower(at, 3.4, Color("c9a8ff"), 1.2)
		G.fx.petals(at + Vector3(0, 0.8, 0), Color("d8c0ff"), 20, 3.0, 1.6, 1.6)
		var got := 0
		for m: Actor in near(at, 3.6):
			if m is Foe:
				h.strike_one(m, 0.2, {"from": at, "col": Color("c9a8ff"), "daze": 3.2})
				got += 1
		if got > 0:
			snd("light_03", -6.0, 0.6)
	if h.lv("shift") >= 4 and h.age - _drifted > 6.0:
		_drifted = h.age
		h.mend(0.5)


func step(delta: float) -> void:
	super(delta)
	for l: Dictionary in lights:
		_fly(l, delta)
	lights = lights.filter(func(l: Dictionary) -> bool: return l.t < 90.0)
	if not cloud.is_empty():
		_rain(delta)
	for g: Dictionary in ground:
		_burn(g, delta)
	ground = ground.filter(func(g: Dictionary) -> bool: return g.left > 0.0)
	_show_edge(delta)
	_look -= delta
	if _look <= 0.0 or not is_instance_valid(_ally):
		_look = 0.1
		_ally = looked_at()
	if h.dash_t > 0.0:
		G.fx.spark(h.middle() + Vector3(randfn(0, 0.4), randfn(0, 0.5), randfn(0, 0.4)), Vector3(randfn(0, 0.5), 0.2, randfn(0, 0.5)), 0.8, 0.10, Color("ffc4d4"), Fx.PETAL, 1.0, 1.5)


func fell() -> void:
	super()
	for f: Friend in G.game.pals.duplicate():
		f._off()

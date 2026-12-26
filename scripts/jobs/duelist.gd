class_name Duelist
extends Job
## Two swords: Sun in the left hand, Rain in the right. BLUE soaks, RED on a soaked one bursts into a rainbow.
## Nobody is quicker: he rolls out of his own cuts, and Shadowstep puts him behind whoever he looks at. He cannot block.

## name, reach, degrees, strength, push
const COMBO := [
	["cut1", 3.1, 150.0, 1.08, 0.6],
	["cut2", 3.1, 150.0, 1.08, 0.6],
	["cut3", 3.1, 360.0, 0.78, -0.8],
	["cut4", 3.2, 90.0, 0.65, 0.0],
	["cut5", 3.7, 360.0, 2.55, 3.0],
]
const AWAY := {"cut1": Vector3(-1.0, 0.55, 0), "cut2": Vector3(1.0, -0.45, 0), "cut3": Vector3(-1.0, 0.05, 0), "cut4": Vector3(0, 0.1, -1.0), "cut5": Vector3(0, -1.0, -0.2)}  ## which way each cut goes
const DEW := Color("a9d8ff")
const MARK_LONG := 5.0
const MARK_FAR := 16.0
const STEP_FAR := 9.0

var sky := 0.0                ## seconds the sky stays open: every cut is RED
var _red_next := -9.0         ## until when his next cut is RED (Shadowstep, third level)
var _twice := -9.0            ## until when Shadowstep may follow itself (fourth level)
var _whirl := 0.0
var _ghost := 0.0
var _cut := []                ## who this roll has cut already
var _whose: Actor             ## who bears the mark
var _sign: Array = []         ## the two little blades that cross over him


func begin() -> void:
	waits = {"e": 7.0, "r": 8.0, "c": 0.0, "shift": 2.0, "rmb": 12.0}
	rolls = 0.42
	for what: String in ["sun", "rain"]:
		var u := Umbrella.make(what)
		h.add_child(u)
		u.top_level = true
		u.visible = false
		_sign.append(u)


func clean() -> void:
	super()
	sky = 0.0
	_red_next = -9.0
	_twice = -9.0
	if is_instance_valid(_whose):
		_whose.marked = 0.0
	_whose = null


## Whoever drips BLUE holds on for the RED cut that is coming: small ones used to be gone before the fifth.
func spares(m: Actor, opts: Dictionary) -> bool:
	return m.soaked > 0.0 and not opts.get("sun", false) and m is Foe


func most_dashes() -> int:
	return 3 if h.lv("shift") >= 3 else 2


func pips() -> Array:
	return [h.chain % 5 if h.age < h.chain_until else 0, 5, Hero.PALE if sky <= 0.0 else Hero.SUN]


func lasts(k: String) -> float:
	match k:
		"e": return clampf((_twice - h.age) / 3.0, 0.0, 1.0)
		"q": return clampf(sky / 6.0, 0.0, 1.0)
		"rmb": return clampf(_whose.marked / MARK_LONG, 0.0, 1.0) if is_instance_valid(_whose) and _whose.alive else 0.0
	return 0.0


func shines(u: Umbrella) -> float:
	var red := sky > 0.0 or h.age < _red_next
	u.colour = Hero.SUN if red else u.about.cloth
	return 0.62 if red else 0.0


# ---------------------------------------------------------------- the five cuts
func strike() -> void:
	var red: bool = h.age < _red_next
	var a: Array = COMBO[h.chain % COMBO.size()]
	if red:  # out of a Shadowstep: straight through, in RED
		a = ["cut4", 3.6, 110.0, 1.05, 2.0]
		_red_next = -9.0
	var last: bool = a[0] == "cut5"
	var m: Dictionary = Moves.R[a[0]]
	var moving := h.want.length() > 0.3 and h.target == null
	h.leap_at(4.8, 1.45, 0.22 if last else 0.10)
	var rush := func() -> void:
		snd("cut_wide" if last or a[0] == "cut3" else "cut_0%d" % randi_range(1, 3), -5.0, randf_range(0.94, 1.06) * (0.9 if last else 1.0))
		snd("swing_heavy_0%d" % randi_range(1, 3) if last else "swing_0%d" % randi_range(1, 3), -9.0, randf_range(0.9, 1.06))
	var events := [[maxf(m.hit - 0.055, 0.0), rush], [m.hit, _land.bind(a, false, red)]]
	if m.has("again"):
		events.append([m.again, _land.bind(a, true, red)])
	var opts := {"pose": a[0], "free": m.free, "events": events, "move": 0.7 if moving else 0.25, "legs": moving, "jumps": true}
	if red or sky > 0.0:
		opts["ink"] = "sun"
	h.start("strike", m.len, opts)
	if not red:
		h.chain += 1
	h.chain_until = h.age + m.len + 0.8


## The moment a cut lands.
func _land(a: Array, second: bool, red: bool) -> void:
	var id: String = a[0]
	var last := id == "cut5"
	var sun: bool = last or red or sky > 0.0
	var power: float = a[3]
	var push: float = a[4]
	var dir := h.dir()
	if last:
		# the combo ends where the two blades cross
		h.count("red")
		h.count("combo")
		G.world.bloom(h.global_position, 4.2)
		var spot := _there(3.2, 1.6)
		cross(spot, dir, 1.7, Hero.SUN, 0.24, Hero.WARM)
		G.fx.star(spot, Hero.WARM, 1.3, 0.16)
		G.fx.crack(h.global_position + dir * 1.3, 2.0, Hero.EARTH, 0.9)
		G.fx.burst(h.middle() + dir * 1.4, Hero.SUN, 16, 13.0, 0.15, 0.34)
		G.fx.quake(0.26)
		snd("cut_wide", -2.0, 0.78)
		snd("bash", -9.0, 1.25)
	elif id == "cut4" and second:
		# both blades are in: he rips them apart
		power = 1.12 if not red else 1.6
		push = 2.6
		var at := h.middle() + dir * 1.25
		var side_ := dir.cross(Vector3.UP)
		for s: float in [-1.0, 1.0]:
			G.fx.gash(at + side_ * s * 0.7, side_ * s * 1.3 + Vector3(0, 0.16, 0), Hero.SUN if sun else Color.WHITE, 0.13, 0.18)
		G.fx.star(at, Hero.WARM, 1.3, 0.13)
		G.fx.burst(at, Hero.WARM, 9, 11.0, 0.12, 0.26)
		snd("slice_0%d" % randi_range(1, 3), -4.0, randf_range(1.1, 1.2))
	elif id == "cut4":
		G.fx.gash((h.left.tip() + h.right.tip()) * 0.5, dir * 1.1 + Vector3(0, 0.05, 0), Hero.SUN if sun else Hero.PALE, 0.09, 0.14)
	var way: Vector3 = Basis(Vector3.UP, h.yaw) * (AWAY[id] as Vector3).normalized()
	var got := h.sweep(a[1], a[2], power, {"heavy": last or red, "knock": push, "stop": 0.10 if last else (0.035 if second or id == "cut3" else 0.06), "col": Hero.SUN if sun else Hero.PALE, "sun": sun, "way": way})
	bite(got, way, last)


## A blade lands: its sound, and the view goes a little with the edge, more when it bites.
func bite(got: int, way: Vector3, great: bool) -> void:
	if got > 0:
		snd("slice_0%d" % randi_range(1, 3), -8.0, randf_range(0.92, 1.08))
	if not G.cam.fixed.is_empty():
		return
	var right := G.cam.eye.global_basis.x
	var much := (0.16 if great else 0.075) * (1.0 if got > 0 else 0.45)
	G.cam.give(Vector2(way.dot(right), way.y) * much, -way.dot(right) * much * 0.16)


## Two edges that cross in front of him, one from either shoulder down.
func cross(at: Vector3, ahead: Vector3, long: float, col: Color, life := 0.22, other := Color.TRANSPARENT) -> void:
	var side_ := ahead.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		G.fx.gash(at, (side_ * s + Vector3(0, -0.85, 0)) * long, other if s > 0.0 and other.a > 0.0 else col, 0.10 * long, life)


## Where the two cross: on the one he fights when it stands within `far`, otherwise `short` in front of him.
func _there(far: float, short: float) -> Vector3:
	var who: Actor = h.target if is_instance_valid(h.target) else null
	if who != null and who.alive:
		var d := h.flat_to(who.global_position)
		if d.length() < far + who.radius and d.length() > 0.1:
			return who.middle() - d.normalized() * who.radius * 0.7
	return h.middle() + h.dir() * short


func dived(r: float, fell_: float) -> void:
	var at := h.global_position
	G.fx.wave(at, r * 1.2, Hero.SUN, 0.5)
	G.fx.crack(at, r * 0.95, Hero.SUN, 1.0)
	cross(at + Vector3(0, 0.9, 0) + h.dir() * 0.4, h.dir(), 2.4, Hero.WARM, 0.26)
	G.fx.burst(at + Vector3(0, 0.4, 0), Hero.SUN, 22, 13.0, 0.15, 0.4)
	snd("cut_wide", -1.0, 0.74)
	h.sweep(r, 360.0, 1.5 + fell_ * 0.12, {"heavy": true, "lift": 6.0, "knock": 3.0, "sun": true, "col": Hero.SUN, "stop": 0.10})


# ---------------------------------------------------------------- the skills
func use(k: String) -> void:
	match k:
		"q": _downpour()
		"e": _shadowstep()
		"r": _pinwheel()
		"rmb": _mark()


func may(k: String) -> bool:
	match k:
		"rmb": return sighted(MARK_FAR) != null
		"e": return h.grounded
	return true


## The fourth level of Shadowstep: once more, while its ring runs.
func again(k: String) -> bool:
	if k != "e" or h.age > _twice or not h.grounded:
		return false
	_twice = -9.0
	h.count("e")
	_shadowstep(true)
	return true


## Right button: two little blades cross over one of them, and for five seconds his own cut it deeper.
func _mark() -> void:
	var who := sighted(MARK_FAR)
	h.face(h.flat_to(who.global_position), true)
	var set_ := func() -> void:
		if not is_instance_valid(who) or not who.alive:
			return
		if is_instance_valid(_whose):
			_whose.marked = 0.0
		_whose = who
		who.marked = MARK_LONG
		h.count("marked")
		var at := who.middle()
		var away := -h.flat_to(who.global_position).normalized()
		var side_ := away.cross(Vector3.UP)
		G.fx.gash(at, (side_ + Vector3(0, -0.9, 0)) * 1.7, Hero.SUN, 0.17, 0.30)
		G.fx.gash(at, (-side_ + Vector3(0, -0.9, 0)) * 1.7, Hero.RAIN, 0.17, 0.30)
		G.fx.star(at + away * 0.3, Color.WHITE, 1.8, 0.16)
		G.fx.ring(at, Hero.PALE, 0.9, 0.34, 2.2)
		G.fx.mark(Fx.AIM, who.global_position, 1.1 + who.radius, Hero.PALE, 0.7)
		snd("small_bell_01", -1.0, 1.5, who.global_position)
		snd("slice_02", -6.0, 1.35, who.global_position)
	var m: Dictionary = Moves.R.mark
	h.start("mark", m.len, {"free": m.free, "events": [[m.hit, set_]], "move": 0.55, "legs": h.want.length() > 0.3, "jumps": true})
	h.chain_until = maxf(h.chain_until, h.age + 1.2)  # it does not cost him his place in the combo
	snd("cut_01", -6.0, 1.3)


func _show_mark(delta: float) -> void:
	var on := is_instance_valid(_whose) and _whose.alive and _whose.marked > 0.0
	var k := 0.0
	if on:
		var age_ := MARK_LONG - _whose.marked
		k = clampf(age_ / 0.16, 0.0, 1.0) * clampf(_whose.marked / 0.2, 0.0, 1.0)
	for i in 2:
		var u: Umbrella = _sign[i]
		u.visible = on and k > 0.02
		if not u.visible:
			continue
		var way := 1.0 if i == 0 else -1.0
		var at := _whose.global_position + Vector3(0, _whose.tall + 0.95 + 0.06 * sin(h.age * 3.0), 0)
		var facing := G.cam.eye.global_basis.orthonormalized()
		var big := 0.62 * (1.0 + 0.9 * (1.0 - k)) * (1.0 + 0.35 * clampf(_whose.radius - 0.6, 0.0, 1.5))
		var b := Basis(facing.x, facing.y, facing.z) * Basis(Vector3.BACK, way * deg_to_rad(142.0))
		u.global_transform = Transform3D(b.scaled(Vector3.ONE * big), at + facing.z * 0.03 * way - b.y * 0.52 * big)
		u.colour = Hero.SUN if i == 0 else Hero.RAIN
		u.glow_want = 0.55 + 0.25 * sin(h.age * 9.0)
		u.tick(delta)


## E: gone here, and there behind him. With nobody near enough it is a step ahead.
func _shadowstep(second := false) -> void:
	var l := h.lv("e")
	var who := sighted(STEP_FAR)
	var from := h.global_position
	var to := _behind(who) if who != null else _ahead(5.5)
	if l >= 4 and not second:
		_twice = h.age + 3.0
	h.untouchable = maxf(h.untouchable, 0.42)
	_smoke(from)
	G.fx.beam(from, 0.34, 1.9, Color(Hero.RAIN, 0.75), 0.42, 0.9)  # what is left of him there
	var go := func() -> void:
		h.global_position = to
		h.vel = Vector3.ZERO
		h.lunge_t = 0.0
		if is_instance_valid(who):
			h.face(h.flat_to(who.global_position), true)
		_smoke(to)
		var way := to - from
		for i in 2:  # low over the ground, and gone before the blades arrive
			G.fx.gash(from.lerp(to, 0.5) + Vector3(0, 0.16 + 0.22 * i, 0), way * 0.46, [Hero.RAIN, DEW][i], 0.055 - 0.015 * i, 0.15)
		snd("dash_03", -2.0, 1.35)
	var cut := func() -> void:
		var dir := h.dir()
		cross(_there(3.0, 1.1), dir, 1.15, Hero.RAIN, 0.24)
		G.fx.splash(h.global_position + dir * 1.1 + Vector3(0, 0.5, 0), 16, 6.0)
		if l >= 2:
			_on_the_way(from, to)
		var got := h.sweep(2.6, 220.0, 1.6, {"heavy": true, "wet": true, "knock": 0.6, "col": Hero.RAIN, "stop": 0.07, "way": Vector3.DOWN})
		if got > 0:
			h.count("behind")
		bite(got, dir.cross(Vector3.UP), true)
		if l >= 3:
			_red_next = h.age + 2.5
	var m: Dictionary = Moves.R.step
	h.start("step", m.len, {"free": m.free, "events": [[0.05, go], [m.hit, cut]], "move": 0.2, "jumps": true})
	snd("dash_02", -4.0, 1.2)


func _smoke(at: Vector3) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		G.fx.spark(at + Vector3(cos(a) * 0.45, randf_range(0.1, 0.5), sin(a) * 0.45), Vector3(cos(a), 0.35, sin(a)) * randf_range(1.4, 3.0), randf_range(0.25, 0.42), randf_range(0.12, 0.20), Color(0.42, 0.56, 0.95, 0.5), Fx.PUFF, -0.6, 3.0)
	G.fx.splash(at, 9, 4.0)


## A place to stand behind this one, or beside it when behind it there is none.
func _behind(who: Actor) -> Vector3:
	var d := h.flat_to(who.global_position)
	d = d.normalized() if d.length() > 0.1 else h.dir()
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		var p := _stand(who.global_position + d.rotated(Vector3.UP, turn) * (who.radius + 1.25))
		if p != Vector3.INF:
			return p
	return h.global_position


func _ahead(far: float) -> Vector3:
	var d := h.want.normalized() if h.want.length() > 0.2 else h.aim
	for k: float in [1.0, 0.75, 0.5, 0.3]:
		var p := _stand(h.global_position + d * far * k)
		if p != Vector3.INF:
			return p
	return h.global_position


## This place as he would stand there, INF when he cannot: a wall, a tree, an edge, another storey.
func _stand(p: Vector3) -> Vector3:
	var floor_: Vector2 = G.world.floor_at(p.x, maxf(p.y, h.global_position.y) + 0.4, p.z, 1.4)
	var at := Vector3(p.x, floor_.x, p.z)
	if absf(at.y - h.global_position.y) > 2.6 or not G.world.safe(at, int(floor_.y)) or floor_.y > 1.5:
		return Vector3.INF
	var out: Vector3 = G.world.push_out(at, h.radius)
	return at if out.distance_to(at) < 0.05 else Vector3.INF


## The second level: whoever stood between here and there is cut as well.
func _on_the_way(from: Vector3, to: Vector3) -> void:
	var way := to - from
	for m: Actor in G.game.foes.duplicate():
		if not m.alive or way.length() < 0.5:
			continue
		var p: Vector3 = m.global_position - from
		var k := clampf(p.dot(way) / way.length_squared(), 0.0, 1.0)
		if (p - way * k).length() < 1.4 + m.radius and h.flat_to(m.global_position).length() > 2.6 + m.radius:
			G.fx.gash(m.middle(), way.normalized() * 1.9 + Vector3(0, 0.5, 0), Hero.RAIN, 0.16, 0.24)
			h.strike_one(m, 1.0, {"wet": true, "col": Hero.RAIN, "way": way.normalized()})


## Q: more cuts than anybody can count, each of them BLUE, a breath, and both blades at once: RED.
const EVERY := 0.083

func _downpour() -> void:
	var l := h.lv("q")
	var n := 10 if l < 2 else 14
	var pose: String = ["flurry", "flurry", "flurry2", "flurry2", "flurry4"][l]
	var m: Dictionary = Moves.R[pose]
	h.untouchable = m.hit + (0.45 if l < 4 else 0.75)
	G.cam.kick = 0.8
	h.leap_at(6.0, 1.7, 0.12)
	var events := []
	for i in n:
		events.append([m.first + i * EVERY, _rain_cut.bind(i)])
	events.append([m.hit - 0.20, func() -> void:
		snd("draw_in", -3.0, 1.7)
		G.fx.ring(h.middle(), Hero.PALE, 2.4, 0.2, -1.6)])
	events.append([m.hit, _great_cut.bind(0)])
	if l >= 4:
		events.append([m.hit + 0.24, _great_cut.bind(1)])
	h.start("flurry", m.len, {"pose": pose, "free": m.free, "firm": true, "events": events, "move": 0.45, "tick": func(_d: float) -> void:
		if h.target != null and h.act.t < m.hit:
			h.face(h.flat_to(h.target.global_position), true)})
	snd("flurry_01", 0.0, 1.0)


func _rain_cut(i: int) -> void:
	var dir := h.dir()
	var way := 1.0 if i % 2 == 0 else -1.0
	if i % 3 == 2:  # he stays on them
		h.leap_at(3.4, 1.7, 0.07)
	var tilt := way * randf_range(0.25, 1.1)
	G.fx.slash(h.middle() + dir * 0.5 + Vector3(0, randf_range(-0.15, 0.25), 0), h.yaw + randf_range(-0.2, 0.2), randf_range(3.0, 4.0), Color(Hero.RAIN if way > 0.0 else DEW, 0.6), 2.0, tilt, 0.17, way < 0.0, 0.16)
	G.fx.splash(h.middle() + dir * randf_range(1.6, 3.0), 4, 6.0)
	var side_ := dir.cross(Vector3.UP) * way
	var got := h.sweep(4.2, 130.0, 0.55, {"wet": true, "col": Hero.RAIN if way > 0.0 else DEW, "stop": 0.0, "way": side_ + Vector3(0, -tilt * 0.5, 0)})
	snd("cut_0%d" % randi_range(1, 3), -7.0, randf_range(1.05, 1.3))
	if i % 3 == 0:
		snd("flurry_0%d" % randi_range(1, 3), -4.0, randf_range(1.0, 1.12))
	bite(got, side_, false)


func _great_cut(n: int) -> void:
	var l := h.lv("q")
	var dir := h.dir()
	var at := h.middle()
	h.count("red")
	# one stroke of either sword, right across whoever he fights
	var spot := _there(5.0, 2.6)
	cross(spot, dir, 3.0, Hero.SUN, 0.36, Hero.RAIN)
	G.fx.star(spot, Color.WHITE, 1.8, 0.14)
	G.fx.burst(at + dir * 2.4, Hero.SUN, 30, 17.0, 0.18, 0.5)
	G.fx.wave(h.global_position + dir * 1.5, 6.2, Color("ffe8d4"), 0.45)  # pale: a red ground would be a warning
	G.fx.crack(h.global_position + dir * 2.4, 3.4, Hero.EARTH, 1.4)
	G.fx.quake(0.65 - 0.15 * n)
	G.world.bloom(h.global_position + dir * 2.0, 6.0)
	snd("flurry_fan", 2.0, 0.92 + 0.1 * n)
	snd("cut_wide", 0.0, 0.7 + 0.1 * n)
	if n == 0:
		G.game.sunshine = 3.0 if l < 3 else 7.0
		G.world.rainbow = 1.0
		if l >= 3:
			sky = 6.0
			h.mend(2.0)
	var got := h.sweep(6.0, 200.0, 4.4 if n == 0 else 3.0, {"heavy": true, "crit": true, "sun": true, "knock": 5.0, "lift": 4.0, "col": Hero.SUN, "stop": 0.14, "way": Vector3(0, -1.0, 0) + dir * 0.2})
	bite(got, Vector3(0, -1.0, 0), true)


func step(delta: float) -> void:
	super(delta)
	sky = maxf(sky - delta, 0.0)
	if sky > 0.0 and randf() < delta * 22.0:
		G.fx.spark(h.middle() + Vector3(randfn(0, 0.7), randf_range(-0.6, 1.0), randfn(0, 0.7)), Vector3(0, randf_range(0.6, 1.6), 0), 0.7, 0.09, Color("ffd890"), Fx.STAR, -0.5, 0.6)
	_roll_through(delta)
	_show_mark(delta)


## R: both arms out, he is a top.
func _pinwheel() -> void:
	var l := h.lv("r")
	var wet := l >= 3
	var col := Hero.RAIN if wet else Hero.PALE
	_whirl = 0.24
	var spin := func(delta: float) -> void:
		if l >= 2 and h.act.t < 1.30:
			pull(h.global_position, 5.5, 7.0)
		_whirl -= delta
		if _whirl <= 0.0 and h.act.t < 1.25:
			_whirl = 0.21
			h.count("spun")
			h.sweep(2.8, 360.0, 0.55, {"knock": -1.2, "wet": wet, "col": col, "stop": 0.0, "way": h.dir().cross(Vector3.UP) * -1.0})
			if l >= 2:
				G.fx.mark(Fx.WHIRL, h.global_position, 4.8, col, 0.42)
			G.world.bloom(h.global_position, 2.8)
			snd("swing_0%d" % randi_range(1, 3), -6.0, 1.15)
	var m: Dictionary = Moves.R.spin
	var opts := {"free": m.free, "events": [[1.34, _burst.bind(4.0 if l < 2 else 4.8, 1.9)]], "move": 0.72, "tick": spin}
	if not wet:
		opts["ink"] = "plain"
	h.start("spin", m.len, opts)
	if l >= 4:
		later(1.72, _burst.bind(7.0, 2.4))
	snd("whirl", -2.0, 0.9)


func _burst(r: float, strength: float) -> void:
	h.count("red")
	var at := h.global_position
	G.fx.wave(at, r * 1.25, Hero.SUN, 0.5)
	G.fx.crack(at, r, Hero.SUN, 1.0)
	for s: float in [-1.0, 1.0]:
		G.fx.slash(h.middle(), h.yaw + (0.0 if s > 0.0 else PI), r * 1.1, Hero.SUN if s > 0.0 else Hero.WARM, 3.6, s * 0.12, 0.32, false, 0.5)
	G.fx.burst(h.middle(), Hero.SUN, 26, 15.0, 0.16, 0.42)
	G.fx.quake(0.3)
	G.world.bloom(at, r + 1.0)
	h.sweep(r, 360.0, strength, {"heavy": true, "knock": 5.0, "sun": true, "col": Hero.SUN, "stop": 0.12})
	snd("flurry_fan", -3.0, 0.95)
	snd("cut_wide", -3.0, 0.8)


## Shift: head over heels, out of anything, even his own cuts.
func dash(d: Vector3) -> void:
	h.dash_v = d * 13.0
	h.dash_t = 0.36
	h.untouchable = maxf(h.untouchable, 0.42)
	_cut.clear()
	if h.lv("shift") >= 4:
		h.cool.e = maxf(h.cool.e - 1.5, 0.0)
	G.fx.dust(h.global_position, 6, 0.4)
	G.fx.splash(h.global_position, 10, 4.0)
	for i in 6:
		G.fx.spark(h.middle() + Vector3(randfn(0, 0.3), randfn(0, 0.35), randfn(0, 0.3)), -d * randf_range(1, 5), 0.34, 0.11, Hero.RAIN if i % 2 else Color.WHITE, Fx.STREAK, 0.0, 2.0)
	snd("dash_0%d" % randi_range(1, 3), -4.0, 1.05)
	snd("step_back_01", -7.0, 1.1)


## The second level: whoever he rolls through is cut and soaked.
func _roll_through(delta: float) -> void:
	if h.dash_t <= 0.0:
		return
	# the air he leaves: pale lines that say nothing touches him
	G.fx.spark(h.middle() + Vector3(randfn(0, 0.35), randf_range(-0.45, 0.35), randfn(0, 0.35)), -h.dash_v * randf_range(0.10, 0.35), 0.26, 0.13, Color("dcecff"), Fx.STREAK, 0.0, 2.0)
	_ghost -= delta
	if _ghost <= 0.0:
		_ghost = 0.05
		G.fx.spark(h.middle() - Vector3(0, 0.15, 0), Vector3.ZERO, 0.30, 0.42, Color(0.84, 0.92, 1.0, 0.55), Fx.PUFF, 0.0, 3.0)
	if h.lv("shift") < 2:
		return
	for m: Actor in near(h.global_position, 1.3):
		if not _cut.has(m):
			_cut.append(m)
			var way := h.dash_v.normalized()
			G.fx.gash(m.middle(), way * 1.9 + Vector3(0, 0.5, 0), Hero.RAIN, 0.16, 0.24)
			G.fx.splash(m.global_position + Vector3(0, 0.5, 0), 10, 5.0)
			h.strike_one(m, 0.8, {"wet": true, "col": Hero.RAIN, "way": way})
			snd("slice_0%d" % randi_range(1, 3), -8.0, 1.1)

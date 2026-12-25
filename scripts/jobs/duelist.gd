class_name Duelist
extends Job
## Sun in the left hand, Rain in the right. BLUE soaks, RED on a soaked one bursts into a rainbow.

## name, reach, degrees, strength, push
const COMBO := [
	["cut1", 3.1, 150.0, 1.08, 0.6],
	["cut2", 3.1, 150.0, 1.08, 0.6],
	["cut3", 3.1, 360.0, 0.78, -0.8],
	["cut4", 3.2, 90.0, 0.65, 0.0],
	["cut5", 3.7, 360.0, 2.55, 3.0],
]
const AWAY := {"cut1": Vector3(-1.0, 0.55, 0), "cut2": Vector3(1.0, -0.45, 0), "cut3": Vector3(-1.0, 0.05, 0), "cut4": Vector3(0, 0.1, -1.0), "cut5": Vector3(0, -1.0, -0.2)}  ## which way each cut goes

var sky := 0.0                ## seconds the sky stays open: every cut is RED
var flying: Array = []        ## Rain in the air: {u, phase 0 out 1 hangs 2 back, t, from, spot, at, hit}
var _more: Array = []         ## two more of Rain, for the fourth level
var _red_next := -9.0
var _whirl := 0.0
var _slip := -9.0
var _cut := []                ## who this dash has cut already


func begin() -> void:
	waits = {"e": 8.0, "r": 7.0, "c": 1.4}
	for i in 2:
		var u := Umbrella.make("rain")
		h.add_child(u)
		u.top_level = true
		u.visible = false
		_more.append(u)


func clean() -> void:
	super()
	sky = 0.0
	_red_next = -9.0
	for f: Dictionary in flying:
		_home(f)
	flying.clear()


func busy() -> bool:
	return not flying.is_empty() or super()


func keeps(u: Umbrella) -> bool:
	return u == h.right and not flying.is_empty() and flying[0].u == u


## Whoever drips BLUE holds on for the RED cut that is coming: small ones used to be gone before the fifth.
func spares(m: Actor, opts: Dictionary) -> bool:
	return m.soaked > 0.0 and not opts.get("sun", false) and m is Foe


func most_dashes() -> int:
	return 3 if h.lv("c") >= 3 else 2


func pips() -> Array:
	return [h.chain % 5 if h.age < h.chain_until else 0, 5, Hero.PALE if sky <= 0.0 else Hero.SUN]


func lasts(k: String) -> float:
	match k:
		"e": return 0.0 if flying.is_empty() or flying[0].phase != 1 else 1.0 - float(flying[0].t) / _hangs()
		"q": return clampf(sky / 6.0, 0.0, 1.0)
	return 0.0


# ---------------------------------------------------------------- the five cuts
func strike() -> void:
	var red: bool = h.lv("c") >= 4 and h.age < _red_next
	var a: Array = COMBO[h.chain % COMBO.size()]
	if red:  # out of a dash: straight through, in RED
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
		# the combo ends with the paper: Sun snaps open where the two meet
		h.count("red")
		h.count("combo")
		G.world.bloom(h.global_position, 4.2)
		G.fx.petals(h.middle() + dir * 0.9, Color("ffc0a0"), 20, 8.0, 0.6)
		G.fx.canopy(h.global_position + dir * 0.7, 3.2, Hero.PAPER, 0.62)
		G.fx.star(h.middle() + dir * 1.5, Hero.WARM, 2.0, 0.18)
		var side_ := dir.cross(Vector3.UP)
		for s: float in [-1.0, 1.0]:
			G.fx.gash(h.middle() + dir * 1.6, (side_ * s + Vector3(0, -0.85, 0)) * 2.1, Hero.WARM, 0.22, 0.22)
		G.fx.splash(h.global_position + dir * 1.2, 16, 6.0)
		G.fx.quake(0.26)
		snd("paper_great", -1.0, randf_range(0.96, 1.04))
	elif id == "cut4" and second:
		power = 1.12 if not red else 1.6
		push = 2.6
		var at := h.middle() + dir * 1.15
		G.fx.ring(at, Hero.WARM, 0.7, 0.26, 1.7)
		G.fx.petals(at, Color("ffd9c4"), 9, 6.0, 0.5, 0.8)
		G.fx.splash(at - Vector3(0, 0.3, 0), 9, 5.0)
		snd("paper_0%d" % randi_range(1, 2), -2.0, randf_range(0.95, 1.05))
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


func dived(r: float, fell_: float) -> void:
	G.fx.canopy(h.global_position, r * 1.05, Hero.PAPER, 0.85)
	G.fx.petals(h.global_position + Vector3(0, 0.4, 0), Color("ffd0b0"), 20, 8.0, 1.0)
	snd("paper_great", -3.0, 0.92)
	h.sweep(r, 360.0, 1.8 + fell_ * 0.14, {"heavy": true, "lift": 6.0, "knock": 3.0, "sun": true, "col": Hero.SUN, "stop": 0.10})


# ---------------------------------------------------------------- the skills
func use(k: String) -> void:
	match k:
		"q": _sunshower()
		"e": _throw()
		"r": _pinwheel()


## Q: up into the air, both open, and the clouds break.
func _sunshower() -> void:
	var l := h.lv("q")
	h.untouchable = 1.9 if l < 4 else 2.5
	G.cam.kick = 1.0
	h.vel.y = 8.0
	h.grounded = false
	var r := 9.0 if l < 2 else 14.0
	var events := [[0.62, _sun_falls.bind(r, 7.0, 0)]]
	if l >= 2:
		events.push_front([0.26, _rain_first.bind(r)])
	h.start("shower", 1.9, {"free": 1.45, "events": events, "move": 0.2, "firm": true, "tick": func(_d: float) -> void:
		h.vel.y = maxf(h.vel.y, 0.0) if h.act.t < 1.35 else h.vel.y})
	if l >= 4:
		for n in 2:
			later(0.62 + 0.50 * (n + 1), _sun_falls.bind(r, 3.4, n + 1))
	snd("draw_in", -2.0, 1.4)


func _rain_first(r: float) -> void:
	G.fx.wave(h.global_position, r, Hero.RAIN, 0.4)
	for m: Actor in near(h.global_position, r):
		m.soaked = 5.0
		G.fx.beam(m.global_position, 0.7 + m.radius, 18.0, Hero.RAIN, 0.4, 0.7)
		G.fx.splash(m.global_position + Vector3(0, 0.4, 0), 14, 6.0)
	snd("whirl", -2.0, 0.8)


func _sun_falls(r: float, strength: float, n: int) -> void:
	var l := h.lv("q")
	var at := h.global_position
	if n == 0:
		G.game.sunshine = 3.0 if l < 3 else 7.0
		G.world.rainbow = 1.0 if l >= 2 else 0.4
		if l >= 3:
			sky = 6.0
			h.mend(2.0)
	G.world.bloom(at, r)
	G.fx.quake(0.6 - 0.12 * n)
	G.fx.wave(at, r, Hero.WARM, 0.8)
	G.fx.canopy(at, minf(r * 0.62, 6.5) + n * 1.2, Hero.PAPER, 0.8)
	if l >= 2:
		for k in 7:
			G.fx.ring(h.middle(), Color.from_hsv(k / 7.0, 0.55, 1.0), 0.8 + k * 0.30, 0.55 + k * 0.05, 3.2)
	G.fx.petals(h.middle(), Color("fff0c0"), 40, 14.0, 1.5, 2.0)
	h.count("red")
	for m: Actor in near(at, r):
		G.fx.beam(m.global_position, 0.8 + m.radius, 26.0, Hero.WARM, 0.9, 1.0)
		h.strike_one(m, strength, {"heavy": true, "knock": 5.0, "lift": 6.0, "sun": true, "col": Hero.WARM})
	snd("awaken", 2.0 - n, 0.8 + 0.1 * n)
	if n == 0:
		snd("chime", 1.0, 1.0)


func _hangs() -> float:
	return 2.6 if h.lv("e") < 2 else 4.2


func _wide() -> float:
	return 2.35 if h.lv("e") < 2 else 3.1


## E: Rain flies out open and hangs there, a saw of water. Jump on it, or call it back.
func _throw() -> void:
	h.face(h.aim, true)
	var far := 7.0
	if h.target != null:
		far = clampf(h.flat_to(h.target.global_position).length() - h.target.radius * 0.6, 2.0, 11.0)
	var spots := [_spot(h.global_position + h.aim * far)]
	if h.lv("e") >= 4:
		# the other two go to whoever is left, or to either side
		var others := near(h.global_position, 13.0).filter(func(m: Actor) -> bool: return m != h.target and m.global_position.distance_to(spots[0]) > 2.6)
		for i in 2:
			var side_ := h.aim.rotated(Vector3.UP, 0.75 * (1.0 if i == 0 else -1.0))
			spots.append(_spot(others[i].global_position if i < others.size() else h.global_position + side_ * maxf(far, 4.5)))
	var go := func() -> void:
		for i in spots.size():
			var u: Umbrella = h.right if i == 0 else _more[i - 1]
			if i > 0:
				u.global_transform = h.right.global_transform
				u.visible = true
			u.want = 1.0
			u.spin = 3.6
			flying.append({"u": u, "phase": 0, "t": 0.0, "from": h.right.global_position, "spot": spots[i], "at": h.right.global_position, "hit": 0.0})
		snd("whirl", -3.0, 1.1)
	var m: Dictionary = Moves.R.throw
	h.start("throw", m.len, {"free": m.free, "events": [[m.hit, go]], "move": 0.3, "jumps": true})
	snd("swing_heavy_01", -4.0)


func _spot(at: Vector3) -> Vector3:
	at.y = maxf(G.world.floor_at(at.x, h.global_position.y, at.z, 2.0).x, h.global_position.y - 2.0) + 1.35
	return at


func again(k: String) -> bool:
	if k != "e" or flying.is_empty():
		return false
	for f: Dictionary in flying:
		if f.phase == 1:
			_back(f)
	return true


func _back(f: Dictionary) -> void:
	f.phase = 2
	f.t = 0.0
	f.from = f.at


func _home(f: Dictionary) -> void:
	var u: Umbrella = f.u
	u.want = 0.0
	u.spin = 0.0
	u.glow_want = 0.0
	if u != h.right:
		u.visible = false


func step(delta: float) -> void:
	super(delta)
	sky = maxf(sky - delta, 0.0)
	if sky > 0.0 and randf() < delta * 22.0:
		G.fx.spark(h.middle() + Vector3(randfn(0, 0.7), randf_range(-0.6, 1.0), randfn(0, 0.7)), Vector3(0, randf_range(0.6, 1.6), 0), 0.7, 0.09, Color("ffd890"), Fx.STAR, -0.5, 0.6)
	for f: Dictionary in flying:
		_fly(f, delta)
	flying = flying.filter(func(f: Dictionary) -> bool: return f.phase < 3)
	_step_through()


func _fly(f: Dictionary, delta: float) -> void:
	var u: Umbrella = f.u
	f.t += delta
	var at: Vector3 = f.spot
	match int(f.phase):
		0:
			var k: float = clampf(f.t / 0.30, 0.0, 1.0)
			at = (f.from as Vector3).lerp(f.spot, 1.0 - pow(1.0 - k, 2.0)) + Vector3(0, sin(PI * k) * 0.8, 0)
			if k >= 1.0:
				f.phase = 1
				f.t = 0.0
				G.world.bloom(f.spot, _wide() + 1.0)
		1:
			at += Vector3(0, sin(f.t * 5.0) * 0.08, 0)
			if f.t > _hangs():
				_back(f)
			_spring(f)
		2:
			var k: float = clampf(f.t / 0.34, 0.0, 1.0)
			at = (f.from as Vector3).lerp(h.middle(), k * k)
			if k >= 1.0:
				f.phase = 3
				_home(f)
				if u == h.right:
					snd("block_01", -9.0, 1.5)
				return
	f.at = at
	u.spin = 3.6
	u.glow_want = 0.5
	var big := _wide() / 2.35
	var up := Vector3.UP if f.phase == 1 else (Vector3.UP + ((f.spot as Vector3) - (f.from as Vector3)).normalized() * 0.8)
	u.global_transform = Umbrella.pointing(at - up.normalized() * 0.95, up, 1.10 * lerpf(1.0, big, 0.8))
	if u != h.right:
		u.tick(delta)
	G.fx.spark(at + Vector3(randfn(0, 0.5), 0, randfn(0, 0.5)), Vector3(randfn(0, 3), 1.5, randfn(0, 3)), 0.45, 0.09, Color("bfe4ff"), Fx.STREAK, 14.0, 1.5)
	var foot := at - Vector3(0, 1.0, 0)
	if h.lv("e") >= 3 and f.phase == 1:
		pull(foot, 6.0, 6.0, 0.7)
	f.hit -= delta
	if f.hit <= 0.0:
		f.hit = 0.30
		G.fx.slash(at + Vector3(0, -0.1, 0), randf() * TAU, _wide(), Hero.RAIN, 6.0, 0.0, 0.26, false, 0.35)
		if h.lv("e") >= 3 and f.phase == 1:
			G.fx.mark(Fx.WHIRL, foot, 5.2, Hero.RAIN, 0.5)
		if h.sweep(_wide(), 360.0, 0.62 if u == h.right else 0.36, {"at": foot, "knock": -1.6, "wet": true, "col": Hero.RAIN, "stop": 0.0}) > 0:
			snd("flurry_0%d" % randi_range(1, 3), -8.0, 1.2, at)


## Down on Rain while it spins in the air: up again.
func _spring(f: Dictionary) -> void:
	if h.vel.y > -0.5 or h.grounded or h.age < h._dried:
		return
	var d: Vector3 = h.global_position - f.spot
	if Vector2(d.x, d.z).length() < 1.6 and d.y > -0.7 and d.y < 0.7:
		h._dried = h.age + 0.3
		h.thrown_up(17.0)
		(f.u as Umbrella).want = 1.25
		G.fx.splash(f.spot, 22, 6.0)


## R: both open, he is a top.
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
	G.fx.canopy(h.global_position, r * 1.05, Hero.PAPER)
	G.fx.petals(h.middle(), Color("ffd0b0"), 26, 9.0, 1.0)
	G.fx.quake(0.3)
	G.world.bloom(h.global_position, r + 1.0)
	h.sweep(r, 360.0, strength, {"heavy": true, "knock": 5.0, "sun": true, "col": Hero.SUN, "stop": 0.12})
	snd("flurry_fan", -3.0, 0.95)
	snd("paper_great", -2.0, 1.1)


## C: a step, through a blow if it must be.
func dash(d: Vector3) -> void:
	h.dash_v = d * 22.0
	h.dash_t = 0.20
	h.untouchable = maxf(h.untouchable, 0.30)
	if not h.grounded:
		h.vel.y = maxf(h.vel.y, 2.0)
	_cut.clear()
	_red_next = h.age + 1.1
	G.fx.splash(h.global_position, 16, 5.0)
	for i in 8:
		G.fx.spark(h.middle() + Vector3(randfn(0, 0.3), randfn(0, 0.45), randfn(0, 0.3)), -d * randf_range(1, 6), 0.4, 0.13, Hero.RAIN, Fx.STREAK, 0.0, 2.0)
	snd("dash_0%d" % randi_range(1, 3), -3.0, 0.95)


## The second level: whoever he passes is cut and soaked.
func _step_through() -> void:
	if h.lv("c") < 2 or h.dash_t <= 0.0:
		return
	for m: Actor in near(h.global_position, 1.3):
		if not _cut.has(m):
			_cut.append(m)
			var way := h.dash_v.normalized()
			G.fx.gash(m.middle(), way * 1.9 + Vector3(0, 0.5, 0), Hero.RAIN, 0.16, 0.24)
			G.fx.splash(m.global_position + Vector3(0, 0.5, 0), 10, 5.0)
			h.strike_one(m, 0.8, {"wet": true, "col": Hero.RAIN, "way": way})
			snd("slice_0%d" % randi_range(1, 3), -8.0, 1.1)


func slipped() -> void:
	if h.age < _slip:
		return
	_slip = h.age + 1.2
	h.count("slip")
	h.charge(6.0)
	G.game.bend(0.30, 0.50)
	say("SLIPPED", Color("bfe9ff"), 1.2)
	G.fx.ring(h.middle(), Color("bfe9ff"), 1.0, 0.4, 2.6)
	snd("lantern_catch", 0.0, 1.3)


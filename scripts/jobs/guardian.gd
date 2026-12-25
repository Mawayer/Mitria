class_name Guardian
extends Job
## One great silver dome in both hands. Every blow it keeps off becomes THUNDER, up to three; his third blow, or a dive,
## lets it all out at once.

## name, reach, degrees, strength, push
const BLOWS := [["1", 3.7, 190.0, 1.9, 2.4], ["2", 3.7, 190.0, 1.9, 2.4], ["3", 3.3, 360.0, 3.3, 3.0]]
const MOST := 3

var thunder := 0
var shelter := {}             ## {at, r, left, long, node, strike, mend, t}
var _track: Array = []        ## the ground he ran over, still crackling: [at, until, next]
var _track_in := 0.0
var _rammed := []
var _crackle := 0.0
var _pull_in := 0.0


func begin() -> void:
	waits = {"e": 9.0, "r": 16.0, "c": 3.2}
	gives = 0.45
	covers_all = true
	stands = true


func clean() -> void:
	super()
	thunder = 0
	_track.clear()
	if not shelter.is_empty():
		_shut()


func busy() -> bool:
	return super() or not shelter.is_empty()


func most_dashes() -> int:
	return 2 if h.lv("c") >= 3 else 1


func pips() -> Array:
	return [thunder, MOST, Hero.BOLT]


func lasts(k: String) -> float:
	return clampf(shelter.left / shelter.long, 0.0, 1.0) if k == "r" and not shelter.is_empty() else 0.0


func store(n: int) -> void:
	var was := thunder
	thunder = mini(thunder + n, MOST)
	if thunder > was:
		h.charge(3.0)
		snd("zap_0%d" % randi_range(1, 3), -7.0, 0.9 + 0.12 * thunder)
		for i in 3:
			G.fx.zap(h.right.tip() + Vector3(randfn(0, 0.9), randf_range(0.6, 1.6), randfn(0, 0.9)), h.right.tip(), Hero.BOLT, 0.14, 0.22)


# ---------------------------------------------------------------- three heavy blows
func strike() -> void:
	var a: Array = BLOWS[h.chain % 3]
	var last: bool = a[0] == "3"
	var m: Dictionary = Moves.R["g_" + a[0]]
	h.leap_at(5.0, 1.9, 0.16)
	var rush := func() -> void:
		snd("swing_heavy_0%d" % randi_range(1, 3), -2.0, 0.78 if not last else 0.68)
		snd("cut_wide", -9.0, 0.8)
	h.start("strike", m.len, {"pose": a[0], "free": m.free, "events": [[maxf(m.hit - 0.07, 0.0), rush], [m.hit, _land.bind(a)]], "move": 0.18, "jumps": true})
	h.chain += 1
	h.chain_until = h.age + m.len + 1.0


func _land(a: Array) -> void:
	var last: bool = a[0] == "3"
	if not last:
		var side_ := h.dir().cross(Vector3.UP) * (-1.0 if a[0] == "1" else 1.0)
		var got := h.sweep(a[1], a[2], a[3], {"heavy": true, "knock": a[4], "stop": 0.09, "col": Hero.STEEL, "way": side_})
		if got > 0:
			snd("dome_0%d" % randi_range(1, 2), -4.0, randf_range(0.95, 1.1))
			G.fx.quake(0.16)
		_nudge(side_, got)
		return
	h.count("combo")
	slam(h.global_position + h.dir() * 1.7, a[1], a[3], 4.0)
	let_out(h.global_position + h.dir() * 1.9)


func _nudge(way: Vector3, got: int) -> void:
	if G.cam.fixed.is_empty():
		var right := G.cam.eye.global_basis.x
		var much := 0.14 * (1.0 if got > 0 else 0.45)
		G.cam.give(Vector2(way.dot(right), way.y) * much, -way.dot(right) * much * 0.16)


## The dome comes down on the ground.
func slam(at: Vector3, r: float, strength: float, lift: float, opts := {}) -> int:
	at.y = h.global_position.y
	G.fx.wave(at, r * 1.25, Hero.STEEL, 0.45)
	G.fx.crack(at, r * 0.95, Hero.BOLT, 1.3)
	G.fx.dust(at, 10, 1.2, Color(0.95, 0.96, 1.0, 0.55), 6.0)
	G.fx.splash(at, 18, 7.0)
	G.fx.star(at + Vector3(0, 0.5, 0), Color.WHITE, 2.2, 0.16)
	G.fx.quake(0.42)
	G.world.bloom(at, r + 1.0)
	snd("quake", 0.0, 0.85)
	snd("dome_0%d" % randi_range(1, 2), 0.0, 0.72)
	_nudge(Vector3.DOWN, 1)
	var o := {"at": at, "heavy": true, "knock": 3.0, "lift": lift, "stop": 0.12, "col": Hero.STEEL}
	o.merge(opts, true)
	return h.sweep(r, 360.0, strength, o)


## All the thunder he has, from one to the next.
func let_out(at: Vector3) -> void:
	if thunder <= 0:
		return
	var n := thunder
	thunder = 0
	h.count("thunder")
	say(["", "THUNDER", "THUNDER!", "THUNDERCLAP!"][n], Hero.BOLT, 1.0 + 0.2 * n)
	G.world.bolt = maxf(G.world.bolt, 0.25 + 0.15 * n)
	snd("thunder_0%d" % randi_range(1, 2), -1.0 + n, 1.15 - 0.10 * n)
	G.fx.zap(at + Vector3(randfn(0, 2), 15, randfn(0, 2)), at, Hero.BOLT, 0.30 + 0.06 * n, 0.30)
	chain(at, 2 + n * 2, 1.0 + 0.25 * n, 7.0 + n, 0.7)


## Lightning that leaps from one to the nearest one it has not touched.
func chain(at: Vector3, most: int, strength: float, leap: float, daze := 0.0) -> void:
	var from := at + Vector3(0, 0.6, 0)
	var been := []
	for i in most:
		var next: Actor = null
		for m: Actor in near(from, leap):
			if not been.has(m):
				next = m
				break
		if next == null:
			break
		been.append(next)
		later(0.05 * i, _leap.bind(from, next, strength, daze))
		from = next.middle()


func _leap(from: Vector3, m: Variant, strength: float, daze: float) -> void:
	if not is_instance_valid(m) or not m.alive:
		return
	G.fx.zap(from, m.middle(), Hero.BOLT, 0.24, 0.30)
	G.fx.zap(from, m.middle(), Color("fff2c0"), 0.12, 0.20)
	G.fx.star(m.middle(), Hero.BOLT, 1.4, 0.16)
	G.fx.burst(m.middle(), Hero.BOLT, 7, 9.0, 0.12, 0.28)
	var o := {"from": from, "knock": 1.0, "heavy": true, "col": Hero.BOLT}
	if daze > 0.0:
		o["daze"] = daze
	h.strike_one(m, strength, o)
	snd("zap_0%d" % randi_range(1, 3), -5.0, randf_range(0.9, 1.15), m.global_position)


func dived(r: float, fell_: float) -> void:
	slam(h.global_position, r + 0.6, 2.2 + fell_ * 0.15, 6.0)
	let_out(h.global_position)


# ---------------------------------------------------------------- the guard
func blocked(_blow: Dictionary, spot: Vector3) -> void:
	store(1)
	snd("dome_0%d" % randi_range(1, 2), -2.0, 1.15)
	G.fx.ring(spot, Hero.STEEL, 0.6, 0.25, 1.6)
	h.glyph.took()


func popped(_blow: Dictionary, spot: Vector3) -> void:
	store(MOST)
	h.glyph.took()
	snd("dome_01", 1.0, 0.95)
	for m: Actor in near(h.global_position, 5.0):
		G.fx.zap(spot, m.middle(), Hero.BOLT, 0.18, 0.26)


## Nothing lands on him under his shelter.
func saves(blow: Dictionary) -> bool:
	if not _under(h.global_position):
		return false
	var at: Vector3 = blow.get("at", h.global_position)
	var d := at - (shelter.at as Vector3)
	d.y = 0.0
	var spot: Vector3 = shelter.at + (d.normalized() if d.length() > 0.1 else h.dir()) * float(shelter.r) * 0.92 + Vector3(0, 1.6, 0)
	G.fx.star(spot, Hero.STEEL, 1.6, 0.2)
	G.fx.ring(spot, Hero.STEEL, 0.8, 0.3, 2.0)
	(shelter.node as Umbrella).open = 1.12
	snd("dome_0%d" % randi_range(1, 2), -3.0, 1.0, spot)
	h.count("sheltered")
	h.glyph.took()
	return true


func _under(p: Vector3) -> bool:
	return not shelter.is_empty() and shelter.t > 0.15 and Vector2(p.x - shelter.at.x, p.z - shelter.at.z).length() < shelter.r and p.y < shelter.at.y + 4.0


# ---------------------------------------------------------------- the skills
func use(k: String) -> void:
	match k:
		"q": _thunderhead()
		"e": _breathe()
		"r": _plant()


## Q: he leaps, the open dome catches the lightning, and he brings it down.
func _thunderhead() -> void:
	var l := h.lv("q")
	h.untouchable = 1.35
	G.cam.kick = 0.7
	var up := func() -> void:
		h.vel.y = 12.5
		h.grounded = false
		h.leap_at(8.0, 1.6, 0.0)
		h.lunge_t = 0.50 if h.lunge.length() > 0.1 else 0.0
		h.lunge *= 0.42
		snd("leap", -2.0, 0.8)
		G.fx.dust(h.global_position, 8, 0.8)
	var catch := func() -> void:
		var top := h.right.tip()
		G.world.bolt = 1.0
		for i in 3:
			G.fx.zap(top + Vector3(randfn(0, 3), 24, randfn(0, 3)), top, Hero.BOLT, 0.55 - 0.12 * i, 0.34)
		G.fx.star(top, Color("fff6d0"), 4.0, 0.22)
		G.fx.ring(top, Hero.BOLT, 1.4, 0.3, 3.0)
		G.fx.quake(0.4)
		snd("thunder_01", 1.0, 1.25)
	var fall := func() -> void:
		h.vel.y = -40.0
	var land := func() -> void:
		var at := h.global_position
		if l >= 3:
			thunder = MOST
		G.world.bolt = 1.0
		G.fx.beam(at, 2.2, 26.0, Hero.BOLT, 0.45, 1.1)
		G.fx.mark(Fx.SHELTER, at, 5.4, Hero.BOLT, 1.0)
		slam(at, 5.4, 10.5, 7.0, {"col": Hero.BOLT, "stop": 0.16, "daze": 2.5 if l >= 3 else 0.9})
		G.fx.quake(0.8)
		for i in 7:
			var a := TAU * i / 7.0 + randf() * 0.5
			G.fx.zap(at + Vector3(0, 0.3, 0), at + Vector3(cos(a), 0.05, sin(a)) * randf_range(3.6, 5.2), Hero.BOLT, 0.24, 0.42)
		h.count("thunder")
		snd("thunder_big", 3.0)
		if l >= 2:
			later(0.12, chain.bind(at, 9, 2.6, 12.0, 2.0 if l >= 3 else 0.0))
		if l >= 4:
			later(0.42, _roll.bind(at, 7.5))
			later(0.84, _roll.bind(at, 10.5))
	var m: Dictionary = Moves.R.g_head
	h.start("head", m.len, {"free": m.free, "firm": true, "events": [[0.16, up], [0.46, catch], [0.70, fall], [m.hit, land]], "tick": func(_d: float) -> void:
		if h.act.t > 0.40 and h.act.t < 0.70:
			h.vel.y = maxf(h.vel.y, -0.4)})
	snd("draw_in", -4.0, 1.7)


## A ring of thunder rolls out.
func _roll(at: Vector3, r: float) -> void:
	G.fx.wave(at, r, Hero.BOLT, 0.55)
	for i in 9:
		var a := TAU * i / 9.0 + randf() * 0.4
		var b := a + 0.6
		G.fx.zap(at + Vector3(cos(a), 0.05, sin(a)) * r * 0.75 + Vector3(0, 0.3, 0), at + Vector3(cos(b), 0.05, sin(b)) * r * 0.85 + Vector3(0, 0.3, 0), Hero.BOLT, 0.22, 0.34)
	G.fx.quake(0.35)
	h.sweep(r, 360.0, 2.6, {"at": at, "heavy": true, "knock": 4.0, "lift": 3.0, "col": Hero.BOLT, "stop": 0.05})
	snd("thunder_02", -1.0, 1.1, at)


## E: the open dome turns and breathes in; then it snaps shut on them.
func _breathe() -> void:
	var l := h.lv("e")
	var r := 6.5 if l < 2 else 9.0
	_pull_in = 0.0
	var draw := func(delta: float) -> void:
		var t: float = h.act.t
		if t < 0.14 or t > 0.90:
			h.right.spin = 0.0
			return
		h.right.spin = 3.0
		pull(h.global_position, r, 13.0, 1.3)
		_pull_in -= delta
		if _pull_in <= 0.0:
			_pull_in = 0.20
			G.fx.mark(Fx.WHIRL, h.global_position, r, Color("a8c8f4"), 0.75)
		for i in 2:
			var a := randf() * TAU
			var from := h.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(r * 0.5, r) + Vector3(0, randf_range(0.2, 2.2), 0)
			var way := h.right.tip() - from
			G.fx.spark(from, (way + Vector3(-way.z, 0, way.x) * 0.5) * 1.7, 0.45, 0.08, Color("dcebff") if i else Color("9fc0f0"), Fx.STREAK, 0.0, 0.6)
	var snap := func() -> void:
		var o := {"heavy": true, "knock": 2.5, "col": Hero.STEEL, "stop": 0.12}
		if l >= 2:
			o["daze"] = 1.7
		if l >= 4:
			o["lift"] = 10.0
			o["knock"] = 6.0
		var got := h.sweep(3.9, 360.0, 3.0 if l < 4 else 4.6, o)
		if l >= 3:
			store(got)
		var at := h.right.tip()
		G.fx.ring(at, Hero.STEEL, 1.4, 0.32, 3.0)
		G.fx.star(at, Color.WHITE, 2.4, 0.18)
		G.fx.wave(h.global_position, 4.4 if l < 4 else 6.0, Hero.STEEL, 0.4)
		G.fx.burst(at, Color("cfe0f8"), 20, 12.0, 0.14)
		G.fx.quake(0.35)
		G.world.bloom(h.global_position, 4.5)
		snd("dome_01", 1.0, 0.9)
		snd("paper_great", -2.0, 0.8)
	var m: Dictionary = Moves.R.g_breath
	h.start("breath", m.len, {"free": m.free, "events": [[m.hit, snap]], "move": 0.35, "tick": draw})
	snd("breath_in", 0.0)


## R: a great silver umbrella grows where he sets it down.
func _plant() -> void:
	var l := h.lv("r")
	var grow := func() -> void:
		if not shelter.is_empty():
			_shut()
		var at := h.global_position
		at.y = G.world.floor_at(at.x, at.y + 0.3, at.z, 1.5).x
		var r := 3.4 if l < 2 else 4.6
		var u := Umbrella.make("dome")
		h.add_child(u)
		u.top_level = true
		u.wakes_at = 0.5
		u.set_open(0.0)
		u.want = 1.0
		u.glow_want = 0.45
		var long := 4.2 if l < 2 else 6.5
		shelter = {"at": at, "r": r, "left": long, "long": long, "node": u, "strike": 0.3, "mend": 1.0, "t": 0.0, "level": l}
		G.fx.mark(Fx.SHELTER, at, r, Color("cfe0f8"), long)
		G.fx.wave(at, r * 1.3, Hero.STEEL, 0.5)
		G.fx.dust(at, 12, 1.0, Color(0.95, 0.96, 1.0, 0.55), 6.0)
		G.fx.quake(0.35)
		G.world.bloom(at, r + 1.0)
		snd("dome_02", 1.0, 0.65)
		snd("paper_great", 0.0, 0.7)
		_place_shelter(0.0)
	var m: Dictionary = Moves.R.g_plant
	h.start("plant", m.len, {"free": m.free, "events": [[m.hit, grow]], "move": 0.2})
	snd("swing_heavy_02", -3.0, 0.7)


func _place_shelter(delta: float) -> void:
	var u: Umbrella = shelter.node
	var k := clampf(shelter.t / 0.32, 0.0, 1.0)
	var size: float = float(shelter.r) / 0.92 * lerpf(0.25, 1.0, 1.0 - pow(1.0 - k, 3.0)) * (1.0 + 0.10 * sin(PI * k))
	if shelter.left < 0.25:
		size *= maxf(shelter.left / 0.25, 0.05)
	var sway := Vector3(0.03 * sin(h.age * 1.3), 1.0, 0.03 * cos(h.age * 1.1))
	u.global_transform = Umbrella.pointing(shelter.at + Vector3(0, 0.03 * size, 0), sway, size, h.age * 0.25)
	u.gauze(0.80 * smoothstep(0.35, 0.75, shelter.t))
	u.tick(delta)


func _shut() -> void:
	(shelter.node as Node).queue_free()
	shelter = {}


func _in_shelter(delta: float) -> void:
	shelter.t += delta
	shelter.left -= delta
	var at: Vector3 = shelter.at
	var r: float = shelter.r
	if shelter.level >= 3:
		shelter.strike -= delta
		if shelter.strike <= 0.0:
			shelter.strike = 0.55
			var who := near(at, r + 2.2)
			var top := at + Vector3(0, r * 1.10, 0)
			for i in mini(who.size(), 2):
				var m: Actor = who[i]
				G.fx.zap(top, m.middle(), Hero.BOLT, 0.22, 0.28)
				h.strike_one(m, 0.75, {"from": at, "knock": 3.0, "col": Hero.BOLT, "daze": 0.35})
				snd("zap_0%d" % randi_range(1, 3), -6.0, 1.0, at)
	if shelter.level >= 4 and _under(h.global_position):
		shelter.mend -= delta
		if shelter.mend <= 0.0:
			shelter.mend = 1.5
			h.mend(0.5)
	if shelter.left <= 0.0:
		if shelter.level >= 4:
			G.world.bolt = 0.8
			G.fx.zap(at + Vector3(0, 24, 0), at, Hero.BOLT, 0.5, 0.34)
			_roll(at, 8.0)
			snd("thunder_big", 0.0, 1.1, at)
		else:
			G.fx.ring(at + Vector3(0, r, 0), Hero.STEEL, 1.6, 0.4, 2.6)
		G.fx.petals(at + Vector3(0, r, 0), Color("dfe9f7"), 24, 6.0, r * 0.5)
		_shut()
		return
	_place_shelter(delta)


## C: behind the open dome, and whoever stands there comes along.
func dash(d: Vector3) -> void:
	h.dash_v = d * 18.0
	h.dash_t = 0.40 if h.lv("c") < 2 else 0.55
	h.untouchable = maxf(h.untouchable, h.dash_t + 0.08)
	_rammed.clear()
	_track_in = 0.0
	G.fx.dust(h.global_position, 10, 0.7, Color(0.93, 0.86, 0.80, 0.5), 5.0)
	G.fx.quake(0.15)
	snd("bash", -4.0, 0.8)
	snd("dash_01", -4.0, 0.7)


func _ram(delta: float) -> void:
	var way := h.dash_v.normalized()
	var front := h.global_position + way * 1.1
	for m: Actor in near(front, 1.5):
		if not _rammed.has(m):
			_rammed.append(m)
			var o := {"heavy": true, "way": way, "col": Hero.STEEL}
			if h.lv("c") >= 2:
				o["daze"] = 1.6
			h.strike_one(m, 1.5, o)
			G.fx.ring(m.middle(), Hero.STEEL, 0.9, 0.25, 2.0)
			G.fx.quake(0.25)
			snd("dome_0%d" % randi_range(1, 2), -2.0, 0.95)
		if m.alive and m.pullable():
			m.shove = h.dash_v * (1.02 if not m.heavy else 0.75)
	G.fx.spark(h.middle() + way * 1.2 + Vector3(randfn(0, 0.5), randfn(0, 0.5), randfn(0, 0.5)), -way * randf_range(4, 9), 0.3, 0.11, Color.WHITE, Fx.STREAK, 0.0, 2.0)
	if h.lv("c") >= 4:
		_track_in -= delta
		if _track_in <= 0.0:
			_track_in = 0.075
			_track.append([h.global_position, h.age + 3.2, h.age + 0.1 + randf() * 0.4])


func step(delta: float) -> void:
	super(delta)
	if h.dash_t > 0.0 and h.alive:
		_ram(delta)
	if not shelter.is_empty():
		_in_shelter(delta)
	for s: Array in _track:
		if h.age > s[2]:
			s[2] = h.age + 0.45
			var a := randf() * TAU
			var o := Vector3(cos(a), 0.0, sin(a)) * 0.9
			G.fx.zap(s[0] + o + Vector3(0, 0.1, 0), s[0] - o + Vector3(0, randf_range(0.1, 0.9), 0), Hero.BOLT, 0.13, 0.30)
			if h.sweep(1.2, 360.0, 0.45, {"at": s[0], "col": Hero.BOLT, "stop": 0.0, "daze": 0.3}) > 0:
				snd("zap_0%d" % randi_range(1, 3), -10.0, 1.2, s[0])
	_track = _track.filter(func(s: Array) -> bool: return h.age < s[1])
	# what he has caught crackles round the dome
	_crackle -= delta
	if thunder > 0 and _crackle <= 0.0 and h.armed:
		_crackle = randf_range(0.10, 0.45) / thunder
		var u := h.right
		var on := u.global_position.lerp(u.tip(), randf_range(0.35, 0.8))
		G.fx.zap(on + Vector3(randfn(0, 0.3), randfn(0, 0.3), randfn(0, 0.3)), u.tip() + Vector3(randfn(0, 0.12), randfn(0, 0.12), randfn(0, 0.12)), Hero.BOLT, 0.07 + 0.02 * thunder, 0.20)

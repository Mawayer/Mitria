class_name CheckSchool
extends RefCounted
## Plays the first lessons the way they are taught: he reads the line, then does what it says, no more. For the check
## (--check=school), the pictures and the film; `c` is check.gd.

var c: Node
var s: School
var think := 0.0              ## how long he reads a line before he does it
var lasted := {}              ## step -> seconds
var stuck := ""               ## the first step he could not do
var _reading := 0.0
var _was := -1
var _thrown := false


func _init(check: Node, reads := 0.0) -> void:
	c = check
	s = G.game.school
	think = reads


# ---------------------------------------------------------------- somebody who is new here
## One frame of him at whatever lesson is on.
func play(delta: float) -> void:
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	if G.args.has("trace") and Engine.get_process_frames() % 15 == 0:
		print("%s t%.1f at %.1v v %.1v ground %s foes %d act %s aim %.1v" % [s.STEPS[s.step_][0], s.t, h.global_position, h.vel, h.grounded, G.game.foes.size(), h.act.get("name", ""), s.aim])
	if not s.veil.is_empty() or s._vow >= 0.0:
		return
	if G.game.roam.talking:
		var r: Roam = G.game.roam
		if r.line_t > String(r.lines[r.at_line]).length() / 42.0 + (0.25 if think <= 0.0 else String(r.lines[r.at_line]).length() / 22.0):
			s.use()
		return
	if s.step_ != _was:
		_was = s.step_
		_reading = think
	_reading -= delta
	if _reading > 0.0 or s.done >= 0.0 and s.STEPS[s.step_][0] not in ["cut", "three", "fight", "big", "mix"]:
		return
	match s.STEPS[s.step_][0]:
		"look", "court": _walk(s.aim, 0.8)
		"cranes":
			for k: Array in G.world.cranes:
				if k[2] and s.aim != Vector3.INF and Vector2(k[1].x - s.aim.x, k[1].z - s.aim.z).length() < 0.1:
					var at: Vector3 = k[0].global_position
					_walk(at, 0.2)
					var up: float = at.y - h.middle().y
					if h.flat_to(at).length() < 1.2 and up > 0.9 and (h.grounded or h.vel.y < 1.0 and h.jumps < 2):
						h.auto.press = ["jump"]
		"haru", "again":
			var f: Folk = G.world.folk[0 if s.at_step("haru") else 1]
			_walk(f.global_position, 2.0)
			if s.near.get("who") == f:
				h.auto.want = Vector3.ZERO
				s.use()
		"jump":
			var over := h.global_position.z < 40.6 and h.global_position.z > 35.0
			_walk(Stand.STONE_ISLE if absf(h.global_position.x) < 1.2 or over else Vector3(0, 0, 42.0), 0.3)
			h.auto.hold = over
			if over and (h.grounded or h.vel.y < -1.0 and h.jumps > 0):
				h.auto.press = ["jump"]
		"glide":
			var z := h.global_position.z
			if h.grounded:
				_thrown = false
			elif h.vel.y > 9.0 and h.global_position.y > 1.3:
				_thrown = true
			var up := _thrown
			_walk(Vector3(0, 0, 13.0) if up or z < 27.0 else Stand.STONE_ISLE, 0.2)
			h.auto.hold = h.vel.y < 1.0 and h.global_position.y > 1.6
			if h.grounded and z > 28.0 and h.flat_to(Stand.STONE_ISLE).length() < 3.2:
				h.auto.press = ["jump"]
		"dash":
			if s.aim != Vector3.INF:
				_walk(s.aim, 0.5)
				h.auto.aim = Vector3.FORWARD
				if h.flat_to(s.aim).length() < 0.6 and h.cool.shift <= 0.0 and h.dash_t <= 0.0:
					h.auto.want = Vector3.FORWARD
					h.auto.press = ["shift"]
		"fly":
			var crane := Vector3.INF
			for k: Array in G.world.cranes:
				if k[2] and (crane == Vector3.INF or h.flat_to(k[0].global_position).length() < h.flat_to(crane).length()):
					crane = k[0].global_position
			if h.grounded:
				_thrown = false
			elif h.vel.y > 12.0:
				_thrown = true
			if _thrown and crane != Vector3.INF:
				_walk(crane, 0.2)
				h.auto.hold = h.vel.y < 1.0
				if h.vel.y < 0.0 and h.jumps < 2 and crane.y > h.middle().y + 0.2:
					h.auto.press = ["jump"]
			elif not _thrown:
				var pad := Vector3.INF
				for p: Array in G.world.springs:
					if pad == Vector3.INF or h.flat_to(p[0][0]).length() < h.flat_to(pad).length():
						pad = p[0][0]
				_walk(pad, 0.2)
				if h.grounded and h.flat_to(pad).length() < 3.0 and h.global_position.y < pad.y - 0.3:
					h.auto.press = ["jump"]
		"cut", "three", "fight", "big", "mix": _hit(delta)
		"dive":
			var near := _nearest()
			if near:
				_walk(near.global_position, 0.9)
				if h.flat_to(near.global_position).length() < 2.4:
					if h.grounded and not h.busy():
						h.auto.press = ["jump"]
					elif not h.grounded and h.vel.y < 1.0:
						h.auto.press = ["strike"]
		"dodge", "two": _be_gone()
		"block":
			_face()
			h.auto.guard = true
		"gust":
			_face()
			var close: int = h.job.near(h.global_position + h.dir() * 2.6, 3.6).size()
			if close >= 2 and h.cool.e <= 0.0:
				h.auto.press = ["e"]
		"choose":
			var p: Vector3 = G.world.shown["guardian"][1]
			_walk(p, 2.6)
			if s.near.get("do") == "card":
				h.auto.want = Vector3.ZERO
				s.use()


func _walk(at: Vector3, near: float) -> void:
	var h: Hero = G.hero
	if at == Vector3.INF:
		return
	var d := h.flat_to(at)
	if d.length() > near:
		h.auto.want = d.normalized()
		h.auto.aim = d.normalized()
		G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-d.x, -d.z), 0.07)


func _nearest() -> Actor:
	var h: Hero = G.hero
	var near: Actor
	for f: Actor in G.game.foes:
		if f.alive and (near == null or h.flat_to(f.global_position).length() < h.flat_to(near.global_position).length()):
			near = f
	return near


func _face() -> void:
	var near := _nearest()
	if near:
		var d := G.hero.flat_to(near.global_position)
		G.hero.auto.aim = d.normalized()
		G.cam.yaw = lerp_angle(G.cam.yaw, atan2(-d.x, -d.z), 0.07)
	elif s.aim != Vector3.INF:
		_walk(s.aim, 2.0)


func _hit(delta: float) -> void:
	var h: Hero = G.hero
	var near := _nearest()
	if near == null:
		_walk(s.aim if s.aim != Vector3.INF else Stand.RING_AT, 2.0)
		return
	if s.at_step("fight") or s.at_step("big") or s.at_step("mix"):
		# he keeps his umbrella open while one is in the air
		for f: Actor in G.game.foes:
			if f is Foe and f.alive and f.danger(h.global_position) < 0.35:
				h.auto.guard = true
				h.auto.aim = h.flat_to(f.global_position).normalized()
				return
	if s.at_step("three") and G.game.foes.size() == 3:
		near = G.game.foes[1]  # in front of the middle one
	_walk(near.global_position, 1.9)
	h.auto.aim = h.flat_to(near.global_position).normalized()
	h.auto.both = h.flat_to(near.global_position).length() < 2.8


## Out of the circle: away from where it comes down, with a dash if it is late.
func _be_gone() -> void:
	var h: Hero = G.hero
	_face()
	var f: Foe
	for o: Foe in s.pupils:
		if is_instance_valid(o) and o.state in ["wind", "leap"] and (f == null or f.state == "wind"):
			f = o
	if f != null:
		var d := -h.flat_to(f.global_position).normalized()
		var side := d.cross(Vector3.UP)
		var mid := h.flat_to(Stand.RING_AT)
		h.auto.want = (side * (1.0 if side.dot(mid) > 0.0 else -1.0) + mid.normalized() * 0.3).normalized()
		if f.state == "wind" and f.t > 0.45 and h.cool.shift <= 0.0 and h.dash_t <= 0.0:
			h.auto.press = ["shift"]
	elif h.flat_to(Stand.RING_AT).length() > 8.0:
		h.auto.want = h.flat_to(Stand.RING_AT).normalized()


## A trial fight, the way its three hints say.
func trial(delta: float) -> void:
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	if not s.veil.is_empty() or not h.alive:
		return
	var little: Ward = G.game.ward
	var near := _nearest()
	var hint: String = s.fight().hints[s.hint][0] if s.hint < s.fight().hints.size() else ""
	match h.id:
		"duelist":
			if near:
				c._as_taught(delta)
				for f: Actor in G.game.foes:
					if f is Foe and f.alive and f.danger(h.global_position) < 0.25:
						h.auto = {"want": h.flat_to(f.global_position).normalized().cross(Vector3.UP), "press": ["shift"], "aim": h.flat_to(f.global_position).normalized()}
		"guardian":
			if not is_instance_valid(little) or near == null:
				return
			var full: bool = (h.job as Guardian).thunder > 0
			var off := h.flat_to(near.global_position)
			if h.flat_to(little.global_position).length() > 2.6 and off.length() > 3.2:
				_walk(little.global_position, 1.6)
			h.auto.aim = off.normalized()
			if hint == "e" and h.cool.e <= 0.0 and off.length() < 6.0:
				h.auto.press = ["e"]
			elif full and off.length() < 3.4:
				h.auto.both = true
			elif full or G.game.foes.size() == 1 and hint == "":
				h.auto.want = off.normalized() if off.length() > 2.6 else Vector3.ZERO
				h.auto.both = off.length() < 3.4
			else:
				h.auto.guard = true
		"maiden":
			if hint == "touched" and is_instance_valid(little):
				h.auto.aim = (little.middle() - h.middle()).normalized()
				if h.cool.rmb <= 0.0:
					h.auto.press = ["rmb"]
			elif hint == "mend" and is_instance_valid(little):
				_walk(little.global_position, 1.4)
				if h.flat_to(little.global_position).length() < 1.8 and h.cool.e <= 0.0:
					h.auto.press = ["e"]
				elif near:
					h.auto.both = true
					h.auto.aim = h.flat_to(near.global_position).normalized()
			elif near:
				c._as_taught(delta)


# ---------------------------------------------------------------- the check
func _until(done: Callable, most: float, each := Callable()) -> float:
	var t := 0.0
	while not done.call() and t < most:
		await c.get_tree().process_frame
		var d: float = c.get_process_delta_time()
		t += d
		if each.is_valid():
			each.call(d)
	G.hero.auto = {"want": Vector3.ZERO}
	return t


## A save nobody has played on.
static func newborn() -> void:
	G.saved.stand = false
	G.saved.lessons = false
	G.saved.tried = []
	G.saved.job = "duelist"
	for id: String in Skills.ORDER:
		G.saved.jobs[id] = Skills.fresh()


func lessons(most := 70.0) -> float:
	var all := 0.0
	for k in range(s.step_, School.STEPS.size()):
		var t := await _until(func() -> bool: return s.step_ > k or s.card != "", most, play)
		lasted[School.STEPS[k][0]] = snappedf(t, 0.1)
		all += t
		if t >= most and stuck == "":
			stuck = School.STEPS[k][0]
			return all
	return all


func one_trial(id: String, most := 150.0) -> float:
	return await _until(func() -> bool: return s.trial == "", most, trial)


func rules() -> void:
	var g: Game = G.game
	newborn()
	c.main.title()
	await c.wait(0.3)
	var kept := JSON.stringify(G.saved.jobs)
	G.saved.lessons = true
	G.hud.press("play")
	await c.wait(0.4)
	c.ok("who has done the lessons but taken no umbrella yet comes back to the three", s.here() and s.step_ == School.number_of("choose"))
	G.saved.lessons = false
	c.main.title()
	await c.wait(0.3)
	G.hud.press("play")
	await c.wait(0.4)
	c.ok("the first Play leads to the Umbrella Stand", s.here() and G.world.id == "stand" and G.hero == g.novice, "%s, %s" % [g.state, G.hero.id])
	c.ok("he is a Novice with one plain umbrella", G.hero.held().size() == 1 and G.hero.about.name == "Novice")
	c.ok("somebody new cannot skip it", not s.may_skip())
	# off the edge: it costs nothing
	G.hero.auto = {"want": Vector3.RIGHT}
	var hearts: float = G.hero.hp
	await _until(func() -> bool: return G.hero.global_position.y < -2.0, 5.0, func(_d: float) -> void: G.hero.auto = {"want": Vector3.RIGHT})
	var back := await _until(func() -> bool: return G.hero.grounded and G.hero.global_position.y > -0.8, 8.0)
	c.ok("falling off costs nothing and brings him back", back < 7.0 and G.hero.hp >= hearts, "%.1f s, %.1f of %.1f hearts" % [back, G.hero.hp, hearts])
	var all := await lessons()
	c.ok("every lesson can be done the way it is taught", stuck == "", "stuck at %s" % stuck if stuck else str(lasted))
	c.ok("and he ends before an umbrella", s.card != "" and G.hud.open == "card", "%.0f s, played without a pause" % all)
	for id: String in Skills.ORDER:
		G.hud.press("look:" + id)
		await c.wait(0.3)
		c.ok("%s: the card shows who he would be" % id, s.card == id and g.trio[id].visible and not g.novice.visible)
		G.hud.press("try")
		await c.wait(1.2)
		c.ok("%s: the trial begins" % id, s.trial == id and G.hero == g.trio[id] and G.hero.level.values().max() == 1)
		var t := await one_trial(id)
		c.ok("%s: the trial can be won the way its hints say" % id, t < 120.0 and s.trial == "", "%.0f s, hearts left %.1f" % [t, g.trio[id].hp])
		c.ok("%s: and he is back before the umbrella" % id, s.card == id and G.saved.tried.has(id) and G.hero == g.novice, str(G.saved.tried))
		await c.wait(0.8)
	# again: a fight can be played as often as he likes, and broken off
	G.hud.press("try")
	await c.wait(1.2)
	var again := s.trial == "maiden"
	G.hud.menu()
	await c.wait(0.1)
	G.hud.press("court")
	await c.wait(1.3)
	c.ok("a trial can be fought again, and broken off", again and s.trial == "" and s.card == "maiden")
	c.ok("nothing of all this is kept by a class", JSON.stringify(G.saved.jobs) == kept)
	# not yet, then the choice
	G.hud.press("step")
	await c.wait(0.3)
	c.ok("he can step back and look at the others", s.card == "" and G.hero.visible and G.hero.steer and G.hud.open == "")
	s.look_at("guardian")
	await c.wait(0.3)
	G.hud.press("take")
	await c.wait(5.4)
	c.ok("he takes one, and arrives in Parasol", g.state == "roam" and G.world.id == "city" and G.hero == g.trio.guardian and G.hero.visible and G.hero.steer, "%s, %s, %s" % [g.state, G.world.id, G.hero.id])
	c.ok("on the quay, where his story begins", G.hero.flat_to(Roam.QUAY).length() < 3.0 and g.roam.tale.who() == "haru")
	c.ok("and that is kept", G.saved.stand and G.saved.job == "guardian" and G.saved.jobs.guardian.begun and not G.saved.jobs.duelist.begun)
	# in the meadow only what he has not yet learned
	g.roam.arrive("meadow", Vector3(1.5, 0, 25.0), Vector3.FORWARD)
	c.ok("the field lesson leaves out what the trial taught", g.state == "lesson" and g.lesson.map(func(l: Array) -> String: return l[0]) == ["r", "shift", "q"], str(g.lesson.map(func(l: Array) -> String: return l[0])))
	g.skip()
	# another class later
	c.main.title()
	await c.wait(0.2)
	G.hud.press("job:maiden")
	G.hud.press("play")
	c.ok("a later character may choose what of it he wants", G.hud.open == "new")
	G.hud.press("school")
	await c.wait(0.5)
	c.ok("the lessons are there again, and can be skipped", s.here() and s.may_skip() and s.step_ == 0)
	s.skip()
	await c.wait(1.4)
	c.ok("skipping leads to the three umbrellas", s.step_ == School.number_of("choose") and G.world.id == "stand" and G.hero.global_position.z < -28.0)
	c.main.title()
	await c.wait(0.2)
	c.ok("from there back to the title: his class is his again", G.hero == g.trio.maiden and g.novice.visible == false)
	G.hud.press("play")
	G.hud.press("straight")
	await c.wait(0.5)
	c.ok("or straight to Parasol", g.state == "roam" and G.world.id == "city" and G.saved.jobs.maiden.begun)
	c.main.title()
	await c.wait(0.2)
	G.hud.press("play")
	await c.wait(0.4)
	c.ok("and never asked again", G.hud.open == "" and g.state == "roam")
	await _left_early("guardian", "title")
	await _left_early("duelist", "city")
	_saves()
	c.ok("every sound has a file", Snd.missing().is_empty(), str(Snd.missing()))


## A trial fight left through the pause menu, with somebody he is not just now: that one has his own levels again, and
## what he learns later is kept.
func _left_early(id: String, way: String) -> void:
	var g: Game = G.game
	c.main.title()
	await c.wait(0.2)
	var other: bool = G.saved.job != id
	G.hud.press("trials")
	await c.wait(0.5)
	s.look_at(id)
	await c.wait(0.3)
	G.hud.press("try")
	await c.wait(1.2)
	var tried: bool = s.trial == id
	G.hud.menu()
	await c.wait(0.1)
	G.hud.press(way)
	await c.wait(1.3)
	c.ok("%s: a trial can be left through the menu (%s)" % [id, way], other and tried and not s.here() and g.state == ("title" if way == "title" else "roam"), g.state)
	# later he plays that one, and a doll makes him better
	c.main.title()
	await c.wait(0.2)
	G.hud.press("job:" + id)
	G.hud.press("play")
	if G.hud.open == "new":
		G.hud.press("straight")
	await c.wait(0.5)
	var had := int(G.saved.jobs[id].levels.q)
	g._take("q", G.hero.global_position)
	var file: Variant = JSON.parse_string(G.written)
	var now := int(file.jobs[id].levels.q) if file is Dictionary else 0
	c.ok("%s: and what he learns after that is kept" % id, G.hero.id == id and G.hero.lv("q") == had + 1 and now == had + 1, "Q was %d; he has %d, the file has %d" % [had, G.hero.lv("q"), now])


## Saves from before there was a Stand.
func _saves() -> void:
	var was := G.saved.duplicate(true)
	var old := {"job": "guardian", "awake": [], "walked": true, "jobs": {"guardian": {"storm": 1, "taught": true, "levels": {}, "tale": {"m": 1, "s": 0, "did": [], "owed": 0, "won": 0}}}}
	newborn()
	G.saved.jobs = old.jobs.duplicate(true)
	G.saved.job = "guardian"
	G.mend_save(old)
	c.ok("whoever played before is not sent back to school", G.saved.stand and G.saved.jobs.guardian.begun and not G.saved.jobs.maiden.begun)
	newborn()
	G.mend_save({})
	c.ok("and somebody new is", not G.saved.stand and not G.saved.jobs.duelist.begun)
	G.saved = was


## How long all of it is for somebody who reads every line and every card, and then needs no second try.
func paced() -> void:
	newborn()
	c.main.title()
	G.hud.press("play")
	var all := await lessons(90.0)
	var fights := 0.0
	var cards := 0.0
	for id: String in Skills.ORDER:
		s.look_at(id)
		var words := 0
		for k: String in Skills.grows(id):
			words += (Skills.JOBS[id][k].levels[0] as String).split(" ").size() + 2
		cards += words / 3.3 + 4.0
		await c.wait(0.3)
		G.hud.press("try")
		await c.wait(1.2)
		fights += await one_trial(id)
		await c.wait(0.8)
	c.ok("all of it, at a reader's pace", stuck == "", "lessons %.0f s, three trials %.0f s, reading three cards about %.0f s: %.1f minutes" % [all, fights, cards, (all + fights + cards) / 60.0])


# ---------------------------------------------------------------- pictures
## Each lesson while he is at it: --shots=school, --steps=dodge,gust for some of them, --trials for the three fights
## (--steps=none --trials=maiden: only hers).
func pictures() -> void:
	newborn()
	c.main.title()
	await c.wait(1.2)
	await c.snap("school_title")
	G.hud.press("play")
	var only: Array = Array(String(G.args.get("steps", "")).split(",", false))
	var into := {"look": 1.0, "cranes": 1.4, "haru": 2.2, "jump": 0.75, "glide": 2.6, "dash": 0.9, "cut": 2.6, "three": 0.7, "dive": 0.5, "dodge": 2.6, "two": 3.2, "block": 3.0, "gust": 3.4, "fight": 6.0, "fly": 3.0, "big": 3.6, "mix": 9.0, "court": 2.2, "again": 1.6}
	var taken := {}
	while s.card == "" and only != ["none"]:
		await c.get_tree().process_frame
		var now: String = School.STEPS[s.step_][0]
		if not only.is_empty() and not only.has(now):
			var next := s.step_
			while next < School.STEPS.size() - 1 and not only.has(School.STEPS[next][0]):
				next += 1
			if not only.has(School.STEPS[next][0]):
				break
			s._away_with_them()
			var spot: Vector3 = {"dash": Vector3(0, 0, 17), "court": Vector3(0, 0, -16), "again": Vector3(0, 0, -30), "glide": Vector3(1.8, 0, 33), "jump": Vector3(0, 0, 42), "haru": Vector3(0, 0, 47), "cranes": Vector3(0, 0, 53)}.get(School.STEPS[next][0], Stand.RING_AT + Vector3(0, 0, 6))
			s._set_down(spot)
			s._start(next)
			continue
		play(c.get_process_delta_time())
		if into.has(now) and s.t > into[now] and not taken.has(now):
			taken[now] = true
			await c.snap("school_" + now)
	if G.args.has("trials"):
		for id: String in Skills.ORDER:
			if G.args.trials is String and G.args.trials in Skills.ORDER and G.args.trials != id:
				continue
			s._begin_fight(id)
			var at := [2.2, 6.5, 12.0, 20.0]
			while s.trial != "" and s._won < 1.4:
				await c.get_tree().process_frame
				trial(c.get_process_delta_time())
				if not at.is_empty() and s.clock > at[0] - 1.0:
					await c.snap("trial_%s_%d" % [id, 4 - at.size()])
					at.pop_front()
			await c.snap("trial_%s_won" % id)


# ---------------------------------------------------------------- the film
## The tutorial in under two minutes: some of the lessons, a part of each trial, the choice, and the first glyph.
func film() -> void:
	var g: Game = G.game
	newborn()
	c.main.title()
	await c.wait(3.2)
	G.hud.press("play")
	await _live("look", 3.0)
	await _live("cranes", 6.0)
	await _live("jump", 2.6)
	await _live("glide", 5.0)
	await _live("dash", 4.2)
	await _live("three", 3.6)
	await _live("dodge", 6.0)
	await _live("gust", 6.5)
	await _live("fly", 8.0)
	await _live("mix", 9.0)
	await _live("court", 4.6)
	s._away_with_them()
	s._start(School.number_of("choose"))
	s._set_down(Vector3(0, 0, -36))
	await c.wait(0.8)
	for id: String in Skills.ORDER:
		s.look_at(id)
		await c.wait(3.0)
		G.hud.press("try")
		await c.wait(0.9)
		await _until(func() -> bool: return s.clock > 2.0, 6.0, trial)
		await _until(func() -> bool: return s.trial == "", 11.0, trial)
		if s.trial != "":
			s.behind(s._back_to.bind(id))
			await c.wait(1.0)
	s.look_at("duelist")
	await c.wait(1.4)
	G.hud.press("take")
	await c.wait(9.0)
	# later, in the first field: the chest
	var r: Roam = g.roam
	g.book().taught = true
	g.book().tale.m = Tale.index("chest")
	g.book().tale.s = 1
	r.arrive("meadow", Vector3(2.2, 0, 2.2), Vector3(-0.2, 0, -1))
	for p: Dictionary in r.packs.duplicate():
		if p.k == 8:
			r.packs.erase(p)
	var h: Hero = G.hero
	h.auto = {"want": Vector3.ZERO}
	await c.wait(1.0)
	await _until(func() -> bool: return r.near.get("do", "") == "chest", 4.0, func(_d: float) -> void: h.auto = {"want": h.flat_to(G.world.on_land(Roam.CHEST.x, Roam.CHEST.y)).normalized() * 0.7})
	await c.wait(0.8)
	r.use()
	await c.wait(4.2)
	G.hud.press("glyphs")
	await c.wait(2.4)
	G.hud.press("sew:rain")
	await c.wait(1.6)
	G.hud.press("back")
	r.arrive("meadow", Vector3(-6, 0, 7), Vector3(-0.8, 0, -0.5))
	G.banner.emit("", "", Color.WHITE)
	await _until(func() -> bool: return h.glyph.puddles.size() > 1, 14.0, func(d: float) -> void:
		h.hp = h.max_hp
		c._as_taught(d))
	await c.wait(1.8)


## This lesson as he plays it, for so long.
func _live(id: String, most: float) -> void:
	var k := School.number_of(id)
	if s.step_ != k:
		s._away_with_them()
		var spot: Vector3 = {"look": Vector3(0, 0, 56), "cranes": Vector3(0, 0, 53), "jump": Vector3(0, 0, 42), "glide": Vector3(1.8, 0, 33), "dash": Vector3(0, 0, 17), "court": Vector3(0, 0, -16)}.get(id, Stand.RING_AT + Vector3(0, 0, 6))
		if id != "glide" or G.hero.flat_to(spot).length() > 4.0:
			s._set_down(spot)
		s._start(k)
	await _until(func() -> bool: return s.step_ > k, most, play)

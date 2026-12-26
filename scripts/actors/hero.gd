class_name Hero
extends Actor
## Whoever he is: how he walks, jumps, glides, blocks, takes blows and deals them, and how his body shows it.
## What belongs to his class alone, the combo and the skills, is in scripts/jobs/.
## Nothing here asks for the perfect moment: a guard holds whenever it is up, and Shift is always out of reach.

const SPRINT := 1.38          ## times his run
const JUMP := 11.2
const SUN := Color("ff7340")
const RAIN := Color("58b2ff")
const WARM := Color("ffd27a")
const PAPER := Color("ff4a30")
const PALE := Color("f2f7ff")  ## a plain cut. Blue is kept for what soaks, red for what bursts
const STEEL := Color("d4e0f4")
const EARTH := Color("6b4a2e")     ## ground that breaks
const BOLT := Color("ffdc5a")
const LIGHT := Color("ffe9a0")
const LEAF := Color("8fe6a0")
const INKS := {"plain": PALE, "gold": Color("ffeccb"), "silver": Color("dcecff"), "dew": Color("a9d8ff"), "rain": RAIN, "sun": SUN, "warm": WARM, "steel": STEEL, "bolt": BOLT, "light": LIGHT}
const STAYS := {"plain": 0.21, "gold": 0.21, "silver": 0.21, "dew": 0.24, "rain": 0.20, "sun": 0.20, "warm": 0.20, "steel": 0.24, "bolt": 0.32, "light": 0.22}  ## seconds a bit of paint hangs in the air
const MARKED := 1.35          ## Twin Mark: how much harder his own blades hit the one he marked
const EDGE := 1.15            ## Sacred Edge: how much harder everyone strikes who has it
const GRIP := {"LeftHand": [Vector3(0.0342, 0.055, -0.025), Vector3(0, 90, 90)], "RightHand": [Vector3(-0.038, 0.055, -0.025), Vector3(0, 90, 90)]}

const FRESH := {"e": 0.0, "r": 0.0, "c": 0.0, "shift": 0.0, "rmb": 0.0}

var id := "duelist"           ## which class
var about := {}               ## its line in Skills.JOBS
var job: Job
var level := Skills.first()
var left: Umbrella            ## what each hand holds; the left one only for the Duelist
var right: Umbrella
var glyph := Glyphs.new()     ## what the word sewn into his umbrella does
var roof: Umbrella            ## the Duelist's: his blades have no paper, so he glides under a folded one from his back
var cover: Umbrella           ## the one that opens to block and to glide
var want := Vector3.ZERO      ## where to go, 0 to 1
var aim := Vector3.FORWARD    ## where to strike
var target: Actor
var locked: Actor
var steer := true
var auto := {}                ## a script plays (checks, film): {want, aim, press: [], guard, hold}
var act := {}                 ## what he is doing: name, t, len, free, events, move
var queued := ""
var chain := 0
var chain_until := 0.0
var cool := FRESH.duplicate()
var ring := 0.0               ## for his strongest, 0 to 100: fighting fills it
var dashes := 2
var guarding := false
var gliding := false
var dash_t := 0.0
var dash_v := Vector3.ZERO
var lunge := Vector3.ZERO
var lunge_t := 0.0
var fight_until := -9.0
var jumps := 0
var air_time := 0.0
var run_time := 0.0
var speed_now := 0.0
var hold_jump := false
var combo := 0
var combo_until := 0.0
var fallen := 0.0
var armed := false
var power := 11.0
var luck := 0.12              ## how often a blow lands especially well
var _full_at := -9.0          ## when he last let his ring go: that blow does not fill it again
var tally := {}               ## what he has done in this storm: red, block, rainbow, thunder, friend, best ...
var clicked := false           ## the button that closed a page is still down
var refused := {}             ## a key pressed too early: when, for the button to shake
var show_off := false         ## the title: he stands there to be looked at
var puppet: Puppet            ## moves him; what it shows is chosen in _body()
var dash_age := -9.0          ## when the last dash began
var _goal := PackedFloat32Array()
var _doing := ""              ## the pose he is in, and which time he is in it
var _acts := 0
var _steps_to := []           ## steps this move still has to take
var cost := 0.0               ## what moving his body takes, microseconds, smoothed
var _strokes: Array = []      ## what the edges are painting: [sheet, from, to, colour, node, seed, time, which act, hand]
var _drawn := {}              ## umbrella -> 0 on his back, 1 in his hand
var _tips := {}               ## umbrella -> where its tip was, and how fast it goes
var _rush := {}
var _reel := Vector3.ZERO     ## a blow taken: how far it bends him (pitch, roll, 0), dying out
var _dried := -9.0
var _safe := Vector3(0, 1, 16)
var _safe_in := 0.0
var _steps := 0.0
var _petal := 0.0
var _arcs: Array = []         ## rainbows about to burst: [when, whose, middle, foot]
var _s_was := false
var _g_was := false


func begin(what := "duelist") -> void:
	id = what
	about = Skills.JOBS[what]
	level = G.saved.jobs[what].levels if G.saved.jobs.has(what) else Skills.first()
	tall = about.tall
	radius = about.radius
	rig = Rig.make("hero", tall, Color.WHITE, what)
	add_child(rig)
	max_hp = hearts()
	hp = max_hp
	if about.left != "":
		left = Umbrella.make(about.left)
	right = Umbrella.make(about.right)
	if about.roof != "":
		roof = Umbrella.make(about.roof)
	cover = roof if roof else right
	for u: Umbrella in worn():
		add_child(u)
		u.top_level = true
		_drawn[u] = 0.0
	puppet = Puppet.new(rig)
	job = {"novice": Novice, "duelist": Duelist, "guardian": Guardian, "maiden": ShrineMaiden}[what].new()
	job.h = self
	glyph.h = self
	job.begin()
	arm(false)
	rig.grip(false)


func held() -> Array:
	return [left, right] if left else [right]


## Everything he has about him, the roof on his back too.
func worn() -> Array:
	return held() + ([roof] if roof else [])


## How many hearts he has: his class's, and one for every umbrella he woke.
func hearts() -> float:
	return float(about.hearts) + G.saved.awake.size()


func lv(k: String) -> int:
	return int(level[k])


## A new storm, or up again after a fall: nothing of before is left.
func clean() -> void:
	job.clean()
	glyph.clean()
	cool = FRESH.duplicate()
	edge = 0.0
	dashes = job.most_dashes()
	chain = 0
	_arcs.clear()


func fighting() -> bool:
	return age < fight_until or G.game.awake() > 0


func busy() -> bool:
	return not act.is_empty() and act.t < act.free


## Head over heels: what he presses now comes when he is on his feet again.
func rolling() -> bool:
	return job.rolls > 0.0 and dash_t > 0.05


func arm(on: bool) -> void:
	armed = on
	rig.grip(on)
	rig.run_clip = "twin_run" if on and left else "run"


# ---------------------------------------------------------------- one tick
func step(delta: float) -> void:
	if not alive:
		fallen += delta
		vel.x = 0.0
		vel.z = 0.0
		carry(delta)
		job.step(delta)
		pose(delta)
		_body(delta)
		return
	for k: String in cool:
		cool[k] = maxf(cool[k] - delta, 0.0)
	if dashes < job.most_dashes() and cool.shift <= 0.0:
		dashes += 1
		cool.shift = wait_for("shift") if dashes < job.most_dashes() else 0.0
	if G.game.state in ["wave", "boss"] or G.game.state in ["roam", "school"] and G.game.awake() > 0:
		charge(delta * 1.4)
	_read()
	_aim()
	_act(delta)
	_move(delta)
	job.step(delta)
	glyph.step(delta)
	_rainbows()
	if guarding:
		_petal -= delta
		if _petal <= 0.0:
			_petal = 0.45
			G.world.bloom(global_position, 2.4)
	var on := not act.is_empty() or guarding or fighting() or job.busy()
	if on != armed:
		arm(on)
	if age > combo_until:
		combo = 0
	pose(delta)
	var from := Time.get_ticks_usec()
	_body(delta)
	cost = lerpf(cost, Time.get_ticks_usec() - from, 0.05)


func _read() -> void:
	if not auto.is_empty():
		want = auto.get("want", Vector3.ZERO)
		hold_jump = auto.get("hold", false)
		for k: String in auto.get("press", []):
			press(k)
		auto["press"] = []
		_hands(auto.get("both", false), auto.get("guard", false))
		return
	want = Vector3.ZERO
	hold_jump = false
	if not steer:
		guard(false)
		return
	var v := Input.get_vector("left", "right", "ahead", "back")
	if v.length() > 0.1:
		want = Vector3(v.x, 0, v.y).rotated(Vector3.UP, G.cam.yaw).limit_length(1.0)
	hold_jump = Input.is_action_pressed("jump")
	if G.cam.caught:
		var cut := Input.is_action_pressed("strike")
		if clicked:  # the click that closed a page is not a cut
			clicked = cut
			cut = false
		_hands(cut, Input.is_action_pressed("guard"))
	else:
		_hands(false, false)


## Held buttons. The last one pressed wins: a cut folds the open umbrella, and a held guard comes back after it.
## Who cannot block has a skill on the right button instead.
func _hands(cut: bool, cover: bool) -> void:
	if not job.guards:
		if cover and not _g_was:
			press("rmb")
		_g_was = cover
		if cut and (act.is_empty() or (act.name == "strike" and act.t > act.free * 0.55)):
			strike()
		_s_was = cut
		return
	if cover and not grounded:
		hold_jump = true  # in the air an open umbrella carries him
	if cut and (not guarding or not _s_was) and (act.is_empty() or (act.name == "strike" and act.t > act.free * 0.55)):
		if guarding:
			guard(false)
		if act.is_empty() or act.name == "strike":
			strike()
	elif not cover:
		guard(false)
	elif not guarding and (act.is_empty() or not _g_was) and not (cut and _g_was):
		guard(true)
	_s_was = cut
	_g_was = cover


func press(k: String) -> void:
	if not alive:
		return
	match k:
		"strike": strike()
		"dash", "shift": dodge()
		"jump": jump()
		"q", "e", "r", "c", "rmb": skill(k)


## Aims where the camera looks; the foe nearest that line, and near, is the one struck.
func _aim() -> void:
	var look: Vector3 = auto.get("aim", Vector3.ZERO) if not auto.is_empty() else G.cam.ahead()
	if look == Vector3.ZERO:
		look = dir()
	if not is_instance_valid(locked) or not locked.alive or locked.global_position.distance_to(global_position) > 40.0:
		locked = null if locked == null else _next_lock()
	var steered := want.normalized() if want.length() > 0.3 else look
	var best: Actor = locked
	if best == null:
		var most := -INF
		for m: Actor in G.game.foes:
			if not m.alive:
				continue
			var d := flat_to(m.global_position)
			var l := maxf(d.length() - m.radius, 0.1)
			if l > 11.0 or absf(m.global_position.y - global_position.y) > 9.0 + m.tall:
				continue
			var facing_it := d.normalized().dot(look) * 0.6 + d.normalized().dot(steered) * 0.6
			if facing_it < 0.1 and l > 3.0:
				continue
			var s := facing_it * 5.0 - l * 0.5 + (1.0 if is_instance_valid(target) and m == target else 0.0)
			if s > most:
				most = s
				best = m
	target = best
	aim = flat_to(target.global_position).normalized() if target != null else (want.normalized() if want.length() > 0.3 else look)
	if guarding:
		aim = look


## The one he held is gone: the view goes on to the nearest.
func _next_lock() -> Actor:
	var best: Actor
	var least := 18.0
	for m: Actor in G.game.foes:
		if m.alive and flat_to(m.global_position).length() < least:
			least = flat_to(m.global_position).length()
			best = m
	return best


func toggle_lock() -> void:
	locked = null if locked != null else target


# ---------------------------------------------------------------- moving
func _move(delta: float) -> void:
	var flat := Vector3(vel.x, 0, vel.z)
	var top: float = about.run
	if run_time > 0.8 and not fighting() and act.is_empty():
		top *= SPRINT
	if guarding:
		top = about.guard_run
	if not act.is_empty():
		top *= float(act.get("move", 0.4))
	if gliding:
		top = 10.4
	run_time = run_time + delta if want.length() > 0.3 else 0.0
	flat = flat.lerp(want * top, 1.0 - exp(-(12.0 if grounded else (2.6 if gliding else 5.0)) * delta))
	if dash_t > 0.0:
		dash_t -= delta
		flat = dash_v
		if dash_t <= 0.0:
			flat = dash_v.normalized() * (float(about.run) if want.length() > 0.3 else 3.0)
	if lunge_t > 0.0:
		lunge_t -= delta
		flat = lunge
	vel.x = flat.x
	vel.z = flat.z
	if gliding and vel.y < -2.1:
		vel.y = lerpf(vel.y, -2.1, 1.0 - exp(-9.0 * delta)) + GRAVITY * delta
	if act.get("hang", false):
		vel.y = maxf(vel.y, -0.8)
	carry(delta)
	speed_now = Vector2(vel.x, vel.z).length()
	if global_position.y < World.VOID_Y:
		_blown_back()
	elif not grounded:
		air_time += delta
		if gliding and (not hold_jump or not act.is_empty()):
			glide(false)
		elif not gliding and hold_jump and vel.y < -1.0 and act.is_empty() and air_time > 0.25 and dash_t <= 0.0:
			glide(true)
	else:
		_safe_in -= delta
		if _safe_in <= 0.0:
			_safe_in = 0.4
			var p := global_position
			if G.world.safe(p, stand_kind):
				_safe = p
	if act.is_empty() and dash_t <= 0.0:
		if guarding:
			face(aim)
		elif want.length() > 0.1:
			face(want)
	if act.is_empty() or act.get("legs", false):
		_loco()
	var lean := Vector2.ZERO
	if gliding:
		lean = Vector2(0.38, 0)
	elif not grounded and act.is_empty():
		lean = Vector2(0.15 if vel.y > 0.0 else -0.05, 0)
	elif act.is_empty() and speed_now > 4.0:
		lean = Vector2(clampf((speed_now - 4.0) * 0.05, 0.0, 0.34), clampf(angle_difference(yaw, face_yaw) * 0.35, -0.35, 0.35))
	rig.lean = rig.lean.lerp(lean, 1.0 - exp(-10.0 * delta))
	if grounded and speed_now > 2.0 and act.is_empty():
		_steps += delta * speed_now
		if _steps > 3.4:
			_steps = 0.0
			Snd.play("footstep_0%d" % randi_range(1, 3), global_position, -15.0, randf_range(0.95, 1.15))
			G.fx.splash(global_position, 3, 1.6)


func _loco() -> void:
	if not grounded:
		var clip := rig.run_clip  # the puppet shows what he does up there; below it the clip waits
		if rig.current != "air:" + clip:
			rig.play(clip, 0.0, 0.16, 0.12)
			rig.current = "air:" + clip
		return
	rig.loco(speed_now)


func glide(on: bool) -> void:
	if gliding == on:
		return
	gliding = on
	rig.current = ""
	if on:
		guard(false)
		Snd.play("paper_01", global_position, -5.0, 0.85)
		G.fx.ring(global_position + Vector3(0, tall + 0.6, 0), WARM, 0.6, 0.3, 1.2)


func jump() -> bool:
	if busy() and not act.get("jumps", false) or rolling():
		return false
	if grounded or air_time < 0.12:
		jumps = 1
	elif jumps < 2:
		jumps = 2
		G.fx.ring(global_position + Vector3(0, 0.2, 0), RAIN, 0.7, 0.35, 1.4)
		G.fx.splash(global_position, 10, 3.0)
		if want.length() > 0.2:
			vel.x = want.x * maxf(speed_now, about.run)
			vel.z = want.z * maxf(speed_now, about.run)
	else:
		return false
	cancel()
	guard(false)
	dash_t = 0.0  # a dash ends where the ground does
	grounded = false
	air_time = 0.0
	vel.y = (JUMP if jumps == 1 else JUMP * 0.95)
	rig.current = ""
	Snd.play("step_back_02", global_position, -9.0, 1.1)
	return true


func left_ground() -> void:
	air_time = 0.0
	if jumps == 0:
		jumps = 1


func thrown_up(speed: float) -> void:
	if act.get("name", "") == "plunge":
		speed *= 1.18
		cancel()
	grounded = false
	stand = -999.0
	vel.y = speed
	jumps = 1
	air_time = 0.0
	dash_t = 0.0
	rig.current = ""
	Snd.play("lantern_catch", global_position, -2.0, 0.72 + speed * 0.012)
	G.fx.petals(global_position, Color("ffd0e0"), 12, 5.0)
	G.fx.ring(global_position, Color.WHITE, 0.9, 0.35, 1.8)


func landed(speed: float) -> void:
	if stand_kind >= 2:
		var up: float = G.world.bounce(stand_kind - 2)
		thrown_up(up if hold_jump or act.get("name", "") == "plunge" or not auto.is_empty() else up * 0.72)
		return
	jumps = 0
	air_time = 0.0
	glide(false)
	rig.current = ""
	if act.get("name", "") == "plunge":
		_plunge_land()
	elif speed > 11.0:
		G.fx.splash(global_position, 12, 3.5)
		Snd.play("footstep_01", global_position, 0.0, 0.8)


func _blown_back() -> void:
	cancel()
	glide(false)
	if not G.world.safe(_safe, 1 if _safe.y > 5.0 else 0):  # it was another place he remembered
		_safe = G.world.push_out(G.world.on_land(0.0, 15.0), radius)
	global_position = _safe + Vector3(0, 9.0, 0)
	vel = Vector3.ZERO
	shove = Vector3.ZERO
	dash_t = 0.0
	lunge_t = 0.0
	grounded = false
	air_time = 0.0
	jumps = 1
	untouchable = 1.0
	G.fx.petals(global_position, Color.WHITE, 20, 7.0)
	G.hud.number(global_position + Vector3(0, 2, 0), "Whoops! Hold Space to glide", Color.WHITE, 0.9)
	Snd.play("dash_02", global_position, 0.0, 0.7)


# ---------------------------------------------------------------- actions
func start(what: String, seconds: float, opts := {}) -> void:
	guard(false)
	act = {"name": what, "t": 0.0, "len": seconds, "free": opts.get("free", seconds), "events": opts.get("events", []), "move": opts.get("move", 0.0), "pose": pose_of(opts.get("pose", what))}
	for k: String in ["legs", "hang", "jumps", "tick", "firm"]:
		if opts.has(k):
			act[k] = opts[k]
	glide(false)
	fight_until = age + 4.0
	_acts += 1
	var m: Dictionary = Moves.R[act.pose]
	_steps_to = m.get("feet", []).duplicate()
	for sheet: Array in Moves.paint(act.pose, puppet):
		var ink: String = opts.get("ink", sheet[3])
		_strokes.append([sheet[0], sheet[1], sheet[2], ink, null, randf(), 0.0, _acts, sheet[4]])


## His class's own version of a pose, if there is one.
func pose_of(what: String) -> String:
	return about.pre + what if Moves.R.has(about.pre + what) else what


func cancel() -> void:
	if act.is_empty():
		return
	act = {}
	lunge_t = 0.0
	_steps_to = []
	rig.current = ""


func _act(delta: float) -> void:
	if act.is_empty():
		if queued != "" and not rolling():
			_go()
		return
	act.t += delta if freeze <= 0.0 else delta * 0.08  # a hit lands: the blade bites, and creeps on
	var ev: Array = act.events
	while not ev.is_empty() and act.t >= ev[0][0]:
		var e: Array = ev.pop_front()
		(e[1] as Callable).call()
		if act.is_empty():
			return
	if act.has("tick"):
		(act.tick as Callable).call(delta)
		if act.is_empty():
			return
	if queued != "" and act.t >= act.free:
		_go()
	elif act.t >= act.len:
		cancel()


func _go() -> void:
	var what := queued
	queued = ""
	if what == "strike":
		strike()
	else:
		skill(what)


func strike() -> void:
	if rolling():
		queued = "strike"
		return
	if busy():
		if act.name != "plunge":
			queued = "strike"
		return
	if guarding:
		guard(false)
		if not act.is_empty():
			return
	if not grounded and air_time > 0.12 and global_position.y - G.world.floor_at(global_position.x, global_position.y, global_position.z).x > 1.5:
		_plunge()
		return
	if age > chain_until:
		chain = 0
	job.strike()


## Toward the target, fast, so every swing lands: stops a blade's length short.
func leap_at(most_far := 4.8, short := 1.45, least := 0.10) -> void:
	if target != null:
		var d := flat_to(target.global_position)
		face(d, true)
		var gap := d.length() - target.radius - short
		if gap > 0.15 and gap < most_far:
			var seconds := maxf(0.10 + gap * 0.022, least)
			lunge = d.normalized() * gap / seconds
			lunge_t = seconds
			return
		if gap <= 0.15:  # near enough: he keeps a blade's length and does not walk into it
			lunge = (d.normalized() if d.length() > 0.05 else -aim) * clampf(gap, -0.35, 0.1) / 0.10
			lunge_t = 0.10
			return
	else:
		face(aim, true)
	lunge = aim * 3.4
	lunge_t = 0.10


func skill(k: String) -> bool:
	if not about.has(k):  # the Novice has only one, and the Duelist no C
		return false
	if rolling():
		queued = k
		return false
	if busy() and act.name != "strike":
		if act.name != "plunge":
			queued = k
		return false
	if job.again(k):  # pressed once more while it lasts
		return true
	if (k == "q" or cool[k] <= 0.0) and not job.may(k):
		return refuse(k)
	if k == "q":
		if ring < 100.0:
			return refuse("q")
		ring = 0.0
		_full_at = age
	else:
		if cool[k] > 0.0:
			return refuse(k)
		cool[k] = wait_for(k)
	count(k)
	job.use(k)
	return true


func charge(v: float) -> void:
	ring = minf(ring + v, 100.0)


## Too early: the button shakes and ticks.
func refuse(k: String) -> bool:
	if age - float(refused.get(k, -9.0)) > 0.25:
		Snd.play("block_02", Vector3.INF, -20.0, 1.9)
	refused[k] = age
	return false


func wait_for(k: String) -> float:
	return minf(job.wait(k), 1.2 if G.game.safe() else (4.0 if G.game.state == "school" else 99.0))


func count(what: String) -> void:
	tally[what] = int(tally.get(what, 0)) + 1


## Shift, for everybody: out of the way, and nothing can touch him meanwhile. From the ground only.
func dodge() -> bool:
	if dashes <= 0 or not grounded:
		return refuse("shift")
	if dash_t > 0.0 or act.get("firm", false):
		return false
	if dashes == job.most_dashes():
		cool.shift = wait_for("shift")
	dashes -= 1
	cancel()
	guard(false)
	glide(false)
	var d := want.normalized() if want.length() > 0.2 else dir()
	count("shift")
	dash_age = age
	face(d, true)
	job.dash(d)
	return true


# ---------------------------------------------------------------- the open umbrella
## Right button: the cover opens at once and holds everything off.
func guard(on: bool) -> void:
	if guarding == on:
		return
	if on and (not job.guards or not alive or gliding or not grounded or (busy() and act.name != "strike") or dash_t > 0.0):
		return
	if on:
		cancel()
		cover.want = 1.0
		_petal = 0.12
		fight_until = age + 3.0
		G.fx.ring(middle() + aim * 0.8, WARM, 0.5, 0.22, 1.4)
		Snd.play("paper_0%d" % randi_range(1, 2), global_position, -4.0, randf_range(1.0, 1.1))
	guarding = on
	rig.current = ""


# ---------------------------------------------------------------- from the air
func _plunge() -> void:
	start("plunge", 3.0, {"move": 0.4, "firm": true, "tick": func(_d: float) -> void:
		# the drill winds the rain round it
		for i in 3:
			var a: float = act.t * 26.0 + TAU * i / 3.0
			var o := Vector3(cos(a), 0, sin(a))
			G.fx.spark(global_position + o * 0.42 + Vector3(0, 0.15 + 0.2 * i, 0), Vector3(-o.z, 0, o.x) * 7.0 + Vector3(0, 9.0, 0), 0.26, 0.10, WARM if i == 0 else Color("bfe4ff"), Fx.STREAK, 0.0, 2.0)})
	if target != null:
		var d := flat_to(target.global_position)
		face(d, true)
		if d.length() < 11.0:
			lunge = d.normalized() * maxf(d.length() - target.radius * 0.7, 0.0) / 0.30
			lunge_t = 0.30
	vel.y = -30.0
	air_time = 0.0
	act["from"] = global_position.y
	Snd.play("swing_heavy_02", global_position, 0.0, 0.85)


func _plunge_land() -> void:
	var fell: float = clampf(float(act.get("from", global_position.y)) - global_position.y, 0.0, 24.0)
	var r := (3.2 + fell * 0.12) * job.lands_wide
	cancel()
	G.fx.splash(global_position, 30, 8.0)
	G.fx.quake(0.35 + fell * 0.02)
	G.world.bloom(global_position, r * 1.3)
	Snd.play("quake", global_position, -2.0, 1.2)
	var m: Dictionary = Moves.R[pose_of("land")]
	start("land", m.len, {"free": m.free, "jumps": true})
	job.dived(r, fell)


# ---------------------------------------------------------------- blows
func sweep(reach_: float, degrees: float, strength: float, opts := {}) -> int:
	var at: Vector3 = opts.get("at", global_position)
	var ahead := dir()
	var count := 0
	for m: Actor in G.game.foes.duplicate():
		if not m.alive:
			continue
		var d := m.global_position - at
		var high := d.y
		d.y = 0.0
		var l := d.length()
		if l > reach_ + m.radius or high > 3.0 or high < -(2.6 + m.tall):
			continue
		if degrees < 359.0 and l > m.radius + 0.6 and ahead.angle_to(d) > deg_to_rad(degrees * 0.5) + atan2(m.radius, l):
			continue
		if strike_one(m, strength, opts):
			count += 1
	if count > 0:
		freeze = maxf(freeze, opts.get("stop", 0.05))
	return count


func strike_one(m: Actor, strength: float, opts := {}) -> bool:
	var crit: bool = opts.get("crit", false) or randf() < luck
	var friend: Actor = opts.get("friend")
	if friend == null and m.marked > 0.0:
		strength *= MARKED
	if (friend if friend != null else self as Actor).edge > 0.0:
		strength *= EDGE
	var from: Vector3 = opts.get("from", opts.get("at", global_position))
	var away := m.global_position - from
	away.y = 0.0
	var blow := {"amount": power * strength * randf_range(0.92, 1.08) * (1.7 if crit else 1.0), "heavy": opts.get("heavy", false), "knock": away.normalized() * float(opts.get("knock", 0.0)), "lift": opts.get("lift", 0.0), "by": self, "sun": opts.get("sun", false), "wet": opts.get("wet", false), "way": opts.get("way", Vector3.ZERO)}
	if opts.has("daze"):
		blow["daze"] = opts.daze
	var was_wet := m.soaked > 0.0
	if m.hp <= blow.amount and job.spares(m, opts):
		blow.amount = maxf(m.hp - 1.0, 0.01)
	var done := m.hurt(blow)
	if done <= 0.0:
		return false
	if age - _full_at > 3.0:
		charge(minf(0.6 + strength * 0.70, 2.4))
	combo += 1
	tally["best"] = maxi(int(tally.get("best", 0)), combo)
	combo_until = age + 3.0
	fight_until = maxf(fight_until, age + 4.0)
	var spot := m.middle() - away.normalized() * m.radius * 0.7
	spot.y = clampf(spot.y, m.global_position.y + 0.4, maxf(global_position.y, m.global_position.y) + 2.0)
	var col: Color = opts.get("col", SUN)
	G.fx.hit(spot, spot - away, col, blow.heavy, crit, Vector3.ZERO if opts.get("soft", false) else opts.get("way", Vector3.ZERO))  # soft: no edge went through
	G.hud.damage(spot + Vector3(randfn(0, 0.3), 0.4, randfn(0, 0.3)), done, crit, blow.heavy)
	Snd.play(("hit_crit_0%d" if crit else "hit_0%d") % randi_range(1, 3), spot, -2.0 if blow.heavy or crit else -6.0, randf_range(0.92, 1.1))
	if blow.heavy or crit:
		m.freeze = maxf(m.freeze, 0.08)
		G.fx.quake(0.10)
	if blow.wet:
		m.soaked = 5.0
	elif blow.sun and was_wet:
		rainbow(m)
	job.struck(m, done, opts)
	return true


## Sun on someone soaked.
func rainbow(m: Actor) -> void:
	m.soaked = 0.0
	count("rainbow")
	# a breath after the cut, so that the cut is seen; several at once go off one after the other
	_arcs.append([maxf(age + 0.10, _arcs[-1][0] + 0.07 if not _arcs.is_empty() else age), m, m.middle(), m.global_position])


func _rainbows() -> void:
	while not _arcs.is_empty() and age >= _arcs[0][0]:
		var a: Array = _arcs.pop_front()
		if is_instance_valid(a[1]) and a[1].alive:
			_burst(a[1].middle(), a[1].global_position)
		else:
			_burst(a[2], a[3])


func _burst(at: Vector3, foot: Vector3) -> void:
	var far := 3.8
	G.hud.number(at + Vector3(0, 1.0, 0), "RAINBOW!", Color("ffe9a8"), 1.35, true)
	for k in 7:
		var c := Color.from_hsv(k / 6.0 * 0.74, 0.62, 1.0)  # red to violet; pink is theirs
		G.fx.ring(at, c, 0.36 + k * 0.12, 0.36 + k * 0.04, 2.0)
		G.fx.burst(at, c, 5, 12.0, 0.17, 0.5, 0.5, 8.0)
	G.fx.wave(foot, far * 1.2, Color("fff0b8"), 0.5)
	G.world.bloom(foot, 5.0)
	glyph.burst(foot)
	G.fx.quake(0.28)
	Snd.play("small_bell_0%d" % randi_range(1, 3), at, 2.0, 1.25)
	Snd.play("mend", at, -4.0, 1.5)
	if age - _full_at > 3.0:
		charge(3.0)
	for o: Actor in G.game.foes.duplicate():
		if o.alive and o.flat_to(foot).length() < far + o.radius:
			var done := o.hurt({"amount": power * 2.6, "heavy": true, "knock": (o.global_position - foot).normalized() * 3.0, "lift": 4.0, "by": self, "sun": false, "wet": false, "daze": 1.6})
			if done > 0.0:
				G.hud.damage(o.middle() + Vector3(0, 0.6, 0), done, true, true)


## What a blow takes from him. Behind the open umbrella that is nothing, whenever he opened it.
func hurt(blow: Dictionary) -> float:
	if not alive:
		return 0.0
	var from := flat_to(blow.get("at", global_position + dir()))
	if untouchable > 0.0:
		if dash_t > 0.0:
			job.shrugs(from)
		return 0.0
	fight_until = age + 5.0
	if guarding and (from.length() < 0.6 or job.covers_all or absf(angle_difference(yaw, atan2(-from.x, -from.z))) < 1.8):
		count("block")
		shove += -from.normalized() * 5.5 * job.gives
		cover.want = 0.9
		var spot := middle() + from.normalized() * 0.9
		G.fx.star(spot, WARM, 1.0)
		G.fx.splash(spot, 14, 5.0)
		G.fx.quake(0.15)
		Snd.play("block_0%d" % randi_range(1, 3), global_position, -2.0)
		charge(3.0)
		job.blocked(blow, spot)
		return 0.0
	if job.saves(blow):
		untouchable = 0.25
		return 0.0
	if not job.stands:
		cancel()
	blow = blow.duplicate()
	blow.amount = 0.0 if G.game.safe() else float(blow.amount) * G.game.harm * job.softens()
	G.game.blows.append([blow.get("what", ""), minf(blow.amount, hp), G.cam.sees(blow.get("at", global_position) + Vector3(0, 1, 0))])
	hp = maxf(hp - float(blow.amount), 0.0)
	untouchable = 0.75
	shove += blow.get("knock", Vector3.ZERO) * job.gives
	if blow.get("lift", 0.0) > 0.0 and job.gives > 0.6:
		vel.y = blow.lift
		grounded = false
	rig.flash(0.9)
	_reel = Vector3(-34.0, randf_range(-16.0, 16.0), 0) * job.gives
	G.hud.hit_glow = 1.0
	G.fx.quake(0.45)
	Snd.play("hurt_0%d" % randi_range(1, 2), global_position, -3.0)
	if hp <= 0.0:
		cancel()
		alive = false
		guard(false)
		glide(false)
		job.fell()
		rig.play("death", 1.5, 0.08, 0.0)
		rig.current = "death"
		fallen = 0.0
		Snd.play("hero_fall", global_position)
		G.game.hero_fell()
	return blow.amount


## Hearts come back.
func mend(v: float, at := Vector3.INF) -> void:
	if not alive:
		return
	if hp < max_hp:
		tally["mended"] = float(tally.get("mended", 0.0)) + minf(v, max_hp - hp)
		G.hud.number(middle() + Vector3(randfn(0, 0.2), 0.8, 0), "+", Color("9ff0a8"), 0.9 + v * 0.5)
		G.hud.pulse = maxf(G.hud.pulse, minf(0.4 + v * 0.5, 1.0))
	hp = minf(hp + v, max_hp)
	for i in 4 + int(v * 8.0):
		G.fx.spark((middle() if at == Vector3.INF else at) + Vector3(randfn(0, 0.4), randfn(-0.3, 0.3), randfn(0, 0.4)), Vector3(randfn(0, 0.4), randf_range(1.0, 2.4), randfn(0, 0.4)), randf_range(0.5, 0.9), randf_range(0.05, 0.10), Color("a8f5b0") if i % 2 else Color("fff0c0"), Fx.PETAL if i % 3 == 0 else Fx.STAR, -0.6, 1.0)


func rise(at: Vector3) -> void:
	alive = true
	dash_t = 0.0
	dash_age = -9.0
	hp = max_hp
	guarding = false
	clean()
	act = {}
	queued = ""
	untouchable = 2.0
	global_position = at
	_safe = at
	grounded = true
	vel = Vector3.ZERO
	shove = Vector3.ZERO
	rig.current = ""
	Snd.play("respawn", at)


# ---------------------------------------------------------------- his body and the umbrellas
## Chooses the pose (scripts/actors/moves.gd), lets the puppet take it, and puts each umbrella in its fist.
func _body(delta: float) -> void:
	var d := delta if freeze <= 0.0 else delta * 0.08
	var what := ""
	var t := age
	var legs := "stand"        # stand: planted, he steps when he must; steps: as the move says; float; clip
	var half := 0.05           # how fast the last pose gives way
	if not alive:
		pass
	elif not act.is_empty():
		what = act.pose
		t = act.t
		half = 0.022
		var m: Dictionary = Moves.R[what]
		var whirls: bool = m.get("whirls", false)
		legs = "clip" if act.get("legs", false) and grounded else ("float" if whirls or not grounded else "steps")
		if whirls and grounded and t > float(m.get("lands", 99.0)):
			legs = "steps"
	elif dash_t > 0.0 or (age - dash_age < 0.26 and speed_now > 7.5) or age - dash_age < job.rolls:
		what = "dash"
		t = age - dash_age
		legs = "float"
		half = 0.018
	elif guarding:
		what = "guard"
		half = 0.016
		legs = "clip" if speed_now > 0.7 else "stand"
	elif gliding:
		what = "glide"
		legs = "float"
	elif not grounded:
		what = "air"
		legs = "float"
	elif show_off:
		what = "parasol" if G.hero == self or G.game.school.card == id else "stand"
		if what == "parasol" and roof != null and G.hero != self:
			what = "blades"  # on his card he shows what he fights with
		legs = "clip"
		half = 0.09
	elif armed:
		what = "ready" if speed_now < 0.7 else "carry"
		legs = "stand" if what == "ready" else "clip"
		half = 0.06
	if what == "":
		_off_the_ground("", 0.0, delta)
		puppet.pose(delta, 0.0, false, 6.0)
		rig.basis = Basis.IDENTITY.slerp(rig.basis.orthonormalized(), exp(-14.0 * delta))
	else:
		what = pose_of(what)
		var key := what + (str(_acts) if not act.is_empty() else "")
		var fresh := key != _doing
		Moves.pose(what, t, _goal)
		_liven(what.trim_prefix(about.pre), t, d)
		if puppet.upper <= 0.0 and puppet.lower <= 0.0:
			puppet.jump_to(_goal)
		puppet.follow(_goal, d, fresh, half)
		if fresh:
			_doing = key
			if legs == "float":
				_float_to(what)
		rig.basis = Puppet.stand(puppet.now)
		_off_the_ground(what, t, delta)
		_walk(what, legs, d)
		puppet.pose(delta, 1.0, legs != "clip", 9.0 if show_off else 16.0)
	_paper(what, d)
	_hold(delta)
	_paint(d)


## What no table can say: breath, the swing of a run, a drill's turning, a blow taken.
func _liven(what: String, t: float, delta: float) -> void:
	var p := _goal
	match what:
		"ready", "guard":
			var s := sin(age * 2.3)
			p[Puppet.CPITCH] += 1.6 * s
			p[Puppet.HY] += 0.006 * s
			for o: int in [Puppet.RY, Puppet.LY]:
				p[o] += 0.007 * sin(age * 2.3 - 0.7)
			p[Puppet.RBY] += 0.035 * sin(age * 2.3 - 1.0)
			p[Puppet.LBY] += 0.035 * sin(age * 2.3 - 1.5) * (1.0 if what == "ready" else 0.3)
		"carry":
			var length := rig.length(rig.legs.assigned_animation)
			var s := TAU * rig.legs.current_animation_position / maxf(length, 0.1) if rig.legs.is_playing() else 0.0
			p[Puppet.CYAW] += 10.0 * sin(s)
			p[Puppet.RY] += 0.020 * sin(2.0 * s)
			p[Puppet.LY] += 0.020 * sin(2.0 * s)
			p[Puppet.RBY] += 0.07 * sin(2.0 * s - 0.8)
			p[Puppet.LBY] += 0.07 * sin(2.0 * s - 0.8)
		"dash":
			if job.rolls > 0.0:
				p[Puppet.TILT] += 360.0 * smoothstep(0.0, 1.0, clampf(t / (job.rolls * 0.92), 0.0, 1.0))
		"plunge":
			p[Puppet.TURN] = maxf(t - 0.05, 0.0) * 1150.0
		"air":
			var up := clampf(vel.y / 11.0, -1.0, 1.0)
			p[Puppet.RY] -= 0.10 * up
			p[Puppet.LY] -= 0.10 * up
			p[Puppet.CPITCH] += 8.0 * up
	_reel = _reel.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	p[Puppet.CPITCH] += _reel.x
	p[Puppet.CROLL] += _reel.y
	p[Puppet.NPITCH] += _reel.x * 0.8


## A roll goes round his middle, not round his feet, and a drift hangs a hand above the ground.
func _off_the_ground(what: String, t: float, delta: float) -> void:
	var rolls: bool = what == "dash" and job.rolls > 0.0
	puppet.tuck = move_toward(puppet.tuck, 1.0 if rolls and t < job.rolls * 0.72 else 0.0, delta * 14.0)
	var up := Vector3.ZERO
	if rolls:
		var middle_ := Vector3(0, 0.44 * tall / 1.55, 0)
		up = middle_ - rig.basis * middle_
		up.y = maxf(up.y, 0.0) * 0.62 + 0.30 * sin(PI * clampf(t / job.rolls, 0.0, 1.0))  # a hop: the grass is knee-high
	elif what == "dash" and job.floats:
		up.y = 0.62 * sin(PI * clampf(t / 0.52, 0.0, 1.0))
	rig.position = up if rolls else rig.position.lerp(up, 1.0 - exp(-20.0 * delta))


func _float_to(what: String) -> void:
	for f: Array in Moves.R[what].get("stance", Moves.R.air.stance if not grounded else []):
		puppet.step_to(f[0], 0.12, f[1], f[2], f[3], f[4], f[5])


func _walk(what: String, legs: String, delta: float) -> void:
	match legs:
		"steps", "float":
			while not _steps_to.is_empty():
				var next: Array = _steps_to[0]
				if act.is_empty() or act.t < next[1]:
					break
				_steps_to.pop_front()
				if legs == "steps" or Moves.R[what].get("whirls", false):
					var seconds: float = next[2] - next[1]
					puppet.step_to(next[0], maxf(seconds, lunge_t + 0.03), next[3], next[4], next[5], next[6], next[7])
		"stand":
			# he shifts a foot when it stands wrong, one at a time
			var stance: Array = Moves.R[what].get("stance", Moves.R.ready.stance)
			var stepping := not (puppet.feet.R.step as Array).is_empty() or not (puppet.feet.L.step as Array).is_empty()
			for f: Array in stance:
				var foot: Dictionary = puppet.feet[f[0]]
				if not stepping and (puppet.astray(f[0], f[1], f[2]) > 0.07 or absf(angle_difference(foot.yaw, rig.global_rotation.y + deg_to_rad(f[3]))) > 0.6):
					puppet.step_to(f[0], 0.17, f[1], f[2], f[3], f[4], 0.05)
					stepping = true
	puppet.walk(delta, legs == "float")


## How far each umbrella is open: what the pose says, and a little more when it flies through the air.
func _paper(what: String, delta: float) -> void:
	for u: Umbrella in worn():
		if u == roof:
			u.want = _goal[Puppet.LOPEN] if _under_roof() else 0.0
			u.glow_want = 0.6 if u.want > 0.5 else 0.0
		elif u.about.has("blade"):
			u.want = 0.0
			u.glow_want = job.shines(u)
		else:
			u.want = _goal[Puppet.LOPEN if u == left else Puppet.ROPEN] if what != "" else 0.0
			u.glow_want = 0.6 if u.want > 0.5 else 0.0
		var tip := u.tip() - global_position
		var rush: Vector3 = (tip - (_tips.get(u, tip) as Vector3)) / maxf(delta, 0.001)
		var fast := rush.length()
		_tips[u] = tip
		_rush[u] = rush
		if u.want < 0.5 and armed and u != roof:
			u.want += clampf((fast - 9.0) * 0.006, 0.0, 0.14)
		u.tick(delta)


## The Duelist holds his umbrella up: on the title, and in the air. Sun is on his back meanwhile.
func _under_roof() -> bool:
	return roof != null and alive and (gliding or show_off and _doing.begins_with("parasol"))


func _hold(delta: float) -> void:
	var shade := _under_roof()
	for u: Umbrella in worn():
		var in_hand := armed or not alive or show_off or (gliding and u == cover)
		if roof != null:
			in_hand = shade if u == roof else (in_hand and not (shade and u == left) and not (gliding and not armed))
		_drawn[u] = move_toward(_drawn[u], 1.0 if in_hand else 0.0, delta * 8.0)
		var lefty := u == left or u == roof
		var bone := "LeftHand" if lefty else "RightHand"
		var way := 1.0 if lefty else -1.0
		var hand := rig.hand(bone, GRIP[bone][0], GRIP[bone][1])
		if _drawn[u] < 1.0:
			var back := rig.hand("Spine", Vector3(0.17 * way, 0.27, -0.13 if u == left else -0.16), Vector3(0, 0, 150.0 * way))
			if u.about.has("blade"):  # crossed on his back, the grips over his shoulders
				back = rig.hand("Spine", Vector3(0.19 * way, 0.27, -0.13 if u == left else -0.17), Vector3(0, 0, 146.0 * way))
			elif u == roof:  # and the umbrella lies across the small of it
				back = rig.hand("Hips", Vector3(0.40, 0.10, -0.20), Vector3(0, 0, 98.0))
			hand = back.interpolate_with(hand, smoothstep(0.0, 1.0, _drawn[u]))
		hand.basis = hand.basis.orthonormalized().scaled(Vector3.ONE * float(about.size) * (lerpf(0.62, 1.0, _drawn[u]) if u == roof else 1.0))
		u.global_transform = hand
	if G.hero != self:
		return
	var lit := clampf(cover.open, 0.0, 1.0) * clampf(cover.glow * 1.7, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("warm_now", lit)
	var w := cover.global_position
	RenderingServer.global_shader_parameter_set("warm_at", Vector4(w.x, w.y - 0.6, w.z, 5.6))


## The edges paint: each sheet of light follows him while the blade is on its way, then hangs where it is and tears.
func _paint(delta: float) -> void:
	for s: Array in _strokes:
		var swinging: bool = not act.is_empty() and s[7] == _acts
		if s[4] == null:
			if not swinging or act.t < s[1]:
				continue
			s[4] = G.fx.trail(s[0], _where(), INKS[s[3]])
		if swinging and act.t <= s[2]:
			s[6] = act.t - s[1]
			(s[4] as MeshInstance3D).global_transform = _where()
			if freeze <= 0.0:
				_shed(left if s[8] == "L" else right, s[3])
		else:
			s[6] += delta
		G.fx.stroke(s[4], s[6], s[2] - s[1], STAYS[s[3]], s[5])
	_strokes = _strokes.filter(func(s: Array) -> bool:
		var over: bool = s[6] > s[2] - s[1] + STAYS[s[3]] or (s[4] == null and (act.is_empty() or s[7] != _acts))
		if over and s[4] != null:
			G.fx.drop(s[4])
		return not over)


## What flies off an edge, the way it was going: water off Rain, embers off Sun, sparks off silver, light off the staff.
func _shed(u: Umbrella, ink: String) -> void:
	var at := u.tip()
	var v: Vector3 = _rush.get(u, Vector3.ZERO) * 0.16
	var on := at.lerp(u.global_position, randf() * 0.4)
	match about.right if u == right else about.left:
		"rain":
			for i in 2:
				G.fx.spark(at.lerp(u.global_position, randf() * 0.4), v * randf_range(0.6, 1.2) + Vector3(randfn(0, 1), randf_range(0, 2.5), randfn(0, 1)), randf_range(0.25, 0.5), randf_range(0.05, 0.11), Color("d8f0ff"), Fx.STREAK, 14.0, 1.6)
		"sun":
			for i in 2:  # embers
				G.fx.spark(on, v * randf_range(0.5, 1.1) + Vector3(randfn(0, 1), randf_range(0.2, 2.0), randfn(0, 1)), randf_range(0.22, 0.45), randf_range(0.05, 0.10), Color("ffb45a").lerp(Color("ff7040"), randf()), Fx.STREAK, 6.0, 1.8)
		"dome":
			G.fx.spark(on, v * randf_range(0.5, 1.0) + Vector3(randfn(0, 1.5), randf_range(0, 2.5), randfn(0, 1.5)), randf_range(0.2, 0.4), randf_range(0.05, 0.10), BOLT if ink == "bolt" or randf() < 0.35 else Color.WHITE, Fx.STREAK, 10.0, 2.0)
		"lantern":
			G.fx.spark(on, v * randf_range(0.2, 0.6) + Vector3(randfn(0, 0.8), randf_range(0.3, 1.6), randfn(0, 0.8)), randf_range(0.5, 0.9), randf_range(0.05, 0.09), LIGHT if randf() < 0.6 else Color("ffc4d0"), Fx.STAR if randf() < 0.5 else Fx.PETAL, 0.6, 2.2, randf_range(4, 9))


func _where() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), global_position)

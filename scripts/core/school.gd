class_name School
extends Node
## The first lessons, on the Umbrella Stand: one thing at a time, each at its own spot, and nothing can hurt him there.
## Then the court, where three umbrellas can be tried in a short fight each, as often as he likes, and one of them taken.
## With that one he goes to Parasol. Whoever has done it once can leave the lessons out.

const RING_AT := Stand.RING_AT
## what he learns: its name, the key, the words, how often
const STEPS := [
	["look", "W A S D", "Walk to the light. The mouse turns your head", 1],
	["cranes", "Space", "Catch the paper cranes. Jump, and jump once more in the air", 5],
	["haru", "F", "Talk to Old Haru", 1],
	["jump", "Space", "Jump over to the stone. Falling costs nothing here", 1],
	["glide", "Space", "Hop onto the umbrella: it throws you up. Then HOLD it and glide", 1],
	["dash", "C", "Dash, straight through the paper doors", 3],
	["cut", "left", "Hold it: three blows. Knock the straw men over", 3],
	["three", "left", "The third blow is wide. Stand so that it takes all three at once", 1],
	["dive", "left", "Jump, and strike in the air: you come down wide open", 3],
	["dodge", "C", "PINK is where it lands. Be gone when it fills: walk, jump or dash", 4],
	["two", "C", "Two of them now. Look where the ground is not PINK", 6],
	["block", "right", "Or stay where you are, and hold your umbrella open", 3],
	["gust", "E", "Let them come close. Then Gust: blow two or more away at once", 3],
	["fight", "left", "Now everything you have. Clear the ring", 12],
	["fly", "Space", "Hop on an umbrella, then HOLD: glide from crane to crane", 6],
	["big", "right", "A big one. It spins: be gone, or hold on tight. Then hit it", 1],
	["mix", "E", "And now all of them together. E, C and the dive are yours too", 13],
	["court", "W A S D", "Up the steps, to the shrine", 1],
	["again", "F", "Old Haru is up here already. Talk to him", 1],
	["choose", "F", "Three umbrellas. Try a fight with each, then take one", 1],
]
const FIGHTS := {
	"fight": [["hopper", "hopper", "hopper"], ["hopper", "spitter", "hopper", "spitter"], ["hopper", "spitter", "hopper", "spitter", "hopper"]],
	"mix": [["hopper", "whirler", "hopper"], ["spitter", "hopper", "hopper", "hopper", "spitter"], ["hopper", "whirler", "spitter", "whirler", "hopper"]]}
## the three short fights. `taught` is what the lesson in the meadow can leave out afterwards
const TRIALS := {
	"duelist": {"name": "Bring them down", "ward": 0.0, "taught": ["combo", "e", "rainbow"],
		"waves": [["hopper", "hopper", "hopper"], ["hopper", "spitter", "hopper", "hopper"], ["whirler", "spitter", "spitter"]],
		"hints": [
			["e", "E", "Throw Rain at them. Whoever it hits drips BLUE"],
			["rainbow", "left", "Hold it: the fifth cut is RED. RED on BLUE bursts into a RAINBOW"],
			["rainbows", "E", "Once more: BLUE first, then RED"]]},
	"guardian": {"name": "Stand in front", "ward": 4.0, "taught": ["combo", "block", "thunder"],
		"waves": [["hopper", "hopper"], ["hopper", "spitter", "hopper", "hopper"], ["whirler", "hopper", "spitter"]],
		"hints": [
			["block", "right", "They want the little one. Stand by it and hold your dome open"],
			["thunder", "left", "The blow you took is THUNDER now. Three blows: the third lets it out"],
			["e", "E", "Pull them off it: breathe in, and they come to you"]]},
	"maiden": {"name": "Nobody stands alone", "ward": 1.0, "taught": ["combo", "r", "e"],
		"waves": [["hopper", "hopper"], ["hopper", "spitter", "hopper"], ["spitter", "hopper", "hopper", "spitter"]],
		"hints": [
			["mend", "E", "The little one is hurt. Stand by it and let it rain on you both"],
			["combo", "left", "Hold it: your lights find them. The fourth flowers, and mends"],
			["asked", "R", "When a bar turns GREEN, that one is tired. Ask it along: a FRIEND"]]},
}
const SAID := {
	"haru": ["There you are. Mind the step.", "So you want a trade. Everybody starts with a plain one. It opens, it shuts, it hits things. You would be surprised.", "Over the gap, through the doors, up to the ring. If you fall, the wind brings you back. It always does. It has nothing else to do."],
	"again": ["There is a back stair.", "Three umbrellas, three trades. One brings them down. One stands in front. One keeps everybody on their feet.", "Try a fight with each. It costs nothing, and you can come back and try again. Then take one, and I'll row you over to Parasol."],
	"after": ["Take your time. The boat isn't going anywhere without me."],
	"before": ["Over the gap. Jump, hop on the umbrella, hold on. That is most of flying."],
}

var g: Game
var step_ := 0                ## which lesson
var t := 0.0
var done := -1.0              ## seconds since he did it, -1 while he has not
var have := 0
var safe := true              ## a blow costs him nothing
var trial := ""               ## whose fight he is trying
var hint := 0
var hint_done := -1.0
var wave := 0
var beaten := 0
var clock := 0.0
var card := ""                ## whose umbrella he is looking at
var near := {}                ## what F does here: {do, line, who}
var aim := Vector3.INF        ## where the light stands
var veil := {}                ## a canopy closes over the picture and opens again: {t, there, mid}
var pupils: Array = []        ## those that only jump, one or two
var _sign: MeshInstance3D
var _sign_at := Vector3.INF
var _leaps := {}              ## who is in the middle of a jump -> how many blows had got through before
var _rest := 0.0
var _down := 0.0
var _won := -1.0
var _vow := -1.0
var _out: Hero                ## who stands beside the card


func here() -> bool:
	return g.state == "school"


func place() -> Stand:
	return g.places.stand


func lesson() -> Array:
	return STEPS[step_]


func at_step(id: String) -> bool:
	return trial == "" and STEPS[step_][0] == id


static func number_of(id: String) -> int:
	for k in STEPS.size():
		if STEPS[k][0] == id:
			return k
	return 0


## He is set down here: at the jetty for the lessons, or straight in the court for the three umbrellas.
func begin(court := false) -> void:
	g.sweep_up()
	_clear()
	g.play_as(g.novice)
	g.to_place("stand")
	place().mend_doors()
	g.number = 1
	g.tough = 0.8
	g.set_ease()
	g.sunshine = 0.0
	g.storm_to(G.world.calm)
	g.go("school")
	Snd.music(G.world.song)
	var h: Hero = G.hero
	h.steer = true
	h.max_hp = h.hearts()
	h.ring = 0.0
	_set_down(Vector3(0, 0, 53.4) if not court else Vector3(0, 0, -31.0))
	for f: Folk in G.world.folk:
		f.visible = (f == G.world.folk[1]) == court
	_start(number_of("choose") if court else 0)
	G.banner.emit(G.world.title, G.world.line if not court else "Try them as often as you like", Color("fff0c8"))


func _set_down(at: Vector3, way := Vector3.FORWARD) -> void:
	var h: Hero = G.hero
	h.tally = {}
	h.rise(G.world.on_land(at.x, at.z))
	h.face(way, true)
	G.cam.fixed = {}
	G.cam.behind(h)
	G.cam.pitch = -0.14


## Nothing of the last time is left.
func _clear() -> void:
	trial = ""
	card = ""
	near = {}
	veil = {}
	aim = Vector3.INF
	safe = true
	pupils = []
	_won = -1.0
	_vow = -1.0
	_down = 0.0
	_no_out()
	_mark()


## He goes to the title, or to Parasol: the class he has kept is his again.
func leave() -> void:
	_clear()
	g.sweep_up()  # while he still is the one who tried: his own levels go back to him, not to the other
	g.play_as(g.trio[G.saved.job])


# ---------------------------------------------------------------- each frame
func tick(delta: float) -> void:
	t += delta
	g.roam.people(delta)
	if not veil.is_empty():
		_veiled(delta)
		return
	if g.roam.talking:
		g.roam._talk_on(delta)
		return
	if _vow >= 0.0:
		_vowed(delta)
		return
	if card != "":
		_beside_the_card(delta)
		return
	if not G.hero.alive:
		_down += delta
		if _down > 1.8:
			_down = 0.0
			_set_down(RING_AT + Vector3(0, 0, 7.0))
			G.banner.emit("Up again", "It costs nothing here. They are still waiting", Color("ffd9ec"))
		return
	if trial != "":
		_fight(delta)
	else:
		_teach(delta)
	_look_round()


## The great canopy closes, something changes behind it, and it opens again.
func behind(mid: Callable) -> void:
	if veil.is_empty():
		veil = {"t": 0.0, "there": false, "mid": mid}
		Snd.play("dash_03", G.hero.global_position, -4.0, 0.7)


func _veiled(delta: float) -> void:
	veil.t += delta
	G.hero.steer = false
	G.hero.untouchable = 1.0
	if veil.t >= 0.5 and not veil.there:
		veil.there = true
		var now := veil
		(veil.mid as Callable).call()
		if here():
			veil = now
	if not veil.is_empty() and veil.t >= 1.05:
		veil = {}
		G.hero.steer = card == ""


func cover() -> float:
	if veil.is_empty():
		return 0.0
	return smoothstep(0.0, 0.45, veil.t) if not veil.there else 1.0 - smoothstep(0.55, 1.05, veil.t)


# ---------------------------------------------------------------- the lessons
func need() -> int:
	return STEPS[step_][3]


func _start(k: int) -> void:
	step_ = k
	t = 0.0
	done = -1.0
	have = 0
	pupils = []
	_leaps = {}
	safe = true
	var h: Hero = G.hero
	h.tally = {}
	if k > 0:
		G.hud.no_more_big_words()
	aim = Vector3.INF
	place().cranes_there(k <= number_of("cranes"), STEPS[k][0] == "fly")
	place().springs_open(STEPS[k][0] == "fly")
	match STEPS[k][0]:
		"look": aim = G.world.on_land(0.6, 46.0)
		"cranes", "fly": aim = _next_crane()
		"haru": aim = G.world.folk[0].global_position
		"jump": aim = G.world.on_land(Stand.STONE_ISLE.x, Stand.STONE_ISLE.z)
		"glide": aim = G.world.on_land(0, 16.4)
		"dash": aim = _next_door()
		"cut":
			aim = G.world.on_land(RING_AT.x, RING_AT.z)
			_straw([Vector2(-3.6, 0.4), Vector2(0.0, -2.8), Vector2(3.6, 0.4)])
		"dodge", "two", "block":
			for f: Foe in g.foes.duplicate():
				if f.tame == 2 and pupils.size() < (2 if STEPS[k][0] == "two" else 1):
					pupils.append(f)
				else:
					_send_off(f)
			g.blows.clear()
		"gust": _away_with_them()
		"fight", "mix":
			_away_with_them()
			safe = false
			wave = 0
			_rest = 1.2
			G.hud.say("These ones mean it" if STEPS[k][0] == "fight" else "The last ones. Then up the steps")
		"big":
			_away_with_them()
			safe = false
			_rest = 1.0
		"court":
			aim = G.world.on_land(0, -30.6)
			G.world.folk[0].visible = false
			G.world.folk[1].visible = true
		"again": aim = G.world.folk[1].global_position
		"choose":
			if not G.saved.lessons:  # he need not do them again if he leaves now
				G.saved.lessons = true
				G.write(G.SAVE, G.saved)
	_mark()


func _teach(delta: float) -> void:
	if done >= 0.0:
		done += delta
		if done > 1.0 and (not G.hero.busy() or G.hero.act.name == "strike") and step_ < STEPS.size() - 1:
			_start(step_ + 1)
		return
	var h: Hero = G.hero
	var at := h.global_position
	var yes := false
	match STEPS[step_][0]:
		"look": yes = h.flat_to(aim).length() < 2.6 and t > 1.0
		"cranes", "fly":
			var got: Variant = place().caught(h.middle())
			if got != null:
				have += 1
				G.fx.petals(got, Color("fffaf0"), 16, 6.0)
				G.fx.star(got, Roam.GOLD, 1.0)
				G.hud.number(got + Vector3(0, 0.5, 0), "%d" % have, Roam.GOLD, 1.0, true)
				Snd.play("small_bell_0%d" % (1 + have % 3), got, -2.0, 1.0 + 0.08 * have)
				Snd.play("paper_0%d" % (1 + have % 2), got, -4.0, 1.3)
			aim = _next_crane()
			_mark()
			yes = have >= need()
		"jump": yes = at.z < 34.6 and at.y > -1.0  # he may come down right on the umbrella, and bounce
		"glide": yes = at.z < 18.6 and h.grounded and at.y > -3.0
		"dash": yes = _doors()
		"cut":
			have = 3 - g.foes.size()
			yes = g.foes.is_empty()
		"three":
			if g.foes.is_empty():
				_rest -= delta
				if _rest <= 0.0:
					_rest = 1.0
					_straw([Vector2(-1.35, -0.6), Vector2(0.0, -1.5), Vector2(1.35, -0.6)])
					aim = G.world.on_land(RING_AT.x, RING_AT.z - 1.0)
					_mark()
			yes = int(h.tally.get("three", 0)) > 0
		"dive":
			if g.foes.size() < 2:
				_rest -= delta
				if _rest <= 0.0:
					_rest = 0.7
					_away_with_them()
					_straw([Vector2(-1.3, -1.2), Vector2(1.3, -1.2), Vector2(0.0, 1.0)])
			have = int(h.tally.get("dive", 0))
			yes = have >= need()
		"dodge", "two": yes = _dodged(delta)
		"block":
			_keep_close(delta, 1)
			have = int(h.tally.get("block", 0)) + int(h.tally.get("pop", 0))
			yes = have >= need()
		"gust":
			if g.foes.size() < 4:
				_rest -= delta
				if _rest <= 0.0:
					_rest = 0.35
					g.add_foe("hopper", _in_ring(at + G.cam.ahead().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * 6.0))
			have = int(h.tally.get("swept", 0))
			yes = have >= need()
		"fight", "mix":
			var all: Array = FIGHTS[STEPS[step_][0]]
			var left_ := 0
			for k in range(wave, all.size()):
				left_ += (all[k] as Array).size()
			have = need() - left_ - g.foes.size()
			if g.foes.is_empty():
				_rest -= delta
				if wave < all.size() and _rest <= 0.0:
					_come(all[wave])
					wave += 1
					_rest = 1.0
				elif wave >= all.size():
					yes = true
		"big":
			if g.foes.is_empty():
				_rest -= delta
				if wave < 9 and _rest <= 0.0:
					_come(["whirler"])
					wave = 9
					G.banner.emit("One big one", "They are slower, and they hit harder", Color("ffcf9a"))
				elif wave == 9:
					yes = true
		"court": yes = at.z < -29.4 and h.grounded
	if yes:
		did_it()


## This lesson is learned.
func did_it() -> void:
	done = 0.0
	have = need()
	aim = Vector3.INF
	_mark()
	Snd.play("small_bell_0%d" % (1 + step_ % 3), Vector3.INF, -3.0, 1.0 + 0.04 * step_)
	G.fx.petals(G.hero.middle(), Roam.GOLD, 18, 6.0)
	match STEPS[step_][0]:
		"dive", "fight", "big", "mix": _away_with_them()
		"gust":
			for f: Actor in g.foes.duplicate():  # the second one carries them off for good
				f.hurt({"amount": 9999.0, "heavy": true, "knock": G.hero.flat_to(f.global_position).normalized() * 16.0})
	if at_step("fight") or at_step("big") or at_step("mix"):
		G.hero.mend(9.0)


func _away_with_them() -> void:
	for f: Actor in g.foes.duplicate():
		_send_off(f)
	g._no_drops()
	pupils = []


## One that only jumps cannot be beaten: it goes by itself.
func _send_off(f: Actor) -> void:
	if f is Foe:
		(f as Foe).tame = 0
	f.hurt({"amount": 99999.0, "heavy": true})


## The crane that is nearest to him. The high ones come last.
func _next_crane() -> Vector3:
	var best := Vector3.INF
	var least := INF
	for c: Array in place().cranes:
		var l: float = G.hero.flat_to(c[1]).length() + 9.0 * float(c[1].y)
		if c[2] and l < least:
			least = l
			best = G.world.on_land(c[1].x, c[1].z)
	return best


func _straw(spots: Array) -> void:
	for p: Vector2 in spots:
		var at := G.world.on_land(RING_AT.x + p.x, RING_AT.z + p.y)
		var f := Foe.wait_at("straw", at, 1.0, at, 30.0)
		f.idle = false
		f.tame = 4
		f.face(Vector3.BACK, true)
		g.foes.append(f)
		G.fx.petals(at + Vector3(0, 0.8, 0), Color("f0d070"), 10, 4.0)


## Somewhere inside the ring, as near to this as can be.
func _in_ring(at: Vector3, r := 8.6) -> Vector3:
	var d := Vector2(at.x - RING_AT.x, at.z - RING_AT.z).limit_length(r)
	return G.world.on_land(RING_AT.x + d.x, RING_AT.z + d.y)


func _next_door() -> Vector3:
	for d: Array in place().doors:
		if not d[3]:
			return G.world.on_land(0, d[4] + 2.6)
	return Vector3.INF


## Paper doors: they only give way to somebody who comes with a dash.
func _doors() -> bool:
	var h: Hero = G.hero
	for k in place().doors.size():
		var d: Array = place().doors[k]
		var off: float = h.global_position.z - float(d[4])
		if d[3] or absf(off) > 2.4 or h.global_position.y > 4.6 or absf(h.global_position.x) > 4.0:
			continue
		if h.dash_t > 0.0 and h.dash_v.z * off < 0.0:
			place().tear(k)
			have += 1
			G.fx.quake(0.16)
			Snd.play("paper_great", h.global_position, 0.0, 1.0 + 0.06 * k)
			Snd.play("slice_02", h.global_position, -4.0, 0.9)
			aim = _next_door()
			_mark()
	return have >= need()


## Those that only jump: did he get out of the circle?
func _dodged(delta: float) -> bool:
	_keep_close(delta, 1 if at_step("dodge") else 2)
	for f: Foe in pupils:
		if f.state == "wind" and not _leaps.has(f):
			_leaps[f] = [g.blows.size(), int(G.hero.tally.get("block", 0)) + int(G.hero.tally.get("pop", 0))]
		elif _leaps.has(f) and f.state in ["roam", "rest"]:
			var was: Array = _leaps[f]
			_leaps.erase(f)
			if g.blows.size() > was[0]:
				G.hud.say("That one landed on you. Nothing lost: once more")
			elif int(G.hero.tally.get("block", 0)) + int(G.hero.tally.get("pop", 0)) > was[1]:
				G.hud.say("That works too. But this time, be gone")
			else:
				have += 1
				G.hud.number(G.hero.middle() + Vector3(0, 0.9, 0), "GONE!", Color("bfe4ff"), 1.0, true)
	return have >= need()


## They never stray far, and he never has to look for them.
func _keep_close(delta: float, many: int) -> void:
	pupils = pupils.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.alive)
	if pupils.size() < many:
		var side := 0.0 if many == 1 else (0.5 if pupils.is_empty() else -0.5)
		var new_ := g.add_foe("hopper", _in_ring(G.hero.global_position + G.cam.ahead().rotated(Vector3.UP, side) * 5.0))
		new_.tame = 2
		new_.wait = 1.4 * pupils.size()
		pupils.append(new_)
		return
	var h: Hero = G.hero
	var in_it := Vector2(h.global_position.x - RING_AT.x, h.global_position.z - RING_AT.z).length() < 13.0
	aim = Vector3.INF if in_it else G.world.on_land(RING_AT.x, RING_AT.z)
	_mark()
	for f: Foe in pupils:
		var lost_: bool = f.flat_to(h.global_position).length() > 8.0 or not G.cam.sees(f.middle())
		if not lost_ or not in_it or f.state != "roam" or not h.grounded:
			continue
		_rest += delta
		if _rest > 0.8:
			_rest = 0.0
			f.hop_to(_in_ring(h.global_position + G.cam.ahead() * 3.6))
		return
	_rest = 0.0


## They come down in front of him, inside the ring.
func _come(list: Array) -> void:
	var h: Hero = G.hero
	for i in list.size():
		var a := lerpf(-1.1, 1.1, (i + 0.5) / list.size()) + randf_range(-0.1, 0.1)
		var f := g.add_foe(list[i], _in_ring(h.global_position + G.cam.ahead().rotated(Vector3.UP, a) * randf_range(7.0, 9.0)))
		f.home = G.world.on_land(RING_AT.x, RING_AT.z)
		f.leash = 8.0
	Snd.play("step_back_02", h.global_position, 0.0, 0.7)


# ---------------------------------------------------------------- the three short fights
func fight() -> Dictionary:
	return TRIALS[trial]


func try_(id: String) -> void:
	behind(func() -> void: _begin_fight(id))


func _begin_fight(id: String) -> void:
	_no_out()
	g.sweep_up()
	card = ""
	G.hud.open = ""
	G.cam.fixed = {}
	var h: Hero = g.trio[id]
	g.play_as(h)
	h.level = {"q": 1, "e": 1, "r": 1, "c": 1}  # everybody tries the same one, whatever theirs can do by now
	g._own_levels = true
	h.max_hp = h.hearts()
	trial = id
	safe = false
	_set_down(RING_AT + Vector3(0, 0, 6.6))
	h.ring = 55.0
	hint = 0
	hint_done = -1.0
	wave = 0
	beaten = 0
	clock = 0.0
	_rest = 2.6
	_won = -1.0
	aim = Vector3.INF
	_mark()
	if fight().ward > 0.0:
		g.ward = Ward.put(G.world.on_land(RING_AT.x, RING_AT.z + 1.0), fight().ward)
	G.banner.emit(fight().name, "%s: %s" % [h.about.type, h.about.does], (h.about.col as Color).lightened(0.45))


func _fight(delta: float) -> void:
	var h: Hero = G.hero
	if _won >= 0.0:
		_won += delta
		if _won > 4.2:
			var id := trial
			behind(func() -> void: _back_to(id))
		return
	if wave > 0:
		clock += delta
	_hints(delta)
	if not g.foes.is_empty():
		return
	_rest -= delta
	if _rest > 0.0:
		return
	_rest = 1.4
	var waves: Array = fight().waves
	if wave < waves.size():
		_come(waves[wave])
		wave += 1
	elif hint < fight().hints.size():  # he has not found out yet what this one is about: two more
		beaten = 1
		if _wants_foes():
			_come(["hopper", "hopper"])
	else:
		_win()
	h.untouchable = maxf(h.untouchable, 0.2)


func _wants_foes() -> bool:
	return fight().hints[hint][0] != "mend"


func _hints(delta: float) -> void:
	if hint_done >= 0.0:
		hint_done += delta
		if hint_done > 0.8:
			hint_done = -1.0
			hint += 1
		return
	if hint >= fight().hints.size():
		return
	var tally: Dictionary = G.hero.tally
	var yes := false
	match fight().hints[hint][0]:
		"block": yes = int(tally.get("block", 0)) + int(tally.get("pop", 0)) > 0
		"rainbows": yes = int(tally.get("rainbow", 0)) >= 2
		"mend": yes = is_instance_valid(g.ward) and g.ward.whole()
		"asked": yes = int(tally.get("asked", 0)) > 0
		var what: yes = int(tally.get(what, 0)) > 0
	if yes:
		hint_done = 0.0
		Snd.play("small_bell_0%d" % (1 + hint % 3), Vector3.INF, -3.0, 1.0 + 0.08 * hint)


## His own feat in the trial, for the panel: not how many are down, but what this one is for.
func feat() -> String:
	var tally: Dictionary = G.hero.tally
	match trial:
		"duelist":
			var n := int(tally.get("rainbow", 0))
			return "%d RAINBOW%s" % [n, "" if n == 1 else "S"]
		"guardian":
			var n := int(tally.get("block", 0)) + int(tally.get("pop", 0))
			return "%d blow%s taken" % [n, "" if n == 1 else "s"]
		"maiden":
			var n := int(tally.get("asked", 0))
			return "%d new FRIEND%s" % [n, "" if n == 1 else "S"]
	return ""


## Whether he holds this one's umbrella just now: on its card, or as he takes it.
func stands_before(id: String) -> bool:
	return card == id or _vow >= 0.0 and G.hero.id == id


## How many of them are gone, of all that were to come.
func down() -> int:
	var n := 0
	for k in mini(wave, fight().waves.size()):
		n += (fight().waves[k] as Array).size()
	return maxi(n - (g.foes.size() if n < all_of_them() or beaten == 0 else 0), 0)


func all_of_them() -> int:
	var n := 0
	for w: Array in fight().waves:
		n += w.size()
	return n


func _win() -> void:
	_won = 0.0
	safe = true
	var h: Hero = G.hero
	var id := trial
	if not G.saved.tried.has(id):
		G.saved.tried.append(id)
		G.write(G.SAVE, G.saved)
	var said := ""
	match id:
		"duelist": said = "%d seconds, %d rainbows. They hardly saw you" % [int(clock), int(h.tally.get("rainbow", 0))]
		"guardian":
			var lost: float = g.ward.lost if is_instance_valid(g.ward) else 0.0
			said = "You took %d blows. %s" % [int(h.tally.get("block", 0)) + int(h.tally.get("pop", 0)), "The little one took none" if lost <= 0.0 else "The little one lost %s of its hearts" % str(lost).trim_suffix(".0")]
		"maiden": said = "%d came along, and the little one is well again" % int(h.tally.get("asked", 0))
	G.banner.emit("That is a %s" % h.about.name, said, (h.about.col as Color).lightened(0.45))
	Snd.play("awaken", Vector3.INF, -2.0, 1.1)
	G.world.bloom(G.world.on_land(RING_AT.x, RING_AT.z), 13.0)
	G.fx.petals(h.middle(), h.about.col, 44, 9.0)
	for f: Friend in g.pals.duplicate():
		f._off()


## Back in the court, before the umbrella he has just tried.
func _back_to(id: String) -> void:
	g.sweep_up()
	trial = ""
	safe = true
	_won = -1.0
	g.play_as(g.novice)
	var p: Vector3 = place().shown[id][1]
	_set_down(p + _outward(id) * 3.0, -_outward(id))
	G.hero.hp = G.hero.max_hp
	_start(number_of("choose"))
	look_at(id)


## A blow too many. In a fight he is tried again, in a lesson it cannot happen.
func fell() -> void:
	_down = 0.0


# ---------------------------------------------------------------- the three umbrellas
func _outward(id: String) -> Vector3:
	var p: Vector3 = place().shown[id][1]
	var d := (G.world.on_land(0, -34.0) - p) * Vector3(1, 0, 1)
	return d.normalized()


## He steps up to one: who he could be stands there, with what there is to say about it (the HUD's page "card").
func look_at(id: String) -> void:
	card = id
	near = {}
	var h: Hero = G.hero
	h.cancel()
	h.guard(false)
	h.steer = false
	h.visible = false
	var p: Vector3 = place().shown[id][1]
	var d := _outward(id)
	_out = g.trio[id]
	_out.visible = true
	_out.show_off = true
	_out.rise(G.world.on_land(p.x + d.x * 1.9, p.z + d.z * 1.9))
	_out.arm(false)
	_out.face(d.rotated(Vector3.UP, 0.28), true)
	var side := d.cross(Vector3.UP)  # to his left as he looks at it
	G.cam.fixed = {"eye": p + d * 7.4 + Vector3(0, 2.0, 0), "at": p - side * 2.05 + Vector3(0, 1.35, 0), "fov": 46.0}
	G.hud.open = "card"
	G.cam.grab(false)
	Snd.play("paper_01", p, -6.0, 1.1)


func _beside_the_card(delta: float) -> void:
	if is_instance_valid(_out):
		_out.pose(delta)
		_out._body(delta)


func _no_out() -> void:
	if is_instance_valid(_out) and _out != G.hero:
		_out.visible = false
	if is_instance_valid(_out):
		_out.show_off = false
	_out = null


## Not this one, or not yet.
func step_back() -> void:
	_no_out()
	card = ""
	var h: Hero = G.hero
	h.visible = true
	h.steer = true
	G.cam.let_go()
	_start(number_of("choose"))


## This one it is.
func take(id: String) -> void:
	_vow = 0.0
	var p: Vector3 = place().shown[id][1]
	var h: Hero = _out
	G.fx.beam(h.global_position, 1.5, 40.0, h.about.col, 3.4, 1.0)
	G.fx.wave(h.global_position, 7.0, h.about.col, 0.8)
	G.fx.petals(h.middle(), h.about.col, 60, 11.0, 1.2, 1.8)
	G.world.bloom(p, 11.0)
	Snd.play("awaken", h.global_position, 2.0, 1.0)
	Snd.play("chime", h.global_position, -4.0, 1.1)
	G.banner.emit("The %s" % h.about.name, h.about.line, (h.about.col as Color).lightened(0.45))
	var eye: Vector3 = G.cam.fixed.eye
	G.cam.fixed = {"eye": eye.lerp(h.middle(), 0.28), "at": h.middle() + Vector3(0, 0.45, 0), "fov": 46.0}


func _vowed(delta: float) -> void:
	_beside_the_card(delta)
	var was := _vow
	_vow += delta
	if was < 0.9 and _vow >= 0.9:
		G.fx.flower(_out.global_position, 3.4, _out.about.col, 1.4)
		G.fx.ring(_out.middle(), _out.about.col, 1.2, 0.5, 3.0)
	if _vow > 3.4:
		var id := card
		_vow = -1.0
		G.hud.open = ""
		behind(func() -> void: _off_to_parasol(id))


func _off_to_parasol(id: String) -> void:
	_clear()
	G.saved.stand = true
	G.saved.lessons = true
	g.choose(id)
	g.book().begun = true
	G.write(G.SAVE, G.saved)
	G.cam.grab(true)
	g.roam.begin()
	g.roam.going = {"to": "city", "t": 0.5, "there": true, "back": false}  # the same canopy opens over there


# ---------------------------------------------------------------- what is here, and F
func _look_round() -> void:
	near = {}
	if trial != "":
		return
	var h: Hero = G.hero
	for f: Folk in G.world.folk:
		if f.visible and h.flat_to(f.global_position).length() < Roam.NEAR and absf(f.global_position.y - h.global_position.y) < 1.8:
			near = {"do": "talk", "who": f, "line": "Talk to %s" % f.about.name}
	if step_ >= number_of("again") and near.is_empty():
		var least := 3.2
		for id: String in Stand.TAKE:
			var l: float = h.flat_to(place().shown[id][1]).length()
			if l < least:
				least = l
				near = {"do": "card", "id": id, "line": "Look at the %s's umbrella%s" % [Skills.JOBS[id].name, "s" if id == "duelist" else ""]}


func use() -> void:
	if not veil.is_empty() or not G.hero.alive or _vow >= 0.0:
		return
	if g.roam.talking:
		g.roam.use()
	elif near.get("do") == "talk":
		_talk(near.who)
	elif near.get("do") == "card":
		if step_ < number_of("choose"):
			_start(number_of("choose"))
		look_at(near.id)


func _talk(f: Folk) -> void:
	var up: bool = f == G.world.folk[1]
	var first: bool = at_step("again") if up else step_ <= number_of("haru")
	var what: Array = SAID["again" if first else "after"] if up else SAID["haru" if first else "before"]
	near = {}
	aim = Vector3.INF
	_mark()
	g.roam.tell(f, what, func() -> void:
		if at_step("haru") and done < 0.0 or at_step("again") and done < 0.0:
			did_it()
		elif at_step("look"):
			_start(number_of("haru"))
			did_it()
		else:
			_mark())


## Only whoever has done all this before.
func may_skip() -> bool:
	return G.saved.lessons and here() and trial == "" and card == "" and veil.is_empty() and not g.roam.talking and step_ < number_of("choose")


func skip() -> void:
	if may_skip():
		behind(func() -> void: begin(true))


## The light over the spot he should go to.
func _mark() -> void:
	if aim == _sign_at:
		return
	if _sign:
		G.fx.drop(_sign)
	_sign = null
	_sign_at = aim
	if aim != Vector3.INF:
		_sign = G.fx.beam(aim, 0.8, 34.0, Roam.GOLD, 0.0, 0.5)

class_name Game
extends Node3D
## One storm, from the first drops to the rainbow: three waves of umbrellas, the drummer, and what the weather does.
## After each of the four he makes one of his skills better, and keeps it.

# three storms, then they come round again with more of everyone. A wave is two groups: the second comes down when
# one or none of the first is left
const STORMS := [
	{"line": "The umbrellas have woken up", "bolts": 9, "waves": [
		[["hopper", "hopper", "hopper"], ["hopper", "hopper", "spitter"]],
		[["hopper", "spitter", "hopper", "spitter"], ["hopper", "hopper", "spitter", "hopper"]],
		[["whirler", "hopper", "spitter"], ["whirler", "spitter", "hopper"]]]},
	{"line": "More of the big ones, and lightning at the end", "bolts": 3, "waves": [
		[["spitter", "hopper", "spitter", "hopper"], ["whirler", "hopper", "hopper"]],
		[["hopper", "hopper", "hopper", "hopper", "hopper"], ["whirler", "spitter", "spitter"]],
		[["whirler", "whirler"], ["whirler", "spitter", "spitter", "hopper"]]]},
	{"line": "It strikes all the time now. Keep moving", "bolts": 1, "waves": [
		[["whirler", "spitter", "spitter"], ["hopper", "hopper", "hopper", "hopper"]],
		[["spitter", "spitter", "spitter", "spitter"], ["whirler", "whirler", "hopper"]],
		[["whirler", "spitter", "whirler", "spitter"], ["whirler", "whirler", "hopper", "hopper"]]]},
]
## [what it is called in the result, words]; the third is the class's own (Skills)
const GOALS := [["stood", "Never fell"], ["whole", "Lost no more than 3 hearts"], ["own", ""], ["pops", "4 blows thrown back"], ["flowers", "Half the meadow in flower"]]
const EASE := {"gentle": [0.5, 0.86, 0.85], "usual": [1.0, 1.0, 1.0], "fierce": [1.0, 1.14, 1.2]}  # harm, haste, strength
const TIPS := {
	"hop": "The pink circle is where it lands. Step out of it, or open your umbrella just before",
	"drop": "Drops can go back: open your umbrella at the last moment",
	"spin": "The big one runs down the pink lane. Step aside, or jump",
	"ring": "Jump when the pink ring reaches your feet",
	"seed": "Seeds open where the pink grows. Don't stand still",
	"bolt": "Lightning strikes where a circle fills. Keep moving",
	"swipe": "The mallet swings when the pink fan is full. Step out, or dash through it",
	"leap": "When he jumps, leave the big circle before it fills",
}
const YELLOW := Color(1.0, 0.78, 0.25)
const START := Vector3(0, 0, 15)

var places := {}              ## the city, the meadow, the grove: every World by its name
var sky: Skies
var trio := {}                ## the three classes, always there; G.hero is the one he plays
var novice: Hero              ## and what he is before he has chosen one
var foes: Array = []          ## everyone who can be struck
var pals: Array = []          ## spirits that came over to the Shrine Maiden
var leaving: Array = []       ## beaten, on their way up into the sky
var boss: Boss
var friend: Boss              ## the small cloud, afterwards
var roam: Roam                ## walking about between the storms: the people, the missions, the packs
var school: School            ## the first lessons, and the three umbrellas to choose from
var ward: Ward                ## the little one in a trial fight
var state := "title"
var t := 0.0
var wave := 0
var haste := 1.0
var strength := 1.0
var tough := 1.0              ## and how strong they are in the place he is in, when there is no storm
var sunshine := 0.0           ## the great sunshower keeps the sky open for a while
var drums := 0
var drops: Array = []         ## [at, vel, size, by, mine, node, age]
var gifts: Array = []         ## hearts that lie about: [node, at, age]
var paused := false
var clock := 0.0
var falls := 0
var number := 1               ## which storm this is; each class remembers how far it has come
var harm := 1.0
var clock_all := 0.0          ## all time that passes in the game
var strikes: Array = []       ## lightning on its way: [spot, when, r]
var dolls: Array = []         ## what he may make better: [node, at, key, age]
var result := {}              ## a storm weathered: what the last page shows
var _next_bolt := 0.0
var lesson: Array = []        ## the lesson: its steps
var step_ := 0                ## which one
var step_t := 0.0
var step_done := -1.0
var pupil: Foe
var blows: Array = []         ## what got through to him: [what, hearts, was it in view]
var _slow := 1.0
var _slow_for := 0.0
var _storm := 0.35
var _fps_in := 0.0


func build() -> void:
	G.game = self
	for p: World in [City.new(), Meadow.new(), Grove.new(), Stand.new()]:
		G.world = p
		add_child(p)
		p.build()
		p.visible = false
		places[p.id] = p
	sky = Skies.new()
	add_child(sky)
	sky.build(places.meadow)
	places.meadow.enter()
	G.fx = Fx.new()
	add_child(G.fx)
	G.fx.build()
	G.cam = Cam.new()
	add_child(G.cam)
	for id: String in Skills.ORDER:
		var h := Hero.new()
		add_child(h)
		h.begin(id)
		h.global_position = G.world.on_land(START.x, START.z)
		h.face(Vector3.FORWARD, true)
		trio[id] = h
	novice = Hero.new()
	add_child(novice)
	novice.begin("novice")
	novice.visible = false
	G.hero = trio[G.saved.job]
	roam = Roam.new()
	add_child(roam)
	roam.g = self
	school = School.new()
	add_child(school)
	school.g = self
	for s: Array in places.meadow.sleepers.duplicate():
		s.append(G.fx.beam(s[0] - Vector3(0, 1, 0), 1.1, 60.0, Hero.WARM, 0.0, 0.55))  # a light to glide to
		if G.saved.awake.has(s[1]):
			_wake(s, true)


## Another place round him. Only the one he is in is there.
func to_place(id: String) -> void:
	var was: World = G.world
	G.world = places[id]
	G.world.enter(was)
	for s: Array in places.meadow.sleepers:
		if s.size() > 3:
			s[3].visible = id == "meadow"


## What the class he plays has kept: storm, levels, best, taught.
func book() -> Dictionary:
	return G.saved.jobs.get(G.hero.id, _nobody)
var _nobody := Skills.fresh() ## the Novice's: nothing of it is kept


## Everybody he can be.
func everyone() -> Array:
	return trio.values() + [novice]


## He is this one now, and the others are gone. What he has chosen for good stays as it was.
func play_as(h: Hero) -> void:
	G.hero = h
	_alone()


## Whoever a blow of theirs can hit.
func ours() -> Array:
	return [G.hero] + pals + ([ward] if is_instance_valid(ward) else [])


## Nothing costs him a heart just now: a lesson, or the practice ground.
func safe() -> bool:
	return state in ["lesson", "yard"] or state == "school" and school.safe


## Another class. Only between two storms.
func choose(id: String) -> void:
	G.hero = trio[id]
	G.saved.job = id
	G.write(G.SAVE, G.saved)


## Only the one he plays is in the world.
func _alone() -> void:
	for h: Hero in everyone():
		h.visible = h == G.hero
		h.show_off = false
		h.scale = Vector3.ONE


## A storm begins. `n` is which one: each is a little darker than the last.
func begin(n := 0) -> void:
	number = n if n > 0 else int(book().storm)
	n = number
	sweep_up()
	to_place("meadow")
	_alone()
	var k := n - 1
	tough = 1.0
	set_ease()
	G.hero.tally = {}
	G.hero.ring = 0.0
	G.hero.max_hp = G.hero.hearts()
	_storm = minf(0.36 + 0.12 * k, 0.75)
	storm_to(_storm)
	G.world.rainbow_want = 0.25 if k == 0 else 0.0
	G.world.wilt()
	G.hero.rise(G.world.on_land(START.x, START.z))
	G.hero.untouchable = 1.0
	G.hero.face(Vector3.FORWARD, true)
	G.cam.fixed = {}
	G.cam.behind(G.hero)
	G.cam.pitch = -0.20
	wave = 0
	drums = 0
	clock = 0.0
	falls = 0
	if n == 1 and not book().taught:
		_teach_begin("storm")
	else:
		go("calm")
		t = -1.2
		G.banner.emit("Storm %d" % n if n > 1 else "The first storm", STORMS[k % 3].line, Color("fff0c8"))
	Snd.music("meadow")


## How hard it hits, how fast it is and how much it takes: from the storm and from the setting.
func set_ease() -> void:
	var k := number - 1
	var ease_: Array = EASE.get(G.settings.storm, EASE.usual)
	harm = ease_[0]
	haste = minf(1.0 + 0.06 * k, 1.35) * float(ease_[1])
	strength = minf(1.0 + 0.16 * k, 2.2) * float(ease_[2]) * tough


## Nothing left of the last storm.
func sweep_up() -> void:
	for f: Actor in foes + leaving + pals:
		f.queue_free()
	foes.clear()
	leaving.clear()
	pals.clear()
	if is_instance_valid(ward):
		ward.queue_free()
	ward = null
	for h: Hero in everyone():
		h.clean()
	if _own_levels:
		G.hero.level = book().levels
		_own_levels = false
	if is_instance_valid(friend):
		friend.queue_free()
	friend = null
	boss = null
	G.world.rounds[G.world.giant] = [0.0, 0.0, 0.0, -60.0, -60.0]
	for d: Array in drops:
		G.fx.drop(d[5])
	drops.clear()
	for g: Array in gifts:
		g[0].queue_free()
	gifts.clear()
	_no_dolls()
	_more = []
	_no_strikes()
	blows.clear()
	result = {}
	pupil = null
	roam.pack_up()


func go(s: String) -> void:
	state = s
	t = 0.0


func storm_to(v: float) -> void:
	G.world.storm_want = v


func add_foe(kind: String, at: Vector3) -> Foe:
	at.y = G.world.ground(at.x, at.z)
	var f := Foe.call_down(kind, at, strength)
	foes.append(f)
	return f


## How many are cross with him just now. A pack nobody woke does not count.
func awake() -> int:
	if state != "roam":
		return foes.size()
	var n := 0
	for f: Actor in foes:
		n += 0 if f is Foe and (f as Foe).idle else 1
	return n


## Only so many attack at once; the others wait their turn, hopping.
func my_turn(who: Actor) -> bool:
	if G.hero.untouchable > 0.6 and not is_instance_valid(ward) or safe():
		return false
	var c := 0
	for f: Actor in foes:
		if f != who and f.alive and (f.get("turn") == true or f is Boss and f.state not in ["roam", "rest", "sulk"]):
			c += 1
	return c < (1 if strength < 1.2 else 2) + (1 if awake() > 4 or is_instance_valid(ward) and school.trial == "guardian" else 0)


## They come down where he can see them: an arc in front.
func _come_down(list: Array) -> void:
	list = list.duplicate()
	for k in (number - 1) / 3:
		if list.size() < 6:
			list.append(["hopper", "spitter"][k % 2])
	for i in list.size():
		var a := lerpf(-1.35, 1.35, (i + 0.5) / list.size()) + randf_range(-0.12, 0.12)
		var spot := G.hero.global_position + G.cam.ahead().rotated(Vector3.UP, a) * randf_range(7.5, 11.0)
		if Vector2(spot.x, spot.z).length() > 23.0:
			spot *= 20.0 / Vector2(spot.x, spot.z).length()
		add_foe(list[i], spot)
	Snd.play("step_back_02", G.hero.global_position, 0.0, 0.7)
var _more: Array = []


func fell(f: Actor) -> void:
	foes.erase(f)
	leaving.append(f)
	if f.heavy or randf() < 0.16 and G.hero.hp < G.hero.max_hp * 0.7:
		gift(f.global_position)
	_one_less()


## One of them has come over to him: it is no longer against him, and does not leave.
func turned(f: Foe) -> void:
	f.alive = false
	foes.erase(f)
	leaving.erase(f)
	f.queue_free()
	_one_less()


func _one_less() -> void:
	if state == "wave" and foes.size() <= 1 and not _more.is_empty():
		_come_down(_more.pop_front())
	elif state == "wave" and foes.is_empty():
		_no_drops.call_deferred()  # it may have been one of them that beat the last one
		go("clear")


func left(f: Actor) -> void:
	leaving.erase(f)
	f.queue_free()


static func _heart() -> ArrayMesh:
	var c := Clay.new()
	var pts := 24
	var o := c.point(Vector3(0, 0.02, 0.10), Vector3.BACK, Color("ff8a94"))
	var o2 := c.point(Vector3(0, 0.02, -0.10), Vector3.FORWARD, Color("ff8a94"))
	for k in pts + 1:
		var a := TAU * k / pts
		var p := Vector3(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a), 0) / 52.0
		c.point(p, p.normalized(), Color("ff4a5c"))
	for k in pts:
		c.idx.append_array([o, o2 + 1 + k, o2 + 2 + k, o2, o2 + 2 + k, o2 + 1 + k])
	return c.mesh(Clay.prop_mat())


func gift(at: Vector3) -> void:
	var m: MeshInstance3D = G.world.show_mesh(Clay.kept("heart", _heart), Transform3D.IDENTITY, self)
	gifts.append([m, at, 0.0])


func hero_fell() -> void:
	if state == "roam":
		roam.fell()
		return
	if state == "school":
		school.fell()
		return
	falls += 1
	go("lost")
	storm_to(maxf(G.world.storm_want, 0.75))


func boss_fell() -> void:
	foes.erase(boss)
	_no_strikes()
	for f: Actor in foes.duplicate():
		f.hurt({"amount": 9999.0, "heavy": true})
	_no_drops()
	friend = boss
	boss = null
	go("won")
	sunshine = 0.0
	storm_to(0.0)
	G.world.rainbow_want = 1.0
	G.world.bloom(Vector3.ZERO, 44.0)
	_judge()
	book().storm = maxi(int(book().storm), number + 1)
	_words_after = roam.weathered()
	G.write(G.SAVE, G.saved)
	Snd.play("awaken", G.hero.global_position, 2.0, 0.9)


var _words_after: Array = []  ## what the mission says when the storm that ended it is over


## What is still in the air is only rain now.
func _no_drops() -> void:
	for d: Array in drops:
		G.fx.splash(d[0], 8, 3.0)
		G.fx.drop(d[5])
	drops.clear()


## Time runs slowly for a moment (real seconds).
func bend(scale_: float, seconds: float) -> void:
	_slow = scale_
	_slow_for = seconds


func call_out(line: String) -> void:
	if line != "":
		G.hud.say(line)


# ---------------------------------------------------------------- things in the air
func drop(at: Vector3, v: Vector3, size: float, by: Actor) -> void:
	drops.append([at, v, size, by, false, G.fx.orb(at, size, Color("4aa8ff")), 0.0])


func _drops(delta: float) -> void:
	var h: Hero = G.hero
	for d: Array in drops:
		d[6] += delta
		if d[4] and is_instance_valid(d[3]) and d[3].alive:
			d[1] = (d[1] as Vector3).lerp((d[3].middle() - d[0]).normalized() * 24.0, 1.0 - exp(-8.0 * delta))
		d[0] += d[1] * delta
		d[5].global_position = d[0]
		if randf() < delta * 22.0:
			G.fx.spark(d[0], -d[1] * 0.1 + Vector3(randfn(0, 0.6), 0.4, randfn(0, 0.6)), 0.4, 0.09, Color("bfe4ff") if not d[4] else Color("ffe08a"), Fx.STREAK, 9.0, 1.0)
		var over := false
		if not d[4]:
			if is_instance_valid(ward) and d[0].distance_to(ward.middle()) < d[2] + 0.5:
				ward.hurt({"what": "drop", "amount": 0.5, "knock": (d[1] as Vector3).normalized() * 3.0, "by": d[3] if is_instance_valid(d[3]) else null, "at": d[0] - d[1] * 0.2})
				over = true
			elif d[0].distance_to(h.middle()) < d[2] + 0.62:
				var r := h.hurt({"what": "drop", "amount": 0.5, "knock": (d[1] as Vector3).normalized() * 5.0, "by": d[3] if is_instance_valid(d[3]) else null, "at": d[0] - d[1] * 0.2})
				if r < 0.0:
					d[4] = true
					d[1] = -d[1] * 2.4
					d[6] = 0.0
					d[5].set_instance_shader_parameter("col", Color("ffd05a"))
					continue
				over = h.untouchable < 0.2 or r > 0.0 or h.guarding
		else:
			for f: Actor in foes.duplicate():
				if f.alive and d[0].distance_to(f.middle()) < d[2] + f.radius + 0.5:
					h.strike_one(f, 2.4, {"heavy": true, "knock": 5.0, "wet": true, "col": Color("ffd05a"), "from": d[0] - d[1]})
					over = true
					break
		if over or d[6] > 5.0 or d[0].y < G.world.ground(d[0].x, d[0].z):
			G.fx.splash(d[0], 10, 4.0)
			G.fx.drop(d[5])
			d[2] = -1.0
	drops = drops.filter(func(d: Array) -> bool: return d[2] > 0.0)


func _gifts(delta: float) -> void:
	for g: Array in gifts:
		g[2] += delta
		var at: Vector3 = g[1]
		var d: Vector3 = G.hero.global_position - at
		if g[2] > 0.6 and d.length() < 5.0 and G.hero.alive:
			g[1] += d.normalized() * delta * (9.0 - d.length())
		# it follows him up when he jumps, and always comes down again; over the edge it waits in the air
		at = g[1]
		var under: float = G.world.ground(at.x, at.z)
		at.y = maxf(under, at.y - 3.5 * delta) if under > -20.0 else at.y
		g[1] = at
		g[0].transform = Transform3D(Basis(Vector3.UP, g[2] * 2.4).scaled(Vector3.ONE * (1.0 + 0.08 * sin(g[2] * 6.0))), at + Vector3(0, 0.8 + 0.12 * sin(g[2] * 3.0) + sin(PI * clampf(g[2] / 0.5, 0.0, 1.0)) * 1.4, 0))
		if g[2] > 0.6 and d.length() < 1.1 and G.hero.alive:
			G.hero.hp = minf(G.hero.hp + 1.0, G.hero.max_hp)
			G.hud.pulse = 1.0
			for f: Friend in pals:
				f.give_light(5.0)
			G.fx.petals(G.hero.middle(), Color("ff9aa8"), 14, 4.0)
			Snd.play("mend", G.hero.global_position, -4.0, 1.3)
			g[0].queue_free()
			g[2] = -99.0
	gifts = gifts.filter(func(g: Array) -> bool: return g[2] > -50.0)


## Lightning: a circle that fills, then the strike. From the drummer, and later from the storm itself.
func call_bolt(spot: Vector3, r: float, wait: float) -> void:
	spot.y = G.world.ground(spot.x, spot.z)
	strikes.append([spot, clock_all + wait, r])
	G.fx.mark(Fx.ROUND, spot, r, Fx.DANGER, wait)


## A seed on its way: the pink grows where it lands, and what comes up there stings.
func sow(from: Vector3, spot: Vector3, r: float, wait: float) -> void:
	spot.y = G.world.ground(spot.x, spot.z)
	if spot.y < -4.0:
		return
	strikes.append([spot, clock_all + wait, r, G.fx.orb(from, 0.22, Color("d8f07a")), from, clock_all])
	G.fx.mark(Fx.ROUND, spot, r, Fx.DANGER, wait)


func _no_strikes() -> void:
	for s: Array in strikes:
		if s.size() > 3 and s[3]:
			G.fx.drop(s[3])
	strikes.clear()


func _open_seed(s: Array) -> void:
	G.fx.flower(s[0], s[2] * 1.3, Color("ff8fc0"), 0.7)
	G.fx.petals(s[0] + Vector3(0, 0.4, 0), Color("ff9ac8"), 14, 7.0, 0.4)
	G.fx.wave(s[0], s[2] * 1.15, Color("d8f07a"), 0.3)
	Snd.play("bloom_01", s[0], -7.0, 1.5)
	for h: Actor in ours():
		if h.alive and h.flat_to(s[0]).length() < s[2] + 0.2 and absf(h.global_position.y - s[0].y) < 1.5:
			h.hurt({"what": "seed", "amount": 0.5, "knock": -h.flat_to(s[0]).normalized() * 3.0, "lift": 5.0, "by": null, "at": s[0]})


func _bolts() -> void:
	for s: Array in strikes:
		if s.size() > 3:
			var k := clampf((clock_all - s[5]) / 0.55, 0.0, 1.0)
			if s[3]:
				s[3].global_position = (s[4] as Vector3).lerp(s[0], k) + Vector3(0, sin(PI * k) * 2.2 + 0.1, 0)
				if k >= 1.0:
					G.fx.drop(s[3])
					s[3] = null
			if clock_all >= s[1]:
				_open_seed(s)
		elif clock_all >= s[1]:
			G.world.bolt = maxf(G.world.bolt, 0.45)
			lightning(s[0] + Vector3(randf_range(-3, 3), 26, randf_range(-3, 3)), s[0])
			G.fx.beam(s[0], 0.7, 24.0, Color(1.0, 0.92, 0.55), 0.22, 1.2)
			G.fx.star(s[0] + Vector3(0, 0.6, 0), YELLOW, 2.6, 0.2)
			G.fx.wave(s[0], s[2] * 1.2, YELLOW, 0.35)
			G.fx.burst(s[0], YELLOW, 12, 10.0, 0.15)
			G.fx.quake(0.25)
			Snd.play("spit", s[0], 1.0, 0.7)
			var h: Hero = G.hero
			if h.flat_to(s[0]).length() < s[2] + 0.2 and h.global_position.y < s[0].y + 3.0:
				h.hurt({"what": "bolt", "amount": 0.5, "knock": -h.flat_to(s[0]).normalized() * 4.0, "lift": 4.0, "by": null, "at": s[0]})
	strikes = strikes.filter(func(s: Array) -> bool: return clock_all < s[1])


func lightning(a: Vector3, b: Vector3, size := 0.22) -> void:
	G.fx.zap(a, b, Color(1.0, 0.90, 0.45), size * 1.6, 0.26)
	if size > 0.15:
		G.fx.zap(a, b, Color(1.0, 0.96, 0.75), size * 0.9, 0.20)


# ---------------------------------------------------------------- the umbrellas asleep on the isles
const DREAMS := {"fork": ["The Fork", "Three points, one storm"], "pike": ["The Pike", "A blade on a long shaft"], "wand": ["The Wand", "Small, quick and full of mischief"]}


func _sleepers() -> void:
	for s: Array in G.world.sleepers.duplicate():
		if G.hero.alive and G.hero.global_position.distance_to(s[0]) < 1.9 and G.hero.grounded:
			_wake(s)


func _wake(s: Array, quietly := false) -> void:
	G.world.sleepers.erase(s)
	if s.size() > 3:
		G.fx.drop(s[3])
	var u: Umbrella = s[2]
	_awake.append(u)
	u.want = 1.0
	u.glow_want = 0.5
	if quietly:
		return
	G.saved.awake.append(s[1])
	G.write(G.SAVE, G.saved)
	for id: String in trio:
		(trio[id] as Hero).max_hp = (trio[id] as Hero).hearts()
	G.hero.hp = G.hero.max_hp
	G.hud.pulse = 1.0
	G.fx.petals(s[0], u.colour, 40, 8.0)
	G.fx.wave(s[0], 6.0, Hero.WARM)
	G.fx.beam(s[0], 1.0, 18.0, Hero.WARM, 1.2, 0.8)
	G.banner.emit("%s is awake" % DREAMS[s[1]][0], "%s, one day. For now: one more heart for all three" % DREAMS[s[1]][1], Hero.WARM)
	Snd.play("awaken", s[0], 0.0, 1.1)
var _awake: Array = []


# ---------------------------------------------------------------- each frame
## Everything that will ever appear, shown once behind the loading page: what the graphics card has seen before does
## not make the picture stop in the middle of a fight.
func warm_up() -> void:
	Snd.fetch()
	state = "warm"
	paused = true
	var at := G.world.on_land(0.0, 12.0) + Vector3(0, 1.2, 0)
	var things: Array = []
	for i in Foe.KINDS.size():
		var f := Foe.call_down(Foe.KINDS.keys()[i], at, 1.0)
		f.global_position = at + Vector3(i * 1.6 - 3.2, 0, 0)
		things.append(f)
	var b := Boss.new()
	add_child(b)
	b.begin()
	b.global_position = at + Vector3(0, 0, -6)
	things.append(b)
	for id: String in Skills.ORDER:
		for k: String in Skills.KEYS:
			things.append(G.world.show_mesh(_doll_of(id, k), Transform3D(Basis.IDENTITY, at + Vector3(0, 1, 1)), self))
	for kind: String in Foe.KINDS:
		things.append(Friend.call_up(kind, at + Vector3(2, 0, 0), 9.0))
	things.append(G.world.show_mesh(Clay.kept("warmcloud", ShrineMaiden._cloud), Transform3D(Basis.IDENTITY, at + Vector3(-1, 1, 1)), self))
	for id: String in ["pike", "fork", "wand"]:
		things.append(Umbrella.make(id))
		add_child(things[-1])
		things[-1].global_position = at
	things.append(G.world.show_mesh(Clay.kept("heart", _heart), Transform3D(Basis.IDENTITY, at + Vector3(1, 1, 1)), self))
	G.cam.fixed = {"eye": at + Vector3(0, 2.5, 9), "at": at, "fov": 70.0}
	G.cam.frame(0.0)
	var sheets := []
	for id: String in Moves.R:
		var whose: Hero = trio.guardian if id.begins_with("g_") else (trio.maiden if id.begins_with("m_") else (novice if id.begins_with("n_") else trio.duelist))
		for sheet: Array in Moves.paint(id, whose.puppet):
			sheets.append(G.fx.trail(sheet[0], Transform3D(Basis.IDENTITY, at), Hero.RAIN))
			G.fx.stroke(sheets[-1], 0.1, 0.2, 0.3, 0.0)
	for turn in 3:
		for k: int in [Fx.ROUND, Fx.FAN, Fx.LANE, Fx.RIPPLE]:
			G.fx.mark(k, at, 3.0, Fx.DANGER, 0.4, 1.0, 0.0, -999.0, 5.0)
		G.fx.wave(at, 3.0, Color.WHITE)
		G.fx.crack(at, 2.0, YELLOW, 0.4)
		G.fx.canopy(at, 3.0, Hero.PAPER, 0.5)
		G.fx.flower(at, 3.0, Hero.WARM, 0.5)
		G.fx.mark(Fx.WHIRL, at, 3.0, Hero.STEEL, 0.5)
		G.fx.mark(Fx.SHELTER, at, 3.0, Hero.STEEL, 0.5)
		G.fx.zap(at, at + Vector3(1, 3, 0), Hero.BOLT, 0.3, 0.3)
		G.fx.gash(at, Vector3(2, 1, 0), Color.WHITE, 0.3, 0.3)
		G.fx.ring(at, YELLOW)
		G.fx.star(at, YELLOW)
		G.fx.slash(at, 0.0, 2.0, Hero.RAIN)
		G.fx.beam(at, 1.0, 10.0, YELLOW, 0.3)
		G.fx.hit(at, at + Vector3(0, 0, 2), Hero.SUN, true, true)
		G.fx.petals(at, Color.WHITE, 8)
		G.fx.splash(at, 8)
		G.fx.dust(at, 6)
		G.fx.burst(at, Color.WHITE)
		G.fx.orb(at, 0.4, Hero.RAIN, 0.3)
		G.hud._show = 1.0
		G.hud.number(at, "RAINBOW! SLIPPED THUNDERCLAP FRIEND +", Color.WHITE, 1.0)
		G.hud.number(at, "POP 0123456789", Color.WHITE, 1.0)
		for h: Hero in everyone():
			for u: Umbrella in h.held():
				u.set_open(turn * 0.5)
		await get_tree().process_frame
		await get_tree().process_frame
	for id: String in places:
		to_place(id)
		for eye: Vector3 in [Vector3(4, 9, 44), Vector3(-30, 7, -26)]:
			G.cam.fixed = {"eye": eye, "at": Vector3(0, 3, 0), "fov": 75.0}
			for f: Folk in G.world.folk:
				f.tick(0.03, Vector3(0, 0, 99))
			await get_tree().process_frame
			await get_tree().process_frame
	to_place("meadow")
	for n: MeshInstance3D in sheets:
		G.fx.drop(n)
	for x: Node in things:
		x.queue_free()
	for h: Hero in everyone():
		for u: Umbrella in h.held():
			u.set_open(0.0)
	G.fx.shake = 0.0
	G.cam.fixed = {}
	G.fx.clock += 9.0
	G.hud._words.clear()
	G.hud._show = 0.0
	paused = false
	state = "title"


func _process(real: float) -> void:
	if G.hero == null or G.cam == null or G.hud == null:
		return
	_fps_in -= real
	if _fps_in < 0.0:
		_fps_in = 3.0
		G.watch(Engine.get_frames_per_second())
	var delta := minf(real, 0.05)
	if paused:
		G.cam.frame(0.0)
		return
	if _slow_for > 0.0:
		_slow_for -= delta
		delta *= _slow
	G.fx.clock += delta * Fx.PACE
	RenderingServer.global_shader_parameter_set("now", G.fx.clock)
	if state == "title":
		for id: String in trio:
			var h: Hero = trio[id]
			h.pose(delta)
			h._body(delta)
	else:
		clock += delta if state in ["wave", "boss"] else 0.0
		clock_all += delta
		_flow(delta)
		G.hero.step(delta)
		for f: Actor in foes.duplicate():
			f.step(delta)
		for f: Friend in pals.duplicate():
			f.step(delta)
		for f: Actor in leaving.duplicate():
			f.step(delta)
		if is_instance_valid(friend):
			friend.step(delta)
		if is_instance_valid(ward):
			ward.step(delta)
		_drops(delta)
		_gifts(delta)
		_bolts()
		_dolls(delta)
		_sleepers()
	for u: Umbrella in _awake:
		u.tick(delta)
	if sunshine > 0.0:
		sunshine -= delta
		G.world.storm = move_toward(G.world.storm, 0.0, delta * 2.2)
		G.world.rainbow = move_toward(G.world.rainbow, 1.0, delta * 2.0)
	G.world.step(delta)
	sky.step(delta)
	G.cam.frame(delta)
	G.world.follow(G.cam.eye.global_position, G.hero.global_position)
	sky.follow(G.cam.eye.global_position, G.world)
	G.fx.follow(G.cam.eye.global_position)


func _flow(delta: float) -> void:
	t += delta
	var storm: Dictionary = STORMS[(number - 1) % 3]
	if state == "wave" and wave >= int(storm.bolts):
		_next_bolt -= delta
		if _next_bolt < 0.0:
			_next_bolt = randf_range(2.2, 3.6) / haste
			call_bolt(G.hero.global_position + Vector3(G.hero.vel.x, 0, G.hero.vel.z) * 0.6 + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 2.0, 1.25)
	match state:
		"roam":
			roam.tick(delta)
		"school":
			school.tick(delta)
		"lesson":
			roam.people(delta)
			if roam.going.is_empty():
				_teach(delta)
			else:
				roam._travel(delta)  # the canopy is still folding away
		"yard":
			_yard(delta)
		"calm":
			if t > 1.6:
				if wave < storm.waves.size():
					_more = storm.waves[wave].duplicate()
					_come_down(_more.pop_front())
					wave += 1
					go("wave")
				else:
					go("thunder")
					storm_to(1.0)
					G.world.rainbow_want = 0.0
					G.world.bolt = 1.0
					Snd.play("drum_far", G.hero.global_position, 0.0, 0.6)
					Snd.music("drummer")
					G.banner.emit("Gorogoro", "The thundercloud nobody shares an umbrella with", Color("ffe08a"))
		"clear":
			if t > 1.6:
				gift(G.hero.global_position + G.cam.ahead() * 3.0 + Vector3(0.9, 0, 0))
				storm_to(minf(_storm + 0.14 * wave, 0.85))
				if dolls_left().is_empty():
					go("calm")
				else:
					_offer()
					go("choose")
		"thunder":
			if randf() < delta * 1.2:
				G.world.bolt = 0.8
			if t > 2.4:
				boss = Boss.new()
				add_child(boss)
				boss.begin(strength)
				G.cam.glance(boss, 2.6)
				foes.append(boss)
				go("boss")
		"lost":
			if t > 2.6 and G.hud.open == "":
				G.hud.open = "lost"
				G.cam.grab(false)
		"won":
			if t > 4.2 and t - delta <= 4.2 and not dolls_left().is_empty():
				_offer()
			if t > 5.5 and t - delta <= 5.5:
				var said := _words_after if not _words_after.is_empty() else ["Rainbow", "He only wanted someone to ask him in"]
				G.banner.emit(said[0], said[1], Color("ffe8b0"))
			if t > 4.2 and not result.get("shown", true):
				for a: Array in G.world.gates:
					if G.hero.flat_to(a[0]).length() < 3.4 and absf(G.hero.global_position.y - a[0].y) < 3.0:
						# he need not wait for the last page: the gate is open, and his doll waits for him
						result.shown = true
						roam.stay()
						return
			if not dolls.is_empty() and G.hero.flat_to(dolls[dolls.size() / 2][1]).length() > 16.0 and G.hero.grounded:
				_no_dolls()
				_offer()
			if t > 8.5 and dolls.is_empty() and G.hud.open == "" and not result.get("shown", true):
				result.shown = true
				G.hud.open = "won"
				G.cam.grab(false)


## Fallen: up again where the storm was, the same wave from its start.
func again() -> void:
	for f: Actor in foes:
		f.queue_free()
	foes.clear()
	for d: Array in drops:
		G.fx.drop(d[5])
	drops.clear()
	_no_strikes()
	_more = []
	_no_dolls()
	for f: Friend in pals:
		f.queue_free()
	pals.clear()
	var was_boss := boss != null
	boss = null
	G.world.rounds[G.world.giant] = [0.0, 0.0, 0.0, -60.0, -60.0]
	G.hero.rise(G.world.on_land(START.x, START.z))
	G.hero.face(Vector3.FORWARD, true)
	G.cam.behind(G.hero)
	storm_to(_storm)
	if not was_boss:
		wave = maxi(wave - 1, 0)
	go("calm")


# ---------------------------------------------------------------- upgrades: weather dolls, one for each skill
## The keys he may still make better now. Four levels a storm, so that nobody has to play the first one over and over.
func dolls_left() -> Array:
	var have := 0
	for k: String in Skills.KEYS:
		have += int(book().levels[k]) - 1
	if state != "roam" and have - int(book().tale.won) >= 4 * number:
		return []  # what a mission gave him does not count against the storms
	return Skills.KEYS.filter(func(k: String) -> bool: return int(book().levels[k]) < Skills.MOST)


func _offer() -> void:
	var bag := dolls_left()
	var ahead := G.cam.ahead()
	var middle := G.hero.global_position + ahead * (7.0 if state != "roam" else 5.0)
	middle.y = 0.0
	var most := 19.0 if state != "roam" else 35.0
	if middle.length() > most:
		middle = middle.normalized() * most
	ahead = (middle - G.hero.global_position) * Vector3(1, 0, 1)
	ahead = ahead.normalized() if ahead.length() > 1.0 else G.cam.ahead()
	# the row that has the most room: straight ahead, or a little to one side
	var room := -1.0
	var from := ahead
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var way := from.rotated(Vector3.UP, turn)
		var mid := G.hero.global_position + way * (7.0 if state != "roam" else 5.0)
		if Vector2(mid.x, mid.z).length() > most + 1.0:
			continue
		var least := 9.0
		for i in bag.size():
			least = minf(least, _room(_place_in_row(mid, way, i, bag.size())))
		if least > room + 0.3:
			room = least
			middle = mid
			ahead = way
		if room > 1.6:
			break
	for i in bag.size():
		var at := _place_in_row(middle, ahead, i, bag.size())
		at.y = G.world.ground(at.x, at.z)
		at = G.world.push_out(at, 1.2)  # not inside a house or a tree
		at.y = G.world.floor_at(at.x, G.hero.global_position.y, at.z, 1.5).x
		var node: MeshInstance3D = G.world.show_mesh(_doll_of(G.hero.id, bag[i]), Transform3D(Basis.IDENTITY, at + Vector3(0, 9, 0)), self)
		dolls.append([node, at, bag[i], -0.12 * i])
	if not bag.is_empty():
		Snd.play("chime", G.hero.global_position, -8.0, 1.2)


func _place_in_row(middle: Vector3, ahead: Vector3, i: int, n: int) -> Vector3:
	var off := i - (n - 1) * 0.5
	return middle + ahead.cross(Vector3.UP) * off * 3.7 - ahead * absf(off) * 0.8


## How much free ground there is round this spot, for a doll: people, washing, houses, the edge.
func _room(at: Vector3) -> float:
	if G.world.off_edge(at.x, at.z, -2.5) or absf(G.world.ground(at.x, at.z) - G.hero.global_position.y) > 1.6:
		return 0.0
	var least := 9.0
	for c: Array in G.world.rounds:
		if c[4] > at.y:
			least = minf(least, Vector2(at.x - c[0], at.z - c[1]).length() - c[2])
	for f: Folk in G.world.folk:
		least = minf(least, Vector2(at.x - f.position.x, at.z - f.position.z).length() - 1.6)
	for t_: Array in roam.things:
		least = minf(least, Vector2(at.x - t_[1].x, at.z - t_[1].z).length() - 1.0)
	return least


func _doll_of(id: String, k: String) -> ArrayMesh:
	return Clay.kept("doll" + id + k, func() -> ArrayMesh: return _doll(Skills.JOBS[id][k].col))


## A little paper weather doll.
static func _doll(col: Color) -> ArrayMesh:
	var c := Clay.new()
	var paper := Color("fffaf0")
	c.lathe([[0.0, 0.30, paper], [0.10, 0.30, paper], [0.17, 0.10, paper], [0.30, -0.16, Color("e4e8f4")], [0.36, -0.30, Color("d5dcf0")], [0.0, -0.22, Color("b9c4e0")]], 14)
	c.ball(Vector3(0, 0.50, 0), Vector3(0.25, 0.24, 0.25), paper, Color("dfe6f6"), 16, 10)
	c.lathe([[0.12, 0.24, col], [0.17, 0.29, col], [0.12, 0.34, col]], 12)
	c.ball(Vector3(0.10, 0.20, -0.16), Vector3(0.08, 0.05, 0.03), col)
	c.ball(Vector3(-0.10, 0.20, -0.16), Vector3(0.08, 0.05, 0.03), col)
	c.tube([Vector3(0, 0.72, 0), Vector3(0, 1.25, 0)], [0.014], col, col, 5)
	for s: float in [-0.09, 0.09]:
		c.ball(Vector3(s, 0.53, -0.225), Vector3(0.026, 0.036, 0.015), Color("2a2338"))
	c.tube([Vector3(-0.05, 0.45, -0.232), Vector3(0, 0.43, -0.238), Vector3(0.05, 0.45, -0.232)], [0.010], Color("2a2338"), Color("2a2338"), 5)
	return c.mesh(Clay.prop_mat())


func _dolls(delta: float) -> void:
	for c: Array in dolls.duplicate():
		c[3] += delta
		var k := clampf(c[3] / 0.9, 0.0, 1.0)
		var at: Vector3 = c[1] + Vector3(0, 1.05 + 9.0 * pow(1.0 - k, 2.0) + 0.10 * sin(c[3] * 2.4), 0)
		var to: Vector3 = G.cam.eye.global_position - at
		var near: bool = G.hero.flat_to(c[1]).length() < 1.6
		c[0].transform = Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z) + 0.14 * sin(c[3] * 1.7)).scaled(Vector3.ONE * (1.35 if near else 1.15)), at)
		if randf() < delta * 5.0:
			G.fx.spark(at + Vector3(randfn(0, 0.3), randfn(0, 0.3), randfn(0, 0.3)), Vector3(0, 0.5, 0), 0.8, 0.07, G.hero.about[c[2]].col, Fx.STAR)
		if c[3] > 1.1 and G.hero.alive and G.hero.flat_to(c[1]).length() < 0.95 and absf(G.hero.global_position.y - c[1].y) < 1.6:
			_take(c[2], at)
			return


## One skill is a level better, for good.
func _take(k: String, at: Vector3) -> void:
	var h: Hero = G.hero
	var skill: Dictionary = h.about[k]
	h.level[k] = mini(h.lv(k) + 1, Skills.MOST)
	G.write(G.SAVE, G.saved)
	h.cool = {"e": 0.0, "r": 0.0, "c": 0.0}
	h.dashes = h.job.most_dashes()
	G.fx.petals(at, skill.col, 26, 6.0)
	G.fx.ring(at, skill.col, 1.0, 0.4, 2.4)
	G.fx.beam(h.global_position, 0.9, 14.0, skill.col, 0.9, 0.9)
	G.world.bloom(at, 5.0)
	Snd.play("lantern_catch", at, 0.0, 1.15)
	Snd.play("awaken", at, -6.0, 1.2)
	_no_dolls()
	G.banner.emit("%s %s" % [skill.name, Skills.ROMAN[h.lv(k)]], skill.levels[h.lv(k) - 1], skill.col)
	_go_on()


func _go_on() -> void:
	if state == "choose":
		G.hud.say(["The rain is getting heavier", "Something big is up there", "That was not thunder. That was a drum"][clampi(wave - 1, 0, 2)])
		go("calm")
		t = -1.6  # time to read what he chose
	elif state == "roam":
		roam.took()


func _no_dolls() -> void:
	for c: Array in dolls:
		c[0].queue_free()
	dolls.clear()


# ---------------------------------------------------------------- how it went
func _judge() -> void:
	var h: Hero = G.hero
	var lost := 0.0
	for b: Array in blows:
		lost += b[1]
	var bloom: float = G.world.in_bloom()
	result = {"shown": false, "n": number, "time": clock, "lost": lost, "best": int(h.tally.get("best", 0)), "own": int(h.tally.get(h.about.goal[0], 0)), "pops": int(h.tally.get("pop", 0)), "bloom": bloom,
		"stood": falls == 0, "whole": lost <= 3.0, "goals": 0, "before": int(book().best.get(str(number), 0))}
	result["met"] = {"stood": falls == 0, "whole": lost <= 3.0, "own": result.own >= int(h.about.goal[1]), "pops": result.pops >= 4, "flowers": bloom >= 0.5}
	for id: String in result.met:
		result.goals += 1 if result.met[id] else 0
	book().best[str(result.n)] = maxi(result.before, result.goals)


# ---------------------------------------------------------------- the lesson: one thing at a time, and it waits for him
## What only this class does: [step, key, words].
const LESSONS := {
	"duelist": [
		["combo", "left", "Hold it to cut the sleepy one. Every fifth cut is RED"],
		["e", "E", "Throw Rain at him. It soaks him: he drips BLUE"],
		["rainbow", "left", "RED on BLUE makes a RAINBOW. Cut him five times while he drips"],
		["c", "C", "Dash. Straight through a blow, time slows for you"],
		["q", "Q", "Your strongest. Its ring fills while you fight: now it is full"],
	],
	"guardian": [
		["combo", "left", "Hold it: three heavy blows, and the third shakes the ground"],
		["block", "right", "Hold it when he jumps at you. The blow you block becomes THUNDER"],
		["thunder", "left", "Now three blows. The third lets the THUNDER out"],
		["c", "C", "Ram him: rush behind the open dome"],
		["q", "Q", "Your strongest. Its ring fills while you fight: now it is full"],
	],
	"maiden": [
		["combo", "left", "Hold it. The lights find him, and the fourth one flowers"],
		["r", "R", "Come along? A FRIEND comes up and fights beside you"],
		["e", "E", "Warm Rain: stand in it. It mends you and gives your friend light"],
		["c", "C", "Drift away. Nothing can touch you while you float"],
		["q", "Q", "Your strongest. Its ring fills while you fight: now it is full"],
	],
}


## `why`: "field", on first coming to the meadow; "storm", for whoever goes straight into the rain. What everybody can do
## he has learned on the Umbrella Stand (school.gd), and what he found out in the trial fight there is left out here.
func _teach_begin(why: String) -> void:
	go("lesson")
	lesson_for = why
	lesson = LESSONS[G.hero.id].duplicate()
	if G.saved.tried.has(G.hero.id):
		lesson = lesson.filter(func(l: Array) -> bool: return not School.TRIALS[G.hero.id].taught.has(l[0]))
	step_ = 0
	step_t = -2.0 if why == "field" else 0.0  # first he may look where he is
	step_done = -1.0
	storm_to(0.12)
	G.banner.emit("The %s" % G.hero.about.name, G.hero.about.line, Color("fff0c8"))
var lesson_for := "storm"

var _away := 0.0


func _teach(delta: float) -> void:
	var h: Hero = G.hero
	step_t += delta
	if step_t < 0.0:
		return
	if step_done >= 0.0:
		step_done += delta
		if step_done > 1.1 and (not h.busy() or h.act.name == "strike"):  # whoever goes on holding the button goes on too
			step_done = -1.0
			step_t = 0.0

			h.tally = {}
			step_ += 1
			if step_ >= lesson.size():
				_teach_end()
		return
	var what: String = lesson[step_][0]
	if not is_instance_valid(pupil):
		pupil = add_foe("hopper", _in_front(5.0))
		pupil.tame = 1
	if is_instance_valid(pupil):
		pupil.tame = 2 if what == "block" else 1
		# he never has to look for it: out of the picture or far off, it hops back in front of him
		var off := pupil.flat_to(h.global_position)
		var lost_: bool = off.length() > 9.0 or not G.cam.sees(pupil.middle()) or off.normalized().dot(G.cam.ahead()) > 0.2
		_away = _away + delta if lost_ and pupil.state == "roam" and h.grounded else 0.0
		if _away > 0.8:
			_away = 0.0
			pupil.hop_to(_in_front(3.6))
	var yes := false
	match what:
		"block": yes = int(h.tally.get("block", 0)) + int(h.tally.get("pop", 0)) > 0
		"rainbow":
			pupil.soaked = maxf(pupil.soaked, 1.0)
			yes = int(h.tally.get("rainbow", 0)) > 0
		"thunder":
			if h.job is Guardian and (h.job as Guardian).thunder == 0 and h.act.is_empty():
				(h.job as Guardian).store(1)
			yes = int(h.tally.get("thunder", 0)) > 0
		"q":
			h.ring = 100.0 if not int(h.tally.get("q", 0)) else h.ring
			yes = int(h.tally.get("q", 0)) > 0
		_: yes = int(h.tally.get(what, 0)) > 0
	if yes:
		step_done = 0.0
		Snd.play("small_bell_0%d" % (1 + step_ % 3), Vector3.INF, -3.0, 1.0 + 0.06 * step_)


func _in_front(far: float) -> Vector3:
	var at := G.hero.global_position + G.cam.ahead() * far
	if Vector2(at.x, at.z).length() > 27.0:
		at *= 27.0 / Vector2(at.x, at.z).length()
	return G.world.on_land(at.x, at.z)


func _teach_end() -> void:
	book().taught = true
	G.write(G.SAVE, G.saved)
	if is_instance_valid(pupil):
		pupil.tame = 0
		pupil.hurt({"amount": 9999.0, "heavy": true})
	pupil = null
	for f: Friend in pals.duplicate():
		f._off()
	G.hero.tally = {}
	blows.clear()
	if lesson_for == "field":
		storm_to(G.world.calm)
		G.banner.emit("That is all you need", "They live here in packs. Leave them be, and they leave you be", Color("fff0c8"))
		go("roam")
		roam.fill()
		return
	storm_to(_storm)
	G.banner.emit("That is all you need", "The rest have woken up too", Color("fff0c8"))
	go("calm")
	t = -2.4


func skip() -> void:
	if state == "lesson":
		_teach_end()


# ---------------------------------------------------------------- the practice ground
var _own_levels := false      ## here he may try every level, and none of it is kept
var _yard_in := 0.0


## Dozing umbrellas that cannot be beaten, one that jumps so that he can try his guard, and every skill at once.
func yard() -> void:
	number = 1
	sweep_up()
	to_place("meadow")
	_alone()
	tough = 1.0
	set_ease()
	var h: Hero = G.hero
	h.tally = {}
	h.ring = 100.0
	h.max_hp = h.hearts()
	h.level = book().levels.duplicate()
	_own_levels = true
	h.rise(G.world.on_land(START.x, START.z))
	h.face(Vector3.FORWARD, true)
	G.cam.fixed = {}
	G.cam.behind(h)
	G.cam.pitch = -0.24
	storm_to(0.15)
	go("yard")
	_yard_in = 0.0
	G.banner.emit("Practice", "Every skill, as often as you like. Keys 1 to 4 change its level", h.about.col)


func yard_level(n: int) -> void:
	if state != "yard":
		return
	for k: String in Skills.KEYS:
		G.hero.level[k] = n
	G.hero.job.clean()
	G.hero.dashes = G.hero.job.most_dashes()
	G.hud.say("All four skills at level %s" % Skills.ROMAN[n])


func _yard(delta: float) -> void:
	_yard_in -= delta
	var h: Hero = G.hero
	h.charge(delta * 34.0)
	h.hp = minf(h.hp + delta * 0.5, h.max_hp)
	if _yard_in > 0.0:
		return
	_yard_in = 1.0
	var have := foes.filter(func(f: Actor) -> bool: return f.alive)
	var kinds := ["hopper", "hopper", "spitter", "whirler", "hopper"]
	for i in range(have.size(), 5):
		var a := lerpf(-1.0, 1.0, i / 4.0)
		var at := h.global_position + G.cam.ahead().rotated(Vector3.UP, a) * 7.0
		if Vector2(at.x, at.z).length() > 24.0:
			at *= 20.0 / Vector2(at.x, at.z).length()
		add_foe(kinds[i], at).tame = 3
	for i in have.size():
		var f: Foe = have[i]
		f.tame = 2 if f.kind == "hopper" and i == 0 else 3
		if f.age - f.touched > 3.0:
			f.hp = f.max_hp

class_name Roam
extends Node
## Walking about between the storms: Parasol and the two fields beside it. Gates, talk, packs that mind their own
## business until he comes close, what a mission left lying about, and where to go next. The words are in tale.gd.

const SQUARE := Vector3(0, 0, 15)
const QUAY := Vector3(0, 0, 51)
const GOLD := Color("ffd25a")
## the washing: [x, z]. Two of them hang on roofs, which floor_at finds by itself
const SHEETS := [Vector2(-12.0, 9.5), Vector2(21.5, -12.5), Vector2(4.5, -8.0), Vector2(0.5, -25.5), Vector2(-18.0, -8.0)]
const CHEST := Vector2(1.0, -3.5)  ## where Daikichi's came down, in the meadow
const NEAR := 2.7             ## how close he must be to talk
const CLEAR := 8.4            ## how far from the gate he comes out

var g: Game
var tale := Tale.new()
var packs: Array = []         ## {at, kinds, foes, there, awake, back, k}
var things: Array = []        ## the washing: [node, where, which, its light]
var chest: Chest
var talking: Folk
var lines: Array = []
var at_line := 0
var line_t := 0.0
var going := {}               ## through a gate: {to, t, there, back}
var near := {}                ## what F does here: {do, line, who}
var aim := Vector3.INF        ## where the mission wants him, in this place
var aim_name := ""
var pets: Array = []          ## hoppers that live in the city; nobody fights them
var fresh_goal := 9.0         ## seconds since the goal changed, for the line that says it
var _sign: MeshInstance3D
var _sign_at := Vector3.INF
var _look_in := 0.0
var _seen := 0                ## how many of what is counted he had made when we last looked
var _dolls_in := 3.0
var _down := 0.0
var _eye := Transform3D()


## From the title: into the city.
func begin() -> void:
	g.sweep_up()
	g._alone()
	tale.book = g.book().tale
	var new_: bool = int(tale.book.m) == 0 and int(tale.book.s) == 0
	going = {}
	arrive("city", QUAY if new_ else SQUARE, Vector3.FORWARD)



## Back to Parasol, from wherever he is.
func home() -> void:
	if g.state == "roam" and G.world.id != "city":
		go_to("city")
	else:
		begin()


## He stands in this place now, at `at`, looking `way`.
func arrive(id: String, at: Vector3, way: Vector3) -> void:
	g.sweep_up()
	tale.book = g.book().tale
	g.to_place(id)
	var h: Hero = G.hero
	h.steer = true
	h.max_hp = h.hearts()
	h.tally = {}
	h.rise(G.world.on_land(at.x, at.z))
	h.face(way, true)
	G.cam.fixed = {}
	G.cam.behind(h)
	G.cam.pitch = -0.10
	g.number = 1
	g.tough = G.world.tough
	g.set_ease()
	g.sunshine = 0.0
	g.storm_to(G.world.calm)
	g.go("roam")
	Snd.music(G.world.song)
	G.banner.emit(G.world.title, "The five lamps burn, and the wood is itself again" if G.world is Grove and _lit(0) and _lit(4) else G.world.line, Color("fff0c8"))
	_down = 0.0
	_dolls_in = 3.0
	fresh_goal = 0.0
	if id == "meadow" and not g.book().taught:
		_things()
		g._teach_begin("field")
		return
	fill()


## Everybody and everything this place has just now.
func fill() -> void:
	_seen = 0
	packs.clear()
	if G.world is Grove:
		var grove: Grove = G.world
		grove.dark()
		for k in 5:
			if _lit(k):
				grove.light(k, true)
		if tale.is_at("beat"):
			packs.append(_pack(Vector3(Grove.LAIR.x, 0, Grove.LAIR.y), ["tatters"], 9))
	if G.world is Meadow and tale.is_at("chest"):
		packs.append(_pack(Vector3(CHEST.x, 0, CHEST.y), ["hopper", "spitter", "hopper"], 8))
	for k in G.world.packs.size():
		if G.world is Grove and _lit(k):
			continue
		var p: Array = G.world.packs[k]
		packs.append(_pack(Vector3(p[0], 0, p[1]), p[2], k))
	if G.world is Grove and tale.past("lamps"):
		# the lamps are free, but it is still a wild wood; and small ones come to sit in the light
		for k in Grove.LATER.size():
			var p: Array = Grove.LATER[k]
			packs.append(_pack(Vector3(p[0], 0, p[1]), p[2], 5 + k))
		for l: Vector2 in Grove.LAMPS:
			_pet(["hopper", "sower"][int(absf(l.x)) % 2], l + Vector2(1.8, 1.4), 0.72, 4.0)
	_things()
	if G.world is City:
		for p: Vector2 in [Vector2(-9.5, 9.0), Vector2(12.5, -8.0), Vector2(-27.0, 10.0)]:
			_pet("hopper", p, 0.8, 9.0)
	_look_in = 0.0


## A small one that lives here and wants nothing.
func _pet(kind: String, p: Vector2, size: float, leash: float) -> void:
	var f := Foe.wait_at(kind, G.world.on_land(p.x, p.y), 1.0, G.world.on_land(p.x, p.y), leash)
	f.tame = 1
	f.scale = Vector3.ONE * size
	pets.append(f)


func _pack(at: Vector3, kinds: Array, k: int) -> Dictionary:
	return {"at": G.world.on_land(at.x, at.z), "kinds": kinds, "foes": [], "there": false, "awake": false, "back": 0.0, "k": k, "new": true}


func _lit(k: int) -> bool:
	return tale.past("lamps") or tale.is_at("light") and (tale.book.did as Array).has(k)


## Nothing of this place stays when he leaves it.
func pack_up() -> void:
	packs.clear()
	for t: Array in things:
		t[0].queue_free()
		G.fx.drop(t[3])
	things.clear()
	_no_chest()
	for f: Foe in pets:
		f.queue_free()
	pets.clear()
	_no_sign()
	near = {}
	if talking:
		talking.talk(false)
		talking = null
		G.hero.steer = true
		G.cam.fixed = {}


# ---------------------------------------------------------------- each frame
func tick(delta: float) -> void:
	fresh_goal += delta
	people(delta)
	if not going.is_empty():
		_travel(delta)
		return
	if talking:
		_talk_on(delta)
		return
	if not G.hero.alive:
		_down += delta
		if _down > 2.0:
			_down = 0.0
			going = {"to": G.world.id, "t": 0.0, "there": false, "back": true}
		return
	_packs(delta)
	_touch_things(delta)
	_count()
	if tale.is_at("sew") and g.book().glyph != "":
		on()
	_dolls(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.15
		_look_round()
	_gates()


func people(delta: float) -> void:
	for f: Folk in G.world.folk:
		f.tick(delta, G.hero.global_position)
	for f: Foe in pets:
		f.step(delta)


# ---------------------------------------------------------------- gates
func _gates() -> void:
	for a: Array in G.world.gates:
		var d: Vector3 = G.hero.global_position - a[0]
		if absf(d.y) < 3.0 and absf(d.dot(a[1])) < 0.9 and Vector2(d.x, d.z).length() < 1.9:
			go_to(a[2])
			return


func go_to(id: String) -> void:
	if not going.is_empty():
		return
	G.hero.cancel()
	going = {"to": id, "t": 0.0, "there": false, "back": false}
	Snd.play("dash_03", G.hero.global_position, -4.0, 0.7)


## How far the great umbrella covers the picture, 0 to 1 (the HUD draws it).
func cover() -> float:
	if going.is_empty():
		return 0.0
	return smoothstep(0.0, 0.45, going.t) if not going.there else 1.0 - smoothstep(0.55, 1.05, going.t)


func _travel(delta: float) -> void:
	going.t += delta
	G.hero.steer = false
	G.hero.untouchable = 1.0
	if going.t >= 0.5 and not going.there:
		var from: String = G.world.id
		var to: String = going.to
		var back: bool = going.back
		var spot := SQUARE
		var way := Vector3.FORWARD
		for a: Array in g.places[to].gates:
			if a[2] == (from if to == "city" else "city"):
				spot = a[0] - a[1] * CLEAR  # the gate stays behind the camera, not in front of it
				way = -a[1]
		going.there = true
		arrive(to, spot, way)
		if back:
			G.banner.emit("They let you be", "Your hearts are whole again. So are they", Color("ffd9ec"))
	if going.t >= 1.05:
		going = {}
		G.hero.steer = true


func fell() -> void:
	_down = 0.0
	for p: Dictionary in packs:
		_calm(p)


# ---------------------------------------------------------------- packs
func _packs(delta: float) -> void:
	var h: Hero = G.hero
	var needed := tale.counted() != ""  # his first mission and the glyph's need somebody to practise on, always
	for p: Dictionary in packs.duplicate():
		var was: int = p.foes.size()
		p.foes = p.foes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and f.alive)
		var far: float = h.flat_to(p.at).length()
		if p.foes.is_empty():
			if p.there:
				p.there = false
				p.awake = false
				p.new = false
				p.back = 7.0 if needed else 30.0
				if was > 0:
					_beaten(p)
			elif p.back < 900.0:
				p.back -= delta
				if needed:
					p.back = minf(p.back, 7.0)
				if p.back <= 0.0 and far < 36.0 and (p.new or far > (9.0 if needed else 14.0)):
					_settle(p)
			continue
		if p.awake:
			if far > (24.0 if p.k != 9 else 30.0):
				_calm(p)
			continue
		if far > 46.0:
			for f: Foe in p.foes:
				g.foes.erase(f)
				f.queue_free()
			p.foes = []
			p.there = false
			p.back = 0.0
			p.new = true
			continue
		for f: Foe in p.foes:
			var d := h.flat_to(f.global_position).length()
			if f.age - f.touched < 0.3 or d < (7.5 if p.k != 9 else 10.0) and absf(h.global_position.y - f.global_position.y) < 3.0:
				_wake(p)
				break


func _settle(p: Dictionary) -> void:
	p.there = true
	for i in p.kinds.size():
		var a: float = TAU * i / p.kinds.size() + randf_range(-0.4, 0.4)
		var at: Vector3 = p.at + Vector3(cos(a), 0, sin(a)) * (2.4 if p.kinds.size() > 1 else 0.0)
		at = G.world.push_out(at, 0.8)
		var f := Foe.wait_at(p.kinds[i], G.world.on_land(at.x, at.z), g.strength, p.at, 15.0 if p.k != 9 else 13.0)
		g.foes.append(f)
		p.foes.append(f)


func _wake(p: Dictionary) -> void:
	p.awake = true
	for i in p.foes.size():
		var f: Foe = p.foes[i]
		f.idle = false
		f.wait = 0.7 + 0.5 * i
		f.squash = 0.5
		G.hud.number(f.global_position + Vector3(0, f.tall + 0.5, 0), "!", GOLD, 1.4, true)
	Snd.play("spirit_windup_01", p.foes[0].global_position, -2.0, 1.4 if p.k != 9 else 0.6)
	if p.k == 9:
		G.banner.emit("Old Tatters", "It has been waiting by the path for a very long time", Color("ffcf9a"))


## He got away, or they won: they go home, and it is as if nothing had been.
func _calm(p: Dictionary) -> void:
	p.awake = false
	for f: Foe in p.foes:
		if is_instance_valid(f) and f.alive:
			f.idle = true
			f.hp = f.max_hp
			f._shed_at = [0.72, 0.38]
			f._stop()
			f.go("roam")
			f._stroll_to = p.at
	for f: Actor in g.foes.duplicate():  # who fell out of Old Tatters goes back in
		if f is Foe and not f.idle and not packs.any(func(o: Dictionary) -> bool: return o.foes.has(f)):
			g.foes.erase(f)
			f.queue_free()


func _beaten(p: Dictionary) -> void:
	if p.k == 9:
		packs.erase(p)
		G.fx.beam(p.at, 1.4, 40.0, GOLD, 2.4, 0.9)
		G.world.bloom(p.at, 14.0)
		for f: Actor in g.foes.duplicate():
			f.hurt({"amount": 9999.0, "heavy": true})
		on()
		G.hud.say("\"Aki?\" it says. Only that. Then it goes up, very slowly")
	elif p.k == 8:
		p.back = 999.0
		_look_in = 0.0
		G.hud.say("They have gone up. Now the chest")
	elif G.world is Grove and tale.is_at("light"):
		p.back = 120.0


# ---------------------------------------------------------------- what the missions want
## What this place holds of the mission he is on.
func _things() -> void:
	for t: Array in things:
		t[0].queue_free()
		G.fx.drop(t[3])
	things.clear()
	# the chest stands there while its mission lasts, and stays open when he has been at it
	if G.world is Meadow and tale.mission().get("id", "") == "chest" and int(tale.book.s) > 0:
		if chest == null:
			var at: Vector3 = G.world.on_land(CHEST.x, CHEST.y)
			chest = Chest.put(at, 0.35, not tale.is_at("chest"))
			G.world.rounds.append([at.x, at.z, 0.85, at.y - 1.0, at.y + 0.95])
	if not (tale.is_at("find") and G.world.id == tale.step().where):
		return
	for k in SHEETS.size():
		if (tale.book.did as Array).has(k):
			continue
		var at := Vector3(SHEETS[k].x, 0, SHEETS[k].y)
		at.y = G.world.floor_at(at.x, 90.0, at.z).x
		var c := Clay.new()
		c.tube([Vector3(0, -0.2, 0), Vector3(0, 1.75, 0)], [0.045], City.WOOD, City.WOOD.lightened(0.2), 6)
		c.tube([Vector3(-0.62, 1.7, 0), Vector3(0.62, 1.7, 0)], [0.03], City.WOOD, City.WOOD, 5)
		var node: MeshInstance3D = G.world.show_mesh(c.mesh(World.paint.prop), Transform3D(Basis(Vector3.UP, k * 1.3), at))
		G.world.show_mesh(City.cloth(1.15, 1.25, [Color("fffaf2"), World.RED[0], Color("cfe6f6"), World.PINK[0], Color("fffaf2")][k], [World.BLUE[0], Color("fffaf2"), World.TEAL[0], Color("fffaf2"), World.GOLD[0]][k]), Transform3D(Basis.IDENTITY, Vector3(0, 1.68, 0.03)), node)
		things.append([node, at, k, G.fx.beam(at, 0.45, 9.0, GOLD, 0.0, 0.5)])


func _no_chest() -> void:
	if chest == null:
		return
	chest.queue_free()
	chest = null
	for i in range(G.world.rounds.size() - 1, -1, -1):
		var r: Array = G.world.rounds[i]
		if r[0] == CHEST.x and r[1] == CHEST.y:
			G.world.rounds.remove_at(i)


## Those who sit on the chest have gone up.
func chest_free() -> bool:
	return chest != null and chest.shut and not packs.any(func(p: Dictionary) -> bool: return p.k == 8 and (p.there or p.new))


func _open_chest() -> void:
	chest.open_up()
	Glyphs.find(chest.word)
	G.hero.face(G.hero.flat_to(chest.global_position))
	G.fx.beam(chest.global_position, 0.9, 26.0, Glyphs.ALL[chest.word].col, 2.4, 0.9)
	G.fx.petals(chest.global_position + Vector3(0, 0.8, 0), Color("fffdf4"), 26, 5.0)  # it was a flour chest once
	Snd.play("awaken", chest.global_position, -2.0, 1.25)
	near = {}
	on()


func _touch_things(_delta: float) -> void:
	var h: Hero = G.hero
	for t: Array in things:
		var up: bool = t[1].y > G.world.ground(t[1].x, t[1].z) + 0.8  # on a roof: he has to come up to it
		if h.flat_to(t[1]).length() < 1.5 and h.global_position.y > t[1].y - (0.7 if up else 2.6) and h.global_position.y < t[1].y + 2.6:
			things.erase(t)
			t[0].queue_free()
			G.fx.drop(t[3])
			G.fx.petals(t[1] + Vector3(0, 1.2, 0), Color.WHITE, 16, 5.0)
			_one(t[2], t[1])
			return
	if G.world is Grove and tale.is_at("light"):
		var grove: Grove = G.world
		for k in 5:
			var l: Array = grove.lamps[k]
			if l[3] or h.flat_to(l[0]).length() > 3.0:
				continue
			for p: Dictionary in packs.duplicate():
				if p.k == k and not p.there and not p.new:
					packs.erase(p)
					grove.light(k)
					G.fx.beam(l[0], 0.9, 30.0, GOLD, 1.8, 0.9)
					G.fx.petals(l[0] + Vector3(0, 3.4, 0), GOLD, 40, 7.0)
					Snd.play("lantern_catch", l[0], 2.0)
					h.mend(2.0)
					_one(k, l[0])
					return


## One more of what the step wants.
func _one(k: int, at: Vector3) -> void:
	Snd.play("small_bell_0%d" % (1 + tale.have() % 3), Vector3.INF, -2.0, 1.0 + 0.07 * tale.have())
	var last := tale.one(k)
	G.hud.number(at + Vector3(0, 2.2, 0), "%d of %d" % [tale.have(), tale.need()], GOLD, 1.1)
	_look_in = 0.0
	if last:
		on()
	else:
		G.write(G.SAVE, G.saved)


## Rainbows, thunderclaps or new friends: whatever his class is about.
func _count() -> void:
	if tale.counted() == "" or G.world.id == "city":
		return
	var now := int(G.hero.tally.get(tale.counted(), 0))
	if now < _seen:
		_seen = now
	while _seen < now and tale.counted() != "":
		_seen += 1
		_one(tale.have(), G.hero.global_position)


## This step is done: the next one, and what it ends with.
func on() -> void:
	var m := tale.on()
	G.write(G.SAVE, G.saved)
	fresh_goal = 0.0
	_look_in = 0.0
	_dolls_in = 3.2
	_seen = int(G.hero.tally.get(tale.counted(), 0))
	if m.is_empty() or not Tale.DONE.has(m.id):
		Snd.play("chime", Vector3.INF, -4.0, 1.1)
	else:
		G.banner.emit(Tale.DONE[m.id][0], Tale.DONE[m.id][1], GOLD)
		Snd.play("awaken", Vector3.INF, -2.0, 1.1)
		G.fx.petals(G.hero.middle(), GOLD, 40, 8.0)
	_things()


## A storm seen through. Returns what to say about it.
func weathered() -> Array:
	tale.book = g.book().tale
	if tale.is_at("storm"):
		fresh_goal = 0.0
		return Tale.DONE.get(tale.on().get("id", ""), [])
	return []


## After a storm he stays where he is.
func stay() -> void:
	g.go("roam")
	g.number = 1
	g.tough = G.world.tough
	g.set_ease()
	if not g.dolls.is_empty():  # the drummer's doll comes along: he can take it later
		tale.book.owed = int(tale.book.owed) + 1
		tale.book.won = int(tale.book.won) - 1  # it was the storm's, so it counts as the storm's
		g._no_dolls()
		G.write(G.SAVE, G.saved)
	_dolls_in = 4.0
	g.storm_to(G.world.calm)
	Snd.music(G.world.song)
	fresh_goal = 0.0
	fill()
	for p: Dictionary in packs:
		p.back = 25.0
		p.new = false


## A mission's doll: he makes one of his skills better, here and now.
func _dolls(delta: float) -> void:
	if int(tale.book.owed) <= 0:
		return
	if not g.dolls.is_empty():
		if G.hero.flat_to(g.dolls[g.dolls.size() / 2][1]).length() > 22.0:
			g._no_dolls()
		return
	if g.awake() == 0 and G.hero.grounded and G.hero.stand_kind < 2:
		_dolls_in -= delta
		if _dolls_in <= 0.0:
			_dolls_in = 3.0
			if g.dolls_left().is_empty():
				tale.book.owed = 0
			else:
				g._offer()


func took() -> void:
	tale.book.owed = maxi(int(tale.book.owed) - 1, 0)
	tale.book.won = int(tale.book.won) + 1
	G.write(G.SAVE, G.saved)


# ---------------------------------------------------------------- where to, and what is here
func _look_round() -> void:
	var h: Hero = G.hero
	near = {}
	var best := NEAR
	for f: Folk in G.world.folk:
		var d := h.flat_to(f.global_position).length()
		if d < best and absf(f.global_position.y - h.global_position.y) < 1.8:
			best = d
			near = {"do": "talk", "who": f, "line": "Talk to %s" % f.about.name}
	if G.world is Meadow and h.flat_to(Meadow.DRUM).length() < 3.0 and g.awake() == 0:
		var n := int(g.book().storm)
		near = {"do": "drum", "line": "Strike the drum: it calls storm %d" % n}
	if tale.is_at("chest") and chest_free() and h.flat_to(chest.global_position).length() < 2.8:
		near = {"do": "chest", "line": "Open the chest"}
	aim = _where_to()
	_mark_aim()


func _where_to() -> Vector3:
	aim_name = ""
	var s := tale.step()
	if s.is_empty():
		return Vector3.INF
	var place := tale.place(G.world.id)
	if place != G.world.id:
		var to := place if G.world.id == "city" else "city"
		for a: Array in G.world.gates:
			if a[2] == to:
				aim_name = a[3]
				return a[0]
	match s.do:
		"talk":
			for f: Folk in G.world.folk:
				if f.id == tale.who():
					aim_name = f.about.name
					return f.global_position
		"storm":
			aim_name = "The Drum Stone"
			return G.world.on_land(Meadow.DRUM.x, Meadow.DRUM.z)
		"beat":
			return G.world.on_land(Grove.LAIR.x, Grove.LAIR.y)
		"chest":
			aim_name = "The chest"
			return G.world.on_land(CHEST.x, CHEST.y)
	# otherwise whatever is nearest of what he looks for
	var spots := []
	match s.do:
		"find": spots = things.map(func(t: Array) -> Vector3: return t[1])
		"light": spots = (G.world as Grove).lamps.filter(func(l: Array) -> bool: return not l[3]).map(func(l: Array) -> Vector3: return l[0])
		"count", "use":
			spots = packs.filter(func(p: Dictionary) -> bool: return p.there or p.new).map(func(p: Dictionary) -> Vector3: return p.at)
			if spots.is_empty() and not packs.is_empty():  # nobody just now: where they come back first
				var first: Dictionary = packs[0]
				for p: Dictionary in packs:
					if p.back < first.back:
						first = p
				spots = [first.at]
	var best := Vector3.INF
	for p: Vector3 in spots:
		if best == Vector3.INF or G.hero.flat_to(p).length() < G.hero.flat_to(best).length():
			best = p
	return best


## A light over it that he sees from everywhere.
func _mark_aim() -> void:
	var at := aim if not tale.is_at("find") or G.world.id == "city" else Vector3.INF  # the washing has lights of its own
	if at == _sign_at:
		return
	_no_sign()
	_sign_at = at
	if at != Vector3.INF:
		_sign = G.fx.beam(at, 0.8, 34.0, GOLD, 0.0, 0.5)


func _no_sign() -> void:
	if _sign:
		G.fx.drop(_sign)
	_sign = null
	_sign_at = Vector3.INF


# ---------------------------------------------------------------- F, and talk
func use() -> void:
	if not going.is_empty() or not G.hero.alive:
		return
	if talking:
		_say_on()
	elif near.get("do") == "talk":
		_talk(near.who)
	elif near.get("do") == "chest":
		_open_chest()
	elif near.get("do") == "drum":
		Snd.play("drum_slam", G.hero.global_position, 0.0, 0.9)
		G.fx.wave(G.world.on_land(Meadow.DRUM.x, Meadow.DRUM.z), 12.0, GOLD, 0.8)
		g.begin()


func _talk(f: Folk) -> void:
	tell(f, tale.words(f.id))


## Somebody says these lines to him; `after` is what happens then.
func tell(f: Folk, what: Array, after := Callable()) -> void:
	var h: Hero = G.hero
	_after = after
	h.cancel()
	h.guard(false)
	h.steer = false
	h.face(h.flat_to(f.global_position))
	talking = f
	_talk_side = Folk.ALL[talking.id].get("side", 1.0)
	lines = what
	at_line = 0
	line_t = 0.0
	near = {}
	f.talk(true)
	_eye = G.cam.eye.global_transform
	_no_sign()  # he has found them
	Snd.play("paper_01", f.global_position, -8.0, 1.2)


func _talk_on(delta: float) -> void:
	line_t += delta
	var a := talking.global_position
	var b := G.hero.global_position
	var d := (b - a) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else talking.dir()
	var side := d.cross(Vector3.UP)
	# both of them from the side, a little nearer to his: so nobody's hat is in front of the one who talks
	var middle := (a + b) * 0.5
	var at := a.lerp(b, 0.36) + Vector3(0, talking.tall() * 0.62, 0)
	var eye := Vector3.ZERO
	var best := -1.0
	for s: float in [_talk_side, -_talk_side]:
		var try_ := middle + d * 1.35 + side * s * 2.9 + Vector3(0, 1.45, 0)
		var free: float = G.world.sight(at, try_)
		if free > best + 0.05:
			best = free
			eye = try_
			_talk_side = s
	eye = at.lerp(eye, best)
	eye.y = maxf(eye.y, G.world.ground(eye.x, eye.z) + 0.6)
	var goal := Transform3D(Basis.looking_at(at - Vector3(0, 0.30, 0) - eye), eye)
	_eye = _eye.interpolate_with(goal, 1.0 - exp(-7.0 * delta))
	G.cam.fixed = {"eye": _eye.origin, "at": _eye.origin - _eye.basis.z * 5.0, "fov": 47.0}


var _talk_side := 1.0
var _after := Callable()      ## what comes when these words are over


func _say_on() -> void:
	if line_t < lines[at_line].length() / 42.0:
		line_t = 99.0
		return
	at_line += 1
	line_t = 0.0
	if at_line < lines.size():
		Snd.play("paper_0%d" % (1 + at_line % 2), talking.global_position, -10.0, 1.2)
		return
	var f := talking
	talking = null
	f.talk(false)
	G.hero.steer = true
	G.hero.clicked = true
	G.cam.let_go()
	if _after.is_valid():
		var then := _after
		_after = Callable()
		then.call()
	elif tale.is_at("talk") and f.id == tale.who():
		on()

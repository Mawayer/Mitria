class_name Glyphs
extends RefCounted
## A glyph is a scrap of the First Canopy with one word on it. Sewn into his umbrella it changes what he already does,
## and each class has its own way with each. One at a time. Rain can be found; the other three are waiting for theirs.

const ORDER := ["rain", "thunder", "sun", "leaf"]
const ALL := {
	"rain": {"name": "Rain", "col": Color("5aa8f4"), "does": {
		"duelist": "A RAINBOW leaves a puddle. Whoever steps into it drips BLUE",
		"guardian": "Every blow your dome takes sends a wave out. It pushes them back",
		"maiden": "Your lights leave drops where they fall. They mend whoever walks through"},
		"use": {
		"duelist": "Make a RAINBOW, and let them walk into the puddle it leaves",
		"guardian": "Hold your dome open. Every blow it takes sends a wave out",
		"maiden": "Throw lights at them. Then walk through the drops they leave"}},
	"thunder": {"name": "Thunder", "col": Color("ffd84a"), "does": {}, "use": {}},
	"sun": {"name": "Sun", "col": Color("ff8a5a"), "does": {}, "use": {}},
	"leaf": {"name": "Leaf", "col": Color("6cc46a"), "does": {}, "use": {}},
}
const WATER := Color("6ab6ff")
const PUDDLES := 3
const DROPS := 5

var h: Hero
var puddles: Array = []       ## {at, r, t, node, who: those who are in it already}
var drops: Array = []         ## {at, t, node}
var _drip := 0.0
var _wave_at := -9.0
var _lights := 0


## What is sewn into his umbrella now, "" for nothing. A trial fight is the same for everybody: nothing counts there.
func on() -> String:
	if G.game == null or G.game.state == "school":
		return ""
	return String(G.saved.jobs.get(h.id, {}).get("glyph", ""))


func clean() -> void:
	for p: Dictionary in puddles:
		_dry(p)
	for d: Dictionary in drops:
		(d.node as Node).queue_free()
	puddles.clear()
	drops.clear()


func step(delta: float) -> void:
	for p: Dictionary in puddles.duplicate():
		p.t -= delta
		if p.t <= 0.0:
			puddles.erase(p)
			continue
		if randf() < delta * 5.0:
			var a := randf() * TAU
			G.fx.splash(p.at + Vector3(cos(a), 0, sin(a)) * p.r * sqrt(randf()) + Vector3(0, 0.1, 0), 2, 2.0)
		for m: Actor in h.job.near(p.at, p.r):
			if not m.grounded:
				continue
			m.soaked = maxf(m.soaked, 3.0)
			if not p.who.has(m):
				p.who.append(m)
				h.count("glyph")
				G.fx.splash(m.global_position + Vector3(0, 0.3, 0), 16, 6.0)
				Snd.play("splash_0%d" % randi_range(1, 2), m.global_position, -4.0, 1.1)
	for d: Dictionary in drops.duplicate():
		d.t -= delta
		var got := false
		(d.node as Node3D).global_position = d.at + Vector3(0, 0.42 + 0.10 * absf(sin(d.t * 3.2)), 0)
		(d.node as Node3D).scale = Vector3.ONE * minf(minf((9.0 - d.t) * 4.0, d.t * 2.0), 1.0) * (1.0 + 0.08 * sin(d.t * 6.4))
		if fposmod(d.t, 0.9) < delta:
			G.fx.wave(d.at, 1.1, WATER, 0.5)
		if h.alive and h.flat_to(d.at).length() < 1.3 and absf(h.global_position.y - d.at.y) < 1.6:
			got = true
			h.mend(0.25)
		for f: Friend in G.game.pals:
			if not got and f.alive and f.flat_to(d.at).length() < 1.2:
				got = true
				f.give_light(3.0)
		if got:
			h.count("glyph")
			G.fx.splash(d.at + Vector3(0, 0.5, 0), 14, 4.0)
			G.fx.ring(d.at + Vector3(0, 0.5, 0), WATER, 0.5, 0.35, 2.2)
			Snd.play("mend", d.at, -9.0, 1.5)
		if got or d.t <= 0.0:
			(d.node as Node).queue_free()
			drops.erase(d)
	# his umbrella shows it: drops run off its cloth
	if on() == "rain" and h.visible:
		_drip -= delta
		if _drip <= 0.0:
			_drip = randf_range(0.10, 0.28)
			var u: Umbrella = h.held().pick_random()
			G.fx.spark(u.tip().lerp(u.global_position, randf_range(0.0, 0.7)) + Vector3(randfn(0, 0.05), 0, randfn(0, 0.05)), Vector3(0, -0.6, 0), 0.55, randf_range(0.045, 0.075), WATER, Fx.STREAK, 9.0, 0.2)


# ---------------------------------------------------------------- each class in its own way
## A puddle dries up by itself when its time is over; its picture may be somebody else's by then.
func _dry(p: Dictionary) -> void:
	if p.t > 0.2:
		G.fx.drop(p.node)


## The Duelist: a rainbow has burst here.
func burst(foot: Vector3) -> void:
	if on() != "rain" or h.id != "duelist":
		return
	while puddles.size() >= PUDDLES:
		_dry(puddles.pop_front())
	foot.y = G.world.ground(foot.x, foot.z)
	puddles.append({"at": foot, "r": 2.7, "t": 7.0, "node": G.fx.mark(Fx.PUDDLE, foot, 2.9, WATER, 7.0, randf() * TAU), "who": []})
	G.fx.splash(foot + Vector3(0, 0.2, 0), 22, 6.0)


## The Guardian: the dome has taken a blow.
func took() -> void:
	if on() != "rain" or h.id != "guardian" or h.age - _wave_at < 0.35:
		return
	_wave_at = h.age
	var at := h.global_position
	var far := 5.2
	G.fx.wave(at, far * 1.15, WATER, 0.55)
	for k in 18:
		var a := TAU * k / 18.0
		var d := Vector3(cos(a), 0, sin(a))
		G.fx.spark(at + d * 0.9 + Vector3(0, 0.35, 0), d * 11.0 + Vector3(0, 3.2, 0), 0.55, 0.12, WATER if k % 3 else Color.WHITE, Fx.STREAK, 14.0, 1.6)
	Snd.play("splash_01", at, -3.0, 0.85)
	h.count("glyph")
	h.job.later(0.06, _push.bind(at, far))  # by then whoever struck him is down again, and goes too


func _push(at: Vector3, far: float) -> void:
	for m: Actor in h.job.near(at, far):
		if m.pullable():
			m.shove = m.shove * 0.3 + h.flat_to(m.global_position).normalized() * 9.0 * (0.4 if m.heavy else 1.0)


## The Shrine Maiden: one of her lights has come down here.
func fell(at: Vector3) -> void:
	if on() != "rain" or h.id != "maiden":
		return
	_lights += 1
	if _lights % 3 != 1:  # every third of them leaves one
		return
	var foot := G.world.on_land(at.x + randfn(0, 0.5), at.z + randfn(0, 0.5))
	if foot.y < -3.0:
		return
	while drops.size() >= DROPS:
		(drops.pop_front().node as Node).queue_free()
	var node := MeshInstance3D.new()
	node.mesh = Clay.kept("raindrop", _raindrop)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.world.add_child(node)
	node.global_position = foot
	drops.append({"at": foot, "t": 9.0, "node": node})


## As big as her hand, with a light spot on it.
static func _raindrop() -> ArrayMesh:
	var c := Clay.new()
	var line := []
	for k in 13:
		var y := k / 12.0
		line.append([0.27 * sin(PI * pow(y, 0.62)) * (1.0 - 0.45 * y) if k < 12 else 0.0, -0.26 + 0.78 * y, WATER.darkened(0.12).lerp(Color("dff2ff"), y)])
	c.lathe(line, 14)
	c.ball(Vector3(0.10, 0.06, 0.18), Vector3(0.055, 0.075, 0.03), Color.WHITE, Color.WHITE, 8, 5)
	c.ball(Vector3(-0.10, 0.06, -0.18), Vector3(0.055, 0.075, 0.03), Color.WHITE, Color.WHITE, 8, 5)
	return c.mesh(World.paint.prop)


## He may change it whenever nobody is after him.
static func may() -> bool:
	return G.game.state == "roam" and G.game.awake() == 0 and G.hero.alive


## He has found one. It is his class's, for good.
static func find(id: String) -> void:
	var b: Dictionary = G.game.book()
	if not (b.glyphs as Array).has(id):
		b.glyphs.append(id)


## Sews it in, or takes it out when it is in already.
static func sew(id: String) -> void:
	var b: Dictionary = G.game.book()
	if not (b.glyphs as Array).has(id) or not may():
		return
	b.glyph = "" if b.glyph == id else id
	G.write(G.SAVE, G.saved)
	var h: Hero = G.hero
	if b.glyph != "":
		h.count("sewn")
		G.fx.splash(h.middle(), 20, 6.0)
		G.fx.ring(h.middle(), ALL[id].col, 0.8, 0.5, 2.4)
		Snd.play("awaken", Vector3.INF, -6.0, 1.3)

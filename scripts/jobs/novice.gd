class_name Novice
extends Job
## Whoever has not chosen yet: one plain umbrella, three blows, a dash and a gust. What everybody can do, and nothing that
## belongs to one class. It is played on the Umbrella Stand only (scripts/core/school.gd), and nothing of it is kept.

## name, reach, degrees, strength, push
const COMBO := [
	["1", 3.0, 150.0, 1.0, 0.8],
	["2", 3.0, 150.0, 1.0, 0.8],
	["3", 3.6, 220.0, 1.9, 4.0],
]
const AWAY := {"1": Vector3(-1.0, 0.45, 0), "2": Vector3(1.0, -0.35, 0), "3": Vector3(0, -1.0, -0.2)}
const CREAM := Color("ffeecb")


func begin() -> void:
	waits = {"e": 5.0, "r": 9.0, "c": 1.2}


func pips() -> Array:
	return [h.chain % 3 if h.age < h.chain_until else 0, 3, Hero.PALE]


# ---------------------------------------------------------------- three blows, and the third opens
func strike() -> void:
	var a: Array = COMBO[h.chain % COMBO.size()]
	var last: bool = a[0] == "3"
	var m: Dictionary = Moves.R["n_" + a[0]]
	var moving := h.want.length() > 0.3 and h.target == null
	h.leap_at(4.4, 1.45, 0.20 if last else 0.10)
	var rush := func() -> void:
		snd("cut_wide" if last else "cut_0%d" % randi_range(1, 3), -6.0, randf_range(0.94, 1.06) * (0.9 if last else 1.0))
		snd("swing_heavy_0%d" % randi_range(1, 3) if last else "swing_0%d" % randi_range(1, 3), -9.0, randf_range(0.9, 1.06))
	h.start("strike", m.len, {"pose": a[0], "free": m.free, "events": [[maxf(m.hit - 0.055, 0.0), rush], [m.hit, _land.bind(a)]], "move": 0.7 if moving else 0.25, "legs": moving and not last, "jumps": true})
	h.chain += 1
	h.chain_until = h.age + m.len + 0.8


func _land(a: Array) -> void:
	var last: bool = a[0] == "3"
	var dir := h.dir()
	if last:
		h.count("combo")
		var at := h.middle() + dir * 1.3
		G.world.bloom(h.global_position + dir, 3.4)
		G.fx.canopy(h.global_position + dir * 1.0, 2.7, CREAM, 0.55)
		G.fx.star(at, Hero.WARM, 1.7, 0.16)
		G.fx.petals(at, CREAM, 14, 7.0, 0.5)
		G.fx.splash(h.global_position + dir * 1.2, 12, 5.0)
		G.fx.quake(0.20)
		snd("paper_great", -3.0, randf_range(1.0, 1.08))
	var way: Vector3 = Basis(Vector3.UP, h.yaw) * (AWAY[a[0]] as Vector3).normalized()
	var got := h.sweep(a[1], a[2], a[3], {"heavy": last, "knock": a[4], "stop": 0.09 if last else 0.05, "col": Hero.WARM if last else Hero.PALE, "way": way})
	if last and got >= 3:
		h.count("three")  # one blow for all of them: the lesson asks for it
	if got > 0:
		snd("slice_0%d" % randi_range(1, 3), -8.0, randf_range(0.92, 1.08))
	if G.cam.fixed.is_empty():
		var right := G.cam.eye.global_basis.x
		var much := 0.11 * (1.0 if got > 0 else 0.45)
		G.cam.give(Vector2(way.dot(right), way.y) * much, -way.dot(right) * much * 0.16)


## From the air: the umbrella comes down open.
func dived(r: float, fell_: float) -> void:
	G.fx.canopy(h.global_position, r, CREAM, 0.6)
	G.fx.wave(h.global_position, r * 1.2, CREAM, 0.4)
	snd("paper_great", -2.0, 0.95)
	if h.sweep(r, 360.0, 1.7 + fell_ * 0.12, {"heavy": true, "lift": 5.0, "knock": 3.0, "col": Hero.WARM, "stop": 0.09}) > 0:
		h.count("dive")


# ---------------------------------------------------------------- E: a gust
const FAR := 6.4

func use(k: String) -> void:
	if k != "e":
		return
	var blow := func() -> void:
		var dir := h.dir()
		var from := h.middle() + dir * 0.8
		var got := h.sweep(FAR, 110.0, 0.7, {"heavy": true, "knock": 17.0, "lift": 7.5, "col": CREAM, "stop": 0.06, "way": dir})
		if got >= 2:
			h.count("swept")
		G.fx.ring(from + dir * 0.4, CREAM, 1.1, 0.34, 3.2)
		G.fx.star(from, CREAM, 2.0, 0.16)
		G.fx.dust(h.global_position + dir * 1.4, 12, 1.3, Color(1.0, 0.98, 0.92, 0.5), 6.0)
		var side := dir.cross(Vector3.UP)
		for i in 26:
			var a := randf_range(-0.8, 0.8)
			var way := (dir + side * a).normalized()
			G.fx.spark(from + way * randf_range(0.0, 1.0) + Vector3(0, randf_range(-0.7, 0.9), 0), way * randf_range(10.0, 19.0) + Vector3(0, randf_range(0.5, 3.0), 0), randf_range(0.25, 0.5), randf_range(0.07, 0.13), CREAM if i % 3 else Color.WHITE, Fx.STREAK, 0.0, 2.0)
		for i in 3:
			G.fx.gash(from + dir * (0.8 + 0.9 * i) + side * (0.9 * (i - 1)), dir * 1.6 + Vector3(0, 0.12, 0), Color.WHITE, 0.12, 0.26)
		G.fx.petals(from + dir, CREAM, 18, 12.0, 0.5, 1.0)
		G.fx.quake(0.30)
		G.world.bloom(h.global_position + dir * 3.0, 4.0)
		G.cam.kick = maxf(G.cam.kick, 0.3)
		snd("paper_great", 1.0, 1.12)
		snd("dash_03", -3.0, 0.8)
	var m: Dictionary = Moves.R.n_gust
	h.face(h.aim, true)
	h.start("gust", m.len, {"free": m.free, "events": [[m.hit, blow]], "move": 0.2})
	snd("breath_in", -4.0, 1.5)


# ---------------------------------------------------------------- C: a dash
func dash(d: Vector3) -> void:
	h.dash_v = d * 19.0
	h.dash_t = 0.24
	h.untouchable = maxf(h.untouchable, 0.34)
	G.fx.splash(h.global_position, 14, 5.0)
	G.fx.dust(h.global_position, 6, 0.8)
	G.fx.gash(h.middle() + d * 0.6, d * 1.6, Color.WHITE, 0.10, 0.18)
	snd("dash_0%d" % randi_range(1, 3), -3.0, randf_range(1.0, 1.1))


func slipped() -> void:
	if h.age - _slip < 0.6:
		return
	_slip = h.age
	h.count("slip")
	say("THROUGH!", Color("bfe4ff"), 1.0)
	G.game.bend(0.4, 0.22)
var _slip := -9.0

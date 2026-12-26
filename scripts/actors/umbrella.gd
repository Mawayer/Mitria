class_name Umbrella
extends Node3D
## An umbrella, alive. `want` folds and unfolds it through a spring, so it always snaps a little too far and settles.
## The grip is at the origin and the tip points along +Y. shaders/canopy.gdshaderinc bends the paper; this builds it.
## A new weapon is one more line in KINDS.

const STEEL := Color("d9dfe8")
const KINDS := {
	# the Duelist's two swords. They are no umbrellas: a blade, and for a guard a little canopy of lacquered paper.
	# Sun is broad and warm, Rain is slim and cold
	"sun": {"cloth": Color("ea3a24"), "cloth2": Color("a5141c"), "mark": Color("ffc55a"), "pattern": 2, "ribs": 8, "len": 0.80, "top": 0.86, "metal": Color("f2b63c"), "grip": Color("8e1f26"), "end": "gem", "blade": {"half": 0.066, "thick": 0.017, "edge": Color("fffaf4"), "flat": Color("d3d6e2"), "groove": Color("d8452c"), "belly": 0.62, "swell": 1.22}},
	"rain": {"cloth": Color("3f5fe0"), "cloth2": Color("1f2c96"), "mark": Color("a8d2ff"), "pattern": 3, "ribs": 8, "len": 0.80, "top": 0.86, "metal": Color("dfe7f2"), "grip": Color("26306e"), "end": "gem", "blade": {"half": 0.052, "thick": 0.016, "edge": Color("f4fbff"), "flat": Color("b9cde8"), "groove": Color("3f6fe8"), "belly": 0.30, "swell": 1.10}},
	# and two of light, which the Shrine Maiden's Sacred Edge puts round everybody it helps
	"edge": {"cloth": Color("e6ef8c"), "cloth2": Color("9fc25a"), "mark": Color("ffc55a"), "pattern": 2, "ribs": 8, "len": 0.80, "top": 0.86, "metal": Color("f2b63c"), "grip": Color("b98a2e"), "end": "gem", "blade": {"half": 0.066, "thick": 0.017, "edge": Color("fffdf0"), "flat": Color("fff2ae"), "groove": Color("e0c24e"), "belly": 0.62, "swell": 1.22}},
	# and the umbrella he keeps folded across his back, for flying
	"roof": {"cloth": Color("ea3a24"), "cloth2": Color("a5141c"), "mark": Color("ffc55a"), "pattern": 2, "ribs": 8, "len": 0.80, "top": 1.02, "rib": Color("2b1a1e"), "claw": STEEL, "shaft": Color("6e2a22"), "tip": "cap", "metal": Color("f2b63c"), "grip": Color("b3262a"), "end": "crook", "eye": 0.40, "iris": Color("b8150f"), "wide": 0.90},
	# what everybody starts with: cream paper and bamboo
	"plain": {"cloth": Color("f4ead2"), "cloth2": Color("b98f58"), "mark": Color("6fa3a8"), "pattern": 6, "ribs": 8, "len": 0.82, "top": 1.04, "rib": Color("a07a3c"), "claw": Color("e2c481"), "shaft": Color("c9a052"), "tip": "cap", "metal": Color("8c6432"), "grip": Color("7a5230"), "end": "crook", "eye": 0.38, "iris": Color("5a86a0"), "wide": 1.05},
	# the Guardian's and the Shrine Maiden's
	"dome": {"cloth": Color("c6d1e0"), "cloth2": Color("5d6f98"), "mark": Color("ffffff"), "pattern": 4, "ribs": 8, "len": 1.02, "top": 1.26, "dome": 0.92, "rib": Color("f0b437"), "claw": Color("ffd05a"), "shaft": Color("3d4a72"), "tip": "spike", "metal": Color("f2b63c"), "grip": Color("33487c"), "end": "gem", "eye": 0.42, "iris": Color("f0a81c"), "wide": 1.30},
	"shelter": {"cloth": Color("c6d1e0"), "cloth2": Color("5d6f98"), "mark": Color("ffffff"), "pattern": 4, "ribs": 8, "len": 0.92, "top": 0.98, "dome": 0.92, "rib": Color("f0b437"), "claw": Color("ffd05a"), "shaft": Color("3d4a72"), "tip": "stud", "metal": Color("f2b63c"), "grip": Color("33487c"), "end": "gem", "eye": 0.42, "iris": Color("f0a81c"), "wide": 1.45},
	"pike": {"cloth": Color("6b4a35"), "cloth2": Color("35231c"), "mark": Color("ffb648"), "pattern": 0, "ribs": 6, "len": 0.62, "top": 1.75, "rib": Color("251814"), "claw": STEEL, "shaft": Color("4b3324"), "tip": "leaf", "metal": Color("eaf0f7"), "grip": Color("8a5a34"), "end": "gem", "eye": 0.36, "iris": Color("ff9a1f"), "wide": 0.9},
	"lantern": {"cloth": Color("7fd07c"), "cloth2": Color("2f8f5e"), "mark": Color("fff6e6"), "pattern": 1, "ribs": 8, "len": 0.80, "top": 1.30, "rib": Color("7a4a2c"), "claw": Color("ffd98a"), "shaft": Color("8a5a36"), "tip": "bud", "metal": Color("ffb3c4"), "grip": Color("c9566c"), "end": "root", "eye": 0.38, "iris": Color("2f9a4e"), "wide": 0.95, "lamp": true},
	# the ones that hop
	# the ones still asleep on the isles
	"fork": {"cloth": Color("3a4a5c"), "cloth2": Color("1c2634"), "mark": Color("7ff0e0"), "pattern": 2, "ribs": 7, "len": 0.70, "top": 1.45, "rib": Color("141c28"), "claw": Color("9ff5ea"), "shaft": Color("2c3a4a"), "tip": "fork", "metal": Color("bfeee8"), "grip": Color("1f8f8a"), "end": "gem", "eye": 0.36, "iris": Color("18b0a0"), "wide": 0.95},
	"wand": {"cloth": Color("b79af0"), "cloth2": Color("6a46b8"), "mark": Color("ffe9a8"), "pattern": 2, "ribs": 6, "len": 0.46, "top": 0.72, "rib": Color("4a2c8a"), "claw": Color("fff0b8"), "shaft": Color("f4ecff"), "tip": "cap", "metal": Color("ffd45a"), "grip": Color("8a5ad8"), "end": "gem", "eye": 0.34, "iris": Color("8a4af0"), "wide": 0.9},
	"pal": {"cloth": Color("86d978"), "cloth2": Color("2f9a5c"), "mark": Color("fff4f7"), "pattern": 1, "ribs": 8, "len": 0.84, "top": 1.10, "rib": Color("7a4a2c"), "claw": Color("ffe0a0"), "tip": "none", "metal": Color("6cc06a"), "wide": 1.6, "body": true},
	"kid_gold": {"cloth": Color("ffb928"), "cloth2": Color("e07a18"), "mark": Color("fff0c0"), "pattern": 0, "ribs": 8, "len": 0.86, "top": 1.12, "rib": Color("a8541a"), "claw": Color("ffe0a0"), "tip": "cap", "metal": Color("e2571e"), "wide": 1.6, "body": true},
	"kid_teal": {"cloth": Color("38c4c0"), "cloth2": Color("147a98"), "mark": Color("e6fffb"), "pattern": 3, "ribs": 8, "len": 0.80, "top": 1.06, "rib": Color("0f5672"), "claw": Color("d8fff8"), "tip": "cap", "metal": Color("2166c4"), "wide": 1.6, "body": true},
	"kid_leaf": {"cloth": Color("a4c83a"), "cloth2": Color("4c7a22"), "mark": Color("ffb3d0"), "pattern": 1, "ribs": 7, "len": 0.88, "top": 1.16, "rib": Color("4a3a1a"), "claw": Color("ffe0a0"), "tip": "bud", "metal": Color("ff8fb8"), "wide": 1.6, "body": true},
	"little": {"cloth": Color("ffc2d8"), "cloth2": Color("e07aa6"), "mark": Color("fffaf2"), "pattern": 1, "ribs": 7, "len": 0.80, "top": 1.02, "rib": Color("8a4a62"), "claw": Color("fff0d8"), "tip": "cap", "metal": Color("ffe08a"), "wide": 1.8, "body": true},
	"straw": {"cloth": Color("e6c465"), "cloth2": Color("a87e34"), "mark": Color("d8472f"), "pattern": 0, "ribs": 9, "len": 0.88, "top": 1.14, "rib": Color("8a642a"), "claw": Color("f4e0a0"), "tip": "cap", "metal": Color("d8472f"), "wide": 1.6, "body": true},
	"tatters": {"cloth": Color("b8604a"), "cloth2": Color("5c4a6a"), "mark": Color("e8c070"), "pattern": 5, "ribs": 11, "len": 0.96, "top": 1.24, "rib": Color("2c1c18"), "claw": Color("c8b89a"), "tip": "cap", "metal": Color("9a7a3a"), "wide": 1.75, "body": true},
	"kid_plum": {"cloth": Color("9a5be0"), "cloth2": Color("5a249e"), "mark": Color("ffd46a"), "pattern": 1, "ribs": 10, "len": 0.92, "top": 1.20, "rib": Color("391468"), "claw": STEEL, "tip": "cap", "metal": Color("ffbf3a"), "wide": 1.7, "body": true},
}

static var _made := {}
static var _shade: ShaderMaterial

var kind := ""
var about := {}
var body: MeshInstance3D
var open := 0.0
var want := 0.0
var stiff := 460.0
var damp := 19.0
var spin := 0.0               ## turns a second round its own shaft
var glow := 0.0
var glow_want := 0.0
var colour := Color.WHITE
var pupil := 0.0
var wakes_at := 0.55         ## the eye opens when the paper is this far open
var _speed := 0.0
var _lid := 0.0
var _blink := 2.0
var _turn := 0.0
var _up := Vector2(0, -1)
var _sent := {}


static func make(what: String) -> Umbrella:
	var u := Umbrella.new()
	u.kind = what
	u.about = KINDS[what]
	u.colour = u.about.cloth
	u.body = MeshInstance3D.new()
	u.body.mesh = _shape(what)
	u.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.body.custom_aabb = AABB(Vector3(-1.3, -0.6, -1.3), Vector3(2.6, 3.6, 2.6))
	u.add_child(u.body)
	u._send("open", 0.0)
	return u


## A great one for a roof, a tree or the sky: no handle, its top at the origin.
static func roof(radius: float, cloth: Color, cloth2: Color, mark: Color, pattern := 1, ribs := 12, thins := true, dome := 0.62) -> MeshInstance3D:
	var k := {"cloth": cloth, "cloth2": cloth2, "mark": mark, "pattern": pattern, "ribs": ribs, "len": radius / 0.9, "top": 0.0, "rib": Color("5b3a26"), "claw": Color("5b3a26"), "tip": "knob", "metal": Color("7a4a2a"), "dome": dome, "great": true, "thins": thins}
	var node := MeshInstance3D.new()
	node.mesh = _build(k)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-radius, -radius, -radius) * 1.15, Vector3(2, 1.3, 2) * radius * 1.15)
	node.set_instance_shader_parameter("open", 1.0)
	return node


static func _shape(what: String) -> ArrayMesh:
	if not _made.has(what):
		_made[what] = _build(KINDS[what])
	return _made[what]


static func _build(k: Dictionary) -> ArrayMesh:
	var c := Clay.new()
	if k.has("blade"):
		_sword(c, k)
		return _painted(c, k)
	var ribs: int = k.ribs
	var great: bool = k.get("great", false)
	var len_: float = k.len
	var top: float = k.top
	# the paper: alpha 0
	var across := 3 if great else 4
	var down := 7 if great else 9
	var cols := ribs * across
	for j in down + 1:
		for i in cols + 1:
			c.point(Vector3.ZERO, Vector3.UP, Color(1, 1, 1, 0), Vector2(float(i) / across, float(j) / down))
	for j in down:
		for i in cols:
			var p := j * (cols + 1) + i
			c.quad(p, p + 1, p + cols + 1, p + cols + 2)
	# ribs under the paper, and a claw at the end of each: alpha 0.5
	var w := len_ * (0.014 if great else 0.013)
	for r in ribs:
		_strip(c, r, 0.03, 1.0, w, w, -w * 0.9, Color(k.rib, 0.5), 5 if great else 7)
		if not great:
			var claw := 1.07 if k.get("body", false) else 1.20
			_strip(c, r, 0.95, claw, w * 1.9, w * 0.2, w * 0.5, Color(k.claw, 0.5), 4)
			_strip(c, r, 0.95, claw, w * 1.9, w * 0.2, -w * 0.9, Color(k.claw, 0.5), 4)
	if great:
		c.lathe([[0.0, -0.03 * len_, k.metal], [0.05 * len_, -0.02 * len_, k.metal], [0.05 * len_, 0.03 * len_, k.metal], [0.0, 0.09 * len_, k.metal]], 8)
	else:
		_fittings(c, k, top)
	return _painted(c, k)


## Its paint: the paper's shader, the ink line and the shadow.
static func _painted(c: Clay, k: Dictionary) -> ArrayMesh:
	var great: bool = k.get("great", false)
	var ribs: int = k.ribs
	var len_: float = k.len
	var top: float = k.top
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/umbrella.gdshader")
	var line := ShaderMaterial.new()
	line.shader = load("res://shaders/umbrella_line.gdshader")
	for x: ShaderMaterial in [m, line]:
		x.set_shader_parameter("ribs", float(ribs))
		x.set_shader_parameter("len", len_)
		x.set_shader_parameter("top", top)
		x.set_shader_parameter("dome", k.get("dome", 0.62))
		x.set_shader_parameter("wide", k.get("wide", 1.0))
		x.set_shader_parameter("twist", 0.0 if k.get("body", false) else 1.3)
		x.set_shader_parameter("thins", 1.0 if k.get("thins", false) else 0.0)
	for id: String in ["cloth", "cloth2", "mark", "pattern"]:
		m.set_shader_parameter(id, k[id])
	m.set_shader_parameter("eye_size", k.get("eye", 0.0))
	m.set_shader_parameter("iris", k.get("iris", Color.RED))
	m.next_pass = line
	if not great and G.world and G.world.height_tex:
		var sh := ShaderMaterial.new()
		sh.shader = load("res://shaders/umbrella_shadow.gdshader")
		sh.render_priority = -5
		sh.set_shader_parameter("height", G.world.height_tex)
		for id: String in ["ribs", "len", "top", "dome", "wide", "twist"]:
			sh.set_shader_parameter(id, m.get_shader_parameter(id))
		line.next_pass = sh
	return c.mesh(m)


static func _strip(c: Clay, rib: int, from: float, to: float, w0: float, w1: float, lift: float, col: Color, parts: int) -> void:
	var o := c.v.size()
	for j in parts + 1:
		var t := float(j) / parts
		var w := lerpf(w0, w1, t)
		for s: float in [-1.0, 1.0]:
			c.point(Vector3.ZERO, Vector3.UP, col, Vector2(rib, lerpf(from, to, t)), Vector2(w * s, lift))
	for j in parts:
		c.quad(o + j * 2, o + j * 2 + 1, o + j * 2 + 2, o + j * 2 + 3)


## A sword, all of it solid: grip, a guard like a small open umbrella, and a broad blade with a ridge down the middle,
## a painted groove beside it and a bright edge on both sides.
static func _sword(c: Clay, k: Dictionary) -> void:
	var b: Dictionary = k.blade
	var metal: Color = k.metal
	var g: Color = k.grip
	var rings := [[0.0, -0.15, g]]
	for j in 8:
		rings.append([0.031 if j % 2 == 0 else 0.025, -0.14 + 0.035 * j, g if j % 2 == 0 else metal.darkened(0.12)])
	c.lathe(rings, 8)
	c.lathe([[0.0, -0.24, metal], [0.044, -0.185, metal], [0.022, -0.145, metal], [0.0, -0.14, metal]], 6)
	# the guard: eight gores, open toward the hand
	var cloth: Color = k.cloth
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 1) / 8.0
		var am := (a0 + a1) * 0.5
		var col: Color = cloth if i % 2 == 0 else (k.cloth2 as Color)
		var peak := Vector3(0, 0.215, 0)
		var p0 := Vector3(cos(a0) * 0.150, 0.120, sin(a0) * 0.150)
		var p1 := Vector3(cos(a1) * 0.150, 0.120, sin(a1) * 0.150)
		var pm := Vector3(cos(am) * 0.128, 0.128, sin(am) * 0.128)
		var out := Vector3(cos(am), 0.9, sin(am)).normalized()
		var o := c.point(peak, out, col.lightened(0.10))
		c.point(p0, out, col)
		c.point(pm, out, col)
		c.point(p1, out, col)
		c.idx.append_array([o, o + 2, o + 1, o, o + 3, o + 2])
		var under := -out
		o = c.point(peak - Vector3(0, 0.03, 0), under, col.darkened(0.35))
		c.point(p0, under, col.darkened(0.25))
		c.point(pm, under, col.darkened(0.25))
		c.point(p1, under, col.darkened(0.25))
		c.idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		c.ball(p0, Vector3.ONE * 0.017, metal, metal.darkened(0.2), 6, 4)
	c.lathe([[0.030, 0.185, metal], [0.050, 0.205, metal], [0.046, 0.235, metal], [0.024, 0.262, metal]], 8)
	# the blade. Four faces, each its own shade, so that it turns in the light
	var from := 0.235
	var to: float = float(k.top) + 0.42
	var half: float = b.half
	var thick: float = b.thick
	var n := 12
	var wide := []
	for i in n + 1:
		var t := float(i) / n
		var w := lerpf(0.88, float(b.swell), sin(PI * pow(t, lerpf(1.6, 0.7, 1.0 - float(b.belly)))))
		w *= 1.0 if t < 0.80 else sqrt(maxf(1.0 - pow((t - 0.80) / 0.20, 1.7), 0.0))
		wide.append(half * w)
	for z: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var shade := 1.0 if s * z > 0.0 else 0.80
			var face_ := Vector3(s * 0.32, 0.0, z).normalized()
			var bevel := Vector3(s * 0.85, 0.0, z * 0.6).normalized()
			# from the ridge out: the groove, the flat, the bright edge
			for band: Array in [[0.0, 0.20, b.groove, face_], [0.20, 0.66, b.flat, face_], [0.66, 1.0, b.edge, bevel]]:
				var o := c.v.size()
				var col := Color((band[2] as Color).r * shade, (band[2] as Color).g * shade, (band[2] as Color).b * shade)
				for i in n + 1:
					var y := lerpf(from, to, float(i) / n)
					for e: float in [band[0], band[1]]:
						c.point(Vector3(s * wide[i] * e, y, z * thick * (1.0 - e) * minf(wide[i] / half * 1.6, 1.0)), band[3], col)
				for i in n:
					c.quad(o + i * 2, o + i * 2 + 1, o + i * 2 + 2, o + i * 2 + 3)


static func _fittings(c: Clay, k: Dictionary, top: float) -> void:
	var metal: Color = k.metal
	if not k.get("body", false):
		c.tube([Vector3(0, -0.12, 0), Vector3(0, top, 0)], [0.016], k.shaft, k.shaft, 6)
		# the grip, wrapped, with a guard above it
		var g: Color = k.grip
		var rings := [[0.0, -0.13, g]]
		for j in 7:
			rings.append([0.030 if j % 2 == 0 else 0.025, -0.12 + 0.035 * j, g if j % 2 == 0 else g.darkened(0.35)])
		rings.append([0.0, 0.10, g])
		c.lathe(rings, 8)
		c.lathe([[0.012, 0.10, metal], [0.052, 0.115, metal], [0.052, 0.128, metal], [0.012, 0.145, metal]], 8)
		match String(k.end):
			"gem": c.lathe([[0.0, -0.25, metal], [0.040, -0.19, metal], [0.018, -0.145, metal], [0.030, -0.13, metal], [0.0, -0.12, metal]], 4)
			"crook": c.tube([Vector3(0, -0.12, 0), Vector3(0, -0.20, 0), Vector3(0.03, -0.26, 0), Vector3(0.09, -0.28, 0), Vector3(0.14, -0.24, 0), Vector3(0.15, -0.18, 0)], [0.018, 0.020, 0.021, 0.021, 0.020, 0.015], metal.darkened(0.25), metal, 7)
			"root": c.tube([Vector3(0, -0.12, 0), Vector3(0.02, -0.28, 0.02), Vector3(-0.02, -0.46, 0.0), Vector3(0.05, -0.62, -0.02)], [0.024, 0.026, 0.030, 0.012], k.shaft, k.shaft, 6)
	match String(k.tip):
		"sword": _blade(c, top - 0.02, 0.40, 0.036, 0.012, metal, 0.30)
		"needle":
			c.lathe([[0.030, top - 0.03, metal], [0.034, top + 0.01, metal], [0.016, top + 0.05, metal], [0.011, top + 0.20, metal], [0.0, top + 0.46, metal]], 7)
		"leaf":
			_blade(c, top, 0.42, 0.070, 0.014, metal, 0.35)
			c.lathe([[0.03, top - 0.05, Color("d8a640")], [0.04, top, Color("d8a640")], [0.02, top + 0.05, Color("d8a640")]], 8)
		"spike":  # a stud drawn out into a point: he reaches further with it
			c.lathe([[0.055, top - 0.03, metal], [0.050, top + 0.04, metal], [0.026, top + 0.10, metal], [0.036, top + 0.135, metal], [0.022, top + 0.17, metal], [0.0, top + 0.42, metal.lightened(0.45)]], 8)
		"stud": c.lathe([[0.05, top - 0.02, metal], [0.045, top + 0.04, metal], [0.018, top + 0.09, metal], [0.0, top + 0.20, metal]], 8)
		"bud":
			# a flower about to open
			c.lathe([[0.022, top - 0.03, Color("6cc06a")], [0.052, top + 0.02, Color("8fd88a")], [0.020, top + 0.05, Color("6cc06a")]], 8)
			c.lathe([[0.018, top + 0.03, metal], [0.066, top + 0.10, metal], [0.070, top + 0.16, metal.lightened(0.35)], [0.036, top + 0.24, Color("fff4e0")], [0.0, top + 0.31, Color("fff8e8")]], 8)
		"fork":
			c.lathe([[0.03, top - 0.05, Color("d8a640")], [0.04, top, Color("d8a640")], [0.02, top + 0.04, Color("d8a640")]], 8)
			for s: float in [-1.0, 0.0, 1.0]:
				c.tube([Vector3(0.0, top, 0), Vector3(0.085 * s, top + 0.09, 0), Vector3(0.105 * s, top + 0.22, 0), Vector3(0.095 * s, top + 0.40 + 0.06 * (1.0 - absf(s)), 0)], [0.020, 0.021, 0.018, 0.002], metal, metal.lightened(0.3), 6)
		"cap": c.lathe([[0.11, top - 0.09, metal], [0.10, top - 0.02, metal], [0.05, top + 0.05, metal], [0.022, top + 0.09, metal], [0.030, top + 0.15, metal], [0.0, top + 0.19, metal]], 9)
	if k.get("lamp", false):
		var at := Transform3D(Basis.IDENTITY, Vector3(0.34, top - 0.62, 0))
		c.tube([Vector3(0.0, top - 0.12, 0), Vector3(0.24, top - 0.17, 0), Vector3(0.34, top - 0.26, 0), Vector3(0.34, top - 0.44, 0)], [0.012], k.metal, k.metal, 5)
		# its light shines by itself (alpha 0)
		c.lathe([[0.05, -0.01, k.shaft], [0.06, 0.0, k.shaft], [0.10, 0.05, Color(1.0, 0.86, 0.42, 1.0)], [0.10, 0.14, Color(1.0, 0.93, 0.66, 1.0)], [0.06, 0.19, k.shaft], [0.0, 0.20, k.shaft]], 9, at)


static func _blade(c: Clay, at: float, long: float, wide: float, thick: float, col: Color, belly: float) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var nn := Vector3(s * 0.45, 0.1, z).normalized()
			var shade := col.lightened(0.18) if s * z > 0.0 else col.darkened(0.10)
			var a := c.point(Vector3(0, at, z * thick), nn, shade)
			var b := c.point(Vector3(s * wide * 0.55, at, 0), nn, shade)
			var d := c.point(Vector3(0, at + long * belly, z * thick * 1.3), nn, shade)
			var e := c.point(Vector3(s * wide, at + long * belly, 0), nn, shade)
			var f := c.point(Vector3(0, at + long, 0), nn, shade)
			c.quad(a, b, d, e)
			c.idx.append_array([d, e, f])


func snap(to: float) -> void:
	want = to


## At once, without the spring.
func set_open(to: float) -> void:
	want = to
	open = to
	_speed = 0.0
	_send("open", open)


## The near half of its paper as thin as gauze, 0 to 1. It gets its own paint for that.
func gauze(v: float) -> void:
	for s in body.mesh.get_surface_count():
		var m: ShaderMaterial = body.get_surface_override_material(s)
		if m == null:
			m = body.mesh.surface_get_material(s).duplicate()
			m.next_pass = m.next_pass.duplicate()
			body.set_surface_override_material(s, m)
		m.set_shader_parameter("gauze", v)
		(m.next_pass as ShaderMaterial).set_shader_parameter("gauze", v)


func _send(id: String, v: Variant) -> void:
	if _sent.get(id) != v:
		_sent[id] = v
		body.set_instance_shader_parameter(id, v)


func tick(delta: float) -> void:
	var left := minf(delta, 0.06)
	while left > 0.0:
		var d := minf(left, 0.012)
		left -= d
		_speed += ((want - open) * stiff - _speed * damp) * d
		open += _speed * d
	open = clampf(open, 0.0, 1.35)
	glow = lerpf(glow, glow_want, 1.0 - exp(-9.0 * delta))
	if spin != 0.0:
		_turn = wrapf(_turn + spin * TAU * delta, -PI, PI)
		body.rotation.y = _turn
	elif _turn != 0.0:
		_turn = lerp_angle(_turn, 0.0, 1.0 - exp(-10.0 * delta))
		if absf(_turn) < 0.01:
			_turn = 0.0
		body.rotation.y = _turn
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.6, 4.5)
		pupil = randf_range(-0.22, 0.22)
	_lid = move_toward(_lid, 0.0 if open < wakes_at or _blink < 0.0 else 1.0, delta * 9.0)
	var up3 := body.global_basis.orthonormalized().inverse() * Vector3.UP
	var up2 := Vector2(up3.x, up3.z)
	if up2.length() < 0.35 or absf(spin) > 0.1:
		up2 = Vector2(0, -1)
	_up = _up.slerp(up2.normalized(), 1.0 - exp(-14.0 * delta)) if _up.dot(up2) > -0.98 * up2.length() else up2.normalized()
	_send("open", snappedf(open, 0.002))
	_send("look", Vector4(snappedf(pupil, 0.01), snappedf(_lid, 0.02), _up.x, _up.y))
	_send("glow", Color(colour, snappedf(glow, 0.01)))


func every(id: String, v: Variant) -> void:
	_send(id, v)


## Where its tip is.
func tip() -> Vector3:
	return global_transform * Vector3(0, float(about.top) + 0.35, 0)


## A place and a direction for the shaft, turned so the eye looks up.
static func pointing(at: Vector3, along: Vector3, size: float, roll := 0.0) -> Transform3D:
	var y := along.normalized()
	var z := Vector3.UP - y * y.y
	if z.length() < 0.05:
		z = Vector3.BACK - y * y.z
	z = -z.normalized()
	var x := y.cross(z).normalized()
	return Transform3D(Basis(x, y, z).rotated(y, roll).scaled(Vector3.ONE * size), at)


## A point on the paper of a spirit's body in front of him (as the shader folds it): how far down, 0 tip to 1 edge.
func on_cloth(s: float) -> Vector3:
	var o := clampf(open, 0.0, 1.35)
	var shut := 1.0 - minf(o, 1.0)
	var len_: float = about.len
	var phi := lerpf(0.05, 1.42 - float(about.get("dome", 0.62)) * s * 0.5, o)
	var r := len_ * s * sin(phi)
	r += len_ * float(about.get("wide", 1.0)) * shut * shut * (0.105 * sin(PI * pow(s, 0.72)) + 0.055 * smoothstep(0.86, 1.0, s))
	return Vector3(0, float(about.top) - len_ * s * cos(phi), r)

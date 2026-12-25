class_name Folk
extends Node3D
## One of the townspeople: does their work, looks up when he comes, talks to him. What they say is in tale.gd.

const SIZE := 1.27            ## they were made for smaller heroes
const TURN := 1.05            ## how far the body turns when something they work with is in the way, radians
const NECK := 0.95
## solids: what they work with, [x, z, wide, deep]; free: nothing is in front of them, so they can turn round
const ALL := {
	"haru": {"name": "Old Haru", "what": "Ferryman and smith", "tall": 1.12, "free": false, "work": "hammer", "solids": [[0, 0.455, 0.42, 0.42], [-0.66, 0.3, 0.42, 0.42], [0.72, -0.08, 0.7, 0.2], [0.6, 0.44, 0.34, 0.3]], "col": Color("ff9a5a")},
	"daikichi": {"name": "Daikichi", "what": "Buns, soup, opinions", "tall": 1.22, "free": false, "side": -1.0, "work": "arrange", "solids": [[0, 0.53, 1.5, 0.5]], "col": Color("ffb93a")},
	"sachi": {"name": "Sachi", "what": "Mends nets, knows the Grove", "tall": 1.16, "free": true, "work": "mend_net", "solids": [[0, -0.42, 1.5, 0.15], [-0.62, -0.02, 0.4, 0.4]], "col": Color("6ad0b8")},
	"ren": {"name": "Ren", "what": "Boat carpenter, teaches the Duelists", "tall": 1.30, "free": false, "work": "mallet", "solids": [[0.2, 0.54, 1.5, 0.42], [-0.8, -0.25, 0.3, 0.95]], "col": Color("ff6a4a")},
	"yuzu": {"name": "Yuzu", "what": "The laundry", "tall": 0.96, "free": true, "work": "laundry", "solids": [[-0.78, -0.4, 0.15, 0.15], [0.78, -0.4, 0.15, 0.15]], "col": Color("ffd84a")},
	"issei": {"name": "Issei", "what": "Watches the weather, teaches the Guardians", "tall": 1.32, "free": true, "work": "signal", "solids": [[0.55, -0.1, 0.28, 0.28], [-0.62, -0.12, 0.12, 0.12]], "col": Color("ffc93a")},
	"shiori": {"name": "Shiori", "what": "Keeps the shrine, teaches the Shrine Maidens", "tall": 1.20, "free": true, "work": "open_gate", "solids": [[0.62, 0.02, 0.26, 0.26], [-0.62, 0.02, 0.26, 0.26]], "col": Color("6fd07a")},
}
static var _sets: ShaderMaterial

var id := ""
var about := {}
var talking := false
var far := 99.0               ## how far he is
var _model: Node3D
var _skel: Skeleton3D
var _anim: AnimationPlayer
var _bones := {}
var _state := "work"
var _wait := 0.0
var _turns := 0
var _greeted := -99.0
var _clock := 0.0
var _look := 0.0
var _due := 0.0


static func make(who: String, at: Vector3, turn: float) -> Folk:
	var f := Folk.new()
	f.id = who
	f.name = who.capitalize()
	f.about = ALL[who]
	f.position = at
	f.rotation.y = turn
	f.scale = Vector3.ONE * SIZE
	f._build()
	return f


static func _paint(picture: String, strip: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/folk.gdshader")
	m.set_shader_parameter("albedo", load(picture))
	m.set_shader_parameter("strip", strip)
	return m


func _build() -> void:
	_model = (load("res://folk/%s.glb" % id) as PackedScene).instantiate()
	add_child(_model)
	_skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	var skin := _paint("res://folk/%s.webp" % id, 0.90625)
	var ink := ShaderMaterial.new()
	ink.shader = load("res://shaders/line.gdshader")
	ink.set_shader_parameter("width", 0.011)
	skin.next_pass = ink
	ink.next_pass = Rig.shadow_paint()
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 0.5
		m.visible = not String(m.name).ends_with("_far")
		m.material_override = skin
	if _sets == null:
		_sets = _paint("res://folk/sets.png", 0.0)
		_sets.next_pass = Rig.shadow_paint()
	var table: Node3D = (load("res://folk/%s_set.glb" % id) as PackedScene).instantiate()
	add_child(table)
	for m: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = _sets
	for b: String in ["neck", "Head", "head_end", "headfront"]:
		_bones[b] = _skel.find_bone(b)
	for c: String in ["idle", "talk", about.work]:
		_anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.mixer_applied.connect(_turn_head)
	_begin_work()
	_anim.seek(hash(id) % 100 * 0.02, true)


## Where nobody can walk: they themselves and what they work with, as circles [x, z, r, bottom, top].
func rounds() -> Array:
	var out := [[position.x, position.z, 0.32 * SIZE, position.y - 1.0, position.y + tall()]]
	for s: Array in about.solids:
		var n := maxi(1, roundi(maxf(s[2], s[3]) / 0.5))
		for k in n:
			var o := (k + 0.5) / n - 0.5
			var p := transform * Vector3(s[0] + (o * s[2] if s[2] >= s[3] else 0.0), 0, s[1] + (o * s[3] if s[3] > s[2] else 0.0))
			out.append([p.x, p.z, clampf(minf(s[2], s[3]) * 0.5, 0.1, 0.3) * SIZE, position.y - 1.0, position.y + 1.1])
	return out


func tall() -> float:
	return float(about.tall) * SIZE


func dir() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))


func _begin_work() -> void:
	_state = "work"
	_turns += 1
	var rest := _turns % (2 if far < 3.5 else 3) == 0
	var clip: String = "idle" if rest else about.work
	_anim.play(clip, 0.35)
	_wait = _anim.get_animation(clip).length * (1.0 if rest or _anim.get_animation(clip).length > 4.0 else 2.0)


func talk(on: bool) -> void:
	talking = on
	_greeted = _clock
	if on:
		_state = "talk"
		_anim.play("talk", 0.28)
	else:
		_turns = 1
		_begin_work()


func tick(delta: float, hero: Vector3) -> void:
	_clock += delta
	_wait -= delta
	var to := hero - global_position
	far = Vector2(to.x, to.z).length()
	var aware := far < 6.0 and absf(to.y) < 2.5
	if _state == "work" and aware and _clock - _greeted > 25.0:
		_state = "greet"
		_anim.play("greet", 0.22)
		_wait = _anim.get_animation("greet").length - 0.1
	elif _state != "talk" and _wait <= 0.0:
		_begin_work()
	if aware:
		_greeted = maxf(_greeted, _clock - 20.0) if _state == "work" else _clock
	# looks at him: all the time in a rest or a talk, in glances while the hands are busy
	var yaw := wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
	var busy: bool = _state == "work" and _anim.current_animation == about.work
	var backed: bool = about.solids.any(func(s: Array) -> bool: return s[1] < -0.3)
	var body := 0.0
	if aware and about.free and not busy:
		body = yaw if talking and not backed else clampf(yaw, -TURN, TURN)
	_model.rotation.y = lerp_angle(_model.rotation.y, body, 1.0 - exp(-5.0 * delta))
	var much := (0.7 if fposmod(_clock, 5.0) < 1.5 else 0.0) if busy else 1.0
	var want := clampf(wrapf(yaw - _model.rotation.y, -PI, PI), -NECK, NECK) * much if aware and (absf(yaw) < 2.4 or talking) else 0.0
	_look = lerpf(_look, want, 1.0 - exp(-6.0 * delta))
	# far off or out of the picture they move less often
	_due += delta
	if _due >= (0.0 if far < 12.0 else 0.05) and (far < 9.0 or G.cam.sees(global_position + Vector3(0, 0.8, 0)) and far < 60.0):
		_anim.advance(minf(_due, 0.2))
		_due = 0.0


## After the clip has posed the bones: the neck and the head turn a little further, and what hangs on the head comes along.
func _turn_head() -> void:
	if absf(_look) < 0.004:
		return
	var keep := {}
	for b: String in ["head_end", "headfront"]:
		if _bones[b] >= 0:
			keep[b] = _skel.get_bone_global_pose(_bones[b])
	for b: String in ["neck", "Head"]:
		var i: int = _bones[b]
		var g := _skel.get_bone_global_pose(i)
		var p := _skel.get_bone_global_pose(_skel.get_bone_parent(i))
		var turned := Basis(Vector3.UP, _look * (0.35 if b == "neck" else 0.65)) * g.basis
		_skel.set_bone_pose_rotation(i, (p.basis.inverse() * turned).get_rotation_quaternion())
	var head := _skel.get_bone_global_pose(_bones["Head"]).affine_inverse()
	for b: String in keep:
		if keep[b].basis.determinant() > 1e-9:
			_skel.set_bone_pose(_bones[b], head * keep[b])

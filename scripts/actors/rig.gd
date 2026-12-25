class_name Rig
extends Node3D
## One figure: its model, its clips, what it wears and holds. It is posed only when tick() is called, so far
## figures can be posed less often. The model's own scale never matters: `tall` is its height in the world.

const P := "res://chars/%s.glb"
## Per model: its height as made, which clips loop, the speed (m/s, at that height) its walk and run fit.
const KINDS := {
	"hero": {"h": 1.2, "moves": true, "marked": true, "walk": 0.57, "run": 1.87, "curl": {"RightHand": [0.055, -1, 0.032, 0.019], "LeftHand": [0.055, 1, 0.032, 0.019]}},
	"gorogoro": {"h": 2.13, "walk": 0.9, "run": 2.4, "more": ["run"]},
}
## What the hero wears in each class: the painting (tools/dye_clothes.py) and the skirt: how long, how flared, how far
## open in front. Hats and the like are in clothes.gd.
const DRESS := {
	"novice": {"paint": "hero_novice", "long": 0.92, "flare": 0.40, "gap": 0.34, "hood": false, "ink": Color(0.26, 0.17, 0.12)},
	"duelist": {"paint": "hero_duelist", "long": 1.02, "flare": 0.44, "gap": 0.42, "hood": true, "ink": Color(0.16, 0.08, 0.16)},
	"guardian": {"paint": "hero_guardian", "long": 0.80, "flare": 0.62, "gap": 0.30, "hood": false, "ink": Color(0.17, 0.09, 0.14)},
	"maiden": {"paint": "hero_maiden", "long": 1.42, "flare": 0.74, "gap": 0.10, "hood": false, "ink": Color(0.40, 0.22, 0.20)},
}
const LOOPS := ["idle", "walk", "run", "ready", "stand", "tread", "glide", "float", "talk", "kneel", "calm", "sprint"]

static var _kinds := {}   ## kind -> {scene, clips library, hand meshes}
static var _mats := {}
static var _line: ShaderMaterial
static var _shadow: ShaderMaterial

var kind := ""
var tall := 1.5
var model: Node3D
var skel: Skeleton3D
var body: MeshInstance3D
var mat: ShaderMaterial
var legs: AnimationPlayer
var geoms: Array[GeometryInstance3D] = []
var holders := {}         ## name -> Node3D in a hand or on the back
var current := ""
var idle_clip := "idle"
var walk_clip := "walk"
var run_clip := "run"
var lean := Vector2.ZERO  ## forward and side lean of the whole body, radians
var skip := 1             ## pose only every so many ticks
var _wait := 0
var _owed := 0.0
var _flash := 0.0
var dress := "duelist"


var tint := Color.WHITE  ## over the painting; the dark robes need more than 1


static func make(what: String, height := 1.5, colour := Color.WHITE, wears := "duelist") -> Rig:
	var r := Rig.new()
	r.kind = what
	r.dress = wears
	r.tall = height
	r.tint = colour
	r._build()
	return r


static func _prepare(what: String, scene_path := "") -> Dictionary:
	if _kinds.has(what):
		return _kinds[what]
	var k := {"scene": load(scene_path if scene_path != "" else P % what)}
	var from: Node = k.scene.instantiate()
	var lib := AnimationLibrary.new()
	var player: AnimationPlayer = from.find_children("*", "AnimationPlayer", true, false)[0]
	for id in player.get_animation_list():
		lib.add_animation("walk" if what == "gorogoro" else String(id).get_file(), player.get_animation(id))
	for id: String in KINDS.get(what, {}).get("more", []):
		var other: Node = load("res://chars/%s_%s.glb" % [what, id]).instantiate()
		var theirs: AnimationPlayer = other.find_children("*", "AnimationPlayer", true, false)[0]
		lib.add_animation(id, theirs.get_animation(theirs.get_animation_list()[0]))
		other.free()
	if KINDS.has(what) and KINDS[what].has("moves"):
		var more: AnimationLibrary = load("res://chars/%s_moves.res" % what)
		for id in more.get_animation_list():
			if lib.has_animation(id):
				lib.remove_animation(id)
			lib.add_animation(id, more.get_animation(id))
	for id in lib.get_animation_list():
		var a := lib.get_animation(id)
		_in_place(a)
		var loops := false
		for l: String in LOOPS:
			loops = loops or String(id).contains(l)
		a.loop_mode = Animation.LOOP_LINEAR if loops and not String(id).contains("rush") else Animation.LOOP_NONE
	k["lib"] = lib
	from.free()
	_kinds[what] = k
	return k


static func _in_place(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D or not String(a.track_get_path(t)).ends_with(":Hips") or a.track_get_key_count(t) == 0:
			continue
		var v0: Vector3 = a.track_get_key_value(t, 0)
		for i in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, i)
			a.track_set_key_value(t, i, Vector3(v0.x, v.y, v0.z))


## A long, bounding stride out of a short one: the legs swing wider about their middle, the hips lift more.
static func _stride(a: Animation, wide: float, lift: float) -> Animation:
	var out: Animation = a.duplicate(true)
	for t in out.get_track_count():
		var path := String(out.track_get_path(t))
		var c := out.track_get_key_count(t)
		if c < 2:
			continue
		if out.track_get_type(t) == Animation.TYPE_ROTATION_3D and (path.ends_with("UpLeg") or path.ends_with("Leg")):
			var q0: Quaternion = out.track_get_key_value(t, 0)
			var sum := Vector4()
			for i in c:
				var q: Quaternion = out.track_get_key_value(t, i)
				if q.dot(q0) < 0.0:
					q = -q
				sum += Vector4(q.x, q.y, q.z, q.w)
			sum = sum.normalized()
			var mid := Quaternion(sum.x, sum.y, sum.z, sum.w)
			var by := wide if path.ends_with("UpLeg") else lerpf(1.0, wide, 0.45)
			for i in c:
				var d: Quaternion = (mid.inverse() * (out.track_get_key_value(t, i) as Quaternion)).normalized()
				if d.w < 0.0:
					d = -d
				var ang := d.get_angle()
				if ang > 0.001:
					out.track_set_key_value(t, i, (mid * Quaternion(d.get_axis().normalized(), ang * by)).normalized())
		elif out.track_get_type(t) == Animation.TYPE_POSITION_3D and path.ends_with(":Hips"):
			var mean := 0.0
			for i in c:
				mean += (out.track_get_key_value(t, i) as Vector3).y / c
			for i in c:
				var v: Vector3 = out.track_get_key_value(t, i)
				v.y = mean + (v.y - mean) * lift
				out.track_set_key_value(t, i, v)
	return out


func _build() -> void:
	var fresh := not _kinds.has(kind)
	var k := _prepare(kind)
	if fresh and kind == "hero":
		for id: String in ["twin_run", "run"]:
			k.lib.add_animation(id + "_sprint", _stride(k.lib.get_animation(id), 1.55, 2.4))
	model = k.scene.instantiate()
	add_child(model)
	model.rotation.y = PI
	var about: Dictionary = KINDS.get(kind, {"h": 1.2})
	model.scale = Vector3.ONE * tall / about.h
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for p: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		legs = p
	for id in legs.get_animation_library_list():
		legs.remove_animation_library(id)
	legs.add_animation_library("", k.lib)
	legs.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	idle_clip = about.get("idle", "idle_calm" if kind == "hero" else "idle")
	walk_clip = about.get("walk_clip", "walk")
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).ends_with("_far") or String(mi.name).begins_with("Icosphere"):
			mi.visible = false
			continue
		if body == null:
			body = mi
		_coat(mi, mi == body)
	if kind == "hero":
		var d: Dictionary = DRESS[dress]
		mat.set_shader_parameter("albedo", load("res://tex/%s.png" % d.paint))
		_raincoat(k, d)
		Clothes.put_on(self)
	if about.has("curl"):
		_close_hands(k, about.curl)
	play(idle_clip, 1.0, 0.0)
	legs.advance(randf() * 2.0)


## The one material of a mesh: painted light, an ink line, a shadow on the ground.
func _coat(mi: MeshInstance3D, own := false, shine := 0.0, shadow := true) -> ShaderMaterial:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	var src := mi.get_active_material(0)
	var t: Texture2D = src.albedo_texture if src is BaseMaterial3D else null
	var col: Color = src.albedo_color if src is BaseMaterial3D else Color.WHITE
	if own or kind != "hero":
		col = Color(col.r * tint.r, col.g * tint.g, col.b * tint.b)
	var m := _material(t, col, shine, own, shadow)
	if own:
		mat = m
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, m)
	geoms.append(mi)
	return m


## The one paint every figure's shadow is made with.
static func shadow_paint() -> ShaderMaterial:
	if _shadow == null:
		_shadow = ShaderMaterial.new()
		_shadow.shader = load("res://shaders/shadow.gdshader")
		_shadow.render_priority = -5
		_shadow.set_shader_parameter("height", World.height_tex)
	return _shadow


func _material(t: Texture2D, col: Color, shine: float, own: bool, shadow: bool) -> ShaderMaterial:
	var key := [t, col, shine, shadow]
	if not own and _mats.has(key):
		return _mats[key]
	if _line == null:
		_line = ShaderMaterial.new()
		_line.shader = load("res://shaders/line.gdshader")
	shadow_paint()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/actor.gdshader")
	m.set_shader_parameter("albedo", t)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("shine", shine)
	m.set_shader_parameter("marked", 1.0 if own and kind == "hero" else 0.0)
	var ink := _line
	if shadow:
		ink = _line.duplicate()
		ink.next_pass = _shadow
		if kind == "hero":
			ink.set_shader_parameter("ink", DRESS[dress].ink)
	m.next_pass = ink
	if not own:
		_mats[key] = m
	return m


# ---------------------------------------------------------------- hands, weapons, clothes
## The open hands closed round a grip (and into fists), once, in the mesh itself.
func _close_hands(k: Dictionary, curl: Dictionary) -> void:
	if not k.has("grip"):
		var src := body.mesh as ArrayMesh
		var u := 1.0 / maxf((model.global_basis.inverse() * skel.global_basis).get_scale().x if is_inside_tree() else (skel.transform.basis.get_scale().x * (skel.get_parent() as Node3D).transform.basis.get_scale().x), 0.000001)
		for shape: String in ["grip", "fist"]:
			var out := ArrayMesh.new()
			for s in src.get_surface_count():
				var arr := src.surface_get_arrays(s)
				for hand: String in curl:
					_curl(arr, hand, curl[hand], u, curl[hand][2 if shape == "grip" else 3])
				arr[Mesh.ARRAY_TANGENT] = null
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			k[shape] = out
	body.mesh = k.fist
	for s in body.mesh.get_surface_count():
		body.set_surface_override_material(s, mat)


func _curl(arr: Array, hand: String, cfg: Array, u: float, r_m: float) -> void:
	var skin := body.skin
	var bone := skel.find_bone(hand)
	var bi := -1
	for b in skin.get_bind_count():
		var bn := skin.get_bind_name(b)
		if (bn != &"" and String(bn) == hand) or (bn == &"" and skin.get_bind_bone(b) == bone):
			bi = b
	if bi < 0:
		return
	var bp := skin.get_bind_pose(bi)
	var back := bp.affine_inverse()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(verts.size(), 1)
	var knuckle: float = cfg[0] * u
	var side: float = cfg[1]
	var depth := 0.019 * u
	var hw := PackedFloat32Array()
	hw.resize(verts.size())
	var plate := 0.0
	var nf := 0
	for v in verts.size():
		var w := 0.0
		for i in per:
			if bones[v * per + i] == bi:
				w += weights[v * per + i]
		hw[v] = w
		if w >= 0.9:
			var pv := bp * verts[v]
			if pv.y > knuckle:
				plate += pv.x
				nf += 1
	plate = plate / nf if nf > 0 else 0.0
	var r := r_m * u
	var cx := plate + side * r
	for v in verts.size():
		var w := hw[v]
		if w < 0.5:
			continue
		var p := bp * verts[v]
		var nb := (bp.basis * normals[v]).normalized()
		var h := (p.x - plate) * -side
		var q := p
		var nq := nb
		if p.y > knuckle and h > -depth:
			var ang := (p.y - knuckle) / r
			q = Vector3(cx - side * (r + h) * cos(ang), knuckle + (r + h) * sin(ang), p.z)
			nq = Basis(Vector3(0, 0, 1), -ang * side) * nb
		var d := Vector2(q.x - cx, q.y - knuckle)
		if d.length() < r * 0.9 and d.length() > 0.0001:
			var to := d.normalized() * r * 0.9
			q = Vector3(cx + to.x, knuckle + to.y, q.z)
		var f := clampf((w - 0.5) * 4.0, 0.0, 1.0)
		verts[v] = verts[v].lerp(back * q, f)
		normals[v] = normals[v].slerp((back.basis * nq).normalized(), f).normalized()
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals


func grip(closed: bool) -> void:
	var k: Dictionary = _kinds[kind]
	if k.has("grip") and body.mesh != k["grip" if closed else "fist"]:
		body.mesh = k["grip" if closed else "fist"]


## Puts a prop on a bone. Offsets in metres of the figure as made, turns in degrees.
func hold(id: String, path: String, bone: String, at: Vector3, turn: Vector3, size: float, shine := 0.5) -> Node3D:
	drop(id)
	if path == "":
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var node := Node3D.new()
	att.add_child(node)
	var inv := 1.0 / _bone_scale()
	node.position = at * inv
	node.rotation_degrees = turn
	node.scale = Vector3.ONE * size * inv
	var prop: Node3D = load(path).instantiate()
	node.add_child(prop)
	for mi: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		_coat(mi, false, shine)
	holders[id] = att
	return node


## Something made in code, worn on a bone. `at` is where it sits on the figure as made: metres, he looks along +Z.
func wear(mesh: Mesh, bone: String, at: Transform3D) -> MeshInstance3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	att.add_child(mi)
	var up := skel.transform
	var node := skel.get_parent() as Node3D
	while node != null and node != model:
		up = node.transform * up
		node = node.get_parent() as Node3D
	mi.transform = (up * skel.get_bone_global_rest(skel.find_bone(bone))).affine_inverse() * at
	geoms.append(mi)
	return mi


func drop(id: String) -> void:
	if holders.has(id):
		for mi in holders[id].find_children("*", "MeshInstance3D", true, false):
			geoms.erase(mi)
		holders[id].queue_free()
		holders.erase(id)


func _bone_scale() -> float:
	var s := skel.transform.basis.get_scale().x
	var up := skel.get_parent() as Node3D
	while up != null and up != model:
		s *= up.transform.basis.get_scale().x
		up = up.get_parent() as Node3D
	return maxf(s, 0.000001)


func show_prop(id: String, on: bool) -> void:
	if holders.has(id):
		holders[id].visible = on


## The skirt of the raincoat and its hood: cloth on the body's own bones, cut to his measure.
func _raincoat(k: Dictionary, cut: Dictionary) -> void:
	var kept := "coat_" + dress
	if not k.has(kept):
		var skin := body.skin
		var at := {}
		var number := {}
		for b in skin.get_bind_count():
			var id := String(skin.get_bind_name(b))
			if id == "":
				id = skel.get_bone_name(skin.get_bind_bone(b))
			at[id] = skin.get_bind_pose(b).affine_inverse().origin
			number[id] = b
		var up: Vector3 = (at.Head - at.Hips).normalized()
		var left: Vector3 = (at.LeftUpLeg - at.RightUpLeg)
		left = (left - up * left.dot(up)).normalized()
		var front := left.cross(up).normalized()
		var tall_: float = (at.Head - at.Hips).length()
		# how thick he is at the belt
		var belt: Vector3 = at.Hips + up * tall_ * 0.16
		var wide := Vector2.ZERO
		var arr := body.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / verts.size()
		var trunk := [number.Hips, number.Spine, number.Spine01, number.Spine02]
		for i in verts.size():
			var d := verts[i] - belt
			var own := 0.0
			for j in per:
				own += weights[i * per + j] if trunk.has(bones[i * per + j]) else 0.0
			if absf(d.dot(up)) < tall_ * 0.10 and own > 0.6:
				wide.x = maxf(wide.x, absf(d.dot(left)))
				wide.y = maxf(wide.y, absf(d.dot(front)))
		var long: float = (belt - at.LeftLeg).dot(up) * float(cut.long)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var bo := PackedInt32Array()
		var we := PackedFloat32Array()
		var idx := PackedInt32Array()
		const CREAM := Vector2(0.14, 0.48)
		const TRIM := Vector2(0.10, 0.585)
		const DARK := Vector2(0.75, 0.40)
		var rows := [[0.0, CREAM], [0.22, CREAM], [0.45, CREAM], [0.68, CREAM], [0.88, CREAM], [0.88, TRIM], [1.0, TRIM]]
		var sides := 26
		for inner in 2:
			var o := v.size()
			for row: Array in rows:
				var t: float = row[0]
				for i in sides + 1:
					var gap := lerpf(0.05, cut.gap, t)
					var a := lerpf(gap, TAU - gap, float(i) / sides)
					var fold := 1.0 + 0.045 * t * sin(a * 9.0)
					var out := left * sin(a) + front * cos(a)
					var r := (1.03 + float(cut.flare) * t + 0.10 * t * t) * fold - 0.035 * inner
					var p := belt - up * long * t + (left * sin(a) * wide.x + front * cos(a) * wide.y) * r
					v.append(p)
					n.append((out + up * 0.35) * (1.0 if inner == 0 else -1.0))
					uv.append(row[1] if inner == 0 else TRIM)
					var leg := 0.62 * t
					var l := smoothstep(-0.55, 0.55, sin(a))
					bo.append_array([number.Hips, number.LeftUpLeg, number.RightUpLeg, 0])
					we.append_array([1.0 - leg, leg * l, leg * (1.0 - l), 0.0])
			for j in rows.size() - 1:
				for i in sides:
					var q := o + j * (sides + 1) + i
					if inner == 0:
						idx.append_array([q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1])
					else:
						idx.append_array([q, q + sides + 1, q + 1, q + 1, q + sides + 1, q + sides + 2])
		# the hood, lying on his back
		var o := v.size()
		var mid: Vector3 = at.neck - front * wide.y * 0.80 - up * tall_ * 0.04
		for j in 9 if cut.hood else 0:
			var b := PI * j / 8.0
			for i in 15:
				var a := TAU * i / 14.0
				var d := left * sin(b) * cos(a) + up * cos(b) + front * sin(b) * sin(a)
				v.append(mid + left * d.dot(left) * wide.x * 0.86 + up * d.dot(up) * tall_ * 0.17 + front * d.dot(front) * wide.y * 0.55 - front * (1.0 - d.dot(up)) * wide.y * 0.10)
				n.append(d)
				uv.append(DARK)
				bo.append_array([number.get("Spine", 0), 0, 0, 0])
				we.append_array([1.0, 0.0, 0.0, 0.0])
		for j in 8 if cut.hood else 0:
			for i in 14:
				var q := o + j * 15 + i
				idx.append_array([q, q + 1, q + 15, q + 1, q + 16, q + 15])
		var mesh_ := []
		mesh_.resize(Mesh.ARRAY_MAX)
		mesh_[Mesh.ARRAY_VERTEX] = v
		mesh_[Mesh.ARRAY_NORMAL] = n
		mesh_[Mesh.ARRAY_TEX_UV] = uv
		mesh_[Mesh.ARRAY_BONES] = bo
		mesh_[Mesh.ARRAY_WEIGHTS] = we
		mesh_[Mesh.ARRAY_INDEX] = idx
		# whichever way round the model's axes make it: the faces look where their corners do
		if (v[idx[1]] - v[idx[0]]).cross(v[idx[2]] - v[idx[0]]).dot(n[idx[0]]) > 0.0:
			for i in range(0, idx.size(), 3):
				var keep := idx[i + 1]
				idx[i + 1] = idx[i + 2]
				idx[i + 2] = keep
			mesh_[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_)
		k[kept] = m
	var mi := MeshInstance3D.new()
	mi.mesh = k[kept]
	mi.skin = body.skin
	mi.transform = body.transform
	body.get_parent().add_child(mi)
	mi.skeleton = mi.get_path_to(skel)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	mi.set_surface_override_material(0, _material(load("res://tex/%s.png" % cut.paint), Color.WHITE, 0.35, false, true))
	geoms.append(mi)


# ---------------------------------------------------------------- moving
func has(clip: String) -> bool:
	return legs.has_animation(clip)


func length(clip: String) -> float:
	return legs.get_animation(clip).length if legs.has_animation(clip) else 0.5


func play(clip: String, speed := 1.0, blend := 0.12, from := -1.0) -> void:
	if not legs.has_animation(clip):
		return
	current = clip
	if from >= 0.0:
		legs.stop(true)
	legs.play(clip, blend, speed)
	if from >= 0.0:
		legs.seek(from, false)


## Standing, walking or running at so many m/s.
func loco(speed: float, blend := 0.16) -> void:
	var about: Dictionary = KINDS.get(kind, {})
	var s := tall / float(about.get("h", 1.2))
	if speed < 0.3:
		if current != idle_clip:
			play(idle_clip, 1.0, blend)
		return
	var walk: float = float(about.get("walk", 0.6)) * s
	var run: float = float(about.get("run", 1.9)) * s
	if speed < walk * 2.2 and legs.has_animation(walk_clip):
		var by := clampf(speed / walk, 0.6, 1.9)
		if current != walk_clip:
			play(walk_clip, by, blend)
		legs.speed_scale = 1.0
		legs.play(walk_clip, blend, by)
		return
	var clip := run_clip
	if speed > run * 3.0 and legs.has_animation(run_clip + "_sprint"):
		clip = run_clip + "_sprint"
	var by := clampf(speed / run, 0.7, 2.1)
	if clip.ends_with("_sprint"):
		by = clampf(speed / (run * 2.7), 1.0, 2.0)
	if current != clip:
		current = clip
	legs.play(clip, blend, by)


func tick(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		every("flash", _flash)
	_owed += delta
	_wait += 1
	if _wait < skip:
		return
	_wait = 0
	legs.advance(_owed)
	_owed = 0.0
	model.rotation = Vector3(-lean.x, PI, lean.y)


## Points an arm: the upper arm and the forearm each along a direction in his own space (right, up, back), by `w`.
func reach(side: String, upper: Vector3, fore: Vector3, w := 1.0) -> void:
	if w < 0.01:
		return
	for step: Array in [[side + "Arm", side + "ForeArm", upper], [side + "ForeArm", side + "Hand", fore]]:
		point(step[0], step[1], step[2], w)


func point(bone: String, to: String, way: Vector3, w: float) -> void:
	var b := skel.find_bone(bone)
	var g := skel.get_bone_global_pose(b)
	var now := (skel.get_bone_global_pose(skel.find_bone(to)).origin - g.origin).normalized()
	var want: Vector3 = (skel.global_basis.inverse() * (global_basis * way)).normalized()
	if now.dot(want) < -0.98:
		want = (want + Vector3(0.1, 0.13, 0.07)).normalized()
	var turn := Quaternion(now, now.slerp(want, minf(w, 1.0)).normalized())
	_set_global(b, Basis(turn) * g.basis.orthonormalized())


## Turns a bone, over what the clip does: `by` in his own space.
func twist(bone: String, by: Quaternion) -> void:
	var b := skel.find_bone(bone)
	var to := (skel.global_basis.orthonormalized().inverse() * global_basis.orthonormalized()).get_rotation_quaternion()
	_set_global(b, Basis(to * by * to.inverse()) * skel.get_bone_global_pose(b).basis.orthonormalized())


func _set_global(b: int, basis_: Basis) -> void:
	var up := skel.get_bone_parent(b)
	var pg := skel.get_bone_global_pose(up).basis.orthonormalized() if up >= 0 else Basis.IDENTITY
	skel.set_bone_pose_rotation(b, (pg.inverse() * basis_.orthonormalized()).get_rotation_quaternion())


## Where a hand is and how it is turned, for what it holds (the transform a prop on the bone would have).
func hand(bone: String, offset: Vector3, turn: Vector3) -> Transform3D:
	var g := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))
	var k := tall / float(KINDS[kind].h)
	var b := g.basis.orthonormalized()
	return Transform3D(b * Basis.from_euler(turn * PI / 180.0), g.origin + b * offset * k)


func at(bone: String) -> Vector3:
	var b := skel.find_bone(bone)
	return skel.global_transform * skel.get_bone_global_pose(b).origin if b >= 0 else global_position + Vector3(0, tall * 0.6, 0)


# ---------------------------------------------------------------- looks
func every(param: String, v: Variant) -> void:
	for g in geoms:
		g.set_instance_shader_parameter(param, v)


func flash(v := 1.0) -> void:
	_flash = v
	every("flash", v)


func glow(c: Color, v: float) -> void:
	every("glow", Color(c, v))

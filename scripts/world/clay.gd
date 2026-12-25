class_name Clay
extends RefCounted
## Shapes made in code: turned, bent and blown, coloured by their corners. Alpha 0 in a colour means it shines by itself.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var idx := PackedInt32Array()
var place := Transform3D.IDENTITY  ## where the next shapes go: many things in one mesh


func point(p: Vector3, normal: Vector3, col: Color, u := Vector2.ZERO, u2 := Vector2.ZERO) -> int:
	v.append(place * p)
	n.append((place.basis * normal).normalized())
	c.append(col)
	uv.append(u)
	uv2.append(u2)
	return v.size() - 1


func quad(a: int, b: int, d: int, e: int) -> void:
	idx.append_array([a, b, d, b, e, d])


## Turned on a wheel round +Y: [radius, height, colour] from bottom to top.
func lathe(profile: Array, sides := 16, at := Transform3D.IDENTITY) -> Clay:
	var o := v.size()
	for j in profile.size():
		var a: Array = profile[maxi(j - 1, 0)]
		var b: Array = profile[mini(j + 1, profile.size() - 1)]
		var slope := Vector2(b[1] - a[1], a[0] - b[0]).normalized()
		for k in sides + 1:
			var t := TAU * k / sides
			var out := Vector3(cos(t), 0, sin(t))
			point(at * (out * float(profile[j][0]) + Vector3(0, profile[j][1], 0)), (at.basis * (out * slope.x + Vector3(0, slope.y, 0))).normalized(), profile[j][2])
	for j in profile.size() - 1:
		for k in sides:
			var p := o + j * (sides + 1) + k
			quad(p, p + sides + 1, p + 1, p + sides + 2)
	return self


## A bent rod through these points; the thickness and the colour change along it.
func tube(path: Array, thick: Array, col: Color, col2: Color, sides := 7) -> Clay:
	var o := v.size()
	var side := Vector3.ZERO
	for j in path.size():
		var ahead: Vector3 = ((path[mini(j + 1, path.size() - 1)] as Vector3) - (path[maxi(j - 1, 0)] as Vector3)).normalized()
		if side == Vector3.ZERO:
			side = ahead.cross(Vector3(0.3, 0.1, 1)).normalized()
		side = (side - ahead * side.dot(ahead)).normalized()
		var other := ahead.cross(side)
		var r: float = thick[mini(j, thick.size() - 1)]
		for k in sides + 1:
			var t := TAU * k / sides
			var out := side * cos(t) + other * sin(t)
			point(path[j] + out * r, out, col.lerp(col2, float(j) / maxf(path.size() - 1, 1)))
	for j in path.size() - 1:
		for k in sides:
			var p := o + j * (sides + 1) + k
			quad(p, p + 1, p + sides + 1, p + sides + 2)
	return self


func ball(at: Vector3, r: Vector3, col: Color, low := Color(0, 0, 0, -1), around := 12, up := 8) -> Clay:
	var o := v.size()
	for j in up + 1:
		var b := PI * j / up
		for k in around + 1:
			var a := TAU * k / around
			var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			point(at + d * r, (d / r).normalized(), col if low.a < 0.0 else low.lerp(col, smoothstep(-0.7, 0.4, d.y)))
	for j in up:
		for k in around:
			var p := o + j * (around + 1) + k
			quad(p, p + 1, p + around + 1, p + around + 2)
	return self


func box(at: Transform3D, size: Vector3, col: Color, low := Color(0, 0, 0, -1)) -> Clay:
	for axis in 3:
		for s: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = s
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = 1.0
			var b := Vector3.ZERO
			b[(axis + 2) % 3] = 1.0
			var i := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var p := (out + a * q.x + b * q.y) * 0.5
				i.append(point(at * (p * size), (at.basis * out).normalized(), col if low.a < 0.0 or p.y > 0.0 else low))
			quad(i[0], i[1], i[2], i[3])
	return self


## Every face looks where its corners do: what is drawn with an ink line round it needs that.
func outward() -> Clay:
	for i in range(0, idx.size(), 3):
		if (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).dot(n[idx[i]] + n[idx[i + 1]] + n[idx[i + 2]]) > 0.0:
			var keep := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = keep
	return self


func mesh(mat: Material = null) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat:
		m.surface_set_material(0, mat)
	return m


## The same thing is only made once: `make` builds it the first time, later it comes from here.
static var _kept := {}


static func kept(key: String, make: Callable) -> ArrayMesh:
	if not _kept.has(key):
		_kept[key] = make.call()
	return _kept[key]


static func prop_mat(thins := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/prop.gdshader")
	m.set_shader_parameter("thins", 1.0 if thins else 0.0)
	return m

extends RefCounted

## Compact indexed geometry for the city's static scenery. Keep a material
## per surface, not a node per pane of glass, stair or stripe in the street.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var frame := Transform3D.IDENTITY
var shade := 1.0

func set_frame(p := Vector3.ZERO, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), p)

func reset() -> void:
	frame = Transform3D.IDENTITY

func transform(p: Vector3) -> Vector3:
	return frame * p

func _vertex(p: Vector3, n: Vector3, color: Color) -> void:
	vertices.append(frame * p)
	normals.append(frame.basis * n)
	colors.append(color)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, color: Color, reverse: bool) -> void:
	var j := vertices.size()
	_vertex(a, n, color)
	_vertex(b, n, color)
	_vertex(c, n, color)
	_vertex(d, n, color)
	if reverse:
		indices.append_array(PackedInt32Array([j, j + 2, j + 1, j, j + 3, j + 2]))
	else:
		indices.append_array(PackedInt32Array([j, j + 1, j + 2, j, j + 2, j + 3]))

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, n := Vector3.ZERO) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var face := normal if n == Vector3.ZERO else n
	_face(a, b, c, d, face, color, normal.dot(face) >= 0.0)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, n := Vector3.ZERO) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var face := normal if n == Vector3.ZERO else n
	var j := vertices.size()
	_vertex(a, face, color)
	_vertex(b, face, color)
	_vertex(c, face, color)
	if normal.dot(face) >= 0:
		indices.append_array(PackedInt32Array([j, j + 2, j + 1]))
	else:
		indices.append_array(PackedInt32Array([j, j + 1, j + 2]))

func paint(pos: Vector3, sx: float, sz: float, color: Color) -> void:
	var a := Vector3(sx * 0.5, 0, 0)
	var b := Vector3(0, 0, sz * 0.5)
	_face(pos - a - b, pos - a + b, pos + a + b, pos + a - b, Vector3.UP, color, true)

# Flat front facing the viewer on +Z.
func panel(pos: Vector3, sx: float, sy: float, color: Color) -> void:
	var a := Vector3(sx * 0.5, 0, 0)
	var b := Vector3(0, sy * 0.5, 0)
	_face(pos - a - b, pos + a - b, pos + a + b, pos - a + b, Vector3.BACK, color, true)

func box(pos: Vector3, size: Vector3, color: Color, bottom := false) -> void:
	var lo := pos - size * 0.5
	var hi := pos + size * 0.5
	var a := Vector3(lo.x,lo.y,lo.z)
	var b := Vector3(hi.x,lo.y,lo.z)
	var c := Vector3(hi.x,lo.y,hi.z)
	var d := Vector3(lo.x,lo.y,hi.z)
	var e := Vector3(lo.x,hi.y,lo.z)
	var f := Vector3(hi.x,hi.y,lo.z)
	var g := Vector3(hi.x,hi.y,hi.z)
	var h := Vector3(lo.x,hi.y,hi.z)
	_face(a,e,f,b,Vector3.FORWARD,color,true)
	_face(b,f,g,c,Vector3.RIGHT,color,true)
	_face(c,g,h,d,Vector3.BACK,color,true)
	_face(d,h,e,a,Vector3.LEFT,color,true)
	_face(e,h,g,f,Vector3.UP,color,true)
	if bottom:
		_face(a,b,c,d,Vector3.DOWN,color.darkened(0.1),true)

func beam(a: Vector3, b: Vector3, w: float, d: float, color: Color) -> void:
	var stored := frame
	var f := (b - a).normalized()
	var basis := Basis.looking_at(f, Vector3.BACK if absf(f.y) > 0.96 else Vector3.UP)
	frame = stored * Transform3D(basis, (a + b) * 0.5)
	box(Vector3.ZERO, Vector3(w, d, a.distance_to(b)), color, true)
	frame = stored

func tube(a: Vector3, b: Vector3, r1: float, r2: float, color: Color, sides := 7, caps := true, dual := Color.TRANSPARENT) -> void:
	var axis := (b - a).normalized()
	var u := axis.cross(Vector3.BACK if absf(axis.y) > 0.94 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var prev := u
	for i in sides:
		var angle := (i + 1) * TAU / sides
		var point := u * cos(angle) + v * sin(angle)
		var a1 := a + prev * r1
		var a2 := a + point * r1
		var b1 := b + prev * r2
		var b2 := b + point * r2
		var tint := dual if dual.a > 0.0 and i % 2 == 0 else color
		if r2 > 0.01:
			quad(a1, a2, b2, b1, tint)
			if caps:
				tri(b, b1, b2, tint, axis)
		else:
			tri(a1, a2, b, tint)
		if caps and r1 > 0.01:
			tri(a, a2, a1, tint.darkened(0.06), -axis)
		prev = point

func ellipsoid(p: Vector3, radii: Vector3, color: Color, sides := 7, rows := 4) -> void:
	var va := PI / 2.0
	for j in rows:
		var vb := PI * (0.5 - float(j + 1) / rows)
		var ca := cos(va)
		var cb := cos(vb)
		var ya := sin(va)
		var yb := sin(vb)
		for i in sides:
			var aa := TAU * float(i) / sides
			var ab := TAU * float(i + 1) / sides
			var a := Vector3(cos(aa) * ca, ya, sin(aa) * ca) * radii
			var b := Vector3(cos(ab) * ca, ya, sin(ab) * ca) * radii
			var c := Vector3(cos(ab) * cb, yb, sin(ab) * cb) * radii
			var d := Vector3(cos(aa) * cb, yb, sin(aa) * cb) * radii
			var n := (a + b + c + d).normalized()
			if j == 0:
				tri(p + a, p + c, p + d, color, n)
			elif j == rows - 1:
				tri(p + a, p + b, p + d, color, n)
			else:
				quad(p + a, p + b, p + c, p + d, color, n)
		va = vb

func mat(unlit: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.94
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if unlit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func bake(owner: Node3D, label: String, unlit := false, shadow := true, max_distance := 0.0) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat(unlit))
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if max_distance > 0.0:
		node.visibility_range_end = max_distance
		node.visibility_range_end_margin = 8.0
	owner.add_child(node)
	return node

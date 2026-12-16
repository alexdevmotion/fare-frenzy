extends RefCounted
## Small, flat-shaded mesh builder. Each batch becomes one GPU surface.
## Every face takes a hint for the outside so mirrored parts wind correctly.
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var shades := PackedColorArray()
var indices := PackedInt32Array()


func panel(points: PackedVector3Array, color: Color, outward: Vector3, top: Color = Color.TRANSPARENT) -> void:
	var start := positions.size()
	var n := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	if n.is_zero_approx():
		return
	var flip := n.dot(outward) > 0.0
	if not flip:
		n = -n
	for i in points.size():
		positions.append(points[i])
		normals.append(n)
		shades.append(color if i < 2 or top.a == 0 else top)
	for i in range(1, points.size() - 1):
		indices.append(start)
		indices.append(start + i + int(flip))
		indices.append(start + i + int(not flip))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, normal: Vector3, edge: Color = Color.TRANSPARENT) -> void:
	panel(PackedVector3Array([a, b, c, d]), color, normal, edge)


func block(center: Vector3, size: Vector3, color: Color, rotation: Basis = Basis.IDENTITY) -> void:
	var x := rotation.x * size.x * 0.5
	var y := rotation.y * size.y * 0.5
	var z := rotation.z * size.z * 0.5
	for s: float in [-1, 1]:
		var p := center + z * s
		quad(p-x-y, p+x-y, p+x+y, p-x+y, color, z*s)
		p = center + x * s
		quad(p-z-y, p+z-y, p+z+y, p-z+y, color, x*s)
		p = center + y * s
		quad(p-x-z, p+x-z, p+x+z, p-x+z, color, y*s)


func tapered(base: Vector3, tip: Vector3, lower: Vector2, upper: Vector2, color: Color) -> void:
	var a := Vector3.RIGHT * lower.x * 0.5
	var b := Vector3.BACK * lower.y * 0.5
	var c := Vector3.RIGHT * upper.x * 0.5
	var d := Vector3.BACK * upper.y * 0.5
	quad(base-a-b, base+a-b, base+a+b, base-a+b, color, Vector3.DOWN)
	quad(tip-c-d, tip+c-d, tip+c+d, tip-c+d, color, Vector3.UP)
	for s: float in [-1, 1]:
		quad(base-a+s*b, base+a+s*b, tip+c+s*d, tip-c+s*d, color, b*s)
		quad(base-b+s*a, base+b+s*a, tip+d+s*c, tip-d+s*c, color, a*s)


func rod(start: Vector3, finish: Vector3, radius: float, color: Color, sides := 8, end_radius := -1.0, caps := true) -> void:
	var n := (finish-start).normalized()
	var u := n.cross(Vector3.UP if absf(n.y) < 0.98 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var end_r := radius if end_radius < 0 else end_radius
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in sides:
		var t := TAU * float(i) / sides
		var p := u * cos(t) + v * sin(t)
		a.append(start + radius * p)
		b.append(finish + end_r * p)
	for i in sides:
		var j := (i+1) % sides
		quad(a[i], a[j], b[j], b[i], color, (a[i]+a[j])*0.5-start)
	if caps:
		panel(a, color, -n)
		panel(b, color, n)


func egg(p: Vector3, radii: Vector3, color: Color, longitude := 10, latitude := 6, rot: Basis = Basis.IDENTITY) -> void:
	var row := PackedVector3Array()
	for j in latitude + 1:
		var t := PI * (float(j) / latitude - 0.5)
		var prev := row
		row = PackedVector3Array()
		for i in longitude:
			var a := TAU * float(i) / longitude
			var dir := Vector3(cos(t) * sin(a), sin(t), cos(t) * cos(a))
			row.append(p + rot * (dir * radii))
		if j == 0:
			continue
		for i in longitude:
			var k := (i + 1) % longitude
			var out := (row[i] + prev[k]) * 0.5 - p
			if j == 1:
				panel([prev[i], row[i], row[k]], color, out)
			elif j == latitude:
				panel([prev[i], prev[k], row[k]], color, out)
			else:
				quad(prev[i], prev[k], row[k], row[i], color, out)


func mesh(unlit := false, roughness := 0.78) -> ArrayMesh:
	var result := ArrayMesh.new()
	if positions.is_empty():
		return result
	var attributes := []
	attributes.resize(Mesh.ARRAY_MAX)
	attributes[Mesh.ARRAY_VERTEX] = positions
	attributes[Mesh.ARRAY_NORMAL] = normals
	attributes[Mesh.ARRAY_COLOR] = shades
	attributes[Mesh.ARRAY_INDEX] = indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, attributes)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = roughness
	mat.metallic_specular = 0.28
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.surface_set_material(0, mat)
	return result


func attach(parent: Node3D, label: String, unlit := false, roughness := 0.78) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh(unlit, roughness)
	if unlit:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

extends RefCounted

## A contact patch darkens only the ground, leaving the directional shadow
## free to drift sideways when the car has left a ramp.
static var _material: ShaderMaterial

static func attach(body: Node3D, size: Vector2, height: float) -> MeshInstance3D:
	if _material == null:
		_material = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment(){
	vec2 v = abs(UV*2.-1.);
	float d = pow(v.x,3.)+pow(v.y,3.);
	ALBEDO = vec3(.022, .021, .088);
	ALPHA = .58*(1.-smoothstep(.115,.87,d));
}
"""
		_material.shader = shader
	var raw := PlaneMesh.new()
	raw.size = size
	raw.material = _material
	var patch := MeshInstance3D.new()
	patch.name = "ContactPatch"
	patch.mesh = raw
	patch.position.y = height
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(patch)
	return patch

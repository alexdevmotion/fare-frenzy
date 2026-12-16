extends Node3D
## Crisp sunny light at the coast, cooler shade, a soft layer of sea mist.
var sun := DirectionalLight3D.new()
var world := WorldEnvironment.new()
var env := Environment.new()
var sky_mat := ShaderMaterial.new()

func _ready() -> void:
	var sky := Sky.new()
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform vec3 horizon : source_color = vec3(1.,.945,.84);
uniform vec3 sea_sky : source_color = vec3(.17,.763,.985);
uniform vec3 zenith : source_color = vec3(.097,.307,.727);
uniform float evening = 0.0;
void sky(){
	vec3 dir = normalize(EYEDIR);
	float h = max(0.,dir.y);
	vec3 col = mix(horizon, sea_sky, smoothstep(-.062,.195,h));
	col = mix(col,zenith,smoothstep(.11,.72,h));
	vec3 sun_dir = normalize(vec3(-.486, .410 - evening*.22, .808));
	float s = max(dot(dir, sun_dir),0.);
	col += vec3(.37,.23,.095)*pow(s,14.) + vec3(.43,.285,.15)*pow(s,190.);
	float r = distance(dir,sun_dir);
	col = mix(col, vec3(1.,.99,.86), 1.-smoothstep(.059,.061,r));
	col += vec3(.09,.052,.025)*(1.-smoothstep(.09,.091,r));
	if(dir.y < .0) col = mix(col,sea_sky,smoothstep(.0,.13,-dir.y));
	COLOR = col;
}
"""
	sky_mat.shader = shader
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cedeff")
	env.ambient_light_energy = 0.535
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("#83c0f9")
	env.fog_light_energy = 1.0
	env.fog_density = 0.00132
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.17
	world.environment = env
	world.name = "CoastalSky"
	add_child(world)
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("#fff1d2")
	sun.light_energy = 0.935
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.055
	sun.shadow_normal_bias = 1.15
	add_child(sun)

func sunset(strength: float) -> void:
	var k := clampf(strength, 0, 1)
	sky_mat.set_shader_parameter("evening", k)
	sky_mat.set_shader_parameter("horizon", Color("#fff1d6").lerp(Color("#ffd28d"), k))
	sky_mat.set_shader_parameter("sea_sky", Color("#2bc3fb").lerp(Color("#f58081"), k))
	sky_mat.set_shader_parameter("zenith", Color("#194eb9").lerp(Color("#4b46a2"), k))
	env.ambient_light_color = Color("#cedeff").lerp(Color("#bac3ff"), k)
	env.fog_light_color = Color("#83c0f9").lerp(Color("#ffb9b1"), k)
	sun.light_color = Color("#fff1d2").lerp(Color("#ffbe88"), k)
	sun.rotation_degrees.x = -49.0 + k * 26.0

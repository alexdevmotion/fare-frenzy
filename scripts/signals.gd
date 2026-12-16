extends Node3D
## Signal lamps and NPCs share the same simulation clock, including pauses.
const Batch = preload("res://scripts/batch.gd")
const S = preload("res://scripts/streets.gd")
const BODY := Color("#272846")
const MAST := Color("#53617f")
const GOLD := Color("#ffb832")
const LENSES := [Color.RED, Color.GREEN, Color.BLUE]
const RED:=0
const AMBER:=1
const GREEN:=2
var materials:Array[ShaderMaterial]=[]

static func phase(clock:float,across:bool)->int:
	var t:=fposmod(clock,13.3)
	if not across: t-=6.65
	if t<0.0 or t>5.85: return RED
	return AMBER if t>4.42 else GREEN

func build() -> void:
	var poles:=Batch.new()
	var lights:=[Batch.new(),Batch.new()]
	for x in range(-2,3):
		for z in range(-2,3):
			if (x+z)%2==1 or (x+z)%2==-1: continue
			var center:=Vector3(x*S.BLOCK,0,z*S.BLOCK)
			for i in 4:
				poles.set_frame(center,i*PI*.5)
				var lamps:Batch=lights[i%2]
				lamps.set_frame(center,i*PI*.5)
				_mast(poles,lamps)
	poles.bake(self,"SignalPosts")
	# Each axis is one batch of three-lens heads. One-hot vertex colours
	# select the lens. Per-axis uniforms switch the bulbs in two draw calls.
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded;
uniform int phase=0;
void fragment() {
	vec3 mask = COLOR.rgb;
	vec3 bulb = vec3(1.,.165,.22)*mask.r + vec3(1.,.68,.04)*mask.g + vec3(.08,1.,.58)*mask.b;
	float on = (phase==0) ? mask.r : (phase==1 ? mask.g : mask.b);
	ALBEDO = bulb*(.145+.855*on)+vec3(.047,.054,.096)*(1.-on);
}
"""
	for i in 2:
		var lens:MeshInstance3D=lights[i].bake(self,"SignalLamps",true,false)
		var material:=ShaderMaterial.new()
		material.shader=shader
		materials.append(material)
		lens.material_override=material
	animate(0.0)

func _mast(b:Batch,lights:Batch) -> void:
	var p:=Vector3(11.62,0,-11.62)
	b.tube(p,p+Vector3.UP*7.72,.16,.13,MAST,6,false)
	b.box(p+Vector3.UP*.69,Vector3(.51,1.38,.51),BODY)
	b.box(p+Vector3.UP*1.25,Vector3(.53,.19,.53),GOLD)
	b.beam(p+Vector3.UP*6.86,p+Vector3(-1.28,7.79,0),.21,.19,MAST)
	b.box(p+Vector3(-3.78,7.74,0),Vector3(7.84,.22,.21),MAST,true)
	b.box(p+Vector3(-6.48,7.08,0),Vector3(3.21,1.39,.42),GOLD,true)
	b.box(p+Vector3(-6.48,7.08,.12),Vector3(3.08,1.23,.46),BODY,true)
	for j in 3:
		var c:=p+Vector3(-7.42+j*.94,7.08,.36)
		lights.tube(c,c+Vector3.BACK*.06,.378,.378,LENSES[j],10,true)
		b.box(c+Vector3(0,.44,.13),Vector3(.82,.086,.37),BODY,true)

func animate(traffic_clock:float) -> void:
	for i in 2:
		materials[i].set_shader_parameter("phase",phase(traffic_clock,i==1))

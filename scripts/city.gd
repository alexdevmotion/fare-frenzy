extends Node3D
const Batch = preload("res://scripts/batch.gd")
const Streets = preload("res://scripts/streets.gd")
const Districts = preload("res://scripts/districts.gd")
const Wheel = preload("res://art/wheel.gd")
const Road = preload("res://scripts/tarmac.gdshader")
const INK := Color("#272846")
const MILK := Color("#ffefd4")
const CHERRY := Color("#ff475d")
const BEE := Color("#ffbf34")
const MINT := Color("#29dbc7")

var blocks := Districts.new()
var solids := StaticBody3D.new()
var rng := RandomNumberGenerator.new()
var signals := preload("res://scripts/signals.gd").new()
var harbor := preload("res://scripts/promenade.gd").new()

func build() -> void:
	rng.seed = 48501
	solids.name = "StreetCollisions"
	add_child(solids)
	blocks.initialize(self, solids)
	_ground()
	for x in range(-3,3):
		for z in range(-3,3):
			blocks.spawn_block(Vector2i(x,z))
	_perimeter()
	_jumps()
	_horizon()
	add_child(harbor)
	harbor.build(blocks)
	add_child(signals)
	signals.build()

func _ground() -> void:
	var road := PlaneMesh.new()
	road.size = Vector2(532,532)
	var material := ShaderMaterial.new()
	material.shader = Road
	road.material = material
	var surface := MeshInstance3D.new()
	surface.mesh = road
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.name = "Roads"
	add_child(surface)
	var ocean := PlaneMesh.new()
	ocean.size = Vector2.ONE * 2500
	var water := ShaderMaterial.new()
	var waves := Shader.new()
	waves.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 deep : source_color = vec3(.02,.59,.79);
uniform vec3 shallow : source_color = vec3(.1,.845,.82);
uniform vec3 foam : source_color = vec3(.78,1.,.92);
void fragment(){
	vec2 p=(UV-vec2(.5))*2500.;
	float d = max(abs(p.x),abs(p.y));
	float h = sin(p.y*1.83 + TIME + p.x*.15)*.71 + sin(p.x*.62+TIME*.49)*.61 + sin(p.y*.35+p.x*.18-TIME*1.1)*.52;
	vec3 col = mix(shallow,deep,smoothstep(296.,435.,d+h*1.6));
	col += vec3(.018,.04,.055)*step(.76,h);
	ALBEDO = mix(col,foam,smoothstep(1.59,1.72,h)*.81);
}
"""
	water.shader = waves
	ocean.material = water
	var sea := MeshInstance3D.new()
	sea.mesh = ocean
	sea.position.y = -2.35
	sea.name = "Ocean"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func _perimeter() -> void:
	var b := Batch.new()
	var signs := Batch.new()
	for i in 4:
		var rot := i * PI / 2.0
		var p := (Vector3.BACK * Streets.LIMIT).rotated(Vector3.UP, rot)
		b.set_frame(p,rot)
		signs.set_frame(p,rot)
		var size := Vector3(535,28,2) if i%2 == 0 else Vector3(2,28,535)
		blocks.obstacle(p*1.004 + Vector3.UP*10.0, size)
		b.box(Vector3(0,-1.23,1.5),Vector3(534,2.77,9),Color("#efd6bc"))
		b.box(Vector3(0,0.44,0),Vector3(531,.8,.82),Color("#f8dac1"))
		b.box(Vector3(0,.851,0),Vector3(531,.12,.91),MINT)
		b.box(Vector3(0,-1.72,14),Vector3(570,2.1,26),Color("#ffce88"))
		b.box(Vector3(0,-2.16,18.3),Vector3(580,1.24,29.3),Color("#ffe0a2"))
		for j in 17:
			var x := -253.0 + j*31.4
			blocks._palm(b,Vector3(x+rng.randf_range(-4,4),.12,3.8),rng.randf_range(6.4,14.6))
			if j%4==1:
				blocks._palm(b,Vector3(x+6.6,-.65,14.5),rng.randf_range(6.1,10.4))
			if i != 2 or j%3 != 0:
				_umbrella(b,Vector3(x + rng.randf_range(0,14),-.65,17 + rng.randf_range(-4,7)),j%4)
				if j%3==2:
					for k in 3:
						_umbrella(b,Vector3(x - k*5.2,-.65,21.34),(j+k)%4)
			for k in 5:
				signs.box(Vector3(x-9.0+k*5.0,.62,-.43),Vector3(2.26,.39,.08),CHERRY)
		for j in 7:
			var u := -252.0 + j*84.0
			for dx in [-4.6,4.6]:
				signs.box(Vector3(u+dx,1.77,.31),Vector3(.17,2.8,.17),INK)
			signs.box(Vector3(u,2.9,.27),Vector3(11.9,1.65,.21),INK,true)
			for k in 8:
				var x := u - 5.27 + k*1.52
				var sign := -1.0 if k < 4 else 1.0
				signs.beam(Vector3(x-.38*sign,2.23,.12),Vector3(x+.25*sign,2.89,.12),.22,.45,BEE)
				signs.beam(Vector3(x+.25*sign,2.91,.12),Vector3(x-.38*sign,3.55,.12),.22,.45,BEE)
	b.bake(self,"Boardwalk")
	signs.bake(self,"CoastalTrafficSigns")
	var wheel := Wheel.new()
	wheel.name = "BigWheel"
	wheel.position = Vector3(-289,-.6,64)
	wheel.rotation.y = -0.57
	add_child(wheel)

func _umbrella(b,p: Vector3,i:int) -> void:
	var tint := [CHERRY, BEE, MINT, Color("#6768ea")]
	b.tube(p,p+Vector3.UP*2.85,.068,.063,INK,5,false)
	b.tube(p+Vector3.UP*2.11,p+Vector3.UP*3.0,2.07,.06,tint[i],10,true,MILK)
	b.paint(p+Vector3(.6,.026,.55),2.15,1.19,tint[i])

func _jumps() -> void:
	var b := Batch.new()
	for ramp in Streets.RAMPS:
		var base: Vector2 = ramp[0]
		var dir: Vector2 = ramp[1]
		var r := Vector3(-dir.y,0,dir.x)
		var f := Vector3(dir.x,0,dir.y)
		var origin := Vector3(base.x,0.17,base.y)
		var span: Vector3 = r * ramp[3] * 0.5
		var tip: Vector3 = origin + f*ramp[2] + Vector3.UP*ramp[4]
		var bed := tip-origin
		var normal := r.cross(bed).normalized()
		b.quad(origin-span,origin+span,tip+span,tip-span,INK,normal)
		b.quad(origin-span+normal*.026,origin+span+normal*.026,tip+span+normal*.026,tip-span+normal*.026,Color("#753958"),normal)
		for sign in [-1,1]:
			var edge: Vector3 = span*sign
			b.beam(origin+edge,tip+edge,.27,.25,CHERRY)
			for k in 3:
				var join := 0.24+k*.37
				var at := origin+bed*join+edge
				b.box(Vector3(at.x,at.y*.49,at.z),Vector3(.34,at.y,.32),INK)
			for j in 7:
				var a: Vector3 = origin + edge + bed*(.02+j*.143) + normal*.084
				var w: Vector3 = r * -.31 * sign
				b.quad(a,a+w,a+w+bed*.078,a+bed*.078,BEE,normal)
		for k in 4:
			var a := origin + bed*(.04+k*.232) + normal*.075
			var c := BEE if k%2 == 0 else MILK
			for sign in [-1,1]:
				var direction: Vector3 = span*sign*.7
				b.quad(a+direction,a+bed*.092,a+bed*.164,a+direction+bed*.072,c,normal)
	b.bake(self,"LaunchPads")

func _horizon() -> void:
	var far := Batch.new()
	for i in 46:
		var a := i*TAU/46.0
		var pos := Vector3(cos(a),0,sin(a)) * rng.randf_range(510,760)
		if pos.z < -260.0 or pos.x > 320:
			var height := rng.randf_range(34,151)
			var w := rng.randf_range(23,67)
			var tint := Color("#6a91bb").lerp(Color("#b896b4"),rng.randf())
			far.box(pos+Vector3(0,height*.5,0),Vector3(w,height,w),tint)
			far.box(pos+Vector3(0,height,0),Vector3(w*.67,height*.23,w*.67),tint.lightened(.08))
		elif i%2 == 0:
			far.ellipsoid(pos-Vector3.UP*5,Vector3(90,rng.randf_range(15,55),86),Color("#57968c"),9,4)
		# Distinct broad, flat-bottomed clouds.
		var cloud := Vector3(cos(a+.25),0,sin(a+.25))*rng.randf_range(590,820)
		cloud.y = rng.randf_range(73,202)
		var width := rng.randf_range(29.0,91.0)
		for n in 3:
			var offset := Vector3(n-1,0,0).rotated(Vector3.UP,-a)*width*.61
			far.ellipsoid(cloud+offset,Vector3(width*.65,width*(.44 if n==1 else .27),width*.65),Color("#fff6e2"),8,4)
	far.bake(self,"Distance",true,false)

func animate(dt:float,traffic_clock:=0.0) -> void:
	harbor.animate(dt)
	signals.animate(traffic_clock)

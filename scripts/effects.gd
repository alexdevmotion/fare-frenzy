extends Node3D
## Short-lived world-space contact marks, wheel smoke, speed ribbons and
## confetti. One transparent mesh for trails and one instanced particle pool.
const CAP := 104
const PALETTE := [Color("#ffc21c"),Color("#ff4968"),Color("#32fdd4"),Color("#feeeda")]
var marks: Array[Dictionary] = []
var dots: Array[Dictionary] = []
var trails := ImmediateMesh.new()
var ink := StandardMaterial3D.new()
var particles := MultiMesh.new()
var tint := StandardMaterial3D.new()
var old := Vector3.ZERO
var last_yaw := 0.0
var rng := RandomNumberGenerator.new()
var timer := 0.0
var frequency := 0.0

func _ready() -> void:
	rng.seed = 1986
	var m := MeshInstance3D.new()
	m.name = "Tracks"
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true
	m.mesh = trails
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var cube := BoxMesh.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.vertex_color_use_as_albedo = true
	tint.vertex_color_is_srgb = true
	cube.material = tint
	particles.transform_format = MultiMesh.TRANSFORM_3D
	particles.use_colors = true
	particles.mesh = cube
	particles.instance_count = CAP
	particles.visible_instance_count = 0
	var sparks := MultiMeshInstance3D.new()
	sparks.name = "Specks"
	sparks.multimesh = particles
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)

func clear() -> void:
	marks.clear()
	dots.clear()
	particles.visible_instance_count = 0
	trails.clear_surfaces()
	old = Vector3.ZERO

func _spawn(p:Vector3,v:Vector3,c:Color,kind:int,duration:float) -> void:
	if dots.size() >= CAP:
		return
	dots.append({"p":p,"v":v,"color":c,"kind":kind,"age":0.0,"duration":duration,"angle":rng.randf_range(-PI,PI)})

func burst(kind:String, cab, calm:bool) -> void:
	if calm: return
	var loc: Vector3 = cab.position
	var right := Vector3(cos(cab.heading),0,sin(cab.heading))
	var forward := Vector3(right.z,0,-right.x)
	if kind == "crash":
		for i in 16:
			var p := loc + forward*2 + Vector3.UP*.44 + right*rng.randf_range(-1,1)
			var v := Vector3(rng.randf_range(-7,7),rng.randf_range(1,6),rng.randf_range(-7,7))
			_spawn(p,v,PALETTE[i%2],1,rng.randf_range(.27,.53))
	elif kind == "dropoff":
		for i in 60:
			var sign := -1.0 if i%2 else 1.0
			var p := loc + right*4.52*sign + Vector3.UP*.1 + forward*rng.randf_range(-2.6,2.4)
			var v := right*rng.randf_range(-3.5,2.8)+Vector3.UP*rng.randf_range(6,15)
			_spawn(p,v,PALETTE[i%4],2,rng.randf_range(.95,1.7))
	elif kind == "land":
		for j in 17:
			var p := loc + right * rng.randf_range(-1.6,1.6) + forward*rng.randf_range(-2.4,1.7)
			_spawn(p,Vector3.UP*rng.randf_range(.4,2.05)+right*rng.randf_range(-4,4),Color("#ffeacc71"),0,rng.randf_range(.32,.54))

func _track(a:Vector3,b:Vector3,across:Vector3,color:Color,duration:float) -> void:
	marks.append({"a":a,"b":b,"width":across,"color":color,"end":timer+duration,"life":duration})
	if marks.size()>160:
		marks.pop_front()

func _emit(cab,dt:float,calm:bool) -> void:
	var loc:Vector3 = cab.position
	var yaw:float = cab.heading
	var travel := loc.distance_to(old)
	frequency -= dt
	if travel < .13: return
	if travel < 2.8:
		var wheel := Vector3(cos(yaw),0,sin(yaw))
		var prev := Vector3(cos(last_yaw),0,sin(last_yaw))
		for sign in [-1,1]:
			var rear: Vector3 = loc + Vector3(-wheel.z,0,wheel.x)*1.44 + wheel*.845*sign
			var past: Vector3 = old + Vector3(-prev.z,0,prev.x)*1.44 + prev*.845*sign
			if not cab.airborne and (cab.drifting or (cab.braking and absf(cab.speed)>16)):
				var level := Vector3.UP*.056
				_track(past+level,rear+level,wheel*.126,Color("#120e20a1"),4.7)
				if frequency <= 0.0 and not calm:
					var v: Vector3 = Vector3.UP*rng.randf_range(.7,1.6) + wheel*sign*rng.randf_range(0.65,2.2)
					_spawn(rear+Vector3.UP*.17,v,Color("#ffeff79b"),0,rng.randf_range(.37,.63))
			if cab.boosting and not calm and absf(cab.speed)>13:
				var light := Vector3.UP*.62
				_track(past+light,rear+light,Vector3.UP*.065,Color("#50fff0c4"),.19)
				_track(past+light*1.7,rear+light*1.7,Vector3.UP*.02,Color("#fff49eb5"),.165)
		if frequency<=0.0: frequency = .022
	old = loc
	last_yaw = yaw

func step(cab,dt:float,calm:bool) -> void:
	timer += dt
	_emit(cab,dt,calm)
	for i in range(dots.size()-1,-1,-1):
		var d:= dots[i]
		d.age += dt
		if d.age > d.duration:
			dots.remove_at(i)
			continue
		d.p += d.v*dt
		if d.kind != 0:
			d.v.y -= 17.0*dt
		var t:float=d.age/d.duration
		var col:Color=d.color
		col.a*=1.0-t*t
		var r := Vector3.ONE*(.16+.63*t)
		if d.kind==1:
			r = Vector3(.075,.52,.085)*(1.0-t)
		elif d.kind==2:
			r=Vector3(.13,.25,.055)
		var rot:=Basis.from_euler(Vector3(d.angle+t*3.0,t*6.28,d.angle+t*9.5))
		particles.set_instance_transform(i, Transform3D(rot.scaled_local(r),d.p))
		particles.set_instance_color(i,col)
	particles.visible_instance_count=dots.size()
	trails.clear_surfaces()
	for i in range(marks.size()-1,-1,-1):
		if marks[i].end < timer:
			marks.remove_at(i)
	if marks.is_empty(): return
	trails.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	for mark in marks:
		var col:Color=mark.color
		col.a *= clampf((mark.end-timer)/mark.life*1.3,0,1)
		trails.surface_set_color(col)
		var a:Vector3=mark.a
		var b:Vector3=mark.b
		var w:Vector3=mark.width
		for p in [a-w,a+w,b+w,a-w,b+w,b-w]: trails.surface_add_vertex(p)
	trails.surface_end()

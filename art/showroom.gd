extends SubViewport
## A small, independent photo stage. Allocate it only while the garage is open.
const Cab = preload("res://art/cab.gd")
const Forms = preload("res://art/forms.gd")
const Shade = preload("res://scripts/shades.gd")
const AQUA := Color("40f9e3")
const CORAL := Color("ff5269")
const CREAM := Color("fff7de")
var axle := Node3D.new()
var car := Cab.new()
var reflected := Cab.new()
var grab_time := 0.0
var spin := 0.0
var quiet := false
var camera := Camera3D.new()

func _ready() -> void:
	name = "PaintShop"
	size = Vector2i(1302,972)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_ALWAYS
	handle_input_locally = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("192446")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6d9fc")
	env.ambient_light_energy = .66
	camera.environment = env
	add_child(camera)
	camera.current = true
	camera.position = Vector3(0,2.29,-9.69)
	camera.fov = 27.1
	camera.look_at(Vector3(0,.855,0))
	_light(Vector3(-48,139,0),Color("fff1d2"),1.034)
	_light(Vector3(-28,-7,0),Color("ff98c1"),.61)
	_light(Vector3(-24,74,0),Color("5ae0ff"),.33)
	_stage()
	add_child(axle)
	axle.add_child(car)
	car.drive(0,-.42,false,false,0)
	Shade.attach(car,Vector2(3.43,6.21),.008)
	axle.add_child(reflected)
	reflected.scale.y = -1
	reflected.drive(0,-.42,false,false,0)
	axle.rotation.y = .64

func _light(angles:Vector3,tint:Color,energy:float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = angles
	l.light_color = tint
	l.light_energy = energy
	add_child(l)

func paint(index:int) -> void:
	car.set_livery(index)
	reflected.set_livery(index)

func drag(pixels:float) -> void:
	grab_time = 2.4
	axle.rotation.y += pixels*.009
	spin = clampf(pixels*.18,-3.6,3.6)

func _process(delta:float) -> void:
	if grab_time>0:
		grab_time -= delta
		if not quiet:
			axle.rotation.y += spin*delta
			spin *= exp(-delta*5.2)
	elif not quiet:
		axle.rotation.y += delta*.276

func _stage() -> void:
	var bay := Node3D.new()
	add_child(bay)
	var b := Forms.new()
	var walls := Forms.new()
	var dark := Color("111937")
	var mid := Color("224273")
	var teal := Color("188caa")
	for i in 64:
		var theta := TAU*i/64.0
		var phi := TAU*(i+1)/64.0
		var p := Vector3(sin(theta),0,cos(theta))*8.0
		var q := Vector3(sin(phi),0,cos(phi))*8.0
		if p.z < -2.0:
			continue
		walls.quad(p,q,q+Vector3.UP*2.52,p+Vector3.UP*2.52,dark,-p,mid)
		walls.quad(p+Vector3.UP*2.52,q+Vector3.UP*2.52,q+Vector3.UP*6.,p+Vector3.UP*6.,mid,-p,teal)
		for y:float in [.083,.36,2.58]:
			b.rod(p*.997+Vector3.UP*y,q*.997+Vector3.UP*y,.022 if y<1 else .043,AQUA if y<1 else CORAL,6)
		var rot := Basis(Vector3.UP,theta)
		if i % 4 == 2:
			walls.block(p*.991+Vector3.UP*2.4, Vector3(.247,5.22,.19),dark,rot)
			b.block(p*.975+Vector3.UP*2.41,Vector3(.082,3.26,.085),CREAM,rot)
		if i%2==0:
			walls.block(p*.986+Vector3.UP*2.284,Vector3(.086,.126,.062),mid,rot)
		for row in 2:
			if (i+row)%2==0:
				b.block(p*.986+Vector3.UP*(.79+.275*row), Vector3(.77,.274,.021),mid,rot)
	walls.attach(bay,"Bays",true)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(26.,26.)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://art/turntable.gdshader")
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.name = "PolishedFloor"
	floor_node.mesh = floor_mesh
	floor_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_node)
	for i in 152:
		var a := TAU*i/152.0
		var rot := Basis(Vector3.UP,a)
		if i%19<12:
			b.block(rot.z*2.965+Vector3.UP*.009,Vector3(.129,.021,.061),AQUA,rot)
		if i%19!=0:
			b.block(rot.z*3.108+Vector3.UP*.013,Vector3(.014,.019,.082 if i%4==0 else .041),CREAM,rot)
	b.attach(bay,"Lights",true)

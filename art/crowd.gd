extends Node3D
## Street life. A dozen shared surfaces cover the promenade and side streets.
## Walkers stay on short, obstacle-free sections of sidewalk and turn at the ends.
const Forms = preload("res://art/forms.gd")
const Streets = preload("res://scripts/streets.gd")
const STRIDE = preload("res://art/stride.gdshader")
const SKINS := ["d68154","a95736","f6ac7d","8a4734","efaa63","ffe2b7"]
const SHIRTS := ["ff7750","51c993","524aae","f7355c","ffbe24","3293ee",
	"25a3a1","ff715e","983bbb","fff6d0","984d80","7ecb31"]
const SHORTS := ["523688","f2843f","f4dee4","224276","554b78","942953"]
const HAIR := ["221731","d66428","352735","5c3528","eea741","463949"]
const CREAM := Color("fff7ec")
const INK := Color("201630")
const MINT := Color("3cfae5")
const CULL := 124.0

class Local:
	var start: Vector2
	var along: Vector2
	var size: float
	var distance: float
	var speed: float
	var span: float
	var style: int
	var base: float

var paths: Array[Local] = []
var buckets: Array[MultiMesh] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0

func populate() -> void:
	if not paths.is_empty():
		return
	rng.seed = 190086
	var material := ShaderMaterial.new()
	material.shader = STRIDE
	for i in SHIRTS.size():
		var mesh := _figure(i)
		mesh.surface_set_material(0, material)
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_custom_data = true
		group.use_colors = true
		group.mesh = mesh
		buckets.append(group)
		var people := MultiMeshInstance3D.new()
		people.name = "Walkers%02d" % i
		people.multimesh = group
		add_child(people)
	for x in range(-3,3):
		for z in range(-3,3):
			var cell := Vector2i(x,z)
			if cell in Streets.OPEN or cell == Vector2i(-1,-3):
				continue
			var center := Streets.lot_center(cell)
			for k in 4:
				var axis := Vector2.RIGHT.rotated(PI*.5*k)
				var normal := Vector2.DOWN.rotated(PI*.5*k)
				var curb := center + normal*29.57
				var coast := maxf(absf(curb.x),absf(curb.y)) > 238.0
				for sign_value: float in [-1,1]:
					if not coast and rng.randf() < .245:
						continue
					# Keep the middle of the block open for the six riders.
					var p := curb + axis * (5.7*sign_value)
					_walk(p,axis*sign_value,13.07,.078)
	for side in 4:
		var outer := Vector2.DOWN.rotated(PI*.5*side)
		var dir := Vector2.RIGHT.rotated(PI*.5*side)
		for j in range(-3,3):
			for sign_value: float in [-1,1]:
				var center := dir * ((j+.5)*84.0 + 5.2*sign_value)
				_walk(outer*266.7+center,dir*sign_value,25.9,.158)
				if rng.randf() < .78:
					_walk(outer*273.18+center,dir*sign_value,28.8,-.664)
	var counts := {}
	for walker in paths:
		counts[walker.style] = counts.get(walker.style, 0) + 1
	for i in buckets.size():
		buckets[i].instance_count = counts.get(i,0)
		buckets[i].visible_instance_count = 0
	step(0.0,Streets.START)

func _walk(at:Vector2,along:Vector2,length:float,y:float) -> void:
	var local := Local.new()
	local.size = rng.randf_range(.882,1.116)
	local.speed = rng.randf_range(1.03,1.8)
	local.distance = rng.randf_range(0,2*length)
	local.span = length
	local.start = at
	local.along = along
	local.style = rng.randi_range(0,SHIRTS.size()-1)
	local.base = y
	paths.append(local)

func step(dt:float,player:Vector2) -> void:
	clock += dt
	var used := PackedInt32Array()
	used.resize(buckets.size())
	for person in paths:
		if player.distance_squared_to(person.start) > CULL*CULL:
			continue
		var distance := person.distance+clock*person.speed
		var along := fposmod(distance,person.span*2.0)
		var dir := person.along
		if along >= person.span:
			along = person.span*2.0-along
			dir = -dir
		var pos := person.start+person.along*along
		# People at the edge of the road step inside if the cab mounts a curb.
		var gap := pos.distance_to(player)
		var size := person.size * smoothstep(2.4,4.4,gap)
		if size < .08:
			continue
		var phase := distance*5.49/person.size
		var pace := smoothstep(.0,.5,minf(along,person.span-along))
		var turn := (1.0-pace) * PI*.5
		if dir.dot(person.along) < 0: turn = -turn
		var yaw := atan2(-dir.x,-dir.y) + turn
		var basis := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size)
		var pose := Transform3D(basis,Vector3(pos.x,person.base,pos.y))
		var i := used[person.style]
		var mesh := buckets[person.style]
		mesh.set_instance_transform(i,pose)
		mesh.set_instance_color(i,Color.WHITE)
		mesh.set_instance_custom_data(i,Color(.5+.5*pace*sin(phase),.5+.5*pace*cos(phase),pace,1.0))
		used[person.style] += 1
	for i in buckets.size():
		buckets[i].visible_instance_count = used[i]

func _mark(builder:Forms, uv:PackedVector2Array, limb:Vector2) -> void:
	while uv.size() < builder.positions.size():
		uv.append(limb)

func _figure(i:int) -> ArrayMesh:
	# Hand-built families share the same streetwear palette as the passengers.
	var b := Forms.new()
	var uv := PackedVector2Array()
	var skin := Color(SKINS[(i*5 + int(i/6)) % SKINS.size()])
	var shirt := Color(SHIRTS[i])
	var cloth := Color(SHORTS[i%SHORTS.size()])
	var hair := Color(HAIR[(i*5+2)%HAIR.size()])
	var w := .224 + .028*(i%3)
	b.tapered(Vector3(0,.801,0), Vector3(0,1.30,0), Vector2(.42,.303), Vector2(2*w,.34), shirt)
	b.rod(Vector3(0,1.224,0),Vector3(0,1.488,0),.097,skin,6)
	b.egg(Vector3(0,1.573,-.018),Vector3(.229,.246,.222),skin,9,6)
	b.egg(Vector3(0,1.633,.072),Vector3(.245,.231,.179),hair,9,5)
	b.egg(Vector3(0,1.754,-.046),Vector3(.23,.12,.199),hair,8,4)
	for side:float in [-1,1]:
		var shades := i%3==0 or i%4==0
		var eye := Vector3(side*.088,1.589,-.222)
		b.block(eye,Vector3(.172 if shades else .036,.109 if shades else .06,.049),INK)
		if shades:
			b.block(eye+Vector3(.034,.012,-.025),Vector3(.036,.054,.013),MINT)
	b.block(Vector3(0,1.482,-.224),Vector3(.097,.024,.021),CREAM)
	if i%2 == 0:
		for y:float in [.994,1.147]:
			b.block(Vector3(0,y,0),Vector3(w*1.73,.049,.35),CREAM)
	if i%4==1:
		b.egg(Vector3(0,1.806,.211),Vector3(.156,.166,.146),hair,7,5)
		b.block(Vector3(0,1.112,.21),Vector3(.429,.444,.234),cloth)
		b.block(Vector3(0,1.017,.328),Vector3(.375,.193,.051),shirt.darkened(.17))
	if i%4==2:
		b.rod(Vector3(0,1.749,0),Vector3(0,1.776,0),.343,CREAM,12)
		b.rod(Vector3(0,1.757,0),Vector3(0,1.935,0),.227,CREAM,9,.162)
		b.rod(Vector3(0,1.775,0),Vector3(0,1.823,0),.229,shirt,9,.213)
	if i%4==3:
		b.egg(Vector3(0,1.781,.017),Vector3(.269,.139,.264),cloth,8,5)
		b.egg(Vector3(0,1.728,-.185),Vector3(.244,.029,.215),cloth,8,4)
	_mark(b,uv,Vector2.ZERO)
	for side:float in [-1,1]:
		var hip := Vector3(.112*side,.826,0)
		var knee := Vector3(.129*side,.46,-.036)
		var ankle := Vector3(.134*side,.14,0)
		b.rod(hip,knee,.114,cloth,6,.099)
		b.rod(knee,ankle,.084,skin if i%2 else cloth,6,.068)
		b.block(ankle+Vector3(0,-.071,-.046),Vector3(.181,.133,.304),CREAM)
		b.block(ankle+Vector3(0,-.062,-.069),Vector3(.184,.048,.29),shirt)
		_mark(b,uv,Vector2(side,1))
		var shoulder := Vector3(side*w,1.24,0)
		var elbow := Vector3(side*(w+.062),1.01,.036)
		var wrist := Vector3(side*(w+.087),.818,-.104)
		b.rod(shoulder,elbow,.103,shirt,6,.091)
		b.egg(shoulder,Vector3(.111,.092,.113),shirt,6,4)
		b.rod(elbow,wrist,.081,skin,6,.056)
		b.egg(wrist,Vector3(.079,.093,.069),skin,6,4)
		_mark(b,uv,Vector2(side,2))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.positions
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.shades
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = b.indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

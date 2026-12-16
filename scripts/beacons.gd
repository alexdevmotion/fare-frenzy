extends Node3D
## Street-level navigation. Ring colours match the destination pin and map.
const Streets = preload("res://scripts/streets.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
const Batch = preload("res://scripts/batch.gd")
const Rider = preload("res://art/rider.gd")
const Shade = preload("res://scripts/shades.gd")
const MINT := Color("#32ffda")
const YELLOW := Color("#ffcd20")
const PINK := Color("#ff5469")
const INK := Color("#15182f")
const COUNT := 17

var markers: Array[Node3D] = []
var passengers: Array[Node3D] = []
var pins: Array[Node3D] = []
var rings: Array[MeshInstance3D] = []
var shader := Shader.new()
var guide: MultiMeshInstance3D
var clock := 0.0
var show_path := true
var calm := false

func _ready() -> void:
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color;
uniform float time;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float r=length(p);
	float ring = (1.-smoothstep(.017,.027,abs(r-.945)));
	float edge = (1.-smoothstep(.005,.011,abs(r-.87)));
	float v = fract(atan(p.y,p.x)*3.81972+.1*time);
	float dashes = (1.-smoothstep(.022,.031,abs(r-.791)))*step(.3,v);
	float pulse = 1.-smoothstep(.02,.11,abs(r-fract(time*.54)*.98));
	float area = (1.-smoothstep(.94,.99,r))*(.15 + .22*r*r);
	ALBEDO = mix(tint,vec3(1.),.66*edge);
	ALPHA = clamp(area+ring+edge+dashes+.135*pulse,0.,.98);
}
"""
	for i in 6:
		var root := Node3D.new()
		root.name = "Stop"
		add_child(root)
		markers.append(root)
		var pin := Node3D.new()
		pin.name = "Flyer"
		var b := Batch.new()
		var color: Color = Streets.COLOR[i]
		b.tri(Vector3(-.69,.13,0),Vector3(.69,.13,0),Vector3(0,-.8,0),INK,Vector3.BACK)
		b.tri(Vector3(-.54,.12,.02),Vector3(.54,.12,.02),Vector3(0,-.62,.02),color,Vector3.BACK)
		b.ellipsoid(Vector3(0,.71,0),Vector3(1.09,1.09,.12),INK,20,10)
		b.ellipsoid(Vector3(0,.71,.05),Vector3(.94,.94,.13),color,20,10)
		b.ellipsoid(Vector3(0,1.05,.17),Vector3(.33,.33,.06),INK,14,7)
		b.ellipsoid(Vector3(0,.43,.17),Vector3(.55,.35,.06),INK,14,7)
		b.bake(pin,"Badge",true,false)
		pins.append(pin)
		root.add_child(pin)
		var person := Rider.new()
		person.name = "Rider%s" % Streets.DRIVERS[i]
		person.setup(i)
		passengers.append(person)
		root.add_child(person)
		Shade.attach(person,Vector2(1.52,1.34),.045)
		var m := ShaderMaterial.new()
		m.shader = shader
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE*Dispatch.RADIUS*2.08
		disc.material = m
		var ring := MeshInstance3D.new()
		ring.mesh = disc
		ring.name = "Spot"
		ring.position.y = .155
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring)
		rings.append(ring)
		root.visible = false
	var template := Batch.new()
	for i in [-1,1]:
		var a := Vector3.ZERO
		var side := Vector3(i*1.0,0,.78)
		template.quad(a,side,side+Vector3.BACK*.54,Vector3.BACK*.54,Color.WHITE,Vector3.UP)
		template.quad(a+Vector3.BACK*.91,side+Vector3.BACK*.91,side+Vector3.BACK*1.16,Vector3.BACK*1.16,Color.WHITE,Vector3.UP)
	var raw := template.bake(self,"Template",true,false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = raw.mesh
	mm.instance_count = COUNT
	mm.visible_instance_count = 0
	guide = MultiMeshInstance3D.new()
	guide.name = "Wayfinding"
	guide.multimesh = mm
	guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(guide)
	remove_child(raw)
	raw.free()

func update(bus: Dispatch, cab, rig, dt:float) -> void:
	clock += dt * (0.0 if calm else 1.0)
	var ride := bus.phase == Dispatch.RIDE
	var pick := bus.phase == Dispatch.PICKUP
	var board := bus.phase == Dispatch.BOARD
	var thanks := bus.phase == Dispatch.THANKS
	var tint := MINT if ride or thanks else YELLOW
	for m in markers:
		m.visible = false
	for i in bus.hails.size():
		if not pick and i != bus.slot:
			continue
		var face: int = bus.hails[i].rider
		var focus := i == bus.slot
		var id: int = bus.hails[i].to if (ride or thanks) else bus.hails[i].from
		var spot := Streets.point(id)
		var at := Vector3(spot.x,0,spot.y)
		var stop := markers[face]
		stop.visible = true
		stop.position = at
		var curb := Streets.curb(id)
		var offset := Vector3(curb.x,0,curb.y)
		var actor := passengers[face]
		var pin := pins[face]
		var ring := rings[face]
		var pos: Vector3 = cab.position - at
		var side := offset*6.86 + Vector3.UP*.13
		var marker_scale := clampf(pos.length()/35,.83,1.84) if focus else .73
		actor.visible = pick or board or thanks
		pin.visible = pick
		pin.position = side + Vector3.UP*(3.28+sin(clock*3.3)*.17)
		pin.rotation.y = atan2(rig.position.x-at.x-pin.position.x,rig.position.z-at.z-pin.position.z)
		pin.scale = Vector3.ONE*marker_scale
		actor.rotation.y = atan2(side.x-pos.x,side.z-pos.z)
		actor.position = side
		actor.scale = Vector3.ONE
		if board or thanks:
			var t := smoothstep(.16, .86, bus.age)
			if thanks:
				t = 1.0-t
			var door_vec := Vector3(cos(cab.heading),0,sin(cab.heading))
			var sign := -1.0 if door_vec.dot(side-pos)<0.0 else 1.0
			var door := pos + door_vec * .68 * sign
			var hop := sin(t*PI)
			actor.position = side.lerp(door,t) + Vector3.UP * (hop*.8 + t*.58)
			actor.scale = Vector3.ONE * maxf(.01,1.0 - smoothstep(.68,1.0,t))
			if t >= .995: actor.visible = false
		ring.visible = (ride or pick)
		ring.scale = Vector3.ONE * (1.0 if focus else .75)
		var material: ShaderMaterial = ring.mesh.material
		material.set_shader_parameter("tint",tint if focus else Streets.COLOR[face])
		material.set_shader_parameter("time",clock)
		if ride:
			pin.visible = false
	guide.visible = show_path and bus.is_active()
	if guide.visible:
		_guide(bus,tint)

func _guide(bus, tint:Color) -> void:
	var route: PackedVector2Array = bus.route
	if route.size() < 2:
		guide.multimesh.visible_instance_count = 0
		return
	var count := 0
	var total := 0.0
	var length := Streets.distance(route)
	# Work back from the final stop so each road marking remains anchored
	# as the route shortens. Only the pulse crawls along the street.
	var offset := fposmod(clock*2.7 + length,12.0)
	for k in range(1,route.size()):
		var a := route[k-1]
		var b := route[k]
		var span := a.distance_to(b)
		var dir := a.direction_to(b)
		while offset < span and count < COUNT:
			if total + offset < length-10.0:
				var p := a+dir*offset
				var side := Vector2(-dir.y,dir.x)
				if k < route.size()-1 or span-offset > 38.0:
					p += side*2.55
				var basis := Basis(Vector3.UP, -atan2(dir.x,-dir.y))
				var level := .17
				var ramp := Streets.ramp_at(p)
				if not ramp.is_empty():
					var data: Array = ramp[0]
					level = .32 + data[4]*ramp[1]/data[2]
					basis = basis * Basis(Vector3.RIGHT,atan(data[4]/data[2]*dir.dot(data[1])))
				var xf := Transform3D(basis,Vector3(p.x,level,p.y))
				guide.multimesh.set_instance_transform(count,xf)
				guide.multimesh.set_instance_color(count,tint)
				count += 1
			offset += 12.0
		if count >= COUNT:
			break
		total += span
		offset -= span
	guide.multimesh.visible_instance_count = count

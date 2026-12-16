extends Node3D
## The Sol 86. Dimensions are in metres, with the origin on the road and
## the nose on -Z. Only the rolling gear and live lighting need extra draws.
const Forms = preload("res://art/forms.gd")
const PAINT := Color("ffbe12")
const LIGHT := Color("ffe255")
const GOLD := Color("e57d13")
const INK := Color("181328")
const TRIM := Color("302741")
const SEAL := Color("34213c")
const GLASS := Color("32244f")
const SKY := Color("af6cab")
const TURQUOISE := Color("14e7df")
const CHROME := Color("dfebfe")
const AXLE := 1.41
const RADIUS := 0.428

var wheels: Array[Node3D] = []
var brake_lights: MeshInstance3D
var reverse_lights: MeshInstance3D
var thrust: MeshInstance3D
var flash_time := 0.0
var angle := 0.0


# Base, top edge, lower edge, two stripe colors.
const FINISHES := [
	["Sunshine", "ffbe12","ffe255","e57d13","14e7df","11c5d8"],
	["High Tide", "0ccfbb","64ffe9","0b948c","ffcf3a","ff6749"],
	["Guava Red", "ed2846","ff6771","a90d31","ffef9f","ff9e38"],
	["Deep Blue", "3452e8","659afe","293392","55f9eb","d7fffe"],
	["Bubblegum", "f14db3","ff95db","b83187","c8ff41","82ebe7"],
	["Midnight", "282946","514e72","18172d","ffbf12","ff5186"]
]
var finish := 0
var enamel: MeshInstance3D
var base_enamel: ArrayMesh
var base_rim: ArrayMesh

func set_livery(index:int) -> void:
	var selected := clampi(index,0,FINISHES.size()-1)
	if finish == selected:
		return
	finish = selected
	if not is_node_ready():
		return
	_apply()

func _apply() -> void:
	var selection: Array = FINISHES[finish]
	var replace := {}
	for i in range(1,selection.size()):
		replace[Color(FINISHES[0][i]).to_rgba32()] = Color(selection[i])
	enamel.mesh = _repaint(base_enamel,replace)
	var rim := _repaint(base_rim,replace)
	for axle in wheels:
		axle.get_child(0).mesh = rim

func _repaint(source:ArrayMesh,replace:Dictionary) -> ArrayMesh:
	if finish == 0:
		return source
	var attributes := source.surface_get_arrays(0)
	var colors: PackedColorArray = attributes[Mesh.ARRAY_COLOR]
	for i in colors.size():
		var key := colors[i].to_rgba32()
		if replace.has(key):
			colors[i] = replace[key]
	attributes[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attributes)
	result.surface_set_material(0,source.surface_get_material(0))
	return result


func _ready() -> void:
	var body := Forms.new()
	var lit := Forms.new()
	_body(body)
	_cabin(body)
	_trim(body, lit)
	_lantern(body, lit)
	enamel = body.attach(self, "Enamel", false, 0.51)
	base_enamel = enamel.mesh
	lit.attach(self, "Lights", true)
	_illuminate()
	_suspension()
	if finish != 0:
		_apply()


func drive(speed: float, steer: float, brake: bool, boost: bool, delta: float) -> void:
	angle = fposmod(angle - speed * delta / RADIUS, TAU)
	for axle in wheels:
		if axle.position.z < 0:
			axle.rotation.y = -steer * 0.48
		axle.get_child(0).rotation.x = angle
	brake_lights.visible = brake
	reverse_lights.visible = speed < -0.5
	thrust.visible = boost
	if boost:
		flash_time += delta
		thrust.scale.z = 1.0 + 0.17 * sin(flash_time * 39) + 0.13 * cos(flash_time * 87)


func _hood(z: float) -> float:
	return 1.09 - maxf(0, -z - 0.92) * 0.142


func _body(b: Forms) -> void:
	# Sill sections follow both wheel openings. The tyres have clearance
	# even as the front pair steer, with a folded dark return behind each lip.
	b.block(Vector3(0, .56, 0), Vector3(1.33, .63, 4.3), INK)
	var edge: Array[Vector2] = [Vector2(-2.22, .28)]
	for z: float in [-AXLE, AXLE]:
		edge.append(Vector2(z-.52, .26))
		for i in 13:
			var a := PI * float(i) / 12
			edge.append(Vector2(z - .495*cos(a), .43 + .493*sin(a)))
		edge.append(Vector2(z+.52, .26))
	edge.append(Vector2(2.22, .28))
	for side: float in [-1, 1]:
		var outward := Vector3.RIGHT * side
		for i in range(1, edge.size()):
			var f := edge[i-1]
			var t := edge[i]
			var a := Vector3(.935*side, f.y, f.x)
			var d := Vector3(.935*side, t.y, t.x)
			var p := Vector3(a.x, _hood(f.x)-.048, f.x)
			var q := Vector3(a.x, _hood(t.x)-.048, t.x)
			b.quad(a, d, q, p, PAINT, outward, LIGHT)
			b.quad(a, d, d - outward*.32, a - outward*.32, INK, Vector3.DOWN)
			b.quad(p, q, Vector3(.854*side,_hood(t.x),t.x), Vector3(.854*side,_hood(f.x),f.x), LIGHT, Vector3.UP)
		for z: float in [-AXLE, AXLE]:
			var outer := Vector3.ZERO
			var inner := Vector3.ZERO
			for i in range(-1, 12):
				var a := PI * float(clampi(i, 0, 10)) / 10
				var x := -cos(a)
				var h := sin(a) if i >= 0 and i <= 10 else -.34
				var e := Vector3(1.052*side, .434+.467*h, z+.473*x)
				var f := Vector3(1.027*side, .434+.544*h, z+.563*x)
				if i != -1:
					var v := Vector3(0, h, x)
					b.quad(inner, e, f, outer, PAINT, outward)
					b.quad(outer, f, f-outward*.124, outer-outward*.124, LIGHT if h > .4 else GOLD, v)
					b.quad(inner, e, e-outward*.09, inner-outward*.09, TRIM, -v)
					b.rod(outer, f, .008, GOLD, 4, -1, false)
				inner = e
				outer = f
		b.block(Vector3(.939*side,.276,0), Vector3(.114,.112,1.77), GOLD)
		b.block(Vector3(.923*side,.214,0), Vector3(.208,.055,1.81), INK)
		b.block(Vector3(.969*side,.306,0), Vector3(.064,.056,1.74), LIGHT)
		# Offset zigzag racing stripe bending up toward the louvred back.
		for stripe in [[.392,.534,Color("11c5d8")],[.534,.668,INK],[.668,.74,TURQUOISE]]:
			var lo: float = stripe[0]
			var hi: float = stripe[1]
			var x := .942 * side
			b.quad(Vector3(x,lo,-.87),Vector3(x,lo,.42),Vector3(x,hi,.42),Vector3(x,hi,-.87),stripe[2],outward)
			b.quad(Vector3(x,lo,.42),Vector3(x,lo+.29,.80),Vector3(x,hi+.29,.80),Vector3(x,hi,.42),stripe[2],outward)
		b.block(Vector3(side*.944,.926,.45),Vector3(.034,.051,.23),INK)
		b.block(Vector3(side*.961,.94,.45),Vector3(.02,.015,.152),CHROME)
		for z: float in [-.78,.66]:
			b.rod(Vector3(side*.946,.335,z),Vector3(side*.946,1.04,z+.02),.007,SEAL,4)
		# Mirrors and their swept mounts.
		b.rod(Vector3(.87*side,1.12,-.676),Vector3(1.048*side,1.22,-.62),.041,TRIM)
		b.tapered(Vector3(1.066*side,1.177,-.645),Vector3(1.068*side,1.303,-.657),Vector2(.234,.129),Vector2(.18,.108),INK)
		b.block(Vector3(1.066*side,1.243,-.585),Vector3(.166,.084,.013),Color("af94d4"),Basis(Vector3.UP,-.22*side))
		b.block(Vector3(.949*side,.69,-2.083), Vector3(.026,.078,.152),INK)
		b.block(Vector3(.965*side,.69,-2.083), Vector3(.01,.055,.124),Color("ff7800"))
	for pair in [[-2.22,-.92],[-.92,2.22]]:
		var f: float = pair[0]
		var t: float = pair[1]
		b.quad(Vector3(-.854,_hood(f),f),Vector3(.854,_hood(f),f),Vector3(.854,_hood(t),t),Vector3(-.854,_hood(t),t),PAINT,Vector3.UP)
	for side: float in [-1,1]:
		var x := .63 * side
		b.rod(Vector3(x,.919,-2.174), Vector3(x*.92,1.099,-.92), .012, LIGHT, 4)
		b.rod(Vector3(x*.94,.92,-2.157), Vector3(x*.86,1.09,-.92), .006, GOLD, 4)
	b.block(Vector3(0,.565,-2.175),Vector3(1.852,.67,.092),PAINT)
	b.block(Vector3(0,.66,2.17),Vector3(1.853,.85,.102),PAINT)


func _cabin(b: Forms) -> void:
	var front_a := Vector3(.874,1.086,-.93)
	var front_b := Vector3(.72,1.603,-.187)
	var rear_a := Vector3(.871,1.086,1.94)
	var rear_b := Vector3(.717,1.608,1.026)
	for pair in [[front_a,front_b,-1.0],[rear_a,rear_b,1.0]]:
		var a: Vector3 = pair[0]
		var f: Vector3 = pair[1]
		var n := Vector3(0,1,pair[2]).normalized()
		var mirror := Vector3(-1,1,1)
		b.quad(a*mirror,a,f,f*mirror,INK,n)
		var lower := a.lerp(f,.073)+n*.009-Vector3(.069,0,0)
		var upper := a.lerp(f,.928)+n*.009-Vector3(.044,0,0)
		b.quad(lower*mirror,lower,upper,upper*mirror,GLASS,n,SKY)
		for band in [[-.82,-.68],[-.6,-.56],[.28,.55],[.61,.64]]:
			var p: float = band[0] * lower.x
			var q: float = band[1] * lower.x
			var dx: float = pair[2] * -.08
			var tone := Color("483569")
			b.quad(Vector3(p,lower.y,lower.z)+n*.006,Vector3(q,lower.y,lower.z)+n*.006,Vector3(q*.73+dx,upper.y,upper.z)+n*.006,Vector3(p*.73+dx,upper.y,upper.z)+n*.006,tone,n,Color("ef9bb7"))
		for s: float in [-1,1]:
			b.rod(Vector3(a.x*s,a.y,a.z),Vector3(f.x*s,f.y,f.z),.049,PAINT,6)
	# Body-coloured double-bevel roof.
	b.tapered(Vector3(0,1.597,.418),Vector3(0,1.649,.418),Vector2(1.515,1.273),Vector2(1.387,1.136),PAINT)
	for s: float in [-1,1]:
		var n := Vector3(s,0,0)
		var mirror := Vector3(s,1,1)
		b.quad(front_a*mirror,rear_a*mirror,rear_b*mirror,front_b*mirror,INK,n)
		for window in [[-.765,.492,.492,-.171],[.55,1.486,.962,.55]]:
			var a := Vector3(.867*s,1.13,window[0])
			var d := Vector3(a.x,a.y,window[1])
			var e := Vector3(.747*s,1.555,window[2])
			var f := Vector3(e.x,e.y,window[3])
			b.quad(a,d,e,f,GLASS,n,Color("79528d"))
			b.quad(a.lerp(d,.13)+n*.006,a.lerp(d,.22)+n*.006,f.lerp(e,.45)+n*.006,f.lerp(e,.34)+n*.006,Color("43365e"),n,Color("c483aa"))
		b.quad(Vector3(.877*s,1.093,1.53),Vector3(.877*s,1.093,1.94),Vector3(.732*s,1.6,1.04),Vector3(.732*s,1.6,.918),PAINT,n)
		for j in 4:
			var t := j * .089
			b.rod(Vector3((.87-.28*t)*s,1.178+t,1.50-1.10*t),Vector3((.87-.28*t)*s,1.178+t,1.723-1.49*t),.021,TRIM,5)
		b.rod(Vector3(.92*s,1.068,-.90),Vector3(.92*s,1.068,1.932),.017,INK,4)
		b.rod(Vector3(.73*s,1.635,-.14),Vector3(.73*s,1.635,.98),.016,LIGHT,4)
	for s: float in [-1,1]:
		b.rod(Vector3(.59*s,1.149,-.875),Vector3(.045*s,1.194,-.806),.017,INK,5)
	b.rod(Vector3(-.15,1.132,1.908), Vector3(.47,1.206,1.79), .017, INK, 5)


func _trim(b: Forms, lit: Forms) -> void:
	# Lamps, louvres and a two-piece front air dam.
	b.block(Vector3(0,.691,-2.225),Vector3(1.812,.296,.057),INK)
	b.block(Vector3(0,.468,-2.18),Vector3(1.96,.167,.246),TRIM)
	b.block(Vector3(0,.504,-2.309),Vector3(1.835,.031,.015),Color("645066"))
	b.block(Vector3(0,.289,-2.236),Vector3(1.94,.18,.154),PAINT)
	b.block(Vector3(0,.182,-2.234),Vector3(1.977,.045,.197),INK)
	for j in 4:
		b.block(Vector3(0,.602+.059*j,-2.257),Vector3(.774,.022,.021),Color("54425a"))
	for j in 3:
		b.block(Vector3((j-1)*.612,.30,-2.317),Vector3(.54,.083,.01),INK)
	for s: float in [-1,1]:
		b.block(Vector3(.621*s,.698,-2.255),Vector3(.423,.211,.024),Color("fe9143"))
		lit.block(Vector3(.621*s,.699,-2.27),Vector3(.394,.168,.008),Color("fff6cb"))
		lit.block(Vector3(.621*s,.724,-2.278),Vector3(.385,.041,.009),Color.WHITE)
		lit.block(Vector3(.87*s,.691,-2.258),Vector3(.059,.201,.008),Color("ff7326"))
		b.block(Vector3(.94*s,.468,-2.106),Vector3(.066,.163,.341),TRIM)
	# Rear light clusters, recessed plate, twin exhausts and diffuser.
	b.block(Vector3(0,.836,2.229),Vector3(1.868,.324,.028),INK)
	b.block(Vector3(0,.805,2.25),Vector3(.682,.227,.028),TRIM)
	b.block(Vector3(0,.813,2.271),Vector3(.542,.164,.025),Color("ffefd1"))
	_lettering(b,"SOL-86",Vector3(0,.808,2.287),.0138,INK,1)
	b.block(Vector3(0,.545,2.197),Vector3(1.971,.193,.246),INK)
	b.block(Vector3(0,.583,2.326),Vector3(1.946,.042,.022),TRIM)
	b.block(Vector3(0,.364,2.209),Vector3(1.909,.167,.161),GOLD)
	b.block(Vector3(0,.303,2.243),Vector3(1.832,.171,.112),TRIM)
	b.block(Vector3(0,.24,2.246),Vector3(1.912,.065,.114),INK)
	for i in 7:
		b.block(Vector3((i-3)*.153,.292,2.317),Vector3(.038,.122,.066),INK)
	for s: float in [-1,1]:
		b.block(Vector3(.946*s,.542,2.096),Vector3(.083,.186,.33),INK)
		b.block(Vector3(.632*s,.836,2.245),Vector3(.522,.246,.035),Color("650e29"))
		for i in 3:
			var x := (.46+.164*i)*s
			lit.block(Vector3(x,.882,2.27),Vector3(.154,.101,.01),Color("e7193a"))
			lit.block(Vector3(x,.778,2.27),Vector3(.154,.057,.01),Color("ff8c17") if i == 2 else Color("a31840"))
			lit.block(Vector3(x,.911,2.277),Vector3(.147,.019,.01),Color("ff9090"))
		lit.block(Vector3(.637*s,.405,2.296),Vector3(.299,.036,.012),Color("ff3755"))
		b.rod(Vector3(.697*s,.305,2.25),Vector3(.697*s,.305,2.384),.108,Color("66718a"),12)
		b.rod(Vector3(.697*s,.305,2.383),Vector3(.697*s,.305,2.389),.086,INK,12)
		# Swept, high-mounted rear wing.
		b.rod(Vector3(.603*s,1.087,1.977),Vector3(.603*s,1.318,2.094),.058,INK,5)
		b.block(Vector3(.974*s,1.339,2.087),Vector3(.047,.132,.307),TRIM,Basis(Vector3.RIGHT,-.155))
		b.block(Vector3(.994*s,1.339,2.087),Vector3(.017,.065,.293),TURQUOISE,Basis(Vector3.RIGHT,-.155))
	b.block(Vector3(0,1.345,2.083),Vector3(1.947,.064,.209),INK,Basis(Vector3.RIGHT,-.155))
	b.block(Vector3(0,1.39,2.153),Vector3(1.912,.026,.067),Color("4a4059"),Basis(Vector3.RIGHT,-.155))
	lit.block(Vector3(0,1.372,2.192),Vector3(.523,.029,.012),Color("ce1935"))


const LETTERS := {
	"T":[31,31,4,4,4,4,4], "A":[14,27,17,31,31,17,17],
	"X":[17,27,14,4,14,27,17], "I":[31,31,4,4,4,31,31],
	"S":[15,16,16,14,1,1,30], "O":[14,17,17,17,17,17,14],
	"L":[16,16,16,16,16,16,31], "-":[0,0,0,14,0,0,0],
	"8":[14,17,17,14,17,17,14], "6":[14,16,16,30,17,17,14]
}

func _lettering(b: Forms, word: String, p: Vector3, px: float, color: Color, side: int) -> void:
	# Draw the lettering into the vehicle mesh, including its rear plate.
	var right := Vector3.RIGHT * px * 1.13 * side
	var up := Vector3.UP * px
	for k in word.length():
		var segments: Array = LETTERS[word[k]]
		for j in 7:
			var bits: int = segments[j]
			for i in 5:
				if bits & (1 << (4-i)):
					var a := p + right*(k*6+i-(word.length()*6-1)*.5) + up*(2.5-j)
					b.quad(a,a+right,a+right+up,a+up,color,Vector3.BACK*side)


func _lantern(b: Forms, lit: Forms) -> void:
	b.block(Vector3(0,1.66,.25),Vector3(.952,.047,.374),INK)
	b.tapered(Vector3(0,1.673,.25),Vector3(0,1.98,.25),Vector2(.897,.296),Vector2(.76,.245),INK)
	lit.tapered(Vector3(0,1.699,.25),Vector3(0,1.967,.25),Vector2(.84,.317),Vector2(.722,.317),Color("ffd622"))
	for s: int in [-1,1]:
		_lettering(lit,"TAXI",Vector3(0,1.83,.25+s*.161),.026,INK,s)


func _illuminate() -> void:
	var brake := Forms.new()
	var reverse := Forms.new()
	var flames := Forms.new()
	for s: float in [-1,1]:
		brake.block(Vector3(.634*s,.882,2.286),Vector3(.508,.107,.008),Color("ff2635"))
		brake.block(Vector3(.634*s,.882,2.292),Vector3(.482,.058,.009),Color("ffbe85"))
		reverse.block(Vector3(.459*s,.777,2.29),Vector3(.153,.065,.012),Color.WHITE)
		var p := Vector3(.697*s,.305,0)
		flames.rod(p,p+Vector3.BACK*.225,.078,Color("dffff7"),10,.142)
		flames.rod(p+Vector3.BACK*.225,p+Vector3.BACK*.597,.142,Color("46ffff"),10,.086)
		flames.rod(p+Vector3.BACK*.597,p+Vector3.BACK*1.14,.086,Color("138cfb"),10,.009)
		flames.rod(p+Vector3.BACK*1.2,p+Vector3.BACK*1.56,.039,TURQUOISE,6,.006)
	brake.block(Vector3(0,1.372,2.202),Vector3(.555,.039,.012),Color("ff956f"))
	brake_lights = brake.attach(self,"Stop",true)
	reverse_lights = reverse.attach(self,"Reverse",true)
	thrust = flames.attach(self,"Overdrive",true)
	thrust.position.z = 2.386
	thrust.visible = false
	brake_lights.visible = false
	reverse_lights.visible = false


func _suspension() -> void:
	# One shared alloy mesh, mirrored so the outboard side faces the road.
	var rim := Forms.new()
	var x := Vector3.RIGHT
	rim.rod(-x*.147,x*.114,RADIUS,Color("161624"),24)
	rim.rod(x*.114,x*.166,RADIUS,Color("252236"),24,.389)
	rim.rod(x*.164,x*.17,.354,INK,24)
	rim.rod(x*.169,x*.174,.318,CHROME,24)
	rim.rod(x*.174,x*.179,.281,Color("45374c"),24)
	rim.rod(x*.179,x*.18,.244,INK,20)
	rim.rod(x*.18,x*.182,.195,Color("655467"),20)
	for i in 5:
		var rot := Basis(Vector3.RIGHT,TAU*i/5.)
		rim.block(x*.186+rot.y*.172, Vector3(.039,.219,.079),CHROME,rot)
		rim.block(x*.211+rot.y*.172, Vector3(.011,.214,.043),Color.WHITE,rot)
	rim.rod(x*.182,x*.211,.102,CHROME,12)
	rim.rod(x*.211,x*.22,.071,TRIM,12)
	rim.rod(x*.22,x*.224,.043,PAINT,10)
	base_rim = rim.mesh(false,.55)
	for s: float in [-1,1]:
		for z: float in [-AXLE,AXLE]:
			var axle := Node3D.new()
			axle.name = ("Front" if z < 0 else "Rear") + ("Right" if s > 0 else "Left")
			axle.position = Vector3(s*.864,RADIUS,z)
			wheels.append(axle)
			add_child(axle)
			var tire := MeshInstance3D.new()
			tire.name = "Tyre"
			tire.mesh = base_rim
			tire.scale = Vector3(s,1,1)
			axle.add_child(tire)

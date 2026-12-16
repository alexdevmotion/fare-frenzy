extends Node3D
## Port Sol's landmark rides above the pier. The seats counter-rotate
## about their pivots while the paired trusses rotate on a single axle.
const Forms = preload("res://art/forms.gd")
const CREAM := Color("fff0d6")
const SEA := Color("0d97bc")
const CORAL := Color("ff515e")
const GOLD := Color("ffb918")
const TRIM := Color("493261")
const AQUA := Color("29ebe6")
const TINT := [CORAL, AQUA, GOLD, Color("a55be7")]
const SPOKES := 16
const HUB := Vector3(0,23,0)
const RADIUS := 18.75
var truss := Node3D.new()
var seats: Array[MeshInstance3D] = []
var time := 0.0


func _ready() -> void:
	var pier := Forms.new()
	var frame := Forms.new()
	var bulbs := Forms.new()
	var lamps := Forms.new()
	truss.name = "Trusses"
	truss.position = HUB
	add_child(truss)
	# Support and boarding platform.
	pier.block(Vector3(0,-.82,0),Vector3(15,1.8,31),TRIM)
	pier.block(Vector3(0,.14,0),Vector3(15.6,.59,31.5),Color("ffba7d"))
	pier.block(Vector3(0,.63,0),Vector3(10,.61,17),SEA)
	pier.block(Vector3(0,.98,0),Vector3(10.3,.14,17.4),CREAM)
	for s: float in [-1,1]:
		var apex := HUB+Vector3.RIGHT*s*2.35
		for z: float in [-1,1]:
			var foot := Vector3(4.5*s,0,9.3*z)
			pier.rod(foot,apex,.63,CREAM,8,.35)
			pier.rod(foot,foot.lerp(apex,.13),.71,CORAL,8,.68)
			pier.rod(foot+Vector3.RIGHT*.53*s,apex+Vector3.RIGHT*.36*s,.12,SEA,6)
		pier.rod(Vector3(4*s,5.7,-6.9),Vector3(4*s,5.7,6.9),.251,CREAM)
		# Two external, non-rotating smiling sun discs.
		var face := HUB+Vector3.RIGHT*3.35*s
		pier.rod(apex,face,3.152,CORAL,32,2.994)
		lamps.rod(face,face+Vector3.RIGHT*s*.13,2.65,GOLD,32)
		for z: float in [-1,1]:
			lamps.egg(face+Vector3(.171*s,.608,.871*z),Vector3(.088,.61,.283),TRIM)
		for i in 12:
			var a := PI*i/12.0
			var b := PI*(i+1)/12.0
			var p := face+Vector3(.18*s,-.41,0)
			lamps.rod(p+Vector3(0,-sin(a)*1.148,cos(a)*1.51),p+Vector3(0,-sin(b)*1.148,cos(b)*1.51),.144,TRIM,5)
		for i in 16:
			var q := _at(i,2.855)+face+Vector3(.08*s,0,0)
			lamps.rod(q,q+Vector3.RIGHT*s*.16,.131,CREAM,6)
	pier.rod(HUB+Vector3.LEFT*3,HUB+Vector3.RIGHT*3,.89,SEA)
	pier.attach(self, "Boardwalk")
	lamps.attach(self, "Sol", true)
	var gondolas: Array[ArrayMesh] = []
	for color: Color in TINT:
		gondolas.append(_seat(color))
	for i in SPOKES:
		var outer := _at(i,RADIUS)
		frame.rod(outer-Vector3.RIGHT*1.65,outer+Vector3.RIGHT*1.65,.18,TRIM,6)
		for s: float in [-1,1]:
			var off := Vector3.RIGHT*s*1.43
			frame.rod(off,off+outer,.149,SEA,5)
			frame.rod(off+_at(i+.36,7.2),off+outer,.089,CREAM,4)
			frame.rod(off+_at(i-.36,7.2),off+outer,.089,CREAM,4)
			frame.rod(off+_at(i,7.2),off+_at(i+1,7.2),.12,GOLD,5)
			frame.rod(off+_at(i+.5,16.75),off+outer,.092,CREAM,5)
			frame.rod(off+_at(i-.5,16.75),off+outer,.092,CREAM,5)
			for k in 3:
				var t := i+k/3.
				frame.rod(off+_at(t,RADIUS),off+_at(t+1./3,RADIUS),.214,CORAL,6)
				frame.rod(off+_at(t,16.75),off+_at(t+1./3,16.75),.127,AQUA,6)
				var p := off+_at(t,RADIUS)
				bulbs.rod(p,p+Vector3.RIGHT*s*.224,.174,CREAM if k else GOLD,6)
		var seat := MeshInstance3D.new()
		seat.mesh = gondolas[i%4]
		seat.position = outer
		seat.name = "Carriage" + str(i+1)
		truss.add_child(seat)
		seats.append(seat)
	frame.attach(truss,"Frame")
	bulbs.attach(truss,"Marquee",true)


func _at(step: float, radius: float) -> Vector3:
	var t := TAU * step / SPOKES
	return Vector3(0,sin(t),cos(t))*radius


func _seat(paint: Color) -> ArrayMesh:
	var seat := Forms.new()
	seat.rod(Vector3.ZERO,Vector3.DOWN*.78,.131,TRIM)
	seat.tapered(Vector3.DOWN*.741, Vector3.DOWN*.487, Vector2(2.33,2.4),Vector2(1.661,1.7),paint)
	seat.block(Vector3.DOWN*1.207,Vector3(1.934,1.022,1.89),TRIM)
	for s: float in [-1,1]:
		seat.block(Vector3(.979*s,-1.23,0),Vector3(.047,1.06,.116),CREAM)
		seat.block(Vector3(0,-1.23,.979*s),Vector3(.116,1.06,.047),CREAM)
	seat.block(Vector3.DOWN*1.722,Vector3(2.23,.14,2.176),CREAM)
	seat.tapered(Vector3.DOWN*2.56,Vector3.DOWN*1.78,Vector2(1.611,1.514),Vector2(2.122,2.092),paint)
	return seat.mesh()


func _process(delta: float) -> void:
	time = fposmod(time + delta, 72.0)
	var spin := TAU * time / 72.0
	truss.rotation.x = spin
	for i in seats.size():
		seats[i].rotation.x = -spin + .032*sin(1.57*time + i)

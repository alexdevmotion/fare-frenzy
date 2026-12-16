extends Node3D
## Motion at three scales. Sailboats and lifeguards give the shore a sense
## of size, the tram marks a cross-town route, turbines mark the eastern edge.
const Batch = preload("res://scripts/batch.gd")
const Districts = preload("res://scripts/districts.gd")
const MILK := Color("#fff1d2")
const INK := Color("#252343")
const SKY := Color("#7dcaea")
const BLUE := Color("#2452aa")
const CORAL := Color("#ff4959")
const SPRAY := Color("#17cec9")
const GOLD := Color("#ffbf34")
const MELON := Color("#ff7957")
const DECK := Color("#897290")
const SAILS := [CORAL, SPRAY, BLUE, GOLD, MELON]
var clock := 0.0
var propellers: Array[Node3D] = []
var boats: Array[Node3D] = []
var trams: Array[Node3D] = []
var blocks: Districts

func build(districts: Districts) -> void:
	blocks = districts
	_shore()
	_bridge()
	_transit()
	_wind_farm()
	animate(0.0)

func _lifeguard(b, p: Vector3, yaw: float, accent: Color, id:int) -> void:
	b.set_frame(p,yaw)
	# Hinged stilts, a cantilevered observation deck and folding shutters.
	for x in [-1,1]:
		for z in [-1,1]:
			b.beam(Vector3(2.2*x,0,1.9*z),Vector3(1.7*x,2.95,1.5*z),.3,.3,MILK)
		b.beam(Vector3(2.1*x,.2,-1.7),Vector3(1.8*x,2.78,1.7),.24,.23,accent)
		b.beam(Vector3(2.1*x,.2,1.7),Vector3(1.8*x,2.78,-1.7),.24,.23,accent)
	b.box(Vector3(0,2.95,0),Vector3(6.7,.32,5.6),accent,true)
	b.box(Vector3(0,3.8,-.4),Vector3(4.87,1.36,3.45),accent)
	b.box(Vector3(0,4.52,-.4),Vector3(4.87,.29,3.45),MILK)
	b.box(Vector3(0,5.2,-.4),Vector3(4.71,1.23,3.31),INK)
	for x in [-2.26,0,2.26]:
		b.box(Vector3(x,5.18,1.27),Vector3(.14,1.23,.16),MILK)
	b.box(Vector3(0,5.97,-.45),Vector3(6.28,.33,5.33),MILK,true)
	b.box(Vector3(0,6.17,-.45),Vector3(6.32,.16,5.35),accent,true)
	for j in 5:
		b.box(Vector3(-3.17+j*1.58,3.67,2.55),Vector3(.099,1.1,.099),MILK)
	b.box(Vector3(0,4.18,2.55),Vector3(6.47,.12,.12),MILK)
	for j in 9:
		b.box(Vector3(3.55+j*.39,2.8-j*.326,.32),Vector3(.43,.15,1.53),accent,true)
	b.beam(Vector3(3.22,3.95,.99),Vector3(6.8,.96,.99),.13,.14,MILK)
	b.box(Vector3(1.8,7.63,0),Vector3(.13,2.92,.13),INK)
	b.box(Vector3(3.2,8.48,0),Vector3(2.69,1.23,.115),GOLD)
	b.box(Vector3(0,3.88,2.65),Vector3(3.5,1.36,.1),INK)
	blocks.label("BEACH  %02d" % id, b.transform(Vector3(0,3.92,2.75)),yaw,3.25,1.07,MILK,135)
	b.reset()

func _boards(b,p: Vector3,yaw:float) -> void:
	b.set_frame(p,yaw)
	for x in [-2.18,2.18]:
		b.box(Vector3(x,.84,0),Vector3(.17,1.68,.17),INK)
	b.box(Vector3(0,1.42,.24),Vector3(4.74,.19,.2),MELON)
	for i in 5:
		var x := i*.87 - 1.7
		var col:Color=SAILS[i]
		var h := 1.57 + .27*sin(i*2.35)
		b.ellipsoid(Vector3(x,h,.34),Vector3(.43,h,.13),col,7,6)
		b.ellipsoid(Vector3(x,h,.365),Vector3(.08,h,.15),MILK,5,4)
	b.reset()

func _shore() -> void:
	var b := Batch.new()
	var marks := Batch.new()
	for i in 4:
		var yaw := -i*PI*.5
		var inland := Vector3.BACK.rotated(Vector3.UP,yaw)
		var along := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		for j in 3:
			var p := -inland*278 + along*(-205.0+j*172.0+12.0*i) + Vector3.DOWN*.64
			if i==1 and j==1:
				continue
			_lifeguard(b,p,yaw,SAILS[(i+j*2)%5],1+i*3+j)
			_boards(b,p+along*11.7+inland*2.1,yaw-.38)
			var marker := p + along*11.8 + inland*8.46 + Vector3.UP*.78
			marks.set_frame(marker,yaw)
			# Thin, curved racing pennants projecting toward the beach.
			marks.beam(Vector3.ZERO, Vector3(.31,5.12,-.08),.09,.09,INK)
			var color:Color=SAILS[(i+j)%5]
			marks.box(Vector3(.8,3.15,-.08),Vector3(1.2,3.9,.05),color)
			for k in 3:
				marks.beam(Vector3(.26,1.45+k*.49,0),Vector3(1.37,2.11+k*.49,0),.21,.18,MILK)
			marks.reset()
		for j in 9:
			var p := -inland*306.0 + along*(j*58.0-233.0)
			marks.tube(p+Vector3.DOWN*2.71,p+Vector3.DOWN*.75,.67,.38,CORAL,7)
			marks.tube(p+Vector3.DOWN*1.38,p+Vector3.DOWN*1.1,.49,.5,MILK,7)
			marks.ellipsoid(p+Vector3.DOWN*.66,Vector3(.32,.33,.32),GOLD)
	b.bake(self,"Lifeguards")
	marks.bake(self,"SeaMarks",false,false)
	for i in 12:
		var boat := Batch.new()
		var tint:Color=SAILS[i%5]
		boat.ellipsoid(Vector3.ZERO,Vector3(6.75,1.45,1.98),INK,9,4)
		boat.box(Vector3(0,.84,0),Vector3(10.47,.68,2.92),MILK,true)
		boat.box(Vector3(0,1.97,0),Vector3(4.1,1.62,2.3),tint)
		boat.box(Vector3(0,2.38,0),Vector3(4.17,.59,2.35),INK)
		boat.box(Vector3(0,8.7,0),Vector3(.18,15.78,.18),INK)
		for side in [-1,1]:
			var end:Vector3=Vector3(5.96*side,side+3.1,0)
			var top:=Vector3(0,16.75 if side==1 else 14.4,0)
			for j in 5:
				var f := j*.2
				var a := end.lerp(top,f)
				var d := a.lerp(Vector3(0,a.y,0),1.0)
				var c := d.lerp(top,.2/(1.-f))
				var e := end.lerp(top,f+.2)
				var col := MILK if j % 3 != 1 else tint
				boat.quad(a,d,c,e,col,Vector3.BACK)
				boat.quad(a,d,c,e,col,Vector3.FORWARD)
		boats.append(boat.bake(self,"Catboat",false,false))

func _bridge() -> void:
	var b := Batch.new()
	b.set_frame(Vector3(0,0,-382))
	var crimson := Color("#e74c64")
	b.box(Vector3(0,17.4,0),Vector3(1260,2.8,21),crimson,true)
	b.box(Vector3(0,19.1,0),Vector3(1260,.65,21.5),MILK)
	for i in range(-2,3):
		var x := 210.0*i - 30.0
		b.box(Vector3(x,3.47,0),Vector3(25,11.67,39),Color("#635975"))
		for side in [-12,12]:
			b.box(Vector3(x,44.55,side),Vector3(7.7,87.6,6.2),crimson)
			b.box(Vector3(x,87.1,side),Vector3(8.7,3.2,7.33),MILK)
			b.box(Vector3(x,91.8,side),Vector3(5.58,8.6,4.72),crimson)
			b.ellipsoid(Vector3(x,97.,side),Vector3.ONE*1.68,GOLD)
			if i==2: continue
			var prev := Vector3(x,87.,side)
			for j in 18:
				var f := (j+1.0)/18.0
				var point := Vector3(x+f*210,28. + 59.*pow(2.*f-1.,2.),side)
				b.beam(prev,point,1.28,1.31,crimson)
				b.beam(point,Vector3(point.x,18.3,float(side)*.8),.42,.42,crimson)
				prev=point
		for h in [42.0,65.0,82.0]:
			b.box(Vector3(x,h,0),Vector3(6.6,4.6,22),crimson,true)
	b.bake(self,"CivicSpan",false,false)

func _transit() -> void:
	var b := Batch.new()
	b.set_frame(Vector3(0,0,-84))
	b.box(Vector3(0,13.4,0),Vector3(746,1.1,8.37),INK,true)
	b.box(Vector3(0,13.84,0),Vector3(746,.36,8.45),SPRAY,true)
	for side in [-1,1]:
		b.box(Vector3(0,14.3,1.93*side),Vector3(746,.74,.92),DECK,true)
	for i in range(-4,4):
		var x := i*84.0 + 42
		for side in [-1,1]:
			var offset:float = 12.69*side
			b.box(Vector3(x,5.32,offset),Vector3(1.31,10.64,1.32),INK)
			b.box(Vector3(x,1.91,offset),Vector3(1.47,.53,1.43),GOLD)
			b.beam(Vector3(x,8.65,offset),Vector3(x,12.41,6.87*side),1.22,1.1,INK)
		b.box(Vector3(x,12.36,0),Vector3(1.44,.94,26.67),INK,true)
		b.box(Vector3(x,12.82,0),Vector3(1.59,.43,26.72),GOLD,true)
		if i in [-2,1]:
			blocks.billboard(b,b.transform(Vector3(0,10.21,0)),PI*.5,4 if i<0 else 6,.61)
			blocks.billboard(b,b.transform(Vector3(0,10.21,0)),-PI*.5,0 if i<0 else 3,.61)
		if i in [-4,3]:
			# Terminals on stilt piers. Trains slow naturally at the end of each run.
			b.box(Vector3(x,13.5,0),Vector3(66,1.65,24),MILK,true)
			b.box(Vector3(x,21.91,0),Vector3(66,1.47,24),MELON,true)
			for j in range(-3,4):
				for side in [-1,1]:
					b.box(Vector3(x+j*9.44,9.52,10.5*side),Vector3(.92,23.5,.92),INK)
	b.bake(self,"CrossTown")
	for lane in 2:
		var t := Batch.new()
		var col := CORAL if lane else BLUE
		for i in 4:
			var p := Vector3(i*12.98-19.47,0,0)
			t.box(p+Vector3.UP*.92,Vector3(12.31,1.83,2.74),col,true)
			t.box(p+Vector3.UP*1.03,Vector3(12.38,.33,2.78),GOLD,true)
			t.box(p+Vector3.UP*2.46,Vector3(12.23,1.64,2.62),INK,true)
			t.box(p+Vector3.UP*3.47,Vector3(12.38,.48,2.79),MILK,true)
			t.box(p+Vector3.UP*3.9,Vector3(6.1,.54,1.89),DECK,true)
			for j in 6:
				t.box(p+Vector3(j*2.29-5.73,2.44,0),Vector3(.27,1.83,2.71),col)
			if i<3:
				t.box(p+Vector3(6.47,1.63,0),Vector3(.94,2.92,2.02),INK,true)
		trams.append(t.bake(self,"CrossTownTrain"))

func _wind_farm() -> void:
	var b := Batch.new()
	for i in 7:
		var p := Vector3(339.+31.*sin(i*1.59),-2.4,i*86.-258)
		var top := p+Vector3.UP*(52.+11.63*sin(i*2.47))
		b.tube(p,top,2.47,1.18,MILK,8)
		b.tube(p,p+Vector3.UP*6.,3.12,2.93,INK,8)
		b.tube(p+Vector3.UP*6.,p+Vector3.UP*9.,2.52,2.43,GOLD,8)
		b.ellipsoid(top,Vector3(3.9,2.2,2.47),BLUE,10)
		var turbine := Batch.new()
		for j in 3:
			turbine.frame=Transform3D(Basis(Vector3.BACK, j*TAU/3.),Vector3.ZERO)
			turbine.beam(Vector3.ZERO,Vector3(0,6.,0),1.93,1.65,MILK)
			turbine.quad(Vector3(-1.,4.11,0),Vector3(2.63,6.11,0),Vector3(.6,24.,0),Vector3(-1.1,21.7,0),MILK)
			turbine.quad(Vector3(-1.,4.11,0),Vector3(-1.1,21.7,0),Vector3(.6,24.,0),Vector3(2.63,6.11,0),MILK)
			turbine.beam(Vector3(-.2,21.6,0),Vector3(-.6,24.38,0),1.27,.62,CORAL)
		turbine.ellipsoid(Vector3.ZERO,Vector3(2.43,2.43,2.69),GOLD,8)
		var blades:=turbine.bake(self,"Wind",false,false)
		blades.position=top+Vector3.LEFT*3.84
		propellers.append(blades)
	b.bake(self,"EastWind",false,false)

func animate(dt:float) -> void:
	clock+=dt
	for i in propellers.size():
		var roll := clock*(.57+i*.016)+i*.96
		propellers[i].basis = Basis(Vector3.UP,-1.35)*Basis(Vector3.BACK,roll)
	for i in trams.size():
		trams[i].position=Vector3(294.*sin(clock*.067-1.11+PI*i),14.66,-84.+(3.86*i-1.93))
	for i in boats.size():
		var yaw := int(i/3)*PI*.5
		var p := Vector3(-205.+i%3*188.+46.*sin(i+clock*.03), -2.37+.24*sin(clock*1.4+i*8.),339.+13.*sin(i))
		boats[i].position=p.rotated(Vector3.UP,yaw)
		boats[i].rotation=Vector3(sin(clock*.53+i)*.052,yaw+sin(i*2.74)*.53,sin(clock*.9+i*3.)*.03)

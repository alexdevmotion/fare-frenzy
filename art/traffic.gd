extends Node3D
## Static fleet bodies share their meshes across the boulevard. Each vehicle,
## including its tyres, trim and paint, takes one draw call per pass.
const Forms = preload("res://art/forms.gd")
const TRIM := Color("26223e")
const SKY := Color("6476a8")
const WINDOW := Color("373052")
const CREAM := Color("fff3dc")
const SILVER := Color("bac6dc")
static var fleet: Dictionary = {}


func setup(color: Color, style: int) -> void:
	var kind := posmod(style, 3)
	var key := Vector2i(color.to_rgba32(), kind)
	var model := MeshInstance3D.new()
	model.name = ["BeachRunner", "BakeryVan", "TownCar"][kind]
	if not fleet.has(key):
		var b := Forms.new()
		match kind:
			0: _roadster(b, color)
			1: _delivery(b, color)
			2: _sedan(b, color)
		_wheels(b, 1.43 if kind != 1 else 1.48)
		_bumpers(b, color, kind)
		fleet[key] = b.mesh(false, .62)
	model.mesh = fleet[key]
	add_child(model)


static func _wheels(b: Forms, distance: float) -> void:
	for s: float in [-1,1]:
		var axis := Vector3.RIGHT*s
		for z: float in [-distance, distance]:
			var p := Vector3(.80*s,.392,z)
			b.rod(p - axis*.092, p+axis*.194, .394, TRIM, 14)
			b.rod(p+axis*.194, p+axis*.208,.24,SILVER,10)
			b.rod(p+axis*.208,p+axis*.222,.16,TRIM,8)
			b.rod(p+axis*.222,p+axis*.231,.083,CREAM,8)


static func _bumpers(b: Forms, paint: Color, kind: int) -> void:
	var y := .68 if kind != 1 else .813
	var lamp := Color("fff8be")
	for side: float in [-1,1]:
		b.block(Vector3(0,.419,side*2.15),Vector3(1.927,.175,.205),TRIM)
		b.block(Vector3(0,.478,side*2.255),Vector3(1.85,.044,.024),SILVER)
		b.block(Vector3(0,.61,side*2.213),Vector3(.456,.151,.022),CREAM)
		b.block(Vector3(side*.631,y,2.18),Vector3(.477,.216,.075),TRIM)
		b.block(Vector3(side*.631,y,2.226),Vector3(.436,.174,.017),Color("ff2c48"))
		b.block(Vector3(side*.793,y+.048,2.24),Vector3(.098,.069,.021),Color("ffad3d"))
		b.block(Vector3(side*.919,.337,0), Vector3(.082,.081,2.32),paint.darkened(.24))
		b.block(Vector3(side*.946,.772,-.18), Vector3(.043,.047,.18),TRIM)
		b.block(Vector3(side*.996,1.04,-.686), Vector3(.184,.144,.123),TRIM)
		if kind == 2:
			for dx: float in [.55, .783]:
				b.rod(Vector3(side*dx,y,-2.14), Vector3(side*dx,y,-2.236),.111,lamp,10)
		else:
			b.block(Vector3(side*.63,y,-2.187),Vector3(.423,.208,.065),lamp)
	b.block(Vector3(0,.722,-2.19),Vector3(.741,.181,.052),TRIM)
	b.block(Vector3(0,.722,-2.218),Vector3(.71,.035,.01),SILVER)


static func _roadster(b: Forms, paint: Color) -> void:
	b.block(Vector3(0,.573,0),Vector3(1.85,.559,4.355),paint)
	b.tapered(Vector3(0,.85,0),Vector3(0,.927,0),Vector2(1.85,4.35),Vector2(1.674,4.15),paint)
	b.block(Vector3(0,.93,.205), Vector3(1.49,.032,1.764),TRIM)
	b.quad(Vector3(-.801,.926,-.891),Vector3(.801,.926,-.891),Vector3(.74,1.368,-.393),Vector3(-.74,1.368,-.393),WINDOW,Vector3.UP,SKY)
	b.quad(Vector3(-.801,.926,-.891),Vector3(.801,.926,-.891),Vector3(.74,1.368,-.393),Vector3(-.74,1.368,-.393),WINDOW,Vector3.DOWN,SKY)
	b.block(Vector3(0,1.367,-.393),Vector3(1.508,.046,.066),SILVER)
	for s: float in [-1,1]:
		b.rod(Vector3(.801*s,.912,-.89),Vector3(.74*s,1.367,-.393),.039,TRIM,5)
		b.block(Vector3(.396*s,1.082,.802),Vector3(.536,.287,.197),Color("8b3a42"))
		b.block(Vector3(.396*s,1.219,.844),Vector3(.344,.171,.172),Color("b14e48"))
		b.block(Vector3(.252*s,.932,1.6),Vector3(.145,.016,.904),CREAM)
		b.block(Vector3(.252*s,.932,-1.47),Vector3(.145,.016,1.139),CREAM)
		b.block(Vector3(.927*s,.612,0),Vector3(.023,.055,2.13),CREAM)
	b.egg(Vector3(-.4,1.104,.314),Vector3(.21,.262,.21),Color("ce8362"),8,4)
	b.egg(Vector3(-.4,1.241,.33),Vector3(.23,.159,.236),TRIM,8,4)


static func _delivery(b: Forms, paint: Color) -> void:
	b.block(Vector3(0,.676,0),Vector3(1.9,.762,4.37),paint)
	b.tapered(Vector3(0,1.057,0),Vector3(0,1.774,.147),Vector2(1.9,4.37),Vector2(1.75,3.966),CREAM)
	b.tapered(Vector3(0,1.766,.142),Vector3(0,1.916,.148),Vector2(1.79,4.005),Vector2(1.627,3.828),paint)
	b.quad(Vector3(-.876,1.121,-2.172),Vector3(.876,1.121,-2.172),Vector3(.808,1.705,-1.899),Vector3(-.808,1.705,-1.899),WINDOW,Vector3.FORWARD,SKY)
	for s: float in [-1,1]:
		b.quad(Vector3(.96*s,1.116,-1.998),Vector3(.96*s,1.116,-.853),Vector3(.905*s,1.71,-.853),Vector3(.905*s,1.71,-1.81),WINDOW,Vector3.RIGHT*s,SKY)
		b.block(Vector3(.929*s,1.365,.638),Vector3(.052,.37,2.218),paint)
		b.block(Vector3(.957*s,1.40,.638),Vector3(.015,.064,1.68),CREAM)
		b.block(Vector3(.424*s,1.392,2.185),Vector3(.71,.45,.04),WINDOW)
		b.block(Vector3(0,1.934,.96*s),Vector3(1.499,.082,.071), TRIM)
	b.block(Vector3(0,1.356,2.19),Vector3(.043,.86,.06),paint)
	# A longboard lashed to the roof.
	b.egg(Vector3(.204,2.014,.08),Vector3(.354,.066,1.874),Color("ff7838"),12,4)
	b.block(Vector3(.204,2.077,.08),Vector3(.1,.02,3.11),CREAM)
	b.rod(Vector3(.204,2.042,1.38),Vector3(.204,2.29,1.621),.092,TRIM,4,.02)


static func _sedan(b: Forms, paint: Color) -> void:
	b.block(Vector3(0,.61,0),Vector3(1.855,.64,4.362),paint)
	b.tapered(Vector3(0,.926,.225),Vector3(0,1.491,.211),Vector2(1.763,2.858),Vector2(1.495,1.613),WINDOW)
	b.tapered(Vector3(0,1.484,.211),Vector3(0,1.566,.217),Vector2(1.535,1.645),Vector2(1.391,1.556),paint)
	for s: float in [-1,1]:
		b.rod(Vector3(.895*s,.904,-1.226),Vector3(.749*s,1.49,-.593),.046,paint,5)
		b.rod(Vector3(.89*s,.904,1.713),Vector3(.749*s,1.49,1.005),.082,paint,5)
		b.rod(Vector3(.89*s,.924,.198),Vector3(.755*s,1.501,.183),.042,paint,5)
		b.block(Vector3(.934*s,.903,.086),Vector3(.032,.036,3.52),CREAM)
		b.block(Vector3(.934*s,.79,.961),Vector3(.026,.046,.186),TRIM)
		b.block(Vector3(.933*s,.535,.006),Vector3(.041,.062,2.17),TRIM)

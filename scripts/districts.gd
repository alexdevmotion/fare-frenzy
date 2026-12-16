extends RefCounted
## Each block is baked independently. Four-sided shopfronts and the upper
## floors are kept separate from the much smaller, distance-culled trim.
const Batch = preload("res://scripts/batch.gd")
const Streets = preload("res://scripts/streets.gd")
const SIGN_FONT = preload("res://fonts/BarlowCondensed-ExtraBold.ttf")
const INK := Color("#272846")
const MILK := Color("#ffefd4")
const CHERRY := Color("#ff475d")
const BEE := Color("#ffbf34")
const MINT := Color("#29dbc7")
const BLUE := Color("#296abe")
const SIDE := Color("#c5a4a2")
const GLASS := [Color("#316a94"), Color("#405484"), Color("#455aa3"), Color("#286a88"), Color("#253e72")]
const PALETTES := [
	[Color("#ffb992"), Color("#ff9c9b"), Color("#f8dea0"), Color("#83dcd4"), Color("#8ab2de")],
	[Color("#f5d1b3"), Color("#97bcdb"), Color("#a6accf"), Color("#79cae7"), Color("#b09ac8")],
	[Color("#f99977"), Color("#ffcd84"), Color("#f5746b"), Color("#ffc99d"), Color("#7db7b8")],
	[Color("#84c4ea"), Color("#78d8cd"), Color("#fdbc9d"), Color("#8099c7"), Color("#ffcc69")],
]
const STRIPES := [Color("#e14464"), Color("#2d9d9a"), Color("#0076aa"), Color("#ec772c"), Color("#91377f"), Color("#ee526c")]
const SHOPS := [
	"PALMA", "ON AIR!", "PIZZA OS", "LIDO", "DREAM MART", "¡HOLA!", "FRESH", "AUTO PILOT", "NOM NOM",
	"OAT BAR", "EAT LOCAL", "THE UPDATE", "FEE FEE", "TIP JAR", "HUMAN REPAIR", "YUM", "MORE ADS", "NICE!",
	"CLOUD TAX", "FUTURA", "ZEN BEANS", "TACO POP", "GELATO", "99¢", "HOTEL", "KOALA", "SUNSET", "ZIP",
]
const ADS := [
	["TOLLSTAR", "One more tiny fee.", Color("#772eb0")],
	["OCEAN+", "Water sold separately.", Color("#008bc2")],
	["SKIP AD", "Subscribe to keep walking.", Color("#f0476d")],
	["PREMIUM AIR", "Try breathing free for 7 days.", Color("#166b87")],
	["5 STARS!", "Or no lunch break.", Color("#e85a39")],
	["FAST LANE", "Now with surge pricing!", Color("#87479b")],
	["SUNSET", "Please accept all cookies.", Color("#ca465a")],
	["GO OUTSIDE", "Sponsored by your screen.", Color("#158a81")],
]
const BLADES := ["HOTEL","SURF","BINGO","PING","RUMBA","TAX","SOL","VINYL","PIER","CASH","FAIR","FOOD"]
var rng := RandomNumberGenerator.new()
var host: Node3D
var solids: StaticBody3D
var built := 0

func initialize(root: Node3D, collision: StaticBody3D) -> void:
	host = root
	solids = collision
	rng.seed = 6047360

func pick(list: Array):
	return list[rng.randi_range(0, list.size() - 1)]

func label(content: String, p: Vector3, yaw: float, w: float, h: float, tint: Color, far := 155.0) -> Label3D:
	var text := Label3D.new()
	text.name = "Sign"
	text.text = content
	text.font = SIGN_FONT
	text.font_size = 92
	text.outline_size = 0
	text.pixel_size = minf(h / 82.0, w / maxf(1, SIGN_FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x))
	text.modulate = tint
	text.position = p
	text.rotation.y = yaw
	text.double_sided = false
	text.no_depth_test = false
	text.shaded = false
	text.visibility_range_end = far
	text.visibility_range_end_margin = 8.0
	host.add_child(text)
	return text

func obstacle(center: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	collider.position = center
	solids.add_child(collider)

func spawn_block(cell: Vector2i) -> void:
	var center := Streets.lot_center(cell)
	var ground := Vector3(center.x, 0.0, center.y)
	var b := Batch.new()
	var fine := Batch.new()
	var base := Streets.BLOCK - Streets.HALF_ROAD * 2
	var open: bool = cell in Streets.OPEN
	b.box(ground + Vector3(0, 0.014, 0), Vector3(base,0.12,base), SIDE)
	if open:
		_plaza(b, fine, cell, ground)
	else:
		_sidewalk(b, fine, ground, base)
		if cell == Vector2i(-1,-3):
			_hall(b, fine, ground)
			obstacle(ground + Vector3.UP * 12.0, Vector3(48,24,46))
		else:
			var zone := 0 if cell.x == -3 or cell.y == 2 else 1
			if cell.y == 1 and cell.x > 0 or cell == Vector2i(-2,-1):
				zone = 2
			elif cell.x == 2 or cell.y == -3:
				zone = 3
			var heights: Array[float] = []
			for x in [-1, 1]:
				for z in [-1, 1]:
					var anchor := ground + Vector3(x,0,z) * 13.95
					var h := _building(b, fine, anchor, x, z, zone, cell)
					heights.append(h)
					obstacle(anchor + Vector3.UP * h * 0.5, Vector3(27.5, h, 27.5))
			if built % 3 == 0:
				var pos := ground + Vector3(-13.95, heights[0] + 4.5, -13.95)
				billboard(b, pos, (3 if cell.x % 2 == 0 else 2) * PI / 2.0, built % ADS.size())
	if not open and cell != Vector2i(-1,-3):
		_cantilevers(b,cell,ground)
	if not b.vertices.is_empty():
		b.bake(host, "Block_%d_%d" % [cell.x, cell.y])
	if not fine.vertices.is_empty():
		fine.bake(host, "StreetDetail", false, false, 125)
	built += 1

func _sidewalk(b, fine, p: Vector3, side: float) -> void:
	for i in 4:
		var rot := i * PI * 0.5
		b.set_frame(p, rot)
		fine.set_frame(p, rot)
		b.box(Vector3(0,0.062,side*0.5), Vector3(side + 0.1, 0.11, 0.24), MILK)
		for j in 17:
			fine.paint(Vector3(-30.0 + j * 3.75,0.082,29.3),0.04,3.8,Color("#bf968e"))
		for j in 3:
			var xp := j * 2.7 + 22.0
			fine.paint(Vector3(xp,0.122,side*0.5),2.3,0.25,CHERRY)
		if i % 2 == 0:
			_lamp(b,Vector3(-23,0,30.5))
			_bench(fine, Vector3(13.5,0.1,29.6))
		if i % 2 == 1:
			_cabinet(fine, Vector3(-11,0,29.5))
		if rng.randf() > 0.16:
			_palm(b,Vector3(21,0.1,29.95),rng.randf_range(6.6,10.6))
		if i == 2 or i == 0:
			_planter(b,Vector3(-8,0.1,30.2))
	b.reset()
	fine.reset()

func _lamp(b, p: Vector3) -> void:
	b.box(p + Vector3(0,0.62,0), Vector3(0.39,1.24,0.39), INK)
	b.box(p + Vector3(0,3.75,0), Vector3(0.16,7.5,0.16), Color("#495670"))
	b.beam(p + Vector3(0,6.8,0), p + Vector3(0,7.6,2.4), 0.15,0.15, INK)
	b.box(p + Vector3(0,7.59,2.7), Vector3(0.71,0.25,1.45), INK, true)
	b.box(p + Vector3(0,7.41,2.7), Vector3(0.6,0.16,1.3), BEE, true)
	b.box(p + Vector3(0,1.08,0), Vector3(0.4,0.22,0.4), BEE)

func _cabinet(b, p: Vector3) -> void:
	b.box(p + Vector3(0,1.1,0), Vector3(1.33,2.1,0.83), CHERRY)
	b.panel(p + Vector3(0,1.48,0.42),1.17,0.9,INK)
	b.panel(p + Vector3(0,0.49,0.42),0.84,0.2,INK)
	for i in 4:
		b.panel(p + Vector3(-0.385 + i*0.25,1.55,0.44),0.17,0.42,[MINT,BEE,MILK,CHERRY][i])

func _bench(b, p: Vector3) -> void:
	b.box(p + Vector3(0,0.49,0),Vector3(2.6,0.1,0.69),Color("#c56849"),true)
	for i in 2:
		b.box(p + Vector3(0,0.82+i*0.21,-0.28),Vector3(2.6,0.13,0.08),Color("#d87e47"))
	for x in [-1,1]:
		b.box(p + Vector3(x*1.1,0.27,0),Vector3(0.1,0.52,0.53), INK)
		b.box(p + Vector3(x*1.1,0.6,-0.29),Vector3(0.08,1.1,0.08), INK)

func _planter(b,p: Vector3) -> void:
	b.box(p+Vector3.UP*0.42,Vector3(3.0,0.84,1.1),Color("#eb9169"))
	b.box(p+Vector3.UP*0.8,Vector3(3.12,0.21,1.25),MILK)
	for i in 3:
		b.ellipsoid(p+Vector3(i-1,1.18,0),Vector3(.66,.65,.6),[Color("#119b7e"),Color("#7ebe4d"),Color("#58ae4e")][i],5,3)

func _palm(b, origin: Vector3, h: float) -> void:
	var lean := rng.randf_range(-1.75, 1.75)
	var root := origin + Vector3(lean * 0.32,h * 0.42,0.18)
	var bend := origin + Vector3(lean * 0.87,h * 0.81,0.21)
	var crown := origin + Vector3(lean, h, 0)
	b.tube(origin, root, .39, .235, Color("#99604e"), 7, false)
	b.tube(root, bend, .235, .19, Color("#bb7955"), 7, false)
	b.tube(bend, crown, .19, .22, Color("#bf8e53"), 7, false)
	b.tube(crown - Vector3.UP*0.65, crown, 0.28, 0.5, Color("#526136"), 6, false)
	var angle := rng.randf_range(0.0,2.0)
	var palm := [Color("#11916b"),Color("#169566"),Color("#3fab55"),Color("#5ab846")]
	for i in 11:
		angle += 2.39
		var dir := Vector3(cos(angle),0,sin(angle))
		var span := Vector3(dir.z,0,-dir.x)
		var upper := i > 6
		var tint: Color = palm[rng.randi_range(2,3) if upper else rng.randi_range(0,2)]
		var len := rng.randf_range(2.95,4.35) * clampf(h / 8.8, 0.79, 1.2)
		if upper:
			len *= 0.71
		var arc := 1.2 if upper else .52
		var mid := crown + dir * len * .49 + Vector3.UP * arc
		var tip := crown + dir * len + Vector3.UP * (rng.randf_range(0.22,1.02) if upper else rng.randf_range(-1.85,-0.68))
		var l := mid - span * .62 - Vector3.UP * .32
		var r := mid + span * .58 - Vector3.UP * .24
		var ridge := Vector3.UP + dir * .25
		b.tri(crown,mid,l,tint,ridge.normalized())
		b.tri(crown,r,mid,tint.lightened(.11),ridge.normalized())
		b.tri(mid,tip,l,tint,(ridge+dir*.42).normalized())
		b.tri(mid,r,tip,tint.lightened(.09),(ridge+dir*.42).normalized())
		b.tri(crown,l,tip,tint.darkened(.16),-Vector3.UP)
		b.tri(crown,tip,r,tint.darkened(.12),-Vector3.UP)

func _building(b, fine, anchor: Vector3, cx: int, cz: int, zone: int, cell: Vector2i) -> float:
	var tint: Color = pick(PALETTES[zone])
	var trim: Color = pick(STRIPES)
	var pane: Color = pick(GLASS)
	var tall := zone == 1
	var stories := rng.randi_range(3, 10) if tall else rng.randi_range(1, 5)
	var style := rng.randi_range(0, 3)
	if zone == 0:
		stories = rng.randi_range(1, 4)
		style = rng.randi_range(0, 2)
	if zone == 1 and absf(anchor.x) < 70 and absf(anchor.z) < 90:
		stories = rng.randi_range(7, 17)
		style = 3
	var level := 3.35
	var h := 5.4 + level * stories
	var width := 27.5
	var half := width * 0.5
	b.box(anchor + Vector3.UP * h / 2, Vector3(width, h, width), tint)
	b.box(anchor + Vector3.UP * 4.8, Vector3(width+0.96,.6,width+0.96),MILK,true)
	b.box(anchor + Vector3.UP * (h + 0.19), Vector3(width + .71,.38,width + .71),MILK,true)
	b.box(anchor + Vector3.UP * (h + .44), Vector3(width,.29,width),trim)
	b.box(anchor + Vector3.UP * (h + .78), Vector3(width-.9,.41,width-.9),Color("#ba9d9b"))
	var signs: int = posmod(cell.x * 17 + cell.y * 11 + cx * 3 + cz * 6 + 13, SHOPS.size())
	var corner := anchor+Vector3(cx,0,cz)*11.74
	# Cantilevered round rooms and stepped rooflines break up the angular grid.
	if (style == 0 and signs%2==1) or (style == 3 and signs%3==0):
		var top := corner + Vector3.UP*(h+1.93)
		b.tube(corner+Vector3.UP*5.22,top,3.98,3.98,pane.lightened(.11),16)
		for y in range(stories+1):
			var deck:=corner + Vector3.UP*(5.34+level*y)
			b.tube(deck,deck+Vector3.UP*.43,4.27,4.27,MILK,16,false)
			b.tube(deck+Vector3.UP*.43,deck+Vector3.UP*.74,4.04,4.04,trim,16,false)
		b.tube(top-Vector3.UP*.55,top,4.11,4.11,trim,16)
		b.tube(top,top+Vector3.UP*.28,4.37,4.37,MILK,16)
		b.tube(top+Vector3.UP*.28,top+Vector3.UP*1.73,3.14,3.14,tint,16)
	elif style==1:
		for i in range(3):
			b.box(corner+Vector3(-cx*i*.91,h+1.2,0),Vector3(.58,6.45-i*1.54,4.88),trim if i==1 else MILK,true)
	elif style==2 and signs%2==1:
		b.tube(corner+Vector3.UP*(h-.52),corner+Vector3.UP*(h+6.37),2.71,2.13,tint,8)
		b.tube(corner+Vector3.UP*(h+6.37),corner+Vector3.UP*(h+9.04),2.33,.06,trim,8)
	for axis in 2:
		var rot: float = (PI/2.0 * cx) if axis == 0 else (0.0 if cz > 0 else PI)
		b.set_frame(anchor,rot)
		fine.set_frame(anchor,rot)
		var face := half + .045
		# Wide storefront. Recessed plinths, tinted glass, reflected strips.
		b.panel(Vector3(0,2.04,face),25.7,3.92,pane.darkened(.29))
		b.panel(Vector3(0,1.11,face+.015),25.65,1.75,pane)
		b.panel(Vector3(0,0.32,face+.027),25.6,.48,INK)
		for i in 8:
			var x := -12.56 + i * 3.59
			fine.box(Vector3(x,1.94,face+.06),Vector3(.16,3.8,.15),MILK)
		fine.panel(Vector3(0,1.48,face+.035),3.29,2.84,INK)
		fine.panel(Vector3(0,1.6,face+.055),2.93,2.54,pane)
		fine.panel(Vector3(0,1.5,face+.066),.1,2.96,MILK)
		if (axis + signs) % 3 != 2:
			b.box(Vector3(0,3.98,face+.29),Vector3(25.95,1.28,.61),trim,true)
			if axis == 0 or built % 2 == 0:
				var word: String = SHOPS[(signs + axis * 7) % SHOPS.size()]
				label(word, b.transform(Vector3(0,4.01,face+.65)), rot, 15,1.27,MILK,122)
			for j in [-1,1]:
				b.panel(Vector3(10.85*j,4.02,face+.64),3.0,.22,BEE)
		else:
			# Striped fabric canopies arc out over the sidewalk.
			var seg := 25.2 / 21
			for i in 21:
				var x := -12.6 + i * seg
				var c := MILK if i % 2 == 0 else trim
				b.quad(Vector3(x,4.3,face),Vector3(x+seg,4.3,face),Vector3(x+seg,3.59,face+1.65),Vector3(x,3.59,face+1.65),c,Vector3(0,.92,.4))
				b.panel(Vector3(x+seg*.5,3.4,face+1.65),seg,.4,c)
		# Architecture varies between deco terraces, ribbon windows,
		# punched windows and reflective towers with vertical fins.
		if style == 3:
			b.panel(Vector3(0,(h+5.25)*.5,face),26.47,h-5.3,pane)
			for i in 6:
				var x := -11.0 + i*4.4
				b.panel(Vector3(x,(h+5.3)*.5,face+.03),4.15,h-5.3,pane.lightened(.07 + .041 * (i % 3)))
			for i in 7:
				var x := -13.15 + i*4.38
				b.box(Vector3(x,(h+5.3)*.5,face+.18),Vector3(.3,h-5.0,.37),tint.lightened(.15))
		for y in stories:
			var mid := 6.93 + level*y
			if style == 3:
				b.panel(Vector3(0,mid - 1.4,face+.08),26.46,.23,pane.darkened(.24))
				continue
			if style == 0 or style == 1:
				var start := -10.26
				b.panel(Vector3(0,mid,face),24.94,2.17,pane)
				b.panel(Vector3(0,mid-.64,face+.015),24.94,.77,pane.lightened(.18))
				for i in 5:
					var v := start + 5.14*i
					fine.panel(Vector3(v,mid,face+.035),.13,2.17,MILK)
					if i < 4:
						b.panel(Vector3(v+2.55,mid,face+.034),.65 if style == 0 else 1.48,2.19,tint)
				if style == 0:
					b.box(Vector3(0,mid-1.24,face+.39),Vector3(25.6,.22,1.09),MILK,true)
					b.panel(Vector3(0,mid-.51,face+.97),25.3,.13,trim)
					for i in 10:
						fine.panel(Vector3(-12.42 + i*2.76,mid-.87,face+.96),.11,.7,MILK)
				else:
					b.box(Vector3(0,mid+1.1,face+.22),Vector3(25.53,.21,.65),MILK,true)
			else:
				for x in 6:
					var v := -10.79 + x*4.31
					var glass := pane.lightened(.15) if (x + y + axis) % 4 == 0 else pane
					b.panel(Vector3(v,mid,face),2.79,2.14,glass)
					fine.panel(Vector3(v,mid+.34,face+.025),2.79,.11,MILK)
					b.panel(Vector3(v,mid-1.1,face+.02),3.08,.17,MILK)
		if (signs+axis)%5 == 1:
			var blade:Vector3 = b.transform(Vector3(4.62*cx*cz,8.85,face+2.42))
			_blade(b, blade, rot, signs+axis*11+posmod(cell.y,4))
		if (signs+axis)%7 == 4 and h>=12.0:
			billboard(b,b.transform(Vector3(0,8.79,face+1.05)),rot,posmod(signs+cell.y+axis*2,ADS.size()),.84)
		if style == 1:
			b.box(Vector3(-10.25,(h+5.3)*.5,face+.3),Vector3(1,h-5.1,.8),trim)
	# Rooftop air conditioners, antennae and penthouses break up the skyline.
	b.reset()
	fine.reset()
	var roof := anchor + Vector3.UP*(h+1)
	b.box(roof + Vector3(-3.2,1.35,1),Vector3(9.4,2.7,8.5),tint.darkened(.11))
	b.box(roof + Vector3(-3.2,2.77,1),Vector3(9.74,.34,8.84),MILK)
	if tall and style == 3:
		b.box(roof+Vector3(0,4.6,0),Vector3(19,8.3,19),pane.lightened(.15))
		b.box(roof+Vector3(0,8.7,0),Vector3(19.2,.51,19.2),trim)
		b.tube(roof+Vector3.UP*8.6,roof+Vector3.UP*21.6,.4,.14,MILK,5)
		b.ellipsoid(roof+Vector3.UP*21.6,Vector3.ONE*.46,CHERRY,5,3)
	else:
		for i in 2:
			b.box(roof+Vector3(7,.86,-5+i*4),Vector3(3.6,1.67,2.7),Color("#d3d5d9"))
		if (cell.x + cx + cz) % 3 == 0:
			b.tube(roof+Vector3.UP*2.67,roof+Vector3.UP*8.75,.22,.07,INK,5)
			b.box(roof+Vector3(1.63,7.53,0),Vector3(3.2,1.71,.12),trim,true)
	return h

func _blade(b, p:Vector3, yaw:float, i:int) -> void:
	var old:Transform3D = b.frame
	var title:String=BLADES[i%BLADES.size()]
	var tint:Color=[Color("#fb3b63"),Color("#23bfbc"),Color("#4956c8"),Color("#fd7c2d")][i%4]
	var words := ""
	for k in title.length():
		if k: words+="\n"
		words+=title[k]
	var height:=title.length()*1.7+.66
	b.set_frame(p,yaw)
	b.box(Vector3.ZERO,Vector3(.49,height+.55,2.36),INK,true)
	b.box(Vector3(0,height*.5+.32,0),Vector3(.72,.31,2.54),BEE,true)
	b.box(Vector3(0,-height*.5-.3,0),Vector3(.72,.28,2.51),BEE,true)
	for j in [-1,1]:
		b.box(Vector3(0,j*height*.28,-1.7),Vector3(.26,.26,2.1),INK,true)
		var heading:float=yaw+PI*.5*j
		b.set_frame(p,heading)
		b.panel(Vector3(0,0,.26),1.99,height,tint)
		var text:=label(words,b.transform(Vector3(0,0,.29)),heading,1.97,1.77,MILK,193)
		text.pixel_size=1.65/105.0
		text.line_spacing=-7.
		b.set_frame(p,yaw)
	b.frame=old

func _cantilevers(b, cell:Vector2i, ground:Vector3) -> void:
	# Project a street-facing billboard over selected sidewalks, keeping its
	# back clear for the next block. Signs stay above the maximum taxi arc.
	var sites:Dictionary={
		Vector2i(-3,2):[0.,2], Vector2i(-3,0):[0.,1], Vector2i(-3,-2):[0.,0],
		Vector2i(1,-2):[PI,4], Vector2i(0,0):[PI,5], Vector2i(-1,1):[PI,6],
		Vector2i(-2,-3):[PI*.5,3], Vector2i(1,-3):[PI*.5,0],
		Vector2i(-1,-1):[-PI*.5,2], Vector2i(2,0):[-PI*.5,1],
		Vector2i(0,2):[PI,7], Vector2i(2,2):[-PI*.5,3],
	}
	if not sites.has(cell): return
	var spec:Array=sites[cell]
	var yaw:float=spec[0]
	b.set_frame(ground,yaw)
	var left := -34.04
	var origin := Vector3(left,9.07,-20.3)
	b.box(Vector3(-29.83,7.74,-21.04),Vector3(10.49,.47,.71),INK,true)
	b.box(Vector3(-29.83,10.69,-21.04),Vector3(10.49,.47,.71),INK,true)
	billboard(b,b.transform(origin),yaw,spec[1],.624,true)
	b.reset()

func billboard(b, pos: Vector3, yaw: float, i: int, s := 1.0, both:=false) -> void:
	var old: Transform3D = b.frame
	var ad: Array = ADS[i%ADS.size()]
	b.set_frame(pos,yaw)
	b.box(Vector3(0,0,-.28)*s,Vector3(20.24,7.2,.55)*s,INK,true)
	b.panel(Vector3(0,0,.03)*s,19.6*s,6.52*s,ad[2])
	b.panel(Vector3(0,-2.36,.063)*s,19.59*s,1.86*s,INK)
	label(ad[0], b.transform(Vector3(0,.78,.099)*s), yaw,18.3*s,4.45*s,MILK,265)
	label(ad[1], b.transform(Vector3(0,-2.27,.1)*s), yaw,18*s,1.65*s,BEE,195)
	if both:
		var back:Array = ADS[(i+3)%ADS.size()]
		b.set_frame(b.transform(Vector3(0,0,-.55)*s),yaw+PI)
		b.panel(Vector3(0,0,.03)*s,19.6*s,6.52*s,back[2])
		b.panel(Vector3(0,-2.36,.063)*s,19.59*s,1.86*s,INK)
		label(back[0], b.transform(Vector3(0,.78,.099)*s),yaw+PI,18.3*s,4.45*s,MILK,235)
		label(back[1], b.transform(Vector3(0,-2.27,.1)*s),yaw+PI,18*s,1.65*s,BEE,165)
	else:
		for x in [-7,7]:
			b.box(Vector3(x,-3.85,-.37)*s,Vector3(.34,2.7,.34)*s,INK)
	b.frame = old

func _hall(b, fine, p: Vector3) -> void:
	b.set_frame(p,PI)
	b.box(Vector3(0,9,0),Vector3(46,18,42),Color("#ffd595"))
	for j in 6:
		b.box(Vector3(0, j*.25 + .22, 23),Vector3(48-j, .4,10.0-j*1.1),MILK)
	for i in 9:
		var x := -20.0+i*5.0
		b.panel(Vector3(x,8.35,21.03),3.7,10.35,Color("#385e7c"))
		b.tube(Vector3(x,1.71,23.1),Vector3(x,13.71,23.1),1.25,1.01,MILK,10)
		b.box(Vector3(x,13.7,23.1),Vector3(2.7,1,2.7),BEE)
	b.box(Vector3(0,15.92,22.0),Vector3(48.4,4.0,6.4),INK,true)
	label("PORT  SOL    •    CITY  HALL",b.transform(Vector3(0,15.9,25.25)),PI,42,3.85,MILK,260)
	b.box(Vector3(0,18.6,0),Vector3(49.5,1.2,50.9),MILK)
	b.tube(Vector3(0,18,0),Vector3(0,25,0),13,12,Color("#32afa6"),14)
	b.ellipsoid(Vector3(0,25,0),Vector3(12.05,9.5,12.05),Color("#5ad9b7"),14,6)
	b.tube(Vector3(0,34,0),Vector3(0,40,0),.28,.27,INK)
	b.box(Vector3(2.17,38.8,0),Vector3(4.29,2.26,.15),CHERRY)
	b.reset()
	_palm(fine,p+Vector3(25,0,20),9.2)
	_palm(fine,p+Vector3(-25,0,20),9.8)

func _plaza(b, fine, id: Vector2i, p: Vector3) -> void:
	# Two diagonal through streets cross each plaza. The brightly painted
	# corners act as islands, leaving the full centre open for drifting.
	b.paint(p+Vector3.UP*.096,63,63,Color("#8c93a2"))
	var is_park := id == Vector2i(-1,0)
	for i in 4:
		var yaw := i*PI*.5
		b.set_frame(p,yaw)
		fine.set_frame(p,yaw)
		var side := Color("#f2c487") if is_park else Color("#81c571")
		b.tri(Vector3(0,.11,11),Vector3(-19,.11,30),Vector3(19,.11,30),side,Vector3.UP)
		b.tri(Vector3(0,.115,16),Vector3(-10,.115,26),Vector3(10,.115,26),Color("#fa6b6d") if is_park else Color("#4bb270"),Vector3.UP)
		_palm(b,Vector3(5,0,25),7.3)
		_palm(b,Vector3(-5,0,25),8.35)
		if i%2 == 0:
			_bench(fine,Vector3(0,.16,25))
		var dir := Vector3(.707,0,.707)
		var cross := Vector3(-.707,0,.707)
		for j in 9:
			var foot := dir * (4+j*4.67)
			var ao := foot + cross * 5 + Vector3.UP * .145
			var bo := foot + cross * 4.4 + Vector3.UP * .145
			b.quad(ao,bo,bo+dir*3.35,ao+dir*3.35,MILK,Vector3.UP)
	b.reset()
	fine.reset()

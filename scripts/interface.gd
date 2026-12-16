extends Control
## Canvas HUD and menus. A single logical 1440 x 810 coordinate system also
## supplies the hit rectangles for mouse, touch and accessibility navigation.
const Streets = preload("res://scripts/streets.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
const DISPLAY = preload("res://fonts/BarlowCondensed-ExtraBold.ttf")
const TEXT = preload("res://fonts/Barlow-Bold.ttf")
const COVER = preload("res://art/cover.webp")
const FACES = [
	preload("res://art/jo.webp"), preload("res://art/nico.webp"),
	preload("res://art/mei.webp"), preload("res://art/rafa.webp"),
	preload("res://art/ida.webp"), preload("res://art/sol.webp"),
]
const INK := Color("#121638")
const DEEP := Color("#090d28")
const PANEL := Color("#191b3bf4")
const BLACK := Color("#070c22")
const PAPER := Color("#fff9df")
const WHITE := Color("#ffffff")
const GOLD := Color("#ffcd20")
const ORANGE := Color("#ff8236")
const RED := Color("#fe4b65")
const MINT := Color("#25f9db")
const LILAC := Color("#c7b1ff")
const LIGHT := Color("#bed0e6")
const FADE := Color("#11122acc")
const BASE := Vector2(1440,810)

var game
var buttons := {}
var factor := 1.0
var origin := Vector2.ZERO
var matrix := Transform2D.IDENTITY
var now := 0.0
var bus: Dispatch

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func hit(point:Vector2) -> String:
	var p := (point-origin)/factor
	for key in buttons:
		if buttons[key].has_point(p):
			return key
	return ""

func _rect(x:float,y:float,w:float,h:float,fill:Color) -> void:
	draw_rect(Rect2(x,y,w,h),fill)

func _stroke(p:Vector2,q:Vector2,color:Color,width:float) -> void:
	draw_line(p,q,color,width,true)

func _stripe(x:float,y:float,w:float,h:float,c:Color,slant:=12.0) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x+slant,y),Vector2(x+w,y),Vector2(x+w-slant,y+h),Vector2(x,y+h)]),c)

func _plate(x:float,y:float,w:float,h:float,c:Color,slant:=12.0) -> void:
	_stripe(x-3,y+1,w+7,h+6,BLACK,slant)
	_stripe(x-2,y-2,w+4,h+4,BLACK,slant)
	_stripe(x,y,w,h,c,slant)

func _word(s:String,x:float,y:float,px:int,color:Color,align:=0,maxw:=0.0,face:Font=DISPLAY,ink:=0) -> void:
	var w := face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if maxw>0 and w>maxw:
		px = maxi(10,int(px*maxw/w))
		w = face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var point := Vector2(roundf(x-w*(align*.5)),roundf(y))
	if ink:
		draw_string_outline(face,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink,BLACK)
	draw_string(face,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _copy(s:String,x:float,y:float,w:float,px:int,c:Color,spacing:float,align:=0) -> float:
	var line := ""
	for token in s.split(" "):
		var next := token if line.is_empty() else line+" "+token
		if TEXT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w and not line.is_empty():
			_word(line,x,y,px,c,align,w,TEXT)
			line = token
			y += spacing
		else:
			line = next
	_word(line,x,y,px,c,align,w,TEXT)
	return y

func _badge(text:String,x:float,y:float,w:float,bg:Color=GOLD,fg:Color=INK) -> void:
	_stripe(x,y,w,34,bg,8)
	_word(text,x+w*.5,y+25,23,fg,1,w-20)

func _checker(x:float,y:float,cell:float,cols:int,rows:int,c:Color) -> void:
	for i in cols:
		for j in rows:
			if (i+j)%2 == 0:
				_rect(x+cell*i,y+cell*j,cell+.25,cell+.25,c)

func _chevron(x:float,y:float,h:float,tint:Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-h),Vector2(x+h*.73,y-h),Vector2(x+h*1.35,y),Vector2(x+h*.73,y+h),Vector2(x,y+h),Vector2(x+h*.62,y)]),tint)

func _pick(id:String,box:Rect2) -> bool:
	buttons[id] = box
	return game.down == id or (game.hover == id if game.hover != "" else game.focus == id)

func _button(id:String,label:String,x:float,y:float,w:float,h:float=60.0,small:=false) -> void:
	var hot := _pick(id,Rect2(x,y,w,h))
	var offset := 6.0 if hot else 0.0
	if game.down == id:
		y += 3
	var tint := GOLD if hot else PAPER
	_plate(x+offset,y,w,h,tint,h*.17)
	if hot:
		_stripe(x+offset+3,y+h-5,w-h*.17-4,5,ORANGE,1)
	var px := int(h*.60) if not small else int(h*.55)
	if small:
		_word(label,x+offset+w*.5,y+h*.695,px,INK,1,w-21)
	else:
		_word(label,x+offset+29,y+h*.704,px,INK,0,w-90)
		_chevron(x+offset+w-47,y+h*.5,h*.194,INK)

func _avatar(id:int,x:float,y:float,size_px:float,border:=4.0) -> void:
	_rect(x-border,y-border,size_px+border*2,size_px+border*2,BLACK)
	draw_texture_rect(FACES[id],Rect2(x,y,size_px,size_px),false)
	_rect(x,y+size_px-4,size_px,4,Streets.COLOR[id])

func _title_word(s:String,x:float,y:float,px:int,fill:Color) -> void:
	var pt := Vector2(x,y)
	for layer in [9,6,3,0]:
		var color := BLACK if layer == 0 or layer == 9 else RED
		draw_string_outline(DISPLAY,pt+Vector2(-layer*.55,layer*1.64),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,21 if layer==9 else 14,color)
	draw_string(DISPLAY,pt+Vector2(0,8),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("#d32d56"))
	draw_string(DISPLAY,pt+Vector2(0,4),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ORANGE)
	draw_string(DISPLAY,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,fill)

func _cover() -> void:
	var rect := Rect2(-origin/factor,size/factor)
	var ratio := maxf(rect.size.x/COVER.get_width(),rect.size.y/COVER.get_height())
	var d := COVER.get_size()*ratio
	draw_texture_rect(COVER,Rect2(rect.get_center()-d*.5,d),false)

func _title() -> void:
	_cover()
	var xf := Transform2D(Vector2(1,-.078),Vector2(-.152,1),Vector2(95,65))
	draw_set_transform_matrix(matrix*xf)
	_stripe(-37,45,87,10,INK,3)
	_stripe(-57,67,113,13,INK,4)
	_stripe(-39,95,89,13,INK,4)
	_title_word("FARE",0,129,177,PAPER)
	_title_word("FRENZY",0,269,184,GOLD)
	_rect(335,31,126,91,BLACK)
	_checker(338,35,20.0,6,4,PAPER)
	_stripe(46,292,401,42,INK)
	_word("THE LAST SHIFT IN PORT SOL",244,322,29,PAPER,1,365)
	draw_set_transform_matrix(matrix)
	_title_button("story","LAST SHIFT","STORY   /   6 RIDERS",33,435,0)
	_title_button("rush","RUSH HOUR","TIMED   /   HIGH SCORE",33,521,1)
	_title_button("free","FREE RIDE","EXPLORE   /   NO CLOCK",33,607,2)
	_button("help","HOW TO PLAY",74,711,153,48,true)
	_button("garage","GARAGE",239,711,117,48,true)
	_button("sound","SOUND  "+("OFF" if game.muted else "ON"),368,711,131,48,true)

func _garage() -> void:
	var finishes: Array = game.Garage.Cab.FINISHES
	var full := Rect2(-origin/factor,size/factor)
	draw_rect(full,DEEP)
	draw_texture_rect(game.shop.get_texture(),Rect2(355,0,1085,810),false)
	_stripe(-130,-12,573,850,MINT,78)
	_stripe(-135,-12,573,850,INK,78)
	_badge("PORT SOL   /   CUSTOMS",48,41,240,MINT)
	_word("GARAGE",47,162,100,PAPER)
	_word("CAB FINISH",50,214,29,LIGHT)
	_word("FREE",372,214,29,MINT,2)
	for i in finishes.size():
		var entry: Array = finishes[i]
		var y := 243.0+i*65
		var x := 46.0-i*2.7
		var hot := _pick("color%d" % i,Rect2(x,y,327,53))
		var active: bool = game.finish==i
		var tint := GOLD if hot else PAPER if active else Color("313956")
		_plate(x,y,327,53,tint,10)
		_stripe(x+8,y+4,68,45,INK,9)
		_stripe(x+10,y+6,64,41,Color(entry[1]),9)
		_stripe(x+45,y+6,13,41,Color(entry[4]),8)
		_word(entry[0].to_upper(),x+84,y+37,30,INK if active or hot else PAPER,0,180)
		if active:
			_stroke(Vector2(x+278,y+27),Vector2(x+286,y+35),INK,5)
			_stroke(Vector2(x+285,y+35),Vector2(x+302,y+17),INK,5)
		elif hot:
			_chevron(x+281,y+26,10,INK)
	_button("back","DONE",34,682,290,64)
	_plate(490,42,311,69,BLACK)
	_word("SOL",515,94,56,PAPER)
	_word("86",596,94,56,GOLD)
	_word("CITY CAB",773,89,29,MINT,2)
	_plate(1064,53,318,51,INK)
	_word("NO PAINT SUBSCRIPTION",1222,88,26,PAPER,1,285)
	_stripe(703,720,426,51,INK)
	var tip := "DRAG TO ROTATE"
	if game.pad: tip = "A  APPLY    /    B  BACK"
	elif game.calm: tip = "DRAG TO ROTATE   /   ESC  BACK"
	_word(tip,916,755,25,PAPER,1,382)
	_checker(719,733,9,4,3,GOLD)
	_checker(1074,733,9,4,3,GOLD)

func _title_button(id:String,title:String,note:String,x:float,y:float,i:int) -> void:
	x += 51
	var w := 431.0
	var hot := _pick(id,Rect2(x,y,w,70))
	if hot:
		x += 12.0
	var active := GOLD if hot else PAPER
	_plate(x,y,w,70,active,15)
	_stripe(x+6,y+4,75,62,INK,13)
	_mode_icon(i,Vector2(x+42,y+35),active)
	_word(title,x+93,y+36,36,INK,0,293)
	var line := note
	if i==0 and not game.checkpoint.is_empty():
		line="CONTINUE   /   FARE %d OF 6" % (int(game.checkpoint.rides)+1)
	elif i>0 and game.records[i]>0:
		line += "   •   $%d" % game.records[i]
	_word(line,x+94,y+58,16,Color("#614062"),0,283,TEXT)
	if hot:
		_chevron(x-54+sin(now*6)*4,y+35,20,INK)
		_chevron(x-37+sin(now*6)*4,y+35,20,INK)
	_chevron(x+w-55,y+34,14,INK)

func _mode_icon(i:int,p:Vector2,c:Color) -> void:
	match i:
		0:
			_stroke(p+Vector2(-14,-16),p+Vector2(-14,17),c,3.8)
			_checker(p.x-13,p.y-17,7.0,4,3,c)
		1:
			draw_arc(p+Vector2(0,2),13.3,0,TAU,32,c,3.5,true)
			_stroke(p+Vector2(-5,-17),p+Vector2(5,-17),c,4)
			_stroke(p+Vector2(0,-14),p+Vector2(0,-10),c,3)
			_stroke(p+Vector2(0,2),p+Vector2(7,-6),c,3.7)
		2:
			var shape := PackedVector2Array()
			for j in 35:
				var a := j * TAU / 34.0
				shape.append(p+Vector2(18*sin(a),9*sin(a*2)))
			draw_polyline(shape,c,4.0,true)

func _brief() -> void:
	_cover()
	_rect(-origin.x/factor,-origin.y/factor,size.x/factor,size.y/factor, Color("#0e122c58"))
	_plate(53,61,765,684,PANEL,42)
	_badge("PORT SOL    /    08:00",125,109,218)
	_word("LAST SHIFT",117,235,104,PAPER)
	_copy("Tollstar just bought our streets. At sunset, every turn becomes a monthly subscription.",119,294,567,29,PAPER,36)
	_copy("Take six locals to the public vote. Brake inside each ring and beat the fare clock to keep Port Sol moving.",119,399,570,25,LIGHT,33)
	for i in 6:
		_avatar(i,116+i*94,499,80)
		if i<game.checkpoint.get("rides",0):
			_badge("DONE",113+i*94,551,86,MINT)
	if game.checkpoint.is_empty():
		_button("continue","START SHIFT",103,625,396,65)
	else:
		_button("continue","RESUME",103,625,237,65)
		_button("fresh","RESTART",355,625,187,65,true)
	_button("back","BACK",559,625,125,65,true)

func _shade() -> void:
	_rect(-origin.x/factor,-origin.y/factor,size.x/factor,size.y/factor,Color("#070a25ae"))

func _help() -> void:
	if game.before_help == "title":
		_cover()
	_shade()
	_plate(139,45,1162,704,PANEL,27)
	_badge("DRIVER’S HANDBOOK",220,91,242)
	_word("HOW TO PLAY",213,202,75,PAPER)
	_word("Brake in the gold ring for pickup, then take your rider to the mint ring.",218,246,25,PAPER,0,1010,TEXT)
	var rows := [
		["ACCELERATE   /   BRAKE & REVERSE","W / S   or   ↑ / ↓","RT / LT"],
		["STEER","A / D   or   ← / →","LEFT STICK"],
		["DRIFT   /   BOOST","SPACE + STEER   /   SHIFT","X + STEER   /   RB"],
		["NEXT RIDER   /   HORN","E   /   F","LB   /   L3"],
		["RESET CAR   /   CAMERA","R   /   C","Y   /   D-PAD UP"],
		["CITY MAP   /   PAUSE","TAB   /   ESC","VIEW   /   START"],
	]
	_word("ACTION",220,304,21,GOLD)
	_word("KEYBOARD",713,304,21,GOLD,1)
	_word("CONTROLLER",1071,304,21,GOLD,1)
	for i in rows.size():
		var y := 345.0+42*i
		_rect(214,y-31,1002,1.3,Color("#556181"))
		_word(rows[i][0],219,y,26,PAPER,0,395)
		_word(rows[i][1],713,y,24,MINT,1,303)
		_word(rows[i][2],1071,y,24,LILAC,1,255)
	_copy("Close calls, clean landings and long slides refill boost. Chain tricks for tips. Honk to clear traffic.",216,616,652,22,LIGHT,29)
	_button("back","GOT IT!",900,594,291,67)

func _pause() -> void:
	_shade()
	_plate(343,37,754,727,PANEL,25)
	_badge("OFF THE CLOCK",435,78,194)
	_word("PAUSED",429,178,78,PAPER)
	_word(Streets.district(game.cab.at()).to_upper(),994,167,25,MINT,2,274)
	_button("resume","RESUME",426,209,585,65)
	_button("map","CITY MAP",426,299,282,57,true)
	_button("help","HOW TO PLAY",724,299,283,57,true)
	_button("reset","RESET CAR",426,376,282,56,true)
	_button("view","CAMERA  "+("FAR" if game.rig.wide else "NEAR"),724,376,283,56,true)
	_button("route","GUIDE  "+("ON" if game.beacons.show_path else "OFF"),426,452,282,56,true)
	_button("motion","MOTION  "+("LOW" if game.calm else "FULL"),724,452,283,56,true)
	_button("sound","SOUND  "+("OFF" if game.muted else "ON"),426,528,282,56,true)
	_button("retry","RETRY LEG" if bus.mode==0 else "RESTART",724,528,283,56,true)
	_button("quit","BACK TO TITLE",424,627,585,62)
	_word("P / ESC   RESUME       •       M   SOUND       •       F11   FULL SCREEN",717,732,19,LIGHT,1,625)

func _confirm() -> void:
	_shade()
	_plate(353,245,735,319,PANEL,18)
	_word("END THIS SHIFT?",720,343,69,PAPER,1)
	var warning := "Finished story legs stay unlocked." if bus.mode==0 else "Your best score is saved on this device."
	_word(warning,720,389,24,LIGHT,1,640,TEXT)
	_button("back","KEEP DRIVING",436,443,297,60,true)
	_button("leave","LEAVE",757,443,232,60,true)

func _end() -> void:
	_shade()
	var won := bus.phase==Dispatch.WIN
	var rush := bus.mode==Dispatch.SPRINT
	var head := "STREETS ARE FREE!" if won else "SHIFT COMPLETE" if rush else "FARE MISSED!"
	var accent := MINT if won else GOLD if rush else RED
	_plate(211,82,1018,635,PANEL,42)
	_badge("PORT SOL    /    "+("FINAL EDITION" if won else "SHIFT REPORT"),337,134,323,accent)
	_word(head,321,267,95,PAPER,0,807)
	var news := "The vote passes. Tollstar packs up its gates. Tomorrow's commute is free for everyone." if won else "Shift over. You keep every tip. Think you can squeeze in another fare?" if rush else "Your rider ran out of time. Retry this leg with all earlier deliveries intact."
	_copy(news,327,317,775,26,LIGHT,32)
	if won:
		for i in 6:
			_avatar(i,325+i*75,392,66)
	else:
		_word("%d   FARES    /    %d   GOLD    /    %d×   BEST CHAIN" % [bus.rides,bus.gold,bus.best_chain],329,436,30,accent,0,516)
	_word("$%d" % bus.cash,1103,448,78,GOLD,2,311)
	_rect(319,487,787,3,Color("#47516e"))
	_word("NEW RECORD" if game.new_best else "PERSONAL BEST",327,533,30,accent)
	_word("$%d" % game.records[bus.mode],1102,533,35,PAPER,2)
	_button("retry","PLAY AGAIN" if won or rush else "RETRY LEG",308,584,403,66)
	_button("home","BACK TO TITLE",737,584,353,66,true)

func _mapline(a:Vector2,b:Vector2,bounds:Rect2,c:Color,w:float) -> void:
	var diff := b-a
	var lo := 0.0
	var hi := 1.0
	for axis in 2:
		if absf(diff[axis])<.0001:
			if a[axis]<bounds.position[axis] or a[axis]>bounds.end[axis]: return
		else:
			var s := (bounds.position[axis]-a[axis])/diff[axis]
			var e := (bounds.end[axis]-a[axis])/diff[axis]
			lo=maxf(lo,minf(s,e))
			hi=minf(hi,maxf(s,e))
	if lo<hi:
		_stroke(a+diff*lo,a+diff*hi,c,w)

func _arrow(p:Vector2,angle:float,r:float,c:Color) -> void:
	var points := PackedVector2Array()
	for v in [Vector2(0,-1),Vector2(.74,.83),Vector2(0,.52),Vector2(-.74,.83)]:
		points.append(p+v.rotated(angle)*r)
	draw_colored_polygon(points,c)

func _land(rotation:Transform2D, box:Rect2, extent:float, color:Color) -> void:
	# Clip the rotated land to the map. This leaves the actual sea in view
	# when the cab is cruising around the perimeter of the island.
	var corner:=Vector2.ONE*extent
	var inside := PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
	var coast := PackedVector2Array([rotation*(-corner),rotation*Vector2(extent,-extent),
		rotation*corner,rotation*Vector2(-extent,extent)])
	for polygon in Geometry2D.intersect_polygons(inside,coast):
		if polygon.size()>=3:
			draw_colored_polygon(polygon,color)

func _landmarks(rotation:Transform2D,box:Rect2,big:bool) -> void:
	var inside := box.grow(-14)
	var wheel:Vector2 = rotation*Vector2(-277,64)
	if inside.has_point(wheel):
		draw_circle(wheel,10,DEEP)
		draw_arc(wheel,8,0,TAU,19,LILAC,2.4,true)
		for i in 4:
			var arm:=Vector2.UP.rotated(i*PI*.25)*7
			_stroke(wheel+arm,wheel-arm,LILAC,1.3)
	var hall := rotation*Vector2(-42,-218)
	if inside.has_point(hall):
		draw_colored_polygon(PackedVector2Array([hall+Vector2(-11,-5),hall+Vector2(0,-12),hall+Vector2(11,-5)]),PAPER)
		for i in [-1,0,1]:
			_rect(hall.x-1.6+i*6,hall.y-3,3.2,9,PAPER)
		_rect(hall.x-10,hall.y+7,20,2,PAPER)
	for id in Streets.OPEN:
		var center:Vector2 = rotation*Streets.lot_center(id)
		if inside.has_point(center):
			draw_circle(center,7,Color("#4cb486"))
			draw_circle(center,3,INK)
	for ramp in Streets.RAMPS:
		var ramp_dir: Vector2 = rotation.basis_xform(ramp[1]).normalized()
		var start: Vector2 = rotation*ramp[0]
		if inside.has_point(start):
			for i in 2:
				var pos := start+ramp_dir*(7.0*i)
				_arrow(pos,atan2(ramp_dir.x,-ramp_dir.y),5.0,RED)
	if big:
		for entry in [[Vector2(-121,-202),"CIVIC"],[Vector2(40,42),"MIDTOWN"],[Vector2(209,-40),"EAST"],[Vector2(-207,128),"STRIP"],[Vector2(121,208),"UNITY"],[Vector2(-129,-45),"MARKET"]]:
			var p:Vector2=rotation*entry[0]
			_word(entry[1],p.x,p.y+5,16,LIGHT,1,65)

func _streets(p:Vector2,side:float,big:bool) -> void:
	var cab:Vector2=game.cab.at()
	var yaw:float=0.0 if big else -game.cab.heading
	var scale_m := side/(588 if big else 222)
	var rotation := Transform2D(yaw,Vector2.ZERO).scaled(Vector2.ONE*scale_m)
	var center := Vector2.ZERO if big else cab
	var box := Rect2(p,Vector2(side,side))
	rotation.origin = box.get_center()-rotation*center
	_rect(p.x-5,p.y-5,side+10,side+10,BLACK)
	_rect(p.x,p.y,side,side,Color("#086481"))
	for i in ceili(side/46.0):
		for j in ceili(side/31.0):
			var d := Vector2(p.x+14+i*46+(j%2)*17,p.y+19+j*31)
			if box.grow(-10).has_point(d):
				var crest := PackedVector2Array()
				for k in 9:
					crest.append(d+Vector2(k*2-8,sin(k*PI/2)*1.6))
				draw_polyline(crest,Color("#42a6c1"),1.8,true)
	_land(rotation,box,298,Color("#1592a3"))
	_land(rotation,box,281,Color("#ecbb77"))
	_land(rotation,box,265,Color("#272e51"))
	var pad := box.grow(-5)
	var roads:Streets=game.roads
	for edge in roads.edges:
		var a:Vector2 = rotation*roads.points[edge.x]
		var b:Vector2 = rotation*roads.points[edge.y]
		_mapline(a,b,pad,Color("#657897"),11.0 if big else 7.5)
	var tint := GOLD if bus.phase == Dispatch.PICKUP else MINT
	var route:PackedVector2Array=bus.route
	for j in range(1,route.size()):
		_mapline(rotation*route[j-1],rotation*route[j],pad,tint,7 if big else 5.0)
	_landmarks(rotation,box,big)
	if big:
		for j in Streets.STOPS.size():
			draw_circle(rotation*Streets.point(j),3.7,LIGHT)
	if bus.phase == Dispatch.PICKUP:
		for hail in bus.hails:
			var marker:Vector2 = rotation*Streets.point(hail.from)
			if pad.has_point(marker):
				draw_circle(marker,8,BLACK)
				draw_circle(marker,6,Streets.COLOR[hail.rider])
	var goal:Vector2 = rotation*bus.target()
	var goal_vec := goal-box.get_center()
	var clip := maxf(absf(goal_vec.x),absf(goal_vec.y))/(side*.5-10.0)
	if clip > 1:
		goal = box.get_center()+goal_vec/clip
	draw_circle(goal,13 if big else 10,BLACK)
	draw_circle(goal,10 if big else 7,tint)
	draw_circle(goal,4 if big else 2.5,INK)
	var me:Vector2=rotation*cab
	_arrow(me,game.cab.heading if big else 0.0,17,BLACK)
	_arrow(me,game.cab.heading if big else 0.0,12,WHITE)
	if not big:
		var n := Vector2(p.x+side-18,p.y+18)
		if goal.distance_to(n)<31: n.x=p.x+18
		draw_circle(n,16,INK)
		_arrow(n,yaw,11,PAPER)
		_arrow(n+Vector2.UP.rotated(yaw)*6,yaw,6,RED)
		_word("N",n.x,n.y+29,13,PAPER,1,20,DISPLAY,3)
		var title:=Streets.district(cab).to_upper()
		_rect(p.x-5,p.y+side,side+10,32,BLACK)
		_word(title,p.x+side*.5,p.y+side+24,22,PAPER,1,side-15)

func _map() -> void:
	_shade()
	_plate(98,49,1244,708,PANEL,32)
	_streets(Vector2(160,93),615,true)
	_badge("PORT SOL  /  CITY MAP",829,103,248)
	_word("ROUTE",827,224,80,PAPER)
	var id:int=bus.job.rider
	_avatar(id,833,268,94)
	_word(Streets.DRIVERS[id],950,307,45,Streets.COLOR[id],0,279)
	_word(Streets.JOBS[id],952,345,26,PAPER,0,277,TEXT)
	var target:String=Streets.STOPS[bus.destination][0]
	_word(("Pick up at " if bus.phase==Dispatch.PICKUP else "Drop off at ")+target,830,418,34,PAPER,0,450)
	_word("%d m   •   $%d FARE" % [roundi(bus.remaining), bus.job.fare],831,461,30,GOLD)
	var colors:=[GOLD,MINT,RED]
	for i in 3:
		draw_circle(Vector2(843,513+32*i),7,colors[i])
		_word(["Pick-up route","Drop-off route","Launch ramps"][i],866,521+32*i,21,LIGHT,0,374,TEXT)
	_button("back","BACK TO ROAD",828,629,398,62)

func _clock(seconds:float) -> String:
	if seconds == INF: return "OPEN"
	var n := maxi(0,ceili(seconds))
	return "%02d:%02d" % [floori(n/60.0),n%60]

func _nav() -> void:
	var rider:int=bus.job.rider
	var pickup:=bus.phase==Dispatch.PICKUP
	var accent := GOLD if pickup else MINT
	var target_name: String=Streets.STOPS[bus.destination][0]
	var route:PackedVector2Array=bus.route
	var text: String = ("PICK UP "+Streets.DRIVERS[rider].to_upper()) if pickup else ("TAKE "+Streets.DRIVERS[rider].to_upper()+" TO")
	var caption := target_name.to_upper()
	var d := bus.remaining
	var turn := "ARRIVE"
	var heading:float=game.cab.heading
	var to_target:Vector2=game.cab.at().direction_to(bus.target())
	var needle := atan2(to_target.x,-to_target.y)-heading
	if route.size() > 1 and bus.near > 16.0:
		var first := route[0].direction_to(route[1])
		needle = wrapf(atan2(first.x,-first.y)-heading,-PI,PI)
		if absf(needle) > 2.15:
			turn="U-TURN"
		elif route.size() > 2:
			var next := route[1].direction_to(route[2])
			d = route[0].distance_to(route[1])
			turn = "RIGHT IN" if first.cross(next)>0 else "LEFT IN"
			if absf(first.cross(next)) < .22: turn="AHEAD"
			elif d < 17.0: needle=atan2(next.x,-next.y)-heading
		else:
			turn="AHEAD"
	var stop := bus.near < 26 and bus.is_active()
	if stop:
		turn = "BRAKE" if absf(game.cab.speed)>Dispatch.STOP_SPEED else "STOP"
		d = bus.near
	_plate(494,27,453,83,PANEL,14)
	_stripe(498,30,89,77,accent,12)
	_arrow(Vector2(541,68),needle,26.5,INK)
	_word(text,591,55,21,accent,0,217)
	_word(caption,589,90,35,PAPER,0,223)
	_rect(814,42,2,53,Color("#414965"))
	_word(turn,870,55,20,RED if stop else LIGHT,1,94)
	_word("%d M" % maxi(0,roundi(d)),870,88,31,PAPER,1,92)
	# A marker above the actual curb. It disappears before it crosses the cab.
	var point := bus.target()
	var focus_target:=Vector3(point.x,3.8,point.y)
	if bus.is_active() and not game.rig.is_position_behind(focus_target) and bus.near > 8 and bus.near < 115:
		var p:Vector2 = (game.rig.unproject_position(focus_target)-origin)/factor
		if p.x>92 and p.x<1348 and p.y>162 and p.y<544:
			var rush := bus.near < 33.0 and absf(game.cab.speed) > Dispatch.STOP_SPEED
			var note := "BRAKE!" if rush else "PICK UP" if pickup else "DROP OFF"
			_stripe(p.x-60,p.y-31,120,31,RED if rush else accent,7)
			_word(note,p.x,p.y-7,22,INK,1,105)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-10,1),p+Vector2(10,1),p+Vector2(0,11)]),RED if rush else accent)

func _speed() -> void:
	var cab = game.cab
	var x := 1135.0
	var y := 635.0
	if game.touch_ui: y=493.0
	_plate(x,y,269,126,PANEL,20)
	var tint := MINT if cab.boosting else GOLD
	_word("%03d" % roundi(absf(cab.speed)*3.6),x+147,y+79,87,PAPER,2,133)
	_word("KM/H",x+158,y+77,25,LIGHT)
	var mode := "AIR" if cab.airborne else "SLIDE" if cab.drifting else "TURBO" if cab.boosting else "REV" if cab.speed<-.5 else "DRIVE"
	_word(mode,x+158,y+43,29,tint,0,85)
	for i in 12:
		var val := (i+1.0)*100.0/12.0
		var fill := Color("#3d4266")
		if val <= cab.fuel+.5: fill = MINT if cab.boosting else GOLD
		_stripe(x+21+i*18.7,y+94,17.6,15,fill,3.7)
	_badge("BOOST",x+38,y+113,96,tint)

func _rays() -> void:
	if game.calm or not game.cab.boosting: return
	var intensity := smoothstep(13.0,43.0,game.cab.speed)
	for i in 41:
		var phase := fposmod(now*2.7 + .731*i, 1.0)
		var heading := i*TAU/41.0 + .031*sin(i*7.26)
		var ray := Vector2(cos(heading)*720.0,sin(heading)*405.0)
		var end := Vector2(720,405)+ray*(phase*.34+.94)
		var col := MINT if i%4==0 else PAPER
		col.a = intensity*sin(PI*phase)*.72
		_stroke(end - ray*(.07+.10*sin(i*.37)),end,col,1.5+float(i%3))

func _dashboard() -> void:
	_rays()
	_plate(34,28,296,80,PANEL,13)
	_stripe(43,29,9,77,GOLD,8)
	_word("$%d" % bus.cash,66,79,53,PAPER,0,133)
	_word(Dispatch.MODES[bus.mode].to_upper(),211,56,19,GOLD,0,102)
	var count := "%d/6" % bus.rides if bus.mode==0 else "%d" % bus.rides
	_word(count+"  FARES",211,88,24,PAPER,0,100)
	var deadline := bus.deadline()
	var rush := deadline <= 10.0
	var tint := RED if rush else PAPER
	_plate(1115,28,241,80,RED if rush else PANEL,14)
	var line := "FARE TIME" if bus.phase == Dispatch.RIDE else "SHIFT"
	if bus.mode==1: line="SHIFT TIME" if bus.phase!=Dispatch.RIDE else "FARE TIME"
	elif bus.mode==2: line="FREE RIDE"
	elif deadline==INF: line="BASE FARE"
	_word(line,1187,56,19,INK if rush else LIGHT,1,117)
	var amount := "$%d" % bus.job.fare if deadline==INF and bus.mode==0 else _clock(deadline)
	_word(amount,1186,95,43,INK if rush else tint,1,116)
	var rider:int=bus.job.rider
	_avatar(rider,1267,35,65,2)
	var hot := _pick("pause",Rect2(1362,30,56,72))
	_plate(1360,29,57,77,GOLD if hot else PANEL,7)
	for i in 2:
		_rect(1376+i*15,54,9,27,INK if hot else PAPER)
	if bus.mode==1 and bus.phase==Dispatch.RIDE:
		_badge("SHIFT "+_clock(bus.clock),1149,113,170,PAPER)
	elif bus.mode!=0 and bus.phase==Dispatch.PICKUP and not game.touch_ui:
		buttons["cycle"]=Rect2(1119,114,221,37)
		_badge(("LB" if game.pad else "E")+"   NEXT RIDER",1119,114,221,GOLD)
	if bus.phase==Dispatch.RIDE:
		_badge("$%d   +$%d TIPS" % [bus.job.fare,bus.tips],64,113,208,MINT)
	if bus.is_active(): _nav()
	var map_side := 189.0 if game.touch_ui else 202.0
	var corner := Vector2(42,500 if game.touch_ui else 530)
	if game.touch_ui: corner.y = 389
	_streets(corner,map_side,false)
	buttons["map"]=Rect2(corner-Vector2.ONE*6,Vector2(map_side+12,map_side+39))
	_speed()

func _talk() -> void:
	var face:int=bus.job.rider
	var thanks:=bus.phase==Dispatch.THANKS
	var story:=bus.mode==Dispatch.STORY
	var speaker:String=Streets.DRIVERS[face]
	var line:String=Streets.LINES[face][1 if thanks else 0] if story else Streets.CHAT[face]
	if thanks:
		var stars := "GOLD FARE" if bus.rating==3 else "FARE PAID"
		_plate(411,545,618,144,PANEL,19)
		_avatar(face,443,563,107)
		_word(stars,587,597,38,GOLD,0,253)
		_word("+$%d" % bus.reward,987,603,52,MINT,2,166)
		var note := line if story else "Base $%d  •  Tricks $%d  •  Speed $%d" % [bus.job.fare,bus.tips,bus.reward-bus.job.fare-bus.tips]
		if bus.time_bonus: note += "   •   +%ds" % bus.time_bonus
		_copy(note,586,635,404,21,PAPER,25)
	else:
		var lowered := bus.phase==Dispatch.RIDE
		var y := 633 if lowered else 575
		_plate(346,y,748,127,PANEL,18)
		_avatar(face,374,y+13,100)
		_word(speaker.to_upper(),500,y+42,34,Streets.COLOR[face])
		_word("$%d FARE" % bus.job.fare,1040,y+42,30,GOLD,2,215)
		_copy(line,500,y+74,539,22,PAPER,25)

func _hint() -> void:
	if game.tip_age > 0.0:
		_plate(508,702,424,46,GOLD)
		_word(game.tip.to_upper(),720,735,29,INK,1,390)
	elif bus.phase==Dispatch.PICKUP and bus.age<8.5 and bus.rides==0:
		var hint := "W   DRIVE      S   BRAKE      SPACE   DRIFT      SHIFT   BOOST"
		if game.pad: hint = "RT   DRIVE       LT   BRAKE       X   DRIFT       RB   BOOST"
		if game.touch_ui: hint = "TAP THE PEDALS TO DRIVE"
		_plate(392,694,656,55,PANEL)
		_word(hint,720,730,24,PAPER,1,610)
	if bus.chain > 0 and bus.chain_time > 0.0:
		_plate(56,162,183,46,INK,8)
		_word("%d×  COMBO" % bus.chain,146,194,26,MINT,1,164)
		_rect(63,206,165*bus.chain_time/4.1,5,MINT)

func _touch() -> void:
	var controls := [["left","‹",26,661,123],["right","›",164,661,123],["slide","DRIFT",317,671,148],["boost","BOOST",970,671,145],["brake","STOP",1130,661,122],["gas","GO",1269,661,139]]
	if bus.mode!=0 and bus.phase==Dispatch.PICKUP:
		controls.append(["cycle","NEXT",1146,126,150])
	for item in controls:
		var height := 82 if item[0]=="cycle" else 115
		var tint := GOLD if item[0] in game.touch.values() else (MINT if item[0]=="gas" else PANEL)
		_plate(item[2],item[3],item[4],height,tint,10)
		buttons[item[0]]=Rect2(item[2],item[3],item[4],height)
		if item[0]=="left" or item[0]=="right":
			var base := Vector2(item[2]+item[4]*.5,item[3]+height*.5)
			_arrow(base, -PI*.5 if item[0]=="left" else PI*.5,33,PAPER if tint==PANEL else INK)
		else:
			_word(item[1],item[2]+item[4]*.5,item[3]+height*.62,30,PAPER if tint==PANEL else INK,1,item[4]-15)

func _draw() -> void:
	if game == null: return
	buttons.clear()
	factor = minf(size.x/BASE.x,size.y/BASE.y)
	if factor <= 0.0: return
	origin = (size-BASE*factor)*.5
	matrix = Transform2D(0.0,Vector2.ONE*factor,0.0,origin)
	draw_set_transform_matrix(matrix)
	now = 0.0 if game.calm else game.scene_age
	bus = game.bus
	match game.screen:
		"title": _title()
		"garage": _garage()
		"brief": _brief()
		"help": _help()
		"map": _map()
		"pause": _pause()
		"confirm": _confirm()
		"end": _end()
		"play":
			_dashboard()
			if bus.phase in [Dispatch.BOARD,Dispatch.THANKS] or (bus.phase == Dispatch.RIDE and bus.age < 3.25 and not game.touch_ui):
				_talk()
			else:
				_hint()
			if game.touch_ui and bus.is_active(): _touch()
	if size.y>size.x:
		_badge("TURN SIDEWAYS FOR A BIGGER VIEW",414,868,612)

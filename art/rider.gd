extends Node3D
## Passenger-specific, articulated figures. The waving arm pivots at the
## shoulder. Elbows and knees retain their pose as the rider looks for a cab.
const Forms = preload("res://art/forms.gd")
const SKIN := [Color("9e4b2b"),Color("e59358"),Color("f9b37c"),Color("af5b3e"),Color("f1ac7f"),Color("ae6343")]
const COAT := [Color("fa227f"),Color("00b2ac"),Color("216bfb"),Color("ef4548"),Color("b974e3"),Color("ff791d")]
const TROUSERS := [Color("49286e"),Color("273d56"),Color("2256b6"),Color("463254"),Color("583376"),Color("283075")]
const HAIR := [Color("291832"),Color("fff0a1"),Color("201528"),Color("301f34"),Color("ebeaf3"),Color("281432")]
const RUBBER := Color("292137")
const CREAM := Color("fff7ec")
const GOLD := Color("ffcf19")
const LIME := Color("a6f529")
const ROOT := Vector3(0, .86, 0)
const CHIN := Vector3(0, 1.671, -.031)
var wave := Node3D.new()
var torso := Node3D.new()
var time := 0.0
var passenger := -1


func setup(index: int) -> void:
	if passenger != -1:
		return
	passenger = posmod(index, SKIN.size())
	var b := Forms.new()
	var legs := Forms.new()
	var arm := Forms.new()
	var skin: Color = SKIN[passenger]
	var shirt: Color = COAT[passenger]
	var cloth: Color = TROUSERS[passenger]
	var wide := 1.238 if passenger == 3 else 1.0
	torso.position = ROOT
	torso.name = "Torso"
	add_child(torso)
	for s: float in [-1,1]:
		var start := Vector3(s*.121,.873,0)
		var knee := Vector3(.162*s,.541,.04*s-.043)
		var foot := Vector3(.21*s,.129,.109*s)
		legs.rod(start,knee,.121,cloth,8,.105)
		legs.rod(knee,foot,.11,cloth,8,.083)
		legs.egg(knee,Vector3(.108,.113,.108),cloth,8,4)
		legs.block(foot+Vector3(0,-.071,-.059),Vector3(.202,.112,.337), CREAM)
		legs.egg(foot+Vector3(0,-.023,-.05),Vector3(.111,.088,.169),shirt,8,4)
		legs.block(foot+Vector3(0,.026,-.095),Vector3(.158,.035,.064),CREAM)
	legs.attach(self,"Trainers")
	b.egg(ROOT,Vector3(.228,.158,.15),cloth)
	b.tapered(Vector3(0,.89,0),Vector3(0,1.359,0),Vector2(.427,.316)*wide,Vector2(.489,.283)*wide,shirt)
	b.rod(Vector3(0,1.30,0),Vector3(0,1.546,0),.11,skin)
	b.rod(Vector3(0,1.313,0),Vector3(0,1.409,0),.163,shirt.darkened(.17))
	if passenger != 2 and passenger != 3:
		b.rod(Vector3(0,.922,-.159),Vector3(0,1.35,-.146),.019,CREAM,5)
	var shoulder := Vector3(-.235*wide,1.294,0)
	var elbow := Vector3(-.341*wide,1.073,.056)
	var hand := Vector3(-.285*wide,.947,-.13)
	b.egg(shoulder,Vector3.ONE*.113,shirt)
	b.rod(shoulder,elbow,.116,shirt,8,.1)
	b.rod(elbow,hand,.099,shirt,8,.072)
	b.egg(hand,Vector3(.079,.091,.088),skin)
	wave.name = "Hailing"
	wave.position = Vector3(.232*wide,1.297,0)-ROOT
	torso.add_child(wave)
	elbow = Vector3(.299,.238,-.016)
	hand = Vector3(.452,.581,-.103)
	arm.egg(Vector3.ZERO,Vector3.ONE*.111,shirt)
	arm.rod(Vector3.ZERO,elbow,.118,shirt,8,.096)
	arm.egg(elbow,Vector3.ONE*.097,shirt)
	arm.rod(elbow,elbow.lerp(hand,.763),.098,shirt,8,.08)
	arm.rod(elbow.lerp(hand,.723),hand,.071,skin,8,.056)
	arm.rod(elbow.lerp(hand,.695),elbow.lerp(hand,.783),.09,CREAM,8)
	arm.egg(hand,Vector3(.092,.149,.061),skin,10,6,Basis(Vector3.BACK,-.24))
	arm.egg(hand+Vector3(-.089,0,0),Vector3(.053,.081,.05),skin,7,4,Basis(Vector3.BACK,.635))
	arm.attach(wave,"Sleeve")
	_head(b,skin,HAIR[passenger])
	_outfit(b)
	b.attach(torso,"Rider").position = -ROOT
	time = passenger * 1.7


func _head(b: Forms, skin: Color, hair: Color) -> void:
	b.egg(CHIN,Vector3(.251,.274,.251),skin,14,9)
	b.egg(CHIN+Vector3(0,.061,.101),Vector3(.276,.277,.212),hair,12,8)
	for s: float in [-1,1]:
		var side := Vector3.RIGHT*s
		b.egg(CHIN+side*.249,Vector3(.046,.072,.062),skin,8,5)
		if passenger in [0,2,4,5]:
			b.rod(CHIN+side*.263+Vector3(0,-.06,-.061),CHIN+side*.263+Vector3(0,-.106,-.061),.035,GOLD,8)
		var eye := CHIN + Vector3(s*.101,.008,-.227)
		if passenger == 2 or passenger == 4:
			var frame := GOLD if passenger == 4 else RUBBER
			b.rod(eye,eye+Vector3.FORWARD*.042,.114,frame,14)
			b.rod(eye+Vector3.FORWARD*.045,eye+Vector3.FORWARD*.053,.087,Color("402663") if passenger == 4 else Color("deccba"),14)
			b.rod(eye+Vector3(.022,.048,-.057),eye+Vector3(.051,.021,-.059),.011,CREAM,6)
			b.rod(eye+Vector3.FORWARD*.024,CHIN+side*.262+Vector3.UP*.021,.017,frame,5)
			eye.z -= .058
		if passenger != 4:
			b.egg(eye,Vector3(.027,.051,.016),RUBBER,7,6)
			b.egg(eye+Vector3(.009,.021,-.016),Vector3.ONE*.01,CREAM,6,4)
			var brow := eye+Vector3(0,.089,.009)
			b.rod(brow-side*.051,brow+side*.057+Vector3(0,.013,.024),.014,hair,6)
	b.egg(CHIN+Vector3(0,-.04,-.247),Vector3(.038,.041,.039),skin.darkened(.079))
	b.egg(CHIN+Vector3(0,-.111,-.221),Vector3(.101,.046,.023),Color("8b3443"),9,6)
	b.egg(CHIN+Vector3(0,-.095,-.239),Vector3(.086,.023,.011),CREAM,9,4)
	match passenger:
		0:
			for s: float in [-1,1]:
				b.egg(CHIN+Vector3(.279*s,.048,.118),Vector3(.197,.202,.191),hair,10,7)
			b.egg(CHIN+Vector3(0,.215,0),Vector3(.302,.163,.286),COAT[0])
			b.egg(CHIN+Vector3(0,.161,-.177),Vector3(.302,.037,.239),COAT[0].darkened(.13))
		1:
			for i in 8:
				var p := Vector3(-.221+.062*i,.161+.052*sin(.47*i),-.078)
				b.rod(CHIN+p,CHIN+p+Vector3(-.091,.161+.045*cos(4.21*i),.049),.126,hair,6,.007)
		2:
			b.egg(CHIN+Vector3(.016,.203,-.073),Vector3(.268,.136,.181),hair)
			b.egg(CHIN+Vector3(.01,.279,.178),Vector3(.16,.145,.135),hair)
			b.rod(CHIN+Vector3(-.245,.194,.155),CHIN+Vector3(.251,.387,.146),.016,GOLD)
		3:
			for s: float in [-1,1]:
				b.egg(CHIN+Vector3(.089*s,-.083,-.236),Vector3(.114,.043,.05),hair,9,4,Basis(Vector3.BACK,-s*.228))
			b.egg(CHIN+Vector3(0,.205,.031),Vector3(.298,.135,.29),Color("ff383b"))
			b.rod(CHIN+Vector3(-.214,.205,.113),CHIN+Vector3(-.396,.243,.238),.054,COAT[3],6,.081)
		4:
			b.egg(CHIN+Vector3(0,.221,-.077),Vector3(.295,.167,.195),hair)
			for s: float in [-1,1]:
				b.egg(CHIN+Vector3(.258*s,.027,.059),Vector3(.133,.271,.199),hair,10,6)
		5:
			for i in 11:
				var a := i*TAU/11.0
				var p := Vector3(.258*cos(a),.133+.188*sin(a),.068)
				b.egg(CHIN+p,Vector3(.145,.146,.16),hair,8,5)
			b.egg(CHIN+Vector3(0,.242,-.077),Vector3(.255,.149,.198),hair)
			for s: float in [-1,1]:
				b.rod(CHIN+Vector3(s*.239,0,-.05),CHIN+Vector3(s*.369,0,-.05),.139,LIME,12)
				b.rod(CHIN+Vector3(s*.361,0,-.05),CHIN+Vector3(s*.39,0,-.05),.089,RUBBER,12)
				b.rod(CHIN+Vector3(.298*s,.052,-.049),CHIN+Vector3(.259*s,.292,-.087),.033,LIME,7)
				b.rod(CHIN+Vector3(.259*s,.292,-.087),CHIN+Vector3(0,.394,-.097),.033,LIME,7)


func _outfit(b: Forms) -> void:
	match passenger:
		0:
			b.block(Vector3(0,1.138,.231),Vector3(.56,.472,.234),RUBBER)
			b.block(Vector3(0,1.187,.29),Vector3(.578,.271,.208),COAT[0])
			b.rod(Vector3(.216,1.39,-.147),Vector3(-.231,.906,-.174),.045,RUBBER,6)
			b.block(Vector3(-.058,1.09,-.221),Vector3(.11,.071,.024),GOLD,Basis(Vector3.BACK,.703))
		1:
			b.egg(Vector3(0,1.306,.152),Vector3(.267,.162,.213),COAT[1])
			for s in [-1,1]:
				b.rod(Vector3(.113*s,1.309,-.167),Vector3(.095*s,1.127,-.185),.013,CREAM,6)
			# Skateboard under the free arm.
			var deck := Vector3(-.369,.761,-.169)
			b.egg(deck,Vector3(.139,.564,.044),Color("ff6443"),10,7,Basis(Vector3.BACK,-.126))
			for s in [-1,1]:
				var p := deck+Vector3(.042,.355,-.077)*Vector3(s,s,1)
				b.rod(p-Vector3.RIGHT*.153,p+Vector3.RIGHT*.153,.045,RUBBER,7)
		2,3:
			var bib := CREAM if passenger == 3 else COAT[2].darkened(.294)
			b.block(Vector3(0,1.017,-.181),Vector3(.368,.364,.044),bib)
			for s in [-1,1]:
				b.rod(Vector3(.139*s,1.154,-.198),Vector3(.173*s,1.371,-.132),.038,bib,5)
				b.block(Vector3(.134*s,1.175,-.213),Vector3(.053,.041,.017),GOLD)
			if passenger == 3:
				b.tapered(Vector3(0,.537,-.202),Vector3(0,.927,-.188),Vector2(.496,.071),Vector2(.44,.042),CREAM)
		4:
			b.rod(Vector3(-.153,1.374,-.073),Vector3(.183,1.345,-.075),.079,Color("ff754a"),8)
			b.rod(Vector3(.142,1.362,-.13),Vector3(.155,1.093,-.206),.052,Color("ff754a"),7,.075)
		5:
			b.rod(Vector3(-.165,1.266,-.139),Vector3(.173,1.256,-.154),.038,RUBBER,6)
			b.rod(Vector3(-.165,1.204,-.154),Vector3(.173,1.194,-.155),.016,LIME,5)


func _process(delta: float) -> void:
	if passenger < 0:
		return
	time += delta
	wave.rotation.z = .135 + .278*sin(time*6.8)
	wave.rotation.x = .112*sin(time*4)
	torso.rotation.z = .027*sin(time*3.4)
	torso.position.y = ROOT.y + .009*sin(time*6.8)

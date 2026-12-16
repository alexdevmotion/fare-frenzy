extends Node3D
## Runtime orchestration. Physics and dispatch run on the fixed clock.
## All menu, pointer and controller paths go through the same action IDs.
const City = preload("res://scripts/city.gd")
const Light = preload("res://scripts/light.gd")
const Taxi = preload("res://scripts/taxi.gd")
const CameraRig = preload("res://scripts/chase.gd")
const Streets = preload("res://scripts/streets.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
const Beacons = preload("res://scripts/beacons.gd")
const Fleet = preload("res://scripts/fleet.gd")
const Crowd = preload("res://art/crowd.gd")
const Radio = preload("res://audio/radio.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Interface = preload("res://scripts/interface.gd")
const Garage = preload("res://art/showroom.gd")
var save_path := "user://port_sol.json"

var city := City.new()
var light := Light.new()
var cab := Taxi.new()
var rig := CameraRig.new()
var roads := Streets.new()
var bus := Dispatch.new()
var beacons := Beacons.new()
var fleet := Fleet.new()
var crowd := Crowd.new()
var radio := Radio.new()
var pilot := Pilot.new()
var ui := Interface.new()
var screen := "title"
var before_help := "title"
var focus := ""
var hover := ""
var down := ""
var mode := 0
var shop: Garage
var finish := 0
var muted := false
var calm := false
var checkpoint := {}
var records := [0,0,0]
var new_best := false
var dusk := 0.0
var auto_drive := false
var quiet_test := false
var ticks := 0
var horn_time := 0.0
var axis_latch := false
var pad := false
var scene_age := 0.0
var mode_seed := 0
var last_track := ""
var tip := ""
var tip_age := 0.0
var touch: Dictionary = {}
var touch_ui := false
var fx := preload("res://scripts/effects.gd").new()

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	quiet_test = args.has("--test") or args.has("--auto")
	for arg in args:
		if arg.begins_with("--scene="): quiet_test = true
	add_child(radio)
	add_child(city)
	add_child(light)
	add_child(cab)
	add_child(rig)
	add_child(fleet)
	add_child(crowd)
	add_child(fx)
	add_child(beacons)
	city.build()
	fleet.populate()
	crowd.populate()
	cab.trick.connect(_trick)
	fleet.near_miss.connect(func(): _trick("near", 1.0))
	bus.event.connect(_event)
	var layer := CanvasLayer.new()
	layer.name = "Dispatch"
	add_child(layer)
	ui.game = self
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not quiet_test: _load()
	cab.model.set_livery(finish)
	touch_ui = DisplayServer.is_touchscreen_available()
	radio.set_muted(muted)
	_home()
	_presets(args)

func _load() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary: return
	if data.get("muted") is bool: muted = data.muted
	if data.get("calm") is bool: calm = data.calm
	if data.get("wide") is bool: rig.wide = data.wide
	if data.get("route") is bool: beacons.show_path = data.route
	if data.get("station") is float or data.get("station") is int:
		radio.station = clampi(int(data.station), 0, Radio.TRACKS.size()-1)
	if data.get("finish") is float or data.get("finish") is int:
		finish = clampi(int(data.finish), 0, Garage.Cab.FINISHES.size()-1)
	if data.get("records") is Array and data.records.size()==3:
		for i in 3:
			if data.records[i] is float or data.records[i] is int:
				records[i] = clampi(int(data.records[i]),0,99999999)
	var saved = data.get("checkpoint")
	if not saved is Dictionary: return
	for field in ["cash","rides","gold"]:
		if not saved.get(field) is float and not saved.get(field) is int: return
	if saved.rides >= 1 and saved.rides < 6:
		checkpoint = {"cash":clampi(saved.cash,0,9999999),"gold":clampi(saved.gold,0,6),"rides":int(saved.rides)}

func _save() -> void:
	if quiet_test: return
	var f := FileAccess.open(save_path,FileAccess.WRITE)
	if not f: return
	f.store_string(JSON.stringify({"records":records,"checkpoint":checkpoint,"muted":muted,
			"wide":rig.wide,"route":beacons.show_path,"calm":calm,"finish":finish,"station":radio.station}))
	f.close()

func _music(track:String) -> void:
	if track != last_track:
		radio.play_music(track)
		last_track = track

func _screen(page:String) -> void:
	if shop != null and page != "garage":
		shop.queue_free()
		shop = null
	if page == "garage" and shop == null:
		shop = Garage.new()
		shop.quiet = calm
		add_child(shop)
		shop.paint(finish)
	screen = page
	get_viewport().disable_3d = page in ["title","brief","garage"] or page=="help" and before_help=="title"
	radio.set_paused(page in ["pause","map","confirm"] or page=="help" and before_help=="pause")
	focus = ""
	hover = ""
	down = ""
	touch.clear()
	scene_age = 0.0
	var items := actions()
	if not items.is_empty() and page != "play":
		focus = items[0]
	if page == "garage":
		focus = "color%d" % finish
	ui.buttons.clear()
	ui.queue_redraw()

func _home() -> void:
	_screen("title")
	_music("title")
	fx.clear()

func actions() -> Array:
	match screen:
		"title": return ["story","rush","free","help","garage","sound"]
		"garage": return ["color0","color1","color2","color3","color4","color5","back"]
		"brief": return ["continue","fresh","back"] if not checkpoint.is_empty() else ["continue","back"]
		"pause": return ["resume","map","help","reset","view","route","motion","sound","retry","quit"]
		"confirm": return ["back","leave"]
		"help","map": return ["back"]
		"end": return ["retry","home"]
		"play": return ["pause","map"]
	return []

func _launch(kind:int, keep:bool = false) -> void:
	mode = kind
	new_best = false
	mode_seed = 31872 if quiet_test else int(Time.get_ticks_usec())
	ticks = 0
	_screen("play")
	if mode == Dispatch.STORY and not keep:
		checkpoint = {}
		_save()
	bus.begin(roads,kind,mode_seed,checkpoint if keep else {})
	if mode == Dispatch.STORY and bus.rides > 0:
		_respawn_story()
	else:
		cab.reset(Streets.START,0)
		fleet.clear(cab.at())
	dusk = bus.rides*.17 if mode == Dispatch.STORY else 0.24 if mode == Dispatch.SPRINT else 0.02
	light.sunset(dusk)
	_refresh_shot()
	_music("play")
	radio.sfx("start")
	horn_time = 0.0
	tip = ""
	tip_age = 0

func _respawn_story() -> void:
	var spot := Streets.point(bus.job.from)
	var route := roads.route(spot,bus.job.to)
	var dir := route[0].direction_to(route[1])
	var facing := atan2(dir.x,-dir.y)
	cab.reset(spot-dir*24.0, facing)
	fleet.clear(cab.at())

func _refresh_shot() -> void:
	fx.clear()
	bus._refresh(cab.at())
	rig.track(cab,1.0/60,true)
	beacons.update(bus,cab,rig,0.0)

func _retry() -> void:
	if mode == Dispatch.STORY and bus.phase != Dispatch.WIN:
		_launch(mode,true)
	else:
		_launch(mode)

func act(id:String) -> void:
	if not id: return
	if id != "sound":
		radio.sfx("back" if id in ["back","resume","home"] else "select")
	if screen == "garage" and id.begins_with("color") and id in actions():
		finish = int(id.trim_prefix("color"))
		focus = id
		shop.paint(finish)
		cab.model.set_livery(finish)
		_save()
		return
	match id:
		"garage": _screen("garage")
		"story": _screen("brief")
		"continue": _launch(Dispatch.STORY,true)
		"fresh": _launch(Dispatch.STORY)
		"rush": _launch(Dispatch.SPRINT)
		"free": _launch(Dispatch.FREE)
		"pause": _screen("pause")
		"resume": _screen("play")
		"help":
			before_help = screen
			_screen("help")
		"map": _screen("map")
		"home","leave":
			_save()
			_home()
		"retry": _retry()
		"quit": _screen("confirm")
		"back":
			match screen:
				"help": _screen(before_help)
				"confirm": _screen("pause")
				"pause","map": _screen("play")
				"end","brief","garage": _home()
				"play": _screen("pause")
		"sound":
			muted = not muted
			radio.set_muted(muted)
			if not muted: radio.sfx("select")
			_save()
		"view":
			rig.wide = not rig.wide
			_save()
		"route":
			beacons.show_path = not beacons.show_path
			_save()
		"motion":
			calm = not calm
			_save()
		"reset":
			if screen == "pause":
				_screen("play")
			_rescue()
		"cycle":
			if bus.phase == Dispatch.PICKUP and mode != Dispatch.STORY:
				bus.cycle(cab.at())
		"horn":
			if horn_time <= 0.0:
				radio.sfx("honk")
				fleet.horn(cab)
				horn_time = .73

func _rescue() -> void:
	if not bus.is_active() or screen != "play" or bus.reset_cooldown > 0: return
	var p := roads.route(cab.at(),bus.destination)
	var begin: Vector2 = roads.project(cab.at())[0]
	var aim := Streets.ahead(p,10.0)
	var dir := begin.direction_to(aim)
	var yaw := atan2(dir.x,-dir.y) if dir.length_squared() > .1 else cab.heading
	cab.reset(begin,yaw,false)
	fleet.clear(begin)
	bus.reset_cooldown = 1.4
	_refresh_shot()
	_notice("Back on the road", 1.3)

func _trick(kind:String, value:float) -> void:
	if not bus.is_active(): return
	bus.trick(kind,value)
	if kind == "near":
		cab.fuel = minf(100,cab.fuel+12.0)

func _notice(message:String, duration:float) -> void:
	tip = message
	tip_age = duration

func _event(kind:String, value:Variant) -> void:
	if kind in ["crash","land","dropoff"]:
		fx.burst(kind,cab,calm)
	if kind == "phase":
		match value:
			Dispatch.PICKUP:
				_music("play")
			Dispatch.BOARD:
				cab.freeze()
				tip_age = 0
			Dispatch.THANKS:
				cab.freeze()
				cab.fuel = minf(100,cab.fuel+35)
				new_best = bus.cash > records[mode]
				if mode == Dispatch.STORY:
					checkpoint = bus.checkpoint() if bus.rides < 6 else {}
				records[mode] = maxi(records[mode],bus.cash)
				_save()
			Dispatch.WIN,Dispatch.LOSE:
				cab.freeze()
				_screen("end")
				var success: bool = value == Dispatch.WIN or mode == Dispatch.SPRINT
				_music("win" if success else "lose")
				radio.sfx("win" if success else "lose")
		return
	if kind == "combo":
		var label: String = {"near":"Close call","drift":"Power slide","land":"%d m jump" % roundi(value[3])}.get(value[0],"Bonus")
		_notice("%s   +$%d   ×%d" % [label.to_upper(),value[1],value[2]],1.37)
		if value[2] == 1: return
	elif kind == "near" and bus.phase == Dispatch.PICKUP:
		_notice("Close call   +12 boost", 1.0)
	elif kind == "timeout" and mode == Dispatch.SPRINT and bus.clock > 0:
		_notice("Rider canceled", 1.9)
	elif kind == "boost":
		_notice("Overdrive!", .86)
	elif kind == "crash" and value > 10:
		_notice("Fender bender", .88)
	elif kind == "land" and value > 8:
		_notice("%d m jump" % roundi(value), 1.0)
	if kind in ["move","pickup","dropoff","combo","boost","crash","near","jump","land","warning","timeout"]:
		radio.sfx(kind)

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "play" and is_node_ready():
		_screen("pause")

func _navigate(direction:int) -> void:
	if screen == "play": return
	var options := actions()
	if options.is_empty(): return
	focus = options[posmod(options.find(focus)+direction,options.size())]
	hover = ""
	radio.sfx("move")

func _shortcut(code:Key) -> void:
	if code == KEY_M: act("sound"); return
	if code == KEY_F11 and DisplayServer.get_name() != "headless":
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if code == KEY_ESCAPE or code == KEY_P:
		act("back")
		return
	if code == KEY_TAB and screen in ["map","play","pause"]:
		act("back" if screen == "map" else "map")
		return
	if code == KEY_H:
		if screen in ["title","pause"]: act("help")
		elif screen == "help": act("back")
		elif screen == "play":
			before_help = "pause"
			_screen("help")
		return
	if screen == "play":
		if code == KEY_C: act("view")
		if code == KEY_E: act("cycle")
		if code == KEY_R: act("reset")
		if code == KEY_F: act("horn")
		if code == KEY_V:
			radio.tune()
			_save()
			_notice(radio.track_name(),1.77)
	else:
		if code in [KEY_LEFT,KEY_UP,KEY_W,KEY_A]: _navigate(-1)
		if code in [KEY_RIGHT,KEY_DOWN,KEY_S,KEY_D]: _navigate(1)
		if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: act(focus)

func _button(button:int) -> void:
	if button == JOY_BUTTON_START: _shortcut(KEY_P)
	elif button == JOY_BUTTON_BACK: _shortcut(KEY_TAB)
	elif button == JOY_BUTTON_DPAD_UP and screen == "play": act("view")
	elif button in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT]: _navigate(-1)
	elif button in [JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT]: _navigate(1)
	elif screen != "play":
		if button == JOY_BUTTON_A: act(focus)
		if button == JOY_BUTTON_B: act("back")
	elif button == JOY_BUTTON_Y: act("reset")
	elif button == JOY_BUTTON_LEFT_SHOULDER: act("cycle")
	elif button == JOY_BUTTON_LEFT_STICK: act("horn")

func _input(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not e.meta_pressed and not e.ctrl_pressed and not e.alt_pressed:
		pad = false
		auto_drive = false
		_shortcut(KEY_V if e.physical_keycode==KEY_V else e.keycode)
	elif e is InputEventJoypadButton and e.pressed:
		pad = true
		auto_drive = false
		_button(e.button_index)
	elif e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_Y and screen != "play":
		if absf(e.axis_value)<.35:
			axis_latch = false
		elif absf(e.axis_value)>.72 and not axis_latch:
			pad = true
			axis_latch = true
			_navigate(signi(int(e.axis_value*10)))
	elif e is InputEventMouseMotion and e.device != -1:
		if shop != null and e.button_mask & MOUSE_BUTTON_MASK_LEFT and down == "":
			shop.drag(e.relative.x / maxf(.01,ui.factor))
			return
		var id := ui.hit(e.position)
		if id != hover:
			if id != "": radio.sfx("move")
			hover = id
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id != "" else Input.CURSOR_ARROW)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != -1:
		var id := ui.hit(e.position)
		if e.pressed:
			down = id
			auto_drive = false
		else:
			if down != "" and down == id: act(id)
			down = ""
	elif e is InputEventScreenTouch:
		touch_ui = true
		var id := ui.hit(e.position)
		if e.pressed:
			touch[e.index] = id
		else:
			if touch.get(e.index,"") == id and id != "": act(id)
			touch.erase(e.index)
	elif e is InputEventScreenDrag and touch.has(e.index):
		if screen == "play": touch[e.index] = ui.hit(e.position)
		elif shop != null and touch[e.index] == "":
			shop.drag(e.relative.x / maxf(.01,ui.factor))

func _controls() -> Vector4:
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var gas := Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var slide := Input.is_key_pressed(KEY_SPACE)
	var boost := Input.is_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_X)
	if not touch.is_empty():
		var buttons := touch.values()
		left = left or "left" in buttons
		right = right or "right" in buttons
		gas = gas or "gas" in buttons
		brake = brake or "brake" in buttons
		slide = slide or "slide" in buttons
		boost = boost or "boost" in buttons
	var steer := float(right)-float(left)
	var motor := float(gas)-float(brake)
	for id in Input.get_connected_joypads():
		var x := Input.get_joy_axis(id,JOY_AXIS_LEFT_X)
		if absf(x) > .16:
			steer = signf(x)*(absf(x)-.16)/.84
		if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_LEFT): steer = -1
		if Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_RIGHT): steer = 1
		var r := Input.get_joy_axis(id,JOY_AXIS_TRIGGER_RIGHT)
		var l := Input.get_joy_axis(id,JOY_AXIS_TRIGGER_LEFT)
		if absf(r-l)>.07: motor = r-l
		if Input.is_joy_button_pressed(id,JOY_BUTTON_A): motor = 1
		if Input.is_joy_button_pressed(id,JOY_BUTTON_B): motor = -1
		slide = slide or Input.is_joy_button_pressed(id,JOY_BUTTON_X)
		boost = boost or Input.is_joy_button_pressed(id,JOY_BUTTON_RIGHT_SHOULDER)
	return Vector4(motor,steer,float(slide),float(boost))

func _physics_process(dt:float) -> void:
	scene_age += dt
	if screen != "play":
		return
	ticks += 1
	horn_time -= dt
	tip_age = maxf(0.0,tip_age-dt)
	if bus.is_active():
		var controls := pilot.controls(bus,cab,dt) if auto_drive else _controls()
		cab.step(dt,controls.x,controls.y,controls.z > .5,controls.w > .5)
		fleet.step(dt,cab)
	else:
		cab.model.drive(0,0,true,false,dt)
	bus.update(dt,cab.at(),cab.speed,not cab.airborne)
	if screen != "play": return
	var goal := minf(.9, bus.rides*.17) if mode == Dispatch.STORY else .24 if mode == Dispatch.SPRINT else .44-.42*cos(bus.elapsed*.025)
	if absf(goal-dusk) > .001:
		dusk = move_toward(dusk,goal,dt*.12)
		light.sunset(dusk)
	city.animate(dt,fleet.clock)
	crowd.step(dt, cab.at())
	fx.step(cab,dt,calm)
	rig.calm = calm
	rig.track(cab,dt,false,Input.is_physical_key_pressed(KEY_Q))
	beacons.calm = calm
	beacons.update(bus,cab,rig,dt)
	radio.drive(cab.speed,cab.slide,cab.boosting,cab.airborne,dt)
	_music("rush" if bus.deadline()<10.25 and bus.is_active() else "play")

func _process(_delta:float) -> void:
	ui.queue_redraw()

func _presets(args:PackedStringArray) -> void:
	var page := ""
	var leg := 0
	var kind := Dispatch.STORY
	for arg in args:
		if arg.begins_with("--scene="): page = arg.trim_prefix("--scene=")
		if arg.begins_with("--leg="): leg = clampi(int(arg.trim_prefix("--leg="))-1,0,5)
		if arg == "--rush": kind = Dispatch.SPRINT
		if arg == "--free": kind = Dispatch.FREE
		if arg == "--touch": touch_ui = true
		if arg == "--pad": pad = true
		if arg.begins_with("--paint="):
			finish = clampi(int(arg.trim_prefix("--paint=")),0,Garage.Cab.FINISHES.size()-1)
			cab.model.set_livery(finish)
	auto_drive = "--auto" in args
	if page=="" and auto_drive: page = "drive"
	if page=="" or page=="title": return
	if page=="help": act("help");return
	if page=="brief": act("story");return
	if page=="garage": act("garage");return
	if page=="drift": leg=4
	pilot.shot = page
	if leg: checkpoint = {"rides":leg,"cash":345*leg,"gold":leg}
	_launch(kind,leg>0)
	match page:
		"center": cab.reset(Vector2(-79.8,52),0)
		"coast": cab.reset(Vector2(-247.8,108),0)
		"west": cab.reset(Vector2(43,-79.8),-PI/2)
		"map","pause": _screen(page)
		"end":
			bus.rides = 6
			bus.gold = 5
			bus.cash = 3260
			records[mode] = 3260
			bus._change(Dispatch.WIN)
		"ride","jump","drift","drop":
			cab.reset(Streets.point(bus.job.from),cab.heading)
			if page=="jump": cab.reset(Vector2(-259.1,197),0)
			if page=="drift": cab.reset(Vector2(-231,252),PI*.5)
			if page=="drop": cab.reset(Vector2(-251,-79.8),PI*.5)
			bus._board(0,cab.at())
			bus._change(Dispatch.RIDE)
			bus.age = 5.5
	if "--dusk" in args:
		dusk = .85
		light.sunset(dusk)
	fleet.clear(cab.at())
	_refresh_shot()

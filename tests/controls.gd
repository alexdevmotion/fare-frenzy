extends SceneTree
## Test the scene controller with real InputEvent objects and a private
## no-save session. No operating-system events or physical devices are used.
const Game=preload("res://scripts/main.gd")
const D=preload("res://scripts/dispatch.gd")
const S=preload("res://scripts/streets.gd")
const DT:=1./60.
var game:=Game.new()
var checks:=0
var failures:=0

func expect(ok:bool, detail:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(detail)

func _key(code:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	game._input(event)

func _pad(id:JoyButton) -> void:
	var event:=InputEventJoypadButton.new()
	event.button_index=id
	event.pressed=true
	game._input(event)

func _tap(id:int,pos:Vector2,pressed:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.position=pos
	event.index=id
	event.pressed=pressed
	game._input(event)

func _step(count:int=1) -> void:
	for i in count:
		game._physics_process(DT)

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	game.save_path="user://controls-no-save.json"
	root.add_child(game)
	game.quiet_test=true
	game.set_physics_process(false)
	await physics_frame
	expect(game.screen=="title" and game.focus=="story","Story starts selected")
	_key(KEY_H)
	expect(game.screen=="help","Help works from the title")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	expect(game.screen=="brief" and game.focus=="continue","Keyboard opens the dispatch brief")
	_pad(JOY_BUTTON_A)
	expect(game.screen=="play" and game.mode==D.STORY,"Controller can start a shift")
	_map_pause()
	_retry()
	_modes()
	_touch()
	print("%d input checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _map_pause() -> void:
	_pad(JOY_BUTTON_BACK)
	var elapsed:=game.bus.elapsed
	_step(80)
	expect(game.screen=="map" and game.bus.elapsed==elapsed,"Map freezes the shift")
	_key(KEY_TAB)
	_key(KEY_ESCAPE)
	expect(game.screen=="pause" and game.radio.paused,"Pause and audio state agree")
	_pad(JOY_BUTTON_DPAD_DOWN)
	expect(game.focus=="map" and game.pad,"D-pad navigates pause")
	game.act("motion")
	game.act("route")
	game.act("view")
	expect(game.calm and game.rig.wide and not game.beacons.show_path,"Pause options toggle independently")
	game.act("quit")
	expect(game.screen=="confirm" and game.focus=="back","Quitting asks before leaving")
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_START)
	_step()
	expect(game.screen=="play" and game.rig.calm and not game.radio.paused,"Resume restores simulation")
	_pad(JOY_BUTTON_LEFT_STICK)
	expect(game.horn_time>0,"Horn has a cooldown")
	_pad(JOY_BUTTON_DPAD_UP)
	expect(not game.rig.wide,"D-pad up toggles the camera")
	game.cab.reset(Vector2(-260,185),PI*.5)
	_pad(JOY_BUTTON_Y)
	expect(game.cab.at().distance_to(Vector2(-252,185))<.03 and game.bus.reset_cooldown>0,"Reset returns the car to a street")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(game.screen=="pause","Focus loss pauses play")
	_pad(JOY_BUTTON_START)

func _retry() -> void:
	# A complete stop at each curb triggers the real boarding and payout path.
	game.cab.reset(game.bus.target(),0)
	game.fleet.clear(game.cab.at())
	_step(85)
	expect(game.bus.phase==D.RIDE and game.bus.rides==0,"After boarding the meter runs")
	game.cab.reset(game.bus.target(),0)
	game.fleet.clear(game.cab.at())
	_step()
	expect(game.bus.phase==D.THANKS and game.checkpoint.rides==1,"Paid fare creates a checkpoint")
	var cash:=game.bus.cash
	_step(112)
	game.cab.reset(game.bus.target(),0)
	game.fleet.clear(game.cab.at())
	_step(85)
	game.bus.time_left=.001
	_step()
	expect(game.screen=="end" and game.bus.phase==D.LOSE,"Timeout gives an actionable result screen")
	_key(KEY_ENTER)
	expect(game.screen=="play" and game.bus.rides==1 and game.bus.cash==cash,"Retry preserves the first payout")
	expect(game.bus.near<25 and game.bus.job.rider==1,"Retry places the cab near the failed rider")
	game.act("home")
	game.act("story")
	_key(KEY_ENTER)
	expect(game.bus.rides==1 and game.bus.cash==cash,"Continuing from the title also restores the checkpoint")

func _modes() -> void:
	game.act("home")
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	expect(game.mode==D.SPRINT and game.bus.hails.size()==6,"Rush Hour opens six offers")
	_key(KEY_E)
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	expect(game.bus.slot==2,"Keyboard and shoulder button cycle fares")
	game.bus.clock=.001
	_step()
	expect(game.screen=="end" and game.bus.reason=="Shift complete","Rush Hour finishes at zero")
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	expect(game.mode==D.FREE and game.bus.deadline()==INF,"Free Ride is untimed")
	_key(KEY_M)
	expect(game.muted and game.radio.muted,"Mute key changes radio output")
	_key(KEY_M)
	expect(not game.muted,"Mute is reversible")
	expect(game.checkpoint.rides==1,"Other modes leave the campaign in place")

func _touch() -> void:
	# The dummy renderer does not draw the UI. Supply the same hit rectangles
	# as the control canvas and feed scaled screen coordinates.
	game.ui.factor=1.
	game.ui.origin=Vector2.ZERO
	game.ui.buttons={"gas":Rect2(1269,661,139,115),"left":Rect2(26,661,123,115)}
	_tap(0,Vector2(1310,711),true)
	_tap(1,Vector2(86,700),true)
	var c:=game._controls()
	expect(game.touch_ui and c.x>0 and c.y<0,"Multitouch holds throttle and steering together")
	_step(25)
	expect(game.cab.speed>0 and game.cab.heading<0,"Touch accelerates and turns the cab")
	_tap(0,Vector2(1310,711),false)
	_tap(1,Vector2(86,700),false)
	expect(game.touch.is_empty(),"Releasing both touches clears input")

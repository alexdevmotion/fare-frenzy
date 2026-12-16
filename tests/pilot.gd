extends SceneTree
## Full-engine deterministic playthrough. Same city, traffic and 60 Hz
## physics as a human drive, accelerated by stepping the simulation in batches.
const Game = preload("res://scripts/main.gd")
const D = preload("res://scripts/dispatch.gd")
var game:=Game.new()
var ticks:=0
var bumps:=0
var events:Dictionary={}
var args:=OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	game.save_path="user://pilot-no-save.json"
	root.add_child(game)
	game.quiet_test=true
	game.set_physics_process(false)
	await physics_frame
	if game.screen != "play": game._launch(D.STORY)
	game.auto_drive=true
	game.fleet.debug_ghost="--ghost" in args
	game.bus.event.connect(_event)
	print("CLOCK   /   PHASE   /   STREET   /   DISTANCE")
	for i in 30000:
		ticks=i
		if i%600==0: await physics_frame
		game._physics_process(1./60)
		if "--trace" in args and (i%180==0 or (i<360 and i%15==0)):
			print("%6.2f  %s  %s   %d°  %2d kph  %d m → %s" % [ticks/60.0,game.bus.phase,str(game.cab.at()),roundi(rad_to_deg(game.cab.heading)),roundi(game.cab.speed*3.6),roundi(game.bus.remaining),str(game.bus.route)])
		if game.screen=="end" or (game.mode==D.FREE and game.bus.rides>=6):
			break
	print("Finished ",game.bus.phase,", ",game.bus.rides," fares, ",bumps," bumps in ",ticks/60.0,"s")
	var ok:=game.bus.rides>=6 and game.bus.phase==D.WIN and game.checkpoint.is_empty()
	if game.mode==D.SPRINT:
		ok=game.bus.rides>0 and game.bus.clock==0 and game.screen=="end"
	if game.mode==D.FREE:
		ok=game.bus.rides>=6 and game.bus.deadline()==INF
	if game.pilot.shot=="jump":
		ok=ok and events.has("land") and events.land>35.0
	if game.pilot.shot=="drift":
		ok=ok and events.has("drift") and events.has("boost")
	ok=ok and events.has("dropoff") and game.records[game.mode]==game.bus.cash
	if not ok: push_error("Playthrough failed its completion or maneuver checks")
	quit(0 if ok else 1)

func _event(kind:String, value:Variant) -> void:
	events[kind]=value
	if kind=="crash": bumps+=1
	if kind=="phase" or (kind in ["jump","land","boost","crash","combo"] and "--trace" in args):
		print("%6.2f  %s %s  %s  %d m" % [ticks/60.0,kind,str(value),str(game.cab.at()),roundi(game.bus.remaining)])

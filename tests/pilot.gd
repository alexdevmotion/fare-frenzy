extends SceneTree
const Game = preload("res://scripts/main.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
var game
var ticks := 0
var bumps := 0
var last := -100
func _initialize() -> void:
	call_deferred("_start")
func _start() -> void:
	game = Game.new()
	root.add_child(game)
	await physics_frame
	if game.screen != "play": game._launch(Dispatch.STORY)
	game.auto_drive = true
	game.fleet.debug_ghost = "--ghost" in OS.get_cmdline_user_args()
	game.set_physics_process(false)
	game.bus.event.connect(_event)
	print("CLOCK   /   PHASE   /   STREET   /   DISTANCE")
	for i in 30000:
		ticks = i
		if i % 600 == 0: await physics_frame
		game._physics_process(1.0/60)
		if (i%180==0 or (i<360 and i%15==0)) and "--trace" in OS.get_cmdline_user_args():
			print("%6.2f  %s  %s   %d°  %2d kph  %d m → %s" % [ticks/60.0,game.bus.phase,str(game.cab.at()),roundi(rad_to_deg(game.cab.heading)),roundi(game.cab.speed*3.6),roundi(game.bus.remaining),str(game.bus.route)])
		if game.screen=="end":
			break
	print("Finished ",game.bus.phase,", ",game.bus.rides," fares, ",bumps," bumps in ",ticks/60.0,"s")
	quit(0 if game.bus.phase==Dispatch.WIN else 1)
func _event(kind:String, value:Variant) -> void:
	if kind=="crash": bumps+=1
	if kind in ["phase","jump","land","boost","crash","combo"] and (kind!="boost" or ticks-last > 15):
		print("%6.2f  %s %s  %s  %d m" % [ticks/60.0,kind,str(value),str(game.cab.at()),roundi(game.bus.remaining)])
		if kind=="boost": last=ticks

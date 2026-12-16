extends SceneTree
# Automated footage uses the actual game and its command line driving inputs.
# Leave music on a silent bus so the editor can use one uninterrupted radio song.
const Scene = preload("res://main.tscn")
func _initialize():
	start.call_deferred()

func start() -> void:
	var game = Scene.instantiate()
	root.add_child(game)
	AudioServer.add_bus()
	var index := AudioServer.bus_count-1
	AudioServer.set_bus_name(index,"Camera mix")
	AudioServer.set_bus_mute(index,true)
	for song in game.radio.SONGS:
		game.radio.players[song].bus = "Camera mix"
	var args := OS.get_cmdline_user_args()
	var frames := 1
	for arg in args:
		if arg.begins_with("--frames="): frames = int(arg.trim_prefix("--frames="))
	for i in frames:
		await process_frame
		if game.screen=="garage" and i in [51,102,153]:
			game.act("color%d" % {51:1,102:4,153:0}[i])
	game.radio.set_muted(true)
	game.set_physics_process(false)
	for p in game.radio.players.values():
		p.stop()
	for i in 12:
		await process_frame
	quit(0)

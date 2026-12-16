extends SceneTree
## Exercise the same scene twice, with a unique, disposable profile.
## Godot --headless --path . --script res://tests/customs.gd
const Game = preload("res://scripts/main.gd")
const Cab = preload("res://art/cab.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
const Radio = preload("res://audio/radio.gd")
var checks := 0
var failures := 0
var path := "user://test-port-sol-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]

func _initialize() -> void:
	call_deferred("_start")

func expect(ok:bool,reason:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(reason)

func boot() -> Game:
	var game := Game.new()
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)
	# Supplying --test disables all persistence. Opt back in only after
	# confirming we are using a separate test profile.
	if game.quiet_test and game.save_path == path:
		game.quiet_test = false
		game._load()
		game.cab.model.set_livery(game.finish)
		game.radio.set_muted(game.muted)
	return game

func _start() -> void:
	if FileAccess.file_exists(path):
		quit(2)
		return
	var game := boot()
	var original := game.save_path
	await process_frame
	expect(game.screen=="title" and game.radio.current=="title","Title music on fresh profile")
	expect("garage" in game.actions(), "Garage must be reachable")
	game.act("garage")
	await process_frame
	expect(game.shop!=null and game.focus=="color0", "Selecting factory paint")
	var yaw: float = game.shop.axle.rotation.y
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(70,0)
	drag.device = 0
	game._input(drag)
	expect(absf(game.shop.axle.rotation.y-yaw) > .25, "Dragging turns the display car")
	for i in Cab.FINISHES.size():
		if i>0:
			game._shortcut(KEY_DOWN)
		game._shortcut(KEY_ENTER)
		expect(game.finish==i and game.shop.car.finish==i, "Paint index %d" % i)
		expect(game.cab.model.finish==i and game.shop.reflected.finish==i, "Paint mirrored in garage and game")
		var swatch := Color(Cab.FINISHES[i][1])
		var colors: PackedColorArray = game.shop.car.enamel.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var count := 0
		for c in colors:
			if c.to_rgba32()==swatch.to_rgba32(): count+=1
		expect(count>32,"Cab paint geometry matches swatch %d" % i)
	game._shortcut(KEY_ESCAPE)
	await process_frame
	expect(game.screen=="title" and game.shop==null, "Leaving the garage releases its viewport")
	game.act("story")
	game.act("continue")
	expect(game.radio.current=="play","Driving song starts")
	for i in 4:
		game._shortcut(KEY_V)
		expect(game.radio.current==Radio.TRACKS[(i+1)%3],"Change the radio")
		expect(game.tip.contains(Radio.TRACK_NAMES[(i+1)%3]),"Title is shown after manual tuning")
	game.radio.play_music("rush")
	game.radio.play_music("play")
	expect(game.radio.current=="ferry","Return to the chosen song after a deadline")
	game.radio._advance("ferry")
	expect(game.radio.current=="local", "Finished tracks advance to the next song")
	game.radio.drive(19,.78,true,false,.2)
	game.radio._process(.2)
	for key in Radio.ENGINE:
		expect(game.radio.players[key].volume_linear > .001,"Active engine layer " + key)
	game.act("pause")
	game.radio._process(.2)
	for key in Radio.ENGINE:
		expect(game.radio.players[key].volume_linear <= .001,"Paused engine layer " + key)
	game.act("motion")
	game.act("sound")
	game.act("view")
	game.act("route")
	game.act("resume")
	expect(game.radio.muted and game.calm and game.rig.wide and not game.beacons.show_path,"Pause controls")
	game.bus.update(.1,game.bus.target(),0,true)
	game.bus.update(Dispatch.BOARD_TIME+.01,game.bus.target(),0,true)
	game.bus.update(.1,game.bus.target(),0,true)
	expect(game.bus.phase==Dispatch.THANKS and game.bus.rides==1,"First rider delivered")
	var earnings := game.bus.cash
	expect(earnings>0 and FileAccess.file_exists(original),"Delivery wrote a checkpoint")
	game.queue_free()
	await process_frame
	await process_frame
	game = boot()
	expect(game.calm and game.rig.wide and not game.beacons.show_path, "Assists and camera survive restart")
	expect(game.finish==5 and game.cab.model.finish==5,"Livery survives restart")
	expect(game.radio.muted and game.radio.station==2,"Radio settings survive restart")
	expect(game.records[0]==earnings, "Best shift saved")
	game.act("story")
	game.act("continue")
	expect(game.bus.rides==1 and game.bus.cash==earnings and game.bus.job.rider==1,"Story resumes with second rider")
	game.act("sound")
	expect(not game.radio.muted,"Unmute")
	game.queue_free()
	await process_frame
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"finish":923,"station":-3,"checkpoint":{"rides":100,"cash":999,"gold":0},"records":[-1,2,"bad"]}')
	file.close()
	game = boot()
	expect(game.radio.station==0 and game.finish==5,"Out-of-range customizations clamped")
	expect(game.records==[0,2,0] and game.checkpoint.is_empty(), "Corrupt scores and impossible checkpoint rejected")
	expect(game.save_path == original,"Test remained in sandbox profile")
	game.queue_free()
	await process_frame
	expect(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK,"Test save removed")
	print("Customs, radio and persistence: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)

extends Node
## Radio Sol and the Sol 86. Keep menu sounds live when the driver pauses.
const TRACKS := ["play","ferry","local"]
const TRACK_NAMES := ["PIER PRESSURE", "NIGHT FERRY", "NO SMALL PRINT"]
const SONGS := ["title", "play", "ferry", "local", "rush", "win", "lose"]
const ENGINE := ["motor", "draft", "tires", "turbo"]
const EFFECTS := ["move","select","back","pickup","dropoff","combo","honk",
	"crash","boost","near","jump","land","start","warning","timeout"]
const GAINS := {"title": .59, "play": .46, "ferry": .46, "local": .45, "rush": .48, "win": .67, "lose": .64}
const POOL := 12
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var players := {}
var effects := {}
var wanted := {}
var current := ""
var station := 0
var muted := false
var paused := false
var rpm := .42
var gear := 1
var shift := 0.0
var repeat := {}
var previous := 0.0
var throttle := 0.0

func _voice() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = -80
	add_child(player)
	return player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SONGS + ENGINE:
		var player := _voice()
		var clip := load("res://audio/%s.ogg" % key) as AudioStreamOggVorbis
		clip.loop = key in ENGINE or key in ["title", "rush"]
		if key in TRACKS:
			player.finished.connect(_advance.bind(key))
		player.stream = clip
		players[key] = player
		wanted[key] = 0.0
	for key in EFFECTS:
		effects[key] = load("res://audio/%s.ogg" % key)
	for i in POOL:
		voices.append(_voice())

func _process(delta: float) -> void:
	for key in repeat:
		repeat[key] = maxf(0, repeat[key] - delta)
	for key in players:
		var p: AudioStreamPlayer = players[key]
		var car: bool = key in ENGINE
		var goal: float = wanted[key]
		if muted or (car and (paused or current != "rush" and current not in TRACKS)):
			goal = 0.0
		elif paused:
			goal *= .33
		if goal > .001 and not p.playing and car:
			p.play()
		var rate := 4.5 if car else (5.0 if key in ["win","lose"] else 1.65)
		p.volume_linear = move_toward(p.volume_linear, goal, rate * delta)
		if p.volume_linear <= .001 and goal <= .001 and p.playing and (car or current != key):
			p.stop()

func tune() -> void:
	station = (station + 1) % TRACKS.size()
	if current in TRACKS:
		play_music("play")

func _advance(key:String) -> void:
	if current == key:
		tune()

func track_name() -> String:
	return "RADIO SOL   /   " + TRACK_NAMES[station]

func play_music(mode: String) -> void:
	if mode == "play":
		mode = TRACKS[station]
	if mode == current or mode not in SONGS:
		return
	if current != "":
		wanted[current] = 0.0
	if mode in ["title", "lose", "win"]:
		for key in ENGINE:
			wanted[key] = 0.0
		previous = 0.0
		gear = 1
		rpm = .42
	current = mode
	wanted[mode] = GAINS[mode]
	var song: AudioStreamPlayer = players[mode]
	if not song.playing:
		song.play()

func sfx(key: String) -> void:
	# win/lose are stings on the radio channel, not duplicate one-shots.
	if muted or key not in effects or repeat.get(key, 0.0) > 0.0:
		return
	var p := voices[cursor]
	cursor = (cursor+1) % POOL
	p.stream = effects[key]
	p.volume_linear = .49 if key in ["combo","move","select","back","warning","near","crash"] else .57
	p.pitch_scale = 1.0 + .027 * (cursor % 5 - 2) if key in ["honk","land","crash","near"] else 1.0
	p.play()
	repeat[key] = .25 if key in ["land","crash","near","combo"] else .05

func drive(speed:float, drift:float, boost:bool, airborne:bool, delta:float) -> void:
	# Overlapping gear ranges prevent chatter at a shift threshold.
	var v := absf(speed)
	var limit: float = [0, 10.0, 18.5, 28.5, 38.5, 52.0][gear]
	if v > limit and gear < 5:
		gear += 1
		shift = .14
	elif gear > 1 and v < [0.0, 0.0, 8.0, 15.0, 24.0, 34.0][gear]:
		gear -= 1
	shift = maxf(0, shift-delta)
	var low: float = [0, 0.0, 9.0, 17.0, 27.0, 37.0][gear]
	var pull := clampf((v-previous) / maxf(.001, delta*12), 0.0, 1.0)
	throttle = lerpf(throttle, pull, minf(delta*8.0, 1.0))
	previous = v
	var target := lerpf(.42 if gear == 1 else 1.13, 1.99, smoothstep(low,limit,v))
	target += .16 * throttle + .22 * drift + (.17 if boost else 0.0)
	if airborne: target = 2.15
	rpm = lerpf(rpm, target, minf(1.0,delta*11.5))
	players.motor.pitch_scale = rpm
	players.draft.pitch_scale = .68 + .017*v
	players.tires.pitch_scale = .8 + .32*drift + v*.005
	players.turbo.pitch_scale = .75 + v*.014
	wanted.motor = (.105 + .066*smoothstep(0, 11, v) + .088*throttle) * (.52 if shift>0 else 1.0)
	wanted.draft = smoothstep(5, 50, v) * .16
	wanted.tires = 0.0 if airborne else .23*smoothstep(.04, .95, drift)*smoothstep(3, 15, v)
	wanted.turbo = .18 if boost else 0.0

func set_muted(flag:bool) -> void:
	muted = flag
	if flag:
		for voice in voices:
			voice.stop()
		for p in players.values():
			p.volume_db = -80

func set_paused(flag:bool) -> void:
	paused = flag
	if flag:
		for voice in voices:
			voice.stop()

func _exit_tree() -> void:
	for player in get_children():
		player.stop()
		player.stream = null
	players.clear()
	voices.clear()
	effects.clear()
	# Playback references are released on the driver thread. Allow queued
	# 1024-sample buffers to drain at shutdown, even with an uncapped frame
	# clock. An offline movie only mixes as new frames are submitted.
	if Engine.get_write_movie_path().is_empty() and not OS.has_feature("web"):
		OS.delay_msec(ceil(5.0 * 1024 * 1000 / AudioServer.get_mix_rate()))

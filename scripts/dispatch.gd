extends RefCounted
## Pure fare rules, separate from input, camera, rendering and audio.
const Streets = preload("res://scripts/streets.gd")
const STORY := 0
const SPRINT := 1
const FREE := 2
const RADIUS := 9.25
const STOP_SPEED := 10.1
const BOARD_TIME := 1.31
const THANKS_TIME := 1.72
const SHIFT_TIME := 135.0
const MODES := ["Last Shift", "Rush Hour", "Free Ride"]
const PICKUP := "pickup"
const BOARD := "board"
const RIDE := "ride"
const THANKS := "thanks"
const WIN := "win"
const LOSE := "lose"
signal event(kind: String, data: Variant)

var roads
var rng := RandomNumberGenerator.new()
var mode := STORY
var phase := PICKUP
var age := 0.0
var elapsed := 0.0
var clock := 0.0
var cash := 0
var rides := 0
var gold := 0
var fame := 0
var chain := 0
var best_chain := 0
var chain_time := 0.0
var tips := 0
var reward := 0
var rating := 0
var limit := 0.0
var time_left := 0.0
var prior_warning := 99
var trip_time := 0.0
var bumps := 0
var hails: Array[Dictionary] = []
var slot := 0
var job: Dictionary = {}
var destination := 0
var route := PackedVector2Array()
var near := INF
var remaining := INF
var path_clock := 0.0
var start_cash := 0
var start_gold := 0
var time_bonus := 0
var reset_cooldown := 0.0
var reason := ""

func begin(book, kind:int, seed_value:int, save:Dictionary = {}) -> void:
	roads = book
	mode = kind
	rng.seed = seed_value
	clock = SHIFT_TIME
	cash = maxi(0,save.get("cash",0)) if mode == STORY else 0
	rides = clampi(save.get("rides",0),0,5) if mode == STORY else 0
	gold = clampi(save.get("gold",0),0,rides) if mode == STORY else 0
	fame = 0
	best_chain = 0
	elapsed = 0.0
	reset_cooldown = 0.0
	reason = ""
	start_gold = gold
	start_cash = cash
	var begin_at := Streets.point(rides * 2) if rides > 0 else Streets.START
	_new_hails(begin_at, -1)

func _offer(id:int, to:int, rider:int) -> Dictionary:
	var meters := Streets.distance(roads.route(Streets.point(id),to))
	var basic := roundi((82.0 + meters * .56)/5.0)*5
	var seconds := ceilf(14.5 + meters/10.35)
	if mode == STORY:
		seconds = maxf(34.0, seconds + 7.0 - rides * 1.45)
	return {"from":id, "to":to, "rider":rider,"fare":basic,"limit":seconds,"meters":meters}

func _new_hails(pos:Vector2, previous:int) -> void:
	hails.clear()
	start_cash = cash
	start_gold = gold
	if mode == STORY:
		hails.append(_offer(rides * 2,rides * 2 + 1,rides))
	else:
		var eligible: Array[int] = []
		for i in Streets.STOPS.size():
			if i != previous and pos.distance_to(Streets.point(i)) > 19.0:
				eligible.append(i)
		eligible.sort_custom(func(a,b):return pos.distance_squared_to(Streets.point(a)) < pos.distance_squared_to(Streets.point(b)))
		var people: Array[int] = [0,1,2,3,4,5]
		for i in 6:
			var idx := 0 if i == 0 else rng.randi_range(0,mini(eligible.size()-1, i*4))
			var origin: int = eligible.pop_at(idx)
			var rider: int = people.pop_at(rng.randi_range(0,people.size()-1))
			var to := rng.randi_range(0,Streets.STOPS.size()-1)
			for k in 20:
				var length := Streets.point(origin).distance_to(Streets.point(to))
				if length > 98.0 and (i != 0 or length < 350.0):
					break
				to = (to + rng.randi_range(1,7))%Streets.STOPS.size()
			if to == origin:
				to = (to+7)%Streets.STOPS.size()
			hails.append(_offer(origin,to,rider))
	_select(0,pos)
	_change(PICKUP)

func _select(i:int, pos:Vector2) -> void:
	slot = i
	job = hails[i]
	destination = job.from
	time_left = 0.0
	limit = 0.0
	reward = 0
	tips = 0
	chain = 0
	chain_time = 0.0
	bumps = 0
	trip_time = 0.0
	_refresh(pos)

func cycle(pos:Vector2) -> void:
	if phase != PICKUP or hails.size() < 2:
		return
	_select((slot+1)%hails.size(),pos)
	event.emit("move",null)

func checkpoint() -> Dictionary:
	return {"rides":rides,"cash":cash,"gold":gold}

func is_active() -> bool:
	return phase == PICKUP or phase == RIDE

func target() -> Vector2:
	return Streets.point(destination)

func deadline() -> float:
	if mode == FREE:
		return INF
	if mode == SPRINT:
		return minf(clock,time_left) if phase == RIDE else clock
	return time_left if phase == RIDE else INF

func _change(next:String) -> void:
	phase = next
	age = 0
	prior_warning = 99
	event.emit("phase", next)

func _refresh(pos:Vector2) -> void:
	route = roads.route(pos,destination)
	near = pos.distance_to(target())
	remaining = Streets.distance(route)
	path_clock = 0.105

func _board(i:int, pos:Vector2) -> void:
	_select(i,pos)
	destination = job.to
	limit = job.limit
	time_left = limit
	rating = 0
	_refresh(pos)
	_change(BOARD)
	event.emit("pickup",null)

func _deliver() -> void:
	var pace := time_left / maxf(1.0,limit)
	if mode == FREE:
		pace = clampf(1.0 - trip_time / maxf(1.0,limit),0,1)
	var quick := pace > .33
	rating = 3 if quick and bumps <= 1 else 2 if pace > .09 else 1
	if rating == 3:
		gold += 1
	var bonus := int(ceilf(pace * 23.0)) * 5
	reward = job.fare + bonus + tips
	cash += reward
	rides += 1
	time_bonus = 0
	if mode == SPRINT:
		time_bonus = 3 + rating*2
		clock += time_bonus
	_change(THANKS)
	event.emit("dropoff",null)

func trick(kind:String, value:float) -> void:
	if not is_active():
		return
	if kind == "crash":
		if phase == RIDE:
			bumps += 1
		chain = 0
		chain_time = 0.0
		event.emit("crash",value)
		return
	var score := 0
	match kind:
		"drift":
			score = 12
		"near":
			score = 27
		"land":
			score = mini(82, roundi(value*1.35))
			if value < 6.0:
				score = 0
	event.emit(kind,value)
	if phase == RIDE and score > 0:
		chain = mini(chain+1, 5)
		best_chain = maxi(best_chain,chain)
		chain_time = 4.1
		var amount := mini(score * chain, maxi(0, job.fare * 3 - tips))
		tips += amount
		fame += 1
		if amount > 0:
			event.emit("combo", [kind,amount,chain,value])

func reset_attempt() -> void:
	if phase == LOSE and mode == STORY:
		cash = start_cash
		gold = start_gold
		reason = ""
		_new_hails(Streets.point(rides*2),-1)

func _fail(why:String) -> void:
	reason = why
	_change(LOSE)
	event.emit("timeout",null)

func update(dt:float, pos:Vector2, speed:float, grounded:bool) -> void:
	age += dt
	reset_cooldown -= dt
	if phase == BOARD:
		if age >= BOARD_TIME:
			_change(RIDE)
		return
	if phase == THANKS:
		if age >= THANKS_TIME:
			if mode == STORY and rides >= 6:
				_change(WIN)
			else:
				_new_hails(pos,destination)
		return
	if not is_active():
		return
	elapsed += dt
	chain_time = maxf(0,chain_time-dt)
	if chain_time <= 0.0:
		chain = 0
	if mode == SPRINT:
		clock = maxf(0,clock-dt)
		if clock <= 0:
			_fail("Shift complete")
			return
	if phase == RIDE:
		trip_time += dt
		if mode != FREE:
			time_left = maxf(0,time_left-dt)
			if time_left <= 0:
				if mode == SPRINT:
					event.emit("timeout",null)
					_new_hails(pos,destination)
				else:
					_fail("Time ran out")
				return
	var due := deadline()
	if due <= 10.0 and ceili(due) < prior_warning:
		event.emit("warning",due)
		prior_warning = ceili(due)
	path_clock -= dt
	if path_clock < 0:
		_refresh(pos)
	near = pos.distance_to(target())
	if absf(speed) <= STOP_SPEED and grounded:
		if phase == PICKUP:
			for i in hails.size():
				if pos.distance_to(Streets.point(hails[i].from)) <= RADIUS:
					_board(i,pos)
					break
		elif phase == RIDE and near <= RADIUS:
			_deliver()

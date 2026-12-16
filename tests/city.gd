extends SceneTree
## Exercise the same static collision world, jumps and steering as gameplay.
const City = preload("res://scripts/city.gd")
const S = preload("res://scripts/streets.gd")
const Taxi = preload("res://scripts/taxi.gd")
const Signals = preload("res://scripts/signals.gd")
const DT := 1.0/60
var cab := Taxi.new()
var checks := 0
var failures := 0
var events := {}

func expect(ok:bool, detail:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var city := City.new()
	root.add_child(city)
	root.add_child(cab)
	var t := Time.get_ticks_msec()
	city.build()
	print("City built in ", Time.get_ticks_msec()-t, " ms, ",city.get_child_count()," roots")
	cab.trick.connect(func(key,value):events[key]=value)
	await physics_frame
	_cruise()
	_jumps()
	_solid()
	var position := city.harbor.trams.front().position as Vector3
	city.animate(.3,.3)
	expect(city.harbor.trams.front().position!=position,"The monorail runs")
	for tick in 798:
		var t_sec:=tick*DT
		var ns:=Signals.phase(t_sec,false)
		var ew:=Signals.phase(t_sec,true)
		expect(ns==Signals.RED or ew==Signals.RED,"Traffic light phases do not cross")
	print("%d driving checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _cruise() -> void:
	cab.reset(S.START,0)
	for i in 300: cab.step(DT,1,0,false,false)
	expect(cab.position.z<150 and is_equal_approx(cab.speed,Taxi.TOP),"Full throttle reaches cruise speed")
	for i in 60: cab.step(DT,1,0,false,true)
	expect(cab.boosting and cab.speed>45 and cab.fuel<75,"Boost spends charge and raises the limit")
	for i in 210: cab.step(DT,1,0,false,true)
	expect(not cab.boosting and cab.fuel>=0,"An empty meter locks boost")
	cab.reset(Vector2(0,200),0)
	cab.speed=21.0
	for i in 45: cab.step(DT,-1,0,false,false)
	expect(cab.braking and cab.speed>0 and cab.speed<5,"Brake is progressive")
	for i in 75: cab.step(DT,-1,0,false,false)
	expect(cab.speed<0,"Holding the brake selects reverse")
	cab.reset(Vector2(-178,252),PI*.5)
	cab.speed=24.0
	var fuel:=cab.fuel
	for i in 37: cab.step(DT,1,-1,true,false)
	expect(cab.drifting and cab.slide>.35,"Steer plus handbrake breaks traction")
	expect(absf(angle_difference(cab.heading,cab.bearing))>.2,"Drift separates wheel and travel headings")
	cab.step(DT,1,0,false,false)
	expect(events.has("drift") and cab.fuel>fuel,"Drift exit scores and adds boost")

func _jumps() -> void:
	for i in S.RAMPS.size():
		var ramp:Array=S.RAMPS[i]
		var dir:Vector2=ramp[1]
		var start:Vector2=ramp[0]-dir*6.
		cab.reset(start,atan2(dir.x,-dir.y))
		cab.speed=29.
		events.clear()
		var high:=0.
		for frame in 166:
			cab.step(DT,1,0,false,true)
			high=maxf(high,cab.height)
			if events.has("land"): break
		expect(high>ramp[4] and events.has("jump"),"Ramp %d launches into a physical arc" % i)
		expect(events.get("land",0)>10 and not cab.airborne,"Ramp %d lands cleanly" % i)
		expect(is_zero_approx(cab.height) and cab.air_time>.3,"Ramp %d returns to grade" % i)

func _solid() -> void:
	events.clear()
	cab.reset(Vector2(-251.,210.),PI*.5)
	for frame in 240:
		cab.step(DT,1,0,false,true)
		if events.has("crash"): break
	expect(cab.position.x < -238 and events.has("crash"),"Buildings stop a boosted cab")
	var x:=cab.position.x
	for frame in 80: cab.step(DT,-1,0,false,false)
	expect(cab.position.x < x-2.0,"Reverse escapes a wall")
	cab.reset(S.START,PI)
	for frame in 240:
		cab.step(DT,1,0,false,true)
		if cab.position.z>S.LIMIT:
			expect(false,"A fast car did not cross the seawall")
			break
	expect(cab.position.z<S.LIMIT,"Coastal barrier prevents tunneling")
	cab.reset(S.START,0,false)
	expect(cab.speed==0 and cab.height==0 and not cab.airborne,"Reset clears speed, height and airtime")

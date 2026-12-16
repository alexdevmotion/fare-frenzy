extends SceneTree
## Deterministic business rules. No viewport, real clock or saved data.
const D = preload("res://scripts/dispatch.gd")
const S = preload("res://scripts/streets.gd")
var roads := S.new()
var bus := D.new()
var checks := 0
var failures := 0

func expect(ok:bool, detail:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(detail)

func _initialize() -> void:
	_navigation()
	_campaign()
	_fares()
	print("%d rule checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func _navigation() -> void:
	expect(roads.points.size()==136,"All junctions, road segments and plazas are present")
	for id in S.STOPS.size():
		var target := S.point(id)
		expect(S.district(target)==S.STOPS[id][0],"The curb label matches stop %s" % id)
		for other in S.STOPS.size():
			var start := S.point(other)
			var path := roads.route(start,id)
			var length := S.distance(path)
			var label := "%d → %d" % [other,id]
			expect(path.size()>=2 and path[0].distance_to(start)<5,label+" begins on this street")
			expect(path[-1]==target and S.ahead(path,1500)==target,label+" ends at the correct curb")
			expect(is_finite(length) and length>=0 and length<1050,label+" has a finite route")
			expect(length+5.0>=start.distance_to(target),label+" cannot cut through a building")
			for i in range(1,path.size()):
				var mid := path[i-1].lerp(path[i],.5)
				var projection:Vector2=roads.project(mid)[0]
				expect(mid.distance_to(projection)<5,label+" stays on an open road")
	var diagonal:=roads.route(Vector2(-84,0),3)
	expect(S.distance(diagonal)<175,"Flip Park is reachable via the shortcut")
	for ramp in S.RAMPS:
		expect(not S.ramp_at(ramp[0]+ramp[1]*.03).is_empty(),"Ramp base has a collision surface")
		expect(S.ramp_at(ramp[0]+ramp[1]*(ramp[2]+.01)).is_empty(),"Ramp edge is open for launch")

func _campaign() -> void:
	bus.begin(roads,D.STORY,42)
	bus.update(1000,S.START,0,true)
	expect(bus.phase==D.PICKUP and bus.deadline()==INF,"Story has no deadline between riders")
	bus.update(.02,bus.target(),D.STOP_SPEED+1,true)
	expect(bus.phase==D.PICKUP,"Driving past is not a pickup")
	bus.update(.02,bus.target(),0,false)
	expect(bus.phase==D.PICKUP,"Cannot board while airborne")
	for i in 6:
		expect(bus.phase==D.PICKUP and bus.hails.size()==1,"Story leg begins with one rider")
		expect(bus.job.rider==i and bus.destination==i*2,"Story sequence stays in order")
		var at:=bus.target()
		var save:=bus.checkpoint()
		bus.update(.02,at,0,true)
		var time:=bus.time_left
		expect(bus.phase==D.BOARD and bus.destination==i*2+1,"Board at a slow stop")
		bus.update(D.BOARD_TIME+.01,at,0,true)
		expect(bus.phase==D.RIDE and bus.time_left==time,"Boarding animation does not use fare time")
		bus.update(time+.01,at,0,true)
		expect(bus.phase==D.LOSE,"A late story rider ends the leg")
		bus.begin(roads,D.STORY,99,save)
		expect(bus.checkpoint()==save and bus.destination==i*2,"Retry restores paid trips only")
		bus.update(.02,at,-2,true)
		bus.update(D.BOARD_TIME+.01,at,0,true)
		bus.trick("near",1)
		bus.trick("drift",.6)
		bus.trick("land",20)
		expect(bus.chain==3 and bus.tips==132,"The three tricks stack in one combo")
		bus.trick("crash",9)
		expect(bus.chain==0 and bus.tips==132 and bus.bumps==1,"A bump breaks the chain but keeps tips")
		bus.trick("drift",.55)
		bus.update(4.2,at,6,true)
		expect(bus.chain==0,"Combo duration is finite")
		bus.update(.02,bus.target(),12,true)
		expect(bus.phase==D.RIDE,"Drop-off requires braking too")
		bus.update(.02,bus.target(),1,true)
		expect(bus.phase==D.THANKS and bus.rides==i+1 and bus.gold==i+1,"Gold fare for quick clean drive")
		expect(bus.cash==save.cash+bus.reward and bus.reward>bus.job.fare+bus.tips,"Cash awarded exactly once")
		bus.update(D.THANKS_TIME+.01,bus.target(),0,true)
	expect(bus.phase==D.WIN and bus.rides==6,"All six stories end at Unity Beach")

func _fares() -> void:
	bus.begin(roads,D.SPRINT,979)
	var seen := []
	for i in 6:
		expect(bus.job.rider not in seen and bus.job.from!=bus.job.to,"Six independent available fares")
		seen.append(bus.job.rider)
		bus.cycle(S.START)
	expect(bus.slot==0,"Named rider selection wraps at six")
	var at:=S.point(bus.hails[3].from)
	bus.update(.1,at,0,true)
	expect(bus.slot==3 and bus.phase==D.BOARD,"Accepting an unselected street hail works")
	var shift := bus.clock
	bus.update(2,at,0,true)
	expect(bus.clock==shift,"Shift clock also freezes while someone gets in")
	bus.update(bus.time_left+.1,at,0,true)
	expect(bus.phase==D.PICKUP and bus.clock>0,"A late sprint fare cancels only this order")
	at=bus.target()
	bus.update(.01,at,0,true)
	bus.update(2,at,0,true)
	shift=bus.clock
	bus.update(.02,bus.target(),0,true)
	expect(bus.clock>shift and bus.time_bonus==9,"Sprint extends for a successful delivery")
	bus.update(2,bus.target(),0,true)
	bus.update(bus.clock+.01,at,0,true)
	expect(bus.phase==D.LOSE and bus.rides==1 and bus.cash>0,"Score survives shift expiry")
	bus.begin(roads,D.FREE,119)
	at=bus.target()
	bus.update(.03,at,0,true)
	bus.update(2,at,0,true)
	bus.update(7200,at,0,true)
	expect(bus.deadline()==INF and bus.phase==D.RIDE,"Free Ride never cancels a fare")
	for i in 50:
		bus.trick("near",1.)
	expect(bus.chain==5 and bus.tips==bus.job.fare*3,"Farming infinite fees is capped")
	bus.update(.02,bus.target(),0,true)
	var earned := bus.cash
	bus.update(2,bus.target(),0,true)
	expect(bus.rides==1 and bus.cash==earned and bus.phase==D.PICKUP,"Free Ride keeps offering new jobs")

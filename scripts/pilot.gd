extends RefCounted
## Attract-mode driver. Steers, brakes and uses boost through the same inputs
## as a player. It reads the route but never moves the cab directly.
const Streets = preload("res://scripts/streets.gd")
const Dispatch = preload("res://scripts/dispatch.gd")
var jam := 0.0
var reverse := 0.0
var stuck_turn := 0.0
var shot := ""
var frame := 0

func controls(bus:Dispatch, cab,dt:float) -> Vector4:
	frame += 1
	# Optional deterministic intros for a replay of a ramp and handbrake turn.
	if shot=="jump" and frame<286:
		return Vector4(1,0,0,1.0 if frame>54 and frame<219 else 0.0)
	if shot=="drift" and frame<268:
		var steering := -1.0 if frame>=158 and frame<194 else .35 if frame>=194 and frame<202 else 0.0
		var slide := frame>=164 and frame<199
		return Vector4(1,steering,float(slide),float(frame>215))
	var path: PackedVector2Array = bus.roads.route(cab.at(),bus.destination)
	var d := Streets.distance(path)
	var here: Vector2 = cab.at()
	var range_to_end := here.distance_to(bus.target())
	var next := Streets.ahead(path, minf(18,9.3 + absf(cab.speed)*.33))
	if range_to_end < 23:
		next = bus.target()
	var u := here.direction_to(next)
	var error := wrapf(atan2(u.x,-u.y)-cab.heading,-PI,PI)
	var aim_speed := minf(31, sqrt(30.0*maxf(0,d-2.6)))
	var angle := absf(error)
	if path.size() > 2:
		var turn := path[0].distance_to(path[1])
		aim_speed = minf(aim_speed,sqrt(33.0*maxf(0,turn-10.0)+109))
	aim_speed = minf(aim_speed, lerpf(33,8,smoothstep(.15,.83,angle)))
	if angle > 1.15:
		aim_speed = 5.75
	if range_to_end < 18.0:
		aim_speed = minf(aim_speed,7.85)
	var axis := clampf(error*2.15 - cab.turn_rate*.21,-1,1)
	var forward := 1.0 if cab.speed < aim_speed else -1.0
	if cab.speed > aim_speed and cab.speed < aim_speed+1.6:
		forward = 0.0
	if angle > 2.26 and absf(cab.speed)<3.0:
		reverse = 1.0
		stuck_turn = signf(error)
	if absf(cab.speed)<1.9 and range_to_end>11.0:
		jam += dt
	else:
		jam = 0
	if jam > .68:
		reverse = 1.23
		stuck_turn = 1.0 if error >= 0 else -1.0
		jam = 0
	if reverse > 0.0:
		reverse -= dt
		return Vector4(-1,-stuck_turn,0,0)
	var boost: bool = angle < .045 and cab.speed > 15.0 and path[0].distance_to(path[1]) > 94.0 and (cab.fuel>20 or cab.boosting)
	if boost: forward = 1.0
	return Vector4(forward,axis,0,1.0 if boost else 0.0)

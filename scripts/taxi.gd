extends CharacterBody3D

## Fixed-step arcade driving. Wheel heading and direction of travel are
## separate, so weight transfer, countersteering and handbrake slides survive
## releasing the throttle. All distances and velocities use SI units.
signal trick(kind: String, value: float)
const Streets = preload("res://scripts/streets.gd")
const Cab = preload("res://art/cab.gd")
const Shades = preload("res://scripts/shades.gd")
const TOP := 33.0
const SPRINT := 48.0
const BACK := 13.0
const FALL := 22.0
const BUMP := 1.05
const MODELS := [0.0, -1.02, 1.02]

var model: Node3D
var patch: MeshInstance3D
var heading := 0.0
var bearing := 0.0
var speed := 0.0
var throttle := 0.0
var steer := 0.0
var braking := false
var drifting := false
var boosting := false
var airborne := false
var fuel := 78.0
var drift_time := 0.0
var slide := 0.0
var shake := 0.0
var bank := 0.0
var pitch := 0.0
var vy := 0.0
var air_time := 0.0
var air_distance := 0.0
var impact_delay := 0.0
var shift_lock := 0.0
var boost_lock := false
var height := 0.0
var ramp_pitch := 0.0
var launch_speed := 0.0
var landing := 0.0
var turn_rate := 0.0
var mileage := 0.0
var burnout := 0.0
var last_wall := Vector2.ZERO

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	for z in MODELS:
		var col := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = BUMP
		col.shape = shape
		col.position = Vector3(0, BUMP, z)
		add_child(col)
	model = Cab.new()
	model.name = "Cab"
	add_child(model)
	patch = Shades.attach(self, Vector2(3.66,6.34),.043)

func at() -> Vector2:
	return Vector2(position.x, position.z)

func set_at(p: Vector2) -> void:
	position.x = p.x
	position.z = p.y

func nose() -> Vector2:
	return Vector2(sin(heading), -cos(heading))

func travel() -> Vector2:
	return Vector2(sin(bearing), -cos(bearing))

func reset(p: Vector2, yaw: float, fresh: bool = true) -> void:
	heading = yaw
	bearing = yaw
	rotation.y = -yaw
	position = Vector3(p.x, 0, p.y)
	velocity = Vector3.ZERO
	speed = 0
	steer = 0
	throttle = 0
	bank = 0
	pitch = 0
	shaking_off()
	vy = 0
	air_time = 0
	air_distance = 0
	airborne = false
	height = 0
	landing = 0
	ramp_pitch = 0
	turn_rate = 0
	launch_speed = 0
	boost_lock = false
	if fresh:
		mileage = 0
		fuel = 78.0
	model.rotation = Vector3.ZERO
	model.position = Vector3.ZERO
	patch.position.y = .043
	patch.rotation.x = 0.0

func shaking_off() -> void:
	drifting = false
	shake = 0.0
	boosting = false
	braking = false
	drift_time = 0.0
	slide = 0.0
	burnout = 0.0
	shift_lock = 0
	impact_delay = 0

func freeze() -> void:
	speed = 0.0
	steer = 0.0
	bearing = heading
	velocity = Vector3.ZERO
	throttle = 0.0
	shaking_off()
	model.drive(0.0, 0.0, true, false, 0.0)

func step(dt: float, drive: float, turn: float, handbrake: bool, rush: bool) -> void:
	impact_delay = maxf(0, impact_delay - dt)
	shift_lock = maxf(0, shift_lock - dt)
	shake = maxf(0, shake - 2.6 * dt)
	landing = move_toward(landing, 0.0, dt * 1.1)
	throttle = clampf(drive, -1.0, 1.0)
	steer = move_toward(steer, clampf(turn, -1.0, 1.0), dt * (5.7 if absf(turn) > 0.1 else 8.5))
	var old_speed := speed
	var drift_request := handbrake and absf(steer) > 0.17 and speed > (6.0 if drifting else 10.0)
	drifting = drift_request and not airborne
	braking = (throttle * speed < -0.5 or (handbrake and not drifting)) and not airborne
	if not rush or fuel > 15.0:
		boost_lock = false
	if fuel <= 0.0:
		boost_lock = true
	var use_fuel := rush and not boost_lock and speed >= 0.0 and fuel > 0.0 and not handbrake and throttle >= 0.0
	if not boosting and use_fuel:
		trick.emit("boost", 1.0)
	boosting = use_fuel
	if boosting:
		fuel = maxf(0, fuel - dt * 26.0)
	elif drifting:
		fuel = minf(100.0, fuel + dt * 19.0)
	else:
		fuel = minf(100.0, fuel + dt * (2.5 if speed > 8.0 else 0.75))
	# Reverse doubles as a progressive brake, with a short shift delay at zero.
	if not airborne:
		if shift_lock > 0:
			speed = move_toward(speed, 0.0, dt * 31.0)
		elif braking:
			speed = move_toward(speed, 0.0, dt * (29.0 if handbrake else 23.0))
			if speed == 0.0 and throttle < 0:
				shift_lock = 0.13
		elif boosting:
			speed = move_toward(speed, SPRINT, dt * 24.0)
		elif drifting:
			speed = move_toward(speed, 19.0 * maxf(0, throttle), dt * 5.5)
		elif throttle > 0:
			var power := 14.6 - 7.5 * minf(speed / TOP, 1.0)
			var target := TOP * (0.25 + 0.75 * throttle)
			speed = move_toward(speed, target, dt * (power if speed < target else 8.5))
		elif throttle < 0:
			speed = move_toward(speed, BACK * throttle, dt * 11.5)
		else:
			speed = move_toward(speed, 0.0, dt * (4.4 if absf(speed) < TOP else 11.0))
	if drifting:
		drift_time += dt
		if drift_time >= 0.48:
			burnout += dt
			if burnout > 0.75:
				trick.emit("drift", drift_time)
				burnout = 0.0
	elif drift_time > 0.0:
		if drift_time >= 0.48 and speed > 5.0 and not airborne:
			if drift_time < 1.23:
				trick.emit("drift", drift_time)
			speed = minf(SPRINT, speed + minf(drift_time * 2.0, 6.0))
		drift_time = 0.0
		burnout = 0.0
	# A relatively quick rack at low speeds keeps three-point turns optional.
	var authority := lerpf(2.08, 1.48, clampf((absf(speed) - 13.0) / 28.0, 0, 1))
	var wheel := 1.0 if speed >= -0.05 else -1.0
	var movement := clampf(absf(speed) / 4.0, 0.0, 1.0)
	if drifting:
		authority = 2.7
	elif airborne:
		authority *= 0.33
	turn_rate = steer * authority * wheel * movement
	heading = wrapf(heading + turn_rate * dt, -PI, PI)
	var grip := 3.65 if drifting else 10.7
	if airborne:
		grip = 1.3
	if absf(speed) < 3.0:
		grip = 20.0
	bearing = lerp_angle(bearing, heading, 1.0 - exp(-grip * dt))
	bearing = heading + clampf(angle_difference(heading, bearing), -0.81, 0.81)
	slide = move_toward(slide, clampf(absf(angle_difference(heading, bearing)) * 1.85, 0, 1) if drifting else 0.0, dt * 5.0)
	rotation.y = -heading
	var old := at()
	_horizontal(dt)
	var step_length := old.distance_to(at())
	mileage += step_length
	_vertical(dt, step_length)
	velocity = Vector3(sin(bearing) * speed, vy, -cos(bearing) * speed)
	var acceleration := clampf((speed - old_speed) / dt, -22.0, 22.0)
	var roll := -steer * minf(1, absf(speed) / 20) * (0.117 if drifting else 0.065)
	bank = lerpf(bank, roll, 1 - exp(-9.0 * dt))
	var tangent := clampf(vy * 0.017, -0.17, 0.18) if airborne else ramp_pitch
	pitch = lerpf(pitch, tangent + acceleration * 0.002, 1 - exp(-9.0 * dt))
	model.rotation = Vector3(pitch, clampf(-angle_difference(heading, bearing) * 0.08, -0.06, 0.06), bank)
	model.position.y = -landing + sin(mileage * 1.4) * 0.009 * clampf(absf(speed) / 12, 0, 1)
	model.drive(speed, steer, braking or drifting, boosting, dt)

func _horizontal(dt: float) -> void:
	var direction := travel() * speed
	var delta := Vector3(direction.x, 0.0, direction.y) * dt
	if delta.length_squared() < 0.0000001:
		return
	for _pass in 3:
		var contact := move_and_collide(delta, false, 0.005)
		if contact == null:
			return
		var n := contact.get_normal()
		var face := Vector2(n.x, n.z).normalized()
		var impact := -direction.dot(face)
		if impact > 1.0:
			last_wall = face
			_bump(impact, face, 0.0)
		delta = contact.get_remainder().slide(n)
		delta.y = 0
		if delta.length_squared() < 0.0000001:
			return

# Moving vehicles use the same response as static geometry. Correct overlap
# through move_and_collide so a parked cab cannot be pushed through a wall.
func traffic_hit(face: Vector2, penetration: float, relative: float) -> void:
	var impulse := face * clampf(penetration + 0.06, 0.0, 0.45)
	move_and_collide(Vector3(impulse.x, 0.0, impulse.y))
	_bump(relative, face, 1.0)

func _bump(force: float, normal: Vector2, traffic: float) -> void:
	if impact_delay > 0.0:
		return
	var angle := -travel().dot(normal) * signf(speed)
	var severity := clampf(force / 30.0, 0, 1)
	if force > 5:
		shake = maxf(shake, 0.24 + 0.7 * severity)
		trick.emit("crash", force)
		impact_delay = 0.41
	else:
		impact_delay = 0.1
	if angle > 0.87 and absf(speed) > 7.0:
		speed = -signf(speed) * minf(5.2, absf(speed) * 0.24)
		bearing = heading
		shift_lock = 0.08
	elif angle > 0.05:
		speed *= clampf(1 - angle * 0.69 - traffic * 0.06, 0.22, 1.0)
		var aside := travel().slide(normal).normalized()
		var face := atan2(aside.x, -aside.y)
		if aside.length() > 0:
			heading = lerp_angle(heading, face, 0.42)
			bearing = lerp_angle(bearing, face, 0.86)
	# If the taxi is square against a barrier, steering can swivel it free.
	elif force > 4.0:
		speed *= 0.82

func _vertical(dt: float, meters: float) -> void:
	var ramp := Streets.ramp_at(at())
	var surface := 0.0
	var slope := 0.0
	if not ramp.is_empty():
		var data: Array = ramp[0]
		var along: float = ramp[1]
		var dir: Vector2 = data[1]
		surface = data[4] * along / data[2]
		slope = data[4] / data[2] * nose().dot(dir)
		# The open underside of a jump can be passed underneath from behind.
		if surface > height + 0.42 and not airborne:
			surface = 0.0
			slope = 0.0
	if not airborne and height - surface > 0.18:
		airborne = true
		vy = clampf(launch_speed * 1.55, -1.0, 10.0)
		air_time = 0.0
		air_distance = 0.0
		if vy > 3.0:
			trick.emit("jump", vy)
	if airborne:
		vy -= dt * FALL
		height += vy * dt
		air_time += dt
		air_distance += meters
		if (height <= surface and vy < 0.0) or height < 0.0:
			airborne = false
			landing = clampf(absf(vy) * 0.012, 0, 0.18)
			shake = maxf(shake, landing * 2.8)
			if air_time > 0.35:
				trick.emit("land", air_distance)
				fuel = minf(100, fuel + minf(18, air_distance * 0.55))
			vy = 0.0
	if not airborne:
		height = surface
		ramp_pitch = atan(slope)
		launch_speed = slope * speed
	position.y = height
	patch.position.y = .043 if not airborne else .041 - height
	patch.rotation.x = ramp_pitch if not airborne else 0.0

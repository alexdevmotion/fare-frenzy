extends Camera3D
## A spring-damped follow rig with a wider lens at speed and a sweep test
## against solid scenery, so no wall can pass through the view of the car.
var yaw := 0.0
var height := 0.0
var glance := 0.0
var distance := 7.7
var speed_smooth := 0.0
var impact := 0.0
var timer := 0.0
var horizon := 0.0
var near_wall := 1.0
var wide := false
var calm := false

func _ready() -> void:
	current = true
	near = 0.14
	far = 1400.0
	fov = 60.0

func track(cab,dt:float,snap:=false,behind:=false) -> void:
	timer += dt
	var motion := 0.0 if calm else 1.0
	var norm := clampf(absf(cab.speed)/44.0,0.0,1.0)
	speed_smooth = lerpf(speed_smooth,norm, 1.0 - exp(-dt*5.0))
	var amount := speed_smooth
	var camera_yaw := lerp_angle(cab.heading, cab.bearing, .36)
	if behind:
		camera_yaw += PI
	yaw = lerp_angle(yaw,camera_yaw,1.0-exp(-dt*9.15))
	glance = lerpf(glance,cab.steer*amount,1.0-exp(-dt*5.1))
	height = lerpf(height,cab.position.y,1.0-exp(-dt*8.15))
	var next_distance := (11.4 if wide else 7.7) + amount*1.35
	distance = move_toward(distance,next_distance,dt*13.0)
	if snap:
		yaw = camera_yaw
		glance = 0
		height = cab.position.y
		distance = next_distance
		near_wall = 1.0
	var direction := Vector3(sin(yaw),0,-cos(yaw))
	var right := Vector3(-direction.z,0,direction.x)
	var pivot := Vector3(cab.position.x,height + 1.34,cab.position.z)
	var seat := pivot - direction * distance + Vector3.UP*((5.16 if wide else 2.64) + amount*.5)
	var query := PhysicsRayQueryParameters3D.create(pivot,seat,1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var desired := 1.0
	if not hit.is_empty():
		desired = clampf((pivot.distance_to(hit.position)-.69)/seat.distance_to(pivot), .16, 1.0)
	if desired < near_wall or snap:
		near_wall = desired
	else:
		near_wall = lerpf(near_wall,desired,1.0-exp(-dt*6.8))
	position = pivot.lerp(seat, near_wall) + Vector3.UP * ((1.0-near_wall)*4.3)
	var shake: float = minf(1, cab.shake) * motion
	position += Vector3(sin(timer*92)*.114,cos(timer*81)*.081,0.0) * shake
	var look_ahead := pivot + direction * (7.5 if wide else 6.85) * near_wall
	look_ahead += Vector3.DOWN * (1.51 if wide else 0.95)
	look_ahead += right * (glance*2.7 + shake*.116)
	look_at(look_ahead)
	horizon = lerpf(horizon,(cab.turn_rate*0.015 + .011 * cos(timer*55) * shake)*motion,1-exp(-dt*7))
	rotate_object_local(Vector3.BACK, horizon)
	var fast: float = 6.0 if cab.boosting else 0.0
	fov = lerpf(fov, 59.0 + amount * 8.2 + fast * motion, 1.0-exp(-dt*6.5))

extends Node3D
## Rounded, right-hand lane loops share Port Sol's 84 m street lattice. Cars
## slow down for approaches, a vehicle in their lane, and a horn in range.
signal near_miss
const Traffic = preload("res://art/traffic.gd")
const Streets = preload("res://scripts/streets.gd")
const Shades = preload("res://scripts/shades.gd")
const COLORS := [
	Color("#e8455e"),Color("#3dd6ba"),Color("#faf1cb"),Color("#6b70ca"),Color("#f68e44"),
	Color("#68a6db"),Color("#d94f90"),Color("#64b970"),Color("#657896"),Color("#ffb9a2"),
]

class Motor:
	var body: Node3D
	var path: Curve3D
	var at := Vector2.ZERO
	var forward := Vector2.ZERO
	var arc := 0.0
	var length := 1.0
	var cruise := 10.0
	var speed := 0.0
	var gap := INF
	var near_cooldown := 0.0
	var braking := 0.0
	var sidestep := 0.0
	var frozen := 0.0
	var still := 0.0
	var tick := 0
	var truce := 0.0
	var emergency := 0.0

var cars: Array[Motor] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0
var frame := 0
var debug_ghost := false

func circuit(lo: Vector2, hi: Vector2, inner: bool, lane: float) -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = 1.3
	var v := Vector2.ONE * (lane if inner else -lane)
	lo += v
	hi -= v
	var corners := [lo,Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]
	if not inner:
		corners.reverse()
	var r := 8.3 if inner else 13.3
	for i in corners.size():
		var point: Vector2 = corners[i]
		var incoming: Vector2 = point.direction_to(corners[(i+3)%4])
		var outgoing: Vector2 = point.direction_to(corners[(i+1)%4])
		var a := point + incoming*r
		var b := point + outgoing*r
		path.add_point(Vector3(a.x,0,a.y),Vector3.ZERO,Vector3(-incoming.x,0,-incoming.y)*r*.5523)
		path.add_point(Vector3(b.x,0,b.y),Vector3(-outgoing.x,0,-outgoing.y)*r*.5523)
	path.add_point(path.get_point_position(0))
	return path

func populate() -> void:
	rng.seed = 294831
	# Eight perimeter loops, a pair through each district and local shuttles.
	for i in 23:
		var outer := i < 3
		var low := Vector2(-3,-3) if outer else Vector2(rng.randi_range(-3,0),rng.randi_range(-3,0))
		var high := Vector2(3,3) if outer else Vector2(rng.randi_range(0,3),rng.randi_range(0,3))
		if high.x - low.x < 2:
			high.x = low.x + 2
		if high.y - low.y < 2:
			high.y = low.y + 2
		var lane := 2.64 if (i%3 != 2 or outer) else 7.07
		var path := circuit(low*Streets.BLOCK,high*Streets.BLOCK,i%2==0,lane)
		var total := 5 if outer else 3
		var off := rng.randf_range(0, 0.95)
		for j in total:
			var m := Motor.new()
			m.path = path
			m.length = path.get_baked_length()
			m.cruise = rng.randf_range(8.7,15.2)
			m.speed = m.cruise
			m.arc = m.length * (j+off) / total
			m.body = Traffic.new()
			m.body.name = "Traffic"
			m.body.setup(COLORS[rng.randi_range(0,COLORS.size()-1)],rng.randi_range(0,2))
			add_child(m.body)
			Shades.attach(m.body,Vector2(3.55,6.18),.037)
			m.tick = cars.size()%5
			_set_pose(m)
			for k in 15:
				var skip := m.at.distance_squared_to(Streets.START) < 121.0
				for other in cars:
					if other.at.distance_squared_to(m.at) < 95.0:
						skip = true
						break
				if not skip:
					break
				m.arc = fposmod(m.arc + 15.0,m.length)
				_set_pose(m)
			cars.append(m)

func _set_pose(m:Motor) -> void:
	var p := m.path.sample_baked(m.arc)
	var d := m.path.sample_baked(fposmod(m.arc+1.6,m.length))-p
	m.forward = Vector2(d.x,d.z).normalized()
	m.at = Vector2(p.x,p.z) + Vector2(-m.forward.y,m.forward.x)*m.sidestep
	m.body.position = Vector3(m.at.x,0,m.at.y)
	m.body.rotation.y = -atan2(m.forward.x,-m.forward.y)

func horn(cab) -> void:
	for m in cars:
		var diff: Vector2 = m.at - cab.at()
		if diff.length_squared() < 33.0*33.0 and diff.dot(cab.nose()) > 0.0:
			m.emergency = 1.55

func clear(at:Vector2) -> void:
	for m in cars:
		if m.at.distance_squared_to(at) < 14.0*14.0:
			m.arc = fposmod(m.arc + 21.0,m.length)
			_set_pose(m)
		m.gap = INF
		m.near_cooldown = 1.25

func _aim_speed(m: Motor) -> float:
	var wanted := m.cruise
	var horizontal := absf(m.forward.x) > .95
	var vertical := absf(m.forward.y) > .95
	if (horizontal or vertical) and m.truce < 0:
		var d := -m.at.dot(m.forward)
		var distance := fposmod(d,Streets.BLOCK)-14.0
		var cycle := fposmod(clock,13.3)
		var red := (cycle > 5.85) if horizontal else (cycle < 6.65 or cycle > 12.5)
		if red and distance > -.35 and distance < 19.0:
			wanted = minf(wanted, maxf(0.0,distance*1.35))
	for other in cars:
		if other == m:
			continue
		var offset := other.at-m.at
		var along := offset.dot(m.forward)
		if along < 0.06 or along > 16.0 or absf(offset.cross(m.forward)) > 2.29:
			continue
		var align := other.forward.dot(m.forward)
		if align > .76:
			wanted = minf(wanted, maxf(.0,(along - 5.35)*1.45))
		elif align > -.52 and m.truce < 0.0 and other.still < 1:
			wanted = minf(wanted, maxf(.0,(along - 4.5)*1.8))
	return wanted

func step(dt:float, cab) -> void:
	clock += dt
	frame += 1
	var player: Vector2 = cab.at()
	for m in cars:
		var d2 := player.distance_squared_to(m.at)
		m.near_cooldown -= dt
		m.truce -= dt
		m.emergency -= dt
		m.frozen -= dt
		if frame % 5 == m.tick:
			m.braking = _aim_speed(m)
			m.body.visible = d2 < 248.0 * 248.0
		if m.still > 6.9:
			m.truce = 2.3
			m.still = 0.0
		var target := m.braking
		if not debug_ghost and d2 < 400.0:
			var offset := player-m.at
			var ahead := offset.dot(m.forward)
			if ahead > 0.0 and absf(offset.cross(m.forward)) < 2.1:
				target = minf(target,maxf(0,(ahead-5.0)*1.85))
		if m.emergency >= 0.0:
			target *= .48
		var yield_width := .93 if m.emergency > 0 else .0
		m.sidestep = move_toward(m.sidestep,yield_width,dt*1.8)
		if m.frozen > 0.0:
			target = 0.0
		m.speed = move_toward(m.speed, target, dt*(15.0 if target < m.speed else 4.0))
		m.still = m.still + dt if m.speed < 0.7 else 0.0
		m.arc = fposmod(m.arc + dt*m.speed,m.length)
		_set_pose(m)
		if d2 < 64.0 and cab.height < 1.67 and not debug_ghost:
			_contact(m,cab)
		elif m.gap < INF:
			if m.gap > 0.01 and m.gap < 1.37 and absf(cab.speed) > 13 and m.near_cooldown < 0.0:
				m.near_cooldown = 3.2
				near_miss.emit()
			m.gap = INF

func _contact(m:Motor, cab) -> void:
	# Two swept capsules in XZ, each represented by its centre segment.
	var pos: Vector2 = cab.at()
	var tip: Vector2 = cab.nose() * 1.16
	var axis := m.forward * 1.16
	var closest := Geometry2D.get_closest_points_between_segments(pos-tip,pos+tip,m.at-axis,m.at+axis)
	var d := closest[0] - closest[1]
	var gap := d.length() - 2.02
	m.gap = minf(m.gap,gap)
	if gap < 0.0:
		var face := d.normalized()
		if face.length_squared() < 0.1:
			face = m.at.direction_to(pos)
		var relative: Vector2 = m.forward*m.speed - cab.travel()*cab.speed
		cab.traffic_hit(face,-gap, relative.dot(face))
		m.near_cooldown = 1.1
		m.frozen = 0.39
		m.speed *= 0.52

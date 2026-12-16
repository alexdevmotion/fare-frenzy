extends RefCounted

## One source of truth for roads, turns, legal shortcuts, ramps and destinations.
## Map space uses world X and Z, so the top of the map is north.
const BLOCK := 84.0
const EDGE := BLOCK * 3.0
const LIMIT := EDGE + 13.0
const HALF_ROAD := 10.5
const SIDEWALK := 3.8
const LOT := BLOCK - (HALF_ROAD + SIDEWALK) * 2.0
const START := Vector2(-247.8, 237)
const OPEN := [Vector2i(-1, 0), Vector2i(-3, -1), Vector2i(1, 1)]
const DRIVERS := ["Jo", "Nico", "Mei", "Rafa", "Ida", "Sol"]
const FACE_KEYS := ["jo", "nico", "mei", "rafa", "ida", "sol"]
const JOBS := ["Bike courier", "Skater", "Engineer", "Chef", "Organizer", "Radio DJ"]
const COLOR := [Color("#ff5582"), Color("#1be3cb"), Color("#62a5ff"), Color("#ff714f"), Color("#d1a2fc"), Color("#ffb625")]

# Each consecutive pair is one story leg, in order. The last twelve stops
# mix into open shifts. The final field chooses the curb facing the stop.
const STOPS := [
	["Sunrise Strip", -6, 5, 1],
	["Mango Market", -5, -2, 1],
	["Repair Café", -3, -2, -1],
	["Flip Park", 0, 1, -1],
	["Sunset Lab", 2, 1, 1],
	["East Wind", 6, -3, 1],
	["Loop Diner", 5, -4, 1],
	["Civic Steps", -1, -6, 1],
	["Palma Pavilion", -3, -6, -1],
	["Radio Pier", -4, 3, 1],
	["Rumba Records", -4, 5, -1],
	["Unity Beach", 3, 6, 1],
	["Bluefin Hotel", -6, 1, -1],
	["Orbit Mall", 1, -2, -1],
	["Cloud Court", 3, 0, -1],
	["Cargo Club", 6, 3, 1],
	["Indigo Lido", -3, 6, 1],
	["Mosaic Row", 1, 2, 1],
	["Sugar Marina", 4, -5, -1],
	["West Ferry", -6, -5, -1],
	["Neon Forest", -2, -3, -1],
	["Poolside FM", 5, 6, 1],
	["Sol Stadium", 2, -5, -1],
	["Palm Plaza", 0, -1, 1],
]
const LINES := [
	["Tollstar put a paywall on my bike lane. The market needs these petitions!", "One full market of signatures. Nico's got a shortcut for you."],
	["The skate park is going premium. Can you beat the barricades?", "We got the ramps back. Mei's got their blueprints."],
	["Their toll gates run on public power. Time to pull the plug.", "Gates offline. Get Rafa to city hall before the vote!"],
	["I made lunch for the city council. Democracy runs on empanadas.", "They called a public vote! Ida's organizing the rally."],
	["I've walked these streets since ’62. I'm not buying a subscription now.", "The crowd is ready. Find Sol and put us on air."],
	["Get me to the beach. The whole city is about to hear this.", "Port Sol says NO to tolls, live on every frequency!"],
]
const CHAT := [
	"I get rated on my smile. My app calls this progress.",
	"That ramp has my name on it. In permanent marker.",
	"Another meeting about too many meetings.",
	"Soup in the back. Drifting is a calculated risk.",
	"Retirement? In this economy?",
	"Today's forecast is a hundred percent chance of bass.",
]

# Position at the *foot*, direction of travel, length, width, rise in metres.
const RAMPS := [
	[Vector2(-259.1, 132), Vector2.UP, 14.0, 5.3, 2.25],
	[Vector2(244.9, -38), Vector2.UP, 15.0, 5.5, 2.65],
	[Vector2(28, -244.85), Vector2.LEFT, 15.0, 5.35, 2.45],
	[Vector2(42, 259), Vector2.RIGHT, 15.0, 5.3, 2.25],
	[Vector2(-65, 19), Vector2(.70710678, .70710678), 19.0, 7.8, 3.6],
	[Vector2(-19, 65), Vector2(-.70710678, -.70710678), 19.0, 7.8, 3.6],
	[Vector2(124, 7), Vector2.RIGHT, 13.5, 5.2, 2.0],
	[Vector2(-161, -39), Vector2.UP, 15.0, 5.2, 2.3],
]

var points: Array[Vector2] = []
var edges: Array[Vector2i] = []
var sites: Array[int] = []
var links: Array[PackedInt32Array] = []
var identifiers: Dictionary = {}
var costs := PackedFloat32Array()
var next_step := PackedInt32Array()
var target := -1

func _init() -> void:
	for i in range(-3, 4):
		for j in range(-3, 4):
			var corner := Vector2i(i * 2, j * 2)
			if i != 3:
				_road(corner, Vector2i.RIGHT)
			if j != 3:
				_road(corner, Vector2i.DOWN)
	for plaza in OPEN:
		var origin: Vector2i = plaza * 2
		_road(origin, Vector2i(1, 1))
		_road(origin + Vector2i(2, 0), Vector2i(-1, 1))
	for site in STOPS:
		sites.append(identifiers[Vector2i(site[1], site[2])])

func _junction(at: Vector2i) -> int:
	if not identifiers.has(at):
		identifiers[at] = points.size()
		points.append(Vector2(at) * BLOCK / 2.0)
		links.append(PackedInt32Array())
	return identifiers[at]

func _road(origin: Vector2i, offset: Vector2i) -> void:
	var a := _junction(origin)
	for i in range(1, 3):
		var b := _junction(origin + offset * i)
		links[a].append(b)
		links[b].append(a)
		edges.append(Vector2i(a, b))
		a = b

static func curb(id: int) -> Vector2:
	var s: Array = STOPS[id]
	return (Vector2.RIGHT if s[1] % 2 == 0 else Vector2.DOWN) * s[3]

static func point(id: int, offset: float = 4.2) -> Vector2:
	var s: Array = STOPS[id]
	return Vector2(s[1], s[2]) * BLOCK / 2.0 + curb(id) * offset

static func lot_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2.ONE * 0.5) * BLOCK

static func district(p: Vector2) -> String:
	# Block names take priority near the curb, including after dropping off.
	for id in STOPS.size():
		if p.distance_squared_to(point(id)) < 22.0 * 22.0:
			return STOPS[id][0]
	if p.x < -197:
		return "Sunrise Strip"
	if p.y > 193:
		return "Unity Beach"
	if p.y < -201:
		return "Civic Heights"
	if p.x > 175:
		return "East Wind"
	if p.y < -28 and p.x < -103:
		return "Mercado"
	if p.y > 36 and p.x < -70:
		return "Radio Row"
	if p.y > 82:
		return "Jardín"
	return "Midtown"

func project(at: Vector2) -> Array:
	var pair := Vector2i.ZERO
	var best := INF
	var q := Vector2.ZERO
	for e in edges:
		var p := Geometry2D.get_closest_point_to_segment(at, points[e.x], points[e.y])
		var d := p.distance_squared_to(at)
		if d < best:
			pair = e
			best = d
			q = p
	return [q, pair.x, pair.y]

# The graph is small and static. Solve from the requested stop once, then
# update only the segment under the car during the ride.
func aim(id: int) -> void:
	if target == id:
		return
	target = id
	var n := points.size()
	costs.resize(n)
	costs.fill(INF)
	next_step.resize(n)
	next_step.fill(-1)
	var visited := PackedByteArray()
	visited.resize(n)
	costs[sites[id]] = 0.0
	for step in n:
		var best := INF
		var candidate := -1
		for i in n:
			if visited[i] == 0 and costs[i] < best:
				best = costs[i]
				candidate = i
		if candidate == -1:
			break
		visited[candidate] = 1
		for neighbor in links[candidate]:
			var d := points[candidate].distance_to(points[neighbor]) + best
			if d + 0.01 < costs[neighbor]:
				costs[neighbor] = d
				next_step[neighbor] = candidate

func route(at: Vector2, id: int) -> PackedVector2Array:
	var stop := point(id)
	if at.distance_to(stop) < 26.0:
		return PackedVector2Array([at, stop])
	aim(id)
	var origin := project(at)
	var p: Vector2 = origin[0]
	var a: int = origin[1]
	var b: int = origin[2]
	var current := a if costs[a] + p.distance_to(points[a]) <= costs[b] + p.distance_to(points[b]) else b
	var result := PackedVector2Array([p])
	while current >= 0:
		var next := points[current]
		if result[-1].distance_to(next) > 0.01:
			if result.size() >= 2 and result[-2].direction_to(result[-1]).dot(result[-1].direction_to(next)) > 0.999:
				result[-1] = next
			else:
				result.append(next)
		current = next_step[current]
	if result.size() == 1:
		result.append(stop)
	else:
		result[-1] = stop
	return result

static func distance(path: PackedVector2Array) -> float:
	var remaining := 0.0
	for i in range(1, path.size()):
		remaining += path[i - 1].distance_to(path[i])
	return remaining

static func ahead(path: PackedVector2Array, meters: float) -> Vector2:
	for i in range(1, path.size()):
		var len := path[i - 1].distance_to(path[i])
		if meters < len:
			return path[i - 1].move_toward(path[i], meters)
		meters -= len
	return path[-1]

static func ramp_at(p: Vector2) -> Array:
	for ramp in RAMPS:
		var delta: Vector2 = p - ramp[0]
		if delta.length_squared() > 465:
			continue
		var dir: Vector2 = ramp[1]
		var along := delta.dot(dir)
		if along >= 0 and along <= ramp[2] and absf(delta.cross(dir)) <= ramp[3] * 0.5:
			return [ramp, along]
	return []

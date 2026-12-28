extends Node3D
## Lane-based traffic: Intelligent Driver Model spacing, signals, yielding, turning, parking and streaming.
const KINDS := [["solano", 0.40], ["mesa", 0.24], ["porter", 0.18], ["vireo", 0.11], ["coastliner", 0.07]]
const NEAR := 85.0
const FAR := 270.0
var cars: Array[TrafficCar] = []
var parked := {}            ## slot id -> Vehicle
var owned_car: Vehicle
var enabled := true
var max_override := -1
var _t := 0.0
var _frame := 0
var _clock := 0.0
var stuck_removed := 0

class TrafficCar extends AnimatableBody3D:
	var kind := "solano"
	var spec: Dictionary
	var a := Vector2i.ZERO
	var b := Vector2i.ZERO
	var c := Vector2i.ZERO
	var on_curve := false
	var s := 0.0
	var v := 0.0
	var v0 := 13.0
	var gap := 1000.0
	var gap_v := 0.0
	var curve_len := 20.0
	var stuck := 0.0
	var vis: Dictionary
	var braking := false
	var wheel_spin := 0.0
	var beam: SpotLight3D
	var driver: Human
	var patience := 1.0
	var details: Node3D
	var cab := false
	var keep := false             # somebody needs this car: never streamed out
	var hold := false             # stands still, passengers getting in
	var plan: Array[Vector2i] = []
	var goal: Array = []          # [from node, to node, metres along the lane]
	var full_stop := 0.0          # seconds spent standing at a stop sign
	var lat := 0.0                # metres left of the lane centre, negative towards the kerb
	var lat_to := 0.0
	var lat_max := 0.3            # sideways metres per metre driven
	var slope := 0.0
	var pass_end := -1.0          # lane position where overtaking is over
	var siren := false
	var siren_t := 0.0
	var flash: Array = []
	var horn: AudioStreamPlayer3D
	var aside := false            # making room for an ambulance

	func arrived() -> bool: return goal.size() > 0 and not on_curve and a == goal[0] and b == goal[1] and v < 0.5 and float(goal[2]) - s < 4.0

	static func right(d: Vector3) -> Vector3: return d.cross(Vector3.UP)
	func dir_in() -> Vector3: return (City.node_pos(b.x, b.y) - City.node_pos(a.x, a.y)).normalized()
	func dir_out() -> Vector3: return (City.node_pos(c.x, c.y) - City.node_pos(b.x, b.y)).normalized()
	func lane_start() -> Vector3: return City.node_pos(a.x, a.y) + dir_in() * 11.0 + right(dir_in()) * City.LANE
	func lane_len() -> float: return City.node_pos(a.x, a.y).distance_to(City.node_pos(b.x, b.y)) - 24.0
	func pt(q: float) -> Vector3:
		var p := _flat(q)
		p.y = City.road_h(p)
		return p
	func _flat(q: float) -> Vector3:
		if not on_curve:
			if q <= lane_len():
				var d := dir_in()
				return lane_start() + d * q - right(d) * offset(q)
			return _curve(clampf((q - lane_len()) / maxf(curve_len, 1.0), 0.0, 1.0))
		if q <= curve_len: return _curve(maxf(q, 0.0) / curve_len)
		return _curve(1.0) + dir_out() * (q - curve_len)
	## Sideways offset at a point of the lane: the way ahead leads from where the car is now to where it wants to be.
	## It fades out towards both junctions.
	func offset(q: float) -> float:
		if lat == 0.0 and lat_to == 0.0: return 0.0
		var o := move_toward(lat, lat_to, (q - s) * lat_max) if q >= s else lat - slope * (s - q)
		return o * smoothstep(0.0, 9.0, q) * smoothstep(0.0, 9.0, lane_len() - q)
	func _curve(t: float) -> Vector3:
		var n := City.node_pos(b.x, b.y)
		var d1 := dir_in()
		var d2 := dir_out()
		var p0 := n - d1 * 13.0 + right(d1) * City.LANE
		var p3 := n + d2 * 11.0 + right(d2) * City.LANE
		var k := p0.distance_to(p3) * 0.5
		var u := 1.0 - t
		return p0 * u * u * u + (p0 + d1 * k) * 3.0 * u * u * t + (p3 - d2 * k) * 3.0 * u * t * t + p3 * t * t * t
	func measure() -> void:
		curve_len = 0.0
		for q in 8: curve_len += _curve(q / 8.0).distance_to(_curve((q + 1) / 8.0))
	func turn() -> float: return dir_in().cross(dir_out()).y     # > 0 left, < 0 right

func _ready() -> void:
	process_physics_priority = -1

func hour_factor() -> float:
	var h: float = Game.clock
	return clampf(0.22 + 0.55 * exp(-pow((h - 8.5) / 2.2, 2.0)) + 0.78 * exp(-pow((h - 17.8) / 3.6, 2.0)) + 0.3 * smoothstep(7.0, 11.0, h) * (1.0 - smoothstep(19.0, 23.5, h)), 0.2, 1.0)

func target_count() -> int:
	if max_override >= 0: return max_override
	return int(26.0 * float(Settings.v.traffic) * hour_factor() * (0.75 if Game.wx[1] > 0.6 else 1.0))

func _neighbours(n: Vector2i) -> Array[Vector2i]:
	return City.links(n)

## Gives a car somewhere to go. The way comes from Route.plan().
func send(car: TrafficCar, way: Dictionary) -> void:
	car.goal = way.goal
	car.plan.assign(way.via)
	if not car.plan.is_empty() and not car.on_curve:
		car.c = car.plan.pop_front()
		car.measure()

func _pick_next(car: TrafficCar) -> void:
	if not car.plan.is_empty():
		car.c = car.plan.pop_front()
		car.measure()
		return
	var o := _neighbours(car.b)
	o.erase(car.a)
	var straight := Vector2i(-1, -1)
	for n in o: if (City.node_pos(n.x, n.y) - City.node_pos(car.b.x, car.b.y)).normalized().dot(car.dir_in()) > 0.9: straight = n
	if straight.x >= 0 and randf() < (0.82 if car.kind == "coastliner" else 0.55): car.c = straight
	else: car.c = o.pick_random()
	car.measure()

func spawn(a: Vector2i, b: Vector2i, s: float, kind := "", cab := false) -> TrafficCar:
	var car := TrafficCar.new()
	if kind == "" and randf() < 0.09:
		kind = "solano"
		cab = true
	if kind == "":
		var r := randf()
		for k in KINDS:
			r -= k[1]
			if r <= 0.0: kind = k[0]; break
		if kind == "": kind = "solano"
	car.kind = kind
	car.spec = Vehicle.SPECS[kind]
	car.a = a; car.b = b; car.s = s
	car.v0 = randf_range(10.5, 14.5) * (0.78 if kind == "coastliner" else 1.0)
	car.v = car.v0 * 0.6
	car.patience = randf_range(0.8, 1.3)
	car.sync_to_physics = false
	car.collision_layer = 4
	car.collision_mask = 0
	car.vis = Vehicle.visual(kind, Color(0.08, 0.46, 0.50) if kind == "coastliner" else (Color(0.86, 0.87, 0.88) if kind == "porter" and randf() < 0.7 else Vehicle.PAINTS.pick_random()))
	car.vis.paint.wear = 0.05 if cab or kind == "coastliner" else CarPaint.street_age()
	car.cab = cab
	if cab: Cabs.dress(car.vis, car.spec)
	car.add_child(car.vis.root)
	car.details = car.vis.root.find_child("Details", true, false)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(car.spec.W * 0.96, car.spec.H * 0.8, car.spec.L * 0.97)
	cs.shape = bx
	cs.position.y = car.spec.H * 0.5
	car.add_child(cs)
	_pick_next(car)
	_place(car)          # before entering the tree, or it would sweep in from the origin
	add_child(car)
	car.reset_physics_interpolation()
	cars.append(car)
	return car

func remove(car: TrafficCar) -> void:
	cars.erase(car)
	car.queue_free()

func clear() -> void:
	if is_instance_valid(Game.player): Game.player.leave_ride()
	if Game.world.cabs: Game.world.cabs.release()
	for c in cars.duplicate(): remove(c)
	if is_instance_valid(Game.player) and Game.player.vehicle: Game.player.exit_vehicle(true)     # never free a car with someone in it
	note_wear()
	for k in parked:
		if is_instance_valid(parked[k]): parked[k].queue_free()
	parked.clear()
	if is_instance_valid(owned_car): owned_car.queue_free()
	owned_car = null
	Game.world.harbour.clear()

func _place(car: TrafficCar) -> void:
	# two-point placement: rear axle follows the front one, so long vehicles track naturally
	var f := car.pt(car.s + car.spec.L * 0.28)
	var r := car.pt(car.s - car.spec.L * 0.28) if car.on_curve or car.s > car.spec.L * 0.28 else car.pt(car.s)
	if car.on_curve and car.s < car.spec.L * 0.28: r = car._curve(0.0) - car.dir_in() * (car.spec.L * 0.28 - car.s)
	var d := f - r
	if d.length() < 0.1: d = car.dir_in()
	car.transform = Transform3D(Basis.looking_at(d.normalized()), (f + r) * 0.5)

func _physics_process(dt: float) -> void:
	if not enabled or Game.world == null: return
	_frame += 1
	_clock += dt
	var obs: Array = []       # [position, radius, forward speed vector]
	var P: Node3D = Game.player if is_instance_valid(Game.player) else null
	var pv: Vehicle = P.vehicle if P else null
	if P and pv == null and P.ride == null: obs.append([P.global_position, 0.75, Vector3.ZERO, null])
	for v in get_tree().get_nodes_in_group("vehicle"):
		if v is Boat: continue
		if v.driver != null or v.linear_velocity.length() > 0.4 or City.on_road(v.global_position):
			for q in [-0.3, 0.3]: obs.append([v.global_position + v.global_basis.z * v.spec.L * q, v.spec.W * 0.48, v.linear_velocity, null, v])
	_sirens.assign(cars.filter(func(c: TrafficCar) -> bool: return c.siren))
	for q in Game.world.peds.crossing_positions(): obs.append([q, 0.9, Vector3.ZERO, null])
	for i in range(cars.size() - 1, -1, -1):
		var car := cars[i]
		if (i + _frame) % 4 == 0: _sense(car, obs)
		_advance(car, dt)
		if pv and not car.keep and car.flash.is_empty() and _will_hit(car, pv): _promote(car)
	_t -= dt
	if _t < 0.0:
		_t = 0.25
		_population()

func _sense(car: TrafficCar, obs: Array) -> void:
	car.gap = 1000.0
	car.gap_v = 0.0
	if car.siren: _drive_siren(car)
	elif not _sirens.is_empty() or car.aside: _make_room(car)
	var half: float = car.spec.L * 0.5
	var here := car.global_position
	var fw := -car.global_basis.z
	var look := 9.0 + car.v * 1.9
	var list: Array = []
	for o in obs:
		if o[0].distance_squared_to(here) < (look + 8.0) * (look + 8.0): list.append(o)
	for k in cars:
		if k == car: continue
		var d := k.global_position.distance_to(here)
		if d < look + 12.0:
			var kf := -k.global_basis.z
			for q in ([-0.32, 0.32] if k.spec.L < 7.0 else [-0.38, 0.0, 0.38]): list.append([k.global_position - kf * k.spec.L * q, k.spec.W * 0.5, kf * k.v, k, k])
	if not list.is_empty():
		var q := half + 0.5
		while q < half + look:
			var p := car.pt(car.s + q)
			var hit := false
			for o in list:
				var r: float = o[1] + car.spec.W * 0.5 + 0.22
				var dx: float = o[0].x - p.x
				var dz: float = o[0].z - p.z
				if dx * dx + dz * dz < r * r and absf(o[0].y - p.y) < 3.0 and (o[0] - here).dot(fw) > 0.0:
					var other: TrafficCar = o[3]
					# two cars blocking each other: the one with more patience gives way
					if other and other.v < 0.3 and car.stuck > 4.0 * car.patience and other.stuck < car.stuck and car.on_curve: continue
					hit = true
					car.gap = maxf(0.05, q - half - 0.6)
					car.gap_v = maxf(0.0, o[2].dot(fw))
					_blocked_by(car, o, half)
					break
			if hit: break
			q += 1.3
	if car.hold:
		car.gap = 0.05
		car.gap_v = 0.0
		return
	if car.goal.size() > 0 and not car.on_curve and car.a == car.goal[0] and car.b == car.goal[1]:
		var rest: float = float(car.goal[2]) - car.s + 2.0
		if rest < car.gap:
			car.gap = maxf(0.05, rest)
			car.gap_v = 0.0
	if car.on_curve:
		car.full_stop = 0.0
		return
	# signals and junction courtesy
	var to_line: float = car.lane_len() - half - 0.4 - car.s
	if car.b.x > 4:                  # island junctions have no lights: whoever is nearer goes first
		if to_line > -1.0 and to_line < 30.0 and has_stop(car.a, car.b) and car.full_stop < 0.9:
			if car.v < 0.15 and to_line < 3.5: car.full_stop += get_physics_process_delta_time() * 4.0
			if to_line - 0.2 < car.gap:
				car.gap = maxf(0.05, to_line)
				car.gap_v = 0.0
		if to_line > -1.0 and to_line < 14.0 and City.links(car.b).size() > 2:
			for k in cars:
				if k == car or k.b != car.b or k.a == car.a: continue
				var kl: float = k.lane_len() - k.spec.L * 0.5 - 0.4 - k.s
				if (k.on_curve and k.s < k.curve_len * 0.8) or (not k.on_curve and k.v > 0.5 and kl < to_line and kl < 14.0):
					if to_line - 0.2 < car.gap:
						car.gap = maxf(0.05, to_line)
						car.gap_v = 0.0
		return
	if to_line > -1.0 and to_line < 45.0:
		var axis := 0 if absf(car.dir_in().z) > 0.5 else 1
		var st: int = Game.world.signal_state(axis, (car.b.x + car.b.y) % 2)
		var hold := st == 2 or (st == 1 and to_line > car.v * car.v / 9.0)
		if car.siren and hold:           # crosses on red, but only through an empty junction
			hold = false
			for k in cars:
				if k != car and k.b == car.b and k.on_curve: hold = true
			for q in Game.world.peds.crossing_positions(): if q.distance_to(City.node_pos(car.b.x, car.b.y)) < 17.0: hold = true
		if not hold and to_line < 7.0:
			var exit := car._curve(1.0) + car.dir_out() * 3.0
			for k in cars:
				if k == car: continue
				if k.v < 2.0 and k.global_position.distance_to(exit) < half + k.spec.L * 0.5 + 1.0: hold = true
				if car.turn() > 0.5 and k.b == car.b and k.dir_in().dot(car.dir_in()) < -0.9 and not k.on_curve and k.turn() < 0.5 and k.lane_len() - k.s < 24.0 and k.v > 1.0: hold = true
				if car.turn() > 0.5 and k.on_curve and k.b == car.b and k.dir_in().dot(car.dir_in()) < -0.5 and k.turn() < 0.5: hold = true
		if hold and to_line - 0.2 < car.gap:
			car.gap = maxf(0.05, to_line)
			car.gap_v = 0.0

## The ring road of Lantern Key gives way to the bridge road and has stop signs there.
static func has_stop(a: Vector2i, b: Vector2i) -> bool: return b == Vector2i(5, 0) and a.x == 5

func _advance(car: TrafficCar, dt: float) -> void:
	var v0 := car.v0 * lerpf(1.0, 0.78, Game.wet) * (0.75 if Game.wx[2] > 0.012 else 1.0)       # slower on a wet road and in fog
	if car.pass_end >= 0.0:
		v0 = minf(v0, 7.5)
		if car.on_curve or car.s > car.pass_end:
			car.pass_end = -1.0
			car.lat_to = 0.0
			car.lat_max = 0.3
	if car.aside: v0 = minf(v0, 3.0)
	if car.siren and not car.on_curve and car.lane_len() - car.s < 20.0 and Game.world.signal_state(0 if absf(car.dir_in().z) > 0.5 else 1, (car.b.x + car.b.y) % 2) == 2: v0 = 5.0
	var lat0 := car.lat
	car.lat = 0.0 if car.on_curve else move_toward(car.lat, car.lat_to, car.v * dt * car.lat_max)
	car.slope = lerpf(car.slope, (car.lat - lat0) / maxf(car.v * dt, 0.001) if car.v > 0.2 else car.slope, 1.0 - exp(-6.0 * dt))
	if car.on_curve: v0 = minf(v0, 5.2 if absf(car.turn()) > 0.5 else v0)
	elif car.lane_len() - car.s < 22.0 and absf(car.turn()) > 0.5: v0 = minf(v0, 5.5 + (car.lane_len() - car.s) * 0.3)
	# Intelligent Driver Model
	var dvv := car.v - car.gap_v
	var want := 1.8 + maxf(0.0, car.v * lerpf(1.25, 1.7, Game.wet) + car.v * dvv / (2.0 * sqrt(1.9 * 3.0)))
	var acc := 1.9 * (1.0 - pow(car.v / maxf(v0, 0.1), 4.0) - pow(want / maxf(car.gap, 0.05), 2.0))
	acc = clampf(acc, -8.5, 2.2)
	car.gap = maxf(0.05, car.gap - maxf(0.0, car.v - car.gap_v) * dt)
	car.v = maxf(0.0, car.v + acc * dt)
	if car.v < 0.05 and acc < 0.0: car.v = 0.0
	car.braking = acc < -0.7 or car.v < 0.2
	car.stuck = car.stuck + dt if car.v < 0.25 else 0.0
	car.s += car.v * dt
	if not car.on_curve and car.s > car.lane_len():
		car.s -= car.lane_len()
		car.on_curve = true
	elif car.on_curve and car.s > car.curve_len:
		car.s -= car.curve_len
		car.on_curve = false
		car.a = car.b
		car.b = car.c
		_pick_next(car)
	_place(car)
	var side := 0
	if absf(car.turn()) > 0.5 and (car.on_curve or car.lane_len() - car.s < 34.0): side = -1 if car.turn() > 0.0 else 1
	elif car.pass_end >= 0.0: side = -1
	elif car.lat > 0.6 and car.lat_to == 0.0 or car.aside: side = 1
	var lit := side != 0 and fmod(_clock + car.patience * 3.0, 0.72) < 0.38
	car.vis.lamps.left.visible = lit and side < 0
	car.vis.lamps.right.visible = lit and side > 0
	if not car.flash.is_empty():
		Rescue.blink(car, _clock)
		if car.siren:
			car.siren_t += dt
			if car.siren_t > Rescue.TIME:
				car.siren = false
				car.lat_to = 0.0
				car.v0 = 12.0
				car.horn.stop()
	car.wheel_spin += car.v * dt / 0.34
	for w in car.vis.wheels:
		if not w.has("base"): w.base = w.node.basis
		w.node.basis = Basis(Vector3.RIGHT, fposmod(car.wheel_spin, TAU)) * w.base

var _sirens: Array[TrafficCar] = []

## Something stands in the lane ahead. Parked and waiting vehicles are overtaken when the other lane is free
## far enough; until then the car waits with enough room to pull out.
func _blocked_by(car: TrafficCar, o: Array, half: float) -> void:
	if car.on_curve or car.pass_end >= 0.0 or car.aside or car.hold or o.size() < 5 or o[2].length() > 0.3: return
	var it: Node3D = o[4]
	if it is TrafficCar and not (it.hold or it.arrived() or it.keep and it.stuck > 3.0): return
	if it is Vehicle and it.driver != null and it.linear_velocity.length() > 0.2: return
	var d := car.dir_in()
	if absf(d.dot(-it.global_basis.z)) < 0.8 and it is Vehicle: return      # lies across the road
	var rel := it.global_position - (car.lane_start() + d * car.s)
	var left := -TrafficCar.right(d)
	var need: float = rel.dot(left) + (it.spec.W + car.spec.W) * 0.5 + 0.45
	if need < 0.3 or need > 4.4: return
	var end: float = car.s + rel.dot(d) + it.spec.L * 0.5 + half + 1.0
	if car.lane_len() - end < 18.0: return
	if way_free(car, end, it):
		car.pass_end = end
		car.lat_to = need
		car.lat_max = clampf(need / maxf(car.gap + 1.0, 0.5), 0.3, 1.0)
	else: car.gap = maxf(0.05, car.gap - 6.0)

## Nobody comes towards the car while it is on the wrong side, and there is a place to return to.
func way_free(car: TrafficCar, end: float, around: Node3D) -> bool:
	var d := car.dir_in()
	var left := -TrafficCar.right(d)
	var from := car.lane_start() + d * car.s
	var L := end - car.s + 8.0
	var all: Array = []
	for k in cars: if k != car: all.append([k, k.v])
	for v in get_tree().get_nodes_in_group("vehicle"): if not v is Boat: all.append([v, v.linear_velocity.length()])
	for q in all:
		var k: Node3D = q[0]
		if k == around: continue
		var rel := k.global_position - from
		var along := rel.dot(d)
		var side := rel.dot(left)
		if absf(rel.y) > 3.0: continue
		if side > 1.6 and side < 6.8 and along > -3.0 and along < L + maxf(q[1], 6.0) * L / 5.0 + 6.0 and (-k.global_basis.z).dot(d) < 0.3: return false
		if absf(side) < 1.6 and along > end - car.s - 2.0 and along < L + 6.0: return false
	return true

## Pulls over to the kerb while an ambulance passes.
func _make_room(car: TrafficCar) -> void:
	var was := car.aside
	car.aside = false
	for k in _sirens:
		if k == car or car.on_curve: continue
		var d := car.dir_in()
		var rel := k.global_position - car.global_position
		if absf(rel.dot(TrafficCar.right(d))) > 9.0 or absf(rel.y) > 3.0: continue
		var along := rel.dot(d)
		var same: bool = k.dir_in().dot(d) > 0.9
		if car.lane_len() - car.s < 16.0: continue
		if (same and along < 7.0 and along > -55.0) or (not same and k.dir_in().dot(d) < -0.9 and along > -4.0 and along < 45.0): car.aside = true
	if car.aside and car.pass_end < 0.0: car.lat_to = -1.2
	elif was and car.pass_end < 0.0: car.lat_to = 0.0

func siren_near(at: Vector3) -> bool:
	for k in _sirens: if is_instance_valid(k) and k.global_position.distance_to(at) < 45.0: return true
	return false

func _drive_siren(car: TrafficCar) -> void:
	if car.pass_end >= 0.0: return
	car.lat_to = 0.0
	if car.on_curve: return
	for k in cars:
		if k == car: continue
		var rel := k.global_position - car.global_position
		var along := rel.dot(car.dir_in())
		if along > -7.0 and along < 45.0 and absf(rel.dot(TrafficCar.right(car.dir_in()))) < 4.4 and k.dir_in().dot(car.dir_in()) > 0.9: car.lat_to = 1.75

## Sends an ambulance through the streets around the camera.
func rescue(a: Vector2i, b: Vector2i, s: float) -> TrafficCar:
	var car := spawn(a, b, s, "porter")
	car.siren = true
	car.v0 = 17.0
	Rescue.dress(car)
	return car

func _will_hit(car: TrafficCar, pv: Vehicle) -> bool:
	var rel := pv.linear_velocity + car.global_basis.z * car.v
	if rel.length() < 2.5: return false
	var d := car.to_local(pv.global_position + rel * 0.06)
	return absf(d.y) < 2.5 and absf(d.x) < (car.spec.W + pv.spec.W) * 0.5 + 0.35 and absf(d.z) < (car.spec.L + pv.spec.L) * 0.5 + 0.35

## Swaps a scripted car for a fully simulated one when the player is about to collide with it.
func _promote(car: TrafficCar) -> void:
	var v := Vehicle.make(car.kind, car.vis.paint.albedo_color)
	v.vis_wear = car.vis.paint.wear
	v.locked = false
	Game.world.add_child(v)
	v.global_transform = car.global_transform.translated(Vector3.UP * 0.12)
	v.linear_velocity = -car.global_basis.z * car.v
	v.reset_physics_interpolation()
	remove(car)
	parked["x%d" % v.get_instance_id()] = v
	Game.toast.emit(["Watch the paint!", "Easy on the throttle!", "Insurance will love this", "Eyes on the road!"].pick_random())

func _population() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var at := cam.global_position
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		var d := c.global_position.distance_to(at)
		var seen := cam.is_position_in_frustum(c.global_position)
		if not c.keep and (d > FAR + 40.0 or (c.stuck > 45.0 and (not seen or d > 90.0))):
			if d <= FAR: stuck_removed += 1
			remove(c)
			continue
		c.details.visible = d < 70.0
		var night = Game.night_amount() > 0.25 or Game.wx[2] > 0.004
		if c.vis.has("headlight"): c.vis.headlight.emission_energy_multiplier = 4.5 if night else 0.25
		if c.vis.has("taillight"): c.vis.taillight.emission_energy_multiplier = 5.0 if c.braking else (1.3 if night else 0.0)
		if night and d < 55.0 and c.beam == null and not Settings.is_mobile:
			c.beam = SpotLight3D.new()
			c.beam.position = Vector3(0, c.spec.H * 0.42, -c.spec.L * 0.5)
			c.beam.rotation.x = -0.10
			c.beam.spot_range = 24.0
			c.beam.spot_angle = 38.0
			c.beam.light_energy = 3.5
			c.beam.light_color = Color(1, 0.94, 0.85)
			c.add_child(c.beam)
			Looks.on_spot(c.beam, 11.0, 2.6)
		elif c.beam and (not night or d > 70.0):
			c.beam.queue_free()
			c.beam = null
		if d < 34.0 and c.driver == null and (Settings.v.density >= 0.75 or c.keep):
			c.driver = Human.make("ped0%d" % randi_range(1, 9))
			c.add_child(c.driver)
			c.driver.position = c.vis.seat + Vehicle.seat_offset(c.kind, c.driver.pelvis_rest())
			c.driver.rotation.x = Vehicle.lean(c.kind)
			c.driver.play("drive", 0.0, 0.0)
		elif c.driver and d > 50.0:
			c.driver.queue_free()
			c.driver = null
	_call_t -= 0.25
	var urgent := _call_t < 0.0 and max_override < 0 and target_count() > 3
	if cars.size() < target_count() or urgent:
		for tries in 6:
			var n := Vector2i(randi() % 5, randi() % City.NJ)
			if at.x > 150.0 or (at.x > -80.0 and at.x < 150.0 and absf(at.z - Key.BZ) < 160.0 and tries < 2): n = Vector2i(5, randi() % Key.NODES.size())
			var m: Vector2i = _neighbours(n).pick_random()
			if n.x == 5 and randf() < 0.35: m = Key.GATE if n.y == 0 else m
			if m == Key.GATE and n.x == 5 and randf() < 0.5:
				m = n
				n = Key.GATE
			var gap := City.node_pos(m.x, m.y) - City.node_pos(n.x, n.y)
			var s := randf_range(8.0, gap.length() - 45.0)
			var dir := gap.normalized()
			var p := City.node_pos(n.x, n.y) + dir * (11.0 + s) + TrafficCar.right(dir) * City.LANE
			p.y = City.road_h(p)
			var d := p.distance_to(at)
			if d < 30.0 or d > FAR or (d < NEAR and cam.is_position_in_frustum(p + Vector3.UP)): continue
			var free := true
			for c in cars:
				if c.global_position.distance_to(p) < 15.0: free = false
			for v in get_tree().get_nodes_in_group("vehicle"):
				if v.global_position.distance_to(p) < 12.0: free = false
			if free:
				if urgent and d > 95.0 and n.x < 5:
					rescue(n, m, s)
					_call_t = randf_range(170.0, 340.0)
				else: spawn(n, m, s)
				break
	_parking(at, cam)

func _slot(i: int, j: int, side: int, q: int) -> Transform3D:
	# kerbside spaces along the avenues
	var x: float = City.AV[i] + side * 5.75
	return Transform3D(Basis(Vector3.UP, PI if side < 0 else 0.0), Vector3(x, 0.12, City.ST[j] + 21.0 + q * 8.2))

func _parking(at: Vector3, cam: Camera3D) -> void:
	var limit := int(12 * float(Settings.v.traffic))
	for k in parked.keys():
		var v: Variant = parked[k]
		if not is_instance_valid(v): parked.erase(k)
		elif v.driver == null and v.global_position.distance_to(at) > 165.0:
			v.queue_free()
			parked.erase(k)
	if parked.size() >= limit: return
	for i in 5:
		for j in City.NJ - 1:
			var mid := Vector3(City.AV[i], 0, City.ST[j] + 50)
			if mid.distance_to(at) > 160.0: continue
			for q in 14:
				var h := hash(Vector3i(i, j, q))
				if h % 100 > 30: continue
				var id := "%d_%d_%d" % [i, j, q]
				if parked.has(id): continue
				var t := _slot(i, j, -1 if q % 2 else 1, q / 2)
				var d := t.origin.distance_to(at)
				if d > 125.0 or (d < 70.0 and cam.is_position_in_frustum(t.origin) and not _first): continue
				var ok := true
				for v in get_tree().get_nodes_in_group("vehicle"):
					if v.global_position.distance_to(t.origin) < 7.0: ok = false
				if not ok: continue
				var v := Vehicle.make(["solano", "mesa", "solano", "vireo", "porter", "mesa"][h / 100 % 6], Vehicle.PAINTS[h / 700 % 10])
				Game.world.add_child(v)
				v.global_transform = t
				v.reset_physics_interpolation()
				parked[id] = v
				return
	var isle := Key.slots()
	for q in isle.size():
		var h := hash(Vector2i(q, 77))
		var id := "key_%d" % q
		var t: Transform3D = isle[q]
		var d := t.origin.distance_to(at)
		if h % 100 > 55 or parked.has(id) or d > 125.0 or (d < 70.0 and cam.is_position_in_frustum(t.origin) and not _first): continue
		var ok := true
		for v in get_tree().get_nodes_in_group("vehicle"):
			if v.global_position.distance_to(t.origin) < 7.0: ok = false
		if not ok: continue
		var v := Vehicle.make(["mesa", "solano", "porter", "mesa"][h / 100 % 4], Vehicle.PAINTS[h / 700 % 10])
		Game.world.add_child(v)
		v.global_transform = t
		v.reset_physics_interpolation()
		parked[id] = v
		return
	_first = false
var _first := true
var _call_t := 150.0            ## until the next ambulance

func prewarm() -> void:
	_first = true
	for q in 60: _population()

## Remembers the condition of the player's car before it is put away or saved.
func note_wear() -> void:
	if is_instance_valid(owned_car): Game.car_health[owned_car.id] = owned_car.health

## Player's own car, delivered near a position or put exactly where it was saved. Damage stays until it is repaired.
func deliver_owned(kind: String, near: Vector3, exact := Transform3D.IDENTITY) -> Vehicle:
	if is_instance_valid(owned_car):
		if owned_car.driver != null: return owned_car
		note_wear()
		owned_car.queue_free()
	var best := exact if exact != Transform3D.IDENTITY else free_slot(near, owned_car)
	var c: Array = Game.car_colors.get(kind, [0.02, 0.28, 0.27])
	owned_car = Vehicle.make(kind, Color(c[0], c[1], c[2]))
	Game.world.add_child(owned_car)
	owned_car.global_transform = best
	owned_car.reset_physics_interpolation()
	var h := float(Game.car_health.get(kind, 100.0))
	if h < 99.0: owned_car.apply_wear(h)
	var mods: Variant = Game.car_mods.get(kind)
	if mods is Array and mods.size() == 2: owned_car.set_mods(int(mods[0]), int(mods[1]))
	return owned_car

## Nearest empty kerbside space.
func free_slot(near: Vector3, ignore: Vehicle = null) -> Transform3D:
	var best := _slot(0, 4, 1, 0)
	var bd := INF
	for i in 5:
		for j in City.NJ - 1:
			for side in [-1, 1]:
				for q in 7:
					var t := _slot(i, j, side, q)
					var d := t.origin.distance_to(near)
					if d > bd or d < 4.0: continue
					var ok := true
					for v in get_tree().get_nodes_in_group("vehicle"):
						if v != ignore and v.global_position.distance_to(t.origin) < 6.5: ok = false
					if ok:
						bd = d
						best = t
	for t in Key.slots():
		var d := t.origin.distance_to(near)
		if d > bd or d < 4.0: continue
		var ok := true
		for v in get_tree().get_nodes_in_group("vehicle"):
			if v != ignore and v.global_position.distance_to(t.origin) < 6.5: ok = false
		if ok:
			bd = d
			best = t
	return best

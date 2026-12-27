class_name Cabs
extends Node3D
## Taxis: called from the phone or boarded at a red light, driven by the traffic system from kerb to kerb.
signal finished(paid: int)
const BASE := 4
const PER_KM := 12.0
const PLACES := [["Kai's home", City.HOME + Vector3(11, 0, 4)], ["Sol & Salt", City.CAFE], ["Rex's Garage", City.GARAGE], ["Threadline", City.BOUTIQUE], ["Halcyon Pier", Vector3(-3, 0, City.PIER_Z)], ["Central Plaza", Vector3(-220, 0, 50)], ["Cypress Grove", Vector3(-320, 0, 150)], ["Harbour office", Port.BOSS], ["Fish Market", Vector3(-219, 0, 430)], ["Lantern Key", Vector3(478, 0, Key.BZ)]]
var car: Node3D              ## cab that was called or is being ridden
var phase := ""              ## "", coming, waiting, riding
var fare := 0
var _goal: Array = []
var _length := 1.0
var _wait := 0.0
var _stop := false
var _want := Vector3.ZERO

static func dress(vis: Dictionary, spec: Dictionary) -> void:
	vis.paint.albedo_color = Color(0.93, 0.62, 0.05)
	var box := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.62, 0.17, 0.20)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.93, 0.80)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.80, 0.42)
	m.emission_energy_multiplier = 0.5
	b.material = m
	box.mesh = b
	box.position = Vector3(0, spec.H + 0.075, 0.12)
	box.visibility_range_end = 150.0
	vis.root.add_child(box)
	for s in [0.0, PI]:
		var t := Label3D.new()
		t.text = "TAXI"
		t.font_size = 48
		t.pixel_size = 0.0030
		t.outline_size = 0
		t.modulate = Color(0.06, 0.06, 0.07)
		t.rotation.y = s
		t.position = Vector3(0, 0, 0.103 if s == 0.0 else -0.103)
		t.visibility_range_end = 60.0
		box.add_child(t)

func _road(p: Vector3) -> Array: return Route.pieces(p)

## Sends a cab to the road next to the caller.
func order(at: Vector3) -> bool:
	if phase != "": return false
	var near := _road(at)
	if near.is_empty() or near[0][3] > 70.0:
		Game.toast.emit("No road close enough for a cab")
		return false
	var T: Node3D = Game.world.traffic
	var best := {}
	for q in 2 if near.size() > 1 else 1:              # the caller's side of the road first
		var g: Array = near[q]
		for n in City.links(g[0]):
			if n == g[1]: continue
			var L: float = Route._len(n, g[0]) - 24.0
			for s: float in [L * 0.55, L * 0.25, L * 0.8]:
				var dir: Vector3 = (City.node_pos(g[0].x, g[0].y) - City.node_pos(n.x, n.y)).normalized()
				var p := City.node_pos(n.x, n.y) + dir * (11.0 + s) + dir.cross(Vector3.UP) * City.LANE
				var free := true
				for v in get_tree().get_nodes_in_group("vehicle"): if v.global_position.distance_to(p) < 11.0: free = false
				for c in T.cars: if c.global_position.distance_to(p) < 14.0: free = false
				if not free: continue
				var cam := get_viewport().get_camera_3d()
				var score := (0 if cam and cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) < 160.0 else 2) + (1 - q)
				if best.is_empty() or score > best.score: best = {"n": n, "g": g, "s": s, "score": score}
		if not best.is_empty() and best.score == 3: break
	if best.is_empty():
		Game.toast.emit("Every cab is busy. Try again in a minute")
		return false
	car = T.spawn(best.n, best.g[0], best.s, "solano", true)
	car.keep = true
	car.v0 = 14.0
	var via: Array[Vector2i] = [best.g[1]]
	T.send(car, {"via": via, "goal": best.g})
	phase = "coming"
	_wait = 0.0
	Game.toast.emit("A cab is on its way")
	return true

## A cab standing within arm's reach: the one that was called, or any other in traffic.
func near(p: Vector3) -> Node3D:
	if phase == "riding": return null
	for c in Game.world.traffic.cars:
		if not c.cab or c.v > 1.0 or c.on_curve or c.global_position.distance_to(p) > 8.0: continue
		var l: Vector3 = c.to_local(p)
		if absf(l.x) < c.spec.W * 0.5 + 2.0 and absf(l.z) < c.spec.L * 0.5 + 2.0: return c
	return null

func price(from: Node3D, to: Vector3) -> int:
	var r := _way(from, to)
	return 0 if r.is_empty() else _cost(r.length)

## The drivers do not forget who stood up for the bay.
func _cost(metres: float) -> int:
	var c := BASE + ceilf(metres / 1000.0 * PER_KM)
	return int(ceilf(c * 0.5)) if Game.choices.get("high_water", "") == "press" else int(c)

func _way(c: Node3D, to: Vector3) -> Dictionary:
	if c.on_curve: return Route.plan(c.b, c.c, 0.0, _road(to))
	return Route.plan(c.a, c.b, c.s, _road(to))

func board(c: Node3D, to: Vector3, instant := false) -> bool:
	var r := _way(c, to)
	if r.is_empty() or phase == "riding": return false
	var cost := _cost(r.length)
	if Game.money < cost:
		Game.toast.emit("Not enough money")
		return false
	if is_instance_valid(car) and car != c: release()
	car = c
	car.keep = true
	car.hold = true
	phase = "riding"
	_stop = false
	if not await Game.player.ride_in(c, instant):
		release()
		return false
	if not is_instance_valid(car) or phase != "riding": return false
	r = _way(car, to)
	fare = cost
	_length = maxf(r.length, 1.0)
	_goal = r.goal
	_want = to
	car.v0 = 14.5
	car.hold = false
	Game.world.traffic.send(car, r)
	return true

## Asks the driver to pull over at the next possible place.
func stop_here() -> void:
	if phase != "riding" or _stop: return
	_stop = true
	Game.toast.emit("The driver pulls over")

## The rest of the trip passes in a blink, the clock keeps the time it would have taken.
func skip() -> void:
	if phase != "riding" or car.hold: return
	var g: Array = _goal
	var T: Node3D = Game.world.traffic
	Game.clock += _left() / 9.0 * Game.clock_rate
	if Game.clock >= 24.0:
		Game.clock -= 24.0
		Game.day += 1
	Game.hud.fade_through()
	car.on_curve = false
	car.a = g[0]
	car.b = g[1]
	car.s = g[2] - 2.0
	car.v = 0.0
	car.plan.clear()
	T._pick_next(car)
	T._place(car)
	car.reset_physics_interpolation()
	for c in T.cars.duplicate():
		if c != car and not c.keep and c.global_position.distance_to(car.global_position) < 14.0: T.remove(c)
	Game.player.global_position = car.global_position
	Game.world.stream_all_near(car.global_position)

func _left() -> float:
	if not is_instance_valid(car): return 0.0
	var r := Route.plan(car.b, car.c, 0.0, [_goal]) if car.on_curve else Route.plan(car.a, car.b, car.s, [_goal])
	if not car.on_curve and car.a == _goal[0] and car.b == _goal[1]: return maxf(0.0, _goal[2] - car.s)
	return r.get("length", 0.0)

func text() -> String:
	if phase == "riding" and is_instance_valid(car): return "%s   %d m   $%d" % [tr("On the way"), int(_left()), fare]
	return ""

## The cab goes back to ordinary traffic.
func release() -> void:
	if is_instance_valid(car):
		car.keep = false
		car.hold = false
		car.goal = []
		car.plan.clear()
	car = null
	phase = ""

func _process(dt: float) -> void:
	if phase == "": return
	if not is_instance_valid(car) or not is_instance_valid(Game.player):
		car = null
		phase = ""
		return
	match phase:
		"coming":
			_wait += dt
			if car.arrived():
				phase = "waiting"
				_wait = 0.0
				Audio.at("horn", car.global_position, -8.0, 1.1)
				Game.toast.emit("Your cab is here")
			elif _wait > 150.0:
				Game.toast.emit("The cab got stuck in traffic")
				release()
		"waiting":
			_wait += dt
			if _wait > 60.0:
				Game.toast.emit("The cab could not wait any longer")
				release()
		"riding":
			if Game.player.ride == null:
				if not Game.player._busy: release()
				return
			if _stop and not car.on_curve and car.goal.size() > 0 and (car.goal[0] != car.a or car.goal[1] != car.b or car.goal[2] - car.s > 30.0) and car.lane_len() - car.s > 26.0:
				var done := clampf(1.0 - _left() / _length, 0.0, 1.0)
				fare = maxi(mini(BASE, fare), int(ceil(fare * done)))
				_goal = [car.a, car.b, car.s + 7.0 + car.v * 1.4, 0.0]
				car.goal = _goal
			if car.arrived():
				car.hold = true
				var paid := fare
				Game.pay(-mini(fare, Game.money))
				Game.player.leave_ride()
				release()
				finished.emit(paid)

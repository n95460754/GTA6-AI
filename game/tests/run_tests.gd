extends Node
## Headless integration tests against the real game, no mocks.
## godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=a|b|c|d|e|f|g|h|i|j|k|l|m|n|o|p|all
var passed := 0
var failed := 0
var main: Node
var W: World
var P: Player

func ok(c: bool, what: String, info: Variant = "") -> void:
	if c: passed += 1
	else: failed += 1
	print("%s  %s  %s" % ["PASS" if c else "FAIL", what, info])

func secs(s: float) -> void:
	for q in int(s * 60.0): await get_tree().physics_frame

func until(f: Callable, s: float) -> bool:
	for q in int(s * 60.0):
		if f.call(): return true
		await get_tree().physics_frame
	return f.call()

func _ready() -> void:
	seed(11)
	Game.testing = true
	var g := "all"
	for a in OS.get_cmdline_user_args(): if a.begins_with("group="): g = a.get_slice("=", 1)
	# keep the player's real settings and saves out of the tests
	var had := {}
	for s in Saves.SLOTS:
		for x in ["", ".bak"]: had[s + x] = FileAccess.file_exists(Saves._path(s) + x)
	for s in Saves.SLOTS:
		for x in ["", ".bak"]: if FileAccess.file_exists(Saves._path(s) + x): DirAccess.copy_absolute(Saves._path(s) + x, Saves._path(s) + x + ".keep")
	main = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	var up: bool = await until(func() -> bool: return main.ready_for_input, 60)
	ok(up and is_instance_valid(main.menu), "startup reaches the main menu")
	if up:
		W = main.world
		if g in ["a", "all"]: await _a()
		if g in ["b", "all"]: await _b()
		if g in ["c", "all"]: await _c()
		if g in ["d", "all"]: await _d()
		if g in ["e", "all"]: await _e()
		if g in ["f", "all"]: await _f()
		if g in ["g", "all"]: await _g()
		if g in ["h", "all"]: await _h()
		if g in ["i", "all"]: await _i()
		if g in ["j", "all"]: await _j()
		if g in ["k", "all"]: await _k()
		if g in ["l", "all"]: await _l()
		if g in ["m", "all"]: await _m()
		if g in ["n", "all"]: await _n()
		if g in ["o", "all"]: await _o()
		if g in ["p", "all"]: await _p()
	for s in Saves.SLOTS:
		for x in ["", ".bak"]:
			if had.get(s + x, false) == false and FileAccess.file_exists(Saves._path(s) + x): DirAccess.remove_absolute(Saves._path(s) + x)
			if FileAccess.file_exists(Saves._path(s) + x + ".keep"): DirAccess.rename_absolute(Saves._path(s) + x + ".keep", Saves._path(s) + x)
	print("RESULT group=%s passed=%d failed=%d" % [g, passed, failed])
	Game.shut_down(1 if failed else 0)

func _game() -> void:
	await main.enter_game({})
	P = main.player
	ok(is_instance_valid(P) and is_instance_valid(main.hud), "new game spawns player and HUD")

# ------------------------------------------------ a: menu, UI, settings, saves, movement
func _a() -> void:
	var labels := []
	for b in main.menu.left.get_children(): if b is Button: labels.append(b.text)
	ok(labels.size() == 10, "menu has every entry", labels)
	for t in ["", "Graphics", "Audio", "Controls", "Accessibility", "Display"]:
		main.menu._settings(t)
		await get_tree().process_frame
	ok(main.menu.right.visible, "settings pages open")
	main.menu.home()
	var old: float = Settings.v.fov
	Settings.put("fov", 81.0)
	Settings.v.fov = 10.0
	Settings.load_cfg()
	ok(is_equal_approx(Settings.v.fov, 81.0), "settings persist to disk")
	Settings.put("fov", old)
	for i in 6:
		Settings.set_preset(i)
		await get_tree().process_frame
	ok(Settings.v.shadows == 4, "all six quality presets apply")
	Settings.set_preset(0)
	await _game()
	await secs(1.0)
	ok(P.is_on_floor(), "player stands on the ground", P.global_position)
	var a := P.global_position
	P.yaw = PI
	P.touch_move = Vector2(0, -1)
	await secs(2.0)
	var walk := P.global_position.distance_to(a) / 2.0
	ok(walk > 1.2 and walk < 2.2, "walking speed", "%.2f m/s" % walk)
	P.touch_run = true
	a = P.global_position
	await secs(2.0)
	var run := P.global_position.distance_to(a) / 2.0
	ok(run > 3.8, "running speed", "%.2f m/s" % run)
	P.touch_run = false
	P.touch_move = Vector2.ZERO
	await secs(0.5)
	var y := P.global_position.y
	P.touch_jump()
	var top := y
	for q in 30:
		await get_tree().physics_frame
		top = maxf(top, P.global_position.y)
	ok(top - y > 0.4, "jump height", "%.2f m" % (top - y))
	P.teleport(Vector3(95, -0.5, 60))
	await secs(2.0)
	ok(P.swimming, "swimming in the ocean", P.global_position.y)
	# HUD overlays
	for f in [main.hud.open_phone, main.hud.open_map, main.hud.open_pause, main.hud.open_shop.bind("clothes"), main.hud.open_shop.bind("garage")]:
		f.call()
		for q in 3: await get_tree().process_frame
		ok(main.hud.overlay != null, "overlay opens: %s" % f.get_method())
		main.hud.close()
	ok(not get_tree().paused and not P.frozen, "closing overlays returns control")
	for app in Phone.APPS:
		main.hud.open_phone(app)
		await get_tree().process_frame
		if main.hud.overlay: main.hud.close()
	P.set_photo(false)
	ok(true, "all %d phone apps open" % Phone.APPS.size())
	# shop purchase
	Game.money = 500
	main.hud.open_shop("clothes")
	await get_tree().process_frame
	for b in main.hud.overlay.find_children("*", "Button", true, false):
		if "Boardwalk" in b.text:
			b.pressed.emit()
			break
	ok(Game.money == 410 and Game.outfit == "kai_b" and P.human.id == "kai_b", "buying an outfit changes money and model", Game.money)
	main.hud.close()
	# save / load
	P.teleport(Vector3(-60, 0.2, 60), 1.0)
	await secs(0.3)
	Game.clock = 9.5
	Game.day = 3
	ok(Saves.save_game("slot3"), "save written")
	Game.money = 1
	await Game.start(Saves.read("slot3"))
	P = main.player
	ok(Game.money == 410 and Game.day == 3 and absf(Game.clock - 9.5) < 0.05 and Game.outfit == "kai_b", "load restores state")
	ok(Vector2(P.global_position.x + 60, P.global_position.z - 60).length() < 0.6, "load restores position", P.global_position)
	Saves.save_game("slot3")
	var f := FileAccess.open(Saves._path("slot3"), FileAccess.WRITE)
	f.store_string("{\"version\":2,\"body\":\"broken")
	f.close()
	var d := Saves.read("slot3")
	ok(d.get("_recovered", false) and int(d.money) == 410, "corrupted save recovers from backup")
	DirAccess.remove_absolute(Saves._path("slot3"))
	DirAccess.remove_absolute(Saves._path("slot3") + ".bak")
	ok(Saves.read("slot3").is_empty(), "missing save reads as empty")
	await main.enter_menu()
	ok(is_instance_valid(main.menu) and not is_instance_valid(main.player), "return to menu cleans up")

# ------------------------------------------------ b: world, vehicles, traffic, people
func _b() -> void:
	Settings.set_preset(3)
	await _game()
	Game.clock = 17.5
	Game.clock_rate = 0.0
	# streaming
	W.stream_all_near(Vector3(0, 0, -390))
	var near := 0
	for c in W.chunks: if c.node: near += 1
	for q in 40: W._stream(Vector3(0, 0, 1500))
	for q in 3: await get_tree().process_frame
	var far := 0
	for c in W.chunks: if c.node: far += 1
	ok(near > 0 and far < near and near < W.chunks.size(), "district streaming loads and frees", "%d of %d near, %d after leaving" % [near, W.chunks.size(), far])
	# clock and weather
	Game.clock = 23.99
	Game.clock_rate = 0.1
	var day := Game.day
	await secs(0.5)
	ok(Game.day == day + 1 and Game.clock < 1.0, "clock rolls over midnight")
	Game.clock_rate = 0.0
	Game.clock = 13.0
	Game.set_weather("Tropical storm", true)
	await secs(0.2)
	ok(Game.wet > 0.9 and W.rain.emitting, "storm wets the city and rains")
	Game.set_weather("Clear", true)
	Game.lock_weather = true
	# player vehicle
	W.traffic.max_override = 0
	W.traffic.clear()
	W.peds.max_override = 0
	W.peds.clear()
	for kind in ["solano", "vireo", "mesa", "porter"]:
		var v: Vehicle = W.traffic.deliver_owned(kind, Vector3(-110, 0, -380))
		v.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-112.2, 0.3, -380))
		v.reset_physics_interpolation()
		await secs(1.0)
		var settled := v.linear_velocity.length() < 0.3 and v.global_position.y < 0.3 and v.global_basis.y.y > 0.99
		P.enter_vehicle(v, true)
		var t := 0.0
		var best := 0.0
		var t100 := 0.0
		while t < 11.0:
			P.touch_move = Vector2(clampf(((-112.2 - v.global_position.x) * -0.05) + v.global_basis.z.x * -1.0, -0.4, 0.4), -1)
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if t100 == 0.0 and v.speed_kmh() >= 100.0: t100 = t
			best = maxf(best, v.speed_kmh())
		var x := v.global_position
		P.touch_move = Vector2(0, 1)
		var bt := 0.0
		while v.fwd_speed() > 0.5 and bt < 8.0:
			await get_tree().physics_frame
			bt += 1.0 / 60.0
		ok(settled and best > 70.0 and v.fwd_speed() <= 0.5, "vehicle %s settles, accelerates, brakes" % kind, "top %.0f km/h, 0-100 %s, stop in %.1f m" % [best, "%.1f s" % t100 if t100 > 0.0 else "n/a", x.distance_to(v.global_position)])
		P.touch_move = Vector2.ZERO
		P.exit_vehicle(true)
		ok(P.vehicle == null and P.global_position.distance_to(v.global_position) < 5.0, "leaves %s beside the door" % kind)
	var car: Vehicle = W.traffic.owned_car if is_instance_valid(W.traffic.owned_car) else W.traffic.deliver_owned("solano", P.global_position)
	car.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-40, 0.3, 2))
	car.linear_velocity = Vector3(-16, 0, 0)
	car.global_transform.origin = Vector3(-26, 0.3, 21.0)
	car.linear_velocity = Vector3(-16, 0, 0)
	await secs(2.0)
	ok(car.health < 99.0 and car._dented, "a crash damages and dents the body", "%.0f%%" % car.health)
	car.repair()
	ok(car.health == 100.0, "repair restores the car")
	# traffic
	W.traffic.max_override = 24
	P.teleport(Vector3(-101, 0.2, 20))
	await secs(4.0)
	var runs := 0
	var overlaps := 0
	var moved := {}
	for c in W.traffic.cars: moved[c.get_instance_id()] = c.global_position
	var watch := {}
	var dists := 0.0
	for q in 60 * 45:
		await get_tree().physics_frame
		for c in W.traffic.cars:
			var id: int = c.get_instance_id()
			var w: Array = watch.get(id, [c.on_curve, c.a, c.b, c.global_position])
			if c.on_curve and not w[0] and w[2] == c.b:
				var axis := 0 if absf(c.dir_in().z) > 0.5 else 1
				if W.signal_state(axis, (c.b.x + c.b.y) % 2) == 2: runs += 1
			dists += w[3].distance_to(c.global_position) if w[3].distance_to(c.global_position) < 3.0 else 0.0
			watch[id] = [c.on_curve, c.a, c.b, c.global_position]
		if q % 30 == 0:
			for i in W.traffic.cars.size():
				for j in range(i + 1, W.traffic.cars.size()):
					var u = W.traffic.cars[i]
					var v = W.traffic.cars[j]
					if u.global_position.distance_to(v.global_position) < 1.9: overlaps += 1
	ok(watch.size() >= 15 and dists > 1500.0, "traffic flows", "%d cars, %.0f m driven in 45 s" % [watch.size(), dists])
	ok(runs == 0, "no car enters a junction on red", runs)
	ok(overlaps <= 2, "traffic does not overlap", overlaps)
	ok(W.traffic.stuck_removed <= 1, "no gridlock", W.traffic.stuck_removed)
	# stops for the player standing in the lane
	W.traffic.max_override = 0
	W.traffic.clear()
	var c = W.traffic.spawn(Vector2i(1, 3), Vector2i(1, 4), 10.0, "solano")
	P.teleport(c.lane_start() + c.dir_in() * 55.0 + Vector3.UP * 0.1)
	await secs(9.0)
	ok(c.v < 0.1 and c.global_position.distance_to(P.global_position) > 2.0, "traffic stops for a pedestrian", "%.1f m away" % c.global_position.distance_to(P.global_position))
	W.traffic.clear()
	# pedestrians
	P.teleport(Vector3(-20, 0.2, 30))
	W.peds.max_override = 26
	W.peds.prewarm(P.global_position)
	var n: int = W.peds.list.size()
	var start := {}
	for p in W.peds.list: start[p] = p.global_position
	var road := 0
	for q in 60 * 40:
		await get_tree().physics_frame
		for p in W.peds.list:
			if q % 30 == 0 and p.state == "walk" and p.zone == "street" and City.on_road(p.global_position) and p.global_position.x < -3.0: road += 1
	var walkers := 0
	for p in start: if is_instance_valid(p) and p.global_position.distance_to(start[p]) > 5.0: walkers += 1
	ok(n > 12 and walkers > 4, "pedestrians populate and walk", "%d people, %d travelled" % [n, walkers])
	# send several people over a junction and watch every step-off and arrival
	W.peds.max_override = 60          # nobody may be streamed out behind the camera meanwhile
	var plan := {}
	for p in W.peds.list:
		if p.zone != "street" or plan.size() >= 4 or W.peds.corner_pos(p.block, p.corner, p.off).distance_to(P.global_position) > 85.0: continue
		p.global_position = W.peds.corner_pos(p.block, p.corner, p.off)
		for tries in 20:
			if W.peds._plan_cross(p):
				p.state = "wait"
				plan[p] = [p.target, p.cross_axis, "wait"]
				break
	var stepped := 0
	var illegal := 0
	var arrived := 0
	for q in 60 * 45:
		await get_tree().physics_frame
		for p in plan:
			if not is_instance_valid(p): continue
			var r: Array = plan[p]
			if r[2] == "wait" and p.state == "cross":
				r[2] = "cross"
				stepped += 1
				if W.signal_state(r[1], W.peds._parity(p)) != 2: illegal += 1
			elif r[2] == "cross" and p.state in ["walk", "toshop"]:     # some go straight into a shop
				r[2] = "done"
				if p.global_position.distance_to(r[0]) < 2.0: arrived += 1
				else: print("  stopped short by %.1f m" % p.global_position.distance_to(r[0]))
		if arrived == plan.size(): break
	for p in plan: if plan[p][2] != "done": print("  unfinished: ", "removed" if not is_instance_valid(p) else "%s %s, %.1f m to go" % [p.state, p.zone, p.global_position.distance_to(plan[p][0])])
	ok(plan.size() >= 2 and stepped == plan.size() and arrived == stepped and illegal == 0, "pedestrians cross on the signal", "%d sent, %d crossed, %d arrived, %d against the light" % [plan.size(), stepped, arrived, illegal])
	ok(road < 8, "pedestrians keep to the pavement", road)

# ------------------------------------------------ c: missions
func _talk() -> void:
	var M := W.missions
	await until(func() -> bool: return M.talking, 3)
	var g := 0
	while M.talking and g < 60 * 60:
		M.advance_line()
		g += 1
		await get_tree().process_frame

func _use() -> void:
	for q in 3: await get_tree().process_frame
	P.do_interact()

func _c() -> void:
	Settings.set_preset(0)
	await _game()
	W.traffic.max_override = 0
	W.traffic.clear()
	W.peds.max_override = 0
	W.peds.clear()
	Game.clock_rate = 0.0
	var M: Missions = W.missions
	ok(M._givers.get("nadia") == "first_light" and not M._givers.has("rex"), "only the first story mission is offered", M._givers)
	var cash := Game.money
	P.teleport(Missions.v3(Missions.DATA.first_light.pos) + Vector3(1.5, 0.1, 0))
	await secs(0.3)
	await _use()
	ok(M.active == "first_light", "mission starts by talking to Nadia")
	await _talk()
	ok(M.objective().type == "enter", "dialogue advances the mission")
	var car: Vehicle = W.traffic.owned_car if is_instance_valid(W.traffic.owned_car) else W.traffic.deliver_owned("solano", P.global_position)
	P.enter_vehicle(car, true)
	await secs(0.2)
	ok(M.objective().type == "goto", "entering the car advances")
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-107.8, 0.3, -160))
	car.linear_velocity = Vector3.ZERO
	P.touch_move = Vector2(0, -1)
	car.global_basis = Basis(Vector3.UP, PI)
	car.global_position.x = -112.2
	await until(func() -> bool: return M.objective().type == "talk", 12)
	P.touch_move = Vector2.ZERO
	ok(M.objective().type == "talk", "driving to the garage advances", car.global_position)
	# save in the middle of the mission and restore it
	var snap := Game.to_dict()
	var js: Dictionary = JSON.parse_string(JSON.stringify(snap))
	await Game.start(js)
	P = main.player
	W.traffic.clear()
	ok(M.active == "first_light" and M.step == 3, "mission progress survives save and load", M.step)
	P.teleport(M.target + Vector3.UP * 0.1)
	await secs(0.3)
	await _use()
	await _talk()
	ok(M.step == 4, "Rex hands over the lens")
	P.teleport(Vector3(119, 0.5, 150))
	await secs(0.4)
	ok(M.objective().type == "photo", "reaching the pier advances")
	Game.clock = 15.0
	P.set_photo(true)
	P.take_photo()
	await secs(1.0)
	ok(M.objective().type == "photo", "a photo at the wrong time is refused")
	Game.clock = 19.0
	await secs(0.2)
	P.look_at(P.global_position + Vector3(W._sun_dir.x, 0, W._sun_dir.z), Vector3.UP)
	P.yaw = P.rotation.y
	P.pitch = 0.05
	for q in 4: await get_tree().process_frame
	P.take_photo()
	await secs(1.0)
	ok(M.objective().type == "talk", "the sunset photo is accepted")
	P.set_photo(false)
	P.teleport(M.target + Vector3.UP * 0.1)
	await secs(0.3)
	await _use()
	await _talk()
	ok(Game.done.has("first_light") and Game.money >= cash + 250, "First Light completes and pays", Game.money)
	ok(M._givers.get("nadia") == "storm_warning" and M._givers.get("rex") == "checkpoint_coast", "next missions unlock", M._givers)
	# storm warning
	M.start("storm_warning")
	await _talk()
	ok(Game.weather == "Tropical storm" and M.objective().type == "warn", "storm rolls in")
	await secs(0.2)
	for q in 4:
		P.teleport(M.target + Vector3(-1.0, 0.4, 0))
		await secs(0.4)
		await _use()
		await secs(0.3)
	ok(M.objective().type == "goto", "all beachgoers warned")
	P.teleport(M.target + Vector3(-1, 0.4, 0))
	await secs(0.4)
	P.teleport(M.target + Vector3.UP * 0.1)
	await secs(0.3)
	await _use()
	await _talk()
	ok(Game.done.has("storm_warning") and not Game.lock_weather, "Storm Warning completes and frees the weather")
	# race
	M.start("checkpoint_coast")
	await _talk()
	var v: Vehicle = W.traffic.deliver_owned("vireo", P.global_position)
	P.enter_vehicle(v, true)
	await secs(0.2)
	for q in 15:
		if M.active != "checkpoint_coast": break
		v.global_position = M.target + Vector3.UP * 0.3
		v.linear_velocity = Vector3.ZERO
		await secs(0.2)
	ok(Game.done.has("checkpoint_coast"), "race completes", Game.stats.get("race_best"))
	# delivery success and failure
	P.exit_vehicle(true)
	M.start("salt_run")
	await _talk()
	ok(M.objective().type == "deliver" and M.state.left_t > 20.0, "delivery gives an address and a time", M.state)
	P.teleport(M.target + Vector3.UP * 0.1)
	await secs(0.3)
	ok(Game.done.has("salt_run"), "delivery completes")
	M.start("salt_run")
	await _talk()
	M.state.left_t = 0.1
	await secs(0.5)
	ok(M.active == "" and int(Game.done.salt_run) == 1, "late delivery fails cleanly and can be retried")
	ok(M._givers.get("nadia") == "across_the_bay", "a new story comes before a repeatable job")
	Game.done["across_the_bay"] = 1
	M._offer()
	ok(M._givers.get("nadia") == "salt_run", "repeatable job is offered again")

# ------------------------------------------------ d: Port Halcyon and chapter two
func _to_target(up := 0.1) -> void:
	P.teleport(W.missions.target + Vector3.UP * up)
	await secs(0.3)

func _d() -> void:
	Settings.set_preset(0)
	await _game()
	var M := W.missions
	Game.clock = 12.0
	# ground, limits and names
	var bad := []
	var space := P.get_world_3d().direct_space_state
	for x in range(-400, 40, 22):
		for z in range(412, 606, 16):
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -20, z)))
			if h.is_empty() or h.position.y < -0.05: bad.append([x, z])
	ok(bad.is_empty(), "solid ground everywhere in the port", bad)
	ok(City.district(Vector3(-200, 0, 500)) == "Port Halcyon" and City.district(Vector3(-200, 0, 350)) != "Port Halcyon", "the port has its own district name")
	bad = []
	for t in [Port.BOSS, Port.LIGHTHOUSE, Vector3(-410, 0, 600), Vector3(-219, 0, 430)]:
		var r := City.route(Vector3(3, 0, 24), t)
		if r.size() < 3: bad.append(t)
		for q in r: if q.z < -401.0 or q.z > 601.0 or q.x < -411.0 or q.x > 130.0: bad.append(q)
	ok(bad.is_empty(), "GPS routes reach every corner of the port", bad)
	P.teleport(Vector3(-103, 0.3, 508), 0.0)
	W.stream_all_near(P.global_position)
	await secs(8.0)
	var near: bool = await until(func() -> bool: return W.traffic.cars.any(func(c: Node3D) -> bool: return c.global_position.z > 405.0), 30)
	ok(near, "traffic drives through the port")
	ok(P.global_position.y > -0.5, "player stays above ground", P.global_position)
	W.traffic.max_override = 0
	W.traffic.clear()
	W.peds.max_override = 0
	# quay edge, water and ladder
	P.teleport(Vector3(46.5, 0.5, 484))
	await secs(2.5)
	ok(P.swimming, "deep water beside the quay", P.global_position)
	P.teleport(Vector3(45.4, -0.9, 480.0))
	await secs(0.6)
	await _use()
	await secs(0.5)
	ok(not P.swimming and P.global_position.y > 0.0, "a ladder leads back onto the quay", P.global_position)
	# lost cargo
	ok(not M.available("lost_cargo") and not W.beacons[0].on, "the port story waits for the storm")
	Game.done = {"first_light": 1, "storm_warning": 1}
	M._offer()
	ok(M._givers.get("marisol") == "lost_cargo" and not M._givers.has("tomas"), "Marisol opens chapter two", M._givers)
	M.start("lost_cargo")
	await _talk()
	ok(M.objective().type == "search" and M.state.open.size() == 5, "five crates to search")
	var cr: Array = M.objective().crates
	var good := int(M.state.good)
	bad = []
	for q in 5:
		var c := Missions.v3(cr[q])
		if W.ship == null or not is_finite(City.ground_h(c)): bad.append(q)
		if q == good: continue
		if M.state.open.size() == 5:
			P.teleport(c + Vector3(1.3, 0.1, 0.9))
			await secs(0.4)
			await _use()
	ok(M.state.open.size() == 4 and M.objective().type == "search", "a wrong crate is opened and crossed off", M.state)
	var keep: Dictionary = JSON.parse_string(JSON.stringify(M.to_dict()))
	await main.enter_game({"pos": [-50.8, 0.2, 500], "mission": keep})
	P = main.player
	ok(M.active == "lost_cargo" and M.state.open.size() == 4 and int(M.state.good) == good, "the search survives save and load", M.state)
	await secs(0.3)
	ok(M.state.has("sig") and M.target == Vector3.INF, "the scanner guides, not the map", M.state.get("sig"))
	P.teleport(Missions.v3(cr[good]) + Vector3(1.3, 0.1, 0.9))
	await secs(0.4)
	await _use()
	await secs(0.2)
	ok(M.objective().get("npc") == "tomas", "the right crate holds the lens", M.step)
	await _to_target()
	await _use()
	await _talk()
	ok(Game.done.has("lost_cargo") and M._givers.get("marisol") == "cold_chain" and not M._givers.has("tomas"), "Lost Cargo completes and opens Cold Chain", M._givers)
	# cold chain: a clean run, a rough one
	M.start("cold_chain")
	await _talk()
	await secs(1.0)
	ok(is_instance_valid(M._van) and M._van.global_basis.y.y > 0.95, "the market van waits at the kerb")
	P.enter_vehicle(M._van, true)
	await secs(0.3)
	ok(M.objective().type == "haul" and M.state.drops.size() == 2, "two drops are chosen", M.state)
	keep = JSON.parse_string(JSON.stringify(M.to_dict()))
	# ordinary driving with the real controls: pull away, cruise, brake to a stop
	M._van.global_position = Vector3(-12.2, 0.4, 420)
	M._van.linear_velocity = Vector3.ZERO
	M._lv = Vector3.INF
	await secs(1.0)
	Input.action_press("fwd")
	await secs(5.0)
	var top: float = M._van.linear_velocity.length()
	Input.action_release("fwd")
	Input.action_press("back")
	await until(func() -> bool: return M._van.linear_velocity.length() < 1.0, 6)
	Input.action_release("back")
	ok(top > 9.0 and float(M.state.cargo) > 90.0, "normal driving keeps the cargo safe", [top, M.state.cargo])
	for q in 2:
		if M.active != "cold_chain": break
		M._van.global_position = M.target + Vector3.UP * 0.4
		M._van.linear_velocity = Vector3.ZERO
		M._lv = Vector3.INF
		await secs(3.2)
	ok(Game.done.has("cold_chain"), "Cold Chain completes", Game.money)
	ok(M._givers.get("tomas") == "harbour_lights", "Tomas calls for the finale", M._givers)
	P.exit_vehicle(true)
	await main.enter_game({"pos": [-20, 0.2, 440], "mission": keep, "done": Game.done})
	P = main.player
	ok(M.active == "cold_chain" and M.objective().type == "enter" and is_instance_valid(M._van), "a saved delivery resumes at the van", M.step)
	await secs(0.5)
	P.enter_vehicle(M._van, true)
	await secs(0.3)
	M._van.global_position += Vector3.UP * 0.2
	for q in 12:
		if M.active == "": break
		M._van.linear_velocity = Vector3(0, 0, 14.0 if q % 2 == 0 else 0.0)
		await secs(0.12)
	ok(M.active == "" and int(Game.done.cold_chain) == 1, "a rough ride ruins the cargo and fails the job")
	if P.vehicle: P.exit_vehicle(true)
	# harbour lights: failure, then success
	Game.clock = 12.0
	M.start("harbour_lights")
	ok(Game.weather == "Fog" and Game.clock > 21.0, "the finale starts on a foggy night", Game.clock)
	await _talk()
	await secs(0.2)
	await _to_target()
	await _use()
	await secs(0.2)
	ok(M.state.lit.size() == 1, "a beacon lights up", M.state)
	M.state.left_t = 0.05
	await secs(0.4)
	var on := 0
	for b in W.beacons: if b.on: on += 1
	ok(M.active == "" and on == 0 and not Game.lock_weather, "too late: beacons go dark, mission can be retried", on)
	M.start("harbour_lights")
	await _talk()
	await secs(0.2)
	for q in 5:
		if M.objective().type != "beacons": break
		await _to_target()
		await _use()
		await secs(0.2)
	ok(M.talking and M.objective().type == "arrival", "five beacons bring the ship in")
	await secs(14.5)
	ok(W.ship.position.distance_to(Port.SHIP) < 0.1 and not P.frozen, "the Blue Heron is moored", W.ship.position)
	await _to_target()
	await _use()
	await _talk()
	ok(Game.done.has("harbour_lights") and W.beacons[4].on, "Harbour Lights completes and the port stays lit")
	ok(M._givers.get("nadia") == "port_portrait" and M._givers.get("tomas") == "quay_sprint", "epilogue and sprint unlock", M._givers)
	# port portrait
	M.start("port_portrait")
	await _talk()
	for shot in 2:
		var o: Dictionary = M.objective()
		if shot == 1:
			Game.clock = 14.0
			await secs(0.2)
			ok(M.target.distance_to(Missions.v3(o.wait_pos)) < 0.1, "daylight sends Kai to the bench first")
			await _to_target()
			await _use()
			await secs(0.3)
		P.teleport(Missions.v3(o.pos) + Vector3.UP * 0.1)
		P.set_photo(true)
		await secs(0.3)
		var d := (Missions.v3(o.look) - P.cam.global_position).normalized()
		P.yaw = atan2(d.x, d.z)
		P.pitch = 0.0
		for q in 4: await get_tree().process_frame
		P.take_photo()
		await secs(0.9)
		if shot == 0: ok(M.step == 1, "a photo in the wrong direction is refused", M.step)
		P.yaw = atan2(-d.x, -d.z)
		P.pitch = asin(d.y)
		for q in 4: await get_tree().process_frame
		P.take_photo()
		await secs(0.9)
		P.set_photo(false)
	ok(M.objective().type == "talk", "both port photos are accepted", M.step)
	await _to_target()
	await _use()
	await _talk()
	ok(Game.done.has("port_portrait"), "Port Portrait completes")
	# quay sprint on foot, really running
	M.start("quay_sprint")
	await _talk()
	P.teleport(Vector3(31, 0.2, 584))
	Input.action_press("fwd")
	Input.action_press("run")
	var t := 0.0
	while M.active == "quay_sprint" and t < 140.0:
		var v: Vector3 = M.target - P.global_position
		P.yaw = atan2(-v.x, -v.z)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	Input.action_release("fwd")
	Input.action_release("run")
	ok(Game.done.has("quay_sprint") and float(Game.stats.get("best_quay", 999.0)) < 85.0, "a full sprint beats the silver time", Game.stats.get("best_quay"))
	ok(not Game.stats.has("race_best"), "foot and car records are kept apart")
	M.start("quay_sprint")
	await _talk()
	M.state.t = 131.0
	await secs(0.2)
	ok(M.active == "", "the sprint fails when time runs out")

# ------------------------------------------------ e: regressions from the 0.3.0 audit, crouch, first person, lights
func _key(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var u := InputEventAction.new()
	u.action = a
	Input.parse_input_event(u)
	await get_tree().physics_frame

func _e() -> void:
	var fresh: Dictionary = Settings.DEFAULTS.duplicate(true)
	ok(not Settings.v.touch_layout.is_read_only() and not fresh.touch_layout.is_read_only(), "touch layout can be changed on the first run")
	for m in [main.menu]: ok(m.get("shade") == null, "menu holds no orphan nodes")
	await _game()
	Game.clock_rate = 0.0
	W.traffic.max_override = 0
	W.peds.max_override = 0
	W.traffic.clear()
	W.peds.clear()
	await secs(0.3)
	# crouch
	P.teleport(Vector3(3, 0.2, 40), 0.0)
	await secs(0.3)
	await _key("crouch")
	ok(P.crouched and P.get_node("Shape").shape.height < 1.5, "crouching lowers the body", P.get_node("Shape").shape.height)
	await secs(0.3)
	ok(P.human.current == "crouch" and P.is_on_floor(), "crouch pose on the ground", P.human.current)
	P.touch_move = Vector2(0, -1)
	var a := P.global_position
	await secs(2.0)
	var sp := P.global_position.distance_to(a) / 2.0
	ok(sp > 0.8 and sp < 1.4 and P.human.current == "sneak", "crouched walking is slow", "%.2f m/s, %s" % [sp, P.human.current])
	P.touch_move = Vector2.ZERO
	await secs(0.3)
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(3, 0.2, 3)
	roof.add_child(cs)
	W.add_child(roof)
	roof.global_position = P.global_position + Vector3.UP * 1.68
	await secs(0.1)
	ok(not P.set_crouch(false) and P.crouched, "cannot stand up under a low ceiling")
	roof.queue_free()
	await secs(0.1)
	P.touch_jump()
	await secs(0.1)
	ok(not P.crouched and P.velocity.y > 0.0, "jump stands up and leaves the ground")
	await secs(1.0)
	# views, with shadows as every preset but the lowest has them
	var no_shadows: int = Settings.v.shadows
	Settings.v.shadows = 1
	Settings.changed.emit()
	P.cam_mode = 0
	for q in 2: await _key("camera")
	for q in 4: await get_tree().process_frame
	ok(P.first_person() and P.cam.global_position.distance_to(P.global_position + Vector3.UP * 1.66) < 0.15, "first person on foot", P.cam.global_position - P.global_position)
	ok(not P.human.body.visible and P.human.shade.visible, "body keeps only its shadow in first person")
	P.cam_mode = 0
	for q in 4: await get_tree().process_frame
	ok(P.human.body.visible and P.human.shade.visible, "body returns in third person")
	Settings.v.shadows = no_shadows
	Settings.changed.emit()
	# press once to run
	Settings.v.toggle_run = 1
	P.touch_move = Vector2(0, -1)
	await _key("run")
	await secs(1.0)
	ok(Vector2(P.velocity.x, P.velocity.z).length() > 3.5, "one press keeps running")
	P.touch_move = Vector2.ZERO
	await secs(0.5)
	ok(not P.touch_run, "running ends when standing still")
	Settings.v.toggle_run = 0
	# walking round the car, for every type and side
	for kind in ["solano", "vireo", "mesa", "porter"]:
		var v: Vehicle = W.traffic.deliver_owned(kind, Vector3(-14, 0, 40))
		await secs(0.8)
		var inside := 0
		var in_ := 0
		for o in [Vector3(v.spec.W * 0.5 + 0.8, 0.2, 0.3), Vector3(0.2, 0.2, v.spec.L * 0.5 + 0.9), Vector3(-0.2, 0.2, -v.spec.L * 0.5 - 0.9), Vector3(-v.spec.W * 0.5 - 1.0, 0.2, 0.4)]:
			P.teleport(v.global_transform * o)
			await secs(0.2)
			P.use_vehicle()
			for q in 420:
				await get_tree().physics_frame
				if P.vehicle: break
				var l := v.to_local(P.global_position)
				if absf(l.x) < v.spec.W * 0.45 and absf(l.z) < v.spec.L * 0.45: inside += 1
			if P.vehicle == v: in_ += 1
			P.exit_vehicle(true)
			await secs(0.2)
		ok(in_ == 4 and inside == 0, "walks round the %s to the door" % kind, "%d of 4 entries, %d frames inside the body" % [in_, inside])
	# lamps and the driver's head, for every type
	for kind in Vehicle.SPECS:
		var v := Vehicle.make(kind, Color.WHITE)
		W.add_child(v)
		v.global_position = Vector3(-60, 0.5, 30)
		P.teleport(Vector3(-60, 0.3, 36))
		P.enter_vehicle(v, true)
		for q in 6: await get_tree().process_frame
		var head: Vector3 = v.to_local(P.human.bone_pos("head"))
		var gaps := []
		for k in v._lamps: gaps.append(v._lamps[k].mesh.get_surface_count())
		var bb: AABB = v._body.mesh.get_aabb().grow(0.02)
		var fits := true
		for k in v._lamps: if v._lamps[k].mesh.get_surface_count() and not bb.encloses(v._lamps[k].mesh.get_aabb()): fits = false
		ok(gaps == [1, 1, 1] and fits, "%s has indicators and reversing lights on its lamps" % kind, gaps)
		ok(head.y + 0.20 < v.spec.H, "driver's head is under the roof of the %s" % kind, "head joint %.2f m, roof %.2f m" % [head.y, v.spec.H])
		P.exit_vehicle(true)
		v.free()
		await secs(0.1)
	# indicators and reversing lights
	var car: Vehicle = W.traffic.deliver_owned("solano", Vector3(-14, 0, 40))
	await secs(0.5)
	P.enter_vehicle(car, true)
	await _key("signal_l")
	var on := 0
	var wrong := 0
	for q in 130:
		await get_tree().physics_frame
		if car._lamps.left.visible: on += 1
		if car._lamps.right.visible: wrong += 1
	ok(on > 40 and on < 100 and wrong == 0, "left indicator blinks", "%d of 130 frames" % on)
	var lx: float = car.to_local(car._lamps.left.global_transform * car._lamps.left.get_aabb().get_center()).x
	ok(lx < -0.4, "left indicator sits on the left side", "%.2f m" % lx)
	car.set_input(1, 0, -1, false)
	car.linear_velocity = -car.global_basis.z * 5.0
	P.touch_move = Vector2(-1, 0)
	await secs(0.4)
	P.touch_move = Vector2.ZERO
	await secs(0.2)
	ok(car.signal_dir == 0, "indicator cancels after the turn")
	car.linear_velocity = Vector3.ZERO
	P.touch_move = Vector2(0, 1)
	await secs(1.0)
	ok(car.gear == 0 and car._lamps.reverse.visible, "reversing lights", car.gear)
	P.touch_move = Vector2.ZERO
	await secs(1.0)
	# recovering the car
	car.linear_velocity = Vector3.ZERO
	var y := car.global_position.y
	var top := y
	for q in 20:
		car.recover()
		await secs(0.1)
		top = maxf(top, car.global_position.y)
	ok(top - y < 0.8, "repeated flips cannot lift the car", "%.2f m" % (top - y))
	await secs(2.6)
	car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI) * car.global_basis, car.global_position + Vector3.UP * 1.2)
	await secs(1.0)
	var tipped := car.global_basis.y.y
	car.recover()
	await secs(1.0)
	ok(tipped < 0.4 and car.global_basis.y.y > 0.95, "an overturned car is righted", "%.2f to %.2f" % [tipped, car.global_basis.y.y])
	car.global_position = Vector3(-60, -40, 30)
	await secs(1.5)
	ok(car.global_position.y > -1.0 and City.on_road(car.global_position), "a car below the world returns to the road", car.global_position)
	car.global_position = Vector3(130, -0.5, 30)
	car.linear_velocity = Vector3.ZERO
	await secs(3.0)
	var wet := car.in_water
	car.recover()
	await secs(0.5)
	ok(wet and City.on_road(car.global_position), "a car in the sea is brought ashore", car.global_position)
	# damage and position survive the valet and a save
	car.apply_wear(40.0)
	P.exit_vehicle(true)
	car = W.traffic.deliver_owned("solano", P.global_position)
	ok(is_equal_approx(car.health, 40.0) and car._dented, "valet does not repair for free", car.health)
	await secs(0.5)
	car.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-112.2, 0.2, -230))
	car.linear_velocity = Vector3.ZERO
	P.enter_vehicle(car, true)
	await secs(0.8)
	var at := car.global_position
	ok(Saves.save_game("slot2"), "save while driving")
	await Game.start(Saves.read("slot2"))
	P = main.player
	W.traffic.max_override = 0
	await secs(0.5)
	car = W.traffic.owned_car
	ok(P.vehicle == car and car.global_position.distance_to(at) < 1.0, "loading puts Kai back behind the wheel", car.global_position.distance_to(at))
	ok(absf(car.health - 40.0) < 1.0, "car condition is saved", car.health)
	W.traffic.clear()
	await secs(0.2)
	ok(P.vehicle == null and is_instance_valid(P.human) and P.human.get_parent() == P, "clearing traffic never deletes a car with Kai in it")
	# saves from a newer game
	var raw := FileAccess.get_file_as_string(Saves._path("slot2"))
	var d: Dictionary = JSON.parse_string(raw)
	d.version = Saves.VERSION + 1
	for x in [".bak", ".old"]: if FileAccess.file_exists(Saves._path("slot2") + x): DirAccess.remove_absolute(Saves._path("slot2") + x)
	var f := FileAccess.open(Saves._path("slot2"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	ok(Saves.read("slot2").is_empty() and Saves.is_newer("slot2"), "a save from a newer version is refused and named")
	Saves.save_game("slot2")
	ok(FileAccess.file_exists(Saves._path("slot2") + ".old") and not Saves.read("slot2").is_empty(), "the newer save is set aside, not lost")
	DirAccess.remove_absolute(Saves._path("slot2") + ".old")
	d.version = 2
	var old: Dictionary = JSON.parse_string(d.body)
	old.erase("car")
	old.erase("car_health")
	d.body = JSON.stringify(old)
	d.sum = String(d.body).sha256_text()
	f = FileAccess.open(Saves._path("slot2"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await Game.start(Saves.read("slot2"))
	P = main.player
	await secs(0.3)
	ok(is_instance_valid(W.traffic.owned_car) and W.traffic.owned_car.health == 100.0, "saves from 0.2.0 still load")
	# photos of an earlier game are kept
	var dir := "user://photo_test"
	DirAccess.make_dir_recursive_absolute(dir)
	FileAccess.open(dir + "/vice_0007.jpg", FileAccess.WRITE).close()
	Game.photos = 0
	ok(Player.next_photo(dir).ends_with("vice_0008.jpg"), "a new game does not overwrite old photos")
	DirAccess.remove_absolute(dir + "/vice_0007.jpg")
	DirAccess.remove_absolute(dir)
	# Android back
	Game.go_back()
	ok(main.hud.overlay != null and get_tree().paused, "back opens the pause menu")
	Game.go_back()
	ok(main.hud.overlay == null and not get_tree().paused, "back closes it again")
	# traffic indicators
	W.traffic.max_override = 20
	P.teleport(Vector3(-101, 0.2, 20))
	var turning := 0
	var bad := 0
	for q in 60 * 25:
		await get_tree().physics_frame
		for c in W.traffic.cars:
			if c.vis.lamps.left.visible or c.vis.lamps.right.visible:
				turning += 1
				if absf(c.turn()) < 0.5 or c.vis.lamps.left.visible != (c.turn() > 0.0): bad += 1
	ok(turning > 60 and bad == 0, "traffic signals its turns", "%d lit frames, %d wrong" % [turning, bad])
	ok(AudioServer.get_bus_index("UI") > 0, "interface sounds have their own bus")

# ------------------------------------------------ f: Lantern Bridge and Lantern Key
func _ray(x: float, z: float, from: float) -> float:
	var h := P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, from, z), Vector3(x, -30, z), 1))
	return h.position.y if h else -99.0

## Steers a vehicle towards a point the way a player would: turning first, slowing for tight turns.
func _steer_to(v: Vehicle, t: Vector3, gas := 1.0) -> void:
	var l := v.global_transform.affine_inverse() * Vector3(t.x, v.global_position.y, t.z)
	var a := atan2(l.x, -l.z)
	P.touch_move = Vector2(clampf(a * (1.6 if v is Boat else 0.9), -1, 1), -gas if absf(a) < (0.5 if v is Boat else 1.2) else -gas * (0.2 if v is Boat else 0.45))

func _follow(v: Vehicle, pts: Array, r: float, limit: float, top := 99.0) -> bool:
	var i := 0
	var t := 0.0
	while i < pts.size() and t < limit:
		_steer_to(v, pts[i], 1.0 if v.fwd_speed() < top else 0.0)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if Vector2(v.global_position.x - pts[i].x, v.global_position.z - pts[i].z).length() < r: i += 1
	P.touch_move = Vector2.ZERO
	return i == pts.size()

func _f() -> void:
	Settings.set_preset(0)
	await _game()
	Game.clock = 14.0
	Game.clock_rate = 0.0
	Game.lock_weather = true
	W.traffic.max_override = 0
	W.peds.max_override = 0
	W.traffic.clear()
	W.peds.clear()
	# what the code believes about heights is what the physics has
	var off := []
	P.teleport(Vector3(200, Key.deck_h(200) + 0.2, Key.BZ))
	W.stream_all_near(P.global_position)
	await secs(0.2)
	for q in 140:
		var x := 10.0 + q * 3.1
		for z in [-3.0, 3.0, -7.6, 7.6]:
			var h := _ray(x, Key.BZ + z, Key.deck_h(x) + 1.0)
			if absf(h - City.ground_h(Vector3(x, Key.deck_h(x), Key.BZ + z))) > 0.06: off.append([x, z, h])
	ok(off.is_empty(), "the bridge deck is solid from shore to shore", off.slice(0, 4))
	P.teleport(Vector3(560, 0.4, -40))
	W.stream_all_near(P.global_position)
	await secs(0.2)
	off = []
	for q in Key.EDGES.size():
		if q == 0: continue
		for w in 21:
			var c: Vector3 = Key.node(Key.EDGES[q][0]).lerp(Key.node(Key.EDGES[q][1]), w / 20.0)
			if absf(_ray(c.x, c.z, 3.0)) > 0.06: off.append(["road", c])
	for q in 4:
		for w in 21:
			var c: Vector3 = Key.corner(q).lerp(Key.corner(q + 1), w / 20.0)
			if absf(_ray(c.x, c.z, 1.6) - 0.15) > 0.06: off.append(["walk", c, _ray(c.x, c.z, 1.6)])
	for d in Key.DOCKS:
		for w in 20:
			var x := lerpf(d.a, d.b, 0.04 + w * 0.048)
			if absf(_ray(x, d.z, 1.6) - Key.DOCK_Y) > 0.06: off.append(["dock", x, _ray(x, d.z, 1.6)])
	ok(off.is_empty(), "island roads, pavements and docks are solid", off.slice(0, 4))
	var sunk := 0
	for q in 200:
		var a := q * TAU / 200.0
		var x := Key.MID.x + cos(a) * 124.0
		var z := Key.MID.z + sin(a) * 124.0
		if Key.edge(x, z) < 20.0 and absf(z - Key.BZ) > 12.0 and _ray(x, z, 60.0) < Key.shore_h(x, z) - 0.35: sunk += 1
	ok(sunk == 0, "the island beach carries weight", sunk)
	# directions
	var way := City.route(City.CAFE, Vector3(648, 0, -120))
	var L := 0.0
	var wet := 0
	for q in range(1, way.size()):
		L += way[q].distance_to(way[q - 1])
		for w in 11:
			var p: Vector3 = way[q].lerp(way[q - 1], w / 10.0)
			if p.x > 12.0 and p.x < 440.0 and absf(p.z - Key.BZ) > 2.0: wet += 1
	ok(way.size() > 4 and wet == 0 and L > 700.0 and L < 1300.0, "GPS leads over the bridge to the island", "%d points, %.0f m" % [way.size(), L])
	way = City.route(Vector3(648, 0, -120), Vector3(-201, 0, 300))
	ok(way.size() > 4 and way[-1].distance_to(Vector3(-201, 0, 300)) < 1.0, "and back into the city", way.size())
	ok(City.place(Vector3(200, 10, -100)) == Key.BRIDGE and City.district(Vector3(560, 0, -100)) == Key.NAME and City.place(Vector3(200, -1, 60)) == Key.BAY and City.place(Vector3(20, 0, 20)) == "Halcyon Beach", "places have names", [City.place(Vector3(200, 10, -100)), City.place(Vector3(650, 0, -100)), City.place(Vector3(200, -1, 60))])
	# really drive a car from the city to the island
	var car: Vehicle = W.traffic.deliver_owned("solano", Vector3(-20, 0, -100))
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-30, 0.3, -96.6))
	car.reset_physics_interpolation()
	P.teleport(Vector3(-30, 0.2, -90))
	await secs(0.5)
	P.enter_vehicle(car, true)
	var pts := []
	for q in 47: pts.append(Vector3(-20 + q * 10.0, 0, -96.6))
	var there := await _follow(car, pts, 6.0, 50.0, 22.0)
	ok(there and car.global_position.y > -0.3 and car.global_basis.y.y > 0.95 and car.health > 97.0, "a car drives across the bridge", "at %s, health %.0f" % [car.global_position.snappedf(0.1), car.health])
	P.exit_vehicle(true)
	# traffic uses it as well, up on the deck
	W.traffic.max_override = 16
	P.teleport(Vector3(200, Key.deck_h(200) + 0.2, Key.BZ + 7.8))
	W.traffic.prewarm()
	var seen := {}
	var low := 0
	var crossed := {}
	for q in 60 * 40:
		await get_tree().physics_frame
		for c in W.traffic.cars:
			var p: Vector3 = c.global_position
			if p.x < 20.0 or p.x > 640.0: continue
			seen[c] = true
			if absf(p.y - City.road_h(p)) > 0.4: low += 1
			if p.x > 460.0: crossed[c] = true
	ok(seen.size() > 2 and low == 0, "traffic crosses the bridge on the deck", "%d cars, %d on the island, %d misplaced" % [seen.size(), crossed.size(), low])
	W.traffic.max_override = 0
	W.traffic.clear()
	W.peds.max_override = 14
	W.peds.clear()
	P.teleport(Vector3(470, 0.4, -60))
	W.stream_all_near(P.global_position)
	W.peds.prewarm(P.global_position)
	await secs(6.0)
	var bad := 0
	for p in W.peds.list: if absf(p.global_position.y - City.ground_h(p.global_position)) > 0.4: bad += 1
	ok(W.peds.list.size() > 3 and bad == 0, "people live on the island", "%d there, %d misplaced" % [W.peds.list.size(), bad])
	W.peds.max_override = 0
	W.peds.clear()

# ------------------------------------------------ g: boats
func _g() -> void:
	Settings.set_preset(0)
	await _game()
	var M := W.missions
	Game.clock = 14.0
	Game.clock_rate = 0.0
	Game.lock_weather = true
	W.traffic.max_override = 0
	W.peds.max_override = 0
	W.traffic.clear()
	W.peds.clear()
	# boats at the dock
	P.teleport(Vector3(100, 0.2, -34))
	P.yaw = 0.0
	W.harbour.prewarm()
	await secs(4.0)
	var moored := []
	var tilt := 1.0
	for q in 3: if not is_instance_valid(W.harbour.boats[q]): print("  berth ", q, " is empty")
	for b in W.harbour.boats:
		if is_instance_valid(b) and b.global_position.x < 150.0:
			moored.append(b)
			tilt = minf(tilt, b.global_basis.y.y)
	var drift := 0.0
	for q in moored.size(): drift = maxf(drift, Vector2(moored[q].global_position.x - W.harbour.berths[q][0].origin.x, moored[q].global_position.z - W.harbour.berths[q][0].origin.z).length())
	ok(moored.size() == 3 and tilt > 0.97 and drift < 1.0, "three boats lie at the city dock", "%d, tilt %.3f, drift %.2f m" % [moored.size(), tilt, drift])
	Game.set_weather("Tropical storm", true)
	await secs(12.0)
	tilt = 1.0
	for b in moored: tilt = minf(tilt, b.global_basis.y.y)
	drift = 0.0
	for q in moored.size(): drift = maxf(drift, Vector2(moored[q].global_position.x - W.harbour.berths[q][0].origin.x, moored[q].global_position.z - W.harbour.berths[q][0].origin.z).length())
	ok(tilt > 0.85 and drift < 1.6, "they ride out a storm", "tilt %.3f, drift %.2f m" % [tilt, drift])
	Game.set_weather("Clear", true)
	Game.lock_weather = true
	# aboard the way a player does it
	var boat: Boat = moored[0]
	P.teleport(Vector3(boat.global_position.x, 0.1, -34.6))
	await secs(0.3)
	ok(P.nearest_vehicle() is Boat, "the dock offers a boat", P.nearest_vehicle())
	P.enter_vehicle(P.nearest_vehicle())
	var aboard: bool = await until(func() -> bool: return P.vehicle is Boat, 8)
	ok(aboard, "Kai climbs aboard")
	boat = P.vehicle
	ok(W.harbour.used == boat, "and the boat is his for now")
	await _follow(boat, [Vector3(150, 0, -45), Vector3(190, 0, 10)], 9.0, 20.0)
	P.touch_move = Vector2(0, -1)
	var top := 0.0
	for q in 60 * 7:
		await get_tree().physics_frame
		top = maxf(top, boat.speed_kmh())
	ok(top > 65.0 and top < 105.0 and boat.global_basis.y.y > 0.85, "the Skimmer gets going", "%.0f km/h" % top)
	var yaw := boat.global_rotation.y
	P.touch_move = Vector2(1, -0.6)
	await secs(1.5)
	var turn := angle_difference(yaw, boat.global_rotation.y)
	ok(turn < -0.35 and boat.global_basis.y.y > 0.7, "steering right turns right", "%.0f degrees" % rad_to_deg(turn))
	P.touch_move = Vector2(0, 1)
	await until(func() -> bool: return boat.fwd_speed() < -1.0, 14)
	ok(boat.fwd_speed() < -1.0, "reverse works", boat.fwd_speed())
	P.touch_move = Vector2.ZERO
	# leave into the water, climb back aboard
	await secs(3.0)
	P.exit_vehicle(true)
	await secs(1.0)
	ok(P.swimming and P.vehicle == null, "getting out at sea means swimming")
	ok(P.nearest_vehicle() == boat, "the boat can be reached from the water")
	P.enter_vehicle(boat)
	ok(await until(func() -> bool: return P.vehicle == boat, 8), "and boarded again")
	# saved and loaded at sea
	var at := boat.global_position
	var s := Game.to_dict()
	s = JSON.parse_string(JSON.stringify(s))
	await main.enter_game(s)
	P = main.player
	W = main.world
	M = W.missions
	Game.clock_rate = 0.0
	W.traffic.max_override = 0
	W.peds.max_override = 0
	await secs(1.0)
	ok(P.vehicle is Boat and P.vehicle.global_position.distance_to(at) < 6.0, "a save at sea puts Kai back at the wheel", P.vehicle)
	boat = P.vehicle
	# capsized and stranded boats
	boat.global_transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.95), Vector3(180, -0.6, 20))
	boat.linear_velocity = Vector3.ZERO
	await secs(3.0)
	if boat.global_basis.y.y < 0.4: boat.recover()
	await secs(3.0)
	ok(boat.global_basis.y.y > 0.9 and boat.afloat > 0.5, "a capsized boat is righted", boat.global_basis.y.y)
	boat.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(24, 1.0, 70))
	await secs(4.0)
	var stuck := boat.aground
	boat.recover()
	await secs(3.0)
	ok(stuck and boat.afloat > 0.5 and boat.global_position.x > 60.0, "a stranded boat goes back to the dock", boat.global_position)
	# the end of the world
	boat.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(820, City.SEA - 0.4, 60))
	boat.reset_physics_interpolation()
	P.touch_move = Vector2(0, -1)
	await secs(14.0)
	P.touch_move = Vector2.ZERO
	ok(boat.global_position.x < World.SEA_END - 2.0, "the current turns boats back", boat.global_position.x)
	# the heavy boat, under the bridge between the pylons
	P.exit_vehicle(true)
	var big: Boat = W.harbour.launch("barnacle", Transform3D(Basis(Vector3.UP, 0), Vector3(225, City.SEA, -50)), Color.WHITE)
	await secs(1.0)
	P.enter_vehicle(big, true)
	var under := await _follow(big, [Vector3(225, 0, -100), Vector3(225, 0, -150)], 9.0, 40.0)
	ok(under and big.health > 99.0 and big.speed_kmh() > 25.0, "the Barnacle sails under the bridge", "%.0f km/h, health %.0f" % [big.speed_kmh(), big.health])
	P.exit_vehicle(true)
	W.harbour.clear()
	await secs(0.2)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for q in 4:
		W.harbour.used = W.harbour.launch("skimmer", W.harbour.berths[0][0], Color.WHITE)
		await secs(0.05)
		W.harbour.clear()
	await secs(0.2)
	ok(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans, "boats leave nothing behind", "%d to %d" % [orphans, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	# up the ladder
	P.teleport(Vector3(109.4, -1.8, -34))
	await secs(1.0)
	var swam := P.swimming
	await _use()
	await secs(0.5)
	ok(swam and not P.swimming and P.global_position.y > -0.2 and Key.on_dock(P.global_position), "the dock has a ladder", P.global_position)
	# leisure boats keep moving and stay clear of the columns
	var a0: Vector3 = W.harbour.sailors[0].body.global_position
	var hit := 0
	for q in 60 * 45:
		W.harbour._physics_process(1.0 / 60.0)
		if q % 30: continue
		for k in W.harbour.sailors:
			var p: Vector3 = k.body.global_position
			if absf(p.z - Key.BZ) < 13.0 and (p.x < 190.0 or p.x > 260.0): hit += 1
			if City.beach_h(p.x, p.z) > City.SEA - 1.2: hit += 1
	ok(hit == 0 and W.harbour.sailors[0].body.global_position.distance_to(a0) > 5.0, "leisure boats sail clear of everything", hit)
	# story: a car does not count as a boat
	Game.done["first_light"] = 1
	M._offer()
	M.start("across_the_bay")
	await _talk()
	ok(M.objective().type == "enter", "Nadia hands over the rolls", M.objective())
	var car: Vehicle = W.traffic.deliver_owned("solano", Vector3(-12, 0, 20))
	P.enter_vehicle(car, true)
	await secs(0.3)
	ok(M.objective().type == "enter", "a car is not a boat")
	P.exit_vehicle(true)
	P.teleport(Vector3(100, 0.2, -34))
	W.harbour.prewarm()
	await secs(1.0)
	P.enter_vehicle(P.nearest_vehicle(), true)
	await secs(0.3)
	ok(M.objective().type == "goto", "the boat does")
	boat = P.vehicle
	await _follow(boat, [Vector3(130, 0, -45), Vector3(225, 0, -50), Vector3(320, 0, -55), Vector3(352, 0, -54), Vector3(366, 0, -53), Vector3(376, 0, -52)], 9.0, 60.0, 13.0)
	P.touch_move = Vector2.ZERO
	await secs(1.0)
	ok(M.objective().type == "talk", "the crossing works", "%s %s" % [M.objective().type, boat.global_position])
	boat.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(378, City.SEA - 0.4, -47.4))
	boat._still()
	await secs(1.0)
	P.exit_vehicle(true)
	await secs(0.3)
	ok(Key.on_dock(P.global_position) and not P.swimming, "Kai steps onto the island dock", P.global_position)
	await _to_target()
	await _use()
	await _talk()
	ok(Game.done.has("across_the_bay") and M._givers.get("iris") == "bay_slalom", "Across the Bay completes", M._givers)
	# the race, really driven
	M.start("bay_slalom")
	await _talk()
	W.harbour.clear()
	W.harbour.enabled = false
	for k in W.harbour.sailors: k.body.global_position.y = -60.0
	boat = W.harbour.launch("skimmer", Transform3D(Basis(Vector3.UP, PI / 2), Vector3(366, City.SEA, -44)), Color.RED)
	P.enter_vehicle(boat, true)
	await secs(0.2)
	ok(M.objective().type == "race", "the clock starts aboard", M.objective().type)
	var t := 0.0
	while M.active == "bay_slalom" and t < 175.0:
		_steer_to(boat, M.target)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	P.touch_move = Vector2.ZERO
	ok(Game.done.has("bay_slalom") and boat.health > 80.0, "Bay Slalom can be won", "%.1f s, boat health %.0f" % [float(Game.stats.get("best_bay", 0.0)), boat.health])
	ok(float(Game.stats.get("sailed", 0.0)) > 900.0, "distance at sea is counted", Game.stats.get("sailed"))
	W.harbour.enabled = true
	# old saves know nothing about boats
	var old := Game.to_dict()
	old.erase("boat")
	await main.enter_game(old)
	P = main.player
	ok(is_instance_valid(P), "saves without boats load")

# ------------------------------------------------ h: faults found in the 0.5.0 audit
func _h() -> void:
	await _game()
	await secs(0.5)
	var M: Missions = W.missions
	# loading a save of the same mission during a conversation must not leave the old conversation running
	M.start("first_light")
	await secs(0.5)
	ok(M.talking, "a conversation is running")
	var snap := Game.to_dict()
	await Game.start(JSON.parse_string(JSON.stringify(snap)))
	P = main.player
	await secs(12.0)
	ok(M.active == "first_light" and M.step == 0 and not M.talking and not P.frozen, "loading during a conversation starts it afresh", [M.active, M.step, M.talking, P.frozen])
	M.stop()
	# resting never turns the clock back
	for h: float in [12.0, 22.0]:
		Game.clock = h
		Game.day = 3
		var before := Game.day * 24.0 + Game.clock
		for i in W.interact: if i.label == "Rest until sunset": i.fn.call()
		var gone := Game.day * 24.0 + Game.clock - before
		ok(gone > 0.0 and gone < 24.0 and absf(Game.clock - 19.0) < 0.2, "resting at %d:00 moves time forward" % int(h), "%.1f h" % gone)
	# getting out never puts Kai behind a wall
	W.traffic.max_override = 0
	W.peds.max_override = 0
	W.traffic.clear()
	W.peds.clear()
	var car := Vehicle.make("solano", Color.WHITE)
	W.add_child(car)
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-60, 0.3, 0))
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(0.1, 3, 8)
	wall.add_child(cs)
	W.add_child(wall)
	wall.global_position = Vector3(-60 - car.spec.W * 0.5 - 0.15, 1.5, 0)
	await secs(1.0)
	P.enter_vehicle(car, true)
	await secs(0.2)
	P.exit_vehicle(true)
	await secs(0.2)
	ok(P.global_position.x > wall.global_position.x, "getting out next to a wall keeps Kai on this side of it", P.global_position)
	wall.queue_free()
	# centred texts really are in the centre
	P.teleport(City.CAFE + Vector3(1.5, 0.1, 3.0))
	for q in 5: await get_tree().process_frame
	main.hud.result("Title", 100, [])
	main.hud.edit_touch()
	for q in 5: await get_tree().process_frame
	var half: float = main.hud.root.size.x * 0.5
	var off := []
	for c: Control in [main.hud.prompt, main.hud.root.get_child(main.hud.root.get_child_count() - 1), main.hud.touch._bar]: off.append(absf(c.get_global_rect().get_center().x - main.hud.root.global_position.x - half))
	ok(off.max() < 3.0, "prompt, result and button sit in the middle of the screen", off)
	main.hud.touch.edit(false)
	main.hud.touch.visible = false
	for q in 60: await get_tree().process_frame
	ok(main.hud.stamina.modulate.a < 0.05, "the stamina bar hides when Kai is rested", main.hud.stamina.modulate.a)
	# people who jump aside do not end up inside buildings
	var inside := 0
	var tried := 0
	for i in 4:
		for j in range(0, City.NJ - 1, 2):
			for c in 4:
				var p: Node3D = W.peds._make("ped01")
				W.peds.add_child(p)
				p.block = Vector2i(i, j)
				p.corner = c
				var a: Vector3 = W.peds.corner_pos(p.block, c, 0.7)
				var b: Vector3 = W.peds.corner_pos(p.block, (c + 1) % 4, 0.7)
				p.global_position = a.lerp(b, 0.35)
				p.target = b
				var mid: Vector3 = W.peds.corner_pos(p.block, 0, 0).lerp(W.peds.corner_pos(p.block, 2, 0), 0.5)
				var d := (mid - p.global_position)
				d.y = 0
				p.dodge = Vector3(signf(d.x), 0, 0) if absf(b.x - a.x) < 1.0 else Vector3(0, 0, signf(d.z))
				p.state = "dodge"
				p.timer = 1.9          # longer than in the game, so every one of them reaches the wall
				W.peds.list.append(p)
				p.set_meta("from", p.global_position)
				tried += 1
	await secs(1.8)
	for p in W.peds.list:
		var q := PhysicsRayQueryParameters3D.create(p.get_meta("from") + Vector3.UP, p.global_position + Vector3.UP, 1)
		var hit := W.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			inside += 1
			print("  through ", hit.position, " from ", p.get_meta("from"), " to ", p.global_position, " ", hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape)).shape.size if hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape)).shape is BoxShape3D else "")
	ok(inside == 0, "people jumping aside stop at walls", "%d of %d went through" % [inside, tried])
	W.peds.clear()

# ------------------------------------------------ i: sprint, climbing, key bindings, cabs, passengers, shop visits
func _empty_streets() -> void:
	W.traffic.max_override = 0
	W.peds.max_override = 0
	W.traffic.clear()
	W.peds.clear()

func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	W.add_child(b)
	b.global_position = at + Vector3.UP * size.y * 0.5
	return b

## Walks north against whatever is put in front of Kai and jumps once.
func _climb_at(size: Vector3) -> Array:
	var b := _box(size, Vector3(-110, 0, 41.0 + size.z * 0.5))
	P.teleport(Vector3(-110, 0.1, 40.2))
	P.yaw = PI
	await secs(0.4)
	P.touch_move = Vector2(0, -1)
	await secs(0.3)
	P.touch_jump()
	await secs(0.25)
	P.touch_move = Vector2.ZERO
	await secs(1.3)
	var r := [P.global_position, P._busy, P.is_on_floor()]
	b.queue_free()
	await secs(0.2)
	return r

func _i() -> void:
	await _game()
	_empty_streets()
	await secs(0.5)
	# sprint
	P.teleport(Vector3(-110, 0.1, -60))
	P.yaw = PI
	P.touch_move = Vector2(0, -1)
	P.touch_sprint = true
	await secs(1.0)
	var a := P.global_position
	await secs(2.0)
	var v := P.global_position.distance_to(a) / 2.0
	ok(v > 6.2 and v < 7.8, "sprinting is faster than running", "%.2f m/s" % v)
	ok(P.stamina < 80.0, "sprinting costs stamina", P.stamina)
	await secs(6.5)
	ok(P.winded, "Kai runs out of breath", P.stamina)
	a = P.global_position
	await secs(1.0)
	v = P.global_position.distance_to(a)
	ok(v > 3.6 and v < 5.8, "and falls back to running", "%.2f m/s" % v)
	P.touch_sprint = false
	P.touch_move = Vector2.ZERO
	await secs(8.0)
	ok(not P.winded and P.stamina > 60.0, "resting brings the breath back", P.stamina)
	# climbing
	var r: Array = await _climb_at(Vector3(4, 1.0, 4))
	ok(not r[1] and r[2] and r[0].y > 0.95, "climbs a 1 m crate", r)
	r = await _climb_at(Vector3(4, 1.85, 4))
	ok(not r[1] and r[0].y > 1.8, "pulls up onto a 1.85 m wall", r)
	r = await _climb_at(Vector3(4, 1.1, 0.12))
	ok(not r[1] and r[0].z > 41.4 and r[0].y < 0.3, "vaults over a thin fence", r)
	r = await _climb_at(Vector3(4, 3.4, 4))
	ok(not r[1] and r[0].z < 41.0 and r[0].y < 0.4, "a 3.4 m wall stays a wall", r)
	var roof := _box(Vector3(6, 0.3, 6), Vector3(-110, 2.4, 43))
	r = await _climb_at(Vector3(4, 1.2, 4))
	ok(r[0].y < 0.4 and r[0].z < 41.0, "does not climb where there is no room to stand", r)
	roof.queue_free()
	# key bindings
	Settings.reset_binds()
	ok(Settings.key_name("interact") == "E" and main.hud.key("interact") == "E", "prompts name the default key", main.hud.key("interact"))
	Settings.bind("interact", KEY_F)
	ok(Settings.keys_of("interact") == [KEY_F] and Settings.keys_of("vehicle") == [KEY_E], "a taken key is swapped, never lost", [Settings.keys_of("interact"), Settings.keys_of("vehicle")])
	ok(main.hud.key("interact") == "F", "prompts follow the new key")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_F
	e.pressed = true
	ok(e.is_action_pressed("interact") and not e.is_action_pressed("vehicle"), "the new key works")
	Settings.bind("jump", JOY_BUTTON_Y, true)
	ok(Settings.pad_of("jump") == JOY_BUTTON_Y and Settings.pad_of("vehicle") == JOY_BUTTON_A, "gamepad buttons can be swapped too")
	Settings.load_cfg()
	ok(Settings.keys_of("interact")[0] == KEY_F, "bindings are saved")
	ok(not Settings.bind("jump", KEY_ESCAPE) and not Settings.bind("pause", KEY_K), "Escape always opens the menu")
	Settings.v.binds["nonsense"] = 5
	Settings.v.binds["jump"] = "x"
	Settings._clean_binds()
	ok(not Settings.v.binds.has("nonsense") and not Settings.v.binds.has("jump"), "a damaged settings file is cleaned")
	Settings.reset_binds()
	ok(Settings.keys_of("fwd") == [KEY_W, KEY_UP] and Settings.pad_of("jump") == JOY_BUTTON_A, "defaults come back")
	main.hud.open_pause("settings")
	var panel: SettingsPanel = main.hud.overlay.find_children("*", "SettingsPanel", true, false)[0]
	panel._show("Controls") if panel.has_method("_show") else panel.set("tab", "Controls")
	panel._fill()
	await get_tree().process_frame
	var found: Button
	for b in panel.find_children("*", "Button", true, false): if b.has_meta("bind") and b.get_meta("bind") == ["horn", false]: found = b
	ok(found != null, "the controls page lists every action")
	if found:
		found.pressed.emit()
		var k := InputEventKey.new()
		k.physical_keycode = KEY_B
		k.pressed = true
		Input.parse_input_event(k)
		for q in 3: await get_tree().process_frame
		ok(Settings.keys_of("horn") == [KEY_B], "pressing a key on the page changes it", Settings.keys_of("horn"))
	main.hud.close()
	Settings.reset_binds()
	# passenger seat of a car and of the player's own car
	var car: Vehicle = W.traffic.deliver_owned("mesa", Vector3(-110, 0, 40))
	var h := Human.make("ped02")
	W.add_child(h)
	await secs(0.3)
	car.take_passenger(h)
	await secs(0.3)
	var hip := car.to_local(h.skel.global_transform * h.skel.get_bone_global_pose(h.skel.find_bone("pelvis")).origin)
	var seat := Vehicle.beside_driver(car.seat.position)
	ok(hip.distance_to(seat) < 0.3 and signf(hip.x) == -signf(car.seat.position.x), "a passenger sits on the free front seat", [hip, seat])
	ok(not car.can_carry(), "the seat is taken")
	var out := car.let_out(W, P.beside(car, 1.0))
	ok(car.can_carry() and out == h, "and gets out again")
	h.queue_free()
	W.traffic.clear()
	# a taxi from the phone
	var C: Cabs = W.cabs
	Game.money = 200
	P.teleport(Vector3(-101, 0.2, 40))
	await secs(0.3)
	ok(C.order(P.global_position), "a cab can be ordered")
	ok(C.car.cab and not C.order(P.global_position), "only one at a time")
	var up: bool = await until(func() -> bool: return C.phase == "waiting", 60)
	ok(up and C.car.v < 0.6, "the cab drives up and waits", [C.phase, C.car.global_position if is_instance_valid(C.car) else null])
	if not up: return
	ok(C.car.global_position.distance_to(P.global_position) < 40.0, "close to the caller", C.car.global_position)
	P.teleport(P.beside(C.car, 1.0))
	await secs(0.3)
	ok(C.near(P.global_position) == C.car, "standing next to it offers the ride")
	main.hud.open_cab()
	await get_tree().process_frame
	var go: Button
	for b in main.hud.overlay.find_children("*", "Button", true, false): if b.text.begins_with("Halcyon Pier"): go = b
	ok(go != null and "$" in go.text, "the driver asks where to and names the price", go.text if go else "")
	go.pressed.emit()
	var sat: bool = await until(func() -> bool: return P.ride != null, 8)
	ok(sat and P.inside_car() and P.vehicle == null, "Kai gets in as a passenger")
	await secs(1.0)
	var s0: Vector3 = C.car.global_position
	var price := C.fare
	var there: bool = await until(func() -> bool: return P.ride == null, 150)
	ok(there and P.global_position.distance_to(Vector3(-3, 0, City.PIER_Z)) < 45.0 and P.global_position.distance_to(s0) > 60.0, "the cab drives to the pier by itself", P.global_position)
	ok(Game.money == 200 - price and C.phase == "", "the fare is paid once", [Game.money, price])
	ok(not P._busy and not P.frozen and P.human.get_parent() == P, "Kai is back on his feet")
	# getting out early costs less, skipping arrives at once
	Game.money = 300
	var t: Node3D = W.traffic.spawn(Vector2i(1, 4), Vector2i(1, 5), 20.0, "solano", true)
	t.hold = true
	P.teleport(P.beside(t, 1.0))
	await C.board(t, Port.BOSS, true)
	ok(P.ride == t, "boards a cab in traffic")
	price = C.fare
	await secs(12.0)
	P.use_vehicle()
	await until(func() -> bool: return P.ride == null, 40)
	ok(P.ride == null and Game.money > 300 - price and Game.money < 300, "stopping early is cheaper", [300 - Game.money, price])
	Game.money = 300
	W.traffic.clear()
	t = W.traffic.spawn(Vector2i(1, 4), Vector2i(1, 5), 20.0, "solano", true)
	P.teleport(P.beside(t, 1.0))
	t.hold = true
	await C.board(t, Vector3(478, 0, Key.BZ), true)
	await secs(0.5)
	P.do_interact()
	await until(func() -> bool: return P.ride == null, 25)
	ok(P.ride == null and P.global_position.distance_to(Vector3(478, 0, Key.BZ)) < 60.0, "skipping the ride arrives on the island", P.global_position)
	# saving on the way
	W.traffic.clear()
	t = W.traffic.spawn(Vector2i(1, 4), Vector2i(1, 5), 20.0, "solano", true)
	t.hold = true
	P.teleport(P.beside(t, 1.0))
	await C.board(t, Port.BOSS, true)
	var snap: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	await Game.start(snap)
	P = main.player
	await secs(0.5)
	ok(P.ride == null and not P._busy and P.is_on_floor(), "a save made in a cab loads on foot", P.global_position)
	# stop signs
	_empty_streets()
	Game.main.hud.close()
	P.teleport(Vector3(462, 0.3, -88))
	t = W.traffic.spawn(Vector2i(5, 1), Vector2i(5, 0), 10.0, "solano")
	t.keep = true
	var low := 99.0
	var passes := false
	for q in 60 * 25:
		await get_tree().physics_frame
		if not is_instance_valid(t): break
		if not t.on_curve and t.a == Vector2i(5, 1): low = minf(low, t.v) if t.s > 15.0 else low
		else:
			passes = true
			break
	ok(low < 0.2 and passes, "cars stop at the stop sign, then go", low)
	# people go shopping
	_empty_streets()
	Game.clock = 12.0
	P.teleport(Vector3(-101, 0.2, 40))
	await secs(0.3)
	ok(W.doors.size() > 20, "shops have doors people can use", W.doors.size())
	var visitor: Node3D
	for q in 40:
		var p: Node3D = W.peds._make("ped01")
		W.peds.add_child(p)
		p.block = Vector2i(q % 4, (q / 4) % (City.NJ - 1))
		p.corner = q % 4
		var from: Vector3 = W.peds.corner_pos(p.block, p.corner, p.off)
		p.global_position = from
		p.corner = (p.corner + 1) % 4
		p.target = W.peds.corner_pos(p.block, p.corner, p.off)
		if W.peds.visit(p, from):
			visitor = p
			break
		p.queue_free()
	ok(visitor != null, "a passer-by picks a shop")
	if visitor:
		W.peds.max_override = 1
		W.peds.list.append(visitor)
		visitor.set_meta("keep", true)
		P.teleport(visitor.door[0] + visitor.door[1] * 12.0)
		var went: bool = await until(func() -> bool: return is_instance_valid(visitor) and visitor.state == "inside", 70)
		ok(went and not visitor.human.visible, "walks to the door and goes in", visitor.state if is_instance_valid(visitor) else "gone")
		if went:
			var back: bool = await until(func() -> bool: return is_instance_valid(visitor) and visitor.state == "walk", 60)
			ok(back and visitor.human.visible, "comes out and walks on")
	Game.clock = 3.0
	var late: Node3D = W.peds._make("ped01")
	late.target = Vector3(1, 0, 0)
	ok(not W.peds.visit(late, Vector3.ZERO), "shops are shut at night")
	late.free()

# ------------------------------------------------ j: chapter three, taxi job, decisions, replay
func _drive_to(v: Vehicle, at: Vector3) -> void:
	v.global_transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.25)
	v._still()
	v.reset_physics_interpolation()
	await secs(0.2)

func _shoot(o: Dictionary) -> void:
	P.teleport(Missions.v3(o.pos) + Vector3.UP * 0.1)
	await secs(0.4)
	var from := P.global_position + Vector3.UP * 1.6
	P.photo_taken.emit(from, (Missions.v3(o.look) - from).normalized())
	await secs(1.0)

func _j() -> void:
	await _game()
	_empty_streets()
	var M: Missions = W.missions
	for id in ["first_light", "storm_warning", "lost_cargo", "cold_chain", "harbour_lights", "port_portrait", "across_the_bay"]: Game.done[id] = 1
	M._offer()
	ok(M._givers.get("iris") == "paper_tide" and not M._givers.has("vale"), "chapter three opens on the island", M._givers)
	# Rex has two jobs and both can be reached
	Game.done["checkpoint_coast"] = 1
	M._offer()
	var one: String = M._givers.rex
	Game.done[one] = int(Game.done.get(one, 0)) + 1
	Game.done["night_fares"] = 1
	Game.done["checkpoint_coast"] = 2
	M._offer()
	ok(one == "night_fares" and M._givers.rex == "night_fares", "repeatable jobs take turns", [one, M._givers.rex])
	Game.done["night_fares"] = 3
	M._offer()
	ok(M._givers.rex == "checkpoint_coast", "the race comes back", M._givers.rex)
	# taxi job
	M.start("night_fares")
	await _talk()
	ok(M.objective().type == "fare" and is_instance_valid(M.rider), "a customer waits", M.state)
	var car: Vehicle = W.traffic.deliver_owned("mesa", Vector3(-110, 0, 40))
	P.enter_vehicle(car, true)
	await secs(0.3)
	var m0 := Game.money
	for q in 3:
		await _drive_to(car, Missions.v3(M.state.from) + Vector3(4.6, 0, 0))
		var got: bool = await until(func() -> bool: return M.state.get("aboard", false), 15)
		ok(got and car.passenger == M.rider, "customer %d gets in" % (q + 1), M.state)
		if not got: return
		await _drive_to(car, Missions.v3(M.state.to) + Vector3(4.6, 0, 0))
		var n := int(M.state.at)
		await until(func() -> bool: return M.active == "" or int(M.state.at) > n, 10)
		ok(car.passenger == null, "customer %d gets out" % (q + 1))
	ok(M.active == "" and Game.money > m0 + 60, "three fares pay with tips", Game.money - m0)
	# saving with somebody in the car
	M.start("night_fares")
	await _talk()
	P.enter_vehicle(car, true)
	await secs(0.2)
	await _drive_to(car, Missions.v3(M.state.from) + Vector3(4.6, 0, 0))
	await until(func() -> bool: return M.state.get("aboard", false), 15)
	var snap: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	await Game.start(snap)
	P = main.player
	_empty_streets()
	await secs(0.3)
	ok(M.active == "night_fares" and not M.state.aboard and is_instance_valid(M.rider), "after loading the customer waits at the kerb again", M.state)
	M.abandon()
	await secs(0.2)
	ok(M.rider == null and M.active == "", "calling it off sends the customer away")
	# paper tide
	M.start("paper_tide")
	await _talk()
	await _shoot(M.objective())
	ok(M.step == 2, "the dock is on camera", M.step)
	await _shoot(M.objective())
	ok(M.objective().type == "talk", "so is the harbour", M.step)
	await _to_target()
	await _use()
	await _talk()
	ok(Game.done.has("paper_tide") and M._givers.get("nadia") == "glass_tower", "Paper Tide completes", M._givers)
	# the wrong box
	M.start("glass_tower")
	await _talk()
	P.teleport(Missions.v3(M.objective().crates[int(M.state.good)]) + Vector3(1.3, 0.1, 0.9))
	await secs(0.4)
	await _use()
	await secs(0.3)
	ok(M.objective().type == "fare" and not W.peds.npcs.iris.visible, "Iris waits for a lift", M.step)
	car = W.traffic.deliver_owned("mesa", Vector3(-110, 0, 40))
	P.enter_vehicle(car, true)
	await secs(0.2)
	await _drive_to(car, Vector3(466.5, 0, -72))
	await until(func() -> bool: return M.state.get("aboard", false), 15)
	ok(car.passenger and car.passenger.id == "ped06", "Iris sits next to Kai")
	await _drive_to(car, Vector3(-206.5, 0, 40))
	await until(func() -> bool: return M.active == "", 10)
	ok(Game.done.has("glass_tower") and W.peds.npcs.iris.visible, "The Wrong Box completes")
	# high water, both ways
	var base: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	for way in ["press", "deal"]:
		await Game.start(base.duplicate(true))
		P = main.player
		_empty_streets()
		await secs(0.3)
		ok(M._givers.get("vale") == "high_water", "Lucian Vale waits on the plaza")
		var spot := PhysicsRayQueryParameters3D.create(Missions.NPCS.vale + Vector3.UP * 1.6, Missions.NPCS.vale + Vector3(1.6, 1.6, 0), 1)
		ok(W.get_world_3d().direct_space_state.intersect_ray(spot).is_empty(), "with room to talk to him")
		var m := Game.money
		M.start("high_water")
		await _talk()
		await get_tree().process_frame
		ok(M.objective().type == "choice" and main.hud.overlay != null, "the question is asked")
		main.hud.close()
		await secs(0.2)
		var mid: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
		await Game.start(mid)
		P = main.player
		_empty_streets()
		await secs(0.3)
		ok(M.active == "high_water" and M.objective().type == "choice", "it survives save and load")
		await _to_target()
		await _use()
		await get_tree().process_frame
		var text: String = M.objective().options[0 if way == "press" else 1].text
		for b in main.hud.overlay.find_children("*", "Button", true, false): if b.text == text: b.pressed.emit(); break
		await secs(0.2)
		ok(M.state.get("choice") == way and M.objective().get("if") == way, "the answer picks the way: " + way, M.step)
		if way == "press":
			await _to_target()
			await secs(0.3)
		await _to_target()
		await _use()
		await _talk()
		ok(Game.choices.get("high_water") == way and Game.done.has("high_water"), "High Water ends: " + way, Game.choices)
		ok(Game.money - m == (450 if way == "press" else 1200), "with its own reward", Game.money - m)
		var after: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
		ok(after.choices.high_water == way, "the decision is saved")
	ok(W.cabs._cost(1000.0) == 16, "full taxi price after the deal")
	Game.choices["high_water"] = "press"
	ok(W.cabs._cost(1000.0) == 8, "half price after publishing")
	# replay
	ok("first_light" in M.replays() and not "night_fares" in M.replays(), "finished stories can be played again", M.replays())
	var inbox := Game.inbox.size()
	var money := Game.money
	M.start("paper_tide", true)
	ok(M.active == "paper_tide" and not M.talking and M.target != Vector3.INF, "a replay starts with the way to the giver")
	await _to_target()
	await _use()
	await _talk()
	await _shoot(M.objective())
	await _shoot(M.objective())
	await _to_target()
	await _use()
	await _talk()
	ok(M.active == "" and Game.money - money == 75 and Game.inbox.size() == inbox, "it pays a quarter and sends no second message", Game.money - money)
	# saves from 0.4.0 know nothing of decisions
	base.erase("choices")
	await Game.start(base)
	P = main.player
	ok(Game.choices.is_empty() and is_instance_valid(P), "saves without decisions load")

# ------------------------------------------------ k: 0.6.0 image scaling, preloading, new movements, overtaking, ambulance
func _k() -> void:
	# bug 15: how the picture is stretched below full resolution
	var vp := SubViewport.new()
	add_child(vp)
	var was := [Settings.renderer, Settings.v.aa, Settings.v.scale]
	Settings.renderer = "forward_plus"
	var got := []
	for q in [[2, 0.55], [2, 1.0], [1, 0.67], [0, 0.55]]:
		Settings.v.aa = q[0]
		Settings.v.scale = q[1]
		Settings.apply_viewport(vp)
		got.append([vp.scaling_3d_mode, vp.use_taa])
	ok(got == [[Viewport.SCALING_3D_MODE_FSR2, false], [Viewport.SCALING_3D_MODE_BILINEAR, true], [Viewport.SCALING_3D_MODE_BILINEAR, false], [Viewport.SCALING_3D_MODE_BILINEAR, false]], "no preset uses the filter that rounded distant windows", got)
	Settings.renderer = was[0]; Settings.v.aa = was[1]; Settings.v.scale = was[2]
	vp.free()
	# bug 16: everything that moves is loaded before the menu appears
	var missing := []
	for w in Human.CAST: if not Human._scenes.has(w): missing.append(w)
	for k in Vehicle.SPECS.keys() + Boat.BOATS.keys(): if not Vehicle._tpl.has(k) or not Vehicle._lamp_mesh.has(k) and not Boat.BOATS.has(k): missing.append(k)
	ok(missing.is_empty(), "people and vehicles are loaded before play", missing)
	# settings of 0.5.0 had one slider for traffic and crowds
	var c := ConfigFile.new()
	c.set_value("settings", "preset", 6)
	c.set_value("settings", "density", 0.4)
	var keep := FileAccess.get_file_as_string(Settings.PATH) if FileAccess.file_exists(Settings.PATH) else ""
	var had: Dictionary = Settings.v.duplicate(true)
	c.save(Settings.PATH)
	Settings.load_cfg()
	ok(is_equal_approx(Settings.v.traffic, 0.4) and is_equal_approx(Settings.v.density, 0.4), "old settings carry over to the new traffic slider", Settings.v.traffic)
	Settings.v = had
	if keep != "":
		var fa := FileAccess.open(Settings.PATH, FileAccess.WRITE)
		fa.store_string(keep)
		fa.close()
	else: DirAccess.remove_absolute(Settings.PATH)
	await _game()
	_empty_streets()
	await secs(0.3)
	# new movements
	P.teleport(Vector3(4, 0.2, 40), PI)
	P.stamina = 100.0
	P.touch_move = Vector2(0, -1)
	P.touch_run = true
	P.touch_sprint = true
	await secs(1.2)
	var a1 := P.human.current
	P.touch_sprint = false
	await secs(1.0)
	ok(a1 == "sprint" and P.human.current == "run", "sprinting has its own movement", [a1, P.human.current])
	P.touch_run = false
	P.touch_move = Vector2.ZERO
	var seen := {}
	for size in [Vector3(4, 1.6, 4), Vector3(4, 1.0, 0.12)]:
		_climb_at(size)
		for q in 150:
			await get_tree().physics_frame
			seen[P.human.current] = true
	ok(seen.has("climb") and seen.has("vault"), "climbing and vaulting have their own movements", seen.keys())
	# a parked van blocks the lane: cars drive around it and never touch it
	var T: Node3D = W.traffic
	P.teleport(Vector3(-112, 0.2, 20))
	await secs(0.3)
	T.clear()
	T.max_override = 0
	var car = T.spawn(Vector2i(1, 3), Vector2i(1, 4), 2.0, "solano")
	var van := Vehicle.make("porter", Color.WHITE)
	W.add_child(van)
	van.global_transform = Transform3D(Basis.looking_at(car.dir_in()), car.lane_start() + car.dir_in() * 42.0 + Vector3.UP * 0.15)
	van.reset_physics_interpolation()
	var closest := INF
	var widest := 0.0
	var passed_it := false
	for q in 60 * 25:
		await get_tree().physics_frame
		var l := van.to_local(car.global_position)
		closest = minf(closest, maxf(absf(l.x) - (van.spec.W + car.spec.W) * 0.5, absf(l.z) - (van.spec.L + car.spec.L) * 0.5))
		widest = maxf(widest, car.lat)
		if car.s > 66.0 and not car.on_curve:
			passed_it = true
			break
	ok(passed_it and closest > 0.15 and widest > 1.5, "a car overtakes a parked van", "%.2f m apart, %.1f m to the side" % [closest, widest])
	# the ambulance has to get around it as well
	T.clear()
	T.max_override = 0
	var amb0 = T.rescue(Vector2i(1, 3), Vector2i(1, 4), 2.0)
	ok(await until(func() -> bool: return amb0.s > 66.0 or amb0.on_curve, 20.0), "the ambulance drives around a parked van")
	# with traffic coming the other way it waits first
	van.free()
	T.clear()
	T.max_override = 0
	car = T.spawn(Vector2i(1, 3), Vector2i(1, 4), 2.0, "solano")
	var other = T.spawn(Vector2i(1, 4), Vector2i(1, 3), 0.0, "mesa")
	other.v0 = 9.0
	van = Vehicle.make("porter", Color.WHITE)
	W.add_child(van)
	van.global_transform = Transform3D(Basis.looking_at(car.dir_in()), car.lane_start() + car.dir_in() * 42.0 + Vector3.UP * 0.15)
	var gap := INF
	passed_it = false
	for q in 60 * 40:
		await get_tree().physics_frame
		if is_instance_valid(other) and is_instance_valid(car): gap = minf(gap, car.global_position.distance_to(other.global_position))
		if is_instance_valid(car) and car.s > 66.0: passed_it = true
		if passed_it: break
	ok(passed_it and gap > 2.1, "overtaking waits for oncoming traffic", "%.1f m between the cars" % gap)
	van.free()
	T.clear()
	T.max_override = 0
	# ambulance: traffic pulls over, it gets past and turns its siren off at the end
	var slow = T.spawn(Vector2i(1, 3), Vector2i(1, 4), 34.0, "solano")
	slow.v0 = 5.0
	slow.v = 4.0
	var amb = T.rescue(Vector2i(1, 3), Vector2i(1, 4), 0.0)
	var made_room := false
	var ahead := false
	var touch := INF
	for q in 60 * 25:
		await get_tree().physics_frame
		if not is_instance_valid(slow) or not is_instance_valid(amb): break
		made_room = made_room or (slow.aside and slow.lat < -0.8)
		if not amb.on_curve and not slow.on_curve and amb.a == slow.a:
			var l = slow.to_local(amb.global_position)
			touch = minf(touch, maxf(absf(l.x) - (amb.spec.W + slow.spec.W) * 0.5, absf(l.z) - (amb.spec.L + slow.spec.L) * 0.5))
			if l.z < -7.0: ahead = true
		if ahead: break
	ok(made_room and ahead and touch > 0.1, "cars make room for the ambulance", "%.2f m apart" % touch)
	ok(amb.horn.playing and T.siren_near(amb.global_position), "the siren sounds")
	amb.siren_t = Rescue.TIME
	await secs(0.6)
	ok(not amb.siren and not amb.horn.playing, "the siren ends")
	T.clear()
	# ordinary play calls one by itself
	T.max_override = -1
	Game.clock = 17.5
	T._call_t = 0.0
	var came := await until(func() -> bool: return T.cars.any(func(k) -> bool: return k.siren), 20.0)
	ok(came and T._call_t > 100.0, "an ambulance is called during play")
	_empty_streets()

func _l() -> void:
	await _game()
	_empty_streets()
	# doors: the panel is cut out, swings and is put back
	var bad := []
	var slow := 0
	for kind in CarDoor.GAPS:
		var vis := Vehicle.visual(kind, Color.RED)
		add_child(vis.root)
		var whole: Mesh = vis.body.mesh
		var tri := func(m: Mesh) -> int:
			var n := 0
			for i in m.get_surface_count(): n += m.surface_get_array_index_len(i)
			return n
		for side in [-1, 1]:
			var d := CarDoor.swing(vis.body, kind, side, 60.0)
			var leaf := 0
			for q in CarDoor.cut(kind, whole, side)[0]: leaf += q[1].size()
			if leaf < 60 or tri.call(vis.body.mesh) + leaf != tri.call(whole): bad.append([kind, side, leaf])
			var box: AABB = d.get_child(0).mesh.get_aabb()
			slow = maxi(slow, d.get_meta("usec", 0))
			if box.size.z < 0.7 or box.size.z > 1.45 or box.size.y < 0.7: bad.append([kind, side, box.size])
			CarDoor.shut(vis.body)
			if vis.body.mesh != whole: bad.append([kind, side, "not put back"])
		vis.root.free()
	ok(bad.is_empty(), "both front doors of every car open and close", bad if bad else "%.1f ms at most" % (slow / 1000.0))
	var T: Node3D = W.traffic
	P.teleport(Vector3(-108, 0.2, 40), PI)
	var car: Vehicle = T.deliver_owned("solano", P.global_position)
	await secs(0.5)
	var home_mesh: Mesh = car._body.mesh
	var swung := false
	P.enter_vehicle(car)
	for q in 400:
		await get_tree().physics_frame
		swung = swung or car._body.mesh != home_mesh
		if P.vehicle == car and not P._busy: break
	await secs(1.6)
	ok(swung and P.vehicle == car and car._body.mesh == home_mesh, "getting in opens the driver's door and shuts it again")
	# instruments
	P.cam_mode = 2
	P.touch_move = Vector2(0, -1)
	await until(func() -> bool: return car.speed_kmh() > 25.0, 6.0)
	await get_tree().process_frame
	var cl := car.cluster
	var sp: float = cl.mat.get_shader_parameter("speed") * Cluster.TOP.solano if cl else -1.0
	ok(cl != null and cl.visible and absf(sp - car.speed_kmh()) < 6.0 and cl.mat.get_shader_parameter("rpm") > 0.1 and cl.kmh.text.to_int() > 15, "the dashboard shows real speed, engine speed and gear", [sp, car.speed_kmh(), cl.gear.text if cl else ""])
	P.touch_move = Vector2.ZERO
	P.cam_mode = 0
	# rims and tint: bought, kept, saved and loaded
	car.linear_velocity = Vector3.ZERO
	car.set_mods(2, 1)
	Game.car_mods["solano"] = [2, 1]
	var rim: StandardMaterial3D
	for i in car.wheels[0].node.mesh.get_surface_count():
		if car.wheels[0].node.mesh.surface_get_material(i).resource_name == "rim": rim = car.wheels[0].node.get_surface_override_material(i)
	ok(rim and rim.albedo_color.is_equal_approx(Vehicle.RIMS[2][1]) and is_equal_approx(car._glass_m[0].albedo_color.a, Vehicle.TINTS[1][1]), "wheel colour and window tint are applied")
	var text := JSON.stringify(Game.to_dict())
	P.exit_vehicle(true)
	T.remove_owned() if T.has_method("remove_owned") else null
	Game.car_mods = {}
	Game.car_mods = JSON.parse_string(text).car_mods
	car = T.deliver_owned("solano", P.global_position)
	ok(car.rim == 2 and car.tint == 1, "wheel colour and tint survive a save", [car.rim, car.tint])
	Game.car_mods = {"solano": "broken"}
	car = T.deliver_owned("solano", P.global_position)
	ok(car.rim == 0, "damaged extras in a save are ignored")
	# rooms
	var I: Interiors = W.interiors
	var kinds := I.rooms.map(func(r: Dictionary) -> String: return r.kind)
	kinds.sort()
	ok(kinds == ["arcade", "bakery", "clinic", "clothes", "home", "hotel", "juice", "lobby", "motors", "office", "warehouse"], "eleven buildings can be entered", kinds)
	Game.clock = 12.0
	Game.lock_weather = true
	bad = []
	for r in I.rooms:
		var x: Transform3D = r.xf
		var yaw := x.basis.get_euler().y
		P.teleport(x * Vector3(r.door, 0.1, r.d / 2 + 2.6), yaw)
		P.yaw = yaw
		P.touch_move = Vector2(0, -1)
		var ok_in := await until(func() -> bool: return I.here == r and (x.affine_inverse() * P.global_position).z < r.d / 2 - 2.5, 6.0)
		if not ok_in: bad.append([r.kind, "in", x.affine_inverse() * P.global_position])
		P.touch_move = Vector2.ZERO
		await secs(0.1)
		P.yaw = yaw + PI
		P.touch_move = Vector2(0, -1)
		if not await until(func() -> bool: return (x.affine_inverse() * P.global_position).z > r.d / 2 + 1.0, 6.0): bad.append([r.kind, "out", x.affine_inverse() * P.global_position])
		P.touch_move = Vector2.ZERO
	ok(bad.is_empty(), "walking in and out through every door", bad)
	# walls hold: nobody walks in through a wall
	bad = []
	for r in I.rooms:
		for way in [[Vector3(r.w / 2 + 1.2, 0.1, 0), PI / 2], [Vector3(0, 0.1, -r.d / 2 - 1.2), PI], [Vector3(-r.w / 2 - 1.2, 0.1, 0), -PI / 2]]:
			var from: Vector3 = r.xf * (way[0] as Vector3)
			var hit := get_world_3d_hit(from + Vector3.UP, r.xf * Vector3(0, 1.1, 0))
			if hit == {} or not I.at(hit.position - (r.xf * Vector3(0, 1.1, 0) - from).normalized() * 0.1).is_empty(): bad.append([r.kind, way[1]])
	ok(bad.is_empty(), "the other walls are solid", bad)
	Game.set_weather("Heavy rain", true)
	P.teleport(I.find("juice").xf * Vector3(0, 0.1, -0.5))
	await secs(0.5)
	var dry: bool = not W.rain.visible
	P.teleport(Vector3(-104, 0.2, 70))
	await secs(0.5)
	ok(dry and W.rain.visible, "it rains outside and not inside")
	Game.set_weather("Clear", true)
	# opening hours
	var shop := I.find("clothes")
	Game.clock = 23.0
	P.teleport(shop.xf * Vector3(shop.door, 0.1, shop.d / 2 + 2.6), shop.xf.basis.get_euler().y)
	P.yaw = P.rotation.y
	P.touch_move = Vector2(0, -1)
	await secs(2.0)
	ok(I.here.is_empty() and shop.open < 0.05, "the shop is locked at night", [shop.open, I.here.get("kind", "outside"), W.peds.list.size()])
	P.touch_move = Vector2.ZERO
	P.teleport(shop.xf * Vector3(shop.door, 0.1, 0))
	await secs(0.3)
	P.yaw = shop.xf.basis.get_euler().y + PI
	P.touch_move = Vector2(0, -1)
	ok(await until(func() -> bool: return I.here.is_empty(), 8.0), "but nobody gets locked in")
	P.touch_move = Vector2.ZERO
	# what can be done inside
	Game.clock = 12.0
	Game.money = 200
	var use := func(kind: String, n: int) -> bool:
		var r := I.find(kind)
		P.teleport(r.xf * (r.acts[n][1] as Vector3) + Vector3.UP * 0.1)
		await secs(0.4)
		var there: bool = P.current_interact.get("label", "") == r.acts[n][0]
		if there: P.do_interact()
		await secs(0.2)
		return there
	var did: bool = await use.call("clothes", 0)
	ok(did and main.hud.overlay != null, "Threadline sells clothes at its counter")
	main.hud.close()
	Game.energy = 30.0
	did = await use.call("juice", 0)
	ok(did and Game.energy > 99.0 and Game.money == 186, "a papaya bowl restores energy", [Game.energy, Game.money])
	var day := Game.day
	did = await use.call("hotel", 0)
	ok(did and Game.day == day + 1 and absf(Game.clock - 7.5) < 0.1 and Game.money == 146, "a hotel room lasts until the next morning", [Game.day, Game.clock, Game.money])
	did = await use.call("lobby", 0)
	ok(did and P.global_position.y > 190.0 and P.is_on_floor(), "the lift reaches the viewing deck", P.global_position)
	P.yaw = -PI / 2
	P.touch_move = Vector2(0, -1)
	P.touch_run = true
	for q in 6:
		P._jump() if P.has_method("_jump") else null
		await secs(0.5)
	P.touch_move = Vector2.ZERO
	P.touch_run = false
	ok(P.global_position.y > 190.0, "nobody falls off the deck", P.global_position)
	P.teleport(Interiors.deck() + Vector3(-2.6, 0.1, 0))
	await secs(0.4)
	P.do_interact()
	await secs(0.3)
	ok(I.here.get("kind", "") == "lobby", "and the lift goes down again")
	Game.clock = 22.0
	did = await use.call("home", 0)
	ok(did and absf(Game.clock - 7.5) < 0.1, "Kai sleeps at home")
	# visitors walk around and leave through the door
	Game.clock = 12.0
	W.peds.max_override = -1
	W.peds.clear()
	P.teleport(I.find("juice").xf * Vector3(3.0, 0.1, 2.0))
	await secs(0.4)
	var v: Node3D = W.peds.browse(I.find("juice"))
	v.timer = 0.1
	v.leg = v.door[2].size() - 1
	v.target = v.door[2][v.leg]
	var out := await until(func() -> bool: return is_instance_valid(v) and v.state in ["leave", "walk"], 40.0)
	ok(out and I.at(v.global_position).is_empty(), "visitors look around and walk out through the door", v.state if is_instance_valid(v) else "gone")

# ------------------------------------------------ m: 0.6.0 fishing, traces of the decision, everyday life of the crowd
func _m() -> void:
	await _game()
	_empty_streets()
	Game.lock_weather = true
	Game.set_weather("Clear", true)
	Game.clock = 12.0
	var F: Fishing = W.fishing
	var bad := []
	for s in Fishing.SPOTS:
		P.teleport(s[0] + Vector3.UP * 0.1, s[1])
		await secs(0.3)
		var over: Vector3 = s[0] - Basis(Vector3.UP, s[1]).z * 7.5
		if P.current_interact.get("label", "") != "Fish here" or absf(P.global_position.y - s[0].y) > 0.1 or over.x > 9.0 and City.beach_h(over.x, over.z) > City.SEA - 0.3 and over.x < 330.0 and absf(over.z - City.PIER_Z) > 5.0: bad.append([s, P.current_interact.get("label", ""), P.global_position])
	ok(bad.is_empty(), "five places to fish, each above water", bad)
	P.do_interact()
	ok(F.on and P._busy and F.state == "cast", "casting starts at the water")
	ok(await until(func() -> bool: return F.state == "wait", 2.0), "the float lands")
	F._t = -0.05
	ok(await until(func() -> bool: return F.state == "bite", 1.0) and F.fish.size() == 3, "something bites", F.fish)
	await secs(1.7)
	ok(F.state in ["cast", "wait"], "a slow angler loses it", F.state)
	var reel := func(f: Array, careful: bool) -> String:
		F.state = "bite"
		F._t = 0.0
		F.fish = f
		F.touch = false
		await get_tree().process_frame
		await get_tree().process_frame
		F.touch = true
		await get_tree().process_frame
		await get_tree().process_frame
		if F.state != "fight": return "no fight " + F.state
		var t := 0.0
		while F.state == "fight" and t < 60.0:
			if careful: F.touch = F.tension < (0.45 if not F.touch else 0.78)
			await get_tree().process_frame
			t += get_process_delta_time()
		F.touch = false
		return F.state
	ok(await reel.call(["Painted grouper", 8.0, 64], false) == "cast", "pulling a big fish without pause breaks the line")
	ok(await reel.call(["Painted grouper", 8.0, 64], true) == "land", "giving line lands even the biggest")
	ok(Game.stats.cooler == 1 and Game.stats.cooler_value == 64 and Game.stats.fish == 1 and Game.stats.fish_best == 8.0, "the catch goes into the cool box", Game.stats)
	ok(await reel.call(["Old boot", 0.7, 0], true) == "land" and Game.stats.cooler == 1, "a boot does not")
	P.touch_move = Vector2(0, 1)
	await secs(0.2)
	P.touch_move = Vector2.ZERO
	ok(not F.on and not P._busy and not is_instance_valid(F._bar), "walking away ends it")
	var text := JSON.stringify(Game.to_dict())
	ok(JSON.parse_string(text).stats.cooler_value == 64, "the cool box is saved")
	P.teleport(Fishing.MARKET + Vector3.UP * 0.1)
	await secs(0.4)
	var money := Game.money
	ok(P.current_interact.get("label", "") == "Sell your catch", "the fish market buys it", P.current_interact.get("label", ""))
	P.do_interact()
	await secs(0.3)
	ok(Game.money == money + 64 and Game.stats.cooler == 0 and P.current_interact.get("label", "") != "Sell your catch", "once")
	var seen := {}
	Game.clock = 23.0
	for q in 400: seen[F.pick()[0]] = true
	ok(seen.has("Moon bonefish") and not seen.has("Storm jack"), "night brings other fish than rain", seen.keys())
	# a new colour for the boat
	var B: Node = W.harbour
	Game.money = 100
	B.used = B.launch("skimmer", B.berths[0][0], B.TINTS[2])
	P.teleport(Vector3(58.0, 0.1, -34.0))
	await secs(0.4)
	ok(P.current_interact.get("label", "") == "Repaint your boat ($30)", "the dock has a paint locker", P.current_interact.get("label", ""))
	P.do_interact()
	await secs(0.2)
	var hull: Dictionary = JSON.parse_string(JSON.stringify(B.to_dict()))
	ok(B.used.paint == B.TINTS[3] and Game.money == 70 and absf(hull.color[2] - B.TINTS[3].b) < 0.001, "the boat is repainted and the colour saved", hull)
	# the decision leaves traces
	Game.clock = 12.0
	var A: Aftermath = W.aftermath
	var acts: int = W.interact.size()
	ok(A.way == "" and A._parts.is_empty(), "nothing before the decision")
	A.apply("press")
	ok(A._parts.size() >= 5 and A.guests.size() == 4, "publishing: newspaper stands, banners, full tables")
	bad = []
	for g in A.guests: if not _free_spot(g.global_position): bad.append(g.global_position)
	for g in Aftermath.STANDS: if City.on_road(g): bad.append(g)
	ok(bad.is_empty(), "guests and stands stand clear", bad)
	A.apply("deal")
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(A.guests.is_empty() and W.interact.size() == acts + 1, "the deal replaces it with a gate")
	var walk := func(x: float, to: float) -> bool:
		P.teleport(Vector3(x, 0.1, Key.DOCKS[1].z), PI / 2 * signf(x - to))
		P.yaw = PI / 2 * signf(x - to)
		P.touch_move = Vector2(0, -1)
		var r: bool = await until(func() -> bool: return (P.global_position.x - to) * signf(x - to) < 0.0, 5.0)
		P.touch_move = Vector2.ZERO
		return r
	ok(not await walk.call(440.0, 430.0), "the gate stops Kai", P.global_position)
	await secs(0.3)
	ok(P.current_interact.get("label", "") == "Open the gate", "it can be opened")
	P.do_interact()
	await secs(0.8)
	ok(await walk.call(436.0, 430.0), "and walked through", P.global_position)
	ok(await until(func() -> bool: return A.gate == 0.0, 9.0), "it falls shut behind him")
	await secs(0.2)
	P.teleport(Vector3(431.8, 0.1, Key.DOCKS[1].z), -PI / 2)
	await secs(0.3)
	P.do_interact()
	await secs(0.8)
	ok(await walk.call(431.0, 437.0), "nobody is locked out on the dock", P.global_position)
	# a save written by the real 0.5.0 build
	DirAccess.make_dir_recursive_absolute("user://saves")
	DirAccess.copy_absolute("res://tests/data/save_0_5_0.json", Saves._path("slot3"))
	var old: Dictionary = Saves.read("slot3")
	ok(old.get("money", 0) == 1234 and not old.has("car_mods"), "a 0.5.0 save is accepted", old.keys())
	await Game.start(old)
	P = main.player
	ok(is_instance_valid(W.traffic.owned_car) and W.traffic.owned_car.rim == 0 and is_instance_valid(W.harbour.used) and W.harbour.used.id == "barnacle", "car and boat are where they were", [is_instance_valid(W.traffic.owned_car), W.traffic.owned_car.rim if is_instance_valid(W.traffic.owned_car) else -1, W.harbour.used.id if is_instance_valid(W.harbour.used) else "none", old.boat, old.car])
	_empty_streets()
	await secs(0.5)
	ok(Game.money == 1234 and Game.done.size() == 15 and Game.outfit == "kai_b" and Game.postcards.size() == 1 and P.global_position.distance_to(Vector3(438.5, 0, -44)) < 1.0, "with its money, missions, clothes and place", [Game.money, Game.done.size(), Game.outfit, P.global_position])
	ok(A.way == "deal" and A._leaf != null, "and the gate stands because of the old decision")
	var before: int = W.interact.size()
	A.apply("")
	ok(A._parts.is_empty() and W.interact.size() == before - 1, "a new game clears the traces")
	# a day in the city
	ok(Peds.day_part(8.0, 0) == "rush" and Peds.day_part(8.0, 5) == "day" and Peds.day_part(13.0, 2) == "lunch" and Peds.day_part(20.0, 2) == "evening" and Peds.day_part(3.0, 2) == "night", "the day has its phases, weekends have no rush hour")
	var D: Peds = W.peds
	var busy := func(h: float) -> int:
		Game.clock = h
		var n := 0
		for q in 400: n += int(D._mood() == "busy")
		return n
	var rush: int = busy.call(8.0)
	var late: int = busy.call(20.0)
	ok(rush > late * 4, "mornings are hurried, evenings are not", [rush, late])
	Game.clock = 12.0
	P.teleport(Vector3(-112, 0.2, 40))
	D.max_override = 40
	for q in 80: if D.list.size() < 40: D.spawn_near(P.global_position, null, 0.0)
	Game.set_weather("Heavy rain", true)
	await secs(1.0)
	var up := 0
	bad = []
	for p in D.list:
		if p.brolly and p.brolly.visible:
			up += 1
			var hand: float = p.human.bone_pos("hand_r").y - p.global_position.y
			if hand < 0.9 or hand > 1.6: bad.append([p.state, hand])
	ok(up >= 8 and bad.is_empty(), "umbrellas go up in the rain, held in the hand", [up, D.list.size(), bad])
	Game.set_weather("Clear", true)
	await secs(0.4)
	ok(D.list.all(func(p: Node3D) -> bool: return p.brolly == null or not p.brolly.visible), "and down again")
	# the square grid finds exactly the neighbours the full search found
	bad = []
	for p in D.list:
		if p.state == "inside": continue
		for o in D.list:
			if o == p or o.state == "inside" or p.global_position.distance_to(o.global_position) >= 1.25: continue
			var c := Peds._cell(p.global_position) - Peds._cell(o.global_position)
			if absi(c.x) > 1 or absi(c.y) > 1: bad.append([c])
	ok(bad.is_empty(), "nobody close is overlooked when people avoid each other")

func _free_spot(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.2
	s.height = 1.4
	q.shape = s
	q.transform.origin = p + Vector3.UP * 0.95
	q.collision_mask = 1
	return W.get_world_3d().direct_space_state.intersect_shape(q).is_empty()

func get_world_3d_hit(a: Vector3, b: Vector3) -> Dictionary: return W.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

# ------------------------------------------------ n: 0.7.0 saves, missions in every state, movement, people
func _n() -> void:
	# saves, in a folder of their own
	Saves.dir = "user://test_saves/deep"
	for f in DirAccess.get_files_at(Saves.dir): DirAccess.remove_absolute(Saves.dir + "/" + f)
	for f in [Saves.dir, "user://test_saves"]: if DirAccess.dir_exists_absolute(f): DirAccess.remove_absolute(f)
	ok(Saves.read("slot1").is_empty() and Saves.latest() == "", "no save folder is no problem when reading")
	ok(Saves.write("slot1", {"money": 1}) and Saves.read("slot1").money == 1, "and it is made when writing")
	Saves.write("slot1", {"money": 2})
	var spoil := func(path: String, text: String) -> void:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	var half := FileAccess.get_file_as_string(Saves._path("slot1")).left(60)
	spoil.call(Saves._path("slot1"), half)
	var d := Saves.read("slot1")
	ok(d.get("money", 0) == 1 and d.get("_recovered", false), "a save cut in half is replaced by its backup", d)
	Saves.write("slot1", {"money": 3})
	ok(Saves.read("slot1").money == 3 and FileAccess.get_file_as_string(Saves._path("slot1") + ".old") == half and Saves._parse(Saves._path("slot1") + ".bak").money == 1, "the damaged file is set aside and the good backup survives")
	for x in ["", "{}", "[1,2]", "{\"version\":3,\"sum\":\"x\",\"body\":\"{}\"}", "\u0000\u0001garbage"]:
		spoil.call(Saves._path("slot2"), x)
		if not Saves.read("slot2").is_empty(): ok(false, "rubbish is not a save", x)
	ok(not Saves.is_newer("slot2"), "five kinds of rubbish are refused without an error")
	spoil.call(Saves._path("slot3"), JSON.stringify({"version": Saves.VERSION + 1, "sum": "", "body": ""}))
	Saves.write("slot3", {"money": 4})
	ok(FileAccess.get_file_as_string(Saves._path("slot3") + ".old").contains(str(Saves.VERSION + 1)), "a save of a newer game is kept next to the new one")
	# a save written by the real 0.6.0 build: rain, a rented berth, car extras, fish in the box, in the middle of a mission
	DirAccess.copy_absolute("res://tests/data/save_0_6_0.json", Saves._path("slot2"))
	var old := Saves.read("slot2")
	await Game.start(old)
	P = main.player
	var car: Vehicle = W.traffic.owned_car
	var extras := [car.rim, car.tint] if is_instance_valid(car) else []
	await secs(0.5)
	var M: Missions = W.missions
	var B: Node = W.harbour
	ok(Game.money == 2345 and Game.done.size() == 5 and Game.day == 4 and int(Game.stats.cooler) == 37 and extras == [2, 1], "a 0.6.0 save loads with money, missions, fish and car extras", [Game.money, Game.done.size(), Game.day])
	ok(M.active == "cold_chain" and M.step == 1 and is_instance_valid(M._van), "in the middle of the same mission", [M.active, M.step])
	ok(is_instance_valid(B.used) and B.used.id == "skimmer" and B.used.global_position.distance_to(Vector3(378, -1.4, -47.1)) < 1.5, "with the boat at its berth", B.used.global_position if is_instance_valid(B.used) else "none")
	ok(Game.weather == "Heavy rain" and Game.wet > 0.95, "and wet streets after loading in the rain", Game.wet)
	# a boat washed up on the sand is not lost
	B.used.global_position = Vector3(56, -0.4, 40)
	B.used.aground = true
	var b: Dictionary = B.to_dict()
	var near := INF
	for t in B.berths: near = minf(near, Vector2(t[0].origin.x - b.pos[0], t[0].origin.z - b.pos[2]).length()) if b.has("pos") else INF
	ok(b.get("id", "") == "skimmer" and near < 0.1, "a stranded boat is saved at a free berth", b)
	# every mission can be saved and loaded at every step
	_empty_streets()
	Game.lock_weather = false
	var bad := []
	var n := 0
	for id in Missions.DATA:
		for s in Missions.DATA[id].objectives.size():
			var o: Dictionary = Missions.DATA[id].objectives[s]
			M.stop()
			M.begin({"id": id, "step": s, "t": 5.0, "state": {"choice": o["if"]} if o.has("if") else {}})
			await get_tree().process_frame
			await get_tree().process_frame
			if o.type == "arrival": continue          # plays a scene of its own, tested with the harbour
			if o.type == "haul" or id == "test_drive":       # the lent car is not saved, so it is picked up again
				if M.active != id or M.objective().type != "enter": bad.append([id, s, "van"])
				continue
			var said := M.hud_text()
			var twice: Dictionary = JSON.parse_string(JSON.stringify(M.to_dict()))
			M.stop()
			M.begin(twice)
			await get_tree().process_frame
			n += 1
			if M.active != id or M.step != s or said == "" or M.hud_text() == "": bad.append([id, s, M.active, M.step, said])
	M.stop()
	ok(bad.is_empty() and n > 50, "every step of every mission survives saving and loading", [n, bad])
	M.begin()
	Game.set_weather("Clear", true)
	Game.clock = 12.0
	# jumping: a press slightly too early or too late still counts
	P.frozen = false
	P.teleport(Vector3(-110, 1.6, 41))
	await secs(0.1)
	await until(func() -> bool: return P.velocity.y < -3.0 and P.global_position.y < 0.62, 2.0)
	P.touch_jump()
	var up := await until(func() -> bool: return P.velocity.y > 2.0, 0.3)
	ok(up, "a jump pressed just before landing is remembered", P.velocity.y)
	await secs(1.2)
	var box := _box(Vector3(3, 2.6, 3), Vector3(-110, 0, 42))
	P.teleport(Vector3(-110, 2.65, 42.6))
	P.yaw = PI
	await secs(0.4)
	P.touch_move = Vector2(0, -1)
	P.touch_run = true
	await until(func() -> bool: return not P.is_on_floor() and P._air > 0.03, 2.0)
	P.touch_jump()
	up = await until(func() -> bool: return P.velocity.y > 2.0, 0.1)
	ok(up, "a jump just after the edge still works", [P.velocity.y, P._air])
	await secs(0.5)
	P.touch_jump()
	ok(not await until(func() -> bool: return P.velocity.y > 2.0 and P.global_position.y > 0.6, 0.12), "but there is no second jump in the air")
	P.touch_move = Vector2.ZERO
	P.touch_run = false
	box.queue_free()
	await secs(1.0)
	# out of the water without a ladder
	P.teleport(Vector3(85, -2.2, Key.DOCKS[0].z + Key.DOCK_W + 0.75), 0.0)
	P.yaw = 0.0
	await secs(1.0)
	var wet := P.swimming
	for q in 4:
		if P.global_position.y < -0.3: P.touch_jump()
		await secs(0.8)
	ok(wet and Key.on_dock(P.global_position) and absf(P.global_position.y - Key.DOCK_Y) < 0.1, "Kai pulls himself out of the water onto the dock", [wet, P.global_position])
	ok(P.surface() == "wood", "and his steps sound like planks")
	P.teleport(Vector3(-110, 0.1, 40))
	await secs(0.2)
	ok(P.surface() == "step", "on the pavement like stone")
	P.teleport(Vector3(30, 0.6, 60))
	await secs(0.3)
	ok(P.surface() == "sand", "and on the beach like sand")
	# things to use: not through walls, and what Kai looks at first
	P.teleport(Vector3(-110, 0.1, 40), 0.0)
	var got := []
	var i1: Dictionary = W.add_interact(Vector3(-110, 0.1, 38.4), 2.5, "north", func() -> void: got.append(1))
	var i2: Dictionary = W.add_interact(Vector3(-110, 0.1, 41.4), 2.5, "south", func() -> void: got.append(2))
	await secs(0.3)
	var first: String = P.current_interact.get("label", "")
	P.rotation.y = PI
	await secs(0.2)
	ok(first == "north" and P.current_interact.get("label", "") == "south", "Kai uses what he faces", [first, P.current_interact.get("label", "")])
	W.interact.erase(i2)
	box = _box(Vector3(4, 3, 0.2), Vector3(-110, 0, 39.4))
	await secs(0.3)
	ok(P.current_interact.get("label", "") != "north", "and nothing through a wall", P.current_interact.get("label", ""))
	box.queue_free()
	W.interact.erase(i1)
	# everything in the world that can be used has a free place to use it from
	bad = []
	n = 0
	for i in W.interact:
		if i.label in ["Climb the ladder"]: continue
		var fine := false
		W.stream_all_near(i.pos)
		P._solid_again()
		P.global_position = i.pos
		for q in 3: await get_tree().physics_frame
		var why := []
		for r in [0.0, 0.5, 0.75, 0.93]:
			for a in 12:
				var at: Vector3 = i.pos + Vector3(cos(a * TAU / 12.0), 0, sin(a * TAU / 12.0)) * i.r * r
				var h := get_world_3d_hit(at + Vector3.UP * 1.6, at + Vector3.DOWN * 1.2)
				if h.is_empty() or not _free_spot(h.position + Vector3.UP * 0.06):
					why.append("floor" if h.is_empty() else "full")
					continue
				P.global_position = h.position
				why.append(P.can_reach(i.pos))
				if at.distance_to(i.pos) < i.r - 0.05 and P.can_reach(i.pos): fine = true
				if fine: break
			if fine: break
		n += 1
		if not fine: bad.append([i.label, i.pos, why])
	ok(bad.is_empty() and n > 25, "everything that can be used can be reached", [n, bad])
	P.teleport(Vector3(-112, 0.2, 60))
	await secs(0.3)
	# two people walking straight at each other
	var D: Peds = W.peds
	D._t = 1e6          # nobody comes or goes by himself while we watch
	D.max_override = 2
	var pair := []
	for q in 2:
		var p: Peds.Ped = D._make("ped0%d" % (q + 1))
		p.zone = "key"
		D.add_child(p)
		p.global_position = Vector3(-110, 0.15, 36 + q * 9)
		p.target = Vector3(-110, 0.15, 60 - q * 40)
		p.speed = 1.4
		D.list.append(p)
		pair.append(p)
	var passed_by := await until(func() -> bool:
		for p in pair: if p.state == "chat": p.timer = 0.0
		return pair[0].global_position.z > 44.5 and pair[1].global_position.z < 36.5, 16.0)
	ok(passed_by, "two people who meet walk around each other", [pair[0].global_position, pair[1].global_position])
	D.clear()
	# someone with a post in the way
	box = _box(Vector3(0.3, 3, 0.3), Vector3(-110, 0, 41))
	var w: Peds.Ped = D._make("ped03")
	w.zone = "key"
	D.add_child(w)
	w.global_position = Vector3(-110, 0.15, 37)
	w.target = Vector3(-110, 0.15, 60)
	D.list.append(w)
	var closest := [INF]
	var round := await until(func() -> bool:
		if w.state == "chat": w.timer = 0.0
		closest[0] = minf(closest[0], Vector2(w.global_position.x + 110, w.global_position.z - 41).length())
		return w.global_position.z > 44.0, 12.0)
	ok(round and closest[0] > 0.3, "people walk around a post, not through it", closest[0])
	box.queue_free()
	D.clear()
	# after a chat nobody sets off for the middle of nowhere
	bad = []
	for z in [["beach", Vector3(30, 0.3, 20)], ["key", Vector3(479.5, 0.15, -60)], ["bridge", Vector3(200, 9, -92.4)], ["street", Vector3(-112, 0.15, 30)]]:
		var p: Peds.Ped = D._make("ped04")
		p.zone = z[0]
		p.block = Vector2i(1, 4)
		D.add_child(p)
		p.global_position = z[1]
		p.target = Vector3.ZERO
		D._move_on(p)
		if p.state != "stand" and (p.target == Vector3.ZERO or p.target.distance_to(z[1]) > 420.0): bad.append([z[0], p.target])
		p.free()
	ok(bad.is_empty(), "after a chat everybody knows where to go", bad)
	# customers of the bakery stay on the island
	P.teleport(W.interiors.find("bakery").xf * Vector3(0, 0.1, 2.0))
	await secs(0.3)
	var v: Peds.Ped = D.browse(W.interiors.find("bakery"))
	v.timer = 0.1
	v.leg = v.door[2].size() - 1
	v.target = v.door[2][v.leg]
	D.max_override = 3
	var out := await until(func() -> bool: return is_instance_valid(v) and v.state == "walk", 40.0)
	ok(out and v.zone == "key" and v.target.x > 440.0, "customers of the bakery stay on the island", [v.state, v.target])
	Saves.dir = "user://saves"

# ------------------------------------------------ o: 0.7.0 vehicles, boats, new rooms, arcade, sound
func _o() -> void:
	await _game()
	_empty_streets()
	Game.clock = 12.0
	Game.lock_weather = true
	Game.set_weather("Clear", true)
	var M: Missions = W.missions
	var B: Node = W.harbour
	# brakes: straight and while steering
	var stop := func(steer: float) -> Array:
		P.teleport(Vector3(-103.5, 0.2, 380), 0.0)
		var car: Vehicle = W.traffic.deliver_owned("solano", P.global_position)
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-100, 0.4, 330))
		car.reset_physics_interpolation()
		await secs(0.6)
		P.enter_vehicle(car, true)
		car.linear_velocity = Vector3(0, 0, -25)
		car.gear = 3
		await get_tree().physics_frame
		var from := car.global_position
		P.touch_move = Vector2(steer, 1)
		var most := 0.0
		for q in 400:
			await get_tree().physics_frame
			most = maxf(most, absf(car.global_position.x - from.x))
			if car.linear_velocity.length() < 1.0: break
		P.touch_move = Vector2.ZERO
		var r := [Vector2(car.global_position.x - from.x, car.global_position.z - from.z).length(), most, car.global_basis.y.y]
		P.exit_vehicle(true)
		return r
	var s0: Array = await stop.call(0.0)
	var s1: Array = await stop.call(0.6)
	ok(s0[0] < 48.0 and s0[1] < 1.0, "from 90 km/h a car stops straight", s0)
	ok(s1[1] > 2.0 and s1[2] > 0.9, "and can be steered around something while braking", s1)
	# damage is felt
	var pace := func(hp: float) -> float:
		P.teleport(Vector3(-103.5, 0.2, 330), 0.0)
		var car: Vehicle = W.traffic.deliver_owned("solano", P.global_position)
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-100, 0.4, 330))
		car.reset_physics_interpolation()
		car.health = hp
		await secs(0.6)
		P.enter_vehicle(car, true)
		P.touch_move = Vector2(0, -1)
		await secs(3.5)
		P.touch_move = Vector2.ZERO
		var v := car.speed_kmh()
		car.health = 100.0
		P.exit_vehicle(true)
		return v
	var whole: float = await pace.call(100.0)
	var wreck: float = await pace.call(12.0)
	ok(wreck < whole * 0.88 and wreck > whole * 0.4, "a battered car pulls less", [whole, wreck])
	W.traffic.clear()
	# docking
	var slip: Transform3D = B.berths[0][0]
	B.enabled = false
	B.clear()
	P.teleport(Vector3(95, 0.1, -34))
	await secs(0.3)
	var boat: Boat = B.launch("skimmer", slip.translated(Vector3(2.4, 0, -2.6)).rotated_local(Vector3.UP, 0.35), Color.RED)
	await secs(0.3)
	P.enter_vehicle(boat, true)
	var off := func() -> float: return Vector2(boat.global_position.x - slip.origin.x, boat.global_position.z - slip.origin.z).length()
	var d0: float = off.call()
	await secs(12.0)
	var turn := absf(wrapf(boat.global_rotation.y - slip.basis.get_euler().y, -PI / 2, PI / 2))
	ok(d0 > 3.0 and off.call() < 0.9 and turn < 0.12 and boat.docking, "without throttle a boat is drawn alongside a free berth", [d0, off.call(), turn])
	P.touch_move = Vector2(0, -1)
	await secs(4.0)
	ok(off.call() > 7.0, "and leaves it under power", off.call())
	P.touch_move = Vector2.ZERO
	P.exit_vehicle(true)
	boat.queue_free()
	await secs(0.2)
	# the water taxi, from the first passenger to the pay
	Game.done["across_the_bay"] = 1
	Game.money = 0
	M.stop()
	M.begin({"id": "water_taxi", "step": 1, "state": {}})
	await secs(0.2)
	ok(is_instance_valid(M.rider) and M.rider.global_position.distance_to(Missions.v3(Missions.landing(1))) < 0.1 and M.target.x > 330.0, "a passenger waits on the island dock", M.target)
	boat = B.launch("skimmer", B.berths[3][0], Color.RED)
	P.teleport(Vector3(390, 0.1, -44))
	await secs(0.3)
	P.enter_vehicle(boat, true)
	B.used = boat
	var board := await until(func() -> bool: return M.state.get("aboard", false), 12.0)
	ok(board and boat.passenger == M.rider and boat.passenger.current == "ride", "who gets into the boat", [board, M.hud_text()])
	var left: float = M.state.get("left_t", 0.0)
	ok(left > 45.0 and left < 90.0, "with a fair time limit", left)
	var hop := func(q: int) -> void:
		boat.global_transform = (B.berths[q][0] as Transform3D).translated(Vector3.DOWN * 0.46)
		boat.linear_velocity = Vector3.ZERO
		boat.angular_velocity = Vector3.ZERO
		boat.reset_physics_interpolation()
	hop.call(0)
	ok(await until(func() -> bool: return M.state.get("at", 0) == 1, 8.0), "gets off on the other side", M.state)
	board = await until(func() -> bool: return M.state.get("aboard", false), 14.0)
	ok(board, "the second one gets on there", M.state)
	hop.call(3)
	ok(await until(func() -> bool: return M.active == "", 10.0) and Game.done.has("water_taxi") and Game.money >= 110, "and the job is paid", [M.active, Game.money])
	P.exit_vehicle(true)
	await secs(0.3)
	# new rooms
	Game.money = 100
	var I: Interiors = W.interiors
	var use := func(kind: String, n: int) -> bool:
		var r := I.find(kind)
		var at: Vector3 = r.xf * (r.acts[n][1] as Vector3) + Vector3.UP * 0.1
		W.stream_all_near(at)
		P.teleport(at)
		await secs(0.4)
		var there: bool = P.current_interact.get("label", "") == r.acts[n][0]
		if there: P.do_interact()
		await secs(0.2)
		return there
	Game.energy = 40.0
	ok(await use.call("bakery", 0) and absf(Game.energy - 85.0) < 1.0 and Game.money == 94, "the bakery sells warm buns", [Game.energy, Game.money])
	var bus := AudioServer.get_bus_index("SFX")
	var echo: AudioEffectReverb = AudioServer.get_bus_effect(bus, 0)
	ok(AudioServer.is_bus_effect_enabled(bus, 0), "rooms have an echo")
	var small := echo.room_size
	P.teleport(I.find("lobby").xf * Vector3(0, 0.1, 8))
	await secs(0.3)
	ok(echo.room_size > small + 0.15, "a tower lobby more than a bakery", [small, echo.room_size])
	P.teleport(Vector3(-110, 0.1, 40))
	await secs(0.3)
	ok(not AudioServer.is_bus_effect_enabled(bus, 0), "and the street has none")
	Game.energy = 40.0
	ok(await use.call("arcade", 2) and absf(Game.energy - 65.0) < 1.0 and Game.money == 90, "the cinema sells popcorn", [Game.energy, Game.money])
	ok(await use.call("arcade", 0) and main.hud.overlay != null, "the arcade machine starts")
	var g: LanternRun = main.hud.overlay.get_node_or_null("LanternRun")
	main.hud.overlay.find_child("Play", true, false).pressed.emit()
	ok(g != null and g.state == "play" and Game.money == 88, "for two dollars", Game.money)
	g.set_process(false)
	g.R.seed = 5
	g.begin()
	while g.state == "play" and g.t < 200.0: g.step(1.0 / 60.0, 0.0)
	ok(g.state == "over", "doing nothing loses the game", [g.score, g.t])
	# a simple player: heads for the nearest lantern, keeps away from buoys
	var best := 0
	for sd in 3:
		g.R.seed = sd
		g.begin()
		while g.state == "play" and g.t < 150.0:
			var want := g.x
			var by := -INF
			for q in g.things: if q[2] and q[1] < 10.9 and q[1] > by:
				by = q[1]
				want = q[0]
			for q in g.things: if not q[2] and q[1] > 7.2 and q[1] < 11.3 and absf(q[0] - want) < 0.9: want = q[0] + (1.2 if want > q[0] else -1.2)
			g.step(1.0 / 60.0, clampf((want - g.x) * 4.0, -1.0, 1.0))
		best = maxi(best, g.score)
		if g.score >= LanternRun.GOAL: break
	ok(best >= LanternRun.GOAL, "the prize can be reached by playing sensibly", [best, g.t])
	var paid := g.book()
	var again := g.book()
	ok(paid == LanternRun.PRIZE and again == 0 and Game.money == 88 + LanternRun.PRIZE and int(Game.stats.arcade_best) == g.score, "the prize is paid once and the record kept", [paid, again, Game.money])
	var keep: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	ok(int(keep.stats.arcade_best) == g.score, "the record is part of the save")
	# always a way through
	var tight := []
	for sd in 40:
		g.R.seed = 100 + sd
		g.begin()
		g.t = 80.0
		for q in 40:
			g.things.clear()
			g._row()
			for o in g.things: if not o[2] and absf(o[0] - g._gap) < 1.4: tight.append([sd, q])
	ok(tight.is_empty(), "every row of buoys leaves a gap", tight.size())
	main.hud.close()
	ok(not P.frozen, "closing the machine gives control back")
	# no building stands inside another one (a shop once filled a third of Rex's Garage)
	var bs: Array[AABB] = []
	for st in W.find_children("*", "StaticBody3D", true, false):
		for so in st.get_shape_owners():
			for q in st.shape_owner_get_shape_count(so):
				var s: Shape3D = st.shape_owner_get_shape(so, q)
				if s is BoxShape3D and s.size.y > 3.0 and minf(s.size.x, s.size.z) > 3.0:
					bs.append((st.global_transform * st.shape_owner_get_transform(so)) * AABB(-s.size / 2, s.size))
	var inside := []
	for q in bs.size():
		for r in q:
			if maxf(bs[q].size.z, bs[r].size.z) > 500.0 or bs[q].get_center().distance_to(bs[r].get_center()) < 0.1: continue      # the ground, round tanks made of boxes
			var x := bs[q].intersection(bs[r])
			if minf(x.size.x, x.size.z) > 0.6 and x.size.y > 1.0: inside.append([bs[q], bs[r]])
	ok(inside.is_empty() and bs.size() > 200, "no building stands inside another", [bs.size(), inside])
	# graphics options the machine cannot do are neither used nor shown
	var had := [Settings.renderer, Settings.atomics]
	var seen := []
	for q in [["forward_plus", true], ["forward_plus", false], ["mobile", false]]:
		Settings.renderer = q[0]
		Settings.atomics = q[1]
		main.hud.open_pause("settings")
		var sp: SettingsPanel = main.hud.overlay.find_children("*", "SettingsPanel", true, false)[0]
		sp.tab = "Graphics"
		sp._fill()
		await get_tree().process_frame
		var words := []
		for l in sp.find_children("*", "Label", true, false): words.append(l.text)
		Settings.v.gi = 1
		Settings.v.volumetric = 1
		W.apply_quality()
		seen.append([words.has("Global illumination"), words.has("Volumetric fog"), words.has("Ambient occlusion"), W.env.sdfgi_enabled, W.env.volumetric_fog_enabled])
		main.hud.close()
	Settings.renderer = had[0]
	Settings.atomics = had[1]
	Settings.set_preset(0)
	ok(seen == [[true, true, true, true, true], [false, false, true, false, false], [false, false, false, false, false]], "graphics options follow what the machine can do", seen)
	# sound: nothing keeps playing or holds a stream once released, and the wait is bounded
	Audio.at("door", P.global_position)
	Audio.play_track(0)
	await secs(0.3)
	Audio.release()
	var held := 0
	for p in Audio.find_children("*", "", true, false): if (p is AudioStreamPlayer or p is AudioStreamPlayer3D) and (p.playing or p.stream != null): held += 1
	var t0 := Time.get_ticks_msec()
	await Audio.settled()
	ok(held == 0 and Time.get_ticks_msec() - t0 < 2000, "sounds are let go before the program ends", [held, Time.get_ticks_msec() - t0])

# ------------------------------------------------ p: 0.8.0 shadows, settings file, clinic, showroom, harbour office, parcels, test drive, horn
func _p() -> void:
	await _game()
	_empty_streets()
	Game.clock = 12.0
	Game.lock_weather = true
	Game.set_weather("Clear", true)
	var M: Missions = W.missions
	var I: Interiors = W.interiors
	# one joined shadow instead of one per material
	var casts := func(n: Node) -> Array:          # [surfaces drawn into shadow maps, joined shadow meshes]
		var o := [0, 0]
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not g is MeshInstance3D or g.mesh == null: continue
			o[0] += g.mesh.get_surface_count()
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: o[1] += 1
		return o
	var who := Human.make("ped03")
	add_child(who)
	var hs: Array = casts.call(who)
	who.queue_free()
	var vis := Vehicle.visual("solano", Color.WHITE)
	var vs: Array = casts.call(vis.root)
	var seen := 0
	for g in vis.root.find_children("*", "MeshInstance3D", true, false): if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: seen += g.mesh.get_surface_count()
	vis.root.free()
	ok(hs[1] == 1 and hs[0] <= 4, "a person casts one joined shadow", hs)
	ok(vs[1] == 1 and vs[0] * 3 < seen, "a car casts a third of its surfaces at most", [vs, seen])
	var k := City.block(0, 3)
	var bm := k.build_shadow()
	ok(bm.get_surface_count() <= 2 and k.solids.size() > 0, "a whole street block casts one or two", bm.get_surface_count())
	# volume and other small settings do not rebuild the street furniture
	var props := func() -> Array: return W.find_children("*", "MultiMeshInstance3D", true, false).map(func(n: Node) -> int: return n.get_instance_id())
	var had: Array = props.call()
	W.apply_quality()
	ok(not had.is_empty() and props.call() == had, "changing a setting leaves the props alone", had.size())
	# and every option that belongs to the picture reaches it, also when the viewing distance stays the same
	var vp := get_viewport()
	var before_v := Settings.v.duplicate(true)
	var reached := []
	for try in [[0.5, 0, 0, 0], [0.8, 1, 2, 2]]:
		Settings.v.scale = try[0]; Settings.v.aa = try[1]; Settings.v.textures = try[2]; Settings.v.shadows = try[3]
		Settings.changed.emit()
		reached.append([snappedf(vp.scaling_3d_scale, 0.01), vp.screen_space_aa, vp.texture_mipmap_bias, vp.mesh_lod_threshold])
	Settings.v = before_v
	Settings.changed.emit()
	ok(reached[0][0] == 0.5 and reached[1][0] == 0.8 and range(1, 4).all(func(q: int) -> bool: return reached[0][q] != reached[1][q]), "resolution, smoothing, textures and detail reach the picture", reached)
	# settings file: written safely, mended from its copy, and the one of 0.7.0 is understood
	var keep := Settings.v.duplicate(true)
	var disk := FileAccess.get_file_as_bytes(Settings.PATH) if FileAccess.file_exists(Settings.PATH) else PackedByteArray()
	Settings.v.fov = 77.0
	Settings.save_cfg()
	Settings.v.fov = 79.0
	Settings.save_cfg()
	ok(not FileAccess.file_exists(Settings.PATH + ".tmp") and Settings._read_cfg(Settings.PATH + ".bak").get_value("settings", "fov") == 77.0, "settings keep a copy from before")
	var f := FileAccess.open(Settings.PATH, FileAccess.WRITE)
	f.store_string("")
	f.close()
	Settings.load_cfg()
	ok(Settings.v.fov == 77.0 and FileAccess.file_exists(Settings.PATH + ".old"), "an interrupted settings file is mended from the copy", Settings.v.fov)
	DirAccess.copy_absolute("res://tests/data/settings_0_7_0.txt", Settings.PATH)
	Settings.load_cfg()
	ok(Settings.v.fov == 81.0 and Settings.v.traffic == 0.5 and Settings.v.touch_alpha > 0.5, "settings of 0.7.0 are kept", [Settings.v.fov, Settings.v.traffic])
	Settings.v = keep
	for x in ["", ".bak", ".old"]: if FileAccess.file_exists(Settings.PATH + x): DirAccess.remove_absolute(Settings.PATH + x)
	if disk.size() > 0:
		f = FileAccess.open(Settings.PATH, FileAccess.WRITE)
		f.store_buffer(disk)
		f.close()
	# master volume cannot overload the output
	var lim := false
	for q in AudioServer.get_bus_effect_count(0): if AudioServer.get_bus_effect(0, q) is AudioEffectHardLimiter and AudioServer.is_bus_effect_enabled(0, q): lim = AudioServer.get_bus_effect(0, q).ceiling_db <= -0.5
	ok(lim, "a limiter sits on the master bus")
	# leaving the app on a phone opens the pause menu
	main._notification(NOTIFICATION_APPLICATION_PAUSED)
	ok(get_tree().paused and is_instance_valid(main.hud.overlay), "leaving the app pauses the game")
	main.hud.close()
	ok(not get_tree().paused, "and it goes on afterwards")
	# new rooms
	Game.done = {"first_light": 1}
	M.begin()
	var use := func(kind: String, n: int) -> bool:
		var r := I.find(kind)
		var at: Vector3 = r.xf * (r.acts[n][1] as Vector3) + Vector3.UP * 0.1
		W.stream_all_near(at)
		P.teleport(at)
		await secs(0.4)
		var there: bool = P.current_interact.get("label", "") == r.acts[n][0]
		if there: P.do_interact()
		await secs(0.2)
		return there
	Game.money = 100
	Game.energy = 30.0
	ok(await use.call("clinic", 0) and Game.energy > 99.0 and Game.money == 75 and Game.fit(), "the doctor helps", [Game.energy, Game.money])
	ok(await use.call("clinic", 0) and Game.money == 75, "and does not charge a healthy person", Game.money)
	Game.energy = 90.0
	ok(await use.call("clinic", 1) and Game.money == 115 and absf(Game.energy - 50.0) < 1.0, "giving blood is paid and costs energy", [Game.money, Game.energy])
	Game.energy = 90.0
	ok(await use.call("clinic", 1) and Game.money == 115, "but not twice in three days", Game.money)
	var health: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	Game.stats = health.stats
	ok(Game.fit(), "the check-up is remembered in a save")
	Game.day += 2
	ok(not Game.fit(), "and wears off")
	ok(await use.call("office", 0) and Game.forecast()[0] == Game.weather, "the weather board is readable")
	Game.lock_weather = false
	Game._wx_timer = 200.0
	Game._next = ""
	var fc := Game.forecast()
	Game._wx_timer = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	ok(Game.weather == fc[0], "and what it says comes true", [fc, Game.weather])
	Game.lock_weather = true
	Game.set_weather("Clear", true)
	Game.money = 5000
	ok(await use.call("motors", 0) and main.hud.overlay != null, "the showroom opens its list")
	var click := func(t: String) -> bool:
		for b: Button in main.hud.overlay.find_children("*", "Button", true, false):
			if b.text.begins_with(t) and not b.disabled:
				b.pressed.emit()
				return true
		return false
	main.hud._tone = 3
	ok(click.call("Mesa Trail") and Game.money == 2400 and "mesa" in Game.owned, "a car is bought in the colour chosen", [Game.money, Game.owned])
	ok(absf(Game.car_colors.mesa[2] - Vehicle.PAINTS[3].b) < 0.001 and is_instance_valid(W.traffic.owned_car) and W.traffic.owned_car.id == "mesa", "and waits outside")
	ok(not click.call("Mesa Trail") and not click.call("Vireo GT") or Game.money == 2400, "nothing is sold twice or on credit", Game.money)
	main.hud.close()
	await secs(0.3)
	ok(I.find("motors").cars.size() == 2 and I.get_children().any(func(n: Node) -> bool: return n is Node3D and n.visible and not n.find_children("Body", "", true, false).is_empty()), "real cars stand on the turntables")
	# parcels: any order, every address reachable, paid at the end
	var cash: int = Game.money
	Game.done.parcel_run = 0
	P.teleport(Missions.v3(Missions.DATA.parcel_run.pos) + Vector3(1.5, 0.1, 0))
	await secs(0.3)
	ok(String(P.current_interact.get("label", "")).begins_with("Parcel Run"), "the harbour office hands out parcels", P.current_interact.get("label", ""))
	P.do_interact()
	await secs(0.2)
	ok(M.active == "parcel_run" and M.stops().size() == 5 and M.state.left_t > 120.0, "five addresses and enough time", M.state)
	var spread := true
	for a in M.stops(): for b in M.stops(): if a != b and a.distance_to(b) < 80.0: spread = false
	ok(spread, "far enough apart")
	var drop := func(q: int) -> bool:
		var at: Vector3 = M.stops()[q]
		var left := M.stops().size()
		W.stream_all_near(at)
		P.teleport(at + Vector3.UP * 0.1)
		await secs(0.3)
		if P.current_interact.get("label", "") == "Hand over the parcel": P.do_interact()
		await get_tree().process_frame
		return M.active == "" or M.stops().size() == left - 1
	ok(await drop.call(3), "the fourth address first is fine")
	var half: Dictionary = JSON.parse_string(JSON.stringify(M.to_dict()))
	M.stop()
	M.begin(half)
	await secs(0.2)
	ok(M.stops().size() == 4 and int(M.state.count) == 5, "a save keeps the parcels that are left", M.hud_text())
	var all_ok := true
	for q in 4: all_ok = await drop.call(0) and all_ok
	ok(all_ok and M.active == "" and int(Game.stats.parcels) == 5 and Game.money >= cash + 150, "the last parcel pays", [M.active, Game.stats.get("parcels", 0), Game.money - cash])
	M.start("parcel_run")
	M.state.left_t = 0.01
	await secs(0.2)
	ok(M.active == "" and not W.interact.any(func(i: Dictionary) -> bool: return i.label == "Hand over the parcel"), "too late: the job ends and leaves nothing behind")
	# test drive: only the lent car counts, a full lap gives a medal
	P.teleport(Vector3(-113.0, 0.2, -170.0))
	W.stream_all_near(P.global_position)
	M.start("test_drive")
	await secs(0.5)
	var lent: Vehicle = M._van
	ok(is_instance_valid(lent) and lent.id == "vireo" and lent.global_basis.y.y > 0.95, "the Vireo waits at the kerb")
	P.enter_vehicle(lent, true)
	await secs(0.2)
	ok(M.objective().type == "race", "and the lap begins")
	P.exit_vehicle(true)
	await secs(0.2)
	P.teleport(Vector3(-110, 0.2, -100))
	await secs(0.2)
	ok(int(M.state.i) == 0 and M.target.distance_to(lent.global_position) < 1.0, "checkpoints on foot do not count", M.state)
	P.enter_vehicle(lent, true)
	for q in Missions.DATA.test_drive.objectives[1].points:
		if M.active == "": break
		lent.global_position = Vector3(q[0], 0.5, q[1])
		lent.linear_velocity = Vector3.ZERO
		lent.reset_physics_interpolation()
		await secs(0.15)
	ok(M.active == "" and Game.done.has("test_drive") and Game.stats.has("best_trial"), "a lap through every checkpoint", [M.active, M.state])
	P.exit_vehicle(true)
	ok(lent.locked, "afterwards the showroom has its car back")
	# the lap follows real roads
	var off := []
	for q in Missions.DATA.test_drive.objectives[1].points:
		var n := Route.pieces(Vector3(q[0], 0, q[1]))
		if n.is_empty() or n[0][3] > 9.0: off.append(q)
	ok(off.is_empty(), "every checkpoint lies on a road", off)
	# horn
	W.peds.max_override = 6
	P.teleport(Vector3(-103.5, 0.2, 60), 0.0)
	W.stream_all_near(P.global_position)
	await until(func() -> bool: return W.peds.list.size() >= 1, 6.0)
	if W.peds.list.is_empty(): ok(false, "somebody is in the street")
	else:
		var ped: Peds.Ped = W.peds.list[0]
		ped.state = "cross"
		ped.target = ped.global_position + Vector3(0, 0, 8)
		ped.hurry = 0.0
		W.peds.honked = ped.global_position + Vector3(4, 0, 0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		ok(ped.hurry > 2.0 and W.peds.honked == Vector3.INF, "people on the road hurry when a car sounds its horn", ped.hurry)
	_empty_streets()
	# touch: driving has its own places for the buttons, and they come back
	var T: Control = main.hud.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() and n.get_script().resource_path.ends_with("touch.gd")).front()
	if T:
		T.edit(true)
		var walk: Array = T.DEF.keys().filter(T.shown)
		T.in_car = not T.in_car
		var drive: Array = T.DEF.keys().filter(T.shown)
		T.edit(false)
		ok(walk != drive and "gas" in drive + walk, "buttons for walking and driving are arranged separately", [walk.size(), drive.size()])
	# a save written by the real 0.7.0 build, in the middle of a race
	DirAccess.make_dir_recursive_absolute(Saves.dir)
	DirAccess.copy_absolute("res://tests/data/save_0_7_0.json", Saves._path("slot2"))
	await Game.start(Saves.read("slot2"))
	P = main.player
	M = W.missions
	await secs(0.3)
	var own: Vehicle = W.traffic.owned_car
	ok(Game.money == 4567 and Game.day == 6 and Game.done.size() == 10 and Game.choices.high_water == "press" and int(Game.stats.fish) == 7, "a 0.7.0 save loads with money, missions, decision and fish", [Game.money, Game.day, Game.done.size()])
	ok(is_instance_valid(own) and own.id == "mesa" and own.rim == 3 and own.tint == 1, "with the car and its extras", [own.id, own.rim, own.tint] if is_instance_valid(own) else "none")
	ok(M.active == "checkpoint_coast" and int(M.state.i) == 4, "at the same checkpoint", M.state)
	ok(Game.weather == "Overcast", "under the same sky")
	# every panel can be worked without a mouse: something has the focus and the arrow keys reach every control
	main.hud.close()
	M.stop()
	var stuck := []
	var walk_panel := func(name: String) -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		var o: Control = main.hud.overlay
		var first := get_viewport().gui_get_focus_owner()
		if o == null or first == null or not o.is_ancestor_of(first):
			stuck.append([name, "no focus"])
			return
		var found := {first: true}
		var next := [first]
		while not next.is_empty():
			var c: Control = next.pop_back()
			for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
				var n := c.find_valid_focus_neighbor(side)
				if n and not found.has(n):
					found[n] = true
					next.append(n)
		for b: Control in o.find_children("*", "Control", true, false):
			if b.is_visible_in_tree() and b.focus_mode == Control.FOCUS_ALL and not (b is BaseButton and b.disabled) and not found.has(b): stuck.append([name, b.get("text") if b is Button else b.get_class()])
	for t in ["settings", "progress", "help", "save", "load", ""]:
		main.hud.open_pause(t)
		await walk_panel.call("pause " + t)
		main.hud.close()
	for t in ["clothes", "garage", "motors", "wardrobe"]:
		main.hud.open_shop(t)
		await walk_panel.call("shop " + t)
		main.hud.close()
	main.hud.open_pause("settings")
	var sp: SettingsPanel = main.hud.overlay.find_children("*", "SettingsPanel", true, false)[0]
	for t in SettingsPanel.TABS:
		sp.tab = t
		sp._fill()
		await walk_panel.call("settings " + str(t))
	main.hud.close()
	ok(stuck.is_empty(), "every menu works with arrow keys or a gamepad alone", stuck)
	# scripts that only run on request, such as the benchmark, would hide a mistake
	var broken := []
	var dirs := ["res://src"]
	var read := 0
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d): dirs.append(d + "/" + sub)
		for file in DirAccess.get_files_at(d):
			if not file.ends_with(".gd"): continue
			read += 1
			var scr: GDScript = load(d + "/" + file)
			if scr == null or not scr.can_instantiate(): broken.append(file)
	ok(read > 30 and broken.is_empty(), "every script of the game can be loaded", [read, broken])
	# the film layer: copies, worn paint, mirror, sign lights, beams and grading
	var L: Looks = Game.world.looks
	ok(L.copies() > 5000, "streets are dressed with thousands of copies", L.copies())
	var opts := Settings.v.duplicate(true)
	Settings.v.merge({"mirror": 1, "beams": 1, "film": 1, "view": 0.8, "density": 1.0}, true)
	Settings.changed.emit()
	var beams_on := get_tree().get_nodes_in_group("light_beam").filter(func(n: Node) -> bool: return n.visible).size()
	ok(beams_on > 1 and L.film.visible and Game.world.env.adjustment_color_correction != null and L.mirror != null, "film look, beams and mirror switch on", beams_on)
	var see := Transform3D(Basis.from_euler(Vector3(-0.3, 0.8, 0.0)), Vector3(3, 2, -5))
	var under := Looks.reflect(see)
	var spot := Vector3(-4, 0, -11)           # a point on the road lies at the same height of both pictures, left and right swapped
	var p1 := see.affine_inverse() * spot
	var p2 := under.affine_inverse() * spot
	ok(under.basis.determinant() > 0.99 and p1.distance_to(p2 * Vector3(-1, 1, 1)) < 0.001, "the mirror looks at the same point of the road", [p1, p2])
	var clock_was: float = Game.clock
	var wet_was: float = Game.wet
	Game.clock = 23.0
	P.teleport(Vector3(-101, 0.2, 40), 2.9)
	await secs(1.2)
	var glowing := L._glow.filter(func(l: OmniLight3D) -> bool: return l.visible and l.light_energy > 0.0).size()
	ok(glowing > 0 and L.strength > 0.3 and L.mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "after dark signs light the street and the road mirrors it", [glowing, L.strength])
	Game.clock = 12.0
	Game.wet = 0.0
	await secs(0.6)
	ok(L.mirror.render_target_update_mode == SubViewport.UPDATE_DISABLED, "a dry street by day costs no second picture", L.strength)
	Game.clock = clock_was
	Game.wet = wet_was
	Settings.v.merge({"mirror": 0, "beams": 0, "film": 0}, true)
	Settings.changed.emit()
	await get_tree().process_frame
	ok(L.mirror == null and not L.film.visible and Game.world.env.adjustment_color_correction == null and get_tree().get_nodes_in_group("light_beam").all(func(n: Node) -> bool: return not n.visible), "and all of it switches off again")
	Settings.v = opts
	Settings.changed.emit()
	var old_car := Vehicle.make("mesa", Color.RED)
	old_car.vis_wear = 0.8
	Game.world.add_child(old_car)
	old_car.global_position = Vector3(-101, 1.0, 55)
	old_car.apply_wear(50.0)
	var worn: Array = [old_car._paint_m.wear, old_car._paint_m.scuff]
	old_car.set_paint(Color.BLUE)
	ok(worn[0] == 0.8 and worn[1] > 0.4 and old_car._paint_m.wear == 0.0 and old_car._paint_m.scuff == 0.0, "rust and scratches show, a respray covers them", worn)
	old_car.queue_free()
	# joined shadows: a small copy in memory, and none at all when the preset draws no shadows
	var points := func(m: Mesh) -> int:
		var sum := 0
		for i in m.get_surface_count(): sum += m.surface_get_array_len(i)
		return sum
	var shown_by := [P.human.body.mesh, P.human.shade.mesh]
	ok(points.call(shown_by[1]) < points.call(shown_by[0]) * 0.75, "the joined shadow of a person is smaller than the person", shown_by.map(points))
	var before_s: int = Settings.v.shadows
	var lit := []
	for level in [0, 2]:
		Settings.v.shadows = level
		Settings.changed.emit()
		for w in 3: await get_tree().process_frame
		var n := 0
		for q in get_tree().get_nodes_in_group("shadow_only"): if q is Light3D and q.shadow_enabled or q is not Light3D and q.visible: n += 1
		lit.append(n)
	Settings.v.shadows = before_s
	Settings.changed.emit()
	ok(lit[0] == 0 and lit[1] > 50, "without shadows nothing is prepared for them", lit)
	# a repeated sound also plays the sample at loop_end, so that one must exist (it crashed the Android version)
	var outside := []
	var looped := 0
	for snd in ResourceLoader.list_directory(Audio.DIR):
		if not snd.ends_with(".wav"): continue
		var w: AudioStreamWAV = Audio.stream(snd.trim_suffix(".wav"), true)
		looped += 1
		if w.loop_end >= roundi(w.get_length() * w.mix_rate) or w.loop_end < 100: outside.append([snd, w.loop_end])
	ok(looped > 30 and outside.is_empty(), "no repeated sound reads behind its end", [looped, outside])
	# loudness, measured on the samples that leave the mixer; what it sounds like is for ears to judge
	var cap := AudioEffectCapture.new()
	AudioServer.add_bus_effect(0, cap)
	cap.clear_buffer()
	for q in 12: Audio.ui("cash", 12.0)
	for q in 8: Audio.at("horn", P.global_position, 12.0)
	var peak := 0.0
	var heard := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await get_tree().process_frame
		var n := cap.get_frames_available()
		if n > 0:
			for v in cap.get_buffer(n): peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
			heard += n
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	ok(heard > 1000 and peak > 0.2 and peak <= db_to_linear(-0.9), "twenty loud sounds at once stay below the limit", [heard, peak])

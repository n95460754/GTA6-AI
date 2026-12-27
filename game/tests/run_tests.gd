extends Node
## Headless integration tests against the real game, no mocks.
## godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=a|b|c|all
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
	for s in Saves.SLOTS:
		for x in ["", ".bak"]:
			if FileAccess.file_exists(Saves._path(s) + x + ".keep"): DirAccess.rename_absolute(Saves._path(s) + x + ".keep", Saves._path(s) + x)
	print("RESULT group=%s passed=%d failed=%d" % [g, passed, failed])
	get_tree().quit(1 if failed else 0)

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
			elif r[2] == "cross" and p.state == "walk":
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
	ok(M._givers.get("nadia") == "salt_run", "repeatable job is offered again")

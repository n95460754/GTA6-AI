extends Node
## Hunts for cars thrown by the physics. godot --headless --fixed-fps 60 --path game res://tests/stress.tscn -- seed=1
var bad := {}
var worst := 0.0
func watch(where: String) -> void:
	for v in get_tree().get_nodes_in_group("vehicle"):
		var up: float = v.global_position.y - maxf(0.0, City.ground_h(v.global_position))      # the bridge is high
		worst = maxf(worst, up)
		if (up > 1.5 or v.global_basis.y.y < 0.5) and not bad.has(v.get_instance_id()):
			bad[v.get_instance_id()] = true
			var near := []
			for o in get_tree().get_nodes_in_group("vehicle"): if o != v and o.global_position.distance_to(v.global_position) < 9.0: near.append("%s %.1fm" % [o.id, o.global_position.distance_to(v.global_position)])
			for o in Game.world.traffic.cars: if o.global_position.distance_to(v.global_position) < 9.0: near.append("traffic %s %.1fm" % [o.kind, o.global_position.distance_to(v.global_position)])
			print("  THROWN %s %s owned=%s at %s up=%.2f vel=%.1f near=%s" % [where, v.id, v == Game.world.traffic.owned_car, v.global_position, v.global_basis.y.y, v.linear_velocity.length(), near])

func _ready() -> void:
	var sd := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("seed="): sd = int(a.get_slice("=", 1))
	seed(sd)
	Game.testing = true
	var main: Node = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	while not main.ready_for_input: await get_tree().process_frame
	await main.enter_game({})
	var W: World = Game.world
	var P: Player = main.player
	Game.clock_rate = 0.0
	Game.clock = 17.0
	for i in 20:
		var at := Vector3([-101.0, -121.5, 3.0, -201.0][i % 4], 0.2, randf_range(-300, 580))
		if i >= 16:         # the bridge and the island
			at = [Vector3(90, 0, Key.BZ + 7.8), Vector3(300, 0, Key.BZ - 7.8), Vector3(481, 0, -60), Vector3(560, 0, -14)][i - 16]
			at.y = City.road_h(at) + 0.3
		P.teleport(at, randf() * TAU)
		W.stream_all_near(at)
		W.traffic.prewarm()
		if i % 3 == 0:      # drive off and jump out while rolling
			var v: Vehicle = W.traffic.deliver_owned(["vireo", "mesa", "solano", "porter"].pick_random(), at)
			await get_tree().physics_frame
			P.enter_vehicle(v, true)
			v.linear_velocity = -v.global_basis.z * 9.0
			for q in 90:
				await get_tree().physics_frame
				watch("driving %d" % i)
			P.exit_vehicle(true)
		for q in 240:
			await get_tree().physics_frame
			watch("place %d" % i)
	print("RESULT stress seed=%d thrown=%d highest=%.2f" % [sd, bad.size(), worst])
	Game.shut_down(1 if bad.size() else 0)

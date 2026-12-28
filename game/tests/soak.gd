extends Node
## Lets the city run by itself for many game minutes and looks for what only shows after a while:
## traffic jams that never clear, people inside walls or walking on the spot, nodes that pile up.
## godot --headless --fixed-fps 60 --path game res://tests/soak.tscn -- seed=1 secs=60
const PLACES := [["Ocean Parade", Vector3(3, 0.3, 24)], ["Flamingo Avenue", Vector3(-101, 0.3, -90)], ["Downtown", Vector3(-201, 0.3, 40)], ["Port Halcyon", Vector3(-101, 0.3, 470)], ["Lantern Key", Vector3(481, 0.3, -86)]]
var bad := 0

func _ready() -> void:
	var sd := 1
	var secs := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="): sd = int(a.get_slice("=", 1))
		if a.begins_with("secs="): secs = float(a.get_slice("=", 1))
	seed(sd)
	Game.testing = true
	var main: Node = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	while not main.ready_for_input: await get_tree().process_frame
	await main.enter_game({})
	var W: World = Game.world
	Game.clock_rate = 0.0
	Game.lock_weather = true
	var nodes := []
	for i in PLACES.size():
		Game.clock = [17.5, 12.5, 8.5, 18.0, 13.0][i]
		Game.set_weather(["Clear", "Clear", "Tropical storm", "Clear", "Clear"][i], true)
		main.player.teleport(PLACES[i][1], 0.0)
		W.stream_all_near(PLACES[i][1])
		W.traffic.prewarm()
		var jam := {}
		var seen := {}
		var wall := {}
		var still := {}
		var last := {}
		var worst := 0.0
		for f in int(secs * 60.0):
			await get_tree().physics_frame
			if f % 30: continue
			var sp: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
			for c in W.traffic.cars:
				worst = maxf(worst, c.stuck)
				if c.stuck > 55.0 and not c.hold and not jam.has(c.get_instance_id()):
					jam[c.get_instance_id()] = true
					print("  JAM %s %s at %s on_curve=%s s=%.1f/%.1f gap=%.2f" % [PLACES[i][0], c.kind, c.global_position.snapped(Vector3.ONE * 0.1), c.on_curve, c.s, c.lane_len(), c.gap])
			for p in W.peds.list:
				if p.state == "inside" or p.state == "sit": continue
				var id: int = p.get_instance_id()
				seen[id] = true
				var q := PhysicsPointQueryParameters3D.new()
				q.position = p.global_position + Vector3.UP * 1.1
				q.collision_mask = 1
				var hit := sp.intersect_point(q, 1)
				if not hit.is_empty() and not wall.has(id):
					wall[id] = true
					var b: CollisionObject3D = hit[0].collider
					var cs: Node3D = b.shape_owner_get_owner(b.shape_find_owner(hit[0].shape))
					print("  WALL %s %s %s zone=%s state=%s at %s" % [PLACES[i][0], cs.global_position.snapped(Vector3.ONE * 0.1), cs.shape.get("size"), p.zone, p.state, p.global_position.snapped(Vector3.ONE * 0.1)])
				if p.state in ["walk", "cross", "toshop", "leave"] and last.has(id) and last[id][0].distance_to(p.global_position) < 0.15: last[id][1] += 0.5
				else: last[id] = [p.global_position, 0.0]
				if last[id][1] > 8.0 and not still.has(id):
					still[id] = true
					print("  STILL %s zone=%s state=%s at %s to %s" % [PLACES[i][0], p.zone, p.state, p.global_position.snapped(Vector3.ONE * 0.1), p.target.snapped(Vector3.ONE * 0.1)])
		nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		bad += jam.size() + wall.size() + still.size()
		print("PLACE %s people=%d walls=%d still=%d jams=%d longest_wait=%.0f nodes=%d orphans=%d" % [PLACES[i][0], seen.size(), wall.size(), still.size(), jam.size(), worst, nodes[-1], Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("RESULT soak seed=%d problems=%d" % [sd, bad])
	Game.shut_down(1 if bad else 0)

extends Node
## Where the draw calls come from: draws one place and hides one kind of thing at a time.
## godot --path game --resolution 640x360 res://tests/draws.tscn -- [preset=3] [places=0,3] [empty]
## empty: no cars and people, whose number is random. Use it to compare two versions.
var main: Node

func _ready() -> void:
	var preset := 3
	var places := [0, 3]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("preset="): preset = int(a.trim_prefix("preset="))
		if a.begins_with("places="): places = Array(a.trim_prefix("places=").split(",")).map(func(x: String) -> int: return int(x))
	var empty := "empty" in OS.get_cmdline_user_args()
	Game.testing = true
	main = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	while not main.ready_for_input: await get_tree().process_frame
	Settings.set_preset(preset)
	for q in [["gi", 0], ["volumetric", 0], ["ao", 0], ["reflections", 0], ["aa", 0], ["scale", 0.4]]: Settings.v[q[0]] = q[1]
	Settings.changed.emit()
	await main.enter_game({})
	Game.clock_rate = 0.0
	Game.lock_weather = true
	var W: World = Game.world
	if empty:
		W.traffic.max_override = 0
		W.peds.max_override = 0
		W.traffic.clear()
		W.peds.clear()
	for i in places:
		var p: Array = preload("res://src/platform/benchmark.gd").PLACES[i]
		Game.clock = p[3]
		Game.set_weather(p[4], true)
		main.player.teleport(p[1], p[2])
		W.stream_all_near(p[1])
		for q in 12: await get_tree().process_frame
		get_tree().paused = true
		var all := await _count()
		print("DRAWS %s: seen %d, shadow %d, triangles %dk + %dk" % [p[0], all[0], all[2], all[1] / 1000, all[3] / 1000])
		var kinds := {"cars": W.traffic, "people": W.peds, "harbour": W.harbour, "rooms": W.interiors}
		var groups := {}
		for k in kinds: groups[k] = [kinds[k]]
		groups["props"] = W.chunks.filter(func(c) -> bool: return c.node != null).map(func(c) -> Node: return c.node)
		groups["blocks"] = []
		groups["signs"] = []
		groups["ground"] = []
		for n in W.get_children():
			if n is MeshInstance3D: groups.ground.append(n)
			elif n is Node3D and n.get_script() == null and n.get_child_count() > 0 and n.get_child(0) is MeshInstance3D:
				for s in n.get_children(): if s is MeshInstance3D: (groups.signs if s.mesh is TextMesh else groups.blocks).append(s)
		for k in groups:
			var shown: Array = groups[k].filter(func(n) -> bool: return is_instance_valid(n) and n.visible)
			for n in shown: n.visible = false
			var c := await _count()
			for n in shown: n.visible = true
			print("DRAWS   %-8s seen %5d  shadow %5d  triangles %6dk %6dk" % [k, all[0] - c[0], all[2] - c[2], (all[1] - c[1]) / 1000, (all[3] - c[3]) / 1000])
		get_tree().paused = false
	Game.shut_down()

func _count() -> Array:
	for q in 3: await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	var o := []
	for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		o.append(RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		o.append(RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	return o

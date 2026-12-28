extends Node
## Built-in performance report: `ProjectVICE -- --benchmark [secs=8] [places=0,3] [preset=0 to 5] [set=mirror:1,film:0] [shots=<folder for pictures>]`.
## Visits fixed places, measures real frame times and writes user://benchmark.json.
const PLACES := [
	["Ocean Parade", Vector3(3, 0.2, 24), 1.571, 17.2, "Clear"],
	["Halcyon Beach", Vector3(40, 0.4, 130), -1.7, 18.9, "Clear"],
	["Flamingo Avenue, night", Vector3(-107, 0.2, 40), 2.9, 21.5, "Clear"],
	["Downtown", Vector3(-201, 0.2, -60), 2.6, 16.0, "Clear"],
	["Port Halcyon", Vector3(8, 0.2, 425), 3.6, 17.0, "Clear"],
	["Lantern Bridge", Vector3(118, 11.0, -92.4), -1.75, 18.9, "Clear"],
	["Lantern Key", Vector3(474, 0.3, -86), -0.55, 16.0, "Clear"],
	["Ocean Parade, storm", Vector3(-1, 0.2, 60), 2.9, 16.0, "Tropical storm"],
]

## Shader programs that were finished only when something was about to be drawn. Each one can make a frame late.
func _pipelines() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)

func _ready() -> void:
	var secs := 8.0
	var shots := ""
	var level := -1
	var single := PackedStringArray()
	var chosen := range(PLACES.size())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("preset="): level = clampi(int(a.get_slice("=", 1)), 0, 5)
		if a.begins_with("set="): single = a.trim_prefix("set=").split(",", false)
		if a.begins_with("places="): chosen = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return clampi(int(x), 0, PLACES.size() - 1))
		if a.begins_with("secs="): secs = maxf(1.0, float(a.get_slice("=", 1)))
		if a.begins_with("shots=") and DisplayServer.get_name() != "headless": shots = a.trim_prefix("shots=")
	var main: Node = Game.main
	while not main.ready_for_input: await get_tree().process_frame
	var ready_ms := Time.get_ticks_msec()
	Game.testing = true          # never touches the player's saves
	if level >= 0:               # for this run only, the player's own choice stays in the file
		for k in Settings.TABLE: Settings.v[k] = Settings.TABLE[k][level]
		Settings.v.preset = level
	for one in single:           # single options on top
		var key := one.get_slice(":", 0)
		if key in Settings.TABLE: Settings.v[key] = type_convert(float(one.get_slice(":", 1)), typeof(Settings.DEFAULTS[key]))
	if level >= 0 or not single.is_empty(): Settings.changed.emit()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await main.enter_game({})
	Game.clock_rate = 0.0
	Game.lock_weather = true
	var size := get_viewport().get_visible_rect().size
	var out := {"version": ProjectSettings.get_setting("application/config/version", "0.1.0"), "os": OS.get_name(), "cpu": OS.get_processor_name(),
		"threads": OS.get_processor_count(), "gpu": Settings.gpu, "renderer": Settings.renderer, "preset": Settings.PRESETS[clampi(int(Settings.v.preset), 0, 6)],
		"resolution": "%dx%d" % [size.x, size.y], "render_scale": Settings.v.scale, "start_ms": ready_ms, "places": []}
	for which in chosen:
		var p: Array = PLACES[which]
		Game.clock = p[3]
		Game.set_weather(p[4], true)
		main.player.teleport(p[1], p[2])
		Game.world.stream_all_near(p[1])
		var warm := Time.get_ticks_msec()
		var skip := 0
		var hitch := 0.0             # longest frame right after arriving: shaders, textures, streaming
		var built := _pipelines()
		var before := Time.get_ticks_usec()
		while skip < 5 or (Time.get_ticks_msec() - warm < 1500 and skip < 240):   # let shaders and lighting settle
			await get_tree().process_frame
			skip += 1
			hitch = maxf(hitch, (Time.get_ticks_usec() - before) / 1000.0)
			before = Time.get_ticks_usec()
		var ms := PackedFloat32Array()
		var t0 := Time.get_ticks_usec()
		var last := t0
		while Time.get_ticks_usec() - t0 < secs * 1e6 or ms.size() < 5:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			ms.append((now - last) / 1000.0)
			last = now
		var total := 0.0
		for x in ms: total += x
		ms.sort()
		var worst := maxi(1, ms.size() / 100)
		var tail := 0.0
		for i in worst: tail += ms[ms.size() - 1 - i]
		var row := {"place": p[0], "frames": ms.size(), "avg_ms": snappedf(total / ms.size(), 0.01), "avg_fps": snappedf(1000.0 * ms.size() / total, 0.01), "low_1pct_fps": snappedf(1000.0 * worst / tail, 0.01), "worst_ms": snappedf(ms[ms.size() - 1], 0.01), "arrival_ms": snappedf(hitch, 0.01), "pipelines_while_drawing": _pipelines() - built,
			"traffic": Game.world.traffic.cars.size(), "people": Game.world.peds.list.size(), "memory_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576) if OS.is_debug_build() else -1,     # not counted in release builds
			
			"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"video_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
		out.places.append(row)
		print("BENCH ", JSON.stringify(row))
		if shots != "":
			await RenderingServer.frame_post_draw
			var err := get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [shots, p[0].to_snake_case().replace(",", "").replace(" ", "_")], 0.9)
			if err != OK: print("BENCH picture not saved: ", error_string(err))
	var f := FileAccess.open("user://benchmark.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(out, "\t"))
	print("BENCH report: ", ProjectSettings.globalize_path("user://benchmark.json"))
	Game.shut_down()

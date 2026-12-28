extends Node
## Looks at the finished picture on a machine with a screen: large areas of pure black or white mean broken numbers in a shader.
## Found on real Windows with Direct3D 12, where parts of the evening were black or white. "why" repeats it without one effect at a time.
## godot --path game --resolution 640x360 res://tests/picture.tscn -- [why] [out=<folder>]
const TIMES := [16.0, 18.9, 21.5, 17.2, 18.9, 21.5, 20.0, 4.0, 7.0]
var out := ""
var main: Node

func _ready() -> void:
	print("PICTURE %s, %s, shared counters: %s" % [Settings.gpu, Settings.renderer, Settings.atomics])
	var why := false
	for a in OS.get_cmdline_user_args():
		if a == "why": why = true
		if a.begins_with("out="): out = a.get_slice("=", 1)
	Game.testing = true
	Settings.set_preset(0 if why else 3)
	Settings.v.scale = 0.67
	main = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	while not main.ready_for_input: await get_tree().process_frame
	await main.enter_game({})
	Game.clock_rate = 0.0
	Game.lock_weather = true
	Game.set_weather("Clear", true)
	Game.world.traffic.max_override = 0
	Game.world.peds.max_override = 0
	var bad := 0
	var shown := await _black(17.2, "warm up")
	for t in TIMES:
		shown = await _black(t, "clock %.1f" % t)
		if shown > 0.04: bad += 1
	if why:
		var e: Environment = Game.world.env
		var mat: ShaderMaterial = Game.world.sky_mat
		var code := mat.shader.code
		var use := func(c: String) -> void:
			var sh := Shader.new()
			sh.code = c
			mat.shader = sh
		code = code.replace("COLOR = clamp(COLOR, vec3(0.0), vec3(24.0));", "")      # the shader without its cure
		use.call(code)
		var safe := code.replace("clamp(d.y, 0.0, 1.0);", "clamp(d.y, 0.0, 0.999);").replace("clamp(az, 0.0, 1.0)", "clamp(az, 0.001, 1.0)")
		var capped := code.replace("smoothstep(0.05, 0.75, d.y) * 0.65));", "smoothstep(0.05, 0.75, d.y) * 0.65));\n	COLOR = clamp(COLOR, vec3(0.0), vec3(24.0));")
		print("PICTURE patches apply: ", safe != code, " ", capped != code)
		await _round("without the cure")
		e.fog_aerial_perspective = 0.0
		await _round("no aerial")
		e.fog_aerial_perspective = 0.55
		e.sky.process_mode = Sky.PROCESS_MODE_QUALITY
		await _round("sky in one go")
		e.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		use.call(safe)
		await _round("safe powers")
		use.call(capped)
		await _round("capped colour")
		use.call(code.replace("d.y > 0.005 && cloud_quality > 0.0", "false"))
		await _round("no clouds")
		use.call("shader_type sky;\nvoid sky() { COLOR = mix(vec3(0.6, 0.4, 0.3), vec3(0.1, 0.2, 0.4), clamp(EYEDIR.y, 0.0, 1.0)); }")
		await _round("plain sky")
		Game.world.sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		use.call(code)
		await _round("sun not in the sky")
		Game.world.sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
		await _round("without the cure again")
	print("RESULT picture dark=%d" % bad)
	Game.shut_down(1 if bad else 0)

func _round(what: String) -> void:
	for t in [18.9, 21.5, 17.2, 20.0]: await _black(t, "%s %.1f" % [what, t])

## Share of pixels that are exactly black or burnt out in the middle of the picture, away from the HUD.
func _black(t: float, what: String) -> float:
	Game.clock = t
	main.player.teleport(Vector3(3, 0.2, 24), 1.571)
	for q in 9: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var n := 0
	var all := 0
	for y in range(img.get_height() / 5, img.get_height(), 3):
		for x in range(int(img.get_width() * 0.27), int(img.get_width() * 0.8), 3):
			all += 1
			var c := img.get_pixel(x, y)
			if c.r + c.g + c.b < 0.006 or c.r + c.g + c.b > 2.994: n += 1
	print("PICTURE %-40s %5.1f %% broken" % [what, 100.0 * n / all])
	if out != "": img.save_jpg(out.path_join(what.replace(" ", "_").replace(".", "_") + ".jpg"), 0.85)
	return float(n) / all

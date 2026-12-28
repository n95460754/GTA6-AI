extends Node
## Looks at the finished picture on a machine with a screen: large areas of pure black mean broken numbers in a shader.
## Found on real Windows with Direct3D 12, where the evening was black. "why" repeats it without one effect at a time.
## godot --path game --resolution 640x360 res://tests/picture.tscn -- [why] [out=<folder>]
const TIMES := [16.0, 17.2, 18.9, 21.5, 4.0, 7.0]
var out := ""
var main: Node

func _ready() -> void:
	var why := false
	for a in OS.get_cmdline_user_args():
		if a == "why": why = true
		if a.begins_with("out="): out = a.get_slice("=", 1)
	Game.testing = true
	Settings.set_preset(3)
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
		if shown > 0.12: bad += 1
	if why:
		var e: Environment = Game.world.env
		var sky: ShaderMaterial = Game.world.sky_mat
		for n in ["volumetric_fog_enabled", "fog_enabled", "ssr_enabled", "ssao_enabled", "ssil_enabled", "glow_enabled"]:
			var was: bool = e.get(n)
			e.set(n, false)
			await _black(17.2, "without " + n)
			e.set(n, was)
		var aerial := e.fog_aerial_perspective
		e.fog_aerial_perspective = 0.0
		await _black(17.2, "without aerial")
		e.fog_aerial_perspective = aerial
		var src := e.ambient_light_source
		var ref := e.reflected_light_source
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		await _black(17.2, "without sky ambient")
		e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		await _black(17.2, "without sky ambient and reflection")
		e.ambient_light_source = src
		e.reflected_light_source = ref
		Game.world.sun.visible = false
		await _black(17.2, "without the sun")
		Game.world.sun.visible = true
		var code := sky.shader.code
		var sh := Shader.new()
		sh.code = code.replace("* 0.5 + 0.5;\n	float mu", "* 0.499 + 0.501;\n	float mu").replace("max(d.y, 0.0);", "clamp(d.y, 0.0, 0.999);")
		var old := sky.shader
		sky.shader = sh
		await _black(17.2, "sky with safe powers")
		sky.shader = old
		await _black(17.2, "as shipped again")
	print("RESULT picture dark=%d" % bad)
	Game.shut_down(1 if bad else 0)

## Share of pixels that are exactly black in the middle of the picture, away from the HUD.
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
			if c.r + c.g + c.b < 0.006: n += 1
	print("PICTURE %-40s %5.1f %% black" % [what, 100.0 * n / all])
	if out != "": img.save_jpg(out.path_join(what.replace(" ", "_").replace(".", "_") + ".jpg"), 0.85)
	return float(n) / all

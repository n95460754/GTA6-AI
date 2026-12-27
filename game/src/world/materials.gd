class_name Mats
extends RefCounted
## Builds and caches every world material.
const T := "res://assets/textures/"
static var noise: Texture2D
static var m := {}
static var props := {}

static func tex(n: String) -> Texture2D: return load(T + n + ".jpg")

static func surf(t: String, tile: float, grime := 0.0, flat := 0.0, metal := 0.0) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/surface.gdshader")
	for k in [["diff", "_diff"], ["nor", "_nor"], ["arm", "_arm"]]: s.set_shader_parameter(k[0], tex(t + k[1]))
	s.set_shader_parameter("noise_tex", noise)
	s.set_shader_parameter("tile", tile)
	s.set_shader_parameter("grime", grime)
	s.set_shader_parameter("flatten", flat)
	s.set_shader_parameter("metal", metal)
	return s

static func std(col: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = col
	s.roughness = rough
	s.metallic = metal
	return s

static func shaded(sh: String, p := {}) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/%s.gdshader" % sh)
	for k in p: s.set_shader_parameter(k, p[k])
	return s

static func setup() -> void:
	if not m.is_empty(): return
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	var img := fn.get_seamless_image(512, 512)
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	noise = ImageTexture.create_from_image(img)
	m.road = shaded("road", {"diff": tex("asphalt_02_diff"), "nor": tex("asphalt_02_nor"), "arm": tex("asphalt_02_arm"), "noise_tex": noise})
	m.ribbon = shaded("road", {"diff": tex("asphalt_02_diff"), "nor": tex("asphalt_02_nor"), "arm": tex("asphalt_02_arm"), "noise_tex": noise, "ribbon": true})
	m.sand = shaded("sand", {"diff": tex("coast_sand_01_diff"), "nor": tex("coast_sand_01_nor"), "arm": tex("coast_sand_01_arm"), "noise_tex": noise, "sea": City.SEA})
	m.water = shaded("water", {"noise_tex": noise, "shore_x": City.SHORE, "sea": City.SEA})
	m.pool = shaded("pool", {"noise_tex": noise})
	m.stucco = surf("white_stucco", 0.45, 1.0, 1.0)
	m.brick = surf("brick_wall_006", 0.42, 0.8)
	m.pavement = surf("concrete_pavement_02", 0.40)
	m.promenade = surf("pavement_02", 0.52)
	m.curb = surf("concrete_floor_worn_001", 0.5, 0.0, 0.8)
	m.concrete = surf("concrete_floor_worn_001", 0.25)
	m.slab = surf("concrete_floor_worn_001", 0.25)       # sun-bleached harbour concrete
	m.slab.set_shader_parameter("lift", 2.7)
	m.crate = surf("wood_planks_grey", 0.8, 0.0, 0.7)
	m.crate.set_shader_parameter("lift", 3.0)
	m.asphalt = surf("asphalt_04", 0.25)
	m.tiles = surf("large_grey_tiles", 0.33)
	m.grass = surf("leafy_grass", 0.38)
	m.soil = surf("aerial_grass_rock", 0.5)
	m.roof = surf("roof_09", 0.22)
	m.clay = surf("roof_09", 0.35, 0.0, 0.9)
	m.wood = surf("wood_planks_grey", 0.8, 0.0, 0.85)
	m.deck = surf("wood_planks_grey", 0.42)
	for v in [["in_wood", "wood_planks_grey", 0.55, 0.8], ["in_wall", "white_stucco", 0.45, 1.0]]:      # indoors
		m[v[0]] = surf(v[1], v[2], 0.0, v[3])
		m[v[0]].set_shader_parameter("dry", 1.0)
		m[v[0]].set_shader_parameter("lift", 1.25 if v[0] == "in_wall" else 2.6)
	m.in_steel = std(Color.WHITE, 0.32, 0.35)
	m.in_tiles = std(Color.WHITE, 0.28)
	var ti := Image.create(256, 256, false, Image.FORMAT_RGB8)      # four polished tiles with thin joints
	for y in 256:
		for x in 256:
			var joint := x % 128 < 2 or y % 128 < 2
			var tone := 0.80 + 0.025 * ((x / 128 * 2 + y / 128 * 3) % 4) + 0.05 * fn.get_noise_2d(x * 0.8, y * 2.0)
			ti.set_pixel(x, y, Color(tone, tone * 0.985, tone * 0.955) if not joint else Color(0.52, 0.50, 0.47))
	ti.generate_mipmaps()
	m.in_tiles.albedo_texture = ImageTexture.create_from_image(ti)
	m.in_tiles.uv1_scale = Vector3.ONE * 0.6
	for v in ["in_steel", "in_tiles"]:
		m[v].vertex_color_use_as_albedo = true
		m[v].vertex_color_is_srgb = false
	m.window = shaded("window", {"room": Vector3(3.4, 3.2, 4.4)})
	m.shop = shaded("window", {"room": Vector3(6.0, 3.6, 7.0), "shop": 1.0, "glass_rough": 0.03})
	m.corrugated = _corrugated()
	m.neon = shaded("neon")
	m.lamp = shaded("neon", {"base": 0.02, "power": 9.0})
	for v in [["metal_dark", 0.45, 0.25], ["chrome", 0.16, 1.0], ["fabric", 0.9, 0.0], ["paint", 0.7, 0.0]]:
		var s := std(Color.WHITE, v[1], v[2])
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = false
		if v[0] == "fabric":
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.backlight_enabled = true
			s.backlight = Color(0.35, 0.35, 0.35)
		m[v[0]] = s
	var g := std(Color(0.55, 0.72, 0.74, 0.22), 0.04)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.glass_rail = g
	var scale := {"a": 0.0286, "b": 0.03, "c": 0.0357, "d": 0.05, "e": 0.05, "f": 0.05, "g": 0.025, "h": 0.0278, "i": 0.025, "j": 0.025}
	for f in scale:
		m["fac_" + f] = shaded("facade", {"diff": tex("fac_%s_diff" % f), "nor": tex("fac_%s_nor" % f), "orm": tex("fac_%s_orm" % f), "emi": tex("fac_%s_emi" % f), "tile": scale[f]})
	m.leaf = shaded("foliage", {"tint": Color(0.33, 0.47, 0.17)})
	m.leaf_dry = shaded("foliage", {"tint": Color(0.58, 0.48, 0.30)})
	m.bark = surf("palm_tree_bark", 1.0)

## Ribbed sheet steel with streaks of grime, tinted per vertex.
static func _corrugated() -> StandardMaterial3D:
	var n := Image.create(1024, 4, false, Image.FORMAT_RGB8)
	for x in 1024:
		var sl := clampf(sin(x / 64.0 * TAU) * 1.7, -1.0, 1.0) * 0.62
		var v := Vector3(sl, 0, 1).normalized() * 0.5 + Vector3.ONE * 0.5
		for y in 4: n.set_pixel(x, y, Color(v.x, v.y, v.z))
	n.generate_mipmaps()
	var s := std(Color.WHITE, 0.62, 0.15)
	s.vertex_color_use_as_albedo = true
	s.normal_enabled = true
	s.normal_texture = ImageTexture.create_from_image(n)
	s.uv1_scale = Vector3(1.0 / 4.48, 1.0 / 4.48, 1.0)
	s.detail_enabled = true
	s.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	s.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	var g := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var src := noise.get_image()
	if src.is_compressed(): src.decompress()
	for y in 256:
		for x in 256:
			var a := src.get_pixel(x * 2, (y / 6) * 2).r * 0.6 + src.get_pixel((x * 2 + 131) % 512, y * 2).r * 0.4
			var k := lerpf(0.88, 1.0, smoothstep(0.30, 0.62, a))
			g.set_pixel(x, y, Color(k, k * 0.98, k * 0.95))
	g.generate_mipmaps()
	s.detail_normal = s.normal_texture    # otherwise the detail layer flattens the ribs
	s.detail_albedo = ImageTexture.create_from_image(g)
	return s

## Returns the single optimised mesh of a prop GLB with game materials applied.
static func prop(n: String) -> Mesh:
	if props.has(n): return props[n]
	var mesh: Mesh
	if n == "lamp":
		var k := MeshKit.new()
		var d := Color(0.13, 0.15, 0.16)
		k.box("metal_dark", Vector3(0, 0.35, 0), Vector3(0.26, 0.7, 0.26), d)
		k.box("metal_dark", Vector3(0, 3.5, 0), Vector3(0.13, 7.0, 0.13), d)
		k.box("metal_dark", Vector3(0.95, 6.92, 0), Vector3(1.9, 0.09, 0.09), d)
		k.box("metal_dark", Vector3(1.9, 6.90, 0), Vector3(0.85, 0.10, 0.30), d)
		k.box("lamp", Vector3(1.9, 6.83, 0), Vector3(0.70, 0.05, 0.22), Color(1.0, 0.80, 0.52), true)
		mesh = k.build(m)
	else:
		var file: String = {"bench": "painted_wooden_bench", "lamp_small": "street_lamp_01"}.get(n, n)
		var sc: Node = load("res://assets/props/%s.glb" % file).instantiate()
		var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
		mesh = mi.mesh.duplicate()
		for i in mesh.get_surface_count():
			var o := mesh.surface_get_material(i) as BaseMaterial3D
			var nm := o.resource_name if o else ""
			if m.has(nm) and nm in ["leaf", "leaf_dry", "bark"]: mesh.surface_set_material(i, m[nm])
			elif o and (n.begins_with("shrub") or n.begins_with("fern")):
				mesh.surface_set_material(i, shaded("foliage", {"textured": true, "diff": o.albedo_texture, "sway": 0.35}))
			elif o and o.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and o.albedo_texture:
				o = o.duplicate()
				o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				o.alpha_scissor_threshold = 0.45
				mesh.surface_set_material(i, o)
		sc.free()
	props[n] = mesh
	return mesh

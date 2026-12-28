class_name Looks
extends Node3D
## The film layer over the city: small things on the streets, light from signs, visible beams, the mirror in the road
## and the picture's grading. Every part follows its own option and costs nothing when that is off.
const ROAD_LAYER := 1 << 10           ## the streets, which the mirror must not see
const SIGN_LIGHTS := 8
var world: Node3D
var signs: Array = []                 ## [position in front of the sign, colour]
var litter := Node3D.new()
var mirror: SubViewport               ## exists only while the option is on
var eye: Camera3D
var film := CanvasLayer.new()
var strength := 0.0                   ## how much of a mirror the road is right now
var _glow: Array[OmniLight3D] = []
var _t := 0.0
var _env := Environment.new()
var _grade: ImageTexture
static var _beam_mat := {}

# ---------------------------------------------------------------- beams

static func beam_material(kind: String) -> ShaderMaterial:
	if not _beam_mat.has(kind):
		var m := Mats.shaded("beam", {"noise_tex": Mats.noise})
		if kind == "car":
			for p in [["tint", Color(1.0, 0.94, 0.84)], ["power", 0.075], ["by_day", true], ["fall", 2.0]]: m.set_shader_parameter(p[0], p[1])
		elif kind == "tower":
			for p in [["tint", Color(1.0, 0.92, 0.76)], ["power", 0.16], ["by_day", true], ["fall", 1.2]]: m.set_shader_parameter(p[0], p[1])
		_beam_mat[kind] = m
	return _beam_mat[kind]

static func cone(top: float, bottom: float, length: float, mat: Material) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = length
	c.radial_segments = 20
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	c.material = mat
	return c

## The visible beam of a spotlight. It is a child of the lamp, so it goes on and off with it.
static func on_spot(l: SpotLight3D, length: float, bottom: float, kind := "car") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Beam"
	mi.mesh = cone(0.07 if kind == "car" else 0.5, bottom, length, beam_material(kind))
	mi.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -length / 2))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visible = Settings.v.beams > 0
	mi.add_to_group("light_beam")
	l.add_child(mi)
	return mi

func _lamp_beams() -> void:
	var at := PackedVector3Array()
	for p: Vector3 in world.lamps: if p.y > 5.5 and p.y < 7.5: at.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone(0.16, 2.5, 6.4, beam_material("lamp"))
	mm.instance_count = at.size()
	for q in at.size(): mm.set_instance_transform(q, Transform3D(Basis.IDENTITY, at[q] - Vector3.UP * 3.1))
	var mi := MultiMeshInstance3D.new()
	mi.name = "LampBeams"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.add_to_group("light_beam")
	add_child(mi)

# ---------------------------------------------------------------- copies: leaves, weeds and gravel along every kerb

static func _scrap(kind: int) -> ArrayMesh:
	var R := RandomNumberGenerator.new()
	R.seed = 40 + kind
	var k := MeshKit.new()
	if kind == 0:                                    # fallen leaves
		for q in 7:
			var at := Vector3(R.randf_range(-0.45, 0.45), 0.012 + q * 0.001, R.randf_range(-0.45, 0.45))
			var a := Vector3(R.randf_range(0.05, 0.10), 0, 0).rotated(Vector3.UP, R.randf() * TAU)
			var b := a.rotated(Vector3.UP, PI / 2) * 0.45 + Vector3.UP * 0.012
			k.quad("fabric", at - a, at - b * Vector3(1, -1, 1), at + a, at + b, Vector2.ZERO, Vector2.ONE, Color(0.24, 0.15, 0.05).lerp(Color(0.16, 0.19, 0.06), R.randf()))
	elif kind == 1:                                  # weeds in the joints
		for q in 9:
			var at := Vector3(R.randf_range(-0.05, 0.05), 0, R.randf_range(-0.05, 0.05))
			var side := Vector3(0.008, 0, 0).rotated(Vector3.UP, R.randf() * TAU)
			var tip := at + Vector3(R.randf_range(-0.10, 0.10), R.randf_range(0.08, 0.20), R.randf_range(-0.10, 0.10))
			k.quad("fabric", at - side, at + side, tip + side * 0.2, tip - side * 0.2, Vector2.ZERO, Vector2.ONE, Color(0.12, 0.20, 0.05).lerp(Color(0.26, 0.28, 0.10), R.randf()))
	else:                                            # gravel
		for q in 6:
			var s := R.randf_range(0.012, 0.035)
			k.box("concrete", Vector3(R.randf_range(-0.3, 0.3), s * 0.3, R.randf_range(-0.3, 0.3)), Vector3(s, s * 0.7, s * 1.2), Color(0.8, 0.78, 0.74) * R.randf_range(0.6, 1.0), false, Basis(Vector3.UP, R.randf() * TAU))
	return k.build(Mats.m)

func _scatter() -> void:
	add_child(litter)
	var meshes := [_scrap(0), _scrap(1), _scrap(2)]
	var R := RandomNumberGenerator.new()
	R.seed = 8080
	for i in 5:
		for j in City.NJ:
			for d in [Vector3(0, 0, 1), Vector3(-1, 0, 0)]:
				var from := City.node_pos(i, j)
				var to: Vector3 = from + d * 100.0
				if to.x < -415.0 or to.z > City.ZN - 2.0: continue
				if i == 0 and j >= City.NJ - 1: continue
				for kind in 3:
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.mesh = meshes[kind]
					mm.instance_count = [44, 40, 26][kind]
					var mid: Vector3 = (from + to) / 2
					for q in mm.instance_count:
						var side := -1.0 if q % 2 else 1.0
						var off: float = [R.randf_range(6.2, 6.85), 7.32, R.randf_range(6.3, 6.9)][kind]       # gutter, joint behind the kerb stone, gutter
						var up := 0.15 if kind == 1 else 0.004
						var p: Vector3 = d * R.randf_range(-36.0, 36.0) + d.cross(Vector3.UP) * off * side + Vector3.UP * up
						mm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, R.randf() * TAU).scaled(Vector3.ONE * R.randf_range(0.7, 1.5)), p))
					var mi := MultiMeshInstance3D.new()
					mi.multimesh = mm
					mi.position = mid
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
					mi.visibility_range_end = 85.0
					litter.add_child(mi)

## Copies of small things that the whole city is made of, for the test and the benchmark.
func copies() -> int:
	var n := 0
	for mi: MultiMeshInstance3D in litter.get_children(): n += mi.multimesh.instance_count
	for c in world.chunks: n += c.props.size()
	return n

# ---------------------------------------------------------------- building and options

func setup(w: Node3D) -> void:
	world = w
	process_priority = 50                 # after the camera has moved
	_scatter()
	_lamp_beams()
	on_spot(world.beam, 130.0, 15.0, "tower")
	for q in SIGN_LIGHTS:
		var l := OmniLight3D.new()
		l.omni_range = 9.0
		l.omni_attenuation = 1.3
		l.light_specular = 0.8
		l.visible = false
		add_child(l)
		_glow.append(l)
	film.layer = 0
	add_child(film)
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/film.gdshader")
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.add_child(r)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	# cool shadows, warm lights
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(0.010, 0.022, 0.036), Color(0.240, 0.258, 0.272), Color(0.622, 0.600, 0.572), Color(1.0, 0.985, 0.945)])
	# as numbers, not as a picture: the engine would take the curve for sRGB colours and turn every shadow black
	var curve := Image.create(256, 1, false, Image.FORMAT_RGBAF)
	for q in 256: curve.set_pixel(q, 0, g.sample(q / 255.0))
	_grade = ImageTexture.create_from_image(curve)

func apply(s: Dictionary) -> void:
	litter.visible = s.view >= 0.6
	for n in get_tree().get_nodes_in_group("light_beam"): n.visible = s.beams > 0
	film.visible = s.film > 0
	world.env.adjustment_color_correction = _grade if s.film > 0 else null
	var want: bool = s.mirror > 0 and not Settings.is_mobile
	if want and mirror == null: _open_mirror()
	elif not want and mirror:
		mirror.queue_free()
		mirror = null
		strength = 0.0
		Mats.m.road.set_shader_parameter("mirror_on", 0.0)

func _open_mirror() -> void:
	mirror = SubViewport.new()
	mirror.name = "Mirror"
	mirror.use_hdr_2d = true
	mirror.positional_shadow_atlas_size = 0
	mirror.mesh_lod_threshold = 4.0
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mirror)
	eye = Camera3D.new()
	eye.cull_mask = 0xFFFFF & ~ROAD_LAYER
	eye.far = 420.0
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mirror.add_child(eye)
	eye.environment = _env
	eye.make_current()
	Mats.m.road.set_shader_parameter("mirror", mirror.get_texture())

## The same view from below the street. A camera cannot be mirrored, so its picture is turned over left to right in the shader.
static func reflect(t: Transform3D) -> Transform3D:
	var f := Vector3(1, -1, 1)
	return Transform3D(Basis(-t.basis.x * f, t.basis.y * f, t.basis.z * f), t.origin * f)

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or world == null: return
	var c := cam.global_position
	var night := Game.night_amount()
	var haze: float = clampf(Game.wx[2] * 45.0 + Game.wx[1] * 0.25, 0.0, 1.0)
	for k in _beam_mat: _beam_mat[k].set_shader_parameter("haze", haze)
	_t -= dt
	if _t < 0.0:
		_t = 0.4
		_place_glow(c - cam.global_basis.z * 9.0, night)
	if mirror == null: return
	# rain makes the mirror; after dark the streets have been washed and shine a little even without
	strength = maxf(Game.wet, 0.55 * night)
	var on: bool = strength > 0.03 and c.y > 0.1 and c.y < 30.0 and c.x < 60.0 and c.x > -430.0 and world.interiors.at(c).is_empty()
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	Mats.m.road.set_shader_parameter("mirror_on", strength if on else 0.0)
	if not on: return
	var size := Vector2i(get_viewport().get_visible_rect().size * 0.5).max(Vector2i(64, 64))
	if mirror.size != size: mirror.size = size
	eye.fov = cam.fov
	eye.keep_aspect = cam.keep_aspect
	eye.near = cam.near
	eye.global_transform = reflect(cam.get_camera_transform())
	var e: Environment = world.env
	for p in ["background_mode", "sky", "ambient_light_source", "ambient_light_color", "ambient_light_energy", "ambient_light_sky_contribution", "reflected_light_source", "background_energy_multiplier",
		"fog_enabled", "fog_mode", "fog_light_color", "fog_light_energy", "fog_density", "fog_aerial_perspective", "fog_sky_affect"]: _env.set(p, e.get(p))

func _place_glow(at: Vector3, night: float) -> void:
	var count := 0 if night < 0.05 or Settings.v.density < 0.5 else (4 if Settings.v.density < 0.75 else SIGN_LIGHTS)
	var near: Array = []
	if count > 0:
		for s in signs:
			var d: float = s[0].distance_squared_to(at)
			if d < 2500.0: near.append([d, s])
		near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q in SIGN_LIGHTS:
		var l := _glow[q]
		l.visible = q < count and q < near.size()
		if l.visible:
			l.global_position = near[q][1][0]
			l.light_color = near[q][1][1]
			l.light_energy = 1.7 * night * (1.0 - smoothstep(1400.0, 2500.0, near[q][0]))

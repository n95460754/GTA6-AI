class_name World
extends Node3D
## Vice Coast: assembles geometry, sky, water, weather, streaming and points of interest.
signal progress(p: float, what: String)

const PROP_RANGE := {"palm_a": 620.0, "palm_b": 620.0, "palm_c": 460.0, "palm_fan": 620.0, "lamp": 330.0, "lamp_small": 200.0, "boat": 500.0, "covered_car": 180.0}
const ROOM_RANGE := 170.0        ## furniture and inner walls, measured to the middle of a block
const POSTCARDS := [Vector3(126, 1.3, 153), Vector3(48, 0.9, -170), Vector3(-148, 1.2, 250), Vector3(-290, 1.2, -328), Vector3(-398, 1.2, 388), Vector3(55, 0.6, 385), Vector3(-137, 1.2, -135),
	Vector3(-290, 1.2, 72), Vector3(-360, 1.2, 60), Vector3(-56, 1.2, -225), Vector3(6, 1.2, -395), Vector3(-200, 1.2, 210),
	Vector3(39.5, 1.2, 603), Vector3(-51, 1.2, 480), Vector3(-260, 1.2, 420), Vector3(-262, 1.2, 588),
	Vector3(225, 11.3, -92.2), Vector3(376, 1.2, -44), Vector3(676, 1.3, -92)]      # append only: saves store the index
var env := Environment.new()
var we := WorldEnvironment.new()
var sun := DirectionalLight3D.new()
var sky_mat: ShaderMaterial
var chunks: Array = []        ## {pos, props, node, live}
var lamps: PackedVector3Array = []
var lights: Array[OmniLight3D] = []
var ocean: MeshInstance3D
var rain: GPUParticles3D
var sig_mats := {}
var interact: Array = []      ## {pos, r, label, fn, when}
var cards := {}
var traffic: Node3D
var peds: Node3D
var harbour: Node3D
var missions: Node
var time := 0.0
var _flash := 0.0
var _thunder := 8.0
var _lamp_t := 0.0
var _sun_dir := Vector3.UP
var focus: Node3D

func build() -> void:
	progress.emit(0.02, "Preparing materials")
	await get_tree().process_frame
	Mats.setup()
	_sky()
	progress.emit(0.10, "Raising the coastline")
	await get_tree().process_frame
	_terrain()
	_roads()
	_water()
	_rain()
	# Architecture is generated on one worker thread. Not on several: Godot 4.8 can crash when a script line
	# runs for the very first time on two threads at once (godotengine/godot issue 124010).
	var jobs: Array[Callable] = []
	for i in 4:
		for j in City.NJ - 1: jobs.append(City.block.bind(i, j))
	for q in 8: jobs.append(City.waterfront.bind(q))
	jobs.append(City.pier)
	for q in 2: jobs.append(Port.quay.bind(q))
	for q in 3: jobs.append(Key.bridge.bind(q))
	for q in Key.DOCKS.size(): jobs.append(Key.dock.bind(q))
	for q in 4: jobs.append(Key.island.bind(q))
	jobs.append(Port.ship)
	jobs.append(City.backdrop)
	var out: Array = []
	out.resize(jobs.size())
	var made := [0]
	var id := WorkerThreadPool.add_task(func() -> void:
		for q in jobs.size():
			out[q] = jobs[q].call()
			made[0] = q + 1, true, "city")
	while not WorkerThreadPool.is_task_completed(id):
		progress.emit(0.15 + 0.35 * made[0] / jobs.size(), "Building Vice Coast")
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	for q in out.size():
		var n := _commit(out[q], q < jobs.size() - 1)
		if q == jobs.size() - 2: ship = n
		progress.emit(0.5 + 0.35 * q / out.size(), "Placing districts")
		if q % 4 == 0: await get_tree().process_frame
	_signals()
	_poi()
	for q in 14:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.77, 0.50)
		l.omni_range = 19.0
		l.light_energy = 0.0
		l.omni_attenuation = 1.1
		l.light_specular = 0.6
		l.light_volumetric_fog_energy = 1.6
		add_child(l)
		l.top_level = true
		lights.append(l)
	progress.emit(0.88, "Waking up the city")
	await get_tree().process_frame
	traffic = preload("res://src/ai/traffic.gd").new()
	traffic.name = "Traffic"
	add_child(traffic)
	peds = preload("res://src/ai/peds.gd").new()
	peds.name = "Peds"
	add_child(peds)
	harbour = preload("res://src/ai/harbour.gd").new()
	harbour.name = "Harbour"
	add_child(harbour)
	cabs = Cabs.new()
	cabs.name = "Cabs"
	add_child(cabs)
	interiors = Interiors.new()
	interiors.name = "Interiors"
	add_child(interiors)
	interiors.setup(rooms)
	aftermath = Aftermath.new()
	aftermath.name = "Aftermath"
	add_child(aftermath)
	fishing = Fishing.new()
	fishing.name = "Fishing"
	add_child(fishing)
	fishing.setup()
	missions = Missions.new()
	missions.name = "Missions"
	add_child(missions)
	looks = Looks.new()
	looks.name = "Looks"
	add_child(looks)
	looks.signs = _sign_spots
	looks.setup(self)
	Settings.changed.connect(apply_quality)
	_view = Settings.v.view
	apply_quality()
	_update_sky(0.0)
	progress.emit(1.0, "Welcome to Vice Coast")
	await get_tree().process_frame

# ---------------------------------------------------------------- static parts

## A loose object with collision that its owner frees again (mission crates).
func piece(k: MeshKit) -> Node3D:
	var n := _commit(k, true)
	chunks = chunks.filter(func(c) -> bool: return c.root != n)
	return n

func _commit(k: MeshKit, collide: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = k.build(Mats.m, 1)
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	n.add_child(mi)
	if not k.s.is_empty():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(ShadowKit.caster(k.build_shadow()))
		var inside := k.build(Mats.m, 2)
		if inside.get_surface_count() > 0:       # nobody sees furniture from the next district
			var fi := MeshInstance3D.new()
			fi.mesh = inside
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fi.visibility_range_end = ROOM_RANGE
			n.add_child(fi)
	if collide and not (k.solids.is_empty() and k.faces.is_empty()):
		var b := StaticBody3D.new()
		if not k.faces.is_empty():
			var fs := CollisionShape3D.new()
			var cp := ConcavePolygonShape3D.new()
			cp.set_faces(k.faces)
			cp.backface_collision = true
			fs.shape = cp
			b.add_child(fs)
		var ov := PackedVector3Array()
		var oi := PackedInt32Array()
		for s in k.solids:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = s[1]
			cs.shape = bx
			cs.transform = s[0]
			b.add_child(cs)
			if s[1].y > 7.0 and s[1].x > 6.0 and s[1].z > 6.0:
				var h: Vector3 = s[1] * 0.5 - Vector3(0.6, 0.3, 0.6)
				var o := ov.size()
				for c in 8: ov.append(s[0] * Vector3(h.x if c & 1 else -h.x, h.y if c & 2 else -h.y, h.z if c & 4 else -h.z))
				for t in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]: oi.append(o + t)
		n.add_child(b)
		if ov.size() > 0:
			var oc := OccluderInstance3D.new()
			var ao := ArrayOccluder3D.new()
			ao.set_arrays(ov, oi)
			oc.occluder = ao
			n.add_child(oc)
	for s in k.signs:
		n.add_child(_sign(s))
		_sign_spots.append([s[1] * Vector3(0, -0.3, 1.4), s[3]])
	lamps.append_array(PackedVector3Array(k.lamps))
	doors.append_array(k.doors)
	rooms.append_array(k.rooms)
	if not k.props.is_empty():
		var c := Vector3.ZERO
		for p in k.props: c += p[1].origin
		chunks.append({"pos": c / k.props.size(), "props": k.props, "node": null, "root": n})
	return n

func _sign(s: Array) -> MeshInstance3D:
	var t := TextMesh.new()
	t.text = s[0]
	t.font = load("res://assets/fonts/Pacifico.ttf" if s[4] else "res://assets/fonts/Oswald_500.ttf")
	t.font_size = 32
	t.pixel_size = s[2] / 32.0
	t.depth = 0.07
	t.curve_step = 3.0
	var m := StandardMaterial3D.new()
	m.albedo_color = s[3]
	m.emission_enabled = true
	m.emission = s[3]
	m.emission_energy_multiplier = 1.2
	m.set_meta("neon", true)
	sign_mats.append(m)
	t.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.transform = s[1]
	mi.visibility_range_end = 260.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
var sign_mats: Array[StandardMaterial3D] = []
var _sign_spots: Array = []
var looks: Looks

## Creates or frees the MultiMeshes of a chunk (props are the memory-heavy part of a district).
func _stream(at: Vector3) -> void:
	var r: float = 330.0 * float(Settings.v.view)
	for c in chunks:
		var d := Vector2(c.pos.x - at.x, c.pos.z - at.z).length()
		if c.node == null and d < r:
			c.node = _make_props(c.props)
			c.root.add_child(c.node)
			return                       # at most one chunk per step keeps frames smooth
		elif c.node != null and d > r + 70.0:
			c.node.queue_free()
			c.node = null

func stream_all_near(at: Vector3) -> void:
	for q in chunks.size(): _stream(at)

func _make_props(list: Array) -> Node3D:
	var n := Node3D.new()
	var by := {}
	for p in list:
		if not by.has(p[0]): by[p[0]] = []
		by[p[0]].append(p[1])
	for k in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Mats.prop(k)
		mm.instance_count = by[k].size()
		for q in by[k].size(): mm.set_instance_transform(q, by[k][q])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = PROP_RANGE.get(k, 140.0) * float(Settings.v.view)
		if not PROP_RANGE.has(k): mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.add_child(mi)
		# items with several materials get one joined shadow; small ones cast none in the distance
		var small := not PROP_RANGE.has(k)
		var shade := ShadowKit.merged("prop_" + k, [[mm.mesh, Transform3D.IDENTITY]])
		if small or shade.get_surface_count() < mm.mesh.get_surface_count():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sm := MultiMesh.new()
			sm.transform_format = MultiMesh.TRANSFORM_3D
			sm.mesh = shade
			sm.instance_count = mm.instance_count
			for q in by[k].size(): sm.set_instance_transform(q, by[k][q])
			var si := MultiMeshInstance3D.new()
			si.multimesh = sm
			si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			si.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			si.visible = ShadowKit.wanted
			si.add_to_group("shadow_only")
			si.visibility_range_end = 95.0 * float(Settings.v.view) if small else mi.visibility_range_end
			n.add_child(si)
	return n

func _grid(xs: PackedFloat32Array, zs: PackedFloat32Array, h: Callable, mat: Material, collide := false) -> MeshInstance3D:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var T := PackedFloat32Array()
	var I := PackedInt32Array()
	for z in zs:
		for x in xs:
			V.append(Vector3(x, h.call(x, z), z))
			N.append(Vector3(h.call(x - 0.5, z) - h.call(x + 0.5, z), 1.0, h.call(x, z - 0.5) - h.call(x, z + 0.5)).normalized())
			U.append(Vector2(x, -z))
			C.append(Color.WHITE)
			T.append_array([1.0, 0.0, 0.0, 1.0])
	var w := xs.size()
	for j in zs.size() - 1:
		for i in w - 1:
			var a := j * w + i
			I.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_TANGENT] = T; arr[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	add_child(mi)
	if collide:
		var b := StaticBody3D.new()
		b.set_meta("sand", true)
		var cs := CollisionShape3D.new()
		cs.shape = am.create_trimesh_shape()
		b.add_child(cs)
		add_child(b)
	return mi

static func _steps(a: float, b: float, d: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	var n := maxi(1, roundi((b - a) / d))
	for q in n + 1: o.append(lerpf(a, b, float(q) / n))
	return o

func _terrain() -> void:
	var xs := _steps(8.6, 90, 2.2)
	xs.append_array(PackedFloat32Array([105, 125, 150, 190, 250, 330]))
	for q in 4: _grid(xs, _steps(-420 + q * 210, -210 + q * 210, 3.5), City.beach_h, Mats.m.sand, true)
	_grid(xs, _steps(-1500, -420, 24), City.beach_h, Mats.m.sand)
	_grid(xs, _steps(420, 630, 7), City.beach_h, Mats.m.sand, true)
	_grid(xs, _steps(630, 1500, 24), City.beach_h, Mats.m.sand)
	# Lantern Key and the sea floor around it
	for q in 2: for w in 2: _grid(_steps(330 + q * 230, 560 + q * 230, 3.6), _steps(-330 + w * 230, -100 + w * 230, 3.6), Key.shore_h, Mats.m.sand, true)
	var nz := FastNoiseLite.new()
	nz.frequency = 0.0022
	nz.fractal_octaves = 4
	var hill := func(x: float, z: float) -> float:
		var d := maxf(maxf(-417.0 - x, maxf(z - City.ZN, City.ZS - z)), 0.0)
		var inland := smoothstep(-480.0, -1300.0, x)
		return (-0.06 if d < 1.0 else 0.02) + smoothstep(10.0, 420.0, d) * (nz.get_noise_2d(x, z) * 0.5 + 0.5) * (6.0 + 95.0 * inland) * smoothstep(8.0, -60.0, x)
	var wx := PackedFloat32Array([-2600, -2200, -1900, -1650, -1450, -1300, -1180, -1080, -990, -910, -840, -780, -720, -660, -600, -550, -500, -460, -430, -417.5])
	_grid(wx, _steps(-1600, 1600, 50), hill, Mats.m.grass)
	for s in [-1, 1]:
		_grid(_steps(-417.5, 9, 35), _steps(City.ZN, 1600, 45) if s > 0 else _steps(-1600, -407.5, 45), hill, Mats.m.grass)
	# world limits: friendly concrete barriers and invisible walls
	var k := MeshKit.new()
	for q in City.ST: k.solid(Vector3(-419.5, 2, q), Vector3(1, 60, 100))
	k.solid(Vector3(-200, 2, City.ZN + 2.0), Vector3(440, 60, 1))
	k.solid(Vector3(-200, 2, -409.5), Vector3(440, 60, 1))
	k.solid(Vector3(450, 2, 612), Vector3(900, 60, 1))
	k.solid(Vector3(450, 2, -420), Vector3(900, 60, 1))
	k.solid(Vector3(SEA_END, 2, 96), Vector3(1, 60, 1040))
	k.solid(Vector3(615, -17.05, 96), Vector3(572, 2, 1040))       # deep sea floor
	for q in 75:
		k.box("concrete", Vector3(-418.2, 0.42, -400 + q * 13.6), Vector3(0.5, 0.84, 9.5), Color(0.9, 0.9, 0.88))
		if q < 32:
			for s in [-1, 1]: k.box("concrete", Vector3(-412 + q * 13.2, 0.42, City.ZN + 0.9 if s > 0 else City.ZS - 0.9), Vector3(9.5, 0.84, 0.5), Color(0.9, 0.9, 0.88))
	_commit(k, true)

func _roads() -> void:
	for i in 5: # split for culling
		var a := -417.5 + i * 82.9
		for j in 6: _grid(PackedFloat32Array([a, a + 82.9]), PackedFloat32Array([lerpf(City.ZS, City.ZN, j / 6.0), lerpf(City.ZS, City.ZN, (j + 1) / 6.0)]), func(_x: float, _z: float) -> float: return 0.0, Mats.m.road).layers = Looks.ROAD_LAYER
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(440, 4, City.ZN - City.ZS + 24.0)
	cs.shape = bx
	cs.position = Vector3(-211, -2, (City.ZN + City.ZS) / 2)
	b.add_child(cs)
	add_child(b)

const SEA_END := 890.0      ## open sea ends here

func _water() -> void:
	var xs := PackedFloat32Array()
	# fine around the camera, which the mesh follows, coarse towards the horizon
	var x := 0.0
	var side: Array[float] = []
	while x < 2600.0:
		side.append(x)
		x += 1.6 + maxf(0.0, x - 60.0) * 0.065
	for q in range(side.size() - 1, 0, -1): if side[q] < 1000.0: xs.append(-side[q])
	for q in side: xs.append(q)
	var zs := PackedFloat32Array()
	var z := 0.0
	var half: Array[float] = []
	while z < 2400.0:
		half.append(z)
		z += 1.7 + maxf(0.0, z - 45.0) * 0.07
	for q in range(half.size() - 1, 0, -1): zs.append(-half[q])
	for q in half: zs.append(q)
	ocean = _grid(xs, zs, func(_x: float, _z: float) -> float: return 0.0, Mats.m.water)
	ocean.layers = Looks.ROAD_LAYER              # it reaches under the city, where the road's mirror looks from
	ocean.position.y = City.SEA
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ocean.extra_cull_margin = 8.0
	ocean.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 5000
	rain.lifetime = 0.9
	rain.visibility_aabb = AABB(Vector3(-25, -20, -25), Vector3(50, 40, 50))
	rain.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 1, 20)
	pm.direction = Vector3(-0.12, -1, 0.05)
	pm.spread = 2.0
	pm.initial_velocity_min = 17.0
	pm.initial_velocity_max = 21.0
	pm.gravity = Vector3(0, -4, 0)
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.92, 0.22)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	rain.draw_pass_1 = q
	rain.emitting = false
	rain.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(rain)

# ---------------------------------------------------------------- sky and weather

func _sky() -> void:
	sky_mat = Mats.shaded("sky", {"noise_tex": Mats.noise})
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_min_cell_size = 0.4
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.0
	sun.light_angular_distance = 0.5
	sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sun)

var _view := 1.0               ## draw distance the props were built for
func apply_quality() -> void:
	var s: Dictionary = Settings.v
	var fwd: bool = Settings.renderer == "forward_plus"
	var atomic: bool = Settings.offers("gi")
	env.sdfgi_enabled = atomic and s.gi > 0
	env.sdfgi_cascades = 4 if s.gi < 2 else 6
	env.ssr_enabled = fwd and s.reflections > 0
	env.ssr_max_steps = 40 if s.reflections < 2 else 90
	env.ssao_enabled = fwd and s.ao > 0
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.ssil_enabled = fwd and s.ao > 1
	env.volumetric_fog_enabled = atomic and s.volumetric > 0
	env.glow_enabled = s.post > 0
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if not fwd else Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	env.adjustment_brightness = s.brightness
	sun.shadow_enabled = s.shadows > 0
	if ShadowKit.wanted != (s.shadows > 0): ShadowKit.want(s.shadows > 0, get_tree())
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if s.shadows > 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [0.0, 60.0, 110.0, 180.0, 260.0][clampi(int(s.shadows), 0, 4)]
	looks.apply(s)
	sky_mat.set_shader_parameter("cloud_quality", float(s.clouds))
	rain.amount_ratio = 1.0 if s.post > 0 else 0.4
	Settings.apply_viewport(get_viewport())
	if is_equal_approx(_view, s.view): return      # the street furniture does not depend on the other settings
	_view = s.view
	for c in chunks:
		if c.node: c.node.queue_free(); c.node = null

func _update_sky(dt: float) -> void:
	var t: float = Game.clock
	var a := (t - 6.1) / 13.6 * PI
	_sun_dir = Vector3(-cos(a), sin(a) * 0.90, -0.30 * sin(a) - 0.16).normalized()
	var ma := (fposmod(t - 18.6, 24.0)) / 12.2 * PI
	var moon := Vector3(-cos(ma), sin(ma) * 0.75, 0.42).normalized()
	var e := _sun_dir.y
	var cover: float = Game.wx[0]
	var over := smoothstep(0.55, 1.0, cover)
	var day := smoothstep(-0.02, 0.30, e)
	var gold := smoothstep(-0.10, 0.03, e) * (1.0 - smoothstep(0.10, 0.45, e))
	sky_mat.set_shader_parameter("sun_dir", _sun_dir)
	sky_mat.set_shader_parameter("moon_dir", moon)
	sky_mat.set_shader_parameter("cloud_cover", cover)
	sky_mat.set_shader_parameter("cloud_shift", Vector2(time * 0.004, time * 0.0017) * (0.5 + Game.wx[3]))
	sky_mat.set_shader_parameter("flash", _flash)
	var use_moon := e < -0.035
	var dir := moon if use_moon else _sun_dir
	if absf(dir.y) < 0.999: sun.look_at_from_position(Vector3.ZERO, -Vector3(dir.x, maxf(dir.y, 0.035), dir.z), Vector3.UP)
	if use_moon:
		sun.light_color = Color(0.55, 0.68, 1.0)
		sun.light_energy = 0.10 * smoothstep(-0.035, -0.16, e) * (1.0 - over * 0.8) * smoothstep(0.0, 0.15, moon.y)
	else:
		sun.light_color = Color(1.0, 0.60, 0.34).lerp(Color(1.0, 0.95, 0.87), smoothstep(0.02, 0.42, e))
		sun.light_energy = lerpf(0.0, 2.1, smoothstep(-0.035, 0.34, e)) * (1.0 - over * 0.86) + 0.65 * gold * (1.0 - over)
	sun.light_volumetric_fog_energy = 0.8 + (2.0 * gold if Settings.v.beams > 0 else 0.0)       # low sun draws shafts between the houses
	# city glow keeps streets readable after dark
	env.ambient_light_color = Color(0.17, 0.22, 0.36).lerp(Color(0.20, 0.23, 0.31), over)
	env.ambient_light_sky_contribution = lerpf(0.45, 1.0, maxf(day, gold))
	env.ambient_light_energy = lerpf(0.48, 1.0, maxf(day, gold))
	env.background_energy_multiplier = 1.0
	env.tonemap_exposure = lerpf(1.55, 1.02, maxf(day, gold * 0.72)) * lerpf(1.0, 1.18, over)
	var fogc := Color(0.018, 0.022, 0.038).lerp(Color(0.60, 0.72, 0.84), day).lerp(Color(0.92, 0.52, 0.36), gold * 0.72 * (1.0 - over)).lerp(Color(0.40, 0.43, 0.47) * (0.06 + day), over * 0.8)
	fogc = fogc.lerp(Color(0.17, 0.20, 0.26), (1.0 - day) * smoothstep(0.009, 0.022, Game.wx[2]))     # city glow in night fog
	env.fog_light_color = fogc
	env.fog_light_energy = 0.85
	env.fog_sun_scatter = 0.12 * (1.0 - over)
	env.fog_density = Game.wx[2] * 0.55
	var hz := fogc.srgb_to_linear() * 0.85
	sky_mat.set_shader_parameter("haze", Vector4(hz.r, hz.g, hz.b, smoothstep(0.009, 0.022, Game.wx[2])))
	env.volumetric_fog_density = 0.0016 + Game.wx[2] * 0.75
	env.volumetric_fog_length = 120.0
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_albedo = Color(0.95, 0.95, 0.95)
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	# lightning
	_flash = move_toward(_flash, 0.0, dt * 3.5)
	if Game.wx[4] > 0.1:
		_thunder -= dt * Game.wx[4]
		if _thunder < 0.0:
			_thunder = randf_range(5, 15)
			_flash = 1.0
			get_tree().create_timer(randf_range(0.4, 2.5)).timeout.connect(func() -> void: Audio.ui("thunder", randf_range(-9, -2)))
	var neon := lerpf(0.12, 2.6, Game.night_amount())
	if absf(neon - _neon) > 0.01:
		_neon = neon
		for m in sign_mats: m.emission_energy_multiplier = neon
var _neon := -1.0

func water_height(p: Vector3) -> float:
	# matches the two largest Gerstner components of water.gdshader
	var a: float = (0.16 + 0.55 * Game.wx[3]) * lerpf(0.10, 1.0, smoothstep(City.SHORE, City.SHORE + 75.0, p.x))
	var y := 0.0
	for w in [[Vector2(-1.0, 0.18).normalized(), 26.0, 0.42], [Vector2(-0.9, -0.42).normalized(), 14.5, 0.23]]:
		var k: float = TAU / w[1]
		y += w[2] * a * sin(k * w[0].dot(Vector2(p.x, p.z)) - sqrt(9.8 * k) * time)
	return City.SEA + y

func _process(dt: float) -> void:
	if traffic == null: return
	time += dt
	Mats.m.water.set_shader_parameter("t_", time)
	Mats.m.sand.set_shader_parameter("t_", time)
	_update_sky(dt)
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var c := cam.global_position
	ocean.position.z = snappedf(c.z, 1.7)
	ocean.position.x = snappedf(maxf(c.x, 80.0), 1.6)
	var inside = is_instance_valid(Game.player) and Game.player.inside_car()
	rain.emitting = Game.wx[1] > 0.03
	rain.global_position = c + Vector3(0, 11, 0) - cam.global_basis.z * 6.0
	var room: bool = not interiors.at(c).is_empty()
	rain.visible = not (inside and Game.player.first_person()) and not room
	rain.amount_ratio = clampf(Game.wx[1], 0.05, 1.0) * (1.0 if Settings.v.post > 0 else 0.4)
	beam.visible = beacons[4].on and Game.night_amount() > 0.3 and c.distance_squared_to(beam.position) < 160000.0
	for l in ship_lights: l.visible = Game.night_amount() > 0.3 and ship.position.z < 800.0
	if beam.visible: beam.rotation = Vector3(-0.10, time * 0.55, 0)
	_stream(c)
	_lamp_t -= dt
	if _lamp_t < 0.0:
		_lamp_t = 0.35
		_place_lights(c - cam.global_basis.z * 14.0)
	_set_signals()
	var near_sea := 1.0 - clampf((62.0 - c.x) / 150.0, 0.0, 1.0)
	var hush := 0.35 if room else 1.0
	Audio.ambience({"room": 0.5 if room else 0.0, "ocean": hush * near_sea * 0.75, "wind": hush * (0.10 + Game.wx[3] * 0.32), "rain": hush * Game.wx[1] * 0.85, "city": hush * (1.0 - near_sea) * 0.5 + 0.12 * hush, "crowd": 0.20 * (1.0 - Game.night_amount() * 0.5) * (1.0 - Game.wx[1]) * smoothstep(-90.0, -5.0, c.x) * (1.0 - smoothstep(45.0, 80.0, c.x))}, inside or room)
	for id in cards:
		var n: Node3D = cards[id]
		n.rotation.y = time * 1.6
		if is_instance_valid(Game.player) and n.global_position.distance_squared_to(Game.player.global_position + Vector3.UP) < 3.4:
			Game.postcards[id] = true
			cards.erase(id)
			n.queue_free()
			Audio.ui("notify")
			Game.pay(25)
			Game.toast.emit(tr("Postcard found") + " %d/%d" % [Game.postcards.size(), POSTCARDS.size()])
			break

func _place_lights(at: Vector3) -> void:
	var n := Game.night_amount()
	var count := lights.size() if Settings.v.density >= 0.75 else 6
	if n < 0.02:
		for l in lights: l.visible = false
		return
	var near: Array = []
	for p in lamps:
		var d := p.distance_squared_to(at)
		if d < 6400.0: near.append([d, p])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q in lights.size():
		var l := lights[q]
		l.visible = q < count and q < near.size()
		if l.visible:
			l.global_position = near[q][1]
			l.light_energy = 6.5 * n * (1.0 - smoothstep(3000.0, 6400.0, near[q][0]))

# ---------------------------------------------------------------- traffic signals and points of interest

func _signals() -> void:
	var cols := [Color(0.1, 1.0, 0.45), Color(1.0, 0.68, 0.08), Color(1.0, 0.10, 0.07)]
	for g in 4:
		for l in 3:
			var m := StandardMaterial3D.new()
			m.albedo_color = cols[l] * 0.12
			m.emission_enabled = true
			m.emission = cols[l]
			sig_mats[g * 3 + l] = m
	var pole := MeshKit.new()
	var by := {}
	for i in 5:
		for j in City.NJ:
			for d in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
				var from: Vector3 = City.node_pos(i, j) - d * 50.0
				if (from.x > -3.0 and j != Key.GATE.y) or from.x < -415.0 or from.z < City.ZS + 2.0 or from.z > City.ZN - 2.0: continue
				var right: Vector3 = d.cross(Vector3.UP)
				var p: Vector3 = City.node_pos(i, j) + d * 8.0 + right * 7.7
				if p.x > -3.0: p.x = -2.4
				var grp := (0 if absf(d.z) > 0.5 else 1) + 2 * ((i + j) % 2)
				var dark := Color(0.09, 0.10, 0.10)
				pole.box("metal_dark", p + Vector3.UP * 2.9, Vector3(0.15, 5.8, 0.15), dark)
				pole.box("metal_dark", p + Vector3.UP * 5.7 - right * 2.2, right.abs() * 4.4 + d.abs() * 0.1 + Vector3.UP * 0.1, dark)
				pole.solid(p + Vector3.UP * 2, Vector3(0.2, 4, 0.2))
				for h in [p - right * 4.2 + Vector3.UP * 5.6, p + Vector3.UP * 3.3 - d * 0.16]:
					pole.box("metal_dark", h, right.abs() * 0.36 + d.abs() * 0.22 + Vector3.UP * 1.06, dark, true)
					for l in 3:
						var key: int = grp * 3 + l
						if not by.has(key): by[key] = []
						by[key].append(Transform3D(Basis.looking_at(d), h - d * 0.125 + Vector3.UP * (0.33 * (l - 1))))
	_commit(pole, true)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.13; disc.bottom_radius = 0.13; disc.height = 0.03; disc.radial_segments = 14; disc.rings = 0
	for key in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = disc
		mm.instance_count = by[key].size()
		for q in by[key].size(): mm.set_instance_transform(q, by[key][q] * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = sig_mats[key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## 0 green, 1 amber, 2 red. axis 0 = along Z (avenues), 1 = along X (streets)
func signal_state(axis: int, parity: int) -> int:
	var t := fposmod(time + parity * 13.0 - axis * 13.0, 26.0)
	return 0 if t < 9.5 else (1 if t < 11.8 else 2)
## seconds since the given axis turned green
func green_age(axis: int, parity: int) -> float: return fposmod(time + parity * 13.0 - axis * 13.0, 26.0)

func _set_signals() -> void:
	for g in 4:
		var s := signal_state(g % 2, g / 2)
		for l in 3: sig_mats[g * 3 + l].emission_energy_multiplier = 4.5 if l == s else 0.0

func add_interact(pos: Vector3, r: float, label: String, fn: Callable, when := Callable()) -> Dictionary:
	var d := {"pos": pos, "r": r, "label": label, "fn": fn, "when": when}
	interact.append(d)
	return d

func _poi() -> void:
	add_interact(Vector3(-20.6, 0.15, 18.5), 2.6, "Buy a mango smoothie ($8)", func() -> void:
		if Game.energy > 98.0: Game.toast.emit("You are already full of energy")
		elif Game.pay(-8):
			Game.energy = 100.0
			Game.toast.emit("Energy restored"), func() -> bool: return Game.clock > 6.5 and Game.clock < 23.5)
	add_interact(City.GARAGE + Vector3(-4, 0, 6), 4.5, "Rex's Garage", func() -> void: Game.hud.open_shop("garage"), func() -> bool: return not (missions and missions.uses("rex")))
	add_interact(Vector3(98, 0.35, City.PIER_Z + 0.9), 2.6, "Rest until sunset", func() -> void:
		if Game.clock > 18.99: Game.day += 1          # the sun is already gone: wait for the next evening
		Game.clock = 19.05
		Game.hud.fade_through()
		Game.toast.emit("Golden hour"))
	add_interact(Port.OFFICE + Vector3(8.4, 0, 7.5), 2.2, "Rest until nightfall", func() -> void:
		Game.clock = 21.0
		Game.hud.fade_through()
		Game.toast.emit("The harbour lights up"), func() -> bool: return Game.clock > 5.0 and Game.clock < 20.7)

	for d in Key.DOCKS:              # climbing out of the water at the end of a dock
		var out := signf(d.b - d.a)
		add_interact(Vector3(d.b + out * 0.8, -1.2, d.z), 3.6, "Climb the ladder", func() -> void: Game.player.teleport(Vector3(d.b - out * 1.4, Key.DOCK_Y + 0.05, d.z), PI / 2 * out), func() -> bool: return Game.player.swimming)
	for z in Port.LADDERS: add_interact(Vector3(Port.QUAY_X + 0.8, -0.9, z), 3.0, "Climb the ladder", func() -> void: Game.player.teleport(Vector3(Port.QUAY_X - 2.6, 0.2, z), PI / 2), func() -> bool: return Game.player.swimming)
	# stop signs where the ring road of Lantern Key meets the bridge road
	for from in [1, 4]:
		var d: Vector3 = (Key.NODES[0] - Key.NODES[from]).normalized()
		var at: Vector3 = Key.NODES[0] - d * 12.6 + d.cross(Vector3.UP) * 7.9 + Vector3.UP * 0.15
		var k := MeshKit.new()
		k.box("metal_dark", at + Vector3.UP * 1.2, Vector3(0.07, 2.4, 0.07), Color(0.5, 0.5, 0.52))
		k.solid(at + Vector3.UP * 1.2, Vector3(0.1, 2.4, 0.1))
		var n := _commit(k, true)
		for layer in [[0.40, Color(0.92, 0.92, 0.90), 0.0], [0.36, Color(0.72, 0.03, 0.04), 0.006]]:
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.radial_segments = 8
			c.rings = 1
			c.top_radius = layer[0]; c.bottom_radius = layer[0]; c.height = 0.02
			var m := StandardMaterial3D.new()
			m.albedo_color = layer[1]
			m.roughness = 0.4
			c.material = m
			mi.mesh = c
			mi.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 8), at + Vector3.UP * 2.35 - d * (0.05 + layer[2]))
			n.add_child(mi)
		var t := Label3D.new()
		t.text = "STOP"
		t.font_size = 96
		t.pixel_size = 0.0026
		t.outline_size = 0
		t.position = at + Vector3.UP * 2.35 - d * 0.075
		t.rotation.y = atan2(-d.x, -d.z)
		n.add_child(t)
	# harbour beacons and the lighthouse lamp
	for p in Port.BEACONS:
		var k := MeshKit.new()
		k.box("metal_dark", p + Vector3.UP * 0.7, Vector3(0.34, 1.4, 0.34), Color(0.14, 0.15, 0.16))
		k.box("paint", p + Vector3.UP * 1.15, Vector3(0.40, 0.3, 0.40), Color(0.92, 0.70, 0.12))
		k.solid(p + Vector3.UP * 0.8, Vector3(0.4, 1.6, 0.4))
		var n := _commit(k, true)
		var g := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.2; s.height = 0.4; s.radial_segments = 16; s.rings = 8
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.62, 0.3)
		m.emission = Color(1.0, 0.62, 0.22)
		m.emission_enabled = true
		m.emission_energy_multiplier = 0.0
		s.material = m
		g.mesh = s
		g.position = p + Vector3.UP * 1.55
		n.add_child(g)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.70, 0.36)
		l.omni_range = 16.0
		l.light_energy = 5.0
		l.position = p + Vector3.UP * 2.1
		l.visible = false
		n.add_child(l)
		beacons.append({"mat": m, "light": l, "on": false})
	beam = SpotLight3D.new()
	beam.position = Port.LIGHTHOUSE + Vector3.UP * 29.0
	beam.spot_range = 190.0
	beam.spot_angle = 7.0
	beam.light_energy = 60.0
	beam.light_volumetric_fog_energy = 3.0
	beam.light_color = Color(1.0, 0.92, 0.76)
	beam.visible = false
	add_child(beam)
	ship.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for p in [Vector3(17, 14, -44), Vector3(18, 14, 6), Vector3(-14, 13, -16), Vector3(0, 26, 34)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.84, 0.62)
		l.light_energy = 7.0
		l.omni_range = 42.0
		l.position = p
		l.visible = false
		ship.add_child(l)
		ship_lights.append(l)
	port_state(false)
var ship: Node3D
var cabs: Cabs
var rooms: Array = []        ## walk-in rooms collected while building
var interiors: Interiors
var fishing: Fishing
var aftermath: Aftermath
var doors: Array = []        ## shop doors people can use, see MeshKit.doors
var beacons: Array = []
var beam: SpotLight3D
var ship_lights: Array[OmniLight3D] = []

func light_beacon(q: int, on: bool) -> void:
	beacons[q].on = on
	beacons[q].mat.emission_energy_multiplier = 7.0 if on else 0.0
	beacons[q].light.visible = on

## Before the finale the harbour is dark and its ship is still at sea.
func port_state(open: bool) -> void:
	for q in beacons.size(): light_beacon(q, open)
	ship.position = Port.SHIP if open else Port.SHIP_AWAY
	ship.reset_physics_interpolation()

func spawn_cards() -> void:
	for id in cards: cards[id].queue_free()
	cards.clear()
	for q in POSTCARDS.size():
		var id := str(q)
		if Game.postcards.has(id): continue
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.62, 0.42, 0.02)
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://icon.png")
		m.uv1_scale = Vector3(3, 2, 1)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.55, 0.35)
		m.emission_energy_multiplier = 0.7
		mi.material_override = m
		mi.position = POSTCARDS[q]
		mi.visibility_range_end = 120.0
		add_child(mi)
		cards[id] = mi

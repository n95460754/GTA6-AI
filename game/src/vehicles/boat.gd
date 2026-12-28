class_name Boat
extends Vehicle
## Simulated boat: buoyancy at eight hull points on the real waves, propeller, keel, planing, wake and a mooring line.
const BOATS := {
	"skimmer": {"name": "Skimmer", "m": 1150.0, "L": 6.9, "W": 2.42, "H": 1.75, "draft": 0.46, "force": 12500.0, "top": 23.5, "turn": 0.80, "red": 6200.0, "eng": "engine_v8", "price": 0},
	"barnacle": {"name": "Barnacle", "m": 3400.0, "L": 8.6, "W": 3.0, "H": 3.1, "draft": 0.74, "force": 15500.0, "top": 11.0, "turn": 0.52, "red": 2600.0, "eng": "engine_diesel", "price": 0},
}
var afloat := 0.0            ## share of the hull points under water
var aground := false
var moor := Vector3.INF      ## where the line or anchor holds an empty boat
var _wake: GPUParticles3D
var _spray: Array[GPUParticles3D] = []

static func build(kind: String, col: Color) -> Boat:
	var b := Boat.new()
	b.id = kind
	b.paint = col
	return b

func _ready() -> void:
	spec = BOATS[id]
	add_to_group("vehicle")
	add_to_group("boat")
	mass = spec.m
	collision_layer = 4
	collision_mask = 1 | 4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	linear_damp = 0.05
	angular_damp = 0.6
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, spec.draft * 0.95, 0.25)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.45
	pm.bounce = 0.10
	physics_material_override = pm
	# hull: narrow keel, full beam at the deck, pointed bow
	var w: float = spec.W * 0.5
	var l: float = spec.L * 0.5
	var deck: float = 1.02 if id == "skimmer" else 1.5
	var hull := PackedVector3Array()
	for s in [-1.0, 1.0]:
		for p in [Vector3(w * 0.40, 0.06, l * 0.96), Vector3(w * 0.40, 0.06, -l * 0.35), Vector3(w * 0.93, deck, l), Vector3(w, deck, -l * 0.1), Vector3(w * 0.72, deck, -l * 0.62), Vector3(w * 0.10, deck * 1.15, -l)]: hull.append(p * Vector3(s, 1, 1))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	var cs := CollisionShape3D.new()
	cs.shape = shape
	add_child(cs)
	if id == "barnacle":
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.95, 1.5, 2.0)
		var c2 := CollisionShape3D.new()
		c2.shape = bx
		c2.position = Vector3(0, 2.25, -0.65)
		add_child(c2)
	var vis := visual(id, paint)
	add_child(vis.root)
	_body = vis.body
	_paint_m = vis.paint
	_head_m = vis.get("headlight")
	_tail_m = vis.get("taillight")
	_wheel_node = vis.get("steering")
	_lamps = vis.lamps
	seat.position = vis.seat
	add_child(seat)
	for p in [[_eng, spec.eng, 8.0], [_skid, "ocean", 7.0]]:
		p[0].stream = Audio.stream(p[1], true)
		p[0].unit_size = p[2]
		p[0].max_distance = 160.0
		p[0].bus = "SFX"
		p[0].volume_db = -80
		add_child(p[0])
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0, spec.H + 0.1, -spec.L * (0.46 if id == "skimmer" else 0.02))
	lamp.rotation.x = -0.10
	lamp.spot_range = 55.0
	lamp.spot_angle = 30.0
	lamp.light_energy = 8.0
	lamp.light_color = Color(1.0, 0.95, 0.86)
	lamp.visible = false
	add_child(lamp)
	_beams.append(lamp)
	_wake = _foam(90 if not Settings.is_mobile else 40, 4.2, true)
	_wake.position = Vector3(0, spec.draft, spec.L * 0.5 + 0.2)
	add_child(_wake)
	for s in [-1.0, 1.0]:
		var f := _foam(46 if not Settings.is_mobile else 18, 0.75, false)
		f.position = Vector3(s * spec.W * 0.40, spec.draft + 0.05, -spec.L * 0.16)
		(f.process_material as ParticleProcessMaterial).direction = Vector3(s, 0.75, 0.25)
		add_child(f)
		_spray.append(f)
	body_entered.connect(func(_b: Node) -> void: _check_hit())

## Foam carpet behind the stern (flat) or droplets thrown up by the chines.
func _foam(n: int, life: float, flat: bool) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = life
	g.local_coords = false
	g.emitting = false
	g.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 20, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(spec.W * 0.34, 0.02, 0.3) if flat else Vector3(0.06, 0.05, spec.L * 0.16)
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 40.0 if flat else 22.0
	pm.flatness = 1.0 if flat else 0.0
	pm.initial_velocity_min = 0.3 if flat else 2.0
	pm.initial_velocity_max = 1.0 if flat else 4.6
	pm.gravity = Vector3.ZERO if flat else Vector3(0, -9.0, 0)
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.scale_min = 0.8
	pm.scale_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = grow
	pm.scale_curve = ct
	var c := Gradient.new()
	c.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55 if flat else 0.6), Color(1, 1, 1, 0.0)])
	c.offsets = PackedFloat32Array([0.0, 0.10, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = c
	pm.color_ramp = gt
	g.process_material = pm
	var q := QuadMesh.new()
	if flat:
		q.orientation = PlaneMesh.FACE_Y
		q.size = Vector2(3.0, 3.0) * spec.W / 2.42
	else: q.size = Vector2(0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.90, 0.95, 0.97)
	m.albedo_texture = _foam_tex()
	m.roughness = 1.0
	m.render_priority = 2
	if not flat: m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	g.draw_pass_1 = q
	return g

static var _tex: ImageTexture
## Broken soft-edged foam patch.
static func _foam_tex() -> ImageTexture:
	if _tex: return _tex
	var n := FastNoiseLite.new()
	n.frequency = 0.07
	n.fractal_octaves = 4
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var r := Vector2(x - 47.5, y - 47.5).length() / 48.0
			img.set_pixel(x, y, Color(1, 1, 1, (1.0 - smoothstep(0.35, 1.0, r)) * smoothstep(-0.18, 0.30, n.get_noise_2d(x, y))))
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex

func honk() -> void: Audio.at("horn", global_position, 2.0, 0.62 if id == "skimmer" else 0.45)
func recline() -> float: return 0.0
func indicate(_side: int) -> void: pass          # boats have no indicators
func driver_offset(pelvis: float) -> Vector3: return Vector3(0, 0.06 - pelvis, 0)

func _physics_process(dt: float) -> void:
	if Game.world == null: return
	_hit_cd -= dt
	_recover_cd -= dt
	var cam := get_viewport().get_camera_3d()
	if driver == null and cam:        # far boats rest
		var off := cam.global_position.distance_squared_to(global_position) > 48400.0
		if off != freeze: freeze = off
		if off: return
	if freeze and driver: freeze = false
	var up := global_basis.y
	var fw := -global_basis.z
	var g := mass * 9.81
	var W: World = Game.world
	# buoyancy
	var under := 0
	var com := global_basis * center_of_mass
	for z in [-0.42, -0.14, 0.14, 0.42]:
		for x in [-0.36, 0.36]:
			var off: Vector3 = global_basis * Vector3(x * spec.W, 0.0, z * spec.L)
			var p := global_position + off
			var d := W.water_height(p) - p.y
			if d <= 0.0: continue
			under += 1
			var vy := (linear_velocity + angular_velocity.cross(off - com)).y
			apply_force(Vector3.UP * (g / 8.0 * minf(d / spec.draft, 2.4) - vy * mass * 0.55), off)
	afloat = under / 8.0
	aground = afloat < 0.4 and up.y > 0.3
	# controls: brake is reverse, the hand brake cuts the throttle for a tight turn
	var v := fwd_speed()
	var level := Vector3(fw.x, 0, fw.z).normalized()
	var thr := clampf(_gas - _brk * 0.42, -0.42, 1.0) if driver else 0.0
	if health <= 0.0: thr = 0.0
	if _hand: thr *= 0.25
	_thr = move_toward(_thr, thr, dt * 1.8)
	gear = 0 if _thr < -0.02 else 1
	_steer = move_toward(_steer, -_str, dt * 2.6)
	var stern := global_position + global_basis * Vector3(0, 0.1, spec.L * 0.46)
	var bite := smoothstep(-0.1, 0.3, W.water_height(stern) - stern.y)
	var s := clampf(absf(v) / spec.top, 0.0, 1.2)
	if afloat > 0.0:
		apply_central_force(level * spec.force * _thr * bite * (0.72 + 0.28 * (0.6 + 0.4 * health / 100.0)))
		# water resistance: small along the keel, large across it
		var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
		var across := flat - level * flat.dot(level)
		apply_central_force(-level * v * absf(v) * (spec.force * 0.83 - spec.top * mass * 0.1 - spec.top * spec.top * 0.9) / (spec.top * spec.top) * afloat - level * v * mass * 0.05)
		apply_central_force(-across * mass * (1.15 if not _hand else 0.7) * afloat)
		# rudder, stronger with speed or propeller wash
		var f := clampf(v / 6.0, -1.0, 1.0) * (1.0 - 0.38 * smoothstep(0.4, 1.0, s)) + maxf(0.0, _thr) * bite * 0.30
		var want: float = _steer * spec.turn * f * (1.35 if _hand else 1.0)
		var inertia: float = mass * spec.L * spec.L / 12.0
		apply_torque(Vector3.UP * (want - angular_velocity.y) * inertia * 2.6 * afloat)
		# bank into turns and lift the bow when planing
		apply_torque(fw * -_steer * f * s * mass * spec.W * 1.9 * afloat)
		apply_torque(global_basis.x * (_thr * 0.7 * (1.0 - 0.55 * s) + s * 0.25) * mass * spec.L * 0.62 * bite)
		apply_central_force(Vector3.UP * g * 0.26 * s * s * afloat)
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.9)
	# keeps itself upright unless it is thrown right over
	if afloat > 0.2: apply_torque(up.cross(Vector3.UP) * g * 0.30 * spec.W)
	_moored(dt)
	_dock(dt)
	_edge_of_the_map()
	rpm = lerpf(rpm, 750.0 + absf(_thr) * (spec.red - 750.0) * (0.45 + 0.5 * minf(s, 1.0) + (0.1 if bite < 0.3 else 0.0)), 1.0 - exp(-5.0 * dt))
	if afloat == 0.0 and global_position.y < -20.0: to_road()
	_show(s, bite)
var _thr := 0.0

## An empty boat stays where it was left.
func _moored(dt: float) -> void:
	if driver:
		moor = Vector3.INF
		return
	if moor == Vector3.INF:
		if linear_velocity.length() < 1.6:
			moor = global_position
			_slip = berth()
			if _slip != Transform3D(): moor = _slip.origin
		apply_central_force(-Vector3(linear_velocity.x, 0, linear_velocity.z) * mass * 0.8)
		return
	var d := Vector3(moor.x - global_position.x, 0, moor.z - global_position.z)
	apply_central_force(d.limit_length(2.0) * mass * 0.9 - Vector3(linear_velocity.x, 0, linear_velocity.z) * mass * 1.6)
	angular_velocity.y *= exp(-2.0 * dt)
	if _slip != Transform3D(): _square_up(_slip, 0.8)
var _slip := Transform3D()   ## berth the empty boat is tied up in

## The free berth this boat is floating into, or an empty transform.
func berth() -> Transform3D:
	for b in Game.world.harbour.berths:
		var o: Vector3 = b[0].origin
		if Vector2(o.x - global_position.x, o.z - global_position.z).length() < 4.6 and Game.world.harbour._free(o, self): return b[0]
	return Transform3D()

## Turns the hull parallel to the dock, whichever end points out to sea.
func _square_up(t: Transform3D, k: float) -> void:
	var off := wrapf(t.basis.get_euler().y - global_rotation.y, -PI / 2, PI / 2)
	apply_torque(Vector3.UP * (off * 1.6 - angular_velocity.y * 1.8) * k * mass * spec.L * spec.L / 12.0)

## Hands off the throttle next to a free berth: lines and fenders bring the boat alongside.
func _dock(dt: float) -> void:
	docking = false
	if driver == null or _gas > 0.05 or _brk > 0.05 or linear_velocity.length() > 3.2: return
	_look -= dt
	if _look <= 0.0:
		_look = 0.3
		_near = berth()
	if _near == Transform3D(): return
	docking = true
	var d := Vector3(_near.origin.x - global_position.x, 0, _near.origin.z - global_position.z)
	apply_central_force((d.limit_length(2.0) * 0.45 - Vector3(linear_velocity.x, 0, linear_velocity.z) * 0.6) * mass)
	_square_up(_near, 0.7)
var docking := false
var _look := 0.0
var _near := Transform3D()

## A current turns boats back before they reach the end of the world.
func _edge_of_the_map() -> void:
	var p := global_position
	var push := Vector3(-maxf(0.0, p.x - (World.SEA_END - 40.0)), 0, maxf(0.0, -385.0 - p.z) - maxf(0.0, p.z - 580.0))
	if push == Vector3.ZERO: return
	apply_central_force(push.limit_length(24.0) * mass * 0.55)
	if driver and Time.get_ticks_msec() - _warned > 9000:
		_warned = Time.get_ticks_msec()
		Game.toast.emit("Strong current ahead, better turn around")
var _warned := -9000

func _show(s: float, bite: float) -> void:
	var on := driver != null
	_eng.volume_db = lerpf(_eng.volume_db, (-14.0 + absf(_thr) * 9.0) if on else -80.0, 0.15)
	_eng.pitch_scale = clampf(rpm / spec.red * 2.1 + 0.38, 0.3, 3.0)
	if on and not _eng.playing: _eng.play()
	elif not on and _eng.volume_db < -60 and _eng.playing: _eng.stop()
	# the tyre-sound player carries the rush of water here
	_skid.volume_db = lerpf(_skid.volume_db, linear_to_db(maxf(0.0001, s * 0.8 * afloat)), 0.12)
	_skid.pitch_scale = 1.0 + s * 0.7
	if s > 0.08 and not _skid.playing: _skid.play()
	elif s < 0.03 and _skid.volume_db < -45 and _skid.playing: _skid.stop()
	_wake.emitting = afloat > 0.3 and (s > 0.06 or absf(_thr) > 0.1)
	_wake.amount_ratio = clampf(0.25 + s, 0.0, 1.0)
	_wake.global_position.y = Game.world.water_height(_wake.global_position) + 0.07
	for f in _spray:
		f.emitting = s > 0.30 and afloat > 0.3 and bite > 0.1
		f.amount_ratio = clampf(s, 0.1, 1.0)
	var night = on and (Game.night_amount() > 0.25 or manual_lights or Game.wx[2] > 0.004)
	for l in _beams: l.visible = night
	if _head_m: _head_m.emission_energy_multiplier = 5.0 if night else 0.3
	if _tail_m: _tail_m.emission_energy_multiplier = 3.0 if night else 0.0

func _process(_dt: float) -> void:
	if _wheel_node: _wheel_node.rotation = Vector3(0.42, 0, 0) + Vector3(0, 0, -_steer * 2.6)

## Rights a capsized boat; one that lies on the sand or a rock goes back to the nearest free berth.
func recover() -> bool:
	if _recover_cd > 0.0: return false
	if linear_velocity.length() > 6.0 and global_basis.y.y > 0.5 and afloat > 0.5:
		Game.toast.emit("Slow down first")
		return false
	_recover_cd = 2.5
	var p := global_position
	if -1.0 - City.beach_h(p.x, p.z) < spec.draft + 0.5 or p.x < 62.0:
		to_road()
		return true
	global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), Vector3(p.x, Game.world.water_height(p) - spec.draft + 0.15, p.z))
	_still()
	return true

func to_road() -> void:
	var t: Transform3D = Game.world.harbour.free_berth(global_position, self)
	global_transform = t.translated(Vector3.DOWN * spec.draft)
	moor = Vector3.INF
	_still()

## Somewhere dry to step onto from here, or the water next to the hull.
func exit_spot(shape: Shape3D) -> Vector3:
	var sp := get_world_3d().direct_space_state
	var best := Vector3.INF
	var bd := INF
	for r in [0.75, 1.5, 2.3]:
		for z in [0.0, 0.3, -0.3]:
			for s in [-1.0, 1.0]:
				var p: Vector3 = global_transform * Vector3(s * (spec.W * 0.5 + r), 0, z * spec.L)
				p.y = global_position.y + 3.2
				var q := PhysicsRayQueryParameters3D.create(p, Vector3(p.x, City.SEA - 0.5, p.z), 1)
				var h := sp.intersect_ray(q)
				if not h or h.normal.y < 0.8: continue
				var c := PhysicsShapeQueryParameters3D.new()
				c.shape = shape
				c.transform = Transform3D(Basis.IDENTITY, h.position + Vector3.UP * 0.97)
				c.collision_mask = 1 | 4
				if not sp.intersect_shape(c, 1).is_empty(): continue
				var d: float = r + absf(z)
				if d < bd:
					bd = d
					best = h.position + Vector3.UP * 0.05
	if best != Vector3.INF: return best
	var side: Vector3 = global_transform * Vector3(-spec.W * 0.5 - 0.7, 0, 0)
	return Vector3(side.x, maxf(Game.world.water_height(side) - 1.40, City.beach_h(side.x, side.z) + 0.05), side.z)

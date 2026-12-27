class_name Player
extends CharacterBody3D
## Third-person character controller, camera rig, swimming, vehicles, interaction and photo mode.
signal photo_taken(from: Vector3, dir: Vector3)

const WALK := 1.7
const RUN := 5.1
const JUMP := 4.6
var human: Human
var cam := Camera3D.new()
var arm := SpringArm3D.new()
var pivot := Node3D.new()
var yaw := 0.0
var pitch := -0.12
var vehicle: Vehicle
var swimming := false
var frozen := false          ## during dialogue / menus
var photo_mode := false
var phone_out := false
var cam_mode := 0            ## 0 far, 1 near, 2 interior (vehicle)
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var touch_run := false
var attrs := CameraAttributesPractical.new()
var _step := 0.0
var _idle_look := 9.0
var _shake := 0.0
var _air := 0.0
var _busy := false
var _ghost := 0                ## physics frames left without collision after a jump in position
var current_interact: Dictionary = {}
var _fov := 65.0
var zoom := 1.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.30
	c.height = 1.82
	cs.shape = c
	cs.position.y = 0.91
	cs.name = "Shape"
	add_child(cs)
	human = Human.make(Game.outfit)
	add_child(human)
	pivot.top_level = true
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(pivot)
	arm.collision_mask = 1
	var s := SphereShape3D.new()
	s.radius = 0.22
	arm.shape = s
	arm.margin = 0.05
	arm.add_excluded_object(get_rid())
	pivot.add_child(arm)
	arm.add_child(cam)
	cam.near = 0.08
	cam.far = 3500.0
	cam.attributes = attrs
	cam.current = true
	yaw = rotation.y

func inside_car() -> bool: return vehicle != null
func first_person() -> bool: return vehicle != null and cam_mode == 2

func set_outfit(o: String) -> void:
	Game.outfit = o
	human.load_model(o)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(e.relative * 0.0024)
	elif e is InputEventMouseButton and e.pressed and photo_mode:
		if e.button_index == MOUSE_BUTTON_LEFT: take_photo()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = minf(4.0, zoom * 1.12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = maxf(1.0, zoom / 1.12)
	if frozen or _busy: return
	if e.is_action_pressed("vehicle"): use_vehicle()
	elif e.is_action_pressed("interact"):
		if photo_mode: take_photo()
		else: do_interact()
	elif e.is_action_pressed("camera"): cam_mode = (cam_mode + 1) % (3 if vehicle else 2)
	elif e.is_action_pressed("photo") and vehicle == null: set_photo(not photo_mode)

func _look(d: Vector2) -> void:
	var k: float = Settings.v.sens / zoom
	yaw -= d.x * k
	pitch = clampf(pitch + (d.y if Settings.v.invert_y else -d.y) * k, -1.35, 1.1)
	_idle_look = 0.0

func do_interact() -> void:
	if current_interact.is_empty() or vehicle: return
	current_interact.fn.call()

func set_photo(on: bool) -> void:
	photo_mode = on and not swimming and vehicle == null
	zoom = 1.0
	attrs.dof_blur_far_enabled = false
	human.visible = not photo_mode
	if Game.hud: Game.hud.photo_overlay(photo_mode)

func take_photo() -> void:
	Audio.ui("shutter", 0)
	Game.photos += 1
	photo_taken.emit(cam.global_position, -cam.global_basis.z)
	if Game.hud: Game.hud.flash()
	if DisplayServer.get_name() == "headless": return
	if Game.hud: Game.hud.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if Game.hud: Game.hud.visible = true
	DirAccess.make_dir_recursive_absolute("user://photos")
	img.save_jpg("user://photos/vice_%04d.jpg" % Game.photos, 0.92)

# ---------------------------------------------------------------- movement

func move_vec() -> Vector2:
	if frozen or _busy: return Vector2.ZERO
	return (Input.get_vector("left", "right", "fwd", "back") + touch_move).limit_length(1.0)

func _physics_process(dt: float) -> void:
	if vehicle:
		_drive_input()
		return
	if _busy: return
	if _ghost > 0:
		_ghost -= 1
		if _ghost == 0: $Shape.disabled = false
		return
	var iv := move_vec()
	if photo_mode: iv *= 0.45
	var dir := Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)
	var sea: float = Game.world.water_height(global_position) if Game.world else -1.0
	var depth := sea - global_position.y
	var was := swimming
	swimming = global_position.x > 40.0 and depth > (1.18 if swimming else 1.36)
	if swimming and not was:
		set_photo(false)
		Audio.at("splash", global_position)
	var running := (Input.is_action_pressed("run") or touch_run) and not photo_mode
	if running and iv.length() > 0.3: Game.energy = maxf(15.0, Game.energy - dt * 0.55)
	var speed := (RUN * lerpf(0.72, 1.0, smoothstep(15.0, 45.0, Game.energy)) if running else WALK) * (1.0 if iv.length() > 0.7 else maxf(0.45, iv.length()))
	if swimming:
		speed *= 0.62
		var target := dir * speed
		velocity.x = move_toward(velocity.x, target.x, 5 * dt)
		velocity.z = move_toward(velocity.z, target.z, 5 * dt)
		velocity.y = lerpf(velocity.y, (depth - 1.42) * 3.0, 1.0 - exp(-6.0 * dt))
	else:
		var wade := 1.0 - clampf(depth, 0.0, 1.1) * 0.5
		var target := dir * speed * wade
		var acc := (22.0 if is_on_floor() else 5.0) * dt
		velocity.x = move_toward(velocity.x, target.x, acc)
		velocity.z = move_toward(velocity.z, target.z, acc)
		velocity.y -= 9.81 * 1.35 * dt
		if is_on_floor() and not frozen and not photo_mode and (Input.is_action_just_pressed("jump") or _touch_jump):
			velocity.y = JUMP
			floor_snap_length = 0.0
		elif is_on_floor(): floor_snap_length = 0.35
	_touch_jump = false
	var before := global_position
	_climb(dir)
	move_and_slide()
	Game.stats.walked += global_position.distance_to(before)
	if global_position.y < -30.0: teleport(Vector3(0, 1, 30))
	var hv := Vector2(velocity.x, velocity.z).length()
	if hv > 0.25: rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-11.0 * dt))
	if photo_mode: rotation.y = yaw
	_animate(hv, dt)

var _touch_jump := false
func touch_jump() -> void: _touch_jump = true

## Steps onto kerbs, benches and low walls when walking into them.
func _climb(dir: Vector3) -> void:
	if not is_on_floor() or dir.length() < 0.2: return
	var sp := get_world_3d().direct_space_state
	var f := dir.normalized() * 0.48
	var hi := 0.52
	var q := PhysicsRayQueryParameters3D.create(global_position + f + Vector3.UP * (hi + 0.05), global_position + f + Vector3.UP * 0.06, 1)
	q.exclude = [get_rid()]
	var h := sp.intersect_ray(q)
	if h and h.normal.y > 0.8:
		var up: float = h.position.y - global_position.y
		if up > 0.07 and up < hi and not test_move(global_transform.translated(Vector3.UP * (up + 0.03)), dir.normalized() * 0.15):
			global_position.y += minf(up + 0.02, 0.14)

func _animate(hv: float, dt: float) -> void:
	if swimming:
		human.play("swim" if hv > 0.5 else "tread", clampf(hv / 1.3, 0.6, 1.6))
		human.position.y = lerpf(human.position.y, 0.42 if hv > 0.5 else 0.0, 0.1)
		return
	human.position.y = lerpf(human.position.y, 0.0, 0.3)
	_air = 0.0 if is_on_floor() else _air + dt
	if _air > 0.12:
		human.play("jump" if velocity.y > 0.0 or _air < 0.5 else "fall", 1.0, 0.12)
		return
	if hv < 0.15 and phone_out: human.play("phone")
	elif frozen and hv < 0.15: human.play("idle")
	else: human.locomote(hv)
	_step += hv * dt
	if _step > (0.78 if hv < 2.6 else 1.55):
		_step = 0.0
		var sand := global_position.x > 9.0 and absf(global_position.z - City.PIER_Z) > 4.2
		Audio.at(("sand_%d" if sand else "step_%d") % (randi() % 4), global_position, -11.0 if hv < 2.6 else -6.0)

func teleport(p: Vector3, y := NAN) -> void:
	if vehicle: exit_vehicle(true)
	global_position = p
	velocity = Vector3.ZERO
	_solid_again()
	if not is_nan(y):
		rotation.y = y
		yaw = y
	reset_physics_interpolation()

# ---------------------------------------------------------------- vehicles

## A kinematic body that jumps to a new place hits everything there at the speed of the jump.
## Stay intangible until the physics server has caught up.
func _solid_again() -> void:
	$Shape.disabled = true
	_ghost = 3

func nearest_vehicle() -> Vehicle:
	var best: Vehicle = null
	var bd := 4.4
	for v in get_tree().get_nodes_in_group("vehicle"):
		var d = global_position.distance_to(v.global_position) - v.spec.L * 0.28
		if d < bd and v.driver == null and not v.locked:
			bd = d
			best = v
	return best

func use_vehicle() -> void:
	if vehicle: exit_vehicle()
	else:
		var v := nearest_vehicle()
		if v: enter_vehicle(v)

func enter_vehicle(v: Vehicle, instant := false) -> void:
	if vehicle or swimming: return
	set_photo(false)
	_busy = true
	_ghost = 0
	$Shape.disabled = true
	if not instant:
		# walk to the driver door before sitting down
		var door := v.global_transform * Vector3(-v.spec.W * 0.5 - 0.55, 0, -0.2)
		door.y = global_position.y
		var t := global_position.distance_to(door) / 2.6
		rotation.y = atan2(-(door - global_position).x, -(door - global_position).z)
		human.play("walk", 1.6)
		var tw := create_tween()
		tw.tween_property(self, "global_position", door, clampf(t, 0.05, 1.6))
		await tw.finished
		if not is_instance_valid(v) or not is_inside_tree():
			_busy = false
			$Shape.disabled = false
			return
		Audio.at("door", door)
	vehicle = v
	v.driver = self
	v.sleeping = false
	arm.add_excluded_object(v.get_rid())
	human.reparent(v.seat, false)
	human.position = v.driver_offset(human.pelvis_rest())
	human.rotation = Vector3(v.recline(), 0, 0)
	human.play("drive", 1.0, 0.0 if instant else 0.3)
	yaw = v.global_rotation.y
	pitch = -0.10
	_busy = false

func exit_vehicle(force := false) -> void:
	if vehicle == null: return
	if vehicle.linear_velocity.length() > 6.0 and not force:
		Game.toast.emit("Slow down first")
		return
	var v := vehicle
	vehicle = null
	v.driver = null
	v.set_input(0, 0, 0, true)
	arm.remove_excluded_object(v.get_rid())
	human.reparent(self, false)
	human.transform = Transform3D.IDENTITY
	human.current = ""
	var sp := get_world_3d().direct_space_state
	var spot := v.global_transform * Vector3(0, 2.2, 0)
	for o in [Vector3(-v.spec.W * 0.5 - 0.7, 0.3, 0), Vector3(v.spec.W * 0.5 + 0.7, 0.3, 0), Vector3(0, 0.3, v.spec.L * 0.5 + 0.9), Vector3(0, 0.3, -v.spec.L * 0.5 - 0.9)]:
		var p: Vector3 = v.global_transform * o
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = $Shape.shape
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0)
		q.collision_mask = 1 | 4
		if sp.intersect_shape(q, 1).is_empty():
			spot = p
			break
	global_position = spot
	velocity = Vector3.ZERO
	rotation = Vector3(0, v.global_rotation.y, 0)
	_solid_again()
	if cam_mode == 2: cam_mode = 0
	reset_physics_interpolation()
	Audio.at("door", spot)

func _drive_input() -> void:
	var iv := move_vec()
	var gas := clampf(-iv.y, 0, 1)
	var brk := clampf(iv.y, 0, 1)
	if not frozen:
		gas = maxf(gas, Input.get_action_strength("gas"))
		brk = maxf(brk, Input.get_action_strength("brake"))
	vehicle.set_input(gas, brk, iv.x, not frozen and (Input.is_action_pressed("jump") or touch_brake))
	if not frozen:
		if Input.is_action_just_pressed("horn"): vehicle.honk()
		if Input.is_action_just_pressed("lights"): vehicle.manual_lights = not vehicle.manual_lights
		if Input.is_action_just_pressed("reset_car"): vehicle.recover()
	Game.stats.driven += vehicle.linear_velocity.length() * get_physics_process_delta_time()
	global_position = vehicle.global_position
var touch_brake := false

func shake(a: float) -> void: _shake = maxf(_shake, a)

# ---------------------------------------------------------------- camera

func _process(dt: float) -> void:
	var stick := Input.get_vector("look_l", "look_r", "look_u", "look_d")
	if not frozen and (stick.length() > 0.01 or touch_look != Vector2.ZERO): _look(stick * dt * 2.6 + touch_look * 0.0052)
	touch_look = Vector2.ZERO
	_idle_look += dt
	var target: Vector3
	var dist := 3.1
	var side := 0.42
	var fov: float = Settings.v.fov
	if vehicle:
		var t := vehicle.get_global_transform_interpolated()
		var sp := vehicle.linear_velocity.length()
		if cam_mode == 2:
			pivot.global_position = t * (vehicle.seat.position + Vector3(0, 0.62, -0.10))
			arm.spring_length = 0.0
			arm.position = Vector3.ZERO
			pivot.global_basis = t.basis * Basis(Vector3.UP, wrapf(yaw - t.basis.get_euler().y, -PI, PI) * 0.9) * Basis(Vector3.RIGHT, pitch + 0.04)
			human.body.visible = false
			if _idle_look > 1.2: yaw = lerp_angle(yaw, t.basis.get_euler().y, 1.0 - exp(-6.0 * dt))
			_apply_fov(fov + 8.0, dt)
			return
		human.body.visible = true
		target = t.origin + Vector3.UP * (1.05 + vehicle.spec.H * 0.32)
		dist = vehicle.spec.L * (1.18 if cam_mode == 0 else 0.92) + 1.0 + sp * 0.022
		side = 0.0
		if Settings.v.auto_drive_cam and _idle_look > 1.4 and sp > 3.0:
			var back := vehicle.linear_velocity.dot(-t.basis.z) < -1.0
			yaw = lerp_angle(yaw, t.basis.get_euler().y + (PI if back else 0.0), 1.0 - exp(-2.6 * dt))
			pitch = lerpf(pitch, -0.13, 1.0 - exp(-2.0 * dt))
		fov += clampf(sp * 0.32, 0, 16)
	else:
		human.body.visible = true
		var p := get_global_transform_interpolated().origin
		target = p + Vector3.UP * (1.52 if not swimming else 1.6)
		if photo_mode:
			pivot.global_position = target + Vector3.UP * 0.12
			arm.spring_length = 0.0
			arm.position = Vector3.ZERO
			pivot.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0))
			cam.fov = lerpf(cam.fov, 58.0 / zoom, 0.2)
			return
		if cam_mode == 1: dist = 2.0
		if human.current == "run": fov += 4.0
	var k := 1.0 - exp(-(22.0 if vehicle else 16.0) * dt)
	pivot.global_position = target if pivot.global_position.distance_to(target) > 6.0 else pivot.global_position.lerp(target, k)
	_shake = move_toward(_shake, 0.0, dt * 1.2)
	var sh := _shake * float(Settings.v.camera_shake) * 0.05
	pivot.global_basis = Basis.from_euler(Vector3(pitch + randf_range(-sh, sh), yaw + randf_range(-sh, sh), 0))
	arm.position = Vector3(side, 0, 0)
	arm.spring_length = lerpf(arm.spring_length, dist, 1.0 - exp(-5.0 * dt))
	_apply_fov(fov, dt)
	if vehicle == null: _find_interact()

func _apply_fov(f: float, dt: float) -> void:
	_fov = lerpf(_fov, f, 1.0 - exp(-4.0 * dt))
	cam.fov = _fov

func _find_interact() -> void:
	current_interact = {}
	if frozen or Game.world == null: return
	var bd := INF
	for i in Game.world.interact:
		var d: float = global_position.distance_to(i.pos)
		if d < i.r and d < bd and (not i.when.is_valid() or i.when.call()):
			bd = d
			current_interact = i

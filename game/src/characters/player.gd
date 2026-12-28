class_name Player
extends CharacterBody3D
## Third-person character controller, camera rig, swimming, vehicles, interaction and photo mode.
signal photo_taken(from: Vector3, dir: Vector3)

const WALK := 1.7
const RUN := 5.1
const SPRINT := 7.3
const REACH := 2.05              ## highest ledge Kai can pull up to
const JUMP := 4.6
const EARLY := 0.14             ## seconds a jump is remembered before landing
const LATE := 0.11              ## seconds a jump is still allowed after running off an edge
const REACH_SWIM := 2.62        ## the same from the water, where the arms start higher
const SNEAK := 1.15
const TALL := 1.82
const LOW := 1.42
var human: Human
var cam := Camera3D.new()
var arm := SpringArm3D.new()
var pivot := Node3D.new()
var yaw := 0.0
var pitch := -0.12
var vehicle: Vehicle
var ride: Node3D              ## traffic car Kai sits in as a passenger
var stamina := 100.0
var winded := false           ## after running out of breath, until it is half back
var touch_sprint := false
var _move: Tween              ## climbing or walking to a car door
var swimming := false
var frozen := false          ## during dialogue / menus
var photo_mode := false
var phone_out := false
var crouched := false
var cam_mode := 0            ## 0 far, 1 near, 2 first person (on foot) or interior (vehicle)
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
	c.height = TALL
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
	set_focus()
	Settings.changed.connect(set_focus)
	cam.current = true
	yaw = rotation.y

func inside_car() -> bool: return vehicle != null or ride != null
func first_person() -> bool: return cam_mode == 2

## Lowers or raises the body. Standing up is refused under a low ceiling.
func set_crouch(on: bool) -> bool:
	if on == crouched: return true
	if on and (inside_car() or swimming or photo_mode): return false
	if not on and not $Shape.disabled:
		var q := PhysicsShapeQueryParameters3D.new()
		var head := SphereShape3D.new()
		head.radius = 0.28
		q.shape = head
		q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (TALL - 0.30))
		q.collision_mask = 1 | 4
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): return false
	crouched = on
	$Shape.shape.height = LOW if on else TALL
	$Shape.position.y = (LOW if on else TALL) * 0.5
	return true

func next_view() -> void: cam_mode = (cam_mode + 1) % 3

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
	elif e.is_action_pressed("camera"): next_view()
	elif e.is_action_pressed("crouch") and not inside_car(): set_crouch(not crouched)
	elif e.is_action_pressed("run") and Settings.v.toggle_run: touch_run = not touch_run
	elif vehicle and e.is_action_pressed("signal_l"): vehicle.indicate(-1)
	elif vehicle and e.is_action_pressed("signal_r"): vehicle.indicate(1)
	elif e.is_action_pressed("photo") and not inside_car(): set_photo(not photo_mode)

func _look(d: Vector2) -> void:
	var k: float = Settings.v.sens / zoom
	yaw -= d.x * k
	pitch = clampf(pitch + (d.y if Settings.v.invert_y else -d.y) * k, -1.35, 1.1)
	_idle_look = 0.0

func do_interact() -> void:
	if ride:
		Game.world.cabs.skip()
		return
	if current_interact.is_empty() or vehicle: return
	current_interact.fn.call()

func set_photo(on: bool) -> void:
	if on and crouched and not set_crouch(false): return
	photo_mode = on and not swimming and not inside_car()
	zoom = 1.0
	set_focus()
	human.visible = not photo_mode
	if Game.hud: Game.hud.photo_overlay(photo_mode)

## Film look: the far end of the street is slightly out of focus. Never in photographs or through the windscreen.
func set_focus() -> void:
	attrs.dof_blur_far_enabled = Settings.v.film > 0 and Settings.renderer == "forward_plus" and not photo_mode
	attrs.dof_blur_far_distance = 140.0
	attrs.dof_blur_far_transition = 260.0
	attrs.dof_blur_amount = 0.035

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
	img.save_jpg(next_photo(), 0.92)

## First unused file name, so a new game never overwrites older pictures.
static func next_photo(dir := "user://photos") -> String:
	DirAccess.make_dir_recursive_absolute(dir)
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("vice_"): n = maxi(n, f.get_basename().trim_prefix("vice_").to_int())
	return dir + "/vice_%04d.jpg" % (n + 1)

# ---------------------------------------------------------------- movement

func move_vec() -> Vector2:
	if frozen or _busy: return Vector2.ZERO
	return (Input.get_vector("left", "right", "fwd", "back") + touch_move).limit_length(1.0)

func _physics_process(dt: float) -> void:
	if vehicle:
		_drive_input()
		return
	if ride:
		if is_instance_valid(ride): global_position = ride.global_position
		else: ride = null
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
		set_crouch(false)
		Audio.at("splash", global_position)
	if Settings.v.toggle_run and iv.length() < 0.1: touch_run = false
	var running: bool = ((Input.is_action_pressed("run") and not Settings.v.toggle_run) or touch_run or Input.is_action_pressed("sprint") or touch_sprint) and not photo_mode
	if running and iv.length() > 0.3 and crouched and not set_crouch(false): running = false
	if running and iv.length() > 0.3: Game.energy = maxf(Game.TIRED, Game.energy - dt * (0.27 if Game.fit() else 0.55))
	var sprinting := running and iv.length() > 0.7 and not swimming and not winded and stamina > 0.0 and (Input.is_action_pressed("sprint") or touch_sprint) and depth < 0.4
	stamina = clampf(stamina + (-dt * 12.5 if sprinting else dt * (14.0 if iv.length() < 0.1 else 8.0)), 0.0, 100.0)
	if stamina <= 0.0: winded = true
	elif stamina > 50.0: winded = false
	if sprinting: Game.energy = maxf(Game.TIRED, Game.energy - dt * (0.25 if Game.fit() else 0.5))
	var speed := ((SPRINT if sprinting else RUN) * lerpf(0.72, 1.0, smoothstep(Game.TIRED, 45.0, Game.energy)) if running else (SNEAK if crouched else WALK)) * (1.0 if iv.length() > 0.7 else maxf(0.45, iv.length()))
	var pressed := not frozen and not photo_mode and (Input.is_action_just_pressed("jump") or _touch_jump)
	if swimming:
		if pressed and _climb_up(dir):       # out of the water onto a dock or a low quay
			_touch_jump = false
			swimming = false
			return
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
		# a press just before landing or just after leaving an edge still counts
		_want_jump = EARLY if pressed else _want_jump - dt
		var hop := _want_jump > 0.0
		if hop and _air < 0.35 and _climb_up(dir):
			_want_jump = 0.0
			_touch_jump = false
			return
		if hop and (is_on_floor() or _air < LATE) and set_crouch(false):
			_want_jump = 0.0
			_air = LATE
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
var _want_jump := 0.0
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

## A wall, crate or fence in front of Kai: pulls up onto it, or goes over when it is thin.
## Refused when there is no room to stand or a drop on the far side.
func _climb_up(dir: Vector3) -> bool:
	var f := dir.normalized() if dir.length() > 0.2 else -global_basis.z
	f = Vector3(f.x, 0, f.z).normalized()
	var sp := get_world_3d().direct_space_state
	var wall := {}
	var most := REACH_SWIM if swimming else REACH
	for h: float in ([1.4, 1.8, 2.1, 2.3] if swimming else [0.6, 1.1, 1.6]):
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * h, global_position + Vector3.UP * h + f * 0.95, 1)
		var hit := sp.intersect_ray(q)
		if hit and absf(hit.normal.y) < 0.35 and (wall.is_empty() or _flat(hit.position) < _flat(wall.position)): wall = hit
	if wall.is_empty() or -f.dot(wall.normal) < 0.5: return false
	f = -Vector3(wall.normal.x, 0, wall.normal.z).normalized()
	for reach: float in [0.35, 0.95]:           # onto it, or over it
		var over: Vector3 = Vector3(wall.position.x, global_position.y, wall.position.z) + f * reach
		var top := _floor(over, most + 0.3)
		if is_nan(top): continue
		var up := top - global_position.y
		if up > most or up < -1.0 or (reach < 0.5 and up < 0.5): continue
		var lip := maxf(up, 0.0)
		if reach > 0.5:                         # height of the obstacle itself
			var crest := _floor(Vector3(wall.position.x, global_position.y, wall.position.z) + f * 0.04, most + 0.3)
			if is_nan(crest) or crest - global_position.y > 1.35: continue
			lip = maxf(lip, crest - global_position.y)
		var goal := Vector3(over.x, top + 0.02, over.z)
		if not _fits(goal) or not _fits(Vector3(global_position.x, global_position.y + lip + 0.05, global_position.z)): continue
		if not set_crouch(false): return false
		_busy = true
		_ghost = 0
		velocity = Vector3.ZERO
		$Shape.disabled = true
		rotation.y = atan2(-f.x, -f.z)
		var takes := 0.16 + lip * 0.20 + (0.24 if reach < 0.5 else 0.34)
		var how := "climb" if reach < 0.5 and lip > 0.8 else "vault"
		human.play(how, human.ap.get_animation(how).length / takes if human.ap.has_animation(how) else 1.0, 0.1)
		Audio.at("step_0", global_position, -6.0)
		_move = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_move.tween_property(self, "global_position:y", global_position.y + lip + 0.04, 0.16 + lip * 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		_move.tween_property(self, "global_position", Vector3(goal.x, global_position.y + lip + 0.04, goal.z), 0.24 if reach < 0.5 else 0.34)
		if goal.y < global_position.y + lip - 0.1: _move.tween_property(self, "global_position:y", goal.y, 0.16)
		_move.tween_callback(func() -> void:
			_busy = false
			_solid_again())
		return true
	return false

func _flat(p: Vector3) -> float: return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func _floor(at: Vector3, from: float) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * from, at + Vector3.DOWN * 1.2, 1))
	return h.position.y if h and h.normal.y > 0.7 else NAN

func _fits(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.27
	c.height = TALL - 0.1
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (TALL * 0.5 + 0.08))
	q.collision_mask = 1 | 4
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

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
	if crouched: human.sneak(hv)
	elif hv < 0.15 and phone_out: human.play("phone")
	elif frozen and hv < 0.15: human.play("idle")
	else: human.locomote(hv)
	_step += hv * dt
	if _step > (0.78 if hv < 2.6 else 1.55):
		_step = 0.0
		var db := -20.0 if crouched else (-11.0 if hv < 2.6 else -6.0)
		var on := surface()
		Audio.at("%s_%d" % [on, randi() % 4], global_position, db)
		if Game.wet > 0.5 and on != "sand" and Game.world.interiors.here.is_empty(): Audio.at("puddle_%d" % (randi() % 2), global_position, db - 5.0)

## What Kai walks on, for the sound of the steps.
func surface() -> String:
	var r: Dictionary = Game.world.interiors.here
	if not r.is_empty(): return "wood" if r.kind in ["home", "clothes", "bakery", "office"] else "step"
	var p := global_position
	if Key.is_sand(p): return "sand"
	if Key.on_dock(p) or (p.x > 9.0 and p.x < 330.0 and absf(p.z - City.PIER_Z) < 4.2): return "wood"
	return "step"

func teleport(p: Vector3, y := NAN) -> void:
	if vehicle: exit_vehicle(true)
	leave_ride()
	if _busy and _move and _move.is_running():       # called off half-way up a wall or on the way to a car
		_move.kill()
		_busy = false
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
		if swimming and not v is Boat: continue
		if d < bd and v.driver == null and not v.locked:
			bd = d
			best = v
	return best

func use_vehicle() -> void:
	if vehicle: exit_vehicle()
	elif ride: Game.world.cabs.stop_here()
	elif Game.world.cabs.near(global_position): Game.hud.open_cab()
	else:
		var v := nearest_vehicle()
		if v: enter_vehicle(v)

func enter_vehicle(v: Vehicle, instant := false) -> void:
	if inside_car() or (swimming and not v is Boat) or _busy or v.driver != null: return
	set_photo(false)
	_busy = true
	_ghost = 0
	$Shape.disabled = true
	if not instant:
		# walk to the driver door before sitting down
		var was := v.global_position
		var at := global_position
		var tw := create_tween()
		_move = tw
		for p in ([v.global_transform * (v.seat.position - Vector3(0, 0.45, 0))] if v is Boat else door_path(v, at)):
			var d: Vector3 = p - at
			if d.length() > 0.05:
				tw.tween_callback(func() -> void: rotation.y = atan2(-d.x, -d.z))
				tw.tween_property(self, "global_position", p, d.length() / 3.2)
			at = p
		var door := at
		tw.tween_callback(func() -> void:
			human.play("idle")
			if v is Boat or not is_instance_valid(v): return
			rotation.y = v.global_rotation.y - PI / 2
			v.swing_door(-1, 0.75)
			Audio.at("door", door, -3.0, 1.12))
		tw.tween_interval(0.02 if v is Boat else 0.42)
		human.locomote(3.2)
		await tw.finished
		if not is_inside_tree(): return
		if not is_instance_valid(v) or v.driver != null or v.global_position.distance_to(was) > 1.2:
			_busy = false         # the car left or was taken while walking to it
			_solid_again()
			return
	crouched = false
	swimming = false
	$Shape.shape.height = TALL
	$Shape.position.y = TALL * 0.5
	vehicle = v
	v.driver = self
	if v is Boat: Game.world.harbour.took(v)
	v.sleeping = false
	arm.add_excluded_object(v.get_rid())
	human.reparent(v.seat, false)
	human.position = v.driver_offset(human.pelvis_rest())
	human.rotation = Vector3(v.recline(), 0, 0)
	human.play("drive", 1.0, 0.0 if instant else 0.3)
	yaw = v.global_rotation.y
	pitch = -0.10
	_busy = false

## Way to a front door that goes around the car, never through it. side: -1 driver, 1 passenger.
static func door_path(v: Node3D, from: Vector3, side := -1.0) -> Array[Vector3]:
	var l := v.to_local(from)
	l.x *= -side
	var sx: float = v.spec.W * 0.5 + 0.55
	var sz: float = v.spec.L * 0.5 + 0.55
	var end := sz if l.z > 0.0 else -sz
	var out: Array[Vector3] = []
	if l.x > -v.spec.W * 0.5 - 0.25:
		if absf(l.z) < sz - 0.2: out.append(Vector3(maxf(l.x, sx), 0, l.z))
		if l.x > v.spec.W * 0.5 or absf(l.z) < sz - 0.2: out.append(Vector3(maxf(l.x, sx), 0, end))
		out.append(Vector3(-sx, 0, end))
	out.append(Vector3(-sx, 0, -0.2))
	for i in out.size():
		out[i].x *= -side
		out[i] = v.global_transform * out[i]
		out[i].y = from.y
	return out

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
	var spot := beside(v)
	if v is Boat: spot = v.exit_spot($Shape.shape)
	global_position = spot
	velocity = Vector3.ZERO
	rotation = Vector3(0, v.global_rotation.y, 0)
	_solid_again()
	reset_physics_interpolation()
	if not v is Boat:
		Audio.at("door", spot, -3.0, 1.12)
		if not force and v.to_local(spot).x < 0.0: v.swing_door(-1, 0.4)

## Free place to stand next to a car: the given side first, then the other, behind, in front.
## A place on the far side of a wall does not count. With nowhere to go Kai climbs onto the roof.
func beside(v: Node3D, side := -1.0) -> Vector3:
	var sp := get_world_3d().direct_space_state
	var mid: Vector3 = v.global_transform * Vector3(0, v.spec.H * 0.6, 0)
	for o in [Vector3(side * (v.spec.W * 0.5 + 0.7), 0.3, 0), Vector3(-side * (v.spec.W * 0.5 + 0.7), 0.3, 0), Vector3(0, 0.3, v.spec.L * 0.5 + 0.9), Vector3(0, 0.3, -v.spec.L * 0.5 - 0.9)]:
		var p: Vector3 = v.global_transform * o
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = $Shape.shape
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0)
		q.collision_mask = 1 | 4
		if sp.intersect_shape(q, 1).is_empty() and sp.intersect_ray(PhysicsRayQueryParameters3D.create(mid, p + Vector3.UP * 1.0, 1)).is_empty(): return p
	return v.global_transform * Vector3(0, v.spec.H + 0.3, 0)

## Sits down in the front passenger seat of a traffic car.
func ride_in(car: Node3D, instant := false) -> bool:
	if inside_car() or _busy: return false
	set_photo(false)
	set_crouch(false)
	_busy = true
	_ghost = 0
	$Shape.disabled = true
	if not instant:
		var at := global_position
		_move = create_tween()
		for p in door_path(car, at, 1.0):
			var d: Vector3 = p - at
			if d.length() > 0.05:
				_move.tween_callback(func() -> void: rotation.y = atan2(-d.x, -d.z))
				_move.tween_property(self, "global_position", p, d.length() / 3.2)
			at = p
		_move.tween_callback(func() -> void:
			human.play("idle")
			if is_instance_valid(car): CarDoor.swing(car.vis.body, car.kind, 1, 0.75))
		_move.tween_interval(0.42)
		human.locomote(3.2)
		await _move.finished
		if not is_inside_tree(): return false
		if not is_instance_valid(car):
			_busy = false
			_solid_again()
			return false
		Audio.at("door", at, -3.0, 1.12)
	ride = car
	human.reparent(car, false)
	human.position = Vehicle.beside_driver(car.vis.seat) + Vehicle.seat_offset(car.kind, human.pelvis_rest())
	human.rotation = Vector3(Vehicle.lean(car.kind), 0, 0)
	human.play("ride", 1.0, 0.0 if instant else 0.3)
	yaw = car.global_rotation.y
	pitch = -0.10
	_busy = false
	return true

func leave_ride() -> void:
	if ride == null: return
	var car := ride
	ride = null
	human.reparent(self, false)
	human.transform = Transform3D.IDENTITY
	human.current = ""
	_show_body(true)
	if not is_instance_valid(car) or not car.is_inside_tree(): return
	global_position = beside(car, 1.0)
	velocity = Vector3.ZERO
	rotation = Vector3(0, car.global_rotation.y, 0)
	_solid_again()
	reset_physics_interpolation()
	Audio.at("door", global_position, -3.0, 1.12)
	if car.to_local(global_position).x > 0.0: CarDoor.swing(car.vis.body, car.kind, 1, 0.4)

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
	var log := "sailed" if vehicle is Boat else "driven"
	Game.stats[log] = float(Game.stats.get(log, 0.0)) + vehicle.linear_velocity.length() * get_physics_process_delta_time()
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
	var body: Node3D = vehicle if vehicle else (ride if is_instance_valid(ride) else null)
	if body:
		var t := body.get_global_transform_interpolated()
		var going: Vector3 = vehicle.linear_velocity if vehicle else -t.basis.z * float(ride.v)
		var sp := going.length()
		var at_eye: Vector3 = vehicle.seat.position if vehicle else Vehicle.beside_driver(ride.vis.seat)
		if cam_mode == 2:
			pivot.global_position = t * (at_eye + Vector3(0, 0.62, -0.10))
			arm.spring_length = 0.0
			arm.position = Vector3.ZERO
			pivot.global_basis = t.basis * Basis(Vector3.UP, wrapf(yaw - t.basis.get_euler().y, -PI, PI) * 0.9) * Basis(Vector3.RIGHT, pitch + 0.04)
			_show_body(false)
			if _idle_look > 1.2: yaw = lerp_angle(yaw, t.basis.get_euler().y, 1.0 - exp(-6.0 * dt))
			_apply_fov(fov + 8.0, dt)
			return
		_show_body(true)
		target = t.origin + Vector3.UP * (1.05 + body.spec.H * 0.32)
		dist = body.spec.L * (1.18 if cam_mode == 0 else 0.92) + 1.0 + sp * 0.022
		side = 0.0
		if Settings.v.auto_drive_cam and _idle_look > 1.4 and sp > 3.0:
			var back := going.dot(-t.basis.z) < -1.0
			yaw = lerp_angle(yaw, t.basis.get_euler().y + (PI if back else 0.0), 1.0 - exp(-2.6 * dt))
			pitch = lerpf(pitch, -0.13, 1.0 - exp(-2.0 * dt))
		fov += clampf(sp * 0.32, 0, 16)
	else:
		var p := get_global_transform_interpolated().origin
		_eye = lerpf(_eye, 0.42 if crouched else 0.0, 1.0 - exp(-9.0 * dt))
		target = p + Vector3.UP * ((1.52 if not swimming else 1.6) - _eye)
		var fp := cam_mode == 2 and not photo_mode and cam.current
		_show_body(not fp)
		if photo_mode:
			pivot.global_position = target + Vector3.UP * 0.12
			arm.spring_length = 0.0
			arm.position = Vector3.ZERO
			pivot.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0))
			cam.fov = lerpf(cam.fov, 58.0 / zoom, 0.2)
			return
		if fp:
			var bob := sin(_step / (0.78 if human.current != "run" else 1.55) * PI) * 0.022 * float(Settings.v.camera_shake)
			pivot.global_position = p + Vector3.UP * (1.66 - _eye + (0.0 if swimming else bob))
			arm.spring_length = 0.0
			arm.position = Vector3.ZERO
			pivot.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0))
			_apply_fov(fov + 6.0, dt)
			_find_interact()
			return
		if cam_mode == 1: dist = 2.0
		if human.current in ["run", "sprint"]: fov += 4.0 if human.current == "run" else 6.0
	var k := 1.0 - exp(-(22.0 if body else 16.0) * dt)
	pivot.global_position = target if pivot.global_position.distance_to(target) > 6.0 else pivot.global_position.lerp(target, k)
	_shake = move_toward(_shake, 0.0, dt * 1.2)
	var sh := _shake * float(Settings.v.camera_shake) * 0.05
	pivot.global_basis = Basis.from_euler(Vector3(pitch + randf_range(-sh, sh), yaw + randf_range(-sh, sh), 0))
	arm.position = Vector3(side, 0, 0)
	arm.spring_length = lerpf(arm.spring_length, dist, 1.0 - exp(-5.0 * dt))
	_apply_fov(fov, dt)
	if body == null: _find_interact()

var _eye := 0.0

## In first person the body keeps its shadow but is not drawn.
func _show_body(on: bool) -> void:
	human.body.visible = on
	human.shade.visible = ShadowKit.wanted and (on or not inside_car())

func _apply_fov(f: float, dt: float) -> void:
	_fov = lerpf(_fov, f, 1.0 - exp(-4.0 * dt))
	cam.fov = _fov

func _find_interact() -> void:
	current_interact = {}
	if frozen or Game.world == null: return
	var bd := INF
	for i in Game.world.interact:
		var d: float = global_position.distance_to(i.pos)
		if d >= i.r: continue
		var to: Vector3 = i.pos - global_position
		to.y = 0.0
		# of two things within reach the one Kai looks at wins
		if to.length() > 0.3: d -= 0.7 * to.normalized().dot(-global_basis.z)
		if d < bd and (not i.when.is_valid() or i.when.call()) and can_reach(i.pos):
			bd = d
			current_interact = i

## False when a wall stands between Kai and the thing. A counter or a low rail does not count.
func can_reach(p: Vector3) -> bool:
	if swimming: return true
	var from := global_position + Vector3.UP * 1.45
	var to := Vector3(p.x, maxf(p.y, global_position.y) + 1.45, p.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.is_empty() or h.position.distance_to(to) < 1.1

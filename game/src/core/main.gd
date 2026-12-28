extends Node
## Owns the live world and moves between start-up, menu and play without reloading it.
var world: World
var player: Player
var hud: Hud
var menu: MainMenu
var boot: CanvasLayer
var intro := false
var busy := true
var ready_for_input := false
var cam := Camera3D.new()
var fade := ColorRect.new()
var _shot := 0
var _shot_t := 0.0
var _skip := false
## from, to, look-from, look-to, seconds
const SHOTS := [
	[Vector3(118, 5.5, 128), Vector3(104, 7.5, 170), Vector3(30, 9, 150), Vector3(0, 14, 160), 14.0],
	[Vector3(-3.5, 2.1, -92), Vector3(-3.5, 3.2, -48), Vector3(-9, 2.6, 0), Vector3(-9, 4.0, 60), 13.0],
	[Vector3(24, 2.0, 20), Vector3(30, 2.6, 44), Vector3(70, 2.4, 60), Vector3(80, 3.0, 70), 12.0],
	[Vector3(-60, 46, -150), Vector3(-110, 54, -110), Vector3(-210, 24, 20), Vector3(-240, 26, 60), 15.0],
	[Vector3(12, 3.0, 424), Vector3(15, 5.5, 446), Vector3(30, 12, 520), Vector3(34, 14, 590), 13.0],
	[Vector3(-104, 1.7, 96), Vector3(-104, 2.4, 74), Vector3(-124, 4.0, 60), Vector3(-126, 4.5, 40), 12.0],
]
const TIPS := ["Kai can rest at the pier to skip to golden hour.", "Rain makes the road slippery. Brake early.", "Sixteen postcards are hidden around Vice Coast.", "Tap a place on the map to set a route.", "The Valet app brings any car you own to the kerb.", "Shops keep opening hours. Check the Calendar app."]

func _ready() -> void:
	Game.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cam)
	cam.far = 3500.0
	cam.fov = 48.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(UI.full(fade))
	await _startup()
	if "--benchmark" in OS.get_cmdline_user_args(): add_child(load("res://src/platform/benchmark.gd").new())

# ---------------------------------------------------------------- start-up

func _startup() -> void:
	boot = CanvasLayer.new()
	boot.layer = 20
	add_child(boot)
	var r := UI.root(boot)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.035)
	r.add_child(UI.full(bg))
	var logo := Logo.new(1.0)
	logo.t = 0.0
	r.add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.position += Vector2(0, -50)
	var v := UI.vbox(8)
	r.add_child(v)
	v.anchor_left = 0.5; v.anchor_right = 0.5; v.anchor_top = 1.0; v.anchor_bottom = 1.0
	v.offset_left = -260; v.offset_right = 260; v.offset_top = -150
	var what := UI.label("", 15, UI.SAND)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 6
	bar.show_percentage = false
	var tip := UI.label(tr(TIPS.pick_random()), 14, UI.MUTE)
	var hw := UI.label("%s  ·  %s  ·  %s" % [OS.get_name(), Settings.gpu if Settings.gpu != "" else "CPU", tr(Settings.PRESETS[int(Settings.v.preset)])], 12, UI.MUTE)
	for x in [what, bar, tip, hw]: v.add_child(x)
	Audio.ui("logo", -4)
	if not Game.testing and DisplayServer.get_name() != "headless": await get_tree().create_timer(2.0).timeout
	Game.clock = 19.0
	world = World.new()
	Game.world = world
	add_child(world)
	world.progress.connect(func(p: float, t: String) -> void:
		bar.value = p * 100.0
		what.text = tr(t))
	await world.build()
	_place_cam(0.0)
	world.stream_all_near(cam.global_position)
	world.traffic.prewarm()
	world.peds.prewarm(cam.global_position)
	# everybody and everything that can turn up later is read now, not in the middle of a drive
	what.text = tr("People and vehicles")
	for who in Human.CAST:
		Human.warm(who)
		await get_tree().process_frame
	for kind in Vehicle.SPECS.keys() + Boat.BOATS.keys(): _warm_vehicle(kind)
	# first frames compile shaders behind the loading screen
	for q in 4: await get_tree().process_frame
	enter_menu(true)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 0.0, 0.8)
	tw.tween_callback(boot.queue_free)

# ---------------------------------------------------------------- menu

func enter_menu(first := false) -> void:
	busy = true
	if not first: await _fade(1.0, 0.5)
	_drop_player()
	Game.clock = 19.0
	Game.set_weather("Clear", true)
	Game.lock_weather = true
	cam.make_current()
	_shot = 0
	_shot_t = 0.0
	_place_cam(0.0)
	menu = MainMenu.new()
	add_child(menu)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.play_track(1)
	if not first:
		world.stream_all_near(cam.global_position)
		await _fade(0.0, 0.8)
	busy = false
	if not ready_for_input: print("READY after %d ms" % Time.get_ticks_msec())
	ready_for_input = true

func _drop_player() -> void:
	world.missions.stop()
	if is_instance_valid(player):
		if player.vehicle: player.exit_vehicle(true)
		player.queue_free()
	if is_instance_valid(hud): hud.queue_free()
	player = null
	hud = null
	Game.player = null
	Game.hud = null
	world.traffic.clear()
	world.peds.clear()

func _place_cam(dt: float) -> void:
	var s: Array = SHOTS[_shot]
	_shot_t += dt
	var k := smoothstep(-0.25, 1.25, _shot_t / s[4])
	cam.look_at_from_position(s[0].lerp(s[1], k), s[2].lerp(s[3], k), Vector3.UP)
	if _shot_t > s[4]:
		_shot_t = 0.0
		_shot = (_shot + 1) % SHOTS.size()
		_blink()

func _blink() -> void:
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 1.1)

func _process(dt: float) -> void:
	if is_instance_valid(menu) and menu.is_inside_tree(): _place_cam(dt)

func _fade(a: float, t: float) -> void:
	if Game.testing: t = 0.01
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished

# ---------------------------------------------------------------- play

func enter_game(data := {}) -> void:
	busy = true
	await _fade(1.0, 0.5)
	if is_instance_valid(menu):
		menu.queue_free()
		menu = null
	_drop_player()
	Audio.play_track(-1)
	var fresh := data.is_empty()
	Game.lock_weather = false
	player = Player.new()
	Game.player = player
	var at := Vector3(3.0, 0.2, 24.0)
	var yaw := PI / 2
	if not fresh and data.has("pos"):
		at = Vector3(data.pos[0], data.pos[1] + 0.05, data.pos[2])
		yaw = float(data.get("yaw", 0.0))
		if City.on_road(at) and at.x < -3.0: at = _kerb(at)
	world.add_child(player)
	player.teleport(at, yaw)
	hud = Hud.new()
	Game.hud = hud
	add_child(hud)
	player.cam.make_current()
	world.spawn_cards()
	world.stream_all_near(at)
	var saved: Dictionary = data.get("car", {})
	var ride: Vehicle = null
	if not saved.is_empty() and saved.get("id", "") in Game.owned:
		ride = world.traffic.deliver_owned(saved.id, at, Transform3D(Basis(Vector3.UP, float(saved.yaw)), Vector3(saved.pos[0], saved.pos[1] + 0.08, saved.pos[2])))
	else: world.traffic.deliver_owned(Game.owned[0], Vector3(-14, 0, 34) if fresh else at)
	if ride and saved.get("inside", false): player.enter_vehicle(ride, true)
	var left: Dictionary = data.get("boat", {})
	if not left.is_empty():
		var boat: Boat = world.harbour.restore(left)
		if boat and left.get("inside", false): player.enter_vehicle(boat, true)
	world.harbour.prewarm()
	world.aftermath.apply(Game.choices.get("high_water", ""))
	world.traffic.prewarm()
	world.peds.prewarm(at)
	world.missions.begin(data.get("mission", {}))
	Game.state_loaded.emit()
	for q in 3: await get_tree().process_frame
	if fresh and not Game.testing: await _intro()
	else: await _fade(0.0, 0.8)
	busy = false
	print("PLAYING")
	if fresh:
		Game.message.emit("Nadia", tr("Morning, stranger! Well, evening. Come say hi at Sol & Salt, I need a favour."))
		hud.banner(tr("Vice Coast"), tr("Find Nadia at the café across the parade."))

## Moves a loaded position off the carriageway onto the pavement.
func _kerb(p: Vector3) -> Vector3:
	var n := City.nearest_node(p)
	var c := City.node_pos(n.x, n.y)
	return Vector3(c.x + (9.0 if p.x > c.x else -9.0), 0.2, c.z + (9.0 if p.z > c.z else -9.0)) if n.x > 0 else Vector3(-1.0, 0.2, p.z)

## The game went to the background (Home button, a call): the save is written by Saves, here it stops until the player is back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(hud) and is_instance_valid(player) and not busy and not intro and hud.overlay == null:
		hud.open_pause()

func skip_intro() -> void: _skip = true

## Opening flight: from the ocean over the beach down to Kai.
func _intro() -> void:
	intro = true
	busy = false
	_skip = false
	player.frozen = true
	player.human.play("photo")
	cam.make_current()
	var T := 11.0
	var t := 0.0
	fade.color.a = 1.0
	var end := player.global_position + Vector3(2.6, 1.75, 1.0)
	while t < T and not _skip:
		var k := smoothstep(0.0, 1.0, t / T)
		var a := Vector3(150, 16, 120).lerp(Vector3(48, 7, 60), k)
		var p := a.lerp(end, k * k)
		var look := Vector3(-60, 14, 60).lerp(player.global_position + Vector3.UP * 1.5, smoothstep(0.35, 0.95, k))
		cam.look_at_from_position(p, look, Vector3.UP)
		fade.color.a = 1.0 - smoothstep(0.0, 1.4, t)
		t += get_process_delta_time()
		await get_tree().process_frame
		if not is_instance_valid(player): return
	fade.color.a = 0.0
	player.cam.make_current()
	player.frozen = false
	intro = false

## Loads a vehicle and works out its door cuts before anybody opens one.
func _warm_vehicle(kind: String) -> void:
	var v := Vehicle.visual(kind, Color.WHITE)
	if CarDoor.GAPS.has(kind): for side in [-1, 1]: CarDoor.cut(kind, v.body.mesh, side)
	v.root.free()

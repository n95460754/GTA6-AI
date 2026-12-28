extends Node
## Renders named situations to PNG files for visual review.
## godot --path game res://tests/visual.tscn -- out=<dir> shots=menu,street preset=3
const DEF := {
	"menu": {}, "menu2": {"shot": 3, "clock": 19.0},
	"cafe": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2},
	"sunset": {"pos": [40, 0.4, 130], "yaw": -1.7, "clock": 18.95},
	"beach": {"pos": [22, 0.3, 20], "yaw": -2.4, "clock": 13.0},
	"street": {"pos": [-101, 0.2, 40], "yaw": 2.9, "clock": 11.0},
	"downtown": {"pos": [-201, 0.2, -60], "yaw": 2.6, "clock": 16.0},
	"homes": {"pos": [-319, 0.2, 60], "yaw": 2.4, "clock": 10.0},
	"night": {"pos": [-101, 0.2, 40], "yaw": 2.9, "clock": 21.5},
	"wetnight": {"pos": [-101, 0.2, 40], "yaw": 2.9, "clock": 21.5, "wx": "Heavy rain"},
	"rust": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 15.0, "car": "mesa", "look": 0.9, "wear": 0.8},
	"rain": {"pos": [-1, 0.2, 60], "yaw": 2.9, "clock": 20.6, "wx": "Heavy rain"},
	"storm": {"pos": [30, 0.3, 60], "yaw": -1.4, "clock": 16.0, "wx": "Tropical storm"},
	"drive": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 18.7, "car": "vireo"},
	"cockpit": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 17.0, "car": "mesa", "cam": 2},
	"side": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 12.0, "car": "vireo", "look": 1.1},
	"garage2": {"pos": [-106, 0.2, -134], "yaw": 1.95, "clock": 15.0},
	"garage": {"pos": [-112, 0.2, -122], "yaw": 1.2, "clock": 15.0},
	"talk": {"pos": [-20, 0.2, 25], "yaw": 1.57, "clock": 17.5, "talk": true},
	"pier": {"pos": [70, 0.4, 150], "yaw": -1.57, "clock": 19.2},
	"phone": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2, "ui": "phone"},
	"map": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2, "ui": "map"},
	"pause": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2, "ui": "pause"},
	"shop": {"pos": [-121.5, 0.2, 60], "yaw": -1.2, "clock": 14.0, "ui": "clothes"},
	"settings": {"menu_ui": true},
	"port": {"pos": [8, 0.3, 425], "yaw": 3.6, "clock": 17.0},
	"yard": {"pos": [-51, 0.3, 414], "yaw": 3.14, "clock": 15.0},
	"dock": {"pos": [-121, 0.3, 415], "yaw": 2.2, "clock": 11.0},
	"market": {"pos": [-219, 0.3, 425], "yaw": 2.1, "clock": 13.0},
	"boss": {"pos": [-17, 0.3, 429], "yaw": 2.0, "clock": 16.0},
	"ship": {"pos": [16, 0.3, 480], "yaw": 3.9, "clock": 19.6, "open": true},
	"marisol": {"pos": [-19, 0.3, 433], "yaw": 1.57, "clock": 16.5, "mission": ["lost_cargo", 0], "talk_now": true},
	"tomas": {"pos": [33, 0.3, 590], "yaw": 1.57, "clock": 18.6, "mission": ["lost_cargo", 2], "talk_now": true},
	"crate": {"pos": [-59.5, 0.3, 469.5], "yaw": 2.3, "clock": 15.5, "mission": ["lost_cargo", 1]},
	"beacon": {"pos": [40, 0.3, 584], "yaw": -0.5, "clock": 21.5, "wx": "Fog", "mission": ["harbour_lights", 1], "lit": [2, 4]},
	"arrival": {"pos": [28, 0.3, 594], "yaw": 0.4, "clock": 21.6, "mission": ["harbour_lights", 2]},
	"portnight": {"pos": [4, 0.3, 508], "yaw": 3.75, "clock": 21.5, "open": true},
	"van": {"pos": [-12, 0.3, 452], "yaw": 0.6, "clock": 9.5, "mission": ["cold_chain", 1]},
	"portmap": {"pos": [-20, 0.3, 440], "yaw": 3.14, "clock": 12.0, "open": true, "ui": "map"},
	"bridge": {"pos": [4, 0.3, -88], "yaw": -1.85, "clock": 18.4},
	"deck": {"pos": [118, 11, -92.4], "yaw": -1.75, "clock": 18.9},
	"iris": {"pos": [449.5, 0.3, -49], "yaw": 0.75, "clock": 19.3},
	"village": {"pos": [474, 0.3, -86], "yaw": -0.55, "clock": 19.7},
	"bay": {"pos": [150, 0, 20], "yaw": -0.95, "clock": 18.75, "boat": "skimmer", "look": -0.25},
	"decknight": {"pos": [120, 11, -92.3], "yaw": -1.45, "clock": 21.0},
	"key": {"pos": [452, 0.3, -90], "yaw": -1.25, "clock": 16.5},
	"keydock": {"pos": [430, 0.3, -52], "yaw": 1.15, "clock": 18.7},
	"bar": {"pos": [662, 0.4, -112], "yaw": -2.2, "clock": 19.6},
	"park": {"pos": [530, 0.3, -100], "yaw": -1.57, "clock": 20.6},
	"boatdock": {"pos": [70, 0.3, -34], "yaw": -1.45, "clock": 17.6},
	"skimmer": {"pos": [150, 0, -40], "yaw": -1.9, "clock": 18.3, "boat": "skimmer"},
	"barnacle": {"pos": [330, 0, -30], "yaw": -1.7, "clock": 17.0, "boat": "barnacle", "look": 0.9},
	"helm": {"pos": [150, 0, -40], "yaw": -1.9, "clock": 17.5, "boat": "skimmer", "cam": 2},
	"keymap": {"pos": [452, 0.3, -90], "yaw": 1.571, "clock": 17.2, "ui": "map"},
	"fogday": {"pos": [-101, 0.3, 40], "yaw": 2.9, "clock": 10.0, "wx": "Fog"},
	"crouch": {"pos": [3, 0.3, 40], "yaw": 2.6, "clock": 16.5, "crouch": true},
	"firstperson": {"pos": [-101, 0.3, 40], "yaw": 2.9, "clock": 16.5, "cam": 2},
	"signal": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 19.8, "car": "solano", "look": 0.5, "signal": -1},
	"signalfront": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 16.8, "car": "vireo", "look": 2.6, "signal": -1},
	"reverse": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 19.8, "car": "mesa", "look": 0.3, "back": true},
	"menuport": {"shot": 4},
	"taxi": {"pos": [-101, 0.2, 60], "yaw": 3.14, "clock": 16.5, "cab": true, "look": 0.75},
	"taxiin": {"pos": [-101, 0.2, 60], "yaw": 3.14, "clock": 16.5, "cab": true, "cam": 2, "look": -0.5},
	"cabmenu": {"pos": [-101, 0.2, 60], "yaw": 3.14, "clock": 16.5, "cab": true, "ui": "cab"},
	"rider": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 16.0, "car": "mesa", "rider": true, "look": 2.75},
	"stopsign": {"pos": [475.5, 0.3, -76.5], "yaw": -0.1, "clock": 15.0},
	"vale": {"pos": [-222, 0.3, 40], "yaw": 1.2, "clock": 17.5, "mission": ["high_water", 0], "talk_now": true},
	"choice": {"pos": [-222, 0.3, 40], "yaw": 1.2, "clock": 17.5, "mission": ["high_water", 1], "ui": "choice"},
	"fare": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 14.0, "mission": ["night_fares", 1], "fare": true},
	"controls": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2, "ui": "controls"},
	"tanks": {"pos": [-201, 0.3, 512], "yaw": 2.0, "clock": 17.0},
	"ambulance": {"pos": [-106, 0.2, 22], "yaw": 3.0, "clock": 19.9, "amb": true},
	"cardoor": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 15.0, "car": "solano", "door": -1, "look": -2.2, "mods": [2, 2]},
	"cardoor2": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 15.0, "car": "porter", "door": 1, "look": 2.3},
	"gauges": {"pos": [-101, 0.2, 40], "yaw": 3.14, "clock": 15.0, "car": "solano", "cam": 2, "down": -0.45},
	"in_clothes": {"pos": [-124.6, 0.2, 60], "yaw": 1.75, "clock": 14.0},
	"in_juice": {"pos": [-124.8, 0.2, 80], "yaw": 1.3, "clock": 12.0},
	"in_hotel": {"room": "hotel", "clock": 20.5},
	"in_lobby": {"room": "lobby", "clock": 16.0},
	"in_ware": {"room": "warehouse", "clock": 11.0},
	"in_home": {"room": "home", "clock": 9.0},
	"in_arcade": {"room": "arcade", "clock": 20.0, "turn": -0.45},
	"in_arcade2": {"room": "arcade", "clock": 20.0, "turn": 0.6},
	"in_clinic": {"room": "clinic", "clock": 11.0, "turn": 0.0},
	"in_motors": {"room": "motors", "clock": 15.0, "turn": 0.0},
	"in_office": {"room": "office", "clock": 10.0, "turn": 0.0},
	"in_bakery": {"room": "bakery", "clock": 9.0, "turn": 0.1},
	"bakery_out": {"pos": [472, 0.3, -121], "yaw": -0.95, "clock": 9.5},
	"cinema_out": {"pos": [-106, 0.2, 34], "yaw": 1.3, "clock": 20.3},
	"lanternrun": {"pos": [-118, 0.2, 28], "yaw": 1.57, "clock": 20.0, "ui": "arcade"},
	"ferry": {"pos": [200, 0, 20], "yaw": -0.95, "clock": 17.6, "boat": "skimmer", "rider": true, "look": 2.6},
	"ferry2": {"pos": [200, 0, 20], "yaw": -0.95, "clock": 11.0, "boat": "barnacle", "rider": true, "look": 2.6},
	"home_out": {"pos": [-322, 0.2, 116], "yaw": 2.0, "clock": 15.0},
	"deckview": {"pos": [-241.0, 192.7, 56], "yaw": -1.2, "clock": 18.4},
	"rainwalk": {"pos": [-119.2, 0.2, 62], "yaw": 0.0, "clock": 12.5, "wet": 1, "crowd": 1},
	"press1": {"pos": [0.5, 0.2, 37], "yaw": 0.9, "clock": 10.0, "way": "press"},
	"press2": {"pos": [443, 0.2, -44], "yaw": 1.57, "clock": 19.2, "way": "press"},
	"deal1": {"pos": [441, 0.2, -43.6], "yaw": 1.57, "clock": 10.0, "way": "deal"},
	"deal2": {"pos": [2, 0.2, 570], "yaw": -2.3, "clock": 10.0, "way": "deal"},
	"deal3": {"pos": [-10, 0.2, 22], "yaw": 1.57, "clock": 10.0, "way": "deal"},
	"fishwait": {"pos": [80, 0.4, 153.1], "yaw": 3.14, "clock": 18.6, "fish": "wait"},
	"fishfight": {"pos": [126.7, 0.4, 147.4], "yaw": -1.57, "clock": 17.6, "fish": "fight"},
	"fishland": {"pos": [107.2, 0.1, -34], "yaw": -1.57, "clock": 10.0, "fish": "land"},
	"sprint": {"pos": [3, 0.2, 40], "yaw": 2.2, "clock": 16.5, "sprint": true},
	"touch": {"pos": [3, 0.2, 24], "yaw": 1.571, "clock": 17.2, "touch": true},
}
func _ready() -> void:
	var a := {"out": "user://shots", "shots": "menu", "preset": "3", "scale": "", "lang": "en", "frames": "26"}
	for x in OS.get_cmdline_user_args():
		if "=" in x: a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(a.out)
	Game.testing = true
	seed(7)
	Settings.set_preset(int(a.preset))
	for one in String(a.get("set", "")).split(",", false): Settings.put(one.get_slice(":", 0), float(one.get_slice(":", 1)))
	if a.scale != "": Settings.v.scale = float(a.scale)
	Settings.v.language = a.lang
	Settings._load_language()
	Settings.v.touch_force = 0
	var main: Node = load("res://scenes/boot.tscn").instantiate()
	add_child(main)
	var t := Time.get_ticks_msec()
	while not main.ready_for_input:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > 1500: print("LOAD %d ms, texture memory %d MB, buffers %d MB" % [Time.get_ticks_msec() - t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
		t = Time.get_ticks_msec()
	while is_instance_valid(main.boot): await get_tree().process_frame
	for n in String(a.shots).split(","):
		await _shot(main, n, DEF[n], a)
	Game.shut_down()

func _shot(main: Node, n: String, d: Dictionary, a: Dictionary) -> void:
	if d.has("menu_ui"): main.menu._settings("Graphics")
	if d.has("shot"): main._shot = d.shot
	if d.has("room"):                # just inside the door, looking in
		if not is_instance_valid(main.player): await main.enter_game({})
		var r: Dictionary = Game.world.interiors.find(d.room)
		var at: Vector3 = r.xf * Vector3(r.door, 0.05, r.d / 2 - 3.4)
		d = d.duplicate()
		d.pos = [at.x, at.y, at.z]
		d.yaw = r.xf.basis.get_euler().y + d.get("turn", 0.25)
	if d.has("pos"):
		Settings.v.touch_force = 1 if d.has("touch") else 0
		if not is_instance_valid(main.player): await main.enter_game({})
		else: main.hud.close()
		Game.clock_rate = 0.0
		Game.lock_weather = true
		Game.clock = d.clock
		Game.set_weather(d.get("wx", "Clear"), true)
		var P: Player = main.player
		P.teleport(Vector3(d.pos[0], d.pos[1], d.pos[2]), d.yaw)
		Game.world.stream_all_near(P.global_position)
		Game.world.peds.clear()
		Game.world.peds.prewarm(P.global_position)
		Game.world.traffic.prewarm()
		Game.world.port_state(d.has("open"))
		if d.has("car"):
			var v: Vehicle = Game.world.traffic.deliver_owned(d.car, P.global_position)
			await get_tree().physics_frame
			P.enter_vehicle(v, true)
			P.cam_mode = d.get("cam", 0)
			v.linear_velocity = -v.global_basis.z * (0.0 if d.has("look") else 9.0)
			if d.has("look"): P.yaw += d.look
			if d.has("down"): P.pitch = d.down
			if d.has("mods"): v.set_mods(d.mods[0], d.mods[1])
			if d.has("door"): v.swing_door(d.door, 600.0)
		elif d.has("boat"):
			var b: Boat = Game.world.harbour.launch(d.boat, Transform3D(Basis(Vector3.UP, d.yaw), Vector3(d.pos[0], City.SEA, d.pos[2])), Color(0.72, 0.10, 0.07))
			await get_tree().physics_frame
			P.enter_vehicle(b, true)
			P.cam_mode = d.get("cam", 0)
			P.touch_move = Vector2(0.1, -1)
			b.linear_velocity = -b.global_basis.z * b.spec.top * 0.7
			if d.has("look"): P.yaw += d.look
		else: P.cam_mode = d.get("cam", 0)
		P.set_crouch(d.has("crouch"))
		if d.has("signal"): P.vehicle.indicate(d.signal)
		if not d.has("boat"): P.touch_move = Vector2(0, 1) if d.has("back") else Vector2.ZERO
		Game.world.harbour.prewarm()
		if d.has("talk"): Game.world.missions.start("first_light")
		if d.has("mission"):
			var st := {"lit": d.lit, "left_t": 61.0} if d.has("lit") else {}
			Game.world.missions.stop()
			Game.world.missions.begin({"id": d.mission[0], "step": d.mission[1], "state": st})
			Game.set_weather(d.get("wx", "Clear"), true)
			if d.has("talk_now"): Game.world.missions._talk()
		match d.get("ui", ""):
			"phone": main.hud.open_phone()
			"map": main.hud.open_map()
			"pause": main.hud.open_pause("settings")
			"clothes": main.hud.open_shop("clothes")
			"controls":
				main.hud.open_pause("settings")
				var sp: SettingsPanel = main.hud.overlay.find_children("*", "SettingsPanel", true, false)[0]
				sp.tab = "Controls"
				sp._fill()
				(sp.body.get_parent() as ScrollContainer).set_deferred("scroll_vertical", 230)
			"arcade":
				main.hud.open_arcade()
				var g: LanternRun = main.hud.overlay.get_node("LanternRun")
				main.hud.overlay.find_child("Play", true, false).pressed.emit()
				g.R.seed = 4
				for q in 900:
					var want := g.x
					for o in g.things: if o[2] and o[1] > 2.0 and o[1] < 10.8: want = o[0]
					g.safe = 1.0
					g.step(1.0 / 60.0, signf(want - g.x))
				g.safe = 0.0
				g.set_process(false)
				g.queue_redraw()
			"choice": main.hud.open_choice(Game.world.missions.objective(), Game.world.missions.choose)
		if d.has("cab"):
			var c: Node3D = Game.world.traffic.spawn(Vector2i(1, 4), Vector2i(1, 5), 35.0, "solano", true)
			c.hold = true
			c.v = 0.0
			# this scene skips the free-road check of a real order, so make room for the cab
			for o in Game.world.traffic.cars.duplicate():
				if o != c and o.global_position.distance_to(c.global_position) < 14.0: Game.world.traffic.remove(o)
			P.teleport(P.beside(c, 1.0))
			await get_tree().physics_frame
			if d.get("ui", "") == "cab": main.hud.open_cab()
			else:
				await Game.world.cabs.board(c, City.CAFE, true)
				P.cam_mode = d.get("cam", 0)
				P.yaw += d.look
		if d.has("sprint"):
			P.touch_move = Vector2(0, -1)
			P.touch_run = true
			P.touch_sprint = true
		if d.has("amb"):
			for o in Game.world.traffic.cars.duplicate(): Game.world.traffic.remove(o)
			var s1: Node3D = Game.world.traffic.spawn(Vector2i(1, 4), Vector2i(1, 5), 48.0, "mesa")
			s1.v0 = 4.0
			var s2: Node3D = Game.world.traffic.rescue(Vector2i(1, 4), Vector2i(1, 5), 33.0)
			s1.hold = true
			s2.hold = true
			s2.v = 0.0
			s1.v = 0.0
			s2.lat = 1.75
			s1.lat = -1.2
			s2.lat_to = 1.75
		Game.world.aftermath.apply(d.get("way", ""))
		if d.has("wet"): Game.set_weather("Heavy rain", true)
		if d.has("crowd"):
			Game.world.peds.max_override = 26
			for q in 9:
				var w: Node3D = Game.world.peds._make("ped0%d" % (q + 1))
				Game.world.peds.add_child(w)
				w.block = Vector2i(1, 4)
				w.corner = 0
				w.target = Peds.corner_pos(w.block, 0 if q % 2 else 3, w.off)
				w.global_position = Vector3(-119.6 - (q % 3) * 0.9, 0.15, 57.0 - q * 1.7)
				if not w.brolly and q != 4: Game.world.peds._give_umbrella(w)
				if q % 3 == 0: Game.world.peds._give_bag(w)
				Game.world.peds.list.append(w)
		if d.has("fish"):
			var F: Fishing = Game.world.fishing
			for s in Fishing.SPOTS: if P.global_position.distance_to(s[0]) < 1.0: F.start(s)
			F.fish = ["Painted grouper", 4.2, 34]
			F.state = d.fish
			F.tension = 0.62
			F.progress = 0.5
			F._t = 0.6 if d.fish == "land" else -20.0
			P.human.play("reel" if d.fish == "fight" else "fish")
			if d.fish == "fight": F._show_bar()
			if d.fish == "land":
				F._catch = F._fish_model()
				F.add_child(F._catch)
			F.set_process(false)
			F._draw_line(P)
			P.yaw += 0.55
		if d.has("wear"):
			P.vehicle._paint_m.wear = d.wear
			P.vehicle._paint_m.scuff = 0.5
		if d.has("rider"):
			var h := Human.make("ped06")
			Game.world.add_child(h)
			P.vehicle.take_passenger(h)
		if d.has("fare"):
			var at := Missions.v3(Game.world.missions.state.from)
			P.teleport(at + Vector3(3.6, 0.1, -2.6), 0.9)
		main.hud.touch.visible = d.has("touch")
	if n != "talk" and is_instance_valid(main.hud) and is_instance_valid(main.hud._banner): main.hud._banner.queue_free()
	var t0 := Time.get_ticks_msec()
	var N := int(a.frames)
	for q in N:
		await RenderingServer.frame_post_draw
		if d.has("fish"): Game.world.fishing._draw_line(main.player)
	if d.has("signal"):          # wait for the lit half of the blink
		for q in 12:
			await RenderingServer.frame_post_draw
			if main.player.vehicle._lamps.left.visible: break
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_msec() - t0) / float(N)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.out, n])
	if a.has("mirror") and Game.world.looks.mirror: Game.world.looks.mirror.get_texture().get_image().save_exr("%s/%s_mirror.exr" % [a.out, n])
	print("SHOT %s %.0f ms/frame draws=%d prims=%d" % [n, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	if d.has("fish"):
		Game.world.fishing.set_process(true)
		Game.world.fishing.stop()
	if d.has("menu_ui"): main.menu.home()
	if d.has("talk") or d.has("mission"):
		Game.world.missions.talking = false
		Game.world.missions.abandon()
		main.player.frozen = false
		main.hud.cinema(false)
		main.hud.hide_line()
		main.player.cam.make_current()
	main.player.touch_run = false
	main.player.touch_sprint = false
	if d.has("car") or d.has("boat"): main.player.exit_vehicle(true)

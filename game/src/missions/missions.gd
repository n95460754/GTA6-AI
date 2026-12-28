class_name Missions
extends Node3D
## Data-driven mission framework: givers, objectives, optional goals, dialogue staging, timers, rewards, save/restore.
signal started(id: String)
signal step_changed(id: String, step: int)
signal completed(id: String, reward: int)
signal failed(id: String, reason: String)
signal line_shown(who: String, text: String)

const NPCS := {"nadia": Vector3(-22.4, 0.15, 25.0), "rex": Vector3(-128.4, 0.17, -131.5), "marisol": Vector3(-21.6, 0.15, 433.0), "tomas": Vector3(31.0, 0.15, 590.0), "iris": Key.IRIS, "vale": Vector3(-226.0, 0.15, 38.0)}
const FACING := {"iris": PI / 2}
const FINALE := "harbour_lights"
const DROPS := [["Sol & Salt", -15.0, 24.0], ["Halcyon Pier", -5.5, 140.0], ["Threadline", -115.0, 62.0], ["Central Plaza", -215.0, 52.0], ["Cypress Grove", -315.0, 152.0], ["Rex's Garage", -105.5, -128.0]]

static var DATA := {}
var active := ""
var step := 0
var state := {}              ## per-objective scratch data, saved with the game
var mission_t := 0.0
var talking := false
var target := Vector3.INF    ## where the GPS and marker point
var target_r := 2.0
var waypoint := Vector3.INF  ## player-chosen map pin
var cinema := Camera3D.new()
var _advance := false
var _run := 0                ## changes whenever a mission starts, ends or is loaded, so an old conversation knows it is over
var rider: Human             ## person being picked up or driven
var _people: Array = []
var _points: Array = []      ## active interact entries owned by missions
var _marker: MeshInstance3D
var _givers := {}
var _van: Vehicle            ## vehicle lent by the current mission
var _lv := Vector3.INF       ## van velocity at the previous cargo sample
var _lt := 0.0
var _beep := 0.0

static func load_data() -> void:
	if DATA.is_empty():
		DATA = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions.json"))

static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func _ready() -> void:
	load_data()
	cinema.fov = 36.0
	cinema.far = 3500.0
	cinema.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cinema)
	_marker = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 40
	_marker.mesh = c
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;\nuniform vec3 tint : source_color = vec3(1.0,0.55,0.2);\nuniform float gain = 1.0;\nvoid fragment(){ float h = 1.0 - UV.y * 2.0; float g = clamp(UV.y * 2.0, 0.0, 1.0); ALBEDO = tint; ALPHA = gain * pow(g, 3.0) * (0.35 + 0.12 * sin(TIME * 3.0)); }"
	_marker.material_override = m
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_marker)
	_marker.visible = false

## Called once the player exists.
func begin(saved := {}) -> void:
	_run += 1
	talking = false
	_drop_rider()
	_clear()
	active = ""
	if not Game.player.photo_taken.is_connected(_on_photo): Game.player.photo_taken.connect(_on_photo)
	_place_npcs()
	var id := String(saved.get("id", ""))
	if DATA.has(id):
		active = id
		step = clampi(int(saved.get("step", 0)), 0, DATA[id].objectives.size() - 1)
		mission_t = float(saved.get("t", 0.0))
		state = saved.get("state", {})
		var back := step                     # a lent car is not saved: go back to picking it up
		while back > 0 and DATA[id].objectives[back].type != "enter": back -= 1
		if back < step and DATA[id].objectives[back].has("van"):
			step = back
			for k in ["i", "t"]: state.erase(k)
		if DATA[id].has("weather"):
			Game.set_weather(DATA[id].weather, true)
			Game.lock_weather = true
		_enter_step(true)
	else: _offer()
	_harbour()

func to_dict() -> Dictionary:
	return {"id": active, "step": step, "t": mission_t, "state": state} if active != "" else {}

func stop() -> void:
	_run += 1
	_drop_rider()
	_clear()
	active = ""
	talking = false
	target = Vector3.INF
	waypoint = Vector3.INF
	_marker.visible = false
	if is_instance_valid(_van): _van.queue_free()
	_van = null

## Keeps the harbour in step with the story: dark before the finale, lit and busy after it.
func _harbour() -> void:
	var open: bool = Game.done.has(FINALE)
	if active == FINALE and not open:
		for q in step: if DATA[FINALE].objectives[q].type == "arrival": open = true
	Game.world.port_state(open)
	if active == FINALE and not open:
		for q in Game.world.beacons.size(): if _has(state.get("lit", []), q): Game.world.light_beacon(q, true)

## Hands the lent van over to normal traffic, which removes it once nobody is near.
func _return_van() -> void:
	if is_instance_valid(_van):
		_van.locked = _van.has_meta("take_back")          # the showroom wants its car back, get out and it stays shut
		Game.world.traffic.parked["x%d" % _van.get_instance_id()] = _van
	_van = null

func _lend(o: Dictionary) -> void:
	if is_instance_valid(_van): return
	var T: Node3D = Game.world.traffic
	for k in T.parked.keys():             # keep the loading bay free
		var c: Variant = T.parked[k]
		if is_instance_valid(c) and c.driver == null and _flat(c.global_position, v3(o.pos)) < 9.0:
			c.queue_free()
			T.parked.erase(k)
	_van = Vehicle.make(o.van, Color(0.86, 0.90, 0.92))
	_van.locked = false
	if o.get("take_back", false): _van.set_meta("take_back", true)
	Game.world.add_child(_van)
	_van.global_transform = Transform3D(Basis(Vector3.UP, PI), v3(o.pos))
	_van.reset_physics_interpolation()

func _clear() -> void:
	for p in _points: Game.world.interact.erase(p)
	_points.clear()
	for h in _people: if is_instance_valid(h): h.queue_free()
	_people.clear()

func _place_npcs() -> void:
	for who in NPCS: Game.world.peds.npc(who, NPCS[who], FACING.get(who, -PI / 2))

func available(id: String) -> bool:
	var d: Dictionary = DATA[id]
	if Game.done.has(id) and not d.get("repeat", false): return false
	for n in d.get("needs", []): if not Game.done.has(n): return false
	return true

func uses(npc: String) -> bool:
	if talking: return true
	if active == "": return false
	var o: Dictionary = objective()
	return o.type == "talk" and o.npc == npc

func objective() -> Dictionary: return DATA[active].objectives[step] if active != "" else {}

## Puts "talk" prompts on every giver with a mission available.
func _offer() -> void:
	_clear()
	target = Vector3.INF
	var by := {}
	for id in DATA:
		if available(id):
			var g: String = DATA[id].giver
			# story missions first, then the repeatable job done least often, so jobs take turns
			var rep: bool = DATA[id].get("repeat", false)
			if not by.has(g) or (DATA[by[g]].get("repeat", false) and (not rep or int(Game.done.get(id, 0)) < int(Game.done.get(by[g], 0)))): by[g] = id
	_givers = by
	for g in by:
		var id: String = by[g]
		var off := Vector3(1.5, 0, 0)
		_points.append(Game.world.add_interact(v3(DATA[id].pos) + off, 2.4, "%s: %s" % [tr(DATA[id].title), tr("start mission")], start.bind(id), func() -> bool: return not talking and active == ""))

## replay: a finished story mission is played again from the phone, for a quarter of the pay.
func start(id: String, replay := false) -> void:
	if active != "" or not DATA.has(id): return
	_run += 1
	_clear()
	active = id
	step = 0
	state = {"replay": true} if replay else {}
	mission_t = 0.0
	if DATA[id].has("weather"):
		Game.set_weather(DATA[id].weather)
		Game.lock_weather = true
	if DATA[id].get("night", false) and Game.clock > 4.5 and Game.clock < 21.4:
		Game.clock = 21.4
		Game.hud.fade_through()
	started.emit(id)
	Game.hud.banner(tr(DATA[id].title), tr(DATA[id].desc))
	Audio.ui("notify")
	_enter_step(false)
	if objective().type == "talk" and not replay: _talk()

func _car_health() -> float:
	return Game.player.vehicle.health if Game.player and Game.player.vehicle else 100.0

func _enter_step(restored: bool) -> void:
	_clear()
	var o := objective()
	if not restored:
		var keep := {}
		for k in ["low", "missed", "cargo", "replay", "choice"]: if state.has(k): keep[k] = state[k]
		state = keep
	target = Vector3.INF
	target_r = float(o.get("r", 1.2))
	match o.type:
		"talk":
			var p := v3(o.get("pos", DATA[active].pos))
			target = p + Vector3(1.4, 0, 0)
			_points.append(Game.world.add_interact(target, 2.4, tr(o.text), _talk, func() -> bool: return not talking))
		"enter":
			if o.has("van"): _lend(o)
			elif o.has("pos"): target = v3(o.pos)
		"search":
			if not state.has("open"):
				state.open = []
				for q in o.crates.size(): state.open.append(q)
				state.good = randi() % o.crates.size()
			for q in o.crates.size(): _spawn_crate(q, o)
		"haul":
			if not state.has("drops"):
				var pool := range(DROPS.size())
				pool.shuffle()
				state.drops = pool.slice(0, int(o.count))
				state.at = 0
				if not state.has("cargo"): state.cargo = 100.0
			_lv = Vector3.INF
			_next_drop(o)
		"beacons":
			if not state.has("lit"):
				state.lit = []
				state.left_t = float(o.limit)
			for q in Port.BEACONS.size(): if not _has(state.lit, q): _offer_beacon(q)
		"arrival": _arrival.call_deferred()
		"goto":
			target = v3(o.pos)
			if o.has("limit") and not state.has("left_t"): state.left_t = float(o.limit)
		"choice":
			target = v3(o.pos) + Vector3(1.4, 0, 0)
			_points.append(Game.world.add_interact(target, 2.4, tr(o.text), func() -> void: Game.hud.open_choice(o, choose), func() -> bool: return not talking))
			if not restored: Game.hud.open_choice.call_deferred(o, choose)
		"fare": _next_fare(o)
		"photo": target = v3(o.pos)
		"warn":
			if not state.has("left"):
				state.left = []
				for q in o.people.size(): state.left.append(q)
			for q in o.people.size(): if _has(state.left, q): _spawn_person(q, o)
		"race":
			if not state.has("i"): state.i = 0; state.t = 0.0
		"parcels":
			if not state.has("left"): _load_parcels(o)
			for q in state.left.size(): _offer_parcel(state.left[q])
		"deliver":
			if not state.has("to"):
				var i := randi_range(1, 3)
				var j := randi_range(1, City.NJ - 2)
				state.to = [City.AV[i] - 9.0, 0.15, City.ST[j] + randf_range(30, 70)]
				var L := 0.0
				var r := City.route(Game.player.global_position, v3(state.to))
				for q in range(1, r.size()): L += r[q].distance_to(r[q - 1])
				state.left_t = L / 9.0 + 30.0
				Game.message.emit(String(DATA[active].giver).capitalize(), tr("Order for") + " " + City.street_name(v3(state.to)) + ", " + tr(City.district(v3(state.to))))
			target = v3(state.to)
	step_changed.emit(active, step)
	if step > 0 and not restored: Audio.ui("ui_ok", -8)

static func _has(a: Array, q: int) -> bool:
	for x in a: if int(x) == q: return true
	return false

func _spawn_person(q: int, o: Dictionary) -> void:
	var d: Array = o.people[q]
	var pos := Vector3(d[0], City.beach_h(d[0], d[1]), d[1])
	var h := Human.make(d[2])
	add_child(h)
	h.global_position = pos
	h.rotation.y = -PI / 2 + randf_range(-0.6, 0.6)
	h.play(["phone", "photo", "idle", "talk"][q % 4])
	_people.append(h)
	var e: Dictionary = Game.world.add_interact(pos, 2.6, tr("Warn them about the storm"), Callable(), func() -> bool: return not talking)
	e.fn = func() -> void:
		Game.world.interact.erase(e)
		_points.erase(e)
		var i := -1
		for k in state.left.size(): if int(state.left[k]) == q: i = k
		if i >= 0: state.left.remove_at(i)
		_say_one(h, tr(o.replies[q]))
	_points.append(e)

## Storm-tossed crate: one of them holds the part, the rest hold surprises.
func _spawn_crate(q: int, o: Dictionary) -> void:
	var pos := v3(o.crates[q])
	var k := MeshKit.new()
	k.box("crate", Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.1), Color(0.95, 0.80, 0.60))
	for x in [-0.62, 0.62]: k.box("paint", Vector3(x, 0.55, 0), Vector3(0.12, 1.14, 1.14), Color(0.10, 0.38, 0.45) if _has(state.open, q) else Color(0.5, 0.5, 0.5))
	k.solid(Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.1))
	var n: Node3D = Game.world.piece(k)
	n.global_position = pos
	n.rotation.y = q * 1.3
	_people.append(n)
	if not _has(state.open, q): return
	var e: Dictionary = Game.world.add_interact(pos, 2.4, tr("Open the crate"), Callable(), func() -> bool: return not talking)
	e.fn = func() -> void:
		if active == "" or objective().type != "search": return
		Game.world.interact.erase(e)
		_points.erase(e)
		state.open = state.open.filter(func(x) -> bool: return int(x) != q)
		Audio.at("door", pos, -2, 0.8)
		if int(state.good) == q:
			Game.toast.emit(o.found)
			_next()
		else: Game.toast.emit(o.junk[q])
	_points.append(e)

func _offer_beacon(q: int) -> void:
	var e: Dictionary = Game.world.add_interact(Port.BEACONS[q], 2.4, tr("Light the beacon"), Callable(), func() -> bool: return not talking and Game.player.vehicle == null)
	e.fn = func() -> void:
		if active == "" or objective().type != "beacons": return
		Game.world.interact.erase(e)
		_points.erase(e)
		state.lit.append(q)
		Game.world.light_beacon(q, true)
		Audio.at("ui_ok", Port.BEACONS[q], 0)
	_points.append(e)

func _next_drop(o: Dictionary) -> void:
	var d: Array = DROPS[int(state.drops[int(state.at)])]
	target = Vector3(d[1], 0, d[2])
	target_r = 6.0
	var L := 0.0
	var r := City.route(Game.player.global_position, target)
	for q in range(1, r.size()): L += r[q].distance_to(r[q - 1])
	state.left_t = L / float(o.pace) + 30.0
	state.stop = 0.0

## The Blue Heron follows the beacons into port.
func _arrival() -> void:
	if talking: return
	var run := _run
	var P: Player = Game.player
	var ship: Node3D = Game.world.ship
	if P.vehicle: P.exit_vehicle(true)
	talking = true
	_advance = false
	P.frozen = true
	P.velocity = Vector3.ZERO
	Game.hud.cinema(true)
	Game.hud.fade_through()
	Game.set_weather("Clear")
	Game.hud.show_line("Tomas", tr("There she is. Look at her. She can see the way home."))
	line_shown.emit("Tomas", "There she is. Look at her. She can see the way home.")
	Audio.at("horn", Port.SHIP, 6, 0.42)
	cinema.make_current()
	var T := 13.0
	var t := 0.0
	while t < T and not _advance:
		var k := t / T
		ship.position = Port.SHIP + Vector3(0, 0, 210.0 * pow(1.0 - k, 2.0))
		cinema.look_at_from_position(Vector3(86, 3.5, 398).lerp(Vector3(76, 6.0, 408), smoothstep(0.0, 1.0, k)), ship.position + Vector3(-3, 11, -50), Vector3.UP)
		if k > 0.45 and t - get_process_delta_time() <= T * 0.45: Audio.at("horn", Port.SHIP, 6, 0.42)
		await get_tree().process_frame
		if not is_inside_tree() or run != _run: return
		t += get_process_delta_time()
	Game.hud.hide_line()
	Game.hud.cinema(false)
	P.cam.make_current()
	P.frozen = false
	talking = false
	_next()
	_harbour()

## Short in-world exchange, then the person walks off the sand.
func _say_one(h: Human, text: String) -> void:
	var P: Player = Game.player
	h.look_at(Vector3(P.global_position.x, h.global_position.y, P.global_position.z), Vector3.UP)
	P.human.play("wave")
	h.play("talk")
	Game.hud.show_line("", text)
	line_shown.emit("", text)
	_leave(h)
	await get_tree().create_timer(3.0).timeout
	if not talking and is_instance_valid(Game.hud): Game.hud.hide_line()

func _leave(h: Human) -> void:
	await get_tree().create_timer(1.6).timeout
	if not is_instance_valid(h): return
	var goal := Vector3(7.8, 0.1, h.global_position.z)
	h.look_at(Vector3(goal.x, h.global_position.y, goal.z), Vector3.UP)
	h.play("run")
	var tw := h.create_tween()
	tw.tween_method(func(x: float) -> void:
		h.global_position = Vector3(x, City.beach_h(x, h.global_position.z), h.global_position.z), h.global_position.x, 10.5, (h.global_position.x - 10.5) / 4.4)
	tw.tween_callback(h.queue_free)

# ---------------------------------------------------------------- dialogue

func advance_line() -> void: _advance = true

func _talk() -> void:
	if talking: return
	var o := objective()
	var npc: Human = Game.world.peds.npcs.get(o.npc)
	var P: Player = Game.player
	if P.vehicle: P.exit_vehicle(true)
	talking = true
	P.frozen = true
	P.set_photo(false)
	P.phone_out = false
	# stage the two actors facing each other
	var np := npc.global_position
	var away := P.global_position - np
	away.y = 0
	if away.length() < 0.2: away = Vector3.RIGHT
	away = away.normalized()
	if away.x < 0.35: away = Vector3(0.9, 0, signf(away.z) * 0.44).normalized()
	P.global_position = np + away * 1.45
	P.velocity = Vector3.ZERO
	P.rotation.y = atan2(away.x, away.z)
	P.reset_physics_interpolation()
	npc.rotation.y = atan2(-away.x, -away.z)
	var run := _run
	Game.hud.cinema(true)
	for l in o.lines:
		var kai: bool = l[0] == "Kai"
		_shot(npc.global_position, P.global_position, kai)
		npc.play("idle" if kai else "talk")
		P.human.play("talk" if kai else "idle")
		Game.hud.show_line(l[0], tr(l[1]))
		line_shown.emit(l[0], l[1])
		_advance = false
		var t := 1.6 + String(l[1]).length() * 0.062
		while t > 0.0 and not _advance:
			await get_tree().process_frame
			if not is_inside_tree() or run != _run: return
			t -= get_process_delta_time()
	Game.hud.hide_line()
	Game.hud.cinema(false)
	npc.play("idle")
	npc.rotation.y = FACING.get(o.npc, -PI / 2)
	P.cam.make_current()
	P.yaw = P.rotation.y
	P.pitch = -0.1
	P.frozen = false
	talking = false
	_next()

## Over-the-shoulder framing for the current speaker.
func _shot(n: Vector3, p: Vector3, kai: bool) -> void:
	var who := p if kai else n
	var other := n if kai else p
	var d := (who - other).normalized()
	var side := d.cross(Vector3.UP)
	if side.dot(Vector3(1, 0, 0)) < 0.0: side = -side
	var from := other - d * 0.75 + side * 0.62 + Vector3.UP * 1.62
	cinema.look_at_from_position(from, who + Vector3.UP * 1.52 + side * 0.10, Vector3.UP)
	cinema.make_current()

# ---------------------------------------------------------------- objective logic

func _process(dt: float) -> void:
	if not is_instance_valid(Game.player): return
	_draw_marker()
	if active == "" or talking: return
	mission_t += dt
	var o := objective()
	var P: Player = Game.player
	if P.vehicle and (not is_instance_valid(_van) or P.vehicle == _van): state.low = minf(float(state.get("low", 100.0)), P.vehicle.health)
	match o.type:
		"enter":
			if o.has("van"):
				if not is_instance_valid(_van): _lend(o)
				target = _van.global_position
				target_r = 3.0
				if P.vehicle == _van: _next()
			elif P.vehicle and P.vehicle is Boat == o.get("boat", false): _next()
		"search": _scan(o, dt)
		"haul": _haul(o, P, dt)
		"beacons":
			state.left_t -= dt
			target = Vector3.INF
			for q in Port.BEACONS.size():
				if _has(state.lit, q): continue
				if target == Vector3.INF or P.global_position.distance_to(Port.BEACONS[q]) < P.global_position.distance_to(target): target = Port.BEACONS[q]
			target_r = 1.2
			if target == Vector3.INF: _next()
			elif state.left_t < 0.0: fail("The ship had to turn back")
		"fare": _fare(o, P, dt)
		"parcels":
			state.left_t -= dt
			target = Vector3.INF
			for p in stops(): if target == Vector3.INF or _flat(P.global_position, p) < _flat(P.global_position, target): target = p
			target_r = 1.4
			if state.left_t < 0.0: fail("The parcels are late")
		"goto":
			if o.has("limit"):
				state.left_t -= dt
				if state.left_t < 0.0:
					fail("Out of time")
					return
			if _flat(P.global_position, target) < target_r and (P.vehicle or not o.get("vehicle", false)) and (P.vehicle is Boat or not o.get("boat", false)): _next()
		"photo": target = v3(o.pos) if _golden(o) else v3(o.wait_pos)
		"warn":
			target = Vector3.INF
			var bd := INF
			for q in state.left:
				var d: Array = o.people[int(q)]
				var p := Vector3(d[0], City.beach_h(d[0], d[1]), d[1])
				if P.global_position.distance_to(p) < bd:
					bd = P.global_position.distance_to(p)
					target = p
			target_r = 1.4
			if state.left.is_empty(): _next()
		"race":
			var pt: Array = o.points[int(state.i)]
			target = Vector3(pt[0], 0, pt[1])
			var foot: bool = o.get("foot", false)
			target_r = 3.0 if foot else 7.0
			if int(state.i) > 0: state.t += dt
			var lent := is_instance_valid(_van)
			if lent and P.vehicle != _van: target = _van.global_position
			if state.t > float(o.limit): fail("Out of time")
			elif lent and (_van.health <= 0.0 or _van.in_water): fail("The car is out of action")
			elif lent and P.vehicle != _van: pass
			elif (P.vehicle == null if foot else P.vehicle != null and P.vehicle is Boat == o.get("boat", false)) and _flat(P.global_position, target) < (3.2 if foot else 9.0):
				state.i = int(state.i) + 1
				Audio.ui("ui_ok", -4)
				if int(state.i) >= o.points.size():
					var medal := "Gold" if state.t < o.gold else ("Silver" if state.t < o.silver else "Bronze")
					var key: String = o.get("record", "race_best")
					if state.t < float(Game.stats.get(key, 9999.0)): Game.stats[key] = state.t
					state.bonus = {"Gold": 150, "Silver": 60, "Bronze": 0}[medal]
					state.medal = medal
					_next()
		"deliver":
			state.left_t -= dt
			if state.left_t < 0.0: fail("The order went cold")
			elif _flat(P.global_position, target) < target_r + (3.0 if P.vehicle else 0.0): _next()

## Cargo suffers from every hard brake, kerb and bump. Drops need a full stop.
func _haul(o: Dictionary, P: Player, dt: float) -> void:
	if not is_instance_valid(_van) or _van.health <= 0.0 or _van.in_water:
		fail("The van is out of action")
		return
	state.left_t -= dt
	_lt += dt
	if _lt >= 0.1:
		if _lv != Vector3.INF:
			var g := (_van.linear_velocity - _lv).length() / _lt
			if g > 11.0: state.cargo = maxf(0.0, float(state.cargo) - (g - 11.0) * _lt * 2.2)
		_lv = _van.linear_velocity
		_lt = 0.0
	if state.left_t < 0.0: fail("The ice melted")
	elif state.cargo < 40.0: fail("The cargo is ruined")
	elif P.vehicle != _van: target = _van.global_position
	else:
		var d: Array = DROPS[int(state.drops[int(state.at)])]
		target = Vector3(d[1], 0, d[2])
		if _flat(_van.global_position, target) < 7.5 and _van.linear_velocity.length() < 1.2: state.stop += dt
		else: state.stop = 0.0
		if state.stop > 1.2:
			state.at = int(state.at) + 1
			Audio.ui("cash", -12)
			if int(state.at) >= state.drops.size():
				state.bonus = int(maxf(0.0, float(state.cargo) - 40.0) * 2.0)
				_next()
			else:
				Game.toast.emit("Crate unloaded")
				_next_drop(o)

## The player answers a question. The answer picks which of the later objectives happen.
func choose(id: String) -> void:
	if active == "" or objective().type != "choice": return
	for q in objective().options:
		if q.id == id:
			state.choice = id
			_next()
			return

func replays() -> Array:
	return DATA.keys().filter(func(id: String) -> bool: return Game.done.has(id) and not DATA[id].get("repeat", false))

static func _can_drive(P: Player, boat := false) -> bool: return P.vehicle != null and P.vehicle is Boat == boat and P.vehicle.can_carry()

## Where passengers of the water taxi wait and get off: near the end of both docks.
static func landing(q: int) -> Array:
	var d: Dictionary = Key.DOCKS[posmod(q, Key.DOCKS.size())]
	return [d.b - signf(d.b - d.a) * 6.5, Key.DOCK_Y + 0.02, d.z]

func _drop_rider() -> void:
	if is_instance_valid(rider):
		var v := rider.get_parent() as Vehicle
		if v: v.passenger = null
		rider.queue_free()
	rider = null

func _kerb() -> Array:
	var i := randi_range(0, 3)
	return [City.AV[i] - 8.6, 0.15, City.ST[randi_range(1, City.NJ - 3)] + randf_range(32, 68)]

## Someone waits at the kerb. With fixed places it is a person from the story, otherwise a random customer.
func _next_fare(o: Dictionary) -> void:
	_drop_rider()
	if not state.has("at"): state.at = 0
	# a passenger is never saved sitting in a car: after loading they wait where they got in
	state.aboard = false
	state.stop = 0.0
	state.erase("left_t")
	if not state.has("from"):
		if o.has("from"):
			state.from = o.from
			state.to = o.to
		elif o.get("boat", false):       # there and back, the first one waits on the island
			state.from = landing(int(state.at) + 1)
			state.to = landing(int(state.at))
			state.who = "ped0%d" % randi_range(1, 9)
		else:
			var P: Vector3 = Game.player.global_position
			for q in 60:
				state.from = _kerb()
				if _flat(P, v3(state.from)) > 60.0 and _flat(P, v3(state.from)) < 330.0: break
			for q in 60:
				state.to = _kerb()
				var d := _flat(v3(state.from), v3(state.to))
				if d > 220.0 and d < 560.0: break
			state.who = "ped0%d" % randi_range(1, 9)
	if o.has("npc") and is_instance_valid(Game.world.peds.npcs.get(o.npc)): Game.world.peds.npcs[o.npc].visible = false
	rider = Human.make(String(state.get("who", o.get("who", "ped01"))))
	add_child(rider)
	rider.global_position = v3(state.from)
	rider.rotation.y = -PI / 2
	rider.play("wave")
	target = v3(state.from)
	target_r = 5.0

func _fare(o: Dictionary, P: Player, dt: float) -> void:
	if not is_instance_valid(rider):          # the car was towed away or destroyed with the passenger's seat
		if state.get("aboard", false): fail("Your passenger is gone")
		else: _next_fare(o)
		return
	if state.get("boarding", false): return
	if not state.aboard:
		target = v3(state.from)
		var here := _can_drive(P, o.get("boat", false)) and _flat(P.vehicle.global_position, target) < 8.0 and P.vehicle.linear_velocity.length() < (1.5 if o.get("boat", false) else 1.0)
		state.stop = state.stop + dt if here else 0.0
		if state.stop > 0.4: _pick_up(o, P.vehicle)
		return
	var car := rider.get_parent() as Vehicle
	var ferry := car is Boat
	if car == null or car.health <= 0.0 or car.in_water:
		fail("The boat is out of action" if ferry else "The car is out of action")
		return
	if state.has("left_t"):
		state.left_t -= dt
		if state.left_t < 0.0:
			fail("Your passenger ran out of patience")
			return
	target = v3(state.to) if P.vehicle == car else car.global_position
	state.stop = state.stop + dt if P.vehicle == car and _flat(car.global_position, target) < 9.0 and car.linear_velocity.length() < (1.5 if ferry else 1.0) else 0.0
	if state.stop < 0.5: return
	var h := car.let_out(self, car.global_transform * (Vehicle.beside_driver(car.seat.position) - Vector3(0, 0.45, 0)) if ferry else P.beside(car, 1.0))
	if ferry: h.create_tween().tween_property(h, "global_position", v3(state.to), 0.9)       # one long step onto the dock
	else: Audio.at("door", h.global_position)
	h.play("wave")
	rider = null
	get_tree().create_timer(4.0).timeout.connect(func() -> void: if is_instance_valid(h): h.queue_free())
	state.at = int(state.at) + 1
	if not o.has("from"):
		var tip := int(clampf(state.get("left_t", 0.0), 0.0, 40.0) * 0.5) + int(maxf(0.0, car.health - 90.0))
		state.bonus = int(state.get("bonus", 0)) + tip
		Audio.ui("cash", -12)
	if int(state.at) >= int(o.get("count", 1)): _next()
	else:
		for k in ["from", "to", "who"]: state.erase(k)
		_next_fare(o)

func _pick_up(o: Dictionary, car: Vehicle) -> void:
	var run := _run
	state.boarding = true
	var h := rider
	var at := h.global_position
	h.locomote(2.6)
	var tw := h.create_tween()
	var ferry := car is Boat
	for p in ([car.global_transform * (Vehicle.beside_driver(car.seat.position) - Vector3(0, 0.45, 0))] if ferry else Player.door_path(car, at, 1.0)):
		var d: Vector3 = p - at
		if d.length() > 0.05:
			tw.tween_callback(func() -> void: h.rotation.y = atan2(-d.x, -d.z))
			tw.tween_property(h, "global_position", p, d.length() / 2.6)
		at = p
	tw.tween_interval(0.05)
	await tw.finished
	if not is_inside_tree() or run != _run or not is_instance_valid(h): return
	state.boarding = false
	state.stop = 0.0
	if not is_instance_valid(car) or not car.can_carry() or _flat(car.global_position, h.global_position) > (5.0 if ferry else 3.4):      # driven off without them
		h.play("wave")
		h.global_position = v3(state.from)
		return
	if not ferry: Audio.at("door", h.global_position)
	car.take_passenger(h)
	state.aboard = true
	if o.has("pace"):
		var L := _flat(v3(state.from), v3(state.to)) if ferry else 0.0
		var r := PackedVector3Array() if ferry else PackedVector3Array(City.route(v3(state.from), v3(state.to)))
		for q in range(1, r.size()): L += r[q].distance_to(r[q - 1])
		state.left_t = L / float(o.pace) + 30.0
	target = v3(state.to)

## Addresses in several districts. The time is enough for a sensible order, not for zigzagging.
func _load_parcels(o: Dictionary) -> void:
	var all: Array = []
	for i in 3: for j in range(1, 8): all.append([City.AV[i] - 9.0, 0.15, City.ST[j] + randf_range(30, 70)])
	all.shuffle()
	state.left = []
	for a in all:            # no two in the same street
		if state.left.size() < int(o.count) and state.left.all(func(b: Array) -> bool: return _flat(v3(a), v3(b)) > 90.0): state.left.append(a)
	state.count = state.left.size()
	var at: Vector3 = Game.player.global_position
	var rest: Array = state.left.duplicate()
	var L := 0.0
	while not rest.is_empty():
		rest.sort_custom(func(a: Array, b: Array) -> bool: return _flat(v3(a), at) < _flat(v3(b), at))
		var r := City.route(at, v3(rest[0]))
		for q in range(1, r.size()): L += r[q].distance_to(r[q - 1])
		at = v3(rest.pop_front())
	state.left_t = L / float(o.pace) + 24.0 * state.count
	Game.toast.emit("The map shows every address. You choose the order")

func _offer_parcel(a: Array) -> void:
	var e: Dictionary = Game.world.add_interact(v3(a), 2.6, tr("Hand over the parcel"), Callable(), func() -> bool: return not talking and Game.player.vehicle == null)
	e.fn = func() -> void:
		if active == "" or objective().type != "parcels": return
		Game.world.interact.erase(e)
		_points.erase(e)
		state.left = state.left.filter(func(b: Array) -> bool: return b != a)
		Game.stats.parcels = int(Game.stats.get("parcels", 0)) + 1
		Audio.ui("cash", -12)
		Game.player.human.play("wave")
		if state.left.is_empty():
			state.bonus = int(clampf(float(state.left_t), 0.0, 120.0) * 0.6)
			_next()
	_points.append(e)

## Places the map marks besides the next target.
func stops() -> Array:
	return state.left.map(func(a: Array) -> Vector3: return v3(a)) if active != "" and objective().type == "parcels" and state.has("left") else []

## The scanner beeps faster the closer Kai gets to the right crate.
func _scan(o: Dictionary, dt: float) -> void:
	var P: Vector3 = Game.player.global_position
	var area := v3(o.area)
	target = area if _flat(P, area) > float(o.area_r) else Vector3.INF
	target_r = 6.0
	var d := _flat(P, v3(o.crates[int(state.good)]))
	state.sig = clampi(int(100.0 - d * 1.05), 0, 100)
	_beep -= dt
	if _beep <= 0.0 and target == Vector3.INF:
		_beep = clampf(d * 0.035, 0.18, 2.2)
		Audio.ui("ui_ok", -14)

func _golden(o: Dictionary) -> bool:
	if not o.has("from"): return true
	return Game.clock >= o.from and Game.clock <= o.to if o.from < o.to else Game.clock >= o.from or Game.clock <= o.to

func _on_photo(from: Vector3, dir: Vector3) -> void:
	if active == "" or objective().type != "photo": return
	var o := objective()
	var look: bool = o.has("look")
	if _flat(from, v3(o.pos)) > o.r: Game.toast.emit("Stand inside the marker" if look else "Get closer to the end of the pier")
	elif not _golden(o): Game.toast.emit("Wait for nightfall" if look else "Wait for the golden hour")
	elif look and dir.dot((v3(o.look) - from).normalized()) < 0.90: Game.toast.emit("Point the camera at the subject")
	elif not look and dir.dot(Game.world._sun_dir) < 0.86: Game.toast.emit("Point the camera at the sun")
	else:
		var run := _run
		var at := step
		await get_tree().create_timer(0.6).timeout
		if is_inside_tree() and run == _run and step == at: _next()       # two quick photos count once

static func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func _next() -> void:
	step += 1
	while step < DATA[active].objectives.size() and DATA[active].objectives[step].get("if", state.get("choice")) != state.get("choice"): step += 1      # belongs to the other outcome
	if step >= DATA[active].objectives.size(): _complete()
	else: _enter_step(false)

func _complete() -> void:
	var id := active
	var d: Dictionary = DATA[id]
	var sum := int(d.reward) + int(state.get("bonus", 0))
	var end: Dictionary = d.get("outcomes", {}).get(state.get("choice", ""), {})
	sum += int(end.get("reward", 0))
	var again: bool = state.get("replay", false)
	var notes: Array = []
	if state.has("medal"): notes.append([tr(state.medal), true])
	for o in d.optional:
		var ok: bool = float(state.get("low", 100.0)) >= o.min if o.type == "no_damage" else mission_t <= o.limit
		notes.append([tr(o.text), ok])
		if ok: sum += int(o.reward)
	if again: sum = sum / 4
	Game.done[id] = int(Game.done.get(id, 0)) + 1
	if state.has("choice"): Game.choices[id] = state.choice
	Game.world.aftermath.apply(Game.choices.get("high_water", ""))
	_run += 1
	active = ""
	_place_npcs()
	if d.has("weather"):
		Game.lock_weather = false
		Game.set_weather(d.weather_after)
	Game.pay(sum)
	Game.hud.result(tr(d.title), sum, notes)
	completed.emit(id, sum)
	if int(Game.done[id]) == 1:
		for m in d.get("messages", []) + end.get("messages", []): Game.message.emit(m[0], tr(m[1]))
	_return_van()
	_harbour()
	_offer()
	if not Game.testing: Saves.save_game("autosave")

func fail(reason: String) -> void:
	var id := active
	if DATA[id].has("weather"): Game.lock_weather = false
	_run += 1
	_drop_rider()
	active = ""
	_place_npcs()
	Game.hud.banner(tr("Mission failed"), tr(reason))
	failed.emit(id, reason)
	_return_van()
	_harbour()
	_offer()

func abandon() -> void: if active != "" and not talking: fail("You called it off")

## Objective text for the HUD, including live counters.
func hud_text() -> String:
	if active == "": return ""
	var o := objective()
	var t := tr(o.text)
	match o.type:
		"warn": t += "  %d/%d" % [o.people.size() - state.left.size(), o.people.size()]
		"race":
			if is_instance_valid(_van) and Game.player.vehicle != _van: t = tr("Get back in the car")
			t += "  %d/%d   %s" % [int(state.i), o.points.size(), clock(state.t)]
		"search": if state.has("sig") and target == Vector3.INF: t += "   %s %d%%" % [tr("signal"), state.sig]
		"haul":
			if Game.player.vehicle != _van: t = tr("Get back in the van")
			t += "  %d/%d   %s %d%%   %s" % [int(state.at), state.drops.size(), tr("cargo"), roundi(state.cargo), clock(state.left_t)]
		"beacons": t += "  %d/%d   %s" % [state.lit.size(), Port.BEACONS.size(), clock(state.left_t)]
		"deliver": t += "   " + clock(state.left_t)
		"parcels": t += "  %d/%d   %s" % [int(state.count) - state.left.size(), int(state.count), clock(state.left_t)]
		"photo": if not _golden(o): t = tr(o.wait)
		"goto": if o.has("limit"): t += "   " + clock(state.left_t)
		"fare":
			if state.get("aboard", false):
				t = tr(o.get("drive", "Drive your passenger to the marker"))
				if Game.player.vehicle == null or Game.player.vehicle.passenger != rider: t = tr("Get back in the boat") if o.get("boat", false) else tr("Get back in the car")
			elif not _can_drive(Game.player, o.get("boat", false)): t = tr("You need a boat with a free seat") if o.get("boat", false) else tr("You need a car with a free seat")
			if int(o.get("count", 1)) > 1: t += "  %d/%d" % [int(state.at), int(o.count)]
			if state.has("left_t"): t += "   " + clock(state.left_t)
	return t

static func clock(s: float) -> String: return "%d:%04.1f" % [int(s) / 60, fmod(maxf(s, 0.0), 60.0)]

func gps_target() -> Vector3:
	if waypoint != Vector3.INF: return waypoint
	if target != Vector3.INF: return target
	return Vector3.INF

func _draw_marker() -> void:
	var t := target if target != Vector3.INF else waypoint
	if waypoint != Vector3.INF and _flat(Game.player.global_position, waypoint) < 12.0:
		waypoint = Vector3.INF
		Game.toast.emit("You have arrived")
	_marker.visible = t != Vector3.INF and not talking
	if _marker.visible:
		(_marker.material_override as ShaderMaterial).set_shader_parameter("gain", 2.4 if Settings.v.high_vis else 1.0)
		var r := maxf(target_r * 0.8, 0.9) if t == target else 3.0
		var d := _flat(Game.player.global_position, t)
		var h := clampf(d * 0.10, 1.6, 26.0)
		_marker.scale = Vector3(minf(r, 7.0), h, minf(r, 7.0))
		_marker.global_position = Vector3(t.x, maxf(City.ground_h(t), City.SEA) + h * 0.5, t.z)

class_name Missions
extends Node3D
## Data-driven mission framework: givers, objectives, optional goals, dialogue staging, timers, rewards, save/restore.
signal started(id: String)
signal step_changed(id: String, step: int)
signal completed(id: String, reward: int)
signal failed(id: String, reason: String)
signal line_shown(who: String, text: String)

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
var _people: Array = []
var _points: Array = []      ## active interact entries owned by missions
var _marker: MeshInstance3D
var _givers := {}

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
	_clear()
	active = ""
	Game.player.photo_taken.connect(_on_photo)
	_place_npcs()
	var id := String(saved.get("id", ""))
	if DATA.has(id):
		active = id
		step = clampi(int(saved.get("step", 0)), 0, DATA[id].objectives.size() - 1)
		mission_t = float(saved.get("t", 0.0))
		state = saved.get("state", {})
		if DATA[id].has("weather"):
			Game.set_weather(DATA[id].weather, true)
			Game.lock_weather = true
		_enter_step(true)
	else: _offer()

func to_dict() -> Dictionary:
	return {"id": active, "step": step, "t": mission_t, "state": state} if active != "" else {}

func stop() -> void:
	_clear()
	active = ""
	talking = false
	target = Vector3.INF
	waypoint = Vector3.INF
	_marker.visible = false

func _clear() -> void:
	for p in _points: Game.world.interact.erase(p)
	_points.clear()
	for h in _people: if is_instance_valid(h): h.queue_free()
	_people.clear()

func _place_npcs() -> void:
	Game.world.peds.npc("nadia", v3(DATA.first_light.pos), -PI / 2)
	Game.world.peds.npc("rex", v3(DATA.checkpoint_coast.pos), -PI / 2)

func available(id: String) -> bool:
	var d: Dictionary = DATA[id]
	if Game.done.has(id) and not d.get("repeat", false): return false
	return not d.has("needs") or Game.done.has(d.needs)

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
			# story missions take priority over repeatable ones
			if not by.has(g) or DATA[by[g]].get("repeat", false): by[g] = id
	_givers = by
	for g in by:
		var id: String = by[g]
		var off := Vector3(1.5, 0, 0)
		_points.append(Game.world.add_interact(v3(DATA[id].pos) + off, 2.4, "%s: %s" % [tr(DATA[id].title), tr("start mission")], start.bind(id), func() -> bool: return not talking and active == ""))

func start(id: String) -> void:
	if active != "" or not DATA.has(id): return
	_clear()
	active = id
	step = 0
	state = {}
	mission_t = 0.0
	if DATA[id].has("weather"):
		Game.set_weather(DATA[id].weather)
		Game.lock_weather = true
	started.emit(id)
	Game.hud.banner(tr(DATA[id].title), tr(DATA[id].desc))
	Audio.ui("notify")
	_enter_step(false)
	if objective().type == "talk": _talk()

func _car_health() -> float:
	return Game.player.vehicle.health if Game.player and Game.player.vehicle else 100.0

func _enter_step(restored: bool) -> void:
	_clear()
	var o := objective()
	if not restored:
		var keep := {}
		for k in ["low", "missed"]: if state.has(k): keep[k] = state[k]
		state = keep
	target = Vector3.INF
	target_r = float(o.get("r", 1.2))
	match o.type:
		"talk":
			var p := v3(o.get("pos", DATA[active].pos))
			target = p + Vector3(1.4, 0, 0)
			_points.append(Game.world.add_interact(target, 2.4, tr(o.text), _talk, func() -> bool: return not talking))
		"goto": target = v3(o.pos)
		"photo": target = v3(o.pos)
		"warn":
			if not state.has("left"):
				state.left = []
				for q in o.people.size(): state.left.append(q)
			for q in o.people.size(): if _has(state.left, q): _spawn_person(q, o)
		"race":
			if not state.has("i"): state.i = 0; state.t = 0.0
		"deliver":
			if not state.has("to"):
				var i := randi_range(1, 3)
				var j := randi_range(1, 6)
				state.to = [City.AV[i] - 9.0, 0.15, City.ST[j] + randf_range(30, 70)]
				var L := 0.0
				var r := City.route(Game.player.global_position, v3(state.to))
				for q in range(1, r.size()): L += r[q].distance_to(r[q - 1])
				state.left_t = L / 9.0 + 30.0
				Game.message.emit("Nadia", tr("Order for") + " " + City.street_name(v3(state.to)) + ", " + tr(City.district(v3(state.to))))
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
	var id := active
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
			if not is_inside_tree() or active != id: return
			t -= get_process_delta_time()
	Game.hud.hide_line()
	Game.hud.cinema(false)
	npc.play("idle")
	npc.rotation.y = -PI / 2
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
	if P.vehicle: state.low = minf(float(state.get("low", 100.0)), P.vehicle.health)
	match o.type:
		"enter": if P.vehicle: _next()
		"goto":
			if _flat(P.global_position, target) < target_r and (P.vehicle or not o.get("vehicle", false)): _next()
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
			target_r = 7.0
			if int(state.i) > 0: state.t += dt
			if state.t > float(o.limit): fail("Out of time")
			elif P.vehicle and _flat(P.global_position, target) < 9.0:
				state.i = int(state.i) + 1
				Audio.ui("ui_ok", -4)
				if int(state.i) >= o.points.size():
					var medal := "Gold" if state.t < o.gold else ("Silver" if state.t < o.silver else "Bronze")
					var best: float = Game.stats.get("race_best", 9999.0)
					if state.t < best: Game.stats.race_best = state.t
					state.bonus = {"Gold": 150, "Silver": 60, "Bronze": 0}[medal]
					state.medal = medal
					_next()
		"deliver":
			state.left_t -= dt
			if state.left_t < 0.0: fail("The order went cold")
			elif _flat(P.global_position, target) < target_r + (3.0 if P.vehicle else 0.0): _next()

func _golden(o: Dictionary) -> bool: return Game.clock >= o.from and Game.clock <= o.to

func _on_photo(from: Vector3, dir: Vector3) -> void:
	if active == "" or objective().type != "photo": return
	var o := objective()
	if _flat(from, v3(o.pos)) > o.r: Game.toast.emit("Get closer to the end of the pier")
	elif not _golden(o): Game.toast.emit("Wait for the golden hour")
	elif dir.dot(Game.world._sun_dir) < 0.86: Game.toast.emit("Point the camera at the sun")
	else:
		await get_tree().create_timer(0.6).timeout
		if active != "" and objective().type == "photo": _next()

static func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func _next() -> void:
	step += 1
	if step >= DATA[active].objectives.size(): _complete()
	else: _enter_step(false)

func _complete() -> void:
	var id := active
	var d: Dictionary = DATA[id]
	var sum := int(d.reward) + int(state.get("bonus", 0))
	var notes: Array = []
	if state.has("medal"): notes.append([tr(state.medal), true])
	for o in d.optional:
		var ok: bool = float(state.get("low", 100.0)) >= o.min if o.type == "no_damage" else mission_t <= o.limit
		notes.append([tr(o.text), ok])
		if ok: sum += int(o.reward)
	Game.done[id] = int(Game.done.get(id, 0)) + 1
	active = ""
	if d.has("weather"):
		Game.lock_weather = false
		Game.set_weather(d.weather_after)
	Game.pay(sum)
	Game.hud.result(tr(d.title), sum, notes)
	completed.emit(id, sum)
	if id == "first_light":
		Game.message.emit("Rex", tr("Heard about the photo. Come by the garage when you want to drive something properly."))
		Game.message.emit("Nadia", tr("The sky is turning green. Can you come to the café?"))
	elif id == "storm_warning": Game.message.emit("Nadia", tr("Lifeguards say hi. I have deliveries if you want steady cash."))
	_offer()
	if not Game.testing: Saves.save_game("autosave")

func fail(reason: String) -> void:
	var id := active
	if DATA[id].has("weather"): Game.lock_weather = false
	active = ""
	Game.hud.banner(tr("Mission failed"), tr(reason))
	failed.emit(id, reason)
	_offer()

func abandon() -> void: if active != "" and not talking: fail("You called it off")

## Objective text for the HUD, including live counters.
func hud_text() -> String:
	if active == "": return ""
	var o := objective()
	var t := tr(o.text)
	match o.type:
		"warn": t += "  %d/%d" % [o.people.size() - state.left.size(), o.people.size()]
		"race": t += "  %d/%d   %s" % [int(state.i), o.points.size(), clock(state.t)]
		"deliver": t += "   " + clock(state.left_t)
		"photo": if not _golden(o): t = tr(o.wait)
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
		_marker.global_position = Vector3(t.x, City.ground_h(t) + h * 0.5, t.z)

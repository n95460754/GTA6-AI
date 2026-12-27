class_name Fishing
extends Node3D
## Optional pastime: cast from the pier, the docks or the quay, wait for a bite, strike and reel without breaking the line.
## The catch goes into a cool box and is sold at the Fish Market.
const SPOTS := [[Vector3(126.7, 0.35, 147.4), -PI / 2], [Vector3(80.0, 0.35, 153.1), PI], [Vector3(107.2, 0.0, -34.0), -PI / 2], [Vector3(372.8, 0.0, -44.0), PI / 2], [Vector3(43.1, 0.15, 553.0), -PI / 2]]
const MARKET := Vector3(-255.6, 0.15, 445.0)
## name, smallest and largest in kg, dollars per kg, how common, when
const FISH := [["Bay mullet", 0.3, 1.4, 6.0, 5.0, ""], ["Silver snapper", 0.4, 2.4, 8.0, 4.0, ""], ["Painted grouper", 2.0, 9.0, 8.0, 1.2, ""], ["Moon bonefish", 1.0, 4.0, 13.0, 3.0, "night"], ["Storm jack", 2.0, 7.5, 11.0, 3.0, "rain"], ["Old boot", 0.6, 0.9, 0.0, 0.6, ""]]
var on := false
var state := ""                ## cast, wait, bite, fight, land
var touch := false             ## the touch button is held
var tension := 0.0
var progress := 0.0
var fish: Array = []           ## name, kg, dollars
var spot: Array = []
var sold := 0
var R := RandomNumberGenerator.new()
var _t := 0.0
var _was := false
var _swim := 0.0
var _rod: Node3D
var _tip: Node3D
var _line: MeshInstance3D
var _float: MeshInstance3D
var _catch: Node3D
var _bar: Control
var _at := Vector3.ZERO
var _reel := AudioStreamPlayer3D.new()

func setup() -> void:
	R.randomize()
	for s in SPOTS: Game.world.add_interact(s[0], 1.9, "Fish here", start.bind(s), func() -> bool: return not on and not Game.player.swimming and Game.wx[3] < 0.95)
	Game.world.add_interact(MARKET, 2.8, "Sell your catch", sell, func() -> bool: return int(Game.stats.get("cooler", 0)) > 0)
	_reel.stream = Audio.stream("reel", true)
	_reel.bus = "SFX"
	_reel.unit_size = 4.0
	add_child(_reel)
	_line = MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.006, 0.006, 1.0)
	lm.material = Mats.std(Color(0.9, 0.92, 0.95), 0.4)
	_line.mesh = lm
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	_float = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.07
	fm.height = 0.18
	fm.radial_segments = 12
	fm.rings = 6
	fm.material = Mats.std(Color(0.95, 0.20, 0.10), 0.35)
	_float.mesh = fm
	add_child(_float)
	_line.visible = false
	_float.visible = false

func start(s: Array) -> void:
	var P: Player = Game.player
	if on or P.vehicle or P.swimming: return
	on = true
	spot = s
	P.set_crouch(false)
	P.global_position = s[0] + Vector3.UP * 0.02
	P.velocity = Vector3.ZERO
	P.rotation.y = s[1]
	P.yaw = s[1]
	P.pitch = -0.16
	P._busy = true
	_make_rod(P)
	Game.toast.emit("Move to stop fishing")
	_cast()

func stop() -> void:
	if not on: return
	on = false
	state = ""
	touch = false
	if is_instance_valid(Game.player):
		Game.player._busy = false
		Game.player.human.play("idle")
	for n in [_rod, _catch, _bar]: if is_instance_valid(n): n.queue_free()
	_line.visible = false
	_float.visible = false
	_reel.stop()

func _make_rod(P: Player) -> void:
	_rod = BoneAttachment3D.new()
	_rod.bone_name = "hand_r"
	P.human.skel.add_child(_rod)
	var stick := Node3D.new()
	stick.top_level = true
	_rod.add_child(stick)
	for q in [[0.018, 0.022, 0.42, 0.0, Color(0.25, 0.15, 0.09)], [0.009, 0.014, 1.1, 0.72, Color(0.08, 0.10, 0.12)], [0.004, 0.009, 1.1, 1.8, Color(0.75, 0.30, 0.12)]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2]
		c.radial_segments = 8
		c.rings = 1
		c.material = Mats.std(q[4], 0.4)
		mi.mesh = c
		mi.position.y = q[3]
		stick.add_child(mi)
	var spool := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.045
	sm.bottom_radius = 0.045
	sm.height = 0.06
	sm.radial_segments = 16
	sm.material = Mats.std(Color(0.7, 0.7, 0.72), 0.3, 0.6)
	spool.mesh = sm
	spool.rotation.z = PI / 2
	spool.position = Vector3(0, 0.16, 0.06)
	stick.add_child(spool)
	_tip = Node3D.new()
	_tip.position.y = 2.35
	stick.add_child(_tip)

func _cast() -> void:
	var P: Player = Game.player
	state = "cast"
	_t = 0.0
	if is_instance_valid(_catch): _catch.queue_free()
	P.human.play("cast", 1.0, 0.15)
	Audio.at("cast", P.global_position + Vector3.UP, -8.0)
	_at = P.global_position - P.global_basis.z * R.randf_range(7.5, 11.0) + P.global_basis.x * R.randf_range(-1.5, 1.5)

## Fish that bite at this hour and in this weather.
func pick() -> Array:
	var pool: Array = []
	var sum := 0.0
	for f in FISH:
		if f[5] == "night" and Game.night_amount() < 0.4 or f[5] == "rain" and Game.wx[1] < 0.2: continue
		pool.append(f)
		sum += f[4]
	var r := R.randf() * sum
	for f in pool:
		r -= f[4]
		if r <= 0.0 or f == pool[-1]:
			var kg := snappedf(lerpf(f[1], f[2], pow(R.randf(), 1.8)), 0.1)
			return [f[0], kg, roundi(kg * f[3])]
	return []

func text() -> String:
	match state:
		"wait": return tr("Waiting for a bite")
		"bite": return "[%s]  %s" % [Game.hud.key("interact"), tr("Strike!")]
		"fight": return "[%s]  %s" % [Game.hud.key("interact"), tr("Hold to reel, let go when the line is tight")]
	return ""

func _process(dt: float) -> void:
	if not on: return
	var P: Player = Game.player
	if not is_instance_valid(P): return
	if P.vehicle or P.swimming or P.global_position.distance_to(spot[0]) > 1.0 or Game.world.missions.talking: return stop()
	if P.frozen: return           # phone, map or menu: the fish waits as well
	if state != "cast" and (Input.get_vector("left", "right", "fwd", "back") + P.touch_move).length() > 0.6: return stop()
	var held: bool = touch or Input.is_action_pressed("interact")
	var hit := held and not _was
	_was = held
	_t += dt
	match state:
		"cast":
			if _t > 0.95:
				state = "wait"
				_t = -R.randf_range(3.0, 11.0) * (0.7 if Game.wx[1] > 0.2 else 1.0)
				P.human.play("fish")
				Audio.at("plop", _at, -12.0, 1.2)
		"wait":
			if hit: return _lost("Too early")
			if _t > 0.0:
				state = "bite"
				_t = 0.0
				fish = pick()
				Audio.at("plop", _at, -2.0)
				Input.vibrate_handheld(60)
		"bite":
			if hit:
				state = "fight"
				_t = 0.0
				tension = 0.35
				progress = 0.30
				P.human.play("reel")
				_show_bar()
			elif _t > 1.4: _lost("It got away")
		"fight": fight(held, dt)
		"land":
			if _t > 2.6: _cast()
	_draw_line(P)

## The heart of it: reeling raises the tension, and so does every run of the fish.
func fight(held: bool, dt: float) -> void:
	var kg: float = fish[1]
	var run := maxf(0.0, sin(_t * (1.1 + 1.0 / (kg + 0.5))) + 0.35 * sin(_t * 2.7)) * clampf(0.25 + kg * 0.085, 0.25, 0.95)
	tension = clampf(tension + (0.50 + run * 0.55 if held else -0.75 + run * 0.35) * dt, 0.0, 1.0)
	progress += ((0.24 - run * 0.12) / (1.0 + kg * 0.16) if held else -0.035 - run * 0.06) * dt
	if held != _reel.playing:
		if held: _reel.play()
		else: _reel.stop()
	_reel.pitch_scale = 0.8 + tension * 0.7
	if is_instance_valid(_bar): _bar.queue_redraw()
	if tension >= 1.0: _lost("The line broke")
	elif progress <= 0.0: _lost("It got away")
	elif progress >= 1.0: _land()

func _lost(why: String) -> void:
	Game.toast.emit(why)
	_reel.stop()
	if is_instance_valid(_bar): _bar.queue_free()
	fish = []
	_cast()

func _land() -> void:
	state = "land"
	_t = 0.0
	_reel.stop()
	if is_instance_valid(_bar): _bar.queue_free()
	Game.player.human.play("fish")
	Audio.at("splash", _at, -14.0, 1.5)
	if fish[2] > 0:
		Game.stats.cooler = int(Game.stats.get("cooler", 0)) + 1
		Game.stats.cooler_value = int(Game.stats.get("cooler_value", 0)) + int(fish[2])
		Game.stats.fish = int(Game.stats.get("fish", 0)) + 1
		var best: bool = fish[1] > float(Game.stats.get("fish_best", 0.0))
		if best: Game.stats.fish_best = fish[1]
		Game.toast.emit("%s   %.1f kg%s" % [tr(fish[0]), fish[1], "   " + tr("Your biggest so far!") if best else ""])
	else: Game.toast.emit("%s. %s" % [tr(fish[0]), tr("Somebody has one cold foot.")])
	_catch = _fish_model()
	add_child(_catch)

func sell() -> void:
	var n := int(Game.stats.get("cooler", 0))
	var v := int(Game.stats.get("cooler_value", 0))
	if n <= 0: return
	Game.stats.cooler = 0
	Game.stats.cooler_value = 0
	Game.pay(v)
	Game.toast.emit("%s ×%d   +$%d" % [tr("Sold"), n, v])

func _fish_model() -> Node3D:
	var n := Node3D.new()
	var boot: bool = fish[2] == 0
	var s := 0.09 + pow(fish[1], 0.36) * 0.11
	var col: Color = {"Bay mullet": Color(0.55, 0.62, 0.66), "Silver snapper": Color(0.86, 0.60, 0.55), "Painted grouper": Color(0.75, 0.42, 0.20), "Moon bonefish": Color(0.72, 0.80, 0.92), "Storm jack": Color(0.30, 0.46, 0.60), "Old boot": Color(0.16, 0.11, 0.08)}[fish[0]]
	var m := Mats.std(col, 0.25 if not boot else 0.9, 0.25 if not boot else 0.0)
	var add := func(mesh: Mesh, at: Vector3, sc: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		mesh.surface_set_material(0, mat) if mesh is ArrayMesh else mesh.set("material", mat)
		mi.mesh = mesh
		mi.position = at
		mi.scale = sc
		n.add_child(mi)
	if boot:
		add.call(BoxMesh.new(), Vector3(0, -0.14, 0), Vector3(0.10, 0.26, 0.11), m)
		add.call(BoxMesh.new(), Vector3(0, -0.27, 0.07), Vector3(0.10, 0.09, 0.26), m)
	else:                          # hangs head up on the line
		add.call(SphereMesh.new(), Vector3(0, -s, 0), Vector3(s * 0.42, s * 2.0, s * 0.85), m)
		var fin := PrismMesh.new()
		add.call(fin, Vector3(0, -s * 2.05, 0), Vector3(s * 0.08, s * 0.55, s * 0.9), m)
		n.get_child(1).rotation.y = PI / 2
		n.get_child(1).scale = Vector3(s * 0.9, s * 0.55, s * 0.08)
		var dorsal := PrismMesh.new()
		add.call(dorsal, Vector3(0, -s * 0.95, -s * 0.45), Vector3(s * 0.8, s * 0.3, s * 0.05), m)
		n.get_child(2).rotation = Vector3(0, PI / 2, PI / 2)
		for x in [-1.0, 1.0]: add.call(SphereMesh.new(), Vector3(x * s * 0.15, -s * 0.33, s * 0.08), Vector3.ONE * s * 0.10, Mats.std(Color(0.02, 0.02, 0.02), 0.1))
	return n

func _draw_line(P: Player) -> void:
	if not is_instance_valid(_rod): return
	var hand: Vector3 = _rod.global_position
	var lift := {"cast": 0.55, "wait": 0.62, "bite": 0.62, "fight": 1.02, "land": 1.12}[state] as float
	if state == "cast": lift = lerpf(2.1, 0.35, smoothstep(0.42, 0.70, _t)) if _t > 0.2 else lerpf(0.62, 2.1, _t / 0.2)
	var d := -P.global_basis.z * cos(lift) + Vector3.UP * sin(lift)
	var stick: Node3D = _rod.get_child(0)
	stick.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d)), hand)
	var tip := _tip.global_position
	var to := _at
	to.y = Game.world.water_height(_at) + 0.03
	match state:
		"cast":
			var k := smoothstep(0.55, 0.95, _t)
			to = tip.lerp(to, k) + Vector3.UP * sin(k * PI) * 1.6
			if _t < 0.55: to = tip + Vector3.DOWN * 0.5
		"bite": to.y -= 0.10 + 0.05 * sin(_t * 40.0)
		"fight":
			_swim += get_process_delta_time() * (1.0 + tension)
			to = to.lerp(P.global_position - P.global_basis.z * 2.6, clampf(progress, 0.0, 1.0) * 0.9)
			to += P.global_basis.x * sin(_swim * 1.7) * 1.8 * (1.0 - progress * 0.7)
			to.y = Game.world.water_height(to) - 0.08
		"land":
			to = tip + Vector3.DOWN * lerpf(1.9, 0.95, smoothstep(0.0, 0.5, _t))
			if is_instance_valid(_catch):
				_catch.global_position = to
				_catch.rotation = Vector3(0, P.rotation.y + 0.5 * sin(_t * 3.0), 0.12 * sin(_t * 9.0) * maxf(0.0, 1.5 - _t))
	_float.visible = state != "land"
	_float.global_position = to
	_line.visible = true
	var v := to - tip
	_line.global_position = tip + v * 0.5
	if v.length() > 0.02:
		_line.global_basis = Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(1, 1, v.length()))

func _show_bar() -> void:
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.custom_minimum_size = Vector2(320, 62)
	_bar.offset_left = -160
	_bar.offset_right = 160
	_bar.offset_top = -218
	_bar.offset_bottom = -156
	Game.hud.play.add_child(_bar)
	_bar.draw.connect(func() -> void:
		var f := UI.font("Inter_700")
		for q in [[0.0, tr("Line"), tension, UI.CORAL if tension > 0.75 else (UI.SUN if tension > 0.5 else UI.TEAL)], [32.0, tr("Catch"), progress, UI.SAND]]:
			_bar.draw_rect(Rect2(0, q[0], 320, 26), Color(0.02, 0.03, 0.05, 0.62))
			_bar.draw_rect(Rect2(76, q[0] + 9, 234, 8), Color(1, 1, 1, 0.12))
			_bar.draw_rect(Rect2(76, q[0] + 9, 234 * clampf(q[2], 0.0, 1.0), 8), q[3])
			_bar.draw_string(f, Vector2(9, q[0] + 18), q[1], HORIZONTAL_ALIGNMENT_LEFT, 64, 13, UI.SAND))

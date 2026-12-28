class_name MapView
extends Control
## Vector map used for the minimap (heading-up) and the full map (north-up, pan, zoom, waypoint).
var mini := true
var zoom := 1.15
var center := Vector2.ZERO      ## world x,z when not following
var _drag := false
var _moved := 0.0
var route := PackedVector3Array()
var _rt := 0.0

func _ready() -> void:
	clip_contents = true
	if not mini:
		focus_mode = Control.FOCUS_ALL
		var P: Node3D = Game.player
		center = Vector2(P.global_position.x, P.global_position.z)

static func m(p: Vector3) -> Vector2: return Vector2(-p.x, -p.z)

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(Game.player): return
	_rt -= dt
	if _rt < 0.0:
		_rt = 0.4
		var t: Vector3 = Game.world.missions.gps_target()
		route = (PackedVector3Array([Game.player.global_position, t]) if Game.player.vehicle is Boat else City.route(Game.player.global_position, t)) if t != Vector3.INF and t.distance_to(Game.player.global_position) > 14.0 else PackedVector3Array()
	if not mini:
		var pan := Input.get_vector("look_l", "look_r", "look_u", "look_d") + Input.get_vector("left", "right", "fwd", "back")
		center -= pan * dt * 260.0 / zoom
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if mini: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = minf(5.0, zoom * 1.15)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = maxf(0.6, zoom / 1.15)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_drag = true
				_moved = 0.0
			else:
				_drag = false
				if _moved < 8.0: _pin(e.position)
	elif e is InputEventMouseMotion and _drag:
		center += e.relative / zoom
		_moved += e.relative.length()
	elif e.is_action_pressed("ui_accept"): _pin(size * 0.5)

func _pin(at: Vector2) -> void:
	var w := center - (at - size * 0.5) / zoom
	var ms: Missions = Game.world.missions
	var p := Vector3(clampf(w.x, -415, 860), 0, clampf(w.y, -405, 605))
	ms.waypoint = Vector3.INF if ms.waypoint != Vector3.INF and ms.waypoint.distance_to(p) < 14.0 / zoom + 6.0 else p
	Audio.ui("ui_ok", -8)
	_rt = 0.0

func _draw() -> void:
	if not is_instance_valid(Game.player): return
	var P: Player = Game.player
	var pp := P.global_position
	var hc: bool = Settings.v.contrast_hud
	var land := Color(0.13, 0.15, 0.17) if not hc else Color.BLACK
	var road := Color(0.42, 0.45, 0.49) if not hc else Color(0.85, 0.85, 0.85)
	var rot := P.yaw + PI if mini else 0.0
	var z := zoom * (0.72 if mini and P.vehicle else 1.0)
	var c := m(pp) if mini else Vector2(-center.x, -center.y)
	var xf := Transform2D(rot, size * 0.5) * Transform2D(0, Vector2(z, z), 0, Vector2.ZERO) * Transform2D(0, -c)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.25, 0.33) if not hc else Color(0, 0.1, 0.25))
	draw_set_transform_matrix(xf)
	draw_rect(Rect2(-62, -760, 1400, 1280), Color(0.76, 0.67, 0.50) if not hc else Color(0.5, 0.45, 0.3))
	draw_rect(Rect2(-9, -760, 1400, 1280), land)
	draw_rect(Rect2(3, -City.ZN, 414, City.ZN - City.ZS), road)
	var sea := Color(0.07, 0.25, 0.33) if not hc else Color(0, 0.1, 0.25)
	draw_rect(Rect2(-90, -City.ZN, 81, City.ZN - 410), sea)
	draw_rect(Rect2(-Port.QUAY_X, -City.ZN, Port.QUAY_X + 3, City.ZN - 410), Color(0.34, 0.36, 0.38) if not hc else Color(0.3, 0.3, 0.3))
	var tint := [Color(0.24, 0.20, 0.22), Color(0.25, 0.23, 0.18), Color(0.19, 0.21, 0.26), Color(0.18, 0.24, 0.19)]
	for i in 4:
		for j in City.NJ - 1: draw_rect(Rect2(17 + i * 100, -593 + j * 100, 86, 86), (tint[i] if j > 1 else Color(0.21, 0.23, 0.27)) if not hc else Color(0.1, 0.1, 0.1))
	draw_rect(Rect2(-128, -City.PIER_Z - 4, 119, 8), Color(0.62, 0.50, 0.38))
	# Lantern Key, its ring road, the bridge and the docks
	draw_colored_polygon(_isle(18.0), Color(0.76, 0.67, 0.50) if not hc else Color(0.5, 0.45, 0.3))
	draw_colored_polygon(_isle(0.0), land)
	draw_rect(Rect2(-643, 17, 166, 166), Color(0.25, 0.20, 0.17) if not hc else Color(0.1, 0.1, 0.1))
	for e in Key.EDGES: draw_line(m(Key.node(e[0])), m(Key.node(e[1])), road, 14.0)
	for n in Key.NODES: draw_rect(Rect2(m(n) - Vector2(7, 7), Vector2(14, 14)), road)
	for d in Key.DOCKS: draw_line(Vector2(-d.a, -d.z), Vector2(-d.b, -d.z), Color(0.62, 0.50, 0.38), 4.0)
	if route.size() > 1:
		var pts := PackedVector2Array()
		for q in route: pts.append(m(q))
		draw_polyline(pts, UI.INK, 9.0 / z)
		draw_polyline(pts, UI.CORAL, 5.0 / z)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not mini:
		var f := UI.font("Oswald_500")
		for i in 5: draw_string(f, xf * Vector2(12 + i * 100, -612), tr(City.AV_NAMES[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.MUTE)
		for i in 4: draw_string(f, xf * Vector2(28 + i * 100, 8), tr(City.DISTRICTS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UI.SAND, 0.75))
	if not mini: draw_string(UI.font("Oswald_500"), xf * Vector2(28, -492), tr(City.PORT), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UI.SAND, 0.75))
	if not mini: draw_string(UI.font("Oswald_500"), xf * Vector2(-650, 205), tr(Key.NAME), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(UI.SAND, 0.75))
	var ms: Missions = Game.world.missions
	for d in Key.DOCKS: _icon(xf, Vector3(d.b, 0, d.z), "B", Color(0.45, 0.78, 0.95))
	var left: Variant = Game.world.harbour.used
	if is_instance_valid(left) and P.vehicle != left: _icon(xf, left.global_position, "B", Color.WHITE)
	_icon(xf, City.BOUTIQUE, "T", UI.TEAL)
	_icon(xf, City.CLINIC, "+", Color(0.35, 0.95, 0.80))
	_icon(xf, City.MOTORS, "M", UI.SUN)
	for p in ms.stops(): _icon(xf, p, "P", UI.CORAL)
	_icon(xf, City.HOME, "H", UI.SUN)
	_icon(xf, City.GARAGE, "G", UI.SUN)
	_icon(xf, Vector3(98, 0, 151), "R", Color(0.7, 0.8, 1.0))
	if ms.active == "":
		for g in ms._givers: _icon(xf, Missions.v3(Missions.DATA[ms._givers[g]].pos), "!", UI.CORAL, true)
	if is_instance_valid(Game.world.traffic.owned_car): _icon(xf, Game.world.traffic.owned_car.global_position, "C", Color.WHITE)
	if ms.target != Vector3.INF: _icon(xf, ms.target, "", UI.CORAL, true)
	if ms.waypoint != Vector3.INF: _icon(xf, ms.waypoint, "", UI.SUN, true)
	var a := xf * m(pp)
	var r := 0.0 if mini else P.yaw * -1.0 - PI
	if mini: r = -(P.rotation.y - P.yaw) if P.vehicle == null else -wrapf(P.vehicle.global_rotation.y - P.yaw, -PI, PI)
	else: r = -(P.rotation.y if P.vehicle == null else P.vehicle.global_rotation.y) + PI
	draw_set_transform(a, r, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -11), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]), UI.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(5.5, 5.5), Vector2(0, 2.5), Vector2(-5.5, 5.5)]), Color.WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if mini:
		var n := size * 0.5 + Vector2(0, -1).rotated(rot) * (size.x * 0.5 - 12.0)
		draw_string(UI.font("Inter_700"), n + Vector2(-5, 5), tr("N"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.SAND)

static var _shape := {}
## Outline of the island at a given distance from the plateau, in map space.
static func _isle(d: float) -> PackedVector2Array:
	if not _shape.has(d):
		var o := PackedVector2Array()
		for q in 72:
			var v := Vector2.from_angle(q * TAU / 72.0)
			var r := 60.0
			while Key.edge(Key.MID.x + v.x * r, Key.MID.z + v.y * r) < d: r += 1.5
			o.append(m(Key.MID + Vector3(v.x, 0, v.y) * r))
		_shape[d] = o
	return _shape[d]

func _icon(xf: Transform2D, p: Vector3, t: String, col: Color, stick := false) -> void:
	var a := xf * m(p)
	var R := size.x * 0.5 - 12.0
	if mini:
		var d := a - size * 0.5
		if d.length() > R:
			if not stick: return
			a = size * 0.5 + d.normalized() * R
	draw_circle(a, 9.0 if t != "" else 7.0, UI.INK)
	draw_circle(a, 7.5 if t != "" else 5.5, col)
	if t != "": draw_string(UI.font("Inter_700"), a + Vector2(-8, 4.5), t, HORIZONTAL_ALIGNMENT_CENTER, 16, 12, UI.INK)

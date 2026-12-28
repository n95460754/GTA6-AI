extends Node3D
## Boats at the docks, the boat the player left somewhere, and leisure boats crossing the bay.
const TINTS := [Color(0.72, 0.10, 0.07), Color(0.03, 0.34, 0.38), Color(0.90, 0.48, 0.07), Color(0.05, 0.16, 0.42), Color(0.80, 0.62, 0.10), Color(0.32, 0.06, 0.20)]
## Loops the leisure boats sail, clear of docks, pier, columns and the ship channel.
const LAPS := [
	{"kind": "skimmer", "v": 9.0, "pts": [Vector2(225, -190), Vector2(225, -20), Vector2(200, 90), Vector2(260, 190), Vector2(330, 110), Vector2(240, 0), Vector2(240, -180), Vector2(300, -280), Vector2(190, -290)]},
	{"kind": "barnacle", "v": 4.2, "pts": [Vector2(150, 70), Vector2(170, 230), Vector2(230, 320), Vector2(330, 250), Vector2(310, 60), Vector2(212, -20), Vector2(212, -200), Vector2(130, -260), Vector2(150, -170), Vector2(218, -130), Vector2(218, -20)]},
]
var berths: Array = []
var boats: Array = []        ## one per berth, null while nobody is near
var used: Boat               ## the boat the player drove last
var sailors: Array = []      ## {body, curve, at, v, spec, vis, wake}
var enabled := true
var _t := 0.0

func _ready() -> void:
	berths = Key.berths()
	boats.resize(berths.size())
	for q in LAPS.size(): _sailor(q)
	for d in Key.DOCKS: Game.world.add_interact(Vector3(d.a + signf(d.b - d.a) * 10.0, Key.DOCK_Y, d.z), 1.6, "Repaint your boat ($30)", repaint, func() -> bool: return can_paint())

## The boat used last, tied up or drifting close to the paint locker on the dock.
func can_paint() -> bool:
	return is_instance_valid(used) and used.driver == null and used.global_position.distance_to(Game.player.global_position) < 90.0

func repaint() -> void:
	if not can_paint() or not Game.pay(-30): return
	var n := 0
	for q in TINTS.size(): if TINTS[q].is_equal_approx(used.paint): n = q + 1
	used.set_paint(TINTS[n % TINTS.size()])
	Audio.at("door", used.global_position, -14.0, 1.6)
	Game.toast.emit("Fresh paint on the hull")

func clear() -> void:
	for q in boats.size():
		if is_instance_valid(boats[q]): boats[q].queue_free()
		boats[q] = null
	if is_instance_valid(used): used.queue_free()
	used = null

func free_berth(near: Vector3, ignore: Boat = null) -> Transform3D:
	var best: Transform3D = berths[0][0]
	var bd := INF
	var spots := berths.duplicate()
	for d in Key.DOCKS:               # room for guests off the end of the dock
		var out := signf(d.b - d.a)
		for q in 3: spots.append([Transform3D(Basis(Vector3.UP, -PI / 2 * out), Vector3(d.b + out * 8.0, City.SEA, d.z + (q - 1) * 8.0)), ""])
	for b in spots:
		var d: float = b[0].origin.distance_to(near)
		if d < bd and _free(b[0].origin, ignore):
			bd = d
			best = b[0]
	return best

func _free(p: Vector3, ignore: Boat) -> bool:
	for b in get_tree().get_nodes_in_group("boat"):
		if b != ignore and not b.is_queued_for_deletion() and Vector2(b.global_position.x - p.x, b.global_position.z - p.z).length() < 6.0: return false
	return true

func launch(kind: String, at: Transform3D, col: Color) -> Boat:
	var b := Boat.build(kind, col)
	Game.world.add_child(b)
	b.global_transform = at.translated(Vector3.DOWN * float(Boat.BOATS[kind].draft))
	b.reset_physics_interpolation()
	return b

## Restores a boat from a save.
func restore(d: Dictionary) -> Boat:
	if not Boat.BOATS.has(d.get("id", "")): return null
	if is_instance_valid(used): used.queue_free()
	var c: Array = d.get("color", [0.72, 0.1, 0.07])
	used = launch(d.id, Transform3D(Basis(Vector3.UP, float(d.yaw)), Vector3(d.pos[0], City.SEA, d.pos[2])), Color(c[0], c[1], c[2]))
	if float(d.get("health", 100.0)) < 99.0: used.apply_wear(float(d.health))
	return used

func to_dict() -> Dictionary:
	if not is_instance_valid(used) or used.is_queued_for_deletion(): return {}
	var p := used.global_position
	var yaw := used.global_rotation.y
	if used.aground:             # washed up: the save keeps the boat, towed to the nearest free berth
		var t := free_berth(p, used)
		p = t.origin
		yaw = t.basis.get_euler().y
	return {"id": used.id, "pos": [p.x, p.y, p.z], "yaw": yaw, "color": [used.paint.r, used.paint.g, used.paint.b], "health": used.health, "inside": used.driver != null}

## Called when the player takes the wheel: the boat no longer belongs to its berth.
func took(b: Boat) -> void:
	if is_instance_valid(used) and used != b:
		boats.append(used)
		berths_extra += 1
	used = b
	for q in boats.size(): if is_instance_valid(boats[q]) and boats[q] == b: boats[q] = null
var berths_extra := 0

func _physics_process(dt: float) -> void:
	if not enabled or Game.world == null: return
	for s in sailors: _sail(s, dt)
	_t -= dt
	_fresh -= dt
	if _t > 0.0: return
	_t = 0.5
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var at := cam.global_position
	for q in range(boats.size() - 1, -1, -1):
		var b: Variant = boats[q]
		if is_instance_valid(b):
			if b.driver == null and b.global_position.distance_to(at) > 330.0:
				b.queue_free()
				boats[q] = null
		elif q < berths.size():
			var o: Vector3 = berths[q][0].origin
			var d := o.distance_to(at)
			if d < 260.0 and (d > 45.0 or _fresh > 0.0 or not cam.is_position_in_frustum(o)) and _free(o, null):
				boats[q] = launch(berths[q][1], berths[q][0], TINTS[(q * 5 + Game.day) % TINTS.size()])
		if q >= berths.size() and not is_instance_valid(boats[q]): boats.remove_at(q)
var _fresh := 2.0            ## for a moment after loading or travelling, boats may appear in plain view
func prewarm() -> void:
	_fresh = 2.0
	_t = 0.0

# ---------------------------------------------------------------- leisure boats

func _sailor(q: int) -> void:
	var lap: Dictionary = LAPS[q]
	var spec: Dictionary = Boat.BOATS[lap.kind]
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = 4
	b.collision_mask = 0
	var vis := Vehicle.visual(lap.kind, TINTS[(q * 2 + 1) % TINTS.size()])
	b.add_child(vis.root)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(spec.W * 0.9, 1.3, spec.L * 0.95)
	cs.shape = bx
	cs.position.y = 0.65
	b.add_child(cs)
	var h := Human.make("ped0%d" % (3 + q * 4))
	b.add_child(h)
	add_child(b)
	h.position = vis.seat + Vector3(0, 0.06 - h.pelvis_rest(), 0)
	h.play("drive", 0.0, 0.0)
	var c := Curve3D.new()
	var n: int = lap.pts.size()
	for w in n + 1:
		var p: Vector2 = lap.pts[w % n]
		var t: Vector2 = (lap.pts[(w + 1) % n] - lap.pts[posmod(w - 1, n)]) / 6.0
		c.add_point(Vector3(p.x, 0, p.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	sailors.append({"body": b, "curve": c, "at": q * 137.0, "v": lap.v, "now": lap.v, "spec": spec, "human": h})

func _sail(s: Dictionary, dt: float) -> void:
	var b: AnimatableBody3D = s.body
	var c: Curve3D = s.curve
	var len := c.get_baked_length()
	var p := c.sample_baked(fposmod(s.at, len))
	var a := c.sample_baked(fposmod(s.at + 3.0, len))
	var dir := (a - p).normalized()
	# waits for swimmers and other boats ahead
	var clear := true
	var list: Array = get_tree().get_nodes_in_group("boat")
	for o in sailors: if o != s: list = list + [o.body]
	if is_instance_valid(Game.player) and Game.player.swimming: list = list + [Game.player]
	for o in list:
		var r: Vector3 = o.global_position - p
		r.y = 0.0
		var f := r.dot(dir)
		if f > 0.0 and f < 10.0 + s.now * 2.2 and absf(r.dot(dir.cross(Vector3.UP))) < 4.0: clear = false
	s.now = move_toward(s.now, s.v if clear else 0.0, dt * (1.0 if clear else 3.5))
	s.at += s.now * dt
	var W: World = Game.world
	var side := dir.cross(Vector3.UP)
	var L: float = s.spec.L * 0.4
	var w: float = s.spec.W * 0.4
	var bow: float = W.water_height(p + dir * L)
	var st: float = W.water_height(p - dir * L)
	var ri: float = W.water_height(p + side * w)
	var le: float = W.water_height(p - side * w)
	var fw: Vector3 = (dir * L * 2.0 + Vector3.UP * (bow - st + 0.03 * s.now)).normalized()
	var up: Vector3 = (side * w * 2.0 + Vector3.UP * (ri - le) * 0.6).normalized().cross(fw).normalized()
	b.global_transform = Transform3D(Basis.looking_at(fw, up), Vector3(p.x, (bow + st) * 0.5 - s.spec.draft, p.z))
	var cam := get_viewport().get_camera_3d()
	s.human.visible = cam != null and cam.global_position.distance_squared_to(p) < 19600.0

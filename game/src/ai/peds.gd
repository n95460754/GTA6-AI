class_name Peds
extends Node3D
## Pedestrians: sidewalk routes, signal-aware crossings, chats, beach life, weather and danger reactions.
const LINES := {"calm": ["Beautiful evening, isn't it?", "I love this street.", "Take it easy!"], "grumpy": ["Watch it!", "Do you mind?", "Personal space, please!"],
	"cheerful": ["Hey there!", "Great shirt!", "Beach day, every day!"], "busy": ["Sorry, late for work!", "Can't stop!", "Call me later!"]}
class Ped extends AnimatableBody3D:
	var human: Human
	var mood := "calm"
	var state := "walk"        # walk, wait, cross, chat, sit, stand, dodge
	var block := Vector2i.ZERO
	var corner := 0
	var ring := 1
	var zone := "street"
	var target := Vector3.ZERO
	var speed := 1.4
	var off := 0.0
	var timer := 0.0
	var cross_axis := 0
	var next_block := Vector2i.ZERO
	var next_corner := 0
	var dodge := Vector3.ZERO
	var said := 0.0
	var hurry := 0.0
	var label: Label3D
	var cur := 0.0
	var door: Array = []        # [place, facing] and for walk-in rooms the places to look at
	var lane := Vector3.ZERO    # where the way to the door leaves the pavement
	var leg := 0
	var brolly: Node3D          # carries an umbrella today
	var bag: Node3D             # and later a shopping bag
	var swerve := Vector3.ZERO  # around a post or a tree in the way
	var swerve_t := 0.0
	var look_t := 0.0
var list: Array[Ped] = []
var enabled := true
var honked := Vector3.INF      ## where the player sounded the horn during this frame
var max_override := -1
var _t := 0.0
var npcs := {}
var _grid := {}                # people by square, so nobody checks the whole crowd
static var _brolly: Array = []

func hour_factor() -> float:
	var h: float = Game.clock
	return clampf(0.12 + 0.9 * smoothstep(6.0, 10.0, h) * (1.0 - smoothstep(20.5, 24.0, h)), 0.12, 1.0) * (1.0 - 0.72 * Game.wx[1])

func target_count() -> int:
	if max_override >= 0: return max_override
	return int(30.0 * float(Settings.v.density) * hour_factor())

func crossing_positions() -> Array:
	var o: Array = []
	for p in list:
		if p.state == "cross": o.append(p.global_position)
	return o

static func corner_pos(b: Vector2i, c: int, off: float) -> Vector3:
	var ins := 2.9 + off
	var x1: float = City.AV[b.x] - City.HALF - ins
	var x0: float = City.AV[b.x + 1] + City.HALF + ins
	var z0: float = City.ST[b.y] + City.HALF + ins
	var z1: float = City.ST[b.y + 1] - City.HALF - ins
	return [Vector3(x1, 0.15, z1), Vector3(x0, 0.15, z1), Vector3(x0, 0.15, z0), Vector3(x1, 0.15, z0)][c]

func _make(who: String) -> Ped:
	var p := Ped.new()
	p.sync_to_physics = false
	p.collision_layer = 8
	p.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.7
	cs.shape = c
	cs.position.y = 0.88
	p.add_child(cs)
	p.human = Human.make(who)
	p.add_child(p.human)
	p.mood = _mood()
	if randf() < 0.65: _give_umbrella(p)
	p.speed = {"calm": 1.25, "grumpy": 1.4, "cheerful": 1.4, "busy": 1.85}[p.mood] * randf_range(0.92, 1.08)
	p.off = randf_range(-0.65, 0.75)
	return p

func _physics_process(dt: float) -> void:
	if not enabled or Game.world == null: return
	var P: Node3D = Game.player if is_instance_valid(Game.player) else null
	_grid.clear()
	for p in list:
		if p.state == "inside": continue
		var c := _cell(p.global_position)
		if _grid.has(c): _grid[c].append(p)
		else: _grid[c] = [p]
	for p in list: _tick(p, dt, P)
	honked = Vector3.INF
	_t -= dt
	if _t < 0.0:
		_t = 0.3
		_population()

func _tick(p: Ped, dt: float, P: Node3D) -> void:
	p.said -= dt
	if p.brolly: _umbrella(p)
	if p.bag: p.bag.global_position = p.human.bone_pos("hand_l")
	if p.label and p.said < 0.0:
		p.label.queue_free()
		p.label = null
	# danger: get out of the way of fast vehicles
	if P and P.vehicle and not p.state in ["dodge", "sit", "inside", "toshop", "leave", "browse"]:
		var v: Vehicle = P.vehicle
		var rel := p.global_position - v.global_position
		var vel := v.linear_velocity
		if vel.length() > 3.5 and rel.length() < 5.0 + vel.length() * 1.0 and rel.dot(vel) > 0.0:
			var side := vel.normalized().cross(Vector3.UP)
			var lat := rel.dot(side)
			if absf(lat) < v.spec.W * 0.5 + 1.3:
				p.dodge = side * (1.0 if lat >= 0.0 else -1.0)
				p.set_meta("resume", p.state)
				p.state = "dodge"
				p.timer = 1.1
				_say(p, ["Whoa!", "Hey! Sidewalk!", "Look out!"].pick_random())
	# a car horn close by: people on the road hurry, the others look round
	if honked != Vector3.INF and p.global_position.distance_to(honked) < 13.0 and not p.state in ["dodge", "sit", "inside", "browse"]:
		if p.state == "cross": p.hurry = 2.5
		elif p.state in ["chat", "stand", "wait"]: p.human.look_at(Vector3(honked.x, p.global_position.y, honked.z), Vector3.UP)
		if p.label == null and randf() < 0.5: _say(p, ["Hey, easy on the horn!", "All right, all right!", "I can hear you!"].pick_random())
	p.hurry = maxf(0.0, p.hurry - dt)
	var rainy: bool = Game.wx[1] > 0.3
	var dry: bool = p.brolly != null and p.brolly.visible
	var want := p.speed * (2.4 if p.hurry > 0.0 else 1.0) * (2.6 if rainy and p.zone != "pier" and not dry else 1.0)
	match p.state:
		"dodge":
			p.timer -= dt
			var ray := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP, p.global_position + Vector3.UP + p.dodge * 0.55, 1)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): _step(p, p.global_position + p.dodge * 3.0, 5.2, dt)
			if p.timer < 0.0:
				p.state = p.get_meta("resume", "walk")
				if p.state in ["chat", "stand"]: _move_on(p)
		"walk":
			if _step(p, p.target, want, dt): _arrive(p)
		"toshop":                      # leave the pavement and go in
			if _step(p, p.target, p.speed * (2.0 if rainy else 1.0), dt):
				if p.leg == 0:
					p.leg = 1
					p.target = p.door[0]
				elif p.door.size() > 2:           # a real room: look around, then walk out again
					p.state = "browse"
					p.leg = 0
					p.timer = 0.0
					p.target = p.door[2][0]
				else:
					p.state = "inside"
					p.timer = randf_range(7.0, 22.0)
					p.human.visible = false
					p.set_deferred("collision_layer", 0)
					Audio.at("door", p.global_position, -22.0, 1.3)
		"browse":
			if p.timer > 0.0:
				p.timer -= dt
				p.human.play(p.get_meta("anim", "idle"))
				p.cur = 0.0
			elif _step(p, p.target, p.speed * 0.75, dt):
				var way: Array = p.door[2]
				p.leg += 1
				if p.leg < way.size():
					if p.leg > 1:
						p.timer = randf_range(3.0, 9.0)
						p.set_meta("anim", ["idle", "phone", "idle"].pick_random())
					p.target = way[p.leg]
				elif p.leg == way.size(): p.target = way[1]
				elif p.leg == way.size() + 1: p.target = way[0]
				elif p.leg == way.size() + 2: p.target = p.door[0]
				else:
					p.state = "leave"
					p.leg = 0
					p.target = p.lane
					if randf() < 0.7: _give_bag(p)
		"inside":
			p.timer -= dt
			if p.timer < 0.0 and not (P and P.global_position.distance_to(p.global_position) < 0.9):
				if rainy and randf() < 0.7: p.timer = randf_range(6.0, 14.0)      # waits for the rain to ease
				else:
					p.state = "leave"
					p.leg = 0
					p.cur = 0.0
					p.target = p.lane
					p.rotation.y = atan2(-p.door[1].x, -p.door[1].z)
					p.human.visible = true
					p.set_deferred("collision_layer", 8)
					_give_bag(p)
					Audio.at("door", p.global_position, -22.0, 1.3)
		"leave":
			if _step(p, p.target, p.speed, dt):
				p.state = "walk"
				p.target = Key.corner(p.corner) + Vector3(p.off, 0, p.off) if p.zone == "key" else corner_pos(p.block, p.corner, p.off)
		"wait":
			p.human.play("shelter" if dry else ("phone" if p.mood == "busy" else "idle"))
			_face(p, p.target, dt)
			var ax := p.cross_axis
			var g: float = Game.world.green_age(1 - ax, _parity(p))
			if Game.world.signal_state(ax, _parity(p)) == 2 and not Game.world.traffic.siren_near(p.global_position) and g > 0.8 and g < 4.0: p.state = "cross"
		"cross":
			if _step(p, p.target, maxf(want, 1.7), dt):
				p.block = p.next_block
				p.corner = p.next_corner
				p.state = "walk"
				_next_corner(p)
		"chat":
			p.human.play("talk")
			p.timer -= dt
			if dry: p.human.play("shelter")
			if p.timer < 0.0 or (rainy and not dry): _move_on(p)
		"stand": p.human.play("shelter" if dry else p.get_meta("anim", "idle"))
		"sit": p.human.play("sit")
	# acknowledge the player on foot
	if P and P.vehicle == null and not p.state in ["dodge", "inside"] and p.said < -9.0:
		var d := p.global_position.distance_to(P.global_position)
		if d < 1.6:
			_say(p, LINES[p.mood].pick_random())
			if p.mood == "cheerful" and p.state == "stand": p.human.play("wave")

func _parity(p: Ped) -> int:
	var n := City.nearest_node(p.global_position)
	return (n.x + n.y) % 2

func _say(p: Ped, t: String) -> void:
	p.said = 2.6
	if p.label == null:
		p.label = Label3D.new()
		p.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p.label.font_size = 40
		p.label.pixel_size = 0.0028
		p.label.outline_size = 12
		p.label.position.y = 2.05
		p.label.no_depth_test = false
		p.add_child(p.label)
	p.label.text = tr(t)

func _face(p: Ped, at: Vector3, dt: float) -> void:
	var d := at - p.global_position
	if Vector2(d.x, d.z).length() > 0.05: p.rotation.y = lerp_angle(p.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * dt))

func _step(p: Ped, to: Vector3, v: float, dt: float) -> bool:
	var d := to - p.global_position
	d.y = 0.0
	if d.length() < 0.45: return true
	var dir := d.normalized()
	# steer around people and the player
	var push := Vector3.ZERO
	var c := _cell(p.global_position)
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			for o in _grid.get(c + Vector2i(x, z), []):
				if o == p: continue
				var r: Vector3 = p.global_position - o.global_position
				var l := r.length()
				if l < 1.25 and l > 0.01:
					push += r / l * (1.25 - l) * 1.3
					if r.dot(dir) < 0.0: push += dir.cross(Vector3.UP) * (1.25 - l) * 0.9     # both keep right, so nobody stands nose to nose
	if is_instance_valid(Game.player):
		var r: Vector3 = p.global_position - Game.player.global_position
		var l := r.length()
		if l < 1.5 and l > 0.01: push += r / l * (1.5 - l) * 1.6 + dir.cross(Vector3.UP) * (1.5 - l) * 0.8
	push.y = 0.0
	if p.state in ["walk", "cross"]: _look_out(p, dir, minf(d.length(), 1.5), dt)
	if p.swerve_t > 0.0:
		p.swerve_t -= dt
		push += p.swerve
	dir = (dir + push).normalized()
	p.cur = move_toward(p.cur, v, dt * 4.0)
	var np := p.global_position + dir * p.cur * dt
	if p.zone == "bridge": np.z = Key.BZ + signf(np.z - Key.BZ) * clampf(absf(np.z - Key.BZ), 7.1, 8.05)      # stays between kerb and rail
	np.y = lerpf(np.y, City.ground_h(np), 1.0 - exp(-14.0 * dt))
	p.global_position = np
	_face(p, np + dir, dt)
	if p.brolly and p.brolly.visible and p.cur > 0.15: p.human.play("brolly", clampf(p.cur / Human.NATURAL.walk, 0.5, 1.9))
	else: p.human.locomote(p.cur)
	return false

## Looks ahead for posts, trees and walls a few times a second and walks around them on the free side.
func _look_out(p: Ped, dir: Vector3, far: float, dt: float) -> void:
	p.look_t -= dt
	if p.look_t > 0.0: return
	p.look_t = 0.2
	var side := dir.cross(Vector3.UP)
	var free := [INF, INF, INF]
	for i in 3:            # middle, right, left
		var a: Vector3 = p.global_position + Vector3.UP * 1.1 + side * [0.0, 0.34, -0.34][i]
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir * far, 1))
		if h: free[i] = a.distance_to(h.position)
	if minf(free[0], minf(free[1], free[2])) == INF: return
	var s := 1.0 if free[1] > free[2] or (free[1] == free[2] and p.off <= 0.0) else -1.0
	p.swerve = side * s * 1.4
	p.swerve_t = 0.45

## After a chat or a fright: people on the beach stay where they are, everybody else gets somewhere to go.
func _move_on(p: Ped) -> void:
	p.state = "walk"
	match p.zone:
		"beach":
			p.state = "stand"
			p.set_meta("anim", ["idle", "phone", "photo"].pick_random())
		"street": p.target = corner_pos(p.block, p.corner, p.off)
		"key": p.target = Key.corner(p.corner) + Vector3(p.off, 0, p.off)
		_: _arrive(p)

static func _cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / 1.3), floori(p.z / 1.3))

## Work days and weekends, mornings and evenings: who is out, in what mood, and where they are going.
static func day_part(h: float, day: int) -> String:
	if h < 6.0 or h >= 22.5: return "night"
	if day % 7 < 5 and (h < 9.5 or h >= 16.5 and h < 18.0): return "rush"
	if h >= 12.0 and h < 14.0: return "lunch"
	if h >= 18.0: return "evening"
	return "day"

func _mood() -> String:
	var w: Dictionary = {"rush": {"busy": 6.0, "grumpy": 2.0, "calm": 1.0, "cheerful": 1.0}, "lunch": {"cheerful": 3.0, "calm": 3.0, "busy": 1.5, "grumpy": 1.0}, "evening": {"calm": 4.0, "cheerful": 4.0, "grumpy": 1.0, "busy": 0.4}, "night": {"calm": 3.0, "cheerful": 2.0, "grumpy": 2.0, "busy": 0.3}}.get(day_part(Game.clock, Game.day), {"calm": 1.0, "cheerful": 1.0, "busy": 1.0, "grumpy": 1.0})
	var sum := 0.0
	for k in w: sum += w[k]
	var r := randf() * sum
	for k in w:
		r -= w[k]
		if r <= 0.0: return k
	return "calm"

func _give_umbrella(p: Ped) -> void:
	if _brolly.is_empty():
		for c in [Color(0.10, 0.12, 0.16), Color(0.62, 0.12, 0.12), Color(0.08, 0.34, 0.42), Color(0.86, 0.66, 0.20)]:
			var k := MeshKit.new()
			k.box("chrome", Vector3(0, 0.30, 0), Vector3(0.018, 0.94, 0.018))
			for q in 8:
				var a := q * TAU / 8
				var b := (q + 1) * TAU / 8
				var A := Vector3(cos(a) * 0.56, 0.58, sin(a) * 0.56)
				var B := Vector3(cos(b) * 0.56, 0.58, sin(b) * 0.56)
				var A2 := Vector3(cos(a) * 0.30, 0.75, sin(a) * 0.30)
				var B2 := Vector3(cos(b) * 0.30, 0.75, sin(b) * 0.30)
				var T := Vector3(0, 0.80, 0)
				k.quad("fabric", B, A, A2, B2, Vector2.ZERO, Vector2.ONE, c)
				k.quad("fabric", B2, A2, T, T + Vector3(0.001, 0, 0), Vector2.ZERO, Vector2.ONE, c)
			_brolly.append(k.build(Mats.m))
	p.brolly = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _brolly.pick_random()
	mi.visibility_range_end = 90.0
	p.brolly.add_child(mi)
	p.add_child(p.brolly)
	p.brolly.visible = false

static func drop_cache() -> void:
	_brolly.clear()
	_bags.clear()

static var _bags: Array = []
func _give_bag(p: Ped) -> void:
	if p.bag: return
	if _bags.is_empty():
		for c in [Color(0.78, 0.62, 0.42), Color(0.93, 0.90, 0.84), Color(0.85, 0.36, 0.30)]:
			var k := MeshKit.new()
			k.box("paint", Vector3(0, -0.34, 0), Vector3(0.13, 0.30, 0.26), c, true)
			for s in [-1.0, 1.0]: k.box("paint", Vector3(s * 0.05, -0.13, 0), Vector3(0.008, 0.14, 0.012), c * 0.7)
			_bags.append(k.build(Mats.m))
	p.bag = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _bags.pick_random()
	mi.visibility_range_end = 70.0
	p.bag.add_child(mi)
	p.add_child(p.bag)

## Up while it rains and its owner is out in the open.
func _umbrella(p: Ped) -> void:
	var up: bool = Game.wx[1] > 0.15 and p.state in ["walk", "wait", "cross", "stand", "chat", "toshop", "leave"] and Game.world.interiors.at(p.global_position).is_empty()
	p.brolly.visible = up
	if up: p.brolly.global_position = p.human.bone_pos("hand_r")

func _arrive(p: Ped) -> void:
	match p.zone:
		"street":
			if randf() < 0.45 and _plan_cross(p):
				p.state = "wait"
				return
			_next_corner(p)
		"promenade":
			p.target = Vector3(randf_range(0.8, 5.4), 0.15, clampf(p.global_position.z + p.ring * randf_range(30, 70), -402, 402))
			if absf(p.target.z) > 400.0: p.ring = -p.ring
		"shore":
			p.target = Vector3(randf_range(52, 57), 0, clampf(p.global_position.z + p.ring * randf_range(20, 50), -400, 400))
			if absf(p.target.z) > 398.0: p.ring = -p.ring
		"quay":
			p.target = Vector3(randf_range(0, 16), 0.15, clampf(p.global_position.z + p.ring * randf_range(20, 60), 414, 588))
			if p.target.z < 416.0 or p.target.z > 586.0: p.ring = -p.ring
		"bridge":
			p.ring = -p.ring
			p.target = Vector3(436.0 if p.ring > 0 else 14.0, 0, p.global_position.z)
		"key":
			p.corner = posmod(p.corner + p.ring, 4)
			var from := p.global_position
			p.target = Key.corner(p.corner) + Vector3(p.off, 0, p.off)
			if randf() < 0.35: visit(p, from)
		"pier":
			p.ring = -p.ring
			p.target = Vector3(122 if p.ring > 0 else 12, 0.35, City.PIER_Z + randf_range(-2.4, 1.0))

func _next_corner(p: Ped) -> void:
	var from := corner_pos(p.block, p.corner, p.off)
	p.corner = posmod(p.corner + p.ring, 4)
	p.target = corner_pos(p.block, p.corner, p.off)
	if randf() < (0.75 if Game.wx[1] > 0.3 else {"rush": 0.08, "lunch": 0.50, "evening": 0.32}.get(day_part(Game.clock, Game.day), 0.22)): visit(p, from)

## Picks an open shop on the way to the next corner. False when there is none.
func visit(p: Ped, from: Vector3) -> bool:
	if Game.clock < 8.0 or Game.clock > 22.5: return false
	var way := p.target - from
	var L := way.length()
	var dir := way / L
	var found: Array = []
	for d in Game.world.doors:
		var rel: Vector3 = d[0] - from
		var along := rel.dot(dir)
		if along < 4.0 or along > L - 3.0 or absf(rel.y) > 1.0: continue
		if (rel - dir * along).length() > 9.0 or absf(d[1].dot(dir)) > 0.3: continue
		found.append([d, from + dir * along])
	if found.is_empty(): return false
	var c: Array = found.pick_random()
	for o in list: if o != p and o.state in ["toshop", "inside", "leave", "browse"] and o.door.size() > 0 and o.door[0] == c[0][0]: return false
	p.door = c[0]
	p.lane = c[1]
	p.target = c[1]
	p.leg = 0
	p.state = "toshop"
	return true

## Somebody who is already looking around when the player comes near. They leave by the door later.
func browse(r: Dictionary, nth := 0) -> Ped:
	var gate: Vector3 = r.xf * Vector3(r.door, 0, r.d / 2 + 0.3)
	var out: Vector3 = r.xf.basis.z
	var p := _make("ped0%d" % randi_range(1, 9))
	p.zone = "street"
	p.door = [gate, out, r.spots.map(func(q: Vector3) -> Vector3: return r.xf * q)]
	p.lane = gate + out * 3.2
	if gate.x > 330.0:           # a shop on Lantern Key: they go on along the ring road
		p.zone = "key"
		p.corner = 0
		for c in 4: if Key.corner(c).distance_to(gate) < Key.corner(p.corner).distance_to(gate): p.corner = c
	var n := City.nearest_node(gate)
	var best := INF
	for bx in ([] if p.zone == "key" else [n.x - 1, n.x]):
		for bz in [n.y - 1, n.y]:
			if bx < 0 or bx > 3 or bz < 0 or bz > City.NJ - 2: continue
			for c in 4:
				var d := corner_pos(Vector2i(bx, bz), c, 0.0).distance_to(gate)
				if d < best:
					best = d
					p.block = Vector2i(bx, bz)
					p.corner = c
	p.state = "browse"
	p.leg = 1 + (randi() % 2 + nth * 2) % (r.spots.size() - 1)
	p.target = p.door[2][p.leg]
	p.timer = randf_range(2.0, 14.0)
	add_child(p)
	p.global_position = p.target
	p.rotation.y = randf() * TAU
	p.reset_physics_interpolation()
	list.append(p)
	return p

func _plan_cross(p: Ped) -> bool:
	# corners: 0 = +x+z, 1 = -x+z, 2 = -x-z, 3 = +x-z
	var sx := 1 if p.corner in [0, 3] else -1
	var sz := 1 if p.corner in [0, 1] else -1
	var along_x := randf() < 0.5
	var nb := p.block + (Vector2i(-sx, 0) if along_x else Vector2i(0, sz))
	if nb.x < 0 or nb.x > 3 or nb.y < 0 or nb.y > City.NJ - 2: return false
	p.next_block = nb
	p.next_corner = {0: 1, 1: 0, 2: 3, 3: 2}[p.corner] if along_x else {0: 3, 3: 0, 1: 2, 2: 1}[p.corner]
	p.target = corner_pos(nb, p.next_corner, p.off)
	p.cross_axis = 0 if along_x else 1          # axis of the traffic being crossed
	return true

func _remove(p: Ped) -> void:
	list.erase(p)
	p.queue_free()

func clear() -> void:
	for p in list.duplicate(): _remove(p)

func _population() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var at := cam.global_position
	var rainy: bool = Game.wx[1] > 0.3
	for i in range(list.size() - 1, -1, -1):
		var p := list[i]
		var d := p.global_position.distance_to(at)
		var seen := cam.is_position_in_frustum(p.global_position + Vector3.UP)
		if d > 125.0 or (d > 45.0 and not seen and (list.size() > target_count() + 4 or (rainy and p.zone in ["shore", "beach"]))): _remove(p)
		else:
			p.human.visible = d < 110.0 and p.state != "inside"
			p.human.ap.active = d < 70.0 or seen
	if list.size() >= target_count(): return
	spawn_near(at, cam, 34.0)

func spawn_near(at: Vector3, cam: Camera3D, hide: float) -> bool:
	for tries in 8:
		var p := _roll(at)
		if p.is_empty(): continue
		var pos: Vector3 = p.pos
		var d := pos.distance_to(at)
		if d > 105.0 or d < 7.0 or (d < hide + 30.0 and cam and cam.is_position_in_frustum(pos + Vector3.UP) and hide > 0.0): continue
		var who := "ped0%d" % randi_range(1, 9)
		var q := _make(who)
		q.zone = p.zone
		q.ring = 1 if randf() < 0.5 else -1
		q.state = p.get("state", "walk")
		q.corner = p.get("corner", 0)
		if p.has("ring"): q.ring = p.ring
		add_child(q)
		q.global_position = pos
		q.rotation.y = p.get("yaw", randf() * TAU)
		if p.has("anim"): q.set_meta("anim", p.anim)
		if p.zone == "street":
			q.block = p.block
			q.corner = p.corner
			q.target = corner_pos(q.block, q.corner, q.off)
			q.ring = p.ring
		elif q.state == "walk": _arrive(q)
		if q.state == "sit":
			q.human.position = Vector3(0, -q.human.pelvis_rest() + 0.10, 0)
			q.human.play("sit", 1.0, 0.0)
		q.reset_physics_interpolation()
		list.append(q)
		if q.state == "chat":        # chats need a partner
			q.timer = randf_range(14, 40)
			var r := _make("ped0%d" % randi_range(1, 9))
			add_child(r)
			r.zone = q.zone
			r.block = q.block; r.corner = q.corner; r.target = q.target; r.ring = q.ring
			r.state = "chat"
			r.timer = q.timer
			r.global_position = q.global_position - q.global_basis.z * 1.05
			r.rotation.y = q.rotation.y + PI
			r.reset_physics_interpolation()
			list.append(r)
		return true
	return false

func _roll(at: Vector3) -> Dictionary:
	var beach_ok: bool = Game.clock > 7.5 and Game.clock < 20.3 and Game.wx[1] < 0.1
	var r := randf()
	if at.x > 330.0:                 # Lantern Key
		if beach_ok and r < 0.35:
			var a := randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			var w := 100.0
			while Key.edge(Key.MID.x + dir.x * w, Key.MID.z + dir.z * w) < 4.0: w += 1.0
			var s := Key.MID + dir * (w + randf_range(0, 7))
			if absf(s.z - Key.BZ) < 12.0 or absf(s.z - Key.DOCKS[1].z) < 5.0: return {}
			return {"zone": "beach", "pos": Vector3(s.x, Key.shore_h(s.x, s.z), s.z), "state": "chat" if randf() < 0.6 else "stand", "anim": ["idle", "phone", "photo"].pick_random(), "yaw": randf() * TAU}
		if r < 0.45 and Key.over_bridge(at) == false and at.x < 520.0: return _on_bridge(at)
		var c := randi() % 4
		var ring := 1 if randf() < 0.5 else -1
		return {"zone": "key", "corner": c, "ring": ring, "pos": Key.corner(c).lerp(Key.corner(c + ring), randf_range(0.08, 0.92)), "state": "chat" if randf() < 0.14 else "walk"}
	if at.x > 12.0 and absf(at.z - Key.BZ) < 70.0 and r < 0.30: return _on_bridge(at)
	if at.x > -60.0 and at.z > 385.0 and r < 0.35 and Game.wx[1] < 0.3:
		return {"zone": "quay", "pos": Vector3(randf_range(0, 16), 0.15, clampf(at.z + randf_range(-90, 90), 414, 588)), "state": ["walk", "walk", "chat", "stand"].pick_random(), "anim": ["phone", "idle", "photo"].pick_random()}
	if at.x > -60.0 and at.z < 440.0 and r < 0.62:
		var z := clampf(at.z + randf_range(-95, 95), -400, 400)
		if absf(at.z - City.PIER_Z) < 100.0 and r < 0.10 and Game.wx[1] < 0.3: return {"zone": "pier", "pos": Vector3(randf_range(15, 120), 0.35, City.PIER_Z + randf_range(-2, 1))}
		if beach_ok and r < 0.24:
			var x := randf_range(24, 48)
			if absf(z - City.PIER_Z) < 8.0: return {}
			return {"zone": "beach", "pos": Vector3(x, City.beach_h(x, z), z), "state": "chat" if randf() < 0.6 else "stand", "anim": ["idle", "phone", "photo"].pick_random(), "yaw": randf() * TAU}
		if beach_ok and r < 0.32: return {"zone": "shore", "pos": Vector3(54, City.beach_h(54, z), z)}
		if r < 0.40:
			# promenade benches: same layout as City.waterfront
			var seg := clampi(int((z + 410.0) / 102.5), 0, 7)
			var bz: float = -410.0 + seg * 102.5 + 6.4 + (randi() % 4) * 25.6 + 3.5
			if absf(bz - 3.5 - City.PIER_Z) < 5.0: return {}
			for p in list:
				if p.global_position.distance_to(Vector3(6.6, 0.6, bz)) < 1.0: return {}
			return {"zone": "bench", "state": "sit", "pos": Vector3(6.55, 0.62, bz), "yaw": -PI / 2}
		return {"zone": "promenade", "pos": Vector3(randf_range(0.8, 5.4), 0.15, z), "state": "chat" if randf() < 0.18 else "walk"}
	var n := City.nearest_node(at + Vector3(randf_range(-80, 80), 0, randf_range(-80, 80)))
	var b := Vector2i(clampi(n.x - randi() % 2, 0, 3), clampi(n.y - randi() % 2, 0, City.NJ - 2))
	var c := randi() % 4
	var ring := 1 if randf() < 0.5 else -1
	var a := corner_pos(b, c, 0.0)
	var e := corner_pos(b, posmod(c - ring, 4), 0.0)
	return {"zone": "street", "pos": a.lerp(e, randf_range(0.1, 0.9)), "block": b, "corner": c, "ring": ring, "state": "chat" if randf() < {"rush": 0.05, "lunch": 0.20, "evening": 0.26}.get(day_part(Game.clock, Game.day), 0.14) else "walk"}

func _on_bridge(at: Vector3) -> Dictionary:
	var x := clampf(at.x + randf_range(-95, 95), 14.0, 436.0)
	return {"zone": "bridge", "pos": Vector3(x, Key.deck_h(x) + 0.15, Key.BZ + (7.75 if randf() < 0.5 else -7.75))}

func prewarm(at: Vector3) -> void:
	for q in target_count(): spawn_near(at, null, 0.0)

## Fixed story characters.
func npc(who: String, pos: Vector3, yaw: float, anim := "idle") -> Human:
	if npcs.has(who) and is_instance_valid(npcs[who]): npcs[who].queue_free()
	var h := Human.make({"iris": "ped06", "vale": "ped05"}.get(who, who))
	add_child(h)
	h.global_position = pos
	h.rotation.y = yaw
	h.play(anim)
	npcs[who] = h
	return h

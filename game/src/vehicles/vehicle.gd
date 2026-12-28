class_name Vehicle
extends RigidBody3D
## Simulated car: ray suspension, friction-circle tyres, torque curve, automatic gearbox, damage.
const SPECS := {
	"vireo": {"name": "Vireo GT", "m": 1420.0, "L": 4.42, "W": 1.94, "H": 1.22, "tq": 610.0, "red": 7600.0, "gears": [3.4, 2.2, 1.6, 1.25, 1.0, 0.82], "fin": 3.6, "k": 52000.0, "c": 4300.0, "rest": 0.13, "mu": 1.28, "steer": 0.60, "drive": "r", "eng": "engine_v8", "cd": 0.36, "price": 4200},
	"solano": {"name": "Solano", "m": 1480.0, "L": 4.78, "W": 1.86, "H": 1.45, "tq": 345.0, "red": 6300.0, "gears": [3.7, 2.1, 1.4, 1.05, 0.82], "fin": 3.9, "k": 34000.0, "c": 3300.0, "rest": 0.18, "mu": 1.02, "steer": 0.62, "drive": "f", "eng": "engine_i4", "cd": 0.42, "price": 0},
	"mesa": {"name": "Mesa Trail", "m": 2150.0, "L": 4.82, "W": 1.98, "H": 1.78, "tq": 600.0, "red": 5600.0, "gears": [4.0, 2.4, 1.55, 1.15, 0.85], "fin": 3.7, "k": 44000.0, "c": 4600.0, "rest": 0.24, "mu": 0.98, "steer": 0.62, "drive": "a", "eng": "engine_v8", "cd": 0.62, "price": 2600},
	"porter": {"name": "Porter", "m": 2350.0, "L": 5.35, "W": 2.02, "H": 2.33, "tq": 560.0, "red": 4500.0, "gears": [4.4, 2.6, 1.6, 1.1, 0.85], "fin": 3.9, "k": 48000.0, "c": 5000.0, "rest": 0.20, "mu": 0.90, "steer": 0.62, "drive": "r", "eng": "engine_diesel", "cd": 0.85, "price": 1500},
	"coastliner": {"name": "Coastliner", "m": 9800.0, "L": 10.8, "W": 2.5, "H": 3.02, "tq": 1500.0, "red": 2700.0, "gears": [5.4, 3.0, 1.8, 1.2, 0.9], "fin": 4.4, "k": 190000.0, "c": 21000.0, "rest": 0.22, "mu": 0.84, "steer": 0.72, "drive": "r", "eng": "engine_diesel", "cd": 2.4, "price": 0},
}
const PAINTS := [Color(0.55, 0.02, 0.03), Color(0.03, 0.03, 0.035), Color(0.80, 0.80, 0.78), Color(0.02, 0.10, 0.32), Color(0.95, 0.42, 0.05), Color(0.02, 0.28, 0.27), Color(0.42, 0.44, 0.47), Color(0.85, 0.65, 0.10), Color(0.30, 0.05, 0.30), Color(0.55, 0.75, 0.80)]
const RIMS := [["Polished", Color(0.55, 0.56, 0.58)], ["Black", Color(0.02, 0.02, 0.022)], ["Golden", Color(0.72, 0.48, 0.14)], ["Copper", Color(0.34, 0.20, 0.11)], ["White", Color(0.85, 0.85, 0.84)]]
const TINTS := [["Factory glass", 0.46], ["Smoked", 0.74], ["Limousine", 0.93]]
static var _tpl := {}
var id := "solano"
var spec: Dictionary
var driver: Node3D
var seat := Node3D.new()
var locked := false
var paint := Color(0.55, 0.02, 0.03)
var health := 100.0
var gear := 1
var rpm := 900.0
var manual_lights := false
var in_water := false
var wheels: Array = []       ## {node, pos, r, comp, spin, steer, contact, slip}
var _gas := 0.0
var _brk := 0.0
var _str := 0.0
var _hand := false
var _shift := 0.0
var _body: MeshInstance3D
var _paint_m: Material
var vis_wear := 0.0            ## age of the paint, kept when a street car becomes a driven one
var _head_m: StandardMaterial3D
var _tail_m: StandardMaterial3D
var _wheel_node: Node3D
var _eng := AudioStreamPlayer3D.new()
var _skid := AudioStreamPlayer3D.new()
var _beams: Array[SpotLight3D] = []
var signal_dir := 0          ## -1 left, 1 right
var _signal_turned := false
var _blink_t := 0.0
var _lamps: Dictionary
var rim := 0
var tint := 0
var cluster: Cluster
var _recover_cd := 0.0
var _hit_cd := 0.0
var _dented := false
var _smoke: GPUParticles3D

static func make(kind: String, col: Color) -> Vehicle:
	var v := Vehicle.new()
	v.id = kind
	v.paint = col
	return v

## Shared visual used by both simulated and traffic vehicles.
static func visual(kind: String, col: Color) -> Dictionary:
	if not _tpl.has(kind): _tpl[kind] = load("res://assets/vehicles/%s.glb" % kind)
	var root := Node3D.new()
	var n: Node3D = _tpl[kind].instantiate()
	n.rotation.y = PI
	root.add_child(n)
	var out := {"root": root, "wheels": [], "glass": []}
	var pm := CarPaint.make(col)
	out.paint = pm
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			match m.resource_name:
				"paint": mi.set_surface_override_material(i, pm)
				"glass":
					var g := m.duplicate() as StandardMaterial3D
					g.albedo_color = Color(0.02, 0.03, 0.035, 0.46)
					g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					g.roughness = 0.03
					g.metallic_specular = 0.9
					mi.set_surface_override_material(i, g)
					out.glass.append(g)
				"headlight", "taillight":
					var k: String = m.resource_name
					if not out.has(k):
						var e := m.duplicate() as StandardMaterial3D
						e.emission_enabled = true
						e.emission = Color(1.0, 0.95, 0.85) if k == "headlight" else Color(1.0, 0.03, 0.02)
						e.emission_energy_multiplier = 0.0
						if k == "headlight": e.albedo_color = Color(0.75, 0.78, 0.8); e.metallic = 0.4; e.roughness = 0.12
						out[k] = e
					mi.set_surface_override_material(i, out[k])
				"tyre", "under", "interior", "seat", "trim": pass
		var nm := String(mi.name)
		if nm == "Body": out.body = mi
		elif nm == "Steering": out.steering = mi
		elif nm.length() == 2:
			var p := Vector3(-mi.position.x, mi.position.y, -mi.position.z)
			out.wheels.append({"node": mi, "pos": p, "r": mi.position.y, "front": p.z < 0.0})
	# one joined shadow for body and wheels; an open door still casts its own
	var parts: Array = []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi == out.get("steering"): continue
		var at := mi.transform
		var up := mi.get_parent()
		while up != n:
			at = up.transform * at
			up = up.get_parent()
		parts.append([mi.mesh, at])
	out.shade = ShadowKit.caster(ShadowKit.merged(kind, parts))
	n.add_child(out.shade)
	out.lamps = _lamp_nodes(kind, n, out.body)
	var s := n.find_child("DriverSeat", true, false) as Node3D
	out.seat = Vector3(-s.position.x, s.position.y, -s.position.z)
	return out

static var _lamp_mesh := {}
## Indicator and reversing lenses, cut from the lamp surfaces of the model so they follow its shape.
## They are drawn only while lit.
static func _lamp_nodes(kind: String, parent: Node3D, body: MeshInstance3D) -> Dictionary:
	if not _lamp_mesh.has(kind):
		var pts := {"left": PackedVector3Array(), "right": PackedVector3Array(), "reverse": PackedVector3Array()}
		for i in body.mesh.get_surface_count():
			var nm: String = body.mesh.surface_get_material(i).resource_name
			if not nm in ["headlight", "taillight"]: continue
			var arr := body.mesh.surface_get_arrays(i)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var lo := INF
			var hi := 0.0
			for p in vs:
				if absf(p.x) > 0.02: lo = minf(lo, absf(p.x))
				hi = maxf(hi, absf(p.x))
			var outer := hi - (hi - lo) * 0.36
			var inner := lo + (hi - lo) * 0.42
			for t in range(0, ix.size(), 3):
				var c := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0
				var part := ""
				# the model is turned by 180 degrees, so its +x side is the left of the car
				if absf(c.x) >= outer: part = "left" if c.x > 0.0 else "right"
				elif nm == "taillight" and absf(c.x) <= inner: part = "reverse"
				if part != "":
					for q in 3: pts[part].append(vs[ix[t + q]] + ns[ix[t + q]] * 0.006)
		var made := {}
		for k in pts:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1.0, 0.52, 0.0) if k != "reverse" else Color(0.95, 0.95, 0.92)
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 3.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var mesh := ArrayMesh.new()
			if not pts[k].is_empty():
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = pts[k]
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				mesh.surface_set_material(0, m)
			made[k] = mesh
		_lamp_mesh[kind] = made
	var out := {}
	for k in _lamp_mesh[kind]:
		var mi := MeshInstance3D.new()
		mi.mesh = _lamp_mesh[kind][k]
		mi.transform = body.transform
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 140.0
		mi.visible = false
		parent.add_child(mi)
		out[k] = mi
	return out

func _ready() -> void:
	spec = SPECS[id]
	add_to_group("vehicle")
	mass = spec.m
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = true
	angular_damp = 0.4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, spec.H * 0.30, 0.0 if spec.drive != "f" else -0.12)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.35
	pm.bounce = 0.12
	physics_material_override = pm
	for b in [[Vector3(0, spec.H * 0.36, 0), Vector3(spec.W * 0.96, spec.H * 0.40, spec.L * 0.97)], [Vector3(0, spec.H * 0.74, spec.L * 0.05), Vector3(spec.W * 0.74, spec.H * 0.44, spec.L * (0.46 if spec.H < 2.0 else 0.88))]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[1]
		cs.shape = bx
		cs.position = b[0]
		add_child(cs)
	var vis := visual(id, paint)
	add_child(vis.root)
	_body = vis.body
	_paint_m = vis.paint
	_paint_m.wear = vis_wear
	_scuff()
	_head_m = vis.get("headlight")
	_tail_m = vis.get("taillight")
	_wheel_node = vis.get("steering")
	_lamps = vis.lamps
	_glass_m = vis.glass
	for w in vis.wheels: wheels.append({"node": w.node, "base": w.node.transform, "pos": w.pos, "r": w.r, "front": w.front, "comp": 0.0, "spin": 0.0, "contact": false, "slip": 0.0, "omega": 0.0})
	seat.position = vis.seat
	add_child(seat)
	for p in [[_eng, spec.eng, 7.0], [_skid, "skid", 5.0]]:
		p[0].stream = Audio.stream(p[1], true)
		p[0].unit_size = p[2]
		p[0].max_distance = 110.0
		p[0].bus = "SFX"
		p[0].volume_db = -80
		add_child(p[0])
	for s in [-1, 1]:
		var l := SpotLight3D.new()
		l.position = Vector3(s * spec.W * 0.36, spec.H * 0.45, -spec.L * 0.5 - 0.05)
		l.rotation.x = -0.075
		l.spot_range = 42.0
		l.spot_angle = 27.0
		l.light_energy = 7.0
		l.light_color = Color(1.0, 0.94, 0.84)
		l.visible = false
		if s == 1 and not Settings.is_mobile:
			l.shadow_enabled = ShadowKit.wanted
			l.add_to_group("shadow_only")
		add_child(l)
		Looks.on_spot(l, 11.0, 2.3)
		_beams.append(l)
	body_entered.connect(func(_b: Node) -> void: _check_hit())

func set_paint(c: Color) -> void:
	paint = c
	_paint_m.albedo_color = c
	if _paint_m is CarPaint:         # a respray covers scratches and rust
		_paint_m.wear = 0.0
		_paint_m.scuff = 0.0

var _glass_m: Array = []
## Wheel colour and window tint chosen in Rex's garage.
func set_mods(rim_: int, tint_: int) -> void:
	rim = clampi(rim_, 0, RIMS.size() - 1)
	tint = clampi(tint_, 0, TINTS.size() - 1)
	for w in wheels:
		var mi: MeshInstance3D = w.node
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m.resource_name != "rim": continue
			var c := m.duplicate() as StandardMaterial3D
			c.albedo_color = RIMS[rim][1]
			if rim == 4: c.metallic = 0.1
			mi.set_surface_override_material(i, c if rim > 0 else null)
	for g in _glass_m: g.albedo_color.a = TINTS[tint][1]

## Opens and shuts a front door. side: -1 driver, 1 passenger.
func swing_door(side: int, hold := 0.55) -> void: CarDoor.swing(_body, id, side, hold)

func set_input(gas: float, brake: float, steer: float, hand: bool) -> void:
	_gas = gas; _brk = brake; _str = steer; _hand = hand
	if gas + brake > 0.01: sleeping = false

func honk() -> void:
	Audio.at("horn", global_position, 0.0, 1.0 if spec.m < 3000 else 0.6)
	Game.world.peds.honked = global_position
func speed_kmh() -> float: return linear_velocity.length() * 3.6
func fwd_speed() -> float: return linear_velocity.dot(-global_basis.z)

## Pressing the same side again switches the indicator off.
func indicate(side: int) -> void:
	signal_dir = 0 if signal_dir == side else side
	_signal_turned = false
	_blink_t = 0.0

func _indicators(dt: float) -> void:
	if signal_dir != 0:
		var turned := _str * signal_dir
		if turned > 0.35 and linear_velocity.length() > 1.0: _signal_turned = true
		elif _signal_turned and turned < 0.05: signal_dir = 0          # cancels itself after the turn
	var was: bool = _lamps.left.visible or _lamps.right.visible
	_blink_t = fmod(_blink_t + dt, 0.72)
	var on := signal_dir != 0 and driver != null and _blink_t < 0.38
	_lamps.left.visible = on and signal_dir < 0
	_lamps.right.visible = on and signal_dir > 0
	if on != was and driver and signal_dir != 0: Audio.ui("ui_ok", -26.0 if on else -30.0)
	_lamps.reverse.visible = driver != null and gear == 0 and _brk > 0.02

## Rights a car that rolled over, settles one that is stuck and brings one back that left the land.
func recover() -> bool:
	if _recover_cd > 0.0: return false
	if linear_velocity.length() > 6.0 and global_basis.y.y > 0.5:
		Game.toast.emit("Slow down first")
		return false
	_recover_cd = 2.5
	if in_water or global_position.y < -8.0:
		to_road()
		return true
	var y := global_rotation.y
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 12.0, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	global_transform = Transform3D(Basis(Vector3.UP, y), Vector3(global_position.x, h.position.y + 0.35 if h else global_position.y + 0.3, global_position.z))
	_still()
	return true

func to_road() -> void:
	global_transform = Game.world.traffic.free_slot(global_position, self)
	_still()

func _still() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()

func torque_at(r: float) -> float:
	var x: float = r / spec.red
	return spec.tq * clampf(0.62 + 0.75 * x - 0.52 * x * x, 0.0, 1.0) * (1.0 if x < 1.0 else 0.0)

func _physics_process(dt: float) -> void:
	_hit_cd -= dt
	_recover_cd -= dt
	if global_position.y < -25.0 and Game.world: to_road()
	if driver == null and sleeping: return
	var sp := get_world_3d().direct_space_state
	var up := global_basis.y
	var v := fwd_speed()
	# steering: slower and shallower at speed, with natural self-centring
	var lock: float = spec.steer / (1.0 + maxf(0.0, absf(v) - 4.0) * 0.062)
	_steer = move_toward(_steer, -_str * lock, dt * (2.4 if absf(_str) > 0.05 else 3.4) * (0.5 + lock))
	var pull: float = 0.022 * (1.0 - smoothstep(0.0, 35.0, health)) * (1.0 if spec.m > 1500.0 else -1.0)      # bent steering drags to one side
	# pedal logic: brake becomes reverse when stopped
	var gas := _gas
	var brake := _brk
	var rev := false
	if gear == 0:
		if _gas > 0.05 and v > -1.0: gear = 1
		else: rev = true; gas = _brk; brake = _gas
	elif _brk > 0.05 and v < 0.8 and _gas < 0.05: gear = 0; rev = true; gas = _brk; brake = 0.0
	if driver == null: brake = maxf(brake, 0.6)
	if in_water or health <= 0.0: gas = 0.0
	gas *= lerpf(0.55, 1.0, smoothstep(5.0, 60.0, health))          # a battered engine pulls less
	var ratio: float = (3.6 if rev else spec.gears[gear - 1]) * spec.fin
	var wr: float = wheels[0].r
	var wheel_rpm := absf(v) / wr * 9.549
	rpm = lerpf(rpm, clampf(maxf(wheel_rpm * ratio, 850.0 + gas * 1500.0), 850.0, spec.red * 1.02), 1.0 - exp(-14.0 * dt))
	_shift = maxf(0.0, _shift - dt)
	if not rev and _shift <= 0.0:
		if wheel_rpm * ratio > spec.red * lerpf(0.55, 0.92, gas) and gear < spec.gears.size():
			gear += 1
			_shift = 0.28
		elif gear > 1 and wheel_rpm * spec.gears[gear - 2] * spec.fin < spec.red * lerpf(0.36, 0.62, gas):
			gear -= 1
			_shift = 0.2
	var drive := 0.0
	if _shift < 0.12: drive = torque_at(rpm) * gas * ratio * 0.88 / wr * (-1.0 if rev else 1.0)
	if rev and v < -9.0: drive = 0.0
	var eng_brake := -signf(v) * minf(absf(v) * 40.0, 700.0) * (1.0 - gas)
	var driven := 4 if spec.drive == "a" else 2
	var wet: float = lerpf(1.0, 0.74, Game.wet)
	var maxslip := 0.0
	var grounded := 0
	for w in wheels:
		var top: Vector3 = global_transform * (w.pos + Vector3.UP * 0.30)
		var L: float = 0.30 + spec.rest * 0.5 + w.r
		var q := PhysicsRayQueryParameters3D.create(top, top - up * L, 1 | 4)
		q.exclude = [get_rid()]
		var h := sp.intersect_ray(q)
		w.contact = not h.is_empty()
		if not w.contact:
			w.comp = 0.0
			w.slip = 0.0
			continue
		grounded += 1
		var comp: float = L - top.distance_to(h.position)
		var off: Vector3 = h.position - global_position
		var pv := linear_velocity + angular_velocity.cross(off - global_basis * center_of_mass)
		var fz: float = maxf(0.0, spec.k * comp - spec.c * pv.dot(up) * 1.0)
		fz = minf(fz, mass * 9.81 * 1.6)
		w.comp = comp
		apply_force(up * fz, off)
		var b := global_basis
		if w.front: b = Basis(up, _steer + pull) * b
		var n: Vector3 = h.normal
		var fw := (-b.z).slide(n).normalized()
		var rt := fw.cross(n)
		var vl := pv.dot(fw)
		var vs := pv.dot(rt)
		var sand: bool = h.collider is Node and h.collider.has_meta("sand")
		var mu: float = spec.mu * wet * (0.62 if sand else 1.0)
		var lim := mu * fz
		var share := fz / 9.81
		var fy := -vs * share / dt * 0.42
		var fx := eng_brake * 0.25
		if spec.drive == "a" or (spec.drive == "f") == w.front: fx += drive / driven
		fx -= clampf(vl * share / dt * 0.6, -1.0, 1.0) * lim * brake * (0.99 if w.front else 0.80) if absf(vl) > 0.02 else 0.0
		if sand: fx -= vl * mass * 0.10
		var limy := lim
		if _hand and not w.front:
			fx = -clampf(vl * share / dt * 0.5, -lim * 0.75, lim * 0.75)
			limy = lim * 0.42
		if driver == null and brake > 0.0 and absf(v) < 0.6: fx = -vl * share / dt * 0.35
		# anti-lock brakes: keep enough grip to steer around what one is braking for
		if brake > 0.0 and driver and not (_hand and not w.front):
			var room := sqrt(maxf(0.12, 1.0 - pow(minf(absf(fy) / maxf(limy, 1.0), 1.0), 2.0)))
			fx = clampf(fx, -lim * room, lim * room)
		var want := Vector2(fx, fy)
		var cap := Vector2(fx / maxf(lim, 1.0), fy / maxf(limy, 1.0)).length()
		if cap > 1.0:
			var fall := lerpf(1.0, 0.80, clampf(cap - 1.0, 0.0, 1.0))      # sliding tyres grip less
			want *= fall / cap
		w.slip = clampf((cap - 1.0) * 0.8, 0.0, 1.0) * clampf(pv.length() * 0.15, 0.0, 1.0)
		maxslip = maxf(maxslip, w.slip)
		var at = off + up * (0.18 * spec.H)              # raises the roll centre a little for stability
		apply_force(fw * want.x + rt * want.y, at)
		w.omega = vl / w.r if not (_hand and not w.front) else 0.0
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.62 * spec.cd * spec.W * 0.9 - linear_velocity * 14.0)
	if grounded > 1: apply_central_force(-up * linear_velocity.length_squared() * 0.9)
	_water()
	_indicators(dt)
	# sounds
	var on := driver != null
	_eng.volume_db = lerpf(_eng.volume_db, (-15.0 + gas * 8.0 + rpm / spec.red * 4.0) if on else -80.0, 0.2)
	_eng.pitch_scale = clampf(rpm / spec.red * 2.7 + 0.32, 0.3, 3.4)
	if on and not _eng.playing: _eng.play()
	elif not on and _eng.volume_db < -60 and _eng.playing: _eng.stop()
	_skid.volume_db = lerpf(_skid.volume_db, linear_to_db(maxf(0.0001, maxslip * 0.55 * (1.0 - Game.wet * 0.6))), 0.25)
	if maxslip > 0.1 and not _skid.playing: _skid.play()
	elif maxslip < 0.02 and _skid.volume_db < -50: _skid.stop()
	var night = on and (Game.night_amount() > 0.25 or manual_lights or Game.wx[2] > 0.004)
	for l in _beams: l.visible = night
	if _head_m: _head_m.emission_energy_multiplier = 5.0 if night else (0.6 if on else 0.0)
	if _tail_m: _tail_m.emission_energy_multiplier = 5.0 if on and brake > 0.1 else (1.4 if night else 0.0)
var _steer := 0.0

func _process(dt: float) -> void:
	if sleeping and driver == null: return
	for w in wheels:
		w.spin = fposmod(w.spin + w.omega * dt, TAU)
		var n: MeshInstance3D = w.node
		var target: float = w.base.origin.y + clampf(w.comp - spec.rest * 0.5, -spec.rest * 0.5, spec.rest)
		n.position.y = lerpf(n.position.y, target, 0.35)
		n.basis = Basis(Vector3.UP, _steer if w.front else 0.0) * Basis(Vector3.RIGHT, w.spin) * w.base.basis
	if cluster == null and driver != null and driver == Game.player: cluster = Cluster.fit(self, _wheel_node)
	if _wheel_node: _wheel_node.rotation = Vector3(-(-0.42), 0, 0) + Vector3(0, 0, -_steer * 5.0)

func _water() -> void:
	in_water = false
	if global_position.x < 50.0 or Game.world == null: return
	var d: float = Game.world.water_height(global_position) - global_position.y
	if d > 0.0:
		in_water = d > 0.75
		apply_central_force(Vector3.UP * mass * 9.81 * clampf(d * 0.62, 0.0, 0.93) - linear_velocity * mass * clampf(d, 0.0, 1.5) * 0.9)
		apply_torque(-angular_velocity * mass * 0.6 * d)

func _check_hit() -> void:
	if _hit_cd > 0.0: return
	var dv := (_last_v - linear_velocity).length()
	if dv < 2.4: return
	_hit_cd = 0.3
	Audio.at("crash", global_position, clampf(dv - 12.0, -14.0, 3.0))
	health = maxf(0.0, health - dv * 1.7)
	_scuff()
	if driver and driver.has_method("shake"): driver.shake(clampf(dv * 0.08, 0.1, 1.0))
	if driver: Input.start_joy_vibration(0, 0.4, clampf(dv * 0.07, 0.2, 1.0), 0.25)
	dent(global_transform.affine_inverse() * _hit_point, clampf(dv * 0.018, 0.03, 0.22))
	if health < 35.0: _add_smoke()
var _last_v := Vector3.ZERO
var _hit_point := Vector3.ZERO

func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	if s.get_contact_count() > 0: _hit_point = s.get_contact_collider_position(0)
	_last_v = _prev_v
	_prev_v = s.linear_velocity
var _prev_v := Vector3.ZERO

## Pushes nearby panel vertices inwards around the impact.
func dent(p: Vector3, depth: float) -> void:
	CarDoor.shut(_body)
	var src := _body.mesh
	var out := ArrayMesh.new()
	var lp := Vector3(-p.x, p.y, -p.z)         # model space is turned by 180 degrees
	var c := Vector3(0, spec.H * 0.4, 0)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(health * 100.0)
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for q in vs.size():
			var d := vs[q].distance_to(lp)
			if d < 0.85:
				var f := pow(1.0 - d / 0.85, 1.5)
				vs[q] += ((c - vs[q]).normalized() + Vector3(rnd.randf_range(-0.2, 0.2), rnd.randf_range(-0.2, 0.2), rnd.randf_range(-0.2, 0.2))) * depth * f
		a[Mesh.ARRAY_VERTEX] = vs
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, src.surface_get_material(i))
	_body.mesh = out
	_dented = true

## Restores saved damage: condition, bodywork and smoke.
func apply_wear(h: float) -> void:
	health = clampf(h, 0.0, 100.0)
	_scuff()
	var spots := [Vector3(-0.42, 0.42, -0.48), Vector3(0.44, 0.40, 0.46), Vector3(0.45, 0.42, -0.46), Vector3(-0.44, 0.42, 0.40)]
	for i in mini(4, int((100.0 - health) / 18.0)): dent(spots[i] * Vector3(spec.W, spec.H, spec.L), 0.14)
	if health < 35.0: _add_smoke()

func _scuff() -> void: if _paint_m is CarPaint: _paint_m.scuff = (100.0 - health) / 100.0 * 0.9

func repair() -> void:
	health = 100.0
	_scuff()
	if _paint_m is CarPaint: _paint_m.wear = 0.0
	CarDoor.shut(_body)
	var fresh: Dictionary = visual(id, paint)
	_body.mesh = fresh.body.mesh
	fresh.root.free()
	_dented = false
	if _smoke: _smoke.queue_free(); _smoke = null

func _add_smoke() -> void:
	if _smoke: return
	_smoke = GPUParticles3D.new()
	_smoke.amount = 28
	_smoke.lifetime = 2.2
	_smoke.position = Vector3(0, spec.H * 0.62, -spec.L * 0.36)
	_smoke.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 18.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.3, 0.3, 0.3, 0.0), Color(0.35, 0.35, 0.36, 0.35), Color(0.5, 0.5, 0.5, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	_smoke.process_material = pm
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var rg := GradientTexture2D.new()
	rg.fill = GradientTexture2D.FILL_RADIAL
	rg.fill_from = Vector2(0.5, 0.5)
	rg.fill_to = Vector2(0.5, 0.0)
	var g2 := Gradient.new()
	g2.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	rg.gradient = g2
	m.albedo_texture = rg
	q.material = m
	_smoke.draw_pass_1 = q
	add_child(_smoke)

## Low sports cars seat the driver leaning back so the head clears the roof.
static func lean(kind: String) -> float: return 0.30 if kind == "vireo" else 0.0

func recline() -> float: return lean(id)

## The front passenger seat mirrors the driver seat.
static func beside_driver(s: Vector3) -> Vector3: return Vector3(-s.x, s.y, s.z)

var passenger: Human
func can_carry() -> bool: return passenger == null and id != "coastliner"

## Puts somebody into the front passenger seat.
func take_passenger(h: Human) -> void:
	passenger = h
	h.reparent(self, false)
	h.position = beside_driver(seat.position) + seat_offset(id, h.pelvis_rest())
	h.rotation = Vector3(lean(id), 0, 0)
	h.play("ride", 1.0, 0.0)

func let_out(to: Node3D, at: Vector3) -> Human:
	var h := passenger
	passenger = null
	h.reparent(to, false)
	h.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), at)
	return h

func driver_offset(pelvis: float) -> Vector3: return seat_offset(id, pelvis)

## Keeps the hips on the seat after the body is tilted around its feet.
static func seat_offset(kind: String, pelvis: float) -> Vector3:
	return Vector3(0, 0.06 if lean(kind) == 0.0 else 0.0, 0) - Basis(Vector3.RIGHT, lean(kind)) * Vector3(0, pelvis, 0)

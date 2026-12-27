class_name Aftermath
extends Node3D
## What the end of High Water leaves behind in the city: newspapers, banners and an open dock, or a gate, a new roof and new awnings.
const GATE_X := 433.4                 ## on the dock of Lantern Key, just behind the arch
const STANDS := [Vector3(-1.7, 0.15, 34.0), Vector3(-1.7, 0.15, 146.0), Vector3(-219.4, 0.15, 30.0), Vector3(-26.0, 0.15, 446.0), Vector3(446.8, 0.15, -58.0)]
var way := ""
var gate := 0.0                       ## 0 shut, 1 open
var guests: Array[Human] = []
var _parts: Array[Node3D] = []
var _acts: Array = []
var _leaf: AnimatableBody3D
var _hold := 0.0

func apply(w: String) -> void:
	if w == way: return
	way = w
	for n in _parts: if is_instance_valid(n): n.queue_free()
	_parts.clear()
	guests.clear()
	for a in _acts: Game.world.interact.erase(a)
	_acts.clear()
	_leaf = null
	match way:
		"press": _press()
		"deal": _deal()

func _add(k: MeshKit) -> void: _parts.append(Game.world.piece(k))

static func _text(k: MeshKit, t: String, p: Vector3, yaw: float, h: float, c: Color) -> void: k.sign_at(TranslationServer.translate(t), p, yaw, h, c)

func _press() -> void:
	var k := MeshKit.new()
	var ink := Color(0.10, 0.10, 0.11)
	for p in STANDS:                  # newspaper stands with the front page on top
		var yaw := PI / 2 if p.x > -10.0 and p.x < 100.0 else 0.0
		k.xf = Transform3D(Basis(Vector3.UP, yaw), p)
		k.box("paint", Vector3(0, 0.5, 0), Vector3(0.62, 1.0, 0.46), Color(0.12, 0.36, 0.42))
		k.box("paint", Vector3(0, 1.42, 0.0), Vector3(0.94, 0.84, 0.05), Color(0.95, 0.94, 0.90), true)
		for s in [-1.0, 1.0]:
			_text(k, "BAY FOR ALL", Vector3(0, 1.66, 0.035 * s), 0.0 if s > 0 else PI, 0.13, ink)
			k.box("window", Vector3(-0.22, 1.36, 0.028 * s), Vector3(0.38, 0.28, 0.01), Color(0.45, 0.60, 0.68, 0.4))
			for q in 5: k.box("paint", Vector3(0.21, 1.47 - q * 0.055, 0.028 * s), Vector3(0.36, 0.016, 0.01), Color(0.45, 0.45, 0.45))
		for q in 6: k.box("paint", Vector3(0, 1.01 + q * 0.012, 0), Vector3(0.44, 0.011, 0.34), Color(0.92, 0.91, 0.87))
		k.solid(Vector3(0, 0.9, 0), Vector3(0.94, 1.8, 0.46))
	k.xf = Transform3D.IDENTITY
	# a banner between the first posts of both docks
	for d in Key.DOCKS:
		var out := signf(d.b - d.a)
		var at := Vector3(d.a + out * 1.0, 3.72, d.z)
		k.box("paint", at, Vector3(0.04, 0.62, 3.3), Color(0.97, 0.94, 0.86), true)
		for s in [-1.0, 1.0]: _text(k, "OPEN TO ALL", at + Vector3(0.05 * s, 0, 0), PI / 2 * s, 0.34, Color(0.82, 0.25, 0.18))
		for q in 9:                   # Iris's lanterns along the rail
			var x: float = d.a + out * (6.0 + q * 6.0)
			if absf(x - d.b) < 1.0 or q % 2 == 0: continue
			k.box("lamp", Vector3(x, 1.12, d.z - Key.DOCK_W - 0.08), Vector3(0.24, 0.30, 0.24), Key.GLOW[q % 5], true)
	_add(k)
	# Nadia's tables are full
	for q in 4:
		var h := Human.make("ped0%d" % [2, 7, 4, 8][q])
		add_child(h)
		h.global_position = City.CAFE + Vector3(5.4 + 0.5 * (q % 2), 0.02, 3.4 + (q / 2) * 5.4 + 1.05 * (q % 2))
		h.rotation.y = 0.0 if q % 2 else PI
		h.play("talk" if q % 3 == 0 else "idle")
		guests.append(h)
		_parts.append(h)

func _deal() -> void:
	var k := MeshKit.new()
	var z: float = Key.DOCKS[1].z
	var W := Key.DOCK_W
	var dark := Color(0.09, 0.10, 0.11)
	# fixed wings and posts, the leaf in the middle moves
	for s in [-1.0, 1.0]:
		k.box("metal_dark", Vector3(GATE_X, 1.1, z + s * 0.72), Vector3(0.10, 2.2, 0.10), dark)
		for q in 6: k.box("metal_dark", Vector3(GATE_X, 1.05, z + s * (0.84 + q * 0.15)), Vector3(0.03, 2.0, 0.03), dark)
		for h in [0.12, 2.0]: k.box("metal_dark", Vector3(GATE_X, h, z + s * 1.2), Vector3(0.05, 0.06, 0.95), dark, true)
		k.solid(Vector3(GATE_X, 1.2, z + s * 1.24), Vector3(0.12, 2.4, 1.04))
	k.box("paint", Vector3(GATE_X, 2.42, z), Vector3(0.08, 0.42, 2.4), Color(0.93, 0.91, 0.85), true)
	for s in [-1.0, 1.0]: _text(k, "VALE MARINA · PRIVATE", Vector3(GATE_X + 0.07 * s, 2.42, z), PI / 2 * s, 0.17, Color(0.10, 0.12, 0.16))
	# the lighthouse has its new copper roof, one scaffold still stands
	var top := Port.LIGHTHOUSE + Vector3.UP * (1.0 + 6 * 4.4 + 2.86)
	Port._cyl(k, "paint", top, 2.42, 0.16, 2.0, Color(0.62, 0.34, 0.20), 24)
	Port._cyl(k, "paint", top - Vector3.UP * 0.10, 2.50, 2.50, 0.12, Color(0.72, 0.42, 0.25), 24)
	k.box("chrome", top + Vector3.UP * 2.6, Vector3(0.06, 1.4, 0.06))
	var c := Port.LIGHTHOUSE + Vector3(-5.6, 0, 0)
	for x in [-0.7, 0.7]:
		for s in [-1.0, 1.0]: k.box("metal_dark", c + Vector3(x, 3.0, s * 1.4), Vector3(0.06, 6.0, 0.06), Color(0.55, 0.56, 0.58))
	for h in [2.0, 4.0, 5.8]: k.box("wood", c + Vector3.UP * h, Vector3(1.4, 0.06, 2.9), Color(0.8, 0.66, 0.46), true)
	k.solid(c + Vector3.UP * 3.0, Vector3(1.5, 6.0, 2.9))
	# striped awnings and a plaque at the cafe
	var a := City.CAFE + Vector3(-1.95, 0, 3.0)
	for q in 9:
		var col := Color(0.86, 0.30, 0.24) if q % 2 == 0 else Color(0.97, 0.95, 0.90)
		var z0 := a.z - 8.1 + q * 1.8
		k.quad("fabric", Vector3(a.x + 1.5, 2.72, z0 + 1.8), Vector3(a.x + 1.5, 2.72, z0), Vector3(a.x, 3.2, z0), Vector3(a.x, 3.2, z0 + 1.8), Vector2.ZERO, Vector2.ONE, col)
		k.quad("fabric", Vector3(a.x + 1.5, 2.50, z0 + 1.8), Vector3(a.x + 1.5, 2.50, z0), Vector3(a.x + 1.5, 2.72, z0), Vector3(a.x + 1.5, 2.72, z0 + 1.8), Vector2.ZERO, Vector2.ONE, col)
	_add(k)
	_leaf = AnimatableBody3D.new()
	_leaf.sync_to_physics = false
	_leaf.position = Vector3(GATE_X, 0, z - 0.66)
	var g := MeshKit.new()
	for q in 9: g.box("metal_dark", Vector3(0, 1.05, 0.06 + q * 0.15), Vector3(0.03, 2.0, 0.03), dark)
	for h in [0.12, 1.1, 2.0]: g.box("metal_dark", Vector3(0, h, 0.66), Vector3(0.05, 0.07, 1.30), dark, true)
	g.box("chrome", Vector3(0, 1.0, 1.2), Vector3(0.12, 0.16, 0.06))
	var mi := MeshInstance3D.new()
	mi.mesh = g.build(Mats.m)
	_leaf.add_child(mi)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.10, 2.1, 1.32)
	cs.shape = bx
	cs.position = Vector3(0, 1.05, 0.66)
	_leaf.add_child(cs)
	add_child(_leaf)
	_parts.append(_leaf)
	gate = 0.0
	_acts.append(Game.world.add_interact(Vector3(GATE_X, 0.1, z), 1.9, "Open the gate", open_gate, func() -> bool: return gate < 0.1))

func open_gate() -> void:
	_hold = 4.0
	Audio.at("door", _leaf.global_position, -6.0, 0.8)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_leaf): return
	_hold -= dt
	if is_instance_valid(Game.player) and gate > 0.5 and Game.player.global_position.distance_to(Vector3(GATE_X, 0, Key.DOCKS[1].z)) < 2.4: _hold = maxf(_hold, 1.0)
	var to := 1.0 if _hold > 0.0 else 0.0
	if gate == to: return
	gate = move_toward(gate, to, dt * 1.6)
	_leaf.rotation.y = -smoothstep(0.0, 1.0, gate) * PI * 0.5

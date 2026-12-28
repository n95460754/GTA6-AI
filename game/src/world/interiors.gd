class_name Interiors
extends Node3D
## Buildings people can walk into: shop, juice bar, hotel lobby, tower lobby with a viewing deck, warehouse,
## the arcade of the Moonlight Cinema, the Lantern Bakery, a clinic, a car showroom, the harbour office and Kai's home.
## The static half cuts the rooms into the city while it is generated (worker thread, see City and Port).
## The other half runs them: sliding doors, lamps, staff, visitors and what can be done inside.
const T := 0.3                 ## wall thickness
const WARM := Color(1.0, 0.86, 0.68)
const HOURS := {"clothes": [9.0, 22.0], "juice": [7.0, 23.0], "hotel": [0.0, 24.0], "lobby": [7.0, 23.0], "warehouse": [0.0, 24.0], "home": [0.0, 24.0], "arcade": [10.0, 24.0], "bakery": [6.0, 20.0], "clinic": [0.0, 24.0], "motors": [8.0, 21.0], "office": [6.0, 22.0]}
const WALLS := {"arcade": Color(0.30, 0.20, 0.42), "bakery": Color(0.96, 0.84, 0.66), "clinic": Color(0.86, 0.94, 0.93), "motors": Color(0.84, 0.85, 0.87), "office": Color(0.90, 0.88, 0.80)}
var here := {}                 ## the room the player stands in
var rooms: Array = []

# ---------------------------------------------------------------- building, runs on the worker thread

## Frame of a building: +z points out of the front, x runs to the right seen from the street.
static func frame(c: Vector3, r: Vector3) -> Transform3D: return Transform3D(Basis(r, Vector3.UP, r.cross(Vector3.UP)), c)

static func bay(w: float) -> Array:
	var n := maxi(2, roundi(w / 2.6))
	var b := w / n
	return [-w / 2 + floorf(n * 0.5) * b, b]

static func thing(k: MeshKit, m: String, c: Vector3, s: Vector3, col: Color, hard := true) -> void:
	k.box(m, c, s, col, c.y - s.y * 0.5 > 0.05)
	if hard: k.solid(c, s)

## A wall seen from the room with openings [x0, x1, y0, y1] sorted from left to right.
static func holed(k: MeshKit, m: String, z: float, w: float, h: float, holes: Array, col: Color, out := false) -> void:
	var pieces: Array = []
	var x := -w / 2
	for q in holes:
		if q[0] > x: pieces.append([x, q[0], 0.0, h])
		if q[2] > 0.0: pieces.append([q[0], q[1], 0.0, q[2]])
		if q[3] < h: pieces.append([q[0], q[1], q[3], h])
		x = q[1]
	if x < w / 2: pieces.append([x, w / 2, 0.0, h])
	for p in pieces:
		if out: k.wall(m, Vector3(p[0], p[2], z), Vector3.RIGHT, Vector3.UP, p[1] - p[0], p[3] - p[2], col, Vector2(p[0], p[2]))
		else: k.wall(m, Vector3(p[1], p[2], z), Vector3.LEFT, Vector3.UP, p[1] - p[0], p[3] - p[2], col, Vector2(-p[1], p[2]))

## Floor, ceiling, inner walls and collision. `top` is where the solid upper floors end. Returns the room.
static func room(k: MeshKit, kind: String, xf: Transform3D, w: float, d: float, h: float, top: float, door: Array, holes: Array, floor_m := "in_tiles", wall_m := "in_wall", floor_c := Color.WHITE, wall_c := Color(0.94, 0.92, 0.88)) -> Dictionary:
	var keep := k.xf
	k.xf = xf
	var a := w / 2 - T
	var b := d / 2 - T
	k.wall(floor_m, Vector3(-w / 2, 0.02, d / 2), Vector3.RIGHT, Vector3.FORWARD, w, d, floor_c)
	k.wall("in_wall", Vector3(-w / 2, h, -d / 2), Vector3.RIGHT, Vector3.BACK, w, d, Color(0.95, 0.95, 0.94))
	k.wall(wall_m, Vector3(-w / 2, 0, -b), Vector3.RIGHT, Vector3.UP, w, h, wall_c)
	k.wall(wall_m, Vector3(-a, 0, d / 2), Vector3.FORWARD, Vector3.UP, d, h, wall_c)
	k.wall(wall_m, Vector3(a, 0, -d / 2), Vector3.BACK, Vector3.UP, d, h, wall_c)
	holed(k, wall_m, b, w, h, holes, wall_c)
	k.solid(Vector3(0, h / 2, -d / 2 + T / 2), Vector3(w, h, T))
	for s in [-1.0, 1.0]: k.solid(Vector3(s * (w / 2 - T / 2), h / 2, 0), Vector3(T, h, d))
	var l: float = door[0] + w / 2
	var r: float = w / 2 - door[0] - door[1]
	k.solid(Vector3(-w / 2 + l / 2, h / 2, d / 2 - T / 2), Vector3(l, h, T))
	k.solid(Vector3(w / 2 - r / 2, h / 2, d / 2 - T / 2), Vector3(r, h, T))
	k.solid(Vector3(door[0] + door[1] / 2, (door[2] + h) / 2, d / 2 - T / 2), Vector3(door[1], h - door[2], T))
	k.solid(Vector3(0, (h + top) / 2, 0), Vector3(w, top - h, d))
	var o := {"kind": kind, "xf": xf, "w": w, "d": d, "h": h, "door": door[0] + door[1] / 2, "dw": door[1], "dh": door[2], "glass": kind != "warehouse", "staff": [], "spots": [], "lights": [], "acts": []}
	Callable(Interiors, "_fit_" + kind).call(k, o, a, b)
	k.xf = keep
	k.rooms.append(o)
	if o.glass: k.doors.append([xf * Vector3(o.door, 0, d / 2 + 0.3), xf.basis.z, o.spots.map(func(p: Vector3) -> Vector3: return xf * p), kind])
	return o

## Ground floor behind City.storefront(..., open = true).
static func shopfront(k: MeshKit, kind: String, xf: Transform3D, w: float, d: float, gh: float, top: float) -> void:
	var b := bay(w)
	var s := gh - 0.95
	var holes := [[-w / 2 + T, b[0], 0.45, s], [b[0], b[0] + b[1], 0.0, s], [b[0] + b[1], w / 2 - T, 0.45, s]]
	room(k, kind, xf, w, d, gh - 0.35, top, [b[0] + 0.05, b[1] - 0.1, 2.42], holes, "in_tiles", "in_wall", Color.WHITE, WALLS.get(kind, Color(0.94, 0.92, 0.88)))

static func _plant(k: MeshKit, p: Vector3, s := 1.3) -> void:
	k.prop("potted_plant_02", p, p.x * 3.0 + p.z, s)
	k.solid(p + Vector3.UP * 0.5, Vector3(0.45, 1.0, 0.45))

static func _panel(k: MeshKit, o: Dictionary, p: Vector3, s: Vector3, e := 2.6, r := 9.0, col := WARM) -> void:
	k.box("neon", p - Vector3.UP * 0.03, Vector3(s.x, 0.05, s.z), col * 0.8, true)
	o.lights.append([p - Vector3.UP * 0.5, r, e, col])

static func _sofa(k: MeshKit, p: Vector3, yaw: float, w: float, col: Color) -> void:
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.box("fabric", Vector3(0, 0.24, 0), Vector3(w, 0.36, 0.9), col)
	k.box("fabric", Vector3(0, 0.58, -0.36), Vector3(w, 0.56, 0.2), col * 0.92)
	for s in [-1.0, 1.0]: k.box("fabric", Vector3(s * (w / 2 - 0.1), 0.42, 0), Vector3(0.2, 0.46, 0.9), col * 0.88)
	for q in int(w / 0.75): k.box("fabric", Vector3(-w / 2 + 0.24 + (q + 0.5) * (w - 0.48) / int(w / 0.75), 0.47, 0.06), Vector3((w - 0.48) / int(w / 0.75) - 0.03, 0.13, 0.72), col * 1.06)
	k.solid(Vector3(0, 0.42, 0), Vector3(w, 0.84, 0.9))
	k.xf = keep

static func _counter(k: MeshKit, p: Vector3, s: Vector3, body: Color, top: Color) -> void:
	thing(k, "in_wood", p + Vector3.UP * (s.y / 2), s, body)
	k.box("paint", p + Vector3.UP * (s.y + 0.02), Vector3(s.x + 0.12, 0.05, s.z + 0.12), top, true)

static func _picture(k: MeshKit, p: Vector3, n: Vector3, w: float, h: float, seed: int) -> void:
	var R := RandomNumberGenerator.new()
	R.seed = seed
	var r := Vector3.UP.cross(n)
	k.box("metal_dark", p, r.abs() * (w + 0.12) + n.abs() * 0.05 + Vector3.UP * (h + 0.12), Color(0.08, 0.07, 0.06), true)
	var base := Color.from_hsv(R.randf(), 0.35, 0.75)
	k.box("paint", p + n * 0.02, r.abs() * w + n.abs() * 0.04 + Vector3.UP * h, base, true)
	for q in 5:      # abstract coast: bands and a sun
		var y := -h / 2 + h * (q + 0.5) / 7.0
		k.box("paint", p + n * (0.03 + q * 0.002) + Vector3.UP * y, r.abs() * w + n.abs() * 0.03 + Vector3.UP * h / 7.0, Color.from_hsv(R.randf(), 0.55, 0.35 + q * 0.1), true)
	k.box("paint", p + n * 0.05 + Vector3.UP * h * 0.22 + r * R.randf_range(-0.25, 0.25) * w, r.abs() * h * 0.18 + n.abs() * 0.02 + Vector3.UP * h * 0.18, Color(1.0, 0.72, 0.30), true)

static func _fit_clothes(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var R := RandomNumberGenerator.new()
	R.seed = 41
	var h: float = o.h
	k.wall("in_wood", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.80, 0.62, 0.45))
	for row in 2:                       # rails of clothes
		for q in 4:
			var c := Vector3(-a + 3.0 + q * 4.6, 0, 3.4 - row * 4.2)
			if absf(c.x - o.door) < 1.6: continue
			for s in [-1.0, 1.0]: k.box("in_steel", c + Vector3(s * 1.15, 0.72, 0), Vector3(0.05, 1.44, 0.05), Color(0.7, 0.7, 0.72))
			k.box("in_steel", c + Vector3.UP * 1.44, Vector3(2.35, 0.04, 0.04), Color(0.7, 0.7, 0.72))
			k.box("in_steel", c + Vector3.UP * 0.05, Vector3(2.35, 0.05, 0.42), Color(0.7, 0.7, 0.72))
			var hue := R.randf()
			for g in 15:
				var L := R.randf_range(0.62, 0.92)
				k.box("fabric", c + Vector3(-1.0 + g * 0.143, 1.40 - L / 2, 0), Vector3(0.075, L, 0.44), Color.from_hsv(fposmod(hue + R.randf_range(-0.06, 0.06), 1.0), R.randf_range(0.1, 0.6), R.randf_range(0.25, 0.9)), true)
			k.solid(c + Vector3.UP * 0.75, Vector3(2.4, 1.5, 0.5))
	for s in [-1.0, 1.0]:               # shelves with folded clothes
		for lv in 4:
			k.box("in_wood", Vector3(s * (a - 0.25), 0.5 + lv * 0.55, -0.6), Vector3(0.5, 0.05, b * 1.3), Color(0.62, 0.46, 0.32), true)
			for q in 9: k.box("fabric", Vector3(s * (a - 0.27), 0.62 + lv * 0.55, -0.6 - b * 0.6 + q * b * 0.15), Vector3(0.36, 0.19, 0.42), Color.from_hsv(R.randf(), 0.35, R.randf_range(0.35, 0.9)))
		k.solid(Vector3(s * (a - 0.25), 1.2, -0.6), Vector3(0.5, 2.4, b * 1.3))
	_counter(k, Vector3(-3.5, 0, -b + 2.2), Vector3(3.6, 1.0, 0.7), Color(0.55, 0.38, 0.26), Color(0.92, 0.90, 0.86))
	thing(k, "metal_dark", Vector3(-4.4, 1.2, -b + 2.2), Vector3(0.36, 0.3, 0.3), Color(0.1, 0.1, 0.11), false)
	k.box("paint", Vector3(-3.5, 2.0, -b + 0.05), Vector3(6.0, 2.2, 0.06), Color(0.10, 0.34, 0.36))
	k.sign_at("Threadline", Vector3(-3.5, 2.2, -b + 0.1), 0.0, 0.72, Color(1.0, 0.78, 0.45), true)
	for q in 3:                         # fitting rooms
		var x := 2.4 + q * 1.7
		k.box("fabric", Vector3(x, 1.2, -b + 1.4), Vector3(1.35, 2.1, 0.06), Color(0.70, 0.28, 0.24))
		for s in [-0.8, 0.8]: thing(k, "in_wall", Vector3(x + s, 1.25, -b + 0.7), Vector3(0.1, 2.5, 1.4), Color(0.9, 0.88, 0.84))
	k.solid(Vector3(4.1, 1.2, -b + 0.7), Vector3(5.2, 2.4, 1.4))
	_plant(k, Vector3(a - 0.8, 0, b - 0.8))
	for x in [-6.0, 0.0, 6.0]: for z in [-3.6, 3.0]: _panel(k, o, Vector3(x, h, z), Vector3(2.6, 0, 0.5), 1.5, 8.0)
	o.staff = [["ped04", Vector3(-3.3, 0, -b + 1.2), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.3), Vector3(o.door + 0.2, 0, 1.4), Vector3(-1.2, 0, 1.3), Vector3(3.2, 0, 1.3), Vector3(2.4, 0, -3.2)]
	o.acts = [["Shop at Threadline", Vector3(-3.4, 0, -b + 3.4), 2.4]]

static func _fit_juice(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_tiles", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(1.0, 0.88, 0.76))
	k.box("paint", Vector3(0, 1.4, -b + 0.03), Vector3(a * 2, 2.8, 0.05), Color(0.93, 0.40, 0.16))
	_counter(k, Vector3(0, 0, -b + 2.6), Vector3(a * 1.5, 1.08, 0.75), Color(0.90, 0.70, 0.48), Color(0.96, 0.95, 0.92))
	k.sign_at("Papaya Juice", Vector3(0, 3.0, -b + 0.12), 0.0, 0.5, Color(1.0, 0.86, 0.40), true)
	for q in 3:                         # menu boards
		k.box("metal_dark", Vector3(-2.6 + q * 2.6, 2.1, -b + 0.12), Vector3(2.2, 0.95, 0.06), Color(0.04, 0.06, 0.06))
		for l in 4: k.box("neon", Vector3(-2.9 + q * 2.6, 2.4 - l * 0.19, -b + 0.16), Vector3(1.0 + (l * 7 + q * 3) % 5 * 0.12, 0.035, 0.01), Color(1.0, 0.92, 0.75) * 0.5, true)
	for q in 6:                         # jars of fruit and blenders
		var x := -a * 0.62 + q * 0.62
		k.box("paint", Vector3(x, 1.28, -b + 2.6), Vector3(0.24, 0.34, 0.24), Color.from_hsv(0.02 + q * 0.055, 0.85, 0.9))
		k.box("in_steel", Vector3(x, 1.47, -b + 2.6), Vector3(0.27, 0.05, 0.27), Color(0.7, 0.7, 0.7))
	thing(k, "in_steel", Vector3(0, 0.45, -b + 0.55), Vector3(a * 1.5, 0.9, 0.7), Color(0.6, 0.6, 0.62))
	for q in 4:
		k.box("metal_dark", Vector3(-2.4 + q * 1.5, 1.0, -b + 0.55), Vector3(0.22, 0.2, 0.22), Color(0.12, 0.12, 0.13))
		k.box("glass_rail", Vector3(-2.4 + q * 1.5, 1.27, -b + 0.55), Vector3(0.18, 0.34, 0.18))
	for p in [Vector3(-a + 1.6, 0, 3.8), Vector3(-a + 1.6, 0, 0.6), Vector3(a - 1.6, 0, 3.8), Vector3(a - 1.6, 0, 0.6)]:
		k.prop("outdoor_table_chair_set_01", p + Vector3.UP * 0.02, p.x + p.z)
		k.solid(p + Vector3.UP * 0.4, Vector3(0.7, 0.8, 0.7))
	for q in 5:                         # stools at the counter
		var p := Vector3(-3.2 + q * 1.6, 0, -b + 3.6)
		k.box("in_steel", p + Vector3.UP * 0.36, Vector3(0.07, 0.72, 0.07), Color(0.7, 0.7, 0.7))
		k.box("fabric", p + Vector3.UP * 0.76, Vector3(0.38, 0.1, 0.38), Color(0.12, 0.50, 0.46), true)
	_plant(k, Vector3(-a + 0.7, 0, b - 0.7))
	_plant(k, Vector3(a - 0.7, 0, b - 0.7))
	_picture(k, Vector3(-a + 0.05, 1.9, 0.6), Vector3.RIGHT, 2.0, 1.2, 5)
	_picture(k, Vector3(a - 0.05, 1.9, 0.6), Vector3.LEFT, 2.0, 1.2, 6)
	for x in [-3.2, 3.2]: for z in [-3.4, 3.2]: _panel(k, o, Vector3(x, h, z), Vector3(1.6, 0, 0.5), 1.7, 8.0)
	o.staff = [["ped02", Vector3(0.4, 0, -b + 1.5), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(0.6, 0, 1.0), Vector3(0.9, 0, -b + 4.5), Vector3(-1.4, 0, -b + 4.5)]
	o.acts = [["Eat a papaya bowl ($14)", Vector3(0.4, 0, -b + 3.9), 2.2]]

static func _fit_hotel(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_tiles", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.98, 0.92, 0.84))
	k.box("in_wood", Vector3(0, h / 2, -b + 0.06), Vector3(a * 1.2, h, 0.12), Color(0.52, 0.36, 0.25))
	_counter(k, Vector3(0, 0, -b + 2.4), Vector3(5.6, 1.12, 0.8), Color(0.38, 0.25, 0.17), Color(0.94, 0.92, 0.88))
	k.box("neon", Vector3(0, 0.12, -b + 2.82), Vector3(5.5, 0.05, 0.03), WARM * 0.8, true)
	k.sign_at("Reception", Vector3(0, 2.55, -b + 0.16), 0.0, 0.4, Color(1.0, 0.84, 0.55))
	for q in 12: k.box("in_steel", Vector3(-1.65 + (q % 6) * 0.66, 1.55 + (q / 6) * 0.4, -b + 0.15), Vector3(0.09, 0.16, 0.05), Color(0.9, 0.65, 0.3))
	for s in [-1.0, 1.0]:               # lifts
		var x: float = s * (a - 1.7)
		k.box("metal_dark", Vector3(x, 1.2, -b + 0.05), Vector3(2.0, 2.4, 0.1), Color(0.14, 0.13, 0.12))
		for t in [-0.46, 0.46]: k.box("in_steel", Vector3(x + t, 1.12, -b + 0.12), Vector3(0.88, 2.2, 0.04), Color(0.72, 0.62, 0.42))
		k.box("neon", Vector3(x, 2.55, -b + 0.1), Vector3(0.4, 0.14, 0.03), Color(1.0, 0.7, 0.3) * 0.7, true)
		for z in [-2.6, 3.0]:
			thing(k, "in_wall", Vector3(s * a * 0.52, h / 2, z), Vector3(0.6, h, 0.6), Color(0.95, 0.93, 0.9))
			k.box("neon", Vector3(s * a * 0.52, h - 0.2, z), Vector3(0.66, 0.05, 0.66), WARM * 0.6, true)
		var c := Vector3(s * (a - 2.3), 0, 1.6)
		k.box("fabric", c + Vector3.UP * 0.03, Vector3(3.8, 0.02, 4.4), Color(0.16, 0.34, 0.36) if s < 0 else Color(0.62, 0.34, 0.26))
		_sofa(k, c + Vector3(0, 0, -1.6), 0.0, 2.3, Color(0.85, 0.78, 0.66))
		_sofa(k, c + Vector3(0, 0, 1.7), PI, 2.3, Color(0.85, 0.78, 0.66))
		thing(k, "in_wood", c + Vector3(0, 0.2, 0.05), Vector3(1.2, 0.4, 0.7), Color(0.40, 0.27, 0.18))
		_plant(k, Vector3(s * (a - 0.7), 0, b - 0.8), 1.5)
		_picture(k, Vector3(s * (a - 0.05), 2.0, 1.6), Vector3(-s, 0, 0), 2.6, 1.4, 20 + int(s))
	for x in [-a * 0.6, 0.0, a * 0.6]: for z in [-b * 0.5, b * 0.45]: _panel(k, o, Vector3(x, h, z), Vector3(1.1, 0, 1.1), 1.8, 9.0)
	o.staff = [["ped07", Vector3(0.6, 0, -b + 1.3), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(0.6, 0, 0.6), Vector3(-1.4, 0, -b + 4.2), Vector3(1.8, 0, -b + 4.2)]
	o.acts = [["Take a room until morning ($40)", Vector3(0, 0, -b + 3.7), 2.4]]

static func _fit_lobby(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_tiles", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.74, 0.77, 0.80))
	k.box("fabric", Vector3(o.door, 0.03, 8.0), Vector3(3.2, 0.02, 17.0), Color(0.10, 0.24, 0.34))
	thing(k, "in_wall", Vector3(0, h / 2, -7.0), Vector3(16, h, 12), Color(0.30, 0.36, 0.42))         # lift core
	for q in 4:
		var x := -5.4 + q * 3.6
		k.box("metal_dark", Vector3(x, 1.35, -0.96), Vector3(2.3, 2.7, 0.12), Color(0.10, 0.10, 0.11))
		for t in [-0.52, 0.52]: k.box("in_steel", Vector3(x + t, 1.25, -0.88), Vector3(1.0, 2.45, 0.05), Color(0.72, 0.74, 0.77))
		k.box("neon", Vector3(x, 2.88, -0.9), Vector3(0.5, 0.16, 0.05), Color(0.4, 0.85, 1.0) * 0.8, true)
	k.sign_at("Viewing deck", Vector3(-1.8 - 3.6, 3.45, -0.9), 0.0, 0.34, Color(0.6, 0.9, 1.0))
	k.sign_at("Solaria Tower", Vector3(0, 4.6, -0.9), 0.0, 0.85, Color(1.0, 0.76, 0.4))
	_counter(k, Vector3(6.4, 0, 6.5), Vector3(5.0, 1.1, 0.9), Color(0.34, 0.24, 0.18), Color(0.93, 0.93, 0.93))
	for x in [-13.5, 13.5]:
		for z in [-13.0, -4.0, 5.0, 14.0]:
			thing(k, "in_wall", Vector3(x, h / 2, z), Vector3(1.0, h, 1.0), Color(0.86, 0.87, 0.88))
		for z in [0.5, 9.5]:
			_sofa(k, Vector3(x, 0, z - 1.4), 0.0, 2.6, Color(0.30, 0.42, 0.50))
			_sofa(k, Vector3(x, 0, z + 1.4), PI, 2.6, Color(0.30, 0.42, 0.50))
		for z in [-9.0, 5.0]: _picture(k, Vector3(signf(x) * (a - 0.05), 2.6, z), Vector3(-signf(x), 0, 0), 4.2, 2.2, int(x + z) + 60)
		for z in [b - 1.0, -b + 1.0]: _plant(k, Vector3(signf(x) * (a - 1.0), 0, z), 1.8)
	# a model of the city on a table
	thing(k, "in_wood", Vector3(-6.0, 0.45, 9.0), Vector3(3.4, 0.9, 2.4), Color(0.46, 0.33, 0.24))
	var R := RandomNumberGenerator.new()
	R.seed = 9
	k.box("paint", Vector3(-6.0, 0.92, 9.0), Vector3(3.2, 0.03, 2.2), Color(0.30, 0.52, 0.42))
	k.box("paint", Vector3(-4.75, 0.93, 9.0), Vector3(0.7, 0.03, 2.2), Color(0.10, 0.34, 0.50))
	for q in 60:
		var hh := R.randf_range(0.05, 0.12) + (0.32 * R.randf() if q % 4 == 0 else 0.0)
		k.box("paint", Vector3(-7.45 + (q % 10) * 0.235, 0.94 + hh / 2, 8.1 + (q / 10) * 0.35), Vector3(0.13, hh, 0.2), Color(0.92, 0.90, 0.86) * R.randf_range(0.8, 1.0))
	for x in [-13.5, -4.5, 4.5, 13.5]: for z in [3.0, 12.0]: _panel(k, o, Vector3(x, h, z), Vector3(3.6, 0, 0.6), 2.2, 11.0, Color(1.0, 0.95, 0.88))
	for x in [-14.0, 14.0]: _panel(k, o, Vector3(x, h, -10.0), Vector3(1.0, 0, 5.0), 2.0, 11.0, Color(1.0, 0.95, 0.88))
	o.staff = [["ped09", Vector3(6.2, 0, 5.4), PI]]
	o.spots = [Vector3(o.door, 0, b - 3.0), Vector3(-1.5, 0, 6.0), Vector3(-3.6, 0, 9.4), Vector3(4.6, 0, 8.6), Vector3(-1.8, 0, 1.2)]
	o.acts = [["Take the lift to the viewing deck", Vector3(-5.4, 0, 0.2), 2.4]]

static func _fit_warehouse(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var R := RandomNumberGenerator.new()
	R.seed = 77
	var h: float = o.h
	for q in 4:                         # racks along the back
		var x := -a + 4.2 + q * 7.0
		for s in [-3.0, 0.0, 3.0]: for z in [-0.5, 0.5]: k.box("paint", Vector3(x + s, 2.2, -b + 0.9 + z), Vector3(0.1, 4.4, 0.1), Color(0.10, 0.28, 0.50))
		for lv in 3:
			var y := 0.2 + lv * 1.5
			k.box("paint", Vector3(x, y, -b + 0.9), Vector3(6.1, 0.1, 1.15), Color(0.85, 0.42, 0.08), true)
			for c in 4:
				if R.randf() < 0.2: continue
				var s := Vector3(R.randf_range(0.8, 1.25), R.randf_range(0.6, 1.1), 0.95)
				k.box("in_wood", Vector3(x - 2.3 + c * 1.5, y + 0.05 + s.y / 2, -b + 0.9), s, [Color(0.95, 0.76, 0.52), Color(0.72, 0.56, 0.38), Color(0.34, 0.52, 0.60)][R.randi() % 3])
		k.solid(Vector3(x, 2.2, -b + 0.9), Vector3(6.2, 4.4, 1.2))
	for p in [Vector3(-a + 1.4, 0, 3.6), Vector3(-a + 1.4, 0, 1.6), Vector3(5.4, 0, 3.4), Vector3(7.2, 0, 3.5), Vector3(10.6, 0, 0.4)]:
		for l in R.randi_range(1, 2):
			k.box("in_wood", p + Vector3.UP * (0.07 + l * 0.95), Vector3(1.2, 0.14, 1.1), Color(0.80, 0.62, 0.42))
			k.box("in_wood", p + Vector3.UP * (0.54 + l * 0.95), Vector3(1.1, 0.8, 1.0), Color(0.9, 0.72, 0.5))
			if l == 0: k.solid(p + Vector3.UP * 0.55, Vector3(1.2, 1.1, 1.1))
			else: k.solid(p + Vector3.UP * 1.45, Vector3(1.2, 1.0, 1.1))
	for q in 8: k.prop("cardboard_box_01", Vector3(1.5 + (q % 4) * 0.7, 0.02 + (q / 4) * 0.35, 4.6), q * 1.7, 1.2)
	k.solid(Vector3(2.6, 0.35, 4.6), Vector3(2.8, 0.7, 0.6))
	for x in [-1.0, 1.0]: k.box("paint", Vector3(o.door + x * 1.9, 0.03, 0.6), Vector3(0.12, 0.01, 10.0), Color(0.85, 0.65, 0.10))
	thing(k, "in_wood", Vector3(a - 1.2, 0.42, 4.4), Vector3(1.6, 0.84, 0.8), Color(0.5, 0.4, 0.3))
	for x in [-9.0, 0.0, 9.0]: _panel(k, o, Vector3(x, h - 0.5, 1.0), Vector3(2.4, 0, 0.3), 3.2, 13.0, Color(0.92, 0.96, 1.0))
	o.staff = [["ped03", Vector3(a - 1.4, 0, 3.4), PI * 0.8]]
	o.spots = [Vector3(o.door, 0, b - 1.5), Vector3(o.door, 0, 0.0), Vector3(3.0, 0, 0.2)]

static func _fit_home(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_wood", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.92, 0.70, 0.50))
	# bedroom behind a half wall
	thing(k, "in_wall", Vector3(-a + 2.3, h / 2, -0.6), Vector3(4.6, h, 0.14), Color(0.88, 0.86, 0.80))
	var bed := Vector3(-a + 1.5, 0, -b + 2.0)
	thing(k, "in_wood", bed + Vector3(0, 0.18, 0), Vector3(1.9, 0.36, 2.3), Color(0.45, 0.30, 0.20))
	k.box("fabric", bed + Vector3(0, 0.46, 0), Vector3(1.8, 0.24, 2.2), Color(0.93, 0.92, 0.88))
	k.box("fabric", bed + Vector3(0, 0.54, 0.35), Vector3(1.86, 0.16, 1.5), Color(0.14, 0.42, 0.46))
	for x in [-0.45, 0.45]: k.box("fabric", bed + Vector3(x, 0.66, -0.82), Vector3(0.62, 0.15, 0.36), Color(0.97, 0.96, 0.94))
	thing(k, "in_wood", bed + Vector3(0, 0.6, -1.2), Vector3(2.0, 1.2, 0.1), Color(0.40, 0.27, 0.18))
	thing(k, "in_wood", Vector3(-a + 3.9, 1.05, -b + 0.4), Vector3(1.9, 2.1, 0.7), Color(0.62, 0.44, 0.30))
	for x in [-0.08, 0.08]: k.box("in_steel", Vector3(-a + 3.9 + x, 1.05, -b + 0.78), Vector3(0.03, 0.4, 0.03), Color(0.7, 0.7, 0.7))
	# kitchen
	var kx := a - 0.35
	thing(k, "in_wood", Vector3(kx, 0.45, -b + 2.4), Vector3(0.7, 0.9, 4.4), Color(0.90, 0.88, 0.82))
	k.box("paint", Vector3(kx, 0.92, -b + 2.4), Vector3(0.76, 0.05, 4.4), Color(0.25, 0.27, 0.29))
	thing(k, "in_steel", Vector3(kx, 1.0, -b + 5.0), Vector3(0.75, 2.0, 0.8), Color(0.62, 0.63, 0.65))
	k.box("in_wood", Vector3(kx + 0.1, 2.0, -b + 2.4), Vector3(0.45, 0.8, 4.4), Color(0.90, 0.88, 0.82), true)
	thing(k, "in_wood", Vector3(a - 2.9, 0.45, -b + 2.6), Vector3(0.9, 0.9, 2.2), Color(0.50, 0.35, 0.24))
	k.box("paint", Vector3(a - 2.9, 0.92, -b + 2.6), Vector3(1.0, 0.05, 2.3), Color(0.93, 0.92, 0.90))
	# living room
	var lv := Vector3(a - 2.8, 0, b - 3.2)
	k.box("fabric", lv + Vector3.UP * 0.03, Vector3(3.8, 0.02, 3.4), Color(0.72, 0.40, 0.26))
	_sofa(k, lv + Vector3(0, 0, 1.6), PI, 2.4, Color(0.20, 0.34, 0.42))
	thing(k, "in_wood", lv + Vector3(0, 0.18, 0), Vector3(1.2, 0.36, 0.6), Color(0.45, 0.30, 0.2))
	thing(k, "in_wood", Vector3(a - 0.35, 0.3, b - 3.2), Vector3(0.5, 0.6, 1.9), Color(0.30, 0.21, 0.15))
	k.prop("boombox", Vector3(a - 0.4, 0.61, b - 3.0), -PI / 2, 1.0)
	_picture(k, Vector3(-a + 0.05, 1.8, b - 2.6), Vector3.RIGHT, 1.8, 1.1, 88)
	_picture(k, Vector3(-a + 2.3, 1.75, -0.52), Vector3.BACK, 1.6, 1.0, 91)
	_plant(k, Vector3(a - 0.6, 0, b - 0.6))
	for p in [Vector3(-a + 2.4, h, -b + 2.6), Vector3(a - 3.0, h, -b + 2.8), Vector3(a - 3.0, h, b - 3.0), Vector3(-a + 2.6, h, b - 2.6)]: _panel(k, o, p, Vector3(0.6, 0, 0.6), 1.3, 6.5)
	o.acts = [["Sleep until morning", bed + Vector3(1.6, 0, 0.3), 1.5], ["Change clothes", Vector3(-a + 3.9, 0, -b + 1.5), 1.2]]

## Foyer of the Moonlight Cinema: popcorn on the left, a row of arcade machines on the right.
static func _fit_arcade(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("fabric", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.16, 0.07, 0.22))
	var R := RandomNumberGenerator.new()
	R.seed = 1984
	for q in 46:                        # confetti pattern of the carpet
		k.box("neon", Vector3(R.randf_range(-a + 0.4, a - 0.4), 0.03, R.randf_range(-b + 0.4, b - 0.4)), Vector3(R.randf_range(0.10, 0.34), 0.006, R.randf_range(0.05, 0.12)), Color.from_hsv(R.randf(), 0.7, 0.35))
	_counter(k, Vector3(-a + 4.2, 0, -b + 2.3), Vector3(5.6, 1.08, 0.8), Color(0.45, 0.08, 0.12), Color(0.95, 0.80, 0.45))
	k.sign_at("Popcorn", Vector3(-a + 4.2, 2.75, -b + 0.12), 0.0, 0.6, Color(1.0, 0.82, 0.36), true)
	thing(k, "in_steel", Vector3(-a + 2.6, 1.45, -b + 2.3), Vector3(0.9, 0.7, 0.6), Color(0.75, 0.12, 0.12), false)          # popper
	k.box("neon", Vector3(-a + 2.6, 1.5, -b + 2.62), Vector3(0.74, 0.42, 0.02), Color(1.0, 0.82, 0.42) * 0.7, true)
	for q in 5:
		var x := -a + 3.7 + q * 0.42
		k.box("paint", Vector3(x, 1.24, -b + 2.3), Vector3(0.20, 0.26, 0.20), Color(0.92, 0.90, 0.86) if q % 2 else Color(0.82, 0.14, 0.14))
		k.box("paint", Vector3(x, 1.40, -b + 2.3), Vector3(0.18, 0.08, 0.18), Color(1.0, 0.92, 0.62))
	thing(k, "in_steel", Vector3(-a + 4.2, 0.45, -b + 0.5), Vector3(5.0, 0.9, 0.6), Color(0.5, 0.5, 0.53))
	for q in 11:                        # cabinets with a lit screen and marquee: a row on the wall, a double row on the floor
		var wall := q < 5
		k.xf = o.xf * (Transform3D(Basis.IDENTITY, Vector3(a - 1.5 - q * 1.5, 0, -b + 0.75)) if wall else Transform3D(Basis(Vector3.UP, PI if q % 2 else 0.0), Vector3(1.6 + ((q - 5) / 2) * 1.5, 0, 0.9 + (-0.5 if q % 2 else 0.5))))
		var c := Vector3.ZERO
		var col: Color = [Color(0.06, 0.34, 0.40), Color(0.42, 0.10, 0.34)][(q if wall else (q - 5) / 2) % 2]
		thing(k, "paint", c + Vector3(0, 0.50, 0), Vector3(0.95, 1.0, 1.0), col)
		k.box("paint", c + Vector3(0, 1.46, -0.16), Vector3(0.95, 0.94, 0.62), col * 0.8)
		k.solid(c + Vector3(0, 1.5, -0.16), Vector3(0.95, 1.0, 0.62))
		k.box("metal_dark", c + Vector3(0, 1.03, 0.22), Vector3(0.90, 0.05, 0.52), Color(0.05, 0.05, 0.07), true)
		k.box("neon", c + Vector3(0, 1.48, 0.16), Vector3(0.74, 0.62, 0.02), Color(0.05, 0.36, 0.46) * 0.9, true)
		for w in 4: k.box("neon", c + Vector3(-0.26 + (w * 5 + q * 3) % 7 * 0.085, 1.28 + w * 0.12, 0.175), Vector3(0.07, 0.07, 0.01), Color(1.0, 0.62, 0.20), true)
		k.box("neon", c + Vector3(0, 1.38 - 0.13, 0.18), Vector3(0.10, 0.07, 0.01), Color(0.5, 1.0, 0.9), true)
		k.box("neon", c + Vector3(0, 2.05, 0.08), Vector3(0.95, 0.24, 0.10), Color(1.0, 0.55, 0.20) * 0.45, true)
		k.sign_at("Lantern Run", c + Vector3(0, 2.05, 0.145), 0.0, 0.15, Color(1.0, 0.95, 0.80))
		k.box("in_steel", c + Vector3(-0.2, 1.12, 0.28), Vector3(0.03, 0.14, 0.03), Color(0.7, 0.7, 0.7))
		k.box("paint", c + Vector3(-0.2, 1.20, 0.28), Vector3(0.07, 0.07, 0.07), Color(0.9, 0.12, 0.10))
		for w in 2: k.box("neon", c + Vector3(0.12 + w * 0.14, 1.065, 0.30), Vector3(0.07, 0.03, 0.07), [Color(1.0, 0.8, 0.2), Color(0.3, 1.0, 0.6)][w] * 0.6, true)
	k.xf = o.xf
	for q in 6:                         # rope in front of the counter and a prize shelf behind the machines
		var p := Vector3(-a + 1.8 + q * 1.0, 0, -b + 4.9)
		if q in [2, 3]: continue
		k.box("in_steel", p + Vector3.UP * 0.46, Vector3(0.05, 0.92, 0.05), Color(0.85, 0.68, 0.32))
		k.box("in_steel", p + Vector3.UP * 0.02, Vector3(0.30, 0.04, 0.30), Color(0.85, 0.68, 0.32))
		k.solid(p + Vector3.UP * 0.46, Vector3(0.12, 0.92, 0.12))
		if q in [0, 4]: k.box("fabric", p + Vector3(0.5, 0.78, 0), Vector3(1.0, 0.05, 0.05), Color(0.62, 0.10, 0.16), true)
	for z in [-b + 1.8, 1.0]: _picture(k, Vector3(a - 0.05, 1.9, z + 1.2), Vector3.LEFT, 1.3, 1.9, 300 + int(z * 3.0))
	for z in [-0.4, 2.6]: _picture(k, Vector3(-a + 0.05, 1.9, z), Vector3.RIGHT, 1.3, 1.9, 340 + int(z * 3.0))
	_sofa(k, Vector3(-a + 1.0, 0, 1.2), PI / 2, 2.6, Color(0.62, 0.12, 0.18))
	_sofa(k, Vector3(a - 1.0, 0, 3.4), -PI / 2, 2.6, Color(0.62, 0.12, 0.18))
	for x in [-a + 0.8, a - 0.8]: _plant(k, Vector3(x, 0, b - 0.8))
	for s in [-1.0, 1.0]: k.box("neon", Vector3(0, h - 0.12, s * (b - 0.1)), Vector3(a * 1.9, 0.05, 0.05), Color(0.95, 0.25, 0.65) * 0.8, true)
	for x in [-a * 0.55, 0.0]: for z in [-2.6, 3.0]: _panel(k, o, Vector3(x, h, z), Vector3(1.0, 0, 1.0), 1.3, 8.0, Color(1.0, 0.78, 0.62))
	for z in [-3.0, 3.0]: _panel(k, o, Vector3(a * 0.6, h, z), Vector3(1.0, 0, 1.0), 1.2, 8.0, Color(0.75, 0.62, 1.0))
	o.staff = [["ped05", Vector3(-a + 4.4, 0, -b + 1.3), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(0.6, 0, 0.8), Vector3(-a + 4.6, 0, -b + 4.0), Vector3(3.0, 0, -2.6)]
	o.acts = [["Play Lantern Run", Vector3(a - 4.5, 0, -b + 2.1), 3.4], ["Play Lantern Run", Vector3(3.1, 0, 2.4), 2.2], ["Buy popcorn ($4)", Vector3(-a + 4.2, 0, -b + 3.5), 2.4]]

## The Lantern Bakery on Lantern Key.
static func _fit_bakery(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_wood", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.86, 0.70, 0.52))
	k.box("in_tiles", Vector3(0, 1.3, -b + 0.03), Vector3(a * 2, 2.6, 0.05), Color(0.94, 0.95, 0.92))
	var R := RandomNumberGenerator.new()
	R.seed = 62
	_counter(k, Vector3(-0.8, 0, -b + 2.6), Vector3(7.6, 1.02, 0.85), Color(0.30, 0.46, 0.44), Color(0.93, 0.88, 0.78))
	k.box("glass_rail", Vector3(-0.8, 1.27, -b + 2.98), Vector3(7.4, 0.44, 0.02))
	for q in 22:                        # rolls and buns behind the glass
		var c := Vector3(-4.2 + (q % 11) * 0.68, 1.10, -b + 2.45 + (q / 11) * 0.30)
		var s := R.randf_range(0.20, 0.30)
		k.box("fabric", c, Vector3(s * 1.4, 0.13, s * 0.8), Color(0.80, 0.50, 0.22) * R.randf_range(0.85, 1.12), true)
		k.box("fabric", c + Vector3.UP * 0.07, Vector3(s * 1.0, 0.06, s * 0.55), Color(0.90, 0.64, 0.32) * R.randf_range(0.9, 1.08), true)
	for lv in 3:                        # shelves with loaves
		k.box("in_wood", Vector3(-1.0, 1.15 + lv * 0.55, -b + 0.32), Vector3(8.4, 0.05, 0.5), Color(0.55, 0.38, 0.24), true)
		for q in 13:
			if R.randf() < 0.12: continue
			var c := Vector3(-4.9 + q * 0.65, 1.28 + lv * 0.55, -b + 0.34)
			var L := R.randf_range(0.36, 0.54)
			k.box("fabric", c, Vector3(L, 0.17, 0.26), Color(0.70, 0.42, 0.18) * R.randf_range(0.8, 1.15))
			for w in 3: k.box("paint", c + Vector3((w - 1) * L * 0.28, 0.09, 0), Vector3(0.03, 0.012, 0.18), Color(0.96, 0.86, 0.66))
	thing(k, "in_steel", Vector3(a - 1.3, 1.0, -b + 0.75), Vector3(2.0, 2.0, 1.1), Color(0.58, 0.58, 0.60))          # oven
	for y in [0.62, 1.32]:
		k.box("metal_dark", Vector3(a - 1.3, y, -b + 1.32), Vector3(1.6, 0.5, 0.03), Color(0.06, 0.05, 0.05), true)
		k.box("neon", Vector3(a - 1.3, y - 0.05, -b + 1.345), Vector3(1.3, 0.26, 0.01), Color(1.0, 0.42, 0.12) * 0.55, true)
		k.box("in_steel", Vector3(a - 1.3, y + 0.21, -b + 1.38), Vector3(1.4, 0.04, 0.05), Color(0.75, 0.75, 0.76), true)
	k.sign_at("Lantern Bakery", Vector3(-1.0, 3.12, -b + 0.12), 0.0, 0.46, Color(1.0, 0.72, 0.36), true)
	for p in [Vector3(-a + 1.5, 0, 0.8), Vector3(-a + 1.5, 0, 4.4), Vector3(a - 1.5, 0, 0.8), Vector3(a - 1.5, 0, 4.2)]:
		if absf(p.x - o.door) < 1.8 and p.z > 2.0: continue
		k.prop("outdoor_table_chair_set_01", p + Vector3.UP * 0.02, p.x * 0.7 + p.z)
		k.solid(p + Vector3.UP * 0.4, Vector3(0.7, 0.8, 0.7))
	for q in 5:                         # paper lanterns, the pride of the island
		var c := Vector3(-a + 2.0 + q * (a * 2 - 4.0) / 4.0, h - 0.62 - (q % 2) * 0.16, 1.6)
		k.box("metal_dark", Vector3(c.x, (c.y + h) / 2 + 0.1, c.z), Vector3(0.015, h - c.y - 0.2, 0.015), Color(0.1, 0.08, 0.06), true)
		Key._lantern(k, c, 0.34, Key.GLOW[q % Key.GLOW.size()])
	_picture(k, Vector3(-a + 0.05, 1.85, 2.6), Vector3.RIGHT, 1.8, 1.1, 410)
	_picture(k, Vector3(a - 0.05, 1.85, 2.4), Vector3.LEFT, 1.8, 1.1, 411)
	_plant(k, Vector3(-a + 0.7, 0, b - 0.7))
	for x in [-4.2, 3.6]: for z in [-3.4, 2.4]: _panel(k, o, Vector3(x, h, z), Vector3(1.0, 0, 0.5), 1.5, 8.0, Color(1.0, 0.80, 0.56))
	o.staff = [["ped08", Vector3(-0.6, 0, -b + 1.6), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(o.door, 0, 0.6), Vector3(0.4, 0, -b + 4.3), Vector3(-2.0, 0, -b + 4.3)]
	o.acts = [["Buy a warm lantern bun ($6)", Vector3(-0.6, 0, -b + 3.8), 2.4]]

## Halcyon Clinic: reception and waiting room in front, two treatment bays behind curtains at the back.
static func _fit_clinic(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	var teal := Color(0.10, 0.46, 0.46)
	k.wall("in_tiles", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.88, 0.95, 0.95))
	k.box("paint", Vector3(0, 0.026, 1.2), Vector3(a * 2, 0.006, 0.18), teal, true)       # line on the floor to the reception
	thing(k, "in_wall", Vector3(-4.2, 0.54, -0.6), Vector3(5.4, 1.08, 0.8), Color(0.93, 0.96, 0.96))
	k.box("paint", Vector3(-4.2, 1.10, -0.6), Vector3(5.52, 0.05, 0.92), teal, true)
	thing(k, "metal_dark", Vector3(-5.4, 1.32, -0.6), Vector3(0.5, 0.34, 0.06), Color(0.08, 0.08, 0.09), false)
	k.box("neon", Vector3(-5.4, 1.32, -0.64), Vector3(0.44, 0.28, 0.01), Color(0.45, 0.8, 0.9) * 0.4, true)
	thing(k, "in_wall", Vector3(-4.2, h / 2, -2.6), Vector3(a * 2 - 11.0, h, 0.14), Color(0.86, 0.94, 0.93))       # behind the desk
	k.box("neon", Vector3(-6.6, 2.55, -2.5), Vector3(0.78, 0.24, 0.05), Color(0.2, 0.85, 0.75) * 0.8, true)
	k.box("neon", Vector3(-6.6, 2.55, -2.5), Vector3(0.24, 0.78, 0.05), Color(0.2, 0.85, 0.75) * 0.8, true)
	k.sign_at("Halcyon Clinic", Vector3(-3.7, 2.55, -2.5), 0.0, 0.46, Color(0.55, 0.95, 0.88))
	for q in 8:                         # waiting room: linked chairs, back to back
		var p := Vector3(4.4 + (q % 4) * 0.72, 0, 3.6 + (0.42 if q > 3 else -0.42))
		var s := 1.0 if q > 3 else -1.0
		k.box("fabric", p + Vector3.UP * 0.46, Vector3(0.62, 0.08, 0.56), teal * 1.1, true)
		k.box("fabric", p + Vector3(0, 0.76, -s * 0.30), Vector3(0.62, 0.52, 0.07), teal, true)
		if q % 4 in [0, 3]: k.box("in_steel", p + Vector3.UP * 0.21, Vector3(0.05, 0.42, 0.5), Color(0.7, 0.7, 0.72))
	k.solid(Vector3(5.48, 0.5, 3.6), Vector3(2.9, 1.0, 1.5))
	thing(k, "in_steel", Vector3(a - 0.4, 0.6, 1.2), Vector3(0.4, 1.2, 0.4), Color(0.85, 0.87, 0.88))              # water cooler
	k.box("glass_rail", Vector3(a - 0.4, 1.45, 1.2), Vector3(0.3, 0.46, 0.3), Color(0.5, 0.8, 1.0))
	for q in 2:                         # treatment bays
		var x := 2.2 + q * 4.4
		thing(k, "in_steel", Vector3(x, 0.32, -b + 1.5), Vector3(0.9, 0.1, 2.0), Color(0.72, 0.74, 0.76))
		for s in [-1.0, 1.0]: for t in [-0.85, 0.85]: k.box("in_steel", Vector3(x + s * 0.38, 0.16, -b + 1.5 + t), Vector3(0.05, 0.32, 0.05), Color(0.6, 0.6, 0.62))
		k.box("fabric", Vector3(x, 0.52, -b + 1.5), Vector3(0.86, 0.26, 1.96), Color(0.94, 0.95, 0.96), true)
		k.box("fabric", Vector3(x, 0.72, -b + 0.8), Vector3(0.6, 0.12, 0.4), Color(0.98, 0.98, 0.98), true)
		k.box("fabric", Vector3(x, 0.665, -b + 1.95), Vector3(0.9, 0.05, 1.05), teal * 1.2, true)
		k.solid(Vector3(x, 0.4, -b + 1.5), Vector3(0.95, 0.8, 2.05))
		k.box("in_steel", Vector3(x + 1.0, 0.85, -b + 0.6), Vector3(0.04, 1.7, 0.04), Color(0.75, 0.75, 0.77))       # drip and monitor
		k.box("glass_rail", Vector3(x + 1.0, 1.62, -b + 0.72), Vector3(0.14, 0.22, 0.05))
		k.box("metal_dark", Vector3(x - 0.95, 1.55, -b + 0.12), Vector3(0.62, 0.42, 0.08), Color(0.05, 0.06, 0.07), true)
		k.box("neon", Vector3(x - 0.95, 1.55, -b + 0.17), Vector3(0.54, 0.34, 0.01), Color(0.02, 0.10, 0.08), true)
		for w in 7: k.box("neon", Vector3(x - 1.18 + w * 0.077, 1.55 + [0.0, 0.02, -0.03, 0.13, -0.08, 0.01, 0.0][w], -b + 0.18), Vector3(0.05, 0.018, 0.01), Color(0.2, 1.0, 0.5), true)
		for w in 9: k.box("fabric", Vector3(x - 1.9, 1.25, -b + 0.4 + w * 0.3), Vector3(0.05 + (w % 2) * 0.05, 2.0, 0.28), Color(0.62, 0.84, 0.84), true)
		k.box("in_steel", Vector3(x - 1.9, 2.28, -b + 1.6), Vector3(0.04, 0.04, 2.8), Color(0.7, 0.7, 0.72))
	thing(k, "in_steel", Vector3(-a + 1.6, 0.45, -b + 0.5), Vector3(2.6, 0.9, 0.6), Color(0.82, 0.84, 0.85))       # medicine store
	k.box("in_wall", Vector3(-a + 1.6, 1.9, -b + 0.3), Vector3(2.6, 0.9, 0.35), Color(0.95, 0.96, 0.96), true)
	for q in 8: k.box("paint", Vector3(-a + 0.6 + q * 0.28, 1.0, -b + 0.5), Vector3(0.14, 0.18 + (q % 3) * 0.05, 0.14), Color.from_hsv(q * 0.11, 0.35, 0.9))
	_picture(k, Vector3(a - 0.05, 1.9, 4.0), Vector3.LEFT, 2.2, 1.2, 520)
	_picture(k, Vector3(-a + 0.05, 1.9, 3.6), Vector3.RIGHT, 2.2, 1.2, 521)
	_plant(k, Vector3(-a + 0.7, 0, b - 0.7))
	_plant(k, Vector3(a - 0.7, 0, b - 0.7))
	for x in [-5.5, 0.5, 6.0]: for z in [-4.6, 3.0]: _panel(k, o, Vector3(x, h, z), Vector3(1.8, 0, 0.6), 1.5, 8.5, Color(0.93, 0.98, 1.0))
	o.staff = [["ped04", Vector3(-3.8, 0, -1.6), PI], ["ped09", Vector3(4.4, 0, -b + 3.1), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(o.door, 0, 1.9), Vector3(-3.4, 0, 0.9), Vector3(-5.0, 0, 1.2)]
	o.acts = [["See the doctor ($25)", Vector3(-3.6, 0, 0.7), 2.2], ["Donate blood", Vector3(4.4, 0, -b + 4.4), 2.2]]

## Coastline Motors: cars on turntables behind the shop window.
static func _fit_motors(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	k.wall("in_tiles", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.34, 0.35, 0.37))
	o.cars = []
	var keep := k.xf
	for q in [["vireo", 0, Vector3(-4.8, 0, 2.6), 0.5], ["mesa", 7, Vector3(4.8, 0, 2.6), -0.5]]:
		k.xf = keep * Transform3D(Basis(Vector3.UP, q[3]), q[2])
		k.box("metal_dark", Vector3(0, 0.07, 0), Vector3(2.6, 0.14, 5.3), Color(0.10, 0.10, 0.11))
		for s in [-1.0, 1.0]: k.box("neon", Vector3(s * 1.31, 0.07, 0), Vector3(0.02, 0.05, 5.2), Color(1.0, 0.72, 0.38), true)
		k.solid(Vector3(0, 0.75, 0), Vector3(2.4, 1.5, 5.1))
		k.xf = keep
		o.cars.append([q[0], q[1], q[2] + Vector3.UP * 0.14, q[3]])
	_counter(k, Vector3(-3.6, 0, -b + 2.2), Vector3(4.0, 1.04, 0.8), Color(0.16, 0.17, 0.19), Color(0.90, 0.90, 0.91))
	thing(k, "metal_dark", Vector3(-4.6, 1.3, -b + 2.2), Vector3(0.5, 0.34, 0.06), Color(0.08, 0.08, 0.09), false)
	k.box("paint", Vector3(-3.6, 2.2, -b + 0.04), Vector3(7.6, 2.0, 0.06), Color(0.62, 0.10, 0.06))
	k.sign_at("Coastline Motors", Vector3(-3.6, 2.35, -b + 0.1), 0.0, 0.62, Color(1.0, 0.92, 0.80), true)
	for q in Vehicle.PAINTS.size():     # paint samples: these are the colours on offer
		k.box("paint", Vector3(1.6 + (q % 5) * 0.62, 2.35 - (q / 5) * 0.62, -b + 0.06), Vector3(0.5, 0.5, 0.05), (Vehicle.PAINTS[q] as Color).linear_to_srgb(), true)
	for q in 2:                         # wheels on a stand
		var c := Vector3(a - 0.6, 0.75 + q * 0.95, -b + 1.6)
		k.box("in_steel", Vector3(a - 0.3, 1.2, -b + 1.6), Vector3(0.08, 2.4, 0.08), Color(0.3, 0.3, 0.32))
		for s in 8: k.box("metal_dark", c + Vector3(0, sin(s * TAU / 8) * 0.29, cos(s * TAU / 8) * 0.29), Vector3(0.22, 0.13, 0.26), Color(0.04, 0.04, 0.04), true, Basis(Vector3.RIGHT, -s * TAU / 8))
		for s in 5: k.box("in_steel", c + Vector3(-0.04, sin(s * TAU / 5) * 0.12, cos(s * TAU / 5) * 0.12), Vector3(0.05, 0.05, 0.24), Color(0.75, 0.62, 0.35) if q else Color(0.75, 0.76, 0.78), true, Basis(Vector3.RIGHT, -s * TAU / 5))
	_sofa(k, Vector3(4.2, 0, -b + 2.4), 0.0, 2.6, Color(0.14, 0.15, 0.17))
	thing(k, "in_wood", Vector3(4.2, 0.2, -b + 3.8), Vector3(1.2, 0.4, 0.6), Color(0.40, 0.27, 0.18))
	_picture(k, Vector3(-a + 0.05, 2.0, 0.0), Vector3.RIGHT, 2.8, 1.3, 611)
	_picture(k, Vector3(a - 0.05, 2.0, 0.0), Vector3.LEFT, 2.8, 1.3, 612)
	_plant(k, Vector3(-a + 0.7, 0, -b + 0.8), 1.5)
	for x in [-4.8, 0.0, 4.8]: for z in [-3.8, 2.8]: _panel(k, o, Vector3(x, h, z), Vector3(2.4, 0, 0.3), 1.9, 9.0, Color(1.0, 0.97, 0.92))
	o.staff = [["ped06", Vector3(-3.4, 0, -b + 1.2), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(o.door, 0, 0.6), Vector3(-1.4, 0, -1.6), Vector3(1.4, 0, -1.2)]
	o.acts = [["Buy a car", Vector3(-3.4, 0, -b + 3.4), 2.0]]

## Harbour office: chart wall, radio desk, post sorting and the weather board.
static func _fit_office(k: MeshKit, o: Dictionary, a: float, b: float) -> void:
	var h: float = o.h
	var navy := Color(0.10, 0.22, 0.34)
	k.wall("in_wood", Vector3(-a, 0.024, b), Vector3.RIGHT, Vector3.FORWARD, a * 2, b * 2, Color(0.72, 0.56, 0.42))
	for x in [-a, a]: k.box("in_wood", Vector3(x, 0.5, 0), Vector3(0.06, 1.0, b * 2), Color(0.42, 0.28, 0.18), true)
	k.box("in_wood", Vector3(0, 0.5, -b), Vector3(a * 2, 1.0, 0.06), Color(0.42, 0.28, 0.18), true)
	# chart of the bay
	k.box("in_wood", Vector3(-6.2, 2.1, -b + 0.05), Vector3(5.2, 2.3, 0.08), Color(0.36, 0.24, 0.16), true)
	k.box("paint", Vector3(-6.2, 2.1, -b + 0.1), Vector3(5.0, 2.1, 0.02), Color(0.42, 0.64, 0.72), true)
	k.box("paint", Vector3(-8.0, 2.1, -b + 0.115), Vector3(1.3, 2.1, 0.02), Color(0.90, 0.83, 0.64), true)
	for q in 5: k.box("paint", Vector3(-4.6 + (q % 3) * 0.2, 1.95 + q * 0.09, -b + 0.115), Vector3(0.9 - q * 0.12, 0.10, 0.02), Color(0.90, 0.83, 0.64), true)
	for q in 9: k.box("paint", Vector3(-7.2 + q * 0.3, 1.6 + sin(q * 0.9) * 0.18, -b + 0.12), Vector3(0.14, 0.025, 0.02), Color(0.75, 0.12, 0.08), true)
	# weather board with a dial
	k.box("metal_dark", Vector3(7.2, 2.0, -b + 0.06), Vector3(3.0, 1.9, 0.08), navy, true)
	k.sign_at("Weather", Vector3(7.2, 2.72, -b + 0.12), 0.0, 0.26, Color(0.95, 0.85, 0.6))
	for q in 12: k.box("neon", Vector3(6.4 + cos(q * TAU / 12) * 0.5, 1.85 + sin(q * TAU / 12) * 0.5, -b + 0.11), Vector3(0.05, 0.05, 0.02), Color(1.0, 0.9, 0.7) * 0.7, true)
	k.box("paint", Vector3(6.55, 1.97, -b + 0.12), Vector3(0.42, 0.05, 0.02), Color(0.9, 0.25, 0.12), true, Basis(Vector3.BACK, 0.7))
	for q in 4: k.box("neon", Vector3(8.0, 2.25 - q * 0.26, -b + 0.11), Vector3(0.9 - (q * 3 % 4) * 0.12, 0.07, 0.02), Color(0.5, 0.85, 1.0) * 0.6, true)
	# counter with parcels
	_counter(k, Vector3(2.4, 0, -1.6), Vector3(6.4, 1.06, 0.8), Color(0.34, 0.24, 0.17), Color(0.80, 0.70, 0.55))
	var R := RandomNumberGenerator.new()
	R.seed = 214
	for q in 5:
		var s := R.randf_range(0.26, 0.42)
		k.box("in_wood", Vector3(0.0 + q * 0.62, 1.09 + s * 0.4, -1.7), Vector3(s * 1.2, s * 0.8, s), Color(0.86, 0.68, 0.46) * R.randf_range(0.85, 1.05), true)
		k.box("paint", Vector3(0.0 + q * 0.62, 1.09 + s * 0.4, -1.7), Vector3(0.05, s * 0.8 + 0.006, s + 0.006), Color(0.75, 0.62, 0.35), true)
	for lv in 4:                        # post shelves
		k.box("in_steel", Vector3(2.4, 0.35 + lv * 0.62, -b + 0.4), Vector3(5.2, 0.04, 0.6), Color(0.55, 0.57, 0.6), true)
		for q in 8:
			if R.randf() < 0.25: continue
			var s := R.randf_range(0.28, 0.48)
			k.box("in_wood", Vector3(0.15 + q * 0.62, 0.37 + lv * 0.62 + s * 0.38, -b + 0.4), Vector3(s, s * 0.76, 0.42), Color(0.86, 0.68, 0.46) * R.randf_range(0.7, 1.05))
	k.solid(Vector3(2.4, 1.3, -b + 0.4), Vector3(5.3, 2.6, 0.7))
	# radio desk
	thing(k, "in_wood", Vector3(-6.4, 0.40, -1.4), Vector3(2.8, 0.8, 1.0), Color(0.40, 0.27, 0.18))
	for q in 3:
		k.box("metal_dark", Vector3(-7.3 + q * 0.7, 1.02, -1.6), Vector3(0.6, 0.42, 0.4), Color(0.12, 0.14, 0.13), true)
		k.box("neon", Vector3(-7.3 + q * 0.7, 1.08, -1.39), Vector3(0.36, 0.12, 0.01), Color(0.35, 1.0, 0.55) * 0.5, true)
	thing(k, "fabric", Vector3(-6.4, 0.48, -2.6), Vector3(0.6, 0.1, 0.6), navy)
	k.box("fabric", Vector3(-6.4, 0.85, -2.88), Vector3(0.6, 0.7, 0.08), navy, true)
	k.box("in_steel", Vector3(-6.4, 0.22, -2.6), Vector3(0.07, 0.44, 0.07), Color(0.6, 0.6, 0.6))
	# life ring, bench and pictures of ships
	for q in 10: k.box("paint", Vector3(a - 0.1, 2.0 + sin(q * TAU / 10) * 0.42, 1.0 + cos(q * TAU / 10) * 0.42), Vector3(0.10, 0.17, 0.30), Color(0.93, 0.93, 0.9) if q % 5 else Color(0.85, 0.22, 0.08), true, Basis(Vector3.RIGHT, -q * TAU / 10))
	thing(k, "in_wood", Vector3(-a + 0.5, 0.24, 3.2), Vector3(0.5, 0.48, 3.0), Color(0.50, 0.35, 0.24))
	_picture(k, Vector3(-a + 0.05, 1.9, 3.2), Vector3.RIGHT, 2.4, 1.1, 700)
	_picture(k, Vector3(a - 0.05, 2.0, 3.8), Vector3.LEFT, 1.9, 1.1, 701)
	_plant(k, Vector3(a - 0.7, 0, b - 0.8), 1.4)
	for x in [-7.0, 0.0, 7.0]: for z in [-3.4, 2.8]: _panel(k, o, Vector3(x, h, z), Vector3(1.2, 0, 0.5), 1.5, 8.5)
	o.staff = [["ped03", Vector3(2.0, 0, -2.7), PI]]
	o.spots = [Vector3(o.door, 0, b - 2.0), Vector3(o.door, 0, 1.6), Vector3(3.6, 0, 0.0), Vector3(-3.6, 0, 0.6)]
	o.acts = [["Read the weather board", Vector3(7.2, 0, -b + 1.6), 2.0]]

## Street side of Kai's home: wall, picture window and the door opening.
static func home_front(k: MeshKit, xf: Transform3D, w: float, d: float, h: float, top: float, col: Color) -> void:
	var dx := -w / 2 + 4.7
	var holes := [[-w / 2 + 1.2, -w / 2 + 3.4, 0.85, 2.35], [dx, dx + 1.6, 0.0, 2.3], [dx + 2.6, w / 2 - 1.2, 0.55, 2.45]]
	var keep := k.xf
	k.xf = xf
	holed(k, "stucco", d / 2, w, h, holes, col, true)
	for q in [holes[0], holes[2]]:
		var c := Vector3((q[0] + q[1]) / 2, (q[2] + q[3]) / 2, d / 2 - 0.12)
		k.quad("glass_rail", Vector3(q[0], q[2], c.z), Vector3(q[1], q[2], c.z), Vector3(q[1], q[3], c.z), Vector3(q[0], q[3], c.z), Vector2.ZERO, Vector2.ONE)
		for s in [-1.0, 1.0]:
			k.box("paint", c + Vector3(s * (q[1] - q[0]) / 2, 0, 0.02), Vector3(0.10, q[3] - q[2] + 0.1, 0.34), Color(0.95, 0.95, 0.93), true)
			k.box("paint", c + Vector3(0, s * (q[3] - q[2]) / 2, 0.02), Vector3(q[1] - q[0], 0.10, 0.34), Color(0.95, 0.95, 0.93), true)
		k.box("paint", c, Vector3(0.06, q[3] - q[2], 0.08), Color(0.95, 0.95, 0.93))
	for x in [dx - 0.05, dx + 1.65]: k.box("paint", Vector3(x, 1.15, d / 2 - 0.12), Vector3(0.12, 2.3, 0.36), Color(0.95, 0.95, 0.93))
	k.box("paint", Vector3(dx + 0.8, 2.34, d / 2 - 0.12), Vector3(1.8, 0.12, 0.36), Color(0.95, 0.95, 0.93), true)
	k.xf = keep
	room(k, "home", xf, w, d, h, top, [dx, 1.6, 2.28], holes, "in_wood")

# ---------------------------------------------------------------- running

func _exit_tree() -> void: Audio.room(0.0)

func setup(list: Array) -> void:
	rooms = list
	for r in rooms:
		r.on = false
		r.open = 0.0
		r.people = []
		r.lamps = []
		r.centre = r.xf * Vector3(0, 1.2, 0)
		r.gate = r.xf * Vector3(r.door, 0.1, r.d / 2)
		if r.glass:
			for s in [-1.0, 1.0]:
				var leaf := AnimatableBody3D.new()
				leaf.sync_to_physics = false
				leaf.collision_layer = 1
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(r.dw / 2, r.dh, 0.06)
				cs.shape = bx
				leaf.add_child(cs)
				var k := MeshKit.new()
				var hw: float = r.dw / 4
				var hh: float = r.dh / 2
				k.quad("glass_rail", Vector3(-hw, -hh, 0), Vector3(hw, -hh, 0), Vector3(hw, hh, 0), Vector3(-hw, hh, 0), Vector2.ZERO, Vector2.ONE)
				var fc := Color(0.10, 0.10, 0.11) if r.kind != "home" else Color(0.93, 0.93, 0.91)
				for t in [-1.0, 1.0]:
					k.box("metal_dark", Vector3(t * (hw - 0.025), 0, 0), Vector3(0.05, hh * 2, 0.05), fc)
					k.box("metal_dark", Vector3(0, t * (hh - 0.03), 0), Vector3(hw * 2, 0.06, 0.05), fc, true)
				k.box("chrome", Vector3(-s * (hw - 0.12), 0, 0.05), Vector3(0.03, 0.5, 0.03), Color(0.7, 0.7, 0.7))
				var mi := MeshInstance3D.new()
				mi.mesh = k.build(Mats.m)
				mi.visibility_range_end = 120.0
				leaf.add_child(mi)
				add_child(leaf)
				leaf.set_meta("s", s)
				r["leaf%d" % int(s)] = leaf
			_doors(r, 0.0)
		for a in r.acts: Game.world.add_interact(r.xf * a[1], a[2], a[0], _act.bind(a[0]), open.bind(r))
	Game.world.add_interact(deck() + Vector3(-3.0, 0, 0), 2.2, "Take the lift down", _down)

static func deck() -> Vector3: return Vector3(City.DECK.x + 10.4, City.DECK.y, City.DECK.z)

func open(r: Dictionary) -> bool:
	var h: Array = HOURS[r.kind]
	return Game.clock >= h[0] and Game.clock < h[1]

func find(kind: String) -> Dictionary:
	for r in rooms: if r.kind == kind: return r
	return {}

func at(p: Vector3) -> Dictionary:
	for r in rooms:
		var l: Vector3 = r.xf.affine_inverse() * p
		if absf(l.x) < r.w / 2 and l.z > -r.d / 2 and l.z < r.d / 2 - 0.45 and l.y > -0.3 and l.y < r.h: return r
	return {}

func _doors(r: Dictionary, o: float) -> void:
	r.open = o
	for s in [-1.0, 1.0]:
		var leaf: Node3D = r["leaf%d" % int(s)]
		leaf.transform = r.xf * Transform3D(Basis.IDENTITY, Vector3(r.door + s * r.dw * (0.25 + 0.46 * smoothstep(0.0, 1.0, o)), r.dh / 2 + 0.02, r.d / 2 - T - 0.05))

func _physics_process(dt: float) -> void:
	if not is_instance_valid(Game.player) or Game.world.peds == null: return
	var P: Player = Game.player
	var now := at(P.global_position)
	if now != here:
		if not now.is_empty() and now.glass and now.kind != "home": Audio.ui("chime", -14.0)
		here = now
		Audio.room(0.0 if now.is_empty() else now.w * now.d * now.h, now.get("kind", "") in ["clothes", "home"])
	for r in rooms:
		var far: float = P.global_position.distance_to(r.centre)
		var on: bool = far < 48.0 or (r.on and far < 62.0)
		if on != r.on: _wake(r, on)
		if not on or not r.glass: continue
		var want := false
		if (open(r) or here == r) and P.global_position.distance_to(r.gate) < 3.2: want = true
		if not want:
			for p in Game.world.peds.list:
				if p.door.size() > 2 and p.global_position.distance_squared_to(r.gate) < 5.0:
					want = true
					break
		if r.kind == "home" and P.global_position.distance_to(r.gate) > 2.2: want = false
		var o := move_toward(r.open, 1.0 if want else 0.0, dt * 2.6)
		if o != r.open:
			if r.open == 0.0: Audio.at("door", r.gate, -20.0, 1.6)
			_doors(r, o)

func _wake(r: Dictionary, on: bool) -> void:
	r.on = on
	for n in r.people + r.lamps: if is_instance_valid(n): n.queue_free()
	r.people = []
	r.lamps = []
	if not on: return
	for l in r.lights:
		var o := OmniLight3D.new()
		o.position = r.xf * (l[0] as Vector3)
		o.omni_range = l[1]
		o.light_energy = l[2]
		o.light_color = l[3]
		o.omni_attenuation = 1.0
		o.light_specular = 0.3
		o.light_volumetric_fog_energy = 0.0
		add_child(o)
		r.lamps.append(o)
	for c in r.get("cars", []):         # real models, only while somebody is close enough to look
		var v: Dictionary = Vehicle.visual(c[0], Vehicle.PAINTS[c[1]])
		add_child(v.root)
		v.root.transform = r.xf * Transform3D(Basis(Vector3.UP, c[3]), c[2])
		r.lamps.append(v.root)
	if not open(r): return
	for s in r.staff:
		var h := Human.make(s[0])
		add_child(h)
		h.global_position = r.xf * (s[1] as Vector3)
		h.rotation.y = r.xf.basis.get_euler().y + s[2]
		h.play("idle")
		h.reset_physics_interpolation()
		r.people.append(h)
	if r.spots.size() > 0 and Game.world.peds.target_count() > 5: for q in 2: Game.world.peds.browse(r, q)

# ---------------------------------------------------------------- what can be done inside

func _act(what: String) -> void:
	match what:
		"Shop at Threadline": Game.hud.open_shop("clothes")
		"Change clothes": Game.hud.open_shop("wardrobe")
		"Eat a papaya bowl ($14)":
			if Game.energy > 98.0: Game.toast.emit("You are already full of energy")
			elif Game.pay(-14):
				Game.energy = 100.0
				Game.player.stamina = 100.0
				Game.clock = fposmod(Game.clock + 0.25, 24.0)
				Game.toast.emit("Energy restored")
		"Play Lantern Run": Game.hud.open_arcade()
		"Buy a car": Game.hud.open_shop("motors")
		"See the doctor ($25)": _doctor()
		"Donate blood": _donate()
		"Read the weather board":
			var f := Game.forecast()
			Game.toast.emit("%s. %s" % [tr(Game.weather), tr("No change expected") if f[0] == Game.weather else tr("%s in about %d hours") % [tr(f[0]), f[1]]])
		"Buy popcorn ($4)": _eat(4, 25.0)
		"Buy a warm lantern bun ($6)": _eat(6, 45.0)
		"Take a room until morning ($40)": if Game.pay(-40): _sleep()
		"Sleep until morning": _sleep()
		"Take the lift to the viewing deck": _lift(deck() + Vector3.UP * 0.05, -PI / 2, "Viewing deck, 192 metres up")

func _eat(price: int, gives: float) -> void:
	if Game.energy > 98.0: Game.toast.emit("You are already full of energy")
	elif Game.pay(-price):
		Game.energy = minf(100.0, Game.energy + gives)
		Game.toast.emit("That tasted good")

const FIT_HOURS := 24.0
## A check-up lasts: for a day Kai tires only half as fast.
func _doctor() -> void:
	if Game.fit(): Game.toast.emit("The doctor says you are in great shape")
	elif Game.pay(-25):
		Game.energy = 100.0
		Game.player.stamina = 100.0
		Game.stats.fit_until = Game.hours() + FIT_HOURS
		Game.clock = fposmod(Game.clock + 0.25, 24.0)
		Game.hud.fade_through()
		Game.toast.emit("You feel fit. You tire half as fast for a day")

func _donate() -> void:
	if Game.hours() < float(Game.stats.get("blood_after", 0.0)): Game.toast.emit("Come back in a few days")
	elif Game.energy < 65.0: Game.toast.emit("You are too tired for that. Eat something first")
	else:
		Game.energy -= 40.0
		Game.stats.blood_after = Game.hours() + 72.0
		Game.stats.donations = int(Game.stats.get("donations", 0)) + 1
		Game.pay(40)
		Game.hud.fade_through()
		Game.toast.emit("Thank you. Somebody will be very glad")

func _sleep() -> void:
	if Game.clock > 7.5: Game.day += 1
	Game.clock = 7.5
	Game.energy = 100.0
	Game.player.stamina = 100.0
	Game.hud.fade_through()
	Game.toast.emit("Good morning, Vice Coast")

func _down() -> void:
	var r := find("lobby")
	_lift(r.xf * Vector3(-5.4, 0.05, 1.2), r.xf.basis.get_euler().y + PI, "")

func _lift(to: Vector3, yaw: float, text: String) -> void:
	Audio.ui("chime", -8.0)
	Game.hud.fade_through()
	Game.player.teleport(to, yaw)
	if text != "": Game.toast.emit(text)

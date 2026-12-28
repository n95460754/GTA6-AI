class_name Port
extends RefCounted
## Port Halcyon: container yards, warehouses, fish market, quay, cranes, lighthouse and the MV Blue Heron.
const SOUTH := 410.0         ## south face of the quay
const NORTH := 608.0
const QUAY_X := 44.0         ## quay edge, deep water beyond
const OFFICE := Vector3(-31.0, 0.15, 432.0)
const BOSS := Vector3(-21.6, 0.15, 433.0)
const LIGHTHOUSE := Vector3(34.0, 0.15, 599.0)
const SHIP := Vector3(57.0, 0.0, 505.0)
const SHIP_AWAY := Vector3(75.0, 0.0, 1150.0)
const BEACONS := [Vector3(42.0, 0.15, 420), Vector3(42.0, 0.15, 471), Vector3(42.0, 0.15, 526), Vector3(42.0, 0.15, 581), Vector3(28.0, 0.15, 597)]
const LADDERS := [430.0, 480.0, 535.0, 588.0]
const PAINT := [Color(0.62, 0.13, 0.10), Color(0.08, 0.27, 0.45), Color(0.85, 0.42, 0.08), Color(0.10, 0.40, 0.33), Color(0.80, 0.78, 0.72), Color(0.86, 0.62, 0.10), Color(0.42, 0.47, 0.52), Color(0.20, 0.48, 0.62)]
const FIRMS := ["Atlas Freight", "Blue Heron Lines", "Pelican Cold Store", "Coral Cargo", "Saltline Marine", "Harbour Trust", "Mangrove Timber", "Tradewind Imports"]

static func contains(p: Vector3) -> bool: return p.z > 407.0

static func block(k: MeshKit, R: RandomNumberGenerator, i: int, j: int, x0: float, z0: float, x1: float, z1: float) -> void:
	var c := Vector3((x0 + x1) / 2, 0.15, (z0 + z1) / 2)
	match i:
		0:
			City.ground(k, "slab", c + Vector3.UP * 0.014, x1 - x0 - 10, z1 - z0 - 10, Color(0.80, 0.80, 0.79))
			_yard(k, R, z0, z1, j == 8)
			if j == 8: _office(k, R)
			else:
				for q in 2: _warehouse(k, R, Vector3(-30, 0.15, z0 + 24 + q * 37), 14, 30, 0, FIRMS[q + 1], j == 9 and q == 0)
		1:
			City.ground(k, "asphalt", c + Vector3.UP * 0.014, x1 - x0 - 10, z1 - z0 - 10)
			for side in 2:
				for q in 2: _warehouse(k, R, Vector3(x1 - 17 if side == 0 else x0 + 17, 0.15, z0 + 24 + q * 38), 22, 33, side, FIRMS[(j * 4 + side * 2 + q) % FIRMS.size()])
			_trucks(k, R, c, 66)
		2:
			if j == 8: _market(k, R, c)
			else: _tanks(k, R, c)
		3:
			for side in 2:
				var z := z0 + 5.5
				while z < z1 - 12.0:
					var L := minf(R.randf_range(12, 17), z1 - 5.5 - z)
					if z1 - 5.5 - (z + L) < 12.0: L = z1 - 5.5 - z
					City._shop(k, R, Vector3(x1 - 12.5 if side == 0 else x0 + 12.5, 0.15, z + L / 2), 14.0, L, R.randi_range(1, 3), side)
					z += L
			City._parking(k, R, c, 24, 62)

## A steel box with corner posts and doors. along: long axis is Z when true.
static func container(k: MeshKit, c: Vector3, along: bool, col: Color, long := true) -> void:
	var L := 12.19 if long else 6.06
	var s := Vector3(2.44, 2.59, L) if along else Vector3(L, 2.59, 2.44)
	col = col.srgb_to_linear()
	k.box("corrugated", c + Vector3.UP * 1.295, s, col)
	var a := Vector3.BACK if along else Vector3.RIGHT
	var b := Vector3.RIGHT if along else Vector3.BACK
	var dark := col * 0.72
	dark.a = 1.0
	for u in [-1.0, 1.0]:
		for h in [0.08, 2.52]: k.box("paint", c + b * u * 1.2 + Vector3.UP * h, a.abs() * (L + 0.04) + b.abs() * 0.12 + Vector3.UP * 0.16, dark)
		for w in [-1.0, 1.0]: k.box("paint", c + a * u * (L / 2 - 0.05) + b * w * 1.17 + Vector3.UP * 1.295, Vector3(0.16, 2.6, 0.16), dark)
	for w in [-0.75, -0.3, 0.3, 0.75]: k.box("chrome", c + a * (L / 2 + 0.05) + b * w + Vector3.UP * 1.3, Vector3(0.05, 2.3, 0.05), Color(0.6, 0.6, 0.6))

static func _yard(k: MeshKit, R: RandomNumberGenerator, z0: float, z1: float, office: bool) -> void:
	for row in 5:
		for pair in 2:
			var x := -44.0 - row * 11.0 - pair * 2.62
			for q in 5:
				var z := z0 + 14.0 + q * 14.4
				if R.randf() < 0.14: continue
				var n := R.randi_range(1, 4) if row > 0 or not office else R.randi_range(1, 2)
				for h in n: container(k, Vector3(x, 0.165 + h * 2.62, z + R.randf_range(-0.08, 0.08)), true, PAINT[R.randi() % PAINT.size()] * R.randf_range(0.85, 1.1))
				k.solid(Vector3(x, 0.15 + n * 1.31, z), Vector3(2.5, n * 2.62, 12.2))
	for q in 4: # floodlight masts
		var p := Vector3(-51.0 - (q % 2) * 33.0, 0.15, z0 + 7.0 if q < 2 else z1 - 7.0)
		k.box("metal_dark", p + Vector3.UP * 8, Vector3(0.28, 16, 0.28), Color(0.42, 0.44, 0.45))
		for w in [-0.7, 0.7]: k.box("lamp", p + Vector3(w, 15.9, 0), Vector3(1.0, 0.25, 0.6), Color(1.0, 0.92, 0.78), true)
		k.solid(p + Vector3.UP * 3, Vector3(0.4, 6, 0.4))
		k.lamps.append(p + Vector3(0, 9.0, 0))

static func _office(k: MeshKit, R: RandomNumberGenerator) -> void:
	var c := OFFICE
	var col := Color(0.93, 0.92, 0.88)
	var F := City._faces(c, 14, 22)
	for f in 4:
		if f == 0: City.storefront(k, F[f][0], F[f][1], F[f][2], 4.0, Color(0.16, 0.36, 0.45), 0.42, "Port Halcyon", Color(0.95, 0.72, 0.30), true)
		else: k.wall("stucco", F[f][0], F[f][1], Vector3.UP, F[f][2], 4.0, col)
		City.win_wall(k, F[f][0] + Vector3.UP * 4.0, F[f][1], F[f][2], 2, 3.2, maxi(3, roundi(F[f][2] / 2.6)), col, {"seed": 0.42, "win": 0.7, "tall": 0.5})
	City.roof(k, c + Vector3.UP * 10.4, 14, 22, Color(0.16, 0.36, 0.45), R)
	Interiors.shopfront(k, "office", Interiors.frame(c, F[0][1]), 22, 14, 4.0, 10.4)
	k.box("metal_dark", c + Vector3(-3, 16.5, 5), Vector3(0.2, 12, 0.2), Color(0.8, 0.8, 0.8))
	k.box("neon", c + Vector3(-3, 22.6, 5), Vector3(0.35, 0.35, 0.35), Color(1, 0.15, 0.1))
	for q in 3: k.prop("potted_plant_02", c + Vector3(7.7, 0, -10.0 + q * 2.6), q, 1.1)
	k.prop("bench", c + Vector3(8.0, 0, 7.5), PI / 2)
	k.lamps.append(c + Vector3(9.5, 3.4, 1.0))

static func _warehouse(k: MeshKit, R: RandomNumberGenerator, c: Vector3, w: float, d: float, front: int, name: String, walk_in := false) -> void:
	var brick := R.randf() < 0.45
	var m := "brick" if brick else "corrugated"
	var col: Color = Color(1, 0.94, 0.9) if brick else [Color(0.55, 0.66, 0.70), Color(0.74, 0.70, 0.60), Color(0.46, 0.58, 0.52), Color(0.70, 0.46, 0.38)][R.randi() % 4]
	var H := R.randf_range(7.0, 9.0)
	var F := City._faces(c, w, d)
	var U := Vector3.UP
	var bays := int(d / 7.0)
	var gap := [d * 1.5 / bays - 2.1, 4.2]          # one roller door stands open
	for f in 4:
		if walk_in and f == front:
			for q in [[0.0, gap[0]], [gap[0] + gap[1], d]]:
				k.wall(m, F[f][0] + F[f][1] * q[0], F[f][1], U, q[1] - q[0], H, col)
				k.wall("slab", F[f][0] + F[f][1] * q[0] + (F[f][1] as Vector3).cross(U) * 0.04, F[f][1], U, q[1] - q[0], 0.9, Color(0.8, 0.8, 0.78))
			k.wall(m, F[f][0] + F[f][1] * gap[0] + U * 3.95, F[f][1], U, gap[1], H - 3.95, col)
			continue
		k.wall(m, F[f][0], F[f][1], U, F[f][2], H, col)
		k.wall("slab", F[f][0] + (F[f][1] as Vector3).cross(U) * 0.04, F[f][1], U, F[f][2], 0.9, Color(0.8, 0.8, 0.78))
	# gabled roof along Z
	var p := 2.4
	var hw := w / 2 + 0.5
	var hd := d / 2 + 0.4
	var rc := Color(0.62, 0.64, 0.66)
	k.quad("corrugated", c + Vector3(hw, H - 0.2, hd), c + Vector3(hw, H - 0.2, -hd), c + Vector3(0, H + p, -hd), c + Vector3(0, H + p, hd), Vector2.ZERO, Vector2(d, w / 2), rc)
	k.quad("corrugated", c + Vector3(-hw, H - 0.2, -hd), c + Vector3(-hw, H - 0.2, hd), c + Vector3(0, H + p, hd), c + Vector3(0, H + p, -hd), Vector2.ZERO, Vector2(d, w / 2), rc)
	k.quad(m, c + Vector3(-w / 2, H, d / 2), c + Vector3(w / 2, H, d / 2), c + Vector3(0.01, H + p, d / 2), c + Vector3(0, H + p, d / 2), Vector2.ZERO, Vector2(w, p), col)
	k.quad(m, c + Vector3(w / 2, H, -d / 2), c + Vector3(-w / 2, H, -d / 2), c + Vector3(0, H + p, -d / 2), c + Vector3(0.01, H + p, -d / 2), Vector2.ZERO, Vector2(w, p), col)
	if walk_in:
		var x: float = gap[0] - d / 2
		Interiors.room(k, "warehouse", Interiors.frame(c, F[front][1]), d, w, H - 0.2, H, [x, 4.2, 3.95], [[x, x + 4.2, 0.0, 3.95]], "concrete", "corrugated", Color(0.9, 0.9, 0.88), Color(0.62, 0.66, 0.68))
	else: k.solid(c + U * H / 2, Vector3(w, H, d))
	# roller doors, loading dock and high windows on the street side
	var o: Vector3 = F[front][0]
	var r: Vector3 = F[front][1]
	var n := r.cross(U)
	for b in bays:
		var at := o + r * (d * (b + 0.5) / bays)
		var dc: Color = PAINT[R.randi() % PAINT.size()].srgb_to_linear()
		if walk_in and b == 1: k.box("corrugated", at + n * 0.03 + U * 3.75, r.abs() * 4.2 + n.abs() * 0.12 + U * 0.5, dc)      # rolled up
		else: k.box("corrugated", at + n * 0.03 + U * 1.95, r.abs() * 4.2 + n.abs() * 0.12 + U * 3.9, dc)
		for s in [-1.0, 1.0]: k.box("paint", at + r * s * 2.2 + n * 0.08 + U * 2.0, r.abs() * 0.22 + n.abs() * 0.24 + U * 4.0, Color(0.85, 0.65, 0.10))
		k.box("paint", at + n * 0.08 + U * 4.05, r.abs() * 4.62 + n.abs() * 0.24 + U * 0.24, Color(0.85, 0.65, 0.10))
		k.quad("window", at - r * 1.5 + n * 0.05 + U * (H - 1.7), at + r * 1.5 + n * 0.05 + U * (H - 1.7), at + r * 1.5 + n * 0.05 + U * (H - 0.8), at - r * 1.5 + n * 0.05 + U * (H - 0.8), Vector2(b + 0.1, 0.2), Vector2(b + 0.9, 0.5), Color(1, 1, 1, R.randf()))
		k.lamps.append(at + n * 1.2 + U * 4.6)
		if R.randf() < 0.5:
			var q := at + n * 1.6 + r * 2.9
			for h in R.randi_range(1, 3): _pallet(k, q + U * h * 0.95 - U * 0.95, R)
			k.solid(q + U * 0.6, Vector3(1.2, 1.2, 1.2))
	k.sign_at(name, o + r * d / 2 + n * 0.14 + U * (H - 2.55), atan2(n.x, n.z), minf(1.0, d / name.length() * 1.2), Color(0.96, 0.93, 0.84))

static func _pallet(k: MeshKit, p: Vector3, R: RandomNumberGenerator) -> void:
	k.box("crate", p + Vector3.UP * 0.07, Vector3(1.2, 0.14, 1.0), Color(0.80, 0.66, 0.48))
	k.box("crate", p + Vector3.UP * 0.54, Vector3(1.08, 0.80, 0.92), [Color(0.86, 0.72, 0.52), Color(0.70, 0.56, 0.40), Color(0.30, 0.50, 0.58)][R.randi() % 3])

static func _trucks(k: MeshKit, R: RandomNumberGenerator, c: Vector3, d: float) -> void:
	for q in int(d / 5.5):
		var z := c.z - d / 2 + 2.5 + q * 5.5
		k.box("paint", Vector3(c.x, c.y + 0.03, z), Vector3(14, 0.01, 0.12), Color(0.9, 0.75, 0.2))
		if R.randf() < 0.45:
			container(k, Vector3(c.x, 1.05, z + 2.75), false, PAINT[R.randi() % PAINT.size()])
			for x in [-4.6, -3.4, 3.4, 4.6]: k.box("metal_dark", Vector3(c.x + x, 0.65, z + 2.75), Vector3(0.95, 0.95, 2.3), Color(0.05, 0.05, 0.05))
			k.box("metal_dark", Vector3(c.x, 1.0, z + 2.75), Vector3(12.0, 0.2, 1.0), Color(0.12, 0.12, 0.13), true)
			k.solid(Vector3(c.x, 1.9, z + 2.75), Vector3(12.2, 3.6, 2.5))

static func _market(k: MeshKit, R: RandomNumberGenerator, c: Vector3) -> void:
	City.ground(k, "tiles", c + Vector3.UP * 0.014, 76, 76)
	var U := Vector3.UP
	# open hall: posts, long gabled roof, stalls
	for q in 7:
		for s in [-1.0, 1.0]:
			var p := c + Vector3(s * 13, 0, -27 + q * 9.0)
			k.box("crate", p + U * 2.6, Vector3(0.35, 5.2, 0.35), Color(0.92, 0.90, 0.84))
			k.solid(p + U * 2, Vector3(0.4, 4, 0.4))
		k.box("crate", c + Vector3(0, 5.1, -27 + q * 9.0), Vector3(26.4, 0.3, 0.25), Color(0.92, 0.90, 0.84), true)
	var rc := Color(0.20, 0.50, 0.55)
	for s in [1.0, -1.0]:
		var a := c + Vector3(s * 15, 4.9, s * 30)
		var b := c + Vector3(s * 15, 4.9, -s * 30)
		var e := c + Vector3(0, 8.4, -s * 30)
		var f := c + Vector3(0, 8.4, s * 30)
		k.quad("corrugated", a, b, e, f, Vector2.ZERO, Vector2(60, 15), rc)
		k.quad("corrugated", b, a, f - U * 0.05, e - U * 0.05, Vector2.ZERO, Vector2(60, 15), Color(0.85, 0.86, 0.84))
	k.sign_at("Fish Market", c + Vector3(13.4, 6.2, 0), PI / 2, 1.7, Color(1.0, 0.72, 0.30), true)
	k.sign_at("Fish Market", c + Vector3(0, 6.0, 30.3), 0.0, 1.7, Color(1.0, 0.72, 0.30), true)
	for q in 6:
		for s in [-1.0, 1.0]:
			var p := c + Vector3(s * 6.5, 0, -22.5 + q * 9.0)
			var tint: Color = City.PASTEL[(q + int(s) + 7) % 7]
			k.box("stucco", p + U * 0.45, Vector3(2.2, 0.9, 6.0), tint)
			k.box("paint", p + U * 0.96, Vector3(2.3, 0.14, 6.1), Color(0.93, 0.96, 0.98))
			for w in 6: k.box("paint", p + Vector3(R.randf_range(-0.5, 0.5), 1.08, -2.4 + w * 0.95), Vector3(0.75, 0.14, 0.55), [Color(0.95, 0.52, 0.40), Color(0.55, 0.66, 0.74), Color(0.90, 0.78, 0.35), Color(0.80, 0.30, 0.28)][R.randi() % 4])
			k.solid(p + U * 0.5, Vector3(2.3, 1.0, 6.1))
			k.lamps.append(p + U * 3.6)
			k.box("lamp", p + U * 3.9, Vector3(0.4, 0.12, 1.4), Color(1.0, 0.86, 0.62), true)
	for q in 8: # quayside tables
		var p := c + Vector3(24 + (q % 2) * 6.0, 0.02, -24 + (q / 2) * 15.0)
		k.prop("outdoor_table_chair_set_01", p, q * 0.8)
		k.solid(p + U * 0.4, Vector3(0.7, 0.8, 0.7))
		City.umbrella(k, p, [Color(0.15, 0.55, 0.60), Color(0.95, 0.45, 0.35)][q / 2 % 2], 1.6, 2.6)
	for q in 3: City._shop(k, R, c + Vector3(-29, 0, -25 + q * 25.0), 14, 20, R.randi_range(0, 1), 1, ["Blue Crab", "Harbour Grill", "Saltline Marine"][q])
	k.prop("CoffeeCart_01", c + Vector3(20, 0.02, 30), 0.4)

static func _cyl(k: MeshKit, m: String, c: Vector3, r0: float, r1: float, h: float, col: Color, seg := 24, cap := true) -> void:
	for q in seg:
		var a := q * TAU / seg
		var b := (q + 1) * TAU / seg
		var A := Vector3(cos(a), 0, sin(a))
		var B := Vector3(cos(b), 0, sin(b))
		var w := TAU * r0 / seg
		k.quad(m, c + B * r0, c + A * r0, c + A * r1 + Vector3.UP * h, c + B * r1 + Vector3.UP * h, Vector2((seg - q - 1) * w, 0), Vector2((seg - q) * w, h), col)
		if cap: k.quad("paint", c + B * r1 + Vector3.UP * h, c + A * r1 + Vector3.UP * h, c + Vector3.UP * (h + r1 * 0.12), c + Vector3(0.001, h + r1 * 0.12, 0), Vector2.ZERO, Vector2.ONE, col)

static func _tanks(k: MeshKit, R: RandomNumberGenerator, c: Vector3) -> void:
	City.ground(k, "slab", c + Vector3.UP * 0.014, 76, 76, Color(0.78, 0.78, 0.76))
	for q in 6:
		var p := c + Vector3(-22 + (q % 2) * 24.0, 0, -25 + (q / 2) * 25.0)
		var h := R.randf_range(9, 13)
		_cyl(k, "corrugated", p, 8.5, 8.5, h, Color(0.90, 0.89, 0.85))
		_cyl(k, "paint", p + Vector3.UP * (h - 2.2), 8.56, 8.56, 1.1, [Color(0.95, 0.45, 0.35), Color(0.18, 0.55, 0.60), Color(0.95, 0.72, 0.28)][q % 3], 24, false)
		k.solid(p + Vector3.UP * h / 2, Vector3(12.6, h, 12.6))
		k.solid(p + Vector3.UP * h / 2, Vector3(16.6, h, 6.0))
		k.solid(p + Vector3.UP * h / 2, Vector3(6.0, h, 16.6))
	for q in 4:
		var p := c + Vector3(26, 0, -24 + q * 16.0)
		_cyl(k, "slab", p, 5.5, 5.5, 27, Color(0.93, 0.91, 0.86), 20)
		k.solid(p + Vector3.UP * 13, Vector3(9.4, 27, 9.4))
	k.box("corrugated", c + Vector3(26, 28.6, 0), Vector3(5, 3.4, 58), Color(0.45, 0.56, 0.60), true)
	k.sign_at("Coral Cargo", c + Vector3(31.7, 21, 0), PI / 2, 3.0, Color(0.95, 0.45, 0.35))
	for q in 2: k.box("chrome", c + Vector3(6 + q * 0.7, 1.0, 0), Vector3(0.35, 0.35, 66), Color(0.75, 0.75, 0.72), true)
	k.solid(c + Vector3(6.35, 0.6, 0), Vector3(1.1, 1.2, 66))

# ---------------------------------------------------------------- waterside

static func quay(seg: int) -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 4040 + seg
	var L := (NORTH - SOUTH) / 2
	var z0 := SOUTH + seg * L
	var z1 := z0 + L
	var cz := (z0 + z1) / 2
	var W := QUAY_X + 3.0
	var cx := QUAY_X / 2 - 1.5
	City.ground(k, "slab", Vector3(cx, 0.15, cz), W, L, Color(0.86, 0.86, 0.84))
	k.wall("curb", Vector3(-3, 0, z0), Vector3.BACK, Vector3.UP, L, 0.15, Color(0.84, 0.83, 0.8))
	k.wall("slab", Vector3(QUAY_X, -6.0, z1), Vector3.FORWARD, Vector3.UP, L, 6.15, Color(0.58, 0.58, 0.55))
	if seg == 0: k.wall("slab", Vector3(QUAY_X, -6.0, SOUTH), Vector3.LEFT, Vector3.UP, W, 6.15, Color(0.62, 0.62, 0.58))
	else: k.wall("slab", Vector3(-3, -6.0, NORTH), Vector3.RIGHT, Vector3.UP, W, 6.15, Color(0.62, 0.62, 0.58))
	k.solid(Vector3(cx, -2.925, cz), Vector3(W, 6.15, L))
	k.box("paint", Vector3(QUAY_X - 0.35, 0.24, cz), Vector3(0.5, 0.18, L), Color(0.92, 0.70, 0.12))
	for x in [24.0, 40.0]: k.box("metal_dark", Vector3(x, 0.165, cz), Vector3(0.16, 0.04, L), Color(0.35, 0.30, 0.27))
	for q in 8:
		var z := z0 + 6.0 + q * 12.0
		_cyl(k, "metal_dark", Vector3(QUAY_X - 1.2, 0.15, z), 0.26, 0.34, 0.6, Color(0.10, 0.10, 0.11), 10)      # bollards
		k.box("metal_dark", Vector3(QUAY_X + 0.25, -0.9, z + 4.0), Vector3(0.5, 1.9, 0.9), Color(0.04, 0.04, 0.04), true)    # fenders
		if q % 3 == 1:
			k.prop("lamp", Vector3(-1.9, 0.15, z), PI)
			k.lamps.append(Vector3(-3.8, 6.7, z))
			k.solid(Vector3(-1.9, 2, z), Vector3(0.22, 4, 0.22))
	for q in 7:
		var p := Vector3(R.randf_range(19, 21.5), 0.15, z0 + 9 + q * 13.0)
		if p.z > 586.0: continue
		for h in R.randi_range(1, 2): _pallet(k, p + Vector3.UP * h * 0.95 - Vector3.UP * 0.95, R)
		k.solid(p + Vector3.UP * 0.6, Vector3(1.2, 1.4, 1.1))
	for z in LADDERS:
		if z < z0 or z >= z1: continue
		for s in [-0.25, 0.25]: k.box("chrome", Vector3(QUAY_X + 0.12, -0.6, z + s), Vector3(0.06, 2.4, 0.06), Color(0.9, 0.75, 0.2))
		for h in 7: k.box("chrome", Vector3(QUAY_X + 0.12, -1.6 + h * 0.32, z), Vector3(0.05, 0.05, 0.5), Color(0.9, 0.75, 0.2))
	if seg == 0:
		_crane(k, 448.0, Color(0.16, 0.42, 0.52))
		_crane(k, 497.0, Color(0.86, 0.38, 0.22))
		# breakwater between the harbour and Halcyon Beach
		for q in 46:
			var x := 45.0 + q * 0.95
			k.box("slab", Vector3(x, R.randf_range(-1.1, -0.1) - maxf(0.0, q - 34) * 0.06, 407.5 + R.randf_range(-2.2, 2.2)), Vector3(R.randf_range(1.6, 2.8), R.randf_range(1.4, 2.4), R.randf_range(1.6, 2.6)), Color(0.62, 0.60, 0.56) * R.randf_range(0.75, 1.0), true, Basis.from_euler(Vector3(R.randf_range(-0.5, 0.5), R.randf() * TAU, R.randf_range(-0.5, 0.5))))
		k.solid(Vector3(66, -2.6, 407.5), Vector3(44, 5.0, 4.4))
	else:
		_crane(k, 552.0, Color(0.16, 0.42, 0.52))
		_lighthouse(k)
	return k

static func _crane(k: MeshKit, z: float, col: Color) -> void:
	var dark := Color(0.16, 0.17, 0.18)
	col = col.srgb_to_linear()
	for x in [24.0, 40.0]:
		for s in [-7.0, 7.0]:
			k.box("paint", Vector3(x, 14.6, z + s), Vector3(1.0, 28.0, 1.0), col, true)
			k.box("metal_dark", Vector3(x, 0.6, z + s), Vector3(1.5, 0.9, 3.0), dark)
			k.solid(Vector3(x, 4, z + s), Vector3(1.4, 8, 3.0))
		k.box("paint", Vector3(x, 9.0, z), Vector3(0.8, 0.9, 14.0), col, true)
		k.box("paint", Vector3(x, 28.2, z), Vector3(0.9, 1.1, 15.0), col, true)
	for s in [-7.0, 7.0]:
		k.box("paint", Vector3(32, 28.2, z + s), Vector3(16, 1.0, 0.8), col, true)
		k.box("paint", Vector3(32, 18.5, z + s), Vector3(24.6, 0.45, 0.45), col, true, Basis(Vector3.BACK, 0.88))
	for s in [-2.4, 2.4]: k.box("paint", Vector3(42, 31.0, z + s), Vector3(66, 1.3, 0.7), col, true)      # boom over the ship
	for q in 12: k.box("paint", Vector3(10.0 + q * 5.8, 31.0, z), Vector3(0.35, 0.5, 4.8), col, true)
	k.box("paint", Vector3(38, 40, z), Vector3(0.9, 17, 0.9), col, true)                                   # mast and stays
	for q in [[Vector3(38, 48, z), Vector3(73, 31.6, z)], [Vector3(38, 48, z), Vector3(56, 31.6, z)], [Vector3(38, 48, z), Vector3(12, 31.6, z)]]:
		var d: Vector3 = q[1] - q[0]
		k.box("paint", (q[0] + q[1]) / 2, Vector3(d.length(), 0.28, 0.28), col, true, Basis(Vector3.BACK, atan2(d.y, d.x)))
	k.box("corrugated", Vector3(20, 33.4, z), Vector3(9, 3.8, 5.6), Color(0.90, 0.89, 0.85), true)          # machinery house
	k.box("window", Vector3(50, 28.8, z + 1.6), Vector3(2.2, 2.2, 2.0), Color(1, 1, 1, 0.3), true)         # operator cab
	for s in [-0.9, 0.9]: k.box("metal_dark", Vector3(56 + s, 25.6, z), Vector3(0.06, 9.6, 0.06), dark)
	k.box("paint", Vector3(56, 20.6, z), Vector3(2.4, 0.5, 6.2), Color(0.92, 0.70, 0.12), true)
	for x in [75.0, 38.0]: k.box("neon", Vector3(x, 32.4 if x > 40.0 else 48.9, z), Vector3(0.45, 0.45, 0.45), Color(1, 0.12, 0.08))
	k.lamps.append(Vector3(32, 8.2, z))

static func _lighthouse(k: MeshKit) -> void:
	var c := LIGHTHOUSE
	var h := 4.4
	for q in 6: _cyl(k, "stucco", c + Vector3.UP * (1.0 + q * h), 3.6 - q * 0.26, 3.6 - (q + 1) * 0.26, h, Color(0.97, 0.96, 0.92) if q % 2 == 0 else Color(0.90, 0.36, 0.28), 28, false)
	_cyl(k, "slab", c, 4.6, 4.4, 1.0, Color(0.8, 0.8, 0.78), 28)
	var t := c + Vector3.UP * (1.0 + 6 * h)
	_cyl(k, "stucco", t, 3.0, 3.0, 0.35, Color(0.95, 0.94, 0.90), 28)
	_cyl(k, "lamp", t + Vector3.UP * 0.8, 0.9, 0.9, 1.6, Color(1.0, 0.86, 0.60), 12)
	for q in 8:
		var a := q * TAU / 8
		k.box("metal_dark", t + Vector3(cos(a) * 1.7, 1.6, sin(a) * 1.7), Vector3(0.1, 2.6, 0.1), Color(0.12, 0.13, 0.14))
		k.box("chrome", t + Vector3(cos(a) * 2.8, 0.9, sin(a) * 2.8), Vector3(0.06, 1.1, 0.06))
	_cyl(k, "paint", t + Vector3.UP * 2.9, 2.2, 0.2, 1.8, Color(0.90, 0.36, 0.28), 20)
	k.box("crate", c + Vector3(-3.72, 2.1, 0), Vector3(0.2, 2.2, 1.1), Color(0.18, 0.42, 0.46))
	for q in 3: k.box("window", c + Vector3(-3.45 + q * 0.42, 8.0 + q * 6.6, 0), Vector3(0.2, 1.4, 0.8), Color(1, 1, 1, 0.7))
	k.solid(c + Vector3.UP * 14, Vector3(7.4, 28, 7.4))

## MV Blue Heron, modelled around the waterline at the origin, bow towards -Z.
static func ship() -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 31
	var blue := Color(0.05, 0.19, 0.30)
	var red := Color(0.46, 0.09, 0.07)
	var B := 9.5
	var d := 6.0
	# hull stations: z, half beam at deck, half beam at keel, deck height
	var st := [[62.0, 7.6, 5.0, d], [54.0, B, 7.5, d], [-34.0, B, 8.6, d], [-48.0, 7.2, 4.4, d + 0.8], [-58.0, 3.4, 1.0, d + 2.0], [-64.0, 0.05, 0.03, d + 2.8]]
	for q in st.size() - 1:
		var a: Array = st[q]
		var b: Array = st[q + 1]
		for s in [1.0, -1.0]:
			var lo := [-4.4, -0.7]
			var hi := [-0.7, 99.0]
			for layer in 2:
				var ya0: float = lo[layer]
				var ya1: float = minf(hi[layer], a[3])
				var yb1: float = minf(hi[layer], b[3])
				var f := func(t: Array, y: float) -> float: return lerpf(t[2], t[1], clampf((y + 4.4) / 6.0, 0.0, 1.0))
				var p0 := Vector3(s * f.call(a, ya0), ya0, a[0])
				var p1 := Vector3(s * f.call(b, ya0), ya0, b[0])
				var p2 := Vector3(s * f.call(b, yb1), yb1, b[0])
				var p3 := Vector3(s * f.call(a, ya1), ya1, a[0])
				var uv := Vector2(absf(a[0] - b[0]), ya1 - ya0)
				if s > 0.0: k.quad("paint", p0, p1, p2, p3, Vector2.ZERO, uv, red if layer == 0 else blue)
				else: k.quad("paint", p1, p0, p3, p2, Vector2.ZERO, uv, red if layer == 0 else blue)
		k.quad("slab", Vector3(-a[1], a[3] - 0.4, a[0]), Vector3(a[1], a[3] - 0.4, a[0]), Vector3(b[1], b[3] - 0.4, b[0]), Vector3(-b[1], b[3] - 0.4, b[0]), Vector2.ZERO, Vector2(12, 12), Color(0.75, 0.42, 0.36))
	k.quad("paint", Vector3(-7.4, -4.4, 62), Vector3(7.4, -4.4, 62), Vector3(7.6, d, 62), Vector3(-7.6, d, 62), Vector2.ZERO, Vector2.ONE, blue)
	for s in [-1.0, 1.0]: k.box("paint", Vector3(s * (B + 0.02), d - 0.5, 10), Vector3(0.08, 0.25, 86), Color(0.95, 0.94, 0.9))
	k.sign_at("BLUE HERON", Vector3(-B - 0.08, 3.0, -20), -PI / 2, 1.9, Color(0.95, 0.94, 0.90))
	k.sign_at("BLUE HERON", Vector3(B + 0.08, 3.0, -20), PI / 2, 1.9, Color(0.95, 0.94, 0.90))
	# deck cargo
	for bay in 5:
		for row in 7:
			for h in R.randi_range(1, 4): container(k, Vector3(-7.6 + row * 2.53, d - 0.3 + h * 2.62 - 2.62, 28.0 - bay * 13.6), true, PAINT[R.randi() % PAINT.size()] * R.randf_range(0.85, 1.1))
	# superstructure at the stern
	var c := Vector3(0, d - 0.4, 48)
	var F := City._faces(c, 15, 10)
	for f in 4: City.win_wall(k, F[f][0], F[f][1], F[f][2], 5, 2.8, 5 if f > 1 else 3, Color(0.95, 0.95, 0.93), {"seed": 0.3 + f * 0.1, "win": 0.4, "tall": 0.4, "transom": false})
	City.ground(k, "roof", c + Vector3.UP * 14, 15, 10)
	k.box("window", c + Vector3(0, 15.4, -1), Vector3(17.5, 1.9, 6.5), Color(1, 1, 1, 0.8))
	k.box("stucco", c + Vector3(0, 16.6, -1), Vector3(18.5, 0.5, 7.5), Color(0.95, 0.95, 0.93), true)
	k.box("stucco", c + Vector3(0, 14.2, -1), Vector3(18.5, 0.5, 7.5), Color(0.95, 0.95, 0.93), true)
	k.box("paint", c + Vector3(0, 18, 9), Vector3(4.2, 9, 3.6), Color(0.95, 0.45, 0.35))
	k.box("paint", c + Vector3(0, 21.5, 9), Vector3(4.3, 1.3, 3.7), blue)
	k.box("metal_dark", c + Vector3(0, 21, -1), Vector3(0.3, 9, 0.3), Color(0.9, 0.9, 0.9))
	k.box("neon", c + Vector3(0, 25.7, -1), Vector3(0.5, 0.5, 0.5), Color(1, 0.95, 0.8))
	k.box("neon", c + Vector3(-9.3, 15.6, -1), Vector3(0.3, 0.4, 0.4), Color(1, 0.1, 0.08))
	k.box("neon", c + Vector3(9.3, 15.6, -1), Vector3(0.3, 0.4, 0.4), Color(0.1, 1, 0.35))
	k.box("metal_dark", Vector3(0, d + 7, -54), Vector3(0.3, 11, 0.3), Color(0.9, 0.9, 0.9))
	k.solid(Vector3(0, 1, 9), Vector3(18.6, 10.5, 106))
	k.solid(Vector3(0, 1, -51), Vector3(9, 11, 14))
	return k

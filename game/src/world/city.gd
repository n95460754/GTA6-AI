class_name City
extends RefCounted
## Static layout of the Vice Coast slice plus the procedural architecture generator.
## World axes: +X is west (the ocean, where the sun sets), +Z is north, 1 unit = 1 metre.
const AV := [-10.0, -110.0, -210.0, -310.0, -410.0]
const ST := [-400.0, -300.0, -200.0, -100.0, 0.0, 100.0, 200.0, 300.0, 400.0, 500.0, 600.0]
const AV_NAMES := ["Ocean Parade", "Flamingo Avenue", "Meridian Boulevard", "Cypress Avenue", "Sawgrass Way"]
const ST_NAMES := ["Pelican St", "Marlin St", "Coral St", "Palmetto St", "Sunrise St", "Hibiscus St", "Lagoon St", "Heron St", "Causeway St", "Anchor St", "Dockside St"]
const NJ := 11               ## junctions along each avenue
const ZS := -407.5           ## south and north ends of the street grid
const ZN := 607.5
const DISTRICTS := ["Beachfront", "Flamingo Shopping", "Downtown", "Cypress Grove"]
const PORT := "Port Halcyon"
const HALF := 7.0
const LANE := 2.2
const SEA := -1.0
const SHORE := 62.0
const PIER_Z := 150.0
const CAFE := Vector3(-22.0, 0.15, 22.0)
const GARAGE := Vector3(-124.0, 0.15, -130.0)
const HOME := Vector3(-336.9, 0.17, 123.0)       ## Kai's house in Cypress Grove (centre)
const DECK := Vector3(-252.0, 192.55, 56.0)      ## top of Solaria Tower
const BOUTIQUE := Vector3(-124.0, 0.15, 60.0)
const CLINIC := Vector3(-122.0, 0.15, 122.5)
const MOTORS := Vector3(-122.0, 0.15, -178.0)
const PASTEL := [Color(0.96, 0.78, 0.70), Color(0.72, 0.88, 0.84), Color(0.97, 0.90, 0.72), Color(0.92, 0.72, 0.78), Color(0.76, 0.84, 0.94), Color(0.95, 0.93, 0.88), Color(0.86, 0.80, 0.92)]
const HOTELS := ["The Marabel", "Coraline", "Hotel Azure", "Seabright", "The Palomar", "Vista Mar", "Tidewater", "Solstice", "La Brisa", "Halcyon", "The Sandpiper", "Crestline", "Miramonte", "Bluewave", "The Alcove", "Sunset Royal", "Oleander", "The Lido Star", "Mariposa", "Opaline", "Portside", "The Regent Palm", "Costa Linda", "Lumina"]
const SHOPS := ["Reef Records", "Palm & Pine", "Mango Mart", "Neon Noodles", "Tide Optics", "Fresco Pizza", "Lucky Lotus", "Sole Society", "Vice Vinyl", "Blue Crab", "Papaya Juice", "Pixel Arcade", "Coast Cycles", "Sundrop Gelato", "Cactus Books", "Little Havarti Deli", "Wave Pharmacy", "Rosa Flowers", "Turbo Tacos", "Golden Shear", "Moonlight Cinema", "Shoreline Surf"]

static func beach_h(x: float, z: float) -> float:
	if x < 9.0: return 0.0
	var d := sin(z * 0.045) * 0.10 + sin(z * 0.017 + 1.3) * 0.12 + sin(x * 0.31 + z * 0.09) * 0.045
	if x > 330.0: return Key.shore_h(x, z)
	var y := 0.10
	if x < 46.0: y = lerpf(0.05, 0.12, smoothstep(9.0, 20.0, x)) + d * smoothstep(9.0, 22.0, x)
	elif x < SHORE + 16.0: y = lerpf(0.12, -2.0, smoothstep(46.0, SHORE + 16.0, x)) + d * (1.0 - smoothstep(46.0, 70.0, x))
	else: y = -2.0 - (x - SHORE - 16.0) * 0.075
	# the harbour is dredged down to the foot of the quay
	var port := smoothstep(404.0, 411.0, z) * (1.0 - smoothstep(610.0, 620.0, z))
	if port > 0.0: y = lerpf(y, minf(y, -5.6), port)
	# the bridge ramp sits in a shallow cut
	if x < 46.0: y = lerpf(y, minf(y, -0.45), smoothstep(12.0, 8.2, absf(z - Key.BZ)))
	return maxf(y, -16.0)

static func ground_h(p: Vector3) -> float:
	if p.x > -3.0 and p.x < Port.QUAY_X and p.z > Port.SOUTH and p.z < Port.NORTH: return 0.15
	if p.x > 9.0:
		var k := Key.ground_h(p)
		return k if k > -90.0 else maxf(beach_h(p.x, p.z), pier_h(p))
	if p.x > -3.0: return 0.15 if absf(p.z - Key.BZ) > HALF else 0.0
	return 0.15 if not on_road(p) else 0.0

static func pier_h(p: Vector3) -> float:
	return 0.35 if absf(p.z - PIER_Z) < 4.0 and p.x < 128.0 else -99.0

static func on_road(p: Vector3) -> bool:
	if p.x > -3.0: return Key.on_road(p)
	var ax := fposmod(p.x + 60.0, 100.0) - 50.0
	var az := fposmod(p.z + 50.0, 100.0) - 50.0
	return absf(ax) < HALF or absf(az) < HALF

static func district(p: Vector3) -> String:
	if Port.contains(p) and p.x < 130.0: return PORT
	if p.x > 330.0: return Key.NAME
	if p.x > 130.0 or Key.place(p) in [Key.BAY, Key.BRIDGE]: return Key.BAY
	if p.x > -3.0: return "Halcyon Beach"
	return DISTRICTS[clampi(int((-10.0 - p.x) / 100.0), 0, 3)]

static func street_name(p: Vector3) -> String:
	if p.x > -2.0 and p.z > Port.SOUTH and p.z < Port.NORTH: return "Halcyon Quay"
	var i := clampi(roundi((-10.0 - p.x) / 100.0), 0, 4)
	var j := clampi(roundi((p.z + 400.0) / 100.0), 0, NJ - 1)
	return AV_NAMES[i] if absf(p.x - AV[i]) < absf(p.z - ST[j]) else ST_NAMES[j]

## Name shown on the HUD: a street, the beach, the bay, the bridge or a road on the island.
static func place(p: Vector3) -> String:
	var k := Key.place(p)
	if k != "": return k
	return street_name(p) if p.x < 9.0 or Port.contains(p) else "Halcyon Beach"

## Junction (i, j): columns 0 to 4 are the city grid, column 5 holds the junctions on Lantern Key.
static func node_pos(i: int, j: int) -> Vector3: return Vector3(AV[i], 0, ST[j]) if i < 5 else Key.NODES[j]
static func links(n: Vector2i) -> Array[Vector2i]:
	var o: Array[Vector2i] = []
	if n.x < 5:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = n + d
			if q.x >= 0 and q.x < 5 and q.y >= 0 and q.y < NJ: o.append(q)
	for e in Key.EDGES:
		var a := Key.GATE if e[0] < 0 else Vector2i(5, e[0])
		var b := Vector2i(5, e[1])
		if a == n: o.append(b)
		elif b == n: o.append(a)
	return o
## Height of the carriageway: level everywhere except on the bridge.
static func road_h(p: Vector3) -> float: return Key.deck_h(p.x) if p.x > Key.X0 and p.x < Key.X1 else 0.0
static func nearest_node(p: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi((-10.0 - p.x) / 100.0), 0, 4), clampi(roundi((p.z + 400.0) / 100.0), 0, NJ - 1))

## Street route for the GPS (A* on the junction grid).
static var _astar: AStar3D
static func route(a: Vector3, b: Vector3) -> PackedVector3Array:
	if _astar == null:
		_astar = AStar3D.new()
		for i in 5:
			for j in NJ:
				_astar.add_point(i * NJ + j, node_pos(i, j))
				if j > 0: _astar.connect_points(i * NJ + j, i * NJ + j - 1)
				if i > 0: _astar.connect_points(i * NJ + j, (i - 1) * NJ + j)
		for j in Key.NODES.size(): _astar.add_point(5 * NJ + j, Key.NODES[j])
		for e in Key.EDGES: _astar.connect_points(_key_id(e[0]), _key_id(e[1]))
	var pa := _road_point(a)
	var pb := _road_point(b)
	var best := PackedVector3Array()
	var bl := INF
	if _by_key(a) and _by_key(b):
		if Key.nearest_edge(a)[0] == Key.nearest_edge(b)[0]: return PackedVector3Array([a, pa, pb, b])
	elif (absf(pa.x - pb.x) < 1.0 and on_axis(pa.x, true)) or (absf(pa.z - pb.z) < 1.0 and on_axis(pa.z, false)):
		return PackedVector3Array([a, pa, pb, b])
	for n in _ends(pa):
		for m in _ends(pb):
			var pts := _astar.get_point_path(n, m)
			var l := pa.distance_to(pts[0]) + pb.distance_to(pts[-1])
			for q in range(1, pts.size()): l += pts[q].distance_to(pts[q - 1])
			if l < bl:
				bl = l
				best = PackedVector3Array([a, pa]) + pts + PackedVector3Array([pb, b])
	return best

static func on_axis(v: float, av: bool) -> bool:
	for q in (AV if av else ST):
		if absf(v - q) < 1.0: return true
	return false

static func _key_id(q: int) -> int: return Key.GATE.x * NJ + Key.GATE.y if q < 0 else 5 * NJ + q
static func _by_key(p: Vector3) -> bool: return p.x > 300.0 or (p.x > -3.0 and Key.on_road(p))

static func _road_point(p: Vector3) -> Vector3:
	if _by_key(p): return Key.nearest_edge(p)[1]
	var n := nearest_node(p)
	var x: float = AV[n.x]
	var z: float = ST[n.y]
	if absf(p.x - x) < absf(p.z - z): return Vector3(x, 0, clampf(p.z, ST[0], ST[-1]))
	return Vector3(clampf(p.x, -410, -10), 0, z)

static func _ends(p: Vector3) -> Array:
	if p.x > -3.0:
		var e: Array = Key.EDGES[Key.nearest_edge(p)[0]]
		return [_key_id(e[0]), _key_id(e[1])]
	var i := clampf((-10.0 - p.x) / 100.0, 0, 4)
	var j := clampf((p.z + 400.0) / 100.0, 0, NJ - 1)
	var out := {}
	for a in [floori(i + 0.01), ceili(i - 0.01)]:
		for b in [floori(j + 0.01), ceili(j - 0.01)]: out[a * NJ + b] = true
	return out.keys()

# ---------------------------------------------------------------- blocks

## Builds everything standing on block (i, j). Runs on a worker thread.
static func block(i: int, j: int) -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 7919 * (i + 1) + 104729 * (j + 1)
	var x1: float = AV[i] - HALF
	var x0: float = AV[i + 1] + HALF
	var z0: float = ST[j] + HALF
	var z1: float = ST[j + 1] - HALF
	_slab(k, x0, z0, x1, z1, 4.5)
	k.solid(Vector3((x0 + x1) / 2, -0.35, (z0 + z1) / 2), Vector3(x1 - x0, 1.0, z1 - z0))
	_street_furniture(k, R, x0, z0, x1, z1, i if j < 8 else 9)
	var c := Vector3((x0 + x1) / 2, 0.15, (z0 + z1) / 2)
	if j >= 8:
		Port.block(k, R, i, j, x0, z0, x1, z1)
		return k
	match i:
		0: _beachfront(k, R, x0, z0, x1, z1, j)
		1:
			if j == 4: _boutique_block(k, R, x0, z0, x1, z1)
			elif j == 2: _garage_block(k, R, x0, z0, x1, z1)
			elif j == 6: _park(k, R, c)
			else: _shopping(k, R, x0, z0, x1, z1, j)
		2: _downtown(k, R, c, j)
		3: _homes(k, R, x0, z0, x1, z1, j)
	return k

static func _slab(k: MeshKit, x0: float, z0: float, x1: float, z1: float, r: float) -> void:
	# rounded-corner kerbed pavement
	var pts: Array[Vector2] = []
	for q in [[x1 - r, z1 - r, 0.0], [x0 + r, z1 - r, 90.0], [x0 + r, z0 + r, 180.0], [x1 - r, z0 + r, 270.0]]:
		for a in 7:
			var t := deg_to_rad(q[2] + a * 15.0)
			pts.append(Vector2(q[0] + cos(t) * r, q[1] + sin(t) * r))
	var c := Vector2((x0 + x1) / 2, (z0 + z1) / 2)
	var n := pts.size()
	for q in n:
		var a := pts[q]
		var b := pts[(q + 1) % n]
		var ia := a + (c - a).normalized() * 0.22
		var ib := b + (c - b).normalized() * 0.22
		var h := 0.15
		var len := a.distance_to(b)
		k.quad("curb", Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector2.ZERO, Vector2(len, h), Color(0.80, 0.79, 0.76))
		k.quad("curb", Vector3(b.x, h, b.y), Vector3(a.x, h, a.y), Vector3(ia.x, h, ia.y), Vector3(ib.x, h, ib.y), Vector2.ZERO, Vector2(len, 0.22), Color(0.86, 0.85, 0.82))
		_flat_tri(k, "pavement", ia, ib, c, h)

static func _flat_tri(k: MeshKit, m: String, a: Vector2, b: Vector2, c: Vector2, h: float) -> void:
	var f := k._surf(m)
	var i: int = f[0].size()
	for p in [a, b, c]:
		f[0].append(k.xf * Vector3(p.x, h, p.y)); f[1].append(Vector3.UP); f[2].append_array([1.0, 0.0, 0.0, 1.0]); f[3].append(Vector2(p.x, -p.y)); f[4].append(Color.WHITE)
	f[5].append_array([i, i + 1, i + 2])

static func ground(k: MeshKit, m: String, c: Vector3, w: float, d: float, col := Color.WHITE) -> void:
	k.wall(m, Vector3(c.x - w / 2, c.y, c.z + d / 2), Vector3.RIGHT, Vector3.FORWARD, w, d, col, Vector2(c.x, -c.z))

static func _street_furniture(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float, col: int) -> void:
	var y := 0.15
	var palms := ["palm_a", "palm_b", "palm_a", "palm_c"] if col < 2 else (["palm_b", "palm_fan"] if col == 2 else ["palm_fan", "palm_c", "palm_b"])
	for side in 4:
		for q in 7:
			var t := 7.0 + q * 12.0 + R.randf_range(-0.6, 0.6)
			var p: Vector3
			var yaw := 0.0
			match side:
				0: p = Vector3(x1 - 0.95, y, z0 + t); yaw = 0.0
				1: p = Vector3(x0 + 0.95, y, z0 + t); yaw = PI
				2: p = Vector3(x0 + t, y, z1 - 0.95); yaw = -PI / 2
				3: p = Vector3(x0 + t, y, z0 + 0.95); yaw = PI / 2
			if q % 3 == 1:
				k.prop("lamp", p, yaw)
				k.lamps.append(k.xf * (p + Vector3(cos(yaw), 0, -sin(yaw)) * 1.9 + Vector3.UP * 6.6))
				k.solid(p + Vector3.UP * 2, Vector3(0.22, 4, 0.22))
			elif q % 3 == 0 and col == 9 and R.randf() < 0.6: continue
			elif q % 3 == 0:
				k.prop(palms[R.randi() % palms.size()], p, R.randf() * TAU, R.randf_range(0.85, 1.15))
				ground(k, "soil", p + Vector3.UP * 0.012, 1.3, 1.3)
				k.solid(p + Vector3.UP * 2, Vector3(0.36, 4, 0.36))
			else:
				match R.randi() % 6:
					0: k.prop("metal_trash_can", p, yaw + PI / 2, 0.95)
					1: k.prop("fire_hydrant", p, yaw)
					2: k.prop("utility_box_01", p, yaw + PI / 2)
					3: k.prop("bench", p + Vector3(-cos(yaw), 0, sin(yaw)) * 0.4, yaw + PI / 2)
					4: k.prop("planter_box_01", p, yaw + PI / 2, 1.3)

# ---------------------------------------------------------------- architecture

## A wall with recessed windows. o = bottom-left corner seen from outside.
static func win_wall(k: MeshKit, o: Vector3, r: Vector3, w: float, floors: int, fh: float, bays: int, col: Color, opt := {}) -> void:
	var n := r.cross(Vector3.UP)
	var bw := w / bays
	var ww := bw * float(opt.get("win", 0.56))
	var wh := fh * float(opt.get("tall", 0.52))
	var sill := fh * float(opt.get("sill", 0.28))
	var d := 0.20
	var trim: Color = opt.get("trim", Color(0.96, 0.95, 0.92))
	var wm: String = opt.get("mat", "stucco")
	var seed: float = opt.get("seed", 0.5)
	var U := Vector3.UP
	for f in floors:
		var y := o + U * fh * f
		k.wall(wm, y, r, U, w, sill, col, Vector2(0, fh * f))
		k.wall(wm, y + U * (sill + wh), r, U, w, fh - sill - wh, col, Vector2(0, fh * f + sill + wh))
		for b in bays + 1:
			var a := 0.0 if b == 0 else b * bw - (bw - ww) / 2
			var e := w if b == bays else b * bw + (bw - ww) / 2
			k.wall(wm, y + r * a + U * sill, r, U, e - a, wh, col, Vector2(a, fh * f + sill))
		for b in bays:
			var p := y + r * (b * bw + (bw - ww) / 2) + U * sill
			var q := p - n * d
			var c2 := trim * 0.93
			k.quad("window", q, q + r * ww, q + r * ww + U * wh, q + U * wh, Vector2(b + 0.12, f + 0.15), Vector2(b + 0.88, f + 0.80), Color(1, 1, 1, seed))
			k.wall(wm, p, -n, U, d, wh, c2)
			k.wall(wm, q + r * ww, n, U, d, wh, c2)
			k.wall(wm, p, r, -n, ww, d, c2)
			k.wall(wm, q + U * wh, r, n, ww, d, c2 * 0.7)
			# frame: mullion + transom
			k.wall("metal_dark", q + r * (ww * 0.5 - 0.03) + n * 0.03, r, U, 0.06, wh, trim)
			if opt.get("transom", true): k.wall("metal_dark", q + U * wh * 0.72 + n * 0.03, r, U, ww, 0.05, trim)
			k.box("stucco", p + r * ww * 0.5 + n * 0.05 - U * 0.05, _abs(r) * (ww + 0.24) + _abs(n) * 0.24 + U * 0.09, trim)
		var bal: int = opt.get("balcony", 0)
		if bal > 0 and f > 0:
			for b in bays:
				if bal == 2 or b % 2 == int(seed * 10.0) % 2:
					var bc := y + r * (b + 0.5) * bw + n * 0.62
					var L := bw * (1.0 if bal == 2 else 0.86)
					k.box("stucco", bc, _abs(r) * L + _abs(n) * 1.24 + U * 0.14, trim, true)
					k.quad("glass_rail", bc + n * 0.58 - r * L / 2 + U * 0.07, bc + n * 0.58 + r * L / 2 + U * 0.07, bc + n * 0.58 + r * L / 2 + U * 1.0, bc + n * 0.58 - r * L / 2 + U * 1.0, Vector2.ZERO, Vector2.ONE)
					k.box("chrome", bc + n * 0.58 + U * 1.03, _abs(r) * L + _abs(n) * 0.05 + U * 0.05)
					for sd in [-1.0, 1.0]: k.box("chrome", bc + n * 0.58 + r * sd * L / 2 + U * 0.53, Vector3(0.04, 0.98, 0.04))
		if opt.get("brow", false):
			k.box("stucco", o + r * w / 2 + n * 0.28 + U * (fh * f + sill + wh + 0.16), _abs(r) * (w * 0.92) + _abs(n) * 0.56 + U * 0.13, trim, true)

static func _abs(v: Vector3) -> Vector3: return v.abs()

static func storefront(k: MeshKit, o: Vector3, r: Vector3, w: float, h: float, col: Color, seed: float, name := "", accent := Color(0.9, 0.3, 0.35), open := false) -> void:
	var n := r.cross(Vector3.UP)
	var U := Vector3.UP
	var bays := maxi(2, roundi(w / 2.6))
	var gap := Interiors.bay(w)
	if open:                    # a real shop floor behind real glass, see Interiors
		for q in [[0.0, gap[0] + w / 2], [gap[0] + w / 2 + gap[1], w]]:
			k.wall("stucco", o + r * q[0], r, U, q[1] - q[0], 0.45, col * 0.55)
			k.wall("glass_rail", o - n * 0.12 + r * q[0] + U * 0.45, r, U, q[1] - q[0], h - 1.4)
		k.wall("glass_rail", o - n * 0.12 + r * (gap[0] + w / 2) + U * 2.48, r, U, gap[1], h - 3.43)
	else: k.wall("stucco", o, r, U, w, 0.45, col * 0.55)
	k.wall("stucco", o + U * (h - 0.95), r, U, w, 0.95, col)
	var g := o - n * 0.12
	if not open: k.quad("shop", g + U * 0.45, g + r * w + U * 0.45, g + r * w + U * (h - 0.95), g + U * (h - 0.95), Vector2(0.02, 0.10), Vector2(maxf(1.0, w / 6.0) - 0.02, 0.86), Color(1, 1, 1, seed))
	for b in bays + 1: k.box("metal_dark", o + r * (w * b / bays) + U * h * 0.45, _abs(r) * 0.09 + _abs(n) * 0.14 + U * h * 0.74, Color(0.10, 0.10, 0.11))
	k.box("metal_dark", o + r * w * 0.5 + U * 2.45, _abs(r) * w + _abs(n) * 0.10 + U * 0.07, Color(0.10, 0.10, 0.11))
	# door leaf
	var dx := floorf(bays * 0.5) * w / bays
	if not open: k.box("metal_dark", o + r * (dx + w / bays * 0.5) + U * 1.2 + n * 0.02, _abs(r) * 0.05 + _abs(n) * 0.10 + U * 2.4, Color(0.12, 0.12, 0.13))
	if not open: k.doors.append([k.xf * (o + r * (dx + w / bays * 0.25) + n * 0.12), (k.xf.basis * n).normalized()])
	# awning
	var stripes := maxi(4, int(w / 0.55))
	for q in stripes:
		var a := o + r * (w * q / stripes) + U * (h - 0.92)
		var c := accent if q % 2 == 0 else Color(0.95, 0.94, 0.90)
		var sw := r * (w / stripes)
		var dn := n * 1.35 - U * 0.55
		k.quad("fabric", a + dn, a + dn + sw, a + sw, a, Vector2.ZERO, Vector2(0.5, 1.4), c)
		k.quad("fabric", a + dn - U * 0.22, a + dn - U * 0.22 + sw, a + dn + sw, a + dn, Vector2.ZERO, Vector2(0.5, 0.2), c)
	if name != "":
		k.sign_at(name, o + r * w / 2 + U * (h - 0.42) + n * 0.10, atan2(n.x, n.z), minf(0.62, w / name.length() * 1.5), accent.lerp(Color.WHITE, 0.25))

static func roof(k: MeshKit, c: Vector3, w: float, d: float, col: Color, R: RandomNumberGenerator, mech := true) -> void:
	ground(k, "roof", c, w - 0.3, d - 0.3)
	for q in [[Vector3(0, 0.35, d / 2 - 0.13), Vector3(w, 0.9, 0.26)], [Vector3(0, 0.35, -d / 2 + 0.13), Vector3(w, 0.9, 0.26)], [Vector3(w / 2 - 0.13, 0.35, 0), Vector3(0.26, 0.9, d)], [Vector3(-w / 2 + 0.13, 0.35, 0), Vector3(0.26, 0.9, d)]]:
		k.box("stucco", c + q[0], q[1], col)
	if mech:
		k.box("stucco", c + Vector3(R.randf_range(-0.2, 0.2) * w, 1.3, R.randf_range(-0.2, 0.2) * d), Vector3(3.4, 2.7, 4.2), col * 0.92)
		for q in int(clampf(w * d / 90.0, 1, 5)): k.prop("exterior_aircon_unit", c + Vector3(R.randf_range(-0.38, 0.38) * w, 0, R.randf_range(-0.38, 0.38) * d), R.randi() % 4 * PI / 2, 1.2)

## face: 0 = +X, 1 = -X, 2 = +Z, 3 = -Z. c = centre at ground level.
static func _faces(c: Vector3, w: float, d: float) -> Array:
	return [[c + Vector3(w / 2, 0, d / 2), Vector3.FORWARD, d], [c + Vector3(-w / 2, 0, -d / 2), Vector3.BACK, d], [c + Vector3(-w / 2, 0, d / 2), Vector3.RIGHT, w], [c + Vector3(w / 2, 0, -d / 2), Vector3.LEFT, w]]

static func hotel(k: MeshKit, R: RandomNumberGenerator, c: Vector3, w: float, d: float, floors: int, front: int, name: String, walk_in := false) -> void:
	var col: Color = PASTEL[R.randi() % PASTEL.size()]
	var trim := Color(0.97, 0.96, 0.93)
	var neon: Color = [Color(1, 0.25, 0.45), Color(0.2, 0.85, 1), Color(1, 0.55, 0.15), Color(0.5, 1, 0.75), Color(0.85, 0.4, 1)][R.randi() % 5]
	var seed := R.randf()
	var gh := 4.4
	var fh := 3.25
	var bal := R.randi() % 3
	var F := _faces(c, w, d)
	for f in 4:
		var o: Vector3 = F[f][0]
		var r: Vector3 = F[f][1]
		var L: float = F[f][2]
		var main := f == front
		if main or f == (front ^ 1): storefront(k, o, r, L, gh, col, seed, "", neon.lerp(Color.WHITE, 0.2), main and walk_in)
		else: k.wall("stucco", o, r, Vector3.UP, L, gh, col)
		win_wall(k, o + Vector3.UP * gh, r, L, floors, fh, maxi(2, roundi(L / 3.5)), col, {"seed": fposmod(seed + f * 0.23, 1.0), "balcony": bal if main else 0, "brow": main and bal != 2, "trim": trim, "win": 0.62 if main else 0.42})
	var H := gh + fh * floors
	var top := c + Vector3.UP * H
	k.box("stucco", c + Vector3.UP * (gh + 0.05), Vector3(w + 0.5, 0.35, d + 0.5), trim)
	roof(k, top, w, d, trim, R)
	if walk_in: Interiors.shopfront(k, "hotel", Interiors.frame(c, F[front][1]), F[front][2], w, gh, H)
	else: k.solid(c + Vector3.UP * H / 2, Vector3(w, H, d))
	# signature vertical fin with neon name
	var r: Vector3 = F[front][1]
	var n := r.cross(Vector3.UP)
	var o: Vector3 = F[front][0]
	var L: float = F[front][2]
	var fin := o + r * L * (0.5 if R.randf() < 0.5 else 0.22) + n * 0.55
	k.box("stucco", fin + Vector3.UP * (H * 0.5 + 2.2), _abs(r) * 0.7 + _abs(n) * 1.3 + Vector3.UP * (H - gh + 4.0), trim)
	for sd in [-1.0, 1.0]: k.box("neon", fin + r * sd * 0.37 + n * 0.45 + Vector3.UP * (H * 0.5 + 2.2), Vector3(0.07, H - gh + 3.4, 0.07), neon)
	k.box("neon", o + r * L / 2 + n * 0.28 + Vector3.UP * (gh + 0.05), _abs(r) * L + _abs(n) * 0.06 + Vector3.UP * 0.07, neon)
	k.box("neon", o + r * L / 2 + n * 0.04 + Vector3.UP * (H + 0.62), _abs(r) * L + _abs(n) * 0.06 + Vector3.UP * 0.07, neon)
	k.sign_at(name, o + r * L * 0.5 + n * 1.0 + Vector3.UP * (gh + 0.75), atan2(n.x, n.z), 1.25, neon, true)

static func tower(k: MeshKit, c: Vector3, w: float, d: float, h: float, fac: String, tint: Color, seed: float, solid := true) -> void:
	var m := "fac_" + fac
	var v := Vector2(0, 0)
	for f in _faces(c, w, d): k.wall(m, f[0], f[1], Vector3.UP, f[2], h, Color(tint, seed), v)
	ground(k, "roof", c + Vector3.UP * h, w, d)
	if solid: k.solid(c + Vector3.UP * h / 2, Vector3(w, h, d))

# ---------------------------------------------------------------- districts

static func _beachfront(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float, j: int) -> void:
	var z := z0 + 5.5
	var q := 0
	while z < z1 - 14.0:
		var L := minf(R.randf_range(20, 27), z1 - 5.5 - z)
		if z1 - 5.5 - (z + L) < 14.0: L = z1 - 5.5 - z
		var c := Vector3(x1 - 5.5 - 9.0, 0.15, z + L / 2)
		if j == 4 and q == 0:
			_cafe(k, Vector3(CAFE.x, 0.15, z + L / 2), L)
		else:
			hotel(k, R, c, 18.0, L - 1.5, R.randi_range(3, 9), 0, HOTELS[(j * 3 + q) % HOTELS.size()], j == 4 and q == 1)
		z += L
		q += 1
	# pool court behind the hotels
	var cx := (x0 + x1) / 2 - 3.0
	var cz := (z0 + z1) / 2
	ground(k, "tiles", Vector3(cx, 0.17, cz), 15, z1 - z0 - 14)
	ground(k, "pool", Vector3(cx, 0.19, cz), 7, 22)
	for s in 6:
		var pz := cz - 14 + s * 5.6
		k.prop("palm_c", Vector3(cx + 6.2, 0.15, pz), R.randf() * TAU, R.randf_range(0.8, 1.05))
		k.prop(["shrub_03", "fern_02", "shrub_04"][s % 3], Vector3(cx - 6.4, 0.15, pz), R.randf() * TAU, 1.4)
		_lounger(k, Vector3(cx + 4.4, 0.17, pz + 1.8), PI / 2, PASTEL[s % 7])
	# small shops on the rear avenue
	z = z0 + 5.5
	while z < z1 - 12.0:
		var L := minf(R.randf_range(11, 17), z1 - 5.5 - z)
		if z1 - 5.5 - (z + L) < 11.0: L = z1 - 5.5 - z
		_shop(k, R, Vector3(x0 + 5.5 + 6.5, 0.15, z + L / 2), 13.0, L, R.randi_range(1, 4), 1)
		z += L

static func _shop(k: MeshKit, R: RandomNumberGenerator, c: Vector3, w: float, d: float, up: int, front: int, name := "", walk_in := "") -> void:
	var brick := R.randf() < 0.3
	var col: Color = Color(1, 0.93, 0.88) if brick else PASTEL[R.randi() % 7] * R.randf_range(0.82, 1.0)
	col.a = 1.0
	var acc := Color.from_hsv(R.randf(), 0.72, 0.82)
	var seed := R.randf()
	if name == "": name = SHOPS[R.randi() % SHOPS.size()]
	var F := _faces(c, w, d)
	var opt := {"seed": seed, "mat": "brick" if brick else "stucco", "win": 0.5, "balcony": 1 if R.randf() < 0.35 else 0}
	for f in 4:
		var side := f == front
		if side: storefront(k, F[f][0], F[f][1], F[f][2], 4.2, col, seed, name, acc, walk_in != "")
		else: k.wall(opt.mat, F[f][0], F[f][1], Vector3.UP, F[f][2], 4.2, col)
		if up > 0:
			var op2 := opt.duplicate()
			if not side: op2.balcony = 0
			win_wall(k, F[f][0] + Vector3.UP * 4.2, F[f][1], F[f][2], up, 3.2, maxi(2, roundi(F[f][2] / 3.3)), col, op2)
	var H := 4.2 + up * 3.2
	k.box("stucco", c + Vector3.UP * (H + 0.02), Vector3(w + 0.3, 0.3, d + 0.3), Color(0.95, 0.94, 0.9))
	roof(k, c + Vector3.UP * (H + 0.16), w, d, col, R, up > 1)
	if walk_in != "": Interiors.shopfront(k, walk_in, Interiors.frame(c, F[front][1]), F[front][2], w, 4.2, H)
	else: k.solid(c + Vector3.UP * H / 2, Vector3(w, H, d))

static func _lounger(k: MeshKit, p: Vector3, yaw: float, col: Color) -> void:
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(Vector3.UP, yaw), p)
	k.box("wood", Vector3(0, 0.30, 0.25), Vector3(0.66, 0.06, 1.35), Color(0.85, 0.72, 0.56), true)
	k.box("fabric", Vector3(0, 0.37, 0.25), Vector3(0.60, 0.09, 1.30), col)
	k.box("fabric", Vector3(0, 0.58, -0.66), Vector3(0.60, 0.09, 0.72), col, true, Basis(Vector3.RIGHT, 0.75))
	for x in [-0.27, 0.27]:
		for z in [-0.35, 0.85]: k.box("wood", Vector3(x, 0.14, z), Vector3(0.06, 0.28, 0.06), Color(0.8, 0.66, 0.5))
	k.xf = keep

static func umbrella(k: MeshKit, p: Vector3, col: Color, r := 1.5, h := 2.35) -> void:
	k.box("chrome", p + Vector3.UP * h / 2, Vector3(0.05, h, 0.05))
	for q in 8:
		var a := q * TAU / 8
		var b := (q + 1) * TAU / 8
		var c := col if q % 2 == 0 else Color(0.96, 0.95, 0.92)
		var A := p + Vector3(cos(a) * r, h - 0.45, sin(a) * r)
		var B := p + Vector3(cos(b) * r, h - 0.45, sin(b) * r)
		var T := p + Vector3.UP * (h + 0.05)
		k.quad("fabric", B, A, T, T + Vector3(0.001, 0, 0), Vector2.ZERO, Vector2.ONE, c)
		k.quad("fabric", B - Vector3.UP * 0.18, A - Vector3.UP * 0.18, A, B, Vector2.ZERO, Vector2(1, 0.2), c)

static func _cafe(k: MeshKit, c: Vector3, L: float) -> void:
	# open-air cafe "Sol & Salt": back building, counter, terrace
	var w := 18.0
	ground(k, "tiles", c + Vector3(2.5, 0.02, 0), w - 1, L - 1.5)
	var b := c + Vector3(-5.5, 0, 0)
	var F := _faces(b, 7.0, L - 1.5)
	var col := Color(0.97, 0.95, 0.90)
	k.wall("stucco", F[0][0] + Vector3.UP * 3.1, F[0][1], Vector3.UP, F[0][2], 1.1, col)
	k.wall("stucco", F[0][0], F[0][1], Vector3.UP, F[0][2], 1.05, Color(0.25, 0.55, 0.58))
	var g: Vector3 = F[0][0] - Vector3(0.1, 0, 0)
	k.quad("shop", g + Vector3.UP * 1.05, g + F[0][1] * F[0][2] + Vector3.UP * 1.05, g + F[0][1] * F[0][2] + Vector3.UP * 3.1, g + Vector3.UP * 3.1, Vector2(0.02, 0.2), Vector2(3.98, 0.8), Color(1, 1, 1, 0.31))
	k.box("wood", b + Vector3(3.75, 1.08, 0), Vector3(0.75, 0.07, L - 3), Color(0.9, 0.78, 0.6), true)
	for f in [1, 2, 3]: k.wall("stucco", F[f][0], F[f][1], Vector3.UP, F[f][2], 4.2, col)
	ground(k, "roof", b + Vector3.UP * 4.2, 7, L - 1.5)
	k.solid(b + Vector3.UP * 2.1, Vector3(7, 4.2, L - 1.5))
	for q in 7: # pergola
		k.box("wood", c + Vector3(2.0, 3.35, -L / 2 + 2.2 + q * (L - 4.4) / 6), Vector3(9.0, 0.16, 0.10), Color(0.95, 0.85, 0.7), true)
	for q in [-1, 1]:
		k.box("wood", c + Vector3(6.2, 3.22, 0), Vector3(0.14, 0.2, L - 3), Color(0.95, 0.85, 0.7), true)
		k.box("wood", c + Vector3(6.2, 1.6, q * (L / 2 - 2.2)), Vector3(0.16, 3.2, 0.16), Color(0.95, 0.85, 0.7))
	k.sign_at("Sol & Salt", b + Vector3(3.62, 3.66, 0), PI / 2, 1.0, Color(1.0, 0.62, 0.22), true)
	for q in 6:
		var p := c + Vector3(0.6 + (q % 2) * 4.2, 0.02, -L / 2 + 4.0 + (q / 2) * (L - 8.0) / 2)
		k.prop("outdoor_table_chair_set_01", p, q * 0.7)
		k.solid(p + Vector3.UP * 0.4, Vector3(0.7, 0.8, 0.7))
		if q % 2 == 1: umbrella(k, p, Color(0.15, 0.55, 0.60), 1.6, 2.6)
	for q in 5: k.prop("potted_plant_02", c + Vector3(8.2, 0, -L / 2 + 2.0 + q * (L - 4) / 4), q, 1.1)
	k.lamps.append(c + Vector3(1.5, 3.0, 0))

static func _shopping(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float, j: int) -> void:
	for side in 2:
		var z := z0 + 5.5
		while z < z1 - 12.0:
			var L := minf(R.randf_range(12, 20), z1 - 5.5 - z)
			if z1 - 5.5 - (z + L) < 12.0: L = z1 - 5.5 - z
			var x := x1 - 5.5 - 8.0 if side == 0 else x0 + 5.5 + 8.0
			var clinic := j == 5 and side == 0 and z == z0 + 5.5
			if clinic: L = 20.0
			_shop(k, R, Vector3(x, 0.15, z + L / 2), 16.0, L, 2 if clinic else R.randi_range(0, 3), side, "Halcyon Clinic" if clinic else "", "clinic" if clinic else "")
			z += L
	var c := Vector3((x0 + x1) / 2, 0.15, (z0 + z1) / 2)
	if R.randf() < 0.6:
		var fac: String = ["d", "e", "f"][R.randi() % 3]
		tower(k, c, 24, 30, R.randf_range(24, 42), fac, Color.WHITE, R.randf())
	else: _parking(k, R, c, 30, 66)

static func _parking(k: MeshKit, R: RandomNumberGenerator, c: Vector3, w: float, d: float) -> void:
	ground(k, "asphalt", c + Vector3.UP * 0.015, w, d)
	for q in int(d / 2.9):
		var z := c.z - d / 2 + 1.5 + q * 2.9
		for s in [-1, 1]:
			k.box("paint", Vector3(c.x + s * (w / 2 - 3.0), c.y + 0.02, z), Vector3(5.2, 0.01, 0.10), Color(0.85, 0.85, 0.82))
			if R.randf() < 0.08: k.prop("covered_car", Vector3(c.x + s * (w / 2 - 3.0), c.y, z + 1.45), PI / 2)

static func _boutique_block(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float) -> void:
	_shop(k, R, Vector3(x1 - 5.5 - 8, 0.15, 60), 16, 20, 1, 0, "Threadline", "clothes")
	_shop(k, R, Vector3(x1 - 5.5 - 8, 0.15, 28), 16, 24, 2, 0, "Moonlight Cinema", "arcade")
	_shop(k, R, Vector3(x1 - 5.5 - 8, 0.15, 82), 16, 14, 0, 0, "Papaya Juice", "juice")
	for q in 4: _shop(k, R, Vector3(x0 + 13.5, 0.15, 21 + q * 19.0), 16, 18, R.randi_range(0, 3), 1)
	tower(k, Vector3((x0 + x1) / 2, 0.15, 50), 22, 30, 38, "e", Color.WHITE, 0.4)

static func _garage_block(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float) -> void:
	# Rex's garage: forecourt facing Flamingo Avenue with an open service bay
	var g := GARAGE
	ground(k, "concrete", g + Vector3(2, 0.012, 0), 14, 36)
	var b := g + Vector3(-14, 0, 0)
	var col := Color(0.90, 0.88, 0.82)
	for f in [1, 2, 3]: k.wall("brick", _faces(b, 16, 30)[f][0], _faces(b, 16, 30)[f][1], Vector3.UP, _faces(b, 16, 30)[f][2], 5.6, Color.WHITE)
	for q in 4: k.box("brick", b + Vector3(7.7, 2.2, -14.7 + q * 9.8), Vector3(0.6, 4.4, 0.6), col)
	k.box("stucco", b + Vector3(7.8, 5.0, 0), Vector3(0.6, 1.3, 30), Color(0.16, 0.34, 0.42), true)
	ground(k, "concrete", b + Vector3.UP * 0.01, 15.6, 29.6, Color(0.7, 0.7, 0.7))
	k.wall("roof", b + Vector3(-8, 4.4, -15), Vector3.RIGHT, Vector3.BACK, 16, 30, Color(0.8, 0.8, 0.8))
	ground(k, "roof", b + Vector3.UP * 5.6, 16, 30)
	k.wall("concrete", b + Vector3(-7.7, 0, 15), Vector3.FORWARD, Vector3.UP, 30, 4.4, col)
	k.wall("concrete", b + Vector3(-8, 0, -14.7), Vector3.RIGHT, Vector3.UP, 16, 4.4, col)
	k.wall("concrete", b + Vector3(8, 0, 14.7), Vector3.LEFT, Vector3.UP, 16, 4.4, col)
	for q in 3: k.box("neon", b + Vector3(0, 4.3, -9.8 + q * 9.8), Vector3(9, 0.08, 0.14), Color(0.85, 0.92, 1.0) * 0.7, true)
	for s in [[Vector3(-7.9, 2.8, 0), Vector3(0.4, 5.6, 30)], [Vector3(0, 2.8, 14.9), Vector3(16, 5.6, 0.4)], [Vector3(0, 2.8, -14.9), Vector3(16, 5.6, 0.4)], [Vector3(0, 5.2, 0), Vector3(16, 0.8, 30)]]: k.solid(b + s[0], s[1])
	for q in 5: k.box("metal_dark", b + Vector3(-7.2, 0.95, -12 + q * 6.0), Vector3(0.7, 1.9, 2.4), Color(0.55, 0.10, 0.08) if q % 2 else Color(0.12, 0.13, 0.15))
	k.prop("covered_car", b + Vector3(-1, 0.01, 9.8), PI / 2)
	for q in 6: k.prop("cardboard_box_01", b + Vector3(-5.5, 0.01, -13 + q * 0.8), q * 1.3, 1.3)
	k.sign_at("Rex's Garage", b + Vector3(8.14, 5.0, 0), PI / 2, 0.95, Color(1.0, 0.75, 0.25))
	k.lamps.append(b + Vector3(0, 3.8, 0))
	k.lamps.append(g + Vector3(2, 4.2, 6))
	_shop(k, R, Vector3(x1 - 13.5, 0.15, z0 + 15), 16, 17, 2, 0, "Coastline Motors", "motors")
	_shop(k, R, Vector3(x1 - 13.5, 0.15, g.z - 26.5), 16, 14, 1, 0)      # south of the garage, not in its third bay
	for q in 4: _shop(k, R, Vector3(x0 + 13.5, 0.15, z0 + 14 + q * 19.0), 16, 18, R.randi_range(0, 3), 1)
	_parking(k, R, Vector3(x0 + 32, 0.15, (z0 + z1) / 2), 18, 60)

static func _park(k: MeshKit, R: RandomNumberGenerator, c: Vector3) -> void:
	ground(k, "grass", c + Vector3.UP * 0.02, 74, 74)
	ground(k, "pavement", c + Vector3.UP * 0.035, 4, 74)
	ground(k, "pavement", c + Vector3.UP * 0.037, 74, 4)
	ground(k, "pavement", c + Vector3.UP * 0.039, 18, 18)
	for q in 16: # fountain basin
		var a := q * TAU / 16
		k.box("stucco", c + Vector3(cos(a) * 5, 0.32, sin(a) * 5), Vector3(0.45, 0.62, 2.05), Color(0.9, 0.88, 0.83), false, Basis(Vector3.UP, -a))
	ground(k, "pool", c + Vector3.UP * 0.45, 8.4, 8.4)
	k.box("stucco", c + Vector3.UP * 0.9, Vector3(1.0, 1.8, 1.0), Color(0.9, 0.88, 0.83))
	k.solid(c + Vector3.UP * 0.4, Vector3(9.6, 0.8, 9.6))
	for q in 46:
		var p := c + Vector3(R.randf_range(-35, 35), 0.02, R.randf_range(-35, 35))
		if absf(p.x - c.x) < 4 or absf(p.z - c.z) < 4 or Vector2(p.x - c.x, p.z - c.z).length() < 12: continue
		if q % 2: k.prop(["shrub_03", "fern_02", "shrub_04", "shrub_02"][R.randi() % 4], p, R.randf() * TAU, R.randf_range(0.7, 1.5))
		else:
			k.prop(["palm_a", "palm_fan", "palm_b"][R.randi() % 3], p, R.randf() * TAU, R.randf_range(0.9, 1.2))
			k.solid(p + Vector3.UP * 2, Vector3(0.4, 4, 0.4))
	for q in 8:
		var a := q * TAU / 8 + 0.39
		k.prop("bench", c + Vector3(cos(a) * 8.2, 0.04, sin(a) * 8.2), -a - PI / 2)
	for q in 3: k.prop("wooden_picnic_table", c + Vector3(-20 + q * 5, 0.02, 22), q)
	k.prop("CoffeeCart_01", c + Vector3(9.5, 0.04, 6.5), 0.6)

static func _downtown(k: MeshKit, R: RandomNumberGenerator, c: Vector3, j: int) -> void:
	ground(k, "tiles", c + Vector3.UP * 0.012, 75, 75)
	var fs := ["a", "c", "b", "g", "a", "h", "c", "i"]
	var hs := [88.0, 142.0, 116.0, 74.0, 186.0, 98.0, 128.0, 66.0]
	var fac: String = fs[j]
	var h: float = hs[j]
	var seed := R.randf()
	var tint := Color(0.92, 0.97, 1.0).lerp(Color(1, 0.96, 0.90), R.randf())
	var main := c + Vector3(8, 0, 6)
	# lobby podium
	var F := _faces(main, 40, 40)
	for f in 4: storefront(k, F[f][0], F[f][1], F[f][2], 6.0, Color(0.82, 0.82, 0.84), seed, ["Vice National", "Meridian One", "Coastline Media", "Harbour Trust", "Solaria Tower", "Blue Mangrove", "Atlas Freight", "City Records"][j] if f == 0 else "", Color(0.30, 0.38, 0.46), f == 0 and j == 4)
	k.box("stucco", main + Vector3.UP * 6.2, Vector3(41, 0.5, 41), Color(0.88, 0.88, 0.9))
	if j == 4:
		Interiors.shopfront(k, "lobby", Interiors.frame(main, F[0][1]), 40, 40, 6.0, 6.2)
		var top := main + Vector3.UP * (h + 6.4)        # viewing deck
		ground(k, "deck", top + Vector3.UP * 0.02, 25.6, 25.6, Color(1.0, 0.86, 0.70))
		for s in [-1.0, 1.0]:
			for a in [Vector3.RIGHT, Vector3.BACK]:
				var e: Vector3 = a * s * 12.8
				var l: Vector3 = Vector3.UP.cross(a).abs()
				k.box("glass_rail", top + e + Vector3.UP * 0.65, l * 25.6 + a * 0.05 + Vector3.UP * 1.2)
				k.box("chrome", top + e + Vector3.UP * 1.28, l * 25.6 + a * 0.08 + Vector3.UP * 0.07, Color(0.7, 0.7, 0.72), true)
				k.solid(top + e + Vector3.UP * 2.5, l * 25.6 + a * 0.3 + Vector3.UP * 5.0)
				k.prop("painted_wooden_bench", top + a * s * 8.2, atan2(a.x * s, a.z * s))
				k.lamps.append(top + a * s * 10.0 + Vector3.UP * 3.0)
				k.box("neon", top + a * s * 7.05 + Vector3.UP * 2.4, l * 6.0 + a * 0.05 + Vector3.UP * 0.08, Color(1.0, 0.8, 0.5) * 0.7, true)
		k.box("metal_dark", top + Vector3(7.05, 1.2, 0), Vector3(0.1, 2.4, 2.0), Color(0.75, 0.76, 0.78))
	else: k.solid(main + Vector3.UP * 3.1, Vector3(40, 6.2, 40))
	tower(k, main + Vector3.UP * 6.4, 34, 34, h * 0.72, fac, tint, seed)
	tower(k, main + Vector3.UP * (6.4 + h * 0.72), 26, 26, h * 0.28, fac, tint, seed)
	k.box("metal_dark", main + Vector3.UP * (h + 8.4), Vector3(14, 4, 14), Color(0.3, 0.32, 0.35))
	if h > 110.0:
		k.box("metal_dark", main + Vector3.UP * (h + 22), Vector3(0.7, 26, 0.7), Color(0.6, 0.6, 0.62))
		k.box("neon", main + Vector3.UP * (h + 35), Vector3(0.9, 0.9, 0.9), Color(1, 0.1, 0.08))
		k.box("neon", main + Vector3.UP * (h + 6.2), Vector3(26.3, 0.35, 26.3), [Color(0.2, 0.7, 1), Color(1, 0.35, 0.55), Color(0.6, 0.35, 1)][j % 3])
	tower(k, c + Vector3(-24, 0, -20), 22, 26, R.randf_range(28, 58), ["j", "d", "h", "e"][j % 4], Color.WHITE, R.randf())
	for q in 10:
		var p := c + Vector3(-34 + (q % 5) * 7.0, 0.02, 14 + (q / 5) * 16.0)
		k.prop(["palm_fan", "palm_b"][q % 2], p, R.randf() * TAU, R.randf_range(0.8, 1.0))
		k.prop("planter_box_01", p + Vector3(2.6, 0, 0), PI / 2, 1.8)
		k.solid(p + Vector3.UP * 2, Vector3(0.4, 4, 0.4))

static func _homes(k: MeshKit, R: RandomNumberGenerator, x0: float, z0: float, x1: float, z1: float, j: int) -> void:
	ground(k, "grass", Vector3((x0 + x1) / 2, 0.165, (z0 + z1) / 2), x1 - x0 - 9, z1 - z0 - 9)
	if j % 3 == 1:
		for q in 2: tower(k, Vector3((x0 + x1) / 2 + (q * 2 - 1) * 20, 0.15, (z0 + z1) / 2), 20, 46, R.randf_range(20, 34), ["d", "f"][q], Color.WHITE, R.randf())
	else:
		for side in 2:
			for q in 3:
				var c := Vector3(x1 - 20 if side == 0 else x0 + 20, 0.17, z0 + 16 + q * 27.0)
				_villa(k, R, c, 0 if side == 0 else 1, j == 5 and side == 0 and q == 0)
	for q in 26:
		var p := Vector3(R.randf_range(x0 + 7, x1 - 7), 0.16, R.randf_range(z0 + 7, z1 - 7))
		var plant := [["shrub_03", "shrub_04", "fern_02", "shrub_02"][R.randi() % 4], R.randf() * TAU, R.randf_range(0.8, 1.5)]
		if k.rooms.any(func(o: Dictionary) -> bool: return absf(p.x - o.xf.origin.x) < 9.0 and absf(p.z - o.xf.origin.z) < 10.0): continue       # not in the living room
		k.prop(plant[0], p, plant[1], plant[2])
	for q in 6: k.prop(["palm_c", "palm_a", "palm_fan"][q % 3], Vector3((x0 + x1) / 2 + R.randf_range(-6, 6), 0.16, z0 + 10 + q * 13.0), R.randf() * TAU, R.randf_range(0.8, 1.1))

static func _villa(k: MeshKit, R: RandomNumberGenerator, c: Vector3, front: int, walk_in := false) -> void:
	var w := 13.0
	var d := R.randf_range(13, 17)
	var fl := R.randi_range(1, 2)
	var col: Color = PASTEL[R.randi() % 7]
	var F := _faces(c, w, d)
	var H := fl * 3.3
	for f in 4:
		var opt := {"seed": R.randf(), "win": 0.46, "tall": 0.55, "sill": 0.22, "balcony": 1 if f == front else 0}
		if walk_in and f == front:
			if fl > 1: win_wall(k, F[f][0] + Vector3.UP * 3.3, F[f][1], F[f][2], fl - 1, 3.3, maxi(2, roundi(F[f][2] / 4.0)), col, opt)
			Interiors.home_front(k, Interiors.frame(c, F[f][1]), F[f][2], w, 3.0, H, col)
			k.wall("stucco", F[f][0] + Vector3.UP * 3.0, F[f][1], Vector3.UP, F[f][2], 0.3, col)
		else: win_wall(k, F[f][0], F[f][1], F[f][2], fl, 3.3, maxi(2, roundi(F[f][2] / 4.0)), col, opt)
	# hipped tile roof
	var o := 0.8
	var a := Vector3(-w / 2 - o, H - 0.1, d / 2 + o)
	var b := Vector3(w / 2 + o, H - 0.1, d / 2 + o)
	var e := Vector3(w / 2 + o, H - 0.1, -d / 2 - o)
	var g := Vector3(-w / 2 - o, H - 0.1, -d / 2 - o)
	var r0 := Vector3(0, H + 2.6, d / 2 - w / 2)
	var r1 := Vector3(0, H + 2.6, -d / 2 + w / 2)
	var t := Color(0.96, 0.62, 0.46)
	k.quad("clay", c + a, c + b, c + r0 + Vector3(0.01, 0, 0), c + r0, Vector2.ZERO, Vector2(w, 7), t)
	k.quad("clay", c + e, c + g, c + r1 - Vector3(0.01, 0, 0), c + r1, Vector2.ZERO, Vector2(w, 7), t)
	k.quad("clay", c + b, c + e, c + r1, c + r0, Vector2.ZERO, Vector2(d, 7), t)
	k.quad("clay", c + g, c + a, c + r0, c + r1, Vector2.ZERO, Vector2(d, 7), t)
	k.quad("stucco", c + g, c + e, c + b, c + a, Vector2.ZERO, Vector2(w, d), Color(0.9, 0.9, 0.88))
	if not walk_in: k.solid(c + Vector3.UP * H / 2, Vector3(w, H, d))
	# driveway, porch and pool
	var s := 1.0 if front == 0 else -1.0
	ground(k, "concrete", c + Vector3(s * 10.5, 0.02, d / 2 - 2.5), 8, 4)
	if not walk_in: k.box("wood", c + Vector3(s * (w / 2 + 0.08), 1.1, d / 2 - 5.5), Vector3(0.12, 2.2, 1.1), Color(0.45, 0.28, 0.16))
	ground(k, "tiles", c + Vector3(-s * 11.0, 0.02, 0), 7, 10)
	ground(k, "pool", c + Vector3(-s * 11.0, 0.04, 0), 4, 7)
	k.prop("plastic_monobloc_chair_01", c + Vector3(-s * 8.4, 0.02, 3.5), R.randf() * TAU)

# ---------------------------------------------------------------- waterfront

static func waterfront(seg: int) -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 555 + seg
	var z0 := -410.0 + seg * 102.5
	var z1 := z0 + 102.5
	# the promenade opens for the road to the bridge
	var cut := [Key.BZ - HALF, Key.BZ + HALF]
	for part in [[z0, minf(z1, cut[0])], [maxf(z0, cut[1]), z1]] if z0 < cut[1] and z1 > cut[0] else [[z0, z1]]:
		var a: float = part[0]
		var b: float = part[1]
		if b <= a: continue
		k.wall("curb", Vector3(-3, 0, a), Vector3.BACK, Vector3.UP, b - a, 0.15, Color(0.84, 0.83, 0.8))
		ground(k, "promenade", Vector3(3, 0.15, (a + b) / 2), 12, b - a)
		k.wall("curb", Vector3(9, -0.6, b), Vector3.FORWARD, Vector3.UP, b - a, 0.75, Color(0.9, 0.88, 0.84))
		k.solid(Vector3(3, -0.35, (a + b) / 2), Vector3(12, 1, b - a))
		if b == cut[0]: k.wall("curb", Vector3(-3, 0, b), Vector3.RIGHT, Vector3.UP, 12, 0.15, Color(0.84, 0.83, 0.8))
		if a == cut[1]: k.wall("curb", Vector3(9, 0, a), Vector3.LEFT, Vector3.UP, 12, 0.15, Color(0.84, 0.83, 0.8))
	for q in 8:
		var z := z0 + 6.4 + q * 12.8
		if absf(z - PIER_Z) < 5.0 or absf(z - Key.BZ) < 13.0: continue
		k.box("stucco", Vector3(8.7, 0.38, z), Vector3(0.45, 0.46, 9.0), Color(0.96, 0.92, 0.86))
		k.solid(Vector3(8.7, 0.38, z), Vector3(0.45, 0.46, 9.0))
		k.prop(["palm_a", "palm_b"][q % 2], Vector3(-1.6, 0.15, z), R.randf() * TAU, R.randf_range(0.95, 1.2))
		k.solid(Vector3(-1.6, 2, z), Vector3(0.4, 4, 0.4))
		if q % 2 == 0:
			k.prop("lamp", Vector3(-2.0, 0.15, z + 6.0), PI)
			k.lamps.append(Vector3(-3.9, 6.7, z + 6.0))
			k.solid(Vector3(-2.0, 2, z + 6.0), Vector3(0.22, 4, 0.22))
			k.prop("bench", Vector3(6.6, 0.15, z + 3.5), PI / 2)
		else:
			k.prop("metal_trash_can", Vector3(7.4, 0.15, z + 5.0), PI / 2, 0.95)
			k.prop(["shrub_03", "shrub_04"][R.randi() % 2], Vector3(10.2, 0.05, z), R.randf() * TAU, 1.5)
	for q in 13: # beach life
		var p := Vector3(R.randf_range(22, 50), 0, R.randf_range(z0 + 4, z1 - 4))
		if absf(p.z - PIER_Z) < 7.0 or absf(p.z - 40.0) < 6.0 or absf(p.z - Key.BZ) < 12.0 or absf(p.z - Key.DOCKS[0].z) < 6.0: continue
		p.y = beach_h(p.x, p.z)
		var col: Color = [Color(0.92, 0.28, 0.32), Color(0.10, 0.52, 0.70), Color(0.98, 0.72, 0.20), Color(0.20, 0.62, 0.50)][R.randi() % 4]
		umbrella(k, p, col, 1.45, 2.3)
		_lounger(k, p + Vector3(0.3, 0, -1.0), PI / 2, col)
		_lounger(k, p + Vector3(0.3, 0, 1.0), PI / 2, col.lerp(Color.WHITE, 0.6))
		if q % 4 == 0: k.prop("boombox", p + Vector3(-1.0, 0.02, 0.2), 1.2, 0.8)
	for q in 5:
		var z := R.randf_range(z0, z1)
		if absf(z - Key.BZ) < 13.0: continue
		k.prop("palm_c" if q % 2 else "palm_a", Vector3(R.randf_range(13, 20), 0, z), R.randf() * TAU, R.randf_range(0.8, 1.1))
	if seg % 2 == 0: _guard_tower(k, Vector3(44, beach_h(44, z0 + 40), z0 + 40), [Color(0.95, 0.45, 0.50), Color(0.30, 0.72, 0.74), Color(0.98, 0.80, 0.35), Color(0.55, 0.62, 0.90)][seg / 2 % 4])
	return k

static func _guard_tower(k: MeshKit, p: Vector3, col: Color) -> void:
	for x in [-1.2, 1.2]:
		for z in [-1.2, 1.2]: k.box("wood", p + Vector3(x, 0.8, z), Vector3(0.18, 1.8, 0.18), Color(0.9, 0.85, 0.78))
	k.box("wood", p + Vector3(0.5, 1.75, 0), Vector3(4.2, 0.14, 3.2), Color(0.95, 0.9, 0.82), true)
	k.box("stucco", p + Vector3(-0.3, 3.0, 0), Vector3(2.4, 2.4, 2.6), col)
	k.quad("shop", p + Vector3(0.91, 2.5, 1.0), p + Vector3(0.91, 2.5, -1.0), p + Vector3(0.91, 3.8, -1.0), p + Vector3(0.91, 3.8, 1.0), Vector2(0, 0.3), Vector2(1, 0.8), Color(1, 1, 1, 0.6))
	k.box("stucco", p + Vector3(0.2, 4.3, 0), Vector3(3.8, 0.16, 3.4), Color(0.97, 0.96, 0.93), true, Basis(Vector3.BACK, 0.07))
	for z in [-1.5, 1.5]: k.box("wood", p + Vector3(1.6, 2.7, z), Vector3(1.9, 0.08, 0.08), Color(0.97, 0.94, 0.9))
	k.box("wood", p + Vector3(2.55, 2.7, 0), Vector3(0.08, 0.08, 3.0), Color(0.97, 0.94, 0.9))
	for q in 6: k.box("wood", p + Vector3(-1.7 - q * 0.34, 1.6 - q * 0.29, 0.9), Vector3(0.34, 0.07, 1.0), Color(0.9, 0.85, 0.78), true)
	k.prop("lifebuoy", p + Vector3(0.98, 2.0, -1.2), PI / 2)
	k.solid(p + Vector3(0, 2.4, 0), Vector3(3.0, 4.8, 3.0))

static func pier() -> MeshKit:
	var k := MeshKit.new()
	var y := 0.35
	var len := 119.0
	k.box("deck", Vector3(9 + len / 2, y - 0.12, PIER_Z), Vector3(len, 0.24, 8.0), Color.WHITE, true)
	k.solid(Vector3(9 + len / 2, y - 0.25, PIER_Z), Vector3(len, 0.5, 8))
	k.wall("deck", Vector3(7.6, 0.15, PIER_Z + 4), Vector3.RIGHT, Vector3(0, 0, -1), 0.01, 8)
	k.box("deck", Vector3(8.3, 0.17, PIER_Z), Vector3(1.6, 0.24, 8.0), Color.WHITE)
	for q in 20:
		var x := 12.0 + q * 6.0
		for s in [-1, 1]:
			k.box("wood", Vector3(x, -3.5, PIER_Z + s * 3.6), Vector3(0.32, 8.0, 0.32), Color(0.45, 0.36, 0.28))
			k.box("wood", Vector3(x, y + 0.55, PIER_Z + s * 3.85), Vector3(0.12, 1.1, 0.12), Color(0.92, 0.88, 0.8))
		if q % 3 == 1:
			k.prop("lamp_small", Vector3(x, y, PIER_Z + 3.4), PI / 2)
			k.lamps.append(Vector3(x, y + 3.4, PIER_Z + 3.0))
		if q % 4 == 2: k.prop("bench", Vector3(x, y, PIER_Z - 3.2), 0.0)
	for s in [-1, 1]:
		for h in [0.55, 1.08]: k.box("wood", Vector3(9 + len / 2, y + h, PIER_Z + s * 3.85), Vector3(len, 0.07, 0.10), Color(0.92, 0.88, 0.8), true)
		k.solid(Vector3(9 + len / 2 + 1, y + 0.55, PIER_Z + s * 3.9), Vector3(len - 2, 1.1, 0.1))
	k.box("wood", Vector3(127.9, y + 1.08, PIER_Z), Vector3(0.1, 0.07, 7.7), Color(0.92, 0.88, 0.8))
	k.solid(Vector3(127.9, y + 0.55, PIER_Z), Vector3(0.1, 1.1, 8))
	k.prop("CoffeeCart_01", Vector3(98, y, PIER_Z + 2.4), PI)
	k.solid(Vector3(98, y + 0.8, PIER_Z + 2.4), Vector3(2.1, 1.7, 1.1))
	k.prop("lifebuoy", Vector3(60, y + 0.35, PIER_Z - 3.75), 0)
	for q in 4: k.prop("boat", Vector3(70 + q * 15.0, SEA - 0.12, PIER_Z - 11 - q % 2 * 1.5), PI / 2 + q * 0.06)
	return k

## Far skyline and hills beyond the playable streets (no collision).
static func backdrop() -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 99
	for q in 90:
		var x := R.randf_range(-1150, -500)
		var z := R.randf_range(-950, 950)
		var core := exp(-pow(z / 420.0, 2.0)) * exp(-pow((x + 640.0) / 260.0, 2.0))
		var h := 14.0 + core * R.randf_range(50, 190) + R.randf_range(0, 18)
		var w := R.randf_range(20, 38)
		tower(k, Vector3(x, 0, z), w, R.randf_range(20, 38), h, ["a", "b", "c", "g", "h", "i", "j", "e"][R.randi() % 8], Color.WHITE * R.randf_range(0.8, 1.0), R.randf(), false)
	for q in 46: # neighbouring beachfront towns north and south
		var s := 1.0 if q % 2 else -1.0
		var z := s * R.randf_range(450, 1350)
		if s > 0.0: z += 210.0
		tower(k, Vector3(R.randf_range(-190, -30), 0, z), R.randf_range(16, 30), R.randf_range(16, 34), R.randf_range(10, 55), ["d", "e", "f", "i"][R.randi() % 4], Color.WHITE, R.randf(), false)
	return k

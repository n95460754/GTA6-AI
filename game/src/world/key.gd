class_name Key
extends RefCounted
## Lantern Key: the island west of the beach, Lantern Bridge that reaches it, and the boat docks on both shores.
## Everything the rest of the game needs to know about them (heights, roads, berths) is answered here.
const NAME := "Lantern Key"
const BRIDGE := "Lantern Bridge"
const BAY := "Halcyon Bay"
const MID := Vector3(560.0, 0.0, -100.0)    ## centre of the island
const BZ := -100.0           ## the bridge continues Palmetto Street across the water
const X0 := 9.0              ## the ramp starts at the sea wall
const X1 := 445.0            ## and lands here
const TOP := 10.0            ## height of the deck between the pylons
const WIDE := 8.7            ## half width of the deck, footways included
const RING := 90.0           ## half side of the island ring road
const PYLONS := [180.0, 270.0]
## Road junctions on the island. They continue the city grid as column 5: Vector2i(5, index).
const NODES := [Vector3(470, 0, -100), Vector3(470, 0, -10), Vector3(650, 0, -10), Vector3(650, 0, -190), Vector3(470, 0, -190)]
const EDGES := [[-1, 0], [0, 1], [1, 2], [2, 3], [3, 4], [4, 0]]      ## -1 is the city end of the bridge
const ROADS := ["Lantern Bridge", "Firefly Road", "Driftwood Road", "Moonrise Road", "Kite Road", "Firefly Road"]
const GATE := Vector2i(0, 3) ## city junction the bridge starts from
## Docks: along X from a to b at z. Boats lie alongside at the seaward end.
const DOCKS := [{"a": 48.0, "b": 108.0, "z": -34.0}, {"a": 437.0, "b": 372.0, "z": -44.0}]
const DOCK_Y := 0.0
const DOCK_W := 1.6          ## half width
const IRIS := Vector3(446.0, 0.15, -52.0)
const SHOPS := ["Kite & Rope", "Moonshell", "Driftwood Books", "Lantern Bakery", "Firefly Tea", "Salt Pottery", "Paper Moon", "Rosa Flowers"]
const GLOW := [Color(1.0, 0.55, 0.18), Color(1.0, 0.32, 0.30), Color(1.0, 0.78, 0.32), Color(0.35, 0.85, 0.80), Color(1.0, 0.45, 0.62)]

# ---------------------------------------------------------------- heights and places

## Signed distance to the edge of the plateau, negative on the island.
static func edge(x: float, z: float) -> float:
	var q := Vector2(absf(x - MID.x) - 65.0, absf(z - MID.z) - 65.0)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 60.0 + 3.5 * sin(x * 0.031 + 1.0) + 3.0 * sin(z * 0.043)

static func shore_h(x: float, z: float) -> float:
	var d := edge(x, z)
	if d < 34.0: return lerpf(-0.06, -2.2, smoothstep(2.0, 34.0, d)) + (sin(z * 0.11 + x * 0.07) * 0.05 * smoothstep(0.0, 6.0, d) * (1.0 - smoothstep(12.0, 24.0, d)))
	return maxf(-2.2 - (d - 34.0) * 0.11, -16.0)

static func deck_h(x: float) -> float: return TOP * (smoothstep(X0, 130.0, x) - smoothstep(320.0, X1, x))

static func over_bridge(p: Vector3) -> bool: return absf(p.z - BZ) < WIDE and p.x > X0 and p.x < X1
static func on_bridge(p: Vector3) -> bool: return over_bridge(p) and p.y > deck_h(p.x) - 2.0

## Height of the surface under p for things that walk or mark the ground, or -99 when nothing of ours is there.
static func ground_h(p: Vector3) -> float:
	if on_bridge(p): return deck_h(p.x) + (0.15 if absf(p.z - BZ) > City.HALF else 0.0)
	for d in DOCKS:
		if absf(p.z - d.z) < DOCK_W and p.x > minf(d.a, d.b) and p.x < maxf(d.a, d.b): return DOCK_Y
	if p.x < 330.0: return -99.0
	var a := absf(p.x - MID.x)
	var b := absf(p.z - MID.z)
	var r := maxf(a, b)
	if r < RING - City.HALF: return 0.15
	if on_road(p): return 0.0
	if r < RING + 11.0: return 0.15
	return shore_h(p.x, p.z)

static func on_road(p: Vector3) -> bool:
	if absf(p.z - BZ) < City.HALF and p.x > -3.0 and p.x < NODES[0].x: return p.x > X1 or p.y > deck_h(p.x) - 2.0
	return absf(maxf(absf(p.x - MID.x), absf(p.z - MID.z)) - RING) < City.HALF

static func on_dock(p: Vector3) -> bool:
	for d in DOCKS: if absf(p.z - d.z) < DOCK_W and p.x > minf(d.a, d.b) and p.x < maxf(d.a, d.b): return true
	return false

## Loose sand under foot, for footsteps.
static func is_sand(p: Vector3) -> bool:
	if p.x < 9.0 or on_bridge(p) or on_dock(p): return false
	if p.x < 330.0: return absf(p.z - City.PIER_Z) > 4.2
	return maxf(absf(p.x - MID.x), absf(p.z - MID.z)) > RING + 11.0

## Name for the HUD, empty where the city's own names apply.
static func place(p: Vector3) -> String:
	if on_bridge(p): return BRIDGE
	if p.x > 330.0 and edge(p.x, p.z) < 20.0:
		var e := nearest_edge(p)
		return ROADS[e[0]] if e[1].distance_to(Vector3(p.x, 0, p.z)) < 16.0 and e[0] > 0 else ("Lantern Beach" if edge(p.x, p.z) > -3.0 else NAME)
	return BAY if p.x > 80.0 and absf(p.z - City.PIER_Z) > 4.0 and not on_dock(p) else ""

## Corner q of the pavement walk inside the ring road.
static func corner(q: int) -> Vector3: return MID + [Vector3(80.5, 0.15, 80.5), Vector3(-80.5, 0.15, 80.5), Vector3(-80.5, 0.15, -80.5), Vector3(80.5, 0.15, -80.5)][posmod(q, 4)]

static func node(q: int) -> Vector3: return City.node_pos(GATE.x, GATE.y) if q < 0 else NODES[q]

## [edge index, nearest point on that road, fraction along it]
static func nearest_edge(p: Vector3) -> Array:
	var best := []
	var bd := INF
	for q in EDGES.size():
		var a := node(EDGES[q][0])
		var b := node(EDGES[q][1])
		var f := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
		var c := a.lerp(b, f)
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		if d < bd:
			bd = d
			best = [q, c, f]
	return best

## Kerbside spaces on the island ring.
static func slots() -> Array[Transform3D]:
	var o: Array[Transform3D] = []
	for q in 7:
		if absf(-172.0 + q * 24.0 - BZ) < 14.0: continue
		o.append(Transform3D(Basis.IDENTITY, Vector3(470.0 + 5.75, 0.12, -172.0 + q * 24.0)))
		o.append(Transform3D(Basis(Vector3.UP, PI), Vector3(650.0 - 5.75, 0.12, -172.0 + q * 24.0)))
	return o

## Where boats lie: [transform on the water, kind]. Bow away from the shore.
static func berths() -> Array:
	var o := []
	for d in DOCKS:
		var out := signf(d.b - d.a)
		var b := Basis(Vector3.UP, -PI / 2 * out)
		o.append([Transform3D(b, Vector3(d.b - out * 6.0, City.SEA, d.z - DOCK_W - 1.55)), "skimmer"])
		o.append([Transform3D(b, Vector3(d.b - out * 7.0, City.SEA, d.z + DOCK_W + 1.85)), "barnacle"])
		o.append([Transform3D(b, Vector3(d.b - out * 17.0, City.SEA, d.z - DOCK_W - 1.55)), "skimmer"])
	return o

# ---------------------------------------------------------------- bridge

static func bridge(seg: int) -> MeshKit:
	var k := MeshKit.new()
	var U := Vector3.UP
	var cream := Color(0.93, 0.90, 0.84)
	var coral := Color(0.86, 0.30, 0.20).srgb_to_linear()
	var steel := Color(0.30, 0.33, 0.35)
	var from: float = [-3.0, 150.0, 300.0][seg]
	var to: float = [150.0, 300.0, 463.0][seg]
	# driving surface, footways and girder in short straight pieces
	var x := from
	while x < to - 0.01:
		var e := minf(x + 2.0, to)
		var h0 := deck_h(x)
		var h1 := deck_h(e)
		_strip(k, "ribbon", x, e, h0, h1, BZ - 7.0, BZ + 7.0, Vector2(x, -7.0), Vector2(e, 7.0))
		if x >= X0 and e <= X1:
			for s in [-1.0, 1.0]:
				var zi: float = BZ + s * 7.0
				var zo: float = BZ + s * WIDE
				_strip(k, "pavement", x, e, h0 + 0.15, h1 + 0.15, minf(zi, zo), maxf(zi, zo), Vector2(x, 0), Vector2(e, WIDE - 7.0))
				var a := Vector3(x, h0, zi)
				var b := Vector3(e, h1, zi)
				if s > 0.0: k.quad("curb", b, a, a + U * 0.15, b + U * 0.15, Vector2.ZERO, Vector2(e - x, 0.15), Color(0.8, 0.79, 0.76))
				else: k.quad("curb", a, b, b + U * 0.15, a + U * 0.15, Vector2.ZERO, Vector2(e - x, 0.15), Color(0.8, 0.79, 0.76))
				# the outside: solid abutment near the shore, girder above the water
				var land := x < 42.0 or x > 402.0
				var lo0 := -1.6 if land else h0 - 1.05
				var lo1 := -1.6 if land else h1 - 1.05
				var p := [Vector3(x, lo0, zo), Vector3(e, lo1, zo), Vector3(e, h1 + 0.15, zo), Vector3(x, h0 + 0.15, zo)]
				if s > 0.0: k.quad("slab", p[0], p[1], p[2], p[3], Vector2(x, 0), Vector2(e, 1.2), cream * 0.62)
				else: k.quad("slab", p[1], p[0], p[3], p[2], Vector2(x, 0), Vector2(e, 1.2), cream * 0.62)
			if x >= 42.0 and x <= 402.0: k.quad("slab", Vector3(x, h0 - 1.05, BZ - WIDE), Vector3(e, h1 - 1.05, BZ - WIDE), Vector3(e, h1 - 1.05, BZ + WIDE), Vector3(x, h0 - 1.05, BZ + WIDE), Vector2.ZERO, Vector2(2, 17), cream * 0.5)
		x = e
	# rails, with a line of light along the top
	x = maxf(from, X0)
	var end := minf(to, X1)
	while x < end - 0.01:
		var e := minf(x + 6.0, end)
		var a := Vector3(x, deck_h(x) + 0.15, 0)
		var b := Vector3(e, deck_h(e) + 0.15, 0)
		var L := a.distance_to(b)
		var tilt := Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x))
		for s in [-1.0, 1.0]:
			var m := (a + b) / 2 + Vector3(0, 0, BZ + s * (WIDE - 0.12))
			for h in [0.45, 0.80]: k.box("metal_dark", m + U * h, Vector3(L, 0.05, 0.05), steel, true, tilt)
			k.box("paint", m + U * 1.12, Vector3(L, 0.10, 0.14), coral, true, tilt)
			k.box("neon", m + U * 1.05 - Vector3(0, 0, s * 0.07), Vector3(L, 0.03, 0.03), Color(1.0, 0.62, 0.25), true, tilt)
			for q in 3: k.box("metal_dark", a.lerp(b, q / 3.0) + Vector3(0, 0.55, BZ + s * (WIDE - 0.12)), Vector3(0.08, 1.15, 0.08), steel)
			k.solids.append([Transform3D(tilt, m + U * 0.6), Vector3(L + 0.1, 1.5, 0.18)])
		x = e
	for s in [-1.0, 1.0]:            # ends of the abutments
		if seg == 0: k.solids.append([Transform3D(Basis.IDENTITY, Vector3(25.5, -0.75, BZ + s * (WIDE - 0.15))), Vector3(33.0, 1.7, 0.3)])
	# solid ground under the ramps, so nothing slips below them from the beach
	x = X0
	while x < X1:
		if (x < 42.0 or x > 402.0) and x >= from and x < to:
			var h := deck_h(x if x < 200.0 else x + 3.0) - 0.12
			k.solid(Vector3(x + 1.5, (h - 2.0) / 2, BZ), Vector3(3.0, h + 2.0, WIDE * 2 - 0.1))
		x += 3.0
	# lamp posts and strings of paper lanterns between them
	var lit := []
	for q in 15:
		var lx := 24.0 + q * 29.0
		if lx < from or lx >= to: continue
		for s in [-1.0, 1.0]:
			if absf(lx - PYLONS[0]) < 7.0 or absf(lx - PYLONS[1]) < 7.0: continue
			var p := Vector3(lx, deck_h(lx) + 0.15, BZ + s * (WIDE - 0.45))
			k.prop("lamp", p, s * PI / 2)
			k.solid(p + U * 2, Vector3(0.2, 4, 0.2))
			if (q % 2 == 0) == (s > 0.0): k.lamps.append(p + Vector3(0, 6.6, -s * 1.9))
			if lx + 29.0 < X1:
				var p1 := Vector3(lx + 29.0, deck_h(lx + 29.0) + 0.15, p.z)
				for w in 9:
					var f := (w + 1) / 10.0
					var c := p.lerp(p1, f) + U * (5.4 - 1.5 * sin(f * PI))
					_lantern(k, c, 0.36, GLOW[(q + w) % GLOW.size()])
				for w in 10:
					var f0 := w / 10.0
					var f1 := (w + 1) / 10.0
					_rod(k, "metal_dark", p.lerp(p1, f0) + U * (5.6 - 1.5 * sin(f0 * PI)), p.lerp(p1, f1) + U * (5.6 - 1.5 * sin(f1 * PI)), 0.025, Color(0.1, 0.1, 0.1))
	# columns stand on the seabed, except where the boats pass
	for q in 10:
		var cx := 60.0 + q * 40.0
		if cx < from or cx >= to or (cx > PYLONS[0] - 12.0 and cx < PYLONS[1] + 12.0): continue
		var h := deck_h(cx) - 1.0
		for s in [-1.0, 1.0]:
			k.box("slab", Vector3(cx, (h - 16.5) / 2, BZ + s * 5.2), Vector3(1.7, h + 16.5, 1.7), cream * 0.7)
			k.solid(Vector3(cx, (h - 16.5) / 2, BZ + s * 5.2), Vector3(1.8, h + 16.5, 1.8))
		k.box("slab", Vector3(cx, h - 0.3, BZ), Vector3(2.0, 1.0, 14.0), cream * 0.7, true)
	for px in PYLONS: if px >= from and px < to: _pylon(k, px, cream, coral)
	return k

## Two leaning legs that meet in a lantern above the road, with a fan of stays to each side.
static func _pylon(k: MeshKit, px: float, cream: Color, coral: Color) -> void:
	var U := Vector3.UP
	var foot := deck_h(px)
	for s in [-1.0, 1.0]:
		var zf: float = BZ + s * (WIDE + 1.3)
		k.box("slab", Vector3(px, (foot - 17.0) / 2, zf), Vector3(3.4, foot + 17.0, 2.6), cream * 0.7)
		k.solid(Vector3(px, (foot - 17.0) / 2, zf), Vector3(3.4, foot + 17.0, 2.6))
		k.box("slab", Vector3(px, -1.4, zf), Vector3(6.5, 2.4, 5.0), Color(0.55, 0.53, 0.50))
		k.solid(Vector3(px, -1.4, zf), Vector3(6.5, 2.4, 5.0))
		var a := Vector3(px, foot, zf)
		var b := Vector3(px, foot + 40.0, BZ + s * 1.5)
		_rod(k, "paint", a, b, 1.9, coral)
		_rod(k, "neon", a + Vector3(0, 0.5, s * 0.98), b + Vector3(0, 0, s * 0.98), 0.10, Color(1.0, 0.55, 0.22))
		k.solid(Vector3(px, foot + 4.0, zf - s * 0.7), Vector3(2.0, 8.0, 2.2))
		for q in 5:
			for w in [-1.0, 1.0]:
				var ax: float = px + w * (10.0 + q * 8.0)
				_rod(k, "chrome", a.lerp(b, 0.62 + q * 0.09), Vector3(ax, deck_h(ax) + 0.3, BZ + s * WIDE), 0.13, Color(0.92, 0.90, 0.86))
	k.box("paint", Vector3(px, foot + 15.0, BZ), Vector3(1.4, 1.2, 13.4), coral, true)
	k.box("paint", Vector3(px, foot - 1.6, BZ), Vector3(2.4, 1.2, 20.0), coral, true)
	var t := Vector3(px, foot + 40.0, BZ)
	k.box("paint", t + U * 0.3, Vector3(3.0, 0.8, 5.0), coral, true)
	_lantern(k, t + U * 3.4, 4.2, GLOW[0])
	k.box("neon", t + U * 7.0, Vector3(0.5, 0.5, 0.5), Color(1.0, 0.12, 0.08))
	k.lamps.append(Vector3(px, foot + 9.0, BZ))

static func _strip(k: MeshKit, m: String, x0: float, x1: float, h0: float, h1: float, z0: float, z1: float, u0: Vector2, u1: Vector2) -> void:
	var a := Vector3(x0, h0, z1)
	var b := Vector3(x1, h1, z1)
	var c := Vector3(x1, h1, z0)
	var d := Vector3(x0, h0, z0)
	k.quad(m, a, b, c, d, u0, u1)
	k.face(a, b, c, d)

static func _rod(k: MeshKit, m: String, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var d := b - a
	k.box(m, (a + b) / 2, Vector3(w, w, d.length()), col, true, Basis.looking_at(d.normalized(), Vector3.RIGHT if absf(d.normalized().y) > 0.98 else Vector3.UP))

## Paper lantern: glowing panels between dark caps.
static func _lantern(k: MeshKit, c: Vector3, s: float, col: Color) -> void:
	k.box("neon", c, Vector3(s, s * 1.15, s), col * 0.75, true)
	k.box("neon", c, Vector3(s * 1.22, s * 0.62, s * 1.22), col * 0.75, true)
	for h in [-0.62, 0.62]: k.box("metal_dark", c + Vector3.UP * h * s, Vector3(s * 0.8, s * 0.12, s * 0.8), Color(0.12, 0.08, 0.06), true)

# ---------------------------------------------------------------- docks

static func dock(q: int) -> MeshKit:
	var k := MeshKit.new()
	var d: Dictionary = DOCKS[q]
	var out := signf(d.b - d.a)
	var L := absf(d.b - d.a)
	var c := Vector3((d.a + d.b) / 2, DOCK_Y, d.z)
	k.box("deck", c - Vector3.UP * 0.11, Vector3(L, 0.22, DOCK_W * 2), Color.WHITE, true)
	k.solid(c - Vector3.UP * 0.2, Vector3(L, 0.4, DOCK_W * 2))
	for w in int(L / 6.0) + 1:
		var x: float = d.a + out * minf(w * 6.0, L - 0.3)
		for s in [-1.0, 1.0]:
			var tall := w % 2 == 0
			k.box("wood", Vector3(x, -3.0 + (0.45 if tall else 0.0), d.z + s * (DOCK_W + 0.08)), Vector3(0.28, 6.0 + (0.9 if tall else 0.0), 0.28), Color(0.50, 0.40, 0.31))
			k.solid(Vector3(x, -2.0, d.z + s * (DOCK_W + 0.08)), Vector3(0.28, 4.6, 0.28))
			if tall: k.box("paint", Vector3(x, DOCK_Y + 0.92, d.z + s * (DOCK_W + 0.08)), Vector3(0.32, 0.10, 0.32), Color(0.93, 0.92, 0.88))
		if w % 3 == 1:
			k.prop("lamp_small", Vector3(x + 1.5, DOCK_Y, d.z + DOCK_W - 0.25), PI / 2)
			k.lamps.append(Vector3(x + 1.5, DOCK_Y + 3.4, d.z + DOCK_W - 0.6))
	for s in [-1.0, 1.0]:            # ladders out of the water
		for w in [-0.25, 0.25]: k.box("chrome", Vector3(d.b + out * 0.10, -0.55, d.z + s * 0.9 + w), Vector3(0.06, 2.0, 0.06), Color(0.9, 0.9, 0.88))
		for h in 5: k.box("chrome", Vector3(d.b + out * 0.10, -1.4 + h * 0.32, d.z + s * 0.9), Vector3(0.05, 0.05, 0.5), Color(0.9, 0.9, 0.88))
	k.prop("lifebuoy", Vector3(d.a + out * 14.0, DOCK_Y + 0.45, d.z - DOCK_W - 0.02), 0.0)
	# a painted arch with a lantern marks the way in
	var g := Vector3(d.a + out * 1.0, DOCK_Y, d.z)
	for s in [-1.0, 1.0]:
		k.box("wood", g + Vector3(0, 1.5, s * (DOCK_W + 0.05)), Vector3(0.20, 3.2, 0.20), Color(0.93, 0.90, 0.84))
		k.solid(g + Vector3(0, 1.5, s * (DOCK_W + 0.05)), Vector3(0.2, 3.2, 0.2))
	k.box("wood", g + Vector3(0, 3.05, 0), Vector3(0.22, 0.42, DOCK_W * 2 + 0.7), Color(0.18, 0.46, 0.48), true)
	k.sign_at("Boats", g + Vector3(-out * 0.14, 3.05, 0), -PI / 2 * out, 0.42, Color(1.0, 0.86, 0.55), true)
	_lantern(k, g + Vector3(0, 2.55, 0), 0.34, GLOW[2])
	return k

# ---------------------------------------------------------------- island

static func island(part: int) -> MeshKit:
	var k := MeshKit.new()
	var R := RandomNumberGenerator.new()
	R.seed = 8080 + part
	match part:
		0: _streets(k, R)
		1: _village(k, R)
		2: _seaside(k, R)
		3: _coast(k, R)
	return k

static func _streets(k: MeshKit, R: RandomNumberGenerator) -> void:
	for q in range(1, EDGES.size()):
		var a: Vector3 = node(EDGES[q][0])
		var b: Vector3 = node(EDGES[q][1])
		var d := (b - a).normalized()
		var L := a.distance_to(b)
		var s := d.cross(Vector3.UP) * 7.0       # right hand side
		var n := int(ceilf((L - 14.0) / 20.0))
		for w in n:
			var f0 := 7.0 + (L - 14.0) * w / n
			var f1 := 7.0 + (L - 14.0) * (w + 1) / n
			k.quad("ribbon", a + d * f0 + s, a + d * f1 + s, a + d * f1 - s, a + d * f0 - s, Vector2(f0 + 14.0, -7.0), Vector2(f1 + 14.0, 7.0))
	for c in NODES:
		k.quad("ribbon", c + Vector3(-7, 0, 7), c + Vector3(7, 0, 7), c + Vector3(7, 0, -7), c + Vector3(-7, 0, -7), Vector2(c.x - 7, 40.0), Vector2(c.x + 7, 54.0))
	k.solid(Vector3(565, -1.0, -100), Vector3(210.0, 2.0, 202.0))       # one slab under the roads
	k.solid(Vector3(451.0, -1.0, BZ), Vector3(24.0, 2.0, 16.0))
	# the block inside the ring and the pavement around it
	City._slab(k, 477, -183, 643, -17, 5.0)
	k.solid(Vector3(560, -0.35, -100), Vector3(166, 1.0, 166))
	var kerb := Color(0.82, 0.81, 0.78)
	for r in [[Vector3(459.0, 0, -50.5), Vector3(8, 0, 85)], [Vector3(459.0, 0, -149.5), Vector3(8, 0, 85)], [Vector3(659, 0, -100), Vector3(4, 0, 202)], [Vector3(560, 0, -1), Vector3(202, 0, 4)], [Vector3(560, 0, -199), Vector3(202, 0, 4)]]:
		var c: Vector3 = r[0]
		var z: Vector3 = r[1]
		k.box("curb", c + Vector3.UP * 0.02, Vector3(z.x, 0.26, z.z), kerb)
		City.ground(k, "pavement", c + Vector3.UP * 0.155, z.x - 0.3, z.z - 0.3)
		k.solid(c - Vector3.UP * 0.35, Vector3(z.x, 1.0, z.z))
	for q in 20:                    # lamps and palms along the ring
		var f := -78.0 + (q % 5) * 39.0
		var side := q / 5
		var p: Vector3 = [Vector3(-99.0, 0.15, f), Vector3(98.5, 0.15, f), Vector3(f, 0.15, 98.5), Vector3(f, 0.15, -98.5)][side] + MID
		if side == 0 and absf(p.z - BZ) < 14.0: continue
		var yaw: float = [0.0, PI, PI / 2, -PI / 2][side]
		k.prop("lamp", p, yaw)
		k.lamps.append(p + Vector3(cos(yaw), 0, -sin(yaw)) * 1.9 + Vector3.UP * 6.6)
		k.solid(p + Vector3.UP * 2, Vector3(0.22, 4, 0.22))
		var t := p + (Vector3(0, 0, 17) if side < 2 else Vector3(17, 0, 0))
		if absf(t.z - BZ) < 12.0 and side == 0: continue
		k.prop(["palm_a", "palm_b", "palm_c"][q % 3], t, R.randf() * TAU, R.randf_range(0.9, 1.15))
		k.solid(t + Vector3.UP * 2, Vector3(0.36, 4, 0.36))
	# welcome sign where the bridge lands
	var g := Vector3(455.0, 0.15, BZ + 12.5)
	k.box("stucco", g + Vector3.UP * 1.5, Vector3(0.5, 2.4, 7.4), Color(0.16, 0.42, 0.45))
	k.solid(g + Vector3.UP * 1.5, Vector3(0.5, 3.0, 7.4))
	k.sign_at(NAME, g + Vector3(-0.32, 1.55, 0), -PI / 2, 1.15, Color(1.0, 0.80, 0.42), true)
	for s in [-1.0, 1.0]: _lantern(k, g + Vector3(0, 3.35, s * 3.2), 0.7, GLOW[0])

static func _village(k: MeshKit, R: RandomNumberGenerator) -> void:
	# shops look at the bridge, the park with the great lantern lies behind them
	for q in 8:
		var z := BZ + (q - 3.5 + (0.569 if q > 3 else -0.569)) * 17.3          # the end walls stay clear of the pavement
		City._shop(k, R, Vector3(488.0, 0.15, z), 14.0, 17.0, 1 + (q * 5) % 3, 1, SHOPS[q], "bakery" if q == 3 else "")
	City._park(k, R, MID + Vector3.UP * 0.15)
	City.ground(k, "pavement", Vector3(509.0, 0.185, BZ), 28, 5)
	var c := MID + Vector3.UP * 0.6
	for s in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]: k.box("paint", c + s * 1.9 + Vector3.UP * 7.0, Vector3(0.34, 14.0, 0.34), Color(0.40, 0.07, 0.05))
	for q in 3:
		var s := 3.5 - q * 0.5
		k.box("neon", c + Vector3.UP * (3.2 + q * 4.2), Vector3(s, 3.4, s), GLOW[[0, 2, 1][q]] * 0.62, true)
		k.box("paint", c + Vector3.UP * (5.15 + q * 4.2), Vector3(5.6 - q * 0.5, 0.35, 5.6 - q * 0.5), Color(0.40, 0.07, 0.05), true)
	_lantern(k, c + Vector3.UP * 15.6, 1.5, GLOW[2])
	k.solid(c + Vector3.UP * 7.5, Vector3(4.2, 15, 4.2))
	k.lamps.append(c + Vector3(4.5, 4.0, 0))
	k.lamps.append(c + Vector3(-4.5, 4.0, 0))
	for q in 2: City._villa(k, R, Vector3(542.0 + q * 38.0, 0.17, -30.0), 0)
	for q in 2: City._villa(k, R, Vector3(542.0 + q * 38.0, 0.17, -170.0), 1)
	for z in [-34.0, -166.0]:
		City.ground(k, "grass", Vector3(562.0, 0.165, z), 82, 32)
		for q in 9: k.prop(["shrub_03", "shrub_04", "fern_02"][q % 3], Vector3(524.0 + q * 9.5, 0.16, z + signf(z + 100.0) * -13.0), R.randf() * TAU, R.randf_range(0.9, 1.5))

static func _seaside(k: MeshKit, R: RandomNumberGenerator) -> void:
	City.hotel(k, R, Vector3(627.0, 0.15, -146.0), 18, 46, 6, 0, "Lantern House")
	City.hotel(k, R, Vector3(627.0, 0.15, -54.0), 18, 46, 4, 0, "The Driftwood")
	City.ground(k, "tiles", Vector3(626.0, 0.18, BZ), 26, 34)
	City.ground(k, "pool", Vector3(624.0, 0.20, BZ), 10, 22)
	for q in 6:
		City._lounger(k, Vector3(632.5, 0.18, BZ - 11.0 + q * 4.4), PI / 2, City.PASTEL[q])
		if q % 2 == 0: City.umbrella(k, Vector3(634.2, 0.18, BZ - 9.0 + q * 4.4), GLOW[q % 5])
	# Firefly Bar, open to the beach
	var b := Vector3(671.0, 0.0, BZ)
	k.box("deck", b + Vector3(2, 0.06, 0), Vector3(17, 0.24, 20), Color.WHITE)
	k.solid(b + Vector3(2, -0.1, 0), Vector3(17, 0.56, 20))
	k.box("wood", b + Vector3(-1, 0.72, 0), Vector3(1.0, 1.1, 11), Color(0.62, 0.42, 0.28))
	k.solid(b + Vector3(-1, 0.72, 0), Vector3(1.0, 1.1, 11))
	k.box("wood", b + Vector3(-1, 1.30, 0), Vector3(1.3, 0.08, 11.4), Color(0.95, 0.82, 0.62), true)
	for x in [-5.0, 9.0]:
		for z in [-9.0, 0.0, 9.0]:
			k.box("wood", b + Vector3(x, 1.8, z), Vector3(0.2, 3.4, 0.2), Color(0.85, 0.72, 0.55))
			k.solid(b + Vector3(x, 1.8, z), Vector3(0.2, 3.4, 0.2))
	for q in 9: k.box("wood", b + Vector3(2, 3.5, -9.2 + q * 2.3), Vector3(15.4, 0.14, 0.14), Color(0.85, 0.72, 0.55), true)
	for s in [-1.0, 1.0]: k.box("wood", b + Vector3(2, 3.35, s * 9.2), Vector3(15.4, 0.22, 0.16), Color(0.85, 0.72, 0.55), true)
	for s in [-1.0, 1.0]: k.box("wood", b + Vector3(-1.0 + s * 2.05, 4.05, 0), Vector3(4.4, 0.10, 19.4), Color(0.86, 0.66, 0.42), true, Basis(Vector3.BACK, -s * 0.24))
	for q in 15: _lantern(k, b + Vector3(-3.5 + (q % 3) * 5.0, 3.0, -7.6 + (q / 3) * 3.8), 0.36, GLOW[q % 5])
	k.sign_at("Firefly Bar", b + Vector3(-5.25, 3.62, 0), -PI / 2, 1.0, Color(1.0, 0.70, 0.30), true)
	for q in 4:
		var p := b + Vector3(5.0, 0.18, -7.0 + q * 4.6)
		k.prop("outdoor_table_chair_set_01", p, q * 0.9)
		k.solid(p + Vector3.UP * 0.4, Vector3(0.7, 0.8, 0.7))
	for z in [-5.0, 5.0]: k.lamps.append(b + Vector3(2.0, 2.9, z))

static func _coast(k: MeshKit, R: RandomNumberGenerator) -> void:
	# palms, umbrellas and loungers on the sand all the way round
	for q in 90:
		var a := q * TAU / 90.0 + R.randf_range(-0.03, 0.03)
		var dir := Vector3(cos(a), 0, sin(a))
		var r := 100.0
		while edge(MID.x + dir.x * r, MID.z + dir.z * r) < 0.0: r += 1.0
		var out := R.randf_range(-9.0, -2.0) if q % 3 else R.randf_range(4.0, 9.0)
		var p := MID + dir * (r + out)
		if maxf(absf(p.x - MID.x), absf(p.z - MID.z)) < RING + 13.0: continue
		if absf(p.z - BZ) < 14.0 or (p.x < 470.0 and p.z > -76.0 and p.z < -31.0): continue      # keep the dock and the workshop free
		p.y = shore_h(p.x, p.z)
		if q % 3:
			k.prop(["palm_a", "palm_c", "palm_b", "palm_c"][R.randi() % 4], p, R.randf() * TAU, R.randf_range(0.8, 1.15))
			k.solid(p + Vector3.UP * 2, Vector3(0.36, 4, 0.36))
			if q % 2: k.prop(["shrub_03", "shrub_04"][R.randi() % 2], p + Vector3(R.randf_range(-3, 3), 0, R.randf_range(-3, 3)), R.randf() * TAU, 1.3)
		else:
			var col: Color = GLOW[R.randi() % GLOW.size()] * 0.85
			col.a = 1.0
			City.umbrella(k, p, col, 1.45, 2.3)
			City._lounger(k, p + Vector3(-dir.z, 0, dir.x) * 1.1, atan2(-dir.x, -dir.z), col)
	# Iris' workshop beside the dock
	var c := Vector3(443.0, 0.0, -60.0)
	k.box("slab", c + Vector3.UP * 0.02, Vector3(13, 0.26, 20), Color(0.85, 0.83, 0.78))
	k.solid(c - Vector3.UP * 0.35, Vector3(13, 1.0, 20))
	var w := c + Vector3(0.5, 0.15, -5.5)
	var F := City._faces(w, 9, 8)
	for f in 4:
		if f == 2: City.storefront(k, F[f][0], F[f][1], F[f][2], 3.6, Color(0.95, 0.90, 0.80), 0.7, "Iris Lanterns", Color(0.95, 0.45, 0.25))
		else: k.wall("wood", F[f][0], F[f][1], Vector3.UP, F[f][2], 3.6, Color(0.93, 0.72, 0.50))
	k.box("wood", w + Vector3.UP * 3.7, Vector3(10.2, 0.3, 9.2), Color(0.30, 0.55, 0.56), true)
	k.solid(w + Vector3.UP * 1.9, Vector3(9, 3.8, 8))
	for q in 6: _lantern(k, w + Vector3(-4.0 + q * 1.6, 2.9, 5.2), 0.5, GLOW[q % 5])
	_rod(k, "metal_dark", w + Vector3(-4.9, 3.3, 5.2), w + Vector3(4.9, 3.3, 5.2), 0.05, Color(0.1, 0.1, 0.1))
	for q in 3: k.prop("cardboard_box_01", w + Vector3(-3.6 + q * 0.8, 0, 4.6), q * 1.1, 1.3)
	k.lamps.append(w + Vector3(0, 3.0, 6.0))

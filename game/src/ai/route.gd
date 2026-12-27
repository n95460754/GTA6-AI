class_name Route
extends RefCounted
## Finds the way for traffic cars that have somewhere to be: cabs and cars in missions.
## Works on directed road pieces, because a car cannot turn round in the middle of a street.

## The road piece next to a place: [from node, to node, metres along the lane, distance to the road].
## The first entry has the place on the right-hand side, the second is the opposite lane.
static func pieces(p: Vector3) -> Array:
	var best := []
	var bd := INF
	for i in 6:
		for j in (City.NJ if i < 5 else Key.NODES.size()):
			var n := Vector2i(i, j)
			var a := City.node_pos(i, j)
			for m in City.links(n):
				var b := City.node_pos(m.x, m.y)
				var L := a.distance_to(b)
				var dir := (b - a) / L
				var rel := Vector3(p.x, 0, p.z) - Vector3(a.x, 0, a.z)
				var along := clampf(rel.dot(dir), 0.0, L)
				var lat := rel.dot(dir.cross(Vector3.UP))
				var d := (rel - dir * along).length()
				if d < bd - 0.01:
					bd = d
					best = []
				if d < bd + 0.01 and best.size() < 2:
					var e := [n, m, clampf(along - 11.0, 9.0, L - 24.0 - 12.0), d]
					if lat >= 0.0: best.push_front(e)
					else: best.append(e)
	return best

## Junctions to pass after the current piece, or null when the goal lies ahead on it already.
## Returns {"via": Array[Vector2i], "goal": piece, "length": metres}.
static func plan(a: Vector2i, b: Vector2i, s: float, goals: Array) -> Dictionary:
	var out := {}
	for g in goals:
		if g[0] == a and g[1] == b and g[2] > s + 14.0: return {"via": [], "goal": g, "length": g[2] - s}
	var start := [a, b]
	var cost := {start: _len(a, b) - s}
	var prev := {}
	var open := [start]
	while not open.is_empty():
		var k := 0
		for q in open.size(): if cost[open[q]] < cost[open[k]]: k = q
		var at: Array = open.pop_at(k)
		for n in City.links(at[1]):
			if n == at[0]: continue
			var to := [at[1], n]
			for g in goals:
				if g[0] == to[0] and g[1] == to[1]:
					var total: float = cost[at] + g[2]
					if out.is_empty() or total < out.length:
						var via: Array[Vector2i] = [n]
						var x := at
						while prev.has(x):
							via.push_front(x[1])
							x = prev[x]
						out = {"via": via, "goal": g, "length": total}
			var c: float = cost[at] + _len(to[0], to[1])
			if c < float(cost.get(to, INF)):
				cost[to] = c
				prev[to] = at
				if not to in open: open.append(to)
	return out

static func _len(a: Vector2i, b: Vector2i) -> float: return City.node_pos(a.x, a.y).distance_to(City.node_pos(b.x, b.y))

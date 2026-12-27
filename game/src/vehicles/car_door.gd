class_name CarDoor
extends Node3D
## A front door that really opens. The panel is cut out of the body mesh along the door gaps of the model,
## swings on its hinge and is put back when it shuts, so a car at rest costs nothing extra.
## kind -> [front gap, rear gap] along the car, in metres behind the middle (from make_vehicles.py)
const GAPS := {"vireo": [-0.62, 0.62], "solano": [-0.78, 0.26], "mesa": [-0.86, 0.14], "porter": [-1.62, -0.48], "coastliner": [-4.75, -3.6]}
const OPEN := 1.05            ## radians
static var _cut := {}         ## kind + side -> [per surface [rest indices, door indices], hinge]
var body: MeshInstance3D
var whole: Mesh
var _tw: Tween

static func drop_cache() -> void: _cut.clear()

## side: -1 the driver, 1 the passenger. Works on the model, which is turned by 180 degrees: +x is the left of the car.
static func cut(kind: String, mesh: Mesh, side: int) -> Array:
	var key := kind + str(side)
	if _cut.has(key): return _cut[key]
	var s := float(-side)
	var lo: float = -GAPS[kind][1]
	var hi: float = -GAPS[kind][0]
	var half := 0.0
	var top := 0.0
	var low := INF
	var data: Array = []
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var m: String = mesh.surface_get_material(i).resource_name
		data.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX], m])
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			if p.z < lo or p.z > hi: continue
			half = maxf(half, absf(p.x))
			low = minf(low, p.y)
			if m == "glass" and absf(p.x) > half * 0.62: top = maxf(top, p.y)
	var out: Array = []
	for d in data:
		var vs: PackedVector3Array = d[0]
		var ns: PackedVector3Array = d[1]
		var ix: PackedInt32Array = d[2]
		var rest := PackedInt32Array()
		var door := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var c := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0
			var n := ns[ix[t]] * s
			var mine: bool = c.z > lo and c.z < hi and c.x * s > half * 0.55 and c.y > low + 0.13 and c.y < top + 0.01 and n.x > 0.25
			for q in 3: (door if mine else rest).append(ix[t + q])
		out.append([rest, door])
	_cut[key] = [out, Vector3(s * half * 0.97, 0, hi)]
	return _cut[key]

static func swing(body_: MeshInstance3D, kind: String, side: int, hold := 0.55) -> CarDoor:
	if not GAPS.has(kind) or not is_instance_valid(body_): return null
	var t0 := Time.get_ticks_usec()
	shut(body_)
	var c := cut(kind, body_.mesh, side)
	var d := CarDoor.new()
	d.body = body_
	d.whole = body_.mesh
	var rest := ArrayMesh.new()
	var leaf := ArrayMesh.new()
	var over: Array = []
	var leaf_over: Array = []
	var inner := StandardMaterial3D.new()
	inner.albedo_color = Color(0.05, 0.045, 0.04)
	inner.roughness = 0.85
	for i in d.whole.get_surface_count():
		var a := d.whole.surface_get_arrays(i)
		var m := d.whole.surface_get_material(i)
		if not c[0][i][0].is_empty():
			a[Mesh.ARRAY_INDEX] = c[0][i][0]
			rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			rest.surface_set_material(rest.get_surface_count() - 1, m)
			over.append(body_.get_surface_override_material(i))
		if c[0][i][1].is_empty(): continue
		a = _only(a, c[0][i][1])
		leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		leaf.surface_set_material(leaf.get_surface_count() - 1, m)
		leaf_over.append(body_.get_surface_override_material(i))
		if m.resource_name == "glass": continue
		var back: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()       # inside of the panel
		back.reverse()
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for q in vs.size():
			vs[q] -= ns[q] * 0.035
			ns[q] = -ns[q]
		a[Mesh.ARRAY_VERTEX] = vs
		a[Mesh.ARRAY_NORMAL] = ns
		a[Mesh.ARRAY_INDEX] = back
		leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		leaf.surface_set_material(leaf.get_surface_count() - 1, inner)
		leaf_over.append(null)
	d.set_meta("over", range(d.whole.get_surface_count()).map(func(i: int) -> Material: return body_.get_surface_override_material(i)))
	body_.mesh = rest
	for i in over.size(): body_.set_surface_override_material(i, over[i])
	var mi := MeshInstance3D.new()
	mi.mesh = leaf
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i in leaf_over.size(): mi.set_surface_override_material(i, leaf_over[i])
	mi.position = -c[1]
	d.position = c[1]
	d.add_child(mi)
	body_.add_child(d)
	body_.set_meta("door", d)
	d.set_meta("usec", Time.get_ticks_usec() - t0)
	d._tw = d.create_tween().set_trans(Tween.TRANS_SINE)
	d._tw.tween_property(d, "rotation:y", OPEN * side, 0.32).set_ease(Tween.EASE_OUT)
	d._tw.tween_interval(hold)
	d._tw.tween_property(d, "rotation:y", 0.0, 0.28).set_ease(Tween.EASE_IN)
	d._tw.tween_callback(func() -> void:
		Audio.at("door", d.global_position, -5.0, 0.92)
		shut(body_))
	return d

## The same surface with nothing but the vertices of the given triangles.
static func _only(a: Array, ix: PackedInt32Array) -> Array:
	var map := {}
	var pick := PackedInt32Array()
	var to := PackedInt32Array()
	for i in ix:
		if not map.has(i):
			map[i] = pick.size()
			pick.append(i)
		to.append(map[i])
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
		if a[k] == null or a[k].is_empty(): continue
		var w: int = a[k].size() / n
		var v: Variant = a[k].duplicate()
		v.resize(pick.size() * w)
		for q in pick.size(): for e in w: v[q * w + e] = a[k][pick[q] * w + e]
		o[k] = v
	o[Mesh.ARRAY_INDEX] = to
	return o

## Puts the panel back at once.
static func shut(body_: MeshInstance3D) -> void:
	if not is_instance_valid(body_) or not body_.has_meta("door"): return
	var d: Variant = body_.get_meta("door")
	body_.remove_meta("door")
	if not is_instance_valid(d): return
	body_.mesh = d.whole
	var over: Array = d.get_meta("over")
	for i in over.size(): body_.set_surface_override_material(i, over[i])
	if d._tw: d._tw.kill()
	d.queue_free()

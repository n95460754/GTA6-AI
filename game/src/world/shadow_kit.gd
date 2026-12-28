class_name ShadowKit
extends RefCounted
## Cheaper shadows with the same outline. A model with ten materials is drawn ten times into every shadow map although
## a shadow has no colour. Here its solid surfaces are joined to one, which is seen only by the shadow maps.
## Surfaces with holes (hair, leaves) keep their material, transparent ones cast nothing, as before.
## The joined mesh is a second copy in memory and people's copies are bent by their skeletons too, so it is kept small:
## points in the same place are one point, and only a few versions for greater distances are kept.
const STEPS := [0.0, 0.02, 0.05, 0.12, 0.3, 0.8, 2.0]     ## metres by which a version may differ from the full model
const CLOSE := 0.006                      ## a shadow map does not show less than this
static var _solid: StandardMaterial3D
static var _one: StandardMaterial3D
static var _made := {}
static var wanted := true          ## false: the preset draws no shadows, so nothing needs to be bent or sorted for them

static func drop_cache() -> void:
	_made.clear()
	_solid = null
	_one = null

static func solid() -> StandardMaterial3D:
	if _solid == null:
		_solid = StandardMaterial3D.new()
		_solid.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _solid

static func solid_one_sided() -> StandardMaterial3D:
	if _one == null: _one = StandardMaterial3D.new()
	return _one

## Surfaces with the same answer are joined: "solid", a kind of leaf, or "" for no shadow at all.
static func _group(m: Material, i: int) -> String:
	var n := m.resource_name if m else ""
	for w in ["eyes", "hair_brow", "hair_lash"]: if n.begins_with(w): return ""
	if m is BaseMaterial3D:
		if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: return "solid"
		return "" if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA else "own%d" % i
	if m is ShaderMaterial:
		var file: String = m.shader.resource_path.get_file()
		if file == "neon.gdshader": return ""
		if file == "surface.gdshader": return "solid"
		if file == "foliage.gdshader" and not m.get_shader_parameter("textured"): return "leaf"
	return "own%d" % i if m else "solid"

## Joined shadow mesh of a list of [mesh, transform]. The simpler versions for greater distances are joined too.
static func merged(key: String, parts: Array) -> ArrayMesh:
	if key != "" and _made.has(key): return _made[key]
	var out := ArrayMesh.new()
	var groups := {}            ## name -> [arrays, levels per surface, material]
	for p in parts:
		var mesh: Mesh = p[0]
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			var g := _group(m, i)
			if g == "": continue
			var a := mesh.surface_get_arrays(i)
			var n: int = a[Mesh.ARRAY_VERTEX].size()
			var lods := _levels(mesh, i, a, n)
			a[Mesh.ARRAY_VERTEX] = p[1] * a[Mesh.ARRAY_VERTEX]
			a[Mesh.ARRAY_INDEX] = null
			if g == "solid":
				for q in Mesh.ARRAY_MAX: if not q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: a[q] = null
			if not groups.has(g):
				groups[g] = [a, [lods], solid() if g == "solid" else m]
				continue
			var all: Array = groups[g][0]
			var at: int = all[Mesh.ARRAY_VERTEX].size()
			for q in Mesh.ARRAY_MAX: if all[q] != null and a[q] != null: all[q].append_array(a[q])
			for l in lods:
				for q in l[1].size(): l[1][q] += at
			groups[g][1].append(lods)
	for g in groups:
		var arr: Array = groups[g][0]
		var levels := []           ## [distance error, indices]
		for e in STEPS:
			var ix := PackedInt32Array()
			for s in groups[g][1]:
				var best: PackedInt32Array = s[0][1]
				for l in s: if l[0] <= maxf(e, CLOSE): best = l[1]
				ix.append_array(best)
			if levels.is_empty() or ix.size() < levels[-1][1].size() * 0.8: levels.append([e, ix])
		_shrink(arr, levels, g == "solid")
		arr[Mesh.ARRAY_INDEX] = levels[0][1]
		var more := {}
		for l in levels.slice(1): more[l[0]] = l[1]
		var n: int = arr[Mesh.ARRAY_VERTEX].size()
		var eight: bool = arr[Mesh.ARRAY_BONES] != null and arr[Mesh.ARRAY_BONES].size() == n * 8
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], more, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
		out.surface_set_material(out.get_surface_count() - 1, groups[g][2])
	if key != "": _made[key] = out
	return out

## Leaves out the points no version uses. With weld, points in the same place that follow the same bone become one.
static func _shrink(arr: Array, levels: Array, weld: bool) -> void:
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var total := V.size()
	var B: Variant = arr[Mesh.ARRAY_BONES]
	var per: int = 0 if B == null else B.size() / total
	var to := PackedInt32Array()
	to.resize(total)
	to.fill(-1)
	var keep := PackedInt32Array()
	var known := {}
	for l in levels:
		var ix: PackedInt32Array = l[1]
		for q in ix.size():
			var v := ix[q]
			if to[v] < 0:
				if weld:
					var k: Variant = V[v] if per == 0 else Vector4(V[v].x, V[v].y, V[v].z, B[v * per])
					to[v] = known.get(k, -1)
					if to[v] < 0: known[k] = keep.size()
				if to[v] < 0:
					to[v] = keep.size()
					keep.append(v)
			ix[q] = to[v]
		l[1] = ix
	for q in Mesh.ARRAY_MAX:
		if arr[q] == null or q == Mesh.ARRAY_INDEX: continue
		var each: int = arr[q].size() / total
		var less: Variant = arr[q].duplicate()
		less.resize(keep.size() * each)
		for i in keep.size(): for e in each: less[i * each + e] = arr[q][keep[i] * each + e]
		arr[q] = less

static func _levels(mesh: Mesh, i: int, a: Array, n: int) -> Array:
	var ix := PackedInt32Array(range(n)) if a[Mesh.ARRAY_INDEX] == null else PackedInt32Array(a[Mesh.ARRAY_INDEX])
	var out := [[0.0, ix]]
	for l in RenderingServer.mesh_get_surface(mesh.get_rid(), i).get("lods", []):
		var raw: PackedByteArray = l.index_data
		var to := PackedInt32Array()
		if n <= 65536:
			to.resize(raw.size() / 2)
			for q in to.size(): to[q] = raw.decode_u16(q * 2)
		else: to = raw.to_int32_array()
		out.append([float(l.edge_length), to])
	return out

## Follows the shadow setting: hides what only shadow maps would see, and spares lamps that would have nothing to draw.
static func want(on: bool, tree: SceneTree) -> void:
	wanted = on
	for n in tree.get_nodes_in_group("shadow_only"):
		if n is Light3D: n.shadow_enabled = on
		else: n.visible = on

## The instance that carries the shadow.
static func caster(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Shadow"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visible = wanted
	mi.add_to_group("shadow_only")
	return mi

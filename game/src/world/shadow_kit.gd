class_name ShadowKit
extends RefCounted
## Cheaper shadows with the same outline. A model with ten materials is drawn ten times into every shadow map although
## a shadow has no colour. Here its solid surfaces are joined to one, which is seen only by the shadow maps.
## Surfaces with holes (hair, leaves) keep their material, transparent ones cast nothing, as before.
static var _solid: StandardMaterial3D
static var _one: StandardMaterial3D
static var _made := {}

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
		var edges := {}
		for s in groups[g][1]: for l in s: edges[l[0]] = true
		var steps := edges.keys()
		steps.sort()
		var more := {}
		for e in steps:
			var ix := PackedInt32Array()
			for s in groups[g][1]:
				var best: PackedInt32Array = s[0][1]
				for l in s: if l[0] <= e: best = l[1]
				ix.append_array(best)
			if e == 0.0: arr[Mesh.ARRAY_INDEX] = ix
			else: more[e] = ix
		var n: int = arr[Mesh.ARRAY_VERTEX].size()
		var eight: bool = arr[Mesh.ARRAY_BONES] != null and arr[Mesh.ARRAY_BONES].size() == n * 8
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], more, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
		out.surface_set_material(out.get_surface_count() - 1, groups[g][2])
	if key != "": _made[key] = out
	return out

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

## The instance that carries the shadow.
static func caster(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Shadow"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return mi

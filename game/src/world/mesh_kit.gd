class_name MeshKit
extends RefCounted
## Accumulates quads per material and turns them into one ArrayMesh. Safe to fill from worker threads.
var s := {}
var props: Array = []      ## [name, Transform3D]
var signs: Array = []      ## [text, Transform3D, height, Color, script_font]
var solids: Array = []     ## [Transform3D, size]
var lamps: Array = []      ## Vector3 light positions
var doors: Array = []      ## [Vector3 in front of the door, Vector3 facing out]
var rooms: Array = []      ## walk-in rooms, see Interiors
var faces := PackedVector3Array()   ## triangles of sloped surfaces that need exact collision
var xf := Transform3D.IDENTITY

func _surf(m: String) -> Array:
	if not s.has(m): s[m] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	return s[m]

## a,b,c,d = bottom-left, bottom-right, top-right, top-left seen from outside
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0: Vector2, u1: Vector2, col := Color.WHITE) -> void:
	a = xf * a; b = xf * b; c = xf * c; d = xf * d
	var t := (b - a).normalized()
	var n := t.cross((d - a).normalized()).normalized()
	var k := _surf(m)
	var i: int = k[0].size()
	k[0].append_array([a, b, c, d])
	k[1].append_array([n, n, n, n])
	for j in 4: k[2].append_array([t.x, t.y, t.z, 1.0])
	k[3].append_array([u0, Vector2(u1.x, u0.y), u1, Vector2(u0.x, u1.y)])
	k[4].append_array([col, col, col, col])
	k[5].append_array([i, i + 3, i + 2, i, i + 2, i + 1])

## quad with UVs in metres
func wall(m: String, a: Vector3, right: Vector3, up: Vector3, w: float, h: float, col := Color.WHITE, uv := Vector2.ZERO) -> void:
	quad(m, a, a + right * w, a + right * w + up * h, a + up * h, uv, uv + Vector2(w, h), col)

func box(m: String, c: Vector3, z: Vector3, col := Color.WHITE, bottom := false, b := Basis.IDENTITY) -> void:
	var keep := xf
	xf = xf * Transform3D(b, c)
	var h := z * 0.5
	wall(m, Vector3(-h.x, -h.y, h.z), Vector3.RIGHT, Vector3.UP, z.x, z.y, col)
	wall(m, Vector3(h.x, -h.y, -h.z), Vector3.LEFT, Vector3.UP, z.x, z.y, col)
	wall(m, Vector3(h.x, -h.y, h.z), Vector3.FORWARD, Vector3.UP, z.z, z.y, col)
	wall(m, Vector3(-h.x, -h.y, -h.z), Vector3.BACK, Vector3.UP, z.z, z.y, col)
	wall(m, Vector3(-h.x, h.y, h.z), Vector3.RIGHT, Vector3.FORWARD, z.x, z.z, col)
	if bottom: wall(m, Vector3(-h.x, -h.y, -h.z), Vector3.RIGHT, Vector3.BACK, z.x, z.z, col)
	xf = keep

func solid(c: Vector3, size: Vector3) -> void: solids.append([xf * Transform3D(Basis.IDENTITY, c), size])
## Collision for one quad, same corner order as quad().
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	faces.append_array([xf * a, xf * d, xf * c, xf * a, xf * c, xf * b])
func prop(n: String, p: Vector3, yaw := 0.0, sc := 1.0) -> void:
	props.append([n, xf * Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), p)])
func sign_at(t: String, p: Vector3, yaw: float, h: float, col: Color, script := false) -> void:
	signs.append([t, xf * Transform3D(Basis(Vector3.UP, yaw), p), h, col, script])

const INDOORS := ["in_wood", "in_wall", "in_steel", "in_tiles"]
const NO_SHADOW := ["glass_rail", "neon", "lamp", "pool"]
## Everything that casts a shadow as one or two plain surfaces, see ShadowKit.
func build_shadow() -> ArrayMesh:
	var am := ArrayMesh.new()
	for both in [false, true]:
		var V := PackedVector3Array()
		var I := PackedInt32Array()
		for m in s:
			if m in NO_SHADOW or (m == "fabric") != both: continue
			var at := V.size()
			V.append_array(s[m][0])
			for i in s[m][5]: I.append(at + i)
		if V.is_empty(): continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_INDEX] = I
		var st := SurfaceTool.new()        # corners of neighbouring faces become one point
		st.create_from_arrays(a)
		st.deindex()
		st.index()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		am.surface_set_material(am.get_surface_count() - 1, ShadowKit.solid() if both else ShadowKit.solid_one_sided())
	return am

## only: 0 everything, 1 without the furnishing of rooms, 2 nothing but that
func build(mats: Dictionary, only := 0) -> ArrayMesh:
	var am := ArrayMesh.new()
	for m in s:
		if only > 0 and (m in INDOORS) != (only == 2): continue
		var k: Array = s[m]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = k[0]; a[Mesh.ARRAY_NORMAL] = k[1]; a[Mesh.ARRAY_TANGENT] = k[2]
		a[Mesh.ARRAY_TEX_UV] = k[3]; a[Mesh.ARRAY_COLOR] = k[4]; a[Mesh.ARRAY_INDEX] = k[5]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, mats[m])
	return am

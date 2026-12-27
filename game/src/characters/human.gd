class_name Human
extends Node3D
## Visual character: loads a rigged GLB, fixes its materials and plays blended animations.
const NATURAL := {"walk": 1.45, "run": 4.6, "swim": 1.4, "sneak": 0.95}
const LOOPED := ["idle", "walk", "run", "talk", "phone", "photo", "wave", "sit", "fall", "swim", "tread", "drive", "crouch", "sneak"]
static var _scenes := {}

static func drop_cache() -> void:
	for k in _scenes: _scenes[k][1].free()
	_scenes.clear()

var model: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var body: MeshInstance3D
var id := ""
var current := ""

static func make(who: String) -> Human:
	var h := Human.new()
	h.id = who
	return h

func _ready() -> void:
	if id != "": load_model(id)

func load_model(who: String) -> void:
	id = who
	if model: model.queue_free()
	if not _scenes.has(who):
		var ps: PackedScene = load("res://assets/characters/%s.glb" % who)
		var t := ps.instantiate()
		_prepare(t)
		_scenes[who] = [ps, t]
	model = _scenes[who][1].duplicate()
	model.rotation.y = PI          # assets face +Z, the game uses -Z as forward
	add_child(model)
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	body = model.find_children("*", "MeshInstance3D", true, false)[0]
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	ap.playback_default_blend_time = 0.22
	current = ""
	play("idle")

static func _prepare(t: Node) -> void:
	var a: AnimationPlayer = t.find_children("*", "AnimationPlayer", true, false)[0]
	for n in a.get_animation_list():
		if String(n) in LOOPED: a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi: MeshInstance3D = t.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if m == null: continue
		m = m.duplicate()
		var n := m.resource_name
		if n.begins_with("hair"):
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.42 if n == "hair" else 0.25
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.48
		elif n == "eyes":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.3
			m.roughness = 0.08
		elif n == "skin":
			m.roughness = 0.55
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.28
			m.subsurf_scatter_skin_mode = true
			m.rim_enabled = true
			m.rim = 0.12
			m.rim_tint = 0.6
		else:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.mesh.surface_set_material(i, m)

func play(a: String, speed := 1.0, blend := 0.22) -> void:
	if ap == null: return
	if a != current:
		current = a
		ap.play(a, blend)
	ap.speed_scale = speed

## Chooses idle / walk / run and matches foot speed to ground speed.
func locomote(v: float) -> void:
	if v < 0.15: play("idle")
	elif v < 2.6: play("walk", clampf(v / NATURAL.walk, 0.5, 1.9))
	else: play("run", clampf(v / NATURAL.run, 0.6, 1.6))

func sneak(v: float) -> void:
	if v < 0.12: play("crouch")
	else: play("sneak", clampf(v / NATURAL.sneak, 0.5, 1.8))

func bone_pos(b: String) -> Vector3:
	var i := skel.find_bone(b)
	return skel.global_transform * skel.get_bone_global_pose(i).origin if i >= 0 else global_position

func pelvis_rest() -> float:
	var i := skel.find_bone("pelvis")
	return skel.get_bone_global_rest(i).origin.y if i >= 0 else 0.95

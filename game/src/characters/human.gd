class_name Human
extends Node3D
## Visual character: loads a rigged GLB, fixes its materials and plays blended animations.
const NATURAL := {"walk": 1.45, "run": 4.6, "swim": 1.4, "sneak": 0.95, "sprint": 6.6}
const LOOPED := ["idle", "walk", "run", "talk", "phone", "photo", "wave", "sit", "fall", "swim", "tread", "drive", "crouch", "sneak"]
const CAST := ["kai", "kai_b", "kai_c", "nadia", "rex", "marisol", "tomas", "ped01", "ped02", "ped03", "ped04", "ped05", "ped06", "ped07", "ped08", "ped09"]
static var _scenes := {}

static func drop_cache() -> void:
	for k in _scenes: _scenes[k][1].free()
	_scenes.clear()

var model: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var body: MeshInstance3D
var shade: MeshInstance3D       ## draws the shadow of the body, see ShadowKit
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
	warm(who)
	model = _scenes[who][1].duplicate()
	model.rotation.y = PI          # assets face +Z, the game uses -Z as forward
	add_child(model)
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	body = model.find_children("*", "MeshInstance3D", true, false)[0]
	body.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	shade = body.get_parent().get_node("Shadow")
	shade.visible = ShadowKit.wanted
	ap.playback_default_blend_time = 0.22
	current = ""
	play("idle")

## Loads and prepares a character before anybody needs it. The first one of its kind costs 12 to 26 ms otherwise.
static func warm(who: String) -> void:
	if _scenes.has(who): return
	var ps: PackedScene = load("res://assets/characters/%s.glb" % who)
	var t := ps.instantiate()
	_prepare(t)
	if who.begins_with("kai"):     # movements only the player needs
		var ap_: AnimationPlayer = t.find_children("*", "AnimationPlayer", true, false)[0]
		var sk: Skeleton3D = t.find_children("*", "Skeleton3D", true, false)[0]
		for n in ["sprint", "climb", "vault", "fish", "cast", "reel"]: Poses.add(ap_, sk, n)
	elif who.begins_with("ped"):   # umbrellas
		var ap_: AnimationPlayer = t.find_children("*", "AnimationPlayer", true, false)[0]
		var sk: Skeleton3D = t.find_children("*", "Skeleton3D", true, false)[0]
		for n in ["brolly", "shelter"]: Poses.add(ap_, sk, n)
	_scenes[who] = [ps, t]

static func _prepare(t: Node) -> void:
	var a: AnimationPlayer = t.find_children("*", "AnimationPlayer", true, false)[0]
	for n in a.get_animation_list():
		if String(n) in LOOPED: a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi: MeshInstance3D = t.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if m == null: continue
		m = m.duplicate()
		var n := m.resource_name.get_slice(".", 0)       # the exporter numbers them: skin.004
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
	var sh := ShadowKit.caster(ShadowKit.merged("", [[mi.mesh, Transform3D.IDENTITY]]))
	sh.skin = mi.skin
	sh.skeleton = mi.skeleton
	sh.transform = mi.transform
	mi.get_parent().add_child(sh)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func play(a: String, speed := 1.0, blend := 0.22) -> void:
	if ap == null: return
	if a == "ride": a = _ride_pose()
	if a != current:
		current = a
		ap.play(a, blend)
	ap.speed_scale = speed

## Passenger pose: the legs of the driver, hands resting in the lap instead of on a wheel. Built once per character.
func _ride_pose() -> String:
	if ap.has_animation("ride"): return "ride"
	if not (ap.has_animation("drive") and ap.has_animation("sit")): return "drive"
	var a: Animation = ap.get_animation("drive").duplicate(true)
	var s := ap.get_animation("sit")
	for i in a.get_track_count():
		var p := String(a.track_get_path(i)).to_lower()
		var arm := false
		for w in ["arm", "hand", "clav", "shoulder", "finger", "thumb", "index", "middle", "ring", "pinky"]: arm = arm or w in p.get_slice(":", 1)
		var j := s.find_track(a.track_get_path(i), a.track_get_type(i))
		if not arm or j < 0 or s.track_get_key_count(j) == 0: continue
		var v: Variant = s.track_get_key_value(j, 0)
		for q in a.track_get_key_count(i): a.track_set_key_value(i, q, v)
	ap.get_animation_library("").add_animation("ride", a)
	return "ride"

## Chooses idle / walk / run and matches foot speed to ground speed.
func locomote(v: float) -> void:
	if v < 0.15: play("idle")
	elif v < 2.6: play("walk", clampf(v / NATURAL.walk, 0.5, 1.9))
	elif v > 6.1 and ap.has_animation("sprint"): play("sprint", clampf(v / NATURAL.sprint, 0.8, 1.25), 0.3)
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

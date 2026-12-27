class_name Rescue
extends RefCounted
## The ambulance of Vice Coast: livery, light bar and siren on top of an ordinary Porter van in traffic.
const TIME := 75.0            ## seconds with the siren on, afterwards it drives like everybody else
const BAND := "shader_type spatial;\nrender_mode depth_draw_never, shadows_disabled;\nuniform vec2 band = vec2(1.0, 1.25);\nvarying float h;\nvarying float side;\nvoid vertex(){ h = VERTEX.y; side = abs(NORMAL.x); }\nvoid fragment(){ if (h < band.x || h > band.y || side < 0.6) discard; ALBEDO = vec3(0.85, 0.16, 0.04); ROUGHNESS = 0.35; }"
static var _band: Shader

static func drop_cache() -> void: _band = null

static func dress(car: Node3D) -> void:
	var vis: Dictionary = car.vis
	var H: float = car.spec.H
	vis.paint.albedo_color = Color(0.90, 0.91, 0.90)
	if _band == null:
		_band = Shader.new()
		_band.code = BAND
	var m := ShaderMaterial.new()
	m.shader = _band
	m.set_shader_parameter("band", Vector2(H * 0.40, H * 0.50))
	vis.paint.next_pass = m
	var bar := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.30, 0.06, 0.30)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.06)
	b.material = dark
	bar.mesh = b
	bar.position = Vector3(0, H + 0.03, -car.spec.L * 0.10)
	vis.root.add_child(bar)
	car.flash = []
	for s in [-1, 1]:
		var l := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(0.52, 0.13, 0.24)
		var e := StandardMaterial3D.new()
		e.albedo_color = Color(0.55, 0.04, 0.03) if s < 0 else Color(0.04, 0.10, 0.60)
		e.emission_enabled = true
		e.emission = Color(1.0, 0.05, 0.03) if s < 0 else Color(0.08, 0.25, 1.0)
		e.emission_energy_multiplier = 0.0
		q.material = e
		l.mesh = q
		l.position = Vector3(s * 0.36, 0.09, 0)
		bar.add_child(l)
		car.flash.append(e)
	if not Settings.is_mobile:
		var o := OmniLight3D.new()
		o.omni_range = 16.0
		o.position = Vector3(0, 0.5, 0)
		o.light_energy = 0.0
		bar.add_child(o)
		car.flash.append(o)
	var a := AudioStreamPlayer3D.new()
	a.stream = Audio.stream("siren", true)
	a.bus = "SFX"
	a.unit_size = 13.0
	a.max_distance = 230.0
	a.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	a.autoplay = true
	car.add_child(a)
	car.horn = a
	for s in [0.0, PI]:
		var t := Label3D.new()
		t.text = "RESCUE"
		t.font_size = 64
		t.pixel_size = 0.0034
		t.outline_size = 0
		t.modulate = Color(0.75, 0.12, 0.03)
		t.rotation.y = PI / 2 if s == 0.0 else -PI / 2
		t.position = Vector3((car.spec.W * 0.5 + 0.02) * (1.0 if s == 0.0 else -1.0), H * 0.62, car.spec.L * 0.18)
		t.visibility_range_end = 70.0
		vis.root.add_child(t)

static func blink(car: Node3D, clock: float) -> void:
	var left := fmod(clock, 0.5) < 0.25
	var on: bool = fmod(clock, 0.125) < 0.08 and car.siren
	car.flash[0].emission_energy_multiplier = 9.0 if on and left else 0.0
	car.flash[1].emission_energy_multiplier = 9.0 if on and not left else 0.0
	if car.flash.size() > 2:
		car.flash[2].light_energy = 6.0 if on else 0.0
		car.flash[2].light_color = Color(1, 0.12, 0.08) if left else Color(0.15, 0.3, 1.0)

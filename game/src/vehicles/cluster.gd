class_name Cluster
extends MeshInstance3D
## Working instruments behind the steering wheel: rev counter, speedometer, gear and condition.
const TOP := {"vireo": 280.0, "solano": 220.0, "mesa": 200.0, "porter": 180.0, "coastliner": 120.0}
const DASH := {"vireo": 0.785, "solano": 0.885, "mesa": 1.07, "porter": 1.11, "coastliner": 1.2}      ## top of the dashboard, make_vehicles.py
var car: Vehicle
var mat := ShaderMaterial.new()
var gear := Label3D.new()
var kmh := Label3D.new()

static func fit(v: Vehicle, wheel: Node3D) -> Cluster:
	if not DASH.has(v.id) or wheel == null: return null
	var c := Cluster.new()
	c.car = v
	var q := QuadMesh.new()
	q.size = Vector2(0.315, 0.1235)
	c.mat.shader = preload("res://shaders/gauges.gdshader")
	c.mat.set_shader_parameter("warn", 0.86)
	q.material = c.mat
	c.mesh = q
	c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hood := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.345, 0.15, 0.05)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.022)
	m.roughness = 0.9
	b.material = m
	hood.mesh = b
	hood.position = Vector3(0, 0.004, -0.027)
	c.add_child(hood)
	for l in [[c.gear, Vector3(0, 0.018, 0.002), 46], [c.kmh, Vector3(0, -0.017, 0.002), 26]]:
		l[0].position = l[1]
		l[0].font_size = l[2]
		l[0].pixel_size = 0.0007
		l[0].outline_size = 0
		l[0].modulate = Color(0.95, 0.90, 0.80)
		c.add_child(l[0])
	c.position = Vector3(-wheel.position.x, DASH[v.id] + 0.055, -wheel.position.z - 0.23)
	c.rotation.x = -0.20
	v.add_child(c)
	return c

func _process(_dt: float) -> void:
	var near: bool = is_instance_valid(Game.player) and Game.player.vehicle == car
	visible = near
	if not near: return
	mat.set_shader_parameter("rpm", car.rpm / car.spec.red * 0.88)
	mat.set_shader_parameter("speed", car.speed_kmh() / TOP[car.id])
	mat.set_shader_parameter("health", car.health / 100.0)
	mat.set_shader_parameter("glow", lerpf(1.0, 0.7, Game.night_amount()))
	gear.text = "R" if car.gear == 0 else str(car.gear)
	kmh.text = "%d" % car.speed_kmh()

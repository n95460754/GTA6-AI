class_name CarPaint
extends ShaderMaterial
## The paint of one vehicle: colour, age (scratches, then rust) and fresh damage.
var albedo_color := Color.WHITE:
	set(c): albedo_color = c; set_shader_parameter("paint", c)
var wear := 0.0:                 ## 0 showroom, 0.2 used, 1 rusty
	set(x): wear = clampf(x, 0.0, 1.0); set_shader_parameter("wear", wear)
var scuff := 0.0:                ## scratches from accidents
	set(x): scuff = clampf(x, 0.0, 1.0); set_shader_parameter("scuff", scuff)

static func make(c: Color) -> CarPaint:
	var p := CarPaint.new()
	p.shader = preload("res://shaders/car_paint.gdshader")
	p.set_shader_parameter("noise_tex", Mats.noise)
	p.set_shader_parameter("seed", Vector2(randf(), randf()) * 9.0)
	p.albedo_color = c
	return p

## Age of a car met in the street: most are cared for, a few are wrecks that still drive.
static func street_age() -> float:
	var r := randf()
	return randf_range(0.0, 0.12) if r < 0.5 else (randf_range(0.15, 0.4) if r < 0.85 else randf_range(0.55, 0.95))

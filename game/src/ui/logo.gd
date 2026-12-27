class_name Logo
extends Control
## Original vector wordmark: a sinking sun cut by the horizon behind the title.
var k := 1.0
var t := 10.0

func _init(scale_ := 1.0) -> void:
	k = scale_
	custom_minimum_size = Vector2(520, 250) * k
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _draw() -> void:
	var rise := smoothstep(0.1, 1.5, t)
	var word := smoothstep(0.9, 1.7, t)
	var c := Vector2(138, 196 - 76 * rise) * k
	var r := 82.0 * k
	var a := minf(t * 1.5, 1.0)
	for q in 40:       # sun in horizontal bands with widening gaps
		var y := -r + (q + 0.5) * r * 2.0 / 40.0
		if c.y + y > 196 * k: break
		if q > 18 and (q - 18) % 5 < int(1 + (q - 18) / 8.0): continue
		var w := sqrt(maxf(0.0, r * r - y * y))
		draw_rect(Rect2(c.x - w, c.y + y - r / 40.0, w * 2, r * 2.0 / 40.0 + 0.6), Color(UI.SUN.lerp(Color(0.98, 0.25, 0.42), q / 39.0), a))
	var f := UI.font("Oswald_500")
	draw_string(f, Vector2(4, 112) * k, "PROJECT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * k), Color(UI.SAND, word))
	draw_string(f, Vector2(0, 214) * k, "VICE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(118 * k), Color(UI.SAND, word))
	draw_string(UI.font("Pacifico"), Vector2(222, 232) * k, tr("Vice Coast"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * k), Color(UI.CORAL, smoothstep(1.4, 2.1, t)))

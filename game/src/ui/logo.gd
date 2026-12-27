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

func _band(c: Vector2, r: float, y0: float, y1: float, a: float) -> void:
	if y1 - y0 < 0.8: return
	var p := PackedVector2Array()
	var col := PackedColorArray()
	for side in [1.0, -1.0]:
		for q in 33:
			var y := lerpf(y0, y1, (q if side > 0 else 32 - q) / 32.0)
			p.append(c + Vector2(side * maxf(0.4, sqrt(maxf(0.0, r * r - y * y))), y))
			col.append(Color(UI.SUN.lerp(Color(0.98, 0.25, 0.42), (y + r) / (2.0 * r)), a))
	draw_polygon(p, col)

func _draw() -> void:
	var rise := smoothstep(0.1, 1.5, t)
	var word := smoothstep(0.9, 1.7, t)
	var c := Vector2(138, 196 - 76 * rise) * k
	var r := 82.0 * k
	var a := minf(t * 1.5, 1.0)
	var cut := -r      # sun in horizontal bands with widening gaps
	for q in 6:
		var gap := (1.5 + q * 1.6) * k
		var end := r * (-0.02 + q * 0.2) if q < 5 else r
		_band(c, r, cut, minf(end, 196 * k - c.y), a)
		cut = end + gap
	var f := UI.font("Oswald_500")
	draw_string(f, Vector2(4, 112) * k, "PROJECT", HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * k), Color(UI.SAND, word))
	draw_string(f, Vector2(0, 214) * k, "VICE", HORIZONTAL_ALIGNMENT_LEFT, -1, int(118 * k), Color(UI.SAND, word))
	draw_string(UI.font("Pacifico"), Vector2(222, 232) * k, "Vice Coast", HORIZONTAL_ALIGNMENT_LEFT, -1, int(40 * k), Color(UI.CORAL, smoothstep(1.4, 2.1, t)))

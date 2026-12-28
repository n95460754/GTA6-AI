class_name LanternRun
extends Control
## The arcade machine in the Moonlight foyer: steer a boat through the night, collect lanterns, miss the buoys.
## step() holds the rules and knows nothing about drawing or input, so the tests can play it.
const W := 9.0                 ## field in boat widths, x runs from 0 to W, y from 0 (horizon) to H
const H := 12.0
const BOAT_Y := 10.6
const PRICE := 2
const GOAL := 500              ## first time this score is reached the house pays a prize
const PRIZE := 75
var state := "ready"           ## ready, play, over
var x := W / 2
var score := 0
var lives := 3
var chain := 0                 ## lanterns in a row without missing one
var t := 0.0
var safe := 0.0                ## seconds without collisions after a hit
var things: Array = []         ## [x, y, is a lantern]
var R := RandomNumberGenerator.new()
var _next := 0.0
var _gap := W / 2
var _pop := 0.0
var _finger := NAN

func begin() -> void:
	state = "play"
	x = W / 2
	score = 0
	lives = 3
	chain = 0
	t = 0.0
	safe = 1.0
	things.clear()
	_next = 0.0
	_gap = W / 2

func speed() -> float: return minf(4.2 + t * 0.055, 10.0)

## One slice of play. steer: -1 to 1.
func step(dt: float, steer: float) -> void:
	if state != "play": return
	t += dt
	safe = maxf(0.0, safe - dt)
	_pop = maxf(0.0, _pop - dt)
	x = clampf(x + clampf(steer, -1.0, 1.0) * 7.5 * dt, 0.5, W - 0.5)
	_next -= dt * speed()
	if _next <= 0.0: _row()
	for q in range(things.size() - 1, -1, -1):
		var o: Array = things[q]
		o[1] += speed() * dt
		var near := absf(o[1] - BOAT_Y) < 0.62 and absf(o[0] - x) < (0.95 if o[2] else 0.72)
		if near and o[2]:
			chain += 1
			score += 10 + mini(chain - 1, 4) * 5
			_pop = 0.25
			Audio.ui("ui_ok", -12.0)
			things.remove_at(q)
		elif near and safe <= 0.0:
			lives -= 1
			chain = 0
			safe = 1.6
			things.remove_at(q)
			Audio.ui("ui_back", -4.0)
			if lives <= 0:
				state = "over"
				return
		elif o[1] > H + 1.0:
			if o[2]: chain = 0
			things.remove_at(q)

## A row of buoys with a gap that is always wide enough and never too far from the previous one.
func _row() -> void:
	_next = 3.4
	_gap = clampf(_gap + R.randf_range(-2.6, 2.6), 1.2, W - 1.2)
	var n := 0
	for q in 5:
		var at := R.randf_range(0.5, W - 0.5)
		if absf(at - _gap) < 1.45 or n >= mini(1 + int(t / 14.0), 4): continue
		if things.any(func(o: Array) -> bool: return o[1] < 0.0 and absf(o[0] - at) < 0.9): continue
		things.append([at, -0.5, false])
		n += 1
	if R.randf() < 0.75: things.append([_gap, -0.5 - R.randf_range(0.0, 0.8), true])

## Books the result. Returns what the house pays.
func book() -> int:
	var best := int(Game.stats.get("arcade_best", 0))
	if score > best: Game.stats["arcade_best"] = score
	Game.stats["arcade_games"] = int(Game.stats.get("arcade_games", 0)) + 1
	if score < GOAL or best >= GOAL: return 0
	Game.pay(PRIZE)
	return PRIZE

func _process(dt: float) -> void:
	if state == "play":
		var s := Input.get_axis("left", "right")
		if not is_nan(_finger): s = clampf((_finger - x) * 2.5, -1.0, 1.0)
		step(minf(dt, 0.05), s)
		if state == "over": finished.emit()
	queue_redraw()
signal finished

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton: _finger = _field(e.position.x) if e.pressed else NAN
	elif e is InputEventMouseMotion and not is_nan(_finger): _finger = _field(e.position.x)

func _field(px: float) -> float: return px / size.x * W

func _draw() -> void:
	var u := size.x / W
	var now := Time.get_ticks_msec() / 1000.0
	for q in 24:
		var k := q / 24.0
		draw_rect(Rect2(0, size.y * k, size.x, size.y / 24.0 + 1.0), Color(0.03, 0.05, 0.14).lerp(Color(0.02, 0.20, 0.27), k))
	draw_circle(Vector2(size.x * 0.72, 0), u * 1.3, Color(1.0, 0.93, 0.78, 0.13))
	draw_circle(Vector2(size.x * 0.72, 0), u * 0.9, Color(1.0, 0.93, 0.78, 0.30))
	var run := t * speed() if state == "play" else now * 2.0
	for q in 16:               # swell
		var y := fposmod(q * 0.8 + run, H + 0.8) - 0.4
		var pts := PackedVector2Array()
		for w in 13: pts.append(Vector2(w / 12.0 * size.x, (y + sin(w * 0.9 + q * 2.1 + now) * 0.10) * u))
		draw_polyline(pts, Color(0.35, 0.75, 0.80, 0.10 + 0.14 * y / H), 2.0, true)
	for o in things:
		var p := Vector2(o[0], o[1]) * u
		if o[2]:
			for g in 3: draw_circle(p, u * (0.75 - g * 0.18), Color(1.0, 0.62, 0.20, 0.10 + g * 0.05))
			draw_rect(Rect2(p - Vector2(0.24, 0.28) * u, Vector2(0.48, 0.56) * u), Color(1.0, 0.70, 0.28))
			draw_rect(Rect2(p - Vector2(0.16, 0.36) * u, Vector2(0.32, 0.09) * u), Color(0.25, 0.10, 0.06))
			draw_rect(Rect2(p + Vector2(-0.16, 0.27) * u, Vector2(0.32, 0.09) * u), Color(0.25, 0.10, 0.06))
		else:
			draw_circle(p, u * 0.42, Color(0.93, 0.93, 0.90))
			draw_circle(p, u * 0.31, Color(0.88, 0.20, 0.16))
			draw_circle(p, u * 0.12, Color(0.93, 0.93, 0.90))
	if state != "ready" and (safe <= 0.0 or int(now * 12.0) % 2 == 0):
		var b := Vector2(x, BOAT_Y) * u
		for s in 5: draw_line(b + Vector2(0, 0.7 + s * 0.12) * u, b + Vector2((s - 2) * 0.34, 1.35) * u, Color(0.85, 0.96, 1.0, 0.35), 2.0, true)
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, -0.85) * u, b + Vector2(0.42, -0.1) * u, b + Vector2(0.36, 0.7) * u, b + Vector2(-0.36, 0.7) * u, b + Vector2(-0.42, -0.1) * u]), Color(0.10, 0.62, 0.60))
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, -0.45) * u, b + Vector2(0.24, 0.05) * u, b + Vector2(0.22, 0.55) * u, b + Vector2(-0.22, 0.55) * u, b + Vector2(-0.24, 0.05) * u]), Color(0.98, 0.90, 0.74))
	var f := UI.font("Oswald_500")
	draw_string(f, Vector2(14, 36), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 + _pop * 40.0), Color(1.0, 0.86, 0.52))
	for q in lives: draw_circle(Vector2(size.x - 18 - q * 22, 24), 7.0, Color(1.0, 0.45, 0.40))
	if state != "play":
		draw_string(f, Vector2(0, size.y * 0.36), "Lantern Run", HORIZONTAL_ALIGNMENT_CENTER, size.x, 46, Color(1.0, 0.78, 0.40))
		var l := (tr("Score") + "  %d" % score) if state == "over" else tr("Collect lanterns, miss the buoys")
		draw_string(UI.font("Inter_400"), Vector2(0, size.y * 0.45), l, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(0.92, 0.95, 0.97))

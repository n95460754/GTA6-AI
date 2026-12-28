class_name Hud
extends CanvasLayer
## In-game interface: map, objective, prompts, speed, subtitles, shop, phone, pause and touch.
var root: Control
var play := Control.new()        ## everything hidden during cinematics
var map := MapView.new()
var street := UI.over("", 15)
var district := UI.over("", 13, UI.SUN)
var clock := UI.over("", 26, UI.SAND, "Oswald_500")
var sub := UI.over("", 14, UI.SAND)
var money := UI.over("", 22, UI.SUN, "Oswald_500")
var obj_t := UI.over("", 14, UI.CORAL)
var obj := UI.over("", 18, UI.SAND)
var opt := UI.over("", 13, UI.MUTE)
var prompt := PanelContainer.new()
var prompt_l := UI.label("", 16, UI.SAND, "Inter_700")
var toast_box := UI.vbox(6)
var speed := UI.over("", 56, UI.SAND, "Oswald_500")
var unit := UI.over("", 14, UI.MUTE)
var car_name := UI.over("", 15, UI.SAND)
var gauge := Control.new()
var energy := ProgressBar.new()
var stamina := ProgressBar.new()
var line_who := UI.over("", 15, UI.SUN)
var line := UI.over("", 21, UI.SAND, "Inter_400")
var bars := Control.new()
var fade := ColorRect.new()
var white := ColorRect.new()
var photo := Control.new()
var overlay: Control             ## phone / pause / shop / map on top of play
var touch: TouchUI
var _bar := 0.0
var _prompt_text := ""

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = UI.root(self)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(UI.full(bars))
	bars.draw.connect(func() -> void:
		var h := bars.size.y * 0.095 * _bar
		if h > 0.5:
			bars.draw_rect(Rect2(0, 0, bars.size.x, h), Color.BLACK)
			bars.draw_rect(Rect2(0, bars.size.y - h, bars.size.x, h + 1), Color.BLACK))
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(UI.full(play))
	_build_play()
	_build_lines()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.visible = false
	root.add_child(UI.full(photo))
	photo.draw.connect(_draw_photo)
	touch = TouchUI.new()
	root.add_child(UI.full(touch))
	for r in [white, fade]:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(UI.full(r))
	white.color = Color(1, 1, 1, 0)
	fade.color = Color(0, 0, 0, 0)
	Game.toast.connect(toast)
	Game.money_changed.connect(func(a: int) -> void: toast(("+$%d" if a >= 0 else "-$%d") % absi(a)))
	Game.message.connect(func(from: String, _t: String) -> void:
		Audio.ui("notify", -4)
		toast(tr("New message from") + " " + tr(from)))
	capture(true)

func _corner(c: Control, preset: int, x: float, y: float) -> void:
	play.add_child(c)
	c.set_anchors_and_offsets_preset(preset)
	c.position += Vector2(x, y)

func _build_play() -> void:
	var s := UI.safe(get_viewport())
	var ring := Panel.new()
	ring.custom_minimum_size = Vector2(176, 176)
	ring.size = Vector2(176, 176)
	ring.add_theme_stylebox_override("panel", UI.box(UI.INK, 88))
	ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(UI.full(map))
	var left := UI.vbox(2)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(ring)
	left.add_child(street)
	left.add_child(district)
	energy.custom_minimum_size = Vector2(176, 5)
	energy.show_percentage = false
	energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(energy)
	stamina.custom_minimum_size = Vector2(176, 5)
	stamina.show_percentage = false
	stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina.add_theme_stylebox_override("fill", UI.box(UI.TEAL, 3))
	left.add_child(stamina)
	play.add_child(left)
	left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_left = 24 + s.x
	left.offset_top = -250 - s.w
	left.offset_bottom = -20 - s.w
	left.set_meta("mini", true)
	var tl := UI.vbox(3)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.position = Vector2(26 + s.x, 22 + s.y)
	tl.custom_minimum_size.x = 440
	for l in [obj_t, obj, opt]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.add_child(l)
	play.add_child(tl)
	var tr_ := UI.vbox(0)
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in [clock, sub, money]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tr_.add_child(l)
	play.add_child(tr_)
	tr_.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_.offset_left = -290 - s.z
	tr_.offset_right = -26 - s.z
	tr_.offset_top = 16 + s.y
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(toast_box)
	toast_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast_box.offset_left = -390 - s.z
	toast_box.offset_right = -26 - s.z
	toast_box.offset_top = 124 + s.y
	prompt.add_child(prompt_l)
	prompt.add_theme_stylebox_override("panel", UI.box(Color(UI.INK, 0.86), 6, 11))
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(prompt)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.offset_left = 0        # without these the panel keeps its old place at the left edge
	prompt.offset_right = 0
	prompt.offset_top = -128
	prompt.offset_bottom = -84
	gauge.custom_minimum_size = Vector2(210, 150)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(gauge)
	gauge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gauge.offset_left = -236 - s.z
	gauge.offset_top = -176 - s.w
	gauge.offset_right = -26 - s.z
	gauge.offset_bottom = -26 - s.w
	gauge.draw.connect(_draw_gauge)
	for a in [[speed, 24.0], [unit, 92.0], [car_name, 122.0]]:
		gauge.add_child(a[0])
		a[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		a[0].position = Vector2(0, a[1])
		a[0].custom_minimum_size.x = 196

func _build_lines() -> void:
	var v := UI.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	v.anchor_left = 0.18; v.anchor_right = 0.82; v.anchor_top = 1.0; v.anchor_bottom = 1.0
	v.offset_top = -158
	v.offset_bottom = -74
	v.alignment = BoxContainer.ALIGNMENT_END
	for l in [line_who, line]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)

func _process(dt: float) -> void:
	if not is_instance_valid(Game.player): return
	var P: Player = Game.player
	var ms: Missions = Game.world.missions
	_bar = move_toward(_bar, 1.0 if ms.talking or Game.main.intro else 0.0, dt * 2.5)
	bars.queue_redraw()
	play.modulate.a = move_toward(play.modulate.a, 0.0 if ms.talking or P.photo_mode or Game.main.intro or (overlay and overlay.has_meta("cover")) else 1.0, dt * 5.0)
	clock.text = Game.clock_text()
	sub.text = "%s  ·  %s" % [tr(Game.day_name()), tr(Game.weather)]
	money.text = "$%s" % Game.money
	street.text = tr(City.place(P.global_position))
	district.text = tr(City.district(P.global_position))
	energy.value = Game.energy
	stamina.value = P.stamina
	stamina.modulate = Color(Color(1, 0.5, 0.4) if P.winded else Color.WHITE, move_toward(stamina.modulate.a, 0.0 if P.stamina > 99.5 else 1.0, dt * 4.0))
	if ms.active != "":
		obj_t.text = tr(Missions.DATA[ms.active].title)
		obj.text = ms.hud_text()
		var o := ""
		for q in Missions.DATA[ms.active].optional: o += tr("Optional") + ": " + tr(q.text) + (("  " + Missions.clock(maxf(0.0, q.limit - ms.mission_t))) if q.type == "time" else "") + "\n"
		opt.text = o.strip_edges()
	else:
		obj_t.text = ""
		obj.text = ""
		opt.text = ""
	var t := ""
	if Game.world.fishing.on and not P.frozen: t = Game.world.fishing.text()
	elif P.frozen or P._busy: pass
	elif P.vehicle:
		var ship := P.vehicle as Boat
		if ship and (ship.aground or ship.global_basis.y.y < 0.4): t = "[%s]  %s" % [key("reset_car"), tr("Refloat the boat")]
		elif P.vehicle.global_basis.y.y < 0.4: t = "[%s]  %s" % [key("reset_car"), tr("Flip the car")]
	elif P.ride:
		if not Game.world.cabs.car or not Game.world.cabs.car.hold: t = "%s   [%s] %s   [%s] %s" % [Game.world.cabs.text(), key("interact"), tr("Skip the ride"), key("vehicle"), tr("Get out")]
	elif not P.current_interact.is_empty(): t = "[%s]  %s" % [key("interact"), tr(P.current_interact.label)]
	else:
		var v := P.nearest_vehicle()
		if Game.world.cabs.near(P.global_position): t = "[%s]  %s" % [key("vehicle"), tr("Take the taxi")]
		elif v: t = "[%s]  %s %s" % [key("vehicle"), tr("Board") if v is Boat else tr("Drive"), v.spec.name]
	_prompt_text = t
	prompt.visible = t != ""
	prompt_l.text = t
	gauge.visible = P.vehicle != null
	if P.vehicle:
		speed.text = "%d" % P.vehicle.speed_kmh()
		unit.text = "%s   %s" % [tr("km/h"), "R" if P.vehicle.gear == 0 else ("" if P.vehicle is Boat else str(P.vehicle.gear))]
		car_name.text = P.vehicle.spec.name
		gauge.queue_redraw()
	if P.photo_mode: photo.queue_redraw()
	if overlay == null and not get_tree().paused and DisplayServer.get_name() != "headless" and not Settings.touch_ui() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and _want_capture: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func key(a: String) -> String:
	if Settings.touch_ui(): return {"interact": tr("Tap"), "vehicle": tr("Tap"), "reset_car": tr("Tap")}.get(a, "")
	if not Input.get_connected_joypads().is_empty() and _pad:
		return Settings.pad_name(a)
	return Settings.key_name(a)
var _pad := false
var _want_capture := true

func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton: _pad = false
	elif e is InputEventJoypadButton: _pad = true
	if not is_instance_valid(Game.player) or Game.main.busy: return
	var ms: Missions = Game.world.missions
	if Game.main.intro:
		if _is_skip(e): Game.main.skip_intro()
		return
	if ms.talking:
		if _is_skip(e): ms.advance_line()
		if e.is_action_pressed("pause"): open_pause()
		return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if overlay: close()
		elif Game.player.photo_mode: Game.player.set_photo(false)
		else: open_pause()
	elif e.is_action_pressed("phone") and (overlay == null or overlay is Phone):
		get_viewport().set_input_as_handled()
		if overlay: close()
		else: open_phone()
	elif e.is_action_pressed("map") and (overlay == null or overlay.has_meta("map")):
		get_viewport().set_input_as_handled()
		if overlay: close()
		else: open_map()

static func _is_skip(e: InputEvent) -> bool:
	return e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)

func capture(on: bool) -> void:
	_want_capture = on
	if DisplayServer.get_name() == "headless": return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and not Settings.touch_ui() else Input.MOUSE_MODE_VISIBLE

func _draw_gauge() -> void:
	var v: Vehicle = Game.player.vehicle if is_instance_valid(Game.player) else null
	if v == null: return
	var f: float = clampf(v.rpm / v.spec.red, 0, 1)
	for q in 24:
		var on := q / 24.0 < f
		var c := UI.CORAL if q > 19 else UI.SAND
		gauge.draw_rect(Rect2(4 + q * 8, 6 + (1.0 - q / 24.0) * 9.0, 5, 11 + q * 0.4), c if on else Color(0, 0, 0, 0.45))
	for q in ([] if v is Boat else [[-1, 14.0, v._lamps.left.visible], [1, 40.0, v._lamps.right.visible]]):
		var x: float = q[1]
		gauge.draw_colored_polygon(PackedVector2Array([Vector2(x + 8 * q[0], 64), Vector2(x - 6 * q[0], 55), Vector2(x - 6 * q[0], 73)]), UI.SUN if q[2] else Color(0, 0, 0, 0.35))
	gauge.draw_rect(Rect2(60, 146, 136, 4), Color(0, 0, 0, 0.5))
	gauge.draw_rect(Rect2(60, 146, 1.36 * v.health, 4), UI.TEAL if v.health > 40 else UI.CORAL)

func _draw_photo() -> void:
	var s := photo.size
	var c := Color(1, 1, 1, 0.75)
	var r := Rect2(s * 0.08, s * 0.84)
	for p in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		photo.draw_line(p[0], p[0] + Vector2(34 * p[1], 0), c, 2)
		photo.draw_line(p[0], p[0] + Vector2(0, 34 * p[2]), c, 2)
	for q in [1, 2]:
		photo.draw_line(Vector2(r.position.x + r.size.x * q / 3, r.position.y), Vector2(r.position.x + r.size.x * q / 3, r.end.y), Color(1, 1, 1, 0.13))
		photo.draw_line(Vector2(r.position.x, r.position.y + r.size.y * q / 3), Vector2(r.end.x, r.position.y + r.size.y * q / 3), Color(1, 1, 1, 0.13))
	var f := UI.font("Inter_700")
	photo.draw_string_outline(f, r.position + Vector2(14, 30), "%.1fx   %s" % [Game.player.zoom, Game.clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.7))
	photo.draw_string(f, r.position + Vector2(14, 30), "%.1fx   %s" % [Game.player.zoom, Game.clock_text()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)
	if Settings.touch_ui(): return
	var h := "%s   %s: %s" % [tr("Click: take photo   Wheel: zoom"), key("photo"), tr("put away")]
	photo.draw_string_outline(f, Vector2(0, r.end.y - 14), h, HORIZONTAL_ALIGNMENT_CENTER, s.x, 14, 5, Color(0, 0, 0, 0.7))
	photo.draw_string(f, Vector2(0, r.end.y - 14), h, HORIZONTAL_ALIGNMENT_CENTER, s.x, 14, c)

# ---------------------------------------------------------------- messages

func toast(t: String) -> void:
	while toast_box.get_child_count() > 3:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(UI.INK, 0.86), 5, 10))
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UI.label(tr(t), 15))
	toast_box.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func show_line(who: String, text: String) -> void:
	if not Settings.v.subtitles and who == "": return
	line_who.text = tr(who) if who != "" else ""
	line.text = text

func hide_line() -> void:
	line_who.text = ""
	line.text = ""

func cinema(on: bool) -> void: touch.visible = not on and Settings.touch_ui()

var _banner: Control
func banner(title: String, text: String) -> void:
	if is_instance_valid(_banner): _banner.queue_free()
	var v := UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	v.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_banner = v
	v.offset_left = 26 + UI.safe(get_viewport()).x
	v.offset_top = -120
	v.custom_minimum_size.x = 560
	var a := UI.over(title, 50, UI.SAND, "Oswald_500")
	var b := UI.over(text, 17, UI.SAND, "Inter_400")
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(a)
	v.add_child(b)
	v.modulate.a = 0.0
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.5)
	tw.tween_interval(4.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.8)
	tw.tween_callback(v.queue_free)

func result(title: String, reward: int, notes: Array) -> void:
	Audio.ui("logo", -10)
	var v := UI.vbox(4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.offset_left = 0
	v.offset_right = 0
	v.offset_top = -190
	for l in [UI.over(title, 54, UI.SAND, "Oswald_500"), UI.over(tr("Mission complete") + "   $%d" % reward, 22, UI.SUN)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	for n in notes:
		var l := UI.over(("✓ " if n[1] else "– ") + String(n[0]), 16, UI.TEAL if n[1] else UI.MUTE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var tw := v.create_tween()
	v.modulate.a = 0.0
	tw.tween_property(v, "modulate:a", 1.0, 0.4)
	tw.tween_interval(5.0)
	tw.tween_property(v, "modulate:a", 0.0, 0.8)
	tw.tween_callback(v.queue_free)

func fade_through() -> void:
	fade.color.a = 1.0
	create_tween().tween_property(fade, "color:a", 0.0, 1.4)

func flash() -> void:
	white.color.a = 0.85
	create_tween().tween_property(white, "color:a", 0.0, 0.35)

func photo_overlay(on: bool) -> void:
	photo.visible = on
	photo.queue_redraw()

# ---------------------------------------------------------------- overlays

func _open(c: Control, freeze := true) -> void:
	if overlay: close()
	overlay = c
	root.add_child(c)
	UI.full(c)
	c.move_to_front()
	fade.move_to_front()
	if freeze: Game.player.frozen = true
	touch.visible = false
	capture(false)

func close() -> void:
	if overlay == null: return
	overlay.queue_free()
	overlay = null
	get_tree().paused = false
	Game.player.frozen = Game.world.missions.talking
	Game.player.phone_out = false
	touch.visible = Settings.touch_ui() and not Game.world.missions.talking
	capture(true)
	Audio.ui("ui_back", -10)

func _dim(a := 0.55) -> Control:
	var c := ColorRect.new()
	c.color = Color(0.01, 0.015, 0.03, a)
	c.set_meta("cover", true)
	return c

func open_phone(app := "") -> void:
	if Game.player.photo_mode: Game.player.set_photo(false)
	var p := Phone.new()
	p.first = app
	_open(p)
	Game.player.phone_out = not Game.player.inside_car()

func open_map() -> void:
	var c := _dim(0.7)
	c.set_meta("map", true)
	_open(c)
	var mv := MapView.new()
	mv.mini = false
	mv.zoom = 1.6
	c.add_child(mv)
	mv.anchor_right = 1; mv.anchor_bottom = 1
	mv.offset_left = 40; mv.offset_top = 64; mv.offset_right = -40; mv.offset_bottom = -30
	var h := UI.hbox(26)
	h.position = Vector2(44, 18)
	c.add_child(h)
	h.add_child(UI.label(tr("Vice Coast"), 26, UI.SAND, "Oswald_500"))
	for q in [["!", UI.CORAL, "Mission"], ["G", UI.SUN, "Garage"], ["T", UI.TEAL, "Clothes"], ["R", Color(0.7, 0.8, 1.0), "Rest"], ["C", Color.WHITE, "Your car"], ["B", Color(0.45, 0.78, 0.95), "Boats"]]:
		h.add_child(UI.label("%s  %s" % [q[0], tr(q[2])], 14, q[1], "Inter_700"))
	h.add_child(UI.label(tr("Click to set a waypoint"), 14, UI.MUTE))
	var x := UI.button("✕", close)
	x.alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(x)
	x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	x.offset_left = -84; x.offset_right = -40; x.offset_top = 12; x.offset_bottom = 54
	mv.grab_focus()

func open_pause(tab := "") -> void:
	var c := _dim(0.62)
	_open(c)
	get_tree().paused = true
	var h := UI.hbox(40)
	c.add_child(UI.full(UI.pad(h, 70, 60, 70, 50)))
	var left := UI.vbox(8)
	left.custom_minimum_size.x = 250
	left.add_child(UI.label(tr("Paused"), 44, UI.SAND, "Oswald_500"))
	left.add_child(UI.label("%s  %s   $%d" % [tr(Game.day_name()), Game.clock_text(), Game.money], 14, UI.MUTE))
	h.add_child(left)
	var right := UI.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	left.add_child(UI.button(tr("Resume"), close))
	left.add_child(UI.button(tr("Map"), open_map))
	left.add_child(UI.button(tr("Progress"), func() -> void: _progress(right)))
	left.add_child(UI.button(tr("Settings"), func() -> void:
		UI.clear(right)
		right.add_child(SettingsPanel.new())))
	left.add_child(UI.button(tr("Save"), func() -> void: slots(right, true)))
	left.add_child(UI.button(tr("Load"), func() -> void: slots(right, false)))
	left.add_child(UI.button(tr("Main menu"), func() -> void:
		close()
		Game.to_menu()))
	if tab == "settings": right.add_child(SettingsPanel.new())
	else: _progress(right)
	UI.focus_first(left)

func _progress(v: Control) -> void:
	UI.clear(v)
	v.add_child(UI.label(tr("Level") + " %d" % Game.level(), 30, UI.SUN, "Oswald_500"))
	for id in Missions.DATA:
		var d: Dictionary = Missions.DATA[id]
		var n := int(Game.done.get(id, 0))
		var open_: bool = Game.world.missions.available(id)
		v.add_child(UI.label("%s   %s" % [tr(d.title), (tr("completed") + " ×%d" % n) if n else (tr("available") if open_ else tr("locked"))], 17, UI.TEAL if n else (UI.SAND if open_ else UI.MUTE)))
	var best: float = Game.stats.get("race_best", 0.0)
	var quay: float = Game.stats.get("best_quay", 0.0)
	var bay: float = Game.stats.get("best_bay", 0.0)
	var trial: float = Game.stats.get("best_trial", 0.0)
	for q in [[tr("Postcards"), "%d / %d" % [Game.postcards.size(), World.POSTCARDS.size()]], [tr("Photos"), str(Game.photos)], [tr("On foot"), "%.1f km" % (Game.stats.walked / 1000.0)], [tr("Driven"), "%.1f km" % (Game.stats.driven / 1000.0)], [tr("At sea"), "%.1f km" % (float(Game.stats.get("sailed", 0.0)) / 1000.0)], [tr("Fish caught"), str(int(Game.stats.get("fish", 0)))], [tr("Biggest fish"), "%.1f kg" % float(Game.stats.get("fish_best", 0.0))], [tr("Best race time"), Missions.clock(best) if best > 0.0 else "–"], [tr("Best quay sprint"), Missions.clock(quay) if quay > 0.0 else "–"], [tr("Best bay slalom"), Missions.clock(bay) if bay > 0.0 else "–"], [tr("Best test drive"), Missions.clock(trial) if trial > 0.0 else "–"], [tr("Parcels delivered"), str(int(Game.stats.get("parcels", 0)))]]:
		v.add_child(UI.label("%s:  %s" % q, 15, UI.MUTE))

static func slot_text(s: String, d: Dictionary) -> String:
	var n = TranslationServer.translate("Autosave") if s == "autosave" else TranslationServer.translate("Slot") + " " + s.right(1)
	if Saves.is_newer(s): return "%s   %s" % [n, TranslationServer.translate("made by a newer version")]
	if d.is_empty(): return "%s   %s" % [n, TranslationServer.translate("empty")]
	return "%s   %s   $%d%s" % [n, d.get("_stamp", ""), int(d.get("money", 0)), ("   " + TranslationServer.translate("recovered from backup")) if d.has("_recovered") else ""]

func slots(v: Control, save: bool) -> void:
	UI.clear(v)
	v.add_child(UI.label(tr("Save") if save else tr("Load"), 30, UI.SAND, "Oswald_500"))
	for s in Saves.SLOTS:
		if save and s == "autosave": continue
		var d := Saves.read(s)
		var b := UI.button(slot_text(s, d), func() -> void:
			if save:
				Saves.save_game(s)
				slots(v, true)
			else:
				close()
				Game.start(Saves.read(s)))
		b.disabled = d.is_empty() and not save
		v.add_child(b)

func _card(title: String) -> VBoxContainer:
	var c := _dim(0.35)
	_open(c)
	var p := PanelContainer.new()
	c.add_child(p)
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.08; p.anchor_bottom = 0.94
	p.offset_left = -300; p.offset_right = 300
	var v := UI.vbox(10)
	p.add_child(v)
	v.add_child(UI.label(title, 32, UI.SAND, "Oswald_500"))
	return v

## Where should the cab go? Prices follow the real distance by road.
func open_cab() -> void:
	var C: Cabs = Game.world.cabs
	var cab := C.near(Game.player.global_position)
	if cab == null: return
	cab.hold = true
	cab.keep = true
	var v := _card(tr("Taxi"))
	v.get_parent().tree_exiting.connect(func() -> void:
		if is_instance_valid(cab) and C.phase != "riding" and is_instance_valid(Game.player) and Game.player.ride == null:
			cab.hold = false
			cab.keep = C.car == cab)
	v.add_child(UI.label(tr("Where to?"), 16, UI.MUTE))
	var list := UI.vbox(6)
	var to: Array = []
	var ms: Missions = Game.world.missions
	if ms.waypoint != Vector3.INF: to.append([tr("Your waypoint"), ms.waypoint])
	if ms.target != Vector3.INF: to.append([tr("Mission marker"), ms.target])
	for q in Cabs.PLACES: to.append([tr(q[0]), q[1]])
	for q in to:
		if q[1].distance_to(Game.player.global_position) < 60.0: continue
		var cost := C.price(cab, q[1])
		if cost == 0: continue
		var b := UI.button("%s   $%d" % [q[0], cost], func() -> void:
			C.board(cab, q[1])
			close())
		b.disabled = cost > Game.money
		list.add_child(b)
	v.add_child(UI.scroll(list))
	v.add_child(UI.button(tr("Leave"), close))
	UI.focus_first(v)

## A decision in the story. Closing the card is allowed: the person is still there to answer.
func open_choice(o: Dictionary, done: Callable) -> void:
	var v := _card(tr(o.title))
	var q := UI.label(tr(o.question), 17)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(q)
	for a in o.options:
		var b := UI.button(tr(a.text), func() -> void:
			close()
			done.call(a.id))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 76
		v.add_child(b)
	v.add_child(UI.button(tr("Think about it"), close))
	UI.focus_first(v)

## The arcade machine. Coins go in before every round.
func open_arcade() -> void:
	var c := _dim(0.72)
	_open(c)
	var g := LanternRun.new()
	g.name = "LanternRun"
	g.R.randomize()
	g.mouse_filter = Control.MOUSE_FILTER_STOP
	g.clip_contents = true
	c.add_child(g)
	var h := minf(get_viewport().get_visible_rect().size.y - 40.0, 860.0)
	g.anchor_left = 0.5; g.anchor_right = 0.5; g.anchor_top = 0.5; g.anchor_bottom = 0.5
	g.offset_left = -h * 0.375; g.offset_right = h * 0.375; g.offset_top = -h / 2; g.offset_bottom = h / 2
	var v := UI.vbox(8)
	g.add_child(v)
	v.anchor_left = 0.18; v.anchor_right = 0.82; v.anchor_top = 0.50; v.anchor_bottom = 0.50
	var note := UI.label("", 15, UI.SAND)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	var best := func() -> String: return tr("Best") + "  %d" % int(Game.stats.get("arcade_best", 0))
	note.text = best.call()
	var play_b := UI.button(tr("Play") + "   $%d" % LanternRun.PRICE, func() -> void:
		if not Game.pay(-LanternRun.PRICE): return
		v.visible = false
		g.begin())
	play_b.name = "Play"
	v.add_child(play_b)
	v.add_child(UI.button(tr("Leave"), close))
	g.finished.connect(func() -> void:
		var won := g.book()
		note.text = best.call() + ("\n" + tr("The house pays a prize!") + "  $%d" % won if won > 0 else "")
		v.visible = true
		UI.focus_first(v))
	UI.focus_first(v)

func edit_touch() -> void:
	close()
	touch.visible = true
	touch.edit(true)

func open_shop(kind: String) -> void:
	var c := _dim(0.25)
	_open(c)
	var p := PanelContainer.new()
	c.add_child(p)
	p.anchor_left = 0.56; p.anchor_right = 0.97; p.anchor_top = 0.08; p.anchor_bottom = 0.94
	var v := UI.vbox(10)
	p.add_child(v)
	_shop(v, kind)

var _tone := 2                   ## paint picked in the showroom
func _motors(v: Control, list: Control) -> void:
	list.add_child(UI.label(tr("Pick a colour first"), 15, UI.MUTE))
	var g := GridContainer.new()
	g.columns = 5
	for q in Vehicle.PAINTS.size():
		var b := UI.button("✓" if q == _tone else "", func() -> void:
			_tone = q
			_shop(v, "motors"))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(66, 40)
		b.add_theme_stylebox_override("normal", UI.box((Vehicle.PAINTS[q] as Color).linear_to_srgb(), 5))
		b.add_theme_stylebox_override("hover", UI.box((Vehicle.PAINTS[q] as Color).linear_to_srgb().lightened(0.15), 5))
		g.add_child(b)
	list.add_child(g)
	for o in [["mesa", "All-wheel drive, soft springs. At home on sand."], ["vireo", "Rear-wheel drive and a V8. Fast, and not forgiving."], ["porter", "A van with room for everything."]]:
		var s: Dictionary = Vehicle.SPECS[o[0]]
		var have: bool = o[0] in Game.owned
		var b := UI.button("%s   %s\n%s" % [s.name, tr("Yours already") if have else "$%d" % s.price, tr(o[1])], func() -> void:
			if not Game.pay(-s.price): return
			Game.owned.append(o[0])
			var c: Color = Vehicle.PAINTS[_tone]
			Game.car_colors[o[0]] = [c.r, c.g, c.b]
			Game.world.traffic.deliver_owned(o[0], Game.player.global_position)
			Audio.ui("cash", -8)
			Game.toast.emit("Your car is parked nearby")
			_shop(v, "motors"))
		b.disabled = have
		list.add_child(b)
	list.add_child(UI.label(tr("Ask at the desk for a test drive."), 15, UI.MUTE))

func _shop(v: Control, kind: String) -> void:
	UI.clear(v)
	v.add_child(UI.label({"clothes": "Threadline", "wardrobe": tr("Wardrobe"), "motors": "Coastline Motors"}.get(kind, tr("Rex's Garage")), 32, UI.SAND, "Oswald_500"))
	v.add_child(UI.label("$%d" % Game.money, 20, UI.SUN, "Inter_700"))
	var list := UI.vbox(6)
	if kind in ["clothes", "wardrobe"]:
		for o in [["kai", "Everyday Kai", "The outfit you came home in.", 0], ["kai_b", "Boardwalk", "Light, loud and made for the pier.", 90], ["kai_c", "Night Shift", "Sharper cut for downtown.", 160]]:
			if kind == "wardrobe" and not o[0] in Game.outfits: continue
			var have: bool = o[0] in Game.outfits
			var b := UI.button("%s   %s\n%s" % [tr(o[1]), (tr("Wearing") if Game.outfit == o[0] else tr("Wear")) if have else "$%d" % o[3], tr(o[2])], func() -> void:
				if not have:
					if not Game.pay(-o[3]): return
					Game.outfits.append(o[0])
				Game.player.set_outfit(o[0])
				_shop(v, kind))
			list.add_child(b)
	elif kind == "motors": _motors(v, list)
	else:
		var car: Vehicle = Game.player.vehicle if Game.player.vehicle else Game.world.traffic.owned_car
		if is_instance_valid(car) and car.global_position.distance_to(City.GARAGE) < 60.0:
			list.add_child(UI.label("%s   %s %d%%" % [car.spec.name, tr("condition"), roundi(car.health)], 17, UI.SAND, "Inter_700"))
			var cost := int((100.0 - car.health) * 1.2)
			var r := UI.button(tr("Repair") + "   $%d" % cost, func() -> void:
				if Game.pay(-cost):
					car.repair()
					_shop(v, kind))
			r.disabled = car.health > 99.0
			list.add_child(r)
			list.add_child(UI.label(tr("Respray") + "   $35", 15, UI.MUTE))
			var g := GridContainer.new()
			g.columns = 5
			for col in Vehicle.PAINTS:
				var b := UI.button("", func() -> void:
					if Game.pay(-35):
						car.set_paint(col)
						if car == Game.world.traffic.owned_car: Game.car_colors[car.id] = [col.r, col.g, col.b]
						_shop(v, kind))
				b.custom_minimum_size = Vector2(66, 40)
				var sc: Color = col.linear_to_srgb()
				b.add_theme_stylebox_override("normal", UI.box(sc, 5))
				b.add_theme_stylebox_override("hover", UI.box(sc.lightened(0.15), 5))
				g.add_child(b)
			list.add_child(g)
			if car == Game.world.traffic.owned_car:        # extras are remembered for owned cars only
				for part in [[tr("Wheels") + "   $60", Vehicle.RIMS, car.rim, 60, 0], [tr("Window tint") + "   $45", Vehicle.TINTS, car.tint, 45, 1]]:
					list.add_child(UI.label(part[0], 15, UI.MUTE))
					var row := UI.hbox(6)
					for i in part[1].size():
						var b := UI.button(tr(part[1][i][0]), func() -> void:
							if not Game.pay(-part[3]): return
							car.set_mods(i if part[4] == 0 else car.rim, i if part[4] == 1 else car.tint)
							Game.car_mods[car.id] = [car.rim, car.tint]
							_shop(v, kind))
						b.disabled = i == part[2]
						b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						b.alignment = HORIZONTAL_ALIGNMENT_CENTER
						row.add_child(b)
					list.add_child(row)
		else: list.add_child(UI.label(tr("Bring your car to the forecourt for repairs and paint."), 15, UI.MUTE))
		list.add_child(UI.label(tr("Vehicles"), 20, UI.SAND, "Oswald_500"))
		for id in ["solano", "porter", "mesa", "vireo"]:
			var s: Dictionary = Vehicle.SPECS[id]
			var have: bool = id in Game.owned
			list.add_child(UI.button("%s   %s" % [s.name, tr("Deliver to the kerb") if have else "$%d" % s.price], func() -> void:
				if not have:
					if not Game.pay(-s.price): return
					Game.owned.append(id)
				Game.world.traffic.deliver_owned(id, Game.player.global_position)
				Game.toast.emit("Your car is parked nearby")
				_shop(v, kind)))
	v.add_child(UI.scroll(list))
	v.add_child(UI.button(tr("Leave"), close))
	UI.focus_first(v)

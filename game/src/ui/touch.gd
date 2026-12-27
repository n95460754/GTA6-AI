class_name TouchUI
extends Control
## Touch controls with multi-touch, floating stick and a player-editable layout.
const R := 38.0
## id: [label, x from right (or left if negative), y from bottom, foot, car]
const DEF := {"jump": ["Jump", 92, 96, 1, 0], "run": ["Run", 184, 84, 1, 0], "use": ["Use", 104, 200, 1, 0], "enter": ["Car", 200, 176, 1, 1], "cam": ["View", 300, 60, 1, 1],
	"gas": ["Gas", 84, 110, 0, 1], "brake": ["Brake", 178, 78, 0, 1], "hand": ["Drift", 98, 214, 0, 1], "horn": ["Horn", 290, 140, 0, 1], "flip": ["Flip", 386, 60, 0, 1],
	"dash": ["Sprint", 390, 150, 1, 0], "duck": ["Crouch", 386, 60, 1, 0], "photo": ["Photo", 296, 150, 1, 0], "phone": ["Phone", 60, 400, 1, 1], "pause": ["Menu", 60, 486, 1, 1]}
var touches := {}      ## finger -> {"kind", ...}
var stick0 := Vector2.ZERO
var stick := Vector2.ZERO
var editing := false
var _done: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = Settings.touch_ui()
	Settings.changed.connect(func() -> void:
		visible = Settings.touch_ui() and Game.hud and Game.hud.overlay == null
		queue_redraw())
	_done = UI.button(tr("Done"), func() -> void: edit(false))
	add_child(_done)
	_done.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_done.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_done.offset_left = 0
	_done.offset_right = 0
	_done.offset_top = 30
	_done.visible = false

func edit(on: bool) -> void:
	editing = on
	_done.visible = on
	if is_instance_valid(Game.player): Game.player.frozen = on
	if on: Game.toast.emit("Drag the buttons where you want them")
	else: Settings.save_cfg()
	queue_redraw()

func pos(id: String) -> Vector2:
	var L: Dictionary = Settings.v.touch_layout
	var d: Array = L[id] if L.has(id) else [DEF[id][1], DEF[id][2]]
	var s := UI.safe(get_viewport())
	return Vector2(size.x - d[0] - s.z, size.y - d[1] - s.w)

func shown(id: String) -> bool:
	if editing: return true
	var P: Player = Game.player
	if P.photo_mode: return id in ["use", "photo", "pause"]
	if P.ride: return id in ["use", "enter", "cam", "phone", "pause"]
	return bool(DEF[id][4 if P.vehicle else 3])

func _process(_dt: float) -> void:
	if not visible or not is_instance_valid(Game.player): return
	queue_redraw()

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(Game.player): return
	if e is InputEventScreenTouch:
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		var t: Dictionary = touches[e.index]
		match t.kind:
			"stick":
				stick = ((e.position - stick0) / 70.0).limit_length(1.0)
				Game.player.touch_move = stick
			"look": Game.player.touch_look += e.relative
			"edit":
				var s := UI.safe(get_viewport())
				Settings.v.touch_layout[t.id] = [clampf(size.x - s.z - e.position.x, 40, size.x - 40), clampf(size.y - s.w - e.position.y, 40, size.y - 40)]

func _down(i: int, p: Vector2) -> void:
	var r: float = R * Settings.v.touch_size
	for id in DEF:
		if shown(id) and p.distance_to(pos(id)) < r * 1.15:
			if editing: touches[i] = {"kind": "edit", "id": id}
			else:
				touches[i] = {"kind": "btn", "id": id}
				_press(id, true)
			get_viewport().set_input_as_handled()
			return
	if editing: return
	if p.x < size.x * 0.42 and p.y > size.y * 0.25:
		touches[i] = {"kind": "stick"}
		stick0 = p
	else: touches[i] = {"kind": "look"}

func _up(i: int) -> void:
	if not touches.has(i): return
	var t: Dictionary = touches[i]
	touches.erase(i)
	if t.kind == "stick":
		stick = Vector2.ZERO
		Game.player.touch_move = Vector2.ZERO
	elif t.kind == "btn": _press(t.id, false)

func _press(id: String, on: bool) -> void:
	var P: Player = Game.player
	if Game.world.fishing.on and id in ["use", "enter"]:
		if id == "use": Game.world.fishing.touch = on
		elif on: Game.world.fishing.stop()
		return
	match id:
		"gas", "brake":
			if on: Input.action_press(id)
			else: Input.action_release(id)
		"hand": P.touch_brake = on
		"run": if on: P.touch_run = not P.touch_run
		"dash": P.touch_sprint = on
	if not on: return
	Input.vibrate_handheld(12)
	match id:
		"jump": P.touch_jump()
		"use":
			if P.photo_mode: P.take_photo()
			elif P.ride or not P.current_interact.is_empty(): P.do_interact()
		"enter": P.use_vehicle()
		"cam": P.next_view()
		"duck": P.set_crouch(not P.crouched)
		"horn": if P.vehicle: P.vehicle.honk()
		"flip": if P.vehicle: P.vehicle.recover()
		"photo": P.set_photo(not P.photo_mode)
		"phone": Game.hud.open_phone()
		"pause": Game.hud.open_pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		for i in touches.keys(): if is_instance_valid(Game.player): _up(i)
		touches.clear()

func _draw() -> void:
	if not is_instance_valid(Game.player): return
	var r: float = R * Settings.v.touch_size
	var f := UI.font("Inter_700")
	var held := {}
	for t in touches.values(): if t.kind == "btn": held[t.id] = true
	for id in DEF:
		if not shown(id): continue
		var p := pos(id)
		var on: bool = held.has(id) or (id == "run" and Game.player.touch_run) or (id == "duck" and Game.player.crouched)
		draw_circle(p, r, Color(UI.CORAL, 0.75) if on else Color(UI.INK, 0.42))
		draw_arc(p, r, 0, TAU, 40, Color(1, 1, 1, 0.55), 1.5, true)
		draw_string(f, p + Vector2(-r, 5), tr(DEF[id][0]), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 14, Color.WHITE)
	var c := stick0 if stick != Vector2.ZERO else Vector2(150 + UI.safe(get_viewport()).x, size.y - 300)
	if stick != Vector2.ZERO:
		draw_circle(c, 70, Color(UI.INK, 0.30))
		draw_arc(c, 70, 0, TAU, 48, Color(1, 1, 1, 0.4), 1.5, true)
		draw_circle(c + stick * 60.0, 28, Color(1, 1, 1, 0.55))

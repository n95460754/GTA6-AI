class_name Phone
extends Control
## Kai's phone: every app is functional and reads live game state.
const APPS := ["Messages", "Contacts", "Map", "Places", "Missions", "Camera", "Gallery", "Music", "Calendar", "Valet", "Taxi", "Settings"]
const TINT := [Color(0.30, 0.75, 0.45), Color(0.35, 0.60, 0.95), Color(0.25, 0.72, 0.70), Color(0.95, 0.45, 0.35), Color(0.95, 0.65, 0.25), Color(0.55, 0.57, 0.62), Color(0.85, 0.40, 0.62), Color(0.62, 0.42, 0.92), Color(0.92, 0.92, 0.94), Color(0.20, 0.45, 0.62), Color(0.95, 0.72, 0.15), Color(0.45, 0.47, 0.52)]
var first := ""
var frame := PanelContainer.new()
var body := UI.vbox(10)
var time_l := UI.label("", 14, UI.SAND, "Inter_700")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.055, 0.065, 0.10), 34, 20, 5, Color(0.17, 0.18, 0.21)))
	add_child(frame)
	frame.anchor_left = 1; frame.anchor_right = 1; frame.anchor_top = 1; frame.anchor_bottom = 1
	frame.offset_left = -384; frame.offset_right = -44; frame.offset_top = -654; frame.offset_bottom = -26
	var v := UI.vbox(12)
	frame.add_child(v)
	v.add_child(time_l)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	v.add_child(UI.button(tr("Home"), home))
	var y := frame.offset_top
	frame.position.y += 500
	create_tween().tween_property(frame, "offset_top", y, 0.28).from(y + 560).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if first == "": home()
	else: open(first)

func _process(_dt: float) -> void: time_l.text = "%s   %s" % [Game.clock_text(), tr(Game.day_name())]

func home() -> void:
	UI.clear(body)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for i in APPS.size():
		var b := UI.button(tr(APPS[i]), open.bind(APPS[i]))
		b.custom_minimum_size = Vector2(90, 74)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 13)
		var c: Color = TINT[i]
		b.add_theme_stylebox_override("normal", UI.box(c.darkened(0.45), 16, 4))
		b.add_theme_stylebox_override("hover", UI.box(c.darkened(0.25), 16, 4))
		b.add_theme_stylebox_override("focus", UI.box(Color.TRANSPARENT, 16, 4, 2, UI.SUN))
		g.add_child(b)
	body.add_child(g)
	UI.focus_first(g)

func _title(t: String) -> VBoxContainer:
	UI.clear(body)
	body.add_child(UI.label(tr(t), 28, UI.SAND, "Oswald_500"))
	var l := UI.vbox(8)
	body.add_child(UI.scroll(l))
	return l

func _text(l: Control, t: String, size := 15, col := UI.SAND, f := "Inter_400") -> void:
	var x := UI.label(t, size, col, f)
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_child(x)

func open(app: String) -> void:
	var hud: Hud = Game.hud
	match app:
		"Map":
			hud.open_map()
			return
		"Settings":
			hud.open_pause("settings")
			return
		"Camera":
			var P: Player = Game.player
			hud.close()
			if P.inside_car(): Game.toast.emit("Get out of the car first")
			else: P.set_photo(true)
			return
	var l := _title(app)
	var ms: Missions = Game.world.missions
	match app:
		"Messages":
			if Game.inbox.is_empty(): _text(l, tr("No messages yet."), 15, UI.MUTE)
			for m in Game.inbox:
				_text(l, tr(m[0]), 14, UI.SUN, "Inter_700")
				_text(l, m[1])
		"Contacts":
			for c in [["Nadia", "Sol & Salt", City.CAFE], ["Rex", "Rex's Garage", City.GARAGE], ["Marisol", "Harbour office", Port.BOSS, "storm_warning"], ["Tomas", "Lighthouse", Missions.NPCS.tomas, "lost_cargo"], ["Iris", "Iris Lanterns", Key.IRIS, "across_the_bay"]]:
				if c.size() > 3 and not Game.done.has(c[3]): continue      # met during that mission
				_text(l, tr(c[0]), 18, UI.SAND, "Inter_700")
				_text(l, tr(c[1]), 13, UI.MUTE)
				l.add_child(UI.button(tr("Call"), func() -> void: _call(c[0])))
				l.add_child(UI.button(tr("Directions"), func() -> void: _go(c[2])))
		"Places":
			for c in [["Kai's home", City.HOME + Vector3(11, 0, 4)], ["Sol & Salt", City.CAFE], ["Rex's Garage", City.GARAGE], ["Threadline", City.BOUTIQUE], ["Halcyon Pier", Vector3(12, 0, City.PIER_Z)], ["Central Plaza", Vector3(-251, 0, 50)], ["Cypress Grove", Vector3(-360, 0, 150)], ["Harbour office", Port.BOSS], ["Fish Market", Vector3(-219, 0, 430)], ["Lighthouse", Missions.NPCS.tomas], ["Boat dock", Vector3(48, 0, Key.DOCKS[0].z)], ["Lantern Key", Vector3(478, 0, Key.BZ)]]:
				l.add_child(UI.button(tr(c[0]), func() -> void: _go(c[1])))
			if ms.waypoint != Vector3.INF:
				l.add_child(UI.button(tr("Clear waypoint"), func() -> void:
					ms.waypoint = Vector3.INF
					open("Places")))
		"Missions":
			if ms.active != "":
				_text(l, tr(Missions.DATA[ms.active].title), 19, UI.CORAL, "Inter_700")
				_text(l, tr(Missions.DATA[ms.active].desc))
				_text(l, ms.hud_text(), 15, UI.SUN)
				l.add_child(UI.button(tr("Abandon mission"), func() -> void:
					hud.close()
					ms.abandon()))
			else:
				for g in ms._givers:
					var d: Dictionary = Missions.DATA[ms._givers[g]]
					_text(l, tr(d.title), 18, UI.SAND, "Inter_700")
					_text(l, tr(d.desc), 14, UI.MUTE)
					l.add_child(UI.button(tr("Directions"), func() -> void: _go(Missions.v3(d.pos))))
			if ms.active == "" and not ms.replays().is_empty():
				_text(l, tr("Play again"), 20, UI.SUN, "Oswald_500")
				_text(l, tr("Finished stories pay a quarter of the reward."), 13, UI.MUTE)
				for id: String in ms.replays():
					l.add_child(UI.button(tr(Missions.DATA[id].title), func() -> void:
						hud.close()
						ms.start(id, true)))
		"Taxi":
			var C: Cabs = Game.world.cabs
			_text(l, tr("A cab picks you up at the nearest road. You pay when you arrive."), 14, UI.MUTE)
			if C.phase == "":
				l.add_child(UI.button(tr("Call a cab"), func() -> void:
					if Game.player.inside_car(): Game.toast.emit("Get out of the car first")
					elif C.order(Game.player.global_position): hud.close()))
			elif C.phase == "riding": _text(l, C.text(), 16, UI.SUN)
			else:
				_text(l, tr("Your cab is here") if C.phase == "waiting" else tr("A cab is on its way"), 16, UI.SUN)
				l.add_child(UI.button(tr("Cancel the cab"), func() -> void:
					C.release()
					open("Taxi")))
		"Gallery": _gallery(l)
		"Music":
			for i in Audio.TRACKS.size():
				l.add_child(UI.button(("♪  " if Audio.track == i else "") + Audio.TRACKS[i][1], func() -> void:
					Audio.play_track(i)
					open("Music")))
			l.add_child(UI.button(tr("Stop"), func() -> void:
				Audio.play_track(-1)
				open("Music")))
		"Calendar":
			_text(l, "%s, %s %d" % [tr(Game.day_name()), tr("day"), Game.day + 1], 18, UI.SUN, "Inter_700")
			_text(l, tr("Now") + ": " + tr(Game.weather) + ".  " + tr("Expected next") + ": " + tr(Game.NEXT[Game.weather][0]))
			for q in ["06:30 – 23:30   Sol & Salt", "09:00 – 22:00   Threadline", "18:30 – 19:45   " + tr("Golden hour at the pier"), "08:30, 17:50   " + tr("Rush hour")]: _text(l, q, 14, UI.MUTE)
		"Valet":
			_text(l, tr("Your cars are brought to the nearest free kerb."), 14, UI.MUTE)
			for id in Game.owned:
				l.add_child(UI.button(Vehicle.SPECS[id].name, func() -> void:
					if Game.player.inside_car(): Game.toast.emit("Get out of the car first")
					else:
						Game.world.traffic.deliver_owned(id, Game.player.global_position)
						Game.toast.emit("Your car is parked nearby")))
	UI.focus_first(l)

func _call(who: String) -> void:
	var a := Game.world.missions.active as String
	var t := {"Nadia": "Coffee's hot, chairs are out. Come by whenever you like.", "Rex": "If it rattles, bring it in. If it doesn't, drive it harder.", "Marisol": "Harbour office. If it floats, it's my problem.", "Tomas": "Speak up! The gulls are louder than you.", "Iris": "Can't talk, glue on both hands. Come over!"}
	if a == "first_light": t.merge({"Nadia": "Golden hour starts around half past six. Don't be late!", "Rex": "Lens is on the bench. I'm not going anywhere."}, true)
	elif a == "storm_warning": t.merge({"Nadia": "Get them off the sand first, talk later!", "Rex": "Staying indoors. You should too."}, true)
	match Game.choices.get("high_water", ""):
		"press": t.merge({"Nadia": "Half the city is reading our bay over breakfast. My tables are full!", "Iris": "The dock is ours. I'm hanging a new lantern for you."}, true)
		"deal": t.merge({"Nadia": "The café is safe. I just wish the whole bay was.", "Iris": "There's a gate on the far dock now. I walk around it every morning."}, true)
	Audio.ui("notify", -8)
	Game.toast.emit("%s: %s" % [tr(who), tr(t[who])])

func _go(p: Vector3) -> void:
	Game.world.missions.waypoint = p
	Game.hud.close()
	Game.toast.emit("Route set")

func _gallery(l: Control) -> void:
	var d := DirAccess.open("user://photos")
	var fs := Array(d.get_files()) if d else []
	fs.reverse()
	if fs.is_empty(): _text(l, tr("Take a photo with the Camera app."), 15, UI.MUTE)
	for f in fs.slice(0, 12):
		var img := Image.load_from_file("user://photos/" + f)
		if img == null: continue
		img.resize(300, int(300.0 * img.get_height() / img.get_width()))
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(img)
		l.add_child(t)

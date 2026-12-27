class_name MainMenu
extends CanvasLayer
## Cinematic main menu drawn over the live city.
var root: Control
var left := UI.vbox(6)
var right := PanelContainer.new()
var shade := ColorRect.new()

func _ready() -> void:
	layer = 10
	root = UI.root(self)
	var grad := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.01, 0.015, 0.04, 0.80), Color(0.01, 0.015, 0.04, 0.0)])
	g.fill_to = Vector2(1, 0)
	grad.texture = g
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grad)
	grad.anchor_right = 0.62
	grad.anchor_bottom = 1.0
	var s := UI.safe(get_viewport())
	root.add_child(left)
	left.anchor_bottom = 1.0
	left.offset_left = 64 + s.x
	left.offset_right = 384 + s.x
	left.offset_top = 38
	left.offset_bottom = -34
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(right)
	right.anchor_left = 0.40; right.anchor_right = 0.96; right.anchor_top = 0.09; right.anchor_bottom = 0.92
	right.visible = false
	right.gui_input.connect(func(_e: InputEvent) -> void: pass)
	home()

func home() -> void:
	right.visible = false
	UI.clear(left)
	left.add_child(Logo.new(0.62))
	var latest := Saves.latest()
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	left.add_child(gap)
	var c := UI.button(tr("Continue"), func() -> void: Game.start(Saves.read(latest)))
	c.disabled = latest == ""
	left.add_child(c)
	left.add_child(UI.button(tr("New Game"), func() -> void: Game.start()))
	left.add_child(UI.button(tr("Load Game"), _load))
	for t in ["Settings", "Graphics", "Audio", "Controls", "Accessibility"]:
		left.add_child(UI.button(tr(t), _settings.bind("" if t == "Settings" else t)))
	left.add_child(UI.button(tr("Credits"), _credits))
	if not Settings.is_mobile or OS.has_feature("android"): left.add_child(UI.button(tr("Exit"), func() -> void: get_tree().quit()))
	for b in left.get_children(): if b is Button: b.custom_minimum_size.y = 38
	UI.focus_first(left)

func _panel(t: String) -> VBoxContainer:
	UI.clear(right)
	right.visible = true
	var v := UI.vbox(12)
	right.add_child(v)
	v.add_child(UI.label(tr(t), 32, UI.SAND, "Oswald_500"))
	return v

func _back(v: Control) -> void:
	v.add_child(UI.button(tr("Back"), func() -> void:
		Audio.ui("ui_back", -8)
		home()))

func _settings(tab: String) -> void:
	var v := _panel(tab if tab != "" else "Settings")
	v.add_child(SettingsPanel.new(tab))
	_back(v)

func _load() -> void:
	var v := _panel("Load Game")
	for s in Saves.SLOTS:
		var d := Saves.read(s)
		var b := UI.button(Hud.slot_text(s, d), func() -> void: Game.start(Saves.read(s)))
		b.disabled = d.is_empty()
		v.add_child(b)
	_back(v)
	UI.focus_first(v)

func _credits() -> void:
	var v := _panel("Credits")
	var l := UI.label(FileAccess.get_file_as_string("res://data/credits.txt"), 15)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(UI.scroll(l))
	_back(v)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and right.visible: home()

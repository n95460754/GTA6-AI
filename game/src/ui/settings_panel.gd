class_name SettingsPanel
extends VBoxContainer
## All options, grouped in tabs. Changes apply and persist immediately.
const LEVELS4 := ["Off", "Low", "Medium", "High", "Ultra"]
const TABS := {
	"Graphics": [["preset", "Quality preset", ["Very Low", "Low", "Medium", "High", "Very High", "Ultra", "Custom"]], ["scale", "Resolution scale", [0.4, 1.0, 0.01, "%"]], ["shadows", "Shadows", ["Off", "Low", "Medium", "High", "Ultra"]],
		["gi", "Global illumination", ["Off", "SDFGI", "SDFGI wide"]], ["reflections", "Screen-space reflections", ["Off", "On", "High"]], ["ao", "Ambient occlusion", ["Off", "SSAO", "SSAO + SSIL"]],
		["volumetric", "Volumetric fog", ["Off", "On"]], ["clouds", "Clouds", ["Low", "Medium", "High"]], ["aa", "Anti-aliasing", ["Off", "FXAA", "TAA"]], ["view", "Draw distance", [0.4, 1.5, 0.05, "%"]],
		["density", "Traffic and crowds", [0.2, 1.3, 0.05, "%"]], ["post", "Bloom", ["Off", "On"]], ["textures", "Texture sharpness", ["Low", "Medium", "High"]]],
	"Display": [["fullscreen", "Fullscreen", ["Off", "On"]], ["window", "Window size", ["Automatic", "1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440"]], ["vsync", "Vertical sync", ["Off", "On"]], ["fps_cap", "Frame limit", ["None", "30", "60", "120", "144"]], ["fov", "Field of view", [50.0, 95.0, 1.0, "°"]], ["brightness", "Brightness", [0.7, 1.4, 0.02, "%"]],
		["language", "Language", ["System", "English", "Български"]]],
	"Audio": [["vol_master", "Master volume", [0.0, 1.0, 0.02, "%"]], ["vol_music", "Music", [0.0, 1.0, 0.02, "%"]], ["vol_sfx", "Effects", [0.0, 1.0, 0.02, "%"]], ["vol_ambient", "Ambience", [0.0, 1.0, 0.02, "%"]], ["vol_ui", "Interface", [0.0, 1.0, 0.02, "%"]]],
	"Controls": [["sens", "Look sensitivity", [0.2, 3.0, 0.05, "%"]], ["invert_y", "Invert vertical look", ["Off", "On"]], ["auto_drive_cam", "Camera follows the car", ["Off", "On"]], ["touch_force", "Show touch controls", ["Off", "On"]], ["touch_size", "Touch button size", [0.7, 1.5, 0.05, "%"]]],
	"Accessibility": [["toggle_run", "Press once to run", ["Off", "On"]], ["subtitles", "Subtitles", ["Off", "On"]], ["text_scale", "Interface size", [0.8, 1.4, 0.05, "%"]], ["contrast_hud", "High-contrast HUD", ["Off", "On"]], ["high_vis", "Bright mission markers", ["Off", "On"]], ["camera_shake", "Camera shake", ["Off", "On"]]],
}
var body := UI.vbox(4)
var tabs := UI.hbox(6)
var tab := "Graphics"
var only := ""

func _init(which := "") -> void:
	only = which
	if which != "": tab = which

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if only == "":
		add_child(tabs)
		for t in TABS:
			var b := UI.button(tr(t), func() -> void:
				tab = t
				_fill())
			b.toggle_mode = true
			b.set_meta("tab", t)
			tabs.add_child(b)
	else: tabs.queue_free()
	add_child(UI.scroll(body))
	_fill()

func _fill() -> void:
	if only == "": for b in tabs.get_children(): b.set_pressed_no_signal(b.get_meta("tab") == tab)
	UI.clear(body)
	if tab == "Graphics":
		body.add_child(UI.label("%s  ·  %s  ·  %s" % [Settings.gpu if Settings.gpu != "" else tr("No GPU detected"), Settings.renderer, tr("Recommended") + ": " + tr(Settings.PRESETS[Settings.recommended])], 13, UI.MUTE))
	for r in TABS[tab]: _row(r[0], r[1], r[2])
	if tab == "Controls":
		if Settings.touch_ui() and Game.hud:
			body.add_child(UI.button(tr("Arrange touch buttons"), func() -> void: Game.hud.edit_touch()))
		body.add_child(UI.label(tr("Keyboard and gamepad"), 15, UI.SUN, "Inter_700"))
		for k in [["W A S D", "Move / drive"], ["Shift", "Run"], ["Space", "Jump / handbrake"], ["Ctrl  X", "Crouch"], [",  .", "Indicators"], ["E", "Interact"], ["F", "Enter or leave a vehicle"], ["Tab", "Phone"], ["M", "Map"], ["C", "Camera"], ["V", "Change view"], ["H  L  R", "Horn, lights, flip car"], ["Esc", "Pause"]]:
			var h := UI.hbox()
			var a := UI.label(k[0], 14, UI.SAND, "Inter_700")
			a.custom_minimum_size.x = 130
			h.add_child(a)
			h.add_child(UI.label(tr(k[1]), 14, UI.MUTE))
			body.add_child(h)

func _row(key: String, title: String, opt: Array) -> void:
	var h := UI.hbox(12)
	h.custom_minimum_size.y = 40
	var l := UI.label(tr(title), 16)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	if opt[0] is String:
		var o := OptionButton.new()
		o.custom_minimum_size = Vector2(230, 38)
		for q in opt: o.add_item(tr(q))
		o.selected = ["", "en", "bg"].find(Settings.v.language) if key == "language" else clampi(int(Settings.v[key]), 0, opt.size() - 1)
		o.item_selected.connect(func(i: int) -> void:
			Audio.ui("ui_ok", -10)
			if key == "preset":
				Settings.set_preset(i)
				Settings.save_cfg()
				_fill.call_deferred()
			elif key == "language":
				Settings.put(key, ["", "en", "bg"][i])
				_fill.call_deferred()
			else: Settings.put(key, i))
		h.add_child(o)
	else:
		var val := UI.label("", 14, UI.MUTE)
		val.custom_minimum_size.x = 52
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(230, 26)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.min_value = opt[0]; s.max_value = opt[1]; s.step = opt[2]
		s.value = Settings.v[key]
		var show_v := func(x: float) -> void: val.text = ("%d%%" % roundi(x * 100.0)) if opt[3] == "%" else "%d°" % roundi(x)
		show_v.call(s.value)
		if key == "text_scale":      # rescaling while dragging would move the slider under the pointer
			s.value_changed.connect(show_v)
			s.drag_ended.connect(func(_c: bool) -> void: Settings.put(key, s.value))
			s.focus_exited.connect(func() -> void: if not is_equal_approx(s.value, Settings.v[key]): Settings.put(key, s.value))
		else:
			s.value_changed.connect(func(x: float) -> void:
				show_v.call(x)
				Settings.put(key, x))
		h.add_child(s)
		h.add_child(val)
	body.add_child(h)

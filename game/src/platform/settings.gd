extends Node
## Persistent user settings, quality presets, hardware detection and input map.
signal changed

const PATH := "user://settings.cfg"
const PRESETS := ["Very Low", "Low", "Medium", "High", "Very High", "Ultra", "Custom"]
## key -> value for each of the six presets
const TABLE := {
	"scale":        [0.55, 0.67, 0.77, 0.9, 1.0, 1.0],
	"shadows":      [0, 1, 2, 3, 3, 4],
	"gi":           [0, 0, 0, 1, 1, 2],
	"reflections":  [0, 0, 1, 1, 2, 2],
	"ao":           [0, 0, 1, 1, 2, 2],
	"volumetric":   [0, 0, 0, 1, 1, 1],
	"clouds":       [0, 1, 1, 1, 2, 2],
	"view":         [0.45, 0.6, 0.8, 1.0, 1.25, 1.5],
	"aa":           [0, 1, 1, 2, 2, 2],
	"density":      [0.35, 0.5, 0.75, 1.0, 1.15, 1.3],
	"traffic":      [0.35, 0.5, 0.75, 1.0, 1.15, 1.3],
	"post":         [0, 1, 1, 1, 1, 1],
	"textures":     [0, 1, 2, 2, 2, 2],
	"mirror":       [0, 0, 0, 0, 1, 1],
	"beams":        [0, 1, 1, 1, 1, 1],
	"film":         [0, 1, 1, 1, 1, 1],
}
const DEFAULTS := {
	"preset": -1, "scale": 0.9, "shadows": 3, "gi": 1, "reflections": 1, "ao": 1, "volumetric": 1, "clouds": 1, "view": 1.0,
	"aa": 2, "density": 1.0, "traffic": 1.0, "post": 1, "textures": 2, "mirror": 0, "beams": 1, "film": 1,
	"fullscreen": 0, "vsync": 1, "fps_cap": 0, "fov": 65.0, "brightness": 1.0,
	"vol_master": 0.9, "vol_music": 0.5, "vol_sfx": 0.9, "vol_ambient": 0.8, "vol_ui": 0.9, "window": 0,
	"sens": 1.0, "invert_y": 0, "touch_size": 1.0, "touch_force": 0, "auto_drive_cam": 1,
	"subtitles": 1, "text_scale": 1.0, "camera_shake": 1, "contrast_hud": 0, "toggle_run": 0,
	"auto_scale": 0, "touch_alpha": 0.75,
	"language": "", "touch_layout": {}, "high_vis": 0, "binds": {},
}
var v: Dictionary = DEFAULTS.duplicate(true)      # deep: values inside a constant are read-only
var gpu := ""
var renderer := ""
var is_mobile := false
var atomics := false
var recommended := 3
var dynamic_scale := 1.0   ## thermal / frame-time driven multiplier (mobile)
var _slow := 0.0
var _sized := false
const WINDOWS := [Vector2i.ZERO, Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	detect()
	load_cfg()
	_load_language()
	apply_window()

func detect() -> void:
	gpu = RenderingServer.get_video_adapter_name()
	renderer = RenderingServer.get_current_rendering_method()
	is_mobile = OS.has_feature("mobile")
	atomics = _atomics()
	var kind := RenderingServer.get_video_adapter_type()
	var name_l := gpu.to_lower()
	if DisplayServer.get_name() == "headless":
		recommended = 0
	elif is_mobile:
		recommended = 2 if OS.get_processor_count() >= 8 and OS.get_memory_info().get("physical", 0) > 7_000_000_000 else 1
	elif kind == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		recommended = 4
		for k in ["rtx 40", "rtx 50", "rtx 3080", "rtx 3090", "rx 79", "rx 90"]:
			if k in name_l: recommended = 5
		for k in ["gtx 9", "gtx 10", "gt 1030", "rx 5", "rx 4"]:
			if k in name_l: recommended = 3
	elif kind == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		recommended = 3 if "apple" in name_l else 1
	else:
		recommended = 0

## Whether this machine can do what a graphics option switches on. Options it cannot do are not shown.
func offers(key: String) -> bool:
	match key:
		"auto_scale": return not is_mobile          # always on there
		"mirror": return not is_mobile              # draws the city a second time
		"reflections", "ao": return renderer == "forward_plus"
		"gi", "volumetric": return renderer == "forward_plus" and atomics
	return true

## Global illumination and volumetric fog count in shared pictures. Without that the engine stops (seen on a virtual Mac).
func _atomics() -> bool:
	var rd := RenderingServer.get_rendering_device()
	return rd != null and rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R32_UINT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_ATOMIC_BIT)

func load_cfg() -> void:
	var c := _read_cfg(PATH)
	if c == null:                       # missing or damaged: the copy from the change before
		if FileAccess.file_exists(PATH): DirAccess.rename_absolute(PATH, PATH + ".old")
		c = _read_cfg(PATH + ".bak")
	if c:
		for k in DEFAULTS:
			var x: Variant = c.get_value("settings", k, DEFAULTS[k])
			if typeof(x) in [TYPE_INT, TYPE_FLOAT] and typeof(DEFAULTS[k]) in [TYPE_INT, TYPE_FLOAT]:
				v[k] = type_convert(x, typeof(DEFAULTS[k]))
			elif typeof(x) == typeof(DEFAULTS[k]):
				v[k] = x.duplicate(true) if x is Dictionary else x
		# before 0.6.0 one slider set both the traffic and the crowds
		if not c.has_section_key("settings", "traffic") and c.has_section_key("settings", "density"): v.traffic = v.density
	# an option newer than the file follows the preset the player had chosen
		for k in TABLE: if int(v.preset) in range(6) and not c.has_section_key("settings", k): v[k] = TABLE[k][int(v.preset)]
	_clean_binds()
	apply_binds()
	if int(v.preset) < 0:
		set_preset(recommended)

func _read_cfg(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path): return null
	var c := ConfigFile.new()
	return c if c.load(path) == OK and c.has_section("settings") else null

## Written to a second file first and then swapped, so that an interrupted write leaves the old settings.
func save_cfg() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("settings", k, v[k])
	var err := c.save(PATH + ".tmp")
	if err == OK:
		if _read_cfg(PATH): DirAccess.copy_absolute(PATH, PATH + ".bak")
		err = DirAccess.rename_absolute(PATH + ".tmp", PATH)
	if err != OK: push_warning("Settings could not be saved: %s" % error_string(err))

func set_preset(i: int) -> void:
	v.preset = i
	if i < 6:
		for k in TABLE: v[k] = TABLE[k][i]
	changed.emit()

func put(key: String, value: Variant) -> void:
	v[key] = type_convert(value, typeof(DEFAULTS[key]))
	if key in TABLE: v.preset = 6
	if key == "language": _load_language()
	if key == "window": _sized = false
	apply_window()
	save_cfg()
	changed.emit()

func apply_window() -> void:
	if DisplayServer.get_name() != "headless":
		if not is_mobile:
			var m := DisplayServer.WINDOW_MODE_FULLSCREEN if v.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
			if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != bool(v.fullscreen):
				DisplayServer.window_set_mode(m)
			if not _sized and not v.fullscreen and int(v.window) > 0:
				var w: Vector2i = WINDOWS[clampi(int(v.window), 1, WINDOWS.size() - 1)]
				var area := DisplayServer.screen_get_usable_rect()
				w = w.min(area.size) if area.size.x > 0 else w
				DisplayServer.window_set_size(w)
				DisplayServer.window_set_position(area.position + (area.size - w) / 2)
			_sized = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = [0, 30, 60, 120, 144][clampi(int(v.fps_cap), 0, 4)]
	if is_mobile and Engine.max_fps == 0: Engine.max_fps = 60
	for b in [["Master", "vol_master"], ["Music", "vol_music"], ["SFX", "vol_sfx"], ["Ambient", "vol_ambient"], ["UI", "vol_ui"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v[b[1]])))
	get_tree().root.content_scale_factor = clampf(v.text_scale, 0.8, 1.4)

func apply_viewport(vp: Viewport) -> void:
	var fwd := renderer == "forward_plus"
	vp.scaling_3d_scale = clampf(float(v.scale) * dynamic_scale, 0.4, 1.0)
	# FSR 1 turned small far windows into blobs below full resolution. FSR 2 rebuilds them from earlier frames
	# and does its own anti-aliasing, so it takes the place of TAA. Cheaper presets use a plain bilinear stretch.
	var fsr2: bool = fwd and v.aa == 2 and v.scale < 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if fsr2 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.use_taa = fwd and v.aa == 2 and not fsr2
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if v.aa >= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = Viewport.MSAA_2X if not fwd and v.aa == 2 else Viewport.MSAA_DISABLED
	vp.mesh_lod_threshold = [3.0, 2.0, 1.4, 1.0, 1.0][clampi(int(v.shadows), 0, 4)]
	vp.texture_mipmap_bias = [1.5, 0.5, 0.0][clampi(int(v.textures), 0, 2)]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048, 4096, 8192][clampi(int(v.shadows), 0, 4)], true)

## Frame-time driven resolution, always on phones and on request elsewhere: keeps the device cool and the frame rate steady.
func _process(dt: float) -> void:
	if not (is_mobile or v.auto_scale):
		if dynamic_scale != 1.0:
			dynamic_scale = 1.0
			get_viewport().scaling_3d_scale = clampf(float(v.scale), 0.4, 1.0)
		return
	if get_tree().paused: return
	var target := 1.0 / clampf(Engine.max_fps if Engine.max_fps > 0 else 60, 30.0, 60.0)
	_slow = lerpf(_slow, dt, 0.05)
	var want := dynamic_scale
	if _slow > target * 1.25: want = maxf(0.6, dynamic_scale - 0.05)
	elif _slow < target * 1.04: want = minf(1.0, dynamic_scale + 0.02)
	if absf(want - dynamic_scale) > 0.001 and Engine.get_process_frames() % 45 == 0:
		dynamic_scale = want
		get_viewport().scaling_3d_scale = clampf(float(v.scale) * dynamic_scale, 0.4, 1.0)

func touch_ui() -> bool:
	return is_mobile or bool(v.touch_force)

func _load_language() -> void:
	var loc: String = v.language if v.language != "" else OS.get_locale_language()
	var f := FileAccess.open("res://assets/i18n/bg.json", FileAccess.READ)
	if f and TranslationServer.get_translation_object("bg") == null:
		var t := Translation.new()
		t.locale = "bg"
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d: t.add_message(k, d[k])
		TranslationServer.add_translation(t)
	TranslationServer.set_locale("bg" if loc == "bg" else "en")

## Default keys and gamepad buttons. Any of them can be changed in Settings, Controls.
const KEYS := {
	"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "run": [KEY_SHIFT], "sprint": [KEY_Q], "interact": [KEY_E], "vehicle": [KEY_F], "phone": [KEY_TAB, KEY_P],
	"camera": [KEY_V], "horn": [KEY_H], "lights": [KEY_L], "pause": [KEY_ESCAPE], "map": [KEY_M], "reset_car": [KEY_R], "photo": [KEY_C],
	"crouch": [KEY_CTRL, KEY_X], "signal_l": [KEY_COMMA], "signal_r": [KEY_PERIOD],
}
const PADS := {
	"jump": JOY_BUTTON_A, "run": JOY_BUTTON_LEFT_STICK, "sprint": JOY_BUTTON_LEFT_SHOULDER, "interact": JOY_BUTTON_X, "vehicle": JOY_BUTTON_Y, "phone": JOY_BUTTON_DPAD_UP,
	"camera": JOY_BUTTON_BACK, "horn": JOY_BUTTON_RIGHT_STICK, "lights": JOY_BUTTON_DPAD_DOWN, "pause": JOY_BUTTON_START, "map": JOY_BUTTON_DPAD_RIGHT,
	"reset_car": JOY_BUTTON_DPAD_LEFT, "photo": JOY_BUTTON_RIGHT_SHOULDER, "crouch": JOY_BUTTON_B, "signal_l": JOY_BUTTON_LEFT_SHOULDER, "signal_r": JOY_BUTTON_RIGHT_SHOULDER,
}
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "▲", JOY_BUTTON_DPAD_DOWN: "▼", JOY_BUTTON_DPAD_LEFT: "◄", JOY_BUTTON_DPAD_RIGHT: "►"}
const ON_FOOT := ["run", "sprint", "crouch", "photo", "interact"]
const IN_CAR := ["horn", "lights", "reset_car", "signal_l", "signal_r"]

func _setup_input() -> void:
	var X := {"fwd": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"look_l": [JOY_AXIS_RIGHT_X, -1.0], "look_r": [JOY_AXIS_RIGHT_X, 1.0], "look_u": [JOY_AXIS_RIGHT_Y, -1.0], "look_d": [JOY_AXIS_RIGHT_Y, 1.0],
		"gas": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for a in KEYS.keys() + X.keys():
		if not InputMap.has_action(a): InputMap.add_action(a, 0.15)
	for a in X:
		var e := InputEventJoypadMotion.new()
		e.axis = X[a][0]
		e.axis_value = X[a][1]
		InputMap.action_add_event(a, e)
	apply_binds()

## The keys in use for an action, first one shown in prompts.
func keys_of(a: String) -> Array: return [int(v.binds[a])] if v.binds.has(a) else KEYS[a]
func pad_of(a: String) -> int: return int(v.binds["pad/" + a]) if v.binds.has("pad/" + a) else int(PADS.get(a, -1))

func apply_binds() -> void:
	for a in KEYS:
		for e in InputMap.action_get_events(a):
			if e is InputEventKey or e is InputEventJoypadButton: InputMap.action_erase_event(a, e)
		for k in keys_of(a):
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if pad_of(a) >= 0:
			var e := InputEventJoypadButton.new()
			e.button_index = pad_of(a)
			InputMap.action_add_event(a, e)

## Gives an action a new key or button. Whoever had it before gets the old one, so nothing is left without a control.
func bind(a: String, code: int, pad := false) -> bool:
	if a == "pause" and not pad or not KEYS.has(a) or (pad and not PADS.has(a)): return false
	if not pad and code == KEY_ESCAPE: return false
	var old: int = pad_of(a) if pad else int(keys_of(a)[0])
	for b in KEYS:
		if b == a or (pad and not PADS.has(b)): continue
		if (a in ON_FOOT and b in IN_CAR) or (a in IN_CAR and b in ON_FOOT): continue      # never used at the same time
		if (pad and pad_of(b) == code) or (not pad and code in keys_of(b)):
			if not pad and keys_of(b).size() > 1 and keys_of(b)[0] != code: v.binds[b] = keys_of(b)[0]
			else: v.binds[("pad/" if pad else "") + b] = old
	v.binds[("pad/" if pad else "") + a] = code
	apply_binds()
	save_cfg()
	changed.emit()
	return true

func reset_binds() -> void:
	v.binds = {}
	apply_binds()
	save_cfg()
	changed.emit()

func _clean_binds() -> void:
	for k: Variant in v.binds.keys():
		var a := String(k).trim_prefix("pad/")
		if not k is String or not KEYS.has(a) or not typeof(v.binds[k]) in [TYPE_INT, TYPE_FLOAT] or a == "pause" and k == a: v.binds.erase(k)

func key_name(a: String) -> String:
	var k: int = keys_of(a)[0]
	var shown := DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" and not is_mobile else k
	return OS.get_keycode_string(shown if shown != 0 else k)

func pad_name(a: String) -> String: return PAD_NAMES.get(pad_of(a), str(pad_of(a)) if pad_of(a) >= 0 else "–")

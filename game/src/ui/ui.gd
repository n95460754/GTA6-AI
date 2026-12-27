class_name UI
extends RefCounted
## Shared look: ink panels, coral accent, one type scale. All widgets are focusable for keyboard and pads.
const INK := Color(0.045, 0.055, 0.075)
const SAND := Color(0.965, 0.93, 0.87)
const MUTE := Color(0.70, 0.71, 0.74)
const CORAL := Color(1.0, 0.45, 0.32)
const SUN := Color(1.0, 0.74, 0.36)
const TEAL := Color(0.25, 0.78, 0.76)
static var _theme: Theme

static func font(n: String) -> Font: return load("res://assets/fonts/%s.ttf" % n)

static func box(c: Color, r := 6, pad := 0, border := 0, bc := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	s.set_border_width_all(border)
	s.border_color = bc
	return s

static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new()
	t.default_font = font("Inter_400")
	t.default_font_size = 16
	for c in ["Label", "RichTextLabel"]: t.set_color("font_color", c, SAND)
	var clear := box(Color(1, 1, 1, 0.0), 4, 10)
	for c in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", c, box(Color(1, 1, 1, 0.055), 5, 10))
		t.set_stylebox("hover", c, box(Color(1, 1, 1, 0.12), 5, 10))
		t.set_stylebox("pressed", c, box(CORAL, 5, 10))
		t.set_stylebox("hover_pressed", c, box(CORAL, 5, 10))
		t.set_stylebox("disabled", c, box(Color(1, 1, 1, 0.02), 5, 10))
		t.set_stylebox("focus", c, box(Color.TRANSPARENT, 5, 10, 2, SUN))
		t.set_color("font_color", c, SAND)
		t.set_color("font_hover_color", c, Color.WHITE)
		t.set_color("font_pressed_color", c, INK)
		t.set_color("font_focus_color", c, Color.WHITE)
		t.set_color("font_disabled_color", c, Color(0.6, 0.6, 0.62, 0.6))
	t.set_stylebox("normal", "Flat", clear)
	t.set_stylebox("panel", "PanelContainer", box(Color(INK, 0.90), 8, 18))
	t.set_stylebox("panel", "PopupMenu", box(INK, 6, 8, 1, Color(1, 1, 1, 0.15)))
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.16), 3, 3))
	t.set_stylebox("grabber_area", "HSlider", box(CORAL, 3, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(SUN, 3, 3))
	t.set_stylebox("focus", "HSlider", box(Color.TRANSPARENT, 5, 0, 2, SUN))
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.14), 3))
	t.set_stylebox("fill", "ProgressBar", box(CORAL, 3))
	_theme = t
	return t

static func label(text: String, size := 16, col := SAND, f := "Inter_400") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_override("font", font(f))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## Label readable over any scenery.
static func over(text: String, size := 16, col := SAND, f := "Inter_700") -> Label:
	var l := label(text, size, col, f)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 5)
	return l

static func button(text: String, fn: Callable, w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(w, 42)
	b.pressed.connect(func() -> void:
		Audio.ui("ui_ok", -10)
		fn.call())
	b.focus_entered.connect(func() -> void: Audio.ui("ui_move", -18))
	b.mouse_entered.connect(func() -> void: if not b.disabled and b.focus_mode != Control.FOCUS_NONE: b.grab_focus())
	return b

static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

static func root(theme_parent: Node) -> Control:
	var c := Control.new()
	c.theme = theme()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_parent.add_child(c)
	full(c)
	return c

static func vbox(gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v
static func hbox(gap := 8) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v

static func pad(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	for q in [["left", l], ["top", t], ["right", r], ["bottom", b]]: m.add_theme_constant_override("margin_" + q[0], q[1])
	m.add_child(c)
	return m

static func scroll(c: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(c)
	return s

static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func focus_first(n: Node) -> void:
	for c in n.find_children("*", "Button", true, false):
		if c.is_visible_in_tree() and not c.disabled:
			c.grab_focus()
			return

## Extra margins for notches and rounded phone corners, in canvas units.
static func safe(vp: Viewport) -> Vector4:
	if not Settings.is_mobile: return Vector4.ZERO
	var a := DisplayServer.get_display_safe_area()
	var s := DisplayServer.window_get_size()
	var k := vp.get_visible_rect().size.x / maxf(1.0, s.x)
	return Vector4(a.position.x, a.position.y, s.x - a.end.x, s.y - a.end.y) * k

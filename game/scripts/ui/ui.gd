class_name UI
## 介面共用的字型、顏色與元件。
const INK := Color("14122a")
const PAPER := Color("fff3dc")
const GOLD := Color("ffd48a")
const RED := Color("de3a40")
const DIM := Color(1, 1, 1, 0.62)
static var _sans: Font
static var _bold: Font
static var _serif: Font
static func _var(path: String, w: int) -> Font: var f := FontVariation.new(); f.base_font = load(path); f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; return f
static func font() -> Font:
	if _sans == null: _sans = _var("res://assets/fonts/NotoSansTC.ttf", 500)
	return _sans
static func bold() -> Font:
	if _bold == null: _bold = _var("res://assets/fonts/NotoSansTC.ttf", 800)
	return _bold
static func serif() -> Font:
	if _serif == null: _serif = load("res://assets/fonts/NotoSerifTC.ttf")
	return _serif
static func box(c: Color, r := 10, border := Color.TRANSPARENT, bw := 0, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.border_color = border; s.set_border_width_all(bw); s.set_content_margin_all(pad); s.anti_aliasing = true; return s
static func label(t: String, size := 18, c := PAPER, f: Font = null, shadow := true) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else font()); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if shadow: l.add_theme_color_override("font_outline_color", Color(INK, 0.85)); l.add_theme_constant_override("outline_size", maxi(4, size / 4))
	return l
static func button(t: String, call: Callable, size := 20, w := 260.0, main := false) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, size * 2.3); b.add_theme_font_override("font", bold()); b.add_theme_font_size_override("font_size", size); var base := RED if main else Color("2c2950")
	b.add_theme_stylebox_override("normal", box(Color(base, 0.95), 8, Color(1, 1, 1, 0.14), 1, 10)); b.add_theme_stylebox_override("hover", box(base.lightened(0.14), 8, GOLD, 2, 10)); b.add_theme_stylebox_override("pressed", box(base.darkened(0.2), 8, GOLD, 2, 10)); b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 8, GOLD, 2, 10)); b.add_theme_stylebox_override("disabled", box(Color(0.16, 0.15, 0.26, 0.8), 8, Color(1, 1, 1, 0.06), 1, 10))
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(k, PAPER)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35)); b.pressed.connect(func(): Sfx.play("ui", -8.0); call.call()); b.mouse_entered.connect(func(): Sfx.play("tick", -18.0)); return b
static func panel(c := Color("1b1838"), pad := 22) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(Color(c, 0.95), 14, Color(1, 0.83, 0.54, 0.35), 2, pad)); return p
static func column(gap := 10) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", gap); return v
static func row(gap := 10) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", gap); return v
static func field(t: String, hint: String, w := 260.0) -> LineEdit:
	var e := LineEdit.new(); e.text = t; e.placeholder_text = hint; e.custom_minimum_size = Vector2(w, 44); e.add_theme_font_override("font", font()); e.add_theme_font_size_override("font_size", 19); e.add_theme_color_override("font_color", PAPER); e.add_theme_stylebox_override("normal", box(Color("100e22"), 8, Color(1, 1, 1, 0.18), 1, 10)); e.add_theme_stylebox_override("focus", box(Color("100e22"), 8, GOLD, 2, 10)); return e
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func picture(path: String, size: Vector2) -> TextureRect: var t := TextureRect.new(); t.texture = load(path); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = size; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
## 小潔模型的表情
const FACES := {"normal": {}, "smile": {"mouth_smile": 0.9, "smile_eyes": 0.0}, "happy": {"smile_eyes": 1.0, "mouth_open": 0.7}, "worry": {"brow_worry": 1.0, "mouth_worry": 1.0}, "serious": {"brow_serious": 0.9, "mouth_serious": 1.0}, "surprised": {"brow_up": 1.0, "mouth_o": 1.0}}
static func face(m: MeshInstance3D, mood: String, blink := 0.0) -> void:
	var want: Dictionary = FACES.get(mood, {})
	for i in m.get_blend_shape_count(): var n: String = m.mesh.get_blend_shape_name(i); m.set_blend_shape_value(i, blink if n == "blink" else lerpf(m.get_blend_shape_value(i), want.get(n, 0.0), 0.35))

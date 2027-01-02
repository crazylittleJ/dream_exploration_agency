extends Control
## 招式圖像：圖片加上冷卻遮罩。圖片由 tools/art/icons.py 產生，放在 assets/icons/招式代號.svg。
const MASK := "shader_type canvas_item; uniform float gray = 0.0; uniform float flash = 0.0; void fragment() { vec2 q = abs(UV - 0.5) - vec2(0.5 - 0.19); float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.19; float w = fwidth(d); vec4 c = texture(TEXTURE, UV); float l = dot(c.rgb, vec3(0.3, 0.59, 0.11)); c.rgb = mix(c.rgb, vec3(l * 0.62 + 0.02, l * 0.60 + 0.02, l * 0.72 + 0.05), gray); c.rgb += flash * 0.55; c.a *= 1.0 - smoothstep(-w, w, d); COLOR = c; }"
static var _shader: Shader
var id := ""
var key := ""
var cd := 0.0                      ## 剩餘比例 0..1
var left := 0.0                    ## 剩餘秒數
var dim := false
var _pic: TextureRect
var _top: Control                  ## 畫在圖片上面的遮罩、秒數與按鍵
var _ready_t := 1.0                ## 冷卻剛好時閃一下
var _was := 0.0
static func picture(skill: String) -> Texture2D: var p := "res://assets/icons/%s.svg" % skill; return load(p) if ResourceLoader.exists(p) else null
func _init(skill := "", k := "", s := 62.0) -> void: id = skill; key = k; custom_minimum_size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	if _shader == null: _shader = Shader.new(); _shader.code = MASK
	if id != "":
		_pic = TextureRect.new(); _pic.texture = picture(id); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pic.set_anchors_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = _shader; _pic.material = m; add_child(_pic)
	_top = Control.new(); _top.mouse_filter = Control.MOUSE_FILTER_IGNORE; _top.set_anchors_preset(Control.PRESET_FULL_RECT); _top.draw.connect(_over); add_child(_top)
func _process(dt: float) -> void:
	if _pic == null: return
	_ready_t = 0.0 if _was > 0.0 and cd <= 0.0 else minf(_ready_t + dt * 4.0, 1.0); _was = cd
	var m: ShaderMaterial = _pic.material; m.set_shader_parameter("gray", 1.0 if dim else (0.55 if cd > 0.0 else 0.0)); m.set_shader_parameter("flash", (1.0 - _ready_t) if id not in ["slash", "shot", "icicle", "fireball"] else 0.0); _top.queue_redraw()
func _draw() -> void:             # 空格
	if id == "": var g := StyleBoxFlat.new(); g.bg_color = Color(0.08, 0.07, 0.16, 0.6); g.set_corner_radius_all(int(size.y * 0.19)); g.border_color = Color(1, 1, 1, 0.12); g.set_border_width_all(2); draw_style_box(g, Rect2(Vector2.ZERO, size))
func _over() -> void:
	if id == "": return
	var s := size; var r := minf(s.x, s.y); var T := _top; var c := SkillDB.color(id) if SkillDB.ALL.has(id) else Color("8fe6c8"); var e := StyleBoxFlat.new(); e.draw_center = false; e.set_corner_radius_all(int(r * 0.19)); e.border_color = Color(c.lightened(0.2), 0.95 if cd <= 0.0 and not dim else 0.35); e.set_border_width_all(int(maxf(2, r * 0.04)))
	if cd > 0.0:
		var m := s / 2; var R := r * 0.72; var pts := PackedVector2Array([m]); for i in 33: var a := -PI / 2 - TAU * cd * i / 32.0; pts.append((m + Vector2(cos(a), sin(a)) * R).clamp(Vector2(3, 3), s - Vector2(3, 3)))
		if cd > 0.02: T.draw_colored_polygon(pts, Color(0.03, 0.02, 0.09, 0.62))
		if left > 0.95: var n := str(ceili(left)); var q := UI.bold(); var qs := int(r * 0.36); var qw := q.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs).x; T.draw_string_outline(q, Vector2((s.x - qw) / 2, s.y / 2 + qs * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs, 8, UI.INK); T.draw_string(q, Vector2((s.x - qw) / 2, s.y / 2 + qs * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs, Color.WHITE)
	T.draw_style_box(e, Rect2(Vector2.ZERO, s))
	if key != "": var kf := UI.bold(); var ks := 13; var kw := kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x; var kr := Rect2(Vector2((s.x - kw) / 2 - 6, s.y - 9), Vector2(kw + 12, 18)); var kb := UI.box(Color("fff3dc"), 5, UI.INK, 1, 0); T.draw_style_box(kb, kr); T.draw_string(kf, kr.position + Vector2(6, 14), key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, UI.INK)

extends Control
## 技能圖示：一個字加上冷卻遮罩。
var id := ""
var key := ""
var cd := 0.0                      ## 剩餘比例 0..1
var left := 0.0                    ## 剩餘秒數
var dim := false
var glyph := ""
func _init(skill := "", k := "", s := 62.0) -> void: id = skill; key = k; custom_minimum_size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	var s := size; var c := SkillDB.color(id) if id != "" else Color(1, 1, 1, 0.2); var r := minf(s.x, s.y); var g := StyleBoxFlat.new(); g.bg_color = Color("1a1736").lerp(c, 0.20) if id != "" else Color(0.08, 0.07, 0.16, 0.6); g.set_corner_radius_all(int(r * 0.2)); g.border_color = Color(c, 0.9 if id != "" and cd <= 0.0 and not dim else 0.35); g.set_border_width_all(int(maxf(2, r * 0.04))); draw_style_box(g, Rect2(Vector2.ZERO, s))
	if id == "": return
	var f := UI.serif(); var fs := int(r * 0.56); var t: String = glyph if glyph != "" else SkillDB.ALL[id].get("glyph", "？"); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var at := Vector2((s.x - w) / 2, s.y / 2 + fs * 0.36); var col := c.lightened(0.45) if cd <= 0.0 and not dim else Color(1, 1, 1, 0.35)
	draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(r * 0.10), Color(UI.INK, 0.9)); draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if cd > 0.0:
		var m := s / 2; var R := r * 0.72; var pts := PackedVector2Array([m]); for i in 33: var a := -PI / 2 - TAU * cd * i / 32.0; pts.append((m + Vector2(cos(a), sin(a)) * R).clamp(Vector2(3, 3), s - Vector2(3, 3)))
		if cd > 0.02: draw_colored_polygon(pts, Color(0.03, 0.02, 0.09, 0.62))
		if left > 0.95: var n := str(ceili(left)); var q := UI.bold(); var qs := int(r * 0.36); var qw := q.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs).x; draw_string_outline(q, Vector2((s.x - qw) / 2, s.y / 2 + qs * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs, 8, UI.INK); draw_string(q, Vector2((s.x - qw) / 2, s.y / 2 + qs * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, qs, Color.WHITE)
	if key != "": var kf := UI.bold(); var ks := 13; var kw := kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x; var kr := Rect2(Vector2((s.x - kw) / 2 - 6, s.y - 9), Vector2(kw + 12, 18)); var kb := UI.box(Color("fff3dc"), 5, UI.INK, 1, 0); draw_style_box(kb, kr); draw_string(kf, kr.position + Vector2(6, 14), key, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, UI.INK)

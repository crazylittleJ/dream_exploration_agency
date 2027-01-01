extends Control
## 血條／能量條，帶延遲的受傷殘影。
var value := 1.0
var color := Color("ff6b74")
var slow := 1.0
var ticks := 0
func _init(c := Color("ff6b74"), s := Vector2(220, 16)) -> void: color = c; custom_minimum_size = s; mouse_filter = Control.MOUSE_FILTER_IGNORE
func put(v: float) -> void: v = clampf(v, 0.0, 1.0); if absf(v - value) > 0.001 or absf(slow - value) > 0.001: value = v; slow = value if slow < value else move_toward(slow, value, get_process_delta_time() * 0.5); queue_redraw()
func _draw() -> void:
	var r := int(size.y * 0.35); draw_style_box(UI.box(Color(0.06, 0.05, 0.14, 0.88), r, Color(1, 1, 1, 0.22), 1, 0), Rect2(Vector2.ZERO, size)); var w := size.x - 4; var h := size.y - 4
	if slow > value: draw_style_box(UI.box(Color(1, 0.95, 0.8, 0.7), r, Color.TRANSPARENT, 0, 0), Rect2(2, 2, w * slow, h))
	if value > 0.005: draw_style_box(UI.box(color, r, Color.TRANSPARENT, 0, 0), Rect2(2, 2, maxf(w * value, h * 0.6), h)); draw_rect(Rect2(4, 3, maxf(w * value - 4, 0), h * 0.32), Color(1, 1, 1, 0.22))
	for i in range(1, ticks): draw_line(Vector2(size.x * i / ticks, 2), Vector2(size.x * i / ticks, size.y - 2), Color(0, 0, 0, 0.35), 1.0)

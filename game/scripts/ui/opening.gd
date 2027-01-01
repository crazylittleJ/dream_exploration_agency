extends Control
## 開場動畫。按任意鍵跳過。
var _v: VideoStreamPlayer
var _hint: Label
var _armed := 0.0
func _ready() -> void:
	UI.full(self); var b := ColorRect.new(); b.color = Color.BLACK; UI.full(b); add_child(b); Sfx.music("")
	_v = VideoStreamPlayer.new(); _v.stream = load("res://assets/video/opening.ogv"); _v.expand = true; _v.bus = "Music"; UI.full(_v); add_child(_v); _v.finished.connect(_end); _v.play()
	_hint = UI.label("按任意鍵跳過", 16, UI.DIM); _hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); _hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN; _hint.grow_vertical = Control.GROW_DIRECTION_BEGIN; _hint.offset_right = -24; _hint.offset_bottom = -18; add_child(_hint)
func _process(dt: float) -> void: _armed += dt
func _input(e: InputEvent) -> void:
	if _armed > 0.4 and e.is_pressed() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton): get_viewport().set_input_as_handled(); _end()
func _end() -> void:
	if _armed < 0.0: return
	_armed = -999.0; _v.stop(); Prefs.seen_opening = true; Prefs.save(); Game.to_menu.call_deferred()

extends Node
## 玩家輸入：鍵盤滑鼠與手把。機器人（dev/bot.gd）提供同樣的欄位。
var move := Vector2.ZERO
var aim := Vector3.ZERO
var use := false
var world: Node
var pad := false
const SKILL_KEYS := ["左鍵", "右鍵", "Q", "E", "R", "C"]
const PAD_KEYS := ["RT", "LT", "LB", "RB", "X", "Y"]

static func setup() -> void:
	var K := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "use": [KEY_F], "dash": [KEY_SPACE], "s2": [KEY_Q], "s3": [KEY_E], "s4": [KEY_R], "s5": [KEY_C], "pause": [KEY_ESCAPE]}
	var J := {"use": JOY_BUTTON_B, "dash": JOY_BUTTON_A, "s2": JOY_BUTTON_LEFT_SHOULDER, "s3": JOY_BUTTON_RIGHT_SHOULDER, "s4": JOY_BUTTON_X, "s5": JOY_BUTTON_Y, "pause": JOY_BUTTON_START}
	for a in K:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.35); for k in K[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if J.has(a): var b := InputEventJoypadButton.new(); b.button_index = J[a]; b.device = -1; InputMap.action_add_event(a, b)
	for p in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]: var m := InputEventJoypadMotion.new(); m.axis = p[1]; m.axis_value = p[2]; m.device = -1; InputMap.action_add_event(p[0], m)
	for p in [["s0", MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT], ["s1", MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT]]:
		if InputMap.has_action(p[0]): continue
		InputMap.add_action(p[0], 0.4); var m := InputEventMouseButton.new(); m.button_index = p[1]; InputMap.action_add_event(p[0], m); var t := InputEventJoypadMotion.new(); t.axis = p[2]; t.axis_value = 1.0; t.device = -1; InputMap.action_add_event(p[0], t)

func _ready() -> void: setup()
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): pad = true
	elif e is InputEventMouseMotion or e is InputEventKey or e is InputEventMouseButton: pad = false
func _process(_d: float) -> void:
	var a: Avatar = world.local; if a == null or not is_instance_valid(a): return
	if world.menu_open(): move = Vector2.ZERO; use = false; return
	move = Input.get_vector("left", "right", "up", "down"); use = Input.is_action_pressed("use")
	if pad:
		var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); var d := Vector3(s.x, 0, s.y) if s.length() > 0.3 else (Vector3(move.x, 0, move.y) if move.length() > 0.3 else a.forward())
		var near: Unit = world.nearest_enemy(a.global_position, 13.0, d.normalized(), 0.85); aim = near.global_position if near else a.global_position + d.normalized() * 7.0
	else:
		var cam: Camera3D = world.rig.cam; var m := get_viewport().get_mouse_position(); var o := cam.project_ray_origin(m); var n := cam.project_ray_normal(m); var y := a.global_position.y + 0.9; if n.y < -0.01: aim = o + n * ((y - o.y) / n.y); aim.y = a.global_position.y
	for i in 6: if Input.is_action_pressed("s%d" % i) and (i == 0 or i == 1 or Input.is_action_just_pressed("s%d" % i)): a.try_cast(i)
	if Input.is_action_just_pressed("dash"): a.try_dash()
	if Input.is_action_just_pressed("use"): world.use_pressed()

class_name Passenger
extends Unit
## 列車上的乘客。真的要檢票（按住互動），冒充的要攻擊拆穿。
enum { EMPTY, WAIT, CLEARED, EXPOSED, SCARED }
const PUNCH := 1.3                ## 檢票所需秒數
const BRUISE := 34.0              ## 累積多少攻擊才算出手，避免誤傷
const CALM_RANGE := 3.5           ## 影子離乘客這麼近時，攻擊不會算在乘客身上
var state := EMPTY
var level := 0.0                  ## 檢票進度
var turn := 0                     ## 第幾次入座。晚到的舊快照編號對不上就忽略
var fake := false                 ## 只有房主知道
var looks := {}
var verb := "按住　檢票（冒充者請直接攻擊）"
var _hurt := 0.0
var _calm := 0.0
var _look: Node3D
var _head: Node3D
var _bar: MeshInstance3D
var _gone := 0.0
func _init() -> void: team = 2; radius = 0.5; height = 1.5; hp = 1.0; max_hp = 1.0
func _ready() -> void: collision_layer = 0; collision_mask = 0; _bar = Fx.disc_mesh(0.95, "warn", Color("ffd48a")); _bar.position.y = 0.08; _bar.visible = false; add_child(_bar)

## 換上外觀，等待分辨
func seat(l: Dictionary, n: int) -> void:
	looks = l; turn = n; state = WAIT; level = 0.0; _hurt = 0.0; _gone = 0.0; if _look: _look.queue_free()
	_look = Node3D.new(); _look.position = Vector3(0, 0.0, 0.12); add_child(_look); _look.add_child(Kit.make("Train/pass_body", Vector3(0, 0.06, 0))); _head = Node3D.new(); _head.position = Vector3(0, 1.26, 0.0); _look.add_child(_head); _head.add_child(Kit.make("Train/pass_head"))
	if l.get("hat", false): _head.add_child(Kit.make("Train/pass_hat"))
	if l.get("scarf", "") != "": _look.add_child(Kit.make("Train/scarf_" + l.scarf, Vector3(0, 0.06, 0)))
	if l.get("bag", false): _look.add_child(Kit.make("Train/pass_case", Vector3(1.05, 0, 0.35), -14))
func _process(dt: float) -> void:
	_bar.visible = state == WAIT and level > 0.01; (_bar.material_override as ShaderMaterial).set_shader_parameter("t", level)
	if state == WAIT and _head:
		var goal := 0.35 * sin(Time.get_ticks_msec() * 0.0004 + global_position.x * 3.0 + global_position.z); var a: Unit = world.local
		if looks.get("stare", false) and a and is_instance_valid(a) and Combat.flat(a, global_position) < 13.0: var d := a.global_position - global_position; goal = clampf(atan2(d.x, d.z), -2.4, 2.4)
		_head.rotation.y = lerp_angle(_head.rotation.y, goal, 1.0 - exp(-5.0 * dt)); if _calm > 0.0: _look.position.x = 0.05 * sin(Time.get_ticks_msec() * 0.06)
		else: _look.position.x = 0.0
	elif _gone > 0.0 and _look: _gone += dt; _look.position.y += dt * 0.5; _look.scale = Vector3.ONE * maxf(1.0 - _gone * (0.9 if state == CLEARED else 2.4), 0.01); if _gone > 1.2: _look.queue_free(); _look = null; _gone = 0.0
func _physics_process(dt: float) -> void: _calm = maxf(_calm - dt, 0.0); if _calm <= 0.0: _hurt = maxf(_hurt - 25.0 * dt, 0.0)
# ---- 共用介面（world.gadgets）
func state_byte() -> int: return state | (turn & 15) << 4
func usable() -> bool: return state == WAIT
func apply_state(b: int, v: float) -> void:
	var s := b & 15; if b >> 4 != turn & 15 or state == EMPTY: return
	level = v; if s == state or s == EMPTY: return
	state = s; if s != WAIT: _leave()
func _leave() -> void:
	_gone = 0.01; var good := state == CLEARED; Fx.burst(world, center(), Color("ffd98f") if good else Color("a98bff"), 30, 4.0, 0.24, 0.8); Sfx.at("punch" if good else "glass", global_position, -2.0); if good: Fx.disc(world, global_position, 3.0, "shock", Color("ffd98f"), 0.6)
# ---- 房主
func hold(dt: float, who: int) -> void: level += dt / PUNCH; if level >= 1.0: level = 1.0; _settle(SCARED if fake else CLEARED, who)
func hurt(base: float, _type: String, src: int, _knock := Vector3.ZERO, _quiet := false) -> float:
	if state != WAIT or world.enemies().any(func(e): return e.hp > 0.0 and not e.untouchable() and e.state != Enemy.HIDE and Combat.flat(e, global_position) < CALM_RANGE): return 0.0
	_hurt += base; _calm = 1.6; Net.tell("nudge", [gadget_id()]); if _hurt >= BRUISE: _settle(EXPOSED if fake else SCARED, src)
	return 0.0
func _settle(s: int, who: int) -> void: state = s; _leave(); world.passenger_done(self, s, who)
func afflict(_w: String, _v: float, _t: float, _s := 0, _ty := "") -> void: pass
func heal(_v: float) -> float: return 0.0
func gadget_id() -> int: return world.gadgets.find(self)
func nudge() -> void: _calm = 1.0

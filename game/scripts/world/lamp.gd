extends Node3D
## 街燈。點亮後形成安全區：探員回復、影子變慢且受到更多傷害。
const RADIUS := 5.6
const KINDLE := 1.5               ## 一個人點亮所需秒數
var id := 0
var lit := false
var level := 0.0                  ## 點亮進度 0..1
var locked := false               ## 劇情用：不能被熄滅
var world: Node
var _glass_on: MeshInstance3D
var _glass_off: MeshInstance3D
var _light := OmniLight3D.new()
var _ring: MeshInstance3D
var _bar: MeshInstance3D
var _glow := 0.0
func _ready() -> void:
	add_child(Kit.make("Town/lamp", Vector3.ZERO, 0, 1.0, 0.0, false)); _glass_on = Kit.make("Town/lamp_on", Vector3.ZERO, 0, 1.0, 0.0, false); _glass_off = Kit.make("Town/lamp_off", Vector3.ZERO, 0, 1.0, 0.0, false); add_child(_glass_on); add_child(_glass_off)
	_light.position.y = 3.0; _light.light_color = Color("ffa03e"); _light.omni_range = RADIUS * 1.75; _light.omni_attenuation = 0.8; _light.light_energy = 0.0; add_child(_light); _ring = Fx.disc_mesh(RADIUS, "border", Color("ffcf8a")); _ring.position.y = 0.06; add_child(_ring)
	_bar = Fx.disc_mesh(0.95, "warn", Color("ffd48a")); _bar.position.y = 0.08; add_child(_bar)
	var b := StaticBody3D.new(); b.collision_layer = 2; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.25; s.height = 2.0; c.shape = s; c.position.y = 1.0; b.add_child(c); add_child(b); _refresh()
func _process(dt: float) -> void:
	_glow = lerpf(_glow, 1.0 if lit else 0.0, 1.0 - exp(-6.0 * dt)); _light.light_energy = _glow * (2.9 + 0.12 * sin(Time.get_ticks_msec() * 0.004 + id)); _light.visible = _glow > 0.02
	(_ring.material_override as ShaderMaterial).set_shader_parameter("alpha", _glow * 0.9); _bar.visible = level > 0.01 and level < 0.99; (_bar.material_override as ShaderMaterial).set_shader_parameter("t", level)
func _refresh() -> void: _glass_on.visible = lit; _glass_off.visible = not lit
## 收到最新狀態（所有人）
func apply(l: bool, v: float) -> void:
	level = v
	if l == lit: return
	lit = l; _refresh(); Fx.burst(world, global_position + Vector3(0, 3, 0), Color("ffc46b") if lit else Color("6a5cff"), 20, 3.0, 0.22, 0.7); Sfx.at("lamp_on" if lit else "lamp_off", global_position, -2.0)
	if lit: Fx.disc(world, global_position, RADIUS, "shock", Color("ffc77d"), 0.7)
# ---- 共用介面（world.gadgets）
var verb := "按住　點亮街燈"
func state_byte() -> int: return 1 if lit else 0
func apply_state(s: int, v: float) -> void: apply(s == 1, v)
func usable() -> bool: return not lit and visible
func hold(dt: float, who: int) -> void: kindle(dt / KINDLE, who)
# ---- 房主
func kindle(v: float, who: int) -> void:
	if lit: level = minf(level + v, 1.0); return
	level += v; if level >= 1.0: apply(true, 1.0); world.lamp_changed(self, who)
func snuff(v: float) -> void:
	if not lit or locked: return
	level -= v; if level <= 0.0: apply(false, 0.0); world.lamp_changed(self, 0)
func darken() -> void: apply(false, 0.0); world.lamp_changed(self, 0)

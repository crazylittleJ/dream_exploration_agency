class_name Unit
extends CharacterBody3D
## 所有會受傷的角色的共同基礎。血量與狀態只有房主會改，其他人從快照得知。
enum { BURN = 1, SLOW = 2, ROOT = 4, STUN = 8, SHIELD = 16, DOWN = 32, INVULN = 64, AWAY = 128, INTERACT = 256, LIT = 512 }
var uid := 0
var team := 0                     ## 0 探員，1 影子
var world: Node
var hp := 100.0
var max_hp := 100.0
var stats := {}
var radius := 0.42
var height := 1.6
var facing := 0.0                 ## 面向（弧度，0 = +Z）
var flags := 0
var buffs := {}                   ## 房主：狀態 → { t 剩餘秒數, v 強度, src, type }
var push := Vector3.ZERO          ## 擊退速度
var model: Node3D
var mats: Array[ShaderMaterial] = []
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var _flash := 0.0
var _flash_color := Color.WHITE

func has(f: int) -> bool: return flags & f != 0
func alive() -> bool: return hp > 0.0 and not has(DOWN) and not has(AWAY)
func center() -> Vector3: return global_position + Vector3(0, height * 0.55, 0)
func forward() -> Vector3: return Vector3(sin(facing), 0, cos(facing))

func setup_body(layer: int, mask: int) -> void:
	collision_layer = layer; collision_mask = mask; floor_snap_length = 0.5; floor_max_angle = deg_to_rad(50); safe_margin = 0.02
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = radius * 0.85; s.height = maxf(height, radius * 2.0 + 0.1); c.shape = s; c.position.y = s.height / 2; add_child(c)

func flash(c: Color, v := 0.85) -> void: _flash = v; _flash_color = c
func _update_flash(dt: float) -> void:
	if _flash <= 0.0 and mats.is_empty(): return
	_flash = maxf(_flash - dt * 5.0, 0.0); var c := _flash_color; c.a = _flash
	if c.a < 0.02:
		c = Color(1, 1, 1, 0)
		if has(BURN): c = Color(1.0, 0.45, 0.15, 0.18 + 0.12 * sin(Time.get_ticks_msec() * 0.02))
		elif has(ROOT) or has(SLOW): c = Color(0.5, 0.85, 1.0, 0.25)
	mats[0].set_shader_parameter("flash", c)
func set_fade(v: float) -> void: for m in mats: m.set_shader_parameter("fade", v)

# ------------------------------------------------------------------ 房主：傷害與狀態
## 回傳實際造成的傷害。
func hurt(base: float, type: String, src: int, knock := Vector3.ZERO, quiet := false) -> float:
	if not alive() or has(INVULN): return 0.0
	var d := Damage.compute(base, type, stats)
	if is_nan(d): push_error("傷害資料不正確：%s %s" % [base, type]); return 0.0
	d *= _taken_scale(src); hp = maxf(hp - d, 0.0); push += knock * _knock_scale()
	world.on_hurt(self, d, type, src, quiet)
	if hp <= 0.0: fell(src)
	return d
func _taken_scale(_src: int) -> float: return 1.0
func _knock_scale() -> float: return 1.0
func fell(_src: int) -> void: pass
func heal(v: float) -> float:
	if not alive(): return 0.0
	var b := hp; hp = minf(hp + v, max_hp); return hp - b
func afflict(what: String, v: float, t: float, src := 0, type := "") -> void:
	if t <= 0.0 or not alive(): return
	var o: Dictionary = buffs.get(what, {"t": 0.0, "v": 0.0}); buffs[what] = {"t": maxf(o.t, t), "v": maxf(o.v, v), "src": src, "type": type}
func buff(what: String) -> float: return buffs[what].v if buffs.has(what) else 0.0
func tick_buffs(dt: float) -> void:
	for k in buffs.keys():
		var b: Dictionary = buffs[k]; b.t -= dt
		if k == "burn": hurt(b.v * dt, b.type, b.src, Vector3.ZERO, true)
		if b.t <= 0.0: buffs.erase(k)
	flags = flags & ~(BURN | SLOW | ROOT | STUN | SHIELD | INVULN)
	for k in {"burn": BURN, "slow": SLOW, "root": ROOT, "stun": STUN, "shield": SHIELD, "invuln": INVULN}: if buffs.has(k): flags |= {"burn": BURN, "slow": SLOW, "root": ROOT, "stun": STUN, "shield": SHIELD, "invuln": INVULN}[k]
func speed_scale() -> float: return 0.0 if has(STUN) or has(ROOT) else 1.0 - buff("slow")

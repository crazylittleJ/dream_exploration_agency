extends Node3D
## 號誌橫樑：從車頭方向掃過整節貨車，只有缺口是安全的。會打到所有人，包括影子。看準時機也可以跳過去。
const SPEED := 13.0
const WARN := 1.7
var world: Node
var gap := 0.0
var wide := 3.6
var z0 := -99.0
var z1 := -50.0
var half := 6.5
var _t := 0.0
var _hit := {}
func _ready() -> void:
	for s in [[-half, gap - wide / 2], [gap + wide / 2, half]]:
		var w: float = s[1] - s[0]; if w < 0.3: continue
		var c: float = (s[0] + s[1]) / 2; Fx.lane(world, Vector3(c, 0, (z0 + z1) / 2), 0.0, w, z1 - z0 - 3.0, Color("ff5468"), WARN + 0.6); var n := int(ceil(w)); for i in n: add_child(Kit.make("Train/beam", Vector3(s[0] + w * (i + 0.5) / n, -0.42, 0), 0, 1.0, 0.0, false)); get_child(-1).scale.x = w / n
	for x in [gap - wide / 2, gap + wide / 2]: var l := OmniLight3D.new(); l.light_color = Color("7cffb0"); l.light_energy = 0.8; l.omni_range = 3.0; l.position = Vector3(x, 1.4, 0.4); add_child(l)
	position.z = z0; visible = false; Sfx.play("whistle", -7.0)
func _physics_process(dt: float) -> void:
	_t += dt; if _t < WARN: return
	visible = true; position.z += SPEED * dt; if Net.is_host(): for u: Unit in world.units.values(): if u.alive() and not _hit.has(u.uid) and absf(u.global_position.z - position.z) < 0.6 and absf(u.global_position.x - gap) > wide / 2 - u.radius * 0.4 and absf(u.global_position.x) < half + 0.5: _touch(u)
	if position.z > z1: queue_free()
func _touch(u: Unit) -> void:
	_hit[u.uid] = true
	if u is Avatar and u.airborne(): Net.tell("hopped", [u.uid])
	else: u.hurt(24.0 if u.team == 0 else 70.0, Damage.MELEE, 0, Vector3(0, 0, 13.0))

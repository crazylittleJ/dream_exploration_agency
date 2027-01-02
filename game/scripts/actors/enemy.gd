class_name Enemy
extends Unit
## 影子。AI 只在房主執行，其他人依快照播放。
enum { RISE, IDLE, MOVE, ATTACK, CAST2, CAST3, KNEEL, GUARD, HIDE }
const KINDS: Array[String] = ["dweller", "snuffer", "echo", "keeper", "faceless", "puncher", "mimic", "mask", "copy_vanguard", "copy_ranger", "copy_cryomancer", "copy_pyromancer", "collector"]   ## 快照用編號傳送，新敵人加在最後
var kind := ""
var info := {}
var state := RISE
var anim: AnimationPlayer
var clip := ""
var _t := 0.0                     ## 目前狀態經過的時間
var _cool := 0.6
var _path := PackedVector3Array()
var _pi := 0
var _repath := 0.0
var _target: Unit
var _struck := false
var _dir := Vector3.ZERO
var _seen_state := -1
var _gone := 0.0
var bar: MeshInstance3D
var _bubble: MeshInstance3D
var lamp_light: OmniLight3D
# Boss
var phase := 1
var _repair := 2.5
var _solid := false              ## 已經完全現形
var _dash := Vector3.ZERO         ## 突刺速度
var _dash_t := 0.0
var nameplate: Label3D
var _plan := ""
var _next := 2.5

func _init() -> void: team = 1

func setup(k: String) -> void:
	kind = k; info = EnemyDB.ALL[k]; radius = info.radius; height = info.height; max_hp = info.hp; hp = max_hp; stats = info.stats
	var r := Toon.spawn(info.model); model = r.root; mats = r.mats; model.scale = Vector3.ONE * info.scale; add_child(model); mats[0].set_shader_parameter("rim", Color(0.62, 0.45, 1.0, 0.75))
	anim = model.find_child("AnimationPlayer", true, false)
	for n in ["Idle", "Move", "Guard", "Run", "Closed"]: if anim.has_animation(n): anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	if k == "keeper":
		var at := BoneAttachment3D.new(); (model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(at); at.bone_name = "lamp"; lamp_light = OmniLight3D.new(); lamp_light.light_color = Color("9a86ff"); lamp_light.light_energy = 0.9; lamp_light.omni_range = 6.0; at.add_child(lamp_light)
func _ready() -> void:
	setup_body(8, 1 | 2); set_fade(0.0)
	if not info.get("boss", false): bar = Fx.hp_bar(); bar.position.y = height + 0.35; bar.visible = false; add_child(bar)

func untouchable() -> bool: return state == RISE       ## 現在打不到
func is_boss() -> bool: return info.get("boss", false)
func set_state(s: int) -> void: state = s; _t = 0.0; _struck = false
func _show() -> void:
	if _seen_state == state: return
	_seen_state = state; var was := clip; var n: String = {RISE: "Idle", IDLE: "Idle", MOVE: "Move", ATTACK: "Attack", CAST2: "Jab", CAST3: "Summon", KNEEL: "Kneel", GUARD: "Guard", HIDE: "Closed"}[state]
	if kind == "keeper": n = {ATTACK: "Sweep", CAST2: "Slam"}.get(state, n)
	elif state == ATTACK and kind == "snuffer": n = "Jab"
	elif state == CAST2: n = "Attack"
	if info.has("clips"): n = {MOVE: info.clips[1], ATTACK: info.clips[2]}.get(state, info.clips[0])
	n = clip_for(state, n); clip = n; if was == n and n in ["Idle", "Move", "Run"]: return
	if anim.has_animation(n): anim.stop(true); anim.play(n, 0.15, 1.0)
	if state == RISE and not info.has("clips"): Fx.burst(self, Vector3(0, 0.3, 0), Color("8a6cff"), 14, 1.6, 0.16, 0.7)

func clip_for(_s: int, n: String) -> String: return n      ## 子類別覆寫
func _process(dt: float) -> void:
	_show(); _update_flash(dt); model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-11.0 * dt))
	if _gone > 0.0:
		_gone += dt; set_fade(1.0 - _gone / 0.55); model.scale = Vector3.ONE * info.scale * (1.0 + _gone * 0.5); model.position.y = _gone * 0.8
		if _gone > 0.55: queue_free()
	elif state == RISE:
		if not Net.is_host(): _t += dt
		_solid = false; set_fade(clampf(_t / 0.7, 0.0, 1.0)); model.position.y = -0.6 * (1.0 - clampf(_t / 0.7, 0.0, 1.0))
	elif not _solid: _solid = true; set_fade(1.0); model.position.y = 0.0      # 中途加入時看到的敵人沒有經過出場，也要顯示
	if has(SHIELD) != (_bubble != null):
		if _bubble: _bubble.queue_free(); _bubble = null
		else: _bubble = Fx.disc_mesh(height * 0.62, "bubble", Color("b58cff")); _bubble.position = Vector3(0, height * 0.5, 0.0); _bubble.rotation.x = deg_to_rad(40); add_child(_bubble)
	if bar: bar.visible = hp < max_hp and _gone <= 0.0; if bar.visible: (bar.material_override as ShaderMaterial).set_shader_parameter("value", hp / max_hp)
func vanish() -> void:
	if _gone > 0.0: return
	_gone = 0.001; collision_layer = 0; collision_mask = 0; Fx.burst(world, center(), Color("a98bff"), 26, 4.0, 0.20, 0.7); Sfx.at("die", global_position, -6.0, randf_range(0.9, 1.15))

func _physics_process(dt: float) -> void:
	if _gone > 0.0: return
	if not Net.is_host(): global_position = net_pos if global_position.distance_to(net_pos) > 4.0 else global_position.lerp(net_pos + net_vel * 0.04, 1.0 - exp(-13.0 * dt)); return
	_t += dt; tick_buffs(dt)
	if not alive(): return
	var want := Vector3.ZERO
	if state == RISE:
		if _t > 0.8: set_state(IDLE)
	elif has(STUN): pass
	elif is_boss(): want = _boss(dt)
	else: want = _minion(dt)
	want *= speed_scale() * (0.75 if world.in_light(global_position) and not is_boss() else 1.0)
	if not is_boss() and state != HIDE: want += world.separation(self) * 1.6
	if _dash_t > 0.0: _dash_t -= dt; velocity = _dash; move_and_slide(); net_pos = global_position; net_vel = velocity; return
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-9.0 * dt)) + push.x; velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-9.0 * dt)) + push.z; push = push.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * dt)); velocity.y = -2.0 if is_on_floor() else velocity.y - 22.0 * dt
	velocity = velocity.limit_length(22.0); move_and_slide(); velocity.x -= push.x; velocity.z -= push.z; net_pos = global_position; net_vel = velocity
	if global_position.y < -12.0: hurt(99999.0, Damage.HOLY, 0)

func _taken_scale(_src: int) -> float: return 0.35 if has(SHIELD) else 1.0
func lunge(dir: Vector3, dist: float, t: float) -> void: _dash = dir * dist / t; _dash_t = t
func _knock_scale() -> float: return 0.0 if is_boss() else 1.0
func fell(src: int) -> void: world.on_kill(self, src)
func face(p: Vector3) -> void: var d := p - global_position; if Vector2(d.x, d.z).length() > 0.05: facing = atan2(d.x, d.z)
func flat_dist(p: Vector3) -> float: return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func _walk(goal: Vector3, dt: float) -> Vector3:
	_repath -= dt
	if _repath <= 0.0 or _path.is_empty(): _repath = randf_range(0.3, 0.5); _path = world.find_path(global_position, goal); _pi = 1
	while _pi < _path.size() and flat_dist(_path[_pi]) < 0.45: _pi += 1
	var p := _path[_pi] if _pi < _path.size() else goal; var d := p - global_position; d.y = 0
	return d.normalized() * info.speed if d.length() > 0.05 else Vector3.ZERO

func _pick_target() -> Unit:
	var best: Unit = null; var bd := 1e9
	for u in world.agents(): if u.alive(): var d: float = flat_dist(u.global_position) * (0.8 if u == _target else 1.0); if d < bd: bd = d; best = u
	return best

func _minion(dt: float) -> Vector3:
	_cool -= dt
	if state == ATTACK:
		if not _struck:
			if _target and is_instance_valid(_target) and _t < info.wind * (0.05 if info.get("brain", "") == "rush" else 0.7): face(_target.global_position)
			if _t >= info.wind: _struck = true; world.enemy_cast(self, info.attack, forward(), global_position)
		elif _t > info.wind + 0.45: set_state(IDLE); _cool = info.rest * randf_range(0.8, 1.25)
		return Vector3.ZERO
	_target = _pick_target(); var brain: String = info.get("brain", "")
	if brain == "ambush" and state == HIDE:                # 偽裝成行李，有人靠近才跳起來
		if hp < max_hp or (_target and flat_dist(_target.global_position) < 3.0): set_state(IDLE); _cool = 0.25; push.y = 0.0; world.warn(self)
		return Vector3.ZERO
	if brain == "mask":                                    # 每隔幾秒替附近的同伴上護盾
		_repair -= dt; if _repair <= 0.0: _repair = 5.5; world.mask_shield(self)
	if kind == "snuffer":                                   # 先找亮著的街燈
		var l: Node = world.nearest_lamp(global_position, true)
		if l:
			if flat_dist(l.global_position) < 1.7:
				face(l.global_position)
				if state != CAST2: set_state(CAST2)
			elif state != MOVE: set_state(MOVE)
			if state == CAST2: l.snuff(dt / 4.8 * speed_scale()); if _t > 1.2: _t = 0.0; _seen_state = -1
			if state == MOVE: var w := _walk(l.global_position, dt); face(global_position + w); return w
			return Vector3.ZERO
	if _target == null: if state != IDLE: set_state(IDLE)
	if _target == null: return Vector3.ZERO
	var d := flat_dist(_target.global_position); var see: bool = d < 2.2 or kind != "echo" or world.clear_line(center(), _target.center())
	if d <= info.reach and _cool <= 0.0 and see:
		face(_target.global_position); set_state(ATTACK)
		if brain == "rush": world.warn_shape(self, "lane", SkillDB.ALL[info.attack].range + 1.0, SkillDB.ALL[info.attack].width, info.wind)
		else: world.warn(self)
		return Vector3.ZERO
	if info.has("keep") and d < info.keep and see:          # 迴聲保持距離
		if state != MOVE: set_state(MOVE)
		face(_target.global_position); var a := global_position - _target.global_position; a.y = 0; var side := a.normalized().cross(Vector3.UP) * (1.0 if uid % 2 else -1.0); return (a.normalized() * (1.0 if d < info.keep - 1.5 else 0.0) + side * 0.5) * info.speed * 0.8
	if d > info.reach * 0.85 or not see:
		if state != MOVE: set_state(MOVE)
		var w := _walk(_target.global_position, dt); face(global_position + w if w.length() > 0.1 else _target.global_position); return w
	if state != IDLE: set_state(IDLE)
	face(_target.global_position); return Vector3.ZERO

# ------------------------------------------------------------------ 守燈人
func _boss(dt: float) -> Vector3:
	var f := hp / max_hp
	if phase == 1 and f <= 0.6: phase = 2; set_state(CAST3); _plan = "dark"; world.boss_phase(2); return Vector3.ZERO
	if phase == 2 and f <= 0.25: phase = 3; set_state(GUARD); _plan = ""; world.boss_phase(3); _next = 2.5; return Vector3.ZERO
	_target = _pick_target(); var rage := 1.0 if phase == 1 else 1.25
	match state:
		ATTACK:                                             # 揮燈
			if _t < 0.45 and _target: face(_target.global_position)
			if not _struck and _t >= 0.86: _struck = true; world.enemy_cast(self, "b_sweep", forward(), global_position)
			if _t > 1.5: set_state(IDLE); _next = 0.9 / rage
			return Vector3.ZERO
		CAST2:                                              # 重擊
			if not _struck and _t >= 1.0: _struck = true; world.enemy_cast(self, "b_slam", forward(), global_position)
			if _t > 1.7: set_state(IDLE); _next = 1.1 / rage
			return Vector3.ZERO
		CAST3:                                              # 召喚，或吹熄全場
			if not _struck and _t >= 1.0:
				_struck = true
				if _plan == "dark": world.darken()
				else: world.boss_summon()
			if _t > 2.0: set_state(GUARD if phase == 3 else IDLE); _next = 1.0
			return Vector3.ZERO
	_next -= dt
	if phase == 3: return _boss_last(dt)
	if _target == null: if state != IDLE: set_state(IDLE)
	if _target == null: return Vector3.ZERO
	var d := flat_dist(_target.global_position)
	if _next <= 0.0:
		if d < 4.6:
			if randf() < 0.55: set_state(ATTACK); world.warn_shape(self, "cone", 5.4, 150.0, 0.86)
			else: set_state(CAST2); world.warn_shape(self, "circle", 4.2, 0.0, 1.0)
			return Vector3.ZERO
		if randf() < 0.4 and world.minions() < 1 + Net.count() * 2: set_state(CAST3); _plan = "call"; return Vector3.ZERO
		if randf() < 0.6: _fan(5 + 2 * phase, 70.0); _next = 1.8 / rage; return Vector3.ZERO
		_next = 0.5
	if d > 3.4:
		if state != MOVE: set_state(MOVE)
		var w := _walk(_target.global_position, dt); face(global_position + w if w.length() > 0.1 else _target.global_position); return w * rage
	if state != IDLE: set_state(IDLE)
	face(_target.global_position); return Vector3.ZERO
func _boss_last(dt: float) -> Vector3:                      # 第三階段：退到門前，只守不追
	var home: Vector3 = world.boss_home()
	if flat_dist(home) > 0.8:
		if state != MOVE: set_state(MOVE)
		var w := _walk(home, dt) * 1.6; face(global_position + w); return w
	if state != GUARD: set_state(GUARD)
	if _target == null: return Vector3.ZERO
	face(_target.global_position)
	if _next <= 0.0:
		if flat_dist(_target.global_position) < 4.4: set_state(CAST2); world.warn_shape(self, "circle", 4.2, 0.0, 1.0)
		else: _fan(9, 120.0); _next = 2.4
	return Vector3.ZERO
func _fan(n: int, spread: float) -> void:
	for i in n: world.enemy_cast(self, "b_wave", forward().rotated(Vector3.UP, deg_to_rad(lerpf(-spread / 2, spread / 2, float(i) / (n - 1)))), global_position)

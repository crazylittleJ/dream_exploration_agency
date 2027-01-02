class_name Avatar
extends Unit
## 探員。自己的移動由自己的電腦決定（手感即時），傷害、冷卻與救援由房主裁定。
const UPPER := ["spine", "chest", "neck", "head", "hair_sway", "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R", "weapon"]
const JUMP_CD := 0.9
const JUMP_LEN := 2.3             ## 原地小跳的距離（加上落地滑步約 2.6）。衝鋒是 6.5、翻滾是 5.5
const JUMP_T := 0.44              ## 騰空秒數
const JUMP_H := 0.85              ## 最高點
const BLEED := 22.0               ## 倒地後多久失去同步
const REVIVE := 2.2               ## 救援所需秒數
var agent := ""
var info := {}
var energy := 100.0
var skills: Array = []            ## 技能 id；0 是普通攻擊
var cds := {}                     ## 技能 → 剩餘冷卻（自己與房主各算各的）
var jump_cd := 0.0
var mine := false
var bleed := 0.0                  ## 倒地剩餘比例（1→0）；離線時是重生倒數比例
var saving := 0.0                 ## 被救援的進度 0..1
var aim := Vector3.FORWARD        ## 瞄準的地面位置
var wants_use := false
var saved_once := false           ## 單人：小潔救援已使用
var away_t := 0.0
var busy := 0.0                   ## 攻擊動作中：移動變慢
var tag: Label3D
var ring: MeshInstance3D
var _air := 0.0                  ## 起跳後經過的秒數，0 = 在地上
var _dash_v := Vector3.ZERO
var _dash_t := 0.0
var _tree: AnimationTree
var _bt: AnimationNodeBlendTree
var _twist: SkeletonModifier3D
var _run := 0.0
var _last := Vector3.ZERO
var _swing := false
var _blink := 2.0
var _mesh: MeshInstance3D
var _steps := 0.0

func _init() -> void: team = 0; radius = 0.40; height = 1.65

func dress(a: String) -> void:
	if a == agent: return
	agent = a; info = AgentDB.ALL[a]; max_hp = info.hp; hp = minf(hp, max_hp) if model else max_hp; stats = info.stats
	if model: model.queue_free(); remove_child(model)
	var r := Toon.spawn(info.model); model = r.root; mats = r.mats; model.scale = Vector3.ONE * 1.12; add_child(model); mats[0].set_shader_parameter("rim", Color(info.color, 0.5))
	_mesh = model.find_children("*", "MeshInstance3D", true, false)[0]; _build_tree(model.find_child("AnimationPlayer", true, false))
	if ring: (ring.material_override as ShaderMaterial).set_shader_parameter("color", info.color)
	if tag: tag.modulate = info.color.lightened(0.45)
	set_skills([])

func set_skills(learned: Array) -> void: skills = info.skills + learned

func _ready() -> void:
	setup_body(4, 1 | 2)
	ring = Fx.disc_mesh(0.62, "ring", info.get("color", Color.WHITE)); ring.position.y = 0.05; add_child(ring)
	tag = Label3D.new(); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.font = UI.font(); tag.font_size = 40; tag.pixel_size = 0.0062; tag.outline_size = 12; tag.outline_modulate = Color(0.06, 0.05, 0.12, 0.9); tag.position.y = 2.15; tag.no_depth_test = true; tag.modulate = info.get("color", Color.WHITE).lightened(0.45); tag.visible = not mine; add_child(tag)
	var glow := OmniLight3D.new(); glow.light_color = Color("ffe9cf").lerp(info.color, 0.25); glow.light_energy = 0.55; glow.omni_range = 3.6; glow.omni_attenuation = 1.1; glow.position = Vector3(0, 2.0, 0.9); add_child(glow)      # 讓探員在暗處也看得清楚
	_last = global_position

# ------------------------------------------------------------------ 動作樹
func _build_tree(ap: AnimationPlayer) -> void:
	for n in ["Idle", "Run", "Help", "Guard", "Cheer"]: ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_bt = AnimationNodeBlendTree.new(); var add := func(id: String, n: AnimationNode): _bt.add_node(id, n); return n
	for p in [["idle", "Idle"], ["run", "Run"], ["guard", "Guard"], ["act", "Swing"], ["dash", "Dash"], ["down", "Down"], ["help", "Help"], ["cheer", "Cheer"]]: var a := AnimationNodeAnimation.new(); a.animation = p[1]; add.call(p[0], a)
	add.call("speed", AnimationNodeTimeScale.new()); add.call("rate", AnimationNodeTimeScale.new()); var mv: AnimationNodeBlend2 = add.call("move", AnimationNodeBlend2.new()); var gd: AnimationNodeBlend2 = add.call("guarding", AnimationNodeBlend2.new())
	var up: AnimationNodeOneShot = add.call("upper", AnimationNodeOneShot.new()); up.fadein_time = 0.05; up.fadeout_time = 0.14; var full: AnimationNodeOneShot = add.call("full", AnimationNodeOneShot.new()); full.fadein_time = 0.04; full.fadeout_time = 0.14
	var st: AnimationNodeTransition = add.call("state", AnimationNodeTransition.new()); st.xfade_time = 0.16; st.input_count = 4
	for i in 4: st.set_input_name(i, ["normal", "down", "help", "cheer"][i])
	var anim := ap.get_animation("Idle")
	for n in [gd, up]:
		n.filter_enabled = true
		for i in anim.get_track_count(): var tp := anim.track_get_path(i); if tp.get_subname_count() > 0 and tp.get_subname(0) in UPPER: n.set_filter_path(tp, true)
	_bt.connect_node("speed", 0, "run"); _bt.connect_node("move", 0, "idle"); _bt.connect_node("move", 1, "speed"); _bt.connect_node("guarding", 0, "move"); _bt.connect_node("guarding", 1, "guard"); _bt.connect_node("rate", 0, "act"); _bt.connect_node("upper", 0, "guarding"); _bt.connect_node("upper", 1, "rate")
	_bt.connect_node("full", 0, "upper"); _bt.connect_node("full", 1, "dash"); _bt.connect_node("state", 0, "full"); _bt.connect_node("state", 1, "down"); _bt.connect_node("state", 2, "help"); _bt.connect_node("state", 3, "cheer"); _bt.connect_node("output", 0, "state")
	_tree = AnimationTree.new(); _tree.tree_root = _bt; model.add_child(_tree); _tree.anim_player = _tree.get_path_to(ap); _tree.active = true
	_twist = preload("res://scripts/actors/twist.gd").new(); (model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(_twist)

func act(a: String, rate := 1.0) -> void:
	if a in ["Dash", "Jump"]: (_bt.get_node("dash") as AnimationNodeAnimation).animation = a; _tree.set("parameters/full/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE); return
	if a == "Swing": _swing = not _swing; a = "Swing" if _swing else "SwingBack"
	if a in ["", "Guard"]: return
	(_bt.get_node("act") as AnimationNodeAnimation).animation = a; _tree.set("parameters/rate/scale", rate); _tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
func pose(s: String) -> void: if _tree.get("parameters/state/current_state") != s: _tree.set("parameters/state/transition_request", s)

# ------------------------------------------------------------------ 每格更新
func _physics_process(dt: float) -> void:
	for k in cds: cds[k] = maxf(cds[k] - dt, 0.0)
	jump_cd = maxf(jump_cd - dt, 0.0); busy = maxf(busy - dt, 0.0)
	if mine: _drive(dt)
	else:
		var goal := net_pos + net_vel * 0.05; global_position = goal if global_position.distance_to(goal) > 4.0 else global_position.lerp(goal, 1.0 - exp(-16.0 * dt))

func _drive(dt: float) -> void:
	var can: bool = alive() and not has(STUN) and not world.frozen; var mv: Vector2 = world.input.move if can else Vector2.ZERO
	wants_use = can and world.input.use; aim = world.input.aim
	var to := aim - global_position; to.y = 0
	if can and to.length() > 0.15: facing = lerp_angle(facing, atan2(to.x, to.z), 1.0 - exp(-22.0 * dt))
	var sp: float = info.speed * (0.72 if busy > 0.0 else 1.0) * (0.55 if has(SHIELD) else 1.0) * (0.0 if has(ROOT) else (0.6 if has(SLOW) else 1.0)) * (0.35 if wants_use and world.using else 1.0)
	var want := Vector3(mv.x, 0, mv.y).limit_length(1.0) * sp
	if _dash_t > 0.0: _dash_t -= dt; velocity.x = _dash_v.x; velocity.z = _dash_v.z
	else: var k := 1.0 - exp(-14.0 * dt); velocity.x = lerpf(velocity.x, want.x + push.x, k); velocity.z = lerpf(velocity.z, want.z + push.z, k)
	push = push.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * dt)); velocity.y = -2.0 if is_on_floor() else velocity.y - 22.0 * dt; move_and_slide()
	if global_position.y < -12.0: global_position = world.safe_spot(); velocity = Vector3.ZERO
	net_pos = global_position; net_vel = velocity

func dash(dir: Vector3, dist: float, t: float, anim := "Dash") -> void: _dash_v = dir.normalized() * dist / t; _dash_t = t; act(anim)
## 騰空時躲得過貼地的攻擊（技能表標了 low 的招式、號誌橫樑）
func airborne() -> bool: return _air > 0.04 and _air < JUMP_T * 0.94
## 起跳：身體沿弧線上升再落下。碰撞位置留在地面，光圈會標出落點
func leap() -> void: _air = 0.0001; act("Jump"); Fx.burst(world, global_position + Vector3(0, 0.1, 0), Color("fff0d8"), 6, 1.6, 0.16, 0.35)
func _arc(dt: float) -> void:
	if _air <= 0.0: return
	_air += dt; var u := _air / JUMP_T
	if u < 1.0 and alive(): model.position.y = 4.0 * JUMP_H * u * (1.0 - u); return
	_air = 0.0; model.position.y = 0.0; if alive(): Fx.disc(world, global_position, 0.75, "shock", Color("fff0d8"), 0.28); Sfx.at("land", global_position, -12.0 if mine else -18.0, randf_range(0.92, 1.1))

func _process(dt: float) -> void:
	_arc(dt); _update_flash(dt); model.rotation.y = lerp_angle(model.rotation.y, facing, 1.0 - exp(-20.0 * dt)) if not has(DOWN) else model.rotation.y
	var v := (global_position - _last) / maxf(dt, 0.001); _last = global_position; v.y = 0; var sp := v.length(); _run = lerpf(_run, clampf(sp / 3.2, 0.0, 1.0), 1.0 - exp(-12.0 * dt)); _tree.set("parameters/move/blend_amount", _run)
	if sp > 0.4:
		var a := wrapf(atan2(v.x, v.z) - model.rotation.y, -PI, PI); var back := absf(a) > deg_to_rad(105.0); if back: a = wrapf(a - PI, -PI, PI)
		_twist.angle = lerp_angle(_twist.angle, clampf(a, -1.25, 1.25), 1.0 - exp(-12.0 * dt)); _tree.set("parameters/speed/scale", clampf(sp / 5.0, 0.5, 1.6) * (-1.0 if back else 1.0))
		_steps += sp * dt; if _steps > 1.7 and not has(DOWN) and _air <= 0.0: _steps = 0.0; Sfx.play("step", -16.0 if mine else -24.0, randf_range(0.85, 1.15))
	else: _twist.angle = lerpf(_twist.angle, 0.0, 1.0 - exp(-12.0 * dt))
	_tree.set("parameters/guarding/blend_amount", move_toward(float(_tree.get("parameters/guarding/blend_amount")), 1.0 if has(SHIELD) else 0.0, dt * 9.0))
	pose("down" if has(DOWN) or has(AWAY) else ("help" if has(INTERACT) else ("cheer" if world.cheering else "normal")))
	visible = not has(AWAY); ring.visible = not has(DOWN); tag.text = Net.roster.get(uid, {}).get("name", info.name); _blink -= dt
	if _mesh.mesh is ArrayMesh and _mesh.get_blend_shape_count() > 0: var b := clampf(1.0 - absf(_blink) * 14.0, 0.0, 1.0); _mesh.set_blend_shape_value(0, 1.0 if has(DOWN) else b); if _blink < -0.1: _blink = randf_range(1.5, 5.0)

# ------------------------------------------------------------------ 出招
## 自己按下技能鍵。先在本機播放動作，再請房主執行。
func try_cast(slot: int) -> bool:
	if slot >= skills.size() or not alive() or has(STUN) or world.frozen or world.peaceful: return false
	var id: String = skills[slot]; var s: Dictionary = SkillDB.ALL[id]
	if cds.get(id, 0.0) > 0.0: return false
	if energy < s.cost: world.hint("夢境能量不足"); cds[id] = 0.25; return false
	var d := aim - global_position; d.y = 0; d = d.normalized() if d.length() > 0.1 else forward(); facing = atan2(d.x, d.z)
	var t := aim; var flat := t - global_position; flat.y = 0; if flat.length() > s.get("range", 0.0): t = global_position + flat.normalized() * s.get("range", 0.0)
	t.y = world.ground_y(t); start_cast(id, d); energy -= s.cost; Net.ask("cast", [slot, d, t, global_position]); return true
func start_cast(id: String, d: Vector3) -> void:
	var s: Dictionary = SkillDB.ALL[id]; cds[id] = s.cd; busy = maxf(busy, minf(s.cd, 0.42)); act(s.anim, clampf(0.50 / maxf(s.cd, 0.17), 0.9, 2.2) if s.cost == 0 else 1.1)
	if s.shape == "dash" and mine: dash(d, s.range, 0.26 if id == "charge" else 0.34)
	if s.get("reset", false): cds["pierce"] = 0.0
## 空白鍵：往移動方向（站著時往面對的方向）跳一小段
func try_jump() -> void:
	if jump_cd > 0.0 or _dash_t > 0.0 or not alive() or has(STUN) or has(ROOT) or world.frozen: return
	var mv: Vector2 = world.input.move; var d := Vector3(mv.x, 0, mv.y) if mv.length() > 0.2 else forward()
	var far := maxf(JUMP_LEN, info.speed * JUMP_T * 1.05) if mv.length() > 0.2 else JUMP_LEN      # 跑步中起跳不會變慢
	jump_cd = JUMP_CD; dash(d, far * (0.6 if has(SLOW) else 1.0), JUMP_T, "Jump"); leap(); Sfx.play("jump", -9.0, randf_range(0.95, 1.08)); Net.ask("jump", [])

# ------------------------------------------------------------------ 房主：倒地、救援、重生
func _taken_scale(src: int) -> float: return (0.35 if has(SHIELD) and src != uid else 1.0) * (1.0 - 0.13 * mini(world.assist, 3))
func fell(_src: int) -> void:
	flags |= DOWN; bleed = 1.0; saving = 0.0; buffs.clear(); hp = 0.0; world.on_down(self)
func host_tick(dt: float) -> void:
	tick_buffs(dt); var lit: bool = world.in_light(global_position)
	flags = (flags | LIT) if lit else (flags & ~LIT)
	if alive():
		energy = minf(energy + dt * (13.0 if lit else 8.0), 100.0)
		if lit and hp < max_hp: hp = minf(hp + 2.5 * dt, max_hp)
	elif has(DOWN):
		if saving <= 0.0: bleed -= dt / BLEED
		if bleed <= 0.0: flags = (flags & ~DOWN) | AWAY; away_t = 8.0; world.on_away(self)
	elif has(AWAY): away_t -= dt; bleed = clampf(away_t / 8.0, 0.0, 1.0); if away_t <= 0.0: world.respawn(self)
func revive(frac: float) -> void:
	flags &= ~(DOWN | AWAY); hp = max_hp * frac; bleed = 0.0; saving = 0.0; buffs.clear(); afflict("invuln", 1.0, 1.6)

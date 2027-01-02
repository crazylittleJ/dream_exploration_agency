extends Enemy
## 案件 002 的 Boss「拾面者」。血量降到三分之二與三分之一時，會躲進探員的樣子裡。
const EXPOSED_T := 5.5            ## 被認出後倒地的秒數，這段時間受到的傷害較高
var _again := 0
func clip_for(s: int, n: String) -> String: return {ATTACK: "Throw", CAST2: "Lunge", CAST3: "Summon", KNEEL: "Kneel", GUARD: "Guard"}.get(s, n if s != HIDE else "Idle")
func _taken_scale(_s: int) -> float: return 1.5 if state == GUARD else 1.0
func _process(dt: float) -> void: super(dt); visible = state != HIDE or _gone > 0.0
func untouchable() -> bool: return state == RISE or state == HIDE

func _boss(dt: float) -> Vector3:
	var f := hp / max_hp
	if state not in [HIDE, CAST3, GUARD] and ((phase == 1 and f <= 0.66) or (phase == 2 and f <= 0.33)): phase += 1; _plan = "hide"; set_state(CAST3); world.boss_phase(phase); return Vector3.ZERO
	_target = _pick_target(); var rage := 1.0 + 0.18 * (phase - 1)
	match state:
		HIDE: if _t > 26.0: world.copies_end(); return_from(world.level.middle); set_state(CAST2); _plan = "burst"; world.warn_shape(self, "circle", 6.5, 0.0, 1.1)
		GUARD: if _t > EXPOSED_T: set_state(IDLE); _next = 0.6
		ATTACK:
			if _t < 0.42 and _target: face(_target.global_position)
			if not _struck and _t >= 0.58: _struck = true; var n := 3 + 2 * phase; for i in n: world.enemy_cast(self, "b_mask", forward().rotated(Vector3.UP, deg_to_rad(lerpf(-1, 1, float(i) / (n - 1)) * (26.0 + 9.0 * phase))), global_position)
			if _t > 1.1: set_state(IDLE); _next = 1.0 / rage
		CAST2:
			if not _struck and _t >= 1.12: _struck = true; world.enemy_cast(self, "b_burst" if _plan == "burst" else "b_lunge", forward(), global_position)
			if _t > 1.67:
				if _again > 0 and _target: _again -= 1; _lunge_()
				else: set_state(IDLE); _next = 1.2 / rage
		CAST3:
			if not _struck and _t >= 0.7:
				_struck = true
				match _plan:
					"stamp": _stamps()
					"call": world.boss_summon()
					"hide": world.copies_begin()
			if _t > 1.7:
				if _plan == "hide": set_state(HIDE)
				else: set_state(IDLE); _next = 0.9 / rage
		_: return _roam(dt, rage)
	return Vector3.ZERO
func _roam(dt: float, rage: float) -> Vector3:
	_next -= dt; if _target == null: return Vector3.ZERO
	var d := flat_dist(_target.global_position)
	if _next <= 0.0:
		var r := randf(); if d < 11.0 and r < 0.38: _plan = ""; _again = phase - 1; _lunge_(); return Vector3.ZERO
		if r < 0.68: set_state(ATTACK); return Vector3.ZERO
		_plan = "call" if r > 0.88 and world.minions() < 1 + Net.count() * 2 else "stamp"; set_state(CAST3); return Vector3.ZERO
	if d > 5.0: if state != MOVE: set_state(MOVE)
	if d > 5.0: var w := _walk(_target.global_position, dt); face(_target.global_position); return w * rage
	if state != IDLE: set_state(IDLE)
	face(_target.global_position); return Vector3.ZERO
## 每位站著的探員一個印章；第二階段起，再預判其中一位的去路多蓋一個
func _stamps() -> void:
	var A: Array = world.agents().filter(func(u): return u.alive()); for u in A: world.enemy_cast(self, "b_stamp", forward(), u.global_position)
	if phase > 1 and not A.is_empty(): var u: Unit = A.pick_random(); world.enemy_cast(self, "b_stamp", forward(), u.global_position + u.net_vel.limit_length(5.0) * 0.9 + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
func _lunge_() -> void: face(_target.global_position); set_state(CAST2); world.warn_shape(self, "lane", 13.0, 2.4, 1.07)
func return_from(p: Vector3) -> void: global_position = Vector3(p.x, 0.1, p.z); net_pos = global_position
## 被認出來：在分身的位置現形並倒地
func exposed(p: Vector3) -> void: return_from(p); _plan = ""; _again = 0; set_state(GUARD)

extends Node
## 測試用的自動玩家：和真人走同一條路徑（輸入 → 請求 → 房主裁定），用來自動跑完整關。
var move := Vector2.ZERO
var aim := Vector3.ZERO
var use := false
var pad := false
var world: Node
var _path := PackedVector3Array()
var _t := 0.0
var _think := 0.0
var _goal := Vector3.ZERO
var _log := 0.0
var _talked := false
var _nav_ok := false
var _stuck := 0.0
var _last := Vector3.ZERO
func _ready() -> void: preload("res://scripts/world/player_input.gd").setup()
func _go(p: Vector3) -> void:
	var a: Avatar = world.local
	if not _nav_ok and world.has_method("bake_nav") and world.get("town"): _nav_ok = true; if not world._nav.is_valid(): world.bake_nav(world.town.solid)
	if _think <= 0.0 or _path.is_empty(): _path = world.find_path(a.global_position, p)
	var n := p
	for q in _path: if Combat.flat3(q - a.global_position) > 0.6: n = q; break
	var d := n - a.global_position; move = Vector2(d.x, d.z).normalized() if Combat.flat3(p - a.global_position) > 0.5 else Vector2.ZERO
func _process(dt: float) -> void:
	var a: Avatar = world.local; if a == null: return
	_t += dt; _think -= dt; _log += dt; move = Vector2.ZERO; use = false; aim = a.global_position + a.forward() * 3.0
	if Game.place == "agency": _agency(a)
	elif Game.place == "mission": _mission(a)
	if _think <= 0.0: _think = 0.3
	_stuck = _stuck + dt if move.length() > 0.5 and a.global_position.distance_to(_last) < 0.02 else 0.0; _last = a.global_position
	if _stuck > 0.8: move = move.rotated(randf_range(-2.0, 2.0)); if _stuck > 1.4: _stuck = 0.0; a.try_dash()
func _agency(a: Avatar) -> void:
	if world.hud.blocking(): world.hud.close()
	if Game.last_result.has("win") and Game.bot != "loop": return
	if _t < 1.5 or Net.me().get("ready", false) or world.frozen: return
	var s: Dictionary = world.spots[Net.roster.keys().find(Net.my_id())]; var d: Vector3 = s.pos - a.global_position
	if Combat.flat3(d) < 1.0: world.use_pressed(); _t = 0.0
	else: move = Vector2(d.x, d.z).normalized()
func _mission(a: Avatar) -> void:
	if not world.offer.is_empty() and _t > 0.6: _t = 0.0; Net.ask("pick", [world.offer[randi() % world.offer.size()]])
	if world.phase == "fail" and Net.is_host() and _t > 1.5: _t = 0.0; Net.ask("retry"); return
	if not a.alive(): return
	for d in world.dangers:      # 閃開紅色預警
		var off: Vector3 = a.global_position - d[0]; off.y = 0
		if d[4] > world.clock and off.length() < d[1] + 0.9 and absf(wrapf(atan2(off.x, off.z) - d[2], -PI, PI)) < d[3] + 0.35: move = Vector2(off.x, off.z).normalized(); aim = d[0]; a.try_cast(0); if a.dash_cd <= 0.0: a.try_dash()
		if move != Vector2.ZERO: return
	for o: Avatar in world.agents():
		if o != a and o.has(Unit.DOWN) and Combat.flat(o, a.global_position) < 16.0 and (not world.agents().any(func(q): return q != a and q != o and q.alive() and Combat.flat(q, o.global_position) < Combat.flat(a, o.global_position))): _go(o.global_position); use = Combat.flat(o, a.global_position) < 1.8; if use: move = Vector2.ZERO
		if use: return
	var e: Unit = world.nearest_enemy(a.global_position, 15.0); var range_ := 2.2 if a.agent == "vanguard" else 8.0; var lamp: Node = world._usable_lamp(a)
	var want: Node = _lamp(a)
	if want and (e == null or Combat.flat(e, a.global_position) > 3.2 or a.hp > a.max_hp * 0.55):
		if lamp:
			use = true
			if e: aim = e.global_position; a.try_cast(0)
		else: _go(want.global_position + (a.global_position - want.global_position).normalized() * 1.2)
		if lamp or e == null: return
	if e:
		aim = e.global_position; var d := Combat.flat(e, a.global_position)
		if want == null: if d > range_: _go(e.global_position)
		if want == null and d <= range_: var away := a.global_position - e.global_position; var side := Vector2(away.x, away.z).normalized(); move = side.rotated(1.3 if Net.my_id() % 2 else -1.3) * (0.3 if a.agent == "vanguard" else 1.0); if d < 3.5 and a.agent != "vanguard": move = side
		if d < range_ + 2.0:
			for i in range(1, a.skills.size()): if SkillDB.ALL[a.skills[i]].get("heal", 0.0) == 0.0 or a.hp < a.max_hp * 0.7: if a.try_cast(i): break
			a.try_cast(0)
		if d < 1.6 and a.hp < a.max_hp * 0.4: a.try_dash()
		return
	match world.phase:
		"walk": _go(world.SPAWNS[mini(world.stage + 1, 3)] + Vector3(Net.my_id() % 3 - 1, 0, -2.5))
		"yard": _go(Vector3(Net.my_id() % 3 - 1, 1.2, -87))
		"photo": _go(world.town.photo + Vector3(0.6, 0, 1.6)); if Combat.flat3(a.global_position - world.town.photo) < 2.4 and _t > 0.5: _t = 0.0; world.use_pressed()
		"fight", "boss": _go(world.SPAWNS[world.stage] + Vector3(0, 0, -6))
func _lamp(a: Avatar) -> Node:
	if world.stage < 0 or world.phase not in ["light", "fight", "boss"]: return null
	var L: Array = world.groups[world._sid()].filter(func(l): return not l.lit); if L.is_empty(): return null
	L.sort_custom(func(x, y): return Combat.flat3(x.global_position - a.global_position) < Combat.flat3(y.global_position - a.global_position)); return L[0]

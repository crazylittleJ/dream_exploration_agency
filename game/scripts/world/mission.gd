extends "res://scripts/world/world.gd"
## 任務的共同流程：段落、敵人波次、記憶碎片、倒地與重來、Boss 的登場與落幕。
## 每個案件繼承這個檔案，只寫自己獨有的部分（見標示「案件覆寫」的函式）。內容放在 data/case_XXX.gd。
var code := "001"
var C := {}                        ## data/case_XXX.gd 的常數
var stages: Array = []
var stage := -1
var phase := ""                    ## 共用：pick 選技能 / walk 前往下一段 / boss / end / fail；其餘由案件自訂
var goal := ""
var opened: Array = []
var boss: Enemy
var offer: Array = []              ## 目前可以選的技能（自己的）
var started := 0.0
var _t := 0.0
var _wave := 0
var _queue: Array = []
var _spawn_cd := 0.0
var _meter := 0.0
var _offers := {}
var _owed := {}
var _wipe := 0.0
var _saves := {}
var _begun := false

# ------------------------------------------------------------------ 案件覆寫
func lay_out() -> void: pass                       ## 建立場景，設定 level 與 gadgets
func begin_stage(_i: int) -> void: pass            ## 房主：一段開始
func tick_stage(_dt: float, _s: Dictionary) -> void: pass      ## 房主：每格更新目前的階段
func clear_stage() -> void: pass                   ## 房主：一段完成
func reset_stage() -> void: pass                   ## 房主：全滅後重來之前
func arena_gate(_on: bool) -> void: pass           ## 所有人：Boss 場地的入口
func boss_arrives() -> void: pass                  ## 所有人：Boss 登場
func boss_falls(_b: Enemy) -> void: pass           ## 所有人：Boss 落幕
func boss_done() -> void: pass                     ## 房主：Boss 倒下時的場地處理
func opens_before(_i: int) -> Array: return []     ## 從中途開始時要先打開的門
func extra_prompt() -> String: return ""
func extra_markers() -> Array: return []
func todo(_a: Avatar) -> Dictionary: return {}     ## 給自動玩家：接下來該做什麼 { hold / hit / press / go }

func build() -> void:
	code = data.get("case", "001"); C = Cases.lines(code); stages = C.STAGES; spawn = stages[int(data.get("stage", 0))].spawn; lay_out()
	if Net.is_host(): bake_nav(level.solid)
	started = Time.get_ticks_msec() / 1000.0; hud.title("案件 " + code, Cases.ALL[code].title)
func _sid() -> String: return stages[stage].id
func safe_spot() -> Vector3: return stages[maxi(stage, 0)].spawn + Vector3(0, 0.5, 0)
## 選單的脫困按鈕：移到還站著的隊友身邊，沒有隊友就回到這一段的起點
func unstick() -> void:
	if local == null or not local.alive() or frozen: return
	var p := safe_spot(); for o in agents(): if o != local and o.alive(): p = o.net_pos + Vector3(0, 0.2, 0)
	local.global_position = p; local.velocity = Vector3.ZERO; rig.snap(p)
func meter() -> float: return _meter
func set_meter(v: float) -> void: _meter = v
func last_stage() -> int: return stages.size() - 1

# ------------------------------------------------------------------ 房主：流程
func peer_ready(id: int) -> void:
	if not _begun:
		if Net.roster.values().all(func(c): return c.loaded) or started + 12.0 < Time.get_ticks_msec() / 1000.0: _begin()
		return
	if id == 1: return
	Net.tell_peer(id, "full", [stage, opened, goal, phase]); send_late(id); _owed[id] = clampi(stage, 0, 3); _next_offer(id)
func send_late(_id: int) -> void: pass             ## 案件覆寫：補傳額外狀態給中途加入的人
func _begin() -> void:
	_begun = true; var s := int(data.get("stage", 0)); for i in s: for g in opens_before(i): _open(g)
	_start(s); for id in Net.roster: _owed[id] = s; _next_offer(id)
func _start(i: int) -> void:
	stage = i; _wave = 0; _t = 0.0; _queue.clear(); _meter = 0.0; _wipe = 0.0; _saves.clear(); _spawn_cd = 0.0; spawn = stages[i].spawn; Net.tell("stage", [i]); _say(stages[i].enter); begin_stage(i)
func _phase(p: String, g: String) -> void: phase = p; _t = 0.0; goal = g; Net.tell("goal", [p, g])
func _say(lines: Array) -> void: if not lines.is_empty(): Net.tell("say", [lines])
func _open(id: String) -> void: opened.append(id); Net.tell("open", [id])

func _physics_process(dt: float) -> void:
	super(dt)
	if not Net.is_host(): return
	if not _begun: if started + 12.0 < Time.get_ticks_msec() / 1000.0: _begin()
	if not _begun or phase in ["end", "fail"]: return
	_t += dt; _spawn_cd -= dt; _pump(); _check_wipe(dt)
	match phase:
		"pick":
			if _t > 45.0: for id in _offers.keys(): req_pick(id, _offers[id][0])
			if _owed.values().all(func(n): return n <= 0) and _t > 1.0: _open(_sid()); _phase("walk", "前往%s" % stages[stage + 1].name)
		"walk":
			var z: float = stages[stage + 1].enter_z; var in_ := agents().filter(func(a): return a.alive() and a.net_pos.z < z).size(); var n := agents().filter(func(a): return a.alive()).size()
			if in_ > 0 and (stage + 1 < last_stage() or in_ >= n or _meter > 1.0): _start(stage + 1)
			elif in_ > 0: _meter += dt / 10.0        # 最後一段等大家到齊，最多等十秒
		_: tick_stage(dt, stages[stage])
func _waves(s: Dictionary) -> void:
	while _wave < s.waves.size() and _t >= s.waves[_wave].at: _add(s.waves[_wave].who, _sid()); _wave += 1
func waves_over(s: Dictionary) -> bool: return _wave >= s.waves.size() and _queue.is_empty() and enemies().is_empty()
func _add(who: Dictionary, where: String) -> void:
	var k := 1.0 + EnemyDB.COUNT_PER_PLAYER * (Net.count() - 1); var P: Array = level.spawns[where].duplicate(); P.shuffle(); var i := 0
	for e in who: for n in maxi(1, roundi(who[e] * k)): _queue.append([e, P[i % P.size()] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))]); i += 1
func _pump() -> void:
	if _queue.is_empty() or _spawn_cd > 0.0 or minions() >= 9 + Net.count() * 4: return
	var q: Array = _queue.pop_front(); _spawn_cd = 0.22; spawn_enemy(q[0], q[1])
func _remove(e: Enemy) -> void: units.erase(e.uid); Net.tell("kill", [e.uid]); e.vanish()
func _banish() -> void: _queue.clear(); for e in enemies(): if not e.is_boss(): _remove(e)
func _done() -> void:
	_say(stages[stage].done); for a: Avatar in agents(): if not a.alive(): a.revive(1.0); Net.tell("respawn", [a.uid, a.net_pos if a.net_pos.y > -3.0 else safe_spot()])
	for a: Avatar in agents(): a.hp = a.max_hp; a.energy = 100.0
	clear_stage(); _meter = 0.0; Net.tell("cleared", []); for id in Net.roster: _owed[id] = _owed.get(id, 0) + 1; _next_offer(id)
	_phase("pick", "從記憶碎片中領悟一項能力")

# ---- 記憶碎片：三選一
func _next_offer(id: int) -> void:
	if _offers.has(id) or _owed.get(id, 0) <= 0 or not Net.roster.has(id): return
	var own: Array = Net.roster[id].skills; var pool := SkillDB.learnable().filter(func(s): return s not in own); pool.shuffle(); if pool.is_empty() or own.size() >= 4: _owed[id] = 0; return
	_offers[id] = pool.slice(0, 3); Net.tell_peer(id, "offer", [_offers[id]])
func req_pick(id: int, skill: Variant) -> void:
	if not _offers.has(id) or skill not in _offers[id]: return
	_offers.erase(id); _owed[id] -= 1; if Net.roster.has(id): Net.roster[id].skills = Net.roster[id].skills + [skill]; Net._sync_roster(); Net.tell("learned", [id, skill])
	_next_offer(id)
func peer_left(id: int, n: String) -> void: super(id, n); _offers.erase(id); _owed.erase(id)

# ---- 倒地、重生、失敗
func on_down(a: Avatar) -> void:
	Net.tell("down", [a.uid]); if Net.count() > 1: _say(Cases.DOWNED)
	elif not _saves.has(a.uid): _saves[a.uid] = 2.6; _say(Cases.SOLO_SAVE)
func on_away(a: Avatar) -> void: Net.tell("toast", ["%s 失去同步，正在重新連結 …" % Net.roster.get(a.uid, {}).get("name", "探員")])
func respawn_spot(_a: Avatar) -> Vector3: return safe_spot()                  ## 案件覆寫
func respawn(a: Avatar) -> void: a.revive(0.6); Net.tell("respawn", [a.uid, respawn_spot(a)])
func _check_wipe(dt: float) -> void:
	for id in _saves.keys(): if _saves[id] > 0.0: _saves[id] -= dt; if _saves[id] <= 0.0 and units.has(id) and not units[id].alive(): units[id].revive(0.55); Net.tell("revived", [id])
	if agents().any(func(a): return a.alive()) or _saves.values().any(func(v): return v > 0.0): _wipe = 0.0; return
	_wipe += dt; if _wipe > 1.6: phase = "fail"; Net.tell("fail", [])
func req_retry(id: int) -> void:
	if id != 1 or phase != "fail": return
	for e in enemies(): _remove(e)
	reset_stage(); for a: Avatar in agents(): a.revive(1.0); a.energy = 100.0; Net.tell("respawn", [a.uid, stages[stage].spawn + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-0.5, 1.0))])
	assist += 1; Net.tell("retry", []); _start(stage); _say(Cases.RETRY)
func req_abandon(id: int) -> void: if id == 1: Game.go("agency", {"result": {"win": false, "case": code}})

# ---- Boss
func start_boss(kind: String, at: Vector3) -> void: Net.tell("arena", [true]); boss = spawn_enemy(kind, at); Net.tell("boss_in", [boss.uid])
func boss_home() -> Vector3: return Vector3.ZERO
func boss_phase(n: int) -> void: _say(stages[stage].get("phase%d" % n, []))
func on_kill(e: Enemy, src: int) -> void:
	if not e.is_boss(): super(e, src); return
	_stat(src, "kills", 1); phase = "end"; e.set_state(Enemy.KNEEL); _banish(); for a: Avatar in agents(): if not a.alive(): a.revive(0.5)
	boss_done(); Net.tell("boss_end", [e.uid]); _say(stages[stage].done)
	await get_tree().create_timer(10.0).timeout
	if is_inside_tree() and Net.is_host(): Game.go("agency", {"result": {"win": true, "case": code, "time": Time.get_ticks_msec() / 1000.0 - started, "stats": _stats()}})
func _stats() -> Array: return Net.roster.values().map(func(c): return {"name": c.name, "agent": c.agent, "stats": c.stats})

# ------------------------------------------------------------------ 所有人：收到房主的通知
func net_stage(i: int) -> void:
	stage = i; spawn = stages[i].spawn; if i != last_stage() and i > 0: hud.chapter(stages[i].name)
	Sfx.music(stages[i].music)
func net_goal(p: String, g: String) -> void:
	if not Net.is_host(): phase = p; goal = g
	show_goal()
func show_goal() -> void: hud.set_goal(goal, false)                           ## 案件覆寫：需要進度條時
func net_say(lines: Array) -> void: hud.say(lines)
func net_open(id: String) -> void: level.open(id); Sfx.play("gate", -4.0)
func net_full(i: int, ids: Array, g: String, ph: String) -> void:
	phase = ph; stage = i; spawn = stages[i].spawn; goal = g; for k in ids: level.open(k)
	if local: local.global_position = spawn + Vector3(0.5, 0.3, 0); rig.snap(local.global_position)
	show_goal(); Sfx.music(stages[i].music); if i == last_stage(): net_arena(true)
func net_cleared() -> void: Sfx.play("clear", -3.0); hud.banner("記憶碎片　回收完成")
func net_offer(opts: Array) -> void: offer = opts; hud.show_offer(opts)
func net_learned(id: int, skill: String) -> void:
	if id == Net.my_id(): offer = []; hud.hide_offer(); Sfx.play("learn", -3.0)
	elif Net.roster.has(id): hud.toast("%s 領悟了「%s」" % [Net.roster[id].name, SkillDB.ALL[skill].name])
func net_down(uid: int) -> void: var u: Unit = units.get(uid); if u: Sfx.at("down", u.global_position, -3.0); Fx.burst(self, u.center(), u.info.color, 20, 3.0, 0.2, 0.7); if u != local: hud.toast("%s 倒下了" % Net.roster.get(uid, {}).get("name", "探員"))
func net_respawn(uid: int, p: Vector3) -> void:
	var u: Avatar = units.get(uid); if u == null: return
	u.net_pos = p; if u.mine: u.global_position = p; u.velocity = Vector3.ZERO; rig.snap(p)
	Fx.disc(self, p, 1.6, "shock", u.info.color, 0.6); Sfx.at("revive", p, -6.0)
func net_fail() -> void: phase = "fail"; frozen = true; hud.show_fail()
func net_retry() -> void: frozen = false; hud.hide_fail(); net_arena(false)
func net_arena(on: bool) -> void: arena_gate(on)
func net_boss_in(_uid: int) -> void: boss_arrives()
func net_boss_end(uid: int) -> void:
	phase = "end"; cheering = true; hud.set_goal("", false); hud.fade_flash(Color(1.0, 0.92, 0.7, 0.9), 1.6); Sfx.music(""); Sfx.play("memory", 0.0); var b: Enemy = units.get(uid); if b: b.hp = 0.0; boss_falls(b)

## 畫面提示：互動文字與目標位置
func prompt() -> String:
	if local == null or not local.alive(): return ""
	for o in agents(): if o != local and o.has(Unit.DOWN) and Combat.flat(o, local.global_position) < 2.0: return "按住　重新同步 %s" % Net.roster.get(o.uid, {}).get("name", "隊友")
	var g := usable(local); return g.verb if g else extra_prompt()
func markers() -> Array:
	var r := extra_markers()
	if phase == "walk" and stage < last_stage(): r.append([stages[stage + 1].spawn + Vector3(0, 1.2, -1.5), "往", Color("8fe3ff")])
	for a in agents(): if a != local and not a.has(Unit.AWAY): r.append([a.global_position + Vector3(0, 2.0, 0), "救" if a.has(Unit.DOWN) else "", Color("ff7a88") if a.has(Unit.DOWN) else a.info.color])
	return r

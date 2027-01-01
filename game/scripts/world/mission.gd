extends "res://scripts/world/world.gd"
## 任務：案件 001。流程由房主推進，內容在 data/case_001.gd。
const SPAWNS := [Vector3(0, 0, 7.5), Vector3(0, 0, -16.0), Vector3(0, 0, -57.0), Vector3(0, 3.0, -103.5)]
const ENTER_Z := [99.0, -14.6, -56.0, -104.5]
var town: Node3D
var stage := -1
var phase := ""                    ## light 點燈 / fight 戰鬥 / yard 院子 / photo 照片 / pick 選技能 / walk 前往下一段 / boss / end / fail
var goal := ""
var groups := {}                   ## 段落 → 街燈陣列
var opened: Array = []
var boss: Enemy
var offer: Array = []              ## 目前可以選的技能（自己的）
var started := 0.0
var _t := 0.0
var _wave := 0
var _queue: Array = []
var _spawn_cd := 0.0
var _meter := 0.0
var _said_lit := false
var _offers := {}
var _owed := {}
var _wipe := 0.0
var _saves := {}
var _begun := false

func build() -> void:
	StageKit.sky(self, Color("7f86dd"), 0.40, Color("aab8ff"), 0.46, Color("161838"), 0.014); town = preload("res://scripts/world/town_level.gd").new(); add_child(town); town.build(); level = town
	for k in ["station", "street", "river", "tower"]:
		groups[k] = []
		for p in town.lamp_spots[k]: var l := preload("res://scripts/world/lamp.gd").new(); l.world = self; l.id = lamps.size(); l.position = p; add_child(l); lamps.append(l); groups[k].append(l)
	if Net.is_host(): bake_nav(town.solid)
	spawn = SPAWNS[int(data.get("stage", 0))]; var petals := Fx.particles(Color("ffc4dc"), 60, 0.4, 0.10, 7.0, false); petals.name = "Petals"; petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; petals.emission_box_extents = Vector3(13, 1, 10); petals.gravity = Vector3(0.5, -0.9, 0.2); petals.scale_amount_curve = null; petals.damping_min = 0.3; petals.damping_max = 0.6; petals.preprocess = 6.0; add_child(petals); started = Time.get_ticks_msec() / 1000.0; Sfx.music("town"); hud.title("案件 001", Case001.TITLE)
func _sid() -> String: return Case001.STAGES[stage].id
func safe_spot() -> Vector3: return SPAWNS[maxi(stage, 0)] + Vector3(0, 0.5, 0)
func meter() -> float: return _meter
func set_meter(v: float) -> void: _meter = v

# ------------------------------------------------------------------ 房主：流程
func peer_ready(id: int) -> void:
	if not _begun:
		if Net.roster.values().all(func(c): return c.loaded) or started + 12.0 < Time.get_ticks_msec() / 1000.0: _begin()
		return
	if id == 1: return
	Net.tell_peer(id, "full", [stage, opened, goal, phase]); _owed[id] = clampi(stage, 0, 3); _next_offer(id)
func _begin() -> void:
	_begun = true; var s := int(data.get("stage", 0)); for i in s: _open(["station", "street", "river"][i]); if i == 2: _open("home")
	_start(s); for id in Net.roster: _owed[id] = s; _next_offer(id)
func _start(i: int) -> void:
	stage = i; _wave = 0; _t = 0.0; _queue.clear(); _meter = 0.0; _said_lit = false; _wipe = 0.0; _saves.clear(); spawn = SPAWNS[i]; Net.tell("stage", [i]); _say(Case001.STAGES[i].enter)
	if i < 3: _phase("light", Case001.STAGES[i].goal); _spawn_cd = 0.0
	else: _phase("boss", Case001.STAGES[i].fight); _boss_begin()
func _phase(p: String, g: String) -> void: phase = p; _t = 0.0; goal = g; Net.tell("goal", [p, g])
func _say(lines: Array) -> void: if not lines.is_empty(): Net.tell("say", [lines])
func _open(id: String) -> void: opened.append(id); Net.tell("open", [id])

func _physics_process(dt: float) -> void:
	super(dt)
	if not Net.is_host(): return
	if not _begun: if started + 12.0 < Time.get_ticks_msec() / 1000.0: _begin()
	if not _begun or phase in ["end", "fail"]: return
	_t += dt; _spawn_cd -= dt; _pump(); _check_wipe(dt); var S: Dictionary = Case001.STAGES[stage]; var L: Array = groups[_sid()]; var lit := L.filter(func(l): return l.lit).size()
	match phase:
		"light":
			if stage == 2: _waves(S)
			if lit > 0 and not _said_lit and stage != 2: _said_lit = true; _say(S.lit); _phase("fight", S.fight)
			if stage == 2 and lit == 2: for l in L: l.locked = true
			if stage == 2 and lit == 2: _say(S.lit); _open("home"); _phase("yard", "進入委託人的老家")
		"fight":
			_waves(S)
			if stage == 0: if _wave >= S.waves.size() and _queue.is_empty() and enemies().is_empty(): _done()
			if stage == 1:
				_meter = minf(_meter + dt / S.hold * minf(float(lit) / lamps_needed(), 1.0), 1.0)      # 燈不夠就變慢，但不會倒退
				if _wave >= S.waves.size() and _t > S.waves[-1].at + 18.0: _t = S.waves[-1].at - 2.0; _wave -= 1      # 還沒穩定就繼續來
				if _meter >= 1.0: _banish(); _done()
		"yard":
			if _wave < 90 and agents().any(func(a): return a.alive() and a.global_position.z < -83.5): _wave = 90; _queue.clear(); _add(S.yard, "yard"); _phase("yard", "清除院子裡的影子"); _wave = 90
			if _wave == 90 and _queue.is_empty() and _t > 1.0 and not enemies().any(func(e): return e.global_position.z < -82.0): _phase("photo", "調查院子裡的全家福")
		"pick":
			if _t > 45.0: for id in _offers.keys(): req_pick(id, _offers[id][0])
			if _owed.values().all(func(n): return n <= 0) and _t > 1.0: _open(_sid()); _phase("walk", "前往%s" % Case001.STAGES[stage + 1].name)
		"walk":
			var in_ := agents().filter(func(a): return a.alive() and a.net_pos.z < ENTER_Z[stage + 1]).size(); var n := agents().filter(func(a): return a.alive()).size()
			if in_ > 0 and (stage + 1 < 3 or in_ >= n or _meter > 1.0): _start(stage + 1)
			elif in_ > 0: _meter += dt / 10.0        # 最後一段等大家到齊，最多等十秒
func lamps_needed() -> int: return clampi(Net.count() + 1, 2, Case001.STAGES[1].need)
func _waves(S: Dictionary) -> void:
	while _wave < S.waves.size() and _t >= S.waves[_wave].at: _add(S.waves[_wave].who, _sid()); _wave += 1
func _add(who: Dictionary, where: String) -> void:
	var k := 1.0 + EnemyDB.COUNT_PER_PLAYER * (Net.count() - 1); var P: Array = town.spawns[where].duplicate(); P.shuffle(); var i := 0
	for e in who: for n in maxi(1, roundi(who[e] * k)): _queue.append([e, P[i % P.size()] + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))]); i += 1
func _pump() -> void:
	if _queue.is_empty() or _spawn_cd > 0.0 or minions() >= 9 + Net.count() * 4: return
	var q: Array = _queue.pop_front(); _spawn_cd = 0.22; spawn_enemy(q[0], q[1])
func _banish() -> void: _queue.clear(); for e in enemies(): if e.kind != "keeper": units.erase(e.uid); Net.tell("kill", [e.uid]); e.vanish()
func _done() -> void:
	_say(Case001.STAGES[stage].done); for a: Avatar in agents(): if not a.alive(): a.revive(1.0); Net.tell("respawn", [a.uid, a.net_pos if a.net_pos.y > -3.0 else safe_spot()])
	for a: Avatar in agents(): a.hp = a.max_hp; a.energy = 100.0
	for l in groups[_sid()]: l.locked = true
	_meter = 0.0; Net.tell("cleared", []); for id in Net.roster: _owed[id] = _owed.get(id, 0) + 1; _next_offer(id)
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
	Net.tell("down", [a.uid]); if Net.count() > 1: _say(Case001.DOWNED)
	elif not _saves.has(a.uid): _saves[a.uid] = 2.6; _say(Case001.SOLO_SAVE)
func on_away(a: Avatar) -> void: Net.tell("toast", ["%s 失去同步，正在重新連結 …" % Net.roster.get(a.uid, {}).get("name", "探員")])
func respawn(a: Avatar) -> void:
	var l := nearest_lamp(a.net_pos, true); var p: Vector3 = l.global_position + Vector3(1.2, 0.2, 1.0) if l and l in groups[_sid()] else safe_spot(); a.revive(0.6); Net.tell("respawn", [a.uid, p])
func _check_wipe(dt: float) -> void:
	for id in _saves.keys(): if _saves[id] > 0.0: _saves[id] -= dt; if _saves[id] <= 0.0 and units.has(id) and not units[id].alive(): units[id].revive(0.55); Net.tell("revived", [id])
	if agents().any(func(a): return a.alive()) or _saves.values().any(func(v): return v > 0.0): _wipe = 0.0; return
	_wipe += dt; if _wipe > 1.6: phase = "fail"; Net.tell("fail", [])
func req_retry(id: int) -> void:
	if id != 1 or phase != "fail": return
	for e in enemies(): units.erase(e.uid); Net.tell("kill", [e.uid]); e.vanish()
	for l in groups[_sid()]: l.locked = false; l.apply(false, 0.0)
	for a: Avatar in agents(): a.revive(1.0); a.energy = 100.0; Net.tell("respawn", [a.uid, SPAWNS[stage] + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-0.5, 1.0))])
	assist += 1; Net.tell("retry", []); _start(stage); _say(Case001.RETRY)
func req_abandon(id: int) -> void: if id == 1: Game.go("agency", {"result": {"win": false}})

# ---- 調查照片
func req_use(id: int) -> void:
	var a: Unit = units.get(id); if phase != "photo" or a == null or Combat.flat3(a.net_pos - town.photo) > 2.8: return
	Net.tell("photo", []); _say(Case001.STAGES[2].photo); _done()

# ---- Boss
func _boss_begin() -> void:
	Net.tell("arena", [true]); for l in groups.tower: l.locked = false; l.apply(true, 1.0)
	boss = spawn_enemy("keeper", town.boss_at); Net.tell("boss_in", [boss.uid])
func boss_home() -> Vector3: return town.boss_at + Vector3(0, 0, -1.5)
func boss_phase(n: int) -> void: _say(Case001.STAGES[3]["phase%d" % n]); if n == 2: goal = "重新點亮街燈，削弱守燈人"; Net.tell("goal", ["boss", goal])
func darken() -> void: Net.tell("dark", []); for l in groups.tower: l.darken()
func boss_summon() -> void: _add({"dweller": 2} if boss.phase == 1 else {"dweller": 2, "snuffer": 1}, "tower")
func on_kill(e: Enemy, src: int) -> void:
	if e.kind != "keeper": super(e, src); return
	_stat(src, "kills", 1); phase = "end"; e.set_state(Enemy.KNEEL); _banish(); for a: Avatar in agents(): if not a.alive(): a.revive(0.5)
	for l in groups.tower: l.apply(true, 1.0); l.locked = true
	Net.tell("boss_end", [e.uid]); _say(Case001.STAGES[3].done)
	await get_tree().create_timer(10.0).timeout
	if is_inside_tree() and Net.is_host(): Game.go("agency", {"result": {"win": true, "time": Time.get_ticks_msec() / 1000.0 - started, "stats": _stats()}})
func _stats() -> Array: return Net.roster.values().map(func(c): return {"name": c.name, "agent": c.agent, "stats": c.stats})
func lamp_changed(l: Node, who: int) -> void: if l.lit: _stat(who, "lamps", 1); Net.tell("lamp_said", [l.id, l.lit])

# ------------------------------------------------------------------ 所有人：收到房主的通知
func net_stage(i: int) -> void:
	stage = i; spawn = SPAWNS[i]; if i != 3: hud.chapter(Case001.STAGES[i].name)
	Sfx.music("boss" if i == 3 else "town")
func net_goal(p: String, g: String) -> void:
	if not Net.is_host(): phase = p; goal = g
	hud.set_goal(g, p == "fight" and stage == 1)
func net_say(lines: Array) -> void: hud.say(lines)
func net_open(id: String) -> void: town.open(id); Sfx.play("gate", -4.0)
func net_full(i: int, ids: Array, g: String, ph: String) -> void:
	phase = ph
	stage = i; spawn = SPAWNS[i]; goal = g; for k in ids: town.open(k)
	if local: local.global_position = SPAWNS[i] + Vector3(0.5, 0.3, 0); rig.snap(local.global_position)
	hud.set_goal(g, false); if i == 3: net_arena(true)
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
func net_photo() -> void: Fx.burst(self, town.photo + Vector3(0, 1, 0), Color("ffe6a8"), 30, 3.0, 0.22, 0.9); Sfx.play("memory", -2.0)
func net_arena(on: bool) -> void:
	if on: town.gate("arena", -3.4, 3.4, -101.4, 3.0)
	else: town.open("arena")
func net_boss_in(_uid: int) -> void: rig.show_place(town.boss_at + Vector3(0, 2.0, 1.5), 3.2); Sfx.play("bell", -2.0); hud.title("守燈人", "提著熄滅之燈的影子")
func net_dark() -> void: Sfx.play("dark", 0.0); rig.trauma = 0.7; hud.fade_flash(Color(0.02, 0.01, 0.08, 0.85), 1.2)
func net_boss_end(uid: int) -> void:
	phase = "end"; cheering = true; hud.set_goal("", false); hud.fade_flash(Color(1.0, 0.92, 0.7, 0.9), 1.6); Sfx.music(""); Sfx.play("memory", 0.0); rig.show_place(town.boss_at + Vector3(0, 1.5, 4), 7.0)
	var b: Enemy = units.get(uid); if b: b.hp = 0.0; b.lamp_light.light_color = Color("ffc46b"); var tw := b.create_tween(); tw.tween_property(b.lamp_light, "light_energy", 4.5, 2.5); tw.parallel().tween_property(b.lamp_light, "omni_range", 14.0, 2.5); Fx.burst(self, b.center(), Color("ffd89a"), 60, 6.0, 0.3, 1.6)
func net_lamp_said(_i: int, on: bool) -> void: if not on and phase == "fight": hud.toast("有一盞街燈被熄滅了！")
func use_pressed() -> void: if phase == "photo" and local and Combat.flat3(local.global_position - town.photo) < 2.6: Net.ask("use", [])

## 畫面提示：互動文字與目標位置
func prompt() -> String:
	if local == null or not local.alive(): return ""
	for o in agents(): if o != local and o.has(Unit.DOWN) and Combat.flat(o, local.global_position) < 2.0: return "按住　重新同步 %s" % Net.roster.get(o.uid, {}).get("name", "隊友")
	if _usable_lamp(local): return "按住　點亮街燈"
	if phase == "photo" and Combat.flat3(local.global_position - town.photo) < 2.6: return "調查照片"
	return ""
func markers() -> Array:
	var r: Array = []
	if stage >= 0 and phase in ["light", "fight", "boss"]: for l in groups[_sid()]: if not l.lit: r.append([l.global_position + Vector3(0, 3.4, 0), "燈", Color("ffc77d")])
	if phase == "walk" and stage < 3: r.append([SPAWNS[stage + 1] + Vector3(0, 1.2, -1.5), "往", Color("8fe3ff")])
	if phase == "yard" and not enemies().any(func(e): return e.global_position.z < -82.0): r.append([Vector3(0, 3, -85), "往", Color("8fe3ff")])
	if phase == "photo": r.append([town.photo + Vector3(0, 1.8, 0), "查", Color("ffe6a8")])
	for a in agents(): if a != local and not a.has(Unit.AWAY): r.append([a.global_position + Vector3(0, 2.0, 0), "救" if a.has(Unit.DOWN) else "", Color("ff7a88") if a.has(Unit.DOWN) else a.info.color])
	return r
func _process(dt: float) -> void:
	super(dt)
	if stage == 1 and phase == "fight": hud.set_goal("%s\n亮著 %d 盞（需要 %d 盞）" % [goal, groups.street.filter(func(l): return l.lit).size(), lamps_needed()], true)
	var p := get_node_or_null("Petals"); if p and local: p.global_position = local.global_position + Vector3(0, 8, 0)

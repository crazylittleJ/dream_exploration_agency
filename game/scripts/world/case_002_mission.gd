extends "res://scripts/world/mission.gd"
## 案件 002「沒有終點的末班車」：依線索分辨乘客，真的檢票、假的拆穿。
var riders := {}                   ## 段落 → 乘客陣列
var clues: Array = []              ## 目前的線索代號
var note := ""                     ## 目前的線索文字
var copies := {}                   ## 分身 uid → 名牌（所有人都有，用來顯示名字）
var _turn := 0
var _cast: Array = []              ## 目前這一段的乘客外觀，補傳給中途加入的人
var _told := {}
var _real := 0                     ## 房主：哪一個分身是 Boss 本尊
var _real_hurt := 0.0
var _beam_t := 0.0

func lay_out() -> void:
	StageKit.sky(self, Color("7c93e6"), 0.44, Color("9fc0ff"), 0.42, Color("0c1a38"), 0.010, Vector3(-50, -34, 0)); level = preload("res://scripts/world/train_level.gd").new(); level.world = self; add_child(level); level.build()
	for s in ["deck", "dining"]:
		riders[s] = []
		for p in level.seats[s]: var r := Passenger.new(); r.uid = -50001 - gadgets.size(); r.world = self; r.position = p; add_child(r); units[r.uid] = r; gadgets.append(r); riders[s].append(r)
func opens_before(i: int) -> Array: return [["deck"], ["dining"], ["freight"]][i]

func begin_stage(i: int) -> void:
	match i:
		0, 1: _seat_riders(stages[i]); _phase("check", stages[i].goal)
		2: _beam_t = 9.0; _phase("hold", stages[i].goal)
		3: _phase("boss", stages[i].fight); start_boss("collector", level.boss_at)
	if i == 1: var P: Array = level.case_spots.duplicate(); P.shuffle(); for k in mini(stages[1].cases + Net.count() - 1, P.size()): spawn_enemy("mimic", P[k]).set_state(Enemy.HIDE)
func tick_stage(dt: float, s: Dictionary) -> void:
	match phase:
		"check":
			if left() > 0: _waves(s); return
			for e in enemies(): if e.state == Enemy.HIDE: _remove(e)
			if _queue.is_empty() and enemies().is_empty() and _t > 1.0: _done()
		"hold":
			_waves(s); _meter = minf(_t / s.hold, 1.0); _beam_t -= dt
			if _beam_t <= 0.0 and _meter < 0.97: _beam_t = lerpf(s.beam[0], s.beam[1], _meter); Net.tell("beam", [randf_range(-4.4, 4.4), 3.3 + 0.35 * Net.count()])
			if _meter >= 1.0: _banish(); _done()
func reset_stage() -> void: _real = 0; for r in riders.get(_sid(), []): r.state = Passenger.EMPTY
func respawn_spot(_a: Avatar) -> Vector3:
	for o in agents(): if o.alive(): return o.net_pos + Vector3(0.8, 0.2, 0.8)
	return safe_spot()

# ------------------------------------------------------------------ 乘客與線索
## 隨機決定線索與 n 位乘客的外觀。冒充者符合所有線索，真正的乘客至少有一項不符合
static func deal(n: int, fakes: int, clues: int) -> Dictionary:
	var K: Array = Case002.CLUES.keys(); if clues == 1: K.erase("stare")      # 教學段落只用一眼就看得到的線索
	K.shuffle(); K = K.slice(0, clues); var bad: Array = range(n); bad.shuffle(); bad = bad.slice(0, fakes); var looks: Array = []
	for i in n:
		var l := {"bag": randf() < 0.5, "hat": randf() < 0.5, "scarf": ["", "blue", "red"][randi() % 3], "stare": false}; var safe: String = "" if i in bad else K[randi() % K.size()]
		for k in K: l.merge(Case002.CLUES[k].real if k == safe or (i not in bad and randf() < 0.45) else Case002.CLUES[k].fake, true)
		if l.scarf == "" and randf() < 0.5: l.scarf = "blue"
		looks.append(l)
	return {"clues": K, "fakes": bad, "looks": looks}
## 這個外觀符合線索嗎？只用畫面上看得到的資訊
static func matches(l: Dictionary, K: Array) -> bool: return K.all(func(k): var f: Dictionary = Case002.CLUES[k].fake; return f.keys().all(func(x): return l.get(x) == f[x]))
## 房主：安排這一段的乘客
func _seat_riders(s: Dictionary) -> void:
	_told.clear(); _turn += 1; var R: Array = riders[s.id]; var d := deal(R.size(), s.fakes, s.clues); for i in R.size(): R[i].fake = i in d.fakes
	var words: Array = d.clues.map(func(k): return C.CLUES[k].note); _cast = [s.id, d.looks, d.clues, _turn]; Net.tell("seats", _cast); var say: Array = C.SAY["clue%d" % s.clues]; _say([[say[0], say[1] % words]] + ([C.SAY.how] if stage == 0 else []))
func net_seats(id: String, all_: Array, K: Array, turn: int) -> void:
	clues = K; note = "，而且".join(K.map(func(k): return C.CLUES[k].note))
	for i in all_.size(): riders[id][i].seat(all_[i], turn)
func send_late(id: int) -> void:
	if phase == "check": Net.tell_peer(id, "seats", _cast)
	for uid in copies: if units.has(uid): Net.tell_peer(id, "copy", [uid, copies[uid]])
func net_nudge(i: int) -> void: if i >= 0 and i < gadgets.size(): gadgets[i].nudge()
func left() -> int: return riders.get(_sid(), []).filter(func(r): return r.state == Passenger.WAIT).size() if stage >= 0 else 0
func _once(k: String) -> void: if not _told.has(k): _told[k] = true; _say([C.SAY[k]])
## 房主：一位乘客有了結果
func passenger_done(r: Passenger, s: int, who: int) -> void:
	var p := r.global_position + Vector3(-1.6 * signf(r.global_position.x), 0, 0.4)
	if s == Passenger.CLEARED:
		_stat(who, "tickets", 1); _once("real")
		for a: Avatar in agents(): if a.alive() and Combat.flat(a, r.global_position) < 7.0: a.hp = minf(a.hp + 24.0, a.max_hp); a.energy = 100.0; Net.tell("healed", [a.uid])
	elif s == Passenger.EXPOSED: _stat(who, "tickets", 1); _once("fake"); var e := spawn_enemy("faceless", p); e.hp *= 0.55; e.afflict("stun", 1.0, 2.0)
	elif r.fake:
		_once("bad_punch"); Net.tell("toast", ["檢票失敗：那是冒充者！"]); if units.has(who): units[who].hurt(16.0, Damage.DARK, 0, Vector3(0, 0, 6)); units[who].afflict("stun", 1.0, 0.9)
		for k in 2: spawn_enemy("faceless", p + Vector3(0, 0, k * 1.2))
	else: _once("bad_hit"); Net.tell("toast", ["那是真正的乘客！影子趁機出現了"]); _add({"faceless": 2, "puncher": 1}, _sid())

# ------------------------------------------------------------------ 橫樑
func net_beam(gap: float, wide: float) -> void: var b := preload("res://scripts/world/beam.gd").new(); b.world = self; b.gap = gap; b.wide = wide; add_child(b); beam = b
var beam: Node3D

# ------------------------------------------------------------------ 拾面者
func boss_home() -> Vector3: return level.middle
func boss_summon() -> void: _add({"faceless": 2} if boss.phase < 3 else {"faceless": 2, "mask": 1}, "table")
## 混進探員之中：兩到三個分身（太多會變成混戰）；另外一個是本尊，名牌會寫錯
func copies_begin() -> void:
	_real_hurt = 0.0; var who: Array = Net.roster.values().map(func(c): return [c.agent, c.name]); who.shuffle(); who = who.slice(0, 3); var extra: Array = AgentDB.ORDER.duplicate(); extra.shuffle(); while who.size() < 2: var a: String = extra.pop_back(); who.append([a, AgentDB.ALL[a].name])
	var m: Array = who[randi() % who.size()]; var all_: Array = who + [[m[0], _misspell(m[1])]]; var spots: Array = level.spawns.table.duplicate(); spots.shuffle(); var order: Array = range(all_.size()); order.shuffle()
	for k in order.size():
		var i: int = order[k]; var e := spawn_enemy("copy_" + all_[i][0], spots[k % spots.size()]); if i == all_.size() - 1: _real = e.uid; e.max_hp = 9999.0; e.hp = 9999.0
		Net.tell("copy", [e.uid, all_[i][1]])
static func _misspell(n: String) -> String: var i := randi() % maxi(n.length(), 1); return n.substr(0, i) + "？" + n.substr(i + 1)
func copies_end() -> void:
	for e in enemies(): if e.info.get("brain", "") == "copy": _remove(e)
	_real = 0
func on_hurt(u: Unit, d: float, type: String, src: int, quiet: bool) -> void:
	super(u, d, type, src, quiet); if _real == 0 or u.uid != _real or boss == null: return
	_real_hurt += d; if _real_hurt >= 60.0 + 40.0 * (Net.count() - 1): var p := u.global_position; copies_end(); boss.exposed(p); Net.tell("found", [p]); _say([C.SAY.found])
func net_copy(uid: int, n: String) -> void: copies[uid] = n
func net_found(p: Vector3) -> void: Fx.disc(self, p, 5.0, "shock", Color("fff2b0"), 0.7); Fx.burst(self, p + Vector3(0, 1.5, 0), Color("fff6e0"), 46, 7.0, 0.3, 0.9); Sfx.at("glass", p, 2.0); rig.trauma = 0.6
func arena_gate(on: bool) -> void:
	if on: level.gate("arena", -1.8, 1.8, -101.2, 0.0)
	else: level.open("arena")
func boss_done() -> void: boss.facing = 0.0      # 轉向鏡頭
func boss_arrives() -> void: rig.show_place(level.boss_at + Vector3(0, 1.6, 2.0), 3.4); Sfx.play("whistle", 0.0, 0.7); hud.title("拾面者", "替不存在的列車檢票的人")
func boss_falls(b: Enemy) -> void:
	rig.show_place(b.global_position + Vector3(0, 1.0, 3.0), 9.0); for k in 4: Fx.burst(self, b.center() + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.2), 0), Color("fff6e0"), 26, 6.0, 0.3, 1.5)
	Sfx.play("glass", 0.0, 0.8); var tw := b.create_tween(); tw.tween_interval(3.2); tw.tween_method(b.set_fade, 1.0, 0.0, 2.2)
	var at := b.global_position; await get_tree().create_timer(3.0, false).timeout      # 名冊從斗篷底下掉出來
	var book := Kit.make("Train/ledger", at + Vector3(0, 2.4, 0.4), 25, 2.6, 0.0, false); add_child(book); var l := OmniLight3D.new(); l.light_color = Color("ffd98f"); l.light_energy = 1.6; l.omni_range = 5.0; l.position.y = 0.5; book.add_child(l)
	var t2 := book.create_tween(); t2.tween_property(book, "position", at + Vector3(0, 0.9, 0.4), 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t2.parallel().tween_property(book, "rotation:x", deg_to_rad(38), 1.1); Fx.disc(self, at, 2.2, "shock", Color("ffd98f"), 0.8); Sfx.play("learn", -4.0)

# ------------------------------------------------------------------ 畫面
func net_stage(i: int) -> void: super(i); _run_train(i)
func net_full(i: int, ids: Array, g: String, ph: String) -> void: super(i, ids, g, ph); _run_train(i)
func _run_train(i: int) -> void: level.want_speed = [17.0, 17.0, 23.0, 0.0][i]
func net_cleared() -> void: super(); if stage == 2: level.want_speed = 6.0
func show_goal() -> void: hud.set_goal(goal, phase == "hold")
func extra_markers() -> Array:
	var r: Array = []; if phase != "check": return r
	for p in _nearest(local).slice(0, 2): r.append([p.global_position + Vector3(0, 2.3, 0), "客", Color("ffe6a8")])
	return r
func _process(dt: float) -> void:
	super(dt); if stage >= 0 and phase == "check": hud.set_goal("%s　剩 %d 位\n冒充者：%s" % [goal, left(), note], false)
	for uid in copies.keys():
		var e: Unit = units.get(uid); if e == null: if Net.is_host() or copies.size() > 12: copies.erase(uid)
		if e and e.nameplate == null: var t := Label3D.new(); t.text = copies[uid]; t.billboard = BaseMaterial3D.BILLBOARD_ENABLED; t.font = UI.font(); t.font_size = 52; t.pixel_size = 0.0070; t.outline_size = 14; t.outline_modulate = Color(0.06, 0.05, 0.12, 0.9); t.position.y = 2.55; t.no_depth_test = true; t.modulate = Color("ffe9d0"); e.add_child(t); e.nameplate = t
## 還沒分辨的乘客，由近到遠
func _nearest(a: Avatar) -> Array:
	var L: Array = riders[_sid()].filter(func(r): return r.state == Passenger.WAIT); if a: L.sort_custom(func(x, y): return Combat.flat(x, a.global_position) < Combat.flat(y, a.global_position))
	return L
func todo(a: Avatar) -> Dictionary:
	if phase == "check":
		var L := _nearest(a); if not L.is_empty(): return {"hit": L[0]} if matches(L[0].looks, clues) else {"hold": L[0]}
	if phase == "hold":
		var t := {"go": Vector3(0, 0, -74)}; if is_instance_valid(beam): t.lane = [beam.gap, beam.wide, beam.position.z if beam.visible else -999.0]
		return t
	if phase == "boss" and boss_hiding(): for uid in copies: if "？" in copies[uid] and units.has(uid): return {"hit": units[uid]}
	return {}
func boss_hiding() -> bool: return enemies().any(func(e): return e.is_boss() and e.state == Enemy.HIDE)

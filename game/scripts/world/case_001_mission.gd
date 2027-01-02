extends "res://scripts/world/mission.gd"
## 案件 001「不再亮起的街燈」：點亮並守住街燈。
var groups := {}                   ## 段落 → 街燈陣列
var _said_lit := false

func lay_out() -> void:
	StageKit.sky(self, Color("7f86dd"), 0.40, Color("aab8ff"), 0.46, Color("161838"), 0.014); level = preload("res://scripts/world/town_level.gd").new(); add_child(level); level.build()
	for s in stages:
		groups[s.id] = []
		for p in level.lamp_spots[s.id]: var l := preload("res://scripts/world/lamp.gd").new(); l.world = self; l.id = gadgets.size(); l.position = p; add_child(l); lamps.append(l); gadgets.append(l); groups[s.id].append(l)
	var petals := Fx.particles(Color("ffc4dc"), 60, 0.4, 0.10, 7.0, false); petals.name = "Petals"; petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; petals.emission_box_extents = Vector3(13, 1, 10); petals.gravity = Vector3(0.5, -0.9, 0.2); petals.scale_amount_curve = null; petals.damping_min = 0.3; petals.damping_max = 0.6; petals.preprocess = 6.0; add_child(petals)
func opens_before(i: int) -> Array: return [["station"], ["street"], ["home", "river"]][i]
func _lit() -> int: return groups[_sid()].filter(func(l): return l.lit).size()
func lamps_needed() -> int: return clampi(Net.count() + 1, 2, stages[1].need)

func begin_stage(i: int) -> void:
	_said_lit = false
	if i < 3: _phase("light", stages[i].goal); return
	_phase("boss", stages[i].fight); for l in groups.tower: l.locked = false; l.apply(true, 1.0)
	start_boss("keeper", level.boss_at)
func tick_stage(dt: float, s: Dictionary) -> void:
	var lit := _lit()
	match phase:
		"light":
			if stage == 2: _waves(s)
			if lit > 0 and not _said_lit and stage != 2: _said_lit = true; _say(s.lit); _phase("fight", s.fight)
			if stage == 2 and lit == 2: for l in groups.river: l.locked = true
			if stage == 2 and lit == 2: _say(s.lit); _open("home"); _phase("yard", "進入委託人的老家")
		"fight":
			_waves(s)
			if stage == 0 and waves_over(s): _done()
			if stage == 1:
				_meter = minf(_meter + dt / s.hold * minf(float(lit) / lamps_needed(), 1.0), 1.0)      # 燈不夠就變慢，但不會倒退
				if _wave >= s.waves.size() and _t > s.waves[-1].at + 18.0: _t = s.waves[-1].at - 2.0; _wave -= 1      # 還沒穩定就繼續來
				if _meter >= 1.0: _banish(); _done()
		"yard":
			if _wave < 90 and agents().any(func(a): return a.alive() and a.global_position.z < -83.5): _queue.clear(); _add(s.yard, "yard"); _phase("yard", "清除院子裡的影子"); _wave = 90
			if _wave == 90 and _queue.is_empty() and _t > 1.0 and not _in_yard(): _phase("photo", "調查院子裡的全家福")
func _in_yard() -> bool: return enemies().any(func(e): return e.global_position.z < -82.0)
func clear_stage() -> void: for l in groups[_sid()]: l.locked = true
func reset_stage() -> void: for l in groups[_sid()]: l.locked = false; l.apply(false, 0.0)
func respawn_spot(a: Avatar) -> Vector3: var l := nearest_lamp(a.net_pos, true); return l.global_position + Vector3(1.2, 0.2, 1.0) if l and l in groups[_sid()] else safe_spot()
func lamp_changed(l: Node, who: int) -> void:
	if l.lit: _stat(who, "lamps", 1)
	Net.tell("lamp_said", [l.lit])
func net_lamp_said(on: bool) -> void: if not on and phase == "fight": hud.toast("有一盞街燈被熄滅了！")

# ---- 調查照片
func req_use(id: int) -> void:
	var a: Unit = units.get(id); if phase != "photo" or a == null or Combat.flat3(a.net_pos - level.photo) > 2.8: return
	Net.tell("photo", []); _say(stages[2].photo); _done()
func net_photo() -> void: Fx.burst(self, level.photo + Vector3(0, 1, 0), Color("ffe6a8"), 30, 3.0, 0.22, 0.9); Sfx.play("memory", -2.0)
func use_pressed() -> void: if phase == "photo" and local and Combat.flat3(local.global_position - level.photo) < 2.6: Net.ask("use", [])

# ---- 守燈人
func boss_home() -> Vector3: return level.boss_at + Vector3(0, 0, -1.5)
func boss_phase(n: int) -> void: super(n); if n == 2: goal = "重新點亮街燈，削弱守燈人"; Net.tell("goal", ["boss", goal])
func darken() -> void: Net.tell("dark", []); for l in groups.tower: l.darken()
func boss_summon() -> void: _add({"dweller": 2} if boss.phase == 1 else {"dweller": 2, "snuffer": 1}, "tower")
func boss_done() -> void: for l in groups.tower: l.apply(true, 1.0); l.locked = true
func net_dark() -> void: Sfx.play("dark", 0.0); rig.trauma = 0.7; hud.fade_flash(Color(0.02, 0.01, 0.08, 0.85), 1.2)
func arena_gate(on: bool) -> void:
	if on: level.gate("arena", -3.4, 3.4, -101.4, 3.0)
	else: level.open("arena")
func boss_arrives() -> void: rig.show_place(level.boss_at + Vector3(0, 2.0, 1.5), 3.2); Sfx.play("bell", -2.0); hud.title("守燈人", "提著熄滅之燈的影子")
func boss_falls(b: Enemy) -> void:
	rig.show_place(level.boss_at + Vector3(0, 1.5, 4), 7.0); b.lamp_light.light_color = Color("ffc46b"); var tw := b.create_tween(); tw.tween_property(b.lamp_light, "light_energy", 4.5, 2.5); tw.parallel().tween_property(b.lamp_light, "omni_range", 14.0, 2.5); Fx.burst(self, b.center(), Color("ffd89a"), 60, 6.0, 0.3, 1.6)

# ------------------------------------------------------------------ 畫面
func show_goal() -> void: hud.set_goal(goal, false)
func extra_prompt() -> String: return "調查照片" if phase == "photo" and Combat.flat3(local.global_position - level.photo) < 2.6 else ""
func extra_markers() -> Array:
	var r: Array = []
	if stage >= 0 and phase in ["light", "fight", "boss"]: for l in groups[_sid()]: if not l.lit: r.append([l.global_position + Vector3(0, 3.4, 0), "燈", Color("ffc77d")])
	if phase == "yard" and not _in_yard(): r.append([Vector3(0, 3, -85), "往", Color("8fe3ff")])
	if phase == "photo": r.append([level.photo + Vector3(0, 1.8, 0), "查", Color("ffe6a8")])
	return r
func _process(dt: float) -> void:
	super(dt)
	if stage == 1 and phase == "fight": hud.set_goal("%s\n亮著 %d 盞（需要 %d 盞）" % [goal, _lit(), lamps_needed()], true)
	var p := get_node_or_null("Petals"); if p and local: p.global_position = local.global_position + Vector3(0, 8, 0)
func todo(a: Avatar) -> Dictionary:
	if stage >= 0 and phase in ["light", "fight", "boss"]:
		var L: Array = groups[_sid()].filter(func(l): return not l.lit); L.sort_custom(func(x, y): return Combat.flat3(x.global_position - a.global_position) < Combat.flat3(y.global_position - a.global_position)); if not L.is_empty(): return {"hold": L[0]}
	if phase == "yard": return {"go": Vector3(Net.my_id() % 3 - 1, 1.2, -87)}
	if phase == "photo": return {"press": level.photo + Vector3(0.6, 0, 1.6)}
	return {}

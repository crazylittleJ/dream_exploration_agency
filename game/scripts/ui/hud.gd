extends Control
## 遊戲中的介面：血量、技能、隊友、目標、小潔通訊、選技能、暫停。
const Icon := preload("res://scripts/ui/skill_icon.gd")
const Bar := preload("res://scripts/ui/bar.gd")
const Inp := preload("res://scripts/world/player_input.gd")
var world: Node
var mood := "normal"
var said_count := 0
var _hp: Control
var _en: Control
var _skills: HBoxContainer
var _ids: Array = []
var _team: VBoxContainer
var _mates := {}
var _goal: Label
var _goal_box: PanelContainer
var _meter: Control
var _prompt: PanelContainer
var _prompt_l: Label
var _comm: PanelContainer
var _comm_l: Label
var _comm_p: TextureRect
var _lines: Array = []
var _shown := 0.0
var _hold := 0.0
var _boss: VBoxContainer
var _boss_bar: Control
var _boss_name: Label
var _toasts: VBoxContainer
var _veil: ColorRect
var _hurt: TextureRect
var _over: Control                 ## 蓋住畫面的視窗（選角、暫停、結算）
var _over_kind := ""
var _offer: Control
var _down: Label
var _marks: Control
var _me: Label
var _jump: Control

func _ready() -> void:
	UI.full(self); mouse_filter = Control.MOUSE_FILTER_IGNORE; _marks = Control.new(); UI.full(_marks); _marks.mouse_filter = Control.MOUSE_FILTER_IGNORE; _marks.draw.connect(_draw_marks); add_child(_marks)
	_hurt = TextureRect.new(); var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.05, 0.5); var gr := Gradient.new(); gr.offsets = [0.55, 1.0]; gr.colors = [Color(0.85, 0.1, 0.2, 0.0), Color(0.85, 0.1, 0.2, 0.75)]; g.gradient = gr; _hurt.texture = g; UI.full(_hurt); _hurt.stretch_mode = TextureRect.STRETCH_SCALE; _hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hurt.modulate.a = 0.0; add_child(_hurt)
	# 左下：自己
	var me := UI.column(5); me.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); me.position = Vector2(26, -96); add_child(me); _me = UI.label("", 18, UI.PAPER, UI.bold()); me.add_child(_me); _hp = Bar.new(Color("ff6b74"), Vector2(270, 20)); _hp.ticks = 10; me.add_child(_hp); _en = Bar.new(Color("7fb4ff"), Vector2(220, 12)); me.add_child(_en)
	# 下方：技能
	_skills = UI.row(12); _skills.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _skills.grow_horizontal = Control.GROW_DIRECTION_BOTH; _skills.offset_top = -92; _skills.offset_bottom = -26; add_child(_skills)
	_team = UI.column(10); _team.position = Vector2(24, 22); add_child(_team)
	# 右上：目標
	_goal_box = PanelContainer.new(); _goal_box.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.06, 0.17, 0.72), 10, Color(1, 0.83, 0.54, 0.35), 1, 14)); _goal_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); _goal_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN; _goal_box.offset_right = -24; _goal_box.offset_top = 22; add_child(_goal_box); var gc := UI.column(6); _goal_box.add_child(gc); gc.add_child(UI.label("目標", 13, UI.GOLD, UI.bold(), false)); _goal = UI.label("", 20, UI.PAPER, UI.bold(), false); gc.add_child(_goal); _meter = Bar.new(UI.GOLD, Vector2(240, 14)); gc.add_child(_meter); _meter.visible = false; _goal_box.visible = false
	# 互動提示
	_prompt = PanelContainer.new(); _prompt.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.06, 0.17, 0.86), 20, UI.GOLD, 2, 10)); _prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; _prompt.offset_top = -176; _prompt.offset_bottom = -134; add_child(_prompt); _prompt_l = UI.label("", 19, UI.PAPER, UI.bold(), false); _prompt.add_child(_prompt_l); _prompt.visible = false
	# 小潔通訊
	_comm = PanelContainer.new(); _comm.add_theme_stylebox_override("panel", UI.box(Color(0.08, 0.07, 0.19, 0.92), 14, Color(1, 0.83, 0.54, 0.5), 2, 10)); _comm.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _comm.grow_vertical = Control.GROW_DIRECTION_BEGIN; _comm.offset_left = 24; _comm.offset_bottom = -124; _comm.custom_minimum_size = Vector2(520, 0); add_child(_comm); var cr := UI.row(14); _comm.add_child(cr); _comm_p = UI.picture("res://assets/portraits/kiyone_normal.png", Vector2(104, 104)); cr.add_child(_comm_p); var cc := UI.column(4); cr.add_child(cc); cc.add_child(UI.label("小潔", 15, UI.GOLD, UI.bold(), false)); _comm_l = UI.label("", 19, UI.PAPER, null, false); _comm_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _comm_l.custom_minimum_size = Vector2(372, 62); cc.add_child(_comm_l); _comm.visible = false
	_boss = UI.column(4); _boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _boss.grow_horizontal = Control.GROW_DIRECTION_BOTH; _boss.offset_top = 22; add_child(_boss); _boss_name = UI.label("", 22, Color("d8c8ff"), UI.serif()); _boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _boss.add_child(_boss_name); _boss_bar = Bar.new(Color("a06cff"), Vector2(520, 18)); _boss.add_child(_boss_bar); _boss.visible = false
	_toasts = UI.column(6); _toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH; _toasts.offset_top = 96; add_child(_toasts)
	_down = UI.label("", 26, Color("ffb0b0"), UI.serif()); _down.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _down.grow_horizontal = Control.GROW_DIRECTION_BOTH; _down.offset_top = 110; _down.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(_down)
	_veil = ColorRect.new(); UI.full(_veil); _veil.color = Color(0.04, 0.03, 0.10, 1); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_veil); create_tween().tween_property(_veil, "color:a", 0.0, 0.7)
	if Game.bot == "": Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func blocking() -> bool: return _over != null
func talking() -> bool: return _comm.visible

func _process(dt: float) -> void:
	var a: Avatar = world.local
	if a and is_instance_valid(a):
		_hp.put(a.hp / a.max_hp); _en.put(a.energy / 100.0); _hp.queue_redraw(); _me.text = "%s　%s" % [Net.roster.get(a.uid, {}).get("name", ""), a.info.name]; _sync_skills(a); var i := 0
		for c in _skills.get_children():
			if c == _jump: c.cd = a.jump_cd / Avatar.JUMP_CD; c.left = a.jump_cd
			elif i < a.skills.size(): var id: String = a.skills[i]; c.left = a.cds.get(id, 0.0); c.cd = clampf(c.left / SkillDB.ALL[id].cd, 0.0, 1.0) if i > 0 else 0.0; c.dim = a.energy < SkillDB.ALL[id].cost; i += 1
			c.queue_redraw()
		_down.text = ("同步率過低　%d\n等待隊友救援" % ceili(a.bleed * Avatar.BLEED) if Net.count() > 1 else "同步率過低") if a.has(Unit.DOWN) else ("正在重新連結　%d" % ceili(a.bleed * 8.0) if a.has(Unit.AWAY) else ""); if a.has(Unit.DOWN) and a.saving > 0.01: _down.text = "隊友正在重新同步　%d%%" % int(a.saving * 100)
		_hurt.modulate.a = lerpf(_hurt.modulate.a, clampf(0.45 - a.hp / a.max_hp, 0.0, 0.45) * 1.4 if a.alive() else 0.5, 1.0 - exp(-4.0 * dt))
	_sync_team(); var p: String = world.prompt() if not blocking() and _offer == null else ""; _prompt.visible = p != ""; if p != "": _prompt_l.text = "%s　%s" % ["B" if world.input.get("pad") else "F", p]; var shift := maxf(560.0 - (size.x - _prompt.size.x) / 2.0, 0.0) if talking() else 0.0; _prompt.offset_left = shift; _prompt.offset_right = shift      # 讓開小潔的對話框
	_meter.put(world.meter()); _tick_comm(dt); _marks.queue_redraw(); var b: Unit = null
	for e in world.enemies(): if e.is_boss(): b = e
	_boss.visible = b != null and b.hp > 0.0; if b: _boss_name.text = b.info.name;  _boss_bar.put(b.hp / b.max_hp); _boss_bar.queue_redraw()
func _sync_skills(a: Avatar) -> void:
	var pad: bool = world.input.get("pad") == true; var sig: Array = a.skills + [pad, world.peaceful]
	if sig == _ids: return
	_ids = sig; for c in _skills.get_children(): _skills.remove_child(c); c.queue_free()
	if world.peaceful: _jump = null; return
	var keys: Array = Inp.PAD_KEYS if pad else Inp.SKILL_KEYS
	for i in 6: var n := Icon.new(a.skills[i] if i < a.skills.size() else "", keys[i], 64.0 if i < 3 else 60.0); _skills.add_child(n)
	_jump = Icon.new("jump", "A" if pad else "空白", 54.0); _jump.size_flags_vertical = Control.SIZE_SHRINK_END; _skills.add_child(_jump)
func _sync_team() -> void:
	var want: Array = Net.roster.keys().filter(func(i): return i != Net.my_id())
	for id in _mates.keys(): if id not in want: _mates[id].root.queue_free(); _mates.erase(id)
	for id in want:
		var u: Avatar = world.units.get(id); if u == null: continue
		if not _mates.has(id) or _mates[id].agent != u.agent:
			if _mates.has(id): _mates[id].root.queue_free()
			var r := UI.row(8); var pic := UI.picture("res://assets/portraits/%s.png" % u.agent, Vector2(46, 46)); r.add_child(pic); var c := UI.column(3); r.add_child(c); var n := UI.label("", 15, u.info.color.lightened(0.5), UI.bold()); c.add_child(n); var b := Bar.new(Color("ff6b74"), Vector2(150, 12)); c.add_child(b); _team.add_child(r); _mates[id] = {"root": r, "name": n, "bar": b, "agent": u.agent}
		var m: Dictionary = _mates[id]; var card: Dictionary = Net.roster[id]; m.name.text = "%s%s" % [card.name, "　已就緒" if world.peaceful and card.ready else ("　倒地！" if u.has(Unit.DOWN) else ("　重新連結中" if u.has(Unit.AWAY) else ""))]; m.bar.color = Color("ff6b74") if u.alive() else Color("8a86a8"); m.bar.put(u.hp / u.max_hp if u.alive() else u.bleed); m.bar.queue_redraw()
func set_goal(g: String, meter: bool) -> void: _goal.text = g; _goal_box.visible = g != ""; _meter.visible = meter

# ------------------------------------------------------------------ 目標箭頭與準星
func _draw_marks() -> void:
	var cam: Camera3D = world.rig.cam; if cam == null or blocking(): return
	var s := size; var f := UI.bold(); var T := Time.get_ticks_msec() / 1000.0
	for m in world.markers():
		var p: Vector3 = m[0]; var back := cam.is_position_behind(p); var q := cam.unproject_position(p); if back: q = s - q
		var c: Color = m[2]; var r := Rect2(Vector2(46, 84), s - Vector2(92, 210)); var in_ := r.has_point(q) and not back
		if in_: if m[1] == "": continue
		if in_: q.y += sin(T * 4.0) * 4.0
		else: var mid := s / 2; var d := (q - mid).normalized(); var k := minf((r.size.x / 2) / maxf(absf(d.x), 0.001), (r.size.y / 2) / maxf(absf(d.y), 0.001)); q = r.get_center() + d * k; var n := d.orthogonal(); _marks.draw_colored_polygon(PackedVector2Array([q + d * 26, q + d * 14 + n * 9, q + d * 14 - n * 9]), c)
		_marks.draw_circle(q, 15, Color(UI.INK, 0.9)); _marks.draw_arc(q, 15, 0, TAU, 28, c, 2.5, true); if m[1] != "": var w := f.get_string_size(m[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; _marks.draw_string(f, q + Vector2(-w / 2, 6), m[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, c)
		else: _marks.draw_circle(q, 6, c)
	if not world.peaceful and world.local and not world.input.get("pad") and Game.bot == "": var q := _marks.get_local_mouse_position(); _marks.draw_arc(q, 11, 0, TAU, 30, Color(UI.INK, 0.8), 4.0, true); _marks.draw_arc(q, 11, 0, TAU, 30, world.local.info.color.lightened(0.4), 2.0, true); _marks.draw_circle(q, 2.0, Color.WHITE)

# ------------------------------------------------------------------ 小潔通訊
func say(lines: Array) -> void:
	said_count += 1; var busy := _comm.visible; if _lines.size() > 4: _lines.clear()
	_lines.append_array(lines); if not busy: _next_line()
func _next_line() -> void:
	if _lines.is_empty(): _comm.visible = false; return
	var l: Array = _lines.pop_front(); mood = l[0]; _comm_p.texture = load("res://assets/portraits/kiyone_%s.png" % l[0]); _comm_l.text = l[1]; _comm_l.visible_characters = 0; _shown = 0.0; _hold = 2.0 + l[1].length() * 0.075; _comm.visible = true; _comm.reset_size(); Sfx.play("comm", -12.0)
func _tick_comm(dt: float) -> void:
	if not _comm.visible: return
	_shown += dt * 34.0; _comm_l.visible_characters = int(_shown); if _shown >= _comm_l.text.length(): _hold -= dt
	elif int(_shown) % 3 == 0 and int(_shown - dt * 34.0) != int(_shown): Sfx.play("talk", -24.0, randf_range(0.95, 1.15))
	if _hold <= 0.0: _next_line()

# ------------------------------------------------------------------ 標題、提示、轉場
func title(a: String, b: String) -> void:
	var v := UI.column(2); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.offset_top = -170; v.offset_bottom = -170; var x := UI.label(a, 24, UI.GOLD, UI.serif()); var y := UI.label(b, 50, UI.PAPER, UI.serif()); for l in [x, y]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	add_child(v); v.modulate.a = 0.0; var t := v.create_tween(); t.tween_property(v, "modulate:a", 1.0, 0.6); t.tween_interval(2.4); t.tween_property(v, "modulate:a", 0.0, 0.8); t.tween_callback(v.queue_free)
func chapter(s: String) -> void: if s != "車站前": banner(s)
func banner(s: String) -> void:
	var l := UI.label(s, 34, UI.PAPER, UI.serif()); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.offset_top = 128; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(l); l.modulate.a = 0.0; var t := l.create_tween(); t.tween_property(l, "modulate:a", 1.0, 0.35); t.tween_interval(1.8); t.tween_property(l, "modulate:a", 0.0, 0.6); t.tween_callback(l.queue_free)
func toast(s: String) -> void:
	for c in _toasts.get_children(): if c.get_meta("t", "") == s: return
	var l := UI.label(s, 18, UI.PAPER, UI.bold()); l.set_meta("t", s); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _toasts.add_child(l); var t := l.create_tween(); t.tween_interval(2.2); t.tween_property(l, "modulate:a", 0.0, 0.5); t.tween_callback(l.queue_free)
func hurt_flash() -> void: _hurt.modulate.a = 0.85
func fade_out(t: float) -> void: move_child(_veil, -1); _veil.color = Color(0.75, 0.95, 1.0, 0.0); create_tween().tween_property(_veil, "color", Color(0.06, 0.05, 0.14, 1.0), t)
func fade_flash(c: Color, t: float) -> void: _veil.color = c; create_tween().tween_property(_veil, "color:a", 0.0, t)

# ------------------------------------------------------------------ 選技能
func show_offer(opts: Array) -> void:
	hide_offer(); var c := UI.column(14); c.set_anchors_and_offsets_preset(Control.PRESET_CENTER); c.grow_horizontal = Control.GROW_DIRECTION_BOTH; c.grow_vertical = Control.GROW_DIRECTION_BOTH; c.offset_top = -60; c.offset_bottom = -60; var h := UI.label("從記憶碎片中領悟一項能力", 26, UI.GOLD, UI.serif()); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(h); var r := UI.row(18); r.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(r)
	for i in opts.size():
		var id: String = opts[i]; var s: Dictionary = SkillDB.ALL[id]; var b := Button.new(); b.custom_minimum_size = Vector2(232, 292); var col := SkillDB.color(id); b.add_theme_stylebox_override("normal", UI.box(Color("1b1838").lerp(col, 0.07), 14, Color(col, 0.55), 2, 14)); b.add_theme_stylebox_override("hover", UI.box(Color("1b1838").lerp(col, 0.22), 14, col.lightened(0.3), 3, 14)); b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 14, UI.GOLD, 3, 14)); b.add_theme_stylebox_override("pressed", UI.box(Color("1b1838").lerp(col, 0.35), 14, UI.GOLD, 3, 14))
		var v := UI.column(8); UI.full(v); v.offset_left = 16; v.offset_right = -16; v.offset_top = 18; v.offset_bottom = -14; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; var ic := Icon.new(id, "", 112.0); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(ic); var n := UI.label(s.name, 25, col.lightened(0.5), UI.serif(), false); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(n); var k := UI.label("%s　冷卻 %d 秒　能量 %d" % [Damage.LABELS[s.type], int(s.cd), s.cost], 13, UI.DIM, null, false); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(k); var d := UI.label(s.desc, 17, UI.PAPER, null, false); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; d.custom_minimum_size.x = 196; v.add_child(d); b.add_child(v); b.pressed.connect(func(): Net.ask("pick", [id])); r.add_child(b); if i == 0 and world.input.get("pad"): b.grab_focus()
	_offer = c; add_child(c); c.modulate.a = 0.0; c.create_tween().tween_property(c, "modulate:a", 1.0, 0.3)
func hide_offer() -> void: if _offer: _offer.queue_free(); _offer = null

# ------------------------------------------------------------------ 視窗：選角、結算、失敗、暫停
func _window(kind: String, title_: String, w := 420.0) -> VBoxContainer:
	close(); _over_kind = kind; _over = ColorRect.new(); (_over as ColorRect).color = Color(0.03, 0.02, 0.08, 0.62); UI.full(_over); add_child(_over); var cc := CenterContainer.new(); UI.full(cc); _over.add_child(cc); var p := UI.panel(); p.custom_minimum_size.x = w; cc.add_child(p); var v := UI.column(12); p.add_child(v); var t := UI.label(title_, 30, UI.GOLD, UI.serif(), false); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); return v
func close() -> void: if _over: _over.queue_free(); _over = null; _over_kind = ""
func show_agents() -> void:
	var v := _window("agents", "選擇探員", 980); var r := UI.row(14); v.add_child(r)
	for id in AgentDB.ORDER:
		var a: Dictionary = AgentDB.ALL[id]; var b := Button.new(); b.custom_minimum_size = Vector2(226, 430); var col: Color = a.color; var on := Prefs.agent == id; b.add_theme_stylebox_override("normal", UI.box(Color("221f44").lerp(col, 0.20 if on else 0.05), 12, Color(col, 1.0 if on else 0.35), 3 if on else 1, 10)); b.add_theme_stylebox_override("hover", UI.box(Color("221f44").lerp(col, 0.22), 12, col.lightened(0.3), 3, 10)); b.add_theme_stylebox_override("pressed", UI.box(Color("221f44").lerp(col, 0.3), 12, UI.GOLD, 3, 10)); b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 12, UI.GOLD, 2, 10))
		var c := UI.column(6); UI.full(c); c.offset_left = 12; c.offset_right = -12; c.offset_top = 12; c.offset_bottom = -12; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(UI.picture("res://assets/portraits/%s.png" % id, Vector2(200, 170))); var n := UI.label(a.name, 26, col.lightened(0.45), UI.serif(), false); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(n); var j := UI.label("%s・%s" % [a.job, a.role.replace("・", "／")], 14, UI.DIM, null, false); j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(j); var k := UI.row(8); k.alignment = BoxContainer.ALIGNMENT_CENTER; for s in a.skills: k.add_child(Icon.new(s, "", 46.0))
		c.add_child(k); var d := UI.label(a.desc, 15, UI.PAPER, null, false); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 196; c.add_child(d); b.add_child(c); b.pressed.connect(func(): Net.set_agent(id); Sfx.play("learn", -8.0); close()); r.add_child(b); if on: b.grab_focus.call_deferred()
	var x := UI.button("關閉", close, 18, 160); x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(x)
func show_result(r: Dictionary) -> void:
	var v := _window("result", "結案報告", 720); var t := UI.label("%s　　用時 %d 分 %02d 秒" % [Cases.name_of(r.case), int(r.time) / 60, int(r.time) % 60], 18, UI.PAPER, null, false); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 10); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(g); for h in ["探員", "擊退", "傷害", "治療", "救援", Cases.ALL[r.case].stat[1], "誤傷"]: g.add_child(UI.label(h, 15, UI.GOLD, UI.bold(), false))
	for c in r.stats: var s: Dictionary = c.stats; g.add_child(UI.label(c.name, 19, AgentDB.ALL[c.agent].color.lightened(0.4), UI.bold(), false)); for k in ["kills", "damage", "heal", "revives", Cases.ALL[r.case].stat[0], "oops"]: g.add_child(UI.label(str(int(s.get(k, 0))), 19, UI.PAPER, null, false))
	var x := UI.button("回到事務所", close, 20, 220, true); x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(x); x.grab_focus.call_deferred()
func show_fail() -> void:
	var v := _window("fail", "同步中斷"); var t := UI.label("所有探員都失去了同步。" if Net.count() > 1 else "您的意識已經安全退出夢境。", 19, UI.PAPER, null, false); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	if Net.is_host():
		for x in [UI.button("從這一段重新開始", func(): Net.ask("retry"), 20, 300, true), UI.button("返回事務所", func(): Net.ask("abandon"), 20, 300)]: x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(x)
	else: var w := UI.label("等待房主決定 …", 17, UI.DIM, null, false); w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(w)
func hide_fail() -> void: if _over_kind == "fail": close()
func show_pause() -> void:
	var v := _window("pause", "暫停" if Net.mode == Net.Mode.SOLO else "選單"); _slider(v, "音樂", "music"); _slider(v, "音效", "sound")
	for p in [["全螢幕", "fullscreen"]] + ([["友軍誤傷", "friendly_fire"]] if Net.is_host() else []): var c := CheckButton.new(); c.text = p[0]; c.button_pressed = Prefs.get(p[1]); c.add_theme_font_override("font", UI.font()); c.add_theme_font_size_override("font_size", 18); c.toggled.connect(func(x): Prefs.set(p[1], x); Prefs.apply(); Prefs.save(); if p[1] == "friendly_fire": world.friendly_fire = x); v.add_child(c)
	v.add_child(UI.label("移動 WASD　跳躍 空白鍵　互動 F\n攻擊 左鍵　技能 右鍵、Q、E、R、C", 15, UI.DIM, null, false)); var L := [UI.button("繼續", close, 20, 300, true)]
	if Net.mode == Net.Mode.ONLINE and Online.service.room != 0: L.append(UI.button("邀請 %s 好友" % Online.service.label, show_invite, 20, 300))
	if Net.mode == Net.Mode.ENET and Net.is_host(): v.add_child(UI.label("你的 IP：%s　連接埠 %d" % [local_ip(), Net.PORT], 15, UI.GOLD, null, false))
	if world.local: L.append(UI.button("查看招式", show_skills, 20, 300))
	if Game.place == "mission": L.append(UI.button("卡住了，回到安全的位置", func(): close(); world.unstick(), 20, 300))
	if Game.place == "mission" and Net.is_host(): L.append(UI.button("放棄任務，返回事務所", func(): Net.ask("abandon"), 20, 300))
	L.append(UI.button("離開，回到標題", Game.to_menu, 20, 300)); for b in L: b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(b)
	L[0].grab_focus.call_deferred()
func _slider(v: VBoxContainer, name_: String, key: String) -> void: var r := UI.row(14); var l := UI.label(name_, 18, UI.PAPER, null, false); l.custom_minimum_size.x = 70; r.add_child(l); var s := HSlider.new(); s.custom_minimum_size = Vector2(260, 28); s.max_value = 1.0; s.step = 0.05; s.value = Prefs.get(key); s.value_changed.connect(func(x): Prefs.set(key, x); Prefs.apply(); Prefs.save()); r.add_child(s); v.add_child(r)
static func local_ip() -> String:
	for a in IP.get_local_addresses(): if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."): return a
	return "127.0.0.1"
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if _over and _over_kind != "fail": close()
		elif _over == null: show_pause()
		get_viewport().set_input_as_handled()

## 邀請好友：列出在線上的好友，不需要平台的覆蓋介面
func show_invite() -> void:
	var S := Online.service; var v := _window("invite", "邀請好友", 520); var F := S.friends(); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(480, 320); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var c := UI.column(8); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(c)
	if F.is_empty(): c.add_child(UI.label("目前沒有在線上的好友。", 18, UI.DIM, null, false))
	for f in F:
		var r := UI.row(12); c.add_child(r); var n := UI.label(f.name, 19, UI.PAPER, UI.bold(), false); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.clip_text = true; r.add_child(n); if f.playing: r.add_child(UI.label("遊戲中", 14, UI.GOLD, null, false))
		var b := UI.button("邀請", func(): pass, 16, 92); b.pressed.connect(func(): b.text = "已送出" if S.invite(f.id) else "失敗"; b.disabled = true); r.add_child(b); if f.room != 0 and f.room == S.room: b.text = "已在房內"; b.disabled = true
	var x := UI.row(10); x.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(x); if S.has_overlay(): x.add_child(UI.button("開啟 %s 視窗" % S.label, S.open_overlay, 17, 190))
	x.add_child(UI.button("完成", close, 17, 130, true))

## 任務板：房主選案件，其他人可以看
func show_cases() -> void:
	var v := _window("cases", "任務板", 640)
	for code in Cases.ORDER:
		var c: Dictionary = Cases.ALL[code]; var on: bool = Net.case_id == code; var b := Button.new(); b.custom_minimum_size = Vector2(590, 96); b.disabled = not Net.is_host(); for k in ["normal", "disabled"]: b.add_theme_stylebox_override(k, UI.box(Color("2d2952") if on else Color("221f44"), 12, UI.GOLD if on else Color(1, 1, 1, 0.16), 3 if on else 1, 10))
		b.add_theme_stylebox_override("hover", UI.box(Color("3a3568"), 12, UI.GOLD, 3, 10)); b.add_theme_stylebox_override("pressed", UI.box(Color("3a3568"), 12, UI.GOLD, 3, 10)); b.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 12, UI.GOLD, 2, 10)); var r := UI.column(2); UI.full(r); r.offset_left = 20; r.offset_right = -20; r.offset_top = 12; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(r)
		r.add_child(UI.label(Cases.name_of(code) + ("　　已結案" if code in Prefs.cleared else ""), 22, UI.PAPER, UI.serif(), false)); r.add_child(UI.label("%s　%s" % [c.crime, c.blurb], 15, UI.DIM, null, false)); b.pressed.connect(func(): Net.set_case(code); Sfx.play("learn", -8.0); close()); v.add_child(b); if on and Net.is_host(): b.grab_focus.call_deferred()
	if not Net.is_host(): var t := UI.label("由房主決定要出發的案件。", 15, UI.DIM, null, false); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var x := UI.button("關閉", close, 18, 160); x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(x)

## 目前探員的招式與說明
func show_skills() -> void:
	var a: Avatar = world.local; if a == null: return
	var v := _window("skills", "%s的招式" % a.info.name, 860); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 14); v.add_child(g); var pad: bool = world.input.get("pad") == true; var keys := ["RT", "LT", "LB", "RB", "X", "Y"] if pad else ["左鍵", "右鍵", "Q", "E", "R", "C"]
	for i in a.skills.size(): var s: Dictionary = SkillDB.ALL[a.skills[i]]; _skill_row(g, a.skills[i], keys[i], s.name, SkillDB.color(a.skills[i]), ("%s　普通攻擊" % Damage.LABELS[s.type]) if s.cost == 0 else ("%s　冷卻 %s 秒　能量 %d" % [Damage.LABELS[s.type], String.num(s.cd, 1).trim_suffix(".0"), s.cost]), s.desc)
	_skill_row(g, "jump", "A" if pad else "空白", "跳躍", Color("8fe6c8"), "冷卻 %s 秒" % String.num(Avatar.JUMP_CD, 1), "向前跳一小段。騰空時可以躲過貼地的攻擊。")
	var x := UI.button("關閉", close, 18, 160, true); x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(x); x.grab_focus.call_deferred()
func _skill_row(g: Control, id: String, key: String, name_: String, col: Color, info: String, desc: String) -> void:
	var r := UI.row(16); r.custom_minimum_size.x = 390; var ic := Icon.new(id, key, 72.0); ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; r.add_child(ic); var c := UI.column(1); r.add_child(c); g.add_child(r)
	c.add_child(UI.label(name_, 21, col.lightened(0.45), UI.serif(), false)); c.add_child(UI.label(info, 13, UI.DIM, null, false)); var d := UI.label(desc, 15, UI.PAPER, null, false); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 298; c.add_child(d)

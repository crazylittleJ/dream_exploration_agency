extends "res://scripts/world/world.gd"
## 夢境探索事務所：選探員、聽簡報、躺上同步艙出發。
var room: StageKit
var kiyone: Node3D
var cat: HubCat
var _cat_spot := {}                ## 摸貓的位置跟著貓走
var spots: Array = []              ## { pos, r, text, call }
var _k_anim: AnimationPlayer
var _k_mesh: MeshInstance3D
var _mood := "normal"
var _count := -1.0
var _blink := 2.0
var _lamp_t := 0.0

func build() -> void:
	peaceful = true; spawn = Vector3(0.5, 0, 3.2); StageKit.sky(self, Color("c79fa0"), 0.50, Color("ffdcb0"), 0.42, Color("120f22"), 0.0, Vector3(-58, 24, 0)); room = StageKit.new(); add_child(room)
	var wood := StageKit.ground_mat(4, "b9805a", "96623f"); room.floor_rect(-9, 9, -5.5, 13, 0, wood, 8.0)
	var rug := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 2.05; cy.bottom_radius = 2.05; cy.height = 0.03; cy.radial_segments = 48; rug.mesh = cy; rug.material_override = StageKit.ground_mat(5, "a13d49", "8a3244", Vector2(0.5, 1.6)); rug.position = Vector3(0.5, 0.015, 1.6); room.add_child(rug)
	# 牆
	var wall := StandardMaterial3D.new(); wall.albedo_color = Color("7a4f4a"); wall.roughness = 1.0; var trim := StandardMaterial3D.new(); trim.albedo_color = Color("4a2f33"); trim.roughness = 1.0
	for w in [[Vector3(0, 2.0, -5.7), Vector3(16.4, 4.0, 0.4)], [Vector3(-8.2, 2.0, 0.2), Vector3(0.4, 4.0, 12)], [Vector3(8.2, 2.0, 0.2), Vector3(0.4, 4.0, 12)]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = w[1]; m.mesh = b; m.material_override = wall; m.position = w[0]; room.add_child(m); var t := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = w[1] * Vector3(1, 0, 1) + Vector3(0.12, 0.95, 0.12); t.mesh = tb; t.material_override = trim; t.position = w[0] * Vector3(1, 0, 1) + Vector3(0, 0.475, 0); room.add_child(t); room.block(w[0], w[1])
	room.block(Vector3(0, 1, 6.2), Vector3(17, 3, 0.4)); for x in [-3.4, 1.6]: var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(3.6, 1.9); q.mesh = qm; var sm := ShaderMaterial.new(); sm.shader = preload("res://shaders/window.gdshader"); q.material_override = sm; q.position = Vector3(x, 2.25, -5.48); room.add_child(q); for k in 3: _bar(Vector3(x - 1.8 + k * 1.8, 2.25, -5.44), Vector3(0.10, 2.05, 0.10), trim)
	for x in [-3.4, 1.6]: for y in [1.25, 3.25]: _bar(Vector3(x, y, -5.42), Vector3(3.8, 0.13, 0.18), trim)
	# 家具
	room.put("Agency/desk", Vector3(-3.4, 0, -2.9), 0, Vector3(2.4, 1.0, 1.0), 2); room.put("Agency/crt", Vector3(-3.0, 0.78, -2.95), -28); room.put("Agency/floorlamp", Vector3(-5.2, 0, -3.5), 0, Vector3(0.4, 1.4, 0.4), 2)
	room.block(Vector3(-7.6, 0.5, 0.5), Vector3(1.2, 1.0, 1.2), 2)      # 地球儀與牆之間的窄縫
	for z in [-3.4, -1.4]: room.put("Agency/shelf", Vector3(-7.72, 0, z), 90, Vector3(1.8, 2.3, 0.6))
	room.put("Agency/globe", Vector3(-6.9, 0, 0.4), 0, Vector3(0.5, 0.7, 0.5), 2, 1.5); room.put("Agency/plant", Vector3(-7.2, 0, 4.6), 0, Vector3(0.6, 1.2, 0.6), 2, 1.3); room.put("Agency/plant", Vector3(4.2, 0, -4.9), 0, Vector3(0.6, 1.2, 0.6), 2, 1.3); room.put("Agency/sofa", Vector3(-5.6, 0, 3.2), 90, Vector3(2.2, 0.9, 1.0), 2); room.put("Agency/board", Vector3(-0.9, 0.35, -5.40), 0); room.put("Agency/wardrobe", Vector3(7.5, 0, -4.2), -90, Vector3(1.3, 2.1, 0.7)); room.put("Agency/cushion", Vector3(-1.9, 0, -3.0), 15)
	for i in 4: var px := 6.3; var pz := -2.1 + i * 2.15; room.put("Agency/pod", Vector3(px, 0, pz), -90, Vector3(1.0, 0.9, 1.5), 2); spots.append({"pos": Vector3(px - 1.1, 0, pz), "r": 1.5, "text": "pod", "call": func(): Net.set_ready(not Net.me().get("ready", false)); Sfx.play("ui", -6.0)})
	for p in [[Vector3(-3.6, 2.3, -2.0), 1.3, 6.5], [Vector3(0.5, 3.0, 1.6), 1.1, 7.5], [Vector3(-5.6, 2.2, 3.2), 0.8, 5.5]]: room.glow(p[0], Color("ffb467"), p[1], p[2])
	for i in 4: room.glow(Vector3(6.0, 1.4, -2.1 + i * 2.15), Color("7fe8e0"), 0.35, 2.6)
	for p in [Vector3(0.5, 3.1, 1.6), Vector3(-1.2, 3.0, 0.8), Vector3(2.1, 3.05, 0.9)]: room.put("Agency/lantern", p, 0, Vector3.ZERO, 1, 1.5); _bar(p + Vector3(0, 1.1, 0), Vector3(0.03, 1.8, 0.03), trim)
	# 小潔與黑貓
	var r := Toon.spawn("Kiyone"); kiyone = r.root; add_child(kiyone); kiyone.position = Vector3(-2.35, 0, -1.95); kiyone.rotation_degrees.y = 25; _k_anim = kiyone.find_child("AnimationPlayer", true, false); for n in ["Idle", "Clue"]: _k_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_k_anim.play("Idle"); _k_mesh = kiyone.find_children("*", "MeshInstance3D", true, false)[0]; room.block(kiyone.position + Vector3(0, 0.8, 0), Vector3(0.6, 1.6, 0.6), 2)
	_bar(Vector3(1.6, 1.27, -5.33), Vector3(3.8, 0.10, 0.34), trim); cat = HubCat.new(); cat.world = self; add_child(cat)      # 加寬的窗台，讓黑貓坐
	if "002" in Prefs.cleared: room.put("Train/ledger", Vector3(-3.78, 0.79, -2.55), 20); cat.facing = 1.08; cat.stare = Game.last_result.get("case", "") == "002"      # 案件 002 的乘客名冊，剛結案時黑貓會一直盯著它
	spots.append({"pos": kiyone.position, "r": 1.9, "text": "和小潔說話", "call": talk}); spots.append({"pos": Vector3(7.0, 0, -4.2), "r": 1.9, "text": "更換探員", "call": func(): hud.show_agents()}); spots.append({"pos": Vector3(-0.9, 0, -4.9), "r": 1.5, "text": "查看任務板", "call": func(): hud.show_cases()})
	if "002" in Prefs.cleared: room.put("Train/ledger", Vector3(-3.78, 0.79, -2.55), 20); cat.rotation_degrees.y = 62      # 案件 002 的乘客名冊，黑貓一直盯著它
	_cat_spot = {"pos": cat.position, "r": 1.35, "text": "摸摸黑貓", "call": func(): Net.ask("pet", [])}; spots.append(_cat_spot)
	rig.zoom = 0.94; rig.base_pitch = 42.0; rig.bounds = Rect2(-2.6, -2.2, 5.0, 2.4); Sfx.music("agency"); _greet.call_deferred()
func _bar(p: Vector3, s: Vector3, m: Material) -> void: var b := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = s; b.mesh = x; b.material_override = m; b.position = p; room.add_child(b)

func _greet() -> void:
	var r := Game.last_result
	if Net.mode == Net.Mode.ONLINE and Net.is_host() and Net.count() < 4: hud.toast("按 Esc 可以邀請好友")
	if r.is_empty(): hud.say([["smile", "同步成功。歡迎來到事務所。" if data.get("late", false) else "早安，探員。新的委託到了，請過來這邊。"]]); return
	hud.say((Cases.lines(r.case).RETURN_WIN + (Cases.NEXT if Net.case_id != r.case else [])) if r.win else Cases.RETURN_FAIL)
	if r.win: hud.show_result(r)
func talk() -> void: hud.say(Cases.lines(Net.case_id).BRIEF)
func set_mood(m: String) -> void: _mood = m
func goal_text() -> String:
	var n := Net.roster.values().filter(func(c): return c.ready).size()
	return "%s\n和小潔說話，或躺上同步艙出發" % Cases.name_of(Net.case_id) if n == 0 else "同步艙　%d／%d 人就緒" % [n, Net.count()]
func prompt() -> String:
	var s := _near(); if s.is_empty(): return ""
	return s.text if s.text != "pod" else ("離開同步艙" if Net.me().get("ready", false) else "躺上同步艙（準備出發）")
func _near() -> Dictionary:
	if local == null: return {}
	var best := {}; var bd := 1e9
	for s in spots: var d := Combat.flat3(local.global_position - s.pos); if d < s.r and d < bd: bd = d; best = s
	return best
func use_pressed() -> void: var s := _near(); if not s.is_empty(): s.call.call()
func markers() -> Array: return [[kiyone.position + Vector3(0, 2.0, 0), "！", Color("ffd48a")]] if hud.said_count < 2 and Game.last_result.is_empty() else []
func peer_ready(id: int) -> void:
	if id == 1: cat.think(); return
	Net.tell("toast", ["%s 進入了事務所" % Net.roster[id].name]); Net.tell_peer(id, "cat", [cat.now()])
func net_cat(step: Array) -> void: cat.play(step)
func req_pet(id: int) -> void: cat.pet(id)
func _process(dt: float) -> void:
	super(dt); hud.set_goal(goal_text(), false); if local: var d := local.global_position - kiyone.position; if d.length() < 5.0: kiyone.rotation.y = lerp_angle(kiyone.rotation.y, clampf(atan2(d.x, d.z), -1.4, 1.6), 1.0 - exp(-4.0 * dt))
	_cat_spot.pos = cat.position; _cat_spot.text = "輕輕摸摸黑貓" if cat.act == "sleep" else "摸摸黑貓"
	_blink -= dt; if _blink < -0.12: _blink = randf_range(1.8, 4.5)
	UI.face(_k_mesh, hud.mood if hud.talking() else "smile", clampf(1.0 - absf(_blink) * 12.0, 0.0, 1.0))
	if Net.is_host():
		var all_: bool = Net.count() > 0 and Net.roster.values().all(func(c): return c.ready and c.loaded); _count = (2.4 if _count < 0.0 else _count - dt) if all_ else -1.0
		if all_ and _count <= 0.0: _count = -1.0; Net.tell("leave", [])
func net_leave() -> void:
	frozen = true; Sfx.play("link", 0.0); hud.fade_out(1.0); await get_tree().create_timer(1.1).timeout
	if Net.is_host() and is_inside_tree(): Game.go("mission", {"ff": Prefs.friendly_fire, "case": Net.case_id})

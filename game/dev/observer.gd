extends Node
## 測試用：定時印出狀態、截圖，任務成功回到事務所就結束。
##   --watch=秒數（遊戲時間）  --speed=倍率  --shots=資料夾  --every=幾秒一張  --at=3,10,25（指定截圖時間）  --until=agency|stage2|win
var limit := 60.0
var dir := ""
var every := 0.0
var until := "win"
var at: Array = []
var _t := 0.0
var _log := 0.0
var _shot := 0.0
var _n := 0
var _stage := -9
var quiet := false
var todo := ""                      ## --do=pockets|cases|offer|agents|pause|result|fail|join|host：第 2 秒打開某個畫面
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 100
	if dir != "": RenderingServer.render_loop_enabled = false      # 沒有顯示卡時省時間：只在截圖前幾格繪製。需要 --fixed-fps；若改用 GPU 粒子要拿掉
func _process(dt: float) -> void:
	_t += dt; _log -= dt; var w: Node = Net.world
	if todo != "" and _t > 2.0: _do(todo); todo = ""
	if _log <= 0.0: _log = 10.0; if not quiet: print(line())
	if w and w.get("stage") != null and w.stage != _stage: _stage = w.stage; print("== ", line())
	if dir != "" and ((every > 0.0 and _t >= _shot) or (not at.is_empty() and _t >= at[0])):
		_shot = _t + every; if not at.is_empty(): at.pop_front()
		_snap()
	if until == "win" and Game.place == "agency" and Game.last_result.has("win"): _finish(0 if Game.last_result.win else 4, "RESULT win=%s" % Game.last_result.win)
	elif until == "agency" and Game.place == "agency" and _t > 3.0: _finish(0, "IN AGENCY players=%d" % Net.count())
	elif _t > limit: _finish(0 if until == "time" else 2, "TIMEOUT")
func _do(what: String) -> void:
	var h: Node = Net.world.hud if Net.world else null
	if what.begins_with("cat:"): Net.world.cat._plan = Net.world.cat.idea(what.trim_prefix("cat:")); Net.world.cat.busy_t = 0.0; w_cat(); return      # --do=cat:sill 指定黑貓去做某件事
	match what:
		"human": _human()
		"jump": var j: Avatar = Net.world.local; var p0 := j.global_position; j.facing = PI / 2; Net.world.input.set_process(false); j.try_jump(); get_tree().create_timer(0.6).timeout.connect(func(): print("JUMP %.2f m" % j.global_position.distance_to(p0)))
		"cat": w_cat()
		"pet":      # 把黑貓放到身邊，連摸六次
			var c: HubCat = Net.world.cat; c._plan = []; c.play(["sit", Net.world.local.global_position + Vector3(0.9, 0, 0.2), 0.0, [60.0]]); w_cat(); await get_tree().create_timer(1.0).timeout
			for i in 6: Net.world.use_pressed(); await get_tree().create_timer(2.9).timeout
		"hop":      # 案件 002 貨車：同一根橫樑，一次跳過去、一次站著不動
			var a: Avatar = Net.world.local; Net.world._beam_t = 999.0
			for jump in [true, false]:
				a.global_position = Vector3(4.0, 0.1, -74); var hp := a.hp; Net.world.net_beam(-4.0, 3.3); var b: Node3D = Net.world.beam
				while is_instance_valid(b) and b.position.z < a.global_position.z - 2.3: await get_tree().physics_frame
				if jump: a.try_jump()
				await get_tree().create_timer(0.6).timeout; print("HOP jump=%s 損失 %d" % [jump, hp - a.hp])
		"unstick": Net.world.local.global_position = Vector3(40, 9, 9); Net.world.unstick(); print("UNSTICK at ", Net.world.local.global_position)
		"pockets": load("res://dev/pockets.gd").scan(Net.world)
		"wipe": for a in Net.world.agents(): a.hurt(99999.0, Damage.HOLY, 0)
		"wipe2": Net.world._saves[1] = -1.0; Net.world.local.hurt(99999.0, Damage.HOLY, 0)
		"quit": print("QUIT"); get_tree().quit()
		"offer": h.show_offer(["chain", "ray", "meteor"])
		"agents": h.show_agents()
		"pause": h.show_pause()
		"fail": h.show_fail()
		"join": Game.screen._join()
		"host": Game.screen._host()
		"invite": h.show_invite()
		"card": Online.service.invited.emit("小明", 1)
		"cases": h.show_cases()
		"skills": h.show_skills()
		"result": h.show_result({"case": Net.case_id, "time": 754.0, "stats": AgentDB.ORDER.map(func(a): return {"name": AgentDB.ALL[a].name, "agent": a, "stats": {"kills": randi() % 60, "damage": randi() % 9000, "heal": randi() % 900, "revives": randi() % 4, "lamps": randi() % 9, "tickets": randi() % 9, "oops": randi() % 300}})})
## 用真正的鍵盤滑鼠事件操作，確認玩家輸入路徑正常
func _key(k: int, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func _mouse(b: int, down: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = Vector2(640, 200); e.global_position = e.position; Input.parse_input_event(e)
## 看黑貓做過哪些事：--do=cat 每次換動作就印出來
func w_cat() -> void:
	var c: HubCat = Net.world.cat; var t0 := _t; var was := ""
	while is_inside_tree() and is_instance_valid(c):
		if c.act != was: was = c.act; if was != "wait": print("CAT %.1f %s %s path=%d" % [_t - t0, was, c.position.snapped(Vector3.ONE * 0.1), c._path.size()])
		await get_tree().process_frame
func _human() -> void:
	var a: Avatar = Net.world.local; var w: Node = Net.world; var p := a.global_position; _key(KEY_W, true); await get_tree().create_timer(0.5).timeout; var z := a.global_position.z - p.z; _key(KEY_W, false); _key(KEY_D, true); var x0 := a.global_position.x; await get_tree().create_timer(0.5).timeout; _key(KEY_D, false); print("HUMAN move north=%.2f east=%.2f" % [z, a.global_position.x - x0])
	p = a.global_position; _key(KEY_SPACE, true); await get_tree().create_timer(0.4).timeout; _key(KEY_SPACE, false); print("HUMAN jump=%.2f cd=%.1f" % [a.global_position.distance_to(p), a.jump_cd]); a.energy = 100.0; _mouse(MOUSE_BUTTON_LEFT, true); await get_tree().create_timer(0.3).timeout; _mouse(MOUSE_BUTTON_LEFT, false); _mouse(MOUSE_BUTTON_RIGHT, true); await get_tree().create_timer(0.1).timeout; _mouse(MOUSE_BUTTON_RIGHT, false); _key(KEY_Q, true); await get_tree().create_timer(0.3).timeout; _key(KEY_Q, false); print("HUMAN cds=%s energy=%.0f" % [a.cds, a.energy])
	a.global_position = w.lamps[0].global_position + Vector3(0, 0.1, 1.4); await get_tree().create_timer(0.2).timeout; print("HUMAN prompt=", w.prompt()); _key(KEY_F, true); await get_tree().create_timer(2.0).timeout; _key(KEY_F, false); print("HUMAN lamp lit=", w.lamps[0].lit); _key(KEY_ESCAPE, true); await get_tree().create_timer(0.1).timeout; _key(KEY_ESCAPE, false); print("HUMAN pause open=", w.menu_open())
func _snap() -> void:
	_n += 1; var i := _n; RenderingServer.render_loop_enabled = true; for k in 5: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [dir, i])
func _finish(code: int, s: String) -> void: print(s, "  ", line()); set_process(false); await get_tree().create_timer(0.4, true, false, true).timeout; get_tree().quit(code)
func line() -> String:
	var w: Node = Net.world; var s := "[%s] t=%.0f %s" % [Prefs.player_name, _t, Game.place]
	if w == null or w.get("stage") == null: return s + " roster=%d case=%s" % [Net.count(), Net.case_id]
	for e in w.enemies(): if e.is_boss(): s += " boss=%d/%d st=%d ph=%d at=%s" % [e.hp, e.max_hp, e.state, e.phase, e.global_position.round()]
	if w.local: s += " me=%s" % w.local.global_position.snapped(Vector3.ONE * 0.1)
	return s + " stage=%d %s enemies=%d lamps=%d meter=%.2f hp=%s downs=%s skills=%s bytes=%d retries=%d" % [w.stage, w.phase, w.enemies().size(), w.gadgets.filter(func(g): return not g.usable()).size(), w.meter(), w.agents().map(func(a): return int(a.hp)), w.agents().filter(func(a): return not a.alive()).size(), w.local.skills.slice(3) if w.local else [], Net.bytes_out, w.assist]

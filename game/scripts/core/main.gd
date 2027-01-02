extends Node
## 進入點。命令列參數（放在 -- 後面）：
##   --solo / --host / --join=IP [--port=N]   直接開局，略過選單      --agent=ranger  --name=小明
##   --bot=1 由程式操作、--watch=秒數 自動觀察（測試用，見 dev/observer.gd）
##                       --mission  直接進任務    --case=002  --stage=N  從第 N 段開始
func _ready() -> void:
	get_tree().auto_accept_quit = true; var a := {}
	for s in OS.get_cmdline_user_args(): a[s.trim_prefix("--").get_slice("=", 0)] = s.get_slice("=", 1) if "=" in s else "1"
	if a.has("agent"): Prefs.agent = a.agent
	if a.has("name"): Prefs.player_name = a.name
	if a.has("bot") or a.has("test"): Prefs.persist = false
	Game.bot = a.get("bot", ""); var port := int(a.get("port", Net.PORT))
	if a.has("watch"):
		var o: Node = load("res://dev/observer.gd").new(); o.limit = float(a.watch); o.dir = a.get("shots", ""); o.every = float(a.get("every", "0")); o.until = a.get("until", "win"); o.todo = a.get("do", ""); o.at = Array(a.get("at", "").split(",", false)).map(func(x): return float(x)); get_tree().root.add_child.call_deferred(o); Engine.time_scale = float(a.get("speed", "1")); Engine.max_physics_steps_per_frame = 32; seed(int(a.get("seed", "1")))
	if a.has("fake-steam"): var fs: SteamService = load("res://dev/fake_steam_service.gd").new(); fs.steam.setup(a["fake-steam"], int(a.get("steam-id", "1001")), Prefs.player_name); Online.use(fs)
	if a.has("online"): var fl: Node = load("res://dev/online_flow.gd").new(); fl.how = a.online; fl.friend = int(a.get("invite", "0")); add_child.call_deferred(fl); return
	if a.has("case"): Net.case_id = a.case
	if a.has("solo"): Net.start_solo()
	elif a.has("host"):
		if not Net.host_enet(port): get_tree().quit(3); return
	elif a.has("join"): Net.join_enet(a.join, port); return
	else: Game.to_menu() if a.has("menu") else Game.to_opening(); return
	if a.has("wait"):      # 測試用：等到 N 個人都進來才出發，敵人血量才會照人數計算
		Game.hosted(); while Net.count() < int(a.wait) or not Net.roster.values().all(func(c): return c.loaded): await get_tree().create_timer(0.2).timeout
	if a.has("mission"): Game.go("mission", {"stage": int(a.get("stage", "0")), "case": a.get("case", "001")})
	else: Game.hosted()

extends Node
## 單元測試。 godot --headless --path game dev/tests.tscn
var passed := 0
var failed := 0
func ok(c: bool, what: String) -> void:
	if c: passed += 1
	else: failed += 1; print("  ✗ ", what)
func near(a: float, b: float, what: String) -> void: ok(absf(a - b) < 1e-5, "%s：得到 %s，應為 %s" % [what, a, b])

func _ready() -> void:
	Prefs.persist = false; Game.place = "menu"; _damage(); _data(); _steam(); await _rooms(); print("TESTS passed=%d failed=%d" % [passed, failed]); get_tree().quit(1 if failed else 0)

func _damage() -> void:        # docs/COMBAT_SPEC.md 的測試向量
	for v in [[100, 0.0, 0, 100.0], [100, 0.2, 0, 80.0], [100, 0.0, 5, 76.9230769231], [100, 0.2, 5, 61.5384615385], [100, 0.2, 50, 20.0], [100, 1.0, 5, 0.0], [0, 0.2, 5, 0.0]]:
		for t in Damage.TYPES: var armor := {"physical": v[2], "mage": 999} if Damage.is_physical(t) else {"physical": 999, "mage": v[2]}; near(Damage.compute(v[0], t, {"armor": armor, "resist": {t: v[1]}}), v[3], "公式 %s %s" % [t, v])
	near(Damage.compute(50, Damage.FROST, {}), 50.0, "沒有資料時不減傷"); near(Damage.compute(100, Damage.FLAME, {"resist": {Damage.FROST: 0.9}}), 100.0, "只看自己屬性的抗性")
	for b in [[-1.0, Damage.FLAME, {}], [INF, Damage.FLAME, {}], [10.0, "MAGE_POISON", {}], [10.0, Damage.HOLY, {"resist": {Damage.HOLY: 1.5}}], [10.0, Damage.HOLY, {"armor": {"mage": -1}}]]: ok(is_nan(Damage.compute(b[0], b[1], b[2])), "應拒絕無效輸入 %s" % [b])

func _data() -> void:          # 資料表互相對得上
	for a in AgentDB.ALL: ok(AgentDB.ALL[a].skills.size() == 3, a + " 需要三個起始技能"); for s in AgentDB.ALL[a].skills: ok(SkillDB.ALL.has(s), "%s 的技能 %s 不存在" % [a, s])
	for a in AgentDB.ALL: ok(ResourceLoader.exists("res://assets/models/%s.glb" % AgentDB.ALL[a].model) and ResourceLoader.exists("res://assets/portraits/%s.png" % a), a + " 缺少模型或頭像")
	for s in SkillDB.ALL: var d: Dictionary = SkillDB.ALL[s]; ok(d.type in Damage.TYPES and d.has("shape") and d.has("wind"), "技能 %s 欄位不完整" % s); if d.has("cd"): ok(d.has("glyph") and d.has("desc") and d.cost <= 100, "技能 %s 缺少說明" % s)
	ok(SkillDB.learnable().size() >= 6, "可領悟的技能太少")
	for e in EnemyDB.ALL: ok(ResourceLoader.exists("res://assets/models/%s.glb" % EnemyDB.ALL[e].model), e + " 缺少模型"); for r in EnemyDB.ALL[e].stats.resist: ok(r in Damage.TYPES, "%s 的抗性 %s 不存在" % [e, r])
	var says: Array = Case001.BRIEF + Case001.RETURN_WIN + Case001.RETURN_FAIL + Case001.DOWNED + Case001.SOLO_SAVE
	for st in Case001.STAGES: says += st.enter + st.done + st.get("lit", []) + st.get("photo", []) + st.get("phase2", []) + st.get("phase3", []); for w in st.get("waves", []): for k in w.who: ok(EnemyDB.ALL.has(k), "波次裡的敵人 %s 不存在" % k)
	for l in says: ok(ResourceLoader.exists("res://assets/portraits/kiyone_%s.png" % l[0]), "沒有表情 %s" % l[0])

func _steam() -> void:
	var real := Online.service; ok(real is SteamService, "電腦版使用 Steam"); ok(real.ready_ok or real.reason != "", "不能用時要說明原因"); var dir := OS.get_cache_dir().path_join("dea_fake_steam_%d" % randi()); var S: SteamService = load("res://dev/fake_steam_service.gd").new(); var k: Object = S.steam; k.setup(dir, 1001, "甲")
	var other: Object = load("res://dev/fake_steam.gd").new(); other.setup(dir, 1002, "乙"); var reasons: Array = []; var got: Array = []; var cb := func(r): reasons.append(r)
	Net.failed.connect(cb); k.running = false; Online.use(S); ok(not S.ready_ok and S.can_retry(), "Steam 沒開時可以重試"); S.host(); ok(reasons.size() == 1, "沒開 Steam 時開房要回報")
	k.running = true; S.start(); ok(S.ready_ok and "init 480" in k.calls and "relay" in k.calls, "重試後初始化並連上中繼"); S.invited.connect(func(w, r): got.append([w, r])); ok(S.friends().size() == 1 and S.friends()[0].name == "乙", "列出好友")
	# 好友開了房
	other.createLobby(1, 4); other.run_callbacks(); var L: int = 109775240000000000 + 1002; S.refresh_rooms(); S._process(0.0); ok(S.rooms.is_empty(), "不顯示其他遊戲的房間"); for d in [["game", S.TAG], ["version", Net.VERSION], ["host", "1002"], ["name", "乙"]]: other.setLobbyData(L, d[0], d[1])
	S.refresh_rooms(); S._process(0.0); ok(S.rooms.has(L) and S.rooms[L].members == 1 and S.rooms[L].host == "乙", "看得到好友的房間"); other.inviteUserToLobby(L, 1001); for i in 14: S._process(0.0)
	ok(got == [["乙", L]], "收到邀請 %s" % [got]); S.join(L); S._process(0.0); ok(S.last == "client 1002" and Net.mode == Net.Mode.ONLINE and S.room == L, "加入後連到房主"); Net.leave(); ok(S.room == 0 and "leave %d" % L in k.calls, "離開時退出房間")
	# 各種失敗
	reasons.clear(); other.setLobbyData(L, "version", "0.0.1"); S.join(L); S._process(0.0); ok(reasons.size() == 1 and "版本不同" in reasons[0], "版本不同要擋下 %s" % [reasons]); other.setLobbyData(L, "version", Net.VERSION); other.setLobbyData(L, "host", "9999"); S.join(L); S._process(0.0); ok(reasons.size() == 2 and "離開" in reasons[1], "房主不在要擋下")
	S.join(123); S._process(0.0); ok(reasons.size() == 3 and "不存在" in reasons[2], "房間不存在要回報"); other.setLobbyData(L, "host", "1002"); for i in 3: k._write(k._lp(L), {"owner": "1002", "max": 4, "members": ["1", "2", "3", "4"], "data": k._read(k._lp(L)).data})
	S.join(L); S._process(0.0); ok(reasons.size() == 4 and "滿" in reasons[3], "滿房要回報"); S.join(L); S.leave(); S._process(0.0); ok(Net.mode == Net.Mode.NONE and reasons.size() == 4, "取消後不再加入"); S._want = "host"; S._wait = 0.01; S._process(0.1); ok(reasons.size() == 5 and "沒有回應" in reasons[4], "Steam 沒回應要逾時")
	Net.failed.disconnect(cb); Net.leave(); Online.use(OnlineService.new()); ok(not Online.service.ready_ok, "沒有線上服務的平台"); Online.use(SteamService.new())
	# 快照序號
	Net._seen.clear(); ok(Net._fresh(5, 10) and Net._fresh(5, 11) and not Net._fresh(5, 11) and not Net._fresh(5, 9) and Net._fresh(5, 300), "丟掉過期的快照"); Net._seen[5] = 65535; ok(Net._fresh(5, 0) and not Net._fresh(5, 65535), "序號可以繞回"); Net._seen.clear()

func _rooms() -> void:         # 真的開四條連線進來：第四位客人要被拒絕，版本不同也要被拒絕
	ok(Net.host_enet(24999), "開房"); var got := {"reject": 0}; var T: Array = []
	for i in 4:
		var api := SceneMultiplayer.new(); var root := Node.new(); root.name = "C%d" % i; get_tree().root.add_child.call_deferred(root); await get_tree().process_frame; get_tree().set_multiplayer(api, root.get_path()); var p := ENetMultiplayerPeer.new(); p.create_client("127.0.0.1", 24999); api.multiplayer_peer = p; T.append([api, root])
	await get_tree().create_timer(0.8).timeout; ok(multiplayer.get_peers().size() == 3, "伺服器只接受三位客人，實際 %d" % multiplayer.get_peers().size())
	Net.roster = {1: Net._card()}; ok(Net.count() == 1, "未打招呼的人不在名單"); for t in T: t[0].multiplayer_peer.close(); t[1].queue_free()
	Net.leave(); ok(Net.mode == Net.Mode.NONE and Net.roster.is_empty(), "離開後清空狀態")

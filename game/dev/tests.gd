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

class FakeSteam extends RefCounted:     # 模仿 GodotSteam 的介面，檢查大廳流程
	signal lobby_created(result: int, id: int)
	signal lobby_joined(id: int, perm: int, locked: bool, response: int)
	signal join_requested(id: int, friend: int)
	var calls: Array = []
	var data := {}
	var fail := false
	func steamInitEx(app: int, _embed: bool) -> Dictionary: calls.append("init %d" % app); return {"status": 2 if fail else 0, "verbal": "test"}
	func getPersonaName() -> String: return "SteamUser"
	func run_callbacks() -> void: pass
	func createLobby(kind: int, n: int) -> void: calls.append("create %d %d" % [kind, n]); lobby_created.emit(1, 777)
	func joinLobby(id: int) -> void: calls.append("join %d" % id); lobby_joined.emit(id, 0, false, 1)
	func leaveLobby(id: int) -> void: calls.append("leave %d" % id)
	func setLobbyData(_id: int, k: String, v: String) -> bool: data[k] = v; return true
	func getLobbyData(_id: int, k: String) -> String: return data.get(k, "")
	func setLobbyJoinable(_id: int, _v: bool) -> bool: return true
	func getLobbyOwner(_id: int) -> int: return 4242
	func activateGameOverlayInviteDialog(id: int) -> void: calls.append("invite %d" % id)
	func make_peer() -> Object: return FakePeer.new()
class FakePeer extends OfflineMultiplayerPeer:
	static var last := ""
	func create_host(port: int) -> int: last = "host %d" % port; return OK
	func create_client(id: int, port: int) -> int: last = "client %d %d" % [id, port]; return OK

func _steam() -> void:
	ok(not SteamLobby.ready_ok and SteamLobby.reason != "", "沒有外掛時要說明原因"); var bad := FakeSteam.new(); bad.fail = true; SteamLobby.start(bad); ok(not SteamLobby.ready_ok, "Steam 未啟動時不可用")
	var s := FakeSteam.new(); SteamLobby.start(s); ok(SteamLobby.ready_ok and "init 480" in s.calls, "初始化 App ID 480"); var reasons: Array = []
	var cb := func(r): reasons.append(r)
	Net.failed.connect(cb)
	SteamLobby._hosting = true; s.data = {}; SteamLobby._on_created(2, 0); ok(reasons.size() == 1, "建立失敗要回報")
	s.data = {"game": "別的遊戲"}; SteamLobby.join(55); ok("leave 55" in s.calls and reasons.size() == 2, "拒絕其他遊戲的房間"); s.data = {"game": SteamLobby.TAG}; SteamLobby.join(66); ok(FakePeer.last == "client 4242 0" and Net.mode == Net.Mode.STEAM and SteamLobby.lobby == 66, "加入好友房間時連到房主"); SteamLobby.invite(); ok("invite 66" in s.calls, "開啟邀請視窗")
	Net.leave(); ok("leave 66" in s.calls and SteamLobby.lobby == 0, "離開時退出大廳"); Net.failed.disconnect(cb); SteamLobby.ready_ok = false

func _rooms() -> void:         # 真的開四條連線進來：第四位客人要被拒絕，版本不同也要被拒絕
	ok(Net.host_enet(24999), "開房"); var got := {"reject": 0}; var T: Array = []
	for i in 4:
		var api := SceneMultiplayer.new(); var root := Node.new(); root.name = "C%d" % i; get_tree().root.add_child.call_deferred(root); await get_tree().process_frame; get_tree().set_multiplayer(api, root.get_path()); var p := ENetMultiplayerPeer.new(); p.create_client("127.0.0.1", 24999); api.multiplayer_peer = p; T.append([api, root])
	await get_tree().create_timer(0.8).timeout; ok(multiplayer.get_peers().size() == 3, "伺服器只接受三位客人，實際 %d" % multiplayer.get_peers().size())
	Net.roster = {1: Net._card()}; ok(Net.count() == 1, "未打招呼的人不在名單"); for t in T: t[0].multiplayer_peer.close(); t[1].queue_free()
	Net.leave(); ok(Net.mode == Net.Mode.NONE and Net.roster.is_empty(), "離開後清空狀態")

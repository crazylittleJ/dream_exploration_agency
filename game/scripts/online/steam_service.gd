class_name SteamService
extends OnlineService
## Steam 大廳與連線。需要 GodotSteam 外掛（tools/get_godotsteam.py），沒有安裝時遊戲照常執行。
## 開發期使用 Valve 的測試 App ID 480。上架後把 APP_ID 換成自己的。
const APP_ID := 480
const TAG := "dea_dream_agency"                  ## 480 是公用的，用這個標記分辨自己的房間
const WAIT := 20.0                               ## 等 Steam 回應的秒數
const FRIENDS_ONLY := 1
const FRIEND_FLAG := 4                           ## 一般好友
const ENTER_FAIL := {2: "房間已經不存在", 3: "沒有加入權限，請房主重新邀請", 4: "房間已經滿了（最多四人）", 5: "Steam 發生錯誤", 6: "你被禁止加入這個房間", 7: "你的 Steam 帳號功能受限", 10: "房間裡有你封鎖的人", 11: "房間裡有人封鎖了你", 15: "加入得太頻繁，請稍後再試"}
var steam: Object = null
var _want := ""                                  ## 正在等待的動作："host" "join" ""
var _target := 0
var _wait := 0.0
var _asked := {}                                 ## 等待資料的房間 → 好友名稱
var _invites := {}                               ## 等待確認的邀請 → 邀請人
var _wired := false

func _init() -> void: label = "Steam"; reason = "這個版本沒有安裝 GodotSteam 外掛"
func can_retry() -> bool: return steam != null and not ready_ok

func start() -> void:
	if steam == null:
		if not Engine.has_singleton("Steam"): return
		steam = Engine.get_singleton("Steam")
	OS.set_environment("SteamAppId", str(APP_ID)); OS.set_environment("SteamGameId", str(APP_ID)); var r: Dictionary = steam.steamInitEx(APP_ID, false); ready_ok = int(r.get("status", 1)) == 0
	if not ready_ok: reason = "請先啟動並登入 Steam"; print("Steam：", r.get("verbal", "")); changed.emit(); return
	reason = ""; steam.initRelayNetworkAccess()
	if not _wired:
		_wired = true; steam.connect("lobby_created", _on_created); steam.connect("lobby_joined", _on_joined); steam.connect("join_requested", _on_join_requested); steam.connect("lobby_invite", _on_invite); steam.connect("lobby_data_update", _on_data)
		var a := OS.get_cmdline_args(); var i := a.find("+connect_lobby")      # 從 Steam 的邀請直接啟動遊戲
		if i >= 0 and i + 1 < a.size(): _from_launch.call_deferred(int(a[i + 1]))
	if Prefs.player_name == Prefs.DEFAULT_NAME and str(steam.getPersonaName()) != "": Prefs.player_name = str(steam.getPersonaName()).left(12)
	changed.emit()
func _from_launch(id: int) -> void: Game.to_menu(); join(id)

func _process(dt: float) -> void:
	if not ready_ok: return
	steam.run_callbacks()
	if _want != "": _wait -= dt; if _wait <= 0.0: _want = ""; Net.failed.emit("Steam 沒有回應，請稍後再試。")

# ------------------------------------------------------------------ 開房、加入、離開
func host() -> void:
	if not ready_ok: Net.failed.emit(reason); return
	Net.leave(); _want = "host"; _wait = WAIT; Net.status.emit("正在建立 Steam 房間 …"); steam.createLobby(FRIENDS_ONLY, Net.MAX_PLAYERS)
func join(id: int) -> void:
	if not ready_ok: Net.failed.emit(reason); return
	Net.leave(); _want = "join"; _target = id; _wait = WAIT; Net.status.emit("正在加入好友的房間 …"); steam.joinLobby(id)
func leave() -> void:
	_want = ""; if ready_ok and room != 0: steam.leaveLobby(room)
	room = 0; changed.emit()

## 測試時由 dev/fake_steam_service.gd 換成本機連線
func _host_peer() -> MultiplayerPeer: var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer"); p.set("no_nagle", true); return p if p.call("create_host", 0) == OK else null
func _client_peer(host_id: int) -> MultiplayerPeer: var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer"); p.set("no_nagle", true); return p if p.call("create_client", host_id, 0) == OK else null

func _on_created(result: int, id: int) -> void:
	if _want != "host": if result == 1: steam.leaveLobby(id)     # 等待時已經取消
	if _want != "host": return
	_want = ""
	if result != 1: Net.failed.emit("Steam 房間建立失敗（代碼 %d）。請確認 Steam 已連上網路。" % result); return
	room = id; for k in {"game": TAG, "version": Net.VERSION, "host": str(steam.getSteamID()), "name": Prefs.player_name}: steam.setLobbyData(id, k, {"game": TAG, "version": Net.VERSION, "host": str(steam.getSteamID()), "name": Prefs.player_name}[k])
	steam.setLobbyJoinable(id, true); var p := _host_peer()
	if p == null: leave(); Net.failed.emit("無法建立 Steam 連線。"); return
	Net.host_with(p); changed.emit(); Game.hosted()
func _on_joined(id: int, _perm: int, _locked: bool, response: int) -> void:
	if _want != "join" or id != _target: return                  # 房主自己也會收到這個訊號
	_want = ""
	if response != 1: Net.failed.emit("無法加入：%s。" % ENTER_FAIL.get(response, "代碼 %d" % response)); return
	room = id; var host_id := int(steam.getLobbyData(id, "host")); var bad := ""
	if steam.getLobbyData(id, "game") != TAG: bad = "這不是 D.E.A. 的房間。"
	elif steam.getLobbyData(id, "version") != Net.VERSION: bad = "版本不同：房主 %s，你的版本 %s。" % [steam.getLobbyData(id, "version"), Net.VERSION]
	elif host_id == 0 or int(steam.getLobbyOwner(id)) != host_id: bad = "房主已經離開這個房間。"
	if bad != "": leave(); Net.failed.emit(bad); return
	var p := _client_peer(host_id)
	if p == null: leave(); Net.failed.emit("無法連到房主。"); return
	Net.join_with(p); changed.emit()
func _on_join_requested(id: int, _friend: int) -> void: Game.to_menu(); join(id)      # 在 Steam 裡按了「加入遊戲」

# ------------------------------------------------------------------ 好友、邀請
func friends() -> Array:
	var r: Array = []; if not ready_ok: return r
	for i in steam.getFriendCount(FRIEND_FLAG):
		var id: int = steam.getFriendByIndex(i, FRIEND_FLAG); if int(steam.getFriendPersonaState(id)) == 0: continue
		var g: Dictionary = steam.getFriendGamePlayed(id); var same := int(g.get("id", 0)) == APP_ID; r.append({"id": id, "name": str(steam.getFriendPersonaName(id)), "playing": same, "room": int(g.get("lobby", 0)) if same else 0})
	r.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0 if a.playing == b.playing else a.playing); return r
func refresh_rooms() -> void:
	rooms.clear(); _asked.clear()
	for f in friends(): if f.room != 0: _asked[f.room] = f.name; steam.requestLobbyData(f.room)
	rooms_changed.emit()
func _on_data(ok: int, id: int, member: int) -> void:
	if id != member or not (_asked.has(id) or _invites.has(id)): return
	var ours: bool = ok == 1 and steam.getLobbyData(id, "game") == TAG
	if _asked.has(id): _asked.erase(id); if ours: rooms[id] = {"host": steam.getLobbyData(id, "name"), "members": steam.getNumLobbyMembers(id), "version": steam.getLobbyData(id, "version")}; rooms_changed.emit()
	if _invites.has(id): var who: int = _invites[id]; _invites.erase(id); if ours: invited.emit(str(steam.getFriendPersonaName(who)), id)
func _on_invite(who: int, id: int, game: int) -> void:
	if (game & 0xFFFFFF) != APP_ID or id == room: return
	_invites[id] = who; steam.requestLobbyData(id)
func invite(friend: int) -> bool: return ready_ok and room != 0 and steam.inviteUserToLobby(room, friend)
func has_overlay() -> bool: return ready_ok and steam.isOverlayEnabled()
func open_overlay() -> void: if ready_ok and room != 0: steam.activateGameOverlayInviteDialog(room)

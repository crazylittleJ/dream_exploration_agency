extends Node
## Steam 大廳（autoload: SteamLobby）。需要 GodotSteam 外掛；沒有安裝時遊戲照常執行，只是 Steam 按鈕會停用。
## 開發期使用 Valve 的測試 App ID 480。上架後把 APP_ID 換成自己的。
signal changed
const APP_ID := 480
const TAG := "dea_dream_agency"   ## 480 是公用的，用這個標記分辨自己的房間
var steam: Object = null
var ready_ok := false
var reason := ""
var lobby := 0
var _hosting := false

func _ready() -> void:
	if not Engine.has_singleton("Steam"): reason = "尚未安裝 GodotSteam 外掛"; return
	start(Engine.get_singleton("Steam"))

func start(s: Object) -> void:
	steam = s; OS.set_environment("SteamAppId", str(APP_ID)); OS.set_environment("SteamGameId", str(APP_ID))
	var r: Dictionary = steam.steamInitEx(APP_ID, false); ready_ok = int(r.get("status", 1)) == 0
	if not ready_ok: reason = "Steam 沒有啟動（%s）" % r.get("verbal", "?"); return
	if not (ClassDB.class_exists("SteamMultiplayerPeer") or steam.has_method("make_peer")): ready_ok = false; reason = "這個版本的 GodotSteam 沒有 SteamMultiplayerPeer"; return
	if steam.has_method("initRelayNetworkAccess"): steam.initRelayNetworkAccess()
	steam.connect("lobby_created", _on_created); steam.connect("lobby_joined", _on_joined); steam.connect("join_requested", _on_join_requested)
	if Prefs.player_name == Prefs.DEFAULT_NAME: Prefs.player_name = str(steam.getPersonaName()).left(12)
	changed.emit()
	var a := OS.get_cmdline_args(); var i := a.find("+connect_lobby")     # 從好友邀請直接啟動遊戲
	if i >= 0 and i + 1 < a.size(): join.call_deferred(int(a[i + 1]))

func _process(_d: float) -> void: if ready_ok: steam.run_callbacks()

func host() -> void:
	if not ready_ok: Net.failed.emit(reason); return
	Net.leave(); _hosting = true; Net.status.emit("正在建立 Steam 大廳 …"); steam.createLobby(1, Net.MAX_PLAYERS)   # 1 = 僅限好友

func join(id: int) -> void:
	if not ready_ok: Net.failed.emit(reason); return
	Net.leave(); _hosting = false; Net.status.emit("正在加入好友的大廳 …"); steam.joinLobby(id)

func invite() -> void: if ready_ok and lobby != 0: steam.activateGameOverlayInviteDialog(lobby)
func leave() -> void:
	if ready_ok and lobby != 0: steam.leaveLobby(lobby)
	lobby = 0; _hosting = false; changed.emit()

func _peer() -> MultiplayerPeer: return steam.make_peer() if steam.has_method("make_peer") else ClassDB.instantiate("SteamMultiplayerPeer")

func _on_created(result: int, id: int) -> void:
	if result != 1: _hosting = false; Net.failed.emit("Steam 大廳建立失敗（代碼 %d）。" % result); return
	lobby = id; steam.setLobbyData(id, "game", TAG); steam.setLobbyData(id, "version", Net.VERSION); steam.setLobbyJoinable(id, true)
	var p := _peer(); var e: int = p.create_host(0)
	if e != OK: leave(); Net.failed.emit("Steam 連線建立失敗（代碼 %d）。" % e); return
	Net.host_with(p); changed.emit(); Game.hosted()

func _on_joined(id: int, _perm: int, _locked: bool, response: int) -> void:
	if _hosting: return                                     # 房主自己也會收到這個訊號
	if response != 1: Net.failed.emit("無法加入大廳（代碼 %d），房間可能已滿或關閉。" % response); return
	if steam.getLobbyData(id, "game") != TAG: steam.leaveLobby(id); Net.failed.emit("這不是 D.E.A. 的房間。"); return
	lobby = id; var p := _peer(); var e: int = p.create_client(int(steam.getLobbyOwner(id)), 0)
	if e != OK: leave(); Net.failed.emit("無法連到房主（代碼 %d）。" % e); return
	Net.join_with(p); changed.emit()

func _on_join_requested(id: int, _friend: int) -> void: Game.to_menu(); join(id)

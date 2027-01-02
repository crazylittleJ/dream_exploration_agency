extends Node
## 連線層（autoload: Net）。房主制：房主的遊戲就是伺服器，最多四人。
## 傳輸方式有三種：單人、IP 直連（ENet）、線上服務（Steam 等，見 scripts/online/）。上層程式不需要知道用的是哪一種。
##
## 世界（事務所或任務）的所有訊息都經過這裡轉送：
##   tell("名稱", [..])      房主 → 所有人，呼叫 world.net_名稱(..)
##   tell_peer(id, ..)       房主 → 一個人
##   ask("名稱", [..])       任何人 → 房主，呼叫 world.req_名稱(發送者, ..)
signal roster_changed
signal status(text: String)
signal failed(reason: String)
signal dropped(reason: String)

enum Mode { NONE, SOLO, ENET, ONLINE }
const PORT := 24680
const MAX_PLAYERS := 4
const VERSION := "0.3.0"
const JOIN_WAIT := 25.0       ## 加入時最多等幾秒

var mode := Mode.NONE
var roster := {}          ## peer id → { name, agent, ready, skills, loaded, stats }
var epoch := 0            ## 每換一次場景加一；舊場景的訊息會被丟掉
var world: Node = null
var case_id := ""           ## 任務板上選的案件（房主決定，空的代表還沒進事務所）
var bytes_out := 0
var _joining := 0.0
var _seq := 0                 ## 快照序號：不是每種傳輸都保證順序，過期的要丟掉
var _seen := {}

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("連不上房主。請確認 IP、連接埠與防火牆。"))
	multiplayer.server_disconnected.connect(func(): _drop("房主已離開，連結中斷。"))

func is_host() -> bool: return mode != Mode.NONE and multiplayer.is_server()
func my_id() -> int: return multiplayer.get_unique_id() if mode != Mode.NONE else 1
func me() -> Dictionary: return roster.get(my_id(), {})
func count() -> int: return roster.size()
func online() -> bool: return mode == Mode.ENET or mode == Mode.ONLINE

func _card() -> Dictionary: return {"name": Prefs.player_name, "agent": Prefs.agent, "ready": false, "skills": [], "loaded": false, "stats": {}}

# ------------------------------------------------------------------ 開局與加入
func start_solo() -> void:
	leave(); multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); mode = Mode.SOLO
	roster = {1: _card()}; roster_changed.emit()

func host_enet(port := PORT) -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); var e := p.create_server(port, MAX_PLAYERS - 1)
	if e != OK: _fail("無法開房：連接埠 %d 可能被占用。" % port); return false
	_begin_host(p, Mode.ENET); return true

func join_enet(ip: String, port := PORT) -> bool:
	leave(); var p := ENetMultiplayerPeer.new(); var e := p.create_client(ip, port)
	if e != OK: _fail("IP 位址格式不正確。"); return false
	multiplayer.multiplayer_peer = p; mode = Mode.ENET; _joining = JOIN_WAIT; status.emit("正在連線到 %s …" % ip); return true

func host_with(peer: MultiplayerPeer) -> void: _begin_host(peer, Mode.ONLINE)
func join_with(peer: MultiplayerPeer) -> void: multiplayer.multiplayer_peer = peer; mode = Mode.ONLINE; _joining = JOIN_WAIT; status.emit("正在同步到房主的夢境 …")

func _begin_host(p: MultiplayerPeer, m: Mode) -> void:
	multiplayer.multiplayer_peer = p; mode = m; roster = {1: _card()}; roster_changed.emit()

func leave() -> void:
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); mode = Mode.NONE; roster = {}; epoch += 1
	_joining = 0.0; _seen.clear(); Online.service.leave()

func _process(dt: float) -> void:
	if _joining <= 0.0: return
	if not roster.is_empty(): _joining = 0.0; return
	_joining -= dt
	if _joining <= 0.0: _fail("連線逾時，房主沒有回應。")

func _fail(reason: String) -> void: leave(); failed.emit(reason)
func _drop(reason: String) -> void: leave(); dropped.emit(reason)

# ------------------------------------------------------------------ 名單
func _on_connected() -> void: _hello.rpc_id(1, VERSION, _card())
func _on_peer_connected(_id: int) -> void: pass
func _on_peer_left(id: int) -> void:
	if not roster.has(id): return
	var n: String = roster[id].name; roster.erase(id); _seen.erase(id)
	if is_host(): _sync_roster(); if world and world.has_method("peer_left"): world.peer_left(id, n)

@rpc("any_peer", "call_remote", "reliable")
func _hello(version: String, card: Dictionary) -> void:
	if not is_host(): return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION: _reject.rpc_id(id, "版本不同：房主 %s，你的版本 %s。" % [VERSION, version]); return
	if roster.size() >= MAX_PLAYERS: _reject.rpc_id(id, "房間已經滿了（最多四人）。"); return
	var c := _card(); c.name = str(card.get("name", "探員")).strip_edges().left(12); c.agent = card.get("agent", "vanguard") if AgentDB.ALL.has(card.get("agent", "")) else "vanguard"
	if c.name.is_empty(): c.name = "探員"
	roster[id] = c; _sync_roster(); Game.welcome(id)

@rpc("authority", "call_remote", "reliable")
func _reject(reason: String) -> void: _fail(reason)

func _sync_roster() -> void: _roster.rpc(roster)
@rpc("authority", "call_local", "reliable")
func _roster(r: Dictionary) -> void: roster = r; roster_changed.emit()

func set_agent(a: String) -> void: Prefs.agent = a; Prefs.save(); _set_card.rpc_id(1, "agent", a)
func set_ready(v: bool) -> void: _set_card.rpc_id(1, "ready", v)
@rpc("any_peer", "call_local", "reliable")
func _set_card(key: String, v: Variant) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not roster.has(id): return
	if key == "agent" and v is String and AgentDB.ALL.has(v): roster[id].agent = v; roster[id].ready = false
	elif key == "ready" and v is bool: roster[id].ready = v
	else: return
	_sync_roster()

func set_case(c: String) -> void: if is_host() and Cases.ALL.has(c): _case.rpc(c)
@rpc("authority", "call_local", "reliable")
func _case(c: String) -> void: case_id = c; roster_changed.emit()

# ------------------------------------------------------------------ 世界訊息
func tell(m: String, args: Array = []) -> void: _to_world.rpc(epoch, m, args)
func tell_peer(id: int, m: String, args: Array = []) -> void:
	if id == my_id(): _to_world(epoch, m, args)
	elif roster.has(id): _to_world.rpc_id(id, epoch, m, args)
func ask(m: String, args: Array = []) -> void: _to_host.rpc_id(1, epoch, m, args)

@rpc("authority", "call_local", "reliable")
func _to_world(ep: int, m: String, args: Array) -> void:
	if ep == epoch and world and world.has_method("net_" + m): world.callv("net_" + m, args)
@rpc("any_peer", "call_local", "reliable")
func _to_host(ep: int, m: String, args: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host() and ep == epoch and world and roster.has(id) and args.size() < 8 and world.has_method("req_" + m): world.callv("req_" + m, [id] + args)

func send_state(b: PackedByteArray) -> void:
	if not is_host(): _seq = (_seq + 1) & 0xFFFF; _state.rpc_id(1, epoch, _seq, b)
## 序號比上次新才接受（會繞回）
func _fresh(id: int, seq: int) -> bool:
	if _seen.has(id) and (((seq - _seen[id]) & 0xFFFF) == 0 or ((seq - _seen[id]) & 0xFFFF) > 32767): return false
	_seen[id] = seq; return true
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _state(ep: int, seq: int, b: PackedByteArray) -> void:
	if is_host() and ep == epoch and world and _fresh(multiplayer.get_remote_sender_id(), seq): world.recv_state(multiplayer.get_remote_sender_id(), b)
func send_snapshot(b: PackedByteArray) -> void:
	if online() and roster.size() > 1: bytes_out += b.size() * (roster.size() - 1); _seq = (_seq + 1) & 0xFFFF; _snapshot.rpc(epoch, _seq, b)
@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _snapshot(ep: int, seq: int, b: PackedByteArray) -> void:
	if ep == epoch and world and _fresh(1, seq): world.recv_snapshot(b)

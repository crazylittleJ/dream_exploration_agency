extends SteamService
## 用 dev/fake_steam.gd 取代 Steam，並以本機 ENet 取代 Steam 連線。其餘程式與正式版相同。
var last := ""
func _init() -> void: super(); steam = preload("res://dev/fake_steam.gd").new()
static func port_of(id: int) -> int: return 26000 + id % 1000
func _host_peer() -> MultiplayerPeer: last = "host"; var p := ENetMultiplayerPeer.new(); return p if p.create_server(port_of(steam.me), 3) == OK else null
func _client_peer(id: int) -> MultiplayerPeer: last = "client %d" % id; var p := ENetMultiplayerPeer.new(); return p if p.create_client("127.0.0.1", port_of(id)) == OK else null

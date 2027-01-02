extends Node
## 遊戲流程（autoload: Game）：開場 → 選單 → 事務所 ⇄ 任務。換場景由房主決定，所有人一起換。
var screen: Node = null            ## 目前的畫面（開場、選單、事務所或任務）
var place := ""                    ## "opening" "menu" "agency" "mission"
var last_result := {}              ## 上一次任務的結果，給事務所顯示
var bot := ""                      ## 測試用：非空時由程式操作玩家
var notice := ""

func _ready() -> void:
	Net.dropped.connect(func(r): notice = r; to_menu())
	Net.failed.connect(func(r): notice = r; if place not in ["menu", "opening"]: to_menu())

func _swap(node: Node, where: String) -> void:
	if screen: screen.queue_free(); screen.get_parent().remove_child(screen)
	screen = node; place = where; node.name = "Screen"; (get_tree().root.get_node_or_null("Main") if get_tree().root.has_node("Main") else get_tree().root).add_child(node)

func to_opening() -> void: _swap(load("res://scripts/ui/opening.gd").new(), "opening")
func to_menu() -> void:
	Net.leave(); Net.world = null; last_result = {}; _swap(load("res://scripts/ui/menu.gd").new(), "menu")

## 房間建好了（或開始單人遊戲），進入事務所。
func hosted() -> void: go("agency", {})
func go(where: String, data: Dictionary) -> void:
	if not Net.is_host(): return
	for id in Net.roster: Net.roster[id].ready = false; Net.roster[id].loaded = false; if where == "mission": Net.roster[id].skills = []; Net.roster[id].stats = {}
	_goto.rpc(where, Net.epoch + 1, data, Net.roster)

## 新玩家加入：把目前的場景送過去。
func welcome(id: int) -> void: _goto.rpc_id(id, place, Net.epoch, {"late": true, "result": last_result}, Net.roster)

@rpc("authority", "call_local", "reliable")
func _goto(where: String, ep: int, data: Dictionary, roster: Dictionary) -> void:
	Net.epoch = ep; Net.roster = roster
	if data.has("result"): last_result = data.result
	elif where == "mission": last_result = {}
	var w: Node = load("res://scripts/world/%s.gd" % where).new(); w.data = data; Net.world = w; _swap(w, where); Net.roster_changed.emit(); _loaded.rpc_id(1, ep)

@rpc("any_peer", "call_local", "reliable")
func _loaded(ep: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if Net.is_host() and ep == Net.epoch and Net.roster.has(id): Net.roster[id].loaded = true; Net._sync_roster(); Net.world.peer_ready(id)

extends CanvasLayer
## 目前平台的線上服務（autoload: Online），以及在任何畫面都看得到的邀請通知。
var service: OnlineService
var _card: PanelContainer
func _ready() -> void:
	layer = 60; process_mode = Node.PROCESS_MODE_ALWAYS; use(SteamService.new() if not OS.has_feature("mobile") else OnlineService.new())
func use(s: OnlineService) -> void:
	if service: service.queue_free(); remove_child(service)
	service = s; add_child(s); s.invited.connect(_on_invited); s.start()
func _on_invited(who: String, room: int) -> void:
	if _card: _card.queue_free()
	_card = UI.panel(Color("1b1838"), 16); _card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _card.grow_horizontal = Control.GROW_DIRECTION_BOTH; _card.offset_top = 20; add_child(_card); var r := UI.row(14); _card.add_child(r); r.add_child(UI.label("%s 邀請你進入事務所" % who, 19, UI.PAPER, UI.bold(), false)); var c := _card
	r.add_child(UI.button("加入", func(): c.queue_free(); Game.to_menu(); service.join(room), 17, 96, true)); r.add_child(UI.button("忽略", c.queue_free, 17, 96)); Sfx.play("comm", -6.0); get_tree().create_timer(25.0).timeout.connect(func(): if is_instance_valid(c): c.queue_free())

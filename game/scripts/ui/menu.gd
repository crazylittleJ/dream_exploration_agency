extends Control
## 標題選單：單人、開房、加入。
var _msg: Label
var _name: LineEdit
var _box: VBoxContainer
var _busy := false
var _rooms: VBoxContainer
func _ready() -> void:
	preload("res://scripts/world/player_input.gd").setup(); UI.full(self); var bg := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/menu_sky.gdshader"); bg.material = m; UI.full(bg); add_child(bg); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var k := UI.picture("res://assets/portraits/title.png", Vector2(760, 620)); k.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; k.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); k.grow_horizontal = Control.GROW_DIRECTION_BEGIN; k.grow_vertical = Control.GROW_DIRECTION_BEGIN; k.offset_right = 10; k.offset_bottom = 30; add_child(k)
	var v := UI.column(4); v.position = Vector2(84, 74); add_child(v); var t := UI.label("D.E.A.", 104, UI.PAPER, UI.serif()); v.add_child(t); v.add_child(UI.label("夢境探索事務所", 38, UI.GOLD, UI.serif())); v.add_child(UI.label("當夢境不再安全，總要有人保持清醒。", 18, UI.DIM))
	_box = UI.column(10); _box.position = Vector2(88, 336); add_child(_box); _msg = UI.label("", 17, Color("ffb8a8"), UI.bold()); _msg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _msg.grow_vertical = Control.GROW_DIRECTION_BEGIN; _msg.offset_left = 88; _msg.offset_bottom = -26; add_child(_msg)
	Online.service.rooms_changed.connect(_list_rooms); Online.service.changed.connect(_list_rooms); Net.status.connect(_say); Net.failed.connect(func(r): _busy = false; _say(r); _main()); _say(Game.notice); Game.notice = ""; Sfx.music("agency"); _main()
func _say(s: String) -> void: _msg.text = s
func _clear() -> void: for c in _box.get_children(): _box.remove_child(c); c.queue_free()
func _add(c: Control) -> Control: _box.add_child(c); return c
func _main() -> void:
	_clear(); var r := UI.row(10); r.add_child(UI.label("探員名稱", 17, UI.DIM)); _name = UI.field(Prefs.player_name, "名稱", 190); _name.max_length = 12; _name.text_changed.connect(func(s): Prefs.player_name = s if s.strip_edges() != "" else Prefs.DEFAULT_NAME; Prefs.save()); r.add_child(_name); _add(r)
	var a := _add(UI.button("單人遊玩", func(): Net.start_solo(); Game.hosted(), 22, 300, true)); _add(UI.button("建立房間", _host, 22, 300)); _add(UI.button("加入房間", _join, 22, 300)); var w := UI.row(10); w.add_child(UI.button("重看開場", Game.to_opening, 17, 145)); w.add_child(UI.button("結束", func(): get_tree().quit(), 17, 145)); _add(w); a.grab_focus.call_deferred()
func _host() -> void:
	_clear(); _add(UI.label("建立房間（最多四人）", 22, UI.GOLD, UI.serif())); var S := Online.service; var s := UI.button("用 %s 開房，邀請好友" % S.label, S.host, 20, 320, true); s.disabled = not S.ready_ok; _add(s)
	if s.disabled: _unavailable(_host)
	_add(UI.button("用 IP 直連開房", func(): if Net.host_enet(): Game.hosted(), 20, 320)); _add(UI.label("同一個區域網路可以直接加入。\n跨網路需要在路由器開放 UDP %d。" % Net.PORT, 15, UI.DIM)); _add(UI.button("返回", _main, 17, 150))
func _join() -> void:
	_clear(); _add(UI.label("加入房間", 22, UI.GOLD, UI.serif())); _rooms = UI.column(8); _add(_rooms); _list_rooms(); Online.service.refresh_rooms(); _add(UI.label("或輸入 IP 直連", 15, UI.DIM)); var f: LineEdit = _add(UI.field(Prefs.last_ip, "房主的 IP，例如 192.168.1.20", 320)); var go := func(): if not _busy: _busy = true; Prefs.last_ip = f.text.strip_edges(); Prefs.save(); var ip := Prefs.last_ip.get_slice(":", 0); var port := int(Prefs.last_ip.get_slice(":", 1)) if ":" in Prefs.last_ip else Net.PORT; if not Net.join_enet(ip, port): _busy = false
	f.text_submitted.connect(func(_s): go.call()); _add(UI.button("連線", go, 20, 320, true)); _add(UI.button("返回", func(): _busy = false; Net.leave(); _say(""); _main(), 17, 150)); f.grab_focus.call_deferred()

## 線上服務不能用時，說明原因並提供重試
func _unavailable(back: Callable) -> void:
	var S := Online.service; var r := UI.row(10); _add(r); r.add_child(UI.label("%s：%s" % [S.label, S.reason], 15, UI.DIM))
	if S.can_retry(): r.add_child(UI.button("重試", func(): S.start(); back.call(), 15, 76))
## 好友正在玩的房間
func _list_rooms() -> void:
	if _rooms == null or not is_instance_valid(_rooms) or not _rooms.is_inside_tree(): return
	for c in _rooms.get_children(): _rooms.remove_child(c); c.queue_free()
	var S := Online.service
	if not S.ready_ok:
		_rooms.add_child(UI.label("%s：%s" % [S.label, S.reason], 15, UI.DIM)); if S.can_retry(): _rooms.add_child(UI.button("重試", func(): S.start(); S.refresh_rooms(), 15, 76))
		return
	var h := UI.row(10); h.add_child(UI.label("好友的房間", 17, UI.PAPER, UI.bold())); h.add_child(UI.button("重新整理", S.refresh_rooms, 14, 100)); _rooms.add_child(h)
	if S.rooms.is_empty(): _rooms.add_child(UI.label("目前沒有。好友開房後按重新整理，\n或在 Steam 好友名單選「加入遊戲」。", 15, UI.DIM))
	for id in S.rooms:
		var q: Dictionary = S.rooms[id]; var b := UI.button("%s 的事務所　%d／%d 人" % [q.host, q.members, Net.MAX_PLAYERS], func(): S.join(id), 18, 320, true); b.disabled = q.members >= Net.MAX_PLAYERS or q.version != Net.VERSION; if q.version != Net.VERSION: b.text = "%s 的事務所（版本 %s 不同）" % [q.host, q.version]
		_rooms.add_child(b)

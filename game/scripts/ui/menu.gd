extends Control
## 標題選單：單人、開房、加入。
var _msg: Label
var _name: LineEdit
var _box: VBoxContainer
var _busy := false
func _ready() -> void:
	preload("res://scripts/world/player_input.gd").setup(); UI.full(self); var bg := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/menu_sky.gdshader"); bg.material = m; UI.full(bg); add_child(bg); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var k := UI.picture("res://assets/portraits/title.png", Vector2(760, 620)); k.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; k.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); k.grow_horizontal = Control.GROW_DIRECTION_BEGIN; k.grow_vertical = Control.GROW_DIRECTION_BEGIN; k.offset_right = 10; k.offset_bottom = 30; add_child(k)
	var v := UI.column(4); v.position = Vector2(84, 74); add_child(v); var t := UI.label("D.E.A.", 104, UI.PAPER, UI.serif()); v.add_child(t); v.add_child(UI.label("夢境探索事務所", 38, UI.GOLD, UI.serif())); v.add_child(UI.label("當夢境不再安全，總要有人保持清醒。", 18, UI.DIM))
	_box = UI.column(10); _box.position = Vector2(88, 336); add_child(_box); _msg = UI.label("", 17, Color("ffb8a8"), UI.bold()); _msg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); _msg.grow_vertical = Control.GROW_DIRECTION_BEGIN; _msg.offset_left = 88; _msg.offset_bottom = -26; add_child(_msg)
	Net.status.connect(_say); Net.failed.connect(func(r): _busy = false; _say(r); _main()); _say(Game.notice); Game.notice = ""; Sfx.music("agency"); _main()
func _say(s: String) -> void: _msg.text = s
func _clear() -> void: for c in _box.get_children(): _box.remove_child(c); c.queue_free()
func _add(c: Control) -> Control: _box.add_child(c); return c
func _main() -> void:
	_clear(); var r := UI.row(10); r.add_child(UI.label("探員名稱", 17, UI.DIM)); _name = UI.field(Prefs.player_name, "名稱", 190); _name.max_length = 12; _name.text_changed.connect(func(s): Prefs.player_name = s if s.strip_edges() != "" else Prefs.DEFAULT_NAME; Prefs.save()); r.add_child(_name); _add(r)
	var a := _add(UI.button("單人遊玩", func(): Net.start_solo(); Game.hosted(), 22, 300, true)); _add(UI.button("建立房間", _host, 22, 300)); _add(UI.button("加入房間", _join, 22, 300)); var w := UI.row(10); w.add_child(UI.button("重看開場", Game.to_opening, 17, 145)); w.add_child(UI.button("結束", func(): get_tree().quit(), 17, 145)); _add(w); a.grab_focus.call_deferred()
func _host() -> void:
	_clear(); _add(UI.label("建立房間（最多四人）", 22, UI.GOLD, UI.serif())); var s := UI.button("用 Steam 邀請好友", SteamLobby.host, 20, 320, true); s.disabled = not SteamLobby.ready_ok; _add(s)
	if s.disabled: _add(UI.label("Steam：%s" % SteamLobby.reason, 15, UI.DIM))
	_add(UI.button("用 IP 直連開房", func(): if Net.host_enet(): Game.hosted(), 20, 320)); _add(UI.label("同一個區域網路可以直接加入。\n跨網路需要在路由器開放 UDP %d。" % Net.PORT, 15, UI.DIM)); _add(UI.button("返回", _main, 17, 150))
func _join() -> void:
	_clear(); _add(UI.label("加入房間", 22, UI.GOLD, UI.serif())); _add(UI.label("Steam：在好友名單對房主按右鍵，選擇「加入遊戲」。" if SteamLobby.ready_ok else "Steam：%s" % SteamLobby.reason, 15, UI.DIM)); var f: LineEdit = _add(UI.field(Prefs.last_ip, "房主的 IP，例如 192.168.1.20", 320)); var go := func(): if not _busy: _busy = true; Prefs.last_ip = f.text.strip_edges(); Prefs.save(); var ip := Prefs.last_ip.get_slice(":", 0); var port := int(Prefs.last_ip.get_slice(":", 1)) if ":" in Prefs.last_ip else Net.PORT; if not Net.join_enet(ip, port): _busy = false
	f.text_submitted.connect(func(_s): go.call()); _add(UI.button("連線", go, 20, 320, true)); _add(UI.button("返回", func(): _busy = false; Net.leave(); _say(""); _main(), 17, 150)); f.grab_focus.call_deferred()

extends Node
## 測試用：自動走線上服務的流程。 --online=host（可加 --invite=好友編號） / rooms（加入清單裡的第一個房間） / wait（等邀請並接受）
var how := ""
var friend := 0
var _t := 0.0
func _ready() -> void:
	var S := Online.service; Net.failed.connect(func(r): print("ONLINE failed ", r)); Net.status.connect(func(s): print("ONLINE ", s)); print("ONLINE ready=%s %s" % [S.ready_ok, S.reason]); Game.to_menu()
	if how == "host": S.host(); S.changed.connect(func(): if friend != 0 and S.room != 0 and Game.place == "agency": S.invite(friend); print("ONLINE invited ", friend); friend = 0)
	elif how == "wait": S.invited.connect(func(who, room): print("ONLINE invite from ", who); Game.to_menu(); S.join(room))
func _process(dt: float) -> void:
	_t += dt; var S := Online.service
	if how == "host" and friend != 0 and S.room != 0 and Game.place == "agency" and _t > 2.0: S.invite(friend); print("ONLINE invited ", friend); friend = 0
	if how != "rooms" or _t < 1.0: return
	_t = 0.0; if S.rooms.is_empty(): S.refresh_rooms()
	else: var id: int = S.rooms.keys()[0]; print("ONLINE room ", S.rooms[id]); how = ""; S.join(id)

extends RefCounted
## 模仿 GodotSteam 的本機 Steam：大廳、好友、邀請都放在一個共用資料夾，讓多個程式在同一台電腦互相看得到。
## 方法與訊號的名稱、參數由 dev/steam_contract.gd 對照真正的外掛。
signal lobby_created(connect: int, lobby_id: int)
signal lobby_joined(lobby: int, permissions: int, locked: bool, response: int)
signal join_requested(lobby_id: int, steam_id: int)
signal lobby_invite(inviter: int, lobby: int, game: int)
signal lobby_data_update(success: int, lobby_id: int, member_id: int)
var dir := ""
var me := 0
var persona := ""
var running := true
var calls: Array = []
var _later: Array = []
var _poll := 0
func setup(d: String, id: int, n: String) -> void:
	dir = d; me = id; persona = n; for s in ["users", "lobbies", "invites"]: DirAccess.make_dir_recursive_absolute("%s/%s" % [dir, s])
	_user(0)
func _read(p: String) -> Dictionary: var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null; return v if v is Dictionary else {}
func _write(p: String, d: Dictionary) -> void: var t := p + ".%d.tmp" % me; var f := FileAccess.open(t, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); DirAccess.rename_absolute(t, p)
func _lp(id: int) -> String: return "%s/lobbies/%d.json" % [dir, id]
func _up(id: int) -> String: return "%s/users/%d.json" % [dir, id]
func _user(lobby: int) -> void: _write(_up(me), {"name": persona, "lobby": str(lobby)})
func _emit(s: String, a: Array) -> void: _later.append([s, a])

func steamInitEx(app: int, _embed: bool) -> Dictionary: calls.append("init %d" % app); return {"status": 0 if running else 2, "verbal": "fake"}
func run_callbacks() -> void:
	var q := _later; _later = []; for e in q: callv("emit_signal", [e[0]] + e[1])
	_poll += 1; if _poll % 12 or dir == "": return
	for f in DirAccess.get_files_at(dir + "/invites"): if f.begins_with("%d_" % me) and not f.ends_with(".tmp"): var v := _read(dir + "/invites/" + f); DirAccess.remove_absolute(dir + "/invites/" + f); lobby_invite.emit(int(v.from), int(v.lobby), 480)
func getSteamID() -> int: return me
func getPersonaName() -> String: return persona
func initRelayNetworkAccess() -> void: calls.append("relay")
func createLobby(kind: int, n: int) -> void: var id := 109775240000000000 + me; calls.append("create %d %d" % [kind, n]); _write(_lp(id), {"owner": str(me), "max": n, "members": [str(me)], "data": {}}); _user(id); _emit("lobby_created", [1, id]); _emit("lobby_joined", [id, 0, false, 1])
func joinLobby(id: int) -> void:
	var l := _read(_lp(id)); calls.append("join %d" % id); if l.is_empty(): _emit("lobby_joined", [id, 0, false, 2]); return
	if l.members.size() >= int(l.max): _emit("lobby_joined", [id, 0, false, 4]); return
	l.members.append(str(me)); _write(_lp(id), l); _user(id); _emit("lobby_joined", [id, 0, false, 1])
func leaveLobby(id: int) -> void:
	calls.append("leave %d" % id); var l := _read(_lp(id)); _user(0); if l.is_empty(): return
	l.members.erase(str(me)); if l.members.is_empty(): DirAccess.remove_absolute(_lp(id)); return
	if l.owner == str(me): l.owner = l.members[0]
	_write(_lp(id), l)
func setLobbyData(id: int, k: String, v: String) -> bool:
	var l := _read(_lp(id)); if l.is_empty(): return false
	l.data[k] = v; _write(_lp(id), l); return true
func getLobbyData(id: int, k: String) -> String: return _read(_lp(id)).get("data", {}).get(k, "")
func setLobbyJoinable(_id: int, _v: bool) -> bool: return true
func getLobbyOwner(id: int) -> int: return int(_read(_lp(id)).get("owner", "0"))
func getNumLobbyMembers(id: int) -> int: return _read(_lp(id)).get("members", []).size()
func requestLobbyData(id: int) -> bool: var ok := FileAccess.file_exists(_lp(id)); _emit("lobby_data_update", [1 if ok else 0, id, id]); return true
func _others() -> Array: return Array(DirAccess.get_files_at(dir + "/users")).filter(func(f): return f.ends_with(".json") and f != "%d.json" % me)
func getFriendCount(_flags: int) -> int: return _others().size()
func getFriendByIndex(i: int, _flags: int) -> int: return int(_others()[i].get_basename())
func getFriendPersonaState(_id: int) -> int: return 1
func getFriendPersonaName(id: int) -> String: return _read(_up(id)).get("name", "?")
func getFriendGamePlayed(id: int) -> Dictionary: return {"id": 480, "ip": "0.0.0.0", "game_port": 0, "query_port": 0, "lobby": int(_read(_up(id)).get("lobby", "0"))}
func inviteUserToLobby(lobby: int, id: int) -> bool: calls.append("invite %d %d" % [lobby, id]); _write("%s/invites/%d_%d.json" % [dir, id, me], {"from": str(me), "lobby": str(lobby)}); return true
func isOverlayEnabled() -> bool: return false
func activateGameOverlayInviteDialog(id: int) -> void: calls.append("overlay %d" % id)

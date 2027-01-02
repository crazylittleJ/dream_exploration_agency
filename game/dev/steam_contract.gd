extends SceneTree
## 對照真正的 GodotSteam：steam_service.gd 用到的每個方法與訊號都要存在，參數數量也要相符。
## 先執行 tools/get_godotsteam.py，再 godot --headless --path game -s dev/steam_contract.gd
func _initialize() -> void:
	if not ClassDB.class_exists("Steam"): print("CONTRACT 沒有安裝 GodotSteam 外掛"); quit(2); return
	var src := FileAccess.get_file_as_string("res://scripts/online/steam_service.gd"); var bad := 0; var n := 0; var M := {}; var G := {}
	for d in ClassDB.class_get_method_list("Steam", true): M[d.name] = [d.args.size() - d.default_args.size(), d.args.size()]
	for d in ClassDB.class_get_signal_list("Steam", true): G[d.name] = d.args.size()
	var re := RegEx.create_from_string("steam\\.(\\w+)\\("); var seen := {}
	for m in re.search_all(src):
		var f := m.get_string(1); var depth := 1; var i := m.get_end(); var args := 0; var any := false
		while depth > 0:
			var c := src[i]; if c in "([{": depth += 1
			elif c in ")]}": depth -= 1
			elif c == "," and depth == 1: args += 1
			if depth > 0 and c != " ": any = true
			i += 1
		if any: args += 1
		if f == "connect": continue
		n += 1; seen[f] = true; if not M.has(f): print("  ✗ 沒有方法 ", f); bad += 1
		elif args < M[f][0] or args > M[f][1]: print("  ✗ %s 傳了 %d 個參數，需要 %s" % [f, args, M[f]]); bad += 1
	for m in RegEx.create_from_string("steam\\.connect\\(\"(\\w+)\", (\\w+)\\)").search_all(src):
		n += 1; var s := m.get_string(1); var h := RegEx.create_from_string("func %s\\(([^)]*)\\)" % m.get_string(2)).search(src).get_string(1).split(",").size()
		if not G.has(s): print("  ✗ 沒有訊號 ", s); bad += 1
		elif G[s] != h: print("  ✗ 訊號 %s 有 %d 個參數，處理函式收 %d 個" % [s, G[s], h]); bad += 1
	var p: Variant = ClassDB.instantiate("SteamMultiplayerPeer"); for f in ["create_host", "create_client"]: n += 1; if not p.has_method(f): print("  ✗ 連線元件沒有 ", f); bad += 1
	n += 1; if not p is MultiplayerPeer or not "no_nagle" in p: print("  ✗ SteamMultiplayerPeer 不相容"); bad += 1
	for c in [["LOBBY_TYPE_FRIENDS_ONLY", 1], ["FRIEND_FLAG_IMMEDIATE", 4], ["RESULT_OK", 1], ["CHAT_ROOM_ENTER_RESPONSE_SUCCESS", 1], ["STEAM_API_INIT_RESULT_OK", 0], ["PERSONA_STATE_OFFLINE", 0]]: n += 1; if ClassDB.class_get_integer_constant("Steam", c[0]) != c[1]: print("  ✗ 常數不同 ", c); bad += 1
	var fake: GDScript = load("res://dev/fake_steam.gd"); for d in fake.get_script_method_list(): if seen.has(d.name) and d.args.size() != M[d.name][1]: print("  ✗ 模擬的 %s 參數數量不同" % d.name); bad += 1
	print("CONTRACT GodotSteam %s checked=%d bad=%d" % [Engine.get_singleton("Steam").get_godotsteam_version(), n, bad]); quit(1 if bad else 0)

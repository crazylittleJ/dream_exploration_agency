extends Node
## 測試用：定時印出狀態、截圖，任務成功回到事務所就結束。
##   --watch=秒數（遊戲時間）  --speed=倍率  --shots=資料夾  --every=幾秒一張  --at=3,10,25（指定截圖時間）  --until=agency|stage2|win
var limit := 60.0
var dir := ""
var every := 0.0
var until := "win"
var at: Array = []
var _t := 0.0
var _log := 0.0
var _shot := 0.0
var _n := 0
var _stage := -9
var quiet := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 100
	if dir != "": RenderingServer.render_loop_enabled = false      # 沒有顯示卡時省時間：只在截圖前幾格繪製。需要 --fixed-fps；若改用 GPU 粒子要拿掉
func _process(dt: float) -> void:
	_t += dt; _log -= dt; var w: Node = Net.world
	if _log <= 0.0: _log = 10.0; if not quiet: print(line())
	if w and w.get("stage") != null and w.stage != _stage: _stage = w.stage; print("== ", line())
	if dir != "" and ((every > 0.0 and _t >= _shot) or (not at.is_empty() and _t >= at[0])):
		_shot = _t + every; if not at.is_empty(): at.pop_front()
		_snap()
	if until == "win" and Game.place == "agency" and Game.last_result.has("win"): _finish(0 if Game.last_result.win else 4, "RESULT win=%s" % Game.last_result.win)
	elif until == "agency" and Game.place == "agency" and _t > 3.0: _finish(0, "IN AGENCY players=%d" % Net.count())
	elif _t > limit: _finish(0 if until == "time" else 2, "TIMEOUT")
func _snap() -> void:
	_n += 1; var i := _n; RenderingServer.render_loop_enabled = true; for k in 5: await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false; get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [dir, i])
func _finish(code: int, s: String) -> void: print(s, "  ", line()); set_process(false); await get_tree().create_timer(0.4, true, false, true).timeout; get_tree().quit(code)
func line() -> String:
	var w: Node = Net.world; var s := "[%s] t=%.0f %s" % [Prefs.player_name, _t, Game.place]
	if w == null or w.get("stage") == null: return s + " roster=%d" % Net.count()
	return s + " stage=%d %s enemies=%d lamps=%d meter=%.2f hp=%s downs=%s skills=%s bytes=%d" % [w.stage, w.phase, w.enemies().size(), w.lamps.filter(func(l): return l.lit).size(), w.meter(), w.agents().map(func(a): return int(a.hp)), w.agents().filter(func(a): return not a.alive()).size(), w.local.skills.slice(3) if w.local else [], Net.bytes_out]

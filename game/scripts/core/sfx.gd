extends Node
## 音樂與音效（autoload: Sfx）。檔案由 tools/audio/make_audio.py 產生。
var _pool: Array[AudioStreamPlayer] = []
var _last := {}
var _music: AudioStreamPlayer
var _now := ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 20: var p := AudioStreamPlayer.new(); p.bus = "Sound"; add_child(p); _pool.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	var t := Time.get_ticks_msec(); if t - _last.get(n, -1000) < 35: return
	_last[n] = t; var path := "res://assets/audio/%s.wav" % n; if not ResourceLoader.exists(path): push_warning("缺少音效 " + n); return
	for p in _pool: if not p.playing: p.stream = load(path); p.volume_db = db; p.pitch_scale = pitch; p.play(); return
## 有距離衰減的音效
func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var w: Node = Net.world; if w and w.local and is_instance_valid(w.local): var d: float = w.local.global_position.distance_to(pos); if d > 24.0: return
	if w and w.local and is_instance_valid(w.local): db -= w.local.global_position.distance_to(pos) * 0.55
	play(n, db, pitch)
func music(n: String) -> void:
	if n == _now: return
	_now = n; var t := create_tween(); if _music.playing: t.tween_property(_music, "volume_db", -40.0, 0.8)
	t.tween_callback(func():
		_music.stop()
		if n == "": return
		var path := "res://assets/audio/bgm_%s.ogg" % n
		if not ResourceLoader.exists(path): return
		var s: AudioStreamOggVorbis = load(path); s.loop = true; _music.stream = s; _music.volume_db = -6.0; _music.play())

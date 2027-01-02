extends Node
## 玩家設定（autoload: Prefs），存在 user://settings.cfg。
const DEFAULT_NAME := "探員"
const PATH := "user://settings.cfg"
var player_name := DEFAULT_NAME
var agent := "vanguard"
var last_ip := "127.0.0.1"
var music := 0.6
var sound := 0.8
var fullscreen := false
var friendly_fire := true
var seen_opening := false
var cleared: Array = []           ## 結過的案件
var persist := true

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in ["player_name", "agent", "last_ip", "music", "sound", "fullscreen", "friendly_fire", "seen_opening", "cleared"]: set(k, c.get_value("dea", k, get(k)))
	if not AgentDB.ALL.has(agent): agent = "vanguard"
	for b in ["Music", "Sound"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	apply()

func apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music, 0.0001))); AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sound"), linear_to_db(maxf(sound, 0.0001)))
	if DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func save() -> void:
	if not persist: return
	var c := ConfigFile.new()
	for k in ["player_name", "agent", "last_ip", "music", "sound", "fullscreen", "friendly_fire", "seen_opening", "cleared"]: c.set_value("dea", k, get(k))
	c.save(PATH)

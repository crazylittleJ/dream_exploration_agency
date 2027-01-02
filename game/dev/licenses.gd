extends SceneTree
## 產生隨執行檔散布的授權聲明。 godot --headless --path game -s dev/licenses.gd -- 輸出.txt [steam]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var f := FileAccess.open(a[0], FileAccess.WRITE); var line := "\n" + "=".repeat(78) + "\n"
	f.store_string("D.E.A. 夢境探索事務所 / Dream Exploration Agency\n第三方授權聲明 / Third-party notices\n\nThis game is built with Godot Engine and bundles the fonts listed below. 遊戲本身的程式與美術權利由專案擁有者保留。\nThe game's own code and art remain the property of the project owner.\n")
	f.store_string(line + "Godot Engine  https://godotengine.org/license" + line + Engine.get_license_text())
	f.store_string(line + "Noto Sans TC / Noto Serif TC (subset)  https://github.com/google/fonts" + line + FileAccess.get_file_as_string("res://assets/fonts/OFL.txt"))
	if a.size() > 1 and a[1] == "steam": f.store_string(line + "GodotSteam  https://godotsteam.com" + line + FileAccess.get_file_as_string("res://addons/godotsteam/license.md") + "\nSteam and the Steamworks SDK are property of Valve Corporation.\n")
	f.store_string(line + "Components used by Godot Engine" + line)
	for c in Engine.get_copyright_info():
		f.store_string("\n- " + c.name + "\n"); for p in c.parts: f.store_string("    © " + "\n    © ".join(p.copyright) + "\n    License: " + p.license + "\n")
	var L := Engine.get_license_info(); for k in L: f.store_string(line + k + line + L[k] + "\n")
	f.close(); print("licenses ok"); quit()

extends SceneTree
## 載入所有腳本與著色器，確認沒有語法錯誤。 godot --headless --path game -s dev/check.gd
func _initialize() -> void:
	var bad := 0; var todo := ["res://"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d): if not s.begins_with("."): todo.append(d.path_join(s))
		for f in DirAccess.get_files_at(d): if f.ends_with(".gd") or f.ends_with(".gdshader"): var r = load(d.path_join(f)); if r == null or (r is GDScript and not r.can_instantiate()): print("BAD ", d.path_join(f)); bad += 1
	print("check done, bad = ", bad); quit(1 if bad else 0)

extends Node
## 開發用：用遊戲內的模型與著色器輸出頭像。 godot --path game dev/portraits.tscn
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/portraits")
	for m in ["normal", "smile", "worry", "serious", "surprised", "happy"]: await shot("Kiyone", "kiyone_" + m, Vector3(0, 1.16, 0), 1.02, 14, Vector2i(320, 320), m, "Idle")
	for id in AgentDB.ORDER: await shot(AgentDB.ALL[id].model, id, Vector3(0, 1.13, 0) if id != "pyromancer" else Vector3(0, 1.22, 0), 1.06 if id != "pyromancer" else 1.3, 16, Vector2i(400, 340), "", "Idle")
	await group(); get_tree().quit()
func _stage(size: Vector2i) -> SubViewport:
	var v := SubViewport.new(); v.size = size; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var e := WorldEnvironment.new(); var q := Environment.new(); q.background_mode = Environment.BG_COLOR; q.background_color = Color(0, 0, 0, 0); q.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; q.ambient_light_color = Color("d8d0f0"); q.ambient_light_energy = 0.34; e.environment = q; v.add_child(e)
	var d := DirectionalLight3D.new(); d.rotation_degrees = Vector3(-38, -34, 0); d.light_energy = 0.66; d.light_color = Color("fff0dc"); v.add_child(d); return v
func _put(v: Node, model: String, anim: String, at: float, mood: String) -> Node3D:
	var r := Toon.spawn(model); v.add_child(r.root); var a: AnimationPlayer = r.root.find_child("AnimationPlayer", true, false); a.play(anim); a.seek(at * a.get_animation(anim).length, true); a.pause(); r.mats[0].set_shader_parameter("rim", Color(1, 0.85, 0.65, 0.35)); if mood != "": var m: MeshInstance3D = r.root.find_children("*", "MeshInstance3D", true, false)[0]; for i in 20: UI.face(m, mood)
	return r.root
func shot(model: String, out: String, look: Vector3, h: float, yaw: float, size: Vector2i, mood: String, anim: String) -> void:
	var v := _stage(size); _put(v, model, anim, 0.1, mood); var c := Camera3D.new(); c.fov = 22; v.add_child(c); var d := h / 2 / tan(deg_to_rad(11)); c.position = look + Vector3(sin(deg_to_rad(yaw)), 0.06, cos(deg_to_rad(yaw))) * d; c.look_at(look); await _save(v, out)
func group() -> void:
	var v := _stage(Vector2i(1400, 1140)); var P := [["Vanguard", -1.05, -0.5, 16, "Idle", 0.2], ["Pyromancer", 0.66, -0.55, -10, "Idle", 0.6], ["Cryomancer", 1.32, -0.25, -20, "Idle", 0.3], ["Ranger", -0.52, -0.2, 12, "Idle", 0.1], ["Kiyone", 0.06, 0.55, 2, "Idle", 0.15]]
	for p in P: var n := _put(v, p[0], p[4], p[5], "smile" if p[0] == "Kiyone" else ""); n.position = Vector3(p[1], 0, p[2]); n.rotation_degrees.y = p[3]; n.scale = Vector3.ONE * (1.0 if p[0] == "Kiyone" else 1.12)
	var c := _put(v, "Cat", "Idle", 0.1, ""); c.position = Vector3(0.80, 0, 0.85); var k := Camera3D.new(); k.fov = 20.5; v.add_child(k); k.position = Vector3(0.14, 1.45, 6.9); k.look_at(Vector3(0.14, 0.98, 0)); await _save(v, "title")
func _save(v: SubViewport, out: String) -> void:
	for i in 4: await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png("res://assets/portraits/%s.png" % out); v.queue_free()

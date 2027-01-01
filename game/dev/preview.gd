extends Node3D
## 開發用：把模型排在一起截圖。 godot --path game dev/preview.tscn -- OUT.png "Model:Anim:time:yaw,..." [pitch] [dist] [fov] [height]
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var items := a[1].split(",")
	var pitch := float(a[2]) if a.size() > 2 else 12.0; var dist := float(a[3]) if a.size() > 3 else 6.0; var fov := float(a[4]) if a.size() > 4 else 30.0; var h := float(a[5]) if a.size() > 5 else 0.85; var gap := float(a[6]) if a.size() > 6 else 1.25
	var e := WorldEnvironment.new(); add_child(e); var v := Environment.new(); e.environment = v; v.background_mode = Environment.BG_COLOR; v.background_color = Color("3a3f66")
	v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color("aab2e8"); v.ambient_light_energy = 0.35
	var d := DirectionalLight3D.new(); add_child(d); d.rotation_degrees = Vector3(-42, 28, 0); d.light_energy = 0.75; d.shadow_enabled = true
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(40, 40); f.mesh = p; add_child(f); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("59608c"); f.material_override = fm
	for i in items.size():
		var q := items[i].split(":"); var r := {"root": Kit.make(q[0])} if "/" in q[0] else Toon.spawn(q[0]); add_child(r.root); r.root.position.x = (i - (items.size() - 1) / 2.0) * gap; r.root.rotation_degrees.y = float(q[3]) if q.size() > 3 else 0.0
		var ap: AnimationPlayer = r.root.find_child("AnimationPlayer", true, false)
		if ap and q.size() > 1 and ap.has_animation(q[1]): ap.play(q[1]); ap.seek(float(q[2]) * ap.get_animation(q[1]).length, true); ap.pause()
		elif ap: print(q[0], " anims ", ap.get_animation_list())
	var c := Camera3D.new(); add_child(c); c.fov = fov; var t := Vector3(0, h, 0); c.position = t + Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch))) * dist; c.look_at(t)
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0]); get_tree().quit()

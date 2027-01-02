class_name Fx
## 視覺特效。全部用程式產生，不需要貼圖。
const KIND := {"ring": 0, "zone": 1, "warn": 2, "cone": 3, "shock": 4, "wall": 5, "slash": 6, "border": 7, "lane": 8, "bubble": 9}
static var _dot: Texture2D
static var _pm := {}

static func disc_mesh(r: float, kind: String, c: Color, half_angle := 1.5) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(r * 2, r * 2); m.mesh = p; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/fx_disc.gdshader")
	s.set_shader_parameter("kind", KIND[kind]); s.set_shader_parameter("color", c); s.set_shader_parameter("angle", half_angle); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m

## 在地面播放一個會跑進度的圖形，結束後自動移除。
static func disc(w: Node, pos: Vector3, r: float, kind: String, c: Color, time: float, yaw := 0.0, half_angle := 1.5) -> MeshInstance3D:
	var m := disc_mesh(r, kind, c, half_angle); w.add_child(m); m.global_position = pos + Vector3(0, 0.07, 0); m.rotation.y = yaw; var s: ShaderMaterial = m.material_override
	var tw := m.create_tween(); tw.tween_method(func(v: float): s.set_shader_parameter("t", v), 0.0, 1.0, time); tw.tween_callback(m.queue_free); return m

## 地面上的長條預警（寬 w、長 l，中心在 pos）
static func lane(w_: Node, pos: Vector3, yaw: float, w: float, l: float, c: Color, time: float) -> void:
	var m := disc_mesh(1.0, "lane", c); w_.add_child(m); m.global_position = pos + Vector3(0, 0.09, 0); m.rotation.y = yaw; m.scale = Vector3(w / 2, 1, l / 2); var s: ShaderMaterial = m.material_override; var tw := m.create_tween(); tw.tween_method(func(v: float): s.set_shader_parameter("t", v), 0.0, 1.0, time); tw.tween_callback(m.queue_free)
static func slash(w: Node, pos: Vector3, yaw: float, r: float, half_angle: float, c: Color) -> void: disc(w, pos + Vector3(0, 0.75, 0), r, "slash", c, 0.24, yaw, half_angle)

static func _mat(additive: bool) -> StandardMaterial3D:
	if not _pm.has(additive):
		if _dot == null:
			var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 32; g.height = 32; var gr := Gradient.new(); gr.offsets = [0.0, 0.55, 1.0]; gr.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)]; g.gradient = gr; _dot = g
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _dot; m.billboard_keep_scale = true
		if additive: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pm[additive] = m
	return _pm[additive]

static func particles(c: Color, n: int, speed: float, size: float, life: float, additive := true) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = _mat(additive); p.mesh = q; p.amount = n; p.lifetime = life; p.local_coords = false; p.direction = Vector3.UP; p.spread = 180.0; p.initial_velocity_min = speed * 0.4; p.initial_velocity_max = speed; p.gravity = Vector3(0, -2.0, 0); p.damping_min = 2.0; p.damping_max = 4.0
	p.scale_amount_min = size * 0.6; p.scale_amount_max = size * 1.5; var k := Curve.new(); k.add_point(Vector2(0, 1)); k.add_point(Vector2(1, 0)); p.scale_amount_curve = k; p.color = c; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return p

static func burst(w: Node, pos: Vector3, c: Color, n := 14, speed := 4.0, size := 0.18, life := 0.5) -> void:
	var p := particles(c, n, speed, size, life); p.one_shot = true; p.explosiveness = 0.95; w.add_child(p)
	if w is Unit: p.position = pos
	else: p.global_position = pos
	p.emitting = true; w.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

static func glow_mesh(mesh: Mesh, c: Color, energy := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = c.lightened(0.25 * energy); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m

static func beam(w: Node, a: Vector3, b: Vector3, width: float, c: Color, time := 0.35) -> void:
	for k in 2:
		var m := glow_mesh(CylinderMesh.new(), c if k == 0 else Color.WHITE); var cy: CylinderMesh = m.mesh; cy.top_radius = width * (0.5 if k == 0 else 0.22); cy.bottom_radius = cy.top_radius; cy.height = a.distance_to(b); cy.radial_segments = 10; var s: StandardMaterial3D = m.material_override; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color.a = 0.55 if k == 0 else 0.95
		w.add_child(m); m.global_position = (a + b) / 2; m.look_at_from_position((a + b) / 2, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT); m.rotate_object_local(Vector3.RIGHT, PI / 2)
		var tw := m.create_tween(); tw.tween_property(m, "scale", Vector3(0.02, 1, 0.02), time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(m.queue_free)

static func lightning(w: Node, a: Vector3, b: Vector3, c: Color) -> void:
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := 9; var side := (b - a).cross(Vector3.UP).normalized()
	for i in n + 1: var t := float(i) / n; var p := a.lerp(b, t) + (side * randf_range(-0.35, 0.35) + Vector3.UP * randf_range(-0.25, 0.25)) * (1.0 if i > 0 and i < n else 0.0); var h := 0.09 * (1.0 - absf(t - 0.5)); im.surface_add_vertex(p + Vector3(0, h, 0) + side * h); im.surface_add_vertex(p - Vector3(0, h, 0) - side * h)
	im.surface_end(); var m := glow_mesh(im, c.lightened(0.5)); (m.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED; (m.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; w.add_child(m); var tw := m.create_tween(); tw.tween_property(m.material_override, "albedo_color:a", 0.0, 0.28); tw.tween_callback(m.queue_free)

static func hp_bar() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.0, 0.13); m.mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/hp_bar.gdshader"); s.render_priority = 5; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m

static func text(w: Node, pos: Vector3, s: String, c: Color, size := 44) -> void:
	var l := Label3D.new(); l.text = s; l.font = UI.font(); l.font_size = size; l.pixel_size = 0.0065; l.outline_size = 14; l.outline_modulate = Color(0.06, 0.05, 0.12, 0.9); l.modulate = c; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; w.add_child(l); l.global_position = pos
	var tw := l.create_tween(); tw.tween_property(l, "global_position", pos + Vector3(0, 0.9, 0), 0.9).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN); tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN); tw.tween_callback(l.queue_free)

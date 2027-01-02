class_name StageKit
extends Node3D
## 搭場景的小工具：地板、牆、斜坡與擺放物件。碰撞體放在 solid 底下，供導航烘焙。
var solid := Node3D.new()
var late := Node3D.new()           ## 不參與烘焙的碰撞體（大門、結界）
var spawns := {}                   ## 段落 → 敵人出現位置
var gates := {}                    ## 名稱 → { body, nodes }
static var _mats := {}
func _init() -> void: solid.name = "Solid"; late.name = "Late"; add_child(solid); add_child(late)

static func ground_mat(kind: int, a: String, b: String, mid := Vector2.ZERO) -> ShaderMaterial:
	var k := "%d%s%s%s" % [kind, a, b, mid]
	if not _mats.has(k): var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ground.gdshader"); m.set_shader_parameter("kind", kind); m.set_shader_parameter("base", Color(a)); m.set_shader_parameter("accent", Color(b)); m.set_shader_parameter("middle", mid); _mats[k] = m
	return _mats[k]
## 平地：x0..x1、z0..z1，高度 y。分成小塊，讓每塊只受附近的燈影響。
func floor_rect(x0: float, x1: float, z0: float, z1: float, y: float, mat: Material, tile := 9.0) -> void:
	var nx := ceili((x1 - x0) / tile); var nz := ceili((z1 - z0) / tile); var w := (x1 - x0) / nx; var d := (z1 - z0) / nz
	for i in nx: for j in nz: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(w, 1.6, d); m.mesh = b; m.material_override = mat; m.position = Vector3(x0 + w * (i + 0.5), y - 0.8, z0 + d * (j + 0.5)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	block(Vector3((x0 + x1) / 2, y - 0.8, (z0 + z1) / 2), Vector3(x1 - x0, 1.6, z1 - z0), 1)
## 看不見的碰撞盒。layer 1 = 牆（擋子彈），2 = 矮物
func block(c: Vector3, size: Vector3, layer := 1, yaw := 0.0, baked := true) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = layer; b.collision_mask = 0; var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = size; s.shape = x; b.add_child(s); b.position = c; b.rotation_degrees.y = yaw; (solid if baked else late).add_child(b); return b
## 沿 z 方向的斜坡（z0 高度 y0 → z1 高度 y1），可選擇畫成階梯
func ramp(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, mat: Material, steps := 0) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var s := CollisionShape3D.new(); var h := ConvexPolygonShape3D.new(); var low := minf(y0, y1) - 1.0
	h.points = PackedVector3Array([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x0, low, z0), Vector3(x1, low, z0), Vector3(x0, low, z1), Vector3(x1, low, z1)]); s.shape = h; b.add_child(s); solid.add_child(b)
	if steps > 0:
		for i in steps: var t := (i + 1.0) / steps; var m := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(x1 - x0, 1.0, absf(z1 - z0) / steps); m.mesh = q; m.material_override = mat; m.position = Vector3((x0 + x1) / 2, lerpf(y0, y1, t) - 0.52, lerpf(z0, z1, (i + 0.5) / steps)); add_child(m)
	else:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var v := [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]; var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0]).normalized(); var o := [0, 1, 2, 0, 2, 3] if n.y < 0 else [0, 2, 1, 0, 3, 2]
		for i in o: st.set_normal(n if n.y > 0 else -n); st.add_vertex(v[i])
		var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; add_child(m)
## 擺放物件；size 非零時加上碰撞盒
func put(path: String, pos: Vector3, yaw := 0.0, size := Vector3.ZERO, layer := 1, scale := 1.0, sway := 0.0) -> MeshInstance3D:
	var m := Kit.make(path, pos, yaw, scale, sway); add_child(m); if size != Vector3.ZERO: block(pos + Vector3(0, size.y / 2, 0), size * Vector3(scale, 1, scale), layer, yaw)
	return m
func glow(pos: Vector3, c: Color, e: float, r: float) -> OmniLight3D: var l := OmniLight3D.new(); l.position = pos; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 0.9; add_child(l); return l
func board_text(pos: Vector3, text: String, yaw := 0.0, size := 0.006, c := Color("3a2630"), serif := true) -> void: var l := Label3D.new(); l.text = text; l.font = UI.serif() if serif else UI.font(); l.font_size = 96; l.pixel_size = size; l.modulate = c; l.outline_size = 0; l.position = pos; l.rotation_degrees.y = yaw; add_child(l)
static func sky(w: Node, ambient: Color, energy: float, sun: Color, sun_e: float, fog: Color, dens: float, rot := Vector3(-52, 32, 0)) -> void:
	var e := WorldEnvironment.new(); var v := Environment.new(); e.environment = v; v.background_mode = Environment.BG_COLOR; v.background_color = fog; v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = ambient; v.ambient_light_energy = energy; v.fog_enabled = dens > 0.0; v.fog_light_color = fog; v.fog_density = dens; v.fog_light_energy = 1.0; v.fog_sky_affect = 0.0; v.glow_enabled = true; v.glow_intensity = 0.35; v.glow_bloom = 0.04; v.glow_hdr_threshold = 1.05; w.add_child(e)
	var d := DirectionalLight3D.new(); d.rotation_degrees = rot; d.light_color = sun; d.light_energy = sun_e; d.shadow_enabled = true; d.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; d.directional_shadow_max_distance = 46.0; d.shadow_bias = 0.06; d.shadow_normal_bias = 1.4; d.shadow_blur = 0.6; w.add_child(d)
## 擋路的結界或大門。打開時呼叫 open(名稱)
func gate(id: String, x0: float, x1: float, z: float, y: float, real := false) -> void:
	var b := block(Vector3((x0 + x1) / 2, y + 2, z), Vector3(x1 - x0, 5, 0.5), 1, 0, false); var nodes: Array = []
	if not real:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(x1 - x0, 2.6); m.mesh = q; var s := ShaderMaterial.new(); s.shader = preload("res://shaders/veil.gdshader"); m.material_override = s; m.position = Vector3((x0 + x1) / 2, y + 1.2, z); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); nodes.append(m)
	gates[id] = {"body": b, "nodes": nodes}
func open(id: String) -> void:
	if not gates.has(id): return
	var g: Dictionary = gates[id]; gates.erase(id); g.body.queue_free()
	for n: Node3D in g.nodes:
		var t := n.create_tween()
		if n.has_meta("swing"): t.tween_property(n, "rotation_degrees:y", n.rotation_degrees.y + n.get_meta("swing"), 1.1).set_trans(Tween.TRANS_SINE)
		else: t.tween_property(n, "scale:y", 0.01, 0.8); t.tween_callback(n.queue_free)

class_name Toon
## 把賽璐璐材質套到 tools/art 輸出的模型上。
const SHADER := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const EYES := preload("res://shaders/eyes.gdshader")

## 載入模型並回傳 { root, mats }。mats 是這個實例專用的材質，可各自閃白或淡出。
static func spawn(model: String) -> Dictionary:
	var root: Node3D = (load("res://assets/models/%s.glb" % model) as PackedScene).instantiate()
	return {"root": root, "mats": dress(root, model)}

static func dress(root: Node, model: String) -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	var cel := ShaderMaterial.new(); cel.shader = SHADER
	cel.set_shader_parameter("palette", load("res://assets/models/%s_palette.png" % model))
	var line := ShaderMaterial.new(); line.shader = OUTLINE; cel.next_pass = line
	mats.append_array([cel, line])
	var eyes: ShaderMaterial
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("Eyes"):
				if eyes == null:
					eyes = ShaderMaterial.new(); eyes.shader = EYES
					eyes.set_shader_parameter("atlas", load("res://assets/models/%s_eyes.png" % model)); mats.append(eyes)
				m.set_surface_override_material(i, eyes)
			else:
				m.set_surface_override_material(i, cel)
	return mats

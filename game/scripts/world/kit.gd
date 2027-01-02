class_name Kit
## 場景套件：從 Town.glb / Agency.glb 取出物件。Kit.make("Town/lamp")
static var _mesh := {}
static var _mat := {}

static func material(pack: String, sway := 0.0, cutout := true) -> ShaderMaterial:
	var key := "%s|%.3f|%s" % [pack, sway, cutout]
	if not _mat.has(key):
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/town.gdshader")
		m.set_shader_parameter("palette", load("res://assets/models/%s_palette.png" % pack)); m.set_shader_parameter("sway", sway); m.set_shader_parameter("cutout", cutout)
		if pack != "Ground":
			var o := ShaderMaterial.new(); o.shader = preload("res://shaders/town_outline.gdshader"); o.set_shader_parameter("sway", sway); o.set_shader_parameter("cutout", cutout); m.next_pass = o
		_mat[key] = m
	return _mat[key]

static func mesh(path: String) -> Mesh:
	if _mesh.is_empty():
		for pack in ["Town", "Agency", "Train"]:
			var root: Node = (load("res://assets/models/%s.glb" % pack) as PackedScene).instantiate()
			for n in root.find_children("*", "MeshInstance3D", true, false): _mesh["%s/%s" % [pack, n.name]] = (n as MeshInstance3D).mesh
			root.free()
	assert(_mesh.has(path), "找不到場景物件 " + path)
	return _mesh[path]

static func make(path: String, pos := Vector3.ZERO, yaw := 0.0, scale := 1.0, sway := 0.0, cutout := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(path); m.position = pos; m.rotation_degrees.y = yaw; m.scale = Vector3.ONE * scale
	m.material_override = material(path.get_slice("/", 0), sway, cutout); m.name = path.get_slice("/", 1)
	return m

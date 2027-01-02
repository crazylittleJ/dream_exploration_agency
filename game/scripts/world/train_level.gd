extends StageKit
## 沒有終點的末班車。往北（-Z）依序是展望車、餐車、貨車、轉車台。列車不動，是外面的星海在後退。
var seats := {}                    ## 段落 → 乘客位置
var case_spots: Array = []         ## 皮箱怪藏身的位置
var bounds := Rect2(-17, -134, 34, 145)      ## 探員不該走出去的範圍，由 dev/pockets.gd 檢查
var middle := Vector3(0, 0, -117.0)
var boss_at := Vector3(0, 0, -123.5)
var speed := 17.0                  ## 列車目前的速度（公尺／秒）
var want_speed := 17.0
var world: Node
var _sea: ShaderMaterial
var _travel := 0.0
var _pass: Array = []              ## 窗外掠過的景物
var _whale: Node3D
var _sway := 0.0

func _car(z0: float, z1: float, floor_: Material, runner := true) -> void:
	floor_rect(-6.2, 6.2, z1, z0, 0, floor_, 8.0)
	if runner: var r := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = Vector3(2.3, 0.03, z0 - z1 - 0.6); r.mesh = q; r.material_override = ground_mat(1, "7c3346", "6c2a3d"); r.position = Vector3(0, 0.016, (z0 + z1) / 2); add_child(r)
	for z in [z0 - 4.0, z1 + 4.0]: put("Train/bogie", Vector3(0, -0.5, z))
func _sides(z0: float, z1: float) -> void:
	var n := int(round((z0 - z1) / 4.0)); for s in [-1, 1]:
		for i in n: put("Train/wall", Vector3(s * 6.2, 0, z0 - 2.0 - i * 4.0), -90.0 * s)
		block(Vector3(s * 6.3, 1.3, (z0 + z1) / 2), Vector3(0.5, 3.0, z0 - z1))
func _end(z: float) -> void:
	put("Train/doorframe", Vector3(0, 0, z)); for s in [-1, 1]:
		for x in [2.76, 4.76]: put("Train/endwall", Vector3(s * x, 0, z))
		block(Vector3(s * 3.95, 1.3, z), Vector3(4.6, 3.0, 0.5))
func _link(z0: float, z1: float) -> void:
	floor_rect(-1.75, 1.75, z1, z0, 0.0, ground_mat(6, "7d84a4", "656b8c"), 4.0); for s in [-1, 1]: put("Train/deckrail", Vector3(s * 1.8, 0, (z0 + z1) / 2), 90, Vector3.ZERO, 1, 1.3); block(Vector3(s * 1.95, 1.2, (z0 + z1) / 2), Vector3(0.3, 2.4, z0 - z1), 2)
func _rails(x: float, z0: float, z1: float) -> void:
	for s in [-1, 1]: for i in int((z0 - z1) / 2.0): put("Train/deckrail", Vector3(s * x, 0, z0 - 1.0 - i * 2.0), 90)
	for s in [-1, 1]: block(Vector3(s * (x + 0.1), 1.2, (z0 + z1) / 2), Vector3(0.3, 2.6, z0 - z1), 2)
func _seat(stage: String, x: float, z: float, taken := true, yaw := 0.0) -> void:
	put("Train/seat", Vector3(x, 0, z), yaw); if taken: seats[stage].append(Vector3(x, 0, z))
## 靠牆的家具用一整塊碰撞盒補到牆邊，才不會留下把人卡住的窄縫。x 是靠走道那一側
func _nook(x: float, z0: float, z1: float) -> void: block(Vector3((x + signf(x) * 6.3) / 2, 0.45, (z0 + z1) / 2), Vector3(6.3 - absf(x), 0.9, absf(z1 - z0)), 2)
func _lamp(p: Vector3, e := 1.35, r := 8.0) -> void: put("Train/pendant", p); glow(p + Vector3(0, -0.3, 0), Color("ffb765"), e, r)

func build() -> void:
	var wood := ground_mat(4, "8a5a44", "70463a"); var plank := ground_mat(4, "7c6a68", "655558"); seats = {"deck": [], "dining": []}
	# ---------------- 展望車 z 10..-16（後半段是露天平台）
	_car(10, -16, wood); _rails(6.0, 10, 2); for i in 6: put("Train/deckrail", Vector3(-5 + i * 2.0, 0, 9.9), 0)
	block(Vector3(0, 1.2, 10.1), Vector3(12.6, 2.6, 0.3), 2); _sides(2, -14); for s in [-1, 1]: block(Vector3(s * 6.3, 1.3, -15), Vector3(0.5, 3.0, 2.2))
	_end(-15.8); for s in [-1, 1]: put("Town/bench", Vector3(s * 4.9, 0, 6.6), -90.0 * s); _nook(s * 4.5, 5.6, 7.6); _lamp(Vector3(s * 3.4, 2.5, 0.0), 1.1, 7.0)
	_seat("deck", -4.3, -3.2); _seat("deck", 4.3, -4.6); _seat("deck", -4.3, -9.4); _seat("deck", 4.3, -11.0); put("Train/luggage", Vector3(4.9, 0, -7.6), -90); _nook(4.6, -8.4, -6.8); put("Train/table", Vector3(-4.6, 0, -6.2)); _nook(-4.1, -6.7, -5.7); for p in seats.deck: _nook(signf(p.x) * 3.5, p.z - 0.45, p.z + 0.45)
	_lamp(Vector3(0, 2.7, -6.0)); _lamp(Vector3(0, 2.7, -12.5), 1.1)
	spawns.deck = [Vector3(-2.5, 0, -14), Vector3(2.5, 0, -14), Vector3(0, 0, -12), Vector3(-4.5, 0, 3), Vector3(4.5, 0, 3)]; gate("deck", -1.5, 1.5, -15.8, 0); _link(-16, -19)
	# ---------------- 餐車 z -19..-49
	_car(-19, -49, wood); _end(-19.2); _sides(-19, -47); for s in [-1, 1]: block(Vector3(s * 6.3, 1.3, -48), Vector3(0.5, 3.0, 2.2))
	_end(-48.8); _seat("dining", -4.4, -24.0); _seat("dining", 4.4, -25.5); _seat("dining", -4.4, -30.6); _seat("dining", 4.4, -32.0); _seat("dining", -4.4, -37.2); _seat("dining", -4.4, -43.8); _seat("dining", 4.4, -44.6)
	for p in seats.dining: put("Train/table", p + Vector3(signf(p.x) * 0.1, 0, 1.6), randf_range(-20, 20)); _nook(signf(p.x) * 3.6, p.z - 0.45, p.z + 2.1)
	put("Train/counter", Vector3(5.1, 0, -38.0), -90); _nook(4.7, -39.7, -36.3); put("Train/luggage", Vector3(5.1, 0, -28.2), -90); _nook(4.8, -29.9, -27.4); put("Train/luggage", Vector3(-5.1, 0, -40.4), 90); _nook(-4.8, -41.8, -39.6)
	case_spots = [Vector3(-2.4, 0, -33.4), Vector3(5.0, 0, -35.2), Vector3(-5.1, 0, -26.8), Vector3(2.6, 0, -41.0), Vector3(-2.8, 0, -46.4), Vector3(3.0, 0, -28.0)]; for i in 4: _lamp(Vector3(0, 2.7, -23.5 - i * 7.0))
	spawns.dining = [Vector3(0, 0, -46.5), Vector3(-2, 0, -46), Vector3(2, 0, -46.5), Vector3(-1.5, 0, -36), Vector3(1.5, 0, -33)]; gate("dining", -1.5, 1.5, -48.8, 0); _link(-49, -52)
	# ---------------- 貨車 z -52..-96（露天，會有橫樑掃過）
	floor_rect(-9.4, 9.4, -96, -52, 0, plank, 8.0); _rails(6.6, -52, -96); for s in [-1, 1]:
		for x in [2.8, 4.8, 6.6]: put("Train/deckrail", Vector3(s * x, 0, -52.1), 0); put("Train/deckrail", Vector3(s * x, 0, -95.9), 0)
		block(Vector3(s * 4.3, 1.2, -52.0), Vector3(4.9, 2.6, 0.3), 2); block(Vector3(s * 4.3, 1.2, -96.0), Vector3(4.9, 2.6, 0.3), 2)
		for i in 6: put(["Train/container", "Train/barrels", "Train/container"][i % 3], Vector3(s * 8.1, 0, -56.0 - i * 7.0 - (2.0 if s > 0 else 0.0)), 90)
	for i in 4: var s := 1 if i % 2 else -1; put("Train/buoy", Vector3(s * 7.1, 0.0, -57.5 - i * 11.0)); glow(Vector3(s * 6.4, 1.3, -57.5 - i * 11.0), Color("ffb765"), 1.4, 8.5)
	for z in [-56.0, -66.0, -76.0, -86.0, -93.0]: put("Train/bogie", Vector3(0, -0.5, z))
	spawns.freight = [Vector3(-5, 0, -92), Vector3(5, 0, -92), Vector3(0, 0, -93), Vector3(-5.2, 0, -74), Vector3(5.2, 0, -74), Vector3(-5, 0, -56.5), Vector3(5, 0, -56.5)]; gate("freight", -1.7, 1.7, -96.1, 0); _link(-96, -101)
	# ---------------- 轉車台
	var disc := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 16.6; cy.bottom_radius = 15.6; cy.height = 1.6; cy.radial_segments = 72; disc.mesh = cy; disc.material_override = ground_mat(3, "8b90a8", "70758f", Vector2(middle.x, middle.z)); disc.position = middle + Vector3(0, -0.8, 0); add_child(disc)
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 16.5; sh.height = 1.6; cs.shape = sh; b.add_child(cs); b.position = disc.position; solid.add_child(b)
	for i in 8: put("Train/track", Vector3(0, 0.01, -103.5 - i * 4.0))
	for i in 46: var a := TAU * i / 46; var q := middle + Vector3(sin(a), 0, cos(a)) * 15.9; if absf(wrapf(a, -PI, PI)) > 0.15: put("Train/deckrail", q, rad_to_deg(a), Vector3.ZERO, 1, 1.1); if i % 2 == 0 or absf(wrapf(a, -PI, PI)) < 0.35: block(q + Vector3(0, 1.3, 0), Vector3(4.6, 2.8, 0.4), 1, rad_to_deg(a))
	for s in [-1, 1]: block(Vector3(s * 3.4, 1.3, -101.4), Vector3(3.2, 2.8, 0.5))
	floor_rect(-4.5, 4.5, -152, -133, 0, ground_mat(6, "70758f", "5b607a")); put("Train/loco", Vector3(0, 0.1, -139.5)); glow(Vector3(0, 3.6, -134.5), Color("ffd08a"), 2.4, 12.0); for i in 6: var a := deg_to_rad(40.0 + i * 56.0); var q := middle + Vector3(sin(a), 0, cos(a)) * 14.2; put("Train/signal" if i % 3 == 0 else "Train/buoy", q, rad_to_deg(a) + 180.0, Vector3(0.5, 2.0, 0.5), 2); glow(q + Vector3(0, 1.6, 0), Color("ffb765"), 1.5, 9.0)
	spawns.table = []; for i in 6: var a := TAU * (i + 0.5) / 6; spawns.table.append(middle + Vector3(sin(a), 0, cos(a)) * 11.5)
	_outside()

func _outside() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(220, 300); m.mesh = p; _sea = ShaderMaterial.new(); _sea.shader = preload("res://shaders/star_sea.gdshader"); m.material_override = _sea; m.position = Vector3(0, -3.4, -60); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 30:
		var s := 1 if i % 2 else -1; var kind: String = ["Train/buoy", "Train/signal", "Train/buoy", "Train/island", "Train/buoy", "Town/torii"][i % 6]; var x := r.randf_range(12.5, 17.0) if kind == "Train/signal" else (r.randf_range(21, 36) if kind == "Train/island" else r.randf_range(12.0, 27.0)); var n := Kit.make(kind, Vector3(s * x, -3.3 if kind != "Train/signal" else -1.5, 0), r.randf_range(-40, 40), r.randf_range(1.0, 1.6), 0.0, false); add_child(n); _pass.append([n, r.randf_range(0, 130), r.randf_range(0.0, TAU), kind == "Train/buoy"])
	_whale = Kit.make("Train/whale", Vector3.ZERO, 180, 1.5, 0.0, false); add_child(_whale)

func _process(dt: float) -> void:
	speed = move_toward(speed, want_speed, dt * 4.0); _travel += speed * dt; _sea.set_shader_parameter("travel", _travel); var f: float = world.rig.focus.z if world and world.rig else 0.0; var T := Time.get_ticks_msec() / 1000.0
	for q in _pass: var n: Node3D = q[0]; n.position.z = f + 34.0 - fposmod(130.0 - q[1] - _travel + f, 130.0); if q[3]: n.position.y = -3.3 + 0.18 * sin(T * 1.4 + q[2])
	var k := fposmod(T * 0.035, 1.0); _whale.position = Vector3(-17.0 - 3.0 * sin(k * TAU), -3.5 + 1.9 * sin(k * TAU * 2.0), f + 30.0 - k * 78.0); _whale.rotation = Vector3(0.28 * cos(k * TAU * 2.0), PI, 0.12 * sin(T))

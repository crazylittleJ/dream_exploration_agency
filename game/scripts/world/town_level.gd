extends StageKit
## 街燈小鎮。往北（-Z）依序是車站前、商店街、河堤與老家、鐘樓廣場。
var lamp_spots := {}               ## 段落 → 街燈位置
var spawns := {}                   ## 段落 → 敵人出現位置
var gates := {}                    ## 名稱 → { body, nodes }
var photo := Vector3(-4.5, 1.2, -88.0)
var boss_at := Vector3(0, 3.0, -124.0)
var middle := Vector3(0, 3.0, -116.0)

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

func build() -> void:
	var cob := ground_mat(0, "94909a", "77737f"); var earth := ground_mat(1, "8a7f86", "776c76"); var grass := ground_mat(2, "4f7a6c", "42695f"); var plaza := ground_mat(3, "9c97a2", "7f7a88", Vector2(middle.x, middle.z)); var stairs := ground_mat(6, "aaa6b2", "928e9c"); var deck := ground_mat(4, "a8704f", "86563f")
	# ---------------- 車站前 z 14..-13
	floor_rect(-14, 14, -13, 15, 0, cob); floor_rect(-40, -14, -20, 24, -0.2, earth); floor_rect(14, 40, -20, 24, -0.2, grass)
	put("Town/station", Vector3(-12.6, 0, 3.5), 90, Vector3(11, 5, 4.4)); board_text(Vector3(-10.10, 2.95, 3.5), "夢見丘", 90, 0.0046); put("Town/train", Vector3(-19.5, -0.2, 3), 90); floor_rect(-22.5, -16.8, -14, 20, -0.15, ground_mat(6, "6f7190", "5b5d7c")); put("Town/mailbox", Vector3(-9.2, 0, -3.6), 90, Vector3(0.6, 1.3, 0.6), 2); put("Town/vending", Vector3(-10.1, 0, -5.4), 90, Vector3(1.0, 1.9, 0.8)); put("Town/vending", Vector3(-10.1, 0, -6.6), 90, Vector3(1.0, 1.9, 0.8)); put("Town/bench", Vector3(-8.8, 0, 8.4), 90, Vector3(1.8, 0.8, 0.6), 2)
	put("Town/house_a", Vector3(12.2, 0, -7), -90, Vector3(5.4, 5, 4.6)); put("Town/house_b", Vector3(12.0, 0, 0.0), -90, Vector3(4.8, 5, 4.4)); put("Town/house_c", Vector3(12.0, 0, 6.8), -90, Vector3(4.4, 4, 4.2)); put("Town/sakura", Vector3(7.6, 0, 9.6), 20, Vector3(0.7, 3, 0.7), 2, 1.15, 0.03); put("Town/sakura", Vector3(-6.4, 0, 12.0), 140, Vector3(0.7, 3, 0.7), 2, 1.0, 0.03); put("Town/kiosk", Vector3(6.4, 0, -11.4), 0, Vector3(2.2, 1.9, 0.4)); put("Town/pole", Vector3(8.6, 0, -11.6), 0, Vector3(0.4, 4, 0.4)); put("Town/pole", Vector3(-7.6, 0, -11.6), 0, Vector3(0.4, 4, 0.4)); put("Town/pots", Vector3(9.3, 0, 4.0), -90, Vector3(1.1, 0.7, 0.4), 2); put("Town/crates", Vector3(9.2, 0, -3.5), -80, Vector3(1.4, 0.9, 0.7), 2)
	for x in [-13.2, 13.2]: block(Vector3(x, 2, 0), Vector3(0.6, 4, 30))
	block(Vector3(0, 2, 14.6), Vector3(28, 4, 0.8)); for i in 7: put("Town/fence", Vector3(-6 + i * 2.0, 0, 14.0), 0)
	for s in [-1, 1]: block(Vector3(s * 10.2, 2, -12.8), Vector3(7.0, 4, 0.8)); put("Town/wall", Vector3(s * 7.9, 0, -12.6), 0); put("Town/wall", Vector3(s * 9.9, 0, -12.6), 0)
	lamp_spots.station = [Vector3(0, 0, -2.5)]; spawns.station = [Vector3(-7, 0, -9.5), Vector3(7, 0, -9), Vector3(8.5, 0, 3), Vector3(-7.5, 0, 9.5), Vector3(4.5, 0, 11), Vector3(0, 0, -10.5)]; gate("station", -6.8, 6.8, -12.8, 0)
	# ---------------- 商店街 z -13..-55
	floor_rect(-7.2, 7.2, -55, -13, 0, cob); for s in [-1, 1]: floor_rect(minf(s * 7.2, s * 30.0), maxf(s * 7.2, s * 30.0), -58, -13, -0.02, earth)
	var shops := ["shop_a", "shop_c", "shop_b", "shop_a", "shop_b", "shop_c"]; var z := -18.5
	for i in 6:
		var left: String = shops[i]; var right: String = shops[(i + 2) % 6]
		if i != 2: put("Town/" + left, Vector3(-9.1, 0, z), 90, Vector3(5.2, 4, 4.2))
		if i != 3: put("Town/" + right, Vector3(9.1, 0, z), -90, Vector3(5.2, 4, 4.2))
		z -= 6.2
	# 兩條小巷（敵人從這裡出現）
	for a in [[-1, -30.9], [1, -37.1]]: var s: int = a[0]; put("Town/crates", Vector3(s * 10.4, 0, a[1] + 1.6), 30, Vector3(1.4, 0.9, 0.7), 2); block(Vector3(s * 13.0, 2, a[1]), Vector3(0.6, 4, 7)); put("Town/wall", Vector3(s * 12.8, 0, a[1] - 1), 90); put("Town/wall", Vector3(s * 12.8, 0, a[1] + 1), 90); put("Town/speaker", Vector3(s * 7.6, 0, a[1] - 2.2), 0, Vector3(0.3, 3, 0.3))
	for i in 5: for s in [-1, 1]: if (i + (0 if s < 0 else 1)) % 2 == 0: put("Town/" + ["pots", "crates", "bench"][(i + s + 1) % 3], Vector3(s * 6.3, 0, -21.6 - i * 6.2), 90.0 * -s, Vector3(1.3, 0.7, 0.6), 2)
	for i in 6: var zz := -17.0 - i * 7.0; for k in 7: var t := k / 6.0; put("Town/lantern", Vector3(lerpf(-6.6, 6.6, t), 4.15 - sin(t * PI) * 0.75, zz), 0, Vector3.ZERO, 1, 0.8 if k % 2 else 1.0)
	for s in [-1, 1]: block(Vector3(s * 10.5, 2, -54.6), Vector3(7.0, 4, 0.8)); put("Town/wall", Vector3(s * 7.9, 0, -54.4), 0); put("Town/wall", Vector3(s * 9.9, 0, -54.4), 0); block(Vector3(s * 7.5, 2, -15.0), Vector3(1.0, 4, 4.4))
	lamp_spots.street = [Vector3(-4.3, 0, -20.5), Vector3(4.3, 0, -28.5), Vector3(-4.3, 0, -38.5), Vector3(4.3, 0, -47.0)]; spawns.street = [Vector3(-10.2, 0, -31.5), Vector3(10.2, 0, -37.5), Vector3(-3, 0, -52.5), Vector3(3, 0, -52.5), Vector3(-10, 0, -32.5), Vector3(10, 0, -36.5), Vector3(0, 0, -53)]; gate("street", -6.8, 6.8, -54.6, 0)
	# ---------------- 河堤 z -55..-82，北岸高 1.2
	floor_rect(-26, 26, -66, -55, 0, grass); floor_rect(-3.4, 3.4, -65.9, -55, 0.02, cob); var w := MeshInstance3D.new(); var wp := PlaneMesh.new(); wp.size = Vector2(80, 9.2); w.mesh = wp; var wm := ShaderMaterial.new(); wm.shader = preload("res://shaders/water.gdshader"); w.material_override = wm; w.position = Vector3(0, -1.0, -70.0); add_child(w); block(Vector3(0, -2.2, -70), Vector3(80, 1, 9))
	ramp(-3.0, 3.0, -65.6, -74.2, 0.02, 1.2, deck)
	for s in [-1, 1]:
		for i in 5: var rz := -66.2 - i * 1.9; put("Town/rail", Vector3(s * 3.0, lerpf(0.02, 1.2, (i * 1.9 + 0.6) / 8.6), rz), 90)
		block(Vector3(s * 3.15, 1.2, -69.9), Vector3(0.3, 2.4, 8.8), 2); block(Vector3(s * 14.6, 0.8, -65.8), Vector3(22.8, 1.6, 0.5), 2); block(Vector3(s * 14.6, 2.0, -74.4), Vector3(22.8, 1.6, 0.5), 2)
		for i in 10: put("Town/rail", Vector3(s * (4.3 + i * 2.0), 0, -65.8), 0); put("Town/rail", Vector3(s * (4.3 + i * 2.0), 1.2, -74.5), 0)
		block(Vector3(s * 25.5, 2, -68), Vector3(0.8, 6, 30)); put("Town/sakura", Vector3(s * 9, 0, -60), 40 * s, Vector3(0.7, 3, 0.7), 2, 1.1, 0.03); put("Town/sakura", Vector3(s * 19, 0, -58.5), 100 * s, Vector3(0.7, 3, 0.7), 2, 1.25, 0.03); put("Town/tree", Vector3(s * 23.5, 0, -62.5), 10, Vector3.ZERO, 1, 1.3, 0.03); put("Town/bench", Vector3(s * 6.5, 0, -57.6), 0, Vector3(1.8, 0.8, 0.6), 2); put("Town/bush", Vector3(s * 14, 0, -57.2), 0, Vector3(1.4, 0.7, 1.0), 2, 1.2); put("Town/house_%s" % ("b" if s < 0 else "a"), Vector3(s * 16, 0, -52.6), 180); put("Town/house_c", Vector3(s * 23, 0, -52.8), 180)
	floor_rect(-26, 26, -82.2, -74.2, 1.2, earth); floor_rect(-26, 26, -96, -82.2, 1.2, grass); block(Vector3(0, 2, -55.0), Vector3(0.1, 0.1, 0.1))
	for s in [-1, 1]: block(Vector3(s * 18.9, 2, -54.9), Vector3(24, 4, 0.6)); put("Town/torii" if s < 0 else "Town/kiosk", Vector3(s * 22.6, 1.2, -80.6), 0 if s > 0 else 0, Vector3.ZERO if s < 0 else Vector3(2.2, 1.9, 0.4)); put("Town/toro", Vector3(s * 12.2, 1.2, -80.9), 0, Vector3(0.6, 1.6, 0.6), 2); put("Town/speaker", Vector3(s * 8.0, 1.2, -81.2), 0, Vector3(0.3, 3, 0.3)); block(Vector3(s * 25.5, 3, -84), Vector3(0.8, 6, 24))
	# 老家：圍牆、大門、院子
	for s in [-1, 1]: for i in 12: put("Town/wall", Vector3(s * (2.7 + i * 2.0), 1.2, -82.4), 0)
	for s in [-1, 1]: block(Vector3(s * 13.9, 3, -82.4), Vector3(24.2, 4, 0.5))
	put("Town/gate", Vector3(0, 1.2, -82.4)); gate("home", -1.7, 1.7, -82.4, 1.2, true); for s in [-1, 1]: var d := Node3D.new(); d.position = Vector3(s * 1.32, 1.2, -82.4); var leaf := Kit.make("Town/gate_door", Vector3(-s * 0.66, 0, 0), 0 if s > 0 else 180); d.add_child(leaf); d.set_meta("swing", 100.0 * s); add_child(d); gates.home.nodes.append(d)
	put("Town/home", Vector3(-9.5, 1.2, -91.5), 0, Vector3(8.6, 5, 5.4)); put("Town/sakura", Vector3(8.5, 1.2, -86.5), 60, Vector3(0.7, 3, 0.7), 2, 1.3, 0.03); put("Town/toro", Vector3(3.6, 1.2, -85.4), 0, Vector3(0.6, 1.6, 0.6), 2); put("Town/rock", Vector3(5.2, 1.2, -85.2), 30, Vector3(1.1, 0.7, 0.9), 2); put("Town/bush", Vector3(-3.5, 1.2, -93.6), 0, Vector3(1.4, 0.7, 1.0), 2); put("Town/pots", Vector3(-12.8, 1.2, -88.2), 0, Vector3(1.1, 0.7, 0.4), 2); put("Town/frame", photo, 0, Vector3(1.3, 1.2, 0.5), 2); floor_rect(-1.6, 1.6, -96, -82.3, 1.215, ground_mat(0, "a6a7c0", "8c8dac"))
	for s in [-1, 1]: block(Vector3(s * 14.4, 3, -89.5), Vector3(0.6, 4, 14)); for i in 7: put("Town/wall", Vector3(s * 14.4, 1.2, -83.5 - i * 2.0), 90)
	for s in [-1, 1]: block(Vector3(s * 9.2, 3, -95.6), Vector3(12.0, 4, 0.6)); for i in 6: put("Town/wall", Vector3(s * (4.2 + i * 2.0), 1.2, -95.6), 0)
	lamp_spots.river = [Vector3(-17.5, 1.2, -78.0), Vector3(17.5, 1.2, -78.0)]; spawns.river = [Vector3(-10, 1.2, -79), Vector3(10, 1.2, -79), Vector3(-22, 1.2, -77), Vector3(22, 1.2, -77), Vector3(-5, 1.2, -80), Vector3(5, 1.2, -80), Vector3(-15, 0, -60), Vector3(15, 0, -60)]; spawns.yard = [Vector3(5.5, 1.2, -91), Vector3(-2.5, 1.2, -90.5), Vector3(10, 1.2, -90), Vector3(8, 1.2, -93.5), Vector3(-11, 1.2, -86.5), Vector3(2.5, 1.2, -93)]; gate("river", -3.2, 3.2, -95.6, 1.2)
	# ---------------- 鐘樓廣場 中心 (0, 3, -116)
	ramp(-3.2, 3.2, -95.8, -101.6, 1.2, 3.0, stairs, 9); for s in [-1, 1]: block(Vector3(s * 3.5, 3.5, -98.7), Vector3(0.6, 4, 6.4)); floor_rect(minf(s * 3.2, s * 20), maxf(s * 3.2, s * 20), -101.6, -96, 2.2, grass)
	floor_rect(-20, 20, -136, -101.6, 3.0, plaza, 8.0); put("Town/tower", Vector3(0, 3.0, -133.0), 0, Vector3(6.2, 12, 6.2))
	for i in 28: var a := TAU * i / 28; var q := middle + Vector3(sin(a), 0, cos(a)) * 15.4; if absf(a) > 0.24 and absf(a - TAU) > 0.24: block(q + Vector3(0, 2, 0), Vector3(3.7, 4, 0.5), 1, rad_to_deg(a)); put("Town/fence", q, rad_to_deg(a), Vector3.ZERO, 1, 1.25); if i % 4 == 2 and absf(a - PI) > 0.5: put("Town/sakura", middle + Vector3(sin(a), 0, cos(a)) * 17.6, i * 40, Vector3.ZERO, 1, 1.3, 0.03)
	var L: Array = []; for a in [50, 130, -50, -130, 90, -90]: L.append(middle + Vector3(sin(deg_to_rad(a)), 0, cos(deg_to_rad(a))) * 10.6)
	lamp_spots.tower = L; spawns.tower = [middle + Vector3(9, 0, -7), middle + Vector3(-9, 0, -7), middle + Vector3(11, 0, 3), middle + Vector3(-11, 0, 3), middle + Vector3(6, 0, 10), middle + Vector3(-6, 0, 10)]
	for s in [-1, 1]: block(Vector3(s * 4.9, 5.0, -101.5), Vector3(3.2, 4, 0.6)); put("Town/fence", Vector3(s * 4.6, 3.0, -101.5), 0, Vector3.ZERO, 1, 1.25)
	# 遠景
	for i in 9: put("Town/house_%s" % ["a", "b", "c"][i % 3], Vector3(-34 + i * 8.6, 0, 24), 180)
	for i in 5: put("Town/tree", Vector3(24 + (i % 2) * 5, -0.2, -14 + i * 7), i * 50, Vector3.ZERO, 1, 1.4, 0.02); put("Town/house_%s" % ["b", "c", "a"][i % 3], Vector3(18.5, -0.2, -12 + i * 6.5), 90); put("Town/house_%s" % ["a", "b", "c"][i % 3], Vector3(-17.5 - (i % 2), 0, -20 - i * 7.5), 90); put("Town/house_%s" % ["c", "a", "b"][i % 3], Vector3(17.5 + (i % 2), 0, -20 - i * 7.5), -90)

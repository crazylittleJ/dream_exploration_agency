extends RefCounted
## 找出場景裡的死角：人擠得進去（被撞或閃避時）卻走不出來的窄縫。由 observer 的 --do=pockets 呼叫。
const STEP := 0.15
const BODY := 0.357                ## 探員的碰撞半徑（0.42 × 0.85）
const THIN := 0.25                 ## 擠壓時大約能塞進的半徑
static func scan(w: Node) -> void:
	var level = w.get("level"); if level: for g in level.gates.keys(): level.open(g)
	for i in 90: await w.get_tree().physics_frame
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state; var from: Vector3 = w.spawn; var wide := {}; _flood(sp, {Vector2i(roundi(from.x / STEP), roundi(from.z / STEP)): from.y}, BODY, wide); var all_ := wide.duplicate(); _flood(sp, wide, THIN, all_)
	var spots: Array = []; var n := 0; var r := 3
	for c: Vector2i in all_:
		if wide.has(c): continue
		var near := false
		for x in range(-r, r + 1): for z in range(-r, r + 1): if Vector2(x, z).length() * STEP <= 0.36 and wide.has(c + Vector2i(x, z)): near = true
		if near: continue
		n += 1; var p := Vector3(c.x * STEP, all_[c], c.y * STEP); if spots.all(func(q): return Vector2(q.x - p.x, q.z - p.z).length() > 1.2): spots.append(p.snapped(Vector3.ONE * 0.1))
	# 走得到、但敵人的路徑到不了的地方（會變成無敵死角）
	var off: Array = []; var m := 0
	if w._nav.is_valid():
		for c: Vector2i in wide:
			var p := Vector3(c.x * STEP, wide[c], c.y * STEP); var q := NavigationServer3D.map_get_closest_point(w._nav, p); if Vector2(p.x - q.x, p.z - q.z).length() < 1.3: continue      # 近戰敵人的攻擊距離約 1.7
			m += 1; if off.all(func(o): return o.distance_to(p) > 2.5): off.append(p.snapped(Vector3.ONE * 0.1))
	var lo := Vector2i(99999, 99999); var hi := -lo; for c: Vector2i in wide: lo = lo.min(c); hi = hi.max(c)
	print("  walkable x %.1f..%.1f  z %.1f..%.1f" % [lo.x * STEP, hi.x * STEP, lo.y * STEP, hi.y * STEP])
	if level and level.get("bounds") != null: var leak := _leak(sp, from, level.bounds); if not leak.is_empty(): print("  LEAK ", leak.slice(-14)); n += 1
	print("POCKETS %s reach=%d bad=%d %s safe_from_enemies=%d %s" % [w.get("code") if w.get("code") != null else Game.place, wide.size(), n, spots, m, off.slice(0, 30)]); w.get_tree().quit(1 if n + m else 0)
## 從起點走到 bounds 外面的最短路線，用來找出牆壁的破口
static func _leak(sp: PhysicsDirectSpaceState3D, from: Vector3, b: Rect2) -> Array:
	var s := CapsuleShape3D.new(); s.radius = BODY; s.height = 1.5; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 3
	var c0 := Vector2i(roundi(from.x / STEP), roundi(from.z / STEP)); var todo: Array = [c0]; var par := {c0: [c0, from.y]}; var i := 0
	while i < todo.size():
		var c: Vector2i = todo[i]; i += 1; var y: float = par[c][1]
		if not b.has_point(Vector2(c) * STEP):
			var r: Array = []; while c != c0: r.append((Vector3(c.x, 0, c.y) * STEP).snapped(Vector3.ONE * 0.1)); for k in 8: c = par[c][0]
			r.reverse(); return r
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e: Vector2i = c + d; if par.has(e): continue
			var p := Vector3(e.x * STEP, y, e.y * STEP); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.35, 0), p - Vector3(0, 0.5, 0), 1)); if hit.is_empty(): continue
			q.transform = Transform3D(Basis(), Vector3(p.x, hit.position.y + 0.78 + BODY * 0.35, p.z)); if sp.intersect_shape(q, 1).is_empty(): par[e] = [c, hit.position.y]; todo.append(e)
	return []
static func _flood(sp: PhysicsDirectSpaceState3D, start: Dictionary, radius: float, seen: Dictionary) -> void:
	var todo: Array = start.keys(); for c in todo: seen[c] = start[c]
	var s := CapsuleShape3D.new(); s.radius = radius; s.height = 1.5; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 3
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back(); var y: float = seen[c]
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var e: Vector2i = c + d; if seen.has(e): continue
			var p := Vector3(e.x * STEP, y, e.y * STEP); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.35, 0), p - Vector3(0, 0.5, 0), 1)); if hit.is_empty(): continue
			q.transform = Transform3D(Basis(), Vector3(p.x, hit.position.y + 0.78 + radius * 0.35, p.z)); if sp.intersect_shape(q, 1).is_empty(): seen[e] = hit.position.y; todo.append(e)

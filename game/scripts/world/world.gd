extends Node3D
## 事務所與任務的共同基礎：角色、快照、鏡頭、互動。
const RATE := 1.0 / 20.0
const Inp := preload("res://scripts/world/player_input.gd")
var data := {}
var units := {}                   ## uid → Unit（探員用 peer id，敵人用負數）
var local: Avatar
var input: Node
var rig: Node3D
var combat: Combat
var hud: Control
var lamps: Array = []
var frozen := false               ## 過場中，不能動
var peaceful := false             ## 事務所：不能出招
var cheering := false
var using := false                ## 正在按住互動，而且旁邊有東西可以互動
var friendly_fire := true
var clock := 0.0                  ## 進入場景後的遊戲時間
var assist := 0                   ## 重來的次數：每次讓探員少受 13% 傷害，最多三次
var dangers: Array = []           ## 目前的攻擊預警 [中心, 半徑, 面向, 半角, 結束時間]
var spawn := Vector3.ZERO
var _tick := 0.0
var _eid := 0
var _nav: RID
var level: Node3D

func _ready() -> void:
	rig = preload("res://scripts/world/camera_rig.gd").new(); rig.world = self; add_child(rig); combat = Combat.new(); combat.world = self; add_child(combat)
	input = (load("res://dev/bot.gd") if Game.bot != "" else Inp).new(); input.world = self; add_child(input); friendly_fire = Prefs.friendly_fire if Net.is_host() else bool(data.get("ff", true))
	var layer := CanvasLayer.new(); add_child(layer); hud = preload("res://scripts/ui/hud.gd").new(); hud.world = self; layer.add_child(hud)
	build(); Net.roster_changed.connect(_sync_avatars); _sync_avatars(); if local: rig.snap(local.global_position)
func build() -> void: pass

# ------------------------------------------------------------------ 角色
func _sync_avatars() -> void:
	if not is_inside_tree(): return
	for id in Net.roster:
		var c: Dictionary = Net.roster[id]
		if not units.has(id):
			var a := Avatar.new(); a.uid = id; a.world = self; a.mine = id == Net.my_id(); a.dress(c.agent); a.position = spawn_point(Net.roster.keys().find(id)); a.net_pos = a.position; a.facing = PI; units[id] = a; add_child(a); if a.mine: local = a
		var u: Avatar = units[id]; if u.agent != c.agent: u.dress(c.agent); Fx.burst(self, u.center(), u.info.color, 24, 4.0, 0.22, 0.6)
		u.set_skills(c.skills)
	for id in units.keys(): if id > 0 and not Net.roster.has(id): Fx.burst(self, units[id].center(), Color("8fe3ff"), 20, 3.0, 0.2, 0.6); units[id].queue_free(); units.erase(id)
func spawn_point(i: int) -> Vector3: return spawn + Vector3([0.0, 1.5, -1.5, 3.0][i % 4], 0.1, [0.0, 0.8, 0.8, 0.0][i % 4])
func agents() -> Array: return units.values().filter(func(u): return u is Avatar)
func enemies() -> Array: return units.values().filter(func(u): return u is Enemy)
func minions() -> int: return enemies().filter(func(e): return e.kind != "keeper").size()
func nearest_enemy(p: Vector3, r: float, dir := Vector3.ZERO, cone := -1.0) -> Unit:
	var best: Unit = null
	for e in enemies(): var d := Combat.flat(e, p); if d < r and e.hp > 0.0 and (cone < 0.0 or Combat.dir_to(p, e).dot(dir) > cone): r = d; best = e
	return best
func peer_ready(_id: int) -> void: pass
func peer_left(_id: int, n: String) -> void: Net.tell("toast", ["%s 離開了夢境" % n])
func menu_open() -> bool: return hud != null and hud.blocking()
func use_pressed() -> void: pass
func safe_spot() -> Vector3: return spawn + Vector3(0, 0.5, 0)

# ------------------------------------------------------------------ 空間查詢
func ground_y(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 2.2, p.z), Vector3(p.x, p.y - 6.0, p.z), 1); var h := get_world_3d().direct_space_state.intersect_ray(q); return h.position.y if h else p.y
func wall_hit(a: Vector3, dir: Vector3, dist: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * dist, 1); var h := get_world_3d().direct_space_state.intersect_ray(q); return h.position if h and h.normal.y < 0.6 else a + dir * dist
func clear_line(a: Vector3, b: Vector3) -> bool: var q := PhysicsRayQueryParameters3D.create(a, b, 1); return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func in_light(p: Vector3) -> bool:
	for l in lamps: if l.lit and Combat.flat3(l.global_position - p) < l.RADIUS and absf(l.global_position.y - p.y) < 2.5: return true
	return false
func nearest_lamp(p: Vector3, lit: bool) -> Node:
	var best: Node = null; var bd := 1e9
	for l in lamps: if l.lit == lit and l.visible and not (lit and l.locked): var d := Combat.flat3(l.global_position - p); if d < bd: bd = d; best = l
	return best
func separation(e: Unit) -> Vector3:
	var v := Vector3.ZERO
	for o in units.values(): if o != e and o.hp > 0.0: var d: Vector3 = e.global_position - o.global_position; d.y = 0; var r: float = e.radius + o.radius + (0.25 if o.team == 1 else 0.0); var l := d.length(); if l < r: v += (d / l if l > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5)) * (1.0 - l / r) * 2.0
	return v
func find_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var p := NavigationServer3D.map_get_path(_nav, a, b, true) if _nav.is_valid() else PackedVector3Array(); return p if p.size() > 1 else PackedVector3Array([a, b])
## 依碰撞體烘焙導航網格。
func bake_nav(root: Node) -> void:
	var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_collision_mask = 3; nm.agent_radius = 0.5; nm.agent_height = 1.6; nm.agent_max_climb = 0.4; nm.agent_max_slope = 46.0; nm.cell_size = 0.25; nm.cell_height = 0.2
	var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(nm, src, root); NavigationServer3D.bake_from_source_geometry_data(nm, src)
	_nav = NavigationServer3D.map_create(); NavigationServer3D.map_set_cell_size(_nav, 0.25); NavigationServer3D.map_set_cell_height(_nav, 0.2); NavigationServer3D.map_set_active(_nav, true); var r := NavigationServer3D.region_create(); NavigationServer3D.region_set_map(r, _nav); NavigationServer3D.region_set_navigation_mesh(r, nm); NavigationServer3D.map_force_update(_nav); tree_exiting.connect(func(): NavigationServer3D.free_rid(r); NavigationServer3D.free_rid(_nav))

# ------------------------------------------------------------------ 快照：每秒 20 次
func _physics_process(dt: float) -> void:
	clock += dt
	if Net.mode == Net.Mode.NONE: return
	if Net.is_host(): for a: Avatar in agents(): a.host_tick(dt); _interact(a, dt)
	_tick += dt
	if _tick >= RATE:
		_tick = fmod(_tick, RATE)
		if Net.is_host(): Net.send_snapshot(_pack())
		elif local: var b := StreamPeerBuffer.new(); _put_pos(b, local.global_position); b.put_u8(int(wrapf(local.facing, 0, TAU) / TAU * 255)); b.put_8(clampi(int(local.velocity.x * 8), -127, 127)); b.put_8(clampi(int(local.velocity.z * 8), -127, 127)); b.put_u8(1 if local.wants_use else 0); Net.send_state(b.data_array)
static func _put_pos(b: StreamPeerBuffer, p: Vector3) -> void: for v in [p.x, p.y, p.z]: b.put_16(clampi(int(round(v * 100)), -32000, 32000))
static func _get_pos(b: StreamPeerBuffer) -> Vector3: return Vector3(b.get_16(), b.get_16(), b.get_16()) / 100.0
func recv_state(id: int, raw: PackedByteArray) -> void:
	var a: Avatar = units.get(id); if a == null or raw.size() != 10: return
	var b := StreamPeerBuffer.new(); b.data_array = raw; a.net_pos = _get_pos(b); var f := b.get_u8() / 255.0 * TAU; a.net_vel = Vector3(b.get_8(), 0, b.get_8()) / 8.0; a.wants_use = b.get_u8() == 1; if a.alive(): a.facing = f
func _pack() -> PackedByteArray:
	var b := StreamPeerBuffer.new(); var A := agents(); var E := enemies(); b.put_u8(A.size())
	for a: Avatar in A: b.put_32(a.uid); _put_pos(b, a.net_pos); b.put_u8(int(wrapf(a.facing, 0, TAU) / TAU * 255)); b.put_8(clampi(int(a.net_vel.x * 8), -127, 127)); b.put_8(clampi(int(a.net_vel.z * 8), -127, 127)); b.put_u16(a.flags); b.put_u8(ceili(a.hp / a.max_hp * 255)); b.put_u8(int(a.energy * 2.55)); b.put_u8(int(clampf(a.bleed, 0, 1) * 255)); b.put_u8(int(clampf(a.saving, 0, 1) * 255))
	b.put_u8(E.size())
	for e: Enemy in E: b.put_u16(-e.uid); b.put_u8(Enemy.KINDS.find(e.kind)); _put_pos(b, e.global_position); b.put_u8(int(wrapf(e.facing, 0, TAU) / TAU * 255)); b.put_8(clampi(int(e.velocity.x * 8), -127, 127)); b.put_8(clampi(int(e.velocity.z * 8), -127, 127)); b.put_u8(e.flags & 127); b.put_u8(ceili(e.hp / e.max_hp * 255)); b.put_u8(e.state)
	b.put_u8(lamps.size()); for l in lamps: b.put_u8(int(clampf(l.level, 0, 1) * 254) | 0); b.put_u8(1 if l.lit else 0)
	b.put_u8(int(clampf(meter(), 0, 1) * 255)); return b.data_array
func meter() -> float: return 0.0
func set_meter(_v: float) -> void: pass
func recv_snapshot(raw: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new(); b.data_array = raw
	for i in b.get_u8():
		var id := b.get_32(); var p := _get_pos(b); var f := b.get_u8() / 255.0 * TAU; var v := Vector3(b.get_8(), 0, b.get_8()) / 8.0; var fl := b.get_u16(); var h := b.get_u8() / 255.0; var en := b.get_u8() / 2.55; var bl := b.get_u8() / 255.0; var sv := b.get_u8() / 255.0; var a: Avatar = units.get(id); if a == null: continue
		a.flags = fl; a.hp = h * a.max_hp; a.bleed = bl; a.saving = sv; a.energy = en if absf(en - a.energy) > 14.0 or not a.mine else lerpf(a.energy, en, 0.2)
		if not a.mine: a.net_pos = p; a.net_vel = v; a.facing = f
	var seen := {}
	for i in b.get_u8():
		var id := -b.get_u16(); var k := b.get_u8(); var p := _get_pos(b); var f := b.get_u8() / 255.0 * TAU; var v := Vector3(b.get_8(), 0, b.get_8()) / 8.0; var fl := b.get_u8(); var h := b.get_u8() / 255.0; var st := b.get_u8(); seen[id] = true
		var e: Enemy = units.get(id); if e == null: e = _make_enemy(id, Enemy.KINDS[k], p)
		e.net_pos = p; e.net_vel = v; e.facing = f; e.flags = fl; e.hp = h * e.max_hp; if e.state != st: e.set_state(st)
	for id in units.keys(): if id < 0 and not seen.has(id): units[id].vanish(); units.erase(id)
	for i in b.get_u8(): var v := b.get_u8() / 254.0; var l := b.get_u8() == 1; if i < lamps.size(): lamps[i].apply(l, v)
	set_meter(b.get_u8() / 255.0)
func _make_enemy(id: int, kind: String, p: Vector3) -> Enemy:
	var e := Enemy.new(); e.uid = id; e.world = self; e.setup(kind); e.position = p; e.net_pos = p; units[id] = e; add_child(e); return e
func spawn_enemy(kind: String, p: Vector3) -> Enemy:
	_eid -= 1; p.y = ground_y(p); var e := _make_enemy(_eid, kind, p); var n := Net.count() - 1; e.max_hp *= 1.0 + n * (EnemyDB.BOSS_HP_PER_PLAYER if kind == "keeper" else EnemyDB.HP_PER_PLAYER); e.hp = e.max_hp; return e

# ------------------------------------------------------------------ 出招的請求與廣播
func req_cast(id: int, slot: Variant, dir: Variant, target: Variant, at: Variant) -> void:
	var a: Avatar = units.get(id); if a == null or not (slot is int and dir is Vector3 and target is Vector3 and at is Vector3) or slot < 0 or slot >= a.skills.size() or not dir.is_finite() or not target.is_finite() or dir.length() < 0.1: return
	var s: Dictionary = SkillDB.ALL[a.skills[slot]]; if not a.alive() or a.has(Unit.STUN) or frozen or peaceful: return
	if not a.mine: if a.cds.get(a.skills[slot], 0.0) > 0.12 + s.cd * 0.1 or a.energy < s.cost - 6.0: return
	if not a.mine: a.cds[a.skills[slot]] = s.cd; a.energy = maxf(a.energy - s.cost, 0.0); if s.get("reset", false): a.cds["pierce"] = 0.0
	dir.y = 0; dir = dir.normalized(); if s.has("spread"): dir = dir.rotated(Vector3.UP, deg_to_rad(randf_range(-s.spread, s.spread)))
	if Combat.flat3(target - a.global_position) > s.get("range", 0.0) + 2.5: target = a.global_position
	if Combat.flat3(at - a.net_pos) < 2.5 and not a.mine: a.global_position = at; a.net_pos = at
	Net.tell("cast", [id, a.skills[slot], dir, target, combat.next_pid()])
func net_cast(uid: int, id: String, dir: Vector3, target: Vector3, pid: int) -> void:
	var u: Unit = units.get(uid); if u == null: return
	if u is Avatar and not u.mine: u.start_cast(id, dir); u.facing = atan2(dir.x, dir.z)
	combat.perform(u, id, dir, target, pid)
func req_dash(id: int) -> void: if units.has(id): Net.tell("dash", [id])
func net_dash(uid: int) -> void: var u: Unit = units.get(uid); if u is Avatar and not u.mine: u.act("Dash"); if u: Fx.burst(self, u.global_position + Vector3(0, 0.3, 0), u.info.color, 8, 2.0, 0.18, 0.35)
func enemy_cast(e: Enemy, id: String, dir: Vector3, target: Vector3) -> void: Net.tell("cast", [e.uid, id, dir, target, combat.next_pid()])
func net_bolt_end(pid: int, p: Vector3, bang: bool) -> void: if combat.bolts.has(pid): combat.bolts[pid].finish(p, bang)
func net_lightning(pts: Array) -> void: for i in pts.size() - 1: Fx.lightning(self, pts[i], pts[i + 1], Damage.COLORS[Damage.NATURE]); Fx.burst(self, pts[i + 1], Damage.COLORS[Damage.NATURE], 6, 2.5, 0.16, 0.3)
func net_boom(p: Vector3, r: float, c: Color) -> void: Fx.disc(self, p, r * 1.2, "shock", c, 0.4); Fx.burst(self, p + Vector3(0, 0.8, 0), c, 22, 6.0, 0.34, 0.5); Sfx.at("boom", p, -7.0); shake(0.2, p)
func net_blocked(uid: int) -> void: var u: Unit = units.get(uid); if u: Fx.text(self, u.center() + Vector3(0, 1, 0), "擋下", Color("bcd4ff")); Sfx.at("guard", u.global_position, -6.0, 1.3)
func shake(v: float, at: Vector3) -> void: if local: rig.trauma = minf(rig.trauma + v * clampf(1.3 - Combat.flat(local, at) / 14.0, 0.0, 1.0), 1.0)
func warn(e: Enemy) -> void: Net.tell("warn", [e.uid, "glint", 0.0, 0.0, 0.0])
func warn_shape(e: Enemy, shape: String, r: float, angle: float, t: float) -> void: Net.tell("warn", [e.uid, shape, r, angle, t])
func net_warn(uid: int, shape: String, r: float, angle: float, t: float) -> void:
	var e: Unit = units.get(uid); if e == null: return
	if shape == "glint": Fx.text(self, e.center() + Vector3(0, e.height * 0.6, 0), "！", Color("ff7a88"), 40); return
	dangers = dangers.filter(func(d): return d[4] > clock); dangers.append([e.global_position, r, e.facing, deg_to_rad(angle / 2) if shape == "cone" else PI, clock + t])
	var m := Fx.disc(self, e.global_position, r, "warn" if shape == "circle" else "cone", Color("ff5468"), t, e.facing, deg_to_rad(angle / 2)); m.position.y += 0.03; Sfx.at("warn", e.global_position, -6.0)

# ------------------------------------------------------------------ 房主：事件
func on_hurt(u: Unit, d: float, _type: String, src: int, quiet: bool) -> void:
	_stat(src, "damage", d if u.team == 1 else 0.0); if u.team == 0 and src > 0 and src != u.uid: _stat(src, "oops", d)
	if not quiet: Net.tell("hurt", [u.uid, d >= 30.0])
	elif u.has(Unit.BURN) and randf() < 0.05: Net.tell("hurt", [u.uid, false])
func net_hurt(uid: int, heavy: bool) -> void:
	var u: Unit = units.get(uid); if u == null: return
	u.flash(Color.WHITE if u.team == 1 else Color("ff5a5a"), 0.9 if heavy else 0.6)
	if u.team == 1: Sfx.at("hit", u.global_position, -9.0 if heavy else -15.0, randf_range(0.85, 1.2)); Fx.burst(self, u.center(), Color("b79cff"), 7 if heavy else 3, 3.0, 0.16, 0.35)
	elif u == local: Sfx.play("ouch", -7.0, randf_range(0.95, 1.05)); rig.trauma = minf(rig.trauma + 0.25, 0.8); hud.hurt_flash()
func on_heal(u: Unit, o: Unit, v: float) -> void: _stat(u.uid, "heal", v); if randf() < v * 0.12: Net.tell("healed", [o.uid])
func net_healed(uid: int) -> void: var u: Unit = units.get(uid); if u: Fx.burst(self, u.center(), Color("a8ffb8"), 5, 1.6, 0.2, 0.6)
func on_kill(e: Enemy, src: int) -> void: _stat(src, "kills", 1); units.erase(e.uid); Net.tell("kill", [e.uid]); e.vanish()
func net_kill(uid: int) -> void: if units.has(uid): units[uid].vanish(); units.erase(uid)
func on_down(_a: Avatar) -> void: pass
func on_away(_a: Avatar) -> void: pass
func respawn(_a: Avatar) -> void: pass
func lamp_changed(_l: Node, _who: int) -> void: pass
func _stat(id: int, k: String, v: float) -> void: if Net.roster.has(id) and v > 0.0: Net.roster[id].stats[k] = Net.roster[id].stats.get(k, 0.0) + v
## 按住互動：救援隊友或點燈
func _interact(a: Avatar, dt: float) -> void:
	a.flags &= ~Unit.INTERACT; if not a.wants_use or not a.alive(): return
	for o: Avatar in agents():
		if o != a and o.has(Unit.DOWN) and Combat.flat(o, a.global_position) < 2.0: a.flags |= Unit.INTERACT; o.saving += dt / Avatar.REVIVE; if o.saving >= 1.0: o.revive(0.45); _stat(a.uid, "revives", 1); Net.tell("revived", [o.uid])
		if a.has(Unit.INTERACT): return
	var l := _usable_lamp(a); if l: a.flags |= Unit.INTERACT; l.kindle(dt / l.KINDLE, a.uid)
func _usable_lamp(a: Avatar) -> Node:
	for l in lamps: if not l.lit and l.visible and Combat.flat3(l.global_position - a.global_position) < 2.0: return l
	return null
func net_revived(uid: int) -> void: var u: Unit = units.get(uid); if u: Fx.disc(self, u.global_position, 2.0, "shock", Color("a8ffb8"), 0.6); Fx.burst(self, u.center(), Color("a8ffb8"), 26, 4.0, 0.25, 0.7); Sfx.at("revive", u.global_position)
func net_toast(s: String) -> void: hud.toast(s)
func hint(s: String) -> void: hud.toast(s)
func _process(_dt: float) -> void:
	if Net.is_host(): for o: Avatar in agents(): if o.has(Unit.DOWN) and not agents().any(func(a): return a.has(Unit.INTERACT) and a != o and Combat.flat(o, a.global_position) < 2.2): o.saving = maxf(o.saving - _dt * 0.5, 0.0)
	using = local != null and local.alive() and (_usable_lamp(local) != null or agents().any(func(o): return o != local and o.has(Unit.DOWN) and Combat.flat(o, local.global_position) < 2.0))

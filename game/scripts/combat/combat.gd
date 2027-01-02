class_name Combat
extends Node3D
## 執行技能。每台電腦都會跑一次 perform() 來播放畫面；命中與傷害只有房主計算。
const ALLY_SCALE := 0.30          ## 友軍誤傷的比例
var world: Node
var bolts := {}                   ## 投射物編號 → Bolt
var _pid := 0
func next_pid() -> int: _pid += 1; return _pid

func perform(u: Unit, id: String, dir: Vector3, target: Vector3, pid: int) -> void:
	var s: Dictionary = SkillDB.ALL[id]; var c := SkillDB.color(id)
	if s.wind > 0.0: await get_tree().create_timer(s.wind, false, true).timeout
	if not is_instance_valid(u) or not is_inside_tree() or not (u.alive() or s.get("cost", 1) == 0): return
	var from := u.global_position; var host := Net.is_host(); var loud := -4.0 if u is Avatar and u.mine else -11.0
	match s.shape:
		"bolt":
			var b := Bolt.new(); b.begin(self, u, id, s, from + dir * 0.6, dir, pid); bolts[pid] = b
			Sfx.at({Damage.RANGE: "shot", Damage.FLAME: "fire", Damage.FROST: "ice"}.get(s.type, "dark"), from, loud - (5.0 if id == "shot" else 0.0), randf_range(0.92, 1.1))
		"cone":
			Fx.slash(world, from, atan2(dir.x, dir.z), s.range, deg_to_rad(s.angle / 2), c); Sfx.at("wind" if s.knock > 9.0 else "slash", from, loud - 2.0, randf_range(0.9, 1.1))
			if host: for o in targets(u): if in_cone(from, dir, o, s.range, s.angle): strike(u, o, s, s.dmg, (o.global_position - from).normalized() * s.knock)
		"nova":
			Fx.disc(world, from, s.radius, "shock", c, 0.45); Fx.burst(world, from + Vector3(0, 0.5, 0), c, 26, 7.0, 0.3, 0.5); Sfx.at("boom" if u.team == 1 else "nova", from, loud); world.shake(0.35 if u.team == 1 else 0.15, from)
			if host: for o in targets(u): if flat(o, from) <= s.radius + o.radius: strike(u, o, s, s.dmg, dir_to(from, o) * s.get("knock", 0.0))
		"zone", "wall": var z := Zone.new(); z.begin(self, u, id, s, from if s.get("follow", false) else target, dir); Sfx.at({Damage.FLAME: "fire", Damage.FROST: "ice", Damage.HOLY: "holy", Damage.DARK: "dark"}.get(s.type, "nature"), target, loud - 2.0)
		"dash":
			Fx.burst(world, from + Vector3(0, 0.3, 0), c, 12, 3.0, 0.22, 0.4); Sfx.at("dash", from, loud - 3.0)
			if host:
				if s.get("invuln", 0.0) > 0.0: u.afflict("invuln", 1.0, s.invuln)
				if s.dmg > 0.0: u.afflict("shield", 1.0, 0.3); for o in targets(u, false): if in_line(from, dir, o, s.range + 0.8, s.width): strike(u, o, s, s.dmg, (dir + dir_to(from + dir * 2.0, o) * 0.5) * s.knock)
		"lunge":                                             # 敵人的直線突刺
			Fx.burst(world, from + Vector3(0, 0.3, 0), c, 14, 4.0, 0.24, 0.4); Sfx.at("dash", from, loud + 3.0); Fx.slash(world, from + dir * s.range * 0.5, atan2(dir.x, dir.z), s.range * 0.55, 0.5, c)
			if host:
				if u is Enemy: u.lunge(dir, s.range, 0.28)
				for o in targets(u): if in_line(from, dir, o, s.range + 0.8, s.width): strike(u, o, s, s.dmg, (dir + dir_to(from + dir * 2.0, o) * 0.4) * s.knock)
		"stamp":                                             # 從天而降的作廢章
			Fx.disc(world, target, s.radius, "warn", Color("ff5468"), s.delay); var box := Fx.glow_mesh(CylinderMesh.new(), Color("c93a58")); (box.mesh as CylinderMesh).top_radius = s.radius * 0.55; (box.mesh as CylinderMesh).bottom_radius = s.radius * 0.8; (box.mesh as CylinderMesh).height = 1.6; world.add_child(box); box.global_position = target + Vector3(0, 15, 0); world.danger(target, s.radius, s.delay); var tb := box.create_tween(); tb.tween_interval(s.delay * 0.55); tb.tween_property(box, "global_position", target + Vector3(0, 0.8, 0), s.delay * 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tb.tween_interval(0.25); tb.tween_property(box, "scale", Vector3(1, 0.02, 1), 0.2); tb.tween_callback(box.queue_free)
			await get_tree().create_timer(s.delay, false, true).timeout
			if not is_inside_tree(): return
			Fx.disc(world, target, s.radius * 1.15, "shock", c, 0.45); Fx.burst(world, target + Vector3(0, 0.3, 0), c, 22, 6.0, 0.34, 0.5); Sfx.at("stamp", target, -2.0); world.shake(0.4, target)
			if host and is_instance_valid(u): for o in targets(u): if flat(o, target) <= s.radius + o.radius * 0.5: strike(u, o, s, s.dmg, dir_to(target, o) * s.knock)
		"beam":
			var end: Vector3 = world.wall_hit(from + Vector3(0, 1, 0), dir, s.range); var reach := flat3(end - from); Fx.beam(world, from + dir * 0.5 + Vector3(0, 1, 0), end, s.width, c); Sfx.at("holy", from, loud)
			if host:
				for o in targets(u, true):
					if not in_line(from, dir, o, reach, s.width): continue
					if o.team == u.team: heal(u, o, s.heal)
					else: strike(u, o, s, s.dmg)
		"chain":
			Sfx.at("zap", from, loud)
			if host:
				var hit: Array[Unit] = []; var at := from; var pts: Array = [from + Vector3(0, 1.1, 0)]; var r: float = s.range
				for i in s.jumps:
					var best: Unit = null; var bd := r; for o in targets(u, false): var d := flat(o, at); var ok: bool = i > 0 or (o.global_position - from).normalized().dot(dir) > 0.5; if o not in hit and d < bd and ok: bd = d; best = o
					if best == null: break
					hit.append(best); at = best.global_position; pts.append(best.center()); r = s.jump; strike(u, best, s, s.dmg * pow(0.88, i))
				if pts.size() == 1: pts.append(from + dir * 5.0 + Vector3(0, 0.6, 0))
				Net.tell("lightning", [pts])
		"meteor":
			Fx.disc(world, target, s.radius, "warn", Color(c, 0.9), s.delay); var rock := Fx.glow_mesh(SphereMesh.new(), c); rock.scale = Vector3.ONE * 1.3; world.add_child(rock); rock.global_position = target + Vector3(-5, 14, -3); var trail := Fx.particles(c, 40, 1.0, 0.7, 0.5); rock.add_child(trail); var tw := rock.create_tween(); tw.tween_property(rock, "global_position", target + Vector3(0, 0.4, 0), s.delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(rock.queue_free)
			await get_tree().create_timer(s.delay, false, true).timeout
			if not is_inside_tree(): return
			Fx.disc(world, target, s.radius * 1.2, "shock", c, 0.5); Fx.burst(world, target + Vector3(0, 0.5, 0), c, 40, 9.0, 0.45, 0.7); Sfx.at("boom", target, -2.0); world.shake(0.5, target)
			if host and is_instance_valid(u): for o in targets(u): if flat(o, target) <= s.radius + o.radius: strike(u, o, s, s.dmg, dir_to(target, o) * s.knock)
		"shield": Sfx.at("guard", from, loud); if host: u.afflict("shield", 1.0, s.dur)
		"detonate":
			Sfx.at("fire", from, loud); Fx.disc(world, from, s.range * 0.5, "shock", c, 0.35)
			if host:
				for o in targets(u, false):
					if o.buffs.has("burn") and flat(o, from) <= s.range:
						o.buffs.erase("burn"); var p := o.global_position; Net.tell("boom", [p, s.radius, c]); for q in targets(u): if flat(q, p) <= s.radius + q.radius: strike(u, q, s, s.dmg, dir_to(p, q) * 3.0)

# ------------------------------------------------------------------ 房主：命中判定
## 可能被 u 打到的單位。ally=false 時不含隊友。
func targets(u: Unit, ally := true) -> Array[Unit]:
	var r: Array[Unit] = []
	for o: Unit in world.units.values():
		if o.team == 2 and not (ally and u.team == 0): continue      # 乘客：只會被探員的直接攻擊打到
		if o != u and o.alive() and not (o is Enemy and o.untouchable()) and (o.team != u.team or (ally and o.team == 0 and u.team == 0)): r.append(o)
	return r
static func flat3(v: Vector3) -> float: return Vector2(v.x, v.z).length()
static func flat(o: Unit, p: Vector3) -> float: return flat3(o.global_position - p)
static func dir_to(p: Vector3, o: Unit) -> Vector3: var d := o.global_position - p; d.y = 0; return d.normalized()
static func in_cone(from: Vector3, dir: Vector3, o: Unit, r: float, angle: float) -> bool:
	var d := o.global_position - from; d.y = 0; return d.length() <= r + o.radius and (d.length() < 0.7 or d.normalized().dot(dir) >= cos(deg_to_rad(angle / 2 + 8.0)))
static func in_line(from: Vector3, dir: Vector3, o: Unit, length: float, width: float) -> bool:
	var d := o.global_position - from; d.y = 0; var a := d.dot(dir); return a > -0.4 and a < length + o.radius and (d - dir * a).length() < width * 0.5 + o.radius

func strike(u: Unit, o: Unit, s: Dictionary, base: float, knock := Vector3.ZERO) -> float:
	if base <= 0.0: return 0.0
	if s.get("low", false) and o is Avatar and o.airborne():      # 貼地的攻擊，跳起來就躲過
		if base > 5.0: Net.tell("hopped", [o.uid])
		return 0.0
	var ally := u.team == o.team
	if ally: if not world.friendly_fire: return 0.0
	if ally: base *= ALLY_SCALE; knock *= 0.5
	elif o.team == 1 and world.in_light(o.global_position): base *= 1.2      # 光會削弱影子
	var d := o.hurt(base, s.type, u.uid, knock)
	if ally or d <= 0.0: return d
	if s.has("burn"): o.afflict("burn", s.burn, s.burn_t, u.uid, s.type)
	if s.has("slow"): o.afflict("slow", s.slow, s.slow_t)
	if s.has("root") and not (o is Enemy and o.is_boss()): o.afflict("root", 1.0, s.root)
	if s.has("stun") and not (o is Enemy and o.is_boss()): o.afflict("stun", 1.0, s.stun)
	if s.has("leech"): heal(u, u, d * s.leech)
	return d
func heal(u: Unit, o: Unit, v: float) -> void:
	var h := o.heal(v); if h > 0.5: world.on_heal(u, o, h)

# ------------------------------------------------------------------ 投射物
class Bolt extends Node3D:
	var combat: Combat
	var src: Unit
	var s: Dictionary
	var id := ""
	var pid := 0
	var dir := Vector3.FORWARD
	var gone := 0.0
	var hit := {}
	var team := 0
	var dead := false
	func begin(c: Combat, u: Unit, skill: String, data: Dictionary, from: Vector3, d: Vector3, n: int) -> void:
		combat = c; src = u; s = data; id = skill; pid = n; dir = d; team = u.team; c.world.add_child(self); global_position = from; global_position.y = c.world.ground_y(from) + 0.95; var col := SkillDB.color(skill); var m: MeshInstance3D
		if skill in ["shot", "pierce"]: var b := BoxMesh.new(); b.size = Vector3(0.07, 0.07, 0.55) * (1.0 if skill == "shot" else 2.4); m = Fx.glow_mesh(b, col)
		elif skill == "icicle": var p := PrismMesh.new(); p.size = Vector3(0.24, 0.75, 0.24); m = Fx.glow_mesh(p, col); m.rotation.x = PI / 2
		elif skill == "lance": var p := PrismMesh.new(); p.size = Vector3(0.45, 1.9, 0.30); m = Fx.glow_mesh(p, col); m.rotation.x = PI / 2
		elif s.has("prop"): m = Kit.make(s.prop, Vector3.ZERO, 0, s.radius / 0.34, 0.0, false); m.rotation.x = -0.5      # 用場景套件裡的模型當飛行物
		else: var q := SphereMesh.new(); q.radius = s.radius * 0.9; q.height = q.radius * 2; q.radial_segments = 14; q.rings = 8; m = Fx.glow_mesh(q, col)
		add_child(m); rotation.y = atan2(dir.x, dir.z); if skill != "shot": var t := Fx.particles(col, 14, 0.5, s.radius * 1.1, 0.35); add_child(t)
	func _physics_process(dt: float) -> void:
		if dead: return
		var step: float = s.speed * dt; var w := combat.world; var a := global_position; var wall: Vector3 = w.wall_hit(a, dir, step + 0.1)
		if Combat.flat3(wall - a) < step: if s.has("splash") and Net.is_host(): _splash(wall)
		if Combat.flat3(wall - a) < step: finish(wall, true); return
		global_position = a + dir * step; global_position.y = lerpf(global_position.y, w.ground_y(global_position) + 0.95, 0.35); gone += step
		if Net.is_host() and is_instance_valid(src):
			for o in combat.targets(src):
				if hit.has(o.uid) or (o.team == team and gone < 1.2) or absf(o.center().y - global_position.y) > 2.2 + o.height * 0.3: continue
				var d := o.global_position - a; d.y = 0; var k := clampf(d.dot(dir), 0.0, step); if (d - dir * k).length() > s.radius + o.radius: continue
				if o.team == team and not w.friendly_fire: continue
				hit[o.uid] = true
				if o is Avatar and o.has(Unit.SHIELD) and o.team != team and o.forward().dot(-dir) > 0.1: Net.tell("blocked", [o.uid]); Net.tell("bolt_end", [pid, global_position, true]); return
				combat.strike(src, o, s, s.dmg, dir * s.get("knock", 0.8))
				if s.has("splash"): _splash(global_position, o)
				if not s.get("pierce", false): Net.tell("bolt_end", [pid, global_position, true]); return
		if gone > s.range: finish(global_position, false)
	func _splash(p: Vector3, skip: Unit = null) -> void: if is_instance_valid(src): for o in combat.targets(src): if o != skip and Combat.flat(o, p) < s.splash + o.radius: combat.strike(src, o, s, s.dmg * 0.6)
	func finish(p: Vector3, bang: bool) -> void:
		if dead: return
		dead = true; combat.bolts.erase(pid); var c := SkillDB.color(id)
		if bang: Fx.burst(combat.world, p, c, 5 if id == "shot" else 14, 3.5, 0.14 if id == "shot" else 0.24, 0.35); if s.has("splash"): Fx.disc(combat.world, Vector3(p.x, combat.world.ground_y(p), p.z), s.splash * 1.2, "shock", c, 0.35)
		queue_free()

# ------------------------------------------------------------------ 地面區域與火牆
class Zone extends Node3D:
	var combat: Combat
	var src: Unit
	var s: Dictionary
	var id := ""
	var dir := Vector3.FORWARD
	var life := 0.0
	var tick := 0.0
	var mat: ShaderMaterial
	func begin(c: Combat, u: Unit, skill: String, data: Dictionary, at: Vector3, d: Vector3) -> void:
		combat = c; src = u; s = data; id = skill; dir = d; c.world.add_child(self); at.y = c.world.ground_y(at); global_position = at; var col := SkillDB.color(skill); var m: MeshInstance3D
		if s.shape == "wall":
			rotation.y = atan2(d.x, d.z); m = Fx.disc_mesh(1.0, "wall", col); m.scale = Vector3(s.length / 2, 1, s.width / 2 + 0.3); var p := Fx.particles(col, 70, 1.6, 0.55, 0.8); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(s.length / 2, 0.1, s.width * 0.3); p.direction = Vector3.UP; p.spread = 14.0; p.initial_velocity_min = 1.6; p.initial_velocity_max = 3.4; p.gravity = Vector3.ZERO; add_child(p)
		else:
			m = Fx.disc_mesh(s.radius, "zone", col); var p := Fx.particles(col, 26, 0.6, 0.2, 1.1); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; p.emission_ring_axis = Vector3.UP; p.emission_ring_radius = s.radius * 0.95; p.emission_ring_inner_radius = 0.1; p.emission_ring_height = 0.1; p.gravity = Vector3(0, 1.4, 0); add_child(p)
			if id == "volley": var r := Fx.particles(col, 46, 0.1, 0.16, 0.4); r.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; r.emission_ring_axis = Vector3.UP; r.emission_ring_radius = s.radius * 0.9; r.emission_ring_inner_radius = 0.0; r.emission_ring_height = 0.1; r.position.y = 6.0; r.gravity = Vector3(0, -60, 0); r.damping_min = 0.0; r.damping_max = 0.0; r.scale_amount_curve = null; add_child(r)
			if id == "whirl": for i in 3: var b := BoxMesh.new(); b.size = Vector3(0.10, 0.05, 1.1); var k := Fx.glow_mesh(b, col); var h := Node3D.new(); h.name = "Blade%d" % i; h.rotation.y = TAU * i / 3; h.add_child(k); k.position = Vector3(0, 0.9, s.radius * 0.75); add_child(h)
		m.position.y = 0.06; add_child(m); mat = m.material_override
	func _physics_process(dt: float) -> void:
		life += dt; tick -= dt; mat.set_shader_parameter("t", life / s.dur)
		if not is_instance_valid(src): queue_free(); return
		if s.get("follow", false): global_position = src.global_position; for c in get_children(): if c.name.begins_with("Blade"): c.rotation.y += dt * 11.0
		if Net.is_host() and tick <= 0.0: tick = 0.25; _apply(0.25)
		if life >= s.dur:
			if s.has("burst"): Fx.disc(combat.world, global_position, s.radius, "shock", SkillDB.color(id), 0.5); Fx.burst(combat.world, global_position + Vector3(0, 1, 0), SkillDB.color(id), 36, 8.0, 0.4, 0.6); Sfx.at("boom", global_position, -4.0); combat.world.shake(0.35, global_position); if Net.is_host(): for o in combat.targets(src): if Combat.flat(o, global_position) < s.radius * 0.8 + o.radius: combat.strike(src, o, s, s.burst, Combat.dir_to(global_position, o) * 5.0)
			queue_free()
	func inside(o: Unit) -> bool:
		if s.shape != "wall": return Combat.flat(o, global_position) <= s.radius + o.radius * 0.5
		var d := o.global_position - global_position; var side := dir.cross(Vector3.UP); return absf(d.dot(dir)) < s.width / 2 + o.radius and absf(d.dot(side)) < s.length / 2 + o.radius
	func _apply(k: float) -> void:
		var w := combat.world
		if s.has("heal"): for o: Unit in w.agents(): if o.alive() and inside(o): combat.heal(src, o, s.heal * k)
		if s.get("dmg", 0.0) > 0.0: for o in combat.targets(src, s.shape == "wall"): if inside(o): combat.strike(src, o, s, s.dmg * k); if s.has("pull") and not (o is Enemy and o.is_boss()): o.push += Combat.dir_to(o.global_position, o) * 0.0 + (global_position - o.global_position).limit_length(1.0) * s.pull * 0.5
		if s.get("kindle", false): for l in w.lamps: if Combat.flat3(l.global_position - global_position) < s.radius + 0.5: l.kindle(k / 2.5, src.uid)

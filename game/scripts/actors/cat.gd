class_name HubCat
extends Node3D
## 事務所的黑貓。房主決定牠接下來做什麼，用 net_cat 告訴大家；每台電腦各自播放，所以看到的是同一隻貓。
## 一個動作是 [名稱, 起點, 面向, 參數]：
##   go 走 [路線, 是否小跑] · hop 跳到 [目的地] · sit 坐 [秒] · loaf 趴 [秒] · sleep 睡 [秒]
##   stretch 伸懶腰 · paw 撥東西 · pet 被摸 [秒, 摸牠的人]
const DESK := Vector3(-4.25, 0.78, -2.85)
const SOFA := Vector3(-5.55, 0.54, 2.78)
const SILL := Vector3(2.45, 1.32, -5.31)
const FLOOR := {"desk": Vector3(-4.3, 0, -1.8), "kiyone": Vector3(-1.45, 0, -1.25), "mid": Vector3(0.5, 0, -0.9), "sill": Vector3(2.3, 0, -4.35), "plant": Vector3(3.5, 0, -4.35), "east": Vector3(3.4, 0, -1.2), "pods": Vector3(4.35, 0, 1.0), "rug": Vector3(0.95, 0.03, 1.9), "south": Vector3(-2.0, 0, 2.4), "sofa": Vector3(-4.35, 0, 2.9), "globe": Vector3(-6.15, 0, 1.35), "west": Vector3(-4.4, 0, 0.6)}
const WALK := 0.85                ## 公尺／秒
const TROT := 1.75
const SIZE := 1.25               ## 放大一點，在事務所的視角才看得清楚
const SWAP := 0.42                ## 坐下或站起來所需秒數
signal done
var world: Node
var act := "sit"
var facing := 0.52
var busy_t := 0.0                 ## 這個動作還剩幾秒
var petted := 0                   ## 最近被摸了幾次
var stare := false                ## 盯著名冊，不理人
var _sit: Node3D                  ## 原本的坐姿模型
var _walk: Node3D                 ## 行走模型
var _anim: AnimationPlayer
var _look: Array = []
var _mesh: Array = []
var _path: Array = []
var _speed := WALK
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _hop := 0.0
var _rise := 0.0                  ## 坐 ⇄ 站 的過場
var _after := ""                  ## 過場結束後播放的動畫
var _blink := 2.0
var _shut := 0.0                  ## 閉眼程度
var _zz := 0.0
var _plan: Array = []             ## 房主：接下來的動作
var _last := ""
var _cool := 0.0
var _friend := 0                  ## 正在跟著誰
var _friend_t := 0.0

func _ready() -> void:
	var a := Toon.spawn("Cat"); _sit = Node3D.new(); add_child(_sit); _sit.rotation_degrees.y = -10; a.root.position = Vector3(0.262, 0, -0.055); _sit.add_child(a.root); var sa: AnimationPlayer = a.root.find_child("AnimationPlayer", true, false); sa.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR; sa.play("Idle")
	var b := Toon.spawn("CatWalk"); _walk = b.root; add_child(_walk); _walk.visible = false; _anim = _walk.find_child("AnimationPlayer", true, false); for n in ["Stand", "Walk", "Trot", "Loaf", "Sleep"]: _anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for p in [[a.root, "cat_head"], [b.root, "head"]]: var l := preload("res://scripts/actors/look.gd").new(); l.bone = p[1]; (p[0].find_child("Skeleton3D", true, false) as Skeleton3D).add_child(l); _look.append(l); _mesh.append(p[0].find_children("*", "MeshInstance3D", true, false)[0])
	position = DESK; rotation.y = facing; scale = Vector3.ONE * SIZE

# ------------------------------------------------------------------ 所有人：播放一個動作
func play(step: Array) -> void:
	var was := act; act = step[0]; var p: Vector3 = step[1]; if position.distance_to(p) > 0.6: position = p
	facing = step[2]; var x: Array = step[3]; busy_t = float(x[0]) if act in ["sit", "loaf", "sleep", "pet"] else 0.0; _rise = 0.0; _after = ""
	match act:
		"go": _path = x[0].duplicate(); _speed = TROT if x[1] else WALK; _stand("Trot" if x[1] else "Walk", _speed / (0.80 if x[1] else 0.36))
		"hop": _from = position; _to = x[0]; _hop = 0.0; busy_t = 0.25 + 0.34 * clampf(_from.distance_to(_to), 0.6, 1.6); facing = atan2(_to.x - _from.x, _to.z - _from.z); _stand("Jump", 0.583 / busy_t); Sfx.at("trill", position, -20.0, randf_range(0.95, 1.1))
		"sit": _sit_down()
		"pet":
			if was not in ["loaf", "sleep"]: _sit_down()
			for i in 3: _heart(i * 0.28)
			Sfx.at("purr", position, -5.0); if was == "sleep": Sfx.at("trill", position, -12.0, 0.9)
		"loaf", "sleep": _stand("Loaf" if act == "loaf" else "Sleep", 1.0, 0.5)
		"stretch": busy_t = 2.25; _stand("Stretch", 1.0, 0.2)
		"paw": busy_t = 1.25; _stand("Paw", 1.0, 0.1); Sfx.at("step", position, -16.0, 1.6)
## 換成行走模型播放動畫；如果正坐著，先站起來
func _stand(anim: String, rate := 1.0, fade := 0.14) -> void:
	if _sit.visible: _sit.visible = false; _walk.visible = true; _anim.play("SitDown", 0.0, -1.0, true); _anim.advance(0.0); _rise = SWAP * 0.7; _after = anim; _anim.speed_scale = 1.4; set_meta("rate", rate); return
	_anim.speed_scale = rate; _anim.play(anim, fade)
func _heart(wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	var h := Sprite3D.new(); h.texture = preload("res://assets/icons/heart.svg"); h.pixel_size = 0.0008; h.billboard = BaseMaterial3D.BILLBOARD_ENABLED; h.no_depth_test = true; h.render_priority = 3; world.add_child(h); h.global_position = global_position + Vector3(randf_range(-0.18, 0.18), 0.68, 0.05)
	var t := h.create_tween(); t.tween_property(h, "position", h.position + Vector3(randf_range(-0.12, 0.12), 0.55, 0), 1.0).set_ease(Tween.EASE_OUT); t.parallel().tween_property(h, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_IN); t.tween_callback(h.queue_free)
func _sit_down() -> void:
	if _sit.visible: return
	_anim.speed_scale = 1.1; _anim.play("SitDown", 0.12); _rise = SWAP; _after = "sit"
func finish_swap() -> void:
	if _after == "sit": _sit.visible = true; _walk.visible = false
	elif _after != "": _anim.speed_scale = get_meta("rate"); _anim.play(_after, 0.10)
	_after = ""

func _process(dt: float) -> void:
	_cool = maxf(_cool - dt, 0.0); if _cool <= 0.0: petted = 0
	if _rise > 0.0: _rise -= dt; if _rise <= 0.0: finish_swap()
	rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-9.0 * dt)); var ended := false
	match act:
		"go":
			if _path.is_empty(): ended = true
			elif _rise <= 0.0:
				var d: Vector3 = _path[0] - position; var step := _speed * dt
				if d.length() <= step: position = _path.pop_front()
				else: facing = atan2(d.x, d.z); position += d.normalized() * step
		"hop":
			if _rise <= 0.0:
				_hop += dt / busy_t; var u := clampf((_hop - 0.16) / 0.72, 0.0, 1.0); var top := maxf(_from.y, _to.y) + 0.22; position = _from.lerp(_to, u); position.y = lerpf(lerpf(_from.y, top, u), lerpf(top, _to.y, u), u) + (top - maxf(_from.y, _to.y)) * 2.0 * u * (1.0 - u)
				if _hop >= 1.0: position = _to; ended = true; Sfx.at("land", position, -18.0, 1.5)
		_: busy_t -= dt; ended = busy_t <= 0.0
	_face(dt); if ended and act != "wait": act = "wait"; done.emit()

## 轉頭看最近的人、眨眼、打呼
func _face(dt: float) -> void:
	var yaw := 0.0; var pitch := 0.0; var who: Unit = null; var bd := 3.6
	if act in ["sit", "pet", "loaf", "wait"] and not stare: for a in world.agents(): var d: float = (a.global_position - global_position).length(); if d < bd: bd = d; who = a
	if who: var d := who.global_position + Vector3(0, 1.1, 0) - global_position - Vector3(0, 0.35, 0); yaw = clampf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI), -1.05, 1.05); pitch = -clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)
	for l in _look: l.yaw = lerpf(l.yaw, yaw, 1.0 - exp(-5.0 * dt)); l.pitch = lerpf(l.pitch, pitch, 1.0 - exp(-5.0 * dt))
	_blink -= dt; if _blink < -0.12: _blink = randf_range(1.6, 5.0)
	_shut = move_toward(_shut, 1.0 if act in ["sleep", "pet"] else 0.0, dt * 3.5); var b := maxf(_shut, clampf(1.0 - absf(_blink) * 12.0, 0.0, 1.0))
	for m: MeshInstance3D in _mesh: if m.get_blend_shape_count() > 0: m.set_blend_shape_value(0, b)
	if act == "sleep": _zz -= dt; if _zz <= 0.0: _zz = 1.7; Fx.text(world, global_position + Vector3(0.12, 0.5, 0), "z", Color("cfd6ff"), 34)

## 現在正在做的事，給剛進來的人
func now() -> Array:
	match act:
		"go": return ["go", position, facing, [_path.duplicate(), _speed > 1.0]]
		"hop": return ["hop", position, facing, [_to]]
		"wait", "stretch", "paw": return ["sit", position, facing, [1.0]]
	return [act, position, facing, [maxf(busy_t, 0.5)]]

# ------------------------------------------------------------------ 房主：決定接下來做什麼
var _map := {}                    ## 走得通的路：地點 → 鄰近地點
func think() -> void: done.connect(_next); _plan = [["sit", [40.0 if stare else 5.0]]]; _links(); _next()
func _send(a: String, x: Array, yaw := INF) -> void: Net.tell("cat", [[a, position, facing if yaw == INF else yaw, x]])
func _next() -> void:
	if not Net.is_host() or not is_inside_tree(): return
	stare = false if _plan.is_empty() else stare
	if _plan.is_empty(): _plan = _follow() if _friend_t > 0.0 and world.units.has(_friend) else _idea()
	var s: Array = _plan.pop_front()
	match s[0]:
		"to":
			var r := _route(_ground(), s[1])
			if r.is_empty(): _next.call_deferred()
			else: _send("go", [r, s.size() > 2 and s[2]])
		"hop": _send("hop", [s[1]])
		_: _send(s[0], s[1] if s.size() > 1 else [], s[2] if s.size() > 2 else INF)
func _ground() -> Vector3: return Vector3(position.x, 0, position.z)
## 隨機挑一件事，不連續做同一件
func _idea() -> Array:
	var W := {"desk": 2.0, "sofa": 2.0, "sill": 2.0, "rug": 2.0, "kiyone": 1.6, "globe": 1.4, "plant": 1.0, "pods": 0.8, "visit": 2.2, "zoom": 0.7}; W.erase(_last); var sum := 0.0; for k in W: sum += W[k]
	var r := randf() * sum; var pick := "rug"; for k in W: r -= W[k]; if r <= 0.0: pick = k; break
	return idea(pick)
func idea(pick: String) -> Array:
	_last = pick; var down := _down()
	match pick:
		"desk": return down + [["to", FLOOR.desk], ["hop", DESK], ["sit", [randf_range(8, 15)], 1.08 if "002" in Prefs.cleared else 0.52]]
		"sofa": return down + [["to", FLOOR.sofa], ["hop", SOFA], ["loaf", [4.0], 1.3], ["sleep", [randf_range(12, 22)], 1.3], ["stretch"]]
		"sill": return down + [["to", FLOOR.sill], ["hop", SILL], ["sit", [randf_range(9, 16)], PI]]
		"rug": return down + [["to", FLOOR.rug], ["stretch"], ["loaf", [5.0], randf_range(-0.8, 0.8)], ["sleep", [randf_range(8, 16)]], ["stretch"]]
		"kiyone": return down + [["to", FLOOR.kiyone], ["sit", [randf_range(6, 10)], -2.2]]
		"globe": return down + [["to", FLOOR.globe], ["paw", [], -2.5], ["paw", [], -2.5], ["sit", [4.0], -2.5]]
		"plant": return down + [["to", FLOOR.plant], ["paw", [], 2.25], ["sit", [5.0], 2.25]]
		"pods": return down + [["to", FLOOR.pods], ["sit", [7.0], PI / 2]]
		"zoom": var k := FLOOR.keys(); k.shuffle(); return down + [["to", FLOOR[k[0]], true], ["to", FLOOR[k[1]], true], ["to", FLOOR[k[2]], true], ["sit", [4.0]]]
	var A: Array = world.agents(); if A.is_empty(): return [["sit", [3.0]]]
	var a: Unit = A.pick_random(); return down + [["to", _beside(a)], ["sit", [randf_range(5, 8)], _yaw_to(a)]]
## 從桌上、沙發或窗台先跳下來
func _down() -> Array:
	if position.y < 0.3: return []
	var best := "mid"; for k in ["desk", "sofa", "sill"]: if position.distance_to(FLOOR[k]) < position.distance_to(FLOOR[best]): best = k
	return [["hop", FLOOR[best]]]
func _beside(a: Unit) -> Vector3: var d := _ground() - a.global_position; d.y = 0; return Vector3(a.global_position.x, 0, a.global_position.z) + (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 0.8
func _yaw_to(a: Unit) -> float: return atan2(a.global_position.x - position.x, a.global_position.z - position.z)
func _follow() -> Array:
	var a: Unit = world.units[_friend]; if Combat.flat(a, position) < 1.3: return [["sit", [1.2], _yaw_to(a)]]
	return _down() + [["to", _beside(a), Combat.flat(a, position) > 3.0]]
## 有人摸貓。摸太多次會跑掉
func pet(id: int) -> void:
	var a: Unit = world.units.get(id); if a == null or Combat.flat3(a.net_pos - position) > 2.2 or act in ["hop", "pet"]: return
	petted += 1; _cool = 22.0; stare = false; _friend_t = 0.0
	if petted >= 5: petted = 0; _plan = idea("sill" if position.distance_to(SILL) > 1.0 else "desk"); for s in _plan: if s[0] == "to": s.append(true)
	if petted == 0: Net.tell("toast", ["黑貓覺得今天摸夠了"]); _next(); return
	_plan = []; if randf() < 0.45 and position.y < 0.3: _friend = id; _friend_t = 14.0
	_send("pet", [2.4, id], facing if act in ["sleep", "loaf"] else _yaw_to(a))
func _physics_process(dt: float) -> void:
	_friend_t = maxf(_friend_t - dt, 0.0)
	if Net.is_host() and _friend_t > 0.0 and act == "go" and world.units.has(_friend) and not _path.is_empty() and Combat.flat3(_path[-1] - world.units[_friend].global_position) > 1.8: _plan = []; _next()      # 跟著的人走遠了，重新找路

# 路線：兩點之間沒有家具就直接走，否則經過固定的地點
func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = 0.16; q.shape = s; q.collision_mask = 3; q.transform.origin = a + Vector3(0, 0.25, 0); q.motion = b - a
	var sp := get_world_3d().direct_space_state; return sp.cast_motion(q)[0] >= 1.0
func _links() -> void: for a in FLOOR: _map[a] = FLOOR.keys().filter(func(b): return b != a and _clear(FLOOR[a], FLOOR[b]))
func _route(a: Vector3, b: Vector3) -> Array:
	if Combat.flat3(a - b) < 0.1: return []
	if _clear(a, b): return [b]
	var cost := {}; var from := {}; var open: Array = []; for k in FLOOR: if _clear(a, FLOOR[k]): cost[k] = a.distance_to(FLOOR[k]); open.append(k)
	while not open.is_empty():
		open.sort_custom(func(x, y): return cost[x] < cost[y]); var k: String = open.pop_front()
		if _clear(FLOOR[k], b):
			var r: Array = [b]; while k != "": r.push_front(FLOOR[k]); k = from.get(k, "")
			return r
		for n in _map.get(k, []): var c: float = cost[k] + FLOOR[k].distance_to(FLOOR[n]); if c < cost.get(n, 1e9): cost[n] = c; from[n] = k; if n not in open: open.append(n)
	return []

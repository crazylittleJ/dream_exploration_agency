extends Node3D
## 固定 45 度視角的鏡頭，跟著自己的探員，並略微偏向瞄準方向。
const PITCH := 50.0
const DIST := 16.5
var cam := Camera3D.new()
var world: Node
var focus := Vector3.ZERO
var trauma := 0.0
var zoom := 1.0
var pitch := PITCH
var hold := 0.0                   ## 大於 0 時暫時看向 look
var look := Vector3.ZERO
var _n := 0.0
func _ready() -> void: add_child(cam); cam.fov = 38; cam.far = 140; cam.near = 1.0; cam.current = true
func snap(p: Vector3) -> void: focus = p; _place()
func show_place(p: Vector3, t: float) -> void: look = p; hold = t
func _process(dt: float) -> void:
	var a: Avatar = world.local; hold = maxf(hold - dt, 0.0); trauma = maxf(trauma - dt * 1.6, 0.0)
	if a and is_instance_valid(a):
		var lead: Vector3 = ((world.input.aim - a.global_position) * Vector3(1, 0, 1)).limit_length(9.0) * 0.14 if not world.menu_open() else Vector3.ZERO
		var goal := look if hold > 0.0 else a.global_position + lead; focus = focus.lerp(goal, 1.0 - exp(-(3.0 if hold > 0.0 else 7.0) * dt)); RenderingServer.global_shader_parameter_set("focus_pos", a.global_position + Vector3(0, 0.8, 0))
	pitch = lerpf(pitch, 34.0 if hold > 0.0 else PITCH, 1.0 - exp(-3.0 * dt)); _place()
func _place() -> void:
	_n += 0.9; var sh := Vector3(sin(_n * 1.7), cos(_n * 2.3), sin(_n * 2.9)) * trauma * trauma * 0.35; var r := deg_to_rad(pitch)
	cam.position = focus + Vector3(0, sin(r), cos(r)) * DIST * zoom + sh; cam.rotation = Vector3(-r, 0, 0)

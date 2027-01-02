extends SkeletonModifier3D
## 在動畫之上再轉一點頭。yaw 左右、pitch 上下（弧度）。
var bone := "head"
var yaw := 0.0
var pitch := 0.0
func _process_modification() -> void:
	var s := get_skeleton(); var b := s.find_bone(bone); if b < 0 or absf(yaw) + absf(pitch) < 0.01: return
	var inv := s.get_bone_global_pose(b).basis.inverse(); s.set_bone_pose_rotation(b, s.get_bone_pose_rotation(b) * Quaternion((inv * Vector3.UP).normalized(), yaw) * Quaternion((inv * Vector3.RIGHT.rotated(Vector3.UP, yaw)).normalized(), pitch))

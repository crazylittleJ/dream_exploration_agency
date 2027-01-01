extends SkeletonModifier3D
## 讓腿朝移動方向、上半身朝瞄準方向。
var angle := 0.0
func _process_modification() -> void:
	var s := get_skeleton(); var h := s.find_bone("hips"); var c := s.find_bone("spine")
	if h < 0 or absf(angle) < 0.01: return
	var up := s.get_bone_global_pose(h).basis.inverse() * Vector3.UP
	s.set_bone_pose_rotation(h, s.get_bone_pose_rotation(h) * Quaternion(up.normalized(), angle))
	up = s.get_bone_global_pose(c).basis.inverse() * Vector3.UP
	s.set_bone_pose_rotation(c, s.get_bone_pose_rotation(c) * Quaternion(up.normalized(), -angle))

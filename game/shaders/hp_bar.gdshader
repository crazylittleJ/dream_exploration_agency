shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;
uniform float value = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { float in_ = step(0.03, UV.x) * step(UV.x, 0.97) * step(0.2, UV.y) * step(UV.y, 0.8); ALBEDO = mix(vec3(0.05, 0.04, 0.10), mix(vec3(0.16, 0.12, 0.26), vec3(0.92, 0.36, 0.46), step((UV.x - 0.03) / 0.94, value)), in_); ALPHA = 0.9; }

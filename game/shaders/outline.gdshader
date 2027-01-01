shader_type spatial;
// Ink line: inverted hull whose width never drops below about one pixel.
render_mode cull_front, unshaded, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.07, 0.045, 0.06, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float gain = 1.0;
void vertex() {
	float cm = UV2.x;
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float size = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float px = -eye.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (VIEWPORT_SIZE.y / 720.0) / size;
	VERTEX += NORMAL * clamp(cm * 0.01, 0.95 * px, 2.6 * px) * smoothstep(0.05, 0.3, cm) * gain;
	if (cm < 0.01) VERTEX = vec3(0.0);
}
void fragment() {
	if (fade < 0.999 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) discard;
	ALBEDO = ink.rgb;
}

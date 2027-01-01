shader_type spatial;
// Ink line: inverted hull whose width never drops below about one pixel.
render_mode cull_front, unshaded, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.07, 0.045, 0.06, 1.0);
uniform float sway = 0.0;
uniform bool cutout = true;
global uniform vec3 focus_pos;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) VERTEX.x += sin(TIME * 1.3 + world.x * 0.7 + world.z) * sway * max(VERTEX.y - 1.0, 0.0);
	float cm = UV2.x;
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float size = max(length(MODEL_MATRIX[0].xyz), 0.001);
	float px = -eye.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (VIEWPORT_SIZE.y / 720.0) / size;
	VERTEX += NORMAL * clamp(cm * 0.01, 0.95 * px, 2.6 * px) * smoothstep(0.05, 0.3, cm);
	if (cm < 0.01) VERTEX = vec3(0.0);
}
void fragment() {
	if (cutout) {
		vec3 cam = CAMERA_POSITION_WORLD; vec3 to = focus_pos - cam; float len = length(to); vec3 dir = to / len;
		float along = dot(world - cam, dir); float off = length(world - cam - dir * along);
		if (smoothstep(3.0, 1.7, off) * smoothstep(-0.8, -2.2, along - len) * smoothstep(0.5, 1.0, world.y - focus_pos.y) > 0.3) discard;
	}
	ALBEDO = ink.rgb;
}

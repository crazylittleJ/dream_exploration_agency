shader_type spatial;
// Cel shading for scenery. Anything between the camera and the local player melts into a dither pattern.
render_mode cull_back, specular_disabled;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sway = 0.0;
uniform bool cutout = true;
global uniform vec3 focus_pos;
varying vec3 ratio;
varying vec3 tone;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) VERTEX.x += sin(TIME * 1.3 + world.x * 0.7 + world.z) * sway * max(VERTEX.y - 1.0, 0.0);
}
void fragment() {
	if (cutout) {
		vec3 cam = CAMERA_POSITION_WORLD; vec3 to = focus_pos - cam; float len = length(to); vec3 dir = to / len;
		float along = dot(world - cam, dir); float off = length(world - cam - dir * along);
		float hide = smoothstep(3.0, 1.7, off) * smoothstep(-0.8, -2.2, along - len) * smoothstep(0.5, 1.0, world.y - focus_pos.y);
		if (hide > 0.02 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < hide * 0.9) discard;
	}
	vec4 lit = texture(palette, vec2(UV.x, 0.25));
	vec4 shade = texture(palette, vec2(UV.x, 0.75));
	ratio = shade.rgb / max(lit.rgb, vec3(0.01));
	tone = vec3(lit.a, shade.a < 0.01 ? 0.0 : shade.a, (0.5 - UV.y) * 4.0);
	if (lit.a > 0.99) { ALBEDO = vec3(0.0); EMISSION = lit.rgb * tint.rgb * 1.1; tone = vec3(0.0); }
	else ALBEDO = lit.rgb * tint.rgb;
}
void light() {
	float d = (dot(NORMAL, LIGHT) * 0.5 + 0.5) * (tone.y == 0.0 ? 1.0 : tone.y) + tone.z;
	float band = smoothstep(tone.x - 0.03, tone.x + 0.03, d);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(ratio, vec3(1.0), band * smoothstep(0.3, 0.7, ATTENUATION));
	else DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(ratio * 0.45, vec3(1.0), band) * ATTENUATION;
}

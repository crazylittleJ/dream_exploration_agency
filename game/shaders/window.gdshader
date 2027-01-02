shader_type spatial;
// 事務所窗外的未來都市夜景
render_mode unshaded;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 uv = vec2(UV.x * 3.2, 1.0 - UV.y); vec3 c = mix(vec3(0.42, 0.22, 0.50), vec3(0.06, 0.08, 0.24), smoothstep(0.15, 1.0, uv.y));
	c += vec3(0.9, 0.9, 1.0) * step(0.985, hash(floor(uv * vec2(40.0, 50.0)))) * step(0.5, uv.y) * 0.7;
	float moon = smoothstep(0.115, 0.108, length((uv - vec2(2.5, 0.78)))) - smoothstep(0.108, 0.100, length(uv - vec2(2.545, 0.80))); c = mix(c, vec3(1.0, 0.92, 0.72), clamp(moon, 0.0, 1.0));
	for (int k = 0; k < 3; k++) { float f = float(k); float w = 0.16 - 0.03 * f; float x = uv.x + f * 3.7; float id = floor(x / w); float h = (0.62 - 0.17 * f) * (0.35 + 0.65 * hash(vec2(id, f))); if (uv.y < h) { c = mix(vec3(0.17, 0.14, 0.36), vec3(0.05, 0.05, 0.14), f / 2.0); vec2 g = vec2(fract(x / w) * 4.0, uv.y * 42.0); float on = step(0.58, hash(floor(g) + id * 7.0 + f)) * step(0.25, fract(g.x)) * step(fract(g.x), 0.8) * step(0.3, fract(g.y)); vec3 wc = hash(vec2(id, 9.0)) > 0.6 ? vec3(0.45, 0.95, 0.95) : vec3(1.0, 0.76, 0.42); c = mix(c, wc, on * (0.45 + 0.25 * f)); } }
	float rain = step(0.93, hash(vec2(floor(uv.x * 60.0), floor(uv.y * 5.0 + TIME * 9.0 + hash(vec2(floor(uv.x * 60.0), 1.0)) * 7.0)))); ALBEDO = c + rain * 0.09;
}

shader_type spatial;
// Flat ground effects on a unit quad: 0 ring, 1 zone, 2 warning circle, 3 warning cone, 4 shock ring, 5 wall strip, 6 slash fan
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform int kind = 0;
uniform vec4 color : source_color = vec4(1.0);
uniform float t = 0.0;        // progress 0..1
uniform float alpha = 1.0;
uniform float angle = 1.5;    // half angle of a cone, radians
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = 0.0; vec3 c = color.rgb; float az = atan(p.x, p.y);
	if (kind == 0) a = smoothstep(1.0, 0.94, r) * smoothstep(0.80, 0.86, r) * 0.9 + smoothstep(1.0, 0.2, r) * 0.10;
	else if (kind == 1) {
		float n = noise(vec2(az * 3.0 + TIME * 0.4, r * 5.0 - TIME * 1.2)); float edge = smoothstep(1.0, 0.97, r) * smoothstep(0.90, 0.94, r);
		float grow = smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.88, t); a = (edge * 0.95 + smoothstep(1.0, 0.95, r) * (0.16 + 0.30 * step(0.62, n))) * grow; c = mix(c, vec3(1.0), edge * 0.4);
	} else if (kind == 2) { float e = smoothstep(1.0, 0.975, r) * smoothstep(0.935, 0.955, r); a = e + step(r, t) * 0.34 + step(r, 1.0) * 0.14; }
	else if (kind == 3) {
		float in_ = step(abs(az), angle); float side = smoothstep(0.05, 0.02, (angle - abs(az)) * r); float e = max(smoothstep(1.0, 0.975, r) * smoothstep(0.945, 0.96, r), side * step(r, 1.0));
		a = in_ * (e + step(r, t) * 0.34 + step(r, 1.0) * 0.14);
	} else if (kind == 4) { float w = 0.22 * (1.0 - t); a = smoothstep(t, t - 0.03, r) * smoothstep(t - w - 0.03, t - w, r) * (1.0 - t); c = mix(c, vec3(1.0), 0.35); }
	else if (kind == 5) { float n = noise(vec2(UV.x * 16.0, UV.y * 4.0 - TIME * 3.0)); a = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y) * (0.45 + 0.5 * n) * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.9, t); }
	else if (kind == 7) { float w = fwidth(r) * 1.6 + 0.006; a = smoothstep(1.0, 1.0 - w, r) * smoothstep(1.0 - w * 3.2, 1.0 - w * 2.2, r) * step(0.35, fract(az * 9.549 + TIME * 0.15)) + smoothstep(1.0, 0.0, r) * 0.05 * step(r, 1.0); }
	else if (kind == 8) { vec2 e = min(UV, 1.0 - UV); vec2 w = fwidth(UV) * 3.0 + 0.004; float edge = max(step(e.x, w.x), step(e.y, w.y)); a = edge + 0.16 + step(UV.y, t) * 0.32; }
	else if (kind == 9) { float n = noise(vec2(az * 2.0 + TIME, r * 4.0)); a = smoothstep(1.0, 0.96, r) * (smoothstep(0.72, 0.98, r) * 0.9 + 0.10 + 0.14 * step(0.6, n)); }
	else { float lead = mix(-angle, angle, clamp(t * 1.9, 0.0, 1.0)); float tail = smoothstep(lead - 1.5, lead, az) * step(az, lead); a = tail * smoothstep(1.0, 0.93, r) * smoothstep(0.35, 0.72, r) * (1.0 - smoothstep(0.5, 1.0, t)); c = mix(c, vec3(1.0), smoothstep(0.80, 0.95, r)); }
	ALBEDO = c; ALPHA = clamp(a * color.a * alpha, 0.0, 1.0);
}

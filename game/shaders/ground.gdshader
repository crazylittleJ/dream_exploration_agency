shader_type spatial;
// Ground patterns drawn in world space. kind: 0 cobble, 1 packed earth, 2 grass, 3 round plaza, 4 wooden floor, 5 carpet, 6 stone stairs, 7 tatami / boards
render_mode cull_back, specular_disabled;
uniform int kind = 0;
uniform vec4 base : source_color = vec4(0.45, 0.45, 0.58, 1.0);
uniform vec4 accent : source_color = vec4(0.36, 0.36, 0.50, 1.0);
uniform vec2 middle = vec2(0.0);
varying vec3 world;
varying vec3 wn;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
// one rounded stone: returns (edge mask, id)
vec2 stone(vec2 p, vec2 size, float gap) { float row = floor(p.y / size.y); p.x += mod(row, 2.0) * size.x * 0.5 + hash(vec2(row, 3.0)) * 0.2; vec2 c = vec2(floor(p.x / size.x), row); vec2 f = fract(p / size) * size; vec2 d = min(f, size - f); float e = smoothstep(gap, gap + 0.025, min(d.x, d.y) - 0.03 * hash(c)); return vec2(e, hash(c)); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec2 p = world.xz; vec3 c = base.rgb; float big = noise(p * 0.22);
	if (kind == 0) { vec2 s = stone(p, vec2(0.92, 0.58), 0.02); c = mix(accent.rgb * 0.80, mix(base.rgb, accent.rgb, step(0.55, s.y) * 0.55 + 0.25 * s.y), s.x); }
	else if (kind == 1) { float n = noise(p * 1.7) * 0.6 + noise(p * 5.0) * 0.4; c = mix(base.rgb, accent.rgb, step(0.56, n) * 0.55); }
	else if (kind == 2) { float n = noise(p * 1.1); c = mix(base.rgb, accent.rgb, step(0.5, n) * 0.6); vec2 g = p * vec2(5.0, 3.0); float b = step(0.80, hash(floor(g))) * step(abs(fract(g.x) - 0.5), 0.16) * step(fract(g.y), 0.75); c = mix(c, base.rgb * 1.28, b * 0.7); }
	else if (kind == 3) { vec2 q = p - middle; float r = length(q); float ring = floor(r / 1.15); float n = max(6.0, floor(ring * 6.5)); float a = (atan(q.y, q.x) / 6.28318 + 0.5) * n + ring * 0.37; float f = fract(a); float w = (r + 0.4) * 6.28318 / n; float e = min(min(f, 1.0 - f) * w, min(fract(r / 1.15), 1.0 - fract(r / 1.15)) * 1.15); c = mix(accent.rgb * 0.78, mix(base.rgb, accent.rgb, step(0.5, hash(vec2(floor(a), ring))) * 0.5), smoothstep(0.015, 0.045, e)); if (abs(r - 9.2) < 0.16 || abs(r - 4.6) < 0.10) c = mix(base.rgb, vec3(0.95, 0.85, 0.65), 0.45); }
	else if (kind == 4) { float w = 0.34; float row = floor(p.x / w); float L = 2.3; float z = p.y + hash(vec2(row, 7.0)) * L; float e = min(min(fract(p.x / w), 1.0 - fract(p.x / w)) * w, min(fract(z / L), 1.0 - fract(z / L)) * L); float id = hash(vec2(row, floor(z / L))); float grain = noise(vec2(p.x * 24.0, p.y * 1.6 + id * 9.0)); c = mix(accent.rgb * 0.75, mix(base.rgb, accent.rgb, id * 0.55 + step(0.72, grain) * 0.18), smoothstep(0.006, 0.02, e)); }
	else if (kind == 5) { vec2 q = p - middle; float r = length(q); c = mix(base.rgb, accent.rgb, step(0.5, fract(r * 1.55))); if (r > 1.88) c = vec3(0.95, 0.80, 0.52); }
	else if (kind == 6) { float s = floor(p.x / 1.6 + step(0.5, fract(world.y * 2.5)) * 0.5); c = mix(base.rgb, accent.rgb, hash(vec2(s, floor(world.y * 5.0 + 0.5))) * 0.5); if (wn.y < 0.5) c = accent.rgb * 0.62; }
	c *= mix(0.90, 1.06, step(0.5, big)); ALBEDO = c;
}
void light() {
	float n = max(dot(NORMAL, LIGHT), 0.0);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(vec3(0.50, 0.50, 0.66), vec3(1.0), smoothstep(0.3, 0.7, ATTENUATION) * smoothstep(0.05, 0.12, n));
	else { float a = ATTENUATION * smoothstep(0.0, 0.25, n); float b = a * 0.55 + 0.45 * (smoothstep(0.05, 0.075, a) * 0.16 + smoothstep(0.20, 0.235, a) * 0.28 + smoothstep(0.48, 0.52, a) * 0.56); DIFFUSE_LIGHT += LIGHT_COLOR / PI * b; }
}

shader_type canvas_item;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = UV; float asp = 16.0 / 9.0; vec3 c = mix(vec3(0.07, 0.07, 0.20), vec3(0.36, 0.20, 0.44), smoothstep(0.1, 1.0, uv.y)); vec2 g = uv * vec2(90.0, 50.0); float h = hash(floor(g)); c += vec3(1.0, 0.95, 0.85) * step(0.988, h) * smoothstep(0.35, 0.0, length(fract(g) - 0.5)) * (0.5 + 0.5 * sin(TIME * 2.0 + h * 60.0)) * (1.0 - uv.y);
	vec2 m = vec2((uv.x - 0.70) * asp, uv.y - 0.27); float d = length(m); c = mix(c, vec3(1.0, 0.90, 0.68), smoothstep(0.172, 0.168, d)); c += vec3(0.9, 0.6, 0.45) * 0.35 * smoothstep(0.55, 0.15, d); float cr = noise(m * 14.0) * 0.6 + noise(m * 30.0) * 0.4; c = mix(c, vec3(0.93, 0.78, 0.58), smoothstep(0.170, 0.166, d) * step(0.56, cr) * 0.5);
	for (int k = 0; k < 3; k++) { float f = float(k); float y = 0.66 + 0.11 * f; float n = noise(vec2(uv.x * (3.0 + f) + TIME * 0.02 * (f + 1.0), f * 7.0)) * 0.14 + noise(vec2(uv.x * 9.0 + TIME * 0.03, f)) * 0.04; c = mix(c, mix(vec3(0.42, 0.28, 0.56), vec3(0.16, 0.12, 0.32), f / 2.0), smoothstep(y - n, y - n + 0.004, uv.y)); }
	COLOR = vec4(c, 1.0);
}

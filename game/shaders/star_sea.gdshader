shader_type spatial;
// 列車底下的星海。travel 是列車走過的距離，讓海面跟著後退
render_mode cull_back, specular_disabled, unshaded;
uniform float travel = 0.0;
varying vec3 world;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(world.x, world.z - travel); float n = noise(p * vec2(0.10, 0.05) + TIME * 0.03) * 0.6 + noise(p * vec2(0.28, 0.10) - TIME * 0.05) * 0.4;
	vec3 c = mix(vec3(0.020, 0.035, 0.125), vec3(0.035, 0.115, 0.260), smoothstep(0.35, 0.60, n)); c = mix(c, vec3(0.09, 0.26, 0.42), step(0.66, n) * 0.55); c += vec3(0.16, 0.07, 0.26) * smoothstep(0.45, 0.8, noise(p * 0.035 + 7.0)) * 0.6;
	for (int k = 0; k < 2; k++) { float s = k == 0 ? 1.1 : 2.6; vec2 g = p * s * vec2(0.5, 0.42); vec2 id = floor(g); float h = hash(id + float(k) * 9.0); vec2 o = fract(g) - vec2(0.3 + 0.4 * hash(id + 3.0), 0.3 + 0.4 * hash(id + 5.0)); float tw = 0.6 + 0.4 * sin(TIME * (1.0 + h * 3.0) + h * 40.0); float d = length(o * vec2(1.0, 1.0 + 0.0)); c += mix(vec3(0.75, 0.92, 1.0), vec3(1.0, 0.86, 0.6), step(0.5, hash(id + 1.0))) * step(k == 0 ? 0.80 : 0.72, h) * smoothstep(k == 0 ? 0.075 : 0.055, 0.0, d) * tw; }
	float w = smoothstep(0.025, 0.0, abs(fract(p.y * 0.045 + noise(p * vec2(0.13, 0.02)) * 1.2) - 0.5)); c += vec3(0.25, 0.55, 0.75) * w * 0.16; ALBEDO = c;
}

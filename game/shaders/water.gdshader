shader_type spatial;
render_mode cull_back, specular_disabled;
varying vec3 world;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 p = world.xz; float n = noise(vec2(p.x * 0.55 + TIME * 0.5, p.y * 2.6)) * 0.6 + noise(vec2(p.x * 1.3 - TIME * 0.35, p.y * 5.0)) * 0.4; vec3 c = mix(vec3(0.045, 0.07, 0.20), vec3(0.09, 0.15, 0.34), step(0.5, n)); c = mix(c, vec3(0.45, 0.60, 0.95), smoothstep(0.735, 0.75, n)); ALBEDO = c * 0.7; EMISSION = c * 0.35; }

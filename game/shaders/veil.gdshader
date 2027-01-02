shader_type spatial;
// 擋路的夢境結界
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() { vec2 p = UV * vec2(14.0, 3.0); float n = noise(p + vec2(TIME * 0.3, TIME * 0.9)) * 0.6 + noise(p * 2.3 - vec2(TIME * 0.4, -TIME * 0.5)) * 0.4; float up = smoothstep(0.0, 1.0, UV.y); ALBEDO = mix(vec3(0.34, 0.24, 0.78), vec3(0.72, 0.62, 1.0), step(0.58, n)); ALPHA = clamp(up * 0.85 * smoothstep(0.35, 0.6, n + up * 0.35), 0.0, 0.85); }

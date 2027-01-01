shader_type spatial;
// Two-tone cel shading. The palette holds lit colours (row 0, alpha = threshold) and shade colours (row 1, alpha = light weight).
render_mode cull_back, specular_disabled;
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 rim : source_color = vec4(0.55, 0.62, 1.0, 0.35);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
varying vec3 ratio;
varying vec3 tone;   // threshold, light weight, painted bias
void fragment() {
	vec4 lit = texture(palette, vec2(UV.x, 0.25));
	vec4 shade = texture(palette, vec2(UV.x, 0.75));
	vec3 col = mix(lit.rgb, lit.rgb * vec3(1.0, 0.62, 0.58), (1.0 - UV2.y) * 0.55);
	if (fade < 0.999 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) discard;
	ratio = shade.rgb / max(lit.rgb, vec3(0.01));
	tone = vec3(lit.a, shade.a < 0.01 ? 0.0 : shade.a, (0.5 - UV.y) * 4.0);
	float edge = smoothstep(0.62, 0.74, 1.0 - abs(dot(NORMAL, VIEW)));
	if (lit.a > 0.99) { ALBEDO = vec3(0.0); EMISSION = lit.rgb * 1.15; tone = vec3(0.0); }
	else { ALBEDO = mix(col, flash.rgb, flash.a); EMISSION = col * 0.10 + flash.rgb * flash.a * 0.6 + rim.rgb * rim.a * edge * smoothstep(-0.2, 0.6, NORMAL.y); }
}
void light() {
	float d = (dot(NORMAL, LIGHT) * 0.5 + 0.5) * (tone.y == 0.0 ? 1.0 : tone.y) + tone.z;
	float band = smoothstep(tone.x - 0.025, tone.x + 0.025, d);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(ratio, vec3(1.0), band * smoothstep(0.3, 0.7, ATTENUATION));
	else DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(ratio * 0.35, vec3(1.0), band) * ATTENUATION;
}

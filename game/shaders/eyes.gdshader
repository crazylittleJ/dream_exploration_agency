shader_type spatial;
render_mode cull_back, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	if (fade < 0.999 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > fade) discard;
	vec3 c = texture(atlas, UV).rgb; ALBEDO = c; EMISSION = c * 0.25;
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION * 0.7); }

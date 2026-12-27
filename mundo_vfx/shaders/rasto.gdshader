shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.8, 0.85, 1.0);

void fragment() {
	float n = texture(ruido, vec2(UV.x * 0.7, UV.y * 1.6)).b;
	float k = (1.0 - UV.x) * smoothstep(0.0, 0.75, UV.y);
	float fio = smoothstep(0.86, 0.99, UV.y) * (1.0 - UV.x);
	k *= mix(0.35, 1.0, n);
	ALBEDO = cor * (k * 0.42 + fio * 0.75);
}

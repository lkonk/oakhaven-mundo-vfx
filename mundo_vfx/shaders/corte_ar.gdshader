shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Um corte no ar: fio curvo e afiado que corre de uma ponta à outra e se desfaz em riscos.

uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y += (p.x * p.x - 0.35) * 0.42; // arqueado como o golpe de um braço
	float corre = smoothstep(-1.15, -0.55, k * 3.4 - 1.1 - p.x);
	float gume = 1.0 - p.x * p.x;
	float largo = 0.30 * gume * (1.0 - k * 0.72);
	float fio = smoothstep(largo, 0.0, abs(p.y)) * step(0.0, gume);
	float n = texture(ruido, vec2(p.x * 0.5 - k * 0.6, p.y * 1.6)).r;
	float roto = smoothstep(k * 1.15 - 0.25, k * 1.15 + 0.1, n + 0.12);
	float centro = smoothstep(largo * 0.34 + 0.002, 0.0, abs(p.y));
	ALBEDO = mix(cor.rgb, vec3(1.0, 0.97, 0.92), centro * 0.85) * (0.9 + centro);
	ALPHA = clamp(fio * corre * roto * (1.0 - smoothstep(0.7, 1.0, k)), 0.0, 1.0);
}

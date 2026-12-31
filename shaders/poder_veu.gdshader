shader_type spatial;
// Luz que se vê através: auroras, redomas, colunas de luar, rasto de asas. Duas faixas largas e fios, somados ao que está atrás.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/poder_corpo_base.gdshaderinc"
#include "res://shaders/tinta_magia.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.2, 0.03, 0.01);
uniform vec3 cor_meia : source_color = vec3(0.95, 0.3, 0.05);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.8, 0.5);
uniform vec2 escala = vec2(1.0, 0.6);
uniform vec2 corre = vec2(0.0, -0.8);
uniform float come = 0.35; // quanto o ruído abre rasgões
uniform float ponta = 0.0; // apaga para o fim de uv.y
uniform float beira = 0.0; // apaga nas beiras de uv.x
uniform float casca = 0.0; // só a silhueta (redomas)
uniform float claro = 0.5;
uniform float forca = 1.0;

void vertex() {
	NASCE
}

void fragment() {
	vec2 u = UV * escala + corre * t + semente * vec2(3.7, 1.9);
	vec4 a = textureLod(ruido, u, 2.4);
	float fio = textureLod(ruido, vec2(u.x * 2.6, u.y * 0.25), 1.8).b;
	float f = abs(dot(normalize(NORMAL), VIEW));
	float k = smoothstep(come - 0.10, come + 0.30, a.r) * (0.55 + 0.45 * smoothstep(0.55, 0.75, fio));
	k *= mix(1.0, smoothstep(1.0, 0.0, UV.y), ponta) * smoothstep(0.0, 0.06, UV.y);
	k *= mix(1.0, 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0), beira);
	k = mix(k, k * 0.25 + smoothstep(0.55, 0.05, f), casca);
	k *= vida * (1.0 - fim) * (1.0 - fim) * smoothstep(1.2, 4.0, -VERTEX.z);
	vec3 c = mix(cor_meia * 0.45, cor_meia, fatia(0.30, k));
	c = mix(c, mix(cor_meia, cor_clara, 0.7), fatia(0.80 - claro * 0.35, k));
	ALBEDO = c * k * forca * 0.85;
}

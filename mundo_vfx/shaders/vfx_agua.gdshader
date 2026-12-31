shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Parede de água pintada: três azuis chapados que correm, fios de luz e a crista de espuma recortada (uv.y = 1).
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_funda : source_color = vec3(0.01, 0.10, 0.13);
uniform vec3 cor_clara : source_color = vec3(0.16, 0.75, 0.68);
uniform float some : hint_range(0.0, 1.0) = 0.0;
uniform float brilho = 1.0;
void vertex() {
	float n = textureLod(ruido, UV * vec2(5.0, 0.5) + vec2(TIME * 0.08, -TIME * 0.35), 0.0).r - 0.5;
	VERTEX += NORMAL * n * 0.55 * UV.y;
	VERTEX.y += n * 0.9 * UV.y;
}
void fragment() {
	vec2 u = UV * vec2(5.0, 0.8);
	vec4 a = textureLod(ruido, u + vec2(TIME * 0.05, -TIME * 0.45), 2.2);
	vec4 b = textureLod(ruido, u * 1.7 + vec2(-TIME * 0.08, -TIME * 0.7) + a.r * 0.1, 2.2);
	float n = a.r * 0.6 + b.r * 0.4;
	float crista = 0.80 + (n - 0.5) * 0.55 - UV.y;
	float d = min(crista * 2.2, n + 0.35 - some * 1.5) - smoothstep(3.4, 1.4, -VERTEX.z) * 2.0;
	if (d < 0.0) discard;
	float f = 1.0 - abs(dot(NORMAL, VIEW));
	float tom = n + (f - 0.4) * 0.5 + UV.y * 0.18;
	vec3 c = mix(cor_funda * 1.5, mix(cor_funda, cor_clara, 0.45), fatia(0.46, tom));
	c = mix(c, cor_clara, fatia(0.68, tom));
	c = mix(c, mix(cor_clara, vec3(1.0), 0.6) * 1.25, fatia(0.71, a.b * 0.55 + b.b * 0.45) * 0.9 * min(brilho, 1.0)); // fios de luz
	float espuma = max(fatia(-0.30, -crista * 1.6 + (b.b - 0.5) * 0.25), fatia(-0.07, -UV.y - (n - 0.5) * 0.12));
	c = mix(c, vec3(0.90, 1.0, 0.98) * mix(0.72, 1.12, fatia(0.5, b.r)), espuma);
	ALBEDO = mix(c, cor_funda * 0.45, 1.0 - fatia(0.045, d));
}

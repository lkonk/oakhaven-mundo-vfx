shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Cristal pintado: cada face com o seu azul, quinas claras, um corte de luz a atravessar e geada recortada na base.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_funda : source_color = vec3(0.05, 0.20, 0.42);
uniform vec3 cor_clara : source_color = vec3(0.62, 0.88, 1.0);
uniform float brilho = 0.7;
uniform float some : hint_range(0.0, 1.0) = 0.0;
varying vec3 pos;
varying vec3 loc;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	loc = VERTEX;
}

void fragment() {
	vec4 n = textureLod(ruido, pos.xy * 0.22 + pos.z * 0.22, 2.0);
	float resta = n.r * 0.9 + 0.05 - some * 1.05;
	if (resta < 0.0) discard;
	vec3 nm = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float face = dot(nm, normalize(vec3(-0.45, 0.65, 0.40))) * 0.5 + 0.5; // cada face tem um só tom
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 meia = mix(cor_funda, cor_clara, 0.42);
	vec3 c = mix(cor_funda * 1.25, meia, fatia(0.42, face));
	c = mix(c, mix(meia, cor_clara, 0.62), fatia(0.66, face));
	float faixa = fract((pos.x + pos.y * 1.7 - pos.z) * 0.42 + VIEW.x * 0.8);
	c = mix(c, cor_clara * 1.08, fatia(0.80, faixa) * (1.0 - fatia(0.93, faixa)) * 0.75);
	c = mix(c, cor_clara * (1.0 + 0.35 * brilho), fatia(0.74, f) * 0.85);
	c = mix(c, vec3(0.95, 0.99, 1.0), fatia(0.0, 0.16 - loc.y + (n.r - 0.5) * 0.42) * 0.85);
	c = mix(c, cor_clara * 1.12, fatia(0.84, loc.y) * 0.6);
	c = mix(c, cor_clara * 1.6, step(resta, 0.09) * step(0.001, some));
	EMISSION = c * 0.62;
	ALBEDO = c * 0.55;
	ROUGHNESS = 1.0;
}

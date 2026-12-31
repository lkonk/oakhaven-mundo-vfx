shader_type spatial;
render_mode cull_disabled;
// Dissolução para qualquer malha: peças, armas largadas, escudos mágicos. As figuras já trazem a mesma conta no seu shader.
//   material.set_shader_parameter("dissolve_amount", 0..1)   0 inteiro, 1 desaparecido
#include "toon.gdshaderinc"
#include "dissolve.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 edge_color : source_color = vec3(1.0, 0.36, 0.07);
uniform vec3 edge_core : source_color = vec3(1.0, 0.86, 0.52);
uniform float altura = 1.0; // metros da peça, para se desfazer de baixo para cima

varying vec3 lp;
varying float riscos;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float resta = dissolve_resta(lp.xy + lp.zz * 0.6, lp.y / max(altura, 0.01), dissolve_amount);
	if (dissolve_amount > 0.0 && resta <= 0.0) discard;
	vec3 a = texture(albedo_texture, UV).rgb * albedo_color.rgb;
	if (use_vertex_color) a *= COLOR.rgb;
	float b = dissolve_amount > 0.0 ? dissolve_borda(resta) : 0.0;
	ALBEDO = a * (1.0 - 0.8 * b); // carvão antes da brasa
	EMISSION = mix(edge_color, edge_core, b * b) * b * edge_energy + rim_color * toon_recorte(dot(NORMAL, VIEW)) * rim_strength * 0.35;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	riscos = toon_hachura(lp);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

void light() {
	DIFFUSE_LIGHT += toon_difusa(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, riscos);
}

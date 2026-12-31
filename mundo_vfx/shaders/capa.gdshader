shader_type spatial;
render_mode cull_disabled;
// Lã gasta: trama, bainha rasgada e lama em baixo.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.1);
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/dissolve.gdshaderinc"
instance uniform float desfaz : instance_index(1) = 0.0;
varying float riscos;

void fragment() {
	// colada à câmara, desfaz-se em pontos para não tapar a vista
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.0, 2.6, -VERTEX.z)) {
		discard;
	}
	vec4 n = texture(ruido, UV * vec2(1.3, 1.8));
	vec4 f = texture(ruido, UV * vec2(9.0, 11.0));
	float rasga = UV.y + (n.r - 0.5) * 0.22 + (texture(ruido, vec2(UV.x * 2.3, 0.3)).r - 0.5) * 0.35;
	if (rasga > 0.97) {
		discard;
	}
	vec3 a = cor * (0.6 + 0.8 * n.r) * (0.8 + 0.4 * f.g);
	float bordo = smoothstep(0.03, 0.015, min(UV.x, 1.0 - UV.x));
	a = mix(a, cor * 1.9 + vec3(0.03, 0.02, 0.01), bordo * 0.6);
	ALBEDO = mix(a, vec3(0.05, 0.04, 0.03), smoothstep(0.6, 1.0, UV.y + n.g * 0.2) * 0.7);
	ROUGHNESS = 0.95;
	SPECULAR = 0.0;
	EMISSION = rim_color * (0.02 + ALBEDO) * toon_recorte(abs(dot(NORMAL, VIEW))) * rim_strength * 0.6;
	riscos = 0.0;
	if (!FRONT_FACING) {
		ALBEDO *= 0.55;
	}
	if (desfaz > 0.0) { // cai em brasa de baixo para cima, com quem a veste
		float resta = dissolve_resta(UV * 0.8, 1.0 - UV.y, desfaz * 1.15);
		if (resta <= 0.0) discard;
		float b = dissolve_borda(resta);
		ALBEDO *= 1.0 - 0.8 * b;
		EMISSION += vec3(1.0, 0.35, 0.08) * b * edge_energy;
	}
	vec2 g = (f.rg - 0.5) * 0.25;
	NORMAL = normalize(NORMAL + vec3(g, 0.0) * 0.4);
}

void light() {
	DIFFUSE_LIGHT += toon_difusa(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, riscos);
}

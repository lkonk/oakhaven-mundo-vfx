shader_type spatial;
// Pelo, escama, couro e ferro dos bichos. A cor vem pintada nos vértices; UV = (rugosidade, metal).
// Nas crinas e no rabo o alfa da cor diz quanto o vento leva (1 = raiz, 0 = ponta).
#include "toon.gdshaderinc"
#include "dissolve.gdshaderinc"
#include "wind_sway.gdshaderinc"

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tom : source_color = vec3(1.0);
uniform float luz = 1.0;
instance uniform float clarao : instance_index(0) = 0.0;
instance uniform float desfaz : instance_index(1) = 0.0;
instance uniform float contorno : instance_index(2) = 0.0;
uniform vec3 cor_contorno : source_color = vec3(0.42, 0.72, 0.80);
instance uniform vec4 cor_desfaz : source_color, instance_index(3) = vec4(1.0, 0.35, 0.08, 1.0);
instance uniform vec4 mal : source_color, instance_index(4) = vec4(0.0);
varying vec3 lp;
varying float riscos;
varying float lustro;

void vertex() {
	lp = VERTEX;
	float solto = 1.0 - COLOR.a;
	if (solto > 0.01) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + wind_sway(MODEL_MATRIX[3].xz + lp.zy * 2.0, solto, solto, TIME);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
}

void fragment() {
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(0.7, 1.9, -VERTEX.z)) {
		discard;
	}
	float n = texture(ruido, lp.zy * vec2(1.3, 4.0) + lp.x).r;
	float g = texture(ruido, lp.zy * vec2(0.35, 0.5) + lp.x * 0.4).r;
	vec3 a = pow(COLOR.rgb, vec3(2.2)) * tom * luz;
	float cz = dot(a, vec3(0.3, 0.6, 0.1));
	a = max(mix(vec3(cz), a, 1.22), 0.0) * (0.72 + 0.34 * n + 0.28 * g);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = a;
	ROUGHNESS = clamp(UV.x + 0.12 * (n - 0.5), 0.3, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.0;
	lustro = mix(0.12 * (1.0 - UV.x), 0.7, UV.y);
	riscos = toon_hachura(lp);
	AO = toon_tinta(mat3(INV_VIEW_MATRIX) * NORMAL, riscos);
	float re = toon_recorte(1.0 - f);
	EMISSION = rim_color * (0.03 + a * 0.8) * re * rim_strength + vec3(1.0, 0.62, 0.40) * clarao * (0.05 + pow(f, 3.0) * 0.8) + cor_contorno * re * contorno;
	if (mal.a > 0.0) {
		float q = smoothstep(0.62, 0.38, g * 0.8 + (1.0 - mal.a) * 0.45);
		ALBEDO = mix(ALBEDO, mal.rgb * (0.25 + cz), q * mal.a);
		EMISSION += mal.rgb * (q * 0.10 + f * 0.6) * mal.a;
	}
	if (desfaz > 0.0) {
		float resta = dissolve_resta(lp.zy, lp.y * 0.5, desfaz);
		if (resta <= 0.0) discard;
		float b = dissolve_borda(resta);
		ALBEDO *= 1.0 - 0.8 * b;
		EMISSION += cor_desfaz.rgb * b * edge_energy;
	}
}

void light() {
	DIFFUSE_LIGHT += toon_difusa(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, riscos);
	SPECULAR_LIGHT += toon_brilho(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, ROUGHNESS, lustro) * (0.25 + ALBEDO);
}

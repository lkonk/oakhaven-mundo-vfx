shader_type spatial;
render_mode cull_disabled;
// Vento por vértice em grama, capas, crinas e estandartes, com a mesma luz toon das figuras.
// `anchor` diz onde a peça está presa. Em MultiMesh, a cor da instância tinge o pano.
#include "toon.gdshaderinc"
#include "wind_sway.gdshaderinc"

// 0 base em baixo (grama) · 1 presa em cima (estandarte) · 2 mastro em UV.x = 0 (bandeira) · 3 alfa da cor (crina)
uniform int anchor : hint_range(0, 3) = 1;
uniform float anchor_height = 1.0; // altura em metros onde está presa (estandarte) ou da planta (grama)
uniform float sway_length = 1.0; // metros da raiz à ponta
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float torn : hint_range(0.0, 1.0) = 0.0; // bainha rasgada
uniform vec4 emblem_color : source_color = vec4(0.86, 0.66, 0.30, 0.0); // alfa 0 = sem emblema

varying vec3 lp;
varying vec4 cor;
varying float peso;
varying float riscos;

void vertex() {
	lp = VERTEX;
	cor = COLOR;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raiz = MODEL_MATRIX[3].xyz;
	if (anchor == 0) peso = clamp(VERTEX.y / sway_length, 0.0, 1.0);
	else if (anchor == 1) peso = clamp((anchor_height - VERTEX.y) / sway_length, 0.0, 1.0);
	else if (anchor == 2) peso = UV.x;
	else peso = 1.0 - COLOR.a;
	vec3 d = wind_sway(raiz.xz + vec2(lp.x * 0.8, lp.z * 0.8), peso * sway_length, peso, TIME);
	w += d;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	// a normal acompanha a onda, para as faixas de luz correrem pelo pano
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	n = normalize(n + vec3(d.x, 0.0, d.z) * 1.6 * peso);
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
}

void fragment() {
	float r = texture(noise_texture, lp.xy * vec2(0.55, 0.22) + cor.a).r;
	float f = texture(noise_texture, lp.xy * vec2(2.3, 1.1)).r;
	if (torn > 0.0 && peso + (r - 0.5) * 0.55 * torn + (f - 0.5) * 0.18 * torn > 0.97) discard;
	vec3 a = texture(albedo_texture, UV).rgb * albedo_color.rgb * (anchor == 3 ? vec3(1.0) : cor.rgb);
	a *= 0.74 + 0.42 * r;
	if (emblem_color.a > 0.0) { // roda de vigia: aro, três raios e chama
		vec2 p = vec2(lp.x, lp.y - anchor_height + sway_length * 0.42) / (sway_length * 0.20);
		float l = length(p), an = atan(p.x, p.y);
		float e = smoothstep(0.10, 0.05, abs(l - 0.92)) + smoothstep(0.10, 0.05, abs(l - 0.34)) + step(0.34, l) * step(l, 0.92) * smoothstep(0.10, 0.04, abs(fract(an / TAU * 3.0 + 0.5) - 0.5) * l * 2.0);
		float borda = smoothstep(0.40, 0.42, abs(lp.x)) * step(abs(lp.x), 0.455);
		a = mix(a, emblem_color.rgb * (0.7 + 0.4 * f), clamp(e + borda, 0.0, 1.0) * emblem_color.a);
	}
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = rim_color * a * toon_recorte(abs(dot(NORMAL, VIEW))) * rim_strength * 0.4;
	riscos = toon_hachura(lp);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

void light() {
	DIFFUSE_LIGHT += toon_difusa(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, riscos);
	// pano fino contra o sol: a luz passa
	float tr = LIGHT_IS_DIRECTIONAL ? smoothstep(0.25, 0.35, dot(-NORMAL, LIGHT)) * 0.35 : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * tr * ATTENUATION / PI;
}

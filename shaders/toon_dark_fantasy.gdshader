shader_type spatial;
// O shader principal das figuras: pele, pano, couro e aço com luz em 2 ou 3 faixas, sombra índigo,
// hachura opcional, recorte forte, clarão de golpe, mal que se sofre e dissolução na morte.
// Contorno: outline.gdshader em `next_pass` (ver core/TracoFigura.gd).
#include "toon.gdshaderinc"
#include "dissolve.gdshaderinc"

uniform sampler2D cor_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float relevo = 1.0;
uniform float rugoso = 1.0;
uniform float metal = 0.0;
uniform bool usa_orm = false;
uniform bool aco = false; // cor_tex traz claro/rugosidade/ferrugem
uniform vec3 cor_brilho : source_color = vec3(0.0);
uniform float brilho = 0.0;
uniform sampler2D brilho_tex : filter_linear_mipmap, repeat_enable, hint_default_white; // onde brilha
uniform float borda : hint_range(0.0, 1.0) = 1.0; // quanto esta matéria leva de recorte
uniform float lama = 0.55; // sujidade dos pés aos joelhos
instance uniform float clarao : instance_index(0) = 0.0;
instance uniform float desfaz : instance_index(1) = 0.0;
instance uniform float contorno : instance_index(2) = 0.0; // recorta a silhueta no escuro
uniform vec3 cor_contorno : source_color = vec3(0.42, 0.72, 0.80);
instance uniform vec4 cor_desfaz : source_color, instance_index(3) = vec4(1.0, 0.35, 0.08, 1.0);
instance uniform vec4 mal : source_color, instance_index(4) = vec4(0.0); // cor do mal que sofre (gelo, fogo, veneno); a = quanto cobre
varying float alto;
varying vec3 lp;
varying float riscos;
varying float lustro;

void vertex() {
	alto = VERTEX.y;
	lp = VERTEX;
}

void fragment() {
	// colado à câmara, desfaz-se em pontos para não tapar a vista
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.0, 2.6, -VERTEX.z)) {
		discard;
	}
	vec4 c = texture(cor_tex, UV);
	vec3 a;
	float r;
	float m = metal;
	float oc = 1.0;
	if (aco) {
		a = mix(vec3(c.r) * tinta, vec3(0.13, 0.055, 0.028), c.b * 0.8);
		r = clamp(c.g * rugoso + c.b * 0.3, 0.22, 1.0);
		m = metal * (1.0 - c.b * 0.7);
	} else {
		a = c.rgb * tinta;
		r = rugoso;
		if (usa_orm) {
			vec3 o = texture(orm_tex, UV).rgb;
			oc = o.r;
			r = clamp(o.g * rugoso, 0.25, 1.0);
			m = o.b;
		}
	}
	vec4 n = texture(ruido, UV * 3.0);
	float s = lama * smoothstep(0.62, 0.05, alto + n.r * 0.35);
	a = mix(a, vec3(0.055, 0.042, 0.03), s);
	r = mix(r, 0.95, s);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = relevo;
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float f = pow(1.0 - nv, 3.5), re = toon_recorte(nv);
	ALBEDO = a * mix(1.0, oc, 0.6);
	ROUGHNESS = r;
	METALLIC = 0.0; // o aço lê-se pela mancha de brilho, não pelo reflexo
	SPECULAR = 0.0;
	lustro = mix(0.08 * (1.0 - r), 0.55, m);
	AO = oc;
	riscos = toon_hachura(lp);
	AO = oc * toon_tinta(mat3(INV_VIEW_MATRIX) * NORMAL, riscos);
	EMISSION = cor_brilho * brilho * texture(brilho_tex, UV).r + rim_color * (0.05 + a * 0.8) * re * borda * rim_strength + vec3(1.0, 0.62, 0.40) * clarao * (0.05 + f * 0.8);
	EMISSION += cor_contorno * re * contorno;
	if (mal.a > 0.0) {
		float q = smoothstep(0.62, 0.38, n.g * 0.8 + (1.0 - mal.a) * 0.45);
		ALBEDO = mix(ALBEDO, mal.rgb * (0.25 + dot(a, vec3(0.6))), q * mal.a);
		ROUGHNESS = mix(ROUGHNESS, 0.28, q * mal.a);
		EMISSION += mal.rgb * (q * 0.10 + f * 0.9) * mal.a;
	}
	if (desfaz > 0.0) {
		float resta = dissolve_resta(UV, alto * 0.5, desfaz);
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

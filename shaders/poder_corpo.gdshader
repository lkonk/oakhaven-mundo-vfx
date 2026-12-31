shader_type spatial;
// Pedra, gelo, ferro, ouro, osso e água dos poderes: matéria pintada em três tons, com veios acesos, que se parte em brasas ao sair.
render_mode cull_disabled, specular_disabled;
#include "res://shaders/poder_corpo_base.gdshaderinc"
#include "res://shaders/tinta_magia.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.05);
uniform vec3 cor_meia : source_color = vec3(0.4);
uniform vec3 cor_clara : source_color = vec3(1.0);
uniform float metal = 0.0;
uniform float rugoso = 0.5;
uniform float veios = 0.0; // fendas acesas
uniform float silhueta = 0.5; // luz no contorno
uniform float miolo = 0.0; // luz que vem de dentro (gelo, água)
uniform vec2 corre = vec2(0.0);
uniform float escala = 0.45;
uniform float tinta = 0.0; // 1 nas aparições: UV.x traz o tom esculpido (0 escuro, 1 cheio, 2 aceso)
varying vec3 mundo_n;
varying vec3 onde;

void vertex() {
	NASCE
	onde = local + semente * 7.0;
	mundo_n = NORMAL;
}

void fragment() {
	vec3 w = abs(mundo_n) / (abs(mundo_n.x) + abs(mundo_n.y) + abs(mundo_n.z) + 0.001);
	vec3 p = onde * escala;
	vec4 a = textureLod(ruido, p.zy + corre * t, 2.0) * w.x + textureLod(ruido, p.xz + corre * t, 2.0) * w.y + textureLod(ruido, p.xy + corre * t, 2.0) * w.z;
	float n = a.r;
	float corta = fim * 1.2;
	float resta = n * 0.9 + 0.05 - corta;
	if (resta < 0.0 || smoothstep(3.2, 1.4, -VERTEX.z) > n * 0.8 + 0.15) {
		discard;
	}
	vec3 nn = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = nn;
	float f = 1.0 - clamp(dot(nn, VIEW), 0.0, 1.0);
	// duas manchas de tinta, como pincel largo; a de baixo da peça é sempre a mais funda
	float mancha = fatia(0.5, n + (local.y - 0.25) * 0.22);
	ALBEDO = mix(mix(cor_funda, cor_meia, 0.42), cor_meia, mancha) * (0.88 + 0.24 * tom) * mix(0.78, 0.56, metal);
	float aceso = 0.0;
	if (tinta > 0.0) {
		float q = UV.x;
		aceso = step(1.6, q) * tinta;
		q = min(q, 1.4) + (n - 0.5) * 0.22;
		vec3 c = mix(cor_funda * 0.55, mix(cor_funda, cor_meia, 0.55), smoothstep(0.12, 0.45, q));
		c = mix(c, cor_meia, smoothstep(0.42, 0.86, q));
		c = mix(c, mix(cor_meia, cor_clara, 0.62), smoothstep(0.88, 1.30, q));
		ALBEDO = mix(ALBEDO, c * (0.92 + 0.16 * tom), tinta);
	}
	ROUGHNESS = 1.0;
	float veio = fatia(0.735, a.b) * veios * (0.75 + 0.25 * sin(t * 5.0 + semente * 6.283));
	float cima = (INV_VIEW_MATRIX * vec4(nn, 0.0)).y * 0.5 + 0.5;
	float quina = fatia(0.70, f) * silhueta; // recorte de luz na silhueta
	float topo = fatia(0.80, cima) * 0.16;
	vec3 e = cor_meia * miolo * (0.18 + 0.34 * mancha) + cor_clara * (quina * 0.42 + topo * miolo);
	e = mix(e, mix(cor_meia, cor_clara, 0.7) * 1.4, min(veio, 1.0) * mix(1.0, 0.45, metal));
	// o brilho do metal é uma faixa larga e dura que corre com a vista
	e += mix(cor_meia, cor_clara, 0.7) * metal * 0.42 * fatia(0.88, 1.0 - abs(nn.x * 0.8 + nn.y * 0.6 - 0.28));
	e += cor_clara * 1.5 * step(resta, 0.10) * step(0.001, fim) + cor_clara * pow(1.0 - vida, 3.0) * 1.2;
	e = mix(e, mix(cor_meia, cor_clara, 0.75) * (1.7 + 0.4 * sin(t * 7.0 + semente * 6.283)), aceso);
	EMISSION = e;
}

void light() {
	float l = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float k = 0.30 + 0.35 * smoothstep(0.42, 0.46, l) + 0.35 * smoothstep(0.72, 0.76, l);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * mix(0.55, 1.0, ATTENUATION) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) / PI;
}

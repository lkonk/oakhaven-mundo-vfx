shader_type spatial;
// Os objetos e as masmorras num só material: pedra, reboco, madeira, telha, ferro, pano, vidro e brasa.
// A luz é a do mundo (cel_mundo): degraus, sombra fria, brilho em mancha. Nada de cinzento lavado.
//   COLOR.rgb  tom (0.5 = a cor da fotografia)      COLOR.a  camada (x16 em 255)
//   UV         repetições da textura; no vidro, 0 a 1 dentro da janela     UV2.y  sombra das dobras, cozida
// A pedra não tem repetição crua: manchas largas, escorrências de chuva, humidade que sobe do chão, musgo
// nas arestas de cima e reboco caído. A janela é funda: vê-se a luz lá dentro a cair com a distância.
#include "cel_mundo.gdshaderinc"

uniform sampler2DArray cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray rel : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float molhado : hint_range(0.0, 1.0) = 0.0;
/** 0 de dia, 1 de noite: quanto se nota o lume dentro das casas. */
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform vec4 mundo_ceu = vec4(0.2, 0.25, 0.35, 1.0);

const int ENTULHO = 3;
const int REBOCO = 4;
const int VIGA = 5;
const int TELHA = 7;
const int ARDOSIA = 8;
const int CASCA = 9;
const int FERRO = 10;
const int TECIDO = 11;
const int VIDRO = 12;
const int BRASA = 13;
const int AGUA = 14;
const float ASPERO[12] = { 0.86, 0.80, 0.86, 0.88, 0.94, 0.80, 0.82, 0.84, 0.58, 0.92, 0.52, 0.96 };

varying vec3 v_pos;
varying vec3 v_normal;
varying float v_alto;
varying flat int v_camada;
varying flat vec3 v_casa;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = mat3(MODEL_MATRIX) * NORMAL;
	v_alto = v_pos.y - raiz.y;
	v_camada = int(COLOR.a * 15.9375 + 0.5);
	// cada construção tem o seu tom
	v_casa = fract(sin(vec3(dot(raiz.xz, vec2(12.99, 78.23)), dot(raiz.xz, vec2(39.35, 11.13)), dot(raiz.xz, vec2(73.16, 52.24)))) * 4375.85);
}

/** Uma sala por trás do vidro: o lume está ao fundo e a luz cai com a distância. */
vec3 janela(vec2 uv, vec2 mede, vec3 raio, float acaso, float longe) {
	float fundo = 0.55 + mede.x * 0.30;
	vec2 p = (uv - 0.5) * mede + raio.xy / max(raio.z, 0.25) * fundo * 0.75;
	vec2 lume = vec2((acaso - 0.5) * mede.x * 0.55, mede.y * 0.18);
	float d2 = dot((p - lume) * vec2(1.0, 0.75), (p - lume) * vec2(1.0, 0.75)) / (mede.x * mede.y + 0.05);
	float luz = exp(-d2 * 5.0) + 0.16 * exp(-d2 * 1.1);
	// para lá das ombreiras só há parede
	vec2 fora = abs(p) - mede * 0.5;
	luz *= smoothstep(0.22, -0.10, max(fora.x, fora.y));
	// caixilho de chumbo em losango
	vec2 q = uv * mede * 5.2;
	vec2 l = abs(fract(vec2(q.x + q.y, q.x - q.y)) - 0.5);
	float chumbo = smoothstep(0.045, 0.085, min(l.x, l.y) + longe);
	return mix(vec3(0.42, 0.10, 0.025), vec3(1.0, 0.54, 0.20), clamp(luz, 0.0, 1.0)) * luz * chumbo;
}

void fragment() {
	int k = v_camada;
	vec3 n = normalize(v_normal);
	float dist = length(VERTEX);
	vec4 g = texture(ruido, v_pos.xz * 0.019 + v_pos.y * vec2(0.013, 0.021));
	vec4 f = texture(ruido, v_pos.xz * 0.17 + v_pos.y * vec2(0.11, 0.15));
	float ao = UV2.y;
	if (k >= VIDRO) {
		vec3 olha = normalize(VIEW * mat3(TANGENT, -BINORMAL, NORMAL));
		float rasa = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		if (k == VIDRO) {
			float pisca = 0.90 + 0.10 * sin(TIME * 5.0 + v_casa.x * 40.0) * sin(TIME * 2.3 + COLOR.r * 30.0);
			// de dia o lume mal se nota; de noite, umas janelas acesas e outras quase apagadas
			float acesa = mix(0.10, mix(0.22, 1.0, step(0.34, COLOR.r)), noite) * pisca;
			ALBEDO = vec3(0.012, 0.014, 0.017);
			EMISSION = janela(UV, COLOR.gb * 8.0, vec3(-olha.x, olha.y, olha.z), COLOR.r, smoothstep(8.0, 26.0, dist) * 0.1) * acesa * 2.1 + mundo_ceu.rgb * (0.05 + rasa * 0.55) * (1.0 - noite * 0.6);
			ROUGHNESS = 0.16;
			SPECULAR = 0.5;
		} else if (k == BRASA) {
			ALBEDO = COLOR.rgb * 0.08;
			EMISSION = COLOR.rgb * COLOR.rgb * (1.5 + 0.7 * sin(TIME * 6.0 + v_pos.x * 5.0 + v_pos.z * 3.0) * f.r);
			ROUGHNESS = 1.0;
		} else {
			ALBEDO = vec3(0.010, 0.016, 0.018);
			EMISSION = mundo_ceu.rgb * (0.06 + rasa * 0.7);
			ROUGHNESS = 0.08;
		}
		AO = ao;
	} else {
		vec2 uv = UV;
		float perto = 1.0 - smoothstep(9.0, 16.0, dist);
		// profundidade rasa: as juntas afundam quando se olha de lado
		if (k <= ENTULHO && perto > 0.0) {
			vec3 olha = normalize(VIEW * mat3(TANGENT, -BINORMAL, NORMAL));
			float h0 = textureLod(rel, vec3(uv, float(k)), 1.0).b;
			uv -= olha.xy / max(olha.z, 0.45) * (0.75 - h0) * 0.022 * perto;
		}
		vec3 c = texture(cor, vec3(uv, float(k))).rgb;
		vec3 r = texture(rel, vec3(uv, float(k))).rgb;
		float emp = 1.0 - smoothstep(0.35, 0.75, abs(n.y)); // parede a pique
		// a mesma textura, lida muito maior, tira-lhe a repetição
		float largo = dot(texture(cor, vec3(uv * 0.23 + 0.31, float(k))).rgb, vec3(0.33));
		float medio = dot(textureLod(cor, vec3(0.5, 0.5, float(k)), 9.0).rgb, vec3(0.33));
		c *= clamp(mix(0.60, 1.06, largo / max(medio, 0.01)), 0.6, 1.5);
		c *= COLOR.rgb * 2.0;
		float aspero = ASPERO[k];
		float baixo = smoothstep(2.2, 0.1, v_alto + (g.g - 0.4) * 2.2);
		if (k == REBOCO) {
			// reboco caído: por baixo há entulho
			float caiu = smoothstep(0.60, 0.68, f.r * 0.55 + g.r * 0.45 + baixo * 0.10 + (1.0 - ao) * 0.08 + (0.5 - r.b) * 0.10) * step(0.1, COLOR.r);
			if (caiu > 0.01) {
				vec3 e = vec3(UV * 1.27, float(ENTULHO));
				c = mix(c, texture(cor, e).rgb * 0.72, caiu);
				r = mix(r, texture(rel, e).rgb, caiu);
				c *= 1.0 - 0.45 * smoothstep(0.0, 0.5, caiu) * smoothstep(1.0, 0.5, caiu);
			}
			c *= mix(vec3(1.05, 1.0, 0.90), vec3(0.86, 0.90, 0.95), v_casa.x) * mix(0.80, 1.10, v_casa.y);
		}
		// manchas largas de cor e de luz
		c *= mix(0.78, 1.36, g.r) * mix(vec3(1.08, 1.0, 0.90), vec3(0.90, 0.98, 1.08), g.b);
		// escorrências: a chuva suja a parede de cima para baixo
		float risco = texture(ruido, vec2((v_pos.x + v_pos.z) * 0.23, v_pos.y * 0.017 + g.a * 0.05)).g;
		c *= 1.0 - 0.36 * smoothstep(0.34, 0.80, risco) * emp * float(k != FERRO);
		// humidade que sobe do chão, verde-negra
		c = mix(c, c * vec3(0.40, 0.45, 0.33), baixo * 0.80 * float(k <= VIGA));
		// musgo e fuligem no que apanha chuva
		float topo = smoothstep(0.42, 0.80, n.y + (0.5 - r.b) * 0.5 + (g.r - 0.5) * 0.9);
		float vivo = float(k <= ENTULHO || k == TELHA || k == ARDOSIA || k == CASCA);
		c = mix(c, vec3(0.052, 0.060, 0.026) * mix(0.6, 1.5, f.g), topo * vivo * mix(0.35, 0.75, v_casa.z));
		if (k == TELHA) {
			c *= mix(0.70, 1.12, v_casa.y);
		}
		// contacto: escuro onde a parede encontra a terra
		float pe = smoothstep(-0.05, 0.60, v_alto + (f.b - 0.5) * 0.25);
		ao *= mix(0.55, 1.0, pe);
		c *= mix(0.70, 1.0, pe) * mix(0.80, 1.0, ao);
		float agua = molhado * mix(0.35, 0.9, max(n.y, 0.0) + risco * 0.4);
		c *= 1.0 - 0.38 * agua;
		aspero = mix(aspero, 0.30, agua * 0.8);
		float cz = dot(c, vec3(0.3, 0.59, 0.11));
		ALBEDO = max(mix(vec3(cz), c, 1.35), vec3(0.0)); // tinta, e não fotografia
		ROUGHNESS = clamp(aspero + (0.5 - r.b) * 0.16, 0.05, 1.0);
		METALLIC = k == FERRO ? 0.55 : 0.0;
		SPECULAR = k == TECIDO ? 0.1 : 0.32;
		NORMAL_MAP = vec3(r.rg, 1.0);
		NORMAL_MAP_DEPTH = k == TECIDO ? 0.4 : 1.15;
		AO = ao * mix(0.62, 1.0, r.b);
		AO_LIGHT_AFFECT = 0.30;
	}
}

void light() {
	DIFFUSE_LIGHT += cel_difusa(dot(NORMAL, LIGHT), ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL, 1.0);
	SPECULAR_LIGHT += cel_brilho(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, ROUGHNESS) * SPECULAR_AMOUNT;
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += LIGHT_COLOR * cel_recorte(NORMAL, LIGHT, VIEW) * ATTENUATION / PI;
}

shader_type spatial;
// Aviso no chão: anéis rúnicos recortados (alpha-clip) que se enchem até ao instante do golpe.
// Cada poder dá-lhe outra forma: roda, estrela, dentes, espiral, faixa com setas, leque.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
#include "res://shaders/projeta.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.2, 0.03, 0.01);
uniform vec3 cor_meia : source_color = vec3(0.95, 0.3, 0.05);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.8, 0.5);
uniform float raio = 4.5; // metros, para o traço ter sempre a mesma grossura
uniform float t = 0.0;
uniform float entra = 0.35;
uniform float bate = 1.0; // instante do golpe
uniform float ate = 1.4;
uniform float sai = 0.5;
uniform int modo = 0; // 0 redondo, 1 faixa, 2 leque
uniform float comprido = 1.0; // faixa: comprimento sobre largura
uniform float abre = 0.8; // leque: meia abertura, em rad
uniform float lados = 0.0; // estrela de n pontas
uniform float dentes = 0.0;
uniform float voltas = 0.0; // braços em espiral
uniform float runas = 18.0;
uniform float gira = 0.3;
uniform float so_beira = 0.0; // depois do golpe fica só o anel de fora

void vertex() {
	inversa = inverse(MODEL_MATRIX);
}

float traco(float d, float larg, float px) {
	return smoothstep(larg + px, larg, abs(d));
}

float runa(vec2 q, float n) {
	// letra inventada: riscos de uma grelha 3 por 3, escolhidos pela semente
	float s = fract(sin(n * 78.233) * 43758.5);
	float r = step(abs(q.x + 0.28), 0.07) * step(abs(q.y), 0.42);
	r = max(r, step(abs(q.x - 0.28), 0.07) * step(abs(q.y - (s - 0.5) * 0.4), 0.28) * step(0.3, s));
	r = max(r, step(abs(q.y - (s - 0.5) * 0.6), 0.07) * step(abs(q.x), 0.3));
	r = max(r, step(abs(q.y + q.x * (s > 0.5 ? 1.0 : -1.0)), 0.08) * step(abs(q.x), 0.3) * step(fract(s * 7.0), 0.6));
	return r;
}

void fragment() {
	vec3 p;
	if (!projeta(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, CAMERA_POSITION_WORLD, p)) {
		discard;
	}
	vec2 q = p.xz;
	float w = 0.075 / raio; // meia grossura do traço
	float px = 0.02 / raio;
	float nasce = smoothstep(0.0, entra, t);
	float cheio = clamp((t - entra * 0.6) / max(bate - entra * 0.6, 0.01), 0.0, 1.0);
	float pulso = step(bate, t) * exp(-(t - bate) * 7.0);
	float vai = clamp((t - ate) / sai, 0.0, 1.0);
	float n = textureLod(ruido, q * raio * 0.10 + 0.3, 1.5).r;
	float e = 0.0;
	float brilho = 0.0;
	float chao = 1.0; // onde o véu pinta: a faixa apaga-se nas quatro beiras
	if (modo == 1) {
		q.y *= comprido;
		float x = abs(q.x);
		float y = (1.0 * comprido - q.y) / (2.0 * comprido); // 0 no herói, 1 ao fundo
		// duas beiras finas que se apagam ao longe e um sopro que corre até ao fim: sem degraus nem barras
		float ponta = smoothstep(1.0, 0.72, y) * smoothstep(0.0, 0.05, y);
		float antes = t < bate ? 1.0 : pulso;
		chao = smoothstep(0.98, 0.45, x) * smoothstep(1.0, 0.65, y) * smoothstep(0.0, 0.25, y);
		e = traco(x - 0.95, w * 0.55, px) * step(y, nasce) * ponta;
		float longo = q.y * 0.42 + x * 0.55 + t * 1.1;
		float seta = abs(fract(longo) - 0.5);
		e = max(e, smoothstep(0.045, 0.02, seta) * smoothstep(0.62, 0.10, x) * step(y, cheio) * ponta * 0.35 * antes);
		brilho = smoothstep(0.30, 0.0, cheio - y) * step(y, cheio) * chao * antes;
		brilho *= 0.55 + 0.45 * smoothstep(0.35, 0.65, textureLod(ruido, vec2(q.x * raio * 0.16, q.y * raio * 0.03 + t * 0.6), 1.5).r);
	} else {
		float r = length(q);
		float a = atan(q.x, -q.y);
		if (r > 0.995) {
			discard;
		}
		if (modo == 2 && abs(a) > abre) {
			discard;
		}
		float ag = a + t * gira;
		float vis = step((a + PI) / TAU, nasce * 1.02);
		float fora = 0.955;
		if (dentes > 0.0) {
			fora -= 0.055 * step(0.0, sin(ag * dentes));
		}
		e = traco(r - fora, w * 1.3, px) * vis;
		e = max(e, traco(r - 0.74, w * 0.6, px) * vis);
		if (runas > 0.0) {
			float g = (ag / TAU + 0.5) * runas;
			vec2 c = vec2(fract(g) - 0.5, (r - 0.845) / 0.17);
			c.x *= TAU * 0.845 / runas / 0.17;
			e = max(e, runa(c * 1.1, floor(g) + runas) * step(abs(c.y), 0.5) * vis);
		}
		if (lados > 0.5) {
			// estrela {n/k}: cordas entre vértices do anel de dentro
			float m = 1.0;
			for (int i = 0; i < int(lados); i++) {
				float b = TAU * (float(i) + 0.5) / lados - t * gira * 1.6;
				float d = dot(q, vec2(cos(b), sin(b))) - 0.74 * cos(PI * floor(lados * 0.42) / lados);
				m = min(m, abs(d) + step(0.735, r));
			}
			e = max(e, traco(m, w * 0.6, px) * nasce);
		}
		if (voltas > 0.5) {
			float z = sin(a * voltas + log(r + 0.04) * 6.0 - t * 5.0);
			e = max(e, smoothstep(0.72, 0.8, z) * step(r, 0.72) * smoothstep(0.05, 0.2, r) * nasce);
		}
		if (modo == 2) {
			e = max(e, traco((abre - abs(a)) * r, w, px));
		}
		// o círculo enche do meio para fora: quando chega à beira, bate
		float bordo = cheio * fora;
		e = max(e, traco(r - bordo, w * (1.0 + cheio), px) * step(0.02, cheio) * step(t, bate));
		brilho = smoothstep(0.16, 0.0, bordo - r) * step(r, bordo) * step(t, bate);
		if (so_beira > 0.5 && t > bate) {
			e *= step(0.7, r);
		}
	}
	float gasto = n + 0.35 - vai * 1.4;
	float veu = (0.10 + 0.22 * cheio) * step(t, bate) * nasce * (modo == 1 ? 0.30 * chao : 1.0) + pulso * (modo == 1 ? 0.16 * chao : 0.55) + brilho * 0.45;
	float fica = smoothstep(0.30, 0.34, gasto);
	if (max(e, veu) * fica < 0.02) {
		discard;
	}
	vec3 c = mix(cor_meia, cor_clara, max(max(pulso * 0.7, brilho * 0.6), cheio * 0.2));
	ALBEDO = mix(mix(cor_funda, cor_meia, 0.55 + brilho * 0.4 + pulso * 0.4), mix(c, cor_clara, 0.55) * (1.05 + 0.5 * pulso + 0.25 * cheio), e);
	ALPHA = max(e, veu) * fica;
}

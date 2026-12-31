// aventura.gdshaderinc: o que todos os materiais do mundo partilham: grão, vento, nuvens que passam e luz pintada.
#include "cel_mundo.gdshaderinc"
#define ORIGEM vec2(-2296.0, -438.0)
#define LADO 4096.0

uniform sampler2D grao : repeat_enable, filter_linear_mipmap;
uniform vec4 vento = vec4(0.88, 0.47, 1.0, 0.0); // rumo x, rumo z, força, relógio
uniform vec4 ceu_dia = vec4(0.0, 0.0, 0.35, 0.0); // sombra das nuvens: deslocação x e z, quanto escurece; chuva

uniform vec4 vigiado = vec4(0.0); // quem se joga: ponto no peito e raio do que se abre à volta. Raio 0 desliga
uniform vec3 lente = vec3(0.0);

/** Quanto este ponto está no caminho entre a lente e o herói, de 0 a 1. Nas sombras é sempre 0. */
float no_caminho(vec3 p, vec3 vista) {
	vec3 a = vigiado.xyz - lente;
	float l = length(a);
	vec3 d = p - lente;
	float k = dot(d, a) / max(l, 0.1);
	if (vigiado.w <= 0.0 || k > l || k < 0.0 || distance(vista, lente) > 2.0) return 0.0;
	float r = vigiado.w * (0.6 + 0.4 * k / l);
	return (1.0 - smoothstep(r * 0.62, r, length(d - a * (k / l)))) * (1.0 - smoothstep(l - 0.55, l - 0.1, k));
}

float rd(vec2 p) { return texture(grao, (p + 0.5) / 256.0).r; }
float rdl(vec2 p) { return textureLod(grao, (p + 0.5) / 256.0, 0.0).r; }
float rh(vec2 p) { return texelFetch(grao, ivec2(p) & ivec2(255), 0).g; }

/** Sombra larga das nuvens que atravessa o campo. */
float nuvens_no_chao(vec2 p) {
	vec2 q = (p + ceu_dia.xy) * 0.0062;
	float n = textureLod(grao, (q + 0.5) / 256.0, 0.0).r * 0.68 + textureLod(grao, (q * 2.7 + 9.0) / 256.0, 0.0).r * 0.32;
	return 1.0 - ceu_dia.z * smoothstep(0.44, 0.58, n);
}

/** Onda de vento: 0 calmo, 1 rajada. */
float rajada(vec2 p) {
	vec2 q = p - vento.xy * vento.w * 7.0;
	float a = textureLod(grao, (q * vec2(0.055) + 3.0) / 256.0, 0.0).r;
	float b = textureLod(grao, (q * vec2(0.19) + 17.0) / 256.0, 0.0).r;
	return smoothstep(0.34, 0.86, a * 0.72 + b * 0.28);
}

/** Aperta a cor nos dois extremos: o claro não estoura ao sol, o escuro não vira buraco à sombra. */
vec3 pigmento(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float s = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(c, vec3(l), 0.34 * smoothstep(0.45, 0.95, s)); // cor viva, mas de tinta
	c *= 1.0 - 0.44 * smoothstep(0.40, 1.0, l);
	return c + max(0.17 - l, 0.0) * vec3(0.70, 0.74, 0.82);
}

// ---- o pé das coisas: um quadro à volta de quem joga com tudo o que toca no chão (ContactoMundo.gd) ----
uniform sampler2D pes : filter_linear, repeat_disable, hint_default_black;
uniform vec4 pes_em = vec4(0.0, 0.0, 1.0, 0.0); // canto x e z, lado em metros, ligado

/** 1 encostado a uma parede ou a um tronco, 0 em campo aberto. */
float contacto(vec2 p) {
	if (pes_em.w <= 0.0) return 0.0;
	vec2 u = (p - pes_em.xy) / pes_em.z;
	vec2 b = min(u, 1.0 - u);
	return textureLod(pes, u, 0.0).r * smoothstep(0.0, 0.08, min(b.x, b.y)) * pes_em.w;
}

/** Manchas de centenas de metros: x luz, y do frio ao quente. Escondem a repetição de tudo o resto. */
vec2 manchas(vec2 p) {
	return vec2(rd(p * 0.0052 + 31.0) * 0.62 + rd(p * 0.021 + 7.0) * 0.38, rd(p * 0.0037 + 83.0) * 0.7 + rd(p * 0.017 + 53.0) * 0.3);
}

// ---- o ar: distância, névoa rente ao chão e clarão do astro ----
uniform sampler2D baixios : filter_linear, repeat_disable; // o chão alisado: acima dele há encosta, abaixo há cova
uniform vec4 ar_longe = vec4(0.5, 0.6, 0.7, 0.0); // cor ao longe; quanto se perde por metro
uniform vec4 ar_perto = vec4(0.2, 0.3, 0.4, 0.9); // cor fria ao perto; o máximo que tapa
uniform vec4 ar_sol = vec4(0.0, 1.0, 0.0, 0.0); // rumo do astro; clarão no ar
uniform vec4 ar_sol_cor = vec4(1.0, 0.9, 0.7, 0.0); // cor do clarão; densidade rente ao chão
uniform vec3 ar_bruma = vec3(0.6, 0.7, 0.75); // a névoa rente ao chão apanha luz: é mais clara do que o ar
uniform vec4 ar_baixo = vec4(5.0, 1.0, 0.6, 0.0); // espessura, subida e mancha da camada rente ao chão

/** Até onde sobe a névoa neste sítio: enche as covas e pousa na água. */
float nivel_do_ar(vec2 p) {
	return max(textureLod(baixios, (p - ORIGEM) / LADO, 0.0).r, -0.75) + ar_baixo.y;
}

/** A cor do ar numa direção: azul frio ao perto, a do horizonte ao longe, e a do astro contra a luz. */
vec3 cor_do_ar(vec3 rumo, float d) {
	float s = max(dot(rumo, ar_sol.xyz), 0.0);
	s *= s;
	return mix(ar_perto.rgb, ar_longe.rgb, 1.0 - exp(-d * 0.0022)) + ar_sol_cor.rgb * (ar_sol.w * (0.25 * s + s * s * s) * (1.0 - exp(-d * 0.006)));
}

vec4 _ar(vec3 p, vec3 c, float mancha) {
	vec3 v = p - c;
	float d = length(v);
	float t = d * ar_longe.a * (1.0 - 0.4 * smoothstep(20.0, 260.0, p.y - c.y));
	float b = exp(-max(p.y - nivel_do_ar(p.xz), 0.0) / ar_baixo.x) * ar_sol_cor.w * min(d, 300.0) * smoothstep(4.0, 28.0, d) * mix(1.0, mancha, ar_baixo.z);
	return vec4(mix(cor_do_ar(v / max(d, 0.01), d), ar_bruma, 0.85 * exp(-d * 0.0035) * b / (t + b + 1e-4)), min(1.0 - exp(-t - b), ar_perto.a));
}

/** O ar entre `c` (a lente) e `p`: cor e quanto tapa. Escreve-se em FOG, ponto a ponto. */
vec4 ar(vec3 p, vec3 c) {
	vec2 m = mix(c.xz, p.xz, 0.8) - vento.xy * vento.w * 1.3; // a mancha vê-se a meio do caminho, não colada ao chão
	return _ar(p, c, smoothstep(0.30, 0.68, textureLod(grao, m * 0.0094, 0.0).r) * 1.8);
}

/** O mesmo sem manchas, para o que se calcula em cada vértice: folhas, relva e cartões. */
vec4 ar_leve(vec3 p, vec3 c) {
	return _ar(p, c, 0.95);
}

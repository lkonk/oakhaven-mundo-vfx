shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Bancos de névoa rentes ao chão. A grelha anda com quem joga, mas cada banco fica no seu sítio do mundo:
// tudo se decide aqui, sem gastar processador. Não lê a profundidade: a base apaga-se pela altura do terreno.
#include "aventura.gdshaderinc"

uniform sampler2D altura : filter_nearest, repeat_disable;
uniform float casa = 20.0; // lado de cada casa da grelha, em metros
uniform float alcance = 80.0;
uniform float bancos = 0.0; // quanta névoa anda solta, de 0 a 1

varying vec3 wp;
varying vec4 cor;
varying float chao;
varying vec4 s; // sementes: x desenho, y largura, z altura, w altura no cartão

float solo(vec2 p) {
	vec2 g = clamp((p - ORIGEM) / 4.0, vec2(0.0), vec2(1535.0));
	ivec2 i = ivec2(floor(g)); vec2 f = fract(g);
	return max(mix(mix(texelFetch(altura, i, 0).r, texelFetch(altura, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(altura, i + ivec2(0, 1), 0).r, texelFetch(altura, i + ivec2(1, 1), 0).r, f.x), f.y), -0.75);
}

void vertex() {
	vec2 k = floor(MODEL_MATRIX[3].xz / casa + 0.5);
	float a = rh(k + 11.0), b = rh(k + vec2(57.0, 5.0)), e = rh(k + vec2(3.0, 91.0));
	float t = vento.w;
	vec2 c = (k + vec2(a, b) - 0.5) * casa + vento.xy * sin(t * 0.045 + a * 40.0) * 7.0;
	float h = solo(c);
	// mais nas covas e sobre a água, pouca no alto
	float cova = smoothstep(-5.0, 3.0, nivel_do_ar(c) - h);
	float ha = step(e, bancos * cova * 1.15);
	vec3 v = CAMERA_POSITION_WORLD - vec3(c.x, h, c.y);
	float d = length(v.xz);
	vec2 f = v.xz / max(d, 0.01);
	float largo = mix(15.0, 30.0, b), alto = mix(4.0, 8.5, a);
	wp = vec3(c.x + f.y * VERTEX.x * largo, h - 0.6 + VERTEX.y * alto, c.y - f.x * VERTEX.x * largo);
	chao = solo(wp.xz);
	s = vec4(a * 37.0 + e * 11.0, largo, alto, VERTEX.y);
	float q = ha * smoothstep(9.0, 26.0, d) * (1.0 - smoothstep(alcance * 0.68, alcance * 0.96, d));
	vec3 r = normalize(wp - CAMERA_POSITION_WORLD);
	cor = vec4(mix(cor_do_ar(r, d + 140.0), ar_bruma, 0.8), q * (0.44 + 0.40 * bancos));
	if (q < 0.004) wp = vec3(c.x, -900.0, c.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0, y = s.w;
	vec2 p = vec2(UV.x * s.y * 0.85 + s.x, y * s.z * 1.3 + s.x * 3.0);
	float n = rd(p - vec2(vento.w * 0.22, 0.0)) * 0.62 + rd(p * 2.3 + vec2(vento.w * 0.31, -vento.w * 0.06)) * 0.38;
	float borda = 1.0 - x * x; borda *= borda;
	float cimo = 1.0 - smoothstep(0.25, 1.0, y + (0.5 - n) * 0.7);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * borda * cimo * smoothstep(0.28, 0.58, n) * smoothstep(-0.1, 1.1, wp.y - chao);
}

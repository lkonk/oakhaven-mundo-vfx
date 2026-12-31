shader_type spatial;
render_mode cull_disabled;
// O que está caído no chão: seixos, folhas, gravetos, ossos, cacos, fetos. Vai em MultiMesh, sem colisão.
//   COLOR.rgb cor própria     COLOR.a de que carta do mundo recebe cor: 0 nenhuma, 1/3 rocha, 2/3 terra, 1 relva
//   UV        x: 1 no que abana com o vento; y: quanto a cor clareia (a beira da folha) ou escurece (o veio)
// A folha é recortada na malha e não na transparência: menos trabalho no celular e nada a mais desenhado.
// Ao chegar ao fim do alcance encolhe até à terra: não salta nem se vê o corte.
#include "aventura.gdshaderinc"

uniform sampler2D relva : source_color, filter_linear, repeat_disable;
uniform sampler2D chao : source_color, filter_linear, repeat_disable;
uniform sampler2D rocha : source_color, filter_linear, repeat_disable;
uniform vec3 olho;
uniform float de = 0.0;
uniform float ate = 40.0;

varying float sol_livre;
varying flat vec3 cor;
varying float alto;
varying vec4 nev;
varying vec3 sitio;
varying float pedra;

void vertex() {
	vec3 pe = MODEL_MATRIX[3].xyz;
	float acaso = rh(floor(pe.xz * 8.0));
	float d = distance(pe.xz, olho.xz) + acaso * 4.0;
	float e = (1.0 - smoothstep(ate * 0.80, ate, d)) * (de < 0.5 ? 1.0 : smoothstep(de - 4.0, de, d));
	vec2 uv = (pe.xz - ORIGEM) / LADO;
	int k = int(COLOR.a * 3.0 + 0.5);
	vec3 t = k == 1 ? textureLod(rocha, uv, 0.0).rgb : (k == 2 ? textureLod(chao, uv, 0.0).rgb : textureLod(relva, uv, 0.0).rgb);
	cor = COLOR.rgb * COLOR.rgb;
	if (k > 0) cor = mix(cor, t * (dot(cor, vec3(0.33)) * 1.3 + 0.12), 0.80);
	// como no chão: o que já é claro leva mais tinta, para não ficar branco ao sol
	cor *= 1.0 - 0.52 * smoothstep(0.08, 0.42, dot(cor, vec3(0.3, 0.59, 0.11)));
	cor *= 0.72 + 0.5 * acaso;
	pedra = k == 1 ? 1.0 : 0.0;
	alto = VERTEX.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX * e, 1.0)).xyz;
	if (UV.x > 0.5) { // o feto abana, a folha caída só estremece na rajada
		float r = rajada(pe.xz), h = max(VERTEX.y, 0.0) * vento.z;
		w.xz += vento.xy * h * (0.06 + 0.34 * r) + vec2(sin(vento.w * 1.9 + pe.x), cos(vento.w * 1.6 + pe.z)) * h * 0.06;
	}
	if (e < 0.02) w.y -= 400.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	sitio = w;
	nev = ar_leve(w, CAMERA_POSITION_WORLD);
	sol_livre = nuvens_no_chao(pe.xz);
}

void fragment() {
	vec3 c = cor * UV.y * mix(0.62, 1.08, smoothstep(0.0, 0.16, alto)); // mais escuro onde assenta
	if (pedra > 0.5) { // veios e nódoas, para as faces não ficarem lisas
		float v = rd(sitio.xz * 3.1 + sitio.y * vec2(2.3, 5.1));
		c *= mix(0.74, 1.12, smoothstep(0.30, 0.62, v));
	}
	ALBEDO = pigmento(c) * (1.0 - 0.28 * ceu_dia.w);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = nev;
}

void light() {
	vec3 lc = LIGHT_COLOR;
	DIFFUSE_LIGHT += cel_difusa(dot(NORMAL, LIGHT), ATTENUATION, lc, LIGHT_IS_DIRECTIONAL, sol_livre);
}

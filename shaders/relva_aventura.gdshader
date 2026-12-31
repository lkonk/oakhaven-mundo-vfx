shader_type spatial;
render_mode cull_disabled;
// Relva e flores em tapetes que andam com quem joga. A altura, a cor e a falta dela vêm das cartas do mundo.
#include "aventura.gdshaderinc"

uniform sampler2D altura : filter_nearest, repeat_disable;
uniform sampler2D masc : filter_linear, repeat_disable;
uniform sampler2D relva : source_color, filter_linear, repeat_disable;
uniform sampler2D flor : source_color, filter_linear, repeat_disable;
uniform vec3 olho;
uniform vec4 pisa; // onde se pisa, e até onde a relva se abre
uniform vec4 poder_a = vec4(0.0); // onde um poder abriu clareira: sítio e raio
uniform vec4 poder_b = vec4(0.0);
uniform vec4 corre_a = vec4(0.0); // clareira comprida: rumo x e z, e quanto anda
uniform vec4 corre_b = vec4(0.0);
uniform vec4 tinta_a = vec4(0.0); // a cor que lá deixa e quanto a relva se deita
uniform vec4 tinta_b = vec4(0.0);
uniform float de = 0.0;
uniform float ate = 30.0;
uniform float grosso = 1.0;
uniform bool flores = false;

varying float sol_livre;
varying vec3 cor;
varying float alto;
varying vec4 nev;

void vertex() {
	vec3 pe = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 g = (pe.xz - ORIGEM) / 4.0; ivec2 i = ivec2(floor(g)); vec2 f = fract(g);
	float a = texelFetch(altura, i, 0).r, b = texelFetch(altura, i + ivec2(1, 0), 0).r, c = texelFetch(altura, i + ivec2(0, 1), 0).r, d = texelFetch(altura, i + ivec2(1, 1), 0).r;
	float h = f.x + f.y <= 1.0 ? a + f.x * (b - a) + f.y * (c - a) : d + (1.0 - f.x) * (c - d) + (1.0 - f.y) * (b - d);
	float pino = max(max(abs(b - a), abs(d - c)), max(abs(c - a), abs(d - b))) / 4.0;
	vec2 uv = (pe.xz - ORIGEM) / LADO;
	float M = textureLod(masc, uv, 0.0).r * 2.0;
	vec4 R = textureLod(relva, uv, 0.0), Y = textureLod(flor, uv, 0.0);
	float s = INSTANCE_CUSTOM.x, cl = rdl(pe.xz * 0.11), cq = rdl(pe.xz * 0.028 + 9.0);
	float dd = distance(pe.xz, olho.xz);
	float e = (1.0 - smoothstep(0.62, 0.95, pino)) * smoothstep(-0.3, 0.5, h) * (1.0 - smoothstep(0.10, 0.36, M));
	e *= (de < 0.5 ? 1.0 : smoothstep(de - 3.0, de + 5.0, dd + s * 4.0)) * (1.0 - smoothstep(ate * 0.82, ate, dd + s * ate * 0.1));
	e *= 1.0 - smoothstep(0.30, 0.75, contacto(pe.xz)); // encostada aos muros não cresce
	e *= smoothstep(0.8, 2.4, distance(vec3(pe.x, h + 0.4, pe.z), olho)); // nenhuma folha encostada à lente
	if (flores) {
		e *= step(0.80 - Y.a * 0.55, cl * 0.72 + s * 0.34);
		cor = Y.rgb * (COLOR.r > 0.8 ? 1.15 : 0.5);
		cor = mix(cor, mix(vec3(1.0, 0.72, 0.22), vec3(0.95, 0.92, 0.84), step(0.5, rdl(pe.xz * 0.05 + 3.0))), step(0.62, rdl(pe.xz * 0.16 + s * 5.0)) * (1.0 - Y.a));
		cor *= min(1.0, 0.38 / max(dot(cor, vec3(0.299, 0.587, 0.114)), 0.01)); // flor clara ao sol não estoura em branco
		if (COLOR.g < 0.3) cor = R.rgb * 0.45;
	} else {
		e *= (0.42 + 0.95 * cl) * smoothstep(0.08, 0.34, R.a) * R.a * 1.16;
		if (s > 0.62 + cl * 0.8) e = 0.0;
		float mancha = clamp(rdl(pe.xz * 0.045) * 0.62 + rdl(pe.xz * 0.013 + 5.0) * 0.5 - 0.06 + (s - 0.5) * 0.22, 0.0, 1.0);
		vec3 q = mix(R.rgb * vec3(0.50, 0.78, 0.70), R.rgb * vec3(1.24, 1.12, 0.74), smoothstep(0.24, 0.74, mancha));
		cor = mix(q * 0.42, q * 1.10, COLOR.r);
		cor = mix(cor, Y.rgb * 0.95, step(0.93 - 0.05 * Y.a, s) * COLOR.r * 0.7 * step(0.05, Y.a));
	}
	for (int k = 0; k < 2; k++) { // a magia deita a relva e deixa-lhe a cor
		vec4 pd = k == 0 ? poder_a : poder_b, tp = k == 0 ? tinta_a : tinta_b, cp = k == 0 ? corre_a : corre_b;
		if (tp.a > 0.001 && abs(pd.y - h) < 5.0) {
			pd.xz += cp.xy * clamp(dot(pe.xz - pd.xz, cp.xy), 0.0, cp.z);
			float dentro = smoothstep(pd.w * 1.08, pd.w * 0.90, distance(pe.xz, pd.xz) + s * 0.5) * tp.a;
			e *= 1.0 - 0.80 * dentro;
			cor = mix(cor, tp.rgb, 0.75 * dentro);
		}
	}
	alto = max(VERTEX.y, 0.0) * e;
	vec3 w = mat3(MODEL_MATRIX) * (VERTEX * vec3(e * grosso, e, e * grosso));
	float r = rajada(pe.xz), t = vento.w, k = alto * vento.z;
	w.xz += vento.xy * k * (0.16 + 0.95 * r) + vec2(sin(t * 2.1 + pe.x * 0.7 + pe.z), cos(t * 1.7 + pe.z * 0.8)) * k * 0.10;
	w.y -= alto * (0.08 + 0.30 * r * r) * vento.z;
	cor *= 0.90 + 0.42 * r * COLOR.r; // a rajada passa como uma onda de luz
	vec2 z = pe.xz - pisa.xz; float pd = length(z);
	float abre = smoothstep(pisa.w, pisa.w * 0.16, pd) * step(abs(pisa.y - h), 1.4);
	w.xz += z / max(pd, 0.05) * alto * 1.1 * abre; w.y *= 1.0 - 0.6 * abre;
	w += vec3(pe.x, h - 0.03, pe.z);
	if (e < 0.03) w = vec3(pe.x, -500.0, pe.z);
	nev = ar_leve(w, CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(vec3((c - a + d - b) * 0.0 - (b - a) * 0.12, 1.0, -(c - a) * 0.12) + vec3(vento.x, 0.0, vento.y) * 0.25 * r);
	sol_livre = nuvens_no_chao(pe.xz);
}

void fragment() {
	ALBEDO = clamp(cor, 0.0, 1.0) * (1.0 - 0.25 * ceu_dia.w);
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = nev;
}

void light() {
	float l = LIGHT_IS_DIRECTIONAL ? degraus(dot(NORMAL, LIGHT)) * sol_livre : smoothstep(-0.3, 0.9, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += pow(max(dot(-VIEW, LIGHT), 0.0), 4.0) * 0.7 * vec3(1.0, 0.92, 0.45) * sol_livre * ATTENUATION * LIGHT_COLOR / PI;
}

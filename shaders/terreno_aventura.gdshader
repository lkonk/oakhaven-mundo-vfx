shader_type spatial;
// O chão do mundo: uma só malha de 32 x 32 repetida em tamanhos diferentes; a altura vem da carta.
#include "aventura.gdshaderinc"

uniform sampler2D altura : filter_nearest, repeat_disable;
uniform sampler2D nor : filter_linear_mipmap, repeat_disable;
uniform sampler2D masc : filter_linear_mipmap, repeat_disable;
uniform sampler2D relva : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D chao : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rocha : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D flor : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D pintura : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brilho_noite = 0.0;

varying vec3 wp;
varying float sol_livre;

float no(ivec2 i) { return texelFetch(altura, clamp(i, ivec2(0), ivec2(1536)), 0).r; }

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	ivec2 i = ivec2(floor((w.xz - ORIGEM) / 4.0 + 0.5));
	w.y = no(i) - VERTEX.y * MODEL_MATRIX[0].x * 0.8; // a saia esconde a emenda entre tamanhos
	wp = w;
	VERTEX.y = w.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 q = wp.xz;
	vec2 uv = (q - ORIGEM) / LADO;
	float ds = length(VERTEX);
	vec4 T = texture(nor, uv * (6144.0 / 6148.0) + 0.5 / 1537.0);
	vec3 n = vec3(T.r * 2.0 - 1.0, 0.0, T.g * 2.0 - 1.0);
	n.y = sqrt(max(0.05, 1.0 - n.x * n.x - n.z * n.z));
	float inc = 1.0 - n.y;
	float a = rd(q * 0.045), b = rd(q * 0.31), d = rd(q * 2.3), g = rd(q * 0.013 + 5.0);
	vec2 um = uv + (vec2(b, d) - 0.5) * 0.0022;
	vec4 R = texture(relva, um), K = texture(chao, um), P = texture(rocha, um), Y = texture(flor, um);
	float mv = texture(masc, uv).r * 2.0; vec2 M = vec2(min(mv, 1.0), max(mv - 1.0, 0.0));
	vec4 p1 = texture(pintura, q / 9.0), p2 = texture(pintura, q.yx / 37.0);
	float longe = smoothstep(30.0, 220.0, ds);
	float erva = mix(p1.r, p2.r, 0.35 + 0.45 * longe), po = mix(p1.g, p2.g, 0.3 + 0.4 * longe);
	// campo: a sombra vai para o frio, a luz para o ouro
	float mancha = clamp(a * 0.62 + g * 0.5 + (b - 0.5) * 0.3 - 0.06, 0.0, 1.0);
	vec3 c = mix(R.rgb * vec3(0.50, 0.76, 0.70), R.rgb * vec3(1.16, 1.08, 0.78), smoothstep(0.24, 0.74, mancha));
	c *= (0.66 + 0.60 * erva) * mix(0.62, 0.80, longe);
	c = mix(c, Y.rgb * (0.75 + 0.5 * erva), Y.a * 0.55 * smoothstep(0.62, 0.8, rd(q * 0.09 + 5.0) * 0.8 + 0.2 * d) * (0.35 + 0.65 * longe));
	float nua = max(1.0 - smoothstep(0.16, 0.5, R.a), smoothstep(0.6, 0.78, rd(q * 0.07 + 9.0) * 0.75 + b * 0.25) * 0.5);
	nua = max(nua, smoothstep(0.05, 0.13, inc + (d - 0.5) * 0.05) * 0.55);
	vec3 terra = K.rgb * (0.72 + 0.34 * po) * mix(vec3(0.86, 0.92, 1.05), vec3(1.08, 1.02, 0.92), b);
	c = mix(c, terra, nua * (1.0 - 0.2 * erva));
	// praia
	float praia = (1.0 - smoothstep(0.25, 1.7, wp.y + (b - 0.5) * 1.2)) * (1.0 - smoothstep(0.1, 0.25, inc)) * (1.0 - K.a);
	c = mix(c, mix(vec3(0.62, 0.50, 0.30), K.rgb, 0.35) * (0.7 + 0.6 * po), praia * 0.85);
	// estradas e pátios
	float ter = smoothstep(0.12, 0.46, M.r + (d - 0.5) * 0.28 + (p1.g - 0.5) * 0.2);
	c = mix(c, mix(K.rgb, vec3(0.46, 0.33, 0.19), 0.62) * (0.74 + 0.32 * po) * (0.9 + 0.35 * smoothstep(0.55, 0.95, M.r)), ter * 0.94);
	float cal = smoothstep(0.2, 0.5, M.g + (b - 0.5) * 0.3 + (d - 0.5) * 0.15);
	if (cal > 0.01) {
		float ca = texture(pintura, q / 4.1).a;
		vec3 pc = mix(vec3(0.17, 0.17, 0.17), mix(vec3(0.56, 0.50, 0.42), vec3(0.42, 0.44, 0.48), rd(q * 0.7)), smoothstep(0.2, 0.62, ca)) * (0.6 + 0.6 * ca);
		pc = mix(pc, R.rgb * 0.42, smoothstep(0.62, 0.8, rd(q * 0.23 + 21.0)) * (1.0 - smoothstep(0.35, 0.55, ca)) * 0.8);
		c = mix(c, pc, cal);
	}
	// rocha em camadas, com a cor da terra
	float roc = smoothstep(0.14, 0.30, inc + (b - 0.5) * 0.10 + (d - 0.5) * 0.05);
	if (roc > 0.01) {
		vec2 wn = abs(n.xz); wn = pow(wn, vec2(4.0)); wn /= max(wn.x + wn.y, 1e-4);
		vec2 e = vec2(1.0 / 13.0, 1.0 / 10.0);
		float t1 = dot(vec2(texture(pintura, wp.zy * e).b, texture(pintura, wp.xy * e).b), wn);
		float t2 = dot(vec2(texture(pintura, wp.zy * e * 0.23 + 0.3).b, texture(pintura, wp.xy * e * 0.23 + 0.3).b), wn);
		float t = mix(t1, t2, 0.35 + 0.35 * longe);
		float faixa = rd(vec2(wp.y * 0.16 + a * 2.0, 3.0)) * 0.6 + rd(vec2(wp.y * 0.55 + b, 11.0)) * 0.4;
		vec3 pe = P.rgb * (0.32 + 0.94 * t) * mix(vec3(0.70, 0.83, 1.0), vec3(1.16, 1.0, 0.80), smoothstep(0.25, 0.75, faixa));
		if (longe < 0.98) { // de perto veem-se as fendas e as pinceladas
			vec2 fz = vec2(1.0 / 3.4, 1.0 / 2.3);
			float t3 = dot(vec2(texture(pintura, wp.zy * fz + 0.17).b, texture(pintura, wp.xy * fz + 0.17).b), wn);
			float risca = smoothstep(0.05, 0.0, abs(rd(vec2(wp.y * 0.9 + a * 5.0, dot(wp.zx, wn) * 0.10)) - 0.5));
			pe *= mix(1.0, (0.62 + 0.76 * t3) * (1.0 - 0.28 * risca), 1.0 - longe);
		}
		pe = mix(pe, R.rgb * (0.45 + 0.7 * p1.r), smoothstep(0.5, 0.7, b * 0.6 + t * 0.4) * smoothstep(0.46, 0.22, inc) * 0.85 * smoothstep(0.2, 0.5, R.a));
		c = mix(c, pe, roc);
	}
	// neve
	float nv = smoothstep(0.32, 0.6, max(K.a, smoothstep(118.0, 150.0, wp.y + (a - 0.5) * 40.0)) + (b - 0.5) * 0.4) * (1.0 - smoothstep(0.2, 0.42, inc + (d - 0.5) * 0.1)) * (1.0 - 0.7 * ter);
	c = mix(c, mix(vec3(0.52, 0.66, 0.86), vec3(0.92, 0.95, 1.0), 0.35 + 0.65 * po), nv);
	vec3 br = vec3(0.0);
	if (P.a > 0.02) {
		float q1 = smoothstep(0.25, 0.6, P.a + (b - 0.5) * 0.4), fe = abs(rd(q * 0.21 + b * 0.7) - 0.5);
		c = mix(c, vec3(0.055, 0.04, 0.045) + 0.12 * po, q1 * 0.7);
		br = vec3(2.6, 0.62, 0.08) * smoothstep(0.036, 0.004, fe) * q1 * (1.0 - ter) * (0.7 + 0.3 * sin(vento.w * 1.1 + q.x * 0.2));
	}
	// fundos e cristas
	float ao = T.b - 0.4;
	c *= mix(vec3(1.0), vec3(0.44, 0.56, 0.66), clamp(ao * 2.2, 0.0, 1.0));
	c *= 1.0 - min(ao, 0.0) * 0.8;
	float fundo = smoothstep(-0.1, -1.0, wp.y);
	c = mix(c, c * vec3(0.55, 0.72, 0.70), fundo);
	float molha = max(ceu_dia.w * 0.7, smoothstep(0.1, -0.7, wp.y + 0.2));
	c *= 1.0 - 0.3 * molha;
	ALBEDO = pigmento(c);
	EMISSION = br;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	sol_livre = nuvens_no_chao(q);
	FOG = ar(wp, CAMERA_POSITION_WORLD);
}

void light() {
	float l = LIGHT_IS_DIRECTIONAL ? degraus(dot(NORMAL, LIGHT)) * sol_livre : smoothstep(-0.25, 0.9, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
}

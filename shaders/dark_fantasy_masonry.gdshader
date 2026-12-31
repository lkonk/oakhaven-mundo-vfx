shader_type spatial;
// As construções do mundo: silharia, reboco, telha, tábua, vitral. Tudo em metros, preso ao mundo.
// Manchas largas por cima da repetição, pedra gasta que luz, pé escuro onde a parede entra na terra,
// e janelas com sala por trás: de dia vê-se o escuro lá dentro, de noite o lume ao fundo. O alfa da cor diz de que é feita cada face; UV vem em metros.
// 0 liso 1 silharia 2 taipa 3 telha 4 tábua 5 janela 6 vitral 7 carvão 8 brasa 9 gelo 10 lume 11 metal 12 runa
// 13 pedra com neve 14 água 15 rocha viva 16 pedra talhada 17 hera 18 reboco 19 calçada
#include "aventura.gdshaderinc"

uniform sampler2D pintura : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pintura_chao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D altura : filter_nearest, repeat_disable;
uniform float noite = 0.0;
uniform float sinos = 0.0;

varying vec3 wp;
varying vec3 wn;
varying flat float pad;
varying float sol_livre;
varying float gasto;
varying float do_chao; // metros acima do terreno

float no(ivec2 i) { return texelFetch(altura, clamp(i, ivec2(0), ivec2(1024)), 0).r; }

/** Uma sala atrás da parede: devolve a cor e quanto o lume de lá chega ao que se vê. */
vec4 sala(vec3 p, vec3 olha, vec3 n, out float acesa) {
	vec3 s = normalize(vec3(n.z, 0.0, -n.x));
	vec3 t = vec3(dot(p, s), p.y, 0.0), r = vec3(dot(olha, s), olha.y, max(-dot(olha, n), 0.08));
	vec3 casa = vec3(3.1, 2.9, 2.3);
	vec2 q = floor(t.xy / casa.xy), f = t.xy - q * casa.xy;
	float ac = rh(q + 11.0);
	// até à parede do fundo, ao lado ou ao teto, o que vier primeiro
	vec2 k2 = (step(vec2(0.0), r.xy) * casa.xy - f) / (r.xy + vec2(1e-4) * (step(vec2(0.0), r.xy) * 2.0 - 1.0));
	float k = min(casa.z / r.z, min(k2.x, k2.y));
	vec3 h = vec3(f, 0.0) + r * k;
	vec3 lume = vec3(casa.x * mix(0.25, 0.75, ac), 0.75, casa.z * 0.72);
	vec3 d = h - lume;
	float luz = 1.0 / (1.0 + dot(d, d) * 1.5);
	float fundo = step(casa.z - 0.02, h.z);
	// prateleiras e vigas: riscas escuras no fundo e nos lados
	float risca = mix(step(0.12, fract(h.z * 1.7)), step(0.16, fract(h.y * 1.35 + ac)) * mix(0.7, 1.0, step(0.3, fract(h.x * 2.3 + ac * 5.0))), fundo);
	acesa = step(0.34, rh(q + 47.0));
	return vec4(mix(vec3(0.16, 0.13, 0.12), vec3(0.34, 0.24, 0.17), risca) * mix(0.55, 1.0, fundo), luz);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	pad = floor(COLOR.a * 255.0 / 8.0 + 0.5);
	vec2 g = clamp((wp.xz - ORIGEM) / 4.0, vec2(0.0), vec2(1023.9));
	ivec2 i = ivec2(g);
	vec2 e = g - vec2(i);
	do_chao = wp.y - mix(mix(no(i), no(i + ivec2(1, 0)), e.x), mix(no(i + ivec2(0, 1)), no(i + ivec2(1, 1)), e.x), e.y);
}

void fragment() {
	// postes, toldos e caixas entre a lente e o herói abrem-se; a parede ao longo da qual se anda, não
	if (length(VERTEX) < 14.0) {
		float cm = no_caminho(wp, CAMERA_POSITION_WORLD) * smoothstep(0.2, 0.55, abs(dot(normalize(wn), normalize(vigiado.xyz - lente))));
		if (cm * 0.9 > fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;
	}
	int P = int(pad + 0.5);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	// as cores vieram de um mundo mais escuro: sobem de luz e ganham cor
	float cz = dot(base, vec3(0.3, 0.6, 0.1));
	base = max(mix(vec3(cz), base, 1.28), 0.0);
	base = base * 1.4 / (1.0 + base * 0.85);
	vec3 c = base, br = vec3(0.0);
	vec2 uv = UV;
	float ds = length(VERTEX), perto = 1.0 - smoothstep(14.0, 70.0, ds);
	float gm = rd(wp.xz * 0.45 + wp.y * 0.35), gx = rd(uv * 7.0 + wp.xz), hm = 0.5, rug = 1.0;
	float quente = smoothstep(0.25, 0.75, rd(wp.xz * 0.16 + wp.y * 0.21 + 7.0));
	if (P == 1 || P == 13) {
		vec2 g = uv / vec2(0.84, 0.4); float fi = floor(g.y); g.x += 0.5 * mod(fi, 2.0) + rh(vec2(fi, 3.0)) * 0.4;
		vec2 q = floor(g), f = fract(g); float t = texture(pintura, uv / 2.9 + rh(q) * 3.0).r;
		float bo = min(min(f.x, 1.0 - f.x) * 0.84, min(f.y, 1.0 - f.y) * 0.4) + (t - 0.5) * 0.05, j = mix(0.86, smoothstep(0.0, 0.05, bo), perto);
		c *= (0.42 + 0.58 * j) * (0.66 + 0.5 * rh(q + 40.0)) * (0.62 + 0.8 * t) * mix(vec3(0.84, 0.92, 1.08), vec3(1.12, 1.02, 0.88), quente);
		c *= 1.0 + 0.34 * perto * smoothstep(0.1, 0.0, (1.0 - f.y) * 0.4);
		c = mix(c, c * vec3(0.52, 0.74, 0.34) + vec3(0.0, 0.012, 0.0), smoothstep(0.52, 0.76, gm + 0.18 * t) * 0.72 * float(P == 1));
		hm = t * 0.5 + j * 0.5;
		rug = mix(0.97, 0.58, smoothstep(0.5, 0.85, t) * smoothstep(0.45, 0.8, rh(q + 71.0))); // umas pedras estão polidas, outras não
		if (P == 13) c = mix(c, vec3(0.70, 0.78, 0.92), smoothstep(0.62, 0.92, 0.95 * max(wn.y, 0.0) + 0.55 * (rd(wp.xz * 0.9 + wp.y * 0.7) - 0.3)));
	} else if (P == 2 || P == 18) {
		float t = texture(pintura, uv / 3.3).a, r = abs(rd(uv * 1.7 + 4.0) - 0.5);
		c *= (0.62 + 0.72 * t) * mix(vec3(0.90, 0.95, 1.05), vec3(1.06, 1.0, 0.9), quente);
		c *= mix(1.0, 0.76 + 0.24 * smoothstep(0.0, 0.02, r), perto * step(0.55, rd(uv * 0.6)));
		float ti = P == 18 ? smoothstep(0.66, 0.69, rd(uv * 1.1 + wp.xz * 0.13) + 0.06 * (t - 0.5)) * step(0.4, rh(floor(wp.xz * 0.09))) : 0.0;
		if (ti > 0.01) { vec2 g = uv / vec2(0.27, 0.1); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 fb = abs(fract(g) - 0.5); float k = smoothstep(0.5, 0.4, max(fb.x, fb.y)); c = mix(c, mix(vec3(0.24, 0.18, 0.13), vec3(0.62, 0.27, 0.15) * (0.7 + 0.6 * rh(floor(g))), mix(0.8, k, perto)), ti); }
		c = mix(c, c * vec3(0.55, 0.62, 0.5), smoothstep(0.62, 0.95, gm + 0.2 * t) * 0.6); hm = t;
	} else if (P == 3) {
		vec2 g = uv / vec2(0.36, 0.32); g.x += 0.5 * mod(floor(g.y), 2.0); vec2 q = floor(g), f = fract(g); float t = rh(q), tp = texture(pintura, uv / 3.1).b;
		c *= 1.18; c *= (0.60 + 0.72 * t) * (0.7 + 0.6 * tp) * mix(0.92, 1.22 - 0.62 * smoothstep(0.5, 1.0, f.y), perto) * (1.0 - perto * 0.45 * smoothstep(0.41, 0.5, abs(f.x - 0.5)));
		c *= mix(vec3(0.86, 0.88, 1.06), vec3(1.14, 1.0, 0.84), t);
		c = mix(c, vec3(0.20, 0.30, 0.08) * (0.6 + 0.8 * tp), smoothstep(0.62, 0.84, gm + 0.22 * t) * 0.62); hm = 1.0 - f.y;
	} else if (P == 4 || P == 7) {
		float v = floor(uv.x / 0.23), f = fract(uv.x / 0.23), t = texture(pintura, vec2(uv.x, uv.y * 0.6) / 1.9 + rh(vec2(v, 2.0))).g;
		c *= (0.62 + 0.5 * rh(vec2(v, 1.0))) * (0.5 + 1.0 * t) * (1.0 - 0.5 * perto * smoothstep(0.41, 0.5, abs(f - 0.5))) * mix(vec3(0.88, 0.92, 1.06), vec3(1.14, 1.02, 0.86), quente); hm = t;
		if (P == 7) { c *= 0.3; br = vec3(1.0, 0.2, 0.03) * smoothstep(0.72, 0.9, rd(wp.xz * 2.3 + wp.y * 3.0)) * (0.25 + 0.2 * sin(vento.w * 2.0 + wp.x)); }
	} else if (P == 5) {
		vec2 f = abs(fract(uv / vec2(0.2, 0.25)) - 0.5); float gr = smoothstep(0.5, 0.4, max(f.x, f.y)), ac = step(0.32, rh(floor(wp.xz * 0.31) + floor(wp.y * 0.35)));
		float viva; vec3 olha = normalize(wp - CAMERA_POSITION_WORLD); vec4 dentro = sala(wp, olha, wn, viva);
		vec3 vidro = mix(vec3(0.75, 0.80, 0.70), vec3(1.0, 0.86, 0.62), rh(floor(uv / vec2(0.2, 0.25)) + 5.0)) * (0.7 + 0.5 * gx);
		float rasa = pow(1.0 - abs(dot(olha, wn)), 3.0);
		br = dentro.rgb * vidro * (vec3(1.0, 0.46, 0.13) * dentro.a * viva * noite * 6.0 + vec3(0.05, 0.08, 0.13) * (1.0 - noite) * (0.5 + dentro.a)) * mix(0.85, gr, perto);
		c = mix(vec3(0.05, 0.035, 0.025), mix(vec3(0.02, 0.03, 0.045), vec3(0.34, 0.46, 0.56), rasa) + vec3(0.02) * gx, gr);
		rug = mix(0.9, 0.36, gr);
	} else if (P == 6) {
		vec2 g = uv * 3.0, q = floor(g), f = abs(fract(g) - 0.5); float gr = smoothstep(0.5, 0.4, max(f.x, f.y)), t = rh(q); vec3 v = mix(mix(vec3(0.9, 0.12, 0.06), vec3(0.95, 0.55, 0.12), step(0.4, t)), vec3(0.12, 0.3, 0.7), step(0.7, t));
				// a luz do vitral vem de um ponto lá dentro, que se desloca com quem olha: nunca é uma chapa acesa
		float viva; vec4 dentro = sala(wp, normalize(wp - CAMERA_POSITION_WORLD), wn, viva);
		br = v * gr * mix(0.55, 1.15, rh(q + 8.0)) * (0.03 + dentro.a * (0.16 + 1.25 * max(noite, sinos))) * (0.85 + 0.15 * sin(vento.w * 0.7 + t * 6.0)); c = v * 0.24 * gr; rug = 0.4;
	} else if (P == 8) {
		float e = rd(wp.xz * 1.6 + vec2(vento.w * 0.12, -vento.w * 0.07) + wp.y), k = abs(e - 0.5 + 0.25 * (rd(wp.xz * 5.0 + vento.w * 0.1) - 0.5)); c = vec3(0.05, 0.03, 0.025); br = vec3(2.8, 0.7, 0.1) * (smoothstep(0.13, 0.0, k) + 0.25 * smoothstep(0.3, 0.05, k));
	} else if (P == 9) {
		float e = rd(wp.xz * 2.0 + wp.y * 2.0), k = abs(rd(wp.xy * 1.7 + wp.z) - 0.5); c = mix(vec3(0.30, 0.56, 0.74), vec3(0.76, 0.92, 1.0), e) * (0.75 + 0.4 * gx) + 0.3 * smoothstep(0.04, 0.0, k); br = vec3(0.05, 0.16, 0.24) * (0.4 + e);
	} else if (P == 10) {
		float e = rd(uv * 4.0), k = smoothstep(0.62, 0.74, rd(uv * 2.3 + 3.0)); c *= 0.55 + 0.6 * gx; br = base * (0.2 + 1.9 * k) * (0.75 + 0.25 * sin(vento.w * 1.3 + wp.x * 0.7 + wp.z * 0.4)) * (0.7 + 0.4 * e);
	} else if (P == 11) {
		c *= 0.5 + 0.7 * gx; float fe = smoothstep(0.55, 0.85, gm + 0.3 * gx); c = mix(c, vec3(0.30, 0.13, 0.06), fe * 0.7); rug = mix(0.38, 0.95, fe);
	} else if (P == 12) {
		vec2 g = uv / vec2(0.42, 0.55), q = floor(g), f = fract(g) - 0.5; float t = rh(q), l = min(abs(f.x + (t - 0.5) * 0.3), min(abs(f.x * 0.6 + f.y * (t > 0.5 ? 1.0 : -1.0) * 0.7), abs(f.y - (t - 0.5) * 0.5))); float r = smoothstep(0.06, 0.02, l) * step(abs(f.x), 0.34) * step(abs(f.y), 0.38) * step(0.42, rh(q + 19.0)); c *= 0.6 + 0.5 * gx; br = vec3(0.25, 1.1, 0.95) * r * (0.6 + 0.4 * sin(vento.w * 1.1 + t * 6.0));
	} else if (P == 14) {
		vec2 p = wp.xz; float a = rd(p * 0.8 + vec2(vento.w * 0.3, vento.w * 0.13)), b = rd(p * 2.1 - vec2(vento.w * 0.22, vento.w * 0.34)); c = mix(vec3(0.03, 0.20, 0.24), vec3(0.12, 0.48, 0.50), smoothstep(0.4, 0.7, a * 0.6 + b * 0.45)); br = vec3(0.32, 0.5, 0.52) * smoothstep(0.6, 0.72, a * 0.55 + b * 0.5) * 0.3;
	} else if (P == 15 || P == 16) {
		vec2 an = abs(wn.xz) + 0.001; an /= an.x + an.y; float t = mix(dot(vec2(texture(pintura, wp.zy / 7.0).b, texture(pintura, wp.xy / 7.0).b), an), texture(pintura, wp.xz / 6.0).g, smoothstep(0.55, 0.8, wn.y));
		c *= (0.34 + 0.98 * t) * mix(vec3(0.66, 0.80, 1.02), vec3(1.14, 1.02, 0.86), quente);
		float g1 = rd(wp.xz * 0.23), mu = smoothstep(0.35, 0.85, wn.y + 0.55 * (g1 - 0.5) + 0.3 * (t - 0.5)); hm = t;
		if (COLOR.b > COLOR.g * 1.09) c = mix(c, vec3(0.70, 0.78, 0.92), smoothstep(0.4, 0.62, wn.y + 0.4 * (t - 0.5)));
		else c = mix(c, vec3(0.26, 0.40, 0.12) * (0.6 + 0.8 * t), mu * (P == 15 ? 0.7 : 0.5) * step(base.r, base.g * 1.5));
	} else if (P == 17) {
		vec2 g = uv / 0.17, q = floor(g), id = q; float m = 9.0;
		for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 o = q + vec2(float(x), float(y)); float s = rh(o + 90.0); vec2 d = g - o - 0.5 - (vec2(s, fract(s * 37.7)) - 0.5) * 0.7; float a = (fract(s * 91.3) - 0.5) * 2.2, cs = cos(a), sn = sin(a); d = vec2(d.x * cs - d.y * sn, d.x * sn + d.y * cs); float k = length(d * vec2(1.12, 1.0)) + 0.16 * abs(d.x) - 0.12 * cos(atan(d.x, -d.y) * 3.0); if (k < m) { m = k; id = o; } }
		float cv = rd(uv * 1.5 + wp.xz * 0.7) * 0.65 + rd(uv * 4.3 + 3.0) * 0.35; if (m > mix(0.75, 0.58, perto) || cv < 0.27) discard; float t = rh(id + 2.0); c = mix(vec3(0.10, 0.26, 0.12), vec3(0.42, 0.56, 0.16), t) * (1.15 - 0.7 * m); c = mix(c, vec3(0.70, 0.30, 0.10), step(0.9, t));
	} else if (P == 19) {
		float ca = texture(pintura_chao, wp.xz / 4.1).a; c = mix(vec3(0.10, 0.10, 0.12), mix(vec3(0.38, 0.33, 0.26), vec3(0.25, 0.27, 0.32), rd(wp.xz * 0.7)), smoothstep(0.2, 0.62, ca)) * (0.6 + 0.6 * ca); hm = ca; rug = mix(0.98, 0.56, smoothstep(0.45, 0.8, ca) * smoothstep(0.35, 0.7, rd(wp.xz * 0.11 + 40.0)));
	} else { vec2 lado = wp.xy; if (abs(wn.y) > 0.6) lado = wp.xz; else if (abs(wn.x) > 0.6) lado = wp.zy; float t = texture(pintura, lado / 2.3).a; c *= (0.6 + 0.76 * t) * mix(vec3(0.9, 0.95, 1.05), vec3(1.08, 1.01, 0.9), quente); hm = t; }
	if (P != 8 && P != 10 && P != 14) {
		// manchas largas, humidade que sobe do chão e o escuro do pé da parede
		vec2 mm = manchas(wp.xz + wp.y * 3.0);
		c *= mix(0.80, 1.16, smoothstep(0.25, 0.75, mm.x)) * mix(vec3(0.90, 0.97, 1.10), vec3(1.08, 1.0, 0.88), smoothstep(0.25, 0.75, mm.y));
		float parede = 1.0 - smoothstep(0.45, 0.8, abs(wn.y));
		float mol = smoothstep(2.4, 0.2, do_chao + (gm - 0.5) * 2.6) * parede;
		c = mix(c, c * vec3(0.52, 0.62, 0.50), mol * 0.62);
		c *= mix(vec3(1.0), vec3(0.46, 0.48, 0.62), smoothstep(0.55, -0.05, do_chao + (gx - 0.5) * 0.3) * parede);
		// a chuva risca a parede de cima para baixo
		float risco = rd(vec2((wp.x + wp.z) * 1.3, wp.y * 0.05 + 60.0));
		c *= 1.0 - 0.26 * smoothstep(0.52, 0.80, risco) * parede * perto;
		rug = mix(rug, 0.46, ceu_dia.w * 0.8);
	}
	c *= 1.0 - 0.28 * ceu_dia.w;
	c *= 1.0 - 0.40 * smoothstep(0.22, 0.60, dot(c, vec3(0.3, 0.59, 0.11))); // cal e cantaria ao sol não ficam brancas
	ALBEDO = pigmento(c);
	EMISSION = br;
	vec3 n = wn, dx = dFdx(wp), dy = dFdy(wp);
	vec3 gr = (cross(dy, n) * dFdx(hm) + cross(n, dx) * dFdy(hm)) / (abs(dot(dx, cross(dy, n))) + 1e-5) * sign(dot(dx, cross(dy, n)));
	n = normalize(n - clamp(gr * 0.035 * perto, vec3(-0.45), vec3(0.45)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rug;
	gasto = rug;
	METALLIC = P == 11 ? 0.6 : 0.0;
	SPECULAR = 0.0;
	sol_livre = nuvens_no_chao(wp.xz);
	FOG = ar(wp, CAMERA_POSITION_WORLD);
}

void light() {
	vec3 lc = LIGHT_COLOR;
	float att = ATTENUATION;
	DIFFUSE_LIGHT += cel_difusa(dot(NORMAL, LIGHT), att, lc, LIGHT_IS_DIRECTIONAL, sol_livre);
	SPECULAR_LIGHT += cel_brilho(NORMAL, LIGHT, VIEW, att * sol_livre, lc, gasto);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += lc * cel_recorte(NORMAL, LIGHT, VIEW) * sol_livre / PI;
}

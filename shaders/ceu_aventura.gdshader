shader_type sky;
render_mode use_debanding;
// Céu pintado: três cores em altura, nuvens de algodão com luz de lado, estrelas, via láctea e meteoros.
uniform sampler2D grao : repeat_enable, filter_linear_mipmap;
uniform sampler2D pintura : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_topo : source_color;
uniform vec3 cor_meio : source_color;
uniform vec3 cor_horizonte : source_color;
uniform vec3 cor_nuvem : source_color;
uniform vec3 cor_nuvem_luz : source_color;
uniform vec3 cor_astro : source_color;
uniform float brilho_astro = 1.0;
uniform float raio_astro = 0.03;
uniform float nuvens : hint_range(0.0, 1.0) = 0.5;
uniform float estrelas : hint_range(0.0, 1.0) = 0.0;
uniform float relogio = 0.0;
uniform vec4 bruma = vec4(0.5, 0.6, 0.7, 0.0); // o ar ao rés do horizonte: cor (linear) e quanto
uniform vec3 clarao = vec3(0.0); // o mesmo clarão que o ar do mundo leva, para as serras se fundirem no céu
uniform float raios = 0.0; // raios do astro entre as nuvens

float g(vec2 p) { return textureLod(grao, (p + 0.5) / 256.0, 0.0).r; }
float fb(vec2 p) { return g(p) * 0.5 + g(p * 2.1 + 7.0) * 0.27 + g(p * 4.3 + 3.0) * 0.15 + g(p * 8.9 + 1.0) * 0.08; }
float ac(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float estrela(vec3 d, float e, float corte) {
	// casas num cubo aberto, para as estrelas serem redondas em todo o céu
	vec3 m = abs(d); vec2 u; float f;
	if (m.y >= m.x && m.y >= m.z) { u = d.xz / m.y; f = 1.0; } else if (m.x >= m.z) { u = d.zy / m.x; f = d.x > 0.0 ? 2.0 : 3.0; } else { u = d.xy / m.z; f = d.z > 0.0 ? 4.0 : 5.0; }
	u *= e; vec2 q = floor(u), r = fract(u) - 0.5; float s = ac(q + f * 57.0);
	vec2 o = (vec2(ac(q + 3.0 + f), ac(q + 9.0 + f)) - 0.5) * 0.6;
	return step(corte, s) * smoothstep(0.16, 0.02, length(r - o)) * (0.45 + 0.55 * ac(q + 21.0)) * (0.75 + 0.25 * sin(relogio * (1.0 + 2.0 * s) + s * 700.0));
}

/** Fila de algodão perto do horizonte: cor e quanto tapa. */
vec4 cumulos(float az, vec3 d, vec3 l, float a) {
	vec2 um = vec2(az * 5.2 + relogio * 0.0016, d.y * 7.5);
	float base = 0.30 * g(vec2(az * 2.6 + 4.0, 5.0)) + 0.17 * g(vec2(az * 7.0, 9.0));
	float cu = fb(um * vec2(1.5, 2.2)), topo_n = (base + 0.05 + nuvens * 0.10) * 1.05 - d.y;
	float k = smoothstep(-0.02, 0.05, topo_n * 0.9 + (cu - 0.5) * 0.52 - 0.075 + 0.05 * nuvens);
	vec2 ls = normalize(vec2(sin(atan(l.x, l.z) - az), 0.55 + l.y)) * 0.55;
	float som = fb((um + ls) * vec2(1.5, 2.2));
	float luz = clamp(0.5 + (cu - som) * 3.2 + smoothstep(0.16, 0.0, topo_n) * 0.55 - 0.18, 0.0, 1.0);
	luz = mix(luz, floor(luz * 4.0 + 0.5) / 4.0, 0.35) * (0.86 + 0.28 * textureLod(pintura, um * 0.35, 1.0).a);
	vec3 nu = mix(cor_nuvem, cor_nuvem_luz, luz) + cor_astro * exp(-a * 4.0) * 0.35 * min(brilho_astro, 1.4);
	return vec4(mix(nu, cor_horizonte, 0.55 * smoothstep(0.20, 0.0, d.y)), k * 0.96 * (1.0 - 0.35 * estrelas));
}

void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 l = LIGHT0_DIRECTION;
	float a = acos(clamp(dot(d, l), -1.0, 1.0));
	vec3 c = mix(cor_horizonte, cor_meio, smoothstep(0.0, 0.26, y));
	c = mix(c, cor_topo, smoothstep(0.16, 0.78, y));
	// largas pinceladas no céu limpo
	vec2 u0 = d.xz / (y + 0.35);
	c *= 0.94 + 0.12 * fb(u0 * vec2(1.4, 3.0));
	if (estrelas > 0.01) {
		vec3 eixo = normalize(vec3(0.62, 0.42, -0.66)); // a via láctea é uma faixa à volta deste eixo
		float f = dot(d, eixo), faixa = exp(-f * f * 11.0);
		vec3 k = normalize(cross(eixo, vec3(0.0, 1.0, 0.0))); vec2 vm = vec2(atan(dot(d, k), dot(d, cross(k, eixo))) * 4.0, f * 7.0);
		float n = fb(vm * 1.3), n2 = fb(vm * 3.1 + 11.0), po = smoothstep(0.44, 0.62, fb(vm * vec2(1.1, 2.2) + 31.0));
		vec3 via = mix(vec3(0.10, 0.26, 0.62), vec3(0.62, 0.36, 0.72), smoothstep(0.35, 0.65, n)) * smoothstep(0.28, 0.72, n) + vec3(0.72, 0.82, 1.0) * smoothstep(0.50, 0.72, n2) * 0.5;
		float alt = smoothstep(0.0, 0.22, d.y);
		c += via * faixa * (1.0 - 0.72 * po * exp(-f * f * 60.0)) * 0.62 * estrelas * alt;
		c += (estrela(d, 34.0, 0.90) * 1.5 + estrela(d, 78.0, 0.90 - 0.22 * faixa) * 0.85) * mix(vec3(0.75, 0.86, 1.0), vec3(1.0, 0.92, 0.78), g(d.xz * 40.0)) * estrelas * alt;
		// meteoros: um de cada vez, em rumos diferentes
		for (int i = 0; i < 2; i++) {
			float ti = relogio / (7.0 + float(i) * 4.0) + float(i) * 0.37, ci = floor(ti), fi = fract(ti) * 9.0;
			if (fi > 1.0) continue;
			vec3 p0 = normalize(vec3(ac(vec2(ci, 1.0 + float(i))) - 0.5, 0.35 + 0.4 * ac(vec2(ci, 4.0)), ac(vec2(ci, 8.0 + float(i))) - 0.5)), ru = normalize(cross(p0, vec3(0.3, 1.0, 0.2)) + vec3(0.0, -0.5, 0.0));
			vec3 ca = p0 + ru * (fi * 0.55 - 0.1); vec3 di = d / max(dot(d, p0), 0.05) - ca; float ao = dot(di, ru), la = length(di - ru * ao);
			c += vec3(0.8, 0.92, 1.0) * step(ao, 0.0) * smoothstep(-0.26, 0.0, ao) * smoothstep(0.0035, 0.0, la) * (1.0 - fi) * 2.4 * estrelas * step(0.0, dot(d, p0));
		}
	}
	// astro
	float disco = smoothstep(raio_astro, raio_astro * 0.9, a);
	float mancha = g((d.xz - l.xz) * 90.0);
	c = mix(c, cor_astro * brilho_astro * mix(1.0, mix(0.70, 1.0, smoothstep(0.3, 0.6, mancha)), estrelas), disco);
	c += cor_astro * (exp(-a * 11.0) * 0.40 + exp(-a * 3.2) * 0.17) * min(brilho_astro, 1.5);
	// nuvens altas, finas
	vec2 u = d.xz / (d.y + 0.16) + relogio * vec2(0.0022, 0.0012);
	float fi = smoothstep(0.52, 0.80, fb(u * vec2(1.6, 4.6))) * smoothstep(0.04, 0.3, d.y);
	c = mix(c, mix(cor_nuvem_luz, c, 0.25), fi * (0.16 + 0.4 * nuvens));
	// cúmulos: fila de algodão perto do horizonte e bancos por cima
	if (d.y > -0.05) {
		// ao dar a volta toda, o desenho das nuvens não fecha: junta-se uma ponta à outra
		float az = atan(d.x, d.z), beira = smoothstep(2.75, 3.1416, abs(az)) * 0.5;
		vec4 cm = cumulos(az, d, l, a);
		if (beira > 0.0) cm = mix(cm, cumulos(az - sign(az) * 6.28318, d, l, a), beira);
		c = mix(c, cm.rgb, cm.a);
		float b = fb(u * 0.95), kb = smoothstep(0.66 - nuvens * 0.22, 0.80 - nuvens * 0.22, b) * smoothstep(0.10, 0.34, d.y);
		float lb = clamp(0.62 + (b - fb((u + normalize(l.xz + 1e-3) * 0.16) * 0.95)) * 4.0, 0.0, 1.0);
		c = mix(c, mix(cor_nuvem, cor_nuvem_luz, lb) + cor_astro * exp(-a * 3.0) * 0.2, kb * 0.9 * (1.0 - 0.3 * estrelas));
	}
	if (raios > 0.01 && a < 1.5) {
		vec3 ex = normalize(cross(l, vec3(0.0, 1.0, 0.001))), ey = cross(ex, l);
		float an = atan(dot(d, ey), dot(d, ex)) * 9.0;
		float ra = g(vec2(an, relogio * 0.10)) * 0.6 + g(vec2(an * 2.7 + 30.0, relogio * 0.16)) * 0.4;
		c += cor_astro * smoothstep(0.46, 0.72, ra) * smoothstep(0.03, 0.16, a) * exp(-a * 2.6) * raios * smoothstep(-0.02, 0.08, d.y);
	}
	float cs = max(dot(d, l), 0.0); cs *= cs;
	float hz = bruma.a * exp(-y * 8.5) * (0.82 + 0.36 * g(d.xz * 14.0 + vec2(relogio * 0.01, y * 34.0)));
	c = mix(c, bruma.rgb + clarao * (0.25 * cs + cs * cs * cs), clamp(hz, 0.0, 0.96));
	COLOR = mix(c, mix(cor_horizonte, bruma.rgb + clarao * (0.25 * cs + cs * cs * cs), bruma.a), smoothstep(0.015, -0.03, d.y));
}

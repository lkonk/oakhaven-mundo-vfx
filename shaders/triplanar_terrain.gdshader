shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// O chão do mundo num só material: planícies, encostas, estradas e rochas soltas.
// Tudo é projetado em espaço de mundo. O chão vem de cima; a rocha usa os dois planos que melhor a
// apanham, por isso nada estica nas encostas. De cada vez lêem-se só as duas matérias mais fortes,
// e é a altura de cada textura que decide a fronteira: a erva entra pelas juntas da calçada.
//   COLOR  r lama   g erva   b rocha   a cinza       (o que falta para 1 é manta de floresta)
//   UV2    x estrada: 1 terra batida, 2 calçada      y erva seca
//   UV     x concavidade (0.5 = plano)               y sombra de contacto (1 = nenhuma)
uniform sampler2DArray cor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray rel : repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
/** Chuva: 0 seco, 1 encharcado. */
uniform float molhado : hint_range(0.0, 1.0) = 0.0;
uniform float relevo : hint_range(0.0, 2.0) = 1.0;
uniform float neve_altura = 47.0;
uniform float nivel_agua = -3.4;
uniform vec4 mundo_ceu = vec4(0.2, 0.25, 0.35, 1.0);

const int ERVA = 0;
const int SECA = 1;
const int MATA = 2;
const int LAMA = 3;
const int ROCHA = 4;
const int CINZA = 5;
const int NEVE = 6;
const int TERRA = 7;
const int CALCADA = 8;
// a erva pinta-se por cima com malha: o chão dela fica mais fundo, para não brilhar entre os tufos
const vec3 TOM[9] = { vec3(0.66, 0.72, 0.66), vec3(0.50, 0.58, 0.74), vec3(1.0), vec3(1.0), vec3(1.0), vec3(2.1, 2.05, 2.1), vec3(1.0), vec3(0.84, 0.84, 0.90), vec3(0.95) };
const float ASPERO[9] = { 0.94, 0.96, 0.92, 0.62, 0.84, 0.97, 0.66, 0.93, 0.70 };

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = mat3(MODEL_MATRIX) * NORMAL;
}

int maior(vec3 w) {
	if (w.y > w.x && w.y > w.z) {
		return 1;
	}
	return w.x > w.z ? 0 : 2;
}

vec2 plano(int eixo, vec3 p) {
	if (eixo == 1) {
		return p.xz;
	}
	return vec2(eixo == 0 ? p.z : p.x, -p.y);
}

vec3 vira(int eixo, vec2 t) {
	if (eixo == 1) {
		return vec3(t.x, 0.0, -t.y);
	}
	return eixo == 0 ? vec3(0.0, t.y, t.x) : vec3(t.x, t.y, 0.0);
}

// por extenso: índice variável num vetor dá aviso ao compilar no 4.7
float eixo(vec3 v, int e) {
	return e == 0 ? v.x : (e == 1 ? v.y : v.z);
}

vec3 tira(vec3 v, int e) {
	return e == 0 ? vec3(-1.0, v.yz) : (e == 1 ? vec3(v.x, -1.0, v.z) : vec3(v.xy, -1.0));
}

void fragment() {
	vec3 p = v_world_pos;
	vec3 n = normalize(v_world_normal);
	vec3 px = dFdx(p);
	vec3 py = dFdy(p);
	float dist = length(VERTEX);
	vec4 g = texture(ruido, p.xz * 0.0057);
	vec4 f = texture(ruido, p.xz * 0.071 + 0.37);
	float grao = f.r - 0.5;

	// ---- quanto há de cada matéria
	float via = max(UV2.x + (f.b - 0.5) * 0.9 * step(0.03, UV2.x), 0.0);
	float laje = smoothstep(1.15, 1.65, via);
	float batida = smoothstep(0.30, 0.70, via) * (1.0 - laje);
	float solto = 1.0 - smoothstep(0.30, 0.70, via);
	float seco = smoothstep(0.30, 0.70, UV2.y + (g.b - 0.5) * 0.7);
	float alto = smoothstep(neve_altura - 8.0, neve_altura + 8.0, p.y + (g.r - 0.5) * 34.0 + grao * 9.0);
	float sem = solto * (1.0 - alto);
	float q[9];
	q[ERVA] = COLOR.g * (1.0 - seco) * sem;
	q[SECA] = COLOR.g * seco * sem;
	q[MATA] = max(1.0 - COLOR.r - COLOR.g - COLOR.a, 0.0) * sem;
	q[LAMA] = COLOR.r * sem;
	q[ROCHA] = 0.0;
	q[CINZA] = COLOR.a * sem;
	q[NEVE] = alto * solto;
	q[TERRA] = batida;
	q[CALCADA] = laje;
	int a = ERVA;
	int b = SECA;
	float pa = -1.0;
	float pb = -1.0;
	float pc = 0.0;
	for (int i = 0; i < 9; i++) {
		if (q[i] > pa) { pc = pb; pb = pa; b = a; pa = q[i]; a = i; }
		else if (q[i] > pb) { pc = pb; pb = q[i]; b = i; }
		else if (q[i] > pc) { pc = q[i]; }
	}
	pc = max(pc, 0.0);
	pa -= pc;
	pb = max(pb - pc, 0.0);
	float t = pb / max(pa + pb, 0.001);

	// ---- chão visto de cima
	vec2 uv = p.xz * 0.31;
	vec4 ra = texture(rel, vec3(uv, float(a)));
	vec4 rb = texture(rel, vec3(uv, float(b)));
	float m = clamp((t - 0.5) * 2.0 + 0.5 + (rb.b - ra.b) * 0.7, 0.0, 1.0) * smoothstep(0.0, 0.14, t);
	vec3 c = mix(texture(cor, vec3(uv, float(a))).rgb * TOM[a], texture(cor, vec3(uv, float(b))).rgb * TOM[b], m);
	vec3 r = mix(ra.rgb, rb.rgb, m);
	float h = r.b;
	float aspero = mix(ASPERO[a], ASPERO[b], m);
	vec3 dobra = vira(1, r.rg * 2.0 - 1.0);
	// manchas largas: é isto que esconde a repetição
	c *= mix(0.66, 1.34, g.g) * mix(0.88, 1.12, f.g);
	c *= mix(vec3(1.07, 1.0, 0.90), vec3(0.90, 0.98, 1.06), smoothstep(0.25, 0.75, g.a));

	// ---- rocha, onde o chão se empina ou onde o vértice o pede
	float pedra = max(smoothstep(0.34, 0.66, COLOR.b + grao * 0.55), smoothstep(0.80, 0.67, n.y + grao * 0.16));
	pedra *= mix(0.15, 1.0, solto);
	if (pedra > 0.004) {
		vec3 w = abs(n);
		int e1 = maior(w);
		int e2 = maior(tira(w, e1));
		vec2 k = clamp((vec2(eixo(w, e1), eixo(w, e2)) - 0.5773) / 0.4227, 0.0, 1.0);
		k.x = max(k.x, 0.02);
		k /= k.x + k.y;
		// ao longe a mesma rocha lê-se em grande; a troca faz-se pixel a pixel
		float gr = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float s = dist + gr * 50.0 > 120.0 ? 0.031 : 0.155;
		vec3 d = p + (f.xyz - 0.5) * 0.5;
		vec3 u1 = vec3(plano(e1, d) * s, float(ROCHA));
		vec3 u2 = vec3(plano(e2, d) * s, float(ROCHA));
		vec4 r1 = textureGrad(rel, u1, plano(e1, px) * s, plano(e1, py) * s);
		vec4 r2 = textureGrad(rel, u2, plano(e2, px) * s, plano(e2, py) * s);
		vec3 cr = textureGrad(cor, u1, plano(e1, px) * s, plano(e1, py) * s).rgb * k.x + textureGrad(cor, u2, plano(e2, px) * s, plano(e2, py) * s).rgb * k.y;
		vec3 dr = vira(e1, r1.rg * 2.0 - 1.0) * k.x + vira(e2, r2.rg * 2.0 - 1.0) * k.y;
		float hr = r1.b * k.x + r2.b * k.y;
		// ao pé, um segundo grão mais fino: de perto a pedra não fica lisa
		float ao_pe = 1.0 - smoothstep(9.0, 26.0, dist);
		if (ao_pe > 0.0) {
			vec4 mi = textureGrad(rel, vec3(plano(e1, d) * 0.71, float(ROCHA)), plano(e1, px) * 0.71, plano(e1, py) * 0.71);
			cr *= mix(1.0, 0.45 + 1.15 * mi.b, ao_pe);
			dr += vira(e1, mi.rg * 2.0 - 1.0) * 0.7 * ao_pe;
			hr = mix(hr, hr * 0.6 + mi.b * 0.4, ao_pe);
		}
		// camadas de pedra de idades diferentes
		float faixa = texture(ruido, vec2(p.y * 0.043 + g.r * 0.35, 0.5 + g.b * 0.2)).r;
		cr *= mix(0.62, 1.22, faixa) * mix(vec3(1.08, 1.0, 0.90), vec3(0.90, 0.98, 1.08), g.b) * mix(0.55, 1.12, hr);
		// o que assenta em cima dela: musgo, cinza ou neve
		float topo = smoothstep(0.50, 0.80, n.y + dr.y * 0.35 + grao * 0.5 + (0.5 - hr) * 0.6);
		vec3 manta = mix(vec3(0.050, 0.056, 0.024), vec3(0.085, 0.080, 0.080), COLOR.a) * mix(0.55, 1.35, f.a) * mix(0.45, 1.55, r.b);
		cr = mix(cr, manta, topo * 0.82 * (1.0 - alto) * (1.0 - COLOR.r * 0.6));
		cr = mix(cr, vec3(0.42, 0.47, 0.55) * mix(0.75, 1.05, f.g), smoothstep(0.35, 0.62, n.y + grao * 0.35 + (0.5 - hr) * 0.4) * alto);
		pedra = clamp((pedra - 0.5) * 2.2 + 0.5 + (hr - h) * 0.6, 0.0, 1.0) * smoothstep(0.0, 0.2, pedra);
		c = mix(c, cr, pedra);
		h = mix(h, hr, pedra);
		aspero = mix(aspero, mix(0.92, 0.74, hr), pedra);
		dobra = mix(dobra, dr * 1.25, pedra);
	}

	// ---- dobras, contacto com as construções e água
	float cova = UV.x * 2.0 - 1.0;
	float fundo = mix(0.42, 1.0, h);
	c *= mix(0.74, 1.06, h) * (1.0 - clamp(cova, 0.0, 1.0) * 0.45 + clamp(-cova, 0.0, 1.0) * 0.22) * mix(0.40, 1.0, UV.y);
	float cota = p.y - nivel_agua;
	float ensopa = max(smoothstep(1.5, 0.10, cota + grao * 0.8), molhado * 0.75 * (1.0 - alto));
	c *= mix(1.0, 0.56, ensopa) * mix(vec3(1.0), vec3(0.62, 0.80, 0.86), smoothstep(-0.1, -1.6, cota));
	aspero = mix(aspero, 0.34, ensopa * mix(1.0, 0.55, h));
	// poças: só no chão liso, nos baixos da textura
	float poca = molhado * smoothstep(0.90, 0.97, n.y) * smoothstep(0.46, 0.30, h * 0.6 + f.a * 0.5) * (1.0 - pedra) * smoothstep(0.1, 0.6, via + COLOR.r);
	c *= mix(1.0, 0.45, poca);
	aspero = mix(aspero, 0.07, poca);
	dobra *= 1.0 - poca * 0.95;
	vec3 nm = normalize(n + dobra * relevo * mix(1.0, 0.7, ensopa));
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = aspero;
	SPECULAR = mix(0.22, 0.5, max(poca, ensopa * 0.5));
	EMISSION = mundo_ceu.rgb * poca * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.7;
	AO = fundo * mix(0.55, 1.0, UV.y);
	AO_LIGHT_AFFECT = 0.25;
}

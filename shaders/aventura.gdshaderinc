// aventura.gdshaderinc: o que todos os materiais do mundo partilham: grão, vento, nuvens que passam e luz pintada.
#define ORIGEM vec2(-3072.0, -662.0)
#define LADO 6144.0

uniform sampler2D grao : repeat_enable, filter_linear_mipmap;
uniform vec4 vento = vec4(0.88, 0.47, 1.0, 0.0); // rumo x, rumo z, força, relógio
uniform vec4 ceu_dia = vec4(0.0, 0.0, 0.35, 0.0); // sombra das nuvens: deslocação x e z, quanto escurece; chuva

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

/** Luz com três degraus moles, como tinta: a sombra nunca é preta. */
float degraus(float nl) {
	float l = smoothstep(-0.16, 0.78, nl) * 3.0;
	float f = fract(l);
	return mix(l, floor(l) + smoothstep(0.28, 0.72, f), 0.42) / 3.0;
}

/** Aperta a cor nos dois extremos: o claro não estoura ao sol, o escuro não vira buraco à sombra. */
vec3 pigmento(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float s = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(c, vec3(l), 0.34 * smoothstep(0.45, 0.95, s)); // cor viva, mas de tinta
	c *= 1.0 - 0.44 * smoothstep(0.40, 1.0, l);
	return c + max(0.13 - l, 0.0) * vec3(0.62, 0.70, 0.86);
}

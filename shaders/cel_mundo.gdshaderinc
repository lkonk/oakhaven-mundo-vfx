// cel_mundo.gdshaderinc: a luz de tudo o que não é figura: chão, rocha, casas, objetos.
// Três degraus, sombra índigo saturada (nunca cinzenta), brilho em mancha onde a pedra está gasta ou molhada
// e um recorte claro contra a luz. As figuras têm a sua em toon.gdshaderinc.

group_uniforms cel;
uniform vec3 sombra_fria : source_color = vec3(0.17, 0.24, 0.62);
uniform float sombra_forca : hint_range(0.0, 1.0) = 0.16;
uniform float recorte_forca : hint_range(0.0, 1.0) = 0.22;
group_uniforms;

/** Luz com três faixas, a mesma ideia das figuras com o corte um pouco mais mole. */
float degraus(float nl) {
	float l = smoothstep(-0.16, 0.78, nl) * 3.0;
	float f = fract(l);
	return mix(l, floor(l) + smoothstep(0.38, 0.62, f), 0.78) / 3.0;
}

/** Luz difusa. `livre` é o que as nuvens deixam passar. No lume o corte é na forma, não na distância. */
vec3 cel_difusa(float nl, float att, vec3 cor, bool astro, float livre) {
	if (!astro) return cor * smoothstep(-0.2, 0.9, nl) * att / PI;
	float t = degraus(nl) * livre * att;
	return (cor * t + sombra_fria * dot(cor, vec3(0.3, 0.59, 0.11)) * sombra_forca * (1.0 - t)) / PI;
}

/** Brilho em dois degraus. Acima de 0.8 de rugosidade não há nada: a pedra seca não luz. */
vec3 cel_brilho(vec3 n, vec3 l, vec3 v, float att, vec3 cor, float rugoso) {
	float q = 1.0 - smoothstep(0.34, 0.80, rugoso);
	if (q <= 0.0) return vec3(0.0);
	float k = pow(max(dot(n, normalize(l + v)), 0.0001), mix(90.0, 14.0, rugoso));
	return cor * q * att * step(0.0, dot(n, l)) * (0.35 * smoothstep(0.20, 0.28, k) + 0.65 * smoothstep(0.62, 0.72, k)) * 0.42 / PI;
}

/** Aresta acesa contra o astro: separa o muro e o penedo do que está por trás. */
float cel_recorte(vec3 n, vec3 l, vec3 v) {
	float f = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	return recorte_forca * smoothstep(0.66, 0.86, f) * smoothstep(0.1, 0.8, -dot(v, l)) * smoothstep(-0.55, 0.1, dot(n, l));
}

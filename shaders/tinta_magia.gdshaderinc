// tinta_magia.gdshaderinc: como se pinta toda a magia do jogo. Quatro tons chapados, contorno de tinta e um miolo que brilha.
// `d` é a distância à beira da forma: 0 na beira, 1 bem dentro. Só o miolo passa de 1 e acende o Glow.

/** Corte limpo, mas nunca serrilhado. */
float fatia(float a, float x) {
	float w = max(fwidth(x) * 0.8, 0.012);
	return smoothstep(a - w, a + w, x);
}

/** Tinta funda na beira, cor no corpo, claro por dentro, e o miolo em brasa. `claro` 0 a 1: quanto do corpo é claro.
 *  Um terço da passagem é macio: dá volume à mancha sem lhe tirar o corte. */
vec3 pinta_magia(float d, vec3 funda, vec3 meia, vec3 clara, float claro, float brasa) {
	float a = 0.72 - claro * 0.34, b = 1.00 - claro * 0.38;
	vec3 c = mix(funda * 0.55, mix(funda, meia, 0.42), fatia(0.05, d));
	c = mix(c, mix(funda, meia, mix(0.72, 1.0, smoothstep(0.14, a, d))), fatia(0.16, d));
	c = mix(c, mix(meia, clara, mix(0.34, 0.80, smoothstep(a, b, d))), fatia(a, d));
	return mix(c, clara * mix(1.0, brasa, smoothstep(b, b + 0.22, d)), fatia(b, d));
}

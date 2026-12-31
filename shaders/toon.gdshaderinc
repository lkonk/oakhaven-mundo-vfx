// toon.gdshaderinc: a luz de todas as figuras. 2 ou 3 faixas secas, sombra de cor fria, hachura e recorte (rim).
// Quem inclui chama toon_difusa() e toon_brilho() dentro de light(), e toon_recorte() em fragment().

group_uniforms toon;
uniform int bands : hint_range(2, 3) = 3; // quantas faixas de luz
uniform float band_softness : hint_range(0.0, 0.3) = 0.035; // 0 = corte a direito
uniform vec3 shadow_color : source_color = vec3(0.19, 0.20, 0.46); // índigo: a sombra nunca é cinzenta
uniform float shadow_strength : hint_range(0.0, 1.5) = 0.55;
group_uniforms hachura;
uniform float hatch_strength : hint_range(0.0, 1.0) = 0.0; // 0 desliga
uniform float hatch_scale : hint_range(4.0, 120.0) = 30.0; // riscos por metro
uniform vec3 hatch_light = vec3(0.0, 1.0, 0.0); // para onde está o astro, no mundo: só há riscos do lado contrário
group_uniforms recorte;
uniform vec3 rim_color : source_color = vec3(0.62, 0.78, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float rim_width : hint_range(0.05, 0.9) = 0.34;
group_uniforms;

/** Parte a luz (0 a 1) em faixas. A última é sempre 1 e a primeira é a sombra. */
float toon_faixas(float x) {
	float s = max(band_softness, fwidth(x) * 0.75);
	float a = smoothstep(0.50 - s, 0.50 + s, x);
	return bands < 3 ? a : a * 0.62 + 0.38 * smoothstep(0.76 - s, 0.76 + s, x);
}

/** Riscos cruzados presos ao corpo. `p` em metros; ao longe desaparecem em vez de tremer. */
float toon_hachura(vec3 p) {
	if (hatch_strength <= 0.0) return 0.0;
	vec2 q = vec2(p.x + p.z + p.y, p.x - p.z - p.y) * hatch_scale;
	vec2 w = fwidth(q);
	vec2 r = smoothstep(vec2(0.30) + w, vec2(0.30) - w, abs(fract(q) - 0.5) + 0.12);
	return hatch_strength * max(r.x, r.y * 0.7) * (1.0 - smoothstep(0.35, 0.8, max(w.x, w.y)));
}

/** Quanto os riscos tapam a luz ambiente (vai em AO). `nm` é a normal no mundo. */
float toon_tinta(vec3 nm, float riscado) {
	return 1.0 - 0.9 * riscado * smoothstep(0.22, -0.12, dot(nm, hatch_light));
}

/** Luz difusa de uma lâmpada. `riscado` vem de toon_hachura(), calculada em fragment(). */
vec3 toon_difusa(vec3 n, vec3 l, float att, vec3 cor_da_luz, bool astro, float riscado) {
	float meia = clamp(dot(n, l), -1.0, 1.0) * 0.5 + 0.5;
	if (!astro) return cor_da_luz * toon_faixas(meia) * att / PI; // lume e magia: o corte é na forma, não na distância
	float t = toon_faixas(meia * mix(0.42, 1.0, att)); // a sombra projetada entra no mesmo corte
	float forca = dot(cor_da_luz, vec3(0.3, 0.59, 0.11)) * shadow_strength;
	return (cor_da_luz * t + shadow_color * forca * (1.0 - t) * (1.0 - riscado)) / PI;
}

/** Brilho em mancha, com borda dura: aço, couro molhado, olhos. */
vec3 toon_brilho(vec3 n, vec3 l, vec3 v, float att, vec3 cor_da_luz, float rugoso, float quanto) {
	if (quanto <= 0.0) return vec3(0.0);
	float h = max(dot(n, normalize(l + v)), 0.0);
	float k = pow(h, mix(120.0, 10.0, rugoso));
	return cor_da_luz * (smoothstep(0.46, 0.54, k) * quanto * att * step(0.0, dot(n, l)) / PI);
}

/** Recorte de Fresnel com corte limpo: separa a figura da penumbra. */
float toon_recorte(float nv) {
	return smoothstep(1.0 - rim_width - 0.06, 1.0 - rim_width + 0.10, 1.0 - clamp(nv, 0.0, 1.0));
}

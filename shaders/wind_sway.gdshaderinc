// wind_sway.gdshaderinc: balanço ao vento por vértice, preso na base.
group_uniforms vento;
uniform vec2 wind_direction = vec2(0.88, 0.47);
uniform float wind_strength : hint_range(0.0, 2.0) = 0.35; // metros que a ponta anda
uniform float wind_speed : hint_range(0.0, 8.0) = 2.2;
uniform float wind_ripple : hint_range(0.0, 1.0) = 0.35; // tremor miúdo por cima da onda larga
group_uniforms;

/** Quanto o ponto se desloca, no mundo. `solta`: 0 na raiz, 1 na ponta. `pe` dá a fase, para nada balançar igual. */
vec3 wind_sway(vec2 pe, float ao_longo, float solta, float seg) {
	float fase = pe.x * 0.37 + pe.y * 0.53;
	float rajada = 0.62 + 0.38 * sin(seg * 0.43 + fase * 0.6) * sin(seg * 0.29 + fase * 0.23 + 1.7);
	float onda = sin(seg * wind_speed + fase - ao_longo * 2.6);
	float miudo = sin(seg * wind_speed * 2.7 + fase * 2.1 - ao_longo * 7.0) * wind_ripple;
	vec2 d = normalize(wind_direction), l = vec2(-d.y, d.x);
	vec2 h = d * (0.55 + 0.45 * onda) + l * (0.32 * onda + 0.5 * miudo);
	return vec3(h.x, -0.28 * (0.55 + 0.45 * onda), h.y) * (solta * solta * wind_strength * rajada);
}

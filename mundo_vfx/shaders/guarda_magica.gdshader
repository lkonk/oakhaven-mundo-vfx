shader_type spatial;
// Guarda mágica de um inimigo: casca fina com o risco da cor que a parte. Anéis = Controle, setas = Força, dentes = Dano.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.6, 0.36, 1.0);
uniform int modo = 0;
uniform float resta = 1.0; // 1 inteira, 0 partida
uniform float clarao = 0.0;

float risco(float d, float l) {
	float w = max(fwidth(d), 0.004);
	return 1.0 - smoothstep(l - w, l + w, abs(d));
}

void fragment() {
	float f = abs(dot(normalize(NORMAL), VIEW));
	float borda = smoothstep(0.62, 0.18, f);
	vec2 u = vec2(UV.x * 8.0 + TIME * 0.25, UV.y * 5.0);
	vec2 p = fract(u) - 0.5;
	float d;
	if (modo == 0) {
		d = length(p * vec2(1.0, 1.15)) - 0.30;
	} else if (modo == 1) {
		d = abs(p.x) * 0.9 - 0.16 + p.y * 0.6;
	} else {
		d = abs(p.x) + abs(p.y) * 0.6 - 0.26;
	}
	float desenho = risco(d, 0.045) * smoothstep(0.08, 0.3, UV.y) * smoothstep(0.92, 0.7, UV.y);
	float buraco = textureLod(ruido, UV * vec2(2.0, 1.2), 2.0).g;
	float inteira = smoothstep(-0.03, 0.03, buraco - (1.0 - resta) * 0.75);
	float racha = (1.0 - smoothstep(0.0, 0.07, abs(buraco - (1.0 - resta) * 0.75))) * step(resta, 0.99);
	float k = (borda * 0.75 + desenho * (0.30 + 0.5 * borda) + 0.05) * inteira + racha * 0.8 + clarao * 0.7 * inteira;
	ALBEDO = mix(cor, vec3(1.0), clamp(racha * 0.6 + clarao * 0.5 + borda * borda * 0.25, 0.0, 0.8)) * k * smoothstep(1.0, 3.0, -VERTEX.z);
}

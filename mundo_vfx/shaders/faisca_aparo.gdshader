shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A faísca do aparo perfeito: uma estrela de pontas finas e desiguais, virada para a câmera.
// k vai de 0 (choque) a 1 (apagada). Curta e pequena: é um estalo, não um clarão de ecrã.

uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float volta = 0.0;
uniform vec4 cor_fora = vec4(1.0, 0.42, 0.10, 1.0);
uniform vec4 cor_dentro = vec4(1.0, 0.95, 0.82, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(0.0, 0.0, 0.45, 0.0));
}

float ponta(vec2 p, float a, float longe, float fina) {
	vec2 d = vec2(cos(a), sin(a));
	float ao_longo = abs(dot(p, d));
	float de_lado = abs(dot(p, vec2(-d.y, d.x)));
	float corpo = max(1.0 - ao_longo / longe, 0.0);
	return smoothstep(fina * corpo * corpo + 0.0015, 0.0, de_lado) * corpo;
}

void fragment() {
	vec2 p = UV - 0.5;
	float abre = 1.0 - pow(1.0 - min(k * 3.2, 1.0), 3.0);
	float some = 1.0 - smoothstep(0.35, 1.0, k);
	float s = 0.0;
	s += ponta(p, volta, 0.50 * abre, 0.030 * some);
	s += ponta(p, volta + 1.45, 0.34 * abre, 0.024 * some);
	s += ponta(p, volta + 0.72, 0.21 * abre, 0.017 * some);
	s += ponta(p, volta + 2.31, 0.25 * abre, 0.017 * some);
	float miolo = smoothstep(0.052 * some + 0.001, 0.0, length(p));
	float forca = clamp(s + miolo, 0.0, 1.0);
	ALBEDO = mix(cor_fora.rgb, cor_dentro.rgb, smoothstep(0.25, 0.8, forca)) * 1.25;
	ALPHA = forca * some;
}

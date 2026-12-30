shader_type spatial;
// O que um poder deixa no chão enquanto dura: brasas, gelo, água negra, lama de sombra, relva de luz.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/projeta.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.05);
uniform vec3 cor_meia : source_color = vec3(0.4);
uniform vec3 cor_clara : source_color = vec3(1.0);
uniform float raio = 4.5;
uniform float t = 0.0;
uniform float de = 0.0;
uniform float entra = 0.5;
uniform float ate = 5.0;
uniform float sai = 0.8;
uniform float comprido = 1.0;
uniform float racha = 1.0; // fendas acesas
uniform float onda = 0.0; // anéis de água
uniform float roda = 0.0; // remoinho
uniform float tapa = 0.75; // quanto cobre o chão
uniform float lume = 1.0;

void vertex() {
	inversa = inverse(MODEL_MATRIX);
}

void fragment() {
	vec3 p;
	if (t < de || !projeta(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, CAMERA_POSITION_WORLD, p)) {
		discard;
	}
	vec2 q = p.xz * vec2(1.0, comprido);
	float r = comprido > 1.01 ? max(abs(p.x), abs(p.z) * 0.98) : length(p.xz);
	float s = smoothstep(0.0, entra, t - de);
	float f = clamp((t - ate) / sai, 0.0, 1.0);
	vec2 u = q * raio * 0.11;
	if (roda != 0.0) {
		float g = roda * (t * 1.4 + 2.6 / (r + 0.35));
		u = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * u;
	}
	vec4 n = texture(ruido, u + 0.13);
	vec4 m = texture(ruido, u * 2.7 - onda * t * 0.03);
	float beira = s * (1.0 - f * 0.55) - (n.r - 0.5) * 0.42;
	float dentro = smoothstep(beira, beira - 0.07, r);
	if (dentro <= 0.01) {
		discard;
	}
	float fenda = smoothstep(0.60, 0.80, max(n.b, m.b * 0.92)) * racha;
	float anel = onda * smoothstep(0.90, 1.0, sin(r * raio * 4.2 - t * 5.5 + n.r * 5.0) * 0.5 + 0.5);
	float risco = roda != 0.0 ? smoothstep(0.62, 0.72, m.r) : 0.0;
	float orla = smoothstep(beira - 0.16, beira - 0.03, r);
	float quente = (fenda + anel * 0.7 + risco * 0.6) * (1.0 - f) + orla * 0.35 * (1.0 - f);
	vec3 c = mix(cor_funda * 0.7, cor_meia, clamp(quente, 0.0, 1.0));
	c = mix(c, cor_clara, smoothstep(0.9, 1.6, quente) * 0.75) * (0.55 + 0.7 * n.r);
	ALBEDO = c * lume;
	ALPHA = dentro * clamp(tapa + quente * 0.6, 0.0, 0.96) * (1.0 - f * f);
}

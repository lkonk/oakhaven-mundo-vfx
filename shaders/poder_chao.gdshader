shader_type spatial;
// O que um poder deixa no chão enquanto dura: brasas, gelo, água negra, lama de sombra, relva de luz.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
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
	vec4 n = textureLod(ruido, u + 0.13, 1.6);
	vec4 m = textureLod(ruido, u * 1.7 - onda * t * 0.03, 1.8);
	float beira = s * (1.0 - f * 0.55) - (n.r - 0.5) * mix(0.42, 0.20, onda);
	float d = beira - r; // para dentro da mancha
	if (d <= 0.0) {
		discard;
	}
	float fenda = fatia(0.775 + 0.07 * (1.0 - min(racha, 1.0)), max(n.b, m.b * 0.95)) * step(0.01, racha);
	// água: argolas finas e largas entre si, que abrem do meio e se apagam na beira
	float volta = r * raio * 1.9 - t * 3.2 + n.r * 1.6;
	float anel = onda * fatia(0.93, sin(volta) * 0.5 + 0.5) * smoothstep(1.0, 0.25, r) * step(0.35, m.r);
	float risco = roda != 0.0 ? fatia(0.58, m.r) : 0.0;
	float vivo = 1.0 - f;
	float orla = 1.0 - fatia(0.085, d);
	vec3 lago = mix(cor_funda * 0.45, mix(cor_funda, cor_meia, 0.50), smoothstep(0.25, 1.0, r + (n.r - 0.5) * 0.35));
	lago = mix(lago, mix(cor_funda, cor_meia, 0.62), smoothstep(0.54, 0.62, m.r) * 0.30); // reflexos largos e macios
	vec3 c = mix(cor_funda * 0.80, mix(cor_funda, cor_meia, 0.30), fatia(0.52, n.r)) * mix(0.75, 1.15, smoothstep(0.0, 0.9, r));
	c = mix(c, lago, min(onda, 1.0));
	c = mix(c, cor_meia, clamp(risco * 0.7 + anel * 0.75, 0.0, 1.0) * vivo);
	c = mix(c, mix(cor_meia, cor_clara, 0.55) * 1.2, clamp(fenda, 0.0, 1.0) * vivo);
	c = mix(c, cor_clara * 1.25, fatia(0.825 + 0.07 * (1.0 - min(racha, 1.0)), max(n.b, m.b * 0.95)) * step(0.01, racha) * vivo);
	orla = max(orla * mix(1.0, 0.75, onda), onda * (smoothstep(0.05, 0.0, abs(d - 0.17 - 0.03 * sin(t * 2.0))) * 0.55)); // espuma na beira e outra linha logo atrás
	c = mix(c, mix(cor_meia, cor_clara, mix(0.35, 0.65, onda)), orla * vivo);
	ALBEDO = c * mix(1.0, lume, 0.35);
	ALPHA = smoothstep(0.0, 0.02, d) * clamp(tapa + 0.12 + max(fenda, orla) * 0.4, 0.0, 0.97) * (1.0 - f * f);
}

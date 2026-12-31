shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Anel de choque deitado: empurra a imagem e leva à frente um traço de tinta clara, com pontas atrás.
uniform sampler2D ecra : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 cor : source_color = vec3(1.0, 0.7, 0.4);
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float forca = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float raio = 1.0 - pow(1.0 - k, 3.0);
	float d = (r - raio * 0.92) / 0.09;
	float a = exp(-d * d) * (1.0 - k);
	vec2 dir = normalize((VIEW_MATRIX * vec4(p.x, 0.0, p.y, 0.0)).xy + vec2(1e-5));
	float ang = atan(p.y, p.x);
	float dentes = abs(fract(ang * 14.0 / 6.28318) - 0.5) * 2.0;
	float larga = (0.012 + 0.055 * dentes * dentes) * (1.0 - k);
	float q = raio * 0.95 - r;
	float traco = fatia(0.0, q) * (1.0 - fatia(larga, q));
	vec3 fundo = texture(ecra, SCREEN_UV - vec2(dir.x, -dir.y) * a * 0.045 * forca).rgb;
	ALBEDO = mix(fundo, mix(cor, vec3(1.0), 0.05 + 0.4 * fatia(0.6 * larga, q)) * 1.15, traco);
	ALPHA = max(clamp(a * 3.0, 0.0, 1.0), traco * smoothstep(1.0, 0.8, k)) * smoothstep(1.0, 0.98, r);
}

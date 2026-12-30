shader_type spatial;
// Fogo, luz, água viva e sombra dos poderes: três faixas de cor recortadas, sem transparências empilhadas.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/poder_corpo_base.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.2, 0.03, 0.01);
uniform vec3 cor_meia : source_color = vec3(0.95, 0.3, 0.05);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.8, 0.5);
uniform vec2 escala = vec2(1.0, 0.6);
uniform vec2 corre = vec2(0.0, -0.8);
uniform float come = 0.35; // quanto o ruído recorta a forma já inteira
uniform float ponta = 0.0; // recorta mais para o fim de uv.y
uniform float beira = 0.0; // recorta as beiras de uv.x
uniform float casca = 0.0; // só o contorno, visto de frente (esferas e corpos ocos)
uniform float claro = 0.5; // quanto miolo claro
uniform float forca = 1.0;

void vertex() {
	NASCE
}

void fragment() {
	vec2 u = UV * escala + corre * t + semente * vec2(3.7, 1.9);
	float a = texture(ruido, u).r;
	float b = texture(ruido, u * 2.1 - corre * t * 0.6).g;
	float n = a * 0.65 + b * 0.35;
	float f = abs(dot(NORMAL, VIEW));
	float e = n + 0.5 - come;
	e -= ponta * smoothstep(0.15, 1.0, UV.y);
	e -= beira * pow(abs(UV.x * 2.0 - 1.0), 2.0);
	e -= casca * smoothstep(0.25, 0.85, f);
	e -= (1.0 - vida) * 0.35 + fim * 1.25;
	if (e < 0.22) {
		discard;
	}
	// perto da lente desfaz-se em grão: nunca tapa a luta
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(0.7, 2.6, -VERTEX.z)) {
		discard;
	}
	vec3 c = mix(cor_funda, cor_meia, smoothstep(0.24, 0.42, e));
	c = mix(c, cor_clara, smoothstep(0.98 - claro * 0.6, 1.08 - claro * 0.6, e));
	ALBEDO = c * forca * mix(1.0, 0.7 + 0.6 * tom, 0.5);
}

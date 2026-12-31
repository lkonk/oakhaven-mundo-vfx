shader_type spatial;
// Fogo, luz, água viva e sombra dos poderes: formas grandes e limpas, em tinta chapada, com o miolo aceso. Sem transparências empilhadas.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/poder_corpo_base.gdshaderinc"
#include "res://shaders/tinta_magia.gdshaderinc"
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
	// ruído lido já alisado: recorta línguas largas, nunca grão
	vec2 u = UV * escala * 0.8 + corre * t * 0.8 + semente * vec2(3.7, 1.9);
	float n = textureLod(ruido, u, 2.6).r * 0.72 + textureLod(ruido, u * 1.9 - corre * t * 0.5, 2.6).r * 0.28;
	float f = abs(dot(NORMAL, VIEW));
	float d = (n - 0.5) * 1.7 + 0.92 - come * 1.15;
	d -= ponta * smoothstep(0.15, 1.0, UV.y) * 1.2;
	d -= beira * pow(abs(UV.x * 2.0 - 1.0), 2.0) * 1.2;
	d -= casca * smoothstep(0.25, 0.85, f);
	d -= (1.0 - vida) * 0.45 + fim * fim * 1.9;
	d -= smoothstep(3.6, 1.5, -VERTEX.z) * 2.2; // perto da lente encolhe até sumir: nunca tapa a luta
	if (d < 0.0) {
		discard;
	}
	d = min(d, 0.30 + f * 1.1); // de lado vê-se a tinta da beira: a forma fica desenhada
	ALBEDO = pinta_magia(d, cor_funda, cor_meia, cor_clara, claro, 1.0 + 0.55 * forca) * mix(1.0, 0.86 + 0.28 * tom, 0.6);
}

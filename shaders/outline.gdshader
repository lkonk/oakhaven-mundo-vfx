shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno por casca virada do avesso. Vai em `next_pass` do material da figura.
// A espessura é em milésimos da altura da tela: igual ao perto e ao longe, em qualquer celular.
#include "dissolve.gdshaderinc"

uniform vec3 outline_color : source_color = vec3(0.022, 0.018, 0.055);
uniform float outline_width : hint_range(0.0, 12.0) = 2.6;
uniform float max_width_m : hint_range(0.0, 0.1) = 0.022; // nunca mais grosso do que isto, em metros
uniform float depth_push : hint_range(0.0, 0.2) = 0.012; // empurra a casca para trás: só sai na silhueta, não entre correias
uniform float fade_start = 16.0; // daqui para longe afina
uniform float fade_end = 40.0;
uniform bool lp_no_ruido = false; // bichos: o ruído vem da posição, não do UV

instance uniform float desfaz : instance_index(1) = 0.0;

varying vec3 lp;
varying float fino;

void vertex() {
	lp = VERTEX;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = max(-v.z, 0.05);
	fino = 1.0 - smoothstep(fade_start, fade_end, d);
	float w = min(outline_width * 0.002 * d / abs(PROJECTION_MATRIX[1][1]), max_width_m) * fino;
	float escala = max(length(MODEL_MATRIX[0].xyz), 0.001);
	vec3 olho = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX += (NORMAL * w + normalize(VERTEX - olho) * depth_push) / escala;
	if (fino < 0.02 || PROJECTION_MATRIX[3][3] > 0.5) VERTEX = vec3(0.0); // ao longe e na sombra do sol (câmera ortográfica) encolhe num ponto e não se pinta
}

void fragment() {
	if (fino < 0.02) discard;
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.0, 2.6, -VERTEX.z)) discard;
	if (desfaz > 0.0 && dissolve_resta(lp_no_ruido ? lp.zy : UV, lp.y * 0.5, desfaz) <= edge_width) discard; // o traço larga antes da brasa
	ALBEDO = outline_color;
}

shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// O contorno de tinta das peças sólidas dos poderes. Vai em `next_pass` de poder_corpo e anima-se com os mesmos valores.
#include "res://shaders/poder_corpo_base.gdshaderinc"
uniform vec3 cor_funda : source_color = vec3(0.05);
uniform float largo = 2.4; // milésimos da altura da tela

void vertex() {
	NASCE
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float d = max(-v.z, 0.05);
	float w = min(largo * 0.002 * d / abs(PROJECTION_MATRIX[1][1]), 0.05) * smoothstep(36.0, 14.0, d) * step(fim, 0.01);
	v.xyz += normalize(mat3(MODELVIEW_MATRIX) * NORMAL + vec3(1e-5)) * w;
	v.xyz += normalize(v.xyz) * 0.02;
	VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
}

void fragment() {
	if (fim > 0.0 || -VERTEX.z < 2.2) {
		discard;
	}
	ALBEDO = cor_funda * 0.30;
}

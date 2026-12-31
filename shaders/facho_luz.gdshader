shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Raios de sol ou de luar que descem entre as copas. Cada um sai do chão para o astro e vira-se a quem olha.
#include "aventura.gdshaderinc"

uniform float fachos = 0.0;

varying float forca;
varying float ao_longo;
varying float semente;

void vertex() {
	vec3 eixo = ar_sol.xyz, pe = MODEL_MATRIX[3].xyz;
	float largo = INSTANCE_CUSTOM.x, alto = INSTANCE_CUSTOM.y;
	semente = INSTANCE_CUSTOM.z;
	ao_longo = VERTEX.y;
	vec3 w = pe + eixo * VERTEX.y * alto;
	vec3 v = CAMERA_POSITION_WORLD - w;
	float d = length(v);
	vec3 l = cross(eixo, v / max(d, 0.01));
	float se = length(l);
	w += l / max(se, 0.02) * VERTEX.x * largo * (1.25 - 0.5 * VERTEX.y);
	float contra = max(dot(-v / max(d, 0.01), eixo), 0.0); // contra a luz vê-se muito mais
	forca = fachos * (0.16 + 0.95 * contra * contra) * smoothstep(0.05, 0.35, se) * smoothstep(3.0, 9.0, d) * (1.0 - smoothstep(38.0, 56.0, d));
	forca *= nuvens_no_chao(pe.xz) * (0.62 + 0.38 * sin(vento.w * 0.35 + semente * 50.0));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float f = 1.0 - x * x; f *= f;
	float ris = rd(vec2(UV.x * 7.0 + semente * 90.0, vento.w * 0.10)) * 0.6 + rd(vec2(UV.x * 19.0 + semente * 33.0, ao_longo * 3.0 - vento.w * 0.12)) * 0.4;
	ALBEDO = ar_sol_cor.rgb * forca * f * smoothstep(0.30, 0.66, ris) * smoothstep(0.0, 0.22, ao_longo) * smoothstep(1.0, 0.55, ao_longo);
}

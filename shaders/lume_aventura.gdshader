shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lanternas e tochas do mundo: chama pequena e halo. Ao longe só fica o ponto de luz quente.
#include "aventura.gdshaderinc"

uniform float noite = 1.0;
varying vec4 cor;
varying float longe;
varying float passa;
varying float bruma;

void vertex() {
	cor = COLOR;
	float d = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	longe = smoothstep(30.0, 260.0, d);
	passa = 1.0 - 0.75 * ar(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD).a;
	bruma = clamp(ar_sol_cor.w * 90.0 + ceu_dia.w * 0.5, 0.0, 1.0) * noite;
	float e = mix(0.95, 2.4, longe) * (1.0 + 0.55 * bruma) * (0.35 + 0.65 * noite) * (1.0 - smoothstep(1100.0, 1500.0, d));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= e;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float l = length(p), t = vento.w, tr = 0.88 + 0.12 * sin(t * 9.0 + cor.a * 40.0) * sin(t * 5.3 + cor.a * 11.0);
	float halo = pow(max(1.0 - l, 0.0), 2.6) * (0.34 + 0.26 * bruma);
	vec2 c = p * vec2(4.6, 2.6) * (1.0 + 0.55 * bruma) - vec2(0.12 * sin(t * 7.0 + cor.a * 20.0 + p.y * 9.0) * (0.4 - p.y), 0.0);
	float ch = smoothstep(0.55, 0.12, length(c * vec2(1.0 + max(-c.y, 0.0) * 0.8, 1.0)));
	ALBEDO = (cor.rgb * halo * (0.25 + 0.75 * noite) + mix(cor.rgb * 1.6, vec3(1.0, 0.92, 0.66) * 2.0, ch) * ch * (0.55 + 0.45 * noite)) * tr * passa;
}

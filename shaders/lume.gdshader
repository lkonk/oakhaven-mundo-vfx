shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, fog_disabled, depth_draw_never;
// Lume pequeno por cima do que se pode apanhar: uma centelha que respira, sem encandear.
uniform vec3 cor : source_color = vec3(0.95, 0.62, 0.26);
uniform float forca = 0.55;
varying float v_sopro;

void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	float t = TIME * 1.7 + MODEL_MATRIX[3].x * 1.3 + MODEL_MATRIX[3].z * 0.7;
	v_sopro = 0.55 + 0.45 * sin(t) * sin(t * 0.43 + 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3] + vec4(0.0, 0.05 * sin(t * 0.8), 0.0, 0.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float haste = exp(-abs(p.x) * 30.0) * smoothstep(0.9, 0.0, abs(p.y)) + exp(-abs(p.y) * 30.0) * smoothstep(0.42, 0.0, abs(p.x));
	ALBEDO = cor * (haste * 0.75 + exp(-r * r * 60.0) * 1.1 + exp(-r * 6.0) * 0.12) * forca * v_sopro;
	ALPHA = 1.0 - smoothstep(0.7, 1.0, r);
}

shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, shadows_disabled, fog_disabled;
// Brilho em cruz que avisa o golpe.
uniform vec3 cor : source_color = vec3(1.0, 0.4, 0.2);
uniform sampler2D ruido;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(e, 0, 0, 0), vec4(0, e, 0, 0), vec4(0, 0, e, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float s = exp(-abs(p.y) * 26.0) * smoothstep(1.0, 0.0, abs(p.x)) + exp(-abs(p.x) * 34.0) * smoothstep(0.55, 0.0, abs(p.y));
	float n = exp(-r * r * 26.0);
	ALBEDO = cor * (s * 0.9 + n * 0.8) + vec3(n * 0.7);
	ALPHA = 1.0 - smoothstep(0.8, 1.0, r);
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// O clarão macio à volta de um poder: um quadrado virado para a lente, com raios de luz se se pedirem.
uniform vec3 cor_meia : source_color = vec3(1.0, 0.4, 0.1);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.9, 0.6);
uniform float forca = 1.0;
uniform float raios = 0.0; // quantos raios; 0 = só o clarão
uniform float t = 0.0;

void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float macio = pow(max(1.0 - r, 0.0), 2.4);
	float luz = macio * 0.55 + pow(max(1.0 - r * 2.6, 0.0), 2.0) * 0.8;
	if (raios > 0.5) {
		float b = sin(a * raios + t * 0.7) * 0.6 + sin(a * raios * 1.7 - t * 1.1 + 1.0) * 0.4;
		luz += smoothstep(0.25, 0.75, b) * pow(max(1.0 - r, 0.0), 1.6) * 0.55;
	}
	ALBEDO = mix(cor_meia, cor_clara, smoothstep(0.35, 1.0, luz)) * luz * forca * smoothstep(1.5, 5.0, -VERTEX.z);
}

shader_type spatial;
// Pó, cinza ou neve no ar: flocos redondos e baços, que se apagam ao pé da câmera.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform vec3 cor = vec3(0.4);
varying float forca;

void vertex() {
	float lado = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * lado, INV_VIEW_MATRIX[1] * lado, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float d = -MODELVIEW_MATRIX[3].z;
	forca = smoothstep(1.2, 4.5, d) * (1.0 - smoothstep(18.0, 28.0, d)) * sin(3.1416 * clamp(INSTANCE_CUSTOM.y, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = cor;
	ALPHA = forca * 0.62 * smoothstep(1.0, 0.15, dot(p, p));
}

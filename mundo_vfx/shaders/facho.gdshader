shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Facho de luz com pó a boiar. uv.y = 0 em cima, 1 em baixo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 cor : source_color = vec3(0.6, 0.75, 1.0);
uniform float forca = 0.3;

void fragment() {
	float lado = abs(dot(normalize(NORMAL), VIEW));
	float n = texture(ruido, UV * vec2(1.0, 0.35) + vec2(TIME * 0.008, -TIME * 0.012)).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(fundo, SCREEN_UV).r, 1.0);
	float d = -v.z / v.w + VERTEX.z;
	float k = pow(lado, 1.6) * smoothstep(1.0, 0.45, UV.y) * smoothstep(0.0, 0.06, UV.y) * (0.45 + n);
	ALBEDO = cor * k * forca * clamp(d * 0.4, 0.0, 1.0) * smoothstep(1.0, 7.0, -VERTEX.z);
}

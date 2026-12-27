shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Funil de cinza: faixas que rodam, com brasas nos rasgos. uv.x à volta, uv.y da base ao topo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_escura : source_color = vec3(0.035, 0.032, 0.036);
uniform vec3 cor_clara : source_color = vec3(0.23, 0.20, 0.19);
uniform vec3 cor_brasa : source_color = vec3(1.0, 0.33, 0.07);
uniform float volta = 1.0;
uniform float quanto : hint_range(0.0, 1.0) = 1.0;
uniform float semente = 0.0;

void vertex() {
	float a = UV.y * 5.0 + TIME * 2.3 + semente;
	VERTEX.xz += vec2(sin(a), cos(a * 0.83)) * UV.y * UV.y * 0.9;
	float n = textureLod(ruido, vec2(UV.x * 2.0 - TIME * volta * 0.6, UV.y * 1.2), 0.0).r - 0.5;
	VERTEX += NORMAL * n * (0.35 + UV.y * 0.9);
}

void fragment() {
	vec2 u = vec2(UV.x * 2.0 - TIME * volta - UV.y * 1.1, UV.y * 1.4 - TIME * 0.22 + semente);
	vec4 a = texture(ruido, u);
	vec4 b = texture(ruido, u * vec2(2.0, 3.1) + a.r * 0.15);
	float n = a.r * 0.6 + b.r * 0.4;
	float f = abs(dot(normalize(NORMAL), VIEW));
	float k = smoothstep(0.36, 0.72, n) * smoothstep(0.0, 0.5, f) * smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.05, UV.y);
	float fogo = smoothstep(0.66, 0.95, b.b) * smoothstep(0.9, 0.1, UV.y);
	ALBEDO = mix(cor_escura, cor_clara, smoothstep(0.45, 0.9, n)) + cor_brasa * fogo * 1.1;
	ALPHA = clamp(k * 0.85 + fogo * 0.35 * k, 0.0, 0.92) * quanto * smoothstep(0.8, 2.4, -VERTEX.z);
}

shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;
// Pano de um morto: some para baixo, tremula e brilha na borda.
uniform sampler2D cor_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.25, 0.4, 0.42);
uniform vec3 cor_borda : source_color = vec3(0.25, 0.95, 0.8);
instance uniform float clarao = 0.0;
instance uniform float desfaz = 0.0;
varying float alto;

void vertex() {
	alto = VERTEX.y;
	float k = 1.0 - smoothstep(0.1, 1.1, alto);
	vec4 n = textureLod(ruido, vec2(atan(VERTEX.x, VERTEX.z) * 0.32, alto * 0.4 + TIME * 0.22), 0.0);
	VERTEX += vec3(n.r - 0.45, 0.0, n.g - 0.45) * k * 0.34;
}

void fragment() {
	float n = texture(ruido, UV * 1.3 + vec2(0.0, TIME * 0.05)).r;
	vec3 a = texture(cor_tex, UV).rgb * tinta * 1.5;
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float vai = smoothstep(0.02, 0.62, alto + n * 0.32 - 0.12);
	ALBEDO = a;
	ROUGHNESS = 0.9;
	EMISSION = cor_borda * (f * 0.42 + 0.03) + cor_borda * clarao;
	ALPHA = clamp(vai * (0.72 + f * 0.3), 0.0, 1.0) * (1.0 - smoothstep(n - 0.2, n + 0.05, desfaz * 1.3));
}

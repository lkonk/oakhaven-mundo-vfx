shader_type spatial;
render_mode cull_disabled;
// Lã gasta: trama, bainha rasgada e lama em baixo.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.1);

void fragment() {
	// colada à câmara, desfaz-se em pontos para não tapar a vista
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.0, 2.6, -VERTEX.z)) {
		discard;
	}
	vec4 n = texture(ruido, UV * vec2(1.3, 1.8));
	vec4 f = texture(ruido, UV * vec2(9.0, 11.0));
	float rasga = UV.y + (n.r - 0.5) * 0.22 + (texture(ruido, vec2(UV.x * 2.3, 0.3)).r - 0.5) * 0.35;
	if (rasga > 0.97) {
		discard;
	}
	vec3 a = cor * (0.6 + 0.8 * n.r) * (0.8 + 0.4 * f.g);
	float bordo = smoothstep(0.03, 0.015, min(UV.x, 1.0 - UV.x));
	a = mix(a, cor * 1.9 + vec3(0.03, 0.02, 0.01), bordo * 0.6);
	ALBEDO = mix(a, vec3(0.05, 0.04, 0.03), smoothstep(0.6, 1.0, UV.y + n.g * 0.2) * 0.7);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (!FRONT_FACING) {
		ALBEDO *= 0.55;
	}
	vec2 g = (f.rg - 0.5) * 0.25;
	NORMAL = normalize(NORMAL + vec3(g, 0.0));
}

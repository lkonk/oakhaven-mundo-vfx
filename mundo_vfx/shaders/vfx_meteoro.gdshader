shader_type spatial;
// Pedra negra rachada, com lume por dentro.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.36, 0.08);
uniform float calor = 1.0;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec4 a = texture(ruido, p.xy * 0.45 + p.z * 0.31);
	vec4 b = texture(ruido, p.zy * 0.9 + p.x * 0.22);
	float r = smoothstep(0.52, 0.86, a.b * 0.55 + b.b * 0.45);
	ALBEDO = vec3(0.05, 0.043, 0.042) * (0.5 + a.r);
	ROUGHNESS = 0.9;
	EMISSION = mix(cor, vec3(1.0, 0.8, 0.45), r * r) * r * 2.2 * calor + cor * 0.10 * calor;
}

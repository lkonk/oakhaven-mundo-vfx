shader_type spatial;
render_mode cull_disabled;
// Estandarte rasgado ao vento. uv.x = 0 no mastro.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.24, 0.03, 0.03);
varying float s;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	s = fract(o.x * 0.31 + o.z * 0.17);
	float k = UV.x;
	float t = TIME * 5.0 + s * 20.0;
	VERTEX.z += (sin(k * 6.0 - t) * 0.22 + sin(k * 11.0 - t * 1.7 + UV.y * 3.0) * 0.08) * k * 1.4;
	VERTEX.y -= k * k * 0.45;
	NORMAL = normalize(vec3(-cos(k * 6.0 - t) * 0.8 * k, 0.1, 1.0));
}

void fragment() {
	vec4 n = texture(ruido, UV * vec2(0.9, 0.6) + s);
	vec4 f = texture(ruido, UV * vec2(5.0, 6.0) + s);
	if (UV.x + (n.r - 0.5) * 0.7 + (f.r - 0.5) * 0.25 > 0.93 || n.b * 0.7 + f.g * 0.3 > 0.74) discard;
	vec2 p = (UV - vec2(0.45, 0.5)) * vec2(1.6, 1.0);
	float selo = smoothstep(0.02, 0.0, abs(length(p) - 0.24)) + smoothstep(0.018, 0.0, abs(p.x)) * step(abs(p.y), 0.33);
	ALBEDO = mix(cor * (0.5 + n.g), vec3(0.42, 0.36, 0.26), clamp(selo, 0.0, 1.0) * 0.7) * (0.75 + 0.5 * f.b);
	ROUGHNESS = 0.95;
	BACKLIGHT = cor * 0.5;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}

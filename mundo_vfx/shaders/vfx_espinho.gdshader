shader_type spatial;
render_mode cull_disabled;
// Silva que cresce: uv.y = caminho da raiz à ponta, cor.r = grossura a encolher, cor.g = 1 nos espinhos.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.075, 0.05, 0.045);
uniform vec3 seiva : source_color = vec3(1.0, 0.12, 0.05);
uniform float cresce : hint_range(0.0, 1.2) = 1.0;
uniform float pulsa = 0.0;
uniform float seca : hint_range(0.0, 1.0) = 0.0;
varying float falta;

void vertex() {
	falta = cresce - UV.y;
	float k = COLOR.g > 0.5 ? smoothstep(0.0, 0.05, falta) : smoothstep(0.0, 0.22, falta);
	VERTEX -= NORMAL * COLOR.r * (1.0 - k);
}

void fragment() {
	if (falta < 0.0) discard;
	vec4 n = texture(ruido, vec2(UV.x * 0.8, UV.y * 5.0));
	if (n.r * 0.8 + n.g * 0.2 < seca * 1.05) discard;
	vec3 a = cor * (0.5 + 1.1 * n.r);
	float veio = smoothstep(0.62, 0.95, n.b) * (1.0 - COLOR.g);
	float frente = exp(-falta * 14.0);
	ALBEDO = mix(a, vec3(0.32, 0.24, 0.17), COLOR.g * smoothstep(0.2, 1.0, UV.x) * 0.8);
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	EMISSION = seiva * (veio * (0.04 + 1.3 * pulsa * pulsa) + frente * 1.6) * (1.0 - seca) + seiva * smoothstep(0.12, 0.0, n.r * 0.8 + n.g * 0.2 - seca * 1.05) * step(0.001, seca) * 1.6;
}

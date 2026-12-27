shader_type canvas_item;
// Cinza que tapa o ecrã durante o teleporte e se desfaz à chegada.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float k : hint_range(0.0, 1.0) = 0.0;
uniform float proporcao = 1.78;

void fragment() {
	vec2 p = UV * vec2(proporcao, 1.0);
	float n = texture(ruido, p * 0.55 + vec2(TIME * 0.02, -TIME * 0.05)).r * 0.65 + texture(ruido, p * 1.9 - vec2(0.0, TIME * 0.09)).r * 0.35;
	float beira = length((UV - 0.5) * vec2(1.1, 1.0));
	float v = n * 0.75 + (0.71 - beira) * 0.35;
	float q = k * 1.35 - 0.12;
	float a = smoothstep(v - 0.06, v + 0.06, q);
	float brasa = exp(-pow((v - q) / 0.035, 2.0)) * step(0.01, k) * step(k, 0.99);
	float g = texture(ruido, p * 3.0).b;
	COLOR = vec4(mix(vec3(0.016, 0.014, 0.015) + g * 0.012, vec3(0.95, 0.36, 0.10), brasa * 0.8), max(a, brasa * 0.7));
}

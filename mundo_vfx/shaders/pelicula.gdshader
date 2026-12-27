shader_type canvas_item;
// Acabamento de cinema: vinheta, grão leve e corte para preto ou para clarão.
uniform float preto : hint_range(0.0, 1.0) = 0.0;
uniform float clarao : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cor_clarao : source_color = vec3(1.0, 0.9, 0.75);

void fragment() {
	vec2 p = UV - 0.5;
	float v = smoothstep(0.25, 0.85, length(p * vec2(1.05, 1.0)));
	float g = fract(sin(dot(floor(FRAGCOORD.xy) + mod(TIME * 24.0, 97.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 c = vec3(g * 0.05 + 0.02);
	float a = max(v * 0.62, 0.05);
	c = mix(c, cor_clarao, clarao);
	a = max(a, clarao);
	c = mix(c, vec3(0.0), preto);
	COLOR = vec4(c, max(a, preto));
}

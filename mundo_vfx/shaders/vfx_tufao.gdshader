shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Funil de cinza: fitas largas que rodam, pintadas em três tons, com brasas nos rasgos. uv.x à volta, uv.y da base ao topo.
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
	vec2 u = vec2(UV.x * 2.0 - TIME * volta - UV.y * 1.3, UV.y * 1.7 - TIME * 0.22 + semente);
	vec4 a = textureLod(ruido, u * vec2(0.7, 1.0), 2.6);
	vec4 b = textureLod(ruido, u * vec2(1.3, 2.3) + a.r * 0.12, 2.4);
	float n = a.r * 0.62 + b.r * 0.38;
	float f = abs(dot(normalize(NORMAL), VIEW));
	float d = (n - 0.42) * 2.0 - smoothstep(0.80, 1.0, UV.y) * 1.2 - (1.0 - quanto) * 1.6 - smoothstep(4.0, 1.6, -VERTEX.z) * 2.0;
	if (d < 0.0) discard;
	float tom = n * 0.8 + (NORMAL.x * -0.5 + NORMAL.y * 0.4) * 0.35 + 0.12;
	vec3 c = mix(cor_escura * 1.2, mix(cor_escura, cor_clara, 0.6), fatia(0.40, tom));
	c = mix(c, cor_clara * 1.15, fatia(0.60, tom));
	c = mix(cor_brasa * 1.5, c, fatia(0.09 + 0.20 * smoothstep(0.75, 0.05, UV.y), d)); // a beira dos rasgos arde
	ALBEDO = c * mix(0.8, 1.0, f);
}

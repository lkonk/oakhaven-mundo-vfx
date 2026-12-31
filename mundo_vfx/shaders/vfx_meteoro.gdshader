shader_type spatial;
render_mode specular_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Pedra negra rachada, com lume por dentro.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.36, 0.08);
uniform float calor = 1.0;
varying vec3 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec4 a = textureLod(ruido, p.xy * 0.40 + p.z * 0.31, 2.0);
	vec4 b = textureLod(ruido, p.zy * 0.6 + p.x * 0.22, 2.0);
	float r = fatia(0.60, a.b * 0.55 + b.b * 0.45);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.07, 0.045, 0.07), vec3(0.19, 0.12, 0.12), fatia(0.5, a.r));
	ROUGHNESS = 0.9;
	EMISSION = mix(cor, vec3(1.0, 0.82, 0.42), fatia(0.66, a.b * 0.55 + b.b * 0.45)) * r * 1.5 * calor + cor * fatia(0.62, f) * 0.9 * calor;
}

shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded;
// Lava: crosta escura que racha e deixa ver o lume por baixo.
#include "aventura.gdshaderinc"

varying vec4 nev;

void vertex() {
	nev = ar((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	nev.a *= 0.6;
}

void fragment() {
	FOG = nev;
	vec2 q = vec2(UV.x, UV.y - vento.w * 0.5);
	float a = rd(q * vec2(0.8, 0.45)), b = rd(q * vec2(2.3, 1.4) + 9.0);
	float k = smoothstep(0.40, 0.62, a * 0.65 + b * 0.35);
	vec3 c = mix(vec3(2.6, 0.75, 0.10), vec3(0.9, 0.12, 0.02), smoothstep(0.38, 0.5, a * 0.65 + b * 0.35));
	ALBEDO = mix(c, vec3(0.07, 0.035, 0.035), k * 0.94);
}

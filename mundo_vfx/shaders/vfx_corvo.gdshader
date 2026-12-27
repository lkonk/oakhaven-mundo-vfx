shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Corvo de sombra: bate as asas aqui, no vértice. custom.x = fase, custom.y = planar (0 a 1).
uniform vec3 cor : source_color = vec3(0.012, 0.010, 0.018);
uniform vec3 fio : source_color = vec3(0.42, 0.30, 0.75);
varying float beira;

void vertex() {
	float asa = abs(VERTEX.x);
	float b = sin(TIME * 17.0 + INSTANCE_CUSTOM.x * 6.283) * (1.0 - INSTANCE_CUSTOM.y * 0.8) + 0.15;
	VERTEX.y += asa * b * 0.9;
	VERTEX.x *= 1.0 - 0.25 * abs(b);
	beira = UV.y;
}

void fragment() {
	ALBEDO = cor + fio * smoothstep(0.80, 1.0, beira) * 0.55;
}

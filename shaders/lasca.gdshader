shader_type spatial;
// Lascas de pedra, gelo ou ferro que saltam de um golpe.
uniform vec3 cor : source_color = vec3(0.3);
uniform vec3 brasa : source_color = vec3(0.0);

void fragment() {
	ALBEDO = cor * 0.8;
	ROUGHNESS = 0.55;
	EMISSION = brasa * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
}

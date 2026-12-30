shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Ramos de pinheiro. Cor do vértice: r = vento, g = luz, b = variação.
uniform vec3 cor_dentro : source_color = vec3(0.025, 0.045, 0.03);
uniform vec3 cor_fora : source_color = vec3(0.085, 0.115, 0.07);
uniform vec3 cor_seca : source_color = vec3(0.15, 0.12, 0.06);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 mundo_vento = vec4(0.9, 0.0, 0.4, 1.0);

varying vec3 pos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + w.x * 0.12 + w.z * 0.09;
	w.xz += mundo_vento.xz * (0.5 + 0.5 * sin(t)) * COLOR.r * 0.28 * mundo_vento.w;
	w.y += sin(t * 2.7 + COLOR.b * 6.0) * COLOR.r * 0.05 * mundo_vento.w;
	pos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	// agulhas: riscos finos perto, mancha larga ao longe
	float perto = 1.0 - smoothstep(14.0, 60.0, -VERTEX.z);
	vec4 a = texture(ruido, vec2(pos.x + pos.z, pos.y * 0.35) * 1.3);
	float g = texture(ruido, pos.xz * 0.013).g;
	float agulha = mix(0.5, a.g, perto);
	vec3 fora = mix(cor_fora, cor_seca, smoothstep(0.5, 0.75, g) * 0.6);
	ALBEDO = mix(cor_dentro, fora, COLOR.g * COLOR.g * (0.35 + 1.1 * agulha)) * (0.75 + 0.4 * COLOR.b);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = cor_fora * 0.25;
}

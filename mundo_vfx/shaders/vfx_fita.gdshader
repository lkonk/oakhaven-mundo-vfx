shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Fita fina virada para a câmara (raios e rastos). A direção vem na normal, o lado em uv.x (0 a 1).
uniform vec3 cor : source_color = vec3(0.35, 0.55, 1.0);
uniform vec3 cor_centro : source_color = vec3(0.95, 0.98, 1.0);
uniform float largura = 0.35;
uniform float forca = 1.8;
uniform float some : hint_range(0.0, 1.0) = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = normalize(mat3(MODEL_MATRIX) * NORMAL + vec3(1e-5));
	vec3 lado = normalize(cross(dir, CAMERA_POSITION_WORLD - w) + vec3(1e-5));
	w += lado * (UV.x - 0.5) * largura * COLOR.r;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float d = 1.0 - abs(UV.x - 0.5) * 2.0;
	float gasto = some * 1.1;
	float w = max(fwidth(d), 0.02);
	float corpo = smoothstep(0.42 + gasto - w, 0.42 + gasto + w, d); // o raio afina até sumir
	float centro = smoothstep(0.66 + gasto - w, 0.66 + gasto + w, d);
	float aura = d * d * 0.35 * (1.0 - some);
	ALBEDO = mix(cor, cor_centro * (0.8 + 0.4 * forca), centro);
	ALPHA = clamp(max(corpo, aura), 0.0, 1.0);
}

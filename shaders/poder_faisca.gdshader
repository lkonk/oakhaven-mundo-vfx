shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Faísca desenhada: losango comprido, claro por dentro e com cor à beira. A cor e a idade vêm em COLOR.
uniform vec3 cor_clara : source_color = vec3(1.0, 0.9, 0.6);

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float d = 1.0 - (p.x + p.y);
	float w = max(fwidth(d), 0.02);
	ALBEDO = mix(COLOR.rgb, cor_clara * 1.7, smoothstep(0.26 - w, 0.26 + w, d));
	ALPHA = smoothstep(0.0, w * 1.5, d) * COLOR.a * smoothstep(1.4, 3.0, -VERTEX.z);
}

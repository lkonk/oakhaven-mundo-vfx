shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rolo de fumo pintado: bordo recortado, três tons e a luz de um lado. Ao envelhecer come-se por dentro em vez de ficar transparente.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(1.0);
uniform vec3 luz_de = vec3(-0.45, 0.75, 0.45);
varying float semente;

void vertex() {
	semente = INSTANCE_CUSTOM.x * 0.7 + INSTANCE_CUSTOM.z * 5.0;
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = textureLod(ruido, UV * 0.42 + semente, 2.4).r;
	float longe = length(p);
	float r = longe + (n - 0.5) * 0.55 * smoothstep(1.0, 0.55, longe) + smoothstep(0.62, 1.0, longe) * 0.12; // nunca chega à beira do cartão: sem isto via-se um quadrado
	float idade = 1.0 - COLOR.a;
	float d = 0.80 - r - idade * idade * 0.9 - idade * smoothstep(0.35, 0.75, textureLod(ruido, UV * 0.5 - semente, 2.4).r) * 0.8;
	float w = max(fwidth(r), 0.01);
	vec3 nm = vec3(p.x, -p.y, sqrt(max(1.0 - dot(p, p), 0.0)));
	float l = dot(normalize(nm + vec3(n - 0.5, 0.5 - n, 0.0) * 0.9), normalize(luz_de)) * 0.5 + 0.5;
	vec3 c = COLOR.rgb * cor;
	c = mix(c, c + vec3(0.11, 0.075, 0.17), smoothstep(0.42, 0.05, max(c.r, max(c.g, c.b)))); // o escuro é tinta, não carvão
	ALBEDO = mix(c * vec3(0.52, 0.52, 0.66), mix(c, c * 1.35 + 0.05, smoothstep(0.74 - 0.03, 0.74 + 0.03, l)), smoothstep(0.46 - 0.03, 0.46 + 0.03, l));
	ALPHA = smoothstep(-w, w, d) * 0.86 * smoothstep(1.6, 4.5, -VERTEX.z);
}

shader_type spatial;
render_mode cull_disabled, unshaded, skip_vertex_transform;
// A sombra de cada árvore de perto: um cartão com o recorte dela, virado para o sol.
// Dois triângulos em vez dos mil da árvore. Só se desenha na passagem das sombras.
uniform sampler2D retratos : source_color, repeat_disable, filter_linear_mipmap;
/** Para onde está o sol. */
uniform vec3 sol = vec3(0.3, 0.8, 0.5);

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float alto = length(MODEL_MATRIX[1].xyz);
	vec2 d = normalize(sol.xz + vec2(0.0001, 0.0));
	vec3 lado = vec3(d.y, 0.0, -d.x);
	float espelho = fract(raiz.x * 7.13) > 0.5 ? 1.0 : -1.0;
	// recuado do sol: a metade iluminada da copa não se escurece a si própria
	vec3 w = raiz - vec3(d.x, 0.0, d.y) * alto * 0.045 + (lado * VERTEX.x * 0.5 * espelho + vec3(0.0, VERTEX.y, 0.0)) * alto;
	UV = vec2((UV.x + INSTANCE_CUSTOM.x) * 0.25, UV.y);
	NORMAL = (VIEW_MATRIX * vec4(d.x, 0.0, d.y, 0.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}

void fragment() {
	ALPHA = texture(retratos, UV).a;
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	ALBEDO = vec3(0.0);
}

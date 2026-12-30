shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Árvores de perto e fetos: ramos recortados de fotografia, tronco na mesma textura.
//   COLOR  r quanto o vento a mexe   g luz (escuro junto ao tronco)   b variação de cada ramo
// Entre `troca` e `troca + banda` metros a árvore desfaz-se em grão, e a de longe aparece no mesmo grão.
uniform sampler2D folhas : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 mundo_vento = vec4(0.9, 0.0, 0.4, 1.0);
/** Onde está a câmara: vem do jogo, porque na passagem das sombras a câmara é outra. */
uniform vec3 olho = vec3(0.0);
uniform float troca = 62.0;
uniform float banda = 9.0;
uniform vec3 tom : source_color = vec3(0.90, 0.92, 0.80);
varying vec3 v_pos;
varying float v_some;
varying vec3 v_tinta;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	v_some = smoothstep(troca, troca + banda, distance(raiz.xz, olho.xz));
	vec3 w = VERTEX;
	float t = TIME * 1.15 + raiz.x * 0.13 + raiz.z * 0.09;
	float sopro = 0.55 + 0.45 * sin(t) * sin(t * 0.37 + 1.0);
	float bate = sin(t * 3.1 + COLOR.b * 21.0 + w.y * 0.7);
	w.xz += mundo_vento.xz * COLOR.r * COLOR.r * (0.16 * sopro + 0.035 * bate) * mundo_vento.w;
	w.y += bate * COLOR.r * 0.030 * mundo_vento.w;
	v_pos = w;
	vec4 g = textureLod(ruido, raiz.xz * 0.011, 0.0);
	v_tinta = tom * mix(0.72, 1.25, fract(g.r * 7.0 + COLOR.b * 0.35)) * mix(vec3(1.14, 1.0, 0.74), vec3(0.88, 1.0, 1.02), g.g);
	VERTEX = v_some < 1.0 ? w : raiz;
}

void fragment() {
	vec4 t = texture(folhas, UV);
	float casca = step(0.744, UV.x) * step(0.666, UV.y);
	// as folhas finas não se podem apagar com a distância
	vec2 dx = dFdx(UV) * 1024.0;
	vec2 dy = dFdy(UV) * 1024.0;
	float mip = max(0.5 * log2(max(dot(dx, dx), dot(dy, dy))), 0.0);
	float a = max(t.a * (1.0 + mip * 0.28), casca);
	float grao = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	// quem está a tapar a câmara abre-se em grão
	float perto = smoothstep(0.55, 2.0, distance(v_pos, olho));
	ALPHA = a * step(grao, perto - 0.004) * step(v_some, grao);
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	vec3 c = t.rgb * mix(v_tinta, vec3(1.0), casca) * mix(0.22, 1.12, COLOR.g);
	ALBEDO = c;
	ROUGHNESS = 0.75;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = c * 0.75 * (1.0 - casca);
}

shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform, shadows_disabled;
// Árvores de longe: um cartão por árvore, sempre virado para a câmara, com a fotografia da árvore de perto.
// INSTANCE_CUSTOM.x diz qual das quatro; a escala da instância é a altura da árvore.
uniform sampler2D retratos : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 olho = vec3(0.0);
uniform float troca = 62.0;
uniform float banda = 9.0;
uniform vec3 tom : source_color = vec3(0.90, 0.92, 0.80);
varying float v_some;
varying vec3 v_tinta;
varying vec3 v_lado;
varying vec3 v_frente;
varying float v_meio;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float alto = length(MODEL_MATRIX[1].xyz);
	vec2 d = olho.xz - raiz.xz;
	float longe = length(d);
	v_some = smoothstep(troca, troca + banda, longe);
	vec3 frente = vec3(d.x, 0.0, d.y) / max(longe, 0.01);
	vec3 lado = vec3(frente.z, 0.0, -frente.x);
	float espelho = fract(raiz.x * 7.13) > 0.5 ? 1.0 : -1.0;
	vec3 w = raiz + (lado * VERTEX.x * 0.5 * espelho + vec3(0.0, VERTEX.y, 0.0)) * alto;
	v_lado = (VIEW_MATRIX * vec4(lado * espelho, 0.0)).xyz;
	v_frente = (VIEW_MATRIX * vec4(frente, 0.0)).xyz;
	v_meio = VERTEX.x * 2.0;
	vec4 g = textureLod(ruido, raiz.xz * 0.011, 0.0);
	v_tinta = tom * mix(0.72, 1.25, fract(g.r * 7.0 + 0.17)) * mix(vec3(1.14, 1.0, 0.74), vec3(0.88, 1.0, 1.02), g.g);
	UV = vec2((UV.x + INSTANCE_CUSTOM.x) * 0.25, UV.y);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	VERTEX = v_some > 0.0 ? (VIEW_MATRIX * vec4(w, 1.0)).xyz : vec3(0.0, 0.0, 10.0);
}

void fragment() {
	vec4 t = texture(retratos, UV);
	vec2 dx = dFdx(UV) * vec2(1024.0, 512.0);
	vec2 dy = dFdy(UV) * vec2(1024.0, 512.0);
	float mip = max(0.5 * log2(max(dot(dx, dx), dot(dy, dy))), 0.0);
	float grao = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	ALPHA = t.a * (1.0 + mip * 0.22) * (1.0 - step(v_some, grao));
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = t.rgb * v_tinta;
	ROUGHNESS = 0.75;
	// redonda, como a copa que ela imita
	NORMAL = normalize(v_lado * v_meio * 0.85 + v_frente * 0.55 + NORMAL * 0.65);
	BACKLIGHT = t.rgb * v_tinta * 0.45;
}

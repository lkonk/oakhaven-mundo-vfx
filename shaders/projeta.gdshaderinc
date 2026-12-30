// Desenho projetado no que já está desenhado: assenta em encostas, pontes e degraus sem malha própria.
// Usa-se numa caixa de lado 2, com cull_front e sem teste de profundidade.
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
uniform float nivel_agua = -3.4;
varying mat4 inversa;

// Devolve o ponto em coordenadas da caixa (-1 a 1) e se serve: x, z no desenho; y fora ou parede não serve.
bool projeta(vec2 suv, mat4 inv_proj, mat4 inv_view, vec3 lente, out vec3 p) {
	float d = textureLod(fundo, suv, 0.0).r;
	vec4 v = inv_proj * vec4(suv * 2.0 - 1.0, d, 1.0);
	vec3 w = (inv_view * vec4(v.xyz / v.w, 1.0)).xyz;
	if (w.y < nivel_agua && lente.y > nivel_agua) {
		vec3 r = w - lente;
		w = lente + r * ((nivel_agua - lente.y) / r.y); // sobre a água, o desenho boia
	} else {
		vec3 n = normalize(cross(dFdy(w), dFdx(w)));
		if (abs(n.y) < 0.45) {
			return false;
		}
	}
	p = (inversa * vec4(w, 1.0)).xyz;
	return max(abs(p.x), abs(p.z)) < 1.0 && abs(p.y) < 1.0;
}

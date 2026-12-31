shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tinta_magia.gdshaderinc"
// Energia que corre ao longo de uma forma (tubo, fita, crescente, cúpula). Serve fogo, água, sombra e raio.
// Pinta-se em tinta chapada e recorta-se: pelos rasgos de um véu vê-se o de dentro, mais claro.
// uv.x = à volta ou ao comprido; uv.y = da base (0) à ponta (1).
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_borda : source_color = vec3(0.6, 0.08, 0.01);
uniform vec3 cor_meio : source_color = vec3(1.0, 0.35, 0.05);
uniform vec3 cor_centro : source_color = vec3(1.0, 0.85, 0.5);
uniform vec2 escala = vec2(2.0, 0.6);
uniform vec2 corre = vec2(0.1, -1.0);
uniform float forca = 1.3;
uniform float corte : hint_range(0.0, 1.0) = 0.35; // 0 = cheio, 1 = apagado
uniform float fios : hint_range(0.0, 1.0) = 0.5; // 0 = nuvem, 1 = veios finos
uniform float fresnel : hint_range(0.0, 1.0) = 0.0; // 1 = só a silhueta
uniform float base_dura = 0.03;
uniform float ponta_mole = 0.6;
uniform float revela : hint_range(0.0, 1.0) = 1.0;
uniform bool revela_em_x = false;
uniform bool afina_x = false; // apaga nas pontas de uv.x (crescentes e fitas)
uniform float torce = 0.0;
uniform float semente = 0.0;

void vertex() {
	if (torce != 0.0) {
		float n = textureLod(ruido, UV * vec2(1.0, 0.7) + vec2(0.0, -TIME * 0.6 + semente), 0.0).r - 0.45;
		VERTEX += NORMAL * n * torce * UV.y;
	}
}

void fragment() {
	vec2 u = UV * escala * 0.85 + corre * TIME + semente * 7.3;
	vec4 a = textureLod(ruido, u, 2.4);
	vec4 b = textureLod(ruido, u * vec2(1.9, 1.5) + corre * TIME * 0.6 + a.r * 0.15, 2.4);
	float n = mix(a.r * 0.68 + b.r * 0.32, a.b * 0.6 + b.b * 0.4, fios * 0.7);
	float forma = smoothstep(0.0, max(base_dura, 0.001), UV.y) * smoothstep(1.0, 1.0 - max(ponta_mole, 0.001), UV.y);
	if (afina_x) forma *= smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	forma *= smoothstep(revela * 1.12, revela * 1.12 - 0.12, revela_em_x ? UV.x : UV.y);
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float d = (n - 0.5) * 2.3 + mix(-0.15, 1.05, forma) - corte * 1.25;
	d -= (1.0 - smoothstep(0.0, 0.30, forma)) * 1.6;
	d -= fresnel * smoothstep(0.62, 0.20, f) * 2.0;
	d -= smoothstep(0.34, 0.0, forca) * 1.8; // apagar é encolher, não ficar transparente
	d -= smoothstep(3.8, 1.4, -VERTEX.z) * 2.2;
	if (d < 0.0) discard;
	ALBEDO = pinta_magia(min(d, 1.25 - f * 0.55), cor_borda, cor_meio, cor_centro, 0.45, 1.0 + 0.45 * min(forca, 1.4));
}

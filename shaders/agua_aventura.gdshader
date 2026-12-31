shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Mar, lagoas e rios: água pintada, com o fundo a ver-se na beira, espuma em traços e o céu por cima.
#include "aventura.gdshaderinc"

uniform sampler2D altura : filter_nearest, repeat_disable;
uniform sampler2D relva : source_color, filter_linear, repeat_disable;
uniform bool rio = false;
uniform vec4 mundo_ceu = vec4(0.45, 0.62, 0.75, 1.0); // cor do céu refletida (linear) e luz geral
uniform vec4 astro = vec4(0.4, 0.7, 0.3, 1.0); // rumo do astro e força
uniform vec4 astro_cor = vec4(1.0, 0.9, 0.7, 0.0); // cor; quanto a água brilha por si (paul de noite)

varying vec3 wp;
varying vec3 tinta;
varying float declive;
varying vec2 rumo;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tinta = COLOR.rgb;
	declive = COLOR.a;
	rumo = UV2;
}

float fundo(vec2 p) {
	vec2 g = clamp((p - ORIGEM) / 4.0, vec2(0.0), vec2(1535.0));
	ivec2 i = ivec2(floor(g)); vec2 f = fract(g);
	return mix(mix(texelFetch(altura, i, 0).r, texelFetch(altura, i + ivec2(1, 0), 0).r, f.x), mix(texelFetch(altura, i + ivec2(0, 1), 0).r, texelFetch(altura, i + ivec2(1, 1), 0).r, f.x), f.y);
}

void fragment() {
	float ds = length(VERTEX), t = vento.w;
	float pr = max(wp.y - fundo(wp.xz), 0.0);
	vec2 q = rio ? vec2(UV.x, UV.y) : wp.xz;
	float vel = rio ? 0.9 + declive * 9.0 : 0.35;
	vec2 an = rio ? vec2(0.0, -t * vel) : vento.xy * t * 0.5;
	float a, b, c1;
	if (rio) {
		a = rd(vec2(q.x * 1.1, (q.y + an.y) * 0.34));
		b = rd(vec2(q.x * 2.9 + 3.0, (q.y + an.y * 1.2) * 0.8));
		c1 = rd(vec2(q.x * 1.1 + 0.4, (q.y + an.y) * 0.34 + 0.15));
	} else {
		a = rd(q * vec2(0.22, 0.31) + an * 0.3);
		b = rd(q.yx * vec2(0.62, 0.9) - an * 0.5);
		c1 = rd(q * vec2(0.22, 0.31) + an * 0.3 + 0.3);
	}
	float on = a * 0.62 + b * 0.38;
	float perto = 1.0 - smoothstep(20.0, 260.0, ds);
	vec3 n = normalize(vec3((a - c1) * 0.9 * perto + (b - 0.5) * 0.10, 1.0, (b - 0.5) * 0.22 * perto + (a - 0.5) * 0.08));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fr = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	vec3 terra = textureLod(relva, (wp.xz - ORIGEM) / LADO, 3.0).rgb;
	// da beira clara ao fundo azul-verde
	vec3 raso = rio ? mix(vec3(0.09, 0.40, 0.40), tinta * 3.2 + 0.08, 0.35) : vec3(0.07, 0.42, 0.42);
	vec3 fundo_c = rio ? mix(vec3(0.015, 0.14, 0.21), tinta * 1.6, 0.35) : vec3(0.012, 0.12, 0.23);
	raso = mix(raso, raso * (0.55 + terra * 1.3), 0.4);
	vec3 c = mix(raso, fundo_c, smoothstep(0.2, rio ? 1.6 : 6.0, pr + (on - 0.5) * 0.7));
	c *= 0.80 + 0.36 * smoothstep(0.32, 0.68, on);
	c *= mundo_ceu.w;
	c = mix(c, mundo_ceu.rgb * (0.8 + 0.4 * on), clamp(fr * 0.7 + 0.03, 0.0, 0.72));
	// reflexo do astro em pinceladas
	vec3 r = reflect(-v, normalize(vec3(n.x * 1.8, 1.0, n.z * 1.8)));
	float br = max(dot(r, astro.xyz), 0.0);
	c += astro_cor.rgb * astro.w * (pow(br, 24.0) * 0.22 + smoothstep(0.55, 0.75, on) * pow(br, 90.0) * 1.3);
	// espuma: na margem, nos rápidos e nas cristas
	float beira = smoothstep(0.26, 0.03, pr + (on - 0.5) * 0.3);
	float linha = rio ? 0.0 : smoothstep(0.10, 0.0, abs(fract(pr * 0.9 + t * 0.10 + a * 0.5) - 0.5) - 0.02) * smoothstep(1.3, 0.2, pr) * smoothstep(0.03, 0.12, fwidth(pr) * 4.0 + 0.05) * smoothstep(0.4, 0.55, b);
	float S = rio ? smoothstep(0.05, 0.28, declive) : 0.0;
	float es = clamp(beira * smoothstep(0.42, 0.56, b) * 0.7 + linha * 0.4 + S * smoothstep(0.62 - 0.26 * S, 0.74 - 0.2 * S, on), 0.0, 1.0);
	es += (rio ? 0.16 * smoothstep(0.64, 0.70, a) * perto : 0.10 * smoothstep(0.69, 0.74, on) * perto) * (1.0 - es);
	c = mix(c, vec3(0.90, 0.97, 0.98) * (0.25 + 0.75 * mundo_ceu.w), es * 0.86);
	c += vec3(0.05, 0.55, 0.45) * astro_cor.a * smoothstep(0.35, 0.8, on);
	FOG = ar(wp, CAMERA_POSITION_WORLD);
	ALBEDO = vec3(0.0);
	EMISSION = c;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	ALPHA = clamp(smoothstep(0.0, 0.10, pr) * mix(0.62, 1.0, smoothstep(0.1, 1.1, pr)) + es * 0.4, 0.0, 1.0);
}

void light() { }

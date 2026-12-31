shader_type spatial;
// Pedras soltas, colunas, arcos e falésias: levam a cor da rocha da terra onde estão.
#include "aventura.gdshaderinc"

uniform sampler2D rocha : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relva : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D chao : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D pintura : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 olho;
uniform float de = 0.0;
uniform float ate = 80.0;

varying vec3 wp;
varying vec3 wn;
varying float sol_livre;
varying float some;
varying float entra;
varying float alto;
varying float gasto;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 pe = MODEL_MATRIX[3].xyz;
	alto = wp.y - pe.y;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float d = distance(pe.xz, olho.xz);
	some = 1.0 - smoothstep(ate, ate + 9.0, d);
	entra = de < 0.5 ? 1.0 : smoothstep(de, de + 9.0, d);
}

void fragment() {
	float ruido = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (some < ruido || entra < 1.0 - ruido) discard;
	vec2 uv = (wp.xz - ORIGEM) / LADO;
	vec4 P = texture(rocha, uv), K = texture(chao, uv), R = texture(relva, uv);
	vec2 an = abs(wn.xz) + 0.001; an /= an.x + an.y;
	float t = mix(dot(vec2(texture(pintura, wp.zy / 5.2).b, texture(pintura, wp.xy / 5.2).b), an), texture(pintura, wp.xz / 4.6).g, smoothstep(0.55, 0.8, wn.y));
	float b = rd(wp.xz * 0.31 + wp.y * 0.2), v = dot(COLOR.rgb, vec3(0.333));
	vec3 c = P.rgb * (0.30 + 0.95 * t) * mix(vec3(0.76, 0.86, 1.04), vec3(1.16, 1.03, 0.86), smoothstep(0.25, 0.75, b * 0.6 + 0.4 * rd(vec2(wp.y * 0.6, 4.0))));
	c *= 0.7 + 0.6 * smoothstep(0.1, 0.7, v);
	c = mix(c, R.rgb * (0.5 + 0.7 * t), smoothstep(0.45, 0.85, wn.y + 0.5 * (b - 0.5)) * 0.75 * smoothstep(0.15, 0.5, R.a) * (1.0 - K.a));
	c = mix(c, vec3(0.70, 0.78, 0.92), smoothstep(0.35, 0.7, wn.y + 0.5 * (b - 0.5)) * K.a);
	c = mix(c, mix(K.rgb, R.rgb, 0.5) * (0.5 + 0.7 * t), smoothstep(0.7, 0.0, alto + (b - 0.5) * 0.5) * 0.6);
	c *= mix(vec3(0.44, 0.47, 0.60), vec3(1.0), smoothstep(-0.05, 0.55, alto + (b - 0.5) * 0.4)); // o pé
	gasto = mix(0.98, 0.60, smoothstep(0.55, 0.85, t) * smoothstep(0.45, 0.7, b)) - 0.3 * ceu_dia.w;
	ALBEDO = pigmento(c) * (1.0 - 0.3 * ceu_dia.w);
	EMISSION = vec3(2.4, 0.55, 0.08) * P.a * smoothstep(0.03, 0.0, abs(rd(wp.xz * 0.9 + wp.y) - 0.5)) * 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = gasto;
	SPECULAR = 0.0;
	sol_livre = nuvens_no_chao(wp.xz);
	FOG = ar(wp, CAMERA_POSITION_WORLD);
}

void light() {
	vec3 lc = LIGHT_COLOR;
	float att = ATTENUATION;
	DIFFUSE_LIGHT += cel_difusa(dot(NORMAL, LIGHT), att, lc, LIGHT_IS_DIRECTIONAL, sol_livre);
	SPECULAR_LIGHT += cel_brilho(NORMAL, LIGHT, VIEW, att * sol_livre, lc, gasto);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += lc * cel_recorte(NORMAL, LIGHT, VIEW) * sol_livre / PI;
}

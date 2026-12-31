shader_type spatial;
render_mode cull_disabled;
// Árvores, moitas e caniços. O alfa da cor separa a folha (recortada) da madeira.
#include "aventura.gdshaderinc"

uniform sampler2D folhas : filter_linear_mipmap, repeat_disable;
uniform vec3 olho;
uniform float de = 0.0; // de onde até onde se mostra esta versão, em metros
uniform float ate = 60.0;
uniform float balanco = 0.004;

varying float folha;
varying float sol_livre;
varying float some;
varying float entra;
varying vec3 tinta;
varying vec3 wp;
varying vec4 nev;

void vertex() {
	folha = step(0.5, COLOR.a);
	vec3 pe = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float alto = max(VERTEX.y, 0.0), r = rajada(pe.xz), t = vento.w;
	float f = (0.35 + r) * vento.z;
	w.xz += vento.xy * alto * alto * balanco * f * (1.0 + 0.35 * sin(t * 1.3 + pe.x));
	float ph = w.x * 0.9 + w.z * 0.7 + w.y * 1.1;
	w += folha * vec3(sin(t * 2.3 + ph), sin(t * 3.1 + ph * 1.3) * 0.6, cos(t * 2.0 + ph)) * 0.035 * f * smoothstep(0.0, 2.0, alto + 0.6);
	wp = w;
	nev = ar_leve(w, CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	float d = distance(pe.xz, olho.xz);
	some = 1.0 - smoothstep(ate, ate + 9.0, d);
	entra = de < 0.5 ? 1.0 : smoothstep(de, de + 9.0, d);
	float h = fract(sin(dot(floor(pe.xz * 3.0), vec2(12.9, 78.2))) * 43758.5);
	tinta = mix(vec3(0.84, 0.98, 1.06), vec3(1.16, 1.03, 0.78), h);
	NORMAL = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float ruido = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (some < ruido || entra < 1.0 - ruido) discard;
	float perto = length(VERTEX);
	if (perto < 3.2 && ruido > smoothstep(1.2, 3.2, perto)) discard;
	if (perto < 16.0 && no_caminho(wp, CAMERA_POSITION_WORLD) * 0.93 > ruido) discard;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float cz = dot(c, vec3(0.3, 0.6, 0.1));
	if (folha > 0.5) {
		vec4 f = texture(folhas, UV);
		if (f.a < mix(0.5, 0.28, smoothstep(10.0, 70.0, perto))) discard;
		c = mix(vec3(cz), c, 1.35);
		c = c * 2.7 / (1.0 + c * 1.7) + 0.01;
		c = mix(c * vec3(0.52, 0.80, 0.86), c * vec3(1.18, 1.06, 0.74), smoothstep(0.22, 0.72, f.r)) * (0.48 + 1.0 * f.r) * tinta;
	} else {
		c = c * 1.9 / (1.0 + c);
		float g = rd(vec2((wp.x + wp.z) * 9.0, wp.y * 1.4));
		c *= mix(vec3(0.62, 0.72, 0.9), vec3(1.25, 1.08, 0.86), g);
	}
	ALBEDO = pigmento(c) * (1.0 - 0.2 * ceu_dia.w);
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = nev;
	sol_livre = nuvens_no_chao(wp.xz);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float l = LIGHT_IS_DIRECTIONAL ? degraus(nl) * sol_livre : smoothstep(-0.3, 0.9, nl);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	// a folha contra o sol acende-se
	float tr = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * folha;
	DIFFUSE_LIGHT += tr * 0.75 * vec3(1.0, 0.95, 0.45) * ATTENUATION * LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? sol_livre : 0.0);
}

shader_type spatial;
render_mode cull_disabled;
// Árvore de longe: um cartão virado a quem olha, com o retrato da árvore de perto.
#include "aventura.gdshaderinc"

uniform sampler2D retratos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 olho;
uniform float de = 180.0;
uniform float ate = 1200.0;
const vec2 GRADE = vec2(5.0, 4.0);

varying float sol_livre;
varying float some;
varying float entra;
varying vec3 tinta;
varying vec4 nev;

void vertex() {
	vec3 pe = MODEL_MATRIX[3].xyz;
	float e = length(MODEL_MATRIX[0].xyz), a = length(MODEL_MATRIX[1].xyz);
	vec3 v = olho - pe; v.y = 0.0; v = normalize(v + vec3(1e-4));
	vec3 r = vec3(v.z, 0.0, -v.x);
	float tam = INSTANCE_CUSTOM.y;
	vec3 w = pe + r * VERTEX.x * e * tam + vec3(0.0, (VERTEX.y - 0.03) * a * tam, 0.0);
	w.xz += vento.xy * VERTEX.y * VERTEX.y * 0.35 * rajada(pe.xz) * vento.z;
	nev = ar_leve(w, CAMERA_POSITION_WORLD);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	float q = floor(INSTANCE_CUSTOM.x + 0.5);
	UV = (vec2(mod(q, GRADE.x), floor(q / GRADE.x)) + UV) / GRADE;
	NORMAL = normalize(v * 0.75 + r * (INSTANCE_CUSTOM.z) + vec3(0.0, 0.62, 0.0));
	float d = distance(pe.xz, olho.xz);
	some = 1.0 - smoothstep(ate, ate + 60.0, d);
	entra = smoothstep(de, de + 9.0, d);
	float h = fract(sin(dot(floor(pe.xz * 3.0), vec2(12.9, 78.2))) * 43758.5);
	tinta = mix(vec3(0.84, 0.98, 1.06), vec3(1.16, 1.03, 0.78), h);
	sol_livre = nuvens_no_chao(pe.xz);
}

void fragment() {
	float ruido = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (some < ruido || entra < 1.0 - ruido) discard;
	vec4 f = texture(retratos, UV);
	if (f.a < 0.35) discard;
	ALBEDO = (f.rgb * 1.25 + 0.012) * tinta;
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	FOG = nev;
}

void light() {
	float l = LIGHT_IS_DIRECTIONAL ? degraus(dot(NORMAL, LIGHT)) * sol_livre : 0.0;
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
}

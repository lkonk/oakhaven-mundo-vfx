shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A coluna de fumo por cima de cada fogueira: é por ela que se acha o próximo descanso, a mais de um quilómetro.
// Uma tela por fogueira, sempre de frente. Acesa: fumo cheio e brasa no pé. Apagada: um fio que mal se vê.
#include "aventura.gdshaderinc"

uniform float alcance = 1500.0;

varying float forca;
varying float acesa;
varying vec3 cor_ar;
varying float seme;

void vertex() {
	vec3 pe = MODEL_MATRIX[3].xyz;
	acesa = INSTANCE_CUSTOM.x;
	seme = INSTANCE_CUSTOM.y;
	vec3 v = CAMERA_POSITION_WORLD - pe;
	float d = length(v.xz);
	vec2 f = v.xz / max(d, 0.01);
	float y = VERTEX.y;
	float alto = mix(26.0, 46.0, acesa) * mix(1.0, 1.7, smoothstep(300.0, 1200.0, d)); // ao longe cresce, para ainda se ler
	float largo = (1.4 + 10.0 * y * y) * mix(0.55, 1.0, acesa) * mix(1.0, 2.4, smoothstep(250.0, 1200.0, d));
	vec3 w = pe + vec3(f.y * VERTEX.x * largo, 0.4 + y * alto, -f.x * VERTEX.x * largo);
	w.xz += vento.xy * vento.z * 9.0 * y * y; // o vento leva o cimo
	w.xz += vec2(sin(vento.w * 0.5 + y * 5.0 + seme * 9.0), cos(vento.w * 0.4 + y * 4.0)) * y * 0.8;
	forca = smoothstep(26.0, 70.0, d) * (1.0 - smoothstep(alcance * 0.75, alcance, d)) * mix(0.42, 0.95, acesa);
	cor_ar = cor_do_ar(normalize(w - CAMERA_POSITION_WORLD), d);
	if (forca < 0.004) w = vec3(pe.x, -900.0, pe.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y, x = UV.x * 2.0 - 1.0;
	float n = rd(vec2(UV.x * 1.6 + seme * 31.0, y * 3.4 - vento.w * 0.16)) * 0.6 + rd(vec2(UV.x * 4.3 + seme * 7.0, y * 8.0 - vento.w * 0.31)) * 0.4;
	float m = 1.0 - smoothstep(0.35, 1.0, abs(x) + (0.5 - n) * 1.1);
	float brasa = acesa * smoothstep(0.13, 0.0, y);
	float dia = clamp(dot(ar_bruma, vec3(0.3, 0.59, 0.11)) * 1.8, 0.22, 1.0);
	vec3 c = mix(cor_ar * 0.62, vec3(0.55, 0.53, 0.56) * dia, 0.45);
	c = mix(c, vec3(1.0, 0.50, 0.20) * 1.15, brasa * 0.8);
	ALBEDO = c;
	ALPHA = clamp(forca * mix(0.6, 1.0, dia) * m * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.45, y) * (0.75 + 0.5 * brasa), 0.0, 0.9);
}

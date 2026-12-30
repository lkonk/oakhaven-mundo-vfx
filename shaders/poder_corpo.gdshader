shader_type spatial;
// Pedra, gelo, ferro, ouro, osso e água dos poderes: matéria com luz, que se parte em brasas ao sair.
render_mode cull_disabled;
#include "res://shaders/poder_corpo_base.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_funda : source_color = vec3(0.05);
uniform vec3 cor_meia : source_color = vec3(0.4);
uniform vec3 cor_clara : source_color = vec3(1.0);
uniform float metal = 0.0;
uniform float rugoso = 0.5;
uniform float veios = 0.0; // fendas acesas
uniform float silhueta = 0.5; // luz no contorno
uniform float miolo = 0.0; // luz que vem de dentro (gelo, água)
uniform vec2 corre = vec2(0.0);
uniform float escala = 0.45;
varying vec3 mundo_n;
varying vec3 onde;

void vertex() {
	NASCE
	onde = local + semente * 7.0;
	mundo_n = abs(NORMAL);
}

float pinta(vec2 p, out float fenda) {
	vec4 q = texture(ruido, p);
	fenda = q.b;
	return q.r;
}

void fragment() {
	vec3 w = mundo_n / (mundo_n.x + mundo_n.y + mundo_n.z + 0.001);
	vec3 p = onde * escala;
	float fx;
	float fy;
	float fz;
	float n = pinta(p.zy + corre * t, fx) * w.x + pinta(p.xz + corre * t, fy) * w.y + pinta(p.xy + corre * t, fz) * w.z;
	float fenda = fx * w.x + fy * w.y + fz * w.z;
	float corta = fim * 1.2 + (1.0 - vida) * 0.0;
	if (n * 0.9 + 0.05 < corta) {
		discard;
	}
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.4, 4.0, -VERTEX.z)) {
		discard;
	}
	vec3 nn = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = nn;
	float f = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(cor_funda * 1.6, cor_meia * 0.75, smoothstep(0.25, 0.75, n)) * (0.85 + 0.3 * tom);
	METALLIC = metal;
	ROUGHNESS = clamp(rugoso + (n - 0.5) * 0.35, 0.08, 1.0);
	SPECULAR = 0.5;
	float beira = smoothstep(corta + 0.14, corta, n * 0.9 + 0.05) * step(0.001, fim);
	float v = smoothstep(0.62, 0.86, fenda) * veios * (0.6 + 0.4 * sin(t * 5.0 + n * 9.0));
	// o brilho de dentro segue a forma: mais em cima, escuro nas faces de baixo, senão a peça fica chapada
	float cima = (INV_VIEW_MATRIX * vec4(nn, 0.0)).y * 0.5 + 0.5;
	float volume = mix(0.12, 1.0, cima * cima) * (0.45 + 0.75 * n);
	EMISSION = cor_meia * (v * 1.1 + miolo * (0.05 + 0.42 * volume * volume)) + cor_clara * (v * v * 0.4 + beira * 1.2) + cor_meia * f * silhueta * 0.5 * volume;
	// ao nascer vem em brasa
	EMISSION += cor_clara * pow(1.0 - vida, 3.0) * 0.6;
}

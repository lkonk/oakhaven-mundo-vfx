shader_type spatial;
// Chão das regiões do trailer: manto (neve, cinza ou erva) no plano, rocha em camadas nas encostas.
uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 manto : source_color = vec3(0.7);
uniform vec3 manto2 : source_color = vec3(0.5);
uniform float textura = 0.5; // quanto da imagem entra no manto
uniform vec3 trilho : source_color = vec3(0.3);
uniform vec3 pedra : source_color = vec3(0.32, 0.32, 0.35);
uniform vec3 pedra2 : source_color = vec3(0.12, 0.12, 0.14);
uniform float corte = 0.74; // inclinação onde começa a rocha
uniform float ondas = 0.5; // ondulação que o vento deixa
uniform float brasas = 0.0;
uniform float molhado = -100.0; // altura até onde a pedra está molhada
varying vec3 pos;
varying vec3 nor;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = NORMAL;
}

vec4 tri(vec3 p, vec3 w, vec2 e) {
	return texture(ruido, p.zy * e) * w.x + texture(ruido, p.xz * e.x) * w.y + texture(ruido, p.xy * e) * w.z;
}

void fragment() {
	vec3 n = normalize(nor);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec4 g = texture(ruido, pos.xz * 0.011);
	vec4 f = texture(ruido, pos.xz * 0.17);
	vec4 a = tri(pos, w, vec2(0.035, 0.085));
	vec4 b = tri(pos, w, vec2(0.23));
	vec4 d = tri(pos, w, vec2(0.9));
	float camada = sin(pos.y * 1.3 + a.r * 11.0) * 0.5 + 0.5;
	float rel = a.b * 0.45 + b.g * 0.28 + camada * 0.17 + d.r * 0.10;
	vec3 cp = mix(pedra2, pedra, smoothstep(0.22, 0.78, rel)) * (0.7 + 0.6 * b.a);
	vec3 tx = mix(texture(base, pos.xz * 0.19).rgb, texture(base, pos.zx * 0.067 + 0.3).rgb, 0.45);
	vec2 q = pos.xz + (g.rg - 0.5) * 26.0;
	float on = texture(ruido, vec2(q.x * 0.05 + q.y * 0.02, q.y * 0.34)).r;
	vec3 cm = mix(manto2, manto, smoothstep(0.2, 0.8, g.r * 0.6 + on * 0.4));
	cm *= mix(vec3(1.0), tx * 3.0, textura) * (0.88 + 0.24 * f.g);
	cm = mix(cm, trilho * (0.7 + 0.6 * f.r), smoothstep(0.35, 0.75, COLOR.r + (f.b - 0.5) * 0.6) * 0.8);
	float p = smoothstep(corte + 0.07, corte - 0.07, n.y + (b.r - 0.5) * 0.24 + (a.g - 0.5) * 0.16);
	vec3 c = mix(cm, cp, p);
	float mo = smoothstep(molhado + 2.0, molhado - 1.0, pos.y + a.r * 2.0);
	ALBEDO = c * mix(1.0, 0.42, mo);
	ROUGHNESS = mix(mix(0.92, 0.85, p), 0.25, mo);
	SPECULAR = 0.35;
	if (brasas > 0.0) {
		float r = texture(ruido, pos.xz * 0.075 + 0.2).r;
		float veia = smoothstep(0.035, 0.0, abs(r - 0.5)) * smoothstep(0.52, 0.72, g.b);
		EMISSION = vec3(1.0, 0.22, 0.03) * veia * brasas * (0.6 + 0.4 * sin(TIME * 2.0 + f.r * 12.0)) * (1.0 - p) * (1.0 - smoothstep(35.0, 95.0, -VERTEX.z));
	}
	float alt = mix(on * ondas * 0.35 + f.r * 0.10, rel * 0.9, p);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(alt) * r1 + dFdy(alt) * r2);
	float perto = 1.0 - smoothstep(15.0, 70.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - grad * mix(0.12, 0.4, perto));
}

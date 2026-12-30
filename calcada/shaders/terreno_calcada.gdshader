shader_type spatial;
// Chão do mapa de 1 km. Mistura por terra (cor do vértice), inclinação e altitude.
// r = estrada, g = lama, b = cinza, a = campo seco. Rocha triplanar em camadas nas encostas.
uniform sampler2D relva : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D calcada : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lama : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_relva : source_color = vec3(0.34, 0.40, 0.21);
uniform vec3 cor_seca : source_color = vec3(0.55, 0.45, 0.24);
uniform vec3 cor_cinza : source_color = vec3(0.30, 0.285, 0.285);
uniform vec3 cor_rocha : source_color = vec3(0.35, 0.345, 0.355);
uniform vec3 cor_rocha2 : source_color = vec3(0.15, 0.145, 0.16);
uniform float neve_altura = 66.0;
uniform float molhado = 0.0; // chuva
varying vec3 pos;
varying vec3 nor;

void vertex() {
	pos = VERTEX + MODEL_MATRIX[3].xyz;
	nor = NORMAL;
}

vec3 rocha(vec3 p, vec3 n, float dist, out float relevo) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec4 a = texture(ruido, p.zy * vec2(0.045, 0.10)) * w.x + texture(ruido, p.xz * 0.05) * w.y + texture(ruido, p.xy * vec2(0.045, 0.10)) * w.z;
	vec4 b = texture(ruido, p.zy * 0.29) * w.x + texture(ruido, p.xz * 0.29) * w.y + texture(ruido, p.xy * 0.29) * w.z;
	// ao longe o desenho fino repetia-se: aí manda a mancha larga e as camadas
	float d = smoothstep(70.0, 260.0, dist);
	vec4 v = texture(ruido, p.zy * vec2(0.0071, 0.021)) * w.x + texture(ruido, p.xz * 0.0083) * w.y + texture(ruido, p.xy * vec2(0.0067, 0.019)) * w.z;
	a = mix(a, v, d);
	b = mix(b, texture(ruido, (p.xz + p.yy) * 0.031), d);
	float camada = sin(p.y * mix(1.9, 0.75, d) + a.r * mix(10.0, 7.0, d)) * 0.5 + 0.5;
	relevo = a.b * 0.5 + b.g * 0.28 + camada * 0.22;
	return mix(cor_rocha2, cor_rocha, smoothstep(0.25, 0.8, relevo)) * (0.72 + 0.5 * b.a);
}

void fragment() {
	vec3 n = normalize(nor);
	float longe = smoothstep(60.0, 260.0, -VERTEX.z);
	vec4 g = texture(ruido, pos.xz * 0.0067);
	vec4 f = texture(ruido, pos.xz * 0.21);
	vec3 t1 = mix(texture(relva, pos.xz * 0.19).rgb, texture(relva, pos.zx * 0.043 + 0.3).rgb, mix(0.45, 1.0, longe));
	t1 = mix(vec3(dot(t1, vec3(0.30, 0.55, 0.15))) * vec3(0.98, 1.0, 0.86), t1, mix(0.55, 0.12, longe));
	vec3 manto = mix(cor_relva, cor_seca, clamp(COLOR.a * 1.15 + (g.g - 0.5) * 0.7, 0.0, 1.0));
	vec3 cr = t1 * 1.5 * mix(vec3(1.0), manto * 3.0, 0.8) * mix(0.68, 1.28, g.r);
	vec3 cl = texture(lama, pos.xz * mix(0.17, 0.05, longe)).rgb * 1.2;
	vec3 cz = cor_cinza * mix(0.55, 1.35, dot(cl, vec3(0.8))) * mix(0.8, 1.2, f.g);
	cr = mix(cr, cz, smoothstep(0.3, 0.7, COLOR.b + (f.r - 0.5) * 0.5));
	vec3 cc = texture(calcada, pos.xz * 0.2).rgb * 1.7;
	float hr;
	vec3 cp = rocha(pos, n, -VERTEX.z, hr);

	float l = smoothstep(0.35, 0.75, COLOR.g + (f.r - 0.5) * 0.5);
	float e = smoothstep(0.38, 0.62, COLOR.r + (f.b - 0.5) * 0.7);
	float p = smoothstep(0.83, 0.70, n.y + (f.r - 0.5) * 0.14);
	vec3 c = mix(cr, cl, l);
	float r = mix(0.95, 0.55, l);
	// fora da cidade a estrada é terra batida com pedras
	c = mix(c, mix(cl * vec3(1.02, 0.96, 0.88), cc, smoothstep(0.35, 0.65, f.a)), e);
	r = mix(r, 0.7, e);
	p *= 1.0 - e;
	c = mix(c, cp, p);
	r = mix(r, 0.85, p);
	float neve = smoothstep(neve_altura - 9.0, neve_altura + 9.0, pos.y + (g.r - 0.5) * 34.0) * smoothstep(0.52, 0.74, n.y + (hr - 0.5) * 0.3);
	c = mix(c, vec3(0.50, 0.54, 0.60), neve);
	float agua = smoothstep(-2.7, -3.5, pos.y);
	c *= mix(1.0, 0.45, agua) * mix(1.0, 0.72, molhado * (1.0 - neve));
	// sombra de contacto nas dobras da rocha
	c *= mix(1.0, 0.72, p * smoothstep(0.55, 0.25, hr));
	// segura os claros das pedras: o chão não pode brilhar mais do que quem lá anda
	c /= 1.0 + max(dot(c, vec3(0.3, 0.5, 0.2)) - 0.16, 0.0) * 2.4 * (1.0 - neve);
	ALBEDO = c;
	ROUGHNESS = mix(mix(r, r * 0.55, molhado), 0.35, agua);
	SPECULAR = 0.2;
	float alt = mix(dot(c, vec3(0.6)), hr * 0.8, p);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(alt) * r1 + dFdy(alt) * r2);
	float perto = 1.0 - smoothstep(12.0, 45.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - grad * 0.13 * perto);
}

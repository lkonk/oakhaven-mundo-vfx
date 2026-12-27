shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Mar aberto: quatro ondas de Gerstner, espuma na crista e onde bate na rocha.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 cor_funda : source_color = vec3(0.012, 0.035, 0.045);
uniform vec3 cor_crista : source_color = vec3(0.05, 0.16, 0.17);
uniform vec3 cor_ceu : source_color = vec3(0.2, 0.25, 0.3);
uniform float altura = 1.0;
varying vec3 pos;
varying float topo;

void onda(vec2 p, vec2 d, float l, float a, float v, inout vec3 o, inout vec3 n) {
	d = normalize(d);
	float k = 6.28318 / l;
	float f = k * (dot(d, p) - v * TIME);
	o += vec3(d.x * a * 0.85 * cos(f), a * sin(f), d.y * a * 0.85 * cos(f));
	n -= vec3(d.x * k * a * cos(f), 0.0, d.y * k * a * cos(f));
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 o = vec3(0.0);
	vec3 n = vec3(0.0, 1.0, 0.0);
	onda(p, vec2(0.25, 1.0), 47.0, 1.25 * altura, 7.5, o, n);
	onda(p, vec2(-0.35, 1.0), 29.0, 0.72 * altura, 6.2, o, n);
	onda(p, vec2(0.8, 0.7), 17.0, 0.38 * altura, 4.6, o, n);
	onda(p, vec2(-0.7, 0.5), 9.5, 0.18 * altura, 3.6, o, n);
	topo = o.y / (2.2 * max(altura, 0.01));
	VERTEX += o;
	NORMAL = normalize(n);
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 e = vec2(0.02, 0.0);
	vec2 a = pos.xz * 0.045 + vec2(0.012, 0.03) * TIME;
	vec2 b = pos.zx * 0.13 - vec2(0.02, 0.035) * TIME;
	float h = texture(ruido, a).r + texture(ruido, b).r * 0.55;
	vec3 fino = vec3(h - texture(ruido, a + e.xy).r - texture(ruido, b + e.yx).r * 0.55, 0.0, h - texture(ruido, a + e.yx).r - texture(ruido, b + e.xy).r * 0.55);
	float longe = smoothstep(180.0, 20.0, -VERTEX.z);
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(fino * 1.7 * mix(0.35, 1.0, longe), 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(cor_funda, cor_crista, smoothstep(0.0, 0.9, topo));
	c = mix(c, cor_ceu, clamp(fr * 0.8 + 0.03, 0.0, 0.85));
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(fundo, SCREEN_UV).r, 1.0);
	float d = max(-v.z / v.w + VERTEX.z, 0.0);
	float r1 = texture(ruido, pos.xz * 0.09 + vec2(0.0, 0.03) * TIME).b;
	float r2 = texture(ruido, pos.xz * 0.37 - vec2(0.02, 0.0) * TIME).r;
	float renda = smoothstep(0.42, 0.75, r1 * 0.6 + r2 * 0.55);
	float esp = smoothstep(0.35, 0.95, topo + (r1 - 0.5) * 0.5) * renda;
	esp = max(esp, smoothstep(5.5, 0.2, d + (r2 - 0.5) * 3.0) * smoothstep(0.25, 0.6, r2 + r1 * 0.4));
	esp = max(esp, smoothstep(0.62, 0.8, r1) * r2 * 0.22);
	ALBEDO = mix(vec3(0.0), vec3(0.62, 0.68, 0.70), esp);
	EMISSION = c * (1.0 - esp * 0.85);
	NORMAL = n;
	ROUGHNESS = mix(0.14, 0.9, esp);
	SPECULAR = 0.55;
}

shader_type spatial;
// Pele, pano, couro e aço dos personagens, com clarão de golpe e desfazer na morte.
uniform sampler2D cor_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float relevo = 1.0;
uniform float rugoso = 1.0;
uniform float metal = 0.0;
uniform bool usa_orm = false;
uniform bool aco = false; // cor_tex traz claro/rugosidade/ferrugem
uniform vec3 cor_brilho : source_color = vec3(0.0);
uniform float brilho = 0.0;
uniform float borda = 0.18; // luz fria na silhueta
uniform vec3 cor_borda : source_color = vec3(0.45, 0.55, 0.75);
uniform float lama = 0.55; // sujidade dos pés aos joelhos
instance uniform float clarao = 0.0;
instance uniform float desfaz = 0.0;
instance uniform float contorno = 0.0; // recorta a silhueta no escuro
uniform vec3 cor_contorno : source_color = vec3(0.42, 0.72, 0.80);
instance uniform vec4 cor_desfaz : source_color = vec4(1.0, 0.35, 0.08, 1.0);
instance uniform vec4 mal : source_color = vec4(0.0); // cor do mal que sofre (gelo, fogo, veneno); a = quanto cobre
varying float alto;

void vertex() {
	alto = VERTEX.y;
}

void fragment() {
	// colado à câmara, desfaz-se em pontos para não tapar a vista
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(1.0, 2.6, -VERTEX.z)) {
		discard;
	}
	vec4 c = texture(cor_tex, UV);
	vec3 a;
	float r;
	float m = metal;
	float oc = 1.0;
	if (aco) {
		a = mix(vec3(c.r) * tinta, vec3(0.13, 0.055, 0.028), c.b * 0.8);
		r = clamp(c.g * rugoso + c.b * 0.3, 0.22, 1.0);
		m = metal * (1.0 - c.b * 0.7);
	} else {
		a = c.rgb * tinta;
		r = rugoso;
		if (usa_orm) {
			vec3 o = texture(orm_tex, UV).rgb;
			oc = o.r;
			r = clamp(o.g * rugoso, 0.25, 1.0);
			m = o.b;
		}
	}
	vec4 n = texture(ruido, UV * 3.0);
	float s = lama * smoothstep(0.62, 0.05, alto + n.r * 0.35);
	a = mix(a, vec3(0.055, 0.042, 0.03), s);
	r = mix(r, 0.95, s);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = relevo;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	ALBEDO = a * mix(1.0, oc, 0.6);
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = 0.4;
	AO = oc;
	EMISSION = cor_brilho * brilho + cor_borda * f * borda * 0.35 + vec3(1.0, 0.62, 0.40) * clarao * (0.05 + f * 0.8);
	EMISSION += cor_contorno * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2) * contorno;
	if (mal.a > 0.0) {
		float q = smoothstep(0.62, 0.38, n.g * 0.8 + (1.0 - mal.a) * 0.45);
		ALBEDO = mix(ALBEDO, mal.rgb * (0.25 + dot(a, vec3(0.6))), q * mal.a);
		ROUGHNESS = mix(ROUGHNESS, 0.28, q * mal.a);
		EMISSION += mal.rgb * (q * 0.10 + f * 0.9) * mal.a;
	}
	if (desfaz > 0.0) {
		float k = texture(ruido, UV * 1.6).r * 0.7 + alto * 0.16;
		if (k < desfaz * 1.25) {
			discard;
		}
		EMISSION += cor_desfaz.rgb * smoothstep(0.10, 0.0, k - desfaz * 1.25) * 3.0;
	}
}

shader_type spatial;
render_mode diffuse_burley;
// Pelo, escama, couro e ferro dos bichos. A cor vem pintada nos vértices; UV = (rugosidade, metal).
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tom : source_color = vec3(1.0);
uniform float luz = 1.0;
uniform vec3 cor_borda : source_color = vec3(1.0, 0.86, 0.62);
instance uniform float clarao = 0.0;
instance uniform float desfaz = 0.0;
instance uniform float contorno = 0.0;
uniform vec3 cor_contorno : source_color = vec3(0.42, 0.72, 0.80);
instance uniform vec4 cor_desfaz : source_color = vec4(1.0, 0.35, 0.08, 1.0);
instance uniform vec4 mal : source_color = vec4(0.0);
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > smoothstep(0.7, 1.9, -VERTEX.z)) {
		discard;
	}
	float n = texture(ruido, lp.zy * vec2(1.3, 4.0) + lp.x).r;
	float g = texture(ruido, lp.zy * vec2(0.35, 0.5) + lp.x * 0.4).r;
	vec3 a = pow(COLOR.rgb, vec3(2.2)) * tom * luz;
	float cz = dot(a, vec3(0.3, 0.6, 0.1));
	a = max(mix(vec3(cz), a, 1.22), 0.0) * (0.72 + 0.34 * n + 0.28 * g);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = a;
	ROUGHNESS = clamp(UV.x + 0.12 * (n - 0.5), 0.3, 1.0);
	METALLIC = UV.y * 0.8;
	SPECULAR = 0.32;
	EMISSION = cor_borda * a * pow(f, 2.6) * 0.45 + vec3(1.0, 0.62, 0.40) * clarao * (0.05 + pow(f, 3.0) * 0.8) + cor_contorno * pow(f, 2.2) * contorno;
	if (mal.a > 0.0) {
		float q = smoothstep(0.62, 0.38, g * 0.8 + (1.0 - mal.a) * 0.45);
		ALBEDO = mix(ALBEDO, mal.rgb * (0.25 + cz), q * mal.a);
		EMISSION += mal.rgb * (q * 0.10 + f * 0.6) * mal.a;
	}
	if (desfaz > 0.0) {
		float k = g * 0.7 + lp.y * 0.16;
		if (k < desfaz * 1.25) {
			discard;
		}
		EMISSION += cor_desfaz.rgb * smoothstep(0.10, 0.0, k - desfaz * 1.25) * 3.0;
	}
}

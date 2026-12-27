shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Vitral aceso por trás. redondo = rosácea; senão, janela alta de dois arcos.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor_a : source_color = vec3(0.16, 0.34, 0.62);
uniform vec3 cor_b : source_color = vec3(0.75, 0.42, 0.16);
uniform float forca = 1.0;
uniform bool redondo = false;

float faixa(float x, float l) {
	return smoothstep(l, l * 1.6, abs(x));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float v;
	float cel;
	if (redondo) {
		float r = length(p);
		float a = atan(p.y, p.x) / 6.28318;
		if (r > 1.0) discard;
		float n = r < 0.28 ? 6.0 : (r < 0.62 ? 12.0 : 24.0);
		float s = fract(a * n) - 0.5;
		cel = floor(a * n) + n;
		v = faixa(0.5 - abs(s), 0.045 / max(r, 0.1) * n / 24.0) * faixa(r - 0.28, 0.022) * faixa(r - 0.62, 0.022) * smoothstep(1.0, 0.95, r) * faixa(r, 0.05);
		float petala = length(vec2(s * r * 6.28 / n * 2.2, fract(r * 2.9) - 0.5));
		v *= mix(0.35, 1.0, smoothstep(0.42, 0.36, petala));
	} else {
		vec2 q = vec2(fract(UV.x * 2.0) - 0.5, UV.y);
		float bico = 0.10 + pow(abs(q.x) * 2.0, 1.7) * 0.12;
		if (UV.y < 0.02) discard;
		vec2 g = vec2(q.x * 4.0 + UV.y * 9.0, q.x * 4.0 - UV.y * 9.0); // rede em losangos
		cel = floor(g.x) * 7.0 + floor(g.y) * 13.0 + floor(UV.x * 2.0) * 31.0;
		float med = length(vec2(q.x * 2.3, (fract(UV.y * 3.0) - 0.5) * 1.15)); // três medalhões por lanceta
		v = smoothstep(bico, bico + 0.01, UV.y) * smoothstep(0.46, 0.43, abs(q.x)) * faixa(fract(g.x + 0.5) - 0.5, 0.05) * faixa(fract(g.y + 0.5) - 0.5, 0.05) * faixa(med - 0.42, 0.02);
		cel = med < 0.42 ? cel + 400.0 : cel;
	}
	float h = fract(sin(cel * 91.7) * 4375.3);
	vec3 c = mix(cor_a, cor_b, cel > 399.0 ? step(0.35, h) : step(0.93, h)) * (0.55 + 0.6 * fract(h * 7.0));
	c *= 0.6 + 0.8 * texture(ruido, UV * 1.7).r;
	ALBEDO = mix(vec3(0.006, 0.007, 0.01), c * forca, v);
}

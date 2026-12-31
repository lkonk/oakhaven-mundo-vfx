shader_type spatial;
// O que o traço da classe mostra à volta do herói: hastes, brasas, gotas ou velas.
// Dois tons com um passo limpo entre eles e a beira clara, como as figuras. COLOR.r: 1 na parte que é lume (a chama da vela).
// INSTANCE_CUSTOM.x: quanto já apareceu (0 a 1); desfaz-se em grão, sem transparência.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 funda : source_color = vec3(0.12, 0.15, 0.30);
uniform vec3 meia : source_color = vec3(0.55, 0.65, 0.88);
uniform vec3 clara : source_color = vec3(0.95, 0.98, 1.0);
uniform vec3 cera_funda : source_color = vec3(0.36, 0.24, 0.20);
uniform vec3 cera : source_color = vec3(0.90, 0.80, 0.62);
uniform bool tem_cera = false;
// Só o que é magia ou lume passa de 1 e apanha o Glow.
uniform float brilho : hint_range(0.5, 4.0) = 1.0;

varying float aparece;

void vertex() {
	aparece = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec2 g = floor(FRAGCOORD.xy * 0.5);
	float grao = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
	if (grao > aparece) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	vec3 sol = normalize((VIEW_MATRIX * vec4(0.45, 0.8, 0.35, 0.0)).xyz);
	float luz = dot(n, sol);
	float beira = 1.0 - abs(dot(n, normalize(VIEW)));
	bool lume = !tem_cera || COLOR.r > 0.5;
	vec3 a = lume ? funda : cera_funda;
	vec3 b = lume ? meia : cera;
	vec3 cor = mix(a, b, smoothstep(-0.12, 0.02, luz));
	cor = mix(cor, lume ? clara : cera * 1.1, smoothstep(0.55, 0.62, luz));
	cor = mix(cor, a, smoothstep(0.66, 0.74, beira) * 0.8);
	ALBEDO = cor * (lume ? brilho : 1.0);
}

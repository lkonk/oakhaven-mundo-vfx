// Vida de uma peça de poder, igual para energia e matéria sólida: nasce, fica, parte-se.
// Cada instância traz em INSTANCE_CUSTOM: x = atraso (s), y = semente, z = atraso da saída (s), w = tom.
uniform float t = 0.0; // relógio do poder
uniform float de = 0.0;
uniform float entra = 0.3;
uniform float ate = 99.0;
uniform float sai = 0.5;
uniform vec3 cresce = vec3(1.0); // eixos que nascem do zero
uniform float salto = 1.2; // passa do ponto e volta
uniform vec3 fecha = vec3(0.0); // eixos que encolhem ao sair
uniform vec3 voa = vec3(0.0); // metros por segundo, no eixo da instância
uniform float trava = 0.0; // quanto o voo abranda
uniform float cai = 0.0; // nasce a esta altura e desce até ao sítio
uniform float gira = 0.0; // voltas em torno do próprio eixo, em rad/s
uniform float ondula = 0.0; // serpenteia, em metros na ponta
uniform float ondula_n = 3.0;
uniform float ondula_v = 5.0;
varying float vida;
varying float fim;
varying float semente;
varying float tom;
varying vec3 local;

// As varying só se escrevem em vertex(): NASCE prepara-as e chama a função.
#define NASCE \
	local = VERTEX; semente = INSTANCE_CUSTOM.y; tom = INSTANCE_CUSTOM.w; \
	vida = clamp((t - de - INSTANCE_CUSTOM.x) / max(entra, 0.001), 0.0, 1.0); \
	fim = clamp((t - ate - INSTANCE_CUSTOM.z) / max(sai, 0.001), 0.0, 1.0); \
	VERTEX *= poe_em_pe(VERTEX, NORMAL, t - de - INSTANCE_CUSTOM.x, vida, fim, semente, MODEL_MATRIX);

float poe_em_pe(inout vec3 p, inout vec3 n, float q, float vid, float fi, float sem, mat4 m) {
	float ky = p.y;
	float u = vid - 1.0;
	float s = max(1.0 + (salto + 1.0) * u * u * u + salto * u * u, 0.0);
	vec3 e = mix(vec3(1.0), vec3(s), cresce) * (1.0 - fecha * fi * fi);
	p *= e;
	if (gira != 0.0) {
		float g = gira * max(q, 0.0);
		mat2 r = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g)));
		p.xz = r * p.xz;
		n.xz = r * n.xz;
	}
	if (ondula != 0.0) {
		float k = ky;
		p.x += sin(k * ondula_n - t * ondula_v + sem * 6.283) * ondula * k;
		p.z += cos(k * ondula_n * 0.8 - t * ondula_v * 0.9 + sem * 11.0) * ondula * k;
	}
	vec3 medida = vec3(length(m[0].xyz), length(m[1].xyz), length(m[2].xyz));
	float anda = trava > 0.0 ? (1.0 - exp(-trava * max(q, 0.0))) / trava : max(q, 0.0);
	p += voa * anda / medida;
	p.y += cai * (1.0 - vid * vid) / medida.y;
	return q < 0.0 || fi >= 1.0 ? 0.0 : 1.0;
}

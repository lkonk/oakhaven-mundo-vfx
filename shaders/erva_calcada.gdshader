shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Erva em MultiMesh: três cartões cruzados por tufo.
//   INSTANCE_CUSTOM  x tipo (0 e 1 prado, 2 erva alta, 3 junco)   y até onde este tufo se vê (0 a 1)   z secura   w tom
// Cada tufo encolhe para dentro da terra antes de sumir: nada aparece de repente.
uniform sampler2D ervas : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 mundo_vento = vec4(0.9, 0.0, 0.4, 1.0);
uniform vec3 olho = vec3(0.0);
uniform vec3 pisa = vec3(0.0, -99.0, 0.0);
uniform float alcance = 75.0;
varying vec3 v_tinta;
varying float v_pe;

void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float d = distance(raiz, olho);
	float fim = alcance * mix(0.22, 1.0, INSTANCE_CUSTOM.y * INSTANCE_CUSTOM.y);
	float cresce = 1.0 - smoothstep(fim * 0.70, fim, d);
	float alto = length(MODEL_MATRIX[1].xyz);
	vec3 w = VERTEX;
	w.y -= (1.0 - UV.y) * alto * (1.0 - cresce);
	float onda = textureLod(ruido, raiz.xz * 0.023 - mundo_vento.xz * TIME * 0.055, 0.0).r;
	float treme = sin(TIME * 4.3 + raiz.x * 2.7 + raiz.z * 1.9) * 0.10;
	float k = (1.0 - UV.y) * (1.0 - UV.y) * mundo_vento.w * alto;
	w.xz += mundo_vento.xz * ((onda - 0.35) * 0.62 + treme) * k;
	// abre-se à passagem de quem joga
	vec2 foge = w.xz - pisa.xz;
	float longe = length(foge);
	float dobra = smoothstep(0.95, 0.15, longe) * step(abs(raiz.y - pisa.y), 1.2) * (1.0 - UV.y);
	w.xz += foge / max(longe, 0.05) * dobra * 0.42;
	w.y -= dobra * 0.35 * alto;
	vec4 g = textureLod(ruido, raiz.xz * 0.0057, 0.0);
	v_tinta = vec3(mix(0.70, 1.30, g.g) * mix(0.80, 1.18, INSTANCE_CUSTOM.w)) * mix(vec3(1.07, 1.0, 0.90), vec3(0.90, 0.98, 1.06), smoothstep(0.25, 0.75, g.a));
	// verde contido, quase de inverno; o seco é palha velha e não ouro
	v_tinta *= mix(vec3(0.66, 0.64, 0.62), vec3(0.72, 0.68, 0.70), INSTANCE_CUSTOM.z);
	v_pe = UV.y;
	float tipo = floor(INSTANCE_CUSTOM.x + 0.5);
	vec4 caixa = vec4(0.0, 0.5 * tipo, 0.5, 0.5);
	if (tipo > 1.5) {
		caixa = vec4(0.25 * tipo, 0.0, 0.25, 1.0);
	}
	UV = caixa.xy + (UV * vec2(0.985, 0.990) + vec2(0.0075, 0.007)) * caixa.zw;
	NORMAL = vec3(0.0, 1.0, 0.0);
	VERTEX = d < fim ? w : raiz;
}

void fragment() {
	vec4 t = texture(ervas, UV);
	vec2 dx = dFdx(UV) * vec2(1024.0, 512.0);
	vec2 dy = dFdy(UV) * vec2(1024.0, 512.0);
	float mip = max(0.5 * log2(max(dot(dx, dx), dot(dy, dy))), 0.0);
	// o pé desfaz-se na terra em vez de acabar a direito
	float pe = smoothstep(0.99, 0.90, v_pe + fract(sin(floor(UV.x * 190.0) * 12.9898) * 43758.5) * 0.12);
	ALPHA = t.a * (1.0 + mip * 0.30) * pe;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	vec3 c = mix(vec3(dot(t.rgb, vec3(0.33))), t.rgb, 0.70) * v_tinta * mix(1.0, 0.46, v_pe * v_pe);
	ALBEDO = c;
	ROUGHNESS = 0.8;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = c * 0.55 * (1.0 - v_pe);
}

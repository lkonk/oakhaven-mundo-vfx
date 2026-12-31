class_name EstandartesMundo
extends RefCounted
## Os estandartes ao vento: dois por cada fogueira, com a cor da terra e a roda de vigia bordada.
## A malha é uma só; o pano é wind_sway.gdshader e o vento é o do ar de cada terra.

const ALTO := 4.3 # onde o pano está preso
const LONGO := 2.3
const LARGO := 1.0
## Cor do pano por terra; o que não estiver aqui leva o vermelho velho da Calçada.
const CORES := {
	"m_neve": Color(0.16, 0.27, 0.42), "geada": Color(0.16, 0.30, 0.44), "m_azul": Color(0.08, 0.20, 0.44),
	"m_roxo": Color(0.25, 0.11, 0.36), "m_lua": Color(0.12, 0.24, 0.30), "m_brasa": Color(0.46, 0.13, 0.04),
	"m_reis": Color(0.42, 0.28, 0.07), "m_outono": Color(0.42, 0.17, 0.05), "breu": Color(0.09, 0.22, 0.13),
	"m_lumes": Color(0.05, 0.27, 0.24), "olhos": Color(0.30, 0.03, 0.06), "sorvedouro": Color(0.13, 0.12, 0.30),
	"lagoa": Color(0.07, 0.24, 0.28), "marca": Color(0.18, 0.28, 0.40), "costa": Color(0.10, 0.28, 0.34), "cinza": Color(0.20, 0.19, 0.22),
}
const PADRAO := Color(0.42, 0.055, 0.05)

static var _panos := {}
static var _sopro := 1.0


static func ergue(mundo: MundoCalcada) -> void:
	for l in LugaresCalcada.LISTA:
		if not l.has("fogueira"):
			continue
		var f: Vector2 = l.fogueira
		var meio := Vector2(l.em.x, l.em.y) - f
		var rumo := meio.angle() if meio.length() > 0.5 else 0.0
		for lado: float in [-1.0, 1.0]:
			var q := f + Vector2.from_angle(rumo + lado * 1.15) * 3.4
			var n := MeshInstance3D.new()
			n.mesh = PecasCalcada.da("estandarte")
			n.set_surface_override_material(n.mesh.get_surface_count() - 1, pano(cor_de(mundo.mapa.terra(q.x, q.y))))
			n.visibility_range_end = 150.0
			mundo.add_child(n)
			n.position = mundo.pousa(q.x, q.y, 0.6)
			n.rotation.y = -rumo + PI * 0.5
			mundo._soltos.append(n)


static func cor_de(terra: String) -> Color:
	return CORES.get(terra, PADRAO)


static func pano(cor: Color) -> ShaderMaterial:
	if not _panos.has(cor):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/wind_sway.gdshader")
		m.set_shader_parameter("noise_texture", TracoFigura.RUIDO)
		m.set_shader_parameter("albedo_color", cor)
		m.set_shader_parameter("anchor", 1)
		m.set_shader_parameter("anchor_height", ALTO)
		m.set_shader_parameter("sway_length", LONGO)
		m.set_shader_parameter("torn", 0.75)
		m.set_shader_parameter("emblem_color", Color(0.80, 0.60, 0.26, 0.9))
		m.set_shader_parameter("wind_strength", 0.55 * _sopro)
		_panos[cor] = m
	return _panos[cor]


## O vento da terra e do tempo que faz.
static func sopra(vento: float) -> void:
	var s := clampf(vento, 0.25, 2.2)
	if absf(s - _sopro) < 0.03:
		return
	_sopro = s
	for m: ShaderMaterial in _panos.values():
		m.set_shader_parameter("wind_strength", 0.55 * s)


## Junta a `m` um pano de 4 × 9 quadrados, liso: quem lhe dá a onda é o shader.
static func junta_pano(m: ArrayMesh) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		for i in 5:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(i / 4.0, j / 9.0))
			st.add_vertex(Vector3((i / 4.0 - 0.5) * LARGO, ALTO - LONGO * j / 9.0, 0.09))
	for j in 9:
		for i in 4:
			var k := j * 5 + i
			for x: int in [k, k + 1, k + 5, k + 1, k + 6, k + 5]:
				st.add_index(x)
	st.set_material(pano(PADRAO))
	st.commit(m)

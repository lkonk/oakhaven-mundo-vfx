class_name ArMundo
extends Node3D
## O que se vê solto no ar: bancos de névoa rentes ao chão e raios de luz entre as copas.
## São dois desenhos ao todo. Quantos há depende do perfil; quanto se veem manda BiomeAtmosphere.

const CASA := 20.0 ## lado da casa dos bancos de névoa, em metros
const PASSO := 9.0 ## quanto se anda até voltar a escolher as árvores com raios
const VISTA := 52.0

var cenario: CenarioAventura
var bancos: MultiMeshInstance3D
var fachos: MultiMeshInstance3D

var _em := Vector3(INF, 0, INF)
var _rumo := Vector3.UP
var _quantos := 0


func prepara(c: CenarioAventura, bruma: ShaderMaterial, facho: ShaderMaterial) -> void:
	cenario = c
	bancos = _no("Bancos", bruma, _tela(6), false)
	fachos = _no("Fachos", facho, _tela(1), true)
	bruma.render_priority = 2
	facho.render_priority = 3


## Lê o perfil: quantas casas de névoa de lado e quantos raios ao todo.
func ajusta() -> void:
	var p := QualityProfiles.agora()
	var n: int = p.bancos
	_quantos = p.fachos
	bancos.visible = n > 0
	var m := bancos.multimesh
	m.instance_count = n * n
	for i in n * n:
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i % n - n / 2) * CASA, 0, (i / n - n / 2) * CASA)))
	(bancos.material_override as ShaderMaterial).set_shader_parameter("casa", CASA)
	(bancos.material_override as ShaderMaterial).set_shader_parameter("alcance", maxf(n, 1) * CASA * 0.5)
	fachos.multimesh.instance_count = _quantos
	fachos.multimesh.visible_instance_count = 0
	_em.x = INF


func segue(p: Vector3, olho: Vector3, astro: Vector3) -> void:
	bancos.position = Vector3(roundf(olho.x / CASA) * CASA, 0, roundf(olho.z / CASA) * CASA)
	if _quantos == 0 or (Vector2(p.x - _em.x, p.z - _em.z).length() < PASSO and astro.dot(_rumo) > 0.9995):
		return
	_em = p
	_rumo = astro
	_escolhe(p, astro)


## Um raio por copa, a passar-lhe pela beira. Com o astro muito baixo o raio encurta-se.
func _escolhe(p: Vector3, astro: Vector3) -> void:
	var l := cenario.flora.copas(p, VISTA)
	l.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x - p.x, a.z - p.z).length_squared() < Vector2(b.x - p.x, b.z - p.z).length_squared())
	var m := fachos.multimesh
	var n := mini(_quantos, l.size())
	var deitado := Vector2(astro.x, astro.z)
	var lado := deitado.orthogonal().normalized()
	for i in n:
		var c := l[i]
		var h := fposmod(c.x * 0.731 + c.z * 0.417, 1.0)
		var alto := minf(c.w * 0.9 / maxf(astro.y, 0.12), 24.0)
		var q := Vector2(c.x, c.z) + lado * c.w * (h - 0.5) * 0.8 - deitado * alto * 0.72
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(q.x, cenario.mapa.chao(q.x, q.y) - 0.3, q.y)))
		m.set_instance_custom_data(i, Color(lerpf(1.6, 4.2, h), alto, h, 0))
	m.visible_instance_count = n


func _no(nome: String, mat: ShaderMaterial, malha: Mesh, conta: bool) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = conta
	m.mesh = malha
	var n := MultiMeshInstance3D.new()
	n.name = nome
	n.multimesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 700, 8000)) # quem mostra ou esconde é o shader
	add_child(n)
	return n


## Uma tela de 1 x 1 com o pé no chão, partida em `n` ao longo da largura.
static func _tela(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for i in n + 1:
		var x := float(i) / n
		v.append_array([Vector3(x - 0.5, 0, 0), Vector3(x - 0.5, 1, 0)])
		u.append_array([Vector2(x, 1), Vector2(x, 0)])
		if i < n:
			t.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

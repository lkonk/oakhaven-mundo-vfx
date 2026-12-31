class_name BeiraMundo
extends Node3D
## A beira da estrada: o que enche os vazios entre lugares e os marcos que se veem ao longe.
## Perto, as peças de um bloco de 256 m juntam-se numa só malha, que entra e sai com o `ChunkStreamer`.
## As de longe (torres, aquedutos, naves) ficam sempre de pé, cada uma com a sua malha.

const PERTO := 260.0 ## daqui para lá as peças pequenas não se distinguem
const LONGE := 1700.0

var dados: BeiraDados
var _mapa: MapaMundo
var _material: Material
var _por_bloco := {} ## Vector2i -> índices
var _nos := {}


func prepara(m: MapaMundo, mat: Material, blocos: ChunkStreamer) -> void:
	name = "Beira"
	_mapa = m
	_material = mat
	dados = load(BeiraDados.FICHEIRO) if ResourceLoader.exists(BeiraDados.FICHEIRO) and not ChunkStreamer.sem_alicerces else BeiraDados.new()
	var w := WorldManifest.atual()
	for i in dados.quantas():
		var q := dados.em(i)
		if dados.tipo(i) in BeiraPecas.LONGE:
			_no(PackedInt32Array([i]), "Marco_%d" % i, LONGE)
		else:
			(_por_bloco.get_or_add(w.chunk_de(Vector3(q.x, 0, q.y)), []) as Array).append(i)
	blocos.chunk_entrou.connect(_entra)
	blocos.chunk_saiu.connect(_sai)
	if not m.d.mundo.has("beira_posta"):
		m.d.mundo.beira_posta = true
		m.d.mundo.pisados = _pisados()
		ZonaInicial.junta_caixas(m.d, dados.solidas())


## Chão batido à volta do que teve gente: x, z, raio.
func _pisados() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in dados.quantas():
		var raio: float = {"acampa": 4.6, "campas": 4.0, "carroca": 3.0, "poldras": 0.0}.get(dados.tipo(i), 1.8)
		if raio > 0.0 and dados.tipo(i) not in BeiraPecas.LONGE:
			r.append(Vector3(dados.em(i).x, dados.em(i).y, raio))
	return r


func luzes() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var l := dados.luzes
	for o in range(0, l.size(), 8):
		r.append({"p": Vector3(l[o], l[o + 1], l[o + 2]), "c": Color(l[o + 3], l[o + 4], l[o + 5]), "f": l[o + 6], "r": l[o + 7]})
	return r


## O marco de légua ao alcance da mão, ou INF.
func legua_perto(p: Vector3, ate: float) -> Vector3:
	for i: int in _por_bloco.get(WorldManifest.atual().chunk_de(p), []):
		if dados.tipo(i) == "legua" and dados.em(i).distance_to(Vector2(p.x, p.z)) < ate:
			var q := dados.em(i)
			return Vector3(q.x, _mapa.chao(q.x, q.y), q.y)
	return Vector3.INF


## Uma malha por peça, para o fiscal: [malha, tipo].
func malhas() -> Array[Array]:
	var r: Array[Array] = []
	for i in dados.quantas():
		r.append([_malha(PackedInt32Array([i])), dados.tipo(i)])
	return r


func _malha(l: PackedInt32Array) -> ArrayMesh:
	var b := BeiraPecas.new(KitRuina.new(), _mapa.chao)
	for i in l:
		dados.ergue(i, b)
	return b.kit.malha()


func _no(l: PackedInt32Array, nome: String, ate: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = nome
	n.mesh = _malha(l)
	n.material_override = _material
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.visibility_range_end = ate
	add_child(n)
	return n


func _entra(k: Vector2i) -> void:
	if _por_bloco.has(k) and not _nos.has(k):
		# o alcance conta-se do meio do bloco: soma-se a meia diagonal
		_nos[k] = _no(PackedInt32Array(_por_bloco[k]), "Beira_" + WorldManifest.nome_de(k), PERTO + 181.0)


func _sai(k: Vector2i) -> void:
	if _nos.has(k):
		(_nos[k] as Node).queue_free()
		_nos.erase(k)

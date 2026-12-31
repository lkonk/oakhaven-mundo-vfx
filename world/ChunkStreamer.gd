class_name ChunkStreamer
extends Node3D
## Os blocos de 256 m do manifesto à volta de quem joga: levanta e recolhe os alicerces de cada um,
## leva o chão sólido atrás do herói e avisa quem quiser saber que bloco entrou ou saiu.

signal chunk_entrou(k: Vector2i)
signal chunk_saiu(k: Vector2i)

const VE_ATE := 420.0 ## a partir daqui a névoa e a encosta escondem os alicerces

static var sem_alicerces := false ## só para a ferramenta que os calcula: mede o mundo sem eles

var ativos := {} ## Vector2i -> MeshInstance3D (ou null, se o bloco não tem alicerces)
var _mapa: MapaMundo
var _relevo: RelevoMundo
var _material: Material
var _dados: AlicercesMundo
var _bases := {} ## Vector2i -> índices em `_dados`
var _fila: Array[Vector2i] = []
var _visto := Vector3(1e9, 0, 0)


func prepara(m: MapaMundo, relevo: RelevoMundo, mat: Material) -> void:
	name = "Blocos"
	_mapa = m
	_relevo = relevo
	_material = mat
	_dados = load(AlicercesMundo.FICHEIRO) if ResourceLoader.exists(AlicercesMundo.FICHEIRO) and not sem_alicerces else AlicercesMundo.new()
	var w := WorldManifest.atual()
	for i in _dados.quantas_bases():
		var k := w.chunk_de(Vector3(_dados.bases[i * 7], 0, _dados.bases[i * 7 + 1]))
		(_bases.get_or_add(k, []) as Array).append(i)
	if not m.d.mundo.has("alicerces_postos"):
		m.d.mundo.alicerces_postos = true
		ZonaInicial.junta_caixas(m.d, _dados.solidas(m.chao))


## Uma vez por quadro. Com `tudo`, acaba já o que houver a fazer (ecrã coberto).
func segue(p: Vector3, tudo := false) -> void:
	_relevo.pisa(p, 0 if tudo else 1)
	if p.distance_squared_to(_visto) > 256.0:
		_visto = p
		_decide(p)
	while not _fila.is_empty():
		_entra(_fila.pop_front())
		if not tudo:
			break


func _decide(p: Vector3) -> void:
	var w := WorldManifest.atual()
	var c := w.chunk_de(p)
	var r := ceili(VE_ATE / w.chunk_size_m)
	_fila.clear()
	for z in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := c + Vector2i(x, z)
			if not ativos.has(k) and _longe(w.area_de(k), p) < VE_ATE:
				_fila.append(k)
	_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
	for k: Vector2i in ativos.keys():
		if _longe(w.area_de(k), p) > VE_ATE + 60.0:
			if ativos[k]:
				(ativos[k] as Node).queue_free()
			ativos.erase(k)
			chunk_saiu.emit(k)


static func _longe(a: Rect2, p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	return q.distance_to(q.clamp(a.position, a.end))


func _entra(k: Vector2i) -> void:
	ativos[k] = null
	if _bases.has(k):
		var kit := KitRuina.new(hash(k))
		for i: int in _bases[k]:
			StructurePlinthBuilder.ergue(kit, _dados.base(i, _mapa.chao))
		var n := MeshInstance3D.new()
		n.name = "Alicerces_" + WorldManifest.nome_de(k)
		n.mesh = kit.malha()
		n.material_override = _material
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.visibility_range_end = VE_ATE + 200.0
		add_child(n)
		ativos[k] = n
	chunk_entrou.emit(k)


func todas_as_bases() -> Array[StructurePlinthBuilder.Base]:
	var r: Array[StructurePlinthBuilder.Base] = []
	for i in _dados.quantas_bases():
		r.append(_dados.base(i, _mapa.chao))
	return r


## O bloco já tem chão sólido debaixo deste ponto?
func firme(p: Vector3) -> bool:
	return _relevo.firme(p)

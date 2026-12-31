class_name AlicercesMundo
extends Resource
## O que o fiscal mandou acrescentar ao mundo. Feito por `ferramentas/mundo/alicerces.gd`; não se edita à mão.

const FICHEIRO := "res://world/dados/alicerces.res"

@export var bases := PackedFloat32Array() ## 7 por embasamento: x, z, meia largura, meio fundo, giro, altura da base, feitio (StructurePlinthBuilder)
@export var caixas := PackedFloat32Array() ## 6 por caixa sólida: x, y, z, largura, altura, fundo


func quantas_bases() -> int:
	return bases.size() / 7


func base(i: int, chao: Callable) -> StructurePlinthBuilder.Base:
	var o := i * 7
	var b := StructurePlinthBuilder.mede(Vector2(bases[o], bases[o + 1]), Vector2(bases[o + 2], bases[o + 3]), bases[o + 4], bases[o + 5], chao)
	b.feitio = int(bases[o + 6])
	return b


func junta_base(centro: Vector2, meia: Vector2, giro: float, topo: float, feitio := 0) -> void:
	bases.append_array([centro.x, centro.y, meia.x, meia.y, giro, topo, feitio])


func junta_caixa(c: AABB) -> void:
	caixas.append_array([c.position.x, c.position.y, c.position.z, c.size.x, c.size.y, c.size.z])


## Todas as caixas sólidas: as pedidas à parte e o avental de cada embasamento.
func solidas(chao: Callable) -> Array[AABB]:
	var r: Array[AABB] = []
	for o in range(0, caixas.size(), 6):
		r.append(AABB(Vector3(caixas[o], caixas[o + 1], caixas[o + 2]), Vector3(caixas[o + 3], caixas[o + 4], caixas[o + 5])))
	for i in quantas_bases():
		r.append_array(StructurePlinthBuilder.avental(base(i, chao)))
	return r

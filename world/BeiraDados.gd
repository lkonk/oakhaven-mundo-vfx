class_name BeiraDados
extends Resource
## Onde fica cada peça da beira da estrada. Feito por `ferramentas/mundo/beira.gd`; não se edita à mão.

const FICHEIRO := "res://world/dados/beira.res"
const POR := 6

@export var lista := PackedFloat32Array() ## 6 por peça: tipo (BeiraPecas.TIPOS), x, z, giro, semente, nível da água (só poldras)
@export var caixas := PackedFloat32Array() ## 6 por caixa sólida: x, y, z, largura, altura, fundo
@export var luzes := PackedFloat32Array() ## 8 por luz: x, y, z, r, g, b, força, raio


func quantas() -> int:
	return lista.size() / POR


func tipo(i: int) -> String:
	return BeiraPecas.TIPOS[int(lista[i * POR])]


func em(i: int) -> Vector2:
	return Vector2(lista[i * POR + 1], lista[i * POR + 2])


func ergue(i: int, b: BeiraPecas) -> void:
	var o := i * POR
	b.agua = lista[o + 5]
	b.ergue(BeiraPecas.TIPOS[int(lista[o])], lista[o + 1], lista[o + 2], lista[o + 3], int(lista[o + 4]))


func solidas() -> Array[AABB]:
	var r: Array[AABB] = []
	for o in range(0, caixas.size(), 6):
		r.append(AABB(Vector3(caixas[o], caixas[o + 1], caixas[o + 2]), Vector3(caixas[o + 3], caixas[o + 4], caixas[o + 5])))
	return r

class_name SignatureSkillComponent
extends Node
## Quem não conjura: as habilidades de assinatura do seu ofício, nas mesmas quatro casas, e os consumíveis limitados.
## As habilidades gastam fulgor (que as pancadas e os aparos enchem), partem qualquer guarda mágica e crescem com a Força.

signal usou(indice: int)

@export var conjura_estado: EstadoConjura

var h: HeroiCalcada
var classe: CharacterClassData


func liga(heroi: HeroiCalcada, c: CharacterClassData) -> void:
	h = heroi
	classe = c


## Verdadeiro para quem tem habilidades de assinatura e nenhuma magia.
func ativo() -> bool:
	return classe != null and not classe.can_use_magic


## A habilidade desta casa (0 a 3), ou -1 se ainda não se aprendeu.
func na_casa(casa: int) -> int:
	var l: Array = h.jogo.partida.mao
	return int(l[casa]) if ativo() and casa < l.size() else -1


func usa(casa: int) -> bool:
	h.fsm.gasta()
	var i := na_casa(casa)
	if i < 0:
		if ativo() and casa < classe.unique_signature_skills.size():
			h.jogo.hud.aviso("Aprende-se no nível %d" % classe.unique_signature_skills[casa].nivel)
		return false
	if not h.is_on_floor() or not h.jogo.magia.pode(i):
		return false
	h.jogo.partida.poder = i
	conjura_estado.comeca_tecnica(i, classe.habilidade(PowersRegistry.de(i).id))
	usou.emit(i)
	return true


# ---------- Consumíveis ----------

## Os ids que esta classe leva, por ordem.
func itens() -> Array:
	return classe.itens.keys() if ativo() else []


## O que está à mão, como índice de PowersRegistry; -1 se não leva nenhum.
func item() -> int:
	var l := itens()
	return PowersRegistry.indice(l[posmod(h.jogo.partida.item, l.size())]) if not l.is_empty() else -1


func quantos(i := -1) -> int:
	i = item() if i < 0 else i
	return int(h.jogo.partida.itens.get(PowersRegistry.de(i).id, 0)) if i >= 0 else 0


func troca_item(d: int) -> void:
	var l := itens()
	if l.is_empty():
		return
	h.jogo.partida.item = posmod(h.jogo.partida.item + d, l.size())
	h.jogo.hud.aviso("%s, %d" % [PowersRegistry.de(item()).nome, quantos()])


## Na fogueira e de manhã, tudo volta ao que cabe na bolsa.
func repoe() -> void:
	for id: String in itens():
		h.jogo.partida.itens[id] = int(classe.itens[id])


func atira_item() -> bool:
	h.fsm.gasta()
	var i := item()
	if i < 0 or not h.jogo.magia.livre(i):
		return false
	if quantos(i) <= 0 and not GameState.is_training_area:
		h.jogo.hud.aviso("Acabou: %s. Repõe-se na fogueira" % PowersRegistry.de(i).nome)
		return false
	conjura_estado.comeca_item(i)
	usou.emit(i)
	return true


func gasta_item(i: int) -> void:
	if not GameState.is_training_area:
		h.jogo.partida.itens[PowersRegistry.de(i).id] = maxi(quantos(i) - 1, 0)

class_name CharacterProgression
extends Node
## Como um herói cresce: pontos em atributos, lumes na árvore, habilidades de assinatura com o nível.
## Vive no Player (nó Progressao de heroi_calcada.tscn). O que se aprendeu está na Partida, que é quem se grava;
## o que serve a quem e o que abre o quê pergunta-se a SkillTree.

signal aprendeu(id: String)
signal subiu(atributo: String)
signal refez

## Apagar a árvore e voltar a acendê-la, em moedas. No ensaio não custa nada.
const CUSTO_REFAZER := 60

var h: HeroiCalcada
var p: Partida:
	get:
		return h.jogo.partida


func liga(heroi: HeroiCalcada) -> void:
	h = heroi


func aprende(id: String) -> bool:
	if SkillTree.falta(p, id) != "" or SkillTree.tem(p, id):
		return false
	p.lumes -= SkillTree.no(p.heroi, id).custo
	p.talentos.append(id)
	_muda()
	aprendeu.emit(id)
	return true


func sobe(atributo_id: String) -> bool:
	if p.pontos < 1 or not p.atributos.has(atributo_id):
		return false
	p.pontos -= 1
	p.atributos[atributo_id] = int(p.atributos[atributo_id]) + 1
	_muda()
	subiu.emit(atributo_id)
	return true


func custo_refazer() -> int:
	return 0 if GameState.is_training_area else CUSTO_REFAZER


## Apaga todas as melhorias e devolve os lumes. As habilidades de assinatura ficam.
func refaz() -> bool:
	if p.talentos.is_empty() or p.moedas < custo_refazer():
		return false
	p.moedas -= custo_refazer()
	for id: String in p.talentos:
		p.lumes += SkillTree.no(p.heroi, id).custo
	p.talentos.clear()
	_muda()
	refez.emit()
	return true


func _muda() -> void:
	p.acerta_soma()
	h.mede()
	h.fsm.laco_firme = p.sabe("v2")
	h.traco.acerta()

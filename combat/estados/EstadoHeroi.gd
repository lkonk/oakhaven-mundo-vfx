class_name EstadoHeroi
extends Node
## Base dos estados de luta. Um nó por estado, filho da StateMachine.
## Entra-se com o `comeca` próprio de cada um; `quadro` devolve a velocidade que o corpo quer;
## `sai` é chamado pela StateMachine seja qual for o motivo (corte, golpe levado, morte).

@export var estado: CombatFSM.E = CombatFSM.E.IDLE
@export var dados: MeleeCombatData

var h: HeroiCalcada
## Quão depressa o corpo chega à velocidade pedida.
var acel := 11.0


func quadro(_delta: float, _rumo: Vector3, _forca: float, _no_chao: bool) -> Vector3:
	return Vector3.ZERO


func sai() -> void:
	pass


## Volta ao corpo e gasta logo a ordem guardada, se houver.
func acaba(sai_em := 0.2) -> void:
	h.estado = CombatFSM.E.IDLE
	h.figura.solta_acao(sai_em)
	h.ouve(h.is_on_floor())

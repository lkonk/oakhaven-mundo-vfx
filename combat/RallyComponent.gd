class_name RallyComponent
extends Node
## Rally: a vida acabada de perder fica à vista por instantes, e bater traz parte dela de volta.
## Um golpe novo apaga o que sobrava do anterior: só vale para quem responde logo.

signal mudou(guardado: float)
signal recuperou(q: float)

@export var dados: MeleeCombatData

## Vida que ainda se pode ganhar.
var guardado := 0.0
var _segura := 0.0
var _cai := 0.0 # por segundo, depois de esperar


func perdeu(dano: float, na_guarda := false) -> void:
	guardado = dano * (dados.rally_guarda if na_guarda else dados.rally_parte) + (guardado if na_guarda else 0.0)
	_segura = dados.rally_segura
	_cai = guardado / dados.rally_esvazia
	mudou.emit(guardado)


## Um golpe da arma acertou. Devolve a vida que se ganha.
func acertou(dano: float) -> float:
	if guardado <= 0.0:
		return 0.0
	var q := minf(guardado, dano * dados.rally_por_dano)
	guardado -= q
	_segura = maxf(_segura, 0.35) # quem está a bater não perde o resto a meio da série
	mudou.emit(guardado)
	recuperou.emit(q)
	return q


func tudo() -> float:
	var q := guardado
	limpa()
	if q > 0.0:
		recuperou.emit(q)
	return q


func limpa() -> void:
	if guardado > 0.0:
		guardado = 0.0
		mudou.emit(0.0)


func quadro(delta: float) -> void:
	if guardado <= 0.0:
		return
	_segura -= delta
	if _segura <= 0.0:
		guardado = maxf(guardado - _cai * delta, 0.0)
		mudou.emit(guardado)

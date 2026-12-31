class_name ParryComponent
extends Node
## A janela ativa do aparo. Só mede o tempo e diz o que foi; o que daí vem é do estado Aparo.
##   erguer |== PERFEITO ==|==== NORMAL ====|---- BLOQUEIO ---- ...

signal julgou(o_que: Aparo)

enum Aparo { BLOQUEIO, NORMAL, PERFEITO }

@export var dados: MeleeCombatData

var ultimo := Aparo.BLOQUEIO
var _t := 9.0 # desde que se ergueu
var _baixou := 9.0 # desde a última vez que se baixou
var _k := 1.0


func quadro(delta: float) -> void:
	_t += delta
	_baixou += delta


func ergue() -> void:
	_k = 0.5 if _baixou < dados.martela else 1.0
	_t = 0.0


func baixa() -> void:
	_baixou = 0.0


## `oficio` é a janela que os talentos e a linhagem dão, em segundos.
func janela_perfeita(oficio: float) -> float:
	return (dados.perfeito + maxf(oficio - 0.26, 0.0) * 0.5) * _k


func janela_normal(oficio: float) -> float:
	return (oficio + dados.normal_mais) * _k


## Chamar no instante em que o golpe do inimigo chega.
func julga(oficio: float) -> Aparo:
	ultimo = Aparo.PERFEITO if _t < janela_perfeita(oficio) else Aparo.NORMAL if _t < janela_normal(oficio) else Aparo.BLOQUEIO
	if ultimo != Aparo.BLOQUEIO:
		_baixou = 9.0 # quem acertou o tempo pode erguer logo outra vez
	julgou.emit(ultimo)
	return ultimo

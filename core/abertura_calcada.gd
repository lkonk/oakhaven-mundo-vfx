class_name AberturaCalcada
extends Node
## A câmera de abertura de uma jornada nova: poucos planos, sem texto por cima, do mar até às costas do herói.
## Os planos vêm do manifesto (`opening_shots`). Qualquer toque ou botão passa à frente.

signal acabou

var jogo: JogoCalcada
var _planos: Array = []
var _i := -1
var _t := 0.0
var _pressa := false


func _init(j: JogoCalcada) -> void:
	jogo = j


func _ready() -> void:
	set_process(false)
	set_process_input(false)


## Põe a lente no primeiro plano, ainda com o ecrã coberto.
func prepara(planos: Array) -> void:
	_planos = planos
	_i = 0
	_t = 0.0
	_pressa = false
	jogo.hud.liga(false)
	jogo.camara.set_process(false)
	jogo.heroi.figura.faz("ajoelhado", {"entra": 0.0, "fixa": true})
	_mostra()


func corre() -> void:
	set_process(true)
	set_process_input(true)
	await acabou
	set_process(false)
	set_process_input(false)
	jogo.camara.lente.fov = 62.0
	jogo.camara.set_process(true)
	jogo.hud.liga(true)


func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
		_pressa = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	if _pressa and _i < _planos.size() - 1:
		_pressa = false
		_i = _planos.size() - 1
		_t = 0.0
	if _t >= float(_planos[_i][4]) or (_pressa and _t > 0.4):
		_i += 1
		_t = 0.0
		if _i >= _planos.size():
			acabou.emit()
			return
	if _i == _planos.size() - 1 and _t == 0.0 or _planos.size() == 1 and _t <= delta:
		jogo.heroi.figura.solta_acao()
		jogo.heroi.figura.faz("levantar", {"entra": 0.3})
	_mostra()


func _mostra() -> void:
	var p: Array = _planos[_i]
	var k := smoothstep(0.0, 1.0, _t / float(p[4]))
	k = lerpf(_t / float(p[4]), k, 0.6)
	var lente := jogo.camara.lente
	var de := (p[0] as Vector3).lerp(p[1], k)
	de.y = maxf(de.y, jogo.mundo.altura(de.x, de.z) + 0.4)
	lente.fov = float(p[5]) * (1.18 if jogo.painel.de_pe() else 1.0)
	lente.look_at_from_position(de, (p[2] as Vector3).lerp(p[3], k))

class_name EstadoDesmonta
extends EstadoHeroi
## Sair da sela parado: passa a perna por cima da garupa e escorrega para o lado livre.
## Em andamento não se passa por aqui: salta-se, e quem trata do voo é o estado AIR (ver HeroiCalcada.desmonta).

@export var dura := 0.62
## Parte do gesto a partir da qual já se obedece a outra ordem.
@export var corta := 0.78

var lado := -1.0

var _fim := Vector3.ZERO
var _montada: Montaria


func comeca(m: Montaria, para: float, onde: Vector3) -> void:
	_montada = m
	lado = para
	_fim = onde
	h.estado = estado
	h.sela.comeca_descer(h.figura)
	h.descansa(dura)


## Um quadro do gesto; devolve true quando os dois pés estão no chão.
func leva(delta: float) -> bool:
	var k := clampf(h.fsm.t / dura, 0.0, 1.0)
	h.global_position = _montada.global_position.lerp(_fim, smoothstep(0.42, 1.0, k))
	h.rotation.y = _montada.rumo
	h.velocity = Vector3.ZERO
	h.figura.anda(0.0)
	h.figura.pes.peso = smoothstep(0.75, 1.0, k)
	h.sela.antes(h.figura)
	h.figura.anima(delta)
	h.sela.desce(h.figura, _montada, lado, k, h.global_transform)
	return k >= 1.0 or k > corta and (h.mover.length() > 0.3 or h.fsm.ordem != "" or h.defende)

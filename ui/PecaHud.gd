class_name PecaHud
extends TracoCalcada
## Uma peça do HUD. O HudRoot chama `avanca` a cada quadro; a peça só se volta a desenhar quando
## `assina` recebe um valor diferente do anterior. Parado, o HUD não custa nada.

var hud: HudRoot
var _assinatura := 0


## Estado e contas da peça. Não desenha.
func avanca(_delta: float) -> void:
	pass


## Ao ligar o HUD e ao viajar: larga os dedos, esquece o que estava a meio.
func recomeca() -> void:
	queue_redraw()


func assina(valores: Array) -> void:
	var h := hash(valores)
	if h != _assinatura:
		_assinatura = h
		queue_redraw()

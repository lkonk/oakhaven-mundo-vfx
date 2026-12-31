class_name EstadoQuickstep
extends EstadoHeroi
## Quickstep: com a mira presa. Um passo seco na direção da vara (para trás, sem ela), o peito sempre no alvo.
## Curto, barato e com menos i-frames do que o rolamento: serve para ficar perto e responder.

@export var rola: EstadoRola


func comeca() -> void:
	h.fsm.gasta()
	h.folego = maxf(h.folego - rola.custo() * dados.passo_custo, 0.0)
	h.oficio.esquivou()
	h.estado = estado
	h.sentido = h.para_onde().normalized() if h.mover.length() > 0.2 else -h.frente()
	h.descansa(dados.passo_iframes)
	var l := h.sentido * h.global_basis
	h.figura.passo_rapido(Vector2(l.x, -l.z), PassosGerados.DURA / dados.passo_dura)
	h.jogo.efeitos.poeira(h.global_position - h.sentido * 0.25, 0.9)
	AudioBusManager.toca("passo_seco", h.global_position, -3.0)
	acel = 40.0


func quadro(delta: float, _rumo: Vector3, _forca: float, no_chao: bool) -> Vector3:
	var k := h.fsm.t / dados.passo_dura
	h.vira_alvo(delta, 18.0)
	if k >= 1.0 or k > dados.passo_corta and (h.fsm.corta() or h.defende):
		if no_chao:
			h.jogo.efeitos.poeira(h.global_position, 0.5)
		acaba(0.12)
	return h.sentido * lerpf(dados.passo_velocidade.x, dados.passo_velocidade.y, smoothstep(0.12, 0.85, k))


func sai() -> void:
	h.figura.larga_mira() if not h.preso else h.figura.anda_na_mira(Vector2.ZERO)

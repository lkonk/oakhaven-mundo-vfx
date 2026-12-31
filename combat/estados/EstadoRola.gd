class_name EstadoRola
extends EstadoHeroi
## Rolamento: sem mira presa. Longo, vira o corpo para onde vai, com i-frames no começo.


func custo() -> float:
	var p := h.jogo.partida
	return float(h.ficha.get("rola", dados.rola_custo)) * (0.5 if p.tem("penas") else 1.0) * (0.7 if p.sabe("fuso") else 1.0) * (0.8 if p.sabe("folego2") else 1.0)


func comeca() -> void:
	h.fsm.gasta()
	h.folego = maxf(h.folego - custo(), 0.0)
	h.oficio.esquivou()
	h.estado = estado
	h.sentido = h.para_onde().normalized() if h.mover.length() > 0.2 else h.frente()
	h.descansa(dados.rola_iframes)
	h.figura.faz("rola", {"ritmo": 1.95 * 0.74 / dados.rola_dura, "entra": 0.05, "sai": 0.22})
	h.jogo.efeitos.poeira(h.global_position, 0.8)
	AudioBusManager.toca("rola", h.global_position, -4.0)
	acel = 24.0


func quadro(delta: float, _rumo: Vector3, _forca: float, _no_chao: bool) -> Vector3:
	var k := h.fsm.t / dados.rola_dura
	h.vira(delta, h.sentido, 14.0)
	if k >= 1.0 or k > dados.rola_corta and (h.fsm.corta() or h.defende):
		acaba()
	return h.sentido * lerpf(dados.rola_velocidade.x, dados.rola_velocidade.y, smoothstep(0.25, 1.0, k))

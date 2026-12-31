class_name EstadoAparo
extends EstadoHeroi
## Guarda erguida. O golpe que chega na janela ativa é aparado:
##   PERFEITO  faísca, som metálico, pausa curta e a guarda do inimigo parte-se: pode ser executado
##   NORMAL    desvia sem ferir, gasta aprumo e fôlego, o inimigo só vacila
##   BLOQUEIO  fora da janela: passa um quinto do dano e o aprumo paga caro

@export var tempo: ParryComponent


func comeca() -> void:
	h.estado = estado
	tempo.ergue()
	h.figura.faz("aparar_segura", {"torso": true, "entra": 0.06})
	acel = 11.0


func quadro(delta: float, rumo: Vector3, _forca: float, _no_chao: bool) -> Vector3:
	if h.preso:
		h.vira_alvo(delta, 10.0)
	if not h.defende and h.fsm.t > 0.25:
		h.estado = CombatFSM.E.IDLE
		h.figura.solta_acao(0.2)
	elif h.fsm.corta():
		acaba(0.1)
	return rumo * h.ANDA * 0.85


func sai() -> void:
	tempo.baixa()


## O golpe chegou com a guarda erguida e de frente. Devolve o dano que ainda passa; -1 se nada passou.
## `fora` aponta de quem bate para o herói.
func recebe(dano: float, fora: Vector3, forte: bool, quem_bate: InimigoCalcada) -> float:
	var peito := h.global_position + h.frente() * 0.6 + Vector3(0, 1.25, 0)
	var j := h.jogo
	var o_que := tempo.julga(h.oficio.janela())
	var passa := 0.2 * h.traco.passa_guarda()
	h.traco.guardou(o_que)
	match o_que:
		ParryComponent.Aparo.PERFEITO:
			j.efeitos.aparo_perfeito(peito, h.rotation.y)
			AudioBusManager.toca("aparo_perfeito", peito, 3.0)
			j.impacto.para(dados.pausa_perfeito)
			j.camara.golpe(-fora, 0.4)
			j.hud.aviso("Aparo perfeito")
			h.figura.faz("aparar", {"torso": true, "ritmo": 1.6, "entra": 0.03})
			if quem_bate:
				quem_bate.parte_guarda(dados.exposto_chefe if quem_bate.ficha.chefe else dados.exposto)
				if not h.preso: # quem apara fica logo virado para quem abriu
					h.fsm.alvo = quem_bate
			_conta(quem_bate)
			h.acende_fulgor(0.4)
			h.aprumo = minf(h.aprumo + 18.0, h.aprumo_max)
			h.recebe_vida(h.rally.tudo())
			h.descansa(0.35)
			return -1.0
		ParryComponent.Aparo.NORMAL:
			j.efeitos.aparo(peito)
			AudioBusManager.toca("aparo", peito, 0.0)
			j.impacto.para(dados.pausa_normal)
			j.camara.treme(0.2)
			h.figura.faz("aparar", {"torso": true, "ritmo": 2.0, "entra": 0.03})
			h.empurra(fora * 3.0)
			h.folego = maxf(h.folego - dados.normal_folego, 0.0)
			h.aprumo -= dados.normal_aprumo + dano * dados.normal_por_dano * h.oficio.custo_guarda()
			_conta(quem_bate)
			if quem_bate:
				quem_bate.desviado(dados.normal_abala)
			if h.aprumo > 0.0:
				h.acende_fulgor(0.15)
				h.descansa(0.2)
				return -1.0
			dano *= passa
		_:
			j.efeitos.aparo(peito)
			AudioBusManager.toca("metal", peito)
			h.aprumo -= dano * (1.5 if forte else 1.1) * h.oficio.custo_guarda()
			dano *= passa
			h.empurra(fora * 4.0)
	return dano


func _conta(quem_bate: InimigoCalcada) -> void:
	h.oficio.aparou(quem_bate)
	if h.jogo.partida.tem("dente"):
		h.recebe_vida(12.0)

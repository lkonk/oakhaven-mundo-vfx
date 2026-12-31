class_name EstadoConjura
extends EstadoHeroi
## A pose de quem conjura, usa uma habilidade de assinatura ou atira um consumível.
## Quem decide se pode é o SpellCasterComponent ou o SignatureSkillComponent; aqui só há tempos, corpo e cortes.

enum Modo { FEITICO, BASICO, TECNICA, ITEM }

const ABRE := 0.30 ## feitiço: segundos até sair
const FIM := 0.82
const BASICO := [0.11, 0.30, 0.52] ## sai, já se corta, acaba
const BASICO_FIM := [0.24, 0.46, 0.78]
const ITEM := [0.34, 0.5, 0.78]

var modo := Modo.FEITICO
var indice := 0

var _saiu := false
var _sai_em := ABRE
var _corta_em := ABRE
var _fim := FIM
var _firme := false # a habilidade prende o corpo todo
var _voltas := 0.0


func _entra(m: Modo, i: int, sai_em: float, corta_em: float, fim: float) -> void:
	h.fsm.gasta()
	modo = m
	indice = i
	_saiu = false
	_sai_em = sai_em
	_corta_em = corta_em
	_fim = fim
	_firme = m == Modo.TECNICA
	_voltas = 0.0
	h.estado = CombatFSM.E.IDLE if h.estado == estado else h.estado # repetir o básico também conta como entrar
	h.estado = estado
	h.fsm.t = 0.0


func comeca_feitico(i: int) -> void:
	_entra(Modo.FEITICO, i, ABRE, ABRE, FIM)
	h.figura.faz("magia_abre", {"ritmo": 1.4, "torso": h.mover.length() > 0.1, "entra": 0.08})
	AudioBusManager.toca("magia", h.global_position)


func comeca_basico(ultimo: bool) -> void:
	var q: Array = BASICO_FIM if ultimo else BASICO
	_entra(Modo.BASICO, -1, q[0], q[1], q[2])
	h.figura.faz("arremesso" if ultimo else "magia_solta", {"torso": true, "ritmo": 1.7 if ultimo else 2.0, "entra": 0.05, "sai": 0.2})


func comeca_tecnica(i: int, s: SkillNodeData) -> void:
	_entra(Modo.TECNICA, i, s.instante, s.dura * 0.8, s.dura)
	_voltas = s.voltas
	h.figura.faz(s.animacao, {"ritmo": s.ritmo, "entra": 0.07, "sai": 0.24})
	h.rasto.comeca(h.figura)
	h.descansa(s.instante + 0.1)
	AudioBusManager.toca("transforma", h.global_position, -4.0)


func comeca_item(i: int) -> void:
	_entra(Modo.ITEM, i, ITEM[0], ITEM[1], ITEM[2])
	h.figura.faz("arremesso", {"torso": h.mover.length() > 0.1, "ritmo": 1.25, "entra": 0.07, "sai": 0.22})


func quadro(delta: float, rumo: Vector3, forca: float, no_chao: bool) -> Vector3:
	var t := h.fsm.t
	h.vira_alvo(delta, 9.0 if modo != Modo.BASICO else 16.0)
	if _voltas > 0.0:
		h.figura.rotation.y = TAU * _voltas * smoothstep(_sai_em - 0.12, _sai_em + 0.34, t)
	if not _saiu and t > _sai_em:
		_saiu = true
		_solta(forca)
	if _saiu and t > _corta_em and h.fsm.corta() or t > _fim:
		h.rasto.para()
		h.estado = CombatFSM.E.IDLE
		h.figura.solta_acao(0.22)
		h.ouve(no_chao)
	acel = 11.0
	return Vector3.ZERO if _firme else rumo * h.ANDA * (0.8 if modo != Modo.BASICO else 1.05)


func _solta(forca: float) -> void:
	match modo:
		Modo.BASICO:
			h.caster.solta_basico()
		Modo.FEITICO:
			var p := PowersRegistry.de(indice)
			if p.has("segura"): # sopro: fica de braços abertos e pode virar-se
				_fim = ABRE + float(p.segura)
				_corta_em = _fim
				h.figura.faz("magia_segura", {"torso": true, "entra": 0.1})
			else:
				h.figura.faz("magia_solta", {"torso": forca > 0.1, "entra": 0.06, "sai": 0.3})
			h.jogo.magia.lanca(indice)
		Modo.TECNICA:
			h.jogo.magia.lanca(indice)
		Modo.ITEM:
			h.assinatura.gasta_item(indice)
			h.jogo.magia.lanca(indice)


func sai() -> void:
	h.rasto.para()
	if _voltas > 0.0:
		_voltas = 0.0
		h.figura.rotation.y = 0.0

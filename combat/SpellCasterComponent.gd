class_name SpellCasterComponent
extends Node
## Quem conjura: o ataque mágico básico e as quatro casas de feitiços com recarga.
## Só responde se a classe tiver `can_use_magic`; para as outras está fechado e nada aqui sai.
## Decide se pode e o quê; a pose é do EstadoConjura, e o que o feitiço faz à luta é de MagiaCalcada.

signal conjurou(indice: int)
signal recusou(porque: String)

const CASAS := 4
## Segundos sem lume básico até a série recomeçar.
const SERIE := 1.1

@export var conjura_estado: EstadoConjura

var h: HeroiCalcada
var classe: CharacterClassData
## Lugar na série do ataque básico.
var passo := 0
var _desde := 9.0


func liga(heroi: HeroiCalcada, c: CharacterClassData) -> void:
	h = heroi
	classe = c
	passo = 0


func can_use_magic() -> bool:
	return classe != null and classe.can_use_magic


func _physics_process(delta: float) -> void:
	_desde += delta


# ---------- Casas ----------

## O feitiço ou a habilidade desta casa (0 a 3), ou -1.
func na_casa(casa: int) -> int:
	var l: Array = h.jogo.partida.mao
	return int(l[casa]) if can_use_magic() and casa < l.size() else -1


func pode(casa: int) -> bool:
	var i := na_casa(casa)
	return i >= 0 and h.jogo.partida.cabe_na_mao(i) and h.jogo.pronto and h.jogo.magia.pode(i)


## Conjura o feitiço da casa. Falso se a classe não conjura, se ainda recarrega ou se falta fulgor.
func conjura(casa: int) -> bool:
	h.fsm.gasta()
	if not can_use_magic():
		recusou.emit("classe")
		return false
	if not pode(casa):
		recusou.emit("recarga")
		return false
	var i := na_casa(casa)
	if PowersRegistry.tipo(i) == "tecnica" and not h.is_on_floor():
		return false
	h.jogo.partida.poder = i
	if PowersRegistry.tipo(i) == "tecnica": # habilidade de assinatura, na mesma casa
		conjura_estado.comeca_tecnica(i, classe.habilidade(PowersRegistry.de(i).id))
	else:
		conjura_estado.comeca_feitico(i)
	conjurou.emit(h.jogo.partida.poder)
	return true


# ---------- Ataque básico ----------

## Um lume rápido, sem recarga. O último da série bate mais e levanta do chão as bestas pequenas.
func basico() -> bool:
	h.fsm.gasta()
	if not can_use_magic():
		recusou.emit("classe")
		return false
	passo = passo + 1 if _desde < SERIE else 0
	if passo >= classe.basico_serie:
		passo = 0
	conjura_estado.comeca_basico(ultimo())
	return true


func ultimo() -> bool:
	return passo == classe.basico_serie - 1


## Sai da mão, na direção do alvo. Chamado pela pose, no instante certo.
func solta_basico() -> void:
	_desde = 0.0
	var j := h.jogo
	var a := h.alvo if h.preso else j.mestre.mais_perto(h.global_position, h.frente() if h.estado != CombatFSM.E.RIDE else h.sentido, 20.0)
	var dir := h.frente() if h.estado != CombatFSM.E.RIDE else h.sentido
	if a:
		dir = (a.global_position + Vector3(0, a.ficha.altura * 0.6, 0) - h.mao_livre()).normalized()
	var fim := ultimo()
	var dano := classe.basico_dano * (2.1 if fim else 1.0) * j.partida.fe() * h.fsm.bonus()
	j.atira(h.mao_livre(), a, dano, "lume_fim" if fim else "lume", dir, ["ergue", 1.0, 1.0] if fim else [], PowersRegistry.CORES[String(classe.basico_escola)])
	AudioBusManager.toca("p_" + classe.basico_escola if AudioBusManager.acha_calado("p_" + classe.basico_escola) else "corta", h.global_position, -9.0 if not fim else -5.0, 1.35 if not fim else 1.1)

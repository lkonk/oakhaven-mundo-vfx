class_name CombatFSM
extends Node
## A StateMachine do herói: em que estado está, que ordens cortam que estado, a memória dos comandos,
## a mira presa e o laço (alternar arma e feitiço soma 7% por elo).
## Os estados de luta são os nós filhos (EstadoHeroi): cada um sabe entrar, andar e sair. Os de andar,
## nadar, montar e beber continuam no corpo, em HeroiCalcada.

signal mudou(de: int, para: int)
signal enlacou(elos: int)

enum E { IDLE, MOVE, AIR, DODGE, ATTACK, CAST, PARRY, DRINK, STAGGER, SWIM, CLIMB, DEAD, RIDE, QUICKSTEP, EXECUTE, TRANSFORM, DISMOUNT }

const CASAS: Array[String] = ["casa1", "casa2", "casa3", "casa4"]
const LACO := 0.07
const LACO_MAX := 5
## Segundos para dar o elo seguinte antes de o laço se desfazer.
const LACO_SEG := 5.0
## Estado -> ordens que o cortam. O instante a partir do qual cortam é do próprio golpe.
const CORTES := {
	E.ATTACK: ["esquiva", "salto", "poder", "pesado", "forma", "casa1", "casa2", "casa3", "casa4"],
	E.DODGE: ["golpe", "pesado", "esquiva", "salto", "poder", "frasco", "forma", "casa1", "casa2", "casa3", "casa4"],
	E.QUICKSTEP: ["golpe", "pesado", "esquiva", "salto", "poder", "frasco", "forma", "casa1", "casa2", "casa3", "casa4"],
	E.TRANSFORM: ["esquiva", "golpe", "pesado", "salto"],
	E.CAST: ["esquiva", "golpe", "pesado", "salto", "poder", "casa1", "casa2", "casa3", "casa4"],
	E.PARRY: ["golpe", "pesado", "esquiva", "salto", "poder", "forma", "casa1", "casa2", "casa3", "casa4"],
	E.DRINK: ["esquiva"],
}

var estado := E.IDLE
var antes := E.IDLE
## Segundos neste estado.
var t := 0.0
## Ordem guardada: quem aperta cedo não a perde. A janela, em segundos, escolhe-se nas Opções.
var ordem := ""
var laco := 0
var laco_firme := false # talento: dura o dobro e vai até oito
## Mira presa: só dá o alvo; a câmera acompanha-o, mas a mão do jogador manda sempre.
var preso := false
var alvo: InimigoCalcada

var _ordem_t := 0.0
var _elo := ""
var _laco_t := 0.0


var _nos := {} # estado -> EstadoHeroi


## Dá a cada estado filho o corpo que ele move.
func liga(h: HeroiCalcada) -> void:
	for n in get_children():
		if n is EstadoHeroi:
			n.h = h
			_nos[n.estado] = n


## O nó que trata do estado atual, ou null se é o corpo que o trata.
func no() -> EstadoHeroi:
	return _nos.get(estado)


func passo(delta: float) -> void:
	t += delta
	_ordem_t = maxf(_ordem_t - delta, 0.0)
	if _ordem_t <= 0.0:
		ordem = ""
	if laco > 0 or _elo != "":
		_laco_t -= delta
		if _laco_t <= 0.0:
			desfaz_laco()


func vai(novo: int) -> void:
	t = 0.0
	if novo == estado:
		return
	antes = estado
	estado = novo as E
	if _nos.has(antes):
		_nos[antes].sai()
	mudou.emit(antes, estado)


func livre() -> bool:
	return estado == E.IDLE or estado == E.MOVE


## Parado ou a andar: troca-se sem repor o relógio.
func anda(sim: bool) -> void:
	if livre():
		estado = E.MOVE if sim else E.IDLE


func pede(o_que: String, janela: float) -> void:
	ordem = o_que
	_ordem_t = janela


func gasta() -> void:
	ordem = ""


## A ordem guardada pode interromper o estado em que se está.
func corta() -> bool:
	return ordem != "" and ordem in (CORTES.get(estado, []) as Array)


# ---------- Laço ----------

## Um golpe de `tipo` ("arma" ou "feitico") acertou. Só conta quando é diferente do anterior.
func elo(tipo: String) -> void:
	if tipo == _elo:
		return
	if _elo != "" and laco < (8 if laco_firme else LACO_MAX):
		laco += 1
		enlacou.emit(laco)
	_elo = tipo
	_laco_t = LACO_SEG * (2.0 if laco_firme else 1.0)


func bonus() -> float:
	return 1.0 + LACO * laco


## 1 = acabado de dar, 0 = prestes a desfazer-se.
func folga_do_laco() -> float:
	return clampf(_laco_t / (LACO_SEG * (2.0 if laco_firme else 1.0)), 0.0, 1.0) if laco > 0 else 0.0


func desfaz_laco() -> void:
	_elo = ""
	_laco_t = 0.0
	if laco > 0:
		laco = 0
		enlacou.emit(0)


# ---------- Mira ----------

func prende(a: InimigoCalcada) -> void:
	alvo = a
	preso = a != null


func larga() -> void:
	alvo = null
	preso = false


## Falso se o alvo morreu, se recolheu ou ficou longe de mais.
func alvo_vale(onde: Vector3, ate: float) -> bool:
	return alvo != null and is_instance_valid(alvo) and alvo.ativo and not alvo.morto and alvo.global_position.distance_to(onde) < ate

class_name EnemyBrainFSM
extends RefCounted
## O relógio de um golpe: NEUTRAL -> TELEGRAPH -> EXECUTING -> RECOVERY -> NEUTRAL.
## Não conhece o corpo: avisa por sinais o que está a acontecer, e o corpo faz o gesto e a pancada.

signal mudou(de: int, para: int)
## Começa o passo `n`. `ritmo` é a velocidade a que o gesto deve correr agora.
signal passou(n: int, passo: Dictionary, ritmo: float)
## O gesto larga a preparação lenta e dispara.
signal soltou(ritmo: float)
## A pose do aviso está feita e segura-se nela, quase parada.
signal segurou(ritmo: float)
signal bateu(passo: Dictionary)
signal acabou(inteiro: bool)

enum S { NEUTRAL, TELEGRAPH, EXECUTING, RECOVERY }

## Tempo mínimo para ler um aviso, e entre duas pancadas da mesma série.
const LEITURA := 0.42
const LEITURA_SERIE := 0.35
## Quanto do gesto fica para a pancada: o resto é a preparação, esticada até caber no aviso.
const ESTALO := 0.13
## Do aviso: a parte do tempo em que arma o gesto, e quanto dele fica feito aí. O resto do tempo quase não se mexe.
const ARMA := 0.55
const ARMADO := 0.86

var estado := S.NEUTRAL
var padrao: EnemyPattern
var n := 0
var batidas := 0
## Segundos neste estado.
var t := 0.0
## Tudo mais depressa, sem nunca passar abaixo da leitura.
var pressa := 1.0
## O corpo diz em cada quadro se vale a pena seguir para o passo seguinte da série.
var ainda := true

var _c := 0.0 # instante do gesto
var _aviso := 0.0
var _ritmo := 1.0
var _segura := false


func ocupado() -> bool:
	return estado != S.NEUTRAL


## Ainda perigoso: avisa ou bate.
func perigoso() -> bool:
	return estado == S.TELEGRAPH or estado == S.EXECUTING


func passo() -> Dictionary:
	return padrao.combo_steps[n] if padrao else {}


func comeca(p: EnemyPattern, com_pressa := 1.0, demora := 0.0) -> void:
	padrao = p
	pressa = com_pressa
	n = 0
	batidas = 0
	_c = 0.0
	var g := passo()
	_ritmo = float(g.ritmo) * pressa
	_aviso = maxf(p.telegraph_sec / pressa, LEITURA if p.fere() else 0.12) + demora
	_segura = false
	ainda = true
	_vai(S.TELEGRAPH)
	passou.emit(0, g, _ate_soltar() * ARMADO / maxf(_solta_em() * ARMA, 0.04))


## Quando o gesto larga a pose e dispara, em segundos do aviso.
func _solta_em() -> float:
	return maxf(_aviso - (float(passo().bate[0]) - _ate_soltar()) / _ritmo, 0.0)


func _ate_soltar() -> float:
	var b := float(passo().bate[0])
	return b - minf(ESTALO, b * 0.4)


## Segundos até à próxima pancada; negativo se já não há.
func falta() -> float:
	match estado:
		S.TELEGRAPH:
			return _aviso - t
		S.EXECUTING:
			var b: Array = passo().bate
			if batidas < b.size():
				return (float(b[batidas]) - _c) / _ritmo
	return -1.0


func quadro(delta: float) -> void:
	if estado == S.NEUTRAL:
		return
	t += delta
	match estado:
		S.TELEGRAPH:
			var solta := _solta_em()
			if not _segura and t >= solta * ARMA and t < solta:
				_segura = true
				segurou.emit(_ate_soltar() * (1.0 - ARMADO) / maxf(solta * (1.0 - ARMA), 0.04))
			if t >= solta:
				_c = _ate_soltar() + (t - solta) * _ritmo
				_vai(S.EXECUTING)
				soltou.emit(_ritmo)
		S.EXECUTING:
			_c += delta * _ritmo
			var g := passo()
			var b: Array = g.bate
			if batidas < b.size():
				if _c >= float(b[batidas]):
					batidas += 1
					bateu.emit(g)
			elif _c >= float(g.fim):
				if n + 1 < padrao.combo_steps.size() and (ainda or padrao.combo_steps[n + 1].get("sempre", false)):
					_segue()
				else:
					_vai(S.RECOVERY)
		S.RECOVERY:
			if t >= padrao.punishable_recovery_sec:
				_larga(true)


func _segue() -> void:
	n += 1
	batidas = 0
	_c = 0.0
	var g := passo()
	_ritmo = minf(float(g.ritmo) * pressa, float(g.bate[0]) / float(g.get("depois", LEITURA_SERIE)))
	passou.emit(n, g, _ritmo)


## No começo do aviso ainda dá para mudar de ideias.
func pode_desistir() -> bool:
	return estado == S.TELEGRAPH and t < padrao.cancel_window_sec


func interrompe() -> void:
	if estado != S.NEUTRAL:
		_larga(false)


func _larga(inteiro: bool) -> void:
	_vai(S.NEUTRAL)
	acabou.emit(inteiro)


func _vai(novo: S) -> void:
	var antes := estado
	estado = novo
	t = 0.0
	mudou.emit(antes, novo)

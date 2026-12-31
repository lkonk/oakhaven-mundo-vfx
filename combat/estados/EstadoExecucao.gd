class_name EstadoExecucao
extends EstadoHeroi
## A execução: golpe à queima-roupa num inimigo de guarda partida. O herói cola-se a ele, fica intocável
## até ao fim, e a câmera chega-se.

const GOLPE := {"a": "investida", "bate": 0.31, "fim": 1.05, "ritmo": 0.82, "forte": true}

var _alvo: InimigoCalcada
var _bateu := false


## O inimigo que se pode executar daqui, ou null.
func procura() -> InimigoCalcada:
	var melhor: InimigoCalcada = null
	var perto := INF
	for i in h.jogo.mestre.vivos():
		if i.exposto <= 0.0:
			continue
		var d := (i.global_position - h.global_position) * Vector3(1, 0, 1)
		if d.length() - i.ficha.raio > dados.execucao_alcance or absf(i.global_position.y - h.global_position.y) > 1.6:
			continue
		if h.frente().dot(d.normalized()) > -0.2 and d.length() < perto:
			perto = d.length()
			melhor = i
	return melhor


func comeca(i: InimigoCalcada) -> void:
	h.fsm.gasta()
	h.estado = estado
	_alvo = i
	_bateu = false
	i.fica_a_merce(1.4)
	h.sentido = ((i.global_position - h.global_position) * Vector3(1, 0, 1)).normalized()
	h.descansa(1.35)
	h.figura.faz(GOLPE.a, {"ritmo": GOLPE.ritmo, "entra": 0.06, "sai": 0.3})
	h.rasto.comeca(h.figura)
	AudioBusManager.toca("corta", h.global_position, 1.0)
	acel = 40.0


func quadro(delta: float, _rumo: Vector3, _forca: float, _no_chao: bool) -> Vector3:
	var c := h.fsm.t * float(GOLPE.ritmo)
	h.vira(delta, h.sentido, 20.0)
	if c >= float(GOLPE.fim):
		acaba(0.3)
		return Vector3.ZERO
	if not _bateu and c >= float(GOLPE.bate):
		_bateu = true
		_finca()
	if _bateu or not is_instance_valid(_alvo):
		return Vector3.ZERO
	# chega à distância do ferro, nem mais nem menos
	var falta := ((_alvo.global_position - h.global_position) * Vector3(1, 0, 1)).length() - _alvo.ficha.raio - 1.05
	return h.sentido * clampf(falta / maxf((float(GOLPE.bate) - c) / float(GOLPE.ritmo), 0.03), -4.0, 14.0)


func _finca() -> void:
	var i := _alvo
	if not is_instance_valid(i) or not i.ativo or i.morto:
		return
	var j := h.jogo
	var peito := i.global_position + Vector3(0, i.ficha.altura * 0.6, 0)
	var q := float(h.ficha.combo[0].dano) * j.partida.forca() * (dados.execucao_dano_chefe if i.ficha.chefe else dados.execucao_dano)
	i.acaba_execucao()
	h.oficio.acerta(i, q, h.global_position, 6.0, true, true)
	h.fsm.elo("arma")
	h.acende_fulgor(dados.execucao_fulgor)
	h.recebe_vida(h.rally.tudo())
	j.efeitos.execucao(peito, h.sentido, h.ficha.rasto, i.ficha.materia)
	j.impacto.para(0.14)
	j.camara.golpe(h.sentido, 0.6)
	AudioBusManager.toca("executa", peito, 3.0)


func sai() -> void:
	h.rasto.para()
	if is_instance_valid(_alvo) and not _bateu:
		_alvo.acaba_execucao()
	_alvo = null

class_name MestreCalcada
extends Node3D
## Coordena os inimigos: quem decide em cada quadro, quem tem vez de atacar e quem volta à reserva.

signal chefe_mudou(inimigo: InimigoCalcada)
signal morreu(inimigo: InimigoCalcada)
## Partiu-se a guarda mágica de alguém.
signal quebrou(inimigo: InimigoCalcada)
signal levou(inimigo: InimigoCalcada, dano: float)

const PASTA := "res://data/inimigos/%s.tres"
## Quantos podem atacar ao mesmo tempo, e o intervalo mínimo entre dois golpes.
@export var vagas := 2
@export var intervalo := 0.45
## Tempo mínimo entre o aviso e a pancada, e entre duas pancadas de inimigos diferentes (s).
const LEITURA := EnemyBrainFSM.LEITURA
## Quantos corpos se guardam prontos, entre todas as espécies.
const GUARDA := 46
## Quantos de pé ao mesmo tempo (perfil de desempenho).
@export var lotacao := 12

## Quem tem lugar para atacar, e as marcas no chão.
var arena := ArenaDirector.new()
var areas := EnemyAreas.new()

var jogo: JogoCalcada
var todos: Array[InimigoCalcada] = []
## Zonas onde o tempo quase para: atos com {pos, raio, lento, guarda?}, postos por MagiaCalcada.
var lentos: Array[Dictionary] = []
var _vez := 0
var _por_nascer: Array[String] = []
var _t := 0.0
var _bebia := false
var _ouve_heroi := false


func prepara(j: JogoCalcada) -> void:
	jogo = j
	areas.name = "Areas"
	areas.jogo = j
	add_child(areas)
	arena.lugares = vagas
	arena.intervalo = intervalo


## Relógio do mestre, em segundos.
func agora() -> float:
	return _t


## Uma distração do herói, contada a quem está perto.
func _conta_a_todos(que: StringName) -> void:
	for i in vivos():
		i.repara(que)


## Cria a reserva aos poucos, um por quadro, começando pelos que fazem falta primeiro.
func enche() -> void:
	for q: String in DadosCalcada.ESPECIES:
		for i in int(DadosCalcada.ESPECIES[q]):
			_cria(q)
			await get_tree().process_frame


static func ficha(quem: String) -> FichaInimigo:
	return load(PASTA % quem)


## Avisa que vai fazer falta esta gente: os que não houver nascem um por quadro, antes de se verem.
func pede(lista: Array) -> void:
	var conta := {}
	for q: String in lista:
		conta[q] = int(conta.get(q, 0)) + 1
	for q: String in conta:
		var ha: int = todos.reduce(func(n: int, i: InimigoCalcada) -> int: return n + int(not i.ativo and i.ficha.quem == q), 0) + _por_nascer.count(q)
		for k in range(ha, int(conta[q])):
			_por_nascer.append(q)


## Solta da memória quem já não faz falta há mais tempo.
func _alivia() -> void:
	while todos.size() > GUARDA:
		var velho: InimigoCalcada = null
		for i in todos:
			if not i.ativo and not (DadosCalcada.ESPECIES.has(i.ficha.quem) and _quantos(i.ficha.quem) <= int(DadosCalcada.ESPECIES[i.ficha.quem])) and (velho == null or i.usado < velho.usado):
				velho = i
		if velho == null:
			return
		todos.erase(velho)
		velho.queue_free()


func _quantos(quem: String) -> int:
	return todos.reduce(func(n: int, i: InimigoCalcada) -> int: return n + int(i.ficha.quem == quem), 0)


func _cria(quem: String) -> InimigoCalcada:
	var n := InimigoCalcada.new()
	n.ficha = ficha(quem)
	n.mestre = self
	add_child(n)
	n.recolhe()
	todos.append(n)
	return n


func _physics_process(delta: float) -> void:
	_t += delta
	arena.passa(delta)
	_ve_heroi()
	if not _por_nascer.is_empty():
		_cria(_por_nascer.pop_front())
		_alivia()
	for i in 2: # duas decisões por quadro, à vez
		if todos.is_empty():
			return
		_vez = (_vez + 1) % todos.size()
		if todos[_vez].ativo:
			todos[_vez].decide()


## Bebeu o frasco agora mesmo?
func _ve_heroi() -> void:
	var bebe: bool = jogo.heroi.fsm.estado == CombatFSM.E.DRINK
	if bebe and not _bebia:
		_conta_a_todos(PatternSelector.CURA)
	_bebia = bebe
	if not _ouve_heroi:
		_ouve_heroi = true
		jogo.heroi.hitbox.fechou.connect(func(tocados: int) -> void:
			if tocados == 0:
				_conta_a_todos(PatternSelector.FALHA))


## Pode começar um golpe que bate daqui a `em` segundos? De longe não se ocupa lugar à volta do herói.
func pede_vez(quem: InimigoCalcada, em := 0.5, custo := 1) -> bool:
	if jogo.heroi.morto:
		return false
	return arena.pede(quem, em, custo if quem.longe_de(jogo.heroi) < 9.0 else 0, quem.senhor)


## A que velocidade corre o tempo neste ponto, para inimigos e tiros deles.
func tempo_em(onde: Vector3) -> float:
	var q := 1.0
	for z in lentos:
		if onde.distance_to(z.pos) < float(z.raio):
			q = minf(q, float(z.lento))
	return q


## Maior do que zero onde o dano fica guardado para o fim.
func conta_em(onde: Vector3) -> float:
	for z in lentos:
		if z.has("guarda") and onde.distance_to(z.pos) < float(z.raio):
			return float(z.guarda)
	return 0.0


func solta(quem: String, onde: Vector3, olha := 0.0, extra := {}) -> InimigoCalcada:
	if vivos().size() >= lotacao + (4 if ficha(quem).chefe else 0):
		return null
	for i in todos:
		if not i.ativo and i.ficha.quem == quem:
			i.nasce(onde, olha, extra)
			i.usado = _t
			return i
	var n := _cria(quem)
	n.nasce(onde, olha, extra)
	n.usado = _t
	return n


func recolhe_tudo() -> void:
	arena.limpa()
	areas.limpa()
	for i in todos:
		i.recolhe()
	chefe_mudou.emit(null)


func vivos() -> Array[InimigoCalcada]:
	return todos.filter(func(i: InimigoCalcada) -> bool: return i.ativo and not i.morto)


## Fere quem está no círculo e, se `arco` < 360, à frente de `dir`. Devolve quantos acertou.
func fere(onde: Vector3, raio: float, dano: float, dir := Vector3.ZERO, arco := 360.0, empurra := 3.0, costas := 1.0) -> int:
	var n := 0
	jogo.colegios.bate(onde, raio)
	for i in vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > raio + i.ficha.raio or absf(i.global_position.y - onde.y) > 3.5:
			continue
		if arco < 360.0 and d.length() > 0.6 and rad_to_deg(d.angle_to(dir * Vector3(1, 0, 1))) > arco * 0.5:
			continue
		var pelas := costas > 1.0 and (-i.global_basis.z).dot(d.normalized()) > 0.45
		i.leva(dano * (costas if pelas else 1.0), onde, empurra)
		n += 1
	return n


## O melhor alvo: perto e à frente.
func mais_perto(onde: Vector3, dir: Vector3, ate: float) -> InimigoCalcada:
	var melhor: InimigoCalcada = null
	var nota := INF
	for i in vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > ate or i.sobe > 0.6:
			continue
		var q := d.length() * (1.0 + 0.8 * dir.angle_to(d) / PI)
		if q < nota:
			nota = q
			melhor = i
	return melhor

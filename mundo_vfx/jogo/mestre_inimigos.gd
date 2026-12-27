class_name MestreInimigos
extends Node3D
## Coordena os inimigos: quem decide em cada quadro, quem tem vez de atacar e quem volta à reserva.

signal chefe_mudou(inimigo: Inimigo)
signal morreu(inimigo: Inimigo)

const PASTA := "res://mundo_vfx/dados/inimigos/"
## Uma ficha por espécie: acrescente aqui o nome do .tres.
@export var especies: Array[String] = ["carnical", "espectro", "bruto", "cavaleiro"]
## Quantos podem atacar ao mesmo tempo, e o intervalo mínimo entre dois golpes.
@export var vagas := 2
@export var intervalo := 0.45
@export var reserva := {"carnical": 5, "espectro": 2, "bruto": 1, "cavaleiro": 1}

var jogo: JogoTeste
var fichas: Array[FichaInimigo] = []
var todos: Array[Inimigo] = []
var _vez := 0
var _folga := 0.0


func prepara(j: JogoTeste) -> void:
	jogo = j
	for q in especies:
		var f: FichaInimigo = load(PASTA + q + ".tres")
		fichas.append(f)
		for i in int(reserva.get(f.quem, 1)):
			var n := Inimigo.new()
			n.ficha = f
			n.mestre = self
			add_child(n)
			n.recolhe()
			todos.append(n)
			await get_tree().process_frame # a barra de carga continua a andar


func _physics_process(delta: float) -> void:
	_folga = maxf(_folga - delta, 0.0)
	for i in 2: # duas decisões por quadro, à vez
		if todos.is_empty():
			return
		_vez = (_vez + 1) % todos.size()
		if todos[_vez].ativo:
			todos[_vez].decide()


func pede_vez(quem: Inimigo) -> bool:
	if _folga > 0.0 or jogo.heroi.morto:
		return false
	var n := 0
	for i in todos:
		if i.ativo and i != quem and i.a_atacar():
			n += 1
	if n >= vagas:
		return false
	_folga = intervalo
	return true


func solta(quem: String, onde: Vector3, olha := 0.0) -> Inimigo:
	for i in todos:
		if not i.ativo and i.ficha.quem == quem:
			i.nasce(onde, olha)
			if i.ficha.chefe:
				chefe_mudou.emit(i)
			return i
	return null


func recolhe_tudo() -> void:
	for i in todos:
		i.recolhe()
	chefe_mudou.emit(null)


func vivos() -> Array[Inimigo]:
	return todos.filter(func(i: Inimigo) -> bool: return i.ativo and not i.morto)


## Fere quem está no círculo e, se `arco` < 360, à frente de `dir`. Devolve quantos acertou.
func fere(onde: Vector3, raio: float, dano: float, dir := Vector3.ZERO, arco := 360.0, empurra := 3.0) -> int:
	var n := 0
	for i in vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > raio + i.ficha.raio or absf(i.global_position.y - onde.y) > 3.5:
			continue
		if arco < 360.0 and d.length() > 0.6 and rad_to_deg(d.angle_to(dir * Vector3(1, 0, 1))) > arco * 0.5:
			continue
		i.leva(dano, onde, empurra)
		n += 1
	return n


## O melhor alvo: perto e à frente.
func mais_perto(onde: Vector3, dir: Vector3, ate: float) -> Inimigo:
	var melhor: Inimigo = null
	var nota := INF
	for i in vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > ate:
			continue
		var q := d.length() * (1.0 + 0.8 * dir.angle_to(d) / PI)
		if q < nota:
			nota = q
			melhor = i
	return melhor

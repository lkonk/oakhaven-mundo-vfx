extends Node
## Reserva de nós caros (partículas, malhas, luzes): nascem uma vez, usam-se muitas.
## O perfil de celular diz quantas instâncias de efeito podem estar vivas ao mesmo tempo.
##   regista("anel", func() -> Node3D: ..., 2)    como se faz, e quantos já nascem feitos
##   var n := pede("anel", PoolManager.GEOMETRIA)  null se o orçamento não deixar
##   devolve(n)                                    volta à reserva
## Quem desenha por conta própria (um poder com cena sua) usa `reserva_lugares` e `liberta_lugares`.

signal apertou(chave: StringName) ## um pedido ficou por servir: o orçamento está cheio

## Do que se corta primeiro ao que nunca se corta.
enum { LUZ, PARTICULAS, GEOMETRIA, AVISO }

var _feitio := {} # chave -> Callable
var _livres := {} # chave -> Array[Node3D]
var _vivos := {} # nó -> [chave, importância, quando]
var _lugares := 0 # ocupados por quem desenha por conta própria
## O máximo de instâncias que já houve ao mesmo tempo, para os testes.
var pico := 0


func cap() -> int:
	return int(QualityProfiles.agora().reserva)


func em_uso() -> int:
	return _vivos.size() + _lugares


func regista(chave: StringName, faz: Callable, quantos := 0) -> void:
	_feitio[chave] = faz
	var l: Array = _livres.get_or_add(chave, [])
	while l.size() < quantos:
		l.append(_cria(chave))


func tem(chave: StringName) -> bool:
	return _feitio.has(chave)


func pede(chave: StringName, importa := GEOMETRIA) -> Node3D:
	if not _feitio.has(chave):
		push_error("PoolManager: não sei fazer '%s'" % chave)
		return null
	if em_uso() >= cap() and not _abre_vaga(importa):
		apertou.emit(chave)
		return null
	var l: Array = _livres[chave]
	var n: Node3D = l.pop_back() if not l.is_empty() else _cria(chave)
	_vivos[n] = [chave, importa, Time.get_ticks_msec()]
	n.visible = true
	n.process_mode = Node.PROCESS_MODE_INHERIT
	pico = maxi(pico, em_uso())
	return n


func devolve(n: Node3D) -> void:
	if n == null or not _vivos.has(n):
		return
	var chave: StringName = _vivos[n][0]
	_vivos.erase(n)
	_guarda(n)
	(_livres[chave] as Array).append(n)


func esta_vivo(n: Node3D) -> bool:
	return _vivos.has(n)


## Pede lugar para `quantos` nós que já existem. Devolve quantos cabem, nunca menos do que `minimo`
## nem mais do que meia reserva: assim cabe sempre outro poder ao lado.
func reserva_lugares(quantos: int, minimo := 1) -> int:
	while em_uso() + minimo > cap() and _abre_vaga(AVISO + 1):
		pass
	var dou := clampi(cap() - em_uso(), minimo, mini(quantos, maxi(cap() / 2, 1)))
	_lugares += dou
	pico = maxi(pico, em_uso())
	return dou


func liberta_lugares(quantos: int) -> void:
	_lugares = maxi(_lugares - quantos, 0)


func devolve_tudo() -> void:
	for n: Node3D in _vivos.keys():
		devolve(n)


## Deita fora a reserva inteira (ao mudar de cena).
func limpa() -> void:
	for n: Node3D in _vivos:
		n.queue_free()
	for l: Array in _livres.values():
		for n: Node3D in l:
			n.queue_free()
	_vivos.clear()
	_livres.clear()
	_feitio.clear()
	_lugares = 0


func _cria(chave: StringName) -> Node3D:
	var n: Node3D = (_feitio[chave] as Callable).call()
	add_child(n)
	_guarda(n)
	return n


func _guarda(n: Node3D) -> void:
	n.visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	if n is GPUParticles3D:
		(n as GPUParticles3D).emitting = false


## Tira o lugar ao mais antigo de menor importância. Falso se só houver coisas tão importantes como esta.
func _abre_vaga(importa: int) -> bool:
	var sai: Node3D = null
	for n: Node3D in _vivos:
		var v: Array = _vivos[n]
		if int(v[1]) < importa and (sai == null or int(v[1]) < int(_vivos[sai][1]) or int(v[1]) == int(_vivos[sai][1]) and int(v[2]) < int(_vivos[sai][2])):
			sai = n
	if sai == null:
		return false
	devolve(sai)
	return true

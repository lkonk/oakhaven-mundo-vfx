class_name ArenaDirector
extends RefCounted
## Quem pode atacar agora. Há uns quantos lugares à volta do herói; cada golpe ocupa os do seu arquétipo
## enquanto avisa e bate, e devolve-os quando acaba. Duas pancadas de inimigos diferentes nunca caem coladas.

## Lugares para todos, e o intervalo mínimo entre dois começos.
var lugares := 2
var intervalo := 0.45

var _tem := {} # quem -> lugares que ocupa
var _marcadas: Array[Array] = [] # [instante da pancada, quem]
var _t := 0.0
var _folga := 0.0


func passa(delta: float) -> void:
	_t += delta
	_folga = maxf(_folga - delta, 0.0)
	while not _marcadas.is_empty() and float(_marcadas[0][0]) < _t - EnemyBrainFSM.LEITURA:
		_marcadas.pop_front()


func ocupados(menos: Object = null) -> int:
	var n := 0
	for q: Variant in _tem.keys():
		if not is_instance_valid(q):
			_tem.erase(q)
		elif q != menos:
			n += int(_tem[q])
	return n


## `em` é daqui a quantos segundos bate. `manda`: um senhor não espera por lugar, mas os outros esperam por ele.
func pede(quem: Object, em: float, custo := 1, manda := false) -> bool:
	if _folga > 0.0:
		return false
	for m in _marcadas:
		if m[1] != quem and absf(float(m[0]) - _t - em) < EnemyBrainFSM.LEITURA:
			return false
	var ja := ocupados(quem)
	# quem custa mais do que há entra quando não está mais ninguém
	if not manda and ja > 0 and ja + custo > lugares:
		return false
	_tem[quem] = custo
	_folga = intervalo
	_marcadas.append([_t + em, quem])
	_marcadas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return true


func devolve(quem: Object) -> void:
	_tem.erase(quem)
	_marcadas = _marcadas.filter(func(m: Array) -> bool: return m[1] != quem)


func limpa() -> void:
	_tem.clear()
	_marcadas.clear()
	_folga = 0.0

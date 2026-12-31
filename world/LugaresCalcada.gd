class_name LugaresCalcada
extends RefCounted
## Os 75 lugares do mundo: nomes, guardas, senhores, arcas, gente por salvar e folhas do Livro Afogado.
## Os dados vêm de data/lugares.json, feito por ferramentas/web/lugares.py a partir da versão web.
## bando: [espécie, x, z]. arcas: [x, z, {prémio}, altura fixa ou null]. fogueira: onde se descansa e para onde se viaja.

static var _tudo: Dictionary = _le()
static var LISTA: Array[Dictionary] = _lugares()
## Folhas do Livro Afogado: [x, z, título, texto].
static var FOLHAS: Array = _tudo.folhas
## Arcas soltas nos recantos: [x, z, {prémio}, altura].
static var SOLTAS: Array = _tudo.arcas
static var REGIOES: Dictionary = _tudo.regioes
## Quem ronda cada terra, longe dos lugares.
static var RONDA: Dictionary = _tudo.ronda
## Os cinco fogos da calçada: [x, altura ou null, z]. O primeiro está sobre a muralha.
const FOGOS: Array[Array] = [[-4.6, 4.4, -0.9], [3.0, null, 5.0], [-3.0, null, 18.0], [3.0, null, 31.0], [-3.0, null, 45.0]]
## O que se apanha pelo caminho: [o quê, x, z]. Dois por cada fogueira, turfa nas terras calmas e ferro nas duras.
static var COLHEITAS: Array[Array] = _colheitas()
static var _por := {}


static func _le() -> Dictionary:
	return (load("res://data/lugares.json") as JSON).data


static func _lugares() -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for q: Dictionary in _tudo.lugares:
		var d := q.duplicate(true)
		d.em = Vector2(q.x, q.z)
		d.perigo = int(q.perigo)
		if q.has("fogueira"):
			d.fogueira = Vector2(q.fogueira[0], q.fogueira[1])
		l.append(d)
	return l


static func _colheitas() -> Array[Array]:
	var r: Array[Array] = []
	for i in LISTA.size():
		var l := LISTA[i]
		if not l.has("fogueira"):
			continue
		for k in 2:
			var q: Vector2 = l.fogueira + Vector2.from_angle(i * 1.7 + k * 2.6) * (15.0 + (i * 7 + k * 11) % 16)
			if l.id == "portagem":
				q = Vector2(26 - k * 60, 90 + k * 8)
			r.append(["minerio" if (i + k) % 3 == 0 or (l.perigo > 3 and k == 0) else "turfa", q.x, q.y])
	return r


## O lugar onde cai este ponto; se houver dois, o de centro mais perto.
static func em(q: Vector2) -> Dictionary:
	var melhor := {}
	var n := INF
	for l in LISTA:
		var d := (l.em as Vector2).distance_to(q)
		if d < float(l.raio) and d < n:
			n = d
			melhor = l
	return melhor


static func de(id: String) -> Dictionary:
	if _por.is_empty():
		for l in LISTA:
			_por[l.id] = l
	return _por.get(id, {})


## Nome da terra onde cai este ponto, tal como se diz às pessoas.
static func regiao(nome: String) -> String:
	return REGIOES.get(nome.trim_prefix("m_"), "Terras de Cinza")

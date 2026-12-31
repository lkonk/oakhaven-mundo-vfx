class_name SkillTree
extends RefCounted
## As regras da árvore, sem nó nem estado: que ramos se abrem a cada ofício, o que falta para acender e o que já se tem.
##   tronco comum   vida, folego, resistencia, lamina, muralha, chama, sangue
##   verbo          só para quem tem can_use_magic
##   ofício         o ramo do meio, um por classe: habilidades de um lado, melhorias do traço do outro
## Não conhece o Player de propósito: a Partida pergunta aqui ao abrir, antes de haver cena.

const PASTA := "res://data/arvore/%s.tres"
const COMUNS: Array[String] = ["vida", "folego", "resistencia", "lamina", "muralha", "chama", "sangue", "verbo"]

static var _ramos := {}
static var _nos := {} # herói -> {id: SkillNodeData}, só o que lhe serve


static func ramo(id: String) -> SkillBranchData:
	if not _ramos.has(id):
		_ramos[id] = load(PASTA % id)
	return _ramos[id]


## Os ramos comuns abertos a este herói. O Verbo só aparece a quem conjura.
static func ramos(quem: String) -> Array[SkillBranchData]:
	var l: Array[SkillBranchData] = []
	for id in COMUNS:
		var r := ramo(id)
		if not r.precisa_magia or CharacterClassData.de(quem).can_use_magic:
			l.append(r)
	return l


## Tudo o que serve a este herói, por id. O que cá não estiver não se aprende, não soma e não se usa.
static func nos(quem: String) -> Dictionary:
	if not _nos.has(quem):
		var d := {}
		var c := CharacterClassData.de(quem)
		for r in ramos(quem):
			for n in r.nos:
				if c.can_use_magic or not n.precisa_magia:
					d[n.chave()] = n
		for n in c.unique_signature_skills + c.melhorias:
			d[n.chave()] = n
		_nos[quem] = d
	return _nos[quem]


static func no(quem: String, id: String) -> SkillNodeData:
	return nos(quem).get(id, null)


## O que falta para acender este nó. Vazio: pode.
static func falta(q: Partida, id: String) -> String:
	var n := no(q.heroi, id)
	if n == null:
		return "Não é do teu ofício"
	if n.e_tecnica():
		return "" if tem(q, id) else "Vem contigo ao nível %d" % n.nivel
	if tem(q, id):
		return ""
	if n.depois_de != &"" and not tem(q, n.depois_de):
		return "Primeiro, %s" % no(q.heroi, n.depois_de).titulo()
	if q.nivel() < n.nivel:
		return "A partir do nível %d" % n.nivel
	if q.lumes < n.custo:
		return "Faltam lumes. Cada nível dá um"
	return ""


static func tem(q: Partida, id: String) -> bool:
	var n := no(q.heroi, id)
	if n == null:
		return false
	return PowersRegistry.indice(id) in q.poderes if n.e_tecnica() else id in q.talentos


## Partidas de antes da árvore: os lumes gastos em nós que este ofício não pode ter voltam ao saco.
static func acerta(q: Partida) -> int:
	var serve := q.talentos.filter(func(id: String) -> bool: return no(q.heroi, id) != null)
	var voltam := q.talentos.size() - serve.size()
	q.talentos = serve
	q.lumes += voltam
	return voltam


## Os números que um atributo vale agora: base do ofício mais o que se gastou.
static func atributo(q: Partida, id: String) -> int:
	return int(CharacterClassData.de(q.heroi).atributos()[id]) + int(q.atributos.get(id, 0))

class_name RegrasCalcada
extends RefCounted
## Peças, raridades, linhagens e talentos: as tabelas vêm da versão web (data/regras.json) e aqui estão as contas.
## Não sabe nada de nós nem de imagem.

const CASAS: Array[String] = ["arma", "seg", "elmo", "peito", "amuleto"]
const NOME_CASA := {"arma": "Arma do ofício", "seg": "Segunda arma", "elmo": "Cabeça", "peito": "Corpo", "amuleto": "Talismã"}
const ICONE_CASA := {"arma": "golpe", "seg": "pesado", "elmo": "senhor", "peito": "defesa", "amuleto": "amuleto"}
const POR_CASA := {"elmo": ["capuz", "ferro", "bacinete", "celada"], "peito": ["gibao", "malha", "brigantina", "couraca"], "amuleto": ["dente", "ambar", "pedraluz", "espora", "osso", "trevo", "gato"]}
const SOBRENOME: Array[Array] = [["da estrada", "gasto", "de guarda", "remendado", "de feira"], ["de Penhalta", "da ronda velha", "do Alferes", "da maré", "do moleiro"], ["dos sete reis", "da Nona Legião", "de Santa Cinza", "da serpe", "do vento norte"], ["que não esquece", "do primeiro sino", "da última maré"]]
const EXTRAS := {
	"arma": [["dano", 0.35], ["critico", 0.07], ["sorve", 3.0], ["recuo", 0.4], ["mal", 0.2]],
	"elmo": [["vida", 14.0], ["folego", 14.0], ["critico", 0.05], ["magia", 0.08], ["cura", 0.2]],
	"peito": [["vida", 20.0], ["defesa", 0.05], ["folego", 14.0], ["vel", 0.03], ["sorve", 2.0]],
	"amuleto": [["vida", 14.0], ["critico", 0.06], ["sorte", 0.2], ["magia", 0.1], ["folego", 12.0]]}
const ROTULOS := {"dano": "Dano", "vida": "Vida", "defesa": "Defesa", "folego": "Fôlego", "vel": "Velocidade", "critico": "Golpe certeiro", "sorve": "Vida por inimigo", "cura": "Cura do frasco", "luz": "Luz", "recuo": "Empurrão", "magia": "Poderes", "mal": "Males", "sorte": "Sorte"}
const EM_CEM: Array[String] = ["dano", "defesa", "vel", "critico", "cura", "recuo", "magia", "mal", "sorte"]
const RUNAS: Array[String] = ["fogo", "gelo", "veneno", "sangue"]
const BOLSA := 24
## Quanto pesa no golpe cada unidade de dano da tabela da web.
const PESO_DANO := 0.42

## Talentos cuja frase muda por este jogo ter fulgor e poderes em vez da habilidade da web.
const DIZ_AQUI := {
	"flores": "Apanha turfa ou ferro 5 vezes no caminho.",
	"caminho": "Decide 3 vezes quem entra pelo portão do mar.",
	"l1": "O Pesado sai 15 % mais depressa.",
	"l4": "O Pesado acaba com os inimigos comuns abaixo de um terço da vida.",
	"m1": "Defender gasta menos 40 % de aprumo.",
	"m5": "Um golpe mortal deixa-te de pé. Volta a servir dois minutos e meio depois.",
	"c4": "O Pesado lança três línguas de fogo para a frente.",
	"mare": "Nadas 50 % mais depressa.",
	"gume": "Mais 8 % de dano para sempre.",
	"claustro": "O frasco cura mais 35 %.",
	"vao": "Saltas mais alto e mais longe.",
	"prumo": "O Pesado sai 8 % mais depressa.",
	"lanterna": "Os poderes voltam 12 % mais depressa.",
	"c1": "O frasco cura mais 50 %.",
	"c3": "O fulgor enche 25 % mais depressa.",
	"c5": "Os poderes põem a arder quem atingem.",
	"v1": "Os poderes de uma gema descansam 20 % menos.",
	"v2": "O laço entre arma e poder dura o dobro do tempo.",
	"v3": "Cada pancada que acerta adianta os poderes meio segundo.",
	"v5": "Os poderes de duas e três gemas descansam 25 % menos."}

static var _t := {}


static func t(tabela: String) -> Variant:
	if _t.is_empty():
		_t = JSON.parse_string(FileAccess.get_file_as_string("res://data/regras.json"))
	return _t[tabela]


# ---------- Peças ----------

static func casa(i: Dictionary) -> String:
	var s: String = t("tipos")[i.t].s
	return s if s != "arma" else "seg" if i.t in ArmasLivres.LISTA else "arma"


static func cor(i: Dictionary) -> Color:
	return Color(t("raridades")[int(i.r)].cor)


static func raridade(i: Dictionary) -> String:
	return t("raridades")[int(i.r)].nome


## Uma peça à sorte. nv: dureza da terra, 1 a 6. opcoes: min (raridade), sorte, casa, tipo.
static func gera(p: Partida, nv: int, opcoes := {}) -> Dictionary:
	nv = clampi(nv, 1, 6)
	var k := 1.0 + float(opcoes.get("sorte", 0.0)) + p.soma("sorte")
	var a := randf()
	var p3 := 0.007 * nv * k
	var p2 := p3 + (0.03 + 0.04 * nv) * k
	var p1 := p2 + (0.17 + 0.05 * nv) * k
	var r := maxi(int(opcoes.get("min", 0)), 3 if a < p3 else 2 if a < p2 else 1 if a < p1 else 0)
	var onde: String = opcoes.get("casa", ["arma", "seg", "seg", "peito", "peito", "elmo", "elmo", "amuleto"].pick_random())
	var tipo: String = opcoes.get("tipo", "")
	if tipo == "":
		tipo = t("iniciais")[p.heroi][0] if onde == "arma" else ArmasLivres.LISTA.filter(func(q: String) -> bool: return q != "vara" or p.conjura()).pick_random() if onde == "seg" else (POR_CASA[onde] as Array).pick_random()
	var i := {"id": p.senha(), "t": tipo, "r": r, "nv": nv, "x": []}
	var s: String = t("tipos")[tipo].s
	if s == "arma":
		if randf() < 0.7:
			i.f = ["leve", "longa", "pesada"].pick_random()
		if randf() < [0.25, 0.6, 0.85, 1.0][r]:
			i.l = (t("linhagens") as Dictionary).keys().pick_random()
		if randf() < [0.0, 0.05, 0.22, 0.5][r]:
			i.e = RUNAS.pick_random()
	var extras: Array = EXTRAS[s].duplicate()
	extras.shuffle()
	for n in range(1, r + 1):
		var e: Array = extras[n - 1]
		i.x.append([e[0], snappedf(float(e[1]) * randf_range(0.8, 1.3), 0.01)])
	i.n = "%s %s" % [t("tipos")[tipo].nome, (SOBRENOME[r] as Array).pick_random()]
	return i


static func tesouro(p: Partida, quem: String, nv := 5) -> Dictionary:
	var q: Dictionary = (t("tesouros")[quem] as Dictionary).duplicate(true)
	q.merge({"id": p.senha(), "nv": nv})
	# uma arma de ofício que não é a deste herói é forjada para a mão dele
	if t("tipos")[q.t].s == "arma" and q.t not in ArmasLivres.LISTA:
		q.t = t("iniciais")[p.heroi][0]
	return q


## Os números de uma peça, com raridade e nível.
static func valores(i: Dictionary) -> Dictionary:
	var b: Dictionary = t("tipos")[i.t]
	var r := int(i.r)
	var nv := int(i.get("nv", 1))
	var v := {}
	if b.s == "arma":
		v.dano = PESO_DANO * (r * 0.3 + (nv - 1) * 0.1)
		var f: Dictionary = t("feitios").get(i.get("f", ""), {})
		v.dano += PESO_DANO * float(f.get("dano", 0.0))
		if f.has("recuo"):
			v.recuo = float(f.recuo)
		if b.has("magia"):
			v.magia = float(b.magia) * (1.0 + r * 0.35)
		if b.has("critico"):
			v.critico = float(b.critico) * (1.0 + r * 0.35)
	elif b.s == "amuleto":
		for k: String in ["folego", "cura", "vida", "vel", "sorve", "sorte", "critico"]:
			if b.has(k):
				v[k] = float(b[k]) * (1.0 + r * 0.35)
		if b.has("luz"):
			v.magia = 0.10 * (1.0 + r * 0.35)
	else:
		v.vida = roundf(float(b.vida) * (1.0 + r * 0.35) + (nv - 1) * 2.0)
		v.defesa = float(b.defesa) * (1.0 + r * 0.2)
		for k: String in ["folego", "vel"]:
			if b.has(k):
				v[k] = float(b[k])
	for e: Array in i.get("x", []):
		var q := float(e[1]) * (PESO_DANO if e[0] == "dano" else 1.0)
		v[e[0]] = float(v.get(e[0], 0.0)) + q
	return v


static func escreve(k: String, v: float) -> String:
	return "%s %s%s" % [ROTULOS.get(k, k), "+" if v >= 0.0 else "", ("%d%%" % roundi(v * 100.0)) if k in EM_CEM else str(roundi(v))]


## Uma linha com tudo o que a peça dá.
static func resumo(i: Dictionary) -> String:
	var l := PackedStringArray()
	var v := valores(i)
	for k: String in v:
		if absf(float(v[k])) > 0.004:
			l.append(escreve(k, v[k]))
	if i.has("l"):
		l.append(t("linhagens")[i.l].nome)
	if i.has("e"):
		l.append(t("runas")[i.e][0])
	return ", ".join(l)


static func valor(i: Dictionary) -> int:
	return [5, 12, 32, 85][int(i.r)] + (int(i.get("nv", 1)) - 1) * 3 + (15 if i.has("e") else 0)


## Nota única, para dizer se uma peça é melhor do que a que se traz.
static func nota(i: Dictionary) -> float:
	if i.is_empty():
		return 0.0
	var v := valores(i)
	var n := 0.0
	var peso := {"dano": 90.0, "vida": 0.6, "defesa": 160.0, "folego": 0.25, "vel": 120.0, "critico": 110.0, "sorve": 3.0, "cura": 18.0, "recuo": 6.0, "magia": 70.0, "mal": 25.0, "sorte": 15.0}
	for k: String in v:
		n += float(v[k]) * float(peso.get(k, 0.0))
	return n + (8.0 if i.has("l") else 0.0) + (9.0 if i.has("e") else 0.0)


# ---------- Talentos ----------

static func diz_talento(id: String) -> String:
	return DIZ_AQUI.get(id, t("talentos")[id].diz)


## Cada ramo sobe por ordem: o segundo só depois do primeiro.
static func abre_talento(tenho: Array, id: String) -> bool:
	var n := int(id.substr(1))
	return id not in tenho and (n == 1 or id[0] + str(n - 1) in tenho)


## O que os talentos e as lições somam aos números; o resto lê-se com Partida.sabe().
const TALENTO_SOMA := {"l2": {"critico": 0.08}, "m3": {"defesa": 0.09, "vida": 15.0}, "c1": {"cura": 0.5}, "g1": {"mal": 0.35}}
const LICAO_SOMA := {"osso": {"vida": 25.0}, "palpebra": {"critico": 0.06}, "barro": {"defesa": 0.06}, "gume": {"dano": 0.08}, "claustro": {"cura": 0.35}, "folego": {"folego": 20.0}, "vento": {"vel": 0.06}}

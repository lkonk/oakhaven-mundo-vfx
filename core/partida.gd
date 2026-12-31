class_name Partida
extends RefCounted
## Os números de uma campanha e as suas regras, sem nós nem imagem.
## Quem a guarda em disco é o SaveManager; quem sabe se é ensaio é o GameState.

signal mudou(o_que: String)
signal aprendeu(i: int)
signal subiu_nivel(n: int)

## 2: mundo aberto. A versão 1 era a do cerco; WorldModeConfig.migra_partida traz essas partidas para aqui.
const VERSAO := 3
## Campos guardados. Um campo novo com valor por omissão não estraga partidas antigas.
const CAMPOS: Array[String] = ["heroi", "dificuldade", "dia", "fase", "relogio", "gente", "moedas", "ferro", "turfa", "xp", "pontos", "atributos", "arma", "poderes", "poder", "mao", "itens", "item", "amuletos", "postos", "obras", "arcas", "folhas", "fogueiras", "badalos", "colhidos", "caravana", "recado", "feitos", "limpos", "onde", "abatidos", "acabou", "azar", "corda", "vistos", "caidos", "salvos", "pao", "ervas", "mont", "bolsa", "eq", "outra", "lumes", "talentos", "licoes", "runas", "cron", "contas", "encomendas", "fundos", "bocas", "lia", "seq", "venda", "ciclo", "marcos", "chegados", "perdidas", "finais"]

var heroi := "brites"
var dificuldade := 1
var dia := 1
var fase := "dia"
var relogio := 0.0
## Quem vive na Portagem. Cresce com quem se salva; nunca é um prazo.
var gente := DadosCalcada.GENTE_INICIO
## A montaria: quem é (cavalo ou loba) e o fato que traz.
var mont := {"quem": "cavalo", "fato": 0, "loba": false, "bardas": [], "toca": 0}
var moedas := 15
var ferro := 0
var turfa := 5
var xp := 0
var pontos := 0
## Pontos gastos em cada atributo. A base é do ofício (CharacterClassData).
var atributos := {"vigor": 0, "folego": 0, "resistencia": 0, "forca": 0, "fe": 0}
var arma := 0
var poderes: Array = [0, 12, 15, 19]
## Os quatro que se trocam em luta, sem abrir o menu.
var mao: Array = [0, 12, 15, 19]
var poder := 0
## Consumíveis de quem não conjura: id -> quantos, e qual está à mão.
var itens := {}
var item := 0
var amuletos: Array = []
var postos: Array = []
var obras := {}
var arcas: Array = []
var folhas: Array = []
var fogueiras: Array = ["portagem"]
var badalos: Array = []
var colhidos: Array = []
var caravana := {} # {i, feita}
var recado := {} # {i, n, feito}
var feitos := 0
var limpos := {} # lugar -> descanso (ciclo) em que foi limpo
var onde := "portagem"
var abatidos := 0
var acabou := false
var azar := 0
var corda := 0
var vistos: Array = ["portagem"] # lugares com nome no mapa


## Senhores e veteranos vencidos, como "lugar:quem". Não voltam.
var caidos: Array = []
var salvos: Array = [] # lugares de onde já se trouxe a gente presa
var pao := 1
var ervas := 1
## Quantas vezes se descansou: a cada descanso o mundo volta a encher-se.
var ciclo := 1
var marcos: Array = [] # fogos da calçada acesos: ficam acesos
var chegados := 0 # grupos de viajantes que já bateram à porta
var perdidas := {} # {x, z, n}: as moedas que ficaram onde se caiu
var finais: Array = [] # os fins que esta campanha já viu
## Peças: as guardadas, as vestidas (por casa) e se a que está na mão é a segunda arma.
var bolsa: Array = []
var eq := {}
var outra := false
var lumes := 0 # por gastar em talentos
var talentos: Array = []
var licoes: Array = [] # dos treze colégios
var runas := {"fogo": 0, "gelo": 0, "veneno": 0, "sangue": 0}
## Histórias: em que passo vai cada uma, o que já se fez nesse passo, o que se decidiu e a que se segue no mapa.
var cron := {"i": {}, "n": {}, "feito": {}, "segue": ""}
## Contagens de tudo o que se faz, para as encomendas.
var contas := {}
var encomendas := {} # id -> {de, paga}
var fundos: Array = [] # masmorras vencidas
var bocas: Array = [] # entradas já vistas
var lia: Array = [] # mestres que já contaram o que sabem da Lia
var seq := 0
var venda := {} # o que a loja tem hoje

## Lumes devolvidos ao abrir uma partida antiga; não se grava.
var voltaram := 0

var _soma := {}


func caiu_senhor(lugar: String, quem: String) -> bool:
	return lugar + ":" + quem in caidos or quem in badalos


## Um lugar tem nome no mapa depois de lá se ter posto o pé.
func viu(lugar: String) -> bool:
	return lugar in vistos or lugar in fogueiras or limpos.has(lugar)


func obra(id: String) -> int:
	return int(obras.get(id, 0))


func tem(amuleto: String) -> bool:
	return amuleto in postos


func nivel() -> int:
	return DadosCalcada.nivel(xp)


## Já não se guarda nada aqui: o bando deste lugar caiu desde o último descanso.
## Já se acendeu a fogueira da chegada (ou é uma partida que não começou lá)?
func acendeu_chegada() -> bool:
	return "desembarque" in fogueiras


func calado(lugar: String) -> bool:
	return int(limpos.get(lugar, 0)) == ciclo


## Um atributo passado a número pela conta dele.
func _vale(id: String) -> float:
	var c: Array = DadosCalcada.CONTA[id]
	return float(c[0]) + float(c[1]) * SkillTree.atributo(self, id)


func vida_max() -> float:
	return _vale("vigor") + soma("vida")


func folego_max() -> float:
	return _vale("folego") + soma("folego")


func aprumo_max() -> float:
	return _vale("resistencia") + soma("aprumo")


## Parte do dano que não passa, de 0 a 0,65.
func defesa() -> float:
	return clampf(soma("defesa") + 0.01 * (SkillTree.atributo(self, "resistencia") - 7), 0.0, 0.65)


func forca() -> float:
	return _vale("forca") * (1.0 + 0.12 * arma) * maxf(1.0 + soma("dano"), 0.6)


func fe() -> float:
	return _vale("fe") * (1.0 + soma("magia"))


func frascos_max() -> int:
	return 3 + obra("frasco")


# ---------- Peças e talentos ----------

func senha() -> int:
	seq += 1
	return seq


## A peça que está na mão, ou nada se for a do começo.
func na_mao() -> Dictionary:
	return eq.get("seg" if outra else "arma", {})


func linhagem() -> String:
	return na_mao().get("l", "")


## O que as peças vestidas, a arma na mão, os talentos e as lições somam a um número.
func soma(k: String) -> float:
	if _soma.is_empty():
		_soma = {"feita": 1.0}
		for c: String in eq:
			if (eq[c] as Dictionary).is_empty() or c == ("arma" if outra else "seg"):
				continue
			_junta(RegrasCalcada.valores(eq[c]))
		for q: String in talentos:
			var n := SkillTree.no(heroi, q)
			if n:
				_junta(n.soma)
		for q: String in licoes:
			_junta(RegrasCalcada.LICAO_SOMA.get(q, {}))
		_soma.defesa = clampf(float(_soma.get("defesa", 0.0)), 0.0, 0.6)
		_soma.vel = clampf(float(_soma.get("vel", 0.0)), -0.15, 0.25)
	return float(_soma.get(k, 0.0))


func _junta(v: Dictionary) -> void:
	for k: String in v:
		_soma[k] = float(_soma.get(k, 0.0)) + float(v[k])


func acerta_soma() -> void:
	_soma = {}
	mudou.emit("pecas")


## Um talento ou uma lição que muda uma regra, e não só um número.
func sabe(id: String) -> bool:
	return id in licoes or id in talentos and SkillTree.no(heroi, id) != null


## Guarda uma peça. Se a bolsa estiver cheia, a pior das comuns vende-se sozinha.
func guarda(i: Dictionary) -> void:
	bolsa.append(i)
	if bolsa.size() > RegrasCalcada.BOLSA:
		var pior: Dictionary = bolsa.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if RegrasCalcada.nota(a) <= RegrasCalcada.nota(b) else b)
		vende(pior)
	mudou.emit("bolsa")


func vende(i: Dictionary) -> int:
	var v := RegrasCalcada.valor(i)
	bolsa.erase(i)
	ganha("moedas", v)
	return v


## Melhor do que a que se traz nessa casa?
func e_melhor(i: Dictionary) -> bool:
	return RegrasCalcada.nota(i) > RegrasCalcada.nota(eq.get(RegrasCalcada.casa(i), {})) + 0.5


func veste(i: Dictionary) -> void:
	var c := RegrasCalcada.casa(i)
	var antes: Dictionary = eq.get(c, {})
	bolsa.erase(i)
	if not antes.is_empty():
		bolsa.append(antes)
	eq[c] = i
	acerta_soma()


## As duas armas com que cada herói sai de casa.
func acerta_pecas() -> void:
	for c: String in ["seg", "arma"]:
		if not eq.has(c):
			_equipa(c)
	_soma = {}


## Põe na casa `c` a peça inicial do ofício.
func _equipa(c: String) -> void:
	var q: Array = CharacterClassData.de(heroi).equipamento[c]
	eq[c] = {"id": senha(), "t": q[0], "r": 0, "nv": 1, "x": [], "n": q[1]}


## Conta uma coisa feita: abater, colher, aparar, limpar. As encomendas leem daqui.
func conta(o_que: String, n := 1) -> void:
	contas[o_que] = int(contas.get(o_que, 0)) + n
	mudou.emit("contas")


func encomenda_n(id: String) -> int:
	if not encomendas.has(id):
		return 0
	var e: Dictionary = RegrasCalcada.t("encomendas")[id]
	return mini(int(contas.get(e.conta, 0)) - int(encomendas[id].de), int(e.n))


func decidiu(o_que: String) -> Variant:
	return cron.feito.get(o_que, null)


func preco_arma() -> Dictionary:
	var k := 0.5 if obra("ferraria") else 1.0
	return {"ferro": int(ceil((2 + arma * 2) * k)), "moedas": int(ceil((20 + arma * 22) * k))}


func ganha(o_que: String, n: int) -> void:
	match o_que:
		"moedas":
			moedas += n * (2 if tem("moeda") and n > 0 else 1)
		"ferro":
			ferro += n
			if n > 0:
				anda_recado("ferro", "", n)
		"turfa":
			turfa += n
		"pao":
			pao = maxi(pao + n, 0)
		"ervas":
			ervas = maxi(ervas + n, 0)
		"gente":
			gente = maxi(gente + n, 0)
		"xp":
			var antes := nivel()
			xp += int(n * float(DadosCalcada.DIFICULDADES[dificuldade].xp))
			var agora := nivel()
			if agora > antes:
				pontos += agora - antes
				lumes += agora - antes
				subiu_nivel.emit(agora)
				aprende_de("nivel", agora)
				for i in PowersRegistry.tecnicas(heroi, agora):
					aprende(i)
	mudou.emit(o_que)


## Quem não conjura não aprende feitiços: as habilidades do ofício vêm-lhe com o nível.
func aprende(i: int) -> bool:
	if i in poderes or not PowersRegistry.serve(i, heroi):
		return false
	poderes.append(i)
	if mao.size() < PowersRegistry.NA_MAO:
		mao.append(i)
	mudou.emit("poderes")
	aprendeu.emit(i)
	return true


## Aprende tudo o que esta via já dá: aprende_de("fogueira", "nau"), aprende_de("folha", 5).
func aprende_de(via: String, qual: Variant) -> Array[int]:
	var l: Array[int] = []
	for i in PowersRegistry.aprende_de(via, qual):
		if aprende(i):
			l.append(i)
	return l


## Põe um poder na mão, no lugar do que está em uso. Se já lá está, só passa a ser o de uso.
func empunha(i: int) -> void:
	if i not in poderes or not cabe_na_mao(i) or not conjura():
		return
	if i not in mao:
		if mao.size() < PowersRegistry.NA_MAO:
			mao.append(i)
		else:
			mao[maxi(mao.find(poder), 0)] = i
	poder = i
	mudou.emit("poderes")


## Nas quatro casas entram feitiços e, para quem conjura também, as habilidades do ofício.
func cabe_na_mao(i: int) -> bool:
	return PowersRegistry.tipo(i) in ["feitico", "tecnica"] and PowersRegistry.serve(i, heroi)


## Partidas de antes dos 43 poderes: dá o que já deviam ter e arruma a mão.
func acerta_poderes() -> void:
	for i in PowersRegistry.tecnicas(heroi, nivel()):
		if i not in poderes:
			poderes.append(i)
	if not conjura(): # os feitiços que tivesse ficam escritos, mas não se usam
		mao = range(PowersRegistry.TOTAL).filter(func(i: int) -> bool: return i in poderes and PowersRegistry.tipo(i) == "tecnica" and PowersRegistry.serve(i, heroi))
		poder = mao[0]
		return
	for i in PowersRegistry.LISTA.size():
		var v: Variant = PowersRegistry.LISTA[i].vem
		var tem_ja := false
		if v is String:
			tem_ja = v == "inicio"
		else:
			match v[0]:
				"nivel": tem_ja = nivel() >= int(v[1])
				"folha": tem_ja = folhas.size() >= int(v[1])
				"fogueira": tem_ja = v[1] in fogueiras
				"senhor": tem_ja = v[1] in badalos
		if tem_ja and i not in poderes:
			poderes.append(i)
	mao = mao.filter(func(i: int) -> bool: return i in poderes and cabe_na_mao(i))
	for i: int in poderes:
		if mao.size() < PowersRegistry.NA_MAO and i not in mao and PowersRegistry.tipo(i) == "feitico":
			mao.append(i)
	if poder not in mao:
		poder = mao[0]


## Verdadeiro se o herói pode lançar feitiços.
func conjura() -> bool:
	return CharacterClassData.de(heroi).can_use_magic


## Partida nova: a mão, os consumíveis e o equipamento com que a classe começa.
func veste_classe() -> void:
	var c := CharacterClassData.de(heroi)
	for casa: String in c.equipamento:
		if not eq.has(casa):
			_equipa(casa)
	_soma = {}
	mao = c.mao_inicial.map(func(id: StringName) -> int: return PowersRegistry.indice(id))
	itens = c.itens.duplicate()
	poderes = poderes.filter(func(i: int) -> bool: return PowersRegistry.serve(i, heroi))
	acerta_poderes()


## Um poder que ainda não se tem, dos que só vêm das arcas.
func poder_novo() -> int:
	if not conjura():
		return -1
	for i in PowersRegistry.aprende_de("arca", null):
		if i not in poderes:
			return i
	return -1


func ganha_amuleto(id := "") -> String:
	if id == "":
		var l := DadosCalcada.AMULETOS.keys().filter(func(k: String) -> bool: return k not in amuletos and k != "lia")
		if l.is_empty():
			return ""
		id = l.pick_random()
	if id in amuletos:
		return ""
	amuletos.append(id)
	if postos.size() < 2:
		postos.append(id)
	mudou.emit("amuletos")
	return id


func anda_recado(tipo: String, alvo := "", n := 1) -> void:
	if recado.is_empty() or recado.get("feito", false):
		return
	var r := DadosCalcada.RECADOS[int(recado.i)]
	if r.tipo != tipo or (r.alvo != "" and r.alvo != alvo):
		return
	recado.n = int(recado.n) + n
	if int(recado.n) >= int(r.n):
		recado.feito = true
	mudou.emit("recado")


# ---------- Ida e volta ----------

func para_dicionario() -> Dictionary:
	var d := {"versao": VERSAO}
	for c in CAMPOS:
		var v: Variant = get(c)
		d[c] = v.duplicate(true) if v is Array or v is Dictionary else v
	return d


## Devolve null se o dicionário não for de uma partida que se saiba ler.
static func de_dicionario(d: Dictionary) -> Partida:
	if int(d.get("versao", 0)) < 1 or int(d.get("versao", 0)) > VERSAO or not DadosCalcada.HEROIS.has(d.get("heroi", "")):
		return null
	if int(d.versao) < 2:
		d = WorldModeConfig.migra_partida(d)
	if int(d.versao) < 3:
		d = WorldModeConfig.migra_mapa(d)
	var p := Partida.new()
	for c in CAMPOS:
		if d.has(c):
			p._poe(c, d[c])
	if d.has("atributos") and not (d.atributos as Dictionary).has("resistencia"):
		p.atributos.resistencia = int(p.atributos.get("folego", 0)) # antes, o fôlego dava também aprumo
	p.voltaram = SkillTree.acerta(p)
	p.acerta_poderes()
	p.acerta_pecas()
	return p


## O JSON devolve tudo em vírgula flutuante: cada campo volta ao seu tipo.
func _poe(c: String, v: Variant) -> void:
	var tenho: Variant = get(c)
	match typeof(tenho):
		TYPE_INT:
			set(c, int(v))
		TYPE_FLOAT:
			set(c, float(v))
		TYPE_ARRAY:
			set(c, (v as Array).map(func(x: Variant) -> Variant: return int(x) if x is float else x) if v is Array else tenho)
		_:
			if typeof(v) == typeof(tenho):
				set(c, v.duplicate(true) if v is Dictionary else v)

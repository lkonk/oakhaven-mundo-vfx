class_name Partida
extends RefCounted
## Os números de uma campanha e as suas regras, sem nós nem imagem.
## Quem a guarda em disco é o SaveManager; quem sabe se é ensaio é o GameState.

signal mudou(o_que: String)
signal aprendeu(i: int)
signal subiu_nivel(n: int)

const VERSAO := 1
## Campos guardados. Um campo novo com valor por omissão não estraga partidas antigas.
const CAMPOS: Array[String] = ["heroi", "dificuldade", "dia", "fase", "relogio", "gente", "portao", "moedas", "ferro", "turfa", "xp", "pontos", "atributos", "arma", "poderes", "poder", "mao", "amuletos", "postos", "obras", "arcas", "folhas", "fogueiras", "badalos", "colhidos", "caravana", "recado", "feitos", "limpos", "onde", "abatidos", "acabou", "azar", "corda", "vistos", "caidos", "salvos", "pao", "ervas", "livre", "mont"]

var heroi := "brites"
var dificuldade := 1
var dia := 1
var fase := "dia"
var relogio := 0.0
var gente := DadosCalcada.GENTE_INICIO
var portao := 300.0
## A montaria: quem é (cavalo ou loba) e o fato que traz.
var mont := {"quem": "cavalo", "fato": 0, "loba": false}
var moedas := 15
var ferro := 0
var turfa := 5
var xp := 0
var pontos := 0
var atributos := {"vigor": 0, "folego": 0, "forca": 0, "fe": 0}
var arma := 0
var poderes: Array = [0, 12, 15, 19]
## Os quatro que se trocam em luta, sem abrir o menu.
var mao: Array = [0, 12, 15, 19]
var poder := 0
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
var limpos := {} # lugar -> dia em que foi limpo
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
## Depois da sétima noite o mundo continua aberto.
var livre := false


func caiu_senhor(lugar: String, quem: String) -> bool:
	return lugar + ":" + quem in caidos or quem in badalos


## Um lugar tem nome no mapa depois de lá se ter posto o pé.
func viu(lugar: String) -> bool:
	return lugar in vistos or lugar in fogueiras or limpos.has(lugar)


func obra(id: String) -> int:
	return int(obras.get(id, 0))


func tem(amuleto: String) -> bool:
	return amuleto in postos


func portao_max() -> float:
	return 300.0 + 120.0 * obra("grade")


func nivel() -> int:
	return DadosCalcada.nivel(xp)


func vida_max() -> float:
	return DadosCalcada.HEROIS[heroi].vida + 9.0 * int(atributos.vigor)


func folego_max() -> float:
	return DadosCalcada.HEROIS[heroi].folego + 7.0 * int(atributos.folego)


func aprumo_max() -> float:
	return 60.0 + 5.0 * int(atributos.folego)


func forca() -> float:
	return (1.0 + 0.05 * int(atributos.forca)) * (1.0 + 0.12 * arma)


func fe() -> float:
	return 1.0 + 0.08 * int(atributos.fe)


func frascos_max() -> int:
	return 3 + obra("frasco")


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
				subiu_nivel.emit(agora)
				aprende_de("nivel", agora)
	mudou.emit(o_que)


func aprende(i: int) -> bool:
	if i in poderes:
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
	if i not in poderes:
		return
	if i not in mao:
		if mao.size() < PowersRegistry.NA_MAO:
			mao.append(i)
		else:
			mao[maxi(mao.find(poder), 0)] = i
	poder = i
	mudou.emit("poderes")


## Partidas de antes dos 43 poderes: dá o que já deviam ter e arruma a mão.
func acerta_poderes() -> void:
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
	mao = mao.filter(func(i: int) -> bool: return i in poderes)
	for i: int in poderes:
		if mao.size() < PowersRegistry.NA_MAO and i not in mao:
			mao.append(i)
	if poder not in mao:
		poder = mao[0]


## Um poder que ainda não se tem, dos que só vêm das arcas.
func poder_novo() -> int:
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
	var p := Partida.new()
	for c in CAMPOS:
		if d.has(c):
			p._poe(c, d[c])
	p.acerta_poderes()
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

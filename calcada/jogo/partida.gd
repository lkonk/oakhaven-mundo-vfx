class_name Partida
extends RefCounted
## O estado de uma partida, sem nós nem imagem. Grava-se com cópia de segurança.
## Num ensaio (`treino`) nada se escreve no disco.

signal mudou(o_que: String)
signal subiu_nivel(n: int)

const VERSAO := 1
const PASTA := "user://"
const NOME := "calcada_partida.json"
## Campos guardados. Um campo novo com valor por omissão não estraga partidas antigas.
const CAMPOS: Array[String] = ["heroi", "dificuldade", "dia", "fase", "relogio", "gente", "portao", "moedas", "ferro", "turfa", "xp", "pontos", "atributos", "arma", "poderes", "poder", "amuletos", "postos", "obras", "arcas", "folhas", "fogueiras", "badalos", "colhidos", "caravana", "recado", "feitos", "limpos", "onde", "abatidos", "acabou", "azar", "corda"]

var treino := false
var heroi := "brites"
var dificuldade := 1
var dia := 1
var fase := "dia"
var relogio := 0.0
var gente := DadosCalcada.GENTE_INICIO
var portao := 300.0
var moedas := 15
var ferro := 0
var turfa := 5
var xp := 0
var pontos := 0
var atributos := {"vigor": 0, "folego": 0, "forca": 0, "fe": 0}
var arma := 0
var poderes: Array = [0]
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
		"gente":
			gente = maxi(gente + n, 0)
		"xp":
			var antes := nivel()
			xp += int(n * float(DadosCalcada.DIFICULDADES[dificuldade].xp))
			var agora := nivel()
			if agora > antes:
				pontos += agora - antes
				for i in DadosCalcada.PODERES.size():
					if int(DadosCalcada.PODERES[i].get("nivel", 99)) <= agora and i not in poderes:
						poderes.append(i)
				subiu_nivel.emit(agora)
	mudou.emit(o_que)


func aprende(i: int) -> bool:
	if i in poderes:
		return false
	poderes.append(i)
	mudou.emit("poderes")
	return true


## Um poder que ainda não se tem, dos que só vêm das arcas.
func poder_novo() -> int:
	for i in DadosCalcada.PODERES.size():
		if not DadosCalcada.PODERES[i].has("nivel") and i not in poderes:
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


# ---------- Disco ----------

static func existe() -> bool:
	return FileAccess.file_exists(PASTA + NOME) or FileAccess.file_exists(PASTA + NOME + ".bak")


## Escreve num ficheiro à parte, confere, guarda a anterior e só então troca.
func grava() -> bool:
	if treino:
		return false
	var d := {"versao": VERSAO}
	for c in CAMPOS:
		d[c] = get(c)
	var texto := JSON.stringify(d)
	var f := FileAccess.open(PASTA + NOME + ".novo", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(texto)
	f.close()
	if FileAccess.get_file_as_string(PASTA + NOME + ".novo") != texto:
		return false
	var p := DirAccess.open(PASTA)
	if p.file_exists(NOME):
		if p.file_exists(NOME + ".bak"):
			p.remove(NOME + ".bak")
		p.rename(NOME, NOME + ".bak")
	return p.rename(NOME + ".novo", NOME) == OK


static func le() -> Partida:
	for n: String in [NOME, NOME + ".bak"]:
		if not FileAccess.file_exists(PASTA + n):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(PASTA + n)) != OK or not j.data is Dictionary:
			continue
		var d: Dictionary = j.data
		if int(d.get("versao", 0)) > VERSAO or not DadosCalcada.HEROIS.has(d.get("heroi", "")):
			continue
		var p := Partida.new()
		for c in CAMPOS:
			if d.has(c):
				p._poe(c, d[c])
		return p
	return null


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
				set(c, v)


static func apaga() -> void:
	var p := DirAccess.open(PASTA)
	for n: String in [NOME, NOME + ".bak", NOME + ".novo"]:
		if p.file_exists(n):
			p.remove(n)

class_name LugaresCalcada
extends RefCounted
## O que existe em cada lugar do mapa. `marca` reserva e aplana o chão; `ergue` põe as peças.
## Construções repetidas vão em MultiMesh, por quadrados, e partilham a mesma forma de colisão.

## Construções cozidas por ferramentas/alvenaria.gd: uma malha e um material cada.
const MOD := "res://data/malhas/%s.res"

## Peças encostadas alternam isto em altura, para os topos não ficarem no mesmo plano e tremerem.
const DESACERTO := 0.025

## bando: [espécie, x, z]. arcas: [x, z, prémio]. fogueira: onde se descansa e para onde se viaja.
const LISTA: Array[Dictionary] = [
	{"id": "portagem", "nome": "Portagem", "frase": "Enquanto houver lume, há cidade.", "em": Vector2(0, 60), "raio": 60.0, "fogueira": Vector2(-5, 66), "bando": [], "arcas": []},
	{"id": "calcada", "nome": "A Calçada", "frase": "Cinco fogos. O mar respeita-os.", "em": Vector2(0, 250), "raio": 34.0, "bando": [], "arcas": [[0, 421, "fulgor"]]},
	{"id": "cruz", "nome": "Cruz dos Enforcados", "frase": "Os quatro caminhos têm testemunhas.", "em": Vector2(122, -94), "raio": 30.0, "fogueira": Vector2(114, -88), "bando": [["afogado", 128, -106], ["afogado", 134, -98], ["rastejo", 124, -112]], "arcas": [[130, -117, "ferro"]]},
	{"id": "moinho", "nome": "Moinho do Cego", "frase": "Mói de noite, sem vento e sem grão.", "em": Vector2(252, 34), "raio": 34.0, "fogueira": Vector2(240, 26), "bando": [["afogado", 262, 42], ["lanceiro", 268, 30], ["rastejo", 256, 56], ["afogado", 246, 52]], "arcas": [[266, 48, "pocao"]]},
	{"id": "lancas", "nome": "Campo das Lanças", "frase": "Ninguém veio buscar os que ficaram.", "em": Vector2(286, 112), "raio": 42.0, "bando": [["lanceiro", 290, 112], ["lanceiro", 300, 100], ["casco", 296, 124], ["afogado", 276, 126]], "arcas": [[306, 122, "arma"]]},
	{"id": "abadia", "nome": "Abadia de Santa Cinza", "frase": "O abade reza virado para a parede.", "em": Vector2(300, -322), "raio": 46.0, "fogueira": Vector2(282, -286), "bando": [["vulto", 292, -308], ["vulto", 310, -304], ["afogado", 286, -314]], "arcas": [[318, -338, "poder"], [284, -340, "ferro"]], "senhor": ["abade", 300, -334]},
	{"id": "torre", "nome": "Torre do Alcaide", "frase": "Fechou as portas à própria gente.", "em": Vector2(-30, -384), "raio": 48.0, "fogueira": Vector2(-22, -322), "bando": [["lanceiro", -36, -350], ["lanceiro", -24, -350], ["casco", -14, -366], ["afogado", -46, -364]], "arcas": [[-52, -376, "poder"], [-8, -380, "ferro"]], "senhor": ["alcaide", -30, -368]},
	{"id": "breu", "nome": "Clareira do Breu", "frase": "As árvores dão-lhe passagem.", "em": Vector2(-368, -98), "raio": 40.0, "fogueira": Vector2(-340, -60), "bando": [["rastejo", -358, -88], ["rastejo", -376, -90], ["vulto", -380, -108]], "arcas": [[-384, -112, "poder"]], "senhor": ["mae", -370, -100]},
	{"id": "dentes", "nome": "Círculo dos Dentes", "frase": "Contam-se doze. À volta, treze.", "em": Vector2(-300, 70), "raio": 32.0, "fogueira": Vector2(-313, 33), "bando": [["vulto", -300, 74], ["afogado", -290, 82], ["afogado", -312, 80]], "arcas": [[-300, 71, "fulgor"]]},
	{"id": "nau", "nome": "Nau Santa Bárbara", "frase": "Encalhou num mar que ainda não existia.", "em": Vector2(-232, 300), "raio": 38.0, "fogueira": Vector2(-206, 290), "bando": [["afogado", -222, 298], ["afogado", -228, 288], ["casco", -238, 290], ["sineiro", -226, 304]], "arcas": [[-224, 310, "arma"], [-240, 292, "pocao"]]},
	{"id": "ermida", "nome": "Ermida do Paul", "frase": "A água já chega ao altar.", "em": Vector2(222, 304), "raio": 34.0, "fogueira": Vector2(210, 292), "bando": [["afogado", 226, 296], ["sineiro", 230, 304], ["vulto", 218, 314]], "arcas": [[234, 312, "poder"]]},
	{"id": "ponte", "nome": "Ponte Velha", "frase": "Três arcos e um credor.", "em": Vector2(-151, -62), "raio": 26.0, "bando": [["afogado", -158, -58], ["lanceiro", -150, -66]], "arcas": [[-160, -78, "ferro"]]},
	{"id": "aldeia", "nome": "Aldeia Queimada", "frase": "As mesas continuam postas.", "em": Vector2(20, -205), "raio": 40.0, "fogueira": Vector2(12, -190), "bando": [["afogado", 36, -214], ["afogado", 10, -218], ["rastejo", 30, -196], ["rastejo", -4, -208]], "arcas": [[42, -204, "pocao"], [-10, -222, "ferro"]]},
]

## As folhas do Livro Afogado: [x, z, título, texto].
const FOLHAS: Array[Array] = [
	[9, 74, "Folha 1. A portagem", "Paga-se à entrada em turfa e verdade. A turfa guarda-se. A verdade escreve-se aqui."],
	[2.6, 212, "Folha 2. Os fogos", "O mar não teme a pedra. Teme que alguém fique acordado."],
	[118, -100, "Folha 3. Os enforcados", "Disseram que ouviam cantar debaixo da água. Enforcámo-los por mentir. Era verdade."],
	[244, 40, "Folha 4. O moleiro", "Uma mestra veio pedir farinha para um círculo. Levava uma menina pela mão, a Lia."],
	[-296, 78, "Folha 5. O círculo", "Ausenda contou doze pedras e pôs-se ela a décima terceira. A menina esperou de fora."],
	[-216, 286, "Folha 6. A nau", "Vínhamos por terra. Acordámos no mar. O mar tinha vindo buscar alguém."],
	[216, 300, "Folha 7. A ermida", "Lia caiu ao poço na noite do círculo. A mãe canta-lhe o nome para ela achar o caminho."],
	[290, -298, "Folha 8. O abade", "Pediram-me que tocasse o sino para calar o canto. Emparedei-me para não o ouvir."],
	[-16, -330, "Folha 9. O alcaide", "Deixei a calçada às escuras uma única noite. Foi essa que subiram."],
	[-340, -72, "Folha 10. O breu", "Quem canta não quer matar ninguém. Quer que lhe devolvam a filha. Traz com ela quem encontra."],
]

var mapa: TerrainGenerator
var obras: Array[Dictionary] = [] # {m, t, solido}
var luzes: Array[Vector3] = []
var fogos: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _formas := {}
var _caixas := {}
var _malhas := {}


## Primeira volta: escolhe os sítios e aplana o chão. Antes de o terreno nascer.
func marca(m: TerrainGenerator) -> void:
	mapa = m
	_rng.seed = 77
	_cidade()
	_calcada()
	_norte()
	_oeste()
	_leste()
	_paul()
	for l in LISTA:
		if l.has("fogueira") and l.id != "portagem":
			mapa.assenta(l.fogueira.x, l.fogueira.y, 2.4)
		for a: Array in l.arcas:
			if l.id not in ["calcada", "nau"]:
				mapa.assenta(a[0], a[1], 1.0, mapa.altura(a[0], a[1]))
			mapa.reserva(a[0], a[1], 2.2)
		for b: Array in l.bando:
			mapa.reserva(b[1], b[2], 3.0)
		if l.has("senhor"):
			mapa.reserva(l.senhor[1], l.senhor[2], 9.0)
	for f in FOLHAS:
		mapa.reserva(f[0], f[1], 1.8)
	mapa.acerta_estradas()
	for o in obras:
		_pega_chao(o)


## Um modelo ou peça. `raio` > 0 aplana o chão por baixo.
func _poe(nome: String, x: float, z: float, giro := 0.0, tam := 1.0, raio := 0.0, sobe := 0.0, solido := true, tomba := Vector2.ZERO) -> void:
	if raio > 0.0:
		mapa.assenta(x, z, raio)
	obras.append({"m": nome, "x": x, "z": z, "g": giro, "s": tam, "sobe": sobe, "solido": solido, "tomba": tomba})


## Peças com vão por onde se passa: só os pés escurecem o chão. [x, z, meia largura, meio fundo]
const PES := {
	"portao_fortaleza": [[-4.9, 0.0, 2.3, 2.9], [4.9, 0.0, 2.3, 2.9]],
	"arco": [[-2.2, 0.0, 0.5, 0.56], [2.2, 0.0, 0.5, 0.56]],
	"arco_partido": [[-2.2, 0.0, 0.5, 0.56], [2.2, 0.0, 0.5, 0.56]],
}
## Peças leves que se deitam com a inclinação do chão. As outras ficam direitas e assentam no canto mais baixo.
const DEITAM: Array[String] = ["cerca", "carroca", "pipas", "campa", "campa_cruz", "tenda", "banca", "parapeito", "plinto"]


## Diz ao relevo onde a peça assenta, para o chão escurecer à volta dela e a erva não lhe entrar dentro.
func _pega_chao(o: Dictionary) -> void:
	if not o.solido:
		return
	var c := _caixa(o.m)
	var g: float = o.g
	var s: float = o.s
	for q: Array in PES.get(o.m, [[c.position.x + c.size.x * 0.5, c.position.z + c.size.z * 0.5, c.size.x * 0.5, c.size.z * 0.5]]):
		var x: float = o.x + (q[0] * cos(g) + q[1] * sin(g)) * s
		var z: float = o.z + (q[1] * cos(g) - q[0] * sin(g)) * s
		mapa.planta(x, z, g, Vector2(q[2], q[3]) * s)


## Caixa da peça ao nível do chão, sem beirais nem ameias que saiam por cima.
func _caixa(nome: String) -> AABB:
	if not _caixas.has(nome):
		var m := _malha(nome)
		var c := m.get_aabb()
		var b := AABB()
		var ha := false
		for v in m.get_faces():
			if v.y < c.position.y + minf(1.2, c.size.y * 0.5):
				b = b.expand(v) if ha else AABB(v, Vector3.ZERO)
				ha = true
		_caixas[nome] = b if ha else c
	return _caixas[nome]


func _cidade() -> void:
	var c := TerrainGenerator.CIDADE
	mapa.assenta(c.x, c.y, TerrainGenerator.RAIO_CIDADE + 3.0, TerrainGenerator.ALTO_CIDADE)
	# muralha: 26 panos, com portões a norte e a sul
	var r := 62.0
	var n := 28
	for i in n:
		var a := TAU * i / n
		var x := c.x + sin(a) * r
		var z := c.y + cos(a) * r
		if i == 0 or i == n / 2:
			_poe("portao_fortaleza", x, z, a + PI)
			for s: float in [-9.4, 9.4]:
				_poe("torre_vigia", x + s, z - cos(a) * 0.6, 0.0)
		else:
			_poe("muralha", x, z, a + PI, 1.0, 0.0, -DESACERTO * (i % 2))
			if i % 4 == 2:
				_poe("torre_vigia", c.x + sin(a + PI / n) * r, c.y + cos(a + PI / n) * r, a)
	_poe("capela", -27, 57, -PI * 0.5, 1.25)
	_poe("poco_vila", 7.5, 53, 0.4)
	_poe("altar_cinzas", -8.5, 52, 0.7)
	_poe("forja", 24, 74, -PI * 0.5)
	# casas: ruas em anel, frentes para a praça
	for q: Array in [[-13, 32, 0.0], [13, 31, 0.1], [-24, 28, 0.25], [24, 29, -0.3], [-14, 88, PI], [14, 89, PI - 0.1], [-25, 82, 2.7], [27, 88, -2.7], [33, 44, -1.2], [36, 58, -1.57], [-38, 37, 0.9], [-42, 74, 2.0], [-34, 90, 2.5], [40, 71, -1.7], [-12, 18, 0.0], [12.5, 17, 0.05], [-13, 103, PI + 0.05], [12.8, 104, PI], [31, 18.5, -0.5], [-31, 17, 0.55], [45, 47, -1.3], [-46, 52, 1.5], [36, 101, -2.4], [-47, 62.5, 1.6]]:
		_poe("casa_enxaimel", q[0], q[1], float(q[2]) + PI, _rng.randf_range(0.92, 1.08))
	for q: Array in [[14, 47.5, -0.9], [16, 63, -1.6], [13.5, 69, -2.2]]:
		_poe("banca", q[0], q[1], q[2])
	for q: Array in [[27, 66], [-9, 38], [19, 36], [-18, 76], [9, 84], [-6, 24]]:
		_poe("pipas", q[0], q[1], _rng.randf() * TAU)
	for i in 14: # adro
		_poe("campa" if i % 3 else "campa_cruz", -22 - (i % 5) * 2.6, 69.5 + (i / 5) * 3.4, _rng.randf_range(-0.2, 0.2))
	for q: Array in [[-4.4, 46], [4.4, 46], [-4.4, 74], [4.4, 74], [-4.2, 112], [4.2, 112], [-4.2, 8], [4.2, 8], [-19, 50], [20, 60]]:
		luzes.append(Vector3(q[0], NAN, q[1]))
	for q: Array in [[-5.5, 116, 0.0], [5.5, 116, 0.0], [-5.5, 4, 0.0], [5.5, 4, 0.0]]:
		_poe("estandarte", q[0], q[1], q[2], 1.0, 0.0, 0.0, false)


func _calcada() -> void:
	var z := 150.0
	while z < 428.0:
		for s: float in [-1.0, 1.0]:
			if (s < 0.0 and absf(z - 236.0) < 6.0) or (s > 0.0 and absf(z - 304.0) < 6.0):
				continue # saídas dos diques
			if hash(int(z) * 7 + int(s)) % 9 == 0:
				continue
			_poe("parapeito", s * 4.35, z, 0.0 if s > 0.0 else PI, 1.0, 0.0, 0.0)
		z += 8.2
	for i in 5:
		var fz := 172.0 + i * 52.0
		fogos.append(Vector3(2.7 if i % 2 == 0 else -2.7, NAN, fz))
		_poe("plinto", 2.7 if i % 2 == 0 else -2.7, fz, 0.0, 0.85)
	_poe("porta_afogada", 0, 436, 0.0, 1.3)
	for q: Array in [[-3.0, 134, 0.3], [3.2, 138, -0.2]]:
		_poe("pipas", q[0] * 1.4, q[1], q[2])


func _norte() -> void:
	# aldeia queimada
	for q: Array in [[38, -222, 2.4], [-6, -200, 0.6], [44, -192, -2.0]]:
		_poe("casa_enxaimel", q[0], q[1], q[2], 1.0, 5.5)
	for q: Array in [[26, -224, 0.2], [2, -222, 1.4], [32, -186, -0.4], [-14, -212, 0.9]]:
		_poe("parede_ruina", q[0], q[1], q[2], 0.9, 4.0)
	_poe("poco_vila", 16, -210, 0.8, 1.0, 2.4)
	_poe("carroca", 32, -205, 0.7, 1.0, 1.8)
	for q: Array in [[8, -178, 1.2], [44, -210, 0.1], [-16, -196, 1.5]]:
		_poe("cerca", q[0], q[1], q[2])
	# torre do alcaide: castelo, muro e portão
	mapa.assenta(-30, -384, 34.0)
	_poe("castelao", -30, -398, 0.0)
	_poe("portao_fortaleza", -30, -354, PI)
	for q: Array in [[-44.0, -355.5, 0.12], [-16.0, -355.5, -0.12], [-57.0, -360.5, 0.55], [-3.0, -360.5, -0.55], [-65.0, -371.5, 1.25], [5.0, -371.5, -1.25]]:
		_poe("muralha", q[0], q[1], PI + float(q[2]))
	for x: float in [-51.0, -9.0]:
		_poe("torre_vigia", x, -357.0, 0.0)
	for x: float in [-37.0, -23.0]:
		luzes.append(Vector3(x, NAN, -346))
		luzes.append(Vector3(x, NAN, -378))
	for i in 6:
		_poe("estandarte", -44 + i * 5.6, -375.0 - absf(i - 2.5) * 0.8, 0.0, 1.0, 0.0, 0.0, false)


func _oeste() -> void:
	# círculo dos dentes
	mapa.assenta(-300, 70, 14.0, 5.0)
	for i in 12:
		var a := TAU * i / 12.0
		_poe("menir", -300 + sin(a) * 11.5, 70 + cos(a) * 11.5, a, _rng.randf_range(0.8, 1.25), 0.0, 0.0, true, Vector2(_rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.12, 0.12)))
	_poe("altar_cinzas", -300, 68.5, 0.0)
	# clareira do breu
	mapa.assenta(-370, -100, 19.0, 7.4)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		_poe("forca" if i % 3 == 0 else "menir", -370 + sin(a) * 17.0, -100 + cos(a) * 17.0, a + 1.2, 0.8 if i % 3 else 1.0, 0.0, 0.0, true, Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2)))
	luzes.append(Vector3(-364, NAN, -110))
	luzes.append(Vector3(-378, NAN, -94))
	# posto da ponte velha
	_poe("torre_vigia", -178, -70, 0.3, 1.0, 3.4)
	_poe("carroca", -132, -58, 1.9, 1.0, 1.8)
	luzes.append(Vector3(-137, NAN, -65.5))
	luzes.append(Vector3(-166, NAN, -65.5))


func _leste() -> void:
	# cruz dos enforcados
	for q: Array in [[127, -101, 0.4], [116, -102, 2.2], [130, -88, -0.9], [133, -108, 1.4]]:
		_poe("forca", q[0], q[1], q[2], 1.0, 1.4)
	for i in 7:
		_poe("campa_cruz" if i % 2 else "campa", 138 + (i % 4) * 2.4, -104 - (i / 4) * 3.2, _rng.randf_range(-0.3, 0.3), 1.0, 1.0)
	_poe("carroca", 106, -96, 0.5, 1.0, 1.8)
	# moinho
	mapa.assenta(254, 34, 7.0)
	_poe("moinho", 254, 34, 0.9)
	_poe("casa_enxaimel", 268, 24, 2.2, 0.95, 5.5)
	for q: Array in [[236, 44, 0.3], [240, 47, 0.3], [253, 63, 1.2], [276, 38, 0.2]]:
		_poe("cerca", q[0], q[1], q[2])
	_poe("pipas", 248, 41, 0.4, 1.0, 1.4)
	# campo das lanças
	for q: Array in [[300, 92, 0.6], [310, 104, -0.7], [272, 116, 1.9]]:
		_poe("tenda", q[0], q[1], q[2], 1.1, 2.6)
	for i in 14:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(6.0, 34.0)
		_poe("estandarte", 288 + sin(a) * d, 112 + cos(a) * d, _rng.randf() * TAU, 1.0, 0.0, 0.0, false, Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)))
	for i in 190:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 44.0
		_poe("lanca_cravada" if i % 3 else "lamina_cravada", 288 + sin(a) * d, 110 + cos(a) * d, _rng.randf() * TAU, _rng.randf_range(0.9, 1.15), 0.0, 0.0, false, Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)))
	# abadia de santa cinza: nave sem telhado
	mapa.assenta(300, -326, 25.0)
	_poe("capela", 300, -346, PI, 1.35)
	for i in 5:
		for s: float in [-1.0, 1.0]:
			_poe("arco" if (i + int(s)) % 3 else "arco_partido", 300 + s * 9.0, -332 + i * 5.3, PI * 0.5 * s, 1.0, 0.0, -DESACERTO * (i % 2))
	for q: Array in [[283, -334, 1.57], [283, -322, 1.45], [317, -330, 1.6], [317, -318, 1.7], [288, -303, 0.2]]:
		_poe("parede_ruina", q[0], q[1], q[2])
	for q: Array in [[294, -322], [306, -322], [294, -312], [306, -312]]:
		_poe("coluna", q[0], q[1], 0.0, 1.0)
	for i in 16:
		_poe("campa" if i % 4 else "campa_cruz", 322 + (i % 4) * 3.0, -330 + (i / 4) * 4.2, _rng.randf_range(-0.3, 0.3), 1.0, 1.1)
	luzes.append(Vector3(296, NAN, -337))
	luzes.append(Vector3(304, NAN, -337))
	luzes.append(Vector3(297, NAN, -304))


func _paul() -> void:
	mapa.assenta(-232, 300, 17.0, -2.7)
	mapa.assenta(222, 306, 15.0, -2.6)
	_poe("capela", 224, 312, 0.35, 1.0, 0.0, -1.3)
	for q: Array in [[212, 308, 0.3], [236, 302, 1.2]]:
		_poe("parede_ruina", q[0], q[1], q[2], 1.0, 0.0, -0.6)
	for i in 8:
		_poe("campa_cruz" if i % 2 else "campa", 226 + (i % 4) * 2.5, 292 + (i / 4) * 3.0, _rng.randf_range(-0.4, 0.4), 1.0, 0.0, -0.25)
	for q: Array in [[-219, 294, 0.6], [-243, 306, 2.0]]:
		_poe("pipas", q[0], q[1], q[2])
	luzes.append(Vector3(219, NAN, 300))
	luzes.append(Vector3(-218, NAN, 299))


# ---------- Segunda volta ----------

## Onde a peça assenta. Nenhuma fica no ar: ou se deita com o chão, ou desce ao canto mais baixo.
func transforma(o: Dictionary) -> Transform3D:
	var b := Basis.from_euler(Vector3(o.tomba.x, o.g, o.tomba.y))
	var y := mapa.altura(o.x, o.z)
	if o.solido:
		var c := _caixa(o.m)
		var h := PackedFloat32Array() # cantos: (-x -z) (+x -z) (-x +z) (+x +z)
		for i in 4:
			var q := b * (Vector3(c.position.x + c.size.x * (i % 2), 0, c.position.z + c.size.z * (i / 2)) * float(o.s))
			h.append(mapa.altura(o.x + q.x, o.z + q.z))
		if o.m in DEITAM:
			var dx := ((h[1] + h[3]) - (h[0] + h[2])) * 0.5 / maxf(c.size.x * float(o.s), 0.5)
			var dz := ((h[2] + h[3]) - (h[0] + h[1])) * 0.5 / maxf(c.size.z * float(o.s), 0.5)
			var cima := Vector3(-clampf(dx, -0.4, 0.4), 1.0, -clampf(dz, -0.4, 0.4)).normalized()
			b = b * Basis(Quaternion(Vector3.UP, cima))
			y = minf(y, (h[0] + h[1] + h[2] + h[3]) * 0.25)
		else:
			y = minf(y, minf(minf(h[0], h[1]), minf(h[2], h[3])))
	return Transform3D(b.scaled(Vector3.ONE * float(o.s)), Vector3(o.x, y + float(o.sobe), o.z))


func ergue(pai: Node3D) -> void:
	var grupos := {}
	var corpos := {}
	for o in obras:
		var nome: String = o.m
		var t := transforma(o)
		var lado := 44.0 if nome != "lanca_cravada" and nome != "lamina_cravada" else 100.0
		var k := [nome, floori(t.origin.x / lado), floori(t.origin.z / lado)]
		if not grupos.has(k):
			grupos[k] = []
		grupos[k].append(t)
		if o.solido:
			var q := Vector2i(floori(t.origin.x / 128.0), floori(t.origin.z / 128.0))
			if not corpos.has(q):
				var c := StaticBody3D.new()
				c.collision_layer = 1 | ChunkStreamer.CAMADA_CAMARA
				c.collision_mask = 0
				pai.add_child(c)
				corpos[q] = c
			var s := CollisionShape3D.new()
			s.shape = _forma(nome, _malha(nome), o.s)
			s.transform = Transform3D(t.basis.orthonormalized(), t.origin)
			(corpos[q] as StaticBody3D).add_child(s)
	for k: Array in grupos:
		var l: Array = grupos[k]
		var meio := Vector3.ZERO
		for t: Transform3D in l:
			meio += t.origin / l.size()
		var dados := PackedFloat32Array()
		for t: Transform3D in l:
			ChunkStreamer._junta(dados, t.basis, t.origin - meio)
		var n := ChunkStreamer._multi(_malha(k[0]), dados)
		n.position = meio
		var alto: float = _malha(k[0]).get_aabb().size.y
		if alto < 2.0:
			n.visibility_range_end = 110.0
			n.visibility_range_end_margin = 10.0
		elif alto < 6.5:
			n.visibility_range_end = 260.0
			n.visibility_range_end_margin = 20.0
		if alto < 1.2:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(n)


func _malha(nome: String) -> Mesh:
	if not _malhas.has(nome):
		if ProxyContract.corpo(nome):
			_malhas[nome] = ProxyContract.malha(nome)
		else:
			_malhas[nome] = load(MOD % nome) if ResourceLoader.exists(MOD % nome) else PecasCalcada.da(nome)
	return _malhas[nome]


func _forma(nome: String, malha: Mesh, tam: float) -> Shape3D:
	var k := "%s/%.2f" % [nome, tam]
	if not _formas.has(k):
		var f := ConcavePolygonShape3D.new()
		var v := malha.get_faces()
		if not is_equal_approx(tam, 1.0):
			for i in v.size():
				v[i] *= tam
		f.set_faces(v)
		f.backface_collision = true
		_formas[k] = f
	return _formas[k]

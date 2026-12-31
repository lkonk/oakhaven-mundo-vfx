extends RefCounted
## O trailer, filmado dentro do jogo. Cada plano tem lugar, hora, atores e o caminho da câmera.
## Argumentos: foto|grava PLANO,PLANO…   (foto: quatro instantes de cada um; grava: todos os quadros, 30 por segundo)
## A montagem (cortes, letras, música) é de ferramentas/trailer/.
var r; var j
var l: Camera3D
var h
var p: Partida
var base := 0.0 # altura do chão no meio do plano: os caminhos da câmera contam a partir daqui
var meio := Vector3.ZERO
var ruido := FastNoiseLite.new()
var abalo := 0.0
var t := 0.0 # tempo do jogo: marca os golpes
var filme := 0.0 # tempo do filme: move a câmera
var pausa := 0 # quadros de pausa na pancada
var escala := 1.0
var feito := {}
var atores := {}
var vara := Vector3.ZERO # para onde anda o herói, no mundo

const FPS := 30.0
## Luz de cinema: ar mais limpo do que no jogo, para as terras se lerem de longe.
const LIMPO := {"alcance_ar": 2600.0, "camada": 0.0016}


# ---------- Peças ----------

func alt(x: float, z: float) -> float:
	return maxf(j.mundo.altura(x, z), -0.75)

## Um ponto do caminho: x e z a contar do meio, y a contar do chão do meio.
func pt(x: float, y: float, z: float) -> Vector3:
	return meio + Vector3(x, base + y, z)

func luz(hora: int, muda := {}) -> void:
	var a: BiomeAtmosphere = j.mundo.atmosfera
	a.muda(hora, 0.0)
	var q: AmbienteHora = a._agora.duplicate()
	for n in muda: q.set(n, muda[n])
	a._aplica(q)

func curva(v: Array, k: float) -> Variant:
	var n := v.size() - 1
	if n == 0: return v[0]
	var s := clampf(k, 0.0, 1.0) * n
	var i := mini(int(s), n - 1); var f := s - i
	var a: Variant = v[maxi(i - 1, 0)]; var b: Variant = v[i]; var c: Variant = v[i + 1]; var d: Variant = v[mini(i + 2, n)]
	if n == 1: return lerp(b, c, f)
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - 3.0 * c + d - a) * f * f * f)

func anda_k(k: float, jeito: String) -> float:
	match jeito:
		"solta": return 1.0 - pow(1.0 - k, 2.2) # chega depressa e assenta
		"arranca": return pow(k, 2.2)
		"suave": return k * k * (3.0 - 2.0 * k)
	return lerpf(k, k * k * (3.0 - 2.0 * k), 0.35)

## Põe a câmera: onde está, para onde olha, lente, inclinação e mão.
func olha(de: Vector3, para: Vector3, fov: float, rola := 0.0, mao := 0.0) -> void:
	var s := abalo * abalo
	var a := t * 0.55; var b := t * 13.0
	var m := Vector3(ruido.get_noise_2d(a, 0), ruido.get_noise_2d(a, 50), ruido.get_noise_2d(a, 90)) * mao
	var tr := Vector3(ruido.get_noise_2d(b, 10), ruido.get_noise_2d(b, 60), 0) * s
	l.fov = fov
	de.y = maxf(de.y, alt(de.x, de.z) + 0.4)
	l.global_position = de + m * 0.35
	l.look_at(para + m * 0.5)
	l.rotate_object_local(Vector3.FORWARD, deg_to_rad(rola + tr.x * 3.0))
	l.rotate_object_local(Vector3.RIGHT, deg_to_rad(tr.y * 5.0))
	l.rotate_object_local(Vector3.UP, deg_to_rad(tr.x * 5.0))

func uma(q: String, quando: float) -> bool:
	if t < quando or feito.has(q): return false
	feito[q] = true
	return true

func ator(nome: String, quem: String, x: float, z: float, para: Vector3, extra := {}):
	extra.guarda = ""
	var i = j._nasce(quem, meio.x + x, meio.z + z, "trailer", extra)
	i.vida = 1e6; i.vida_cheia = 1e6
	var d: Vector3 = para - i.global_position
	i.rotation.y = atan2(-d.x, -d.z)
	atores[nome] = i
	return i

func poder(i: int) -> void:
	j.magia._descansos.clear(); j.magia._folego = 0.0; h.fsm.desfaz_laco(); h.fulgor = 3.0; h.folego = 100.0
	p.poder = i; j.lanca_poder()

func ameacas(dist := 7.0, quem := ["afogado", "lanceiro", "afogado", "escudeiro", "rastejo"]) -> void:
	var f: Vector3 = h.frente(); var lado := Vector3(-f.z, 0, f.x)
	var o := [[0.0, 0.0], [2.2, 1.0], [-2.1, 1.4], [0.9, 3.0], [-1.0, -2.0]]
	for k in quem.size():
		var q: Vector3 = f * (dist + o[k][1]) + lado * o[k][0]
		var i = ator("a%d" % k, quem[k], q.x + h.global_position.x - meio.x, q.z + h.global_position.z - meio.z, h.global_position)
		i.sobe = 0.0

func de_heroi(x: float, y: float, z: float) -> Vector3: # à direita, acima, à frente
	var f: Vector3 = h.frente()
	return h.global_position + Vector3(-f.z, 0, f.x) * x + Vector3.UP * y + f * z

func some_heroi() -> void:
	h.visible = false

func monta(g: float) -> void:
	j.montaria.process_mode = Node.PROCESS_MODE_INHERIT; j.montaria.visible = true
	j.montaria.poe(h.global_position + h.global_basis.x * 1.4, g)
	await r.q(2); h.monta(); await r.seg(1.2)


# ---------- Planos: [duração, preparar, quadro] ----------

var protagonista := "brites"
func planos() -> Dictionary:
	return {
	# Primeiro ato: a chegada
	"mar": [5.4, func():
		await sitio(-338, -262, 0.0, protagonista); luz(1, {"alcance_ar": 1700.0, "camada": 0.004, "direcao_graus": Vector2(-9, -28)}),
	func(k): olha(curva([pt(16, 0.6 - base, -120), pt(9, 1.2 - base, -62), pt(3, 1.6, -24), pt(1.0, 2.0, -6.5)], k), curva([pt(-1, 1.6, 0), pt(0, 1.6, 0), pt(0, 1.7, 6)], k), lerpf(46, 38, k), 0, 0.4)],
	"rosto": [3.0, func():
		await sitio(-338, -262, 0.0, protagonista); luz(1, {"alcance_ar": 1700.0, "camada": 0.004, "direcao_graus": Vector2(-9, -28)}),
	func(k):
		var a := lerpf(0.55, 1.5, k)
		olha(de_heroi(sin(a) * 3.4, 1.62, cos(a) * 3.4), de_heroi(-0.12, 1.55, 0), lerpf(20, 17, k), 0, 0.12)],
	"calcada": [4.0, func():
		await sitio(-260, 1118, PI, "brites"); luz(0, {"alcance_ar": 3000.0, "camada": 0.001, "direcao_graus": Vector2(-24, -110)})
		await monta(PI); vara = Vector3(0, 0, 1.3); _manda(); await r.seg(1.9),
	func(k):
		vara = Vector3(0, 0, 1.3)
		var c: Vector3 = h.global_position
		olha(c + curva([Vector3(4.6, 0.7, 3.4), Vector3(4.4, 1.6, -2.0), Vector3(2.0, 9.0, -13.0)], k), c + curva([Vector3(0, 1.5, 0), Vector3(0, 1.7, 2), Vector3(0, 2.0, 22)], k), lerpf(52, 58, k), lerpf(-3, 0, k), 0.3)],
	# Segundo ato: as terras
	"se": [2.5, func(): await terra(-260, 1528, 1, {"direcao_graus": Vector2(-13, -60)}),
	func(k): olha(curva([pt(-2, 9, -112), pt(-1, 8, -70), pt(9, 8, -44)], k), curva([pt(0, 11, -40), pt(-8, 14, 0), pt(-52, 34, 0)], k), 54, lerpf(0, -4, k))],
	"vidral": [2.0, func(): await terra(874, 1844, 0, {"direcao_graus": Vector2(-30, -60)}),
	func(k):
		var a := lerpf(2.7, 3.7, k)
		olha(pt(sin(a) * 82, lerpf(12, 34, k), cos(a) * 82), pt(8, lerpf(22, 18, k), 8), 50, lerpf(4, -2, k))],
	"rubral": [2.0, func(): await terra(544, 1448, 1, {"direcao_graus": Vector2(-12, -70)}),
	func(k): olha(curva([pt(30, 26, -96), pt(6, 14, -66), pt(-16, 9, -40)], k), curva([pt(0, 6, 0), pt(-4, 8, 0), pt(-8, 11, 10)], k), 50, lerpf(-3, 3, k))],
	"carvalho": [2.0, func(): await terra(1382, 1990, 1, {"direcao_graus": Vector2(-20, -60)}),
	func(k): olha(curva([pt(-50, 46, -140), pt(-40, 34, -90), pt(-34, 30, -40)], k), curva([pt(-10, 10, 0), pt(-30, 30, 120), pt(-42, 52, 252)], k), 48, lerpf(3, 0, k))],
	"serpe_morta": [2.0, func(): await terra(-488, 2642, 0, {"direcao_graus": Vector2(-26, -70)}),
	func(k): olha(curva([pt(-34, 3, -46), pt(-16, 6, -50), pt(8, 13, -58)], k), pt(0, lerpf(14, 13, k), 0), 52, lerpf(-4, 1, k))],
	"penedia": [2.0, func(): await terra(-1846, 1872, 1, {"direcao_graus": Vector2(-15, -120)}),
	func(k): olha(curva([pt(-60, 34, -120), pt(-34, 24, -92), pt(-12, 16, -66)], k), pt(0, 14, 0), 48, lerpf(3, -2, k))],
	"geada": [2.0, func(): await terra(-352, 3242, 0, {"direcao_graus": Vector2(-22, -60)}),
	func(k): olha(curva([pt(60, 10, -78), pt(30, 18, -84), pt(-4, 30, -84)], k), pt(4, 14, 4), 48)],
	"ilhas": [2.9, func(): await terra(-1840, 3080, 0, {}),
	func(k): olha(curva([pt(34, 74, -150), pt(10, 88, -128), pt(-16, 104, -108)], k), curva([pt(0, 84, 0), pt(0, 90, 0), pt(0, 96, 0)], k), 55, lerpf(-3, 2, k))],
	"horas": [4.4, func(): await terra(662, 2346, 0, {}),
	func(k):
		var a: BiomeAtmosphere = j.mundo.atmosfera
		var q: float = k * 1.12; var de: int = 0 if q < 0.5 else 1
		var m := BiomeAtmosphere._mistura(a.HORAS[de], a.HORAS[de + 1], smoothstep(0.0, 1.0, clampf((q - 0.5 * de) * 2.0, 0.0, 1.0)))
		m.alcance_ar = lerpf(2400, 1500, k); m.camada = 0.002
		m.direcao_graus = Vector2(lerpf(-46, -10, minf(k * 1.6, 1.0)), lerpf(-120, -175, k)) if k < 0.62 else Vector2(lerpf(-10, -34, (k - 0.62) / 0.38), -205.0)
		a._aplica(m)
		j.mundo.cenario._relogio += 0.55
		j.mundo.cenario._rumo += Vector2(0.88, 0.47) * -1.6
		olha(curva([pt(-22, 9, -92), pt(-10, 14, -84), pt(6, 21, -76)], k), pt(-14, lerpf(18, 21, k), 20), 50)],
	# Terceiro ato: os donos da noite
	"fundidor": [2.5, func():
		await sitio(-1362, 1150, PI, "gaspar"); some_heroi(); luz(3, {"alcance_ar": 900.0, "camada": 0.003})
		ator("b", "fundidor", 0, 5.5, pt(0, 0, -6)),
	func(k):
		if uma("g", 0.1): atores.b.forca_golpe(&"bigorna")
		if uma("s", 1.45): abalo = 0.9
		olha(curva([pt(2.6, 0.5, -1.2), pt(1.4, 0.7, 0.4)], k), atores.b.global_position + Vector3(0, lerpf(1.6, 2.3, k), 0), lerpf(52, 46, k), lerpf(-5, 2, k), 0.3)],
	"viuva": [1.5, func():
		await sitio(408, 3205, PI, "gaspar"); some_heroi(); luz(2, {"alcance_ar": 1200.0, "camada": 0.004})
		ator("b", "viuva", 0, 6, pt(0, 0, -6)),
	func(k):
		if uma("g", 0.0): atores.b.forca_golpe(&"quatro_agulhas")
		olha(curva([pt(-2.4, 1.2, 1.0), pt(-1.2, 1.5, 2.2)], k), atores.b.global_position + Vector3(0, 1.75, 0), lerpf(44, 38, k), 3, 0.25)],
	"serpe": [2.5, func():
		await sitio(1272, 1606, PI, "gaspar"); some_heroi(); luz(1, {"alcance_ar": 1500.0, "camada": 0.003, "direcao_graus": Vector2(-10, -30)})
		ator("b", "serpe", 0, 11, pt(0, 0, -6)),
	func(k):
		if uma("g", 0.0): atores.b.forca_golpe(&"sopro")
		if uma("s", 1.0): abalo = 0.8
		olha(curva([pt(6.5, 0.7, 4), pt(5.0, 1.4, 1.5), pt(3.4, 2.6, -1.5)], k), atores.b.global_position + Vector3(0, 2.4, 0), 50, lerpf(4, -3, k), 0.35)],
	# A noite
	"noite": [3.0, func():
		await sitio(-260, 1446, PI, "brites"); luz(2, {"alcance_ar": 1500.0, "camada": 0.005, "energia_luz": 1.7})
		vara = Vector3(0, 0, 0.55); _manda(); await r.seg(0.4),
	func(k):
		var c: Vector3 = h.global_position
		olha(c + curva([Vector3(1.6, 0.6, -2.8), Vector3(1.3, 1.1, -3.6), Vector3(0.8, 2.6, -5.4)], k), c + curva([Vector3(-0.4, 2.4, 9), Vector3(-0.8, 2.3, 10), Vector3(-1.4, 2.0, 12)], k), 50, 0, 0.3)],
	"final": [2.0, func():
		await sitio(-338, -300, PI, "brites"); luz(3, {"alcance_ar": 1200.0, "camada": 0.003, "energia_luz": 2.2})
		ator("b", "serpe", 0, 17, meio, {"escala": 1.35}),
	func(k):
		if uma("g", 0.25): atores.b.forca_golpe(&"cai_do_ceu")
		if uma("r", 1.45): abalo = 1.0
		vara = Vector3(0, 0, 1.0) if t > 2.2 else Vector3.ZERO
		olha(curva([pt(1.6, 0.5, -3.0), pt(1.3, 0.6, -4.4), pt(0.8, 0.7, -5.6)], k), curva([pt(-0.2, 2.2, 5), pt(0, 4.6, 8), pt(0, 5.6, 8)], k), lerpf(48, 68, k), lerpf(-3, 0, k), 0.35)],
	# Atrás do título
	"fecho": [5.0, func():
		await sitio(-260, 1112, PI, "brites"); some_heroi(); luz(2, {"alcance_ar": 2200.0, "camada": 0.005, "energia_luz": 1.6})
		,
	func(k): olha(curva([pt(0, 7.5, -26), pt(0, 6.5, -10)], k), curva([pt(0, 16, 200), pt(0, 20, 200)], k), 46, 0, 0.15)],
	# Herói contra chefe
	"luta1": [1.5, func(): await arena(3.4),
	func(k):
		if uma("g", 0.0): atores.b.forca_golpe(&"decreto")
		if uma("d", 0.42): vara = lado(-1.0); _manda(); h.pede("esquiva")
		if uma("p", 0.95): vara = Vector3.ZERO
		if uma("s", 0.95): abalo = 0.5
		entre(lerpf(1.15, 0.65, k), 5.6, 0.7, 1.45, 46, -3)],
	"luta2": [1.5, func(): await arena(2.5),
	func(k):
		if uma("1", 0.0): h.pede("golpe")
		if uma("2", 0.42): h.pede("golpe")
		if uma("3", 0.85): h.pede("pesado")
		entre(lerpf(0.95, 0.45, k), 4.4, 1.1, 1.4, 46, 3)],
	"luta3": [2.0, func(): await arena(2.7),
	func(k):
		if uma("g", 0.0): atores.b.forca_golpe(&"decreto")
		if t > 0.3 and atores.b.cerebro.falta() < 0.09 and not feito.has("a"): feito["a"] = true; h.tempo_aparo._baixou = 9.0; h.defende = true
		if h.defende and h.estado == CombatFSM.E.PARRY and not feito.has("x") and atores.b.exposto > 0.0:
			feito["x"] = true; abalo = 0.9; pausa = 4; escala = 0.35
		if filme > 1.75: escala = 1.0; h.defende = false
		entre(lerpf(0.75, 0.3, k), lerpf(4.8, 3.9, k), 1.0, 1.5, 40, -2)],
	"luta4": [2.0, func():
		await arena(2.2); atores.b.parte_guarda(4.0),
	func(k):
		if uma("g", 0.12): h.pede("golpe")
		escala = 0.45 if t > 0.55 and t < 0.95 else 1.0
		entre(lerpf(0.35, -0.55, k), lerpf(4.8, 3.9, k), 0.8, 1.4, 44, lerpf(-4, 2, k))],
	# Chefe contra chefe
	"duelo": [2.0, func(): await guardioes(),
	func(k):
		golpeiam([[0.0, "a", &"gladio"], [0.12, "b", &"corte_duplo"]]); choca([0.85, 1.35])
		entre(lerpf(0.5, 0.0, k), lerpf(6.6, 5.0, k), 0.8, 1.6, 46, -3)],
	"duelo_b": [1.5, func(): await guardioes(),
	func(k):
		golpeiam([[0.0, "b", &"meia_volta"], [0.0, "a", &"carrega"]]); choca([0.8, 1.2])
		entre(lerpf(3.5, 3.0, k), 5.4, 1.2, 1.7, 44, 4)],
	"duelo2": [2.5, func(): await titas(),
	func(k):
		golpeiam([[0.0, "b", &"morde_e_morde"], [0.0, "a", &"bigorna"]]); choca([1.1, 1.75])
		entre(lerpf(-0.08, -0.45, k), lerpf(10.2, 8.5, k), 1.0, 2.6, 50, -3)],
	"duelo2_b": [1.5, func(): await titas(),
	func(k):
		golpeiam([[0.0, "b", &"cauda"], [0.0, "a", &"arrasta_o_malho"]]); choca([0.95])
		entre(lerpf(0.75, 0.45, k), 7.0, 0.9, 3.2, 50, 3)],
	}

func arena(d: float) -> void:
	await sitio(-1062, 1402, PI, "fernao"); luz(2, {"alcance_ar": 1500.0, "camada": 0.004, "energia_luz": 1.9, "energia_ambiente": 0.85})
	ator("b", "rei", 0, d, meio)
	h.alvo = atores.b; h.preso = true

## Para o lado, visto do herói.
func lado(q: float) -> Vector3:
	var f: Vector3 = h.frente()
	return Vector3(-f.z, 0, f.x) * q

## Câmera a rodar à volta dos dois que lutam.
func entre(a: float, longe: float, y: float, alvo: float, fov: float, rola: float) -> void:
	var b = atores.get("b"); var c = atores.get("a", h)
	var m: Vector3 = (b.global_position + c.global_position) * 0.5; m.y = base
	var e: Vector3 = (b.global_position - c.global_position).normalized(); var s := Vector3(-e.z, 0, e.x)
	olha(m + (s * cos(a) - e * sin(a)) * longe + Vector3.UP * y, m + Vector3.UP * alvo, fov, rola, 0.3)

## Os dois guardiões da ponte, um contra o outro. O herói, escondido, fica no meio: é para ele que ambos atacam.
func guardioes() -> void:
	await sitio(126, 2736, PI, "gaspar"); some_heroi(); luz(1, {"alcance_ar": 1700.0, "camada": 0.003, "direcao_graus": Vector2(-12, -40)})
	ator("a", "centuriao", -2.3, 0, meio, {"escala": 1.2}); ator("b", "cavaleiro_negro", 2.3, 0, meio, {"escala": 1.4})

func titas() -> void:
	await sitio(-1330, 1128, PI, "gaspar"); some_heroi(); luz(3, {"alcance_ar": 1000.0, "camada": 0.002, "energia_luz": 2.4, "energia_ambiente": 1.7})
	ator("a", "fundidor", -3.0, 0, meio, {"escala": 1.45}); ator("b", "serpe", 3.8, 0, meio)

func golpeiam(l: Array) -> void:
	for g in l:
		if uma(String(g[1]) + String(g[2]), g[0]): atores[g[1]].forca_golpe(g[2])

## Ferro contra ferro: faíscas, tremor e uma pausa curta.
func choca(l: Array) -> void:
	for x in l:
		if uma("choque%s" % x, x):
			abalo = 0.9; pausa = 3
			j.efeitos.fagulhas(pt(0, 1.8, 0)); j.efeitos.aparo_perfeito(pt(0, 1.8, 0), 0.0)


# ---------- Poderes ----------

## nome: [índice, hora, lugar, olhar, duração, começa a ver em, câmera, até onde recua]
const FEITOS := {
	"p_naufragio": [7, 1, Vector2(-338, -250), 0.0, 1.5, 0.2, "tras", 1.35],
	"p_corvo": [9, 2, Vector2(-1062, 1395), PI, 1.0, 0.15, "tras", 1.15],
	"p_cavalaria": [24, 2, Vector2(640, 2262), PI, 1.5, 0.12, "frente", 1.0],
	"p_lanternas": [20, 2, Vector2(-262, 1492), PI, 1.0, 0.6, "lado", 0.75],
	"p_pendulo": [26, 1, Vector2(32, 965), PI, 1.0, 0.25, "tras", 1.25],
	"p_farol": [27, 2, Vector2(-338, -250), 0.0, 1.5, 0.7, "tras", 1.9],
	"p_cadafalso": [28, 3, Vector2(-240, 604), PI, 1.5, 0.3, "tras", 1.5],
	"p_matilha": [31, 2, Vector2(462, 2070), PI, 1.0, 0.1, "lado", 0.9],
	"p_leviata": [34, 0, Vector2(-338, -250), 0.0, 1.5, 0.15, "tras", 1.2],
}


func sitio(x: float, z: float, g: float, quem: String) -> void:
	if p.heroi != quem:
		p.heroi = quem
		h.veste(quem); h.pega_arma()
	meio = Vector3(x, 0, z)
	await j.muda_para(meio, g)
	base = alt(x, z)

func terra(x: float, z: float, hora: int, muda: Dictionary) -> void:
	await sitio(x, z, 0.0, p.heroi); some_heroi()
	var m := LIMPO.duplicate(); m.merge(muda, true)
	luz(hora, m)


# ---------- Filmagem ----------

func corre():
	var a = r.args(); p = Partida.new(); p.heroi = "gaspar"; p.xp = 5000; p.poderes = range(PowersRegistry.TOTAL)
	OpcoesCalcada.auto = false; OpcoesCalcada.perfil = 4
	j.painel._vai(p)
	while not j.a_correr: await r.process_frame
	j.aplica_opcoes(); TracoFigura.ajusta(2.4, 0.22)
	h = j.heroi; l = j.camara.lente
	if OS.get_environment("QUEM") != "": protagonista = OS.get_environment("QUEM")
	j.hud.visible = false
	j.jornada.process_mode = Node.PROCESS_MODE_DISABLED
	j.impacto.ligado = false; j.impacto.com_tremor = false
	j.mestre.levou.connect(func(_i, _d): if pausa == 0: abalo = maxf(abalo, 0.6))
	j.camara.process_mode = Node.PROCESS_MODE_DISABLED
	j.camara._lume.visible = false
	l.top_level = true; l.near = 0.12; l.far = 5000.0
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; ruido.frequency = 1.0
	Engine.max_fps = 0
	RenderingServer.frame_pre_draw.connect(func() -> void: j.mundo.cenario.todos(&"vigiado", Vector4(0, -9999, 0, 0)))
	var todos := planos()
	for f in FEITOS: todos[f] = feito_de(f)
	for n in a[3].split(","):
		seed(hash(n))
		await _limpa()
		var q: Array = todos[n]
		RenderingServer.render_loop_enabled = false
		await q[1].call()
		j.a_correr = true
		if q.size() < 4: await r.seg(0.7)
		t = 0.0; filme = 0.0; feito = {}; abalo = 0.0
		if a[2] == "foto": await _fotos(n, q)
		else: await _grava(n, q)

func _limpa() -> void:
	vara = Vector3.ZERO; atores = {}; Engine.time_scale = 1.0; escala = 1.0; pausa = 0; h.defende = false
	if h.estado == CombatFSM.E.RIDE:
		j.hud.comandos.vara = Vector2.ZERO; j.montaria.v = 0.0; h.desmonta(); await r.seg(1.2)
	j.montaria.process_mode = Node.PROCESS_MODE_DISABLED; j.montaria.visible = false
	j.magia.limpa(); j.get_node("/root/PoolManager").devolve_tudo()
	for e in j.find_children("*", "GPUParticles3D", true, false): # o que ficou no ar do plano de antes
		if e.one_shot: e.restart(); e.emitting = false
	j.mestre.recolhe_tudo(); h.visible = true; h.preso = false; h.alvo = null
	j.mundo.chove(0.0)

func _passo(q: Array) -> void:
	h.vida = h.vida_max; h.aprumo = h.aprumo_max; j._acaso = 0.0
	for i in j.mestre.vivos(): # só ficam os atores
		if not atores.values().has(i): i.recolhe()
	_manda()
	q[2].call(clampf(filme / float(q[0]), 0.0, 1.0))
	pausa = maxi(pausa - 1, 0)
	Engine.time_scale = 0.05 if pausa > 0 else escala
	filme += 1.0 / FPS
	t += Engine.time_scale / FPS
	abalo = maxf(abalo - 1.6 / FPS, 0.0)

func _manda() -> void:
	var v := Basis(Vector3.UP, -j.camara.vista()) * vara
	j.hud.comandos.vara = Vector2(v.x, v.z)

func _fotos(n: String, q: Array) -> void:
	var total := int(float(q[0]) * FPS); var c := 0
	for f in total + 1:
		await r.process_frame
		_passo(q)
		var em: bool = f in [2, total / 3, total * 2 / 3, total - 1]
		RenderingServer.render_loop_enabled = em or (f + 4 > total / 3 and f < total / 3) or (f + 4 > total * 2 / 3 and f < total * 2 / 3) or f > total - 5 or f < 2
		if em:
			await RenderingServer.frame_post_draw
			r.root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [r.pasta, n, c], 0.9); c += 1

func _grava(n: String, q: Array) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: # os efeitos presos ao desenho assentam
		q[2].call(0.0); await r.process_frame
	var f := 0
	while filme < float(q[0]) - 0.001:
		await r.process_frame
		_passo(q)
		await RenderingServer.frame_post_draw
		r.root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [r.pasta, n, f], 0.96)
		f += 1
	print("LOG ", n, " quadros ", f)


func feito_de(n: String) -> Array:
	var d: Array = FEITOS[n]
	return [d[4], func():
		await sitio(d[2].x, d[2].y, d[3], "gaspar"); luz(d[1], {"alcance_ar": 1600.0, "camada": 0.0025})
		ameacas(6.5); await r.seg(0.9); poder(d[0]); await r.seg(d[5]),
	func(k): cam_poder(k, d[6], d[7]), true]

## Três maneiras de filmar um poder: por trás do ombro, de lado a acompanhar, e de frente, rente ao chão.
func cam_poder(k: float, jeito: String, m: float) -> void:
	match jeito:
		"tras": olha(de_heroi(lerpf(2.1, 0.9, k) * m, lerpf(0.6, 1.0, k) * m, lerpf(-3.6, -2.9, k) * m), de_heroi(0.1, 1.4 + m, 6), 58, lerpf(-3, 1, k), 0.4)
		"lado": olha(de_heroi(lerpf(6.6, 5.6, k) * m, 1.1, lerpf(-1.0, 3.2, k)), de_heroi(-1.0, 1.5, lerpf(1.8, 4.6, k)), 54, lerpf(3, -1, k), 0.4)
		"frente": olha(de_heroi(lerpf(-3.0, -1.6, k) * m, 0.55, lerpf(12.0, 13.5, k)), de_heroi(0.4, 1.7, 0), 50, lerpf(4, -2, k), 0.4)

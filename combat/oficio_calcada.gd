class_name OficioCalcada
extends RefCounted
## O que muda num golpe conforme a arma que se traz: a medida de cada família (fios, embalo, fendas, ceifa, pontaria…),
## a linhagem, a runa, os talentos e as lições. O herói pergunta; aqui se responde. Tudo o que fere pela mão dele passa em `acerta`.

const VIRA_LINHA := {
	"farpa": Color(1.0, 0.35, 0.30), "colosso": Color(1.0, 0.78, 0.42), "vendaval": Color(0.62, 1.0, 0.94), "eco": Color(0.62, 0.72, 1.0),
	"baluarte": Color(1.0, 0.92, 0.62), "sede": Color(0.82, 0.55, 1.0)}

var h: HeroiCalcada
var familia := "" # vazia com a arma do ofício
var linha := ""
var runa := ""
## A medida da família, em pontos, e o seu máximo.
var carga := 0.0
var carga_max := 0
var fervor := 0.0 # depois de abater, com o talento
var festim := 0.0
var contra := 0.0 # depois de aparar, com a linhagem do Baluarte
var porta := 0.0 # descanso da Última porta

var _raio := false # o trovão do laço já saiu
var _brasa := 0.0
var _esquivou := 9.0
var _p: Partida:
	get:
		return h.jogo.partida


## O que uma habilidade deixou na arma por uns segundos: {x, efeito}.
var encanto := {}


func _init(de: HeroiCalcada) -> void:
	h = de


## Lê da partida o que está na mão. Devolve o nome da peça a mostrar.
func toma() -> String:
	var i := _p.na_mao()
	var tipo: String = i.get("t", "")
	familia = tipo if tipo in ArmasLivres.LISTA else ""
	linha = i.get("l", "")
	runa = i.get("e", "")
	carga = 0.0
	carga_max = int(ArmasLivres.GOLPES[familia].carga) if familia != "" else 0
	return familia


func quadro(delta: float) -> void:
	fervor = maxf(fervor - delta, 0.0)
	festim = maxf(festim - delta, 0.0)
	contra = maxf(contra - delta, 0.0)
	porta = maxf(porta - delta, 0.0)
	_brasa = maxf(_brasa - delta, 0.0)
	_esquivou += delta
	if h.fsm.laco == 0:
		_raio = false
	if familia == "arco":
		if Vector2(h.velocity.x, h.velocity.z).length() < 2.2 and h.fsm.estado != CombatFSM.E.DODGE:
			carga = minf(carga + delta * 1.3, 3.0)
		else:
			carga = maxf(carga - delta * 2.0, 0.0)


func cor(base: Color) -> Color:
	return base.lerp(VIRA_LINHA[linha], 0.65) if linha != "" else base


# ---------- O golpe antes de sair ----------

func prepara(g: Dictionary) -> Dictionary:
	var f: Dictionary = h.ficha
	var pesado: bool = g == f.pesado
	var terceiro: bool = g == f.combo[-1]
	if linha == "vendaval" and _esquivou < 0.55 and g == f.combo[0]:
		g = f.investe
	var n := g.duplicate()
	var r := float(g.get("ritmo", 1.0)) * (1.0 + _p.soma("vel") * 0.5)
	if fervor > 0.0:
		r *= 1.15
	if pesado:
		r *= 1.0 + (0.15 if _p.sabe("l1") else 0.0) + (0.08 if _p.sabe("prumo") else 0.0)
	match linha:
		"colosso":
			r *= 0.93
			n.dano = float(n.dano) * 1.12
			n.firme = true
			if terceiro and not n.has("tiro") and not n.has("chao"):
				n.chao = 0.9
		"vendaval":
			r *= 1.08
			if terceiro and not n.has("tiro"):
				n.vento = true
	match familia:
		"espada":
			r *= 1.0 + 0.03 * carga
			if pesado and carga >= 5.0:
				n.cruz = true
				n.erase("bate2")
				n.fim = 0.95
				n.lua = true
				carga = 0.0
		"montante":
			n.dano = float(n.dano) * (1.0 + 0.08 * carga)
			if pesado and carga >= 4.0:
				n.arco = 360.0
				n.raio = 4.6
				n.chao = 1.7
				n.dano = float(n.dano) * 1.35
				carga = 0.0
			else:
				carga = minf(carga + 1.0, 4.0)
		"foice":
			if pesado:
				n.dano = float(n.dano) * (1.0 + 0.12 * carga)
				if carga > 0.0:
					h.recebe_vida(carga * 4.0)
				carga = 0.0
		"arco":
			n.dano = float(n.dano) * (1.0 + 0.22 * floorf(carga))
			if g != f.investe:
				carga = 0.0
		"vara":
			if pesado and carga >= 4.0:
				n.estrela = 8
				carga = 0.0
	if linha == "sede" and pesado and h.vida > h.vida_max * 0.15:
		n.dano = float(n.dano) * 1.45
		h.vida = maxf(h.vida - h.vida_max * 0.05, 1.0)
		h.vida_mudou.emit(h.vida, h.vida_max)
	n.ritmo = r
	n.de = g # quem é, para seguir o combo
	n.pesado = pesado
	return n


func esquivou() -> void:
	_esquivou = 0.0


# ---------- A pancada ----------

## Fere à volta de `onde`, como o mestre, mas cada um pela mão do herói.
func fere(onde: Vector3, raio: float, dano: float, dir: Vector3, arco: float, empurra: float, g := {}) -> int:
	var n := 0
	for i in h.jogo.mestre.vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > raio + i.ficha.raio or absf(i.global_position.y - onde.y) > 3.5:
			continue
		if arco < 360.0 and d.length() > 0.6 and rad_to_deg(d.angle_to(dir * Vector3(1, 0, 1))) > arco * 0.5:
			continue
		acerta(i, dano, onde, empurra, g.get("forte", false), g.get("pesado", false))
		n += 1
	return n


## Uma pancada num inimigo: certeza, costas, fendas, runa, linhagem, talentos.
func acerta(i: InimigoCalcada, dano: float, de: Vector3, empurra := 2.5, forte := false, pesado := false) -> void:
	var p := _p
	var d := (i.global_position - de) * Vector3(1, 0, 1)
	var costas := (-i.global_basis.z).dot(d.normalized()) > 0.45
	var certo := randf() < p.soma("critico")
	if h.traco.quebra(i): # quem estava assinalado leva como se fosse pelas costas
		costas = true
	if costas:
		if familia == "adagas":
			certo = true
		dano *= 2.0 if h.quem == "mecia" and familia in ["", "arco"] else 1.3
	if certo:
		dano *= 1.6
		h.jogo.efeitos.aparo(i.global_position + Vector3(0, i.ficha.altura * 0.65, 0))
	if familia == "machado":
		dano *= 1.0 + 0.10 * i.fendas
		i.fendas = mini(i.fendas + 1, 5)
	if p.sabe("l3") and i.aberto > 0.0:
		dano *= 1.33
	if festim > 0.0:
		dano *= 1.25
	if not encanto.is_empty(): # Brasa no Ferro
		dano *= float(encanto.x)
		i.sofre(encanto.efeito[0], float(encanto.efeito[1]), float(encanto.efeito[2]) * p.forca(), de)
	if contra > 0.0:
		contra = 0.0
		dano *= 1.6
		h.recebe_vida(h.vida_max * 0.08)
	if linha == "sede":
		dano *= 1.0 + 0.35 * (1.0 - h.vida / h.vida_max)
	if pesado and p.sabe("l4") and not i.ficha.chefe and i.vida < i.vida_cheia * 0.33:
		dano = maxf(dano, i.vida / 0.9 + 1.0)
	i.leva(dano, de, empurra * (1.0 + p.soma("recuo")))
	h.recebe_vida(h.rally.acertou(dano) * (2.0 if p.sabe("vida3") and h.vida < h.vida_max * 0.34 else 1.0))
	if familia in ["espada", "adagas", "vara"]:
		carga = minf(carga + 1.0, carga_max)
	h.jogo.magia.adianta((0.5 if p.sabe("v3") else 0.0) + (0.35 if familia == "vara" else 0.0))
	if linha == "sede":
		h.recebe_vida(2.0)
	if i.morto:
		_abateu(i)
		return
	if linha == "colosso":
		i.abala(dano * 0.4)
	elif linha == "farpa":
		i.enche("sangue", 0.26)
	elif linha == "eco":
		i.ecos = mini(i.ecos + 1, 3)
	if familia == "adagas":
		i.enche("sangue", 0.10)
	if runa != "":
		i.enche(runa, 0.30 if forte else 0.2)
	if p.sabe("c2") and randf() < 0.167:
		i.sofre("queima", 3.0, 6.0 * p.fe(), de)
	if p.sabe("v4") and h.fsm.laco >= 4 and not _raio:
		_raio = true
		h.jogo.efeitos.anel(i.global_position, Color(0.6, 0.8, 1.0), 3.5)
		h.jogo.efeitos.brilho(i.global_position + Vector3(0, 1.2, 0), 2.4, Color(0.7, 0.85, 1.0))
		AudioBusManager.toca("estoura", i.global_position, 2.0)
		h.jogo.mestre.fere(i.global_position, 3.4, 34.0 * p.fe(), Vector3.ZERO, 360.0, 5.0)


func _abateu(i: InimigoCalcada) -> void:
	h.recebe_vida(_p.soma("sorve"))
	if _p.sabe("l5"):
		fervor = 5.0
	if familia == "foice":
		carga = minf(carga + 1.0, 6.0)
		h.recebe_vida(4.0)
		h.jogo.efeitos.brilho(i.global_position + Vector3(0, 1.0, 0), 1.2, Color(0.7, 0.5, 1.0))


## Depois da pancada: o que sai para longe.
func remata(g: Dictionary, centro: Vector3, dir: Vector3, peso: float) -> void:
	if g.has("vento"):
		h.jogo.efeitos.meia_lua(h.global_position + dir * 3.0 + Vector3(0, 1.0, 0), h.rotation.y, 2.6, VIRA_LINHA.vendaval)
		for i in h.jogo.mestre.vivos():
			var d := (i.global_position - h.global_position) * Vector3(1, 0, 1)
			if d.length() < 10.0 and d.length() > float(g.raio) and rad_to_deg(d.angle_to(dir)) < 22.0:
				acerta(i, peso * 0.6, h.global_position, 4.0)
	if g.has("cruz"):
		for n in 2:
			h.get_tree().create_timer(0.13 * (n + 1), false, true).timeout.connect(func() -> void:
				if h.morto:
					return
				h.jogo.efeitos.meia_lua(h.global_position + dir * 1.2 + Vector3(0, 0.8 + 0.4 * n, 0), h.rotation.y + (0.7 if n else -0.7), 3.0, h.ficha.rasto)
				AudioBusManager.toca("corta", h.global_position, 2.0)
				fere(h.global_position + dir * 0.8, 3.6, peso * 1.15, dir, 200.0, 3.0, g))
	if g.has("puxa"):
		for i in h.jogo.mestre.vivos():
			if i.global_position.distance_to(centro) < 8.0:
				i.puxa_para(centro, float(g.puxa))
	if g.has("estrela"):
		var alvos := h.jogo.mestre.vivos().filter(func(i: InimigoCalcada) -> bool: return i.global_position.distance_to(centro) < 18.0)
		for n in int(g.estrela):
			var a := TAU * n / float(g.estrela)
			h.jogo.atira(h.global_position + Vector3(0, 1.4, 0), alvos[n % alvos.size()] if not alvos.is_empty() else null, peso * 0.5, "luz", Vector3(cos(a), 0.12, sin(a)))
	if g.get("pesado", false) and _p.sabe("c4") and _brasa <= 0.0:
		_brasa = 6.0
		for n in 3:
			h.jogo.atira(h.global_position + Vector3(0, 1.2, 0), null, 20.0 * _p.fe(), "magia", dir.rotated(Vector3.UP, 0.25 * (n - 1)), ["queima", 3.0, 6.0 * _p.fe()])


# ---------- Defesa e males ----------

func janela() -> float:
	return 0.26 + (0.08 if _p.sabe("m2") else 0.0) + (0.05 if linha == "baluarte" else 0.0)


func custo_guarda() -> float:
	return (0.6 if _p.sabe("m1") else 1.0) * (0.7 if linha == "baluarte" else 1.0)


func aparou(_quem_bate: InimigoCalcada) -> void:
	_p.conta("aparou")
	if familia == "espada":
		carga = minf(carga + 2.0, 5.0)
	if linha == "baluarte":
		contra = 3.0
	if _p.sabe("m4"):
		h.jogo.efeitos.anel(h.global_position, Color(0.9, 0.85, 0.6), 4.0)
		for i in h.jogo.mestre.vivos():
			if i.global_position.distance_to(h.global_position) < 4.2:
				i.puxa_para(h.global_position, -7.0)
				i.abala(18.0)


## O golpe que matava. Verdadeiro se a Última porta o segurou.
func segura() -> bool:
	if not _p.sabe("m5") or porta > 0.0:
		return false
	porta = 150.0
	return true


## Uma medida de sangue encheu-se num inimigo.
func hemorragia(i: InimigoCalcada) -> void:
	if _p.sabe("g2"):
		h.recebe_vida(h.vida_max * 0.05)
		h.folego = minf(h.folego + h.folego_max * 0.5, h.folego_max)
	if _p.sabe("g3"):
		i.veia = 6.0
	if _p.sabe("g4"):
		for o in h.jogo.mestre.vivos():
			if o != i and o.global_position.distance_to(i.global_position) < 4.0:
				o.enche("sangue", 0.35)
	if _p.sabe("g5"):
		festim = 8.0


## Um poder acertou: os feitiços rebentam os ecos e contam para o traço; com a Santa Cinza, tudo pega fogo.
func feitico(i: InimigoCalcada, de: Vector3, tipo := "feitico") -> void:
	if tipo == "feitico":
		h.traco.feitico_acertou()
	if i.ecos > 0 and tipo == "feitico":
		var n := i.ecos
		i.ecos = 0
		h.jogo.efeitos.anel(i.global_position, VIRA_LINHA.eco, 2.0 + n * 0.6)
		i.leva(16.0 * n * _p.fe(), de, 2.0, "feitico")
	if _p.sabe("c5") and not i.morto and not i.males.has("queima"):
		i.sofre("queima", 3.0, 6.0 * _p.fe(), de)


## Quanto encurta o descanso de um poder.
func descanso(gemas: int) -> float:
	var q := 0.88 if _p.sabe("lanterna") else 1.0
	if gemas <= 1:
		return q * (0.8 if _p.sabe("v1") else 1.0)
	return q * (0.75 if _p.sabe("v5") else 1.0)

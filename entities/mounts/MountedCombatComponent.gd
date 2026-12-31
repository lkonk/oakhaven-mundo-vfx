class_name MountedCombatComponent
extends Node
## O que o cavaleiro faz na sela: golpes para os dois lados, carga a galope, feitiços (só de quem os tem),
## consumíveis e frasco. O corpo de baixo é do cavalo; aqui trata-se só da cintura para cima.

signal bateu(quantos: int)

@export var golpe: EstadoGolpe

@export_group("Golpe de passagem")
## A pressa soma dano: a galope vale mais isto.
@export var peso_da_pressa := 0.9
@export_range(0.0, 90.0, 1.0) var abre_atras := 60.0 ## graus a mais na varrida, a galope
## Segundos em que a lâmina varre o lado, e quanto o cavaleiro se debruça para lá (rad).
@export var varre := 0.24
@export var debruca := 0.46

@export_group("Carga")
## A partir desta velocidade, o golpe pesado de quem luta ao perto vira carga: arma em frente, até tocar em alguém.
@export var carga_v := 6.8
@export var carga_dura := 0.95
@export var carga_pressa := 1.5

var h: HeroiCalcada
## "", "golpe", "carga", "poder", "item" ou "frasco".
var gesto := ""
## Lado do golpe: -1 esquerda, 1 direita, 0 em frente.
var lado := 0.0

var _t := 0.0
var _saiu := false
var _casa := -1 # feitiço da mão que sai; -1 é o lume básico
var _item := -1
var _vez := 1.0
var _pende := 0.0


func liga(heroi: HeroiCalcada) -> void:
	h = heroi


func larga() -> void:
	gesto = ""
	_pende = 0.0
	h.rasto.para()


func ocupado() -> bool:
	return gesto != ""


## Quanto o tronco se vira para onde bate ou lança, e quanto se debruça para o lado (rad).
func vira() -> float:
	if gesto not in ["golpe", "carga", "poder", "item"]:
		return 0.0
	return clampf(angle_difference(h.jogo.montaria.rumo, atan2(-h.sentido.x, -h.sentido.z)), -1.9, 1.9)


func pende() -> float:
	return _pende


func ordens(rumo: Vector3) -> void:
	var m := h.jogo.montaria
	match h.fsm.ordem:
		"salto":
			if m.salta():
				h.fsm.gasta()
		"esquiva":
			h.fsm.gasta()
			if m.esquiva(rumo):
				h.descansa(0.4)
		"golpe", "pesado":
			if gesto == "" or gesto == "golpe" and _t * _ritmo() > _ultima() + 0.16:
				if h.fsm.ordem == "pesado" and m.v > carga_v and _de_perto():
					_carrega()
				else:
					_golpeia(h.fsm.ordem == "pesado", rumo)
		"poder", "casa1", "casa2", "casa3", "casa4":
			if gesto == "":
				var casa := CombatFSM.CASAS.find(h.fsm.ordem)
				if h.caster.can_use_magic():
					_conjura(casa)
				elif casa < 0:
					_atira()
				else:
					h.fsm.gasta()
					h.jogo.hud.aviso("Essa habilidade pede os pés no chão")
		"frasco":
			if gesto == "":
				h.fsm.gasta()
				if h.frascos <= 0:
					h.jogo.hud.aviso("O frasco está vazio")
				elif h.vida < h.vida_max:
					_entra("frasco")
					h.figura.faz("beber", {"torso": true, "ritmo": 1.5, "entra": 0.1})


func _entra(g: String) -> void:
	gesto = g
	_t = 0.0
	_saiu = false


func _ritmo() -> float:
	return float(golpe.atual.get("ritmo", 1.0))


func _ultima() -> float:
	return float(golpe.atual.get("bate2", golpe.atual.bate))


func _de_perto() -> bool:
	return float(h.ficha.chega) < 9.0


## Alvo: o preso, senão quem está mais perto de para onde a câmera olha.
func _mira(ate: float) -> InimigoCalcada:
	if h.preso and h.alvo:
		return h.alvo
	var olha := -h.jogo.camara.lente.global_basis.z * Vector3(1, 0, 1)
	return h.jogo.mestre.mais_perto(h.global_position, olha.normalized(), ate)


func _ate(i: InimigoCalcada) -> Vector3:
	return ((i.global_position - h.global_position) * Vector3(1, 0, 1)).normalized()


# ---------- Golpe para o lado ----------

## Escolhe o lado: o do inimigo mais perto; sem ninguém, o da vara; sem vara, um de cada vez.
func _que_lado(rumo: Vector3, a: InimigoCalcada) -> float:
	var x := h.jogo.montaria.global_basis.x
	if a:
		var d := _ate(a).dot(x)
		if absf(d) > 0.12:
			return signf(d)
	if absf(rumo.dot(x)) > 0.35:
		return signf(rumo.dot(x))
	_vez = -_vez
	return _vez


func _golpeia(forte: bool, rumo: Vector3) -> void:
	h.fsm.gasta()
	if h.folego < 6.0:
		return
	h.folego -= 14.0 if forte else 7.0
	var m := h.jogo.montaria
	var perto := _de_perto()
	var combo: Array = h.ficha.combo
	# os dois primeiros golpes da série cortam cada um para o seu lado
	var a := h.jogo.mestre.mais_perto(h.global_position, m.frente(), float(h.ficha.chega) + 3.0 + m.v * 0.25) if perto else _mira(float(h.ficha.chega) + 4.0)
	if h.preso and h.alvo:
		a = h.alvo
	lado = _que_lado(rumo, a) if perto else 0.0
	var base: Dictionary = combo[(0 if lado > 0.0 else 1) % combo.size()] if perto else combo[golpe.passo_n % combo.size()]
	if forte:
		base = h.ficha.pesado if h.ficha.pesado.has("tiro") or not h.ficha.has("investe") else h.ficha.investe
		if base.has("circulo"):
			base = combo[0]
	golpe.passo_n += 1
	golpe.atual = h.oficio.prepara(base)
	golpe.bateu = 0
	if perto:
		golpe.atual.erase("chao")
		golpe.atual.raio = float(golpe.atual.raio) + 1.1
		var pressa := clampf(m.v / Montaria.GALOPE, 0.0, 1.0)
		# com pressa a varrida acaba mais para trás: numa arma lenta o inimigo já passou quando a pancada cai
		golpe.atual.arco = maxf(float(golpe.atual.arco), 170.0 + abre_atras * pressa)
		golpe.atual.dano = float(golpe.atual.dano) * (1.0 + peso_da_pressa * pressa)
		h.sentido = (m.frente() * 0.45 + m.global_basis.x * lado).normalized()
	else:
		h.sentido = _ate(a) if a else m.frente()
	_entra("golpe")
	h.figura.faz(golpe.atual.a, {"torso": true, "ritmo": golpe.atual.get("ritmo", 1.0), "entra": 0.07, "sai": 0.22})
	if not golpe.atual.has("tiro"):
		h.rasto.comeca(h.figura)


## Arma em frente e esporas: fere quem apanhar, com o peso do cavalo todo atrás.
func _carrega() -> void:
	h.fsm.gasta()
	if h.folego < 10.0:
		return
	h.folego -= 18.0
	var m := h.jogo.montaria
	golpe.atual = h.oficio.prepara(h.ficha.get("investe", h.ficha.combo[0]))
	golpe.atual.erase("chao")
	golpe.atual.raio = 1.9
	golpe.atual.arco = 120.0
	golpe.atual.dano = float(golpe.atual.dano) * (1.0 + carga_pressa * clampf(m.v / Montaria.GALOPE, 0.0, 1.2)) * float(m.carga())
	golpe.atual.forte = true
	golpe.bateu = 0
	lado = 0.0
	h.sentido = m.frente()
	m.esporeia()
	_entra("carga")
	h.figura.faz("investida", {"torso": true, "ritmo": 0.62, "entra": 0.1, "sai": 0.25})
	h.rasto.comeca(h.figura)


# ---------- Magia, consumível ----------

func _conjura(casa: int) -> void:
	h.fsm.gasta()
	if casa >= 0 and not h.caster.pode(casa):
		return
	if casa >= 0:
		h.jogo.partida.poder = h.caster.na_casa(casa)
	else:
		h.caster.passo = 0
	_casa = casa
	_entra("poder")
	var a := _mira(20.0)
	h.sentido = _ate(a) if a else (-h.jogo.camara.lente.global_basis.z * Vector3(1, 0, 1)).normalized()
	h.figura.faz("magia_abre" if casa >= 0 else "magia_solta", {"ritmo": 1.4 if casa >= 0 else 1.8, "torso": true, "entra": 0.08})
	if casa >= 0:
		AudioBusManager.toca("magia", h.global_position)


func _atira() -> void:
	h.fsm.gasta()
	_item = h.assinatura.item()
	if _item < 0 or not h.jogo.magia.livre(_item):
		return
	if h.assinatura.quantos(_item) <= 0 and not GameState.is_training_area:
		h.jogo.hud.aviso("Acabou: %s. Repõe-se na fogueira" % PowersRegistry.de(_item).nome)
		return
	_entra("item")
	var a := _mira(16.0)
	h.sentido = _ate(a) if a else h.jogo.montaria.frente()
	h.figura.faz("arremesso", {"torso": true, "ritmo": 1.25, "entra": 0.07, "sai": 0.22})


# ---------- Um quadro ----------

func quadro(delta: float) -> void:
	var quer := 0.0
	if gesto == "golpe" and lado != 0.0:
		var c := _t * _ritmo()
		quer = lado * debruca * smoothstep(0.0, float(golpe.atual.bate), c) * (1.0 - smoothstep(_ultima() + 0.10, float(golpe.atual.fim) + 0.1, c))
	_pende = lerpf(_pende, quer, 1.0 - exp(-16.0 * delta))
	if gesto == "":
		return
	_t += delta
	var acabou := false
	match gesto:
		"golpe":
			acabou = _anda_golpe()
		"carga":
			acabou = _anda_carga()
		"poder":
			var basico := _casa < 0
			if not _saiu and _t > (0.12 if basico else 0.30):
				_saiu = true
				if basico:
					h.caster.solta_basico()
				else:
					h.figura.faz("magia_solta", {"torso": true, "entra": 0.06, "sai": 0.3})
					h.jogo.lanca_poder()
			acabou = _t >= (0.36 if basico else 0.82)
		"item":
			if not _saiu and _t > 0.34:
				_saiu = true
				h.assinatura.gasta_item(_item)
				h.jogo.magia.lanca(_item)
			acabou = _t >= 0.74
		"frasco":
			if not _saiu and _t > 0.62:
				_saiu = true
				h.frascos -= 1
				h.recebe_vida(h.vida_max * 0.45 * (1.0 + h.jogo.partida.soma("cura")))
				AudioBusManager.toca("cura", h.global_position)
				h.jogo.efeitos.brilho(h.global_position + Vector3(0, 2.2, 0), 1.6, Color(0.9, 0.55, 0.25))
			acabou = _t >= 1.05
	if acabou:
		gesto = ""
		h.figura.solta_acao(0.22)


func _anda_golpe() -> bool:
	var g := golpe.atual
	var c := _t * _ritmo()
	if lado != 0.0:
		var m := h.jogo.montaria
		h.sentido = (m.frente() * 0.45 + m.global_basis.x * lado).normalized()
	if golpe.bateu == 0 and c >= float(g.bate) or golpe.bateu == 1 and g.has("bate2") and c >= float(g.bate2):
		golpe.bateu += 1
		golpe.pancada(varre)
		bateu.emit(golpe.hitbox.tocados())
	if golpe.hitbox.aberta: # a lâmina vai com o cavalo: apanha quem fica para trás dele
		golpe.hitbox.dir = h.sentido
		golpe.hitbox.segue(h.global_position + h.sentido * 0.5)
	if c > _ultima() + 0.16:
		h.rasto.para()
	return c >= float(g.fim)


func _anda_carga() -> bool:
	var m := h.jogo.montaria
	h.sentido = m.frente()
	if golpe.bateu == 0 and _t > 0.16:
		golpe.bateu = 1
		golpe.pancada(carga_dura - 0.16)
		_saiu = true
	if golpe.hitbox.aberta:
		golpe.hitbox.dir = h.sentido
		golpe.hitbox.segue(h.global_position + h.sentido * 2.3)
	elif golpe.bateu > 0:
		h.rasto.para()
	return _t >= carga_dura + 0.2

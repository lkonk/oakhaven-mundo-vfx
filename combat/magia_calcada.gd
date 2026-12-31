class_name MagiaCalcada
extends Node3D
## O que os poderes fazem à luta: custos, descansos, golpes no tempo certo, zonas, guardas e tempo parado.
## Lê tudo de PowersRegistry e corre no relógio da física. A imagem (VfxLancador) é só avisada: se falhar
## por falta de orçamento, a regra é a mesma.

signal lancou(i: int)

## Um lançamento em curso: {i, t, pos, dir, atos, dono?, ...}. `atos` são cópias com o seu próprio estado.
var _vivos: Array[Dictionary] = []
var _descansos := {}
var _folego := 0.0
var _muros: Array[StaticBody3D] = []
var jogo: JogoCalcada
## Onde está o reflexo que chama os inimigos (Outro de Mim); null se não houver.
var isco: Variant = null


func prepara(j: JogoCalcada) -> void:
	jogo = j
	for i in 4: # paredes que alguns poderes levantam; ficam debaixo do chão à espera
		var c := StaticBody3D.new()
		c.collision_layer = 0
		c.collision_mask = 0
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.disabled = true
		c.add_child(s)
		add_child(c)
		_muros.append(c)


# ---------- Custos ----------

func livre(i: int) -> bool:
	return _folego <= 0.0 and float(_descansos.get(i, 0.0)) <= 0.0


## 0 = pronto, 1 = acabado de lançar.
func descanso(i: int) -> float:
	var d := maxf(PowersRegistry.recarga(i), 0.1)
	return clampf(maxf(float(_descansos.get(i, 0.0)) / d, _folego / d if _folego > 0.0 else 0.0), 0.0, 1.0)


func segundos(i: int) -> float:
	return float(_descansos.get(i, 0.0))


func pode(i: int) -> bool:
	if not livre(i):
		return false
	if jogo.heroi.fulgor < float(PowersRegistry.custo(i)) - 0.001 and not GameState.is_training_area:
		jogo.hud.aviso("Falta fulgor")
		return false
	return true


func limpa() -> void:
	for v in _vivos:
		_fecha(v)
	_vivos.clear()
	_descansos.clear()
	_folego = 0.0
	isco = null
	jogo.mestre.lentos.clear()


# ---------- Lançar ----------

func lanca(i: int) -> void:
	var p := PowersRegistry.de(i)
	var h := jogo.heroi
	_folego = PowersRegistry.FOLEGO
	_descansos[i] = PowersRegistry.recarga(i) * (0.35 if GameState.is_training_area else 1.0) * h.oficio.descanso(int(p.gemas))
	if not GameState.is_training_area:
		h.fulgor -= float(PowersRegistry.custo(i))
	var a := h.alvo if h.preso else jogo.mestre.mais_perto(h.global_position, h.frente(), 18.0)
	var dir := h.frente()
	if a:
		var d := (a.global_position - h.global_position) * Vector3(1, 0, 1)
		if d.length() > 0.3:
			dir = d.normalized()
	var pos := h.global_position
	match p.mira:
		"alvo":
			pos = a.global_position if a else h.global_position + dir * 9.0
		"frente":
			pos = h.global_position + dir * float(p.longe)
	pos = jogo.chao_de(pos)
	var v := {"i": i, "t": 0.0, "pos": pos, "dir": dir, "atos": [], "alvo": a, "giro": atan2(-dir.x, -dir.z)}
	for o: Dictionary in p.get("atos", []):
		var c := o.duplicate()
		c.feito = false
		c.foi = {}
		c.q = 0.0
		(v.atos as Array).append(c)
	_vivos.append(v)
	# as cenas 0 a 11 dizem elas próprias quando batem (sinal impacto)
	var de := h.global_position
	v.imagem = jogo.vfx.lanca(i, de, pos if p.mira != "eu" and p.mira != "segue" else de + dir * 0.01, h)
	_abre_clareira(i, p, pos, dir)
	AudioBusManager.poder(p, h.global_position, pos)
	lancou.emit(i)


## A relva deita-se onde o poder vai bater, para se ver o desenho no chão.
func _abre_clareira(i: int, p: Dictionary, pos: Vector3, dir: Vector3) -> void:
	var c := PowersRegistry.cores(i)
	var cor := (c[0] as Color).lerp(c[1], 0.25)
	var bate := PowersRegistry.aviso(i)
	var de := bate * 0.35
	var dura := PowersRegistry.duracao(i) - de
	if float(p.raio) > 2.5 and p.mira != "segue":
		RelvaMundo.clareira(pos, float(p.raio) * 1.05, cor, de, dura)
		return
	for a: Dictionary in p.get("atos", []):
		if a.has("meia"): # o que anda em linha: vaga, legião, costelas
			RelvaMundo.clareira(pos + dir * float(a.meia) * 0.6, float(a.meia), cor, de, dura, dir, float(a.v) * float(a.dur))
			return


## Uma cena própria (0 a 11) bateu.
func bateu(i: int, pos: Vector3, raio: float) -> void:
	var p := PowersRegistry.de(i)
	_fere(p, pos, raio, 1.0, {"empurra": 4.0, "efeito": p.get("efeito", []), "puxa": p.get("puxa", 0.0)})


func _dano(p: Dictionary) -> float:
	# os feitiços crescem com a Fé; o que se faz com o corpo, com a Força
	return float(p.dano) * (jogo.partida.fe() if String(p.get("tipo", "feitico")) == "feitico" else jogo.partida.forca()) * jogo.heroi.fsm.bonus()


## Um golpe redondo. Devolve quantos apanhou.
func _fere(p: Dictionary, pos: Vector3, raio: float, x: float, a: Dictionary) -> int:
	var n := 0
	jogo.objetos.feitico(PowersRegistry.CATEGORIAS[p.id], pos, raio, Vector3.ZERO, a)
	for i in jogo.mestre.vivos():
		var d := (i.global_position - pos) * Vector3(1, 0, 1)
		if d.length() > raio + i.ficha.raio or absf(i.global_position.y - pos.y) > 4.5:
			continue
		_acerta(i, p, x, pos, a)
		n += 1
	if n > 0 and x * float(p.dano) > 20.0:
		jogo.impacto.para(clampf(0.03 + 0.00045 * x * float(p.dano), 0.04, 0.12))
	return n


func _acerta(i: InimigoCalcada, p: Dictionary, x: float, de: Vector3, a: Dictionary) -> void:
	var e: Array = a.get("efeito", [])
	var tipo: String = p.get("tipo", "feitico")
	var qual: String = PowersRegistry.CATEGORIAS[p.id]
	if i.guarda != "" and not i.embate(i._peso_na_guarda(tipo, qual, 0.0) * (1.0 if x >= 0.5 or qual == i.guarda else 0.35)):
		# a guarda mágica engole o efeito; só um resto do dano passa
		if x * float(p.dano) > 0.0:
			i.leva(x * _dano(p) * InimigoCalcada.PASSA_GUARDA, de, 0.0, "resto")
		return
	if not e.is_empty():
		i.sofre(e[0], float(e[1]), float(e[2]) * (jogo.partida.fe() if e[0] in ["queima", "veneno"] else 1.0), de)
	if float(a.get("puxa", 0.0)) > 0.0:
		i.puxa_para(de, float(a.puxa))
	if x * float(p.dano) <= 0.0:
		return
	if a.has("executa") and not i.ficha.chefe and i.vida < i.vida_cheia * float(a.executa): # quem já vai mal não se levanta
		x = maxf(x, 1.05 * i.vida_cheia / maxf(_dano(p), 1.0))
	if i.guarda_conta(x * _dano(p)): # preso nas engrenagens: paga no fim
		return
	var empurra := float(a.get("empurra", 1.0))
	i.leva(x * _dano(p) * (PowersRegistry.NO_CHEFE if i.ficha.chefe else 1.0), de, empurra, tipo, qual)
	if i.ativo and not i.morto:
		if qual == "forca" and empurra >= 7.0: # Força: voa para longe, e o que encontrar magoa-o
			var fora := ((i.global_position - de) * Vector3(1, 0, 1)).normalized()
			i.arremessa(fora * empurra * 0.85 + Vector3(0, 3.4 + empurra * 0.12, 0))
		elif a.has("traz"): # Controle: vem pelo ar até à ponta da arma
			var ate := (jogo.heroi.global_position - i.global_position) * Vector3(1, 0, 1)
			i.arremessa(ate.normalized() * clampf((ate.length() - 1.7) * 1.7, 0.0, float(a.traz)) + Vector3(0, 4.6, 0))
	if float(a.get("abala", 0.0)) > 0.0:
		i.abala(float(a.abala))
	jogo.heroi.fsm.elo("feitico" if tipo == "feitico" else "tecnica")
	if a.has("assinala"):
		jogo.heroi.traco.assinala(i)
	if tipo != "item":
		jogo.heroi.oficio.feitico(i, de, tipo)


## Uma pancada que acerta adianta os descansos.
func adianta(seg: float) -> void:
	if seg > 0.0:
		for i: int in _descansos:
			_descansos[i] = maxf(float(_descansos[i]) - seg, 0.0)


# ---------- O que protege ----------

## Um tiro inimigo passou em `onde`: "" segue, "engole" some, "devolve" volta para quem o mandou.
func apara_tiro(onde: Vector3) -> String:
	for v in _vivos:
		for a: Dictionary in v.atos:
			if a.faz != "guarda" or String(a.tiros) == "" or not a.feito or a.get("fim", false):
				continue
			var c: Vector3 = v.pos if a.get("fica", false) else jogo.heroi.global_position
			var d := (onde - c) * Vector3(1, 0, 1)
			if d.length() < float(a.raio) and (not a.get("fica", false) or absf(d.dot(v.dir)) < 1.1):
				return a.tiros
	return ""


## Quanto do dano passa às guardas acesas (1 = todo).
func passa_dano() -> float:
	var q := 1.0
	for v in _vivos:
		for a: Dictionary in v.atos:
			if a.faz == "guarda" and a.feito and not a.get("fim", false):
				q = minf(q, 1.0 - float(a.corta))
	return q


func em_curso(id := "") -> int:
	return _vivos.size() if id == "" else _vivos.filter(func(v: Dictionary) -> bool: return PowersRegistry.de(v.i).id == id).size()


# ---------- Relógio ----------

func _physics_process(delta: float) -> void:
	if jogo == null or not jogo.pronto:
		return
	_folego = maxf(_folego - delta, 0.0)
	for i: int in _descansos.keys():
		_descansos[i] = maxf(float(_descansos[i]) - delta, 0.0)
	for v in _vivos:
		v.t = float(v.t) + delta
		var p := PowersRegistry.de(v.i)
		if p.mira == "segue":
			v.pos = jogo.heroi.global_position
		for a: Dictionary in v.atos:
			_ato(v, p, a, delta)
	var acabou := false
	for v in _vivos:
		if float(v.t) > PowersRegistry.duracao(v.i):
			_fecha(v)
			v.fim = true
			acabou = true
	if acabou:
		_vivos = _vivos.filter(func(v: Dictionary) -> bool: return not v.has("fim"))


func _fecha(v: Dictionary) -> void:
	for a: Dictionary in v.atos:
		_larga(a)


## O que um ato deixou de pé e tem de se desfazer.
func _larga(a: Dictionary) -> void:
	match a.faz:
		"muro":
			_baixa_muro(a)
		"isco":
			isco = null
		"tempo":
			jogo.mestre.lentos.erase(a)
		"encanta":
			if a.feito:
				jogo.heroi.oficio.encanto = {}
		"malho":
			if a.feito:
				jogo.heroi.apanha_arma()


## Batidas a intervalos: quantas couberam neste quadro.
func _cadencia(a: Dictionary, delta: float) -> bool:
	a.q = float(a.q) - delta
	if float(a.q) <= 0.0:
		a.q = float(a.q) + float(a.cada)
		return true
	return false


func _ato(v: Dictionary, p: Dictionary, a: Dictionary, delta: float) -> void:
	var t: float = v.t
	var h := jogo.heroi
	if a.has("de"):
		if t < float(a.de) or a.get("fim", false):
			return
		if t > float(a.ate):
			a.fim = true
			_larga(a)
			return
	elif t < float(a.t):
		return
	match a.faz:
		"fere":
			if a.feito:
				return
			a.feito = true
			var onde: Vector3 = jogo.chao_de((v.pos as Vector3) + (v.dir as Vector3) * float(a.a)) if a.has("a") else v.pos
			_fere(p, onde, a.raio, a.x, a)
			if a.get("paga", false):
				for i in jogo.mestre.vivos():
					i.paga_conta()
			jogo.impacto.abana(clampf(float(a.raio) * 0.11 * clampf(float(p.dano) * float(a.x) / 70.0, 0.4, 1.4), 0.1, 0.95))
			AudioBusManager.impacto_de(p, onde, float(p.dano) * float(a.x))
		"feixe":
			_feixe(v, p, a, t - float(a.de))
		"zona":
			if float(a.get("puxa", 0.0)) > 0.0:
				for i in jogo.mestre.vivos():
					if ((i.global_position - v.pos) * Vector3(1, 0, 1)).length() < float(a.raio) + i.ficha.raio:
						i.puxa_para(v.pos, a.puxa)
			if not h.morto and h.global_position.distance_to(v.pos) < float(a.raio):
				if a.has("cura"):
					h.recebe_vida(float(a.cura) * jogo.partida.fe() * delta)
				if a.has("folego"):
					h.folego = minf(h.folego + float(a.folego) * delta, h.folego_max)
			if _cadencia(a, delta):
				jogo.objetos.feitico(PowersRegistry.CATEGORIAS[p.id], v.pos, a.raio, Vector3.ZERO, a)
				var c := a.duplicate()
				c.erase("puxa")
				for i in jogo.mestre.vivos():
					if ((i.global_position - v.pos) * Vector3(1, 0, 1)).length() < float(a.raio) + i.ficha.raio and absf(i.global_position.y - (v.pos as Vector3).y) < 4.5:
						_acerta(i, p, a.x, v.pos, c)
		"vaga":
			_vaga(v, p, a, t - float(a.t), delta)
		"leque":
			var r := (t - float(a.t)) * float(a.v)
			if r > float(a.longe):
				return
			if not a.feito:
				a.feito = true
				jogo.objetos.feitico(PowersRegistry.CATEGORIAS[p.id], v.pos + v.dir * float(a.longe) * 0.5, float(a.longe) * 0.5, v.dir, a)
			for i in jogo.mestre.vivos():
				var d: Vector3 = (i.global_position - v.pos) * Vector3(1, 0, 1)
				if not (a.foi as Dictionary).has(i) and d.length() < r + i.ficha.raio + 0.4 and rad_to_deg(d.angle_to(v.dir)) < float(a.arco) * 0.5 + 6.0:
					a.foi[i] = true
					_acerta(i, p, a.x, v.pos, a)
					jogo.impacto.para(0.035)
		"cone":
			if _cadencia(a, delta):
				var f := h.frente()
				for i in jogo.mestre.vivos():
					var d := (i.global_position - h.global_position) * Vector3(1, 0, 1)
					if d.length() < float(a.longe) + i.ficha.raio and (d.length() < 1.2 or rad_to_deg(d.angle_to(f)) < float(a.arco) * 0.5):
						_acerta(i, p, a.x, h.global_position, a)
				jogo.impacto.abana(0.16)
		"tiros":
			if a.feito:
				return
			a.feito = true
			var alvo: InimigoCalcada = v.alvo if is_instance_valid(v.alvo) else null
			for k in int(a.quantos):
				var g := (k - (int(a.quantos) - 1) * 0.5) * float(a.abre)
				var d := (v.dir as Vector3).rotated(Vector3.UP, g) + Vector3(0, 0.25, 0)
				jogo.atira(h.mao_livre(), alvo, float(a.x) * _dano(p), "magia", d.normalized(), a.get("efeito", []))
		"guarda":
			a.feito = true
			if t > float(a.t) + float(a.dur):
				a.fim = true
			elif a.has("cura") and not a.get("fim", false):
				h.recebe_vida(float(a.cura) * jogo.partida.fe() * delta)
		"investida", "recua", "salto", "impulso":
			if not a.feito:
				a.feito = true
				h.leva_poder(a, v.dir, v.pos)
			if a.faz == "investida" and t < float(a.t) + float(a.dur):
				for i in jogo.mestre.vivos():
					if not (a.foi as Dictionary).has(i) and ((i.global_position - h.global_position) * Vector3(1, 0, 1)).length() < i.ficha.raio + 1.0:
						a.foi[i] = true
						_acerta(i, p, a.x, h.global_position - v.dir, a)
		"isco":
			isco = v.pos
		"alento":
			h.folego = minf(h.folego + float(a.folego) * delta, h.folego_max)
		"encanta":
			if not a.feito:
				a.feito = true
				h.oficio.encanto = a
		"malho":
			if not a.feito:
				a.feito = true
				h.figura.arma.visible = false
		"tempo":
			if not a.feito:
				a.feito = true
				a.pos = v.pos
				jogo.mestre.lentos.append(a)
		"lutadores":
			_lutadores(v, p, a, delta)
		"chuva":
			_chuva(v, p, a, t)
		"muro":
			if not a.feito:
				a.feito = true
				_ergue_muro(v, a)


## Frente que corre pelo chão: apanha cada um uma vez e empurra-o no sentido dela.
func _vaga(v: Dictionary, p: Dictionary, a: Dictionary, t: float, delta: float) -> void:
	if t > float(a.dur):
		return
	if not a.has("onde"):
		a.onde = v.pos
		if PowersRegistry.de(v.i).mira == "segue":
			v.dir = jogo.heroi.frente()
			a.onde = jogo.heroi.global_position
		a.dir = v.dir
		if a.has("de_lado"): # varre de um lado ao outro: começa à direita e corre para a esquerda
			var direita := (v.dir as Vector3).cross(Vector3.UP)
			a.onde = (a.onde as Vector3) + direita * float(a.de_lado)
			a.dir = -direita
	var dir: Vector3 = a.dir
	a.onde = (a.onde as Vector3) + dir * float(a.v) * delta
	var onde: Vector3 = a.onde
	jogo.objetos.feitico(PowersRegistry.CATEGORIAS[p.id], onde, float(a.meia), dir, a)
	for i in jogo.mestre.vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		var u := d.dot(dir)
		var l := absf(d.dot(Vector3(-dir.z, 0, dir.x)))
		if absf(u) > 1.6 + i.ficha.raio or l > float(a.meia) + i.ficha.raio or absf(i.global_position.y - onde.y) > 5.0:
			continue
		if a.get("arrasta", false) and not i.ficha.chefe:
			i.puxa_para(onde + dir * 2.0, float(a.v) * 0.8)
		if (a.foi as Dictionary).has(i):
			continue
		a.foi[i] = true
		_acerta(i, p, a.x, i.global_position - dir, a)
		jogo.impacto.para(0.05)
		jogo.impacto.abana(0.35)
		AudioBusManager.impacto_de(p, i.global_position, float(p.dano) * 0.7)


## Dois feixes opostos que rodam a partir do centro (o farol): cada volta apanha cada um uma vez.
func _feixe(v: Dictionary, p: Dictionary, a: Dictionary, t: float) -> void:
	var g := float(v.giro) + float(a.v) * t
	var dir := Vector3(-sin(g), 0, -cos(g))
	for i in jogo.mestre.vivos():
		var d: Vector3 = (i.global_position - v.pos) * Vector3(1, 0, 1)
		if absf(d.dot(dir)) > float(a.longe) or absf(d.dot(Vector3(-dir.z, 0, dir.x))) > float(a.largura) + i.ficha.raio:
			continue
		if t - float((a.foi as Dictionary).get(i, -9.0)) < 0.6 * PI / absf(float(a.v)):
			continue
		a.foi[i] = t
		_acerta(i, p, a.x, v.pos, a)
		jogo.impacto.para(0.03)
		AudioBusManager.impacto_de(p, i.global_position, float(p.dano) * float(a.x))


## Espadas que rodam com o herói, serpes cravadas no chão: cada uma escolhe quem está perto.
func _lutadores(v: Dictionary, p: Dictionary, a: Dictionary, delta: float) -> void:
	if not a.has("esperas"):
		a.esperas = []
		for k in int(a.quantos):
			(a.esperas as Array).append(0.25 + 0.3 * k)
	for k in int(a.quantos):
		a.esperas[k] = float(a.esperas[k]) - delta
		if float(a.esperas[k]) > 0.0:
			continue
		var de: Vector3 = jogo.heroi.global_position
		if a.em == "chao":
			var g := TAU * k / float(a.quantos)
			de = (v.pos as Vector3) + Vector3(cos(g), 0, sin(g)) * float(a.raio)
		var i := jogo.mestre.mais_perto(de, v.dir, a.alcance)
		if i == null:
			a.esperas[k] = 0.15
			continue
		a.esperas[k] = float(a.cada)
		_acerta(i, p, a.x, de, a)
		jogo.impacto.para(0.03)
		if v.imagem:
			v.imagem.bate_em(k, i.global_position + Vector3(0, i.ficha.altura * 0.55, 0))
		AudioBusManager.impacto_de(p, i.global_position, 24.0)


## Pancadas pequenas em pontos espalhados (os mesmos que a imagem usa), a compasso.
func _chuva(v: Dictionary, p: Dictionary, a: Dictionary, t: float) -> void:
	var n := int(a.quantos)
	var ja := clampi(int((t - float(a.de)) / (float(a.ate) - float(a.de)) * n) + 1, 0, n)
	for k in range(int(a.q), ja):
		var o := PowersRegistry.espalha(k, n, a.raio)
		var q := jogo.chao_de((v.pos as Vector3) + o)
		_fere(p, q, a.cada_raio, a.x, a)
		jogo.impacto.abana(0.2)
		AudioBusManager.impacto_de(p, q, 20.0)
	a.q = ja


func _ergue_muro(v: Dictionary, a: Dictionary) -> void:
	var usa := []
	var b := Basis(Vector3.UP, float(v.giro))
	for q: Array in a.pecas:
		for c in _muros:
			var s: CollisionShape3D = c.get_child(0)
			if s.disabled and c not in usa:
				var onde := jogo.chao_de((v.pos as Vector3) + b * Vector3(q[0], 0, q[1]))
				(s.shape as BoxShape3D).size = Vector3(q[2], float(q[4]) + 1.0, q[3])
				c.global_transform = Transform3D(b * Basis(Vector3.UP, float(q[5]) if q.size() > 5 else 0.0), onde + Vector3(0, float(q[4]) * 0.5 - 0.5, 0))
				c.collision_layer = 1
				s.disabled = false
				usa.append(c)
				break
	a.muros = usa


func _baixa_muro(a: Dictionary) -> void:
	for c: StaticBody3D in a.get("muros", []):
		c.collision_layer = 0
		(c.get_child(0) as CollisionShape3D).disabled = true
	a.muros = []

class_name FundosCalcada
extends Node3D
## As dez masmorras: a boca à superfície, o enigma da sala do meio, o guardião e a fonte que ensina.
## Lá em baixo o dia não anda. Quem cai volta à última fogueira e a masmorra fecha-se.

const CORES: Array[Color] = [Color(0.37, 0.82, 1.0), Color(1.0, 0.69, 0.29), Color(1.0, 0.36, 0.30), Color(0.54, 0.94, 0.44)]
const NOME_COR: Array[String] = ["azul", "dourado", "vermelho", "verde"]
const DUREZA := {"paul": 2, "lumes": 3, "reis": 4, "roxo": 4, "brasa": 4, "papoila": 5, "neve": 5, "azul": 5, "lua": 6, "outono": 6}
const DICA := {
	"sinos": "Quatro sinos. Ouve a ordem na pedra do meio e repete-a.",
	"tochas": "Cinco taças de fogo. Mexer numa mexe nas vizinhas. Acende-as todas.",
	"lajes": "Só um caminho aguenta o teu peso. A pedra da entrada mostra-o por um instante.",
	"espelhos": "Roda os espelhos até a luz chegar ao cristal do fundo."}

var jogo: JogoCalcada
var reg := ""
var fundo: FundoCalcada
var _bocas := {}
var _pecas: Array[Dictionary] = []
var _resolvido := false
var _guarda: InimigoCalcada
var _caiu := false
var _bebeu := false
var _golpe := 0.0
var _por_cair: Array[Dictionary] = []
var _povoadas := {}
var _ordem: Array = []
var _feito: Array = []
var _raio: MeshInstance3D
var _t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	var todas: Dictionary = RegrasCalcada.t("bocas")
	for k: String in todas:
		var b: Dictionary = todas[k]
		var y := jogo.mundo.altura(b.x, b.z)
		_bocas[k] = ObjetosQuest.poe(self, "boca", Vector3(b.x, y - 0.05, b.z), b.ry)
		var c := StaticBody3D.new()
		c.collision_layer = 1 | RelevoMundo.CAMADA_CAMARA
		var f := BoxShape3D.new()
		f.size = Vector3(3.0, 2.4, 1.4)
		var s := CollisionShape3D.new()
		s.shape = f
		s.position = Vector3(0, 1.2, -1.4)
		c.add_child(s)
		_bocas[k].add_child(c)


func p() -> Partida:
	return jogo.partida


func ativo() -> bool:
	return fundo != null


func onde(k: String) -> Vector2:
	var b: Dictionary = RegrasCalcada.t("bocas")[k]
	return Vector2(b.x + sin(b.ry) * 1.8, b.z + cos(b.ry) * 1.8)


func _f() -> Dictionary:
	return RegrasCalcada.t("fundos")[reg]


# ---------- Entrar e sair ----------

func _pergunta(k: String) -> void:
	var f: Dictionary = RegrasCalcada.t("fundos")[k]
	var painel := jogo.painel
	jogo.heroi.mover = Vector2.ZERO
	painel._abre({"tipo": "folha", "titulo": f.nome, "sub": f.sub, "texto": "%s\n\nGuarda-a %s. O dia espera por ti cá em cima." % [DICA[f.enigma], f.guarda.nome], "itens": [painel.item("Descer", "Gente do nível %d. O cavalo fica." % (int(DUREZA[k]) * 2), entra.bind(k), false, false, {"icone": "gruta"}), painel.item("Ainda não", "", painel._retoma, false, false, {"icone": "sair"})], "volta": painel._retoma})


func entra(k: String) -> void:
	jogo.painel.fecha()
	reg = k
	var f := _f()
	jogo.mestre.pede((f.gente as Array) + [f.guarda.t])
	await jogo.muda_para(FundoCalcada.SITIO + Vector3(0, 0, 5 * FundoCalcada.L), PI, _constroi)
	jogo.hud.titulo(f.nome, f.sub)


func _constroi() -> void:
	jogo._recolhe_dia()
	fundo = FundoCalcada.new()
	jogo.mundo.add_child(fundo)
	fundo.global_position = FundoCalcada.SITIO
	fundo.ergue(reg, _f(), RegrasCalcada.t("fundos").keys().find(reg))
	jogo.mundo.desce(fundo.tom, fundo.luz)
	jogo.montaria.visible = false
	_resolvido = false
	_caiu = false
	_bebeu = false
	_guarda = null
	_povoadas = {}
	_feito = []
	_por_cair.clear()
	_enigma()
	AudioBusManager.musica("noite")


## Sai para a boca, ou é largada por quem caiu ou viajou.
func sai() -> void:
	var o := onde(reg)
	await jogo.muda_para(Vector3(o.x, 0, o.y), RegrasCalcada.t("bocas")[reg].ry + PI, larga)
	SaveManager.grava()


func larga() -> void:
	if fundo == null:
		return
	fundo.queue_free()
	fundo = null
	_pecas.clear()
	_raio = null
	jogo.mestre.recolhe_tudo()
	jogo.mundo.sobe()
	jogo.montaria.visible = true
	AudioBusManager.musica("dia" if p().fase != "tarde" else "tarde")


# ---------- O que se pode tocar ----------

func usaveis(prova: Callable) -> void:
	if fundo == null:
		if p().fase == "noite" or GameState.is_training_area:
			return
		for k: String in _bocas:
			var o := onde(k)
			var b := (_bocas[k] as Node3D).global_position
			if b.distance_to(jogo.heroi.global_position) > 40.0:
				continue
			if k not in p().bocas:
				p().bocas.append(k)
				jogo.hud.titulo("Há degraus aqui", String(RegrasCalcada.t("fundos")[k].nome))
			prova.call(Vector3(o.x, b.y, o.y), "Descer: " + String(RegrasCalcada.t("fundos")[k].nome), _pergunta.bind(k), 3.2)
		return
	prova.call(fundo.em("subida", 0.0, -0.75), "Subir para a luz", sai, 2.2)
	prova.call(fundo.em("subida", 0.75, 0.6), "Ler a pedra", _le_pedra, 2.0)
	if not p().arcas.has("fundo_" + reg):
		prova.call(fundo.em("segredo"), "Abrir a arca", _arca, 2.2)
	if not _resolvido:
		for i in _pecas.size():
			var q := _pecas[i]
			if q.has("texto"):
				prova.call(q.p, q.texto, _mexe.bind(i), 2.0)
	if _caiu and not _bebeu:
		prova.call(fundo.em("fonte"), "Beber da fonte", _bebe, 2.6)
	elif _bebeu:
		prova.call(fundo.em("fonte"), "Subir para a luz", sai, 2.6)


func _le_pedra() -> void:
	var painel := jogo.painel
	painel._abre({"tipo": "folha", "titulo": "Na pedra da entrada", "texto": String(_f().pedra) + "\n\n" + DICA[_f().enigma], "itens": [painel.item("Seguir", "", painel._retoma, false, false, {"icone": "sair"})], "volta": painel._retoma})
	if _f().enigma == "lajes" and not _resolvido:
		_mostra_lajes(6.0)


func _arca() -> void:
	p().arcas.append("fundo_" + reg)
	AudioBusManager.toca("arca", jogo.heroi.global_position)
	jogo.efeitos.brilho(fundo.em("segredo") + Vector3(0, 0.9, 0), 2.2, Color(0.95, 0.75, 0.35))
	jogo._premio({"ouro": 60 + 15 * int(DUREZA[reg]), "ferro": 4})
	jogo._deixa_peca(RegrasCalcada.gera(p(), DUREZA[reg], {"min": 1, "sorte": 0.8}))


func _bebe() -> void:
	_bebeu = true
	jogo.heroi.cura_tudo()
	jogo.efeitos.brilho(fundo.em("fonte") + Vector3(0, 1.4, 0), 4.0, fundo.brilho)
	AudioBusManager.diz("magia")
	if reg in p().fundos:
		return
	p().fundos.append(reg)
	p().conta("fundos")
	p().ganha("xp", 220)
	p().lumes += 1
	var i := p().poder_novo()
	if i >= 0:
		p().aprende(i)
	else:
		p().pontos += 2
		jogo.hud.titulo(_f().nome, "Dois pontos de atributo e um lume de talento.")
	jogo._deixa_peca(RegrasCalcada.gera(p(), DUREZA[reg], {"min": 2}))
	jogo.ganha_runa()
	if p().cron.segue == "boca_" + reg:
		p().cron.segue = ""
	SaveManager.grava()


# ---------- Enigmas ----------

func _enigma() -> void:
	_pecas.clear()
	var tipo: String = _f().enigma
	ObjetosQuest.poe(fundo, "ardosia", fundo.em("subida", 0.75, 0.6), PI * 0.5)
	if not p().arcas.has("fundo_" + reg):
		var a := MeshInstance3D.new()
		a.mesh = PecasCalcada.da("arca")
		fundo.add_child(a)
		a.global_position = fundo.em("segredo")
	_fonte()
	match tipo:
		"sinos":
			_ordem = []
			for i in 4:
				_ordem.append(randi() % 4)
			for i in 4:
				var u := 0.6 if i in [1, 2] else -0.6
				var v := 0.6 if i > 1 else -0.6
				var m := ObjetosQuest.poe(fundo, "sino", fundo.em("enigma", u, v), 0.0, false)
				_pecas.append({"p": m.global_position, "texto": "Tocar o sino " + NOME_COR[i], "luz": _lume(m.global_position + Vector3(0, 2.6, 0), CORES[i], 0.5)})
			ObjetosQuest.poe(fundo, "ardosia", fundo.em("enigma"), 0.0)
			_pecas.append({"p": fundo.em("enigma"), "texto": "Ouvir a ordem"})
		"tochas":
			for i in 5:
				var a := 0.6 + TAU * i / 5.0
				var q := fundo.em("enigma", sin(a) * 0.68, cos(a) * 0.68)
				var m := ObjetosQuest.poe(fundo, "sinal", q, a, false)
				_pecas.append({"p": m.global_position, "texto": "Mexer no fogo", "on": true, "luz": _lume(q + Vector3(0, 1.75, 0), fundo.luz, 1.5)})
			for i: int in [0, 2, 3]:
				_vira(i)
			if _pecas.all(func(q: Dictionary) -> bool: return q.on):
				_vira(1)
		"lajes":
			_faz_lajes()
		"espelhos":
			_faz_espelhos()


func _lume(q: Vector3, cor: Color, forca: float) -> Node3D:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.42
	n.mesh = s
	n.material_override = ObjetosQuest.luz(cor, 3.0)
	fundo.add_child(n)
	n.global_position = q
	VfxForja.luz(n, cor, 5.0, forca)
	return n


func _vira(i: int) -> void:
	for k: int in [i, posmod(i - 1, 5), posmod(i + 1, 5)]:
		_pecas[k].on = not _pecas[k].on
		(_pecas[k].luz as Node3D).visible = _pecas[k].on


func _mexe(i: int) -> void:
	match String(_f().enigma):
		"sinos":
			if i == 4:
				_toca_ordem()
				return
			_soa(i)
			_feito.append(i)
			if _feito[-1] != _ordem[_feito.size() - 1]:
				_feito = []
				jogo.hud.aviso("Não era este")
				_emboscada()
			elif _feito.size() == _ordem.size():
				_abriu()
		"tochas":
			_vira(i)
			AudioBusManager.toca("acende", _pecas[i].p)
			if _pecas.all(func(q: Dictionary) -> bool: return q.on):
				_abriu()
		"lajes":
			_abriu()
		"espelhos":
			if i < 3:
				_pecas[i].v = (int(_pecas[i].v) + 1) % 4
				AudioBusManager.toca("metal", _pecas[i].p)
				_risca()


func _soa(i: int) -> void:
	AudioBusManager.toca("sino_pequeno" if AudioBusManager.has_method("tem") and AudioBusManager.call("tem", "sino_pequeno") else "metal", _pecas[i].p, 3.0)
	jogo.efeitos.brilho(_pecas[i].p + Vector3(0, 1.7, 0), 2.4, CORES[i])


func _toca_ordem() -> void:
	_feito = []
	for i: int in _ordem:
		if fundo == null:
			return
		_soa(i)
		await get_tree().create_timer(0.75).timeout


func _emboscada() -> void:
	var f := _f()
	for k in 2:
		var o := fundo.em("enigma", randf_range(-0.7, 0.7), randf_range(-0.7, 0.7))
		var i := jogo._nasce((f.gente as Array).pick_random(), o.x, o.z, "acaso", {"perigo": DUREZA[reg]})
		if i:
			i.furia = true


func _abriu() -> void:
	_resolvido = true
	fundo.abre_portao(0)
	AudioBusManager.diz("badalada")
	p().ganha("xp", 60)
	jogo.hud.titulo("O portão abriu-se", String(_f().guarda.nome) + " está do outro lado.")


# Lajes: cinco por cinco, e um só caminho até ao meio.

func _faz_lajes() -> void:
	const N := 5
	const W := 1.75
	var bom := {Vector2i(2, 2): true}
	var k := Vector2i(2, 2)
	while k.y > 0 or bom.size() < 7: # anda do meio até à beira por onde se entra
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, -1), Vector2i(0, 1)].pick_random()
		var q := k + d
		if q.x < 0 or q.y < 0 or q.x >= N or q.y >= N:
			continue
		k = q
		bom[k] = true
		if bom.size() > 14:
			break
	while k.y > 0:
		k.y -= 1
		bom[k] = true
	var meio := fundo.em("enigma")
	for x in N:
		for z in N:
			var st := PecasCalcada._st()
			PecasCalcada.cx(st, Vector3.ZERO, Vector3(W - 0.12, 0.10, W - 0.12))
			var m := MeshInstance3D.new()
			m.mesh = PecasCalcada._fecha([st, PecasCalcada.laje()])
			fundo.add_child(m)
			m.global_position = meio + Vector3((x - 2) * W, 0.02, (z - 2) * W)
			_pecas.append({"p": m.global_position, "no": m, "bom": bom.has(Vector2i(x, z)), "meio": x == 2 and z == 2})
	for q in _pecas:
		if q.meio:
			q.texto = "Levantar a pedra de luz"
			q.luz = _lume(q.p + Vector3(0, 1.2, 0), fundo.brilho, 1.2)


func _mostra_lajes(seg: float) -> void:
	for q in _pecas:
		if q.has("bom") and q.bom:
			(q.no as MeshInstance3D).material_overlay = ObjetosQuest.luz(fundo.brilho, 1.2)
	await get_tree().create_timer(seg).timeout
	for q in _pecas:
		if q.has("no") and is_instance_valid(q.no):
			(q.no as MeshInstance3D).material_overlay = null


func _pisa_lajes() -> void:
	var h := jogo.heroi.global_position
	if not jogo.heroi.is_on_floor():
		return
	for q in _pecas:
		if q.has("bom") and not q.bom and absf(h.x - q.p.x) < 0.8 and absf(h.z - q.p.z) < 0.8:
			jogo.efeitos.pancada(q.p, 1.2)
			jogo.heroi.leva(14.0, q.p + Vector3(0, 0, 1), true)
			jogo.hud.aviso("A laje cedeu")
			jogo.heroi.global_position = fundo.em("enigma", 0.0, -0.88)
			_mostra_lajes(2.2)
			return


# Espelhos: a luz entra por um canto, salta de espelho em espelho e tem de chegar ao cristal.

func _faz_espelhos() -> void:
	var l := [Vector2(-0.55, 0.45), Vector2(0.5, 0.55), Vector2(0.45, -0.5)]
	for i in 3:
		var q := fundo.em("enigma", l[i].x, l[i].y)
		var st := PecasCalcada._st()
		PecasCalcada.tubo(st, Vector3.ZERO, Vector3(0, 0.9, 0), 0.3, 0.12, 8)
		PecasCalcada.cx(st, Vector3(0, 1.5, 0.05), Vector3(0.9, 1.3, 0.08))
		var vidro := PecasCalcada._st()
		PecasCalcada.cx(vidro, Vector3(0, 1.5, -0.01), Vector3(0.74, 1.12, 0.05))
		var m := MeshInstance3D.new()
		m.mesh = PecasCalcada._fecha([st, PecasCalcada.bronze(), vidro, ObjetosQuest.luz(Color(0.75, 0.9, 1.0), 0.5)])
		fundo.add_child(m)
		m.global_position = q
		_pecas.append({"p": q, "texto": "Rodar o espelho", "v": (1 + randi() % 3), "certo": 0, "no": m})
	var fim := fundo.em("enigma", -0.55, -0.6)
	_pecas.append({"p": fim, "luz": _lume(fim + Vector3(0, 1.5, 0), fundo.brilho, 0.3)})
	_raio = MeshInstance3D.new()
	_raio.material_override = ObjetosQuest.luz(fundo.luz, 3.2)
	fundo.add_child(_raio)
	_risca()


func _risca() -> void:
	var st := PecasCalcada._st()
	var alto := Vector3(0, 1.5, 0)
	var de := fundo.em("enigma", -0.98, 0.45) + alto
	var bem := true
	for i in 4:
		var ate: Vector3 = _pecas[i].p + alto
		PecasCalcada.tubo(st, de, ate, 0.035, 0.035, 5)
		if i == 3:
			break
		# virado para o seguinte, ou um quarto de volta ao lado, e aí perde-se na parede
		var certo: Vector3 = (_pecas[i + 1].p as Vector3) - (_pecas[i].p as Vector3)
		var v: int = _pecas[i].v
		var vai := certo.normalized().rotated(Vector3.UP, v * PI * 0.5)
		(_pecas[i].no as Node3D).look_at((_pecas[i].p as Vector3) + (vai + (de - ate).normalized() * 0.999).normalized())
		de = ate
		if v != 0:
			PecasCalcada.tubo(st, de, de + vai * 3.4, 0.035, 0.01, 5)
			bem = false
			break
	_raio.mesh = st.commit()
	_raio.global_transform = Transform3D.IDENTITY
	if bem and not _resolvido:
		(_pecas[3].luz as Node3D).scale = Vector3.ONE * 2.2
		_abriu()


func _fonte() -> void:
	var st := PecasCalcada._st()
	PecasCalcada.roda_em(st, Vector3.ZERO, [[0.0, 0.0], [1.5, 0.0], [1.6, 0.45], [1.35, 0.45], [1.25, 0.25], [0.0, 0.25]], 18)
	PecasCalcada.roda_em(st, Vector3(0, 0.2, 0), [[0.28, 0.0], [0.18, 0.7], [0.75, 0.95], [0.68, 1.0], [0.0, 0.85]], 14)
	var agua := PecasCalcada._st()
	PecasCalcada.roda_em(agua, Vector3(0, 0.36, 0), [[0.0, 0.0], [1.3, 0.0], [0.0, 0.01]], 18)
	var m := MeshInstance3D.new()
	m.mesh = PecasCalcada._fecha([st, PecasCalcada.silhar(), agua, ObjetosQuest.luz(fundo.brilho, 1.4)])
	fundo.add_child(m)
	m.global_position = fundo.em("fonte")
	VfxForja.faiscas(m, 30, 1.6, fundo.brilho, Vector2(0.6, 1.8), {"raio": 0.5, "espalha": 12.0, "gravidade": 0.3, "explosao": 0.0, "sempre": true, "largo": 0.05, "longo": 0.12})


# ---------- Quadro ----------

func _process(delta: float) -> void:
	if fundo == null or not jogo.a_correr:
		return
	var sala := fundo.na_sala(jogo.heroi.global_position)
	if sala == "combate" and not _povoadas.has(sala):
		_povoadas[sala] = true
		var g: Array = _f().gente
		for i in g.size():
			var o := fundo.em("combate", cos(i * 1.7 + 0.6) * 0.6, sin(i * 1.7 + 0.6) * 0.6)
			jogo._nasce(g[i], o.x, o.z, "acaso", {"perigo": DUREZA[reg]})
	if sala == "enigma" and _f().enigma == "lajes" and not _resolvido:
		if not _povoadas.has(sala):
			_povoadas[sala] = true
			_mostra_lajes(5.0)
		_pisa_lajes()
	if sala == "guarda" and _guarda == null and not _caiu:
		_acorda()
	if _guarda:
		_quadro_guarda(delta)
	for c in _por_cair:
		c.t -= delta
		if c.t <= 0.0:
			jogo.efeitos.pancada(c.p, 1.6)
			AudioBusManager.toca("pancada", c.p)
			if ((jogo.heroi.global_position - (c.p as Vector3)) * Vector3(1, 0, 1)).length() < 2.0 and jogo.heroi.global_position.y < c.p.y + 1.2:
				jogo.heroi.leva(c.d, c.p, true)
	_por_cair = _por_cair.filter(func(c: Dictionary) -> bool: return c.t > 0.0)


func _acorda() -> void:
	var g: Dictionary = _f().guarda
	var o := fundo.em("guarda", 0.0, 0.35)
	_guarda = jogo._nasce(g.t, o.x, o.z, "acaso", {"nome": g.nome, "perigo": DUREZA[reg], "escala": minf(float(g.get("k", 1.35)), 1.5)})
	if _guarda == null:
		return
	_guarda.vida_cheia = (420.0 + 95.0 * int(DUREZA[reg])) * float(_guarda.dificil().vida)
	_guarda.vida = _guarda.vida_cheia
	_golpe = 4.0
	jogo.mestre.chefe_mudou.emit(_guarda)
	AudioBusManager.musica("chefe")
	jogo.hud.titulo(g.nome, "")


func _quadro_guarda(delta: float) -> void:
	if _guarda.morto or not _guarda.ativo:
		_guarda = null
		_caiu = true
		fundo.abre_portao(1)
		jogo.mestre.chefe_mudou.emit(null)
		AudioBusManager.musica("dia")
		jogo.hud.nota("A fonte está livre", "gruta")
		return
	_guarda.furia = true
	_golpe -= delta
	if _golpe > 0.0 or _guarda.a_atacar():
		return
	_golpe = 6.5 if _guarda.vida > _guarda.vida_cheia * 0.5 else 4.4
	var d := _guarda.dano() * 0.9
	var q := _guarda.global_position
	match String((_f().guarda.poderes as Array).pick_random()):
		"anel", "braseiro", "nevasca", "tronco":
			jogo.solta_onda(q, 13.0, d, _guarda)
		"cortes", "estilhacos", "orbes", "salva", "estrelas":
			var vai := (jogo.heroi.global_position - q).normalized()
			for k in 5:
				jogo.atira(q + Vector3(0, 1.5, 0), null, d * 0.7, "alma", vai.rotated(Vector3.UP, (k - 2) * 0.24))
			AudioBusManager.toca("magia", q)
		_:
			for k in 4:
				var h := jogo.heroi.global_position + (Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)) if k else Vector3.ZERO)
				var c := Vector3(h.x, FundoCalcada.SITIO.y + 0.05, h.z)
				jogo.efeitos.anel(c, fundo.brilho, 2.0)
				_por_cair.append({"p": c, "t": 0.95 + 0.18 * k, "d": d})

class_name JogoCalcada
extends Node3D
## A Calçada dos Afogados. Junta mundo, herói, inimigos, gente, relógio e interface.
## Os números estão em DadosCalcada; o estado, em Partida; a viagem, em JornadaCalcada; o modo, em WorldModeConfig.

## O herói com os nós de luta: HurtBox, HitBox, StateMachine, Aparo, Rally e FormaDaArma.
const HEROI := preload("res://entities/heroes/heroi_calcada.tscn")
const LANCADOR := preload("res://mundo_vfx/vfx/vfx_lancador.tscn")
const ALTAR := Vector3(-320.0, 0.0, -160.0) # onde se escolhe o herói: o pátio da ilha, com a porta por trás

## A partida em curso vive no GameState: a da campanha ou a de brincar, no ensaio.
var partida: Partida:
	get:
		return GameState.partida
var mundo: MundoCalcada
var heroi: HeroiCalcada
var montaria: Montaria
var mestre: MestreCalcada
var efeitos: EfeitosCalcada
var camara: CamaraCalcada
var vfx: VfxLancador
var impacto: HitstopController
var magia: MagiaCalcada
var objetos: ObjetosFisicos
var jornada: JornadaCalcada
var cronicas: CronicasCalcada
var colegios: ColegiosCalcada
var fundos: FundosCalcada
var cidades: CidadesCalcada
var loba: LobaCalcada
var moradores: Array[MoradorCalcada] = []
## O tempo anda (não há menu, carga nem conversa por cima).
var a_correr := false
var pronto := false

var _tiros: Array[ProjetilCalcada] = []
var _lento := 0.0
var _colheitas: Array[Node3D] = []
var _viajantes: Array[MoradorCalcada] = []
var _lugares_vivos := {}
var _avisados := {} # lugares cuja gente já está a ser feita
var _ondas: Array[Dictionary] = []
var _circulo := {}
var _vista := 0.0
var _acaso := 0.0
var _usavel := {}
var _no_lugar := ""
var _anel_cura: MeshInstance3D

@onready var hud: HudRoot = $HudRoot
@onready var painel: PainelCalcada = $HudRoot/Painel


func _ready() -> void:
	Input.emulate_touch_from_mouse = true
	OpcoesCalcada.le()
	InputRouter.acao.connect(_acao)
	hud.prepara(self)
	painel.prepara(self)
	get_window().size_changed.connect(_tamanho)
	_tamanho()
	painel.carrega("A desenhar o mapa…", 0.02)
	await _quadros(3)
	impacto = HitstopController.new()
	add_child(impacto)
	mundo = MundoCalcada.new()
	add_child(mundo)
	mundo.andou.connect(func(q: float) -> void: painel.carrega("A assentar as pedras…", q * 0.55))
	await mundo.ergue(ALTAR)
	AudioBusManager.prepara()
	ManchaContacto.normal = mundo.mapa.normal
	efeitos = EfeitosCalcada.new()
	add_child(efeitos)
	efeitos.prepara()
	camara = CamaraCalcada.new()
	add_child(camara)
	camara.prepara(self)
	camara.escala.aprende(mundo.cenario.obras)
	heroi = HEROI.instantiate()
	add_child(heroi)
	heroi.prepara(self)
	heroi.veste("brites")
	montaria = Montaria.new()
	add_child(montaria)
	montaria.prepara(self)
	montaria.acerta()
	magia = MagiaCalcada.new()
	add_child(magia)
	magia.prepara(self)
	SaveManager.save_failed.connect(func(m: String) -> void: hud.nota(m, "xp"))
	mestre = MestreCalcada.new()
	add_child(mestre)
	mestre.prepara(self)
	mestre.morreu.connect(_morreu)
	jornada = JornadaCalcada.new()
	add_child(jornada)
	jornada.prepara(self)
	aplica_opcoes()
	painel.carrega("A chamar a gente da Portagem…", 0.62)
	for i in 14:
		var t := ProjetilCalcada.new()
		add_child(t)
		t.prepara(self)
		_tiros.append(t)
	for d in DadosCalcada.GENTE:
		moradores.append(_gente(d))
		await _quadros(1)
	objetos = ObjetosFisicos.new()
	add_child(objetos)
	objetos.prepara(self)
	cronicas = CronicasCalcada.new()
	add_child(cronicas)
	cronicas.prepara(self)
	colegios = ColegiosCalcada.new()
	add_child(colegios)
	colegios.prepara(self)
	fundos = FundosCalcada.new()
	add_child(fundos)
	fundos.prepara(self)
	cidades = CidadesCalcada.new()
	add_child(cidades)
	cidades.prepara(self)
	loba = LobaCalcada.new()
	add_child(loba)
	loba.prepara(self)
	_poe_colheitas()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.0
	_anel_cura = VfxForja.peca(self, q, VfxForja.mat("vfx_onda", {"cor": Color(1.0, 0.62, 0.25)}))
	_anel_cura.visible = false
	painel.carrega("A acordar os afogados…", 0.72)
	await mestre.enche()
	vfx = LANCADOR.instantiate()
	vfx.peso = PowersRegistry.PESO_CENA
	vfx.refeitos = PowersRegistry.REFEITOS
	vfx.fabrica = func(_i: int) -> VfxPoder: return VfxRig3D.new()
	add_child(vfx)
	vfx.altura_do_chao = func(x: float, z: float) -> float: return maxf(mundo.altura(x, z), MapaMundo.MAR)
	painel.carrega("A acender os poderes…", 0.92)
	poe_heroi(ALTAR, PI)
	await _quadros(2)
	await vfx.aquece()
	await VfxRig3D.aquece(vfx)
	vfx.impacto.connect(_ao_impacto)
	vfx.abalo.connect(camara.treme)
	pronto = true
	AudioBusManager.musica("dia")
	AudioBusManager.fundo("vento", 0.10)
	painel.inicio()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## De pé (retrato) a interface cresce, para os dedos caberem.
func _tamanho() -> void:
	var w := get_window()
	var de_pe := w.size.y > w.size.x
	w.content_scale_factor = 1.72 if de_pe else 1.0


func _gente(d: Dictionary) -> MoradorCalcada:
	var m := MoradorCalcada.new()
	m.ficha = d
	add_child(m)
	m.prepara(self)
	return m


func aplica_opcoes() -> void:
	var f := QualityProfiles.agora()
	QualityProfiles.aplica(get_viewport(), mundo.atmosfera.get_node("Astro"))
	mestre.lotacao = f.lotacao
	TracoFigura.ajusta(float(f.traco), float(f.hachura))
	mundo.ajusta()
	ManchaContacto.muda(get_tree(), int(f.sombra) == 0)
	camara.sensivel = OpcoesCalcada.sensivel
	impacto.com_tremor = OpcoesCalcada.tremor
	hud.comandos.arruma()
	AudioBusManager.ajusta()


# ---------- Partida ----------

## Começa ou retoma a campanha.
func comeca(p: Partida) -> void:
	var nova := p.xp == 0 and not p.acendeu_chegada() and p.onde == WorldManifest.atual().spawn_place
	var planos := WorldManifest.atual().opening_shots
	if nova and not planos.is_empty():
		var abre := AberturaCalcada.new(self)
		add_child(abre)
		await _troca_partida(func() -> void: GameState.comeca_campanha(p), {}, abre.prepara.bind(planos))
		a_correr = false
		await abre.corre()
		abre.queue_free()
		a_correr = true
	else:
		await _troca_partida(func() -> void: GameState.comeca_campanha(p))
	var l := _lugar(p.onde)
	hud.titulo(l.get("nome", "Portagem"), l.get("frase", ""))
	SaveManager.grava()


## Ensaio: uma partida de brincar. A campanha, se houver, fica na memória e volta intacta.
func ensaia(p: Partida) -> void:
	var s := {"pos": heroi.global_position, "olha": heroi.rotation.y, "vida": heroi.vida, "folego": heroi.folego, "frascos": heroi.frascos, "fulgor": heroi.fulgor}
	SaveManager.grava()
	await _troca_partida(func() -> void: GameState.entra_no_ensaio(p, s))
	hud.titulo("Ensaio", "Nada do que fizeres aqui fica guardado.")


func volta_do_ensaio() -> void:
	var s := {}
	await _troca_partida(func() -> void: s.merge(GameState.volta_a_campanha()), s)
	hud.titulo(mundo.lugar_em(heroi.global_position).get("nome", "De volta"), "Está tudo como deixaste.")


## Troca a partida com o ecrã coberto e põe o mundo de acordo com a nova. `sitio` é o lugar exato, se houver.
func _troca_partida(troca: Callable, sitio := {}, no_escuro := Callable()) -> void:
	a_correr = false
	await hud.cobre(true)
	painel.fecha()
	mestre.recolhe_tudo()
	magia.limpa()
	objetos.recolhe_tudo()
	_lugares_vivos.clear()
	_tira_viajantes()
	fundos.larga()
	troca.call()
	var p := partida
	p.acerta_pecas()
	if p.xp == 0 and p.dia == 1 and p.vistos.size() <= 1: # acabada de criar
		p.veste_classe()
	else:
		p.acerta_poderes()
	heroi.morto = false
	heroi.veste(p.heroi)
	heroi.cura_tudo()
	heroi.fulgor = 3.0 if GameState.is_training_area else 1.0
	p.mudou.connect(func(o: String) -> void:
		if o in ["xp", "amuletos", "poderes"]:
			heroi.mede())
	p.aprendeu.connect(func(i: int) -> void:
		hud.titulo(nome_poder(i), PowersRegistry.de(i).frase + ("" if i in p.mao or not p.conjura() else " Põe-no na mão em Menu, Poderes.")))
	p.subiu_nivel.connect(func(n: int) -> void:
		AudioBusManager.diz("nivel")
		hud.titulo("Nível %d" % n, "Um ponto para o Herói e um lume para a Árvore, no Menu."))
	if p.voltaram > 0:
		hud.nota("Voltaram-te %d lumes. Gasta-os na Árvore" % p.voltaram if p.voltaram > 1 else "Voltou-te um lume. Gasta-o na Árvore", "fogo")
		p.voltaram = 0
	for a in mundo.arcas:
		if a.id in p.arcas:
			a.abre(true)
		else:
			a.fecha()
	for id: String in mundo.fogueiras:
		(mundo.fogueiras[id] as FogoCalcada).acende(id in p.fogueiras)
	for i in mundo.folhas.size():
		mundo.folhas[i].visible = i not in p.folhas
	_mostra_colheitas()
	cronicas.retoma()
	colegios.retoma()
	loba.retoma()
	jornada.retoma()
	AudioBusManager.musica(p.fase)
	if sitio.is_empty():
		var onde := regresso()
		await _firma(onde.origin, onde.basis.get_euler().y)
	else:
		await _firma(sitio.pos, sitio.olha)
		for c: String in ["vida", "folego", "frascos", "fulgor"]:
			heroi.set(c, sitio[c])
		heroi._repouso = 0.0 # o tempo do ensaio não conta como descanso
	hud.liga(true)
	if no_escuro.is_valid():
		no_escuro.call()
	await hud.cobre(false)
	a_correr = true


## Onde se acorda: junto da última fogueira. Quem ainda não acendeu a da chegada volta à praia do manifesto.
func regresso() -> Transform3D:
	var m := WorldManifest.atual()
	if m.entry_scene_override and partida.onde == m.spawn_place and not partida.acendeu_chegada():
		return m.spawn_transform
	var o: Vector2 = _lugar(partida.onde).get("fogueira", _lugar("portagem").fogueira)
	return Transform3D(Basis.IDENTITY, Vector3(o.x + 2.2, 0, o.y + 1.2))


## Leva o herói para um sítio com o ecrã coberto, à espera do chão fino.
func muda_para(onde: Vector3, olha: float, no_escuro := Callable()) -> void:
	a_correr = false
	AudioBusManager.diz("viagem")
	await hud.cobre(true)
	if fundos.ativo() and not FundoCalcada.dentro(onde):
		fundos.larga()
	if no_escuro.is_valid():
		no_escuro.call()
	await _firma(onde, olha)
	await hud.cobre(false)
	a_correr = true


func _firma(onde: Vector3, olha: float) -> void:
	await mundo.espera_chao(onde)
	poe_heroi(onde, olha)
	await _quadros(3)


func poe_heroi(onde: Vector3, olha: float) -> void:
	var q := Vector3(onde.x, mundo.altura(onde.x, onde.z) + 0.1, onde.z)
	heroi.aparece(q, olha)
	heroi.descansa(2.0)
	montaria.acerta()
	if not FundoCalcada.dentro(q): # nas masmorras o cavalo fica à porta
		montaria.perto_de(q, olha)
	camara.salta_para(q, olha)


func viaja(id: String) -> void:
	painel.fecha()
	partida.onde = id
	hud.esquece()
	_recolhe_dia()
	var o: Vector2 = _lugar(id).fogueira
	await muda_para(Vector3(o.x + 2.0, 0, o.y + 1.0), 0.0)
	SaveManager.grava()


func _lugar(id: String) -> Dictionary:
	return LugaresCalcada.de(id)


func caiu_heroi() -> void:
	if not a_correr:
		return
	a_correr = false
	var deixou := 0
	if not GameState.is_training_area:
		deixou = jornada.larga_moedas()
	_recolhe_dia()
	var onde := regresso()
	await muda_para(onde.origin, onde.basis.get_euler().y, jornada.descansa)
	if deixou > 0:
		hud.titulo("Caíste", "%d moedas ficaram onde caíste. Vai buscá-las antes de cair outra vez." % deixou)


## Chegou-se a um dos fins. O mundo espera do outro lado da página.
func acaba(final: String) -> void:
	a_correr = false
	if final not in partida.finais:
		partida.finais.append(final)
	SaveManager.grava()
	AudioBusManager.musica("dia")
	painel.final(final)


## Depois de um descanso: cada lugar volta a ter quem o guarde e o campo volta a dar.
func mundo_volta() -> void:
	_recolhe_dia()
	_mostra_colheitas()


# ---------- Quadro ----------

func _acao(nome: String, desce: bool) -> void:
	if not pronto or painel.aberto():
		return
	if nome == "defesa":
		heroi.defende = desce and a_correr
		return
	if not desce or not a_correr:
		return
	match nome:
		"menu":
			painel.pausa()
		"mapa":
			painel.mapa()
		"usar":
			if not _usavel.is_empty():
				(_usavel.faz as Callable).call()
			elif not fundos.ativo():
				heroi.cavalo()
		"cavalo":
			if fundos.ativo():
				hud.aviso("O cavalo ficou lá em cima")
			else:
				heroi.cavalo()
		"troca":
			_troca(1)
		"troca_tras":
			_troca(-1)
		"arma":
			heroi.troca_arma()
		"mira":
			_mira()
		_:
			heroi.pede(nome)


func _troca(d: int) -> void:
	if heroi.assinatura.ativo():
		heroi.assinatura.troca_item(d)
		AudioBusManager.diz("toque")
		return
	var l: Array = partida.mao
	partida.poder = l[posmod(l.find(partida.poder) + d, l.size())]
	hud.aviso(nome_poder(partida.poder))
	AudioBusManager.diz("toque")


func _mira() -> void:
	if heroi.preso:
		heroi.preso = false
		heroi.alvo = null
		return
	heroi.alvo = mestre.mais_perto(heroi.global_position, -camara.lente.global_basis.z * Vector3(1, 0, 1), 24.0)
	heroi.preso = heroi.alvo != null
	if not heroi.preso:
		hud.aviso("Ninguém à vista")


func _process(delta: float) -> void:
	if not pronto:
		return
	mundo.a_cavalo = heroi.estado == CombatFSM.E.RIDE
	mundo.segue(heroi.global_position, camara.lente.global_position, delta)
	_ve_fluidez(delta)
	TracoFigura.vigia(get_tree(), camara.lente.global_position)
	_quadro_ondas(delta)
	_quadro_circulo(delta)
	var mar := 1.0 - smoothstep(20.0, 170.0, Vector2(heroi.global_position.x, heroi.global_position.z - 30.0).length())
	AudioBusManager.fundo("mar", 0.02 + 0.22 * mar)
	AudioBusManager.fundo("chuva", 0.20 * mundo.chuva)
	if not a_correr:
		heroi.mover = Vector2.ZERO
		return
	_vista += delta
	if _vista > 0.22:
		_vista = 0.0
		_usavel = _procura_usavel()
		_ve_lugares()
	if not GameState.is_training_area and not fundos.ativo():
		jornada.ve_viajantes()
		_acaso += delta
		if _acaso > float(DadosCalcada.ENCONTROS.cada):
			_acaso = 0.0
			_encontro()


## Num celular lento, baixa um perfil de cada vez.
func _ve_fluidez(delta: float) -> void:
	if not OpcoesCalcada.auto or not OS.has_feature("mobile") or not a_correr or OpcoesCalcada.perfil == 0:
		return
	_lento = _lento + delta if Engine.get_frames_per_second() < 28.0 else maxf(_lento - delta * 2.0, 0.0)
	if _lento > 6.0:
		_lento = 0.0
		OpcoesCalcada.perfil -= 1
		OpcoesCalcada.grava()
		aplica_opcoes()
		hud.aviso("Gráficos: " + QualityProfiles.agora().nome)


# ---------- Lugares e encontros ----------

func _ve_lugares() -> void:
	var h := heroi.global_position
	var l := mundo.lugar_em(h)
	var id: String = l.get("id", "")
	if id != _no_lugar:
		_no_lugar = id
		if id != "":
			_entra_no_lugar(l)
	if GameState.is_training_area or fundos.ativo():
		return
	for q in LugaresCalcada.LISTA:
		var d := (q.em as Vector2).distance_to(Vector2(h.x, h.z)) - float(q.raio)
		if d > 160.0 and not _lugares_vivos.has(q.id):
			continue
		if d < 120.0 and not _lugares_vivos.has(q.id) and not _avisados.has(q.id):
			_avisados[q.id] = true
			mestre.pede(quem_guarda(q).map(func(b: Dictionary) -> String: return b.quem))
		if d < 42.0 and not _lugares_vivos.has(q.id):
			_povoa(q)
		elif d > 78.0 and _lugares_vivos.has(q.id):
			_lugares_vivos.erase(q.id)
			_avisados.erase(q.id)
			for i in mestre.vivos():
				if i.lugar == q.id:
					i.recolhe()


## A primeira vez é uma descoberta, com o desenho do mapa; depois basta o nome.
func _entra_no_lugar(l: Dictionary) -> void:
	var novo: bool = not partida.viu(l.id)
	if l.id not in partida.vistos:
		partida.vistos.append(l.id)
		partida.conta("vistos")
	if heroi.preso:
		return
	if novo:
		hud.titulo(l.nome, l.frase, l.id)
		AudioBusManager.diz("folha")
	else:
		hud.nota(l.nome, l.id)


func _povoa(q: Dictionary) -> void:
	_lugares_vivos[q.id] = true
	for b in quem_guarda(q):
		_nasce(b.quem, b.x, b.z, q.id, b)


## Quem está agora neste lugar: o bando, se não caiu desde o último descanso, o veterano e os senhores ainda de pé.
func quem_guarda(q: Dictionary) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	var limpo := partida.calado(q.id)
	for s: Dictionary in q.get("senhores", []):
		if partida.caiu_senhor(q.id, s.quem):
			continue
		var d := s.duplicate()
		d.perigo = q.perigo
		d.escala = s.get("k", 1.0)
		if not s.has("nome"):
			d.erase("nome")
		l.append(d)
	if limpo:
		return l
	for i in (q.bando as Array).size():
		var b: Array = q.bando[i]
		var d := {"quem": b[0], "x": b[1], "z": b[2], "perigo": q.perigo}
		if i == 0 and q.has("veterano") and not partida.caiu_senhor(q.id, "veterano"):
			d.merge({"nome": q.veterano, "vida": 2.6, "escala": 1.18})
		l.append(d)
	return l


func _nasce(quem: String, x: float, z: float, lugar := "", extra := {}) -> InimigoCalcada:
	var q := mundo.pousa(x, z, 0.6) + Vector3(0, 0.1, 0)
	var d := heroi.global_position - q
	var i := mestre.solta(quem, q, atan2(-d.x, -d.z), extra)
	if i:
		i.lugar = lugar
	return i


func _recolhe_dia() -> void:
	_lugares_vivos.clear()
	mestre.recolhe_tudo()


## De vez em quando, longe de tudo, alguém sai do nevoeiro.
func _encontro() -> void:
	var h := heroi.global_position
	if Vector2(h.x, h.z).distance_to(_lugar("portagem").em) < 170.0 or _no_lugar != "" or mestre.vivos().size() > 3 or jornada.ausenda != null:
		return
	var quanto := float(DadosCalcada.ENCONTROS["lua" if jornada.lua_de_sangue() else partida.fase])
	var fim: Variant = partida.decidiu("fim")
	if randf() > quanto * (0.5 if fim == "volta" else 1.3 if fim == "sino" else 1.0):
		return
	var a := randf() * TAU
	var ronda: Array = (LugaresCalcada.RONDA.get(String(mundo.mapa.terra(h.x, h.z)).trim_prefix("m_"), ["afogado", "rastejo"]) as Array).duplicate()
	if partida.fase == "noite":
		ronda.append_array(DadosCalcada.SO_DE_NOITE)
	var par: Array = []
	for k in randi_range(1, 3):
		par.append(ronda.pick_random())
	var perigo := perigo_em(Vector2(h.x, h.z))
	for k in par.size():
		var x := h.x + cos(a + k * 0.09) * 30.0
		var z := h.z + sin(a + k * 0.09) * 30.0
		if mundo.mapa.dentro(Vector3(x, 0, z)) and mundo.altura(x, z) > MapaMundo.MAR + 0.3 and mundo.mapa.normal(x, z).y > 0.75:
			_nasce(par[k], x, z, "acaso", {"perigo": perigo})


## Quão dura é a terra aqui: a do lugar mais próximo.
func perigo_em(q: Vector2) -> int:
	var melhor := 1
	var n := INF
	for l in LugaresCalcada.LISTA:
		var d := (l.em as Vector2).distance_squared_to(q)
		if d < n:
			n = d
			melhor = maxi(int(l.perigo), 1)
	return melhor


func invoca(quem: String) -> void:
	var f := heroi.frente()
	var q := heroi.global_position + f * 7.0
	var i := _nasce(quem, q.x, q.z, "ensaio")
	if i:
		efeitos.pancada(no_chao(q), 1.2)


func _morreu(i: InimigoCalcada) -> void:
	partida.abatidos += 1
	heroi.acende_fulgor(0.30 if not i.ficha.chefe else 3.0)
	if GameState.is_training_area:
		return
	var onde := i.ficha.quem
	var peso := (1.0 + 0.3 * (i.nivel - 1)) * (2.4 if i.nome != "" and not i.ficha.chefe else 1.0)
	partida.ganha("xp", int(i.ficha.xp * peso))
	partida.ganha("moedas", int((randi_range(1, 3) + i.ficha.xp / 12) * peso))
	partida.anda_recado("mata", onde)
	partida.conta(onde)
	if not i.ficha.chefe and i.nome == "" and randf() < 0.055 + 0.008 * i.nivel:
		_deixa_peca(RegrasCalcada.gera(partida, i.nivel))
	partida.azar += 1
	if randf() < DadosCalcada.SAQUE.acaso or partida.azar >= int(DadosCalcada.SAQUE.piedade):
		partida.azar = 0
		var q := "ferro" if randf() < 0.4 else "turfa"
		partida.ganha(q, 1)
		hud.nota("+1 " + q, q)
	if i.ficha.chefe or i.nome != "":
		_caiu_senhor(i)
	if not i.ficha.chefe and not _lugar(i.lugar).is_empty():
		if not mestre.vivos().any(func(o: InimigoCalcada) -> bool: return o != i and o.lugar == i.lugar and not o.ficha.chefe):
			partida.limpos[i.lugar] = partida.ciclo
			partida.conta("limpou")
			partida.ganha("xp", 25)
			hud.nota("%s está em silêncio" % _lugar(i.lugar).get("nome", ""), "xp")


func _caiu_senhor(i: InimigoCalcada) -> void:
	AudioBusManager.musica(partida.fase)
	if i.ficha.quem == "cantora":
		_ensina("senhor", "cantora")
		if i == jornada.ausenda:
			jornada.ausenda_caiu()
		return
	AudioBusManager.diz("badalada", 3.0)
	if RegrasCalcada.t("tesouros").has(i.ficha.quem):
		_deixa_peca(RegrasCalcada.tesouro(partida, i.ficha.quem, clampi(i.nivel + 1, 3, 6)))
	else:
		_deixa_peca(RegrasCalcada.gera(partida, i.nivel, {"min": 2 if i.ficha.chefe else 1}))
	if i.ficha.chefe or randf() < 0.45:
		ganha_runa()
	partida.conta("elite")
	if not i.ficha.chefe: # veterano de um lugar
		partida.caidos.append(i.lugar + ":veterano")
		partida.ganha("ferro", 1 + i.nivel / 2)
		hud.titulo(i.nome, "Não volta a levantar-se.")
	elif i.ficha.quem in ["abade", "alcaide", "mae"]:
		partida.badalos.append(i.ficha.quem)
		_ensina("senhor", i.ficha.quem)
		partida.ganha("moedas", 60)
		partida.ganha("ferro", 5)
		hud.titulo("Badalo recuperado", "%d de 3. A Sé vai lembrar-se." % partida.badalos.size())
	else:
		partida.caidos.append(i.lugar + ":" + i.ficha.quem)
		partida.ganha("moedas", 90)
		partida.ganha("ferro", 6)
		partida.pontos += 1
		var novo := partida.poder_novo()
		if novo >= 0:
			partida.aprende(novo)
		else:
			hud.titulo(i.chama_se() + " caiu", "Um ponto para o Herói e um lume para a Árvore, no Menu.")
	SaveManager.grava()


# ---------- O que se pode usar ----------

func usavel() -> Dictionary:
	return _usavel


func _procura_usavel() -> Dictionary:
	var na_sela := heroi.estado == CombatFSM.E.RIDE
	if not heroi.fsm.livre() and not na_sela:
		return {}
	var h := heroi.global_position
	# as funções anónimas copiam as variáveis soltas: o melhor guarda-se num dicionário
	var g := {"n": 3.0, "m": {}}
	var prova := func(onde: Vector3, texto: String, faz: Callable, ate: float) -> void:
		var d := onde.distance_to(h)
		if d < ate and d < float(g.n):
			g.n = d
			g.m = {"texto": texto, "faz": faz, "onde": onde}
	for i in _colheitas.size():
		if _colheitas[i].visible:
			prova.call(_colheitas[i].global_position, "Apanhar " + ("turfa" if LugaresCalcada.COLHEITAS[i][0] == "turfa" else "ferro"), _colhe.bind(i), 3.0 if na_sela else 2.3)
	if na_sela:
		return g.m
	if fundos.ativo():
		fundos.usaveis(prova)
		return g.m
	cronicas.usaveis(prova)
	if not g.m.is_empty(): # o que a história pede passa à frente do resto
		return g.m
	colegios.usaveis(prova)
	fundos.usaveis(prova)
	cidades.usaveis(prova)
	loba.usaveis(prova)
	jornada.usaveis(prova)
	if montaria.est == Montaria.Est.SOLTO:
		prova.call(montaria.global_position, "Montar", heroi.monta, 2.7)
	for m in moradores:
		prova.call(m.global_position, "Falar com " + String(m.ficha.nome).get_slice(",", 0), painel.conversa.bind(m), 2.8)
	for m in _viajantes:
		if not partida.caravana.get("feita", false):
			prova.call(m.global_position, "Falar com os viajantes", painel.caravana.bind(m), 3.0)
	for f in mundo.fogos:
		if not f.aceso:
			prova.call(f.global_position, "Acender o marco (1 turfa, tens %d)" % partida.turfa, _acende_fogo.bind(f), 2.6)
	for id: String in mundo.fogueiras:
		var f: FogoCalcada = mundo.fogueiras[id]
		if jornada.ausenda == null:
			prova.call(f.global_position, "Descansar" if f.aceso else "Acender a fogueira (1 turfa, tens %d)" % partida.turfa, _fogueira.bind(id), 2.6)
	var aqui := _lugar(_no_lugar)
	if aqui.has("perdidos") and aqui.id not in partida.salvos and not GameState.is_training_area:
		var preso: Dictionary = aqui.perdidos
		var onde := mundo.pousa(preso.x, preso.z, 0.8)
		if int(partida.limpos.get(aqui.id, 0)) > 0 or not mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.lugar == aqui.id):
			prova.call(onde, "Soltar quem ficou preso", _solta_gente.bind(aqui), 3.2)
	for a in mundo.arcas:
		if not a.aberta:
			prova.call(a.global_position, "Abrir a arca", _abre_arca.bind(a), 2.3)
	for i in mundo.folhas.size():
		if mundo.folhas[i].visible:
			prova.call(mundo.folhas[i].global_position, "Ler a folha", _le_folha.bind(i), 2.2)
	var legua := mundo.cenario.beira.legua_perto(h, 2.6)
	if legua != Vector3.INF:
		prova.call(legua, "Ler o marco", _le_legua.bind(legua), 2.6)
	return g.m


## Um marco de légua diz o lugar com fogueira mais perto que ainda não é onde se está.
func _le_legua(onde: Vector3) -> void:
	var aqui := Vector2(onde.x, onde.z)
	var perto := {}
	for l in LugaresCalcada.LISTA:
		var a := aqui.distance_to(l.em)
		if l.has("fogueira") and a > float(l.raio) and (perto.is_empty() or a < aqui.distance_to(perto.em)):
			perto = l
	if perto.is_empty():
		return
	var v: Vector2 = perto.em - aqui
	var rumos: Array[String] = ["poente", "noroeste", "norte", "nordeste", "nascente", "sudeste", "sul", "sudoeste"]
	hud.titulo(str(perto.nome), "%d passos para %s" % [roundi(v.length() / 0.75 / 50.0) * 50, rumos[posmod(roundi(v.angle() / (PI / 4.0)), 8)]])
	AudioBusManager.diz("folha")


## Quem estava preso num lugar que se limpou segue para a Portagem.
func _solta_gente(l: Dictionary) -> void:
	var g: Dictionary = l.perdidos
	partida.salvos.append(l.id)
	partida.conta("salvos")
	partida.ganha("gente", int(g.n))
	partida.ganha("xp", 35)
	hud.titulo("+%d pessoas a caminho" % int(g.n) if int(g.n) > 1 else "Mais uma pessoa a caminho", g.diz)
	AudioBusManager.diz("badalada", -4.0)
	SaveManager.grava()


func _acende_fogo(f: FogoCalcada) -> void:
	if partida.turfa < 1 and not GameState.is_training_area:
		hud.aviso("Falta turfa")
		return
	partida.ganha("turfa", -1)
	heroi.figura.faz("tocha", {"torso": true, "ritmo": 1.4})
	AudioBusManager.toca("acende", f.global_position)
	efeitos.brilho(f.global_position + Vector3(0, 1.8, 0), 2.4, Color(1.0, 0.55, 0.2))
	jornada.acende_marco(f)


## Há um lume aceso, marco ou fogueira, a menos de `raio`?
func lume_perto(onde: Vector3, raio: float) -> bool:
	var perto := func(f: FogoCalcada) -> bool: return f.aceso and f.global_position.distance_to(onde) < raio
	return mundo.fogos.any(perto) or mundo.fogueiras.values().any(perto)


func _fogueira(id: String) -> void:
	var f: FogoCalcada = mundo.fogueiras[id]
	if not f.aceso:
		if partida.turfa < 1 and not GameState.is_training_area:
			hud.aviso("Falta turfa")
			return
		partida.ganha("turfa", -1)
		f.acende(true)
		AudioBusManager.toca("acende", f.global_position)
		partida.fogueiras.append(id)
		partida.anda_recado("fogueira")
		partida.conta("acesos")
		partida.ganha("xp", 30)
		hud.titulo("Fogueira", "Podes voltar aqui pelo mapa.")
		_ensina("fogueira", id)
	partida.onde = id
	jornada.descansa()
	painel.fogueira(id)


func _abre_arca(a: ArcaCalcada) -> void:
	a.abre()
	AudioBusManager.toca("arca", a.global_position)
	efeitos.brilho(a.global_position + Vector3(0, 0.9, 0), 2.0, Color(0.9, 0.65, 0.3))
	if GameState.is_training_area:
		return
	partida.arcas.append(a.id)
	partida.anda_recado("arca")
	_premio(a.premio)
	if randf() < 0.6:
		_deixa_peca(RegrasCalcada.gera(partida, perigo_em(Vector2(a.global_position.x, a.global_position.z)), {"sorte": 0.6}))
	if randf() < 0.18:
		ganha_runa()
	SaveManager.grava()


## Uma peça vai para a bolsa; diz-se o nome e se vale a pena vesti-la.
func _deixa_peca(i: Dictionary) -> void:
	partida.guarda(i)
	hud.nota(String(i.n) + (". Melhor do que a tua" if partida.e_melhor(i) else ""), PainelBolsa.icone_peca(i))
	if int(i.r) >= 2:
		AudioBusManager.diz("magia", -4.0)


func ganha_runa(qual := "") -> void:
	if qual == "":
		qual = RegrasCalcada.RUNAS.pick_random()
	partida.runas[qual] = int(partida.runas.get(qual, 0)) + 1
	hud.nota("%s. Grava-se na forja" % RegrasCalcada.t("runas")[qual][0], PainelBolsa.RUNA_ICONE[qual])


## Dá o que vem numa arca: {coisa: quantos}.
func _premio(p: Dictionary) -> void:
	var disse := PackedStringArray()
	for q: String in p:
		var n := int(p[q])
		match q:
			"ouro":
				partida.ganha("moedas", n)
				disse.append("+%d moedas" % n)
			"poder", "fulgor":
				_premio_raro(q)
			_:
				partida.ganha(q, n)
				disse.append("+%d %s" % [n, {"pao": "pão"}.get(q, q)])
	if not disse.is_empty():
		hud.nota(", ".join(disse), "ferro" if p.has("ferro") else "arca")


## Aprende o que esta via ensina. A quem não conjura, o feitiço escrito vale experiência e ferro.
func _ensina(via: String, qual: Variant) -> void:
	if partida.conjura():
		partida.aprende_de(via, qual)
		return
	var l := PowersRegistry.aprende_de(via, qual)
	if via == "folha": # só a página de agora
		l = l.filter(func(i: int) -> bool: return int(PowersRegistry.de(i).vem[1]) == int(qual))
	if l.is_empty():
		return
	partida.ganha("xp", 45)
	partida.ganha("ferro", 3)
	hud.nota("Magia que não é para ti: +45 de experiência, +3 ferro", "ferro")


func _premio_raro(qual: String) -> void:
	match qual:
		"poder":
			var i := partida.poder_novo()
			if i >= 0:
				partida.aprende(i)
				partida.empunha(i)
			else:
				partida.ganha("ferro", 4)
				hud.nota("+4 ferro", "ferro")
		"fulgor":
			heroi.fulgor = 3.0
			partida.ganha("xp", 60)
			hud.nota("O fulgor encheu", "xp")


func _le_folha(i: int) -> void:
	mundo.folhas[i].visible = false
	AudioBusManager.diz("folha")
	if not GameState.is_training_area:
		partida.folhas.append(i)
		_ensina("folha", partida.folhas.size())
		partida.ganha("xp", 25)
		partida.anda_recado("folha")
	painel.folha(i)


func _poe_colheitas() -> void:
	for c in LugaresCalcada.COLHEITAS:
		var m := MeshInstance3D.new()
		m.mesh = PecasCalcada.da(c[0])
		add_child(m)
		m.position = Vector3(c[1], mundo.mapa.altura(c[1], c[2]) - 0.03, c[2])
		m.rotation.y = c[1] * 0.7
		m.visibility_range_end = 90.0
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.7
		var lume := ShaderMaterial.new()
		lume.shader = preload("res://shaders/lume.gdshader")
		VfxForja.peca(m, q, lume, Vector3(0, 0.75, 0)).visibility_range_end = 40.0
		_colheitas.append(m)


func _mostra_colheitas() -> void:
	for i in _colheitas.size():
		_colheitas[i].visible = i not in partida.colhidos


func _colhe(i: int) -> void:
	_colheitas[i].visible = false
	partida.colhidos.append(i)
	partida.conta("erva")
	heroi.figura.faz("apanhar", {"ritmo": 1.6, "sai": 0.3})
	var turfa: bool = LugaresCalcada.COLHEITAS[i][0] == "turfa"
	partida.ganha("turfa" if turfa else "ferro", 2)
	AudioBusManager.toca("passo_terra" if turfa else "metal", heroi.global_position, -4.0)
	hud.nota("+2 turfa" if turfa else "+2 ferro", "turfa" if turfa else "ferro")


# ---------- Viajantes ----------

## Há viajantes à espera de resposta debaixo do arco do mar.
func espera_gente() -> bool:
	return not partida.caravana.is_empty() and not partida.caravana.get("feita", false)


func viajantes() -> Array[MoradorCalcada]:
	return _viajantes


func poe_viajantes(i: int) -> void:
	var c := DadosCalcada.CARAVANAS[i]
	for k in (c.quem as Array).size():
		var q := LugaresCalcada.na_portagem(-1.2 + k * 1.7, 8.9 + k * 0.5)
		_viajantes.append(_gente({"quem": c.quem[k], "nome": c.nome, "rotina": [[q.x, q.y, "parado" if k == 0 else "bracos_cruzados", 60.0, 180.0]], "falas": [c.fala]}))


func _tira_viajantes() -> void:
	for m in _viajantes:
		m.queue_free()
	_viajantes.clear()


func resolve_caravana(aceita: bool) -> void:
	var c := DadosCalcada.CARAVANAS[int(partida.caravana.i)]
	partida.caravana.feita = true
	partida.caravana.dentro = aceita
	partida.conta("evento")
	if aceita and c.falso:
		for v: Array in c.vem:
			for k in int(v[1]):
				var q := LugaresCalcada.na_portagem(-2.4 + k * 2.4, 11.5 + k)
				var i := _nasce(v[0], q.x, q.y, "viajantes", {"perigo": clampi(partida.nivel() / 3, 1, 6)})
				if i:
					i.furia = true
					efeitos.agua(i.global_position)
	elif not aceita and c.falso:
		partida.ganha("xp", 60)
	elif aceita:
		partida.ganha("gente", int(c.gente))
		hud.nota("+%d pessoas na Portagem" % int(c.gente), "gente")
		if c.has("ganha"):
			for k: String in c.ganha:
				if k == "amuleto":
					partida.ganha_amuleto(c.ganha[k])
				else:
					partida.ganha(k, int(c.ganha[k]))
	_tira_viajantes()
	SaveManager.grava()


# ---------- Chão ----------

func no_chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 4.0, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if r else Vector3(p.x, mundo.altura(p.x, p.z), p.z)


## O piso onde um poder assenta: ponte, chão ou o espelho da água.
func chao_de(p: Vector3) -> Vector3:
	var q := no_chao(p)
	q.y = maxf(q.y, MapaMundo.MAR)
	return q


## Função (x, z) -> altura do piso debaixo de um corpo, contando pontes e degraus.
func chao_em(corpo: Node3D) -> Callable:
	return func(x: float, z: float) -> float:
		var y := corpo.global_position.y
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.7, z), Vector3(x, y - 0.8, z), 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		return r.position.y if r else mundo.altura(x, z)


# ---------- Poderes, tiros, ondas ----------

func pode_lancar() -> bool:
	return pronto and magia.pode(partida.poder)


## 0 = pronto, 1 = acabou de lançar.
func descanso(i := -1) -> float:
	return magia.descanso(partida.poder if i < 0 else i)


func lanca_poder() -> void:
	magia.lanca(partida.poder)


func nome_poder(i: int) -> String:
	return PowersRegistry.de(i).nome


## Só as cenas próprias (poderes 0 a 11) avisam quando batem; os outros correm pelo relógio da magia.
func _ao_impacto(pos: Vector3, raio: float, p: VfxPoder) -> void:
	magia.bateu(p.indice, pos, raio)
	AudioBusManager.impacto_de(PowersRegistry.de(p.indice), pos, 80.0 if raio > 3.0 else 30.0)


func atira(de: Vector3, alvo: Node3D, dano: float, tipo: String, dir := Vector3.FORWARD, efeito: Array = [], tinta: Array = []) -> void:
	for p in _tiros:
		if not p.ativo:
			p.voa(de, alvo, dano, tipo, dir, efeito, tinta)
			return


## Onda no chão que se salta: fere quem estiver no piso quando ela passa.
func solta_onda(onde: Vector3, raio: float, dano: float, de: InimigoCalcada) -> void:
	_ondas.append({"p": onde, "r": 1.0, "ate": raio, "dano": dano, "de": de, "bateu": false})
	efeitos.anel(onde, Color(0.4, 0.85, 0.9), raio)
	efeitos.pancada(no_chao(onde), 1.4)
	AudioBusManager.toca("pancada", onde, 2.0)
	camara.treme(0.5)


func _quadro_ondas(delta: float) -> void:
	for o in _ondas:
		o.r += delta * float(o.ate) / 0.75
		var d := ((heroi.global_position - (o.p as Vector3)) * Vector3(1, 0, 1)).length()
		if not o.bateu and absf(d - float(o.r)) < 1.0 and absf(heroi.global_position.y - (o.p as Vector3).y) < 0.7 and heroi.is_on_floor():
			o.bateu = true
			heroi.leva(o.dano, o.p, true)
	_ondas = _ondas.filter(func(o: Dictionary) -> bool: return o.r < o.ate)


## Círculo de Frei Gaspar: cura quem está dentro e queima quem não devia.
func abre_circulo(onde: Vector3) -> void:
	_circulo = {"p": onde, "t": 6.0, "q": 0.0}
	_anel_cura.global_position = onde + Vector3(0, 0.12, 0)
	_anel_cura.visible = true
	AudioBusManager.toca("cura", onde)
	efeitos.anel(onde, Color(1.0, 0.65, 0.3), 4.5)


func _quadro_circulo(delta: float) -> void:
	if _circulo.is_empty():
		return
	_circulo.t -= delta
	_circulo.q += delta
	_anel_cura.scale = Vector3(4.0, 1, 4.0)
	(_anel_cura.material_override as ShaderMaterial).set_shader_parameter("k", 0.42 + 0.1 * sin(float(_circulo.t) * 5.0))
	var onde: Vector3 = _circulo.p
	if heroi.global_position.distance_to(onde) < 4.0 and heroi.vida < heroi.vida_max and not heroi.morto:
		heroi.vida = minf(heroi.vida + delta * 6.5 * partida.fe(), heroi.vida_max)
	if float(_circulo.q) > 0.7:
		_circulo.q = 0.0
		mestre.fere(onde, 3.8, 6.0 * partida.fe(), Vector3.ZERO, 360.0, 0.5)
	if float(_circulo.t) <= 0.0:
		_circulo = {}
		_anel_cura.visible = false


func _notification(o: int) -> void:
	# sair para o ecrã inicial do iPhone não pode custar a partida
	if o in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and pronto and a_correr:
		SaveManager.grava()
		if o != NOTIFICATION_WM_CLOSE_REQUEST:
			painel.pausa()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Elenco.solta()
	PecasCalcada.solta()
	FormasPoder.solta()

class_name JogoTeste
extends Node3D
## Teste jogável. Junta mundo, herói, inimigos, moradores, poderes e interface.
## Regiões, inimigos de cada uma e força dos poderes estão nas tabelas abaixo.

const MUNDO := "res://mundo_vfx/mundo/mundo.tscn"
const LANCADOR := preload("res://mundo_vfx/vfx/vfx_lancador.tscn")

## hora: 0 dia, 1 crepúsculo, 2 noite, 3 lua de sangue. bando: [quem, x, z]
const REGIOES: Array[Dictionary] = [
	{"nome": "Vila de Oakhaven", "frase": "Os vivos ainda acendem lume.", "onde": Vector2(0.0, 14.0), "giro": 0.0, "hora": 1, "bando": []},
	{"nome": "Ponte do Rio Morto", "frase": "Ninguém a atravessa de noite.", "onde": Vector2(0.0, -9.0), "giro": 0.0, "hora": 0, "bando": [["carnical", 1.5, -38.0], ["carnical", -3.0, -41.0], ["carnical", 4.0, -44.0]]},
	{"nome": "Castelo da Cinza", "frase": "O senhor do pátio espera de pé.", "onde": Vector2(0.0, -46.0), "giro": 0.0, "hora": 2, "bando": [["bruto", 6.5, -51.5], ["cavaleiro", 0.0, -66.0]]},
	{"nome": "Pântano dos Afogados", "frase": "Não siga as luzes.", "onde": Vector2(41.0, 11.0), "giro": -2.6, "hora": 3, "bando": [["espectro", 38.0, 24.0], ["espectro", 47.0, 27.0], ["carnical", 52.0, 13.0], ["carnical", 40.0, 32.0]]},
]
## Dano de cada batida e descanso (s), pela ordem do lançador.
const PODERES: Array[Dictionary] = [
	{"dano": 80.0, "descanso": 3.0}, {"dano": 78.0, "descanso": 3.0}, {"dano": 48.0, "descanso": 4.0},
	{"dano": 34.0, "descanso": 3.5}, {"dano": 66.0, "descanso": 3.0}, {"dano": 42.0, "descanso": 3.5},
	{"dano": 26.0, "descanso": 3.0}, {"dano": 48.0, "descanso": 3.5}, {"dano": 42.0, "descanso": 4.0},
	{"dano": 9.0, "descanso": 3.5}, {"dano": 45.0, "descanso": 3.5}, {"dano": 14.0, "descanso": 4.0},
]

var mundo: MundoTeste
var heroi: HeroiJogo
var mestre: MestreInimigos
var efeitos: EfeitosJogo
var sons: SonsJogo
var camara: CamaraJogo
var vfx: VfxLancador
var moradores: Array[Morador] = []
var regiao := 0
var poder := 0
var pronto := false

var _descanso := 0.0
var _tiros: Array[ProjetilJogo] = []
var _pausa := 0
var _lento := 0.0

@onready var hud: HudJogo = $Interface/Hud


func _ready() -> void:
	Input.emulate_touch_from_mouse = true
	hud.prepara(self)
	hud.carrega("A erguer Oakhaven…", 0.1)
	if OS.has_feature("mobile"):
		get_viewport().scaling_3d_scale = clampf(900.0 / DisplayServer.window_get_size().y, 0.5, 1.0)
	await _espera_quadros(3)
	mundo = (load(MUNDO) as PackedScene).instantiate()
	add_child(mundo)
	hud.carrega("A acordar os mortos…", 0.5)
	await _espera_quadros(2)
	ColisoesMundo.constroi(mundo)
	efeitos = EfeitosJogo.new()
	add_child(efeitos)
	efeitos.prepara()
	sons = SonsJogo.new()
	add_child(sons)
	sons.prepara()
	camara = CamaraJogo.new()
	add_child(camara)
	camara.prepara(self)
	heroi = HeroiJogo.new()
	add_child(heroi)
	heroi.prepara(self)
	heroi.caiu.connect(func() -> void: hud.titulo("Caiu", "A cinza guarda o seu nome."))
	mestre = MestreInimigos.new()
	add_child(mestre)
	mestre.set_physics_process(false)
	await mestre.prepara(self)
	hud.carrega("A chamar a gente da vila…", 0.65)
	for i in 5:
		var p := ProjetilJogo.new()
		add_child(p)
		p.prepara(self)
		_tiros.append(p)
	for d in Morador.GENTE:
		var m := Morador.new()
		m.ficha = d
		add_child(m)
		m.prepara(self)
		moradores.append(m)
		await _espera_quadros(1)
	vfx = LANCADOR.instantiate()
	add_child(vfx)
	vfx.altura_do_chao = func(x: float, z: float) -> float: return maxf(mundo.altura(x, z), MapaRelevo.NIVEL_AGUA)
	hud.carrega("A acender os poderes…", 0.8)
	_poe_em(0)
	await _espera_quadros(3)
	await vfx.aquece()
	vfx.impacto.connect(_ao_impacto)
	vfx.abalo.connect(camara.treme)
	mestre.set_physics_process(true)
	pronto = true
	hud.comeca()
	hud.titulo(REGIOES[0].nome, REGIOES[0].frase)


func _espera_quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _process(delta: float) -> void:
	_descanso = maxf(_descanso - delta, 0.0)
	if pronto:
		_ve_fluidez(delta)
		var m := mundo.get_node("Atmosfera/Cinzas") as Node3D
		m.global_position = heroi.global_position + Vector3(0, 6, 0)


## Num celular lento, baixa a nitidez um degrau de cada vez.
func _ve_fluidez(delta: float) -> void:
	if not OS.has_feature("mobile") or hud.nitidez_fixa:
		return
	_lento = _lento + delta if Engine.get_frames_per_second() < 27.0 else maxf(_lento - delta * 2.0, 0.0)
	if _lento > 5.0 and get_viewport().scaling_3d_scale > 0.42:
		_lento = 0.0
		get_viewport().scaling_3d_scale *= 0.85


# ---------- Chão ----------

func no_chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 4.0, 0), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if r else Vector3(p.x, mundo.altura(p.x, p.z), p.z)


## Função (x, z) -> altura do piso debaixo de um corpo, contando pontes e degraus.
func chao_em(corpo: Node3D) -> Callable:
	return func(x: float, z: float) -> float:
		var y := corpo.global_position.y
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.7, z), Vector3(x, y - 0.8, z), 1)
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		return r.position.y if r else mundo.altura(x, z)


# ---------- Poderes e tiros ----------

func pode_lancar() -> bool:
	return pronto and _descanso <= 0.0


## 0 = pronto, 1 = acabou de lançar.
func descanso() -> float:
	return _descanso / float(PODERES[poder].descanso)


func lanca_poder() -> void:
	_descanso = PODERES[poder].descanso
	var a := heroi.alvo if heroi.preso else mestre.mais_perto(heroi.global_position, heroi.frente(), 18.0)
	var p := a.global_position if a else heroi.global_position + heroi.frente() * 9.0
	p.y = maxf(mundo.altura(p.x, p.z), MapaRelevo.NIVEL_AGUA)
	vfx.lanca(poder, heroi.global_position, p)
	sons.toca("poder", heroi.global_position)


func nome_poder(i: int) -> String:
	var e := vfx.poderes[i].get_state()
	for p in e.get_node_property_count(0):
		if e.get_node_property_name(0, p) == &"nome":
			return e.get_node_property_value(0, p)
	return "Poder %d" % (i + 1)


func _ao_impacto(pos: Vector3, raio: float, p: VfxPoder) -> void:
	var i := 0
	for k in vfx.poderes.size():
		if vfx.poderes[k].resource_path == p.scene_file_path:
			i = k
	mestre.fere(pos, raio, PODERES[i].dano, Vector3.ZERO, 360.0, 4.0)
	sons.toca("pancada" if raio > 3.0 else "estoura", pos)


func atira(de: Vector3, alvo: Node3D, dano: float, do_heroi: bool, dir := Vector3.FORWARD) -> void:
	for p in _tiros:
		if not p.ativo:
			p.voa(de, alvo, dano, do_heroi, dir)
			return


## Congela um instante no golpe certeiro.
func pausa_golpe(segundos: float) -> void:
	_pausa += 1
	var eu := _pausa
	Engine.time_scale = 0.05
	await get_tree().create_timer(segundos, true, false, true).timeout
	if eu == _pausa:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Elenco.solta()


# ---------- Regiões ----------

func viaja(i: int) -> void:
	if not pronto or hud.a_viajar:
		return
	sons.toca("viagem", heroi.global_position)
	await hud.cobre(true)
	_poe_em(i)
	await _espera_quadros(4)
	await hud.cobre(false)
	hud.titulo(REGIOES[i].nome, REGIOES[i].frase)


func _poe_em(i: int) -> void:
	regiao = i
	var r := REGIOES[i]
	var o: Vector2 = r.onde
	var p := Vector3(o.x, mundo.altura(o.x, o.y) + 0.1, o.y)
	if heroi.morto:
		heroi.cura_tudo()
	heroi.aparece(p, r.giro)
	heroi.descansa(2.5)
	camara.salta_para(p, r.giro)
	(mundo.get_node("Atmosfera") as AtmosferaMundo).muda(r.hora, 0.0)
	mestre.recolhe_tudo()
	for q in REGIOES:
		for b: Array in q.bando:
			if q != r and o.distance_to(Vector2(b[1], b[2])) < 32.0:
				continue # ninguém de outra região à espera em cima da chegada
			_nasce(b[0], Vector3(b[1], 0, b[2]))


func _nasce(quem: String, p: Vector3) -> Inimigo:
	p.y = mundo.altura(p.x, p.z) + 0.1
	var d := heroi.global_position - p
	return mestre.solta(quem, p, atan2(-d.x, -d.z))


## Chama um inimigo para perto. Sem reserva livre, traz o mais distante da mesma espécie.
func invoca(quem: String) -> void:
	var l := mestre.todos.filter(func(i: Inimigo) -> bool: return i.ficha.quem == quem)
	if l.all(func(i: Inimigo) -> bool: return i.ativo):
		l.sort_custom(func(a: Inimigo, b: Inimigo) -> bool: return a.longe_de(heroi) > b.longe_de(heroi))
		(l[0] as Inimigo).recolhe()
	var f := heroi.frente()
	var p := heroi.global_position + f * 6.0 + Vector3(-f.z, 0, f.x) * randf_range(-2.5, 2.5)
	_nasce(quem, p)
	efeitos.pancada(no_chao(p), 1.2)


func renasce() -> void:
	if hud.a_viajar:
		return
	await hud.cobre(true)
	heroi.cura_tudo()
	_poe_em(regiao)
	await _espera_quadros(3)
	await hud.cobre(false)


## Quem está perto o bastante para conversar.
func perto_de_falar() -> Morador:
	for m in moradores:
		if m.global_position.distance_to(heroi.global_position) < 2.8:
			return m
	return null

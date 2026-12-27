class_name TrailerOakhaven
extends Node3D
## Trailer: cada plano tem região, duração, atores e câmara. Abra trailer.tscn e carregue em Executar cena.
## Para gravar: godot --fixed-fps 24 -s gravador.gd -- pasta plano plano…

signal acabou

## id, região, duração em segundos, quanto corre antes de se ver, velocidade do tempo
const PLANOS: Array[Array] = [
	["abre", "", 2.4, 0.0, 1.0],
	["costa_voo", "costa", 4.8, 0.3, 1.0],
	["costa_vigia", "costa", 2.4, 1.2, 1.0],
	["neve_voo", "neve", 3.6, 0.5, 1.0],
	["neve_chama", "neve", 2.4, 1.0, 0.8],
	["cinza_voo", "cinza", 3.6, 0.3, 1.0],
	["cinza_corre", "cinza", 1.2, 0.8, 1.0],
	["cinza_golpe", "cinza", 1.2, 0.35, 0.55],
	["cat_nave", "catedral", 3.6, 0.4, 1.0],
	["cat_cavaleiro", "catedral", 1.2, 0.8, 1.0],
	["m_meteoro", "neve", 0.8, 2.35, 1.0],
	["m_espinhos", "cinza", 0.8, 0.55, 1.0],
	["m_tufao", "costa", 0.8, 1.7, 1.0],
	["m_bruto", "cinza", 0.8, 0.75, 0.8],
	["m_lanca", "catedral", 0.8, 1.35, 1.0],
	["m_duelo", "catedral", 0.8, 0.3, 0.6],
	["colosso", "cinza", 4.8, 0.6, 1.0],
	["titulo", "", 3.6, 0.0, 1.0],
]
const OSSO := Color(0.86, 0.80, 0.68)
const TITULO := preload("res://mundo_vfx/fontes/GrenzeGotisch.ttf")
const TEXTO := preload("res://mundo_vfx/fontes/AlegreyaSans-Medium.ttf")

var atmosfera: AtmosferaMundo
var camara: Camera3D
var vfx: VfxLancador
var regioes := {}
var atores: Array[Dictionary] = []
var regiao: RegiaoCinema
var plano: Array = []
var t := 0.0
var dura := 1.0
var a_correr := false
var _tela: ColorRect
var _letra: Control
var _luz_base := 1.0
var _relampago := 0.0
var _raio: MeshInstance3D
var _rng := RandomNumberGenerator.new()
var _ruido := FastNoiseLite.new()
var _tremor := 0.0
var _soltos: Array[Node] = []
var _rasto: RastoLamina
var _feito := {}
var _olho: MeshInstance3D
var _ceu_noite: AmbienteHora


func _ready() -> void:
	_rng.seed = 7
	var m: Node = preload("res://mundo_vfx/mundo/mundo.tscn").instantiate()
	atmosfera = m.get_node("Atmosfera") # só o céu e a luz; o resto do mundo não entra
	m.remove_child(atmosfera)
	atmosfera.owner = null
	m.free()
	for n in ["NevoaRio", "NevoaPantano", "Cinzas"]:
		atmosfera.get_node(n).free()
	add_child(atmosfera)
	atmosfera.luz.directional_shadow_max_distance = 110.0
	camara = Camera3D.new()
	camara.far = 700.0
	camara.near = 0.08
	add_child(camara)
	camara.current = true
	vfx = preload("res://mundo_vfx/vfx/vfx_lancador.tscn").instantiate()
	add_child(vfx)
	vfx.abalo.connect(func(f: float) -> void: _tremor = maxf(_tremor, f))
	_rasto = RastoCinema.new()
	add_child(_rasto)
	_raio = VfxForja.peca(self, null, VfxForja.mat("vfx_fita", {"cor": Color(0.45, 0.62, 1.0), "largura": 7.0, "forca": 2.4}))
	_raio.visible = false
	var cl := CanvasLayer.new()
	add_child(cl)
	_tela = ColorRect.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.material = ShaderMaterial.new()
	(_tela.material as ShaderMaterial).shader = preload("res://mundo_vfx/shaders/pelicula.gdshader")
	cl.add_child(_tela)
	_letra = Control.new()
	_letra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_letra.draw.connect(_escreve)
	cl.add_child(_letra)
	_ceu_noite = RegiaoCinema._hora({"nome": "Lua de Sangue", "direcao_graus": Vector2(-20.5, 180), "luz": Color(1.0, 0.42, 0.32), "energia_luz": 0.9, "cor_astro": Color(1.0, 0.24, 0.13), "brilho_astro": 1.35, "raio_astro": 0.27,
		"topo": Color(0.035, 0.012, 0.022), "horizonte": Color(0.26, 0.06, 0.05), "nuvem": Color(0.05, 0.018, 0.026), "nuvem_luz": Color(0.50, 0.13, 0.09), "nuvens": 0.55, "estrelas": 0.5,
		"ambiente": Color(0.27, 0.20, 0.25), "energia_ambiente": 0.85, "nevoa": Color(0.17, 0.045, 0.042), "densidade_nevoa": 0.0050, "nevoa_baixa": 0.25, "vento": 1.6, "fogos": 1.4})
	if not Engine.has_meta("gravar"):
		await get_tree().process_frame
		for p in PLANOS:
			_regiao(p[1])
		for p in PLANOS:
			comeca(p[0])
			while a_correr:
				await get_tree().process_frame
		acabou.emit()


func _regiao(nome: String) -> void:
	if nome != "" and not regioes.has(nome):
		var r := RegiaoCinema.new()
		add_child(r)
		r.monta(nome)
		regioes[nome] = r
	for k: String in regioes:
		regioes[k].visible = k == nome
		regioes[k].process_mode = Node.PROCESS_MODE_INHERIT if k == nome else Node.PROCESS_MODE_DISABLED
	regiao = regioes.get(nome)
	if regiao:
		atmosfera._aplica(regiao.hora)
		_luz_base = regiao.hora.energia_luz
		vfx.altura_do_chao = regiao.altura


func comeca(id: String) -> void:
	for p in PLANOS:
		if p[0] == id:
			plano = p
	for a in atores:
		a.f.queue_free()
	atores.clear()
	for n in _soltos:
		if is_instance_valid(n):
			n.queue_free()
	_soltos.clear()
	for p in vfx.find_children("*", "VfxPoder", true, false):
		(p as VfxPoder).para()
	_rasto.para()
	_feito.clear()
	_relampago = 0.0
	_tremor = 0.0
	camara.attributes = null
	t = -float(plano[3])
	dura = plano[2]
	Engine.time_scale = plano[4]
	_regiao(plano[1])
	if has_method("_monta_" + id):
		call("_monta_" + id)
	a_correr = true
	_camara()


func _process(delta: float) -> void:
	if not a_correr:
		return
	t += delta / Engine.time_scale # os tempos do plano contam-se no relógio do vídeo
	for a in atores:
		var f: Figura = a.f
		if a.v > 0.0:
			var n: Vector3 = f.global_position - f.global_basis.z.normalized() * a.v * delta
			n.y = lerpf(f.global_position.y, regiao.altura(n.x, n.z), 1.0 - exp(-14.0 * delta))
			f.global_position = n
		f.anda(a.v)
	var passos := 5 if _rasto.a_correr() else 1
	for i in passos: # a espada anda mais do que um quadro mostra
		for a in atores:
			a.f.anima(delta / passos)
		_rasto.quadro(delta / passos)
	if has_method("_anda_" + plano[0]):
		call("_anda_" + plano[0], delta)
	_relampago = maxf(_relampago - delta * 3.2, 0.0)
	if regiao and plano[1] == "costa":
		var k := _relampago * (0.65 + 0.35 * sin(t * 70.0))
		atmosfera.luz.light_energy = _luz_base + k * 5.0
		atmosfera.ambiente.environment.ambient_light_energy = regiao.hora.energia_ambiente + k * 1.6
	_raio.visible = _relampago > 0.45
	_tremor = maxf(_tremor - delta * 1.6, 0.0)
	_camara()
	if regiao and regiao.clima:
		regiao.clima.global_position = camara.global_position - camara.global_basis.z * 7.0
	var m: ShaderMaterial = _tela.material
	m.set_shader_parameter("preto", _preto())
	m.set_shader_parameter("clarao", _clarao())
	_letra.queue_redraw()
	if t >= dura - 0.0001:
		a_correr = false


# ---------- Ajudas ----------

func _k(a := 0.0, b := -1.0) -> float:
	var f := b if b > 0.0 else dura
	return clampf((t - a) / (f - a), 0.0, 1.0)


func _s(a := 0.0, b := -1.0) -> float:
	return smoothstep(0.0, 1.0, _k(a, b))


func _uma(chave: Variant, quando: float) -> bool:
	if t < quando or _feito.has(chave):
		return false
	_feito[chave] = true
	return true


func _ator(quem: String, p: Vector2, olha: Vector2, v := 0.0, tam := 1.0) -> Figura:
	var f := Figura.new()
	f.quem = quem
	add_child(f)
	f.global_position = regiao.chao(p.x, p.y)
	f.rotation.y = atan2(-(olha.x - p.x), -(olha.y - p.y))
	f.scale *= tam
	f.pes.chao = regiao.altura
	if f.capa:
		f.capa.vento = {"costa": Vector3(-2.2, 0.2, 1.6), "neve": Vector3(5.0, 0.3, 1.4), "cinza": Vector3(1.6, 0, 0.6)}.get(regiao.qual, Vector3(0.1, 0, 0.1))
	atores.append({"f": f, "v": v})
	f.anda(v)
	return f


## Luz de cinema para um ator: chave, contraluz ou brilho de fogo.
func _luz(p: Vector3, cor: Color, alcance: float, forca: float) -> OmniLight3D:
	var l := VfxForja.luz(self, cor, alcance, 0.0)
	l.global_position = p
	l.light_energy = forca
	_soltos.append(l)
	return l


func _olha(de: Vector3, para: Vector3, fov: float, mao := 1.0, tomba := 0.0) -> void:
	var q := t * 0.55
	var abana := Vector3(_ruido.get_noise_2d(q * 60.0, 3.0), _ruido.get_noise_2d(q * 60.0, 70.0), 0) * 0.010 * mao
	abana += Vector3(sin(t * 83.0), sin(t * 71.0 + 1.0), 0) * _tremor * _tremor * 0.022
	camara.fov = fov
	if regiao:
		de.y = maxf(de.y, regiao.altura(de.x, de.z) + 0.35)
	camara.global_position = de
	camara.look_at(para, Vector3.UP)
	camara.rotate_object_local(Vector3.RIGHT, abana.y)
	camara.rotate_object_local(Vector3.UP, abana.x)
	camara.rotate_object_local(Vector3.BACK, tomba)


func _troveja(de: Vector3, ate: Vector3) -> void:
	_raio.mesh = VfxForja.raio(de, ate, _rng, 5, 0.13)
	_raio.global_position = Vector3.ZERO
	_relampago = 1.0


func _faiscas(p: Vector3, n: int, cor: Color, forca := Vector2(3, 10)) -> void:
	var g := VfxForja.faiscas(self, n, 0.7, cor, forca, {"raio": 0.12, "espalha": 75.0, "gravidade": -10.0, "largo": 0.022, "longo": 0.30})
	g.global_position = p
	g.emitting = true
	_soltos.append(g)


# ---------- Planos: atores ----------

func _monta_costa_vigia() -> void:
	var f := _ator("vigia", Vector2(0.2, -10.6), Vector2(-7, -60))
	f.faz("parado")
	var p := f.global_position
	_luz(p + Vector3(-2.6, 2.6, -3.0), Color(0.62, 0.78, 0.95), 7.0, 2.6)
	_luz(p + Vector3(1.6, 2.2, 1.4), Color(1.0, 0.55, 0.22), 5.0, 3.0)


func _monta_neve_voo() -> void:
	var x := regiao.relevo.trilho_x(2.0)
	_ator("vigia", Vector2(x, 2.0), Vector2(regiao.relevo.trilho_x(-16.0), -16.0), 1.35)


func _monta_neve_chama() -> void:
	var x: float = regiao.relevo.trilho_x(-12.0)
	var f := _ator("cinzeira", Vector2(x, -13.0), Vector2(regiao.relevo.trilho_x(0.0), 0.0), 0.9)
	f.faz("magia_abre", {"entra": 0.5, "ritmo": 0.7})
	var l := VfxForja.luz(f, Color(1.0, 0.50, 0.18), 7.0, 1.9)
	l.position = Vector3(0.7, 1.7, -0.9)
	l.name = "Fogo"
	for q: Vector2 in [Vector2(-3.4, -19.5), Vector2(2.6, -21.0), Vector2(-0.6, -25.0), Vector2(5.0, -26.5), Vector2(-6.0, -27.5)]:
		var e := _ator("espectro", Vector2(x + q.x, q.y), Vector2(x, 0), 0.5)
		e.desfaz(1.0)
		for m in e.malhas:
			m.set_instance_shader_parameter("cor_desfaz", Color(0.2, 0.9, 0.8))


func _anda_neve_chama(_d: float) -> void:
	var f: Figura = atores[0].f
	var l: OmniLight3D = f.get_node("Fogo")
	l.light_energy = _s(0.15, 0.7) * (3.4 + 0.5 * sin(t * 23.0))
	for i in range(1, atores.size()):
		atores[i].f.desfaz(1.0 - _s(0.7 + i * 0.16, 1.5 + i * 0.16))


func _monta_cinza_voo() -> void:
	for q: Array in [[2.7, 0.2, 0.75], [-3.9, 0.9, 1.0], [-1.9, -2.6, 0.55], [1.7, -4.2, 0.95], [-0.2, -6.6, 1.25], [3.6, -7.4, 1.0], [-4.2, -7.0, 1.45], [1.0, -10.5, 1.6], [-2.6, -11.5, 1.35], [5.6, -12.0, 1.7]]:
		var f := _ator("carnical", Vector2(q[0], q[1]), Vector2(0.5, 6.0))
		f.faz("levantar", {"entra": 0.0, "ritmo": 1.05})
		f.anima(0.04)
		f.arvore.active = false # fica deitado até à sua vez
		f.pes.peso = 0.0
		f.set_meta("quando", q[2] - 0.1)


func _anda_cinza_voo(_d: float) -> void:
	for a in atores:
		if _uma(a.f, a.f.get_meta("quando")):
			a.f.arvore.active = true
			a.f._acao_t = 0.0
			var g := VfxForja.fumo(self, 12, 1.6, Color(0.14, 0.11, 0.105), Vector2(0.6, 1.5), {"raio": 0.5, "vel": Vector2(0.5, 1.8), "gravidade": 0.2, "trava": 1.5, "espalha": 70.0, "densidade": 0.6})
			g.global_position = a.f.global_position + Vector3(0, 0.3, 0)
			g.emitting = true
			_soltos.append(g)


func _monta_cinza_corre() -> void:
	var h := _ator("vigia", Vector2(-3.0, 9.0), Vector2(0.0, -12.0), 6.2)
	var l := VfxForja.luz(h, Color(1.0, 0.70, 0.46), 16.0, 0.0)
	l.position = Vector3(1.6, 2.6, -3.0)
	l.light_energy = 5.0
	for i in 11: # a horda corre atrás
		_ator("carnical", Vector2(-9.5 + i * 1.25 + 0.4 * sin(i * 3.0), 12.6 + 2.8 * absf(sin(i * 2.3))), Vector2(-2.0 + i * 0.4, -14.0), 6.0 + 0.5 * sin(i * 1.7))


func _monta_cinza_golpe() -> void:
	var f := _ator("vigia", Vector2(0, 0), Vector2(0.2, -3.0), 0.0)
	f.faz("golpe_2", {"entra": 0.0, "ritmo": 1.0})
	_luz(f.global_position + Vector3(-1.6, 2.6, 1.6), Color(1.0, 0.72, 0.5), 6.5, 2.6)
	_rasto.cor = Color(1.0, 0.80, 0.60)
	_rasto.comeca(f)
	for q: Vector2 in [Vector2(-0.35, -1.55), Vector2(1.7, -2.6), Vector2(-2.3, -3.0), Vector2(0.6, -4.6), Vector2(-1.4, -5.4), Vector2(3.0, -5.0)]:
		var c := _ator("carnical", q, Vector2(0, 0), 0.0 if q.y > -2.0 else 1.6)
		c.faz("z_garra", {"entra": 0.0, "ritmo": 0.9})


func _anda_cinza_golpe(_d: float) -> void:
	if _uma("bate", 0.12):
		var c: Figura = atores[1].f
		c.acende(1.0)
		c.faz("morte", {"entra": 0.04, "ritmo": 1.9, "fixa": true})
		_faiscas(c.osso("spine_03"), 46, Color(1.0, 0.55, 0.2))
		_tremor = 0.55
	var alvo: Figura = atores[1].f
	if t > 0.12: # o golpe atira-o para trás
		var n: Vector3 = alvo.global_position + Vector3(-0.5, 0, -2.6) * exp(-(t - 0.12) * 5.0) * _d
		n.y = regiao.altura(n.x, n.z)
		alvo.global_position = n
	if _uma("segue", 0.35):
		atores[0].f.faz("golpe_3", {"entra": 0.06, "ritmo": 1.1})


func _monta_cat_nave() -> void:
	var z := -RegiaoCinema.VAO * RegiaoCinema.VAOS + 3.0
	var f := _ator("cavaleiro", Vector2(0, z), Vector2(0, 0))
	f.faz("ajoelhado", {"entra": 0.0})
	f.pes.peso = 0.0
	f.global_position.y = 0.02
	_ator("vigia", Vector2(-0.6, -27.0), Vector2(0, -60), 1.35)


func _monta_cat_cavaleiro() -> void:
	var f := _ator("cavaleiro", Vector2(0, -72.0), Vector2(0.3, 0))
	f.faz("ajoelhado", {"entra": 0.0})
	f.pes.peso = 0.0
	_luz(Vector3(-2.6, 3.0, -69.6), Color(0.55, 0.74, 1.0), 7.5, 3.2)
	_luz(Vector3(2.2, 1.2, -73.6), Color(1.0, 0.55, 0.22), 6.0, 3.0)


func _anda_cat_cavaleiro(_d: float) -> void:
	if _uma("ergue", 0.25):
		atores[0].f.solta_acao(1.1)


func _monta_m_meteoro() -> void:
	var x: float = regiao.relevo.trilho_x(-14.0)
	_ator("cinzeira", Vector2(x + 1.2, -6.4), Vector2(x, -20.0)).faz("magia_segura", {"entra": 0.0})
	for i in 5:
		_ator("espectro", Vector2(x - 3.0 + i * 1.6, -17.0 - 1.5 * sin(i * 2.0)), Vector2(x, 0), 1.0)
	vfx.lanca(8, regiao.chao(x, -6.0), regiao.chao(x, -17.0))


func _anda_m_meteoro(_d: float) -> void:
	for i in range(1, atores.size()):
		atores[i].f.desfaz(_s(0.26, 0.5))


func _monta_m_espinhos() -> void:
	for i in 6:
		_ator("carnical", Vector2(sin(i * 1.9) * 2.6, -9.0 + cos(i * 1.9) * 2.4), Vector2(0, 2), 0.0).faz("z_garra", {"entra": 0.0, "ritmo": 0.7})
	vfx.lanca(7, regiao.chao(0, 0), regiao.chao(0, -9.0))


func _monta_m_tufao() -> void:
	_ator("cinzeira", Vector2(1.6, -8.6), Vector2(-3, -13)).faz("magia_segura", {"entra": 0.0})
	for i in 4:
		_ator("espectro", Vector2(-3.2 + i * 1.3, -11.6 + 0.8 * sin(i * 2.0)), Vector2(1.6, -8))
	vfx.lanca(3, regiao.chao(1.6, -8.6), regiao.chao(-1.6, -11.6))


func _monta_m_bruto() -> void:
	_ator("bruto", Vector2(0.2, -2.6), Vector2(-1.2, 4), 0.0, 1.9).faz("golpe_forte", {"entra": 0.0, "ritmo": 1.25})
	_luz(regiao.chao(-2.6, 0.8) + Vector3(0, 2.6, 0), Color(1.0, 0.72, 0.5), 8.0, 2.2)


func _anda_m_bruto(_d: float) -> void:
	if _uma("chao", 0.42):
		_tremor = 1.0
		var p := regiao.chao(-0.2, 0.3)
		_faiscas(p + Vector3(0, 0.2, 0), 60, Color(1.0, 0.45, 0.12), Vector2(4, 13))
		var g := VfxForja.fumo(self, 22, 1.2, Color(0.16, 0.12, 0.11), Vector2(0.9, 2.4), {"raio": 0.6, "vel": Vector2(3, 7), "trava": 4.0, "espalha": 88.0, "gravidade": 0.4, "densidade": 0.7})
		g.global_position = p
		g.emitting = true
		_soltos.append(g)
		var d := VfxForja.destrocos(self, 22, 1.2, {"raio": 0.5, "espalha": 60.0, "gravidade": -14.0})
		d.global_position = p
		d.emitting = true
		_soltos.append(d)


func _monta_m_lanca() -> void:
	var f := _ator("cavaleiro", Vector2(0, -40.0), Vector2(0, 0))
	f.faz("aparar_segura", {"entra": 0.0})
	_ator("cinzeira", Vector2(1.4, -31.0), Vector2(0, -40)).faz("magia_segura", {"entra": 0.0})
	vfx.lanca(6, Vector3(1.4, 0, -31), Vector3(0, 0, -40))


func _monta_m_duelo() -> void:
	var a := _ator("vigia", Vector2(-0.95, -34.0), Vector2(1, -34))
	var b := _ator("cavaleiro", Vector2(1.0, -34.0), Vector2(-1, -34))
	a.faz("golpe_1", {"entra": 0.0, "ritmo": 0.9})
	b.faz("golpe_1_volta", {"entra": 0.0, "ritmo": 1.0})
	_rasto.cor = Color(0.75, 0.85, 1.0)
	_rasto.comeca(a)


func _anda_m_duelo(_d: float) -> void:
	if _uma("choca", 0.10):
		_faiscas(Vector3(0.0, 1.55, -34.0), 90, Color(1.0, 0.70, 0.35), Vector2(4, 14))
		var l := VfxForja.luz(self, Color(1.0, 0.75, 0.45), 9.0, 0.0)
		l.global_position = Vector3(0, 1.6, -33.4)
		l.light_energy = 5.0
		l.create_tween().tween_property(l, "light_energy", 0.0, 0.35)
		_soltos.append(l)
		_tremor = 0.8


func _monta_colosso() -> void:
	atmosfera._aplica(_ceu_noite)
	var f := _ator("vigia", Vector2(1.5, 1.5), Vector2(0.4, -60))
	f.faz("guarda", {"entra": 0.0})
	_luz(f.global_position + Vector3(1.8, 2.4, -1.6), Color(1.0, 0.25, 0.16), 5.0, 2.6)
	var g := _ator("cavaleiro", Vector2(0, 0), Vector2(0, 10), 0.0, 1.0)
	g.capa.queue_free()
	g.capa = null
	g.pes.active = false
	g.scale = Vector3.ONE * 37.0
	g.global_position = Vector3(-2, regiao.altura(-2, -122) - 1.0, -122.0)
	g.faz("ajoelhado", {"entra": 0.0})
	var sombra := StandardMaterial3D.new() # recorte escuro contra a lua
	sombra.albedo_color = Color(0.030, 0.009, 0.012)
	sombra.roughness = 0.75
	sombra.disable_fog = true
	for m in g.malhas:
		m.material_override = sombra
		m.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	_olho = VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("clarao", {"cor": Color(0.45, 0.95, 1.0)}))
	_olho.visible = false
	_soltos.append(_olho)
	regiao._bruma(Vector3(0, 2, -112), Vector3(50, 3, 10), 40, Vector2(16, 34), Color(0.20, 0.055, 0.05), 0.5, Vector3(2.0, 0.6, 0))


func _anda_colosso(_d: float) -> void:
	var g: Figura = atores[1].f
	if _uma("ergue", 0.5):
		g.solta_acao(2.6)


# ---------- Planos: câmara ----------

func _camara() -> void:
	if regiao == null:
		_olha(Vector3(0, -500, 0), Vector3(0, -500, -10), 40, 0.0)
		return
	match plano[0]:
		"costa_voo":
			var k := _s()
			_olha(Vector3(-66, 3.2, -112).lerp(Vector3(-15, 10.5, -50), lerpf(k, _k(), 0.6)), Vector3(-8, 14, -14).lerp(Vector3(0, 19.5, 2), k), 42.0, 1.4, -0.03 * (1.0 - k))
			if _uma(1, 1.5):
				_troveja(Vector3(-52, 150, 150), Vector3(-34, 36, 140))
			if _uma(2, 3.7):
				_troveja(Vector3(52, 150, 130), Vector3(36, 30, 120))
		"costa_vigia":
			var a: Vector3 = atores[0].f.global_position
			_olha(a + Vector3(-1.5, 1.05, -2.5).lerp(Vector3(-1.05, 1.25, -2.1), _k()), a + Vector3(0.42, 1.42, 0), 44.0, 1.2, 0.02)
			if _uma(1, 1.25):
				_troveja(Vector3(130, 170, 74), Vector3(98, 12, 56))
		"neve_voo":
			var z := lerpf(13.5, 6.0, lerpf(_s(), _k(), 0.5))
			var x: float = regiao.relevo.trilho_x(6.0)
			_olha(Vector3(x + 1.6, regiao.altura(x, z) + lerpf(1.2, 3.0, _s()), z), Vector3(regiao.relevo.trilho_x(-40.0) + 1.0, lerpf(8.5, 10.5, _s()), -46), 48.0, 1.0)
		"neve_chama":
			var a: Vector3 = atores[0].f.global_position
			_olha(a + Vector3(1.5, 1.35, 2.9).lerp(Vector3(1.1, 1.45, 2.4), _k()), a + Vector3(-0.45, 1.35, 0), 40.0, 1.2)
		"cinza_voo":
			var p := Vector3(-3.0, 0, 9.5).lerp(Vector3(0.7, 0, 3.6), lerpf(_s(), _k(), 0.5))
			_olha(Vector3(p.x, regiao.altura(p.x, p.z) + lerpf(0.9, 1.5, _s()), p.z), Vector3(0.2, 2.1, -16), 42.0, 1.0)
		"cinza_corre":
			var a: Vector3 = atores[0].f.global_position
			_olha(a + Vector3(1.5, 1.0, -3.2), a + Vector3(-0.5, 1.2, 0.6), 48.0, 3.0, -0.05)
		"cinza_golpe":
			_olha(Vector3(-1.9, regiao.altura(0, 0) + 1.15, 2.5).lerp(Vector3(-1.4, regiao.altura(0, 0) + 1.2, 2.7), _k()), Vector3(-0.15, 1.1 + regiao.altura(0, 0), -1.3), 46.0, 1.5, 0.04)
		"cat_nave":
			var k := lerpf(_s(), _k(), 0.55)
			_olha(Vector3(-2.6, 1.3, 2.0).lerp(Vector3(-0.7, 3.1, -25.0), k), Vector3(0.6, 9.5, -60).lerp(Vector3(0, 11.0, -80), k), 52.0, 0.8)
		"cat_cavaleiro":
			var a: Vector3 = atores[0].f.global_position
			_olha(a + Vector3(-1.2, 0.75, 3.7).lerp(Vector3(-0.8, 0.85, 3.0), _k()), a + Vector3(0.1, lerpf(1.25, 1.7, _s()), 0), 40.0, 1.0)
		"m_meteoro":
			var x: float = regiao.relevo.trilho_x(-14.0)
			_olha(regiao.chao(x + 2.6, -2.6) + Vector3(0, 1.5, 0), regiao.chao(x - 0.4, -17.0) + Vector3(0, 3.0, 0), 50.0, 2.0)
		"m_espinhos":
			_olha(regiao.chao(-2.6, -3.2) + Vector3(0, 0.8, 0), regiao.chao(0.2, -9.0) + Vector3(0, 2.2, 0), 54.0, 2.0)
		"m_tufao":
			_olha(regiao.chao(0.9, -5.2) + Vector3(0, 1.5, 0), regiao.chao(-0.6, -11.0) + Vector3(0, 2.7, 0), 58.0, 2.0)
		"m_bruto":
			_olha(regiao.chao(-2.3, 2.6) + Vector3(0, 0.6, 0), regiao.chao(0.2, -2.6) + Vector3(0, 2.2, 0), 56.0, 1.5)
		"m_lanca":
			_olha(Vector3(3.6, 1.2, -28.6), Vector3(-0.2, 3.4, -40), 50.0, 1.5)
		"m_duelo":
			_olha(Vector3(0.1, 1.15, -30.5), Vector3(0.1, 1.45, -34), 42.0, 1.5, 0.05)
		"colosso":
			var a: Vector3 = atores[0].f.global_position
			var k := _s()
			_olha(a + Vector3(-1.9, 0.5, 5.6).lerp(Vector3(-1.6, 0.4, 4.6), _k()), a + Vector3(-1.5, lerpf(1.9, 3.2, k), -8.0), 46.0, 0.8)
			if _olho:
				var g: Figura = atores[1].f
				var h := g.osso("Head")
				_olho.global_position = h + Vector3(0, -0.4, 10)
				(_olho.mesh as QuadMesh).size = Vector2(28, 12) * _s(2.9, 3.4)
				_olho.visible = t > 2.9


func _preto() -> float:
	match plano[0]:
		"abre", "titulo": return 0.0
		"costa_voo": return 1.0 - _s(0.0, 0.9)
		"neve_voo", "cinza_voo", "cat_nave": return 1.0 - _s(0.0, 0.25)
		"costa_vigia", "cinza_golpe": return _s(dura - 0.18, dura)
		"neve_chama": return _s(dura - 0.2, dura)
		"colosso": return maxf(1.0 - _s(0.15, 1.3), _s(dura - 0.10, dura))
	return 0.0


func _clarao() -> float:
	if plano[0].begins_with("m_"):
		var k := 0.5 * (1.0 - _k(0.0, 0.10))
		if plano[0] == "m_duelo":
			k = maxf(k, _s(0.68, 0.8))
		return k
	return 0.0


# ---------- Letras: uma de cada vez ----------

func _escreve() -> void:
	var w := _letra.size
	var e := w.y / 544.0
	match plano[0] if not plano.is_empty() else "":
		"abre":
			_letra.draw_rect(Rect2(Vector2.ZERO, w), Color(0.012, 0.011, 0.013))
			_linha(TITULO, "Doze noites a muralha aguentou.", w * 0.5 + Vector2(0, 14 * e), 40 * e, _s(0.25, 0.9) * (1.0 - _s(1.85, 2.3)), 1)
		"costa_voo", "neve_voo", "cinza_voo", "cat_nave":
			var k := _s(0.8, 1.3) * (1.0 - _s(dura - 0.7, dura - 0.25))
			var p := Vector2(56 * e, w.y - 48 * e)
			_letra.draw_line(p + Vector2(0, 14 * e), p + Vector2(230 * e * _s(0.8, 1.9), 14 * e), Color(0.93, 0.45, 0.17, k * 0.8), 1.5 * e)
			_linha(TITULO, RegiaoCinema.NOMES[plano[1]], p, 34 * e, k, 0)
		"titulo":
			_letra.draw_rect(Rect2(Vector2.ZERO, w), Color(0.012, 0.011, 0.013))
			var k := _s(0.05, 0.5)
			for i in 90: # brasas que sobem
				var a := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
				var b := fposmod(sin(i * 78.233) * 24634.6345, 1.0)
				var v := fposmod(b + t * (0.07 + 0.12 * a), 1.0)
				var q := Vector2((a + 0.02 * sin(t * 1.7 + i)) * w.x, w.y * (1.05 - v * 1.1))
				_letra.draw_circle(q, e * (0.8 + 1.5 * a), Color(1.0, 0.42 + 0.2 * b, 0.12, (1.0 - v) * 0.8 * k))
			_linha(TITULO, "A Cinza de Oakhaven", w * 0.5 + Vector2(0, 10 * e), 86 * e * lerpf(0.97, 1.0, _k()), k, 1)
			var l := 190 * e * _s(0.4, 1.4)
			_letra.draw_line(w * 0.5 + Vector2(-l, 42 * e), w * 0.5 + Vector2(l, 42 * e), Color(0.93, 0.45, 0.17, 0.8 * k), 1.5 * e)
			_linha(TEXTO, "A décima terceira noite", w * 0.5 + Vector2(0, 80 * e), 25 * e, _s(1.1, 1.8), 1)


func _linha(f: Font, texto: String, p: Vector2, tam: float, k: float, alinha: int) -> void:
	var n := int(round(tam))
	var x := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	_letra.draw_string_outline(f, p - Vector2(x * 0.5 * alinha, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 6, Color(0.02, 0.018, 0.02, k * 0.55))
	_letra.draw_string(f, p - Vector2(x * 0.5 * alinha, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(OSSO, k))

class_name CenarioAventura
extends Node3D
## Tudo o que se vê do mundo de 4 x 4 km: chão, construções, flora, relva, água, lanternas e céu.
## Não conhece regras do jogo. Quem manda chama `segue()` uma vez por quadro.

const DADOS := "res://world/dados/"
const PINTURA := "res://assets/pintura/"
const LUZES := 9 ## lanternas que alumiam mesmo, as mais próximas

var mapa: MapaMundo
var relevo: RelevoMundo
var obras: ObrasMundo
var zona: ZonaInicial
var blocos: ChunkStreamer
var beira: BeiraMundo
var flora: FloraMundo
var relva: RelvaMundo
var ar: BiomeAtmosphere
var solto: ArMundo
var contacto: ContactoMundo
var miudo: MiudoMundo
var mats := {}

var _mar: MeshInstance3D
var _lumes: Array[Dictionary] = []
var _pool: Array[OmniLight3D] = []
var _relogio := 0.0
var _vez_luz := 0.0
var _noite := 0.0
var _rumo := Vector2.ZERO


func ergue() -> void:
	var d: DadosMundo = load(DADOS + "mundo.res")
	ZonaInicial.molda(d)
	mapa = MapaMundo.new(d)
	_materiais()
	ar = BiomeAtmosphere.new()
	ar.cenario = self
	add_child(ar)
	relevo = RelevoMundo.new()
	add_child(relevo)
	relevo.prepara(mapa, mats.terreno)
	obras = ObrasMundo.new()
	add_child(obras)
	obras.prepara(d, mats.obra, mats.rio, mats.lava)
	zona = ZonaInicial.new()
	add_child(zona)
	zona.ergue(mapa, mats.obra, d)
	blocos = ChunkStreamer.new()
	add_child(blocos)
	blocos.prepara(mapa, relevo, mats.obra)
	beira = BeiraMundo.new()
	add_child(beira)
	beira.prepara(mapa, mats.obra, blocos)
	flora = FloraMundo.new()
	add_child(flora)
	flora.prepara(mapa, mats.folha, mats.rocha, mats.cartao)
	contacto = ContactoMundo.new()
	add_child(contacto)
	contacto.prepara(mapa, flora)
	miudo = MiudoMundo.new()
	add_child(miudo)
	miudo.prepara(mapa, flora, mats.miudo)
	var rei := CarvalhoRei.new()
	add_child(rei)
	rei.ergue(mapa, flora)
	relva = RelvaMundo.new()
	add_child(relva)
	solto = ArMundo.new()
	solto.name = "ArSolto"
	add_child(solto)
	solto.prepara(self, mats.bruma, mats.facho)
	_faz_mar()
	_acende()
	ajusta()


## Volta a ler o perfil de qualidade.
func ajusta() -> void:
	var p := QualityProfiles.agora()
	var r: float = p.relva
	relva.prepara(mapa, mats.relva, float(p.densidade), clampf(r, 40.0, 170.0))
	flora.ajusta(clampf(20.0 + r * 0.24, 26.0, 62.0), clampf(70.0 + r * 0.8, 95.0, 220.0), clampf(500.0 + r * 5.0, 600.0, 1500.0))
	miudo.ajusta(float(p.densidade), clampf(0.42 + r / 270.0, 0.5, 1.15))
	solto.ajusta()
	contacto.repete()
	obras.alcance = clampf(0.55 + r / 260.0, 0.65, 1.3)


func _materiais() -> void:
	var img := Image.create_from_data(MapaMundo.N, MapaMundo.N, false, Image.FORMAT_RF, mapa.d.alt.to_byte_array())
	var t := {"altura": ImageTexture.create_from_image(img), "baixios": _baixios(img), "grao": load(PINTURA + "grao.png")}
	for n: String in ["nor", "masc", "relva", "chao", "rocha", "flor"]:
		t[n] = ZonaInicial.pinta(n, load(DADOS + n + ".res"), mapa.d)
	var chao: Texture2D = load(PINTURA + "chao.png")
	var obra: Texture2D = load(PINTURA + "obra.png")
	for q: Array in [["terreno", "triplanar_terrain", chao], ["obra", "dark_fantasy_masonry", obra], ["folha", "folha", null], ["rocha", "rocha", chao], ["cartao", "cartao", null], ["relva", "relva", null], ["mar", "agua", null], ["rio", "agua", null], ["lava", "lava", null], ["miudo", "res://shaders/miudo.gdshader", null], ["lume", "lume", null], ["bruma", "banco_nevoa", null], ["facho", "facho_luz", null], ["fumo", "fumo_fogueira", null]]:
		var m := ShaderMaterial.new()
		m.shader = load(q[1] if "/" in q[1] else "res://shaders/%s.gdshader" % (q[1] if "_" in q[1] else q[1] + "_aventura"))
		for n: String in t:
			m.set_shader_parameter(n, t[n])
		if q[2]:
			m.set_shader_parameter("pintura", q[2])
		mats[q[0]] = m
	mats.folha.set_shader_parameter("folhas", load(PINTURA + "folhas.png"))
	mats.obra.set_shader_parameter("pintura_chao", chao)
	mats.rio.set_shader_parameter("rio", true)
	mats.rio.render_priority = 1
	mats.cartao.set_shader_parameter("retratos", load(PINTURA + "retratos.png"))


## O chão alisado em casas de 64 m: diz ao ar onde há covas para encher de névoa.
static func _baixios(altura: Image) -> ImageTexture:
	var i := altura.duplicate() as Image
	i.resize(1024, 1024, Image.INTERPOLATE_BILINEAR)
	for v in 4:
		i.shrink_x2()
	i.convert(Image.FORMAT_RH) # meia precisão: a de 32 bits não se filtra em todos os celulares
	return ImageTexture.create_from_image(i)


## Põe o mesmo valor em todos os materiais do mundo.
func todos(nome: StringName, valor: Variant) -> void:
	for m: ShaderMaterial in mats.values():
		m.set_shader_parameter(nome, valor)
	if flora:
		for m: ShaderMaterial in flora.materiais():
			m.set_shader_parameter(nome, valor)
	if miudo:
		for m in miudo.materiais():
			m.set_shader_parameter(nome, valor)
	if relva:
		for t in relva.tapetes:
			t.mat.set_shader_parameter(nome, valor)


func _faz_mar() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(9000, 9000)
	_mar = MeshInstance3D.new()
	_mar.mesh = p
	_mar.material_override = mats.mar
	_mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mar.position.y = MapaMundo.MAR
	add_child(_mar)


func _acende() -> void:
	for l: Dictionary in mapa.d.mundo.luzes.tochas:
		_lumes.append({"p": Vector3(l.x, l.y, l.z), "c": Color(1.0, 0.68, 0.36), "f": float(l.forca) * 4.2, "r": 13.0})
	for l: Dictionary in mapa.d.mundo.luzes.brasas + mapa.d.mundo.get("cidades", {}).get("luzes", []):
		_lumes.append({"p": Vector3(l.x, l.y, l.z), "c": Color.hex((int(l.c) << 8) | 0xff), "f": minf(float(l.f) * 0.24, 5.0), "r": float(l.r) * 1.1})
	_lumes.append_array(beira.luzes())
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4)
	m.mesh = q
	m.instance_count = _lumes.size()
	for i in _lumes.size():
		m.set_instance_transform(i, Transform3D(Basis.IDENTITY, _lumes[i].p))
		var c: Color = _lumes[i].c
		m.set_instance_color(i, Color(c.r, c.g, c.b, fmod(i * 0.618, 1.0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.material_override = mats.lume
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	for i in LUZES:
		var o := OmniLight3D.new()
		o.visible = false
		o.omni_attenuation = 1.2
		o.light_specular = 0.0
		add_child(o)
		_pool.append(o)


var a_cavalo := false


func segue(p: Vector3, olho: Vector3, delta: float, tudo := false) -> void:
	_relogio += delta * float(ar.vento)
	var v := Vector4(0.88, 0.47, 0.75 + 0.35 * float(ar.vento), _relogio)
	_rumo += Vector2(v.x, v.y) * delta * -5.0
	todos(&"vento", v)
	todos(&"ceu_dia", Vector4(_rumo.x, _rumo.y, ar.sombra_nuvem, ar.chuva))
	# o que tapa quem se joga abre-se em grão; a cavalo a roda é maior
	todos(&"lente", olho)
	todos(&"vigiado", Vector4(p.x, p.y + (2.0 if a_cavalo else 1.1), p.z, 0.0 if tudo else 1.9 if a_cavalo else 1.35))
	relevo.olha(olho)
	blocos.segue(p, tudo)
	obras.segue(olho, tudo)
	flora.segue(olho, tudo)
	relva.segue(olho, p)
	miudo.segue(olho, tudo)
	if contacto.segue(p):
		todos(&"pes", contacto.quadro())
		todos(&"pes_em", contacto.em())
	_mar.position.x = snappedf(olho.x, 16.0)
	_mar.position.z = snappedf(olho.z, 16.0)
	ar.relogio(_relogio)
	ar.segue(p, get_viewport().get_camera_3d(), delta)
	solto.segue(p, olho, ar.luz.basis.z)
	_vez_luz -= delta
	if _vez_luz <= 0.0:
		_vez_luz = 0.4
		_escolhe_luzes(p)


func _escolhe_luzes(p: Vector3) -> void:
	_noite = ar.janelas
	var l := []
	for q in _lumes:
		var d := (q.p as Vector3).distance_squared_to(p)
		if d < 3600.0:
			l.append([d, q])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in LUZES:
		var o := _pool[i]
		o.visible = i < l.size() and _noite > 0.1
		if o.visible:
			var q: Dictionary = l[i][1]
			o.global_position = q.p
			o.light_color = q.c
			o.omni_range = q.r
			o.light_energy = float(q.f) * _noite * smoothstep(3600.0, 2000.0, float(l[i][0]))


func pronto(p: Vector3) -> bool:
	return relevo.firme(p) and obras.falta(p) == 0 and flora.falta() == 0 and miudo.falta() == 0 and contacto.pronto()


func hora(i: int) -> void:
	ar.muda(i, 0.0)

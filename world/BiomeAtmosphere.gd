class_name BiomeAtmosphere
extends Node3D
## O ar do mundo: céu pintado, sol dourado ou lua, sombra azul, ar em camadas (longe, rente ao chão, clarão do astro).
## Junta a hora do dia (AmbienteHora) com a terra em que se está (AresTerra) e passa de uma para outra devagar.
## Monta os seus próprios nós: Ambiente, Astro (o sol ou a lua), Contraluz e Ar (pólen, neve, cinza).

signal hora_mudou(nome: String)

const HORAS: Array[AmbienteHora] = [preload("res://data/hora_dia.tres"), preload("res://data/hora_entardecer.tres"), preload("res://data/hora_noite.tres"), preload("res://data/hora_lua.tres")]
const CEU := preload("res://shaders/ceu_aventura.gdshader")
## Camada de desenho das figuras: só elas recebem a luz por trás.
const CAMADA_FIGURAS := 1 << 1
## Segundos que leva a mudar de ar ao passar de uma terra para outra.
const RITMO := 2.6
## O máximo que o ar tapa: a silhueta das serras nunca se perde de todo.
const TETO := 0.93

var cenario: CenarioAventura
var luz: DirectionalLight3D
var contraluz: DirectionalLight3D
var ambiente: WorldEnvironment
var cinzas: GPUParticles3D
var atual := 0
var chuva := 0.0
var vento := 1.0
var _tons: GradientTexture1D
var _tons_feitos := Vector3.ZERO
var janelas := 0.0
var sombra_nuvem := 0.3
## Debaixo da terra: a cor da pedra. Preto quer dizer que se está à superfície.
var gruta := Color.BLACK

var _agora: AmbienteHora
var _tween: Tween
var _ar := AresTerra.PADRAO.duplicate()
var _vez := 0.0
var _po: ShaderMaterial
var _ceu: ShaderMaterial


func _init() -> void:
	name = "Atmosfera"
	ambiente = WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = _faz_ambiente()
	add_child(ambiente)
	luz = DirectionalLight3D.new()
	luz.name = "Astro"
	luz.shadow_enabled = true
	luz.shadow_blur = 1.4
	luz.shadow_bias = 0.06
	luz.shadow_normal_bias = 1.8
	add_child(luz)
	contraluz = DirectionalLight3D.new()
	contraluz.name = "Contraluz"
	contraluz.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	contraluz.light_cull_mask = CAMADA_FIGURAS
	contraluz.light_specular = 0.6
	add_child(contraluz)
	cinzas = _poeira()
	add_child(cinzas)


func _ready() -> void:
	_aplica(HORAS[atual])


func _faz_ambiente() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var s := Sky.new()
	_ceu = ShaderMaterial.new()
	_ceu.shader = CEU
	_ceu.set_shader_parameter("grao", load("res://assets/pintura/grao.png"))
	_ceu.set_shader_parameter("pintura", load("res://assets/pintura/obra.png"))
	s.sky_material = _ceu
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_sky_contribution = 0.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	e.glow_enabled = true
	e.glow_normalized = false
	e.glow_intensity = 0.42
	e.glow_strength = 0.95
	e.glow_bloom = 0.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_hdr_threshold = 1.05
	e.glow_hdr_scale = 1.6
	e.fog_enabled = true
	e.fog_depth_curve = 0.62
	e.fog_sun_scatter = 0.08
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	_tons = GradientTexture1D.new()
	_tons.width = 64
	_tons.gradient = Gradient.new()
	_tons.gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.30, 0.55, 0.80, 1.0])
	e.adjustment_color_correction = _tons
	return e


## Sombras frias e claros de âmbar, canal a canal. O preto e o branco ficam onde estavam: nada estoura nem se afoga.
func _pinta_tons(sombra: Color, claro: Color, forca: float) -> void:
	var chave := Vector3(sombra.r + claro.r * 7.0, sombra.g + claro.g * 7.0, sombra.b + claro.b * 7.0) * (1.0 + forca)
	if chave.is_equal_approx(_tons_feitos):
		return
	_tons_feitos = chave
	var cores := PackedColorArray()
	for x: float in _tons.gradient.offsets:
		var s := 4.0 * x * pow(1.0 - x, 3.0) * forca # mais forte perto de 0,25
		var c := 4.0 * pow(x, 3.0) * (1.0 - x) * forca # mais forte perto de 0,75
		var f := func(a: float, b: float) -> float: return clampf(x + (a - 0.5) * s + (b - 0.5) * c, 0.0, 1.0)
		cores.append(Color(f.call(sombra.r, claro.r), f.call(sombra.g, claro.g), f.call(sombra.b, claro.b)))
	_tons.gradient.colors = cores


func _poeira() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Ar"
	p.amount = 220
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-40, -16, -40), Vector3(80, 34, 80))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(26, 7, 26)
	m.direction = Vector3(1, 0.1, 0.4)
	m.spread = 25.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 1.6
	m.gravity = Vector3(0, -0.05, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.scale_min = 0.5
	m.scale_max = 2.0
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	_po = ShaderMaterial.new()
	_po.shader = preload("res://shaders/poeira.gdshader")
	q.material = _po
	p.draw_pass_1 = q
	return p


func muda(indice: int, segundos := 3.0) -> void:
	atual = posmod(indice, HORAS.size())
	var de := _agora
	var para := HORAS[atual]
	hora_mudou.emit(para.nome)
	if _tween:
		_tween.kill()
	if segundos <= 0.0 or de == null:
		_aplica(para)
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(func(k: float) -> void: _aplica(_mistura(de, para, k)), 0.0, 1.0, segundos)


static func _mistura(a: AmbienteHora, b: AmbienteHora, k: float) -> AmbienteHora:
	var r := AmbienteHora.new()
	for p in a.get_script().get_script_property_list():
		var n: StringName = p.name
		if p.type in [TYPE_FLOAT, TYPE_COLOR, TYPE_VECTOR2]:
			r.set(n, lerp(a.get(n), b.get(n), k))
	return r


func relogio(t: float) -> void:
	_ceu.set_shader_parameter("relogio", t)


## Uma vez por quadro: onde está quem joga e por onde se olha.
func segue(p: Vector3, olho: Camera3D, delta: float) -> void:
	cinzas.global_position = p + Vector3(0, 6, 0)
	if olho:
		# vem de trás das figuras, de cima e de lado: desenha-lhes o ombro e o elmo
		var b := olho.global_basis
		var de := (-b.z * 0.72 + b.x * 0.62 + Vector3.UP * 0.55).normalized()
		contraluz.global_basis = Basis.looking_at(-de)
	_vez -= delta
	if _vez > 0.0 or cenario == null:
		return
	_vez = 0.25
	if _anda(p, 1.0 - exp(-0.25 / RITMO * 2.0)) > 0.002 and _agora:
		_aplica(_agora)


## Põe já o ar da terra onde se chega, sem transição: ao viajar ou ao abrir a partida.
func salta(p: Vector3) -> void:
	if cenario:
		_anda(p, 1.0)
		if _agora:
			_aplica(_agora)


func refaz() -> void:
	if _agora:
		_aplica(_agora)


func chove(quanto: float) -> void:
	chuva = quanto
	if _agora:
		_aplica(_agora)


## Aproxima o ar do da terra em `p`. Devolve quanto mexeu.
func _anda(p: Vector3, k: float) -> float:
	var alvo: Dictionary = AresTerra.TERRAS.get(cenario.mapa.terra(p.x, p.z), {})
	var mexeu := 0.0
	for n: String in AresTerra.PADRAO:
		var quer: Variant = alvo.get(n, AresTerra.PADRAO[n])
		var novo: Variant = lerp(_ar[n], quer, k)
		if quer is Color:
			mexeu = maxf(mexeu, absf(quer.r - _ar[n].r) + absf(quer.g - _ar[n].g) + absf(quer.b - _ar[n].b))
		else:
			mexeu = maxf(mexeu, absf(float(quer) - float(_ar[n])))
		_ar[n] = novo
	return mexeu


func _aplica(h: AmbienteHora) -> void:
	_agora = h
	var a := _ar
	luz.rotation_degrees = Vector3(h.direcao_graus.x, h.direcao_graus.y, 0)
	luz.light_color = h.luz * (a.luz as Color)
	luz.light_energy = h.energia_luz * float(a.forca) * (1.0 - 0.55 * chuva)
	var cinza := Color(0.62, 0.70, 0.76)
	var ceu: Color = a.ceu
	var topo := h.topo * ceu
	var meio := h.meio * ceu
	var horizonte := h.horizonte * ceu
	var claro := clampf(h.horizonte.get_luminance(), 0.1, 0.9)
	if chuva > 0.0:
		topo = topo.lerp(cinza * claro * 0.7, 0.62 * chuva)
		meio = meio.lerp(cinza * claro * 0.9, 0.62 * chuva)
		horizonte = horizonte.lerp(cinza * claro, 0.5 * chuva)
	vento = h.vento * float(a.vento) + chuva * 0.8
	janelas = clampf(h.janelas + 0.25 * chuva, 0.0, 1.0)
	sombra_nuvem = 0.6 * (1.0 - 0.7 * h.janelas) * (1.0 - chuva)
	var nuvens := clampf(h.nuvens + float(a.nuvens) + 0.45 * chuva, 0.0, 1.0)
	var e := ambiente.environment
	e.ambient_light_color = h.ambiente * (a.ambiente as Color)
	e.ambient_light_energy = h.energia_ambiente
	var nevoa := h.nevoa * (a.nevoa as Color)
	nevoa = nevoa.lerp(cinza * claro, 0.45 * chuva)
	e.fog_light_color = nevoa
	# figuras e peças levam a mesma perda com a distância que os materiais do mundo
	var perda := 1.0 / (h.alcance_ar * lerpf(0.25, 1.0, float(a.perto)) * (1.0 - 0.5 * chuva))
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = perda
	e.tonemap_exposure = h.exposicao
	e.adjustment_contrast = 1.06
	_pinta_tons(h.tom_sombra, h.tom_claro, h.tom_forca)
	EstandartesMundo.sopra(vento)
	TracoFigura.astro(luz.basis.z)
	e.adjustment_saturation = float(a.cor) * (1.0 - 0.1 * chuva)
	for q: Array in [["cor_topo", topo], ["cor_meio", meio], ["cor_horizonte", horizonte], ["cor_nuvem", (h.nuvem * ceu).lerp(cinza * claro * 0.6, 0.6 * chuva)], ["cor_nuvem_luz", (h.nuvem_luz * ceu).lerp(cinza * claro, 0.6 * chuva)], ["cor_astro", h.cor_astro], ["brilho_astro", h.brilho_astro * (1.0 - 0.8 * chuva)], ["raio_astro", h.raio_astro], ["nuvens", nuvens], ["estrelas", h.estrelas * (1.0 - 0.8 * chuva)]]:
		_ceu.set_shader_parameter(q[0], q[1])
	contraluz.light_color = h.cor_contraluz
	contraluz.light_energy = h.contraluz
	contraluz.visible = h.contraluz > 0.01
	luz.visible = gruta == Color.BLACK
	e.background_mode = Environment.BG_SKY if luz.visible else Environment.BG_COLOR
	if not luz.visible:
		e.background_color = Color(0.01, 0.01, 0.015)
		e.ambient_light_color = gruta
		e.ambient_light_energy = 0.55
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_density = 0.9
		e.fog_light_color = gruta * 0.10
		e.fog_depth_begin = 16.0
		e.fog_depth_end = 90.0
		e.tonemap_exposure = 1.0
		contraluz.visible = true
		contraluz.light_color = gruta
		contraluz.light_energy = 0.5
	if cenario:
		var refl := horizonte.lerp(meio, 0.55).srgb_to_linear()
		var l := h.luz.srgb_to_linear()
		var forte := clampf(0.16 + 0.24 * h.energia_luz + 0.12 * h.energia_ambiente, 0.0, 1.05) * (1.0 - 0.25 * chuva)
		var d := luz.basis.z
		cenario.todos(&"mundo_ceu", Vector4(refl.r, refl.g, refl.b, forte))
		cenario.todos(&"astro", Vector4(d.x, d.y, d.z, minf(h.brilho_astro, 1.6) * (1.0 - 0.85 * chuva)))
		cenario.todos(&"astro_cor", Vector4(l.r, l.g, l.b, 0.0))
		cenario.todos(&"noite", janelas)
		# ao perto o ar é ardósia fria, ao longe é a cor da névoa a caminho do horizonte
		var longe := nevoa.lerp(horizonte, 0.35).srgb_to_linear()
		var frio := (nevoa * Color(0.62, 0.74, 0.92)).srgb_to_linear() * lerpf(0.62, 1.15, h.janelas)
		var camada := (h.camada + 0.0022 * chuva) * float(a.camada)
		cenario.todos(&"ar_longe", Vector4(longe.r, longe.g, longe.b, perda))
		cenario.todos(&"ar_perto", Vector4(frio.r, frio.g, frio.b, TETO))
		cenario.todos(&"ar_sol", Vector4(d.x, d.y, d.z, h.clarao * (1.0 - 0.85 * chuva)))
		cenario.todos(&"ar_sol_cor", Vector4(l.r, l.g, l.b, camada))
		var bruma := nevoa.lerp(h.luz * (a.luz as Color), lerpf(0.12, 0.34, h.janelas) * (1.0 - chuva)).srgb_to_linear() * lerpf(0.80, 1.0, h.janelas)
		cenario.todos(&"ar_bruma", Vector3(bruma.r, bruma.g, bruma.b))
		cenario.todos(&"ar_baixo", Vector4(h.camada_alta, 0.6 + 0.8 * chuva, 0.7, 0.0))
		(cenario.mats.bruma as ShaderMaterial).set_shader_parameter("bancos", clampf(h.bancos + float(a.bancos) + 0.25 * chuva, 0.0, 1.0))
		(cenario.mats.facho as ShaderMaterial).set_shader_parameter("fachos", h.fachos * float(a.fachos) * (1.0 - chuva))
		_ceu.set_shader_parameter("bruma", Vector4(longe.r, longe.g, longe.b, clampf(0.35 + 260.0 * perda, 0.0, 0.92)))
		_ceu.set_shader_parameter("clarao", Vector3(l.r, l.g, l.b) * h.clarao * (1.0 - 0.85 * chuva))
		_ceu.set_shader_parameter("raios", h.fachos * 0.45 * (1.0 - chuva))
		_po.set_shader_parameter("sol", Vector4(d.x, d.y, d.z, h.clarao * (1.0 - chuva)))
		_po.set_shader_parameter("sol_cor", Vector3(l.r, l.g, l.b))
	if is_inside_tree():
		get_tree().call_group("fogos", "acende", h.fogos)
	# o que anda no ar apanha a luz que houver
	var luzes := e.ambient_light_color * (e.ambient_light_energy * 0.5) + luz.light_color * (luz.light_energy * 0.26)
	var po: Color = a.po
	var cor := Vector3(po.r * luzes.r, po.g * luzes.g, po.b * luzes.b)
	_po.set_shader_parameter("cor", cor * minf(1.0, 0.8 / maxf(cor.length(), 0.01)))
	(cinzas.draw_pass_1 as QuadMesh).size = Vector2.ONE * 0.042 * float(a.po_tamanho)
	(cinzas.process_material as ParticleProcessMaterial).gravity = Vector3(0, -float(a.po_queda) * 0.3, 0)
	cinzas.amount_ratio = clampf(float(a.po_quanto) * float(QualityProfiles.agora().densidade), 0.02, 1.0)
	cinzas.emitting = chuva < 0.5

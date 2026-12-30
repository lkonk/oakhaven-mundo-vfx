class_name BiomeAtmosphere
extends AtmosferaMundo
## O ar do mundo: céu, sol quente, sombras de ardósia, névoa só muito ao longe e cor final.
## Junta a hora do dia (AmbienteHora) com a terra em que se está (AmbienteTerra) e passa de uma
## para outra devagar. Quem joga nunca vê a troca, só dá por ela.
## Monta os seus próprios nós: Ambiente, Astro (o sol ou a lua), Contraluz e Cinzas.

## Na ordem de TerrainGenerator.terra(); a última é a terra neutra.
const TERRAS: Array[AmbienteTerra] = [
	preload("res://data/terra_mata.tres"), preload("res://data/terra_campo.tres"), preload("res://data/terra_cinza.tres"),
	preload("res://data/terra_paul.tres"), preload("res://data/terra_serra.tres"), preload("res://data/terra_cidade.tres"),
]
## Tira de 32 quadros de 32 x 32, feita por ferramentas/cores.py.
const CORES := preload("res://assets/texturas/cores.png")
const CHAO := preload("res://data/terreno_calcada.tres")
const PAREDE := preload("res://data/alvenaria.tres")
const MAR := preload("res://data/agua_calcada.tres")
const CEU := preload("res://mundo_vfx/shaders/ceu.gdshader")
const RUIDO := preload("res://mundo_vfx/texturas/ruido.png")
## Camada de desenho das figuras: só elas recebem a luz por trás.
const CAMADA_FIGURAS := 1 << 1
## Segundos que leva a mudar de ar ao passar de uma terra para outra.
const RITMO := 2.6

var mapa: TerrainGenerator
var contraluz: DirectionalLight3D
var cinzas: GPUParticles3D
var chuva := 0.0

var _pesos := PackedFloat32Array([0, 0, 0, 0, 0, 1])
var _terra := AmbienteTerra.new()
var _vez := 0.0
var _po: StandardMaterial3D


func _init() -> void:
	name = "Atmosfera"
	hora_inicial = 0
	var w := WorldEnvironment.new()
	w.name = "Ambiente"
	w.environment = _ambiente()
	add_child(w)
	var sol := DirectionalLight3D.new()
	sol.name = "Astro"
	sol.shadow_enabled = true
	sol.shadow_blur = 1.3
	sol.shadow_bias = 0.06
	sol.shadow_normal_bias = 1.6
	add_child(sol)
	contraluz = DirectionalLight3D.new()
	contraluz.name = "Contraluz"
	contraluz.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	contraluz.light_cull_mask = CAMADA_FIGURAS
	contraluz.light_specular = 0.7
	add_child(contraluz)
	cinzas = _poeira()
	add_child(cinzas)


static func _ambiente() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var s := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = CEU
	m.set_shader_parameter("ruido", RUIDO)
	s.sky_material = m
	# o reflexo do céu serve só o aço e a água: chega pequeno e às fatias
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.sky = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_sky_contribution = 0.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# ombro firme: as luzes comprimem antes de rebentar e o preto fica preto
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_normalized = false
	e.glow_intensity = 0.5
	e.glow_strength = 0.95
	e.glow_bloom = 0.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_hdr_threshold = 1.05
	e.glow_hdr_scale = 1.6
	e.fog_enabled = true
	e.fog_sun_scatter = 0.10
	e.fog_height = MapaRelevo.NIVEL_AGUA + 1.4
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_color_correction = _tabela()
	return e


## A tira de cores passa a textura de três dimensões.
static func _tabela() -> ImageTexture3D:
	var tira := CORES.get_image()
	if tira.is_compressed():
		tira.decompress()
	tira.convert(Image.FORMAT_RGB8)
	var n := tira.get_height()
	var l: Array[Image] = []
	for i in n:
		l.append(tira.get_region(Rect2i(i * n, 0, n, n)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, l)
	return t


func _poeira() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Cinzas"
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
	m.scale_max = 1.4
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	_po = StandardMaterial3D.new()
	_po.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_po.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_po.billboard_keep_scale = true
	_po.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_po.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_po.distance_fade_min_distance = 0.4
	_po.distance_fade_max_distance = 1.6
	q.material = _po
	p.draw_pass_1 = q
	return p


func _ready() -> void:
	super()
	_assenta_terra()


## Uma vez por quadro: onde está quem joga e por onde se olha.
func segue(p: Vector3, olho: Camera3D, delta: float) -> void:
	cinzas.global_position = p + Vector3(0, 6, 0)
	if olho:
		# vem de trás das figuras, de cima e de lado: desenha-lhes o ombro e o elmo
		var b := olho.global_basis
		var de := (-b.z * 0.72 + b.x * 0.62 + Vector3.UP * 0.55).normalized()
		contraluz.global_basis = Basis.looking_at(-de)
	_vez -= delta
	if _vez > 0.0 or mapa == null:
		return
	_vez = 0.2
	if _anda(p, 1.0 - exp(-0.2 / RITMO * 2.0)) > 0.002:
		_assenta_terra()


## Põe já o ar da terra onde se chega, sem transição: ao viajar ou ao abrir a partida.
func salta(p: Vector3) -> void:
	if mapa:
		_anda(p, 1.0)
		_assenta_terra()


func chove(quanto: float) -> void:
	chuva = quanto
	_aplica(_agora)


## Aproxima os pesos das terras dos do sítio `p`. Devolve quanto mexeu.
func _anda(p: Vector3, k: float) -> float:
	var t := mapa.terra(p.x, p.z)
	var soma := 0.0
	for v in t:
		soma += v
	t.append(maxf(1.0 - soma, 0.0))
	soma = maxf(soma, 1.0)
	var mexeu := 0.0
	for i in t.size():
		var d := (t[i] / soma - _pesos[i]) * k
		_pesos[i] += d
		mexeu = maxf(mexeu, absf(d))
	return mexeu


func _assenta_terra() -> void:
	var r := AmbienteTerra.new()
	for q in r.get_script().get_script_property_list():
		if q.type != TYPE_FLOAT and q.type != TYPE_COLOR:
			continue
		var n: StringName = q.name
		var v: Variant = TERRAS[0].get(n) * _pesos[0]
		for i in range(1, TERRAS.size()):
			v += TERRAS[i].get(n) * _pesos[i]
		r.set(n, v)
	_terra = r
	if _agora:
		_aplica(_agora)


func _aplica(h: AmbienteHora) -> void:
	var t := _terra
	var r: AmbienteHora = h.duplicate()
	r.luz = h.luz * t.luz
	r.energia_luz = h.energia_luz * t.energia_luz * (1.0 - 0.38 * chuva)
	r.ambiente = h.ambiente * t.ambiente
	r.energia_ambiente = h.energia_ambiente * t.energia_ambiente
	r.nevoa = h.nevoa * t.nevoa
	r.densidade_nevoa = h.densidade_nevoa * t.densidade * (1.0 + 0.3 * chuva)
	r.nevoa_baixa = h.nevoa_baixa * t.baixa
	r.horizonte = h.horizonte * t.ceu
	r.nuvem = h.nuvem * t.ceu * (1.0 - 0.15 * chuva)
	r.nuvem_luz = h.nuvem_luz * t.ceu * (1.0 - 0.35 * chuva)
	r.nuvens = clampf(h.nuvens + t.nuvens + 0.16 * chuva, 0.0, 1.0)
	r.vento = h.vento * t.vento + chuva * 0.8
	super(r)
	_agora = h
	var e := ambiente.environment
	e.tonemap_exposure = h.exposicao
	e.adjustment_contrast = t.contraste
	e.adjustment_saturation = t.saturacao * (1.0 - 0.08 * chuva)
	contraluz.light_color = h.cor_contraluz
	contraluz.light_energy = h.contraluz
	contraluz.visible = h.contraluz > 0.01
	var refl := r.horizonte.lerp(r.topo, 0.45).srgb_to_linear()
	var ceu := Vector4(refl.r, refl.g, refl.b, 1.0)
	for m: ShaderMaterial in [CHAO, PAREDE, MAR]:
		m.set_shader_parameter("mundo_ceu", ceu)
	for m: ShaderMaterial in [CHAO, PAREDE]:
		m.set_shader_parameter("molhado", chuva)
	PAREDE.set_shader_parameter("noite", h.janelas)
	FloraCalcada.vento(Vector4(0.9, 0.0, 0.42, r.vento))
	FloraCalcada.sol(luz.global_basis.z if luz.is_inside_tree() else Vector3.UP)
	# o pó apanha a luz que houver
	var claro := r.ambiente * (r.energia_ambiente * 0.55) + r.luz * (r.energia_luz * 0.30)
	_po.albedo_color = Color(t.po.r * claro.r, t.po.g * claro.g, t.po.b * claro.b, 0.85)
	(cinzas.draw_pass_1 as QuadMesh).size = Vector2.ONE * 0.035 * t.po_tamanho
	(cinzas.process_material as ParticleProcessMaterial).gravity = Vector3(0, -t.po_queda * 0.3, 0)
	cinzas.amount_ratio = clampf(t.po_quanto * float(QualityProfiles.agora().densidade), 0.0, 1.0)
	cinzas.emitting = chuva < 0.5

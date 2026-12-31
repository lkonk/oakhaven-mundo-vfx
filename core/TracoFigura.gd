class_name TracoFigura
extends RefCounted
## Dá contorno, hachura e ruído de dissolução a todas as matérias de figuras, e liga ou desliga conforme o perfil.
## Um só material de contorno para toda a gente (e outro para os bichos, que não têm UV de ruído).

const RUIDO := preload("res://data/ruido_dissolve.tres")

static var _gente: Array[ShaderMaterial] = []
static var _bichos: Array[ShaderMaterial] = []
static var _traco: Array[ShaderMaterial] = []
static var _largo := 2.6
static var _hachura := 0.0
static var _astro := Vector3.UP


## Diz às figuras de onde vem a luz, para a hachura cair só do lado da sombra.
static func astro(para: Vector3) -> void:
	if para.is_equal_approx(_astro):
		return
	_astro = para
	todos(&"hatch_light", para)


## Chamado por quem faz a matéria (Elenco, BichoVivo).
static func junta(m: ShaderMaterial, bicho := false) -> void:
	(_bichos if bicho else _gente).append(m)
	m.set_shader_parameter("noise_texture", RUIDO)
	m.set_shader_parameter("hatch_strength", _hachura)
	m.set_shader_parameter("hatch_light", _astro)
	m.next_pass = _contorno(bicho) if _largo > 0.0 else null


## Espessura em milésimos da altura da tela (0 tira o contorno e o seu custo) e força da hachura.
static func ajusta(largo: float, hachura: float) -> void:
	_largo = largo
	_hachura = hachura
	for b: bool in [false, true]:
		_contorno(b).set_shader_parameter("outline_width", largo)
		for m in _bichos if b else _gente:
			m.set_shader_parameter("hatch_strength", hachura)
			m.next_pass = _contorno(b) if largo > 0.0 else null


## Põe o mesmo valor em todas as figuras: shadow_color, rim_color, bands…
static func todos(nome: StringName, valor: Variant) -> void:
	for m in _gente + _bichos:
		m.set_shader_parameter(nome, valor)


static func _contorno(bicho: bool) -> ShaderMaterial:
	if _traco.is_empty():
		for i in 2:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/outline.gdshader")
			m.set_shader_parameter("outline_width", _largo)
			m.set_shader_parameter("noise_texture", RUIDO)
			m.set_shader_parameter("lp_no_ruido", i == 1)
			m.set_shader_parameter("depth_push", 0.05 if i == 1 else 0.012)
			_traco.append(m)
	return _traco[1 if bicho else 0]

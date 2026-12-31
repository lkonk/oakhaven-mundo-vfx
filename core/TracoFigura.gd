class_name TracoFigura
extends RefCounted
## Dá contorno, hachura e ruído de dissolução a todas as matérias de figuras, e liga ou desliga conforme o perfil.
## Um só material de contorno para toda a gente (e outro para os bichos, que não têm UV de ruído).

const LONGE := 40.0 # metros: daqui para lá não há contorno
const RUIDO := preload("res://data/ruido_dissolve.tres")

static var _gente: Array[ShaderMaterial] = []
static var _bichos: Array[ShaderMaterial] = []
static var _traco: Array[ShaderMaterial] = []
static var _figuras: Array[Node] = []
static var _vez := 0
static var _nus := {}
static var _vestidos := {}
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
	m.set_meta(&"traco", true)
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
			if _nus.has(m):
				_nus[m].set_shader_parameter("hatch_strength", hachura)
			m.next_pass = _contorno(b) if largo > 0.0 else null


## Põe o mesmo valor em todas as figuras: shadow_color, rim_color, bands…
static func todos(nome: StringName, valor: Variant) -> void:
	for m in _gente + _bichos:
		m.set_shader_parameter(nome, valor)
		if _nus.has(m):
			_nus[m].set_shader_parameter(nome, valor)


## Uma vez por quadro: vê quatro figuras do grupo "traco" e tira ou põe o contorno conforme a distância.
static func vigia(arvore: SceneTree, olho: Vector3) -> void:
	if _largo <= 0.0:
		return
	for i in 4:
		if _vez >= _figuras.size():
			_figuras = arvore.get_nodes_in_group(&"traco")
			_vez = 0
			return
		var f: Variant = _figuras[_vez]
		_vez += 1
		if is_instance_valid(f) and (f as Node3D).is_inside_tree():
			var longe: bool = (f as Node3D).global_position.distance_squared_to(olho) > LONGE * LONGE
			if longe or f.get_meta(&"longe", false):
				f.set_meta(&"longe", longe)
				afasta(f.malhas_do_traco(), longe)


## A mesma matéria sem contorno, para quem está longe: a casca repete a malha inteira na imagem e na sombra.
static func despe(m: Material, longe: bool) -> Material:
	if longe:
		if m is ShaderMaterial and (m as ShaderMaterial).next_pass and m.get_meta(&"traco", false):
			if not _nus.has(m):
				var n := m.duplicate() as ShaderMaterial
				n.next_pass = null
				_nus[m] = n
				_vestidos[n] = m
			return _nus[m]
		return m
	return _vestidos.get(m, m)


## Troca a matéria de todas as malhas de uma figura.
static func afasta(malhas: Array[MeshInstance3D], longe: bool) -> void:
	for mi in malhas:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		if mi.material_override:
			mi.material_override = despe(mi.material_override, longe)
		for s in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(s)
			if m:
				var n := despe(m, longe)
				if n != m:
					mi.set_surface_override_material(s, n)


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

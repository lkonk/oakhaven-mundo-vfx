class_name ProjetilCalcada
extends Node3D
## Chama, andorinha ou lança (herói), virote (balista) ou alma (inimigos). Curva para o alvo.

var jogo: JogoCalcada
var ativo := false
var _amigo := true
var _tipo := "chama"
var _haste: MeshInstance3D
var _alvo: Node3D
var _v := Vector3.ZERO
var _t := 0.0
var _dano := 0.0
var _efeito: Array = []
var _bola: MeshInstance3D
var _ave: MeshInstance3D # o corpo dos tiros de magia
var _cauda: GPUParticles3D
var _luz: OmniLight3D
var _feridos: Array[InimigoCalcada] = [] # quem já levou deste tiro, se atravessa
var _volta := false


func prepara(j: JogoCalcada) -> void:
	jogo = j
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	_bola = VfxForja.peca(self, s, VfxForja.energia(Color(0.5, 0.05, 0.0), Color(1.0, 0.35, 0.06), Color(1.0, 0.85, 0.5), {"base_dura": 0.0, "ponta_mole": 0.0, "corte": 0.05, "forca": 0.8}))
	_cauda = VfxForja.faiscas(self, 40, 0.45, Color(1.0, 0.4, 0.1), Vector2(0.2, 1.2), {"raio": 0.08, "espalha": 180.0, "gravidade": 0.6, "explosao": 0.0, "sempre": true, "largo": 0.05, "longo": 0.16})
	_cauda.local_coords = false
	_luz = VfxForja.luz(self, Color(1.0, 0.45, 0.15), 6.0, 0.0)
	_ave = MeshInstance3D.new()
	_ave.mesh = FormasPoder.da("andorinha")
	_ave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pena := ShaderMaterial.new()
	pena.shader = preload("res://shaders/poder_corpo.gdshader")
	var como := {"ruido": VfxForja.RUIDO, "t": 5.0, "tinta": 1.0, "miolo": 0.9, "silhueta": 1.2}
	for k: String in como:
		pena.set_shader_parameter(k, como[k])
	_ave.material_override = pena
	add_child(_ave)
	_haste = MeshInstance3D.new()
	_haste.mesh = PecasCalcada.da("virote")
	add_child(_haste)
	visible = false
	set_physics_process(false)


## tipo: "chama", "lanca", "virote", "seta", "setaforte", "machado", "luz", "magia", "lume", "lume_fim" (do nosso lado) ou "alma" (contra o herói).
## tinta: as três cores do lume, se não forem as do tipo.
## efeito: [nome, segundos, força] que deixa em quem acerta.
func voa(de: Vector3, alvo: Node3D, dano: float, tipo: String, dir: Vector3, efeito: Array = [], tinta: Array = []) -> void:
	_tipo = tipo
	_efeito = efeito
	var amigo := tipo != "alma"
	var haste := tipo in ["lanca", "virote", "seta", "setaforte", "machado"]
	_feridos.clear()
	_volta = false
	if haste:
		_haste.mesh = PecasCalcada.da("machado" if tipo == "machado" else "seta" if tipo.begins_with("seta") else "virote")
		_haste.rotation = Vector3.ZERO
	_haste.visible = haste
	_ave.visible = tipo == "magia"
	_bola.visible = not haste and not _ave.visible
	_luz.visible = not haste
	global_position = de
	_alvo = alvo
	_dano = dano
	_amigo = amigo
	_t = 0.0
	ativo = true
	visible = true
	set_physics_process(true)
	var claro := tipo == "luz"
	var lume := tipo.begins_with("lume") # ataque mágico básico
	var cores: Array = [Color(0.08, 0.2, 0.55), Color(0.45, 0.75, 1.0), Color(0.92, 0.98, 1.0)] if claro else [Color(0.5, 0.05, 0.0), Color(1.0, 0.35, 0.06), Color(1.0, 0.85, 0.5)] if amigo else [Color(0.0, 0.25, 0.25), Color(0.15, 0.85, 0.7), Color(0.8, 1.0, 0.95)]
	if not tinta.is_empty():
		cores = tinta
	_bola.scale = Vector3.ONE * (1.7 if tipo == "lume_fim" else 0.9 if lume else 1.0)
	var m: ShaderMaterial = _bola.material_override
	m.set_shader_parameter("cor_borda", cores[0])
	m.set_shader_parameter("cor_meio", cores[1])
	m.set_shader_parameter("cor_centro", cores[2])
	var pena: ShaderMaterial = _ave.material_override
	pena.set_shader_parameter("cor_funda", cores[0])
	pena.set_shader_parameter("cor_meia", cores[1])
	pena.set_shader_parameter("cor_clara", cores[2])
	(_cauda.process_material as ParticleProcessMaterial).color_ramp = VfxForja.rampa([Color.WHITE, cores[1], cores[1].lerp(cores[0], 0.5), Color(cores[0], 0.0)], [0.0, 0.2, 0.7, 1.0])
	_luz.light_color = cores[1]
	_luz.light_energy = 0.8
	_cauda.restart()
	var d := (_mira() - de).normalized() if alvo and tipo not in ["magia", "machado"] else dir # a magia sai aberta e curva depois
	_v = d * (20.0 if tipo == "machado" else 46.0 if tipo.begins_with("seta") else 34.0 if haste else 30.0 if lume else 24.0 if claro else 17.0 if amigo else 9.5)
	if haste:
		look_at(global_position + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)


func _mira() -> Vector3:
	return _alvo.global_position + Vector3(0, (_alvo as InimigoCalcada).ficha.altura * 0.6 if _alvo is InimigoCalcada else 1.1, 0)


func _physics_process(delta: float) -> void:
	if not _amigo:
		delta *= jogo.mestre.tempo_em(global_position)
	_t += delta
	if _tipo == "machado":
		_haste.rotate_object_local(Vector3.BACK, -delta * 19.0)
		if _t > 0.5 and not _volta: # dá a volta: quem levou pode levar outra vez
			_volta = true
			_feridos.clear()
		if _volta:
			var casa := jogo.heroi.global_position + Vector3(0, 1.2, 0) - global_position
			_v = _v.lerp(casa.normalized() * 24.0, 1.0 - exp(-7.0 * delta))
			if casa.length() < 1.3 or _t > 2.6:
				jogo.heroi.apanha_arma()
				_acaba()
				return
	elif _alvo and is_instance_valid(_alvo) and _t < 1.3:
		var quer := (_mira() - global_position).normalized() * _v.length()
		_v = _v.lerp(quer, 1.0 - exp(-(6.0 if _amigo else 2.0) * delta)).normalized() * _v.length()
	if _ave.visible: # vira-se para onde vai e bate as asas
		_ave.global_basis = Coreografias.rumo(_v) * Basis(Vector3.BACK, 0.35 * sin(_t * 9.0)) * Basis.from_scale(Vector3(1.0, 1.0 + 1.6 * sin(_t * 34.0), 1.0) * 2.1)
	var antes := global_position
	global_position += _v * delta
	var bateu := global_position.y < maxf(jogo.mundo.altura(global_position.x, global_position.z), MapaMundo.MAR) or _t > 3.0
	if _tipo == "machado":
		bateu = false
	var q := PhysicsRayQueryParameters3D.create(antes, global_position, 1)
	var fura := _tipo in ["setaforte", "machado"]
	if _tipo != "machado" and not bateu and get_world_3d().direct_space_state.intersect_ray(q):
		bateu = true
	if _amigo and _tipo != "machado" and not bateu and jogo.objetos.tiro(global_position, _tipo in ["chama", "magia"]):
		bateu = true
	if _amigo:
		for i in jogo.mestre.vivos():
			if i in _feridos:
				continue
			if ((i.global_position + Vector3(0, i.ficha.altura * 0.5, 0) - global_position) * Vector3(1, 0.5, 1)).length() < i.ficha.raio + 0.4:
				if _tipo in ["magia", "virote", "lume", "lume_fim"]:
					i.leva(_dano, antes - _v, 1.0 if _tipo == "lume" else 2.5, "arma" if _tipo == "virote" else "feitico" if _tipo == "magia" else "lume", "dano" if _tipo == "magia" else "")
					if _tipo == "magia":
						jogo.heroi.traco.feitico_acertou()
				else:
					jogo.heroi.oficio.acerta(i, _dano, antes - _v, 2.5, fura, fura)
				if not _efeito.is_empty():
					i.sofre(_efeito[0], _efeito[1], _efeito[2], antes)
				if _tipo != "virote":
					jogo.heroi.fsm.elo("feitico" if _tipo in ["magia", "lume", "lume_fim"] else "arma")
				if _tipo not in ["magia", "virote"]:
					jogo.heroi.acende_fulgor(0.09 if not _tipo.begins_with("lume") else 0.04)
				if fura:
					_feridos.append(i)
					continue
				bateu = true
				break
	elif _aparado():
		pass
	elif global_position.distance_to(jogo.heroi.global_position + Vector3(0, 1.0, 0)) < 0.75:
		jogo.heroi.leva(_dano, global_position - _v, false)
		bateu = true
	if bateu and ativo:
		_acaba()


## Uma guarda de magia engole o tiro ou manda-o de volta a quem estiver mais perto dele.
func _aparado() -> bool:
	match jogo.magia.apara_tiro(global_position):
		"engole":
			_acaba()
			return true
		"devolve":
			var a := jogo.mestre.mais_perto(global_position, -_v.normalized(), 26.0)
			AudioBusManager.toca("aparo", global_position)
			voa(global_position, a, _dano * 2.2, "magia", -_v.normalized())
			return true
	return false


func _acaba() -> void:
	ativo = false
	jogo.efeitos.brilho(global_position, 1.3, _luz.light_color)
	jogo.efeitos._solta("aco" if _amigo else "alma", global_position)
	AudioBusManager.toca("estoura", global_position, -4.0)
	visible = false
	set_physics_process(false)

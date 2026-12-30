class_name ProjetilCalcada
extends Node3D
## Chama ou lança (herói), virote (balista) ou alma (inimigos). Curva para o alvo.

var jogo: JogoCalcada
var ativo := false
var _amigo := true
var _tipo := "chama"
var _haste: MeshInstance3D
var _alvo: Node3D
var _v := Vector3.ZERO
var _t := 0.0
var _dano := 0.0
var _bola: MeshInstance3D
var _cauda: GPUParticles3D
var _luz: OmniLight3D


func prepara(j: JogoCalcada) -> void:
	jogo = j
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	_bola = VfxForja.peca(self, s, VfxForja.energia(Color(0.5, 0.05, 0.0), Color(1.0, 0.35, 0.06), Color(1.0, 0.85, 0.5), {"base_dura": 0.0, "ponta_mole": 0.0, "corte": 0.05, "forca": 0.8}))
	_cauda = VfxForja.faiscas(self, 40, 0.45, Color(1.0, 0.4, 0.1), Vector2(0.2, 1.2), {"raio": 0.08, "espalha": 180.0, "gravidade": 0.6, "explosao": 0.0, "sempre": true, "largo": 0.05, "longo": 0.16})
	_cauda.local_coords = false
	_luz = VfxForja.luz(self, Color(1.0, 0.45, 0.15), 6.0, 0.0)
	_haste = MeshInstance3D.new()
	_haste.mesh = PecasCalcada.da("virote")
	add_child(_haste)
	visible = false
	set_physics_process(false)


## tipo: "chama", "lanca", "virote" (do nosso lado) ou "alma" (contra o herói).
func voa(de: Vector3, alvo: Node3D, dano: float, tipo: String, dir: Vector3) -> void:
	_tipo = tipo
	var amigo := tipo != "alma"
	var haste := tipo in ["lanca", "virote"]
	_haste.visible = haste
	_bola.visible = not haste
	_luz.visible = not haste
	global_position = de
	_alvo = alvo
	_dano = dano
	_amigo = amigo
	_t = 0.0
	ativo = true
	visible = true
	set_physics_process(true)
	var cores := [Color(0.5, 0.05, 0.0), Color(1.0, 0.35, 0.06), Color(1.0, 0.85, 0.5)] if amigo else [Color(0.0, 0.25, 0.25), Color(0.15, 0.85, 0.7), Color(0.8, 1.0, 0.95)]
	var m: ShaderMaterial = _bola.material_override
	m.set_shader_parameter("cor_borda", cores[0])
	m.set_shader_parameter("cor_meio", cores[1])
	m.set_shader_parameter("cor_centro", cores[2])
	(_cauda.process_material as ParticleProcessMaterial).color_ramp = VfxForja.rampa([Color.WHITE, cores[1], cores[0], Color.BLACK], [0.0, 0.2, 0.6, 1.0])
	_luz.light_color = cores[1]
	_luz.light_energy = 0.8
	_cauda.restart()
	var d := (_mira() - de).normalized() if alvo else dir
	_v = d * (34.0 if haste else 17.0 if amigo else 9.5)
	if haste:
		look_at(global_position + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)


func _mira() -> Vector3:
	return _alvo.global_position + Vector3(0, (_alvo as InimigoCalcada).ficha.altura * 0.6 if _alvo is InimigoCalcada else 1.1, 0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _alvo and is_instance_valid(_alvo) and _t < 1.3:
		var quer := (_mira() - global_position).normalized() * _v.length()
		_v = _v.lerp(quer, 1.0 - exp(-(6.0 if _amigo else 2.0) * delta)).normalized() * _v.length()
	var antes := global_position
	global_position += _v * delta
	var bateu := global_position.y < maxf(jogo.mundo.altura(global_position.x, global_position.z), MapaRelevo.NIVEL_AGUA) or _t > 3.0
	var q := PhysicsRayQueryParameters3D.create(antes, global_position, 1)
	if not bateu and get_world_3d().direct_space_state.intersect_ray(q):
		bateu = true
	if _amigo:
		for i in jogo.mestre.vivos():
			if ((i.global_position + Vector3(0, i.ficha.altura * 0.5, 0) - global_position) * Vector3(1, 0.5, 1)).length() < i.ficha.raio + 0.4:
				i.leva(_dano, antes - _v, 2.5)
				if _tipo in ["chama", "lanca"]:
					jogo.heroi.acende_fulgor(0.09)
				bateu = true
				break
	elif global_position.distance_to(jogo.heroi.global_position + Vector3(0, 1.0, 0)) < 0.75:
		jogo.heroi.leva(_dano, global_position - _v, false)
		bateu = true
	if bateu:
		_acaba()


func _acaba() -> void:
	ativo = false
	jogo.efeitos.brilho(global_position, 1.3, _luz.light_color)
	jogo.efeitos._solta("aco" if _amigo else "alma", global_position)
	AudioBusManager.toca("estoura", global_position, -4.0)
	visible = false
	set_physics_process(false)

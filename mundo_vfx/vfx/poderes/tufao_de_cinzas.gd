class_name VfxTufaoDeCinzas
extends VfxPoder
## Um funil de cinza e brasa que desce, anda em volta do alvo e leva tudo o que apanha.

@export var cor_brasa := Color(1.0, 0.33, 0.07)
@export var altura := 9.5

const DESCE := 0.8
const ACABA := 4.4
var _funil: Array[MeshInstance3D] = []
var _corpo: Node3D
var _saia: GPUParticles3D
var _fumo: GPUParticles3D
var _brasas: GPUParticles3D
var _entulho: MultiMeshInstance3D
var _fitas: Array[MeshInstance3D] = []
var _marca: MeshInstance3D
var _luz: OmniLight3D


func _monta() -> void:
	_marca = VfxForja.peca(self, null, VfxForja.mat("vfx_marca"))
	_corpo = Node3D.new()
	add_child(_corpo)
	for i in 3:
		var g: float = [1.0, 0.72, 0.46][i]
		var m := VfxForja.tubo(func(v: float) -> float: return g * (0.55 + 0.35 * exp(-v * 16.0) + raio * 0.72 * pow(v, 1.7)), altura * (1.0 - 0.08 * i), 34, 22)
		_funil.append(VfxForja.peca(_corpo, m, VfxForja.mat("vfx_tufao", {"cor_brasa": cor_brasa, "volta": 1.0 + 0.45 * i, "semente": i * 0.41})))
	for i in 3: # fitas de lume que sobem a rodar
		var f := VfxForja.superficie(2, 46, func(u: float, v: float) -> Vector3:
			var r := 0.75 + raio * 0.66 * pow(v, 1.6)
			var a := v * 9.0 + i * TAU / 3.0
			return Vector3(cos(a) * r, v * altura * 0.86 + (u - 0.5) * 0.5 * sin(v * PI), sin(a) * r))
		_fitas.append(VfxForja.peca(_corpo, f, VfxForja.energia(cor_brasa * 0.45, cor_brasa, Color(1.0, 0.82, 0.5), {"escala": Vector2(0.4, 2.2), "corre": Vector2(0.0, -1.9), "afina_x": true, "fios": 0.7, "corte": 0.35, "ponta_mole": 0.6, "forca": 0.75, "semente": i * 0.3})))
	_saia = VfxForja.fumo(_corpo, 34, 1.5, Color(0.12, 0.10, 0.09), Vector2(1.3, 2.8), {"raio": 1.3, "anel": true, "vel": Vector2(1.5, 3.2), "orbita": 9.0, "gravidade": 0.6, "trava": 0.6, "espalha": 85.0, "explosao": 0.0, "sempre": true, "densidade": 0.55})
	_saia.local_coords = false
	_brasas = VfxForja.faiscas(_corpo, 110, 1.6, cor_brasa, Vector2(2, 6), {"raio": 1.2, "anel": true, "orbita": 14.0, "radial": -3.0, "gravidade": 5.0, "espalha": 40.0, "explosao": 0.0, "sempre": true})
	_fumo = VfxForja.fumo(self, 20, 2.6, Color(0.10, 0.085, 0.08), Vector2(2.0, 4.0), {"raio": raio * 0.6, "vel": Vector2(1.0, 3.5), "gravidade": 0.6, "trava": 1.4, "espalha": 85.0})
	var r := FormasMundo.rocha(5)
	r.surface_set_material(0, VfxForja.mat("rocha", {"cor_clara": Color(0.17, 0.165, 0.17), "cor_escura": Color(0.06, 0.06, 0.07), "musgo": 0.0}))
	_entulho = MultiMeshInstance3D.new()
	_entulho.multimesh = MultiMesh.new()
	_entulho.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_entulho.multimesh.mesh = r
	_entulho.multimesh.instance_count = 26
	_entulho.custom_aabb = AABB(Vector3(-7, -1, -7), Vector3(14, 12, 14))
	_corpo.add_child(_entulho)
	_luz = VfxForja.luz(_corpo, Color(1.0, 0.45, 0.18), raio * 3.2, 1.6)


func _comeca() -> void:
	_marca.mesh = VfxForja.disco(raio * 1.2, chao, alvo, 0.05)
	_saia.emitting = false
	_brasas.emitting = false


func _quadro(_d: float) -> void:
	var vive := suave(0.15, DESCE)
	var morre := suave(ACABA, duracao)
	# passeio pequeno à volta do alvo, com os pés no chão
	var a := t * 1.5
	var p := Vector3(cos(a), 0, sin(a * 1.3)) * raio * 0.34 * suave(DESCE, 1.6)
	p.y = float(chao.call(alvo.x + p.x, alvo.z + p.z)) - alvo.y
	_corpo.position = p
	for i in 3:
		var f := _funil[i]
		f.scale = Vector3(lerpf(0.25, 1.0, vive) * (1.0 + 0.7 * morre), 1.0, lerpf(0.25, 1.0, vive) * (1.0 + 0.7 * morre))
		f.position.y = altura * 0.55 * (1.0 - vive)
		(f.material_override as ShaderMaterial).set_shader_parameter("quanto", vive * (1.0 - morre))
	for i in 3:
		_fitas[i].rotation.y = -t * (3.4 + i * 0.5)
		(_fitas[i].material_override as ShaderMaterial).set_shader_parameter("corte", lerpf(0.95, 0.32, vive * (1.0 - morre)))
	for i in _entulho.multimesh.instance_count:
		var s := fmod(i * 0.618034, 1.0)
		var h := fmod(s + t * (0.16 + 0.1 * s), 1.0)
		var r := 1.0 + raio * 0.72 * pow(h, 1.5)
		var g := i * 2.4 - t * (5.5 - 2.6 * h)
		var tam := (0.06 + 0.13 * fmod(i * 0.377, 1.0)) * sin(h * PI) * vive * (1.0 - morre) + 0.0005
		_entulho.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(t * 4.0 + i, t * 3.0, i)).scaled(Vector3.ONE * tam), Vector3(cos(g) * r, 0.2 + h * altura * 0.8, sin(g) * r)))
	_saia.emitting = vive > 0.6 and morre < 0.2
	_brasas.emitting = _saia.emitting
	_marca.visible = t > DESCE
	(_marca.material_override as ShaderMaterial).set_shader_parameter("quanto", 0.8 * suave(DESCE, 2.0) * (1.0 - suave(ACABA, duracao)))
	_luz.light_energy = 2.0 * vive * (1.0 - morre) * (0.8 + 0.2 * sin(t * 19.0))
	if uma_vez("chega", DESCE):
		_fumo.restart()
		abalo.emit(0.6)
	for i in 8:
		if uma_vez(i, DESCE + i * 0.44):
			impacto.emit(alvo + p, raio)
			abalo.emit(0.22)
	if uma_vez("larga", ACABA):
		_fumo.restart()

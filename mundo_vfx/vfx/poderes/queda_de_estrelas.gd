class_name VfxQuedaDeEstrelas
extends VfxPoder
## O céu larga sete pedras a arder; a última, maior, abre uma cratera.

@export var cor_borda := Color(0.55, 0.06, 0.01)
@export var cor_meio := Color(1.0, 0.36, 0.07)
@export var cor_centro := Color(1.0, 0.88, 0.6)
@export var pedras := 7

const VOA := 0.62
var _corpos: Array[Node3D] = []
var _rochas: Array[MeshInstance3D] = []
var _onde: Array[Vector3] = []
var _marcas: Array[MeshInstance3D] = []
var _avisos: Array[MeshInstance3D] = []
var _estala: Array[GPUParticles3D] = []
var _poeira: Array[GPUParticles3D] = []
var _cacos: GPUParticles3D
var _fumo: GPUParticles3D
var _brasas: GPUParticles3D
var _domo: MeshInstance3D
var _onda: MeshInstance3D
var _luz: OmniLight3D
const VEM := Vector3(-9.0, 21.0, 7.0)


func _monta() -> void:
	var fogo := VfxForja.tubo(func(v: float) -> float: return 0.95 * (0.5 + 0.8 * sin(minf(v * 5.0, PI * 0.5))) * (1.0 - v) + 0.02, 7.5, 16, 14)
	for i in pedras:
		var grande := i == pedras - 1
		var c := Node3D.new()
		add_child(c)
		c.basis = VfxLancaSolar._para(VEM.normalized())
		c.scale = Vector3.ONE * (1.7 if grande else 0.62)
		_corpos.append(c)
		var r := FormasMundo.rocha(31 + i)
		var p := VfxForja.peca(c, r, VfxForja.mat("vfx_meteoro", {"cor": cor_meio}))
		p.scale = Vector3.ONE * 0.8
		_rochas.append(p)
		for k in 2:
			VfxForja.peca(c, fogo, VfxForja.energia(cor_borda, cor_meio, cor_centro, {"escala": Vector2(2.0 - k * 0.8, 0.55), "corre": Vector2(0.1, -2.6 - k), "ponta_mole": 0.9, "base_dura": 0.04, "corte": 0.22 - k * 0.1, "forca": 0.30, "fios": 0.2 + 0.5 * k, "torce": 0.7, "semente": i * 0.31}), Vector3(0, -0.8, 0)).scale = Vector3(1.0 - 0.45 * k, 1.0 - 0.3 * k, 1.0 - 0.45 * k)
		_marcas.append(VfxForja.peca(self, null, VfxForja.mat("vfx_marca")))
		_avisos.append(VfxForja.peca(self, null, VfxForja.mat("vfx_selo", {"cor": cor_meio * 0.8, "cor_quente": cor_centro, "pontas": 4, "runas": 8, "forca": 0.6})))
		_estala.append(VfxForja.faiscas(self, 130 if grande else 34, 1.2 if grande else 0.8, cor_meio, Vector2(6, 16) if grande else Vector2(3, 9), {"raio": 0.5, "espalha": 58.0, "gravidade": -13.0, "trava": 1.0}))
		_poeira.append(VfxForja.fumo(self, 22 if grande else 7, 2.8 if grande else 1.6, Color(0.10, 0.075, 0.06), Vector2(2.2, 4.6) if grande else Vector2(1.1, 2.2), {"raio": 1.2 if grande else 0.4, "vel": Vector2(1.5, 4.5), "gravidade": 0.7, "trava": 1.8, "espalha": 75.0}))
	_cacos = VfxForja.destrocos(self, 46, 1.9, {"raio": 1.2, "espalha": 52.0, "gravidade": -15.0})
	_brasas = VfxForja.faiscas(self, 80, 2.6, cor_meio, Vector2(0.6, 2.6), {"raio": raio * 0.6, "gravidade": 0.9, "espalha": 40.0, "explosao": 0.2, "largo": 0.05, "longo": 0.1})
	_domo = VfxForja.peca(self, VfxForja.superficie(30, 12, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU) * cos(v * 1.5), sin(v * 1.5), sin(u * TAU) * cos(v * 1.5))), VfxForja.energia(cor_borda, cor_meio, cor_centro, {"escala": Vector2(4.0, 1.4), "corre": Vector2(0.05, 0.9), "fresnel": 0.55, "ponta_mole": 0.1, "torce": 0.5, "corte": 0.1, "forca": 0.8}))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio * 4.4
	_onda = VfxForja.peca(self, q, VfxForja.mat("vfx_onda", {"cor": cor_meio}), Vector3(0, 0.5, 0))
	_luz = VfxForja.luz(self, Color(1.0, 0.52, 0.22), raio * 4.5, 2.5)


func _bate(i: int) -> float:
	return 0.95 + 0.21 * i + (0.45 if i == pedras - 1 else 0.0)


func _comeca() -> void:
	_onde.clear()
	for i in pedras:
		var a := i * 2.4
		var r := raio * (0.95 - 0.09 * i) if i < pedras - 1 else 0.0
		var p := pos_chao(alvo.x + cos(a) * r, alvo.z + sin(a) * r)
		_onde.append(p)
		var g := raio * 0.95 if i == pedras - 1 else 1.2
		_marcas[i].mesh = VfxForja.disco(g, chao, p, 0.05)
		_avisos[i].mesh = VfxForja.disco(g * 0.8, chao, p, 0.07)
		for n: Node3D in [_marcas[i], _avisos[i], _estala[i], _poeira[i]]:
			n.position = p - alvo


func _quadro(_d: float) -> void:
	for i in pedras:
		var b := _bate(i)
		var k := entre(b - VOA, b)
		var enterra := suave(b, b + 0.12)
		_corpos[i].visible = k > 0.0
		_corpos[i].position = _onde[i] - alvo + VEM * (1.0 - k) + Vector3(0, 0.1 - 0.35 * enterra, 0)
		_rochas[i].rotation = Vector3(t * 5.0, t * 3.0, 0) if k < 1.0 else _rochas[i].rotation
		for f in _corpos[i].get_child_count() - 1:
			(_corpos[i].get_child(f + 1) as Node3D).visible = k < 1.0
		(_rochas[i].material_override as ShaderMaterial).set_shader_parameter("calor", 1.0 - suave(b + 0.4, b + 2.2))
		_corpos[i].scale = Vector3.ONE * (1.7 if i == pedras - 1 else 0.62) * (1.0 - suave(duracao - 0.7, duracao))
		_avisos[i].visible = k < 1.0 and t > b - 0.9
		(_avisos[i].material_override as ShaderMaterial).set_shader_parameter("desenha", entre(b - 0.9, b - 0.3))
		_marcas[i].visible = t > b
		(_marcas[i].material_override as ShaderMaterial).set_shader_parameter("quanto", 1.0 - suave(duracao - 1.2, duracao))
		if uma_vez(i, b):
			var grande := i == pedras - 1
			_estala[i].restart()
			_poeira[i].restart()
			impacto.emit(_onde[i], raio * 1.1 if grande else 2.1)
			abalo.emit(1.0 if grande else 0.3)
			if grande:
				_cacos.restart()
				_brasas.restart()
	var g := _bate(pedras - 1)
	var c := entre(g, g + 0.55)
	_domo.visible = c > 0.0 and c < 1.0
	_domo.scale = Vector3.ONE * raio * lerpf(0.3, 1.05, 1.0 - pow(1.0 - c, 3.0))
	(_domo.material_override as ShaderMaterial).set_shader_parameter("corte", lerpf(0.0, 0.98, c))
	var o := entre(g, g + 0.8)
	_onda.visible = o > 0.0 and o < 1.0
	(_onda.material_override as ShaderMaterial).set_shader_parameter("k", o)
	var pisca := 0.0
	for i in pedras - 1:
		pisca += exp(-maxf(t - _bate(i), 0.0) * 9.0) * entre(_bate(i), _bate(i) + 0.02)
	_luz.light_energy = 0.8 * suave(0.2, 0.8) * (1.0 - suave(3.8, duracao)) + 2.0 * pisca + 7.0 * exp(-maxf(t - g, 0.0) * 2.4) * entre(g, g + 0.03)

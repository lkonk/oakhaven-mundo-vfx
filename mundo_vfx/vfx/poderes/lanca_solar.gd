class_name VfxLancaSolar
extends VfxPoder
## Cinco lanças de luz abrem-se em leque atrás do herói e cravam-se uma a uma. A do meio cai do céu.

@export var cor_borda := Color(0.55, 0.22, 0.02)
@export var cor_meio := Color(1.0, 0.66, 0.18)
@export var cor_centro := Color(1.0, 0.95, 0.78)

const N := 5
const PARTE := 0.85
const PASSO := 0.17
const VOA := 0.2
const FIM := 2.95
var _lancas: Array[Node3D] = []
var _de: Array[Transform3D] = []
var _ate: Array[Transform3D] = []
var _marcas: Array[MeshInstance3D] = []
var _coluna: MeshInstance3D
var _raios: Node3D
var _onda: MeshInstance3D
var _choque: Array[GPUParticles3D] = []
var _po: GPUParticles3D
var _fim: GPUParticles3D
var _luz: OmniLight3D


func _monta() -> void:
	# haste fina e ponta larga, em estrela de quatro lâminas
	var perfil := func(v: float) -> float:
		return 0.045 + 0.16 * exp(-pow((v - 0.80) / 0.09, 2.0)) + 0.07 * exp(-pow((v - 0.62) / 0.02, 2.0)) if v < 0.80 else 0.205 * (1.0 - v) / 0.2
	var folha := VfxForja.superficie(1, 30, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.0 * float(perfil.call(v)), v * 4.2 - 2.1, 0))
	var halo := VfxForja.superficie(2, 20, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 2.0 * (float(perfil.call(v)) * 1.5 + 0.05), v * 4.8 - 2.4, 0))
	var cheio := StandardMaterial3D.new()
	cheio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cheio.albedo_color = Color(0.95, 0.66, 0.26)
	cheio.cull_mode = BaseMaterial3D.CULL_DISABLED
	cheio.disable_fog = true
	var mh := VfxForja.energia(cor_borda, cor_meio, cor_centro, {"escala": Vector2(0.6, 0.8), "corre": Vector2(0.0, -1.6), "afina_x": true, "ponta_mole": 0.2, "base_dura": 0.2, "corte": 0.2, "forca": 0.26, "fios": 0.6})
	for i in N:
		var l := Node3D.new()
		add_child(l)
		for k in 2:
			VfxForja.peca(l, folha, cheio).rotation.y = k * PI * 0.5
		for k in 3:
			VfxForja.peca(l, halo, mh).rotation.y = k * PI / 3.0
		_lancas.append(l)
		_marcas.append(VfxForja.peca(self, null, VfxForja.mat("vfx_marca")))
		_choque.append(VfxForja.faiscas(self, 46, 0.8, cor_meio, Vector2(4, 11), {"raio": 0.25, "espalha": 62.0, "gravidade": -13.0, "trava": 1.0}))
	_coluna = VfxForja.peca(self, VfxForja.tubo(func(v: float) -> float: return 0.85 * (1.0 + 0.6 * v), 16.0, 28, 8), VfxForja.energia(cor_borda, cor_meio, cor_centro, {"escala": Vector2(3.0, 0.25), "corre": Vector2(0.05, -1.7), "fios": 0.8, "ponta_mole": 0.8, "corte": 0.3, "forca": 0.8}))
	_raios = Node3D.new() # estilhaços de luz deitados
	add_child(_raios)
	var lam := VfxForja.superficie(2, 12, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.85 * sin(PI * pow(v, 0.6)), 0.10 + v * 0.55, 0.4 + v * raio * 1.05))
	var ml := VfxForja.energia(cor_borda, cor_meio, cor_centro, {"escala": Vector2(0.4, 0.5), "corre": Vector2(0.0, -1.2), "afina_x": true, "ponta_mole": 0.6, "corte": 0.05, "forca": 0.9})
	for i in 11:
		var p := VfxForja.peca(_raios, lam, ml)
		p.rotation.y = TAU * i / 11.0
		p.scale = Vector3.ONE * (0.75 + 0.35 * fmod(i * 0.618, 1.0))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio * 3.4
	_onda = VfxForja.peca(self, q, VfxForja.mat("vfx_onda", {"cor": cor_meio}), Vector3(0, 0.4, 0))
	_po = VfxForja.fumo(self, 18, 2.2, Color(0.16, 0.12, 0.08), Vector2(1.6, 3.4), {"raio": raio * 0.4, "vel": Vector2(1.5, 4.0), "gravidade": 0.5, "trava": 2.0, "espalha": 80.0})
	_fim = VfxForja.faiscas(self, 120, 2.0, cor_meio, Vector2(1, 5), {"raio": raio * 0.5, "espalha": 45.0, "gravidade": 0.6, "trava": 1.4, "largo": 0.04, "longo": 0.14})
	_luz = VfxForja.luz(self, Color(1.0, 0.76, 0.4), raio * 4.0, 2.4)


func _bate(i: int) -> float:
	return PARTE + i * PASSO + (VOA if i < N - 1 else 0.34)


func _comeca() -> void:
	var d := (alvo - origem) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	var lado := Vector3(-d.z, 0, d.x)
	_de.clear()
	_ate.clear()
	for i in N:
		var grande := i == N - 1
		var k: float = [-1.0, 1.0, -0.5, 0.5, 0.0][i]
		var sai := origem - alvo + Vector3.UP * (2.5 + 0.9 * (1.0 - absf(k))) + lado * k * 2.4 - d * 0.8
		var cai := pos_chao(alvo.x + lado.x * k * raio * 0.62 + d.x * absf(k) * 1.1, alvo.z + lado.z * k * raio * 0.62 + d.z * absf(k) * 1.1) - alvo
		if grande:
			sai = Vector3(0, 17.0, 0) - d * 4.0
			cai = Vector3.ZERO
		var rumo := (cai - sai).normalized()
		_de.append(Transform3D(_para(rumo).scaled(Vector3.ONE * (1.9 if grande else 1.0)), sai))
		_ate.append(Transform3D(_para(rumo).scaled(Vector3.ONE * (1.9 if grande else 1.0)), cai - rumo * (1.35 * (1.9 if grande else 1.0))))
		_marcas[i].mesh = VfxForja.disco(1.9 if grande else 0.9, chao, alvo + cai, 0.05)
		_marcas[i].position = cai
		_choque[i].position = cai


static func _para(rumo: Vector3) -> Basis:
	var x := rumo.cross(Vector3.FORWARD if absf(rumo.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, rumo, x.cross(rumo))


func _quadro(_d: float) -> void:
	for i in N:
		var b := _bate(i)
		var voo := entre(PARTE + i * PASSO, b)
		var nasce := suave(0.08 * i, 0.08 * i + 0.4) if i < N - 1 else entre(PARTE + i * PASSO - 0.05, PARTE + i * PASSO)
		var some := suave(FIM - 0.1, FIM + 0.12)
		_lancas[i].visible = nasce > 0.0 and some < 1.0
		var w := _de[i].interpolate_with(_ate[i], voo * voo)
		if voo <= 0.0:
			w.origin += Vector3.UP * 0.08 * sin(t * 5.0 + i) - _de[i].basis.y.normalized() * 0.5 * suave(PARTE + i * PASSO - 0.22, PARTE + i * PASSO)
			w.basis = w.basis * Basis(Vector3.UP, (1.0 - nasce) * 5.0)
		elif voo >= 1.0: # treme ao cravar
			w.origin += _ate[i].basis.x.normalized() * 0.05 * sin((t - b) * 70.0) * exp(-(t - b) * 9.0)
		w.basis = w.basis * Basis.from_scale(Vector3(nasce * (1.0 - some), lerpf(0.4, 1.0, nasce) * (1.0 + some), nasce * (1.0 - some)))
		_lancas[i].transform = w
		_marcas[i].visible = t > b
		(_marcas[i].material_override as ShaderMaterial).set_shader_parameter("quanto", 1.0 - suave(duracao - 1.0, duracao))
		if uma_vez(i, b):
			_choque[i].restart()
			impacto.emit(alvo + _choque[i].position, raio if i == N - 1 else 1.9)
			abalo.emit(0.9 if i == N - 1 else 0.28)
			if i == N - 1:
				_po.restart()
	var g := _bate(N - 1)
	var c := entre(g, g + 0.9)
	_coluna.visible = c > 0.0 and c < 1.0
	_coluna.scale = Vector3(1.0 - 0.7 * c, 1.0, 1.0 - 0.7 * c)
	(_coluna.material_override as ShaderMaterial).set_shader_parameter("corte", lerpf(0.18, 0.95, c))
	_raios.visible = c > 0.0 and c < 1.0
	_raios.scale = Vector3.ONE * lerpf(0.3, 1.2, 1.0 - pow(1.0 - c, 3.0))
	((_raios.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("corte", lerpf(0.0, 0.95, c))
	var o := entre(g, g + 0.7)
	_onda.visible = o > 0.0 and o < 1.0
	(_onda.material_override as ShaderMaterial).set_shader_parameter("k", o)
	if uma_vez("fim", FIM):
		_fim.restart()
	_luz.light_energy = 1.0 * suave(0.0, 0.6) * (1.0 - suave(FIM, duracao)) + 6.0 * exp(-maxf(t - g, 0.0) * 3.0) * entre(g, g + 0.03)

class_name VfxCorrentesDoPenitente
extends VfxPoder
## Seis correntes em brasa saltam do chão, prendem o alvo no ar e arrastam-no para baixo.

@export var cor := Color(1.0, 0.40, 0.10)
@export var correntes := 6
@export var elos := 26

const SAI := 0.5
const PRENDE := 0.95
const PUXA := 2.35
var _mm: MultiMeshInstance3D
var _ferro: StandardMaterial3D
var _pontos: Array[Vector3] = []
var _marcas: Array[MeshInstance3D] = []
var _terra: Array[GPUParticles3D] = []
var _argola: MeshInstance3D
var _estala: GPUParticles3D
var _pinga: GPUParticles3D
var _po: GPUParticles3D
var _pedras: GPUParticles3D
var _onda: MeshInstance3D
var _fenda: MeshInstance3D
var _luz: OmniLight3D


func _monta() -> void:
	_ferro = StandardMaterial3D.new()
	_ferro.albedo_color = Color(0.10, 0.09, 0.09)
	_ferro.metallic = 0.7
	_ferro.roughness = 0.45
	_ferro.emission_enabled = true
	_ferro.emission = cor
	_ferro.emission_energy_multiplier = 0.0
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = false
	m.mesh = _elo()
	m.instance_count = correntes * elos
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = m
	_mm.material_override = _ferro
	_mm.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 12, 18))
	add_child(_mm)
	for i in correntes:
		_marcas.append(VfxForja.peca(self, null, VfxForja.mat("vfx_selo", {"cor": cor, "cor_quente": Color(1.0, 0.85, 0.55), "pontas": 4, "runas": 7, "gira": 0.6 if i % 2 else -0.6, "forca": 0.9})))
		_terra.append(VfxForja.faiscas(self, 26, 0.8, cor, Vector2(3, 8), {"raio": 0.25, "espalha": 40.0, "gravidade": -12.0}))
	var t0 := TorusMesh.new()
	t0.inner_radius = 0.62
	t0.outer_radius = 0.80
	t0.rings = 28
	t0.ring_segments = 8
	_argola = VfxForja.peca(self, t0, _ferro)
	_estala = VfxForja.faiscas(self, 80, 0.7, cor, Vector2(3, 9), {"raio": 0.5, "espalha": 90.0, "gravidade": -9.0})
	_pinga = VfxForja.faiscas(self, 60, 0.9, cor, Vector2(0.2, 1.5), {"raio": 0.8, "espalha": 90.0, "gravidade": -10.0, "explosao": 0.0, "sempre": true, "largo": 0.035, "longo": 0.16})
	_po = VfxForja.fumo(self, 22, 2.2, Color(0.12, 0.09, 0.075), Vector2(1.8, 3.8), {"raio": 1.4, "vel": Vector2(2.0, 5.5), "gravidade": 0.4, "trava": 2.6, "espalha": 88.0})
	_pedras = VfxForja.destrocos(self, 36, 1.6, {"raio": 0.9, "espalha": 55.0, "gravidade": -15.0})
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio * 3.6
	_onda = VfxForja.peca(self, q, VfxForja.mat("vfx_onda", {"cor": cor}), Vector3(0, 0.5, 0))
	_fenda = VfxForja.peca(self, null, VfxForja.mat("vfx_selo", {"cor": cor, "cor_quente": Color(1.0, 0.85, 0.55), "pontas": 3, "runas": 1, "brasa": 1.0}))
	_luz = VfxForja.luz(self, cor, raio * 3.6, 2.2)


## Um elo oval, deitado ao comprido em Y.
func _elo() -> ArrayMesh:
	return VfxForja.superficie(14, 6, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var c := Vector3(cos(a) * 0.085, sin(a) * 0.10 + signf(sin(a)) * 0.055, 0)
		var fora := Vector3(cos(a), sin(a), 0)
		var b := v * TAU
		return c + (fora * cos(b) + Vector3.BACK * sin(b)) * 0.034)


func _comeca() -> void:
	_pontos.clear()
	for i in correntes:
		var a := TAU * (i + 0.25) / correntes
		var p := pos_chao(alvo.x + cos(a) * raio, alvo.z + sin(a) * raio)
		_pontos.append(p - alvo)
		_marcas[i].mesh = VfxForja.disco(0.75, chao, p, 0.07, 6)
		_marcas[i].position = p - alvo
		_terra[i].position = p - alvo
	_fenda.mesh = VfxForja.disco(raio * 0.95, chao, alvo, 0.06)
	_pinga.emitting = false


func _quadro(_d: float) -> void:
	var puxa := entre(PUXA, PUXA + 0.14)
	var some := suave(3.7, 4.6)
	var no := Vector3(0, lerpf(2.5, 0.35, puxa * puxa), 0)
	var treme := 0.05 * suave(PRENDE + 0.2, PUXA) * (1.0 - puxa)
	no += Vector3(sin(t * 47.0), sin(t * 39.0), cos(t * 53.0)) * treme
	var k := 0
	for i in correntes:
		var de := _pontos[i] + Vector3(0, -0.5, 0)
		var q := entre(SAI + 0.05 * i, PRENDE + 0.05 * i)
		var e := 1.0 - pow(1.0 - q, 2.5)
		var barriga := lerpf(2.6, 0.0, suave(PRENDE + 0.05, PRENDE + 0.35)) # primeiro em arco, depois esticada
		var cede := 0.5 * suave(PUXA + 0.1, PUXA + 0.8)
		var antes := de
		for j in elos:
			var v := float(j) / (elos - 1)
			var p := de.lerp(no, v * e) + Vector3(0, sin(v * PI) * barriga * e - sin(v * PI) * cede, 0)
			p += Vector3(sin(v * 9.0 - t * 22.0), 0, cos(v * 8.0 - t * 20.0)) * 0.10 * sin(v * PI) * (1.0 - suave(PRENDE, PRENDE + 0.5))
			var d := p - antes if j > 0 else (no - de).normalized() * 0.1
			antes = p
			var cai := some * (0.6 + v)
			var tam := 0.0001 if e <= 0.0 else 1.0 - suave(3.9 + 0.5 * v, 4.4 + 0.5 * v) * 0.999
			var y := d.normalized() if d.length() > 0.001 else Vector3.UP
			var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized().rotated(y, PI * 0.5 * (j % 2) + 0.4 * i)
			var estica := maxf(d.length() / 0.22, 0.4)
			_mm.multimesh.set_instance_transform(k, Transform3D(Basis(x, y * minf(estica, 1.35), x.cross(y)).scaled(Vector3.ONE * tam), p - Vector3(0, cai * 0.4, 0)))
			k += 1
		var s: ShaderMaterial = _marcas[i].material_override
		s.set_shader_parameter("desenha", suave(0.04 * i, 0.4 + 0.04 * i))
		s.set_shader_parameter("apaga", suave(3.4, 4.4))
		if uma_vez(i, SAI + 0.05 * i):
			_terra[i].restart()
			abalo.emit(0.12)
	var preso := suave(PRENDE, PRENDE + 0.2)
	_argola.visible = preso > 0.0 and some < 1.0
	_argola.position = no
	_argola.scale = Vector3.ONE * lerpf(2.6, 0.95, preso) * (1.0 - some)
	_argola.rotation = Vector3(0.25 * sin(t * 3.0), t * 2.0, 0.2)
	_ferro.emission_energy_multiplier = (0.10 + 0.5 * suave(PRENDE, PUXA) + 1.6 * puxa) * (1.0 - suave(PUXA + 0.3, 3.9))
	_pinga.position = no
	_estala.position = no
	_pinga.emitting = preso > 0.5 and puxa < 1.0
	var f: ShaderMaterial = _fenda.material_override
	_fenda.visible = puxa >= 1.0
	f.set_shader_parameter("apaga", suave(3.6, duracao))
	var o := entre(PUXA + 0.14, PUXA + 0.85)
	_onda.visible = o > 0.0 and o < 1.0
	(_onda.material_override as ShaderMaterial).set_shader_parameter("k", o)
	_luz.light_energy = 1.4 * suave(0.2, 0.9) * (1.0 - suave(3.0, 4.4)) + 5.5 * exp(-maxf(t - PUXA - 0.14, 0.0) * 3.0) * puxa
	if uma_vez("prende", PRENDE + 0.2):
		_estala.restart()
		impacto.emit(alvo, raio)
		abalo.emit(0.45)
	if uma_vez("puxa", PUXA + 0.14):
		_po.restart()
		_pedras.restart()
		_estala.restart()
		impacto.emit(alvo, raio * 1.15)
		abalo.emit(1.0)

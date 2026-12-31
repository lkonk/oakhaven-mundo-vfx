class_name BichoVivo
extends Node3D
## Põe um DadosBicho a mexer: escolhe o andamento pela velocidade, sem pés a escorregar, e mistura gestos por cima.
## Olha para -Z, como as pessoas. Quem o tem chama `anima()` uma vez por quadro.

## Um casco ou pata assentou: 0 e 1 à frente, 2 e 3 atrás.
signal pisou(pata: int)
signal acabou(nome: String)

const MARCHAS: Array[String] = ["passo", "trote", "canter", "galope"]
const MARCHAS_FERA: Array[String] = ["anda", "corre"]
## Em que ponto da passada pousa cada pata, por andamento (os do cavalo).
const BATIDAS: Array[Array] = [[0.25, 0.75, 0.0, 0.5], [0.5, 0.0, 0.0, 0.5], [0.3, 0.56, 0.0, 0.3], [0.43, 0.57, 0.0, 0.13]]
const SOBE: Array[float] = [2.55, 5.35, 9.05]
const DESCE: Array[float] = [1.95, 4.75, 8.45]

var dados: DadosBicho
var esqueleto: Skeleton3D
var malha: MeshInstance3D
var velocidade := 0.0
## Andamento atual: 0 passo, 1 trote, 2 cânter, 3 galope.
var marcha := 0
var gesto := ""
## Para onde vira a cabeça (rad), para o lado.
var olha := 0.0
## Quanto a garupa dobra ao contrário do pescoço, nas curvas (rad).
var curva := 0.0

var _marchas: Array[String] = MARCHAS
var _fase := 0.0
var _pesos: Array[float] = []
var _parado := 1.0
var _t := 0.0
var _g_t := 0.0
var _g_ritmo := 1.0
var _g_peso := 0.0
var _g_entra := 0.12
var _g_fixa := false
var _g_sai := false
var _pescoco: PackedInt32Array = []
var _ultima := 0
var _repouso := "parado"
var _rep_peso := 0.0

static var _mats := {}


func prepara(qual: String, fato := 0, tom := Color.WHITE) -> void:
	dados = load("res://entities/bichos/%s.res" % qual)
	rotation.y = PI
	if not dados.clipes.has("passo"):
		_marchas = MARCHAS_FERA
	for i in _marchas.size():
		_pesos.append(0.0)
	esqueleto = Skeleton3D.new()
	for i in dados.nomes.size():
		esqueleto.add_bone(dados.nomes[i])
		esqueleto.set_bone_parent(i, dados.pais[i])
		esqueleto.set_bone_rest(i, Transform3D(Basis.IDENTITY, dados.posicoes[i]))
	esqueleto.reset_bone_poses()
	add_child(esqueleto)
	malha = MeshInstance3D.new()
	malha.mesh = dados.malhas[fato]
	malha.material_override = materia(tom)
	malha.skin = esqueleto.create_skin_from_rest_transforms()
	malha.custom_aabb = AABB(Vector3(-2.4, -0.6, -2.8), Vector3(4.8, 4.0, 5.6))
	esqueleto.add_child(malha)
	malha.skeleton = NodePath("..")
	add_to_group(&"traco")
	for n: String in ["p1", "p2", "cab", "p"]:
		var i := dados.nomes.find(n)
		if i >= 0:
			_pescoco.append(i)
	_poe_olhos()
	_t = randf() * 9.0


static func materia(tom: Color) -> ShaderMaterial:
	if not _mats.has(tom):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bicho_aventura.gdshader")
		m.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
		m.set_shader_parameter("tom", tom)
		m.set_shader_parameter("wind_strength", 0.13) # crinas e rabo, em metros na ponta
		TracoFigura.junta(m, true)
		_mats[tom] = m
	return _mats[tom]


func malhas_do_traco() -> Array[MeshInstance3D]:
	return [malha]


func veste(fato: int) -> void:
	malha.mesh = dados.malhas[clampi(fato, 0, dados.malhas.size() - 1)]


func _poe_olhos() -> void:
	if dados.olhos.is_empty():
		return
	var b := BoneAttachment3D.new()
	b.bone_name = dados.nomes[dados.cabeca]
	esqueleto.add_child(b)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.02, 0.015)
	m.roughness = 0.1
	if dados.cor_olho != Color.BLACK:
		m.albedo_color = dados.cor_olho
		m.emission_enabled = true
		m.emission = dados.cor_olho
		m.emission_energy_multiplier = 1.6
	for o: Array in dados.olhos:
		for s: float in [-1.0, 1.0]:
			var e := SphereMesh.new()
			e.radius = o[3]
			e.height = o[3] * 2.0
			e.radial_segments = 8
			e.rings = 5
			var n := MeshInstance3D.new()
			n.mesh = e
			n.material_override = m
			n.position = Vector3(o[0] * s, o[1], o[2])
			n.visibility_range_end = 40.0
			b.add_child(n)


## Um gesto por cima da marcha: "empina", "trava", "sobe", "desce", "morde"… Só os de `fixa` ficam até `larga()`;
## os outros dão uma volta e devolvem as pernas à marcha, mesmo os que giram.
func faz(nome: String, ritmo := 1.0, entra := 0.12, fixa := false) -> void:
	if not dados.clipes.has(nome):
		return
	gesto = nome
	_g_t = 0.0
	_g_ritmo = ritmo
	_g_entra = entra
	_g_fixa = fixa
	_g_sai = false


func apressa(ritmo: float) -> void:
	_g_ritmo = ritmo


func larga() -> void:
	_g_sai = true


## Que faz quando está parado: "parado" ou "pasta".
func sossega(nome: String) -> void:
	_repouso = nome if dados.clipes.has(nome) else "parado"


func dura(nome: String) -> float:
	return dados.clipes[nome].dur if dados.clipes.has(nome) else 0.5


func anima(delta: float) -> void:
	_t += delta
	var n := _marchas.size()
	if n == 4:
		while marcha < 3 and velocidade > SOBE[marcha]:
			marcha += 1
		while marcha > 0 and velocidade < DESCE[marcha - 1]:
			marcha -= 1
	else:
		marcha = int(velocidade > 2.8)
	for i in n:
		_pesos[i] = move_toward(_pesos[i], float(i == marcha), delta * 4.5)
	_parado = move_toward(_parado, float(velocidade < 0.25), delta * 4.0)
	_rep_peso = move_toward(_rep_peso, float(_repouso == "pasta" and _parado > 0.9), delta * 0.8)
	var c: Dictionary = dados.clipes[_marchas[marcha]]
	var antes := _fase
	_fase += delta * minf(velocidade / maxf(float(c.v) * float(c.dur), 0.1), 3.4)
	if n == 4 and velocidade > 0.4 and gesto not in ["sobe", "desce"]:
		for i in 4:
			var b: float = BATIDAS[marcha][i]
			if floorf(_fase - b) > floorf(antes - b):
				pisou.emit(i)
	_fase = fposmod(_fase, 1.0)
	if gesto != "":
		var g: Dictionary = dados.clipes[gesto]
		_g_t += delta * _g_ritmo
		var fim := _g_t >= float(g.dur)
		if fim and not _g_fixa:
			_g_sai = true
		_g_peso = move_toward(_g_peso, 0.0 if _g_sai else 1.0, delta / maxf(0.2 if _g_sai else _g_entra, 0.01))
		if _g_sai and _g_peso <= 0.0:
			var q := gesto
			gesto = ""
			acabou.emit(q)
	_posa()


func _posa() -> void:
	var l: Array[Array] = [] # [clipe, fase, peso]
	if _parado < 1.0:
		for i in _pesos.size():
			if _pesos[i] > 0.01:
				l.append([dados.clipes[_marchas[i]], _fase, _pesos[i] * (1.0 - _parado)])
	if _parado > 0.0:
		var r: Dictionary = dados.clipes.parado
		l.append([r, fposmod(_t / float(r.dur), 1.0), _parado * (1.0 - _rep_peso)])
		if _rep_peso > 0.0:
			r = dados.clipes.pasta
			l.append([r, fposmod(_t / float(r.dur), 1.0), _parado * _rep_peso])
	if gesto != "" and _g_peso > 0.0:
		var g: Dictionary = dados.clipes[gesto]
		var f := fposmod(_g_t / float(g.dur), 1.0) if g.gira else clampf(_g_t / float(g.dur), 0.0, 1.0)
		var k := _g_peso * _g_peso * (3.0 - 2.0 * _g_peso)
		for q in l:
			q[2] *= 1.0 - k
		l.append([g, f, k])
	var n := dados.nomes.size()
	var pos := Vector3.ZERO
	var soma: PackedVector4Array = []
	soma.resize(n)
	var total := 0.0
	for q in l:
		var c: Dictionary = q[0]
		var p: float = q[2]
		if p <= 0.004:
			continue
		var quadros: int = c.n
		var x: float = float(q[1]) * (quadros if c.gira else quadros - 1)
		var a := int(x)
		var f := x - a
		var b := a + 1
		if c.gira:
			a %= quadros
			b %= quadros
		else:
			a = mini(a, quadros - 1)
			b = mini(b, quadros - 1)
		var rot: PackedVector4Array = c.rot
		var pp: PackedVector3Array = c.pos
		pos += pp[a].lerp(pp[b], f) * p
		total += p
		a *= n
		b *= n
		for i in n:
			var va := rot[a + i]
			var vb := rot[b + i]
			if va.dot(vb) < 0.0:
				vb = -vb
			va = va.lerp(vb, f)
			soma[i] += va * (p if soma[i].dot(va) >= 0.0 else -p)
	esqueleto.set_bone_pose_position(0, pos / maxf(total, 0.001))
	for i in n:
		var v := soma[i].normalized()
		var r := Quaternion(v.x, v.y, v.z, v.w)
		if olha != 0.0 and i in _pescoco:
			r = Quaternion(Vector3.UP, olha / _pescoco.size()) * r
		elif i == 1 and curva != 0.0:
			r = Quaternion(Vector3.UP, -curva) * r
		esqueleto.set_bone_pose_rotation(i, r)


## Onde está um osso, no mundo.
func osso(nome: String) -> Transform3D:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(maxi(esqueleto.find_bone(nome), 0))


## O assento da sela, já com o balanço do dorso.
func sela() -> Transform3D:
	var t := esqueleto.get_bone_global_pose(0)
	return esqueleto.global_transform * t * Transform3D(Basis.IDENTITY, dados.assento - dados.posicoes[0])

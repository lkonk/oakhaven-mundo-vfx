class_name FloraMundo
extends Node3D
## 91 mil árvores, moitas e pedras. Cada casa de 64 m guarda as suas; ao aproximar-se faz-se um MultiMesh
## por espécie. Três versões: perto (com sombra), meio, e cartões ao longe, por blocos de 256 m.

const CASA := 64.0
const Q := MapaMundo.HORTAS
const ARVORES: Array[String] = ["palma", "acacia", "manso", "betula", "chorao", "gigante", "dragoeiro", "espinheiro", "nevado", "ardida", "cipreste", "cogumelo", "pinheiro", "seca", "outono", "bordo", "verde", "azulada", "agulha", "lilas"]
const MATO: Array[String] = ["silva", "urze", "canico", "tabuado"]
## Quanto a pedra se inclina com a encosta (as falésias ficam a prumo).
const DEITA := {"falesia": 0.0, "colunas": 0.2, "laminas": 0.2, "rocha": -1.0, "arco": -1.0}
const PEDRAS_GRANDES: Array[String] = ["falesia", "esporao", "arco", "colunas", "agulhao", "chamine", "menir", "serac", "drusa", "laminas"]

class Casa:
	var nos: Array[MultiMeshInstance3D] = []
	var modo := 0 ## 1 perto, 2 meio, 3 os dois

var mapa: MapaMundo
var tipos: Array = []
var perto := 46.0
var meio := 170.0
var longe := 1100.0
var _casas := {}
var _blocos := {}
var _fila: Array[Vector2i] = []
var _tarefas := {} ## id -> [chave, resultado]
var _malhas := {}
var _mats := {}
var _alto := PackedFloat32Array()
var _em := Vector2i(1 << 20, 0)
var _cartao: ArrayMesh


func prepara(m: MapaMundo, folha: ShaderMaterial, rocha: ShaderMaterial, cartao: ShaderMaterial) -> void:
	mapa = m
	tipos = m.d.mundo.tipos
	_mats = {"folha": folha, "rocha": rocha, "cartao": cartao}
	_alto.resize(tipos.size())
	for i in tipos.size():
		for q in 2:
			_malhas[i * 2 + q] = load("res://world/flora/%s_%s.res" % [tipos[i], "pm"[q]])
		var a: AABB = (_malhas[i * 2] as Mesh).get_aabb()
		_alto[i] = maxf(a.end.y, maxf(a.size.x, a.size.z)) * 1.06
	_cartao = _faz_cartao()


func ajusta(p: float, md: float, lg: float) -> void:
	perto = p
	meio = md
	longe = lg
	for t: String in ["folha", "rocha"]:
		var b: ShaderMaterial = _mats[t]
		for q in 3:
			var n: ShaderMaterial = _mats.get(t + str(q), b.duplicate())
			_mats[t + str(q)] = n
			n.set_shader_parameter("de", [0.0, perto, 0.0][q])
			n.set_shader_parameter("ate", [perto, meio, 48.0][q])
	# as pedras grandes não têm cartão: o meio vai mais longe
	var g: ShaderMaterial = _mats.get("rocha3", (_mats.rocha as ShaderMaterial).duplicate())
	_mats["rocha3"] = g
	g.set_shader_parameter("de", perto)
	g.set_shader_parameter("ate", meio * 2.6)
	(_mats.cartao as ShaderMaterial).set_shader_parameter("de", meio)
	(_mats.cartao as ShaderMaterial).set_shader_parameter("ate", longe)
	limpa()


## Material de folha para uma árvore fora do bosque, com o seu próprio alcance e balanço.
func material_a_parte(nome: String, de: float, ate: float, balanco: float) -> ShaderMaterial:
	var m: ShaderMaterial = (_mats.folha as ShaderMaterial).duplicate()
	m.set_shader_parameter("de", de)
	m.set_shader_parameter("ate", ate)
	m.set_shader_parameter("balanco", balanco)
	_mats[nome] = m
	return m


func materiais() -> Array:
	return _mats.values()


func limpa() -> void:
	for t: int in _tarefas.keys():
		WorkerThreadPool.wait_for_task_completion(t)
	_tarefas.clear()
	for c: Casa in _casas.values():
		for n in c.nos:
			n.queue_free()
	for n: Node in _blocos.values():
		if n:
			n.queue_free()
	_casas.clear()
	_blocos.clear()
	_em = Vector2i(1 << 20, 0)


func _exit_tree() -> void:
	for t: int in _tarefas.keys():
		WorkerThreadPool.wait_for_task_completion(t)


func segue(olho: Vector3, tudo := false) -> void:
	for n: ShaderMaterial in _mats.values():
		n.set_shader_parameter("olho", olho)
	var c := Vector2i(int(floorf((olho.x - MapaMundo.X0) / 32.0)), int(floorf((olho.z - MapaMundo.Z0) / 32.0)))
	if c != _em:
		_em = c
		_decide(olho)
	while _tarefas.size() < (6 if tudo else 2) and not _fila.is_empty():
		var k: Vector2i = _fila.pop_front()
		var caixa := [k, null]
		var id := WorkerThreadPool.add_task(func() -> void: caixa[1] = _le_bloco(k - Vector2i(1000, 1000)) if k.x >= 900 else _le(k))
		_tarefas[id] = caixa
	for id: int in _tarefas.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			var x: Array = _tarefas[id]
			_tarefas.erase(id)
			_monta(x[0], x[1])
			if not tudo:
				break


func falta() -> int:
	return _fila.size() + _tarefas.size()


func _dist(k: Vector2i, l: float, olho: Vector3) -> Vector2:
	var x := MapaMundo.X0 + (k.x + 0.5) * l
	var z := MapaMundo.Z0 + (k.y + 0.5) * l
	var d := Vector2(x - olho.x, z - olho.z).length()
	return Vector2(maxf(d - l * 0.71, 0.0), d + l * 0.71)


func _decide(olho: Vector3) -> void:
	_fila.clear()
	var a_caminho := {}
	for x: Array in _tarefas.values():
		a_caminho[x[0]] = true
	var ate := meio * 2.6 + 48.0
	var r := ceili(ate / CASA)
	var c := Vector2i(int(floorf((olho.x - MapaMundo.X0) / CASA)), int(floorf((olho.z - MapaMundo.Z0) / CASA)))
	var l := []
	for k in range(c.y - r, c.y + r + 1):
		for i in range(c.x - r, c.x + r + 1):
			if i < 0 or k < 0 or i >= Q or k >= Q:
				continue
			var q := Vector2i(i, k)
			var d := _dist(q, CASA, olho)
			if d.x < ate:
				if _casas.has(q):
					_mostra(_casas[q], d)
				elif not a_caminho.has(q):
					l.append([d.x, q])
	for q: Vector2i in _casas.keys():
		if _dist(q, CASA, olho).x > ate + 70.0:
			for n in (_casas[q] as Casa).nos:
				n.queue_free()
			_casas.erase(q)
	var cb := Vector2i(int(floorf((olho.x - MapaMundo.X0) / 256.0)), int(floorf((olho.z - MapaMundo.Z0) / 256.0)))
	var rb := ceili(longe / 256.0)
	for k in range(cb.y - rb, cb.y + rb + 1):
		for i in range(cb.x - rb, cb.x + rb + 1):
			var q := Vector2i(i, k)
			if i < 0 or k < 0 or i >= Q / 4 or k >= Q / 4:
				continue
			var d := _dist(q, 256.0, olho)
			var e := q + Vector2i(1000, 1000)
			if d.x < longe and d.y > meio and not _blocos.has(q) and not a_caminho.has(e):
				l.append([d.x + 60.0, e])
	for q: Vector2i in _blocos.keys():
		if _dist(q, 256.0, olho).x > longe + 300.0:
			if _blocos[q]:
				(_blocos[q] as Node).queue_free()
			_blocos.erase(q)
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for x: Array in l:
		_fila.append(x[1])


func _mostra(c: Casa, d: Vector2) -> void:
	for n in c.nos:
		match int(n.get_meta("v")):
			0: n.visible = d.x < perto + 10.0
			1: n.visible = d.y > perto and d.x < meio + 10.0
			2: n.visible = d.x < 58.0
			3: n.visible = d.y > perto and d.x < meio * 2.6 + 10.0


## Lê uma casa: devolve {tipo: dados de MultiMesh}. Corre fora do fio principal.
func _le(k: Vector2i) -> Dictionary:
	var r := {}
	var d := mapa.d.flora
	var n := k.y * Q + k.x
	var x0 := MapaMundo.X0 + k.x * CASA
	var z0 := MapaMundo.Z0 + k.y * CASA
	for i in range(mapa.d.flora_em[n], mapa.d.flora_em[n + 1]):
		var o := i * 12
		var t := d[o + 7]
		var x := x0 + (d.decode_u16(o) - 8192) / 512.0
		var z := z0 + (d.decode_u16(o + 2) - 8192) / 512.0
		var y := d.decode_u16(o + 4) / 160.0 - 40.0
		var a := d[o + 6] / 256.0 * TAU
		var e := d.decode_u16(o + 8) / 4096.0
		var h := d.decode_u16(o + 10) / 4096.0
		var ex := Vector3(cos(a) * e, 0, -sin(a) * e)
		var ez := Vector3(sin(a) * e, 0, cos(a) * e)
		var nome: String = tipos[t]
		if t >= 0 and not (nome in ARVORES or nome in MATO):
			var deita: float = DEITA.get(nome, 0.85)
			if deita > 0.0:
				var gx := (mapa.chao(x - 3, z) - mapa.chao(x + 3, z)) / 6.0
				var gz := (mapa.chao(x, z - 3) - mapa.chao(x, z + 3)) / 6.0
				ex.y = -(gx * ex.x + gz * ex.z) * deita
				ez.y = -(gx * ez.x + gz * ez.z) * deita
		if not r.has(t):
			r[t] = PackedFloat32Array()
		r[t].append_array(PackedFloat32Array([ex.x, 0, ez.x, x, ex.y, h, ez.y, y, ex.z, 0, ez.z, z]))
	return r


## As árvores altas à volta de `p`: x, y e z do pé, e no w a altura da copa.
func copas(p: Vector3, raio: float) -> Array[Vector4]:
	var r: Array[Vector4] = []
	var d := mapa.d.flora
	var de := Vector2i(int(floorf((p.x - raio - MapaMundo.X0) / CASA)), int(floorf((p.z - raio - MapaMundo.Z0) / CASA)))
	var ate := Vector2i(int(floorf((p.x + raio - MapaMundo.X0) / CASA)), int(floorf((p.z + raio - MapaMundo.Z0) / CASA)))
	for kz in range(maxi(de.y, 0), mini(ate.y, Q - 1) + 1):
		for kx in range(maxi(de.x, 0), mini(ate.x, Q - 1) + 1):
			var n := kz * Q + kx
			for i in range(mapa.d.flora_em[n], mapa.d.flora_em[n + 1]):
				var o := i * 12
				var t := d[o + 7]
				if tipos[t] not in ARVORES:
					continue
				var h := _alto[t] * d.decode_u16(o + 10) / 4096.0
				var x := MapaMundo.X0 + kx * CASA + (d.decode_u16(o) - 8192) / 512.0
				var z := MapaMundo.Z0 + kz * CASA + (d.decode_u16(o + 2) - 8192) / 512.0
				if h > 5.0 and Vector2(x - p.x, z - p.z).length_squared() < raio * raio:
					r.append(Vector4(x, d.decode_u16(o + 4) / 160.0 - 40.0, z, minf(h, 18.0)))
	return r


func _le_bloco(k: Vector2i) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	var d := mapa.d.flora
	for b in 4:
		for a in 4:
			var n := (k.y * 4 + b) * Q + k.x * 4 + a
			var x0 := MapaMundo.X0 + (k.x * 4 + a) * CASA
			var z0 := MapaMundo.Z0 + (k.y * 4 + b) * CASA
			for i in range(mapa.d.flora_em[n], mapa.d.flora_em[n + 1]):
				var o := i * 12
				var t := d[o + 7]
				var q := ARVORES.find(tipos[t])
				if q < 0:
					continue
				var e := d.decode_u16(o + 8) / 4096.0
				r.append_array(PackedFloat32Array([e, 0, 0, x0 + (d.decode_u16(o) - 8192) / 512.0, 0, d.decode_u16(o + 10) / 4096.0, 0, d.decode_u16(o + 4) / 160.0 - 40.0, 0, 0, e, z0 + (d.decode_u16(o + 2) - 8192) / 512.0, q, _alto[t], 0, 0]))
	return r


func _monta(k: Vector2i, dados: Variant) -> void:
	if k.x >= 900:
		var q := k - Vector2i(1000, 1000)
		if _blocos.has(q):
			return
		var l: PackedFloat32Array = dados
		if l.is_empty():
			_blocos[q] = null
			return
		var n := _multi(_cartao, l, true)
		n.material_override = _mats.cartao
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_blocos[q] = n
		return
	if _casas.has(k):
		return
	var c := Casa.new()
	for t: int in dados:
		var nome: String = tipos[t]
		if nome in ARVORES:
			_poe(c, t, 0, dados[t], "folha0", true)
			_poe(c, t, 1, dados[t], "folha1", false)
		elif nome in MATO:
			_poe(c, t, 0, dados[t], "folha2" if nome != "tabuado" else "rocha0", false, 2)
		else:
			_poe(c, t, 0, dados[t], "rocha0", true)
			_poe(c, t, 1, dados[t], "rocha3" if nome in PEDRAS_GRANDES else "rocha1", false, 3 if nome in PEDRAS_GRANDES else 1)
	_casas[k] = c
	var olho := get_viewport().get_camera_3d()
	_mostra(c, _dist(k, CASA, olho.global_position if olho else Vector3.ZERO))


func _poe(c: Casa, t: int, q: int, l: PackedFloat32Array, mat: String, sombra: bool, v := -1) -> void:
	var n := _multi(_malhas[t * 2 + q], l, false)
	n.material_override = _mats[mat]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("v", v if v >= 0 else q)
	c.nos.append(n)


func _multi(malha: Mesh, l: PackedFloat32Array, conta: bool) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = conta
	m.mesh = malha
	m.instance_count = l.size() / (16 if conta else 12)
	m.buffer = l
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	add_child(n)
	return n


static func _faz_cartao() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 16, 16))
	return m

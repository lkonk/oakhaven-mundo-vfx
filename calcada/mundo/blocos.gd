class_name BlocosMundo
extends Node3D
## Terreno em blocos de 64 m, carregados à volta de quem joga. Três pormenores:
##   0 perto: malha de 2 m, relva, rochas, colisão    1 médio: 4 m    2 longe: 16 m e árvores simples
## As contas correm noutra linha; aqui só se monta o resultado, um bloco por quadro.

const LADO := 64.0
const N := 16
const PASSOS: Array[float] = [2.0, 4.0, 16.0]
const SAIA: Array[float] = [2.5, 5.0, 16.0]
const MAT_CHAO := preload("res://calcada/dados/terreno_calcada.tres")
const MAT_FOLHA := preload("res://calcada/dados/folha.tres")
const MAT_ROCHA := preload("res://calcada/dados/rocha.tres")
const MORTA := preload("res://mundo_vfx/modelos/pinheiro_morto.glb")
## Raios das rochas sólidas: cada rocha usa a esfera mais próxima.
const ESFERAS: Array[float] = [0.6, 0.9, 1.3, 1.8, 2.5, 3.4, 4.6]

## Distâncias a que se troca de pormenor. O perfil do aparelho mexe nisto.
var perto := 104.0
var medio := 250.0
## 0 a 1: quanta relva se desenha.
var relva := 1.0
var alcance_relva := 58.0

var _mapa: MapaCalcada
var _blocos := {} # Vector2i -> Bloco
var _fila: Array[Vector2i] = []
var _contas := {} # tarefa -> [chave, pedido]
var _trinco := Mutex.new()
var _prontos: Array[Dictionary] = []
var _centro := Vector3.INF
var _vez := 0.0
var _malhas := {}
var _tronco := CylinderShape3D.new()
var _bolas: Array[SphereShape3D] = []


class Bloco:
	var lod := -1
	var quer := 2
	var a_caminho := false
	var chao: MeshInstance3D
	var alturas := PackedFloat32Array() # 33 x 33, só no pormenor 0
	var flora := {}
	var plantas: Array[Node] = []
	var ervas: Array[MultiMeshInstance3D] = []
	var corpo := RID()
	var forma: HeightMapShape3D


func prepara(mapa: MapaCalcada) -> void:
	_mapa = mapa
	_tronco.radius = 0.3
	_tronco.height = 5.0
	for r in ESFERAS:
		var s := SphereShape3D.new()
		s.radius = r
		_bolas.append(s)
	for i in 3:
		var p := FormasMundo.pinheiro(i + 3, [8.0, 10.5, 13.0][i])
		p.surface_set_material(0, VegetacaoMundo.MAT_TRONCO)
		p.surface_set_material(1, MAT_FOLHA)
		_malhas["pinheiro%d" % i] = p
		var r := FormasMundo.rocha(i + 11)
		r.surface_set_material(0, MAT_ROCHA)
		_malhas["rocha%d" % i] = r
	_malhas["longe"] = _pinheiro_longe()
	var m := MORTA.instantiate()
	_malhas["morta"] = (m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	m.free()
	var t := FormasMundo.tufo(6)
	t.surface_set_material(0, _relva(Color(0.065, 0.085, 0.035), Color(0.30, 0.35, 0.15), Color(0.42, 0.34, 0.17)))
	_malhas["relva"] = t
	t = FormasMundo.tufo(6)
	t.surface_set_material(0, _relva(Color(0.13, 0.10, 0.045), Color(0.50, 0.40, 0.20), Color(0.58, 0.44, 0.22)))
	_malhas["seara"] = t
	t = FormasMundo.tufo(6)
	t.surface_set_material(0, _relva(Color(0.03, 0.035, 0.022), Color(0.17, 0.185, 0.09), Color(0.22, 0.17, 0.09)))
	_malhas["junco"] = t
	for i in N:
		for j in N:
			_blocos[Vector2i(i, j)] = Bloco.new()


func _relva(raiz: Color, ponta: Color, seca: Color) -> ShaderMaterial:
	var m: ShaderMaterial = VegetacaoMundo.MAT_RELVA.duplicate()
	m.set_shader_parameter("cor_raiz", raiz)
	m.set_shader_parameter("cor_ponta", ponta)
	m.set_shader_parameter("cor_seca", seca)
	m.set_shader_parameter("brejo", Vector3(99999, 99999, 1))
	return m


## O vento da hora também passa nas relvas do mapa.
func vento(v: Vector4) -> void:
	for n in ["relva", "seara", "junco"]:
		((_malhas[n] as Mesh).surface_get_material(0) as ShaderMaterial).set_shader_parameter("mundo_vento", v)


static func centro(k: Vector2i) -> Vector3:
	return Vector3((k.x + 0.5 - N * 0.5) * LADO, 0, (k.y + 0.5 - N * 0.5) * LADO)


static func chave(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / LADO + N * 0.5), floori(p.z / LADO + N * 0.5))


## Altura pela malha de perto, tal como se vê e se pisa. NAN se o bloco ainda não está fino.
func altura(x: float, z: float) -> float:
	var u := x / LADO + N * 0.5
	var v := z / LADO + N * 0.5
	var b: Bloco = _blocos.get(Vector2i(floori(u), floori(v)))
	if b == null or b.alturas.is_empty():
		return NAN
	u = (u - floorf(u)) * 32.0
	v = (v - floorf(v)) * 32.0
	var i := mini(int(u), 31)
	var j := mini(int(v), 31)
	var fx := u - i
	var fz := v - j
	var k := j * 33 + i
	var h := b.alturas
	if fx + fz <= 1.0:
		return h[k] + (h[k + 1] - h[k]) * fx + (h[k + 33] - h[k]) * fz
	return h[k + 34] + (h[k + 33] - h[k + 34]) * (1.0 - fx) + (h[k + 1] - h[k + 34]) * (1.0 - fz)


## Está tudo fino num raio à volta de `p`?
func firme(p: Vector3, raio := 40.0) -> bool:
	for q: Vector2 in [Vector2.ZERO, Vector2(raio, 0), Vector2(-raio, 0), Vector2(0, raio), Vector2(0, -raio)]:
		var k := chave(p + Vector3(q.x, 0, q.y))
		if _blocos.has(k) and (_blocos[k] as Bloco).lod != 0:
			return false
	return true


func falta() -> int:
	return _fila.size() + _contas.size() + _prontos.size()


## Diz onde está quem joga. Chamar sempre; só trabalha quando é preciso.
func segue(p: Vector3, delta: float) -> void:
	_centro = p
	_vez -= delta
	if _vez <= 0.0:
		_vez = 0.2
		_decide()
	_lanca()
	_monta_prontos(1)


func _decide() -> void:
	_fila.clear()
	for k: Vector2i in _blocos:
		var b: Bloco = _blocos[k]
		var c := centro(k)
		var d := maxf(maxf(absf(c.x - _centro.x), absf(c.z - _centro.z)) - LADO * 0.5, 0.0)
		var folga := 14.0
		var q := 0 if d < perto - LADO * 0.5 + (folga if b.lod == 0 else 0.0) else 1 if d < medio + (folga if b.lod == 1 else 0.0) else 2
		b.quer = q
		if q != b.lod and not b.a_caminho:
			_fila.append(k)
	_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _pressa(a) < _pressa(b))


func _pressa(k: Vector2i) -> float:
	var c := centro(k)
	return Vector2(c.x - _centro.x, c.z - _centro.z).length() + (500.0 if (_blocos[k] as Bloco).quer > maxi((_blocos[k] as Bloco).lod, 0) else 0.0)


func _lanca() -> void:
	while _contas.size() < 3 and not _fila.is_empty():
		var k: Vector2i = _fila.pop_front()
		var b: Bloco = _blocos[k]
		b.a_caminho = true
		var lod := b.quer
		var flora := b.flora
		var id := WorkerThreadPool.add_task(func() -> void:
			var r := _calcula(k, lod, flora)
			_trinco.lock()
			_prontos.append(r)
			_trinco.unlock())
		_contas[id] = k
	for id: int in _contas.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_contas.erase(id)


func _monta_prontos(quantos: int) -> void:
	for i in quantos:
		_trinco.lock()
		var r: Dictionary = _prontos.pop_front() if not _prontos.is_empty() else {}
		_trinco.unlock()
		if r.is_empty():
			return
		_monta(r)


## Usado na carga e ao viajar: trabalha sem limite por quadro.
func despacha(p: Vector3) -> void:
	_centro = p
	_decide()
	_lanca()
	_monta_prontos(12)


func _exit_tree() -> void:
	for id: int in _contas:
		WorkerThreadPool.wait_for_task_completion(id)
	for b: Bloco in _blocos.values():
		if b.corpo.is_valid():
			PhysicsServer3D.free_rid(b.corpo)


# ---------- Contas (outra linha) ----------

func _calcula(k: Vector2i, lod: int, flora: Dictionary) -> Dictionary:
	var passo := PASSOS[lod]
	var n := int(LADO / passo) + 1
	var o := centro(k) - Vector3(LADO * 0.5, 0, LADO * 0.5)
	var w := n + 2
	var h := PackedFloat32Array()
	h.resize(w * w)
	for j in w:
		for i in w:
			h[j * w + i] = _mapa.altura(o.x + (i - 1) * passo, o.z + (j - 1) * passo)
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	v.resize(n * n)
	no.resize(n * n)
	co.resize(n * n)
	var finas := PackedFloat32Array()
	if lod == 0:
		finas.resize(n * n)
	for j in n:
		for i in n:
			var q := (j + 1) * w + i + 1
			var y := h[q]
			var p := j * n + i
			v[p] = Vector3(i * passo - LADO * 0.5, y, j * passo - LADO * 0.5)
			no[p] = Vector3(h[q - 1] - h[q + 1], 2.0 * passo, h[q - w] - h[q + w]).normalized()
			var x := o.x + i * passo
			var z := o.z + j * passo
			var t := _mapa.terra(x, z)
			co[p] = Color(_mapa.estrada(x, z), 1.0 - smoothstep(0.2, 2.4, y - MapaRelevo.NIVEL_AGUA), t.cinza, t.campo)
			if lod == 0:
				finas[p] = y
	var ind := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			ind.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# saia: tapa as frinchas entre blocos de pormenor diferente
	for lado in 4:
		var b := v.size()
		for i in n:
			var a: int = [i, (n - 1) * n + i, i * n, i * n + n - 1][lado]
			v.append(v[a] - Vector3(0, SAIA[lod], 0))
			no.append(no[a])
			co.append(co[a])
			if i > 0:
				var c: int = [i - 1, (n - 1) * n + i - 1, (i - 1) * n, (i - 1) * n + n - 1][lado]
				if lado == 0 or lado == 3:
					ind.append_array([c, b + i - 1, a, a, b + i - 1, b + i])
				else:
					ind.append_array([c, a, b + i - 1, a, b + i, b + i - 1])
	var r := {"k": k, "lod": lod, "v": v, "n": no, "c": co, "i": ind, "h": finas}
	if flora.is_empty():
		flora = _semeia(k)
	r["flora"] = flora
	if lod == 0:
		r["erva"] = _erva(k, finas, co, no)
	return r


static func _junta(l: PackedFloat32Array, b: Basis, o: Vector3) -> void:
	l.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z])


## Árvores e rochas do bloco. A semente é a do lugar: o mesmo bloco nasce sempre igual.
func _semeia(k: Vector2i) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(k) + 1313
	var c := centro(k)
	var f := {"longe": PackedFloat32Array(), "morta": PackedFloat32Array(), "troncos": PackedVector3Array(), "pedras": []}
	for i in 3:
		f["pinheiro%d" % i] = PackedFloat32Array()
		f["rocha%d" % i] = PackedFloat32Array()
	var malha := 6.4
	var n := int(LADO / malha)
	for i in n:
		for j in n:
			var x := c.x - LADO * 0.5 + (i + r.randf()) * malha
			var z := c.z - LADO * 0.5 + (j + r.randf()) * malha
			var sorte := r.randf()
			var giro := r.randf() * TAU
			var tam := r.randf_range(0.72, 1.3)
			var tipo := r.randi() % 3
			var t := _mapa.terra(x, z)
			var mancha := smoothstep(-0.25, 0.25, _mapa._suave.get_noise_2d(x * 0.8 + 700.0, z * 0.8))
			var viva: float = 0.13 * mancha + float(t.mata) * (0.35 + 0.4 * mancha) + float(t.serra) * 0.22 * mancha
			viva *= (1.0 - float(t.paul)) * (1.0 - float(t.cinza)) * (1.0 - 0.85 * float(t.campo))
			var seca: float = 0.05 * float(t.paul) + 0.16 * float(t.cinza) + 0.025 * float(t.mata)
			if sorte > viva + seca:
				continue
			if _mapa.ate_estrada(x, z) < 3.2 or not livre(x, z, 6.5 if sorte < viva else 4.0):
				continue
			var h := _mapa.altura(x, z)
			if h < MapaRelevo.NIVEL_AGUA + (0.7 if sorte < viva else -0.8) or h > 62.0 or _mapa.normal(x, z).y < 0.76:
				continue
			var p := Vector3(x, h, z) - c
			if sorte < viva:
				var b := Basis(Vector3.UP, giro).scaled(Vector3.ONE * tam)
				_junta(f["pinheiro%d" % tipo], b, p - Vector3(0, 0.15, 0))
				var alto: float = [8.0, 10.5, 13.0][tipo] * tam
				_junta(f.longe, Basis(Vector3.UP, giro).scaled(Vector3.ONE * alto), p - Vector3(0, 0.15, 0))
			else:
				_junta(f.morta, (Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, r.randf_range(-0.1, 0.1))).scaled(Vector3.ONE * tam), p - Vector3(0, 0.2, 0))
			(f.troncos as PackedVector3Array).append(p)
	for i in 60:
		var x := c.x + r.randf_range(-0.5, 0.5) * LADO
		var z := c.z + r.randf_range(-0.5, 0.5) * LADO
		var a := r.randf()
		var g := r.randf() * TAU
		var e := Vector3(r.randf_range(0.8, 1.5), 1.0, 1.0)
		var tomba := Vector2(r.randf_range(-0.3, 0.3), r.randf_range(-0.3, 0.3))
		var tipo := r.randi() % 3
		var raro := r.randf()
		if _mapa.ate_estrada(x, z) < 1.6 or not livre(x, z, 1.0):
			continue
		var inclina := 1.0 - _mapa.normal(x, z).y
		var margem := absf(absf(x - _mapa.rio_x(z)) - 9.0) < 2.5 and z < 170.0
		var dique := z > 150.0 and z < 430.0 and absf(absf(x) - 6.6) < 1.2
		if not margem and not dique and (inclina < 0.15 or inclina > 0.5) and raro > 0.05:
			continue
		var h := _mapa.altura(x, z)
		if h > 66.0 or h < -7.0:
			continue
		var t := lerpf(0.4, 1.0, a) ** 2.0 * (4.4 if inclina > 0.15 else 1.7 if dique else 2.3)
		var b := Basis.from_euler(Vector3(tomba.x, g, tomba.y)).scaled(e * t)
		var p := Vector3(x, h + t * 0.08, z) - c
		_junta(f["rocha%d" % tipo], b, p)
		if t > 0.5:
			(f.pedras as Array).append([p, t * 1.02])
	return f


## Longe das bases (casas, praças, muros)?
func livre(x: float, z: float, folga: float) -> bool:
	var k := Vector2i(floori(x / MapaCalcada.GRADE), floori(z / MapaCalcada.GRADE))
	if _mapa._casa_base.has(k):
		for i: int in _mapa._casa_base[k]:
			var b := _mapa.bases[i]
			if Vector2(x - b.x, z - b.y).length() < b.z + folga:
				return false
	return true


## Relva em quatro quartos do bloco, para a câmara cortar melhor.
func _erva(k: Vector2i, h: PackedFloat32Array, co: PackedColorArray, no: PackedVector3Array) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(k) + 7
	var c := centro(k)
	var l := []
	for q in 4:
		var listas := {"relva": PackedFloat32Array(), "seara": PackedFloat32Array(), "junco": PackedFloat32Array()}
		var ox := (q % 2) * 16
		var oz := (q / 2) * 16
		for i in 560:
			var u := ox + r.randf() * 16.0
			var v := oz + r.randf() * 16.0
			var a := mini(int(v), 31) * 33 + mini(int(u), 31)
			var cor := co[a]
			var fx := u - int(u)
			var fz := v - int(v)
			var y := lerpf(lerpf(h[a], h[a + 1], fx), lerpf(h[a + 33], h[a + 34], fx), fz)
			var sorte := r.randf()
			var giro := r.randf() * TAU
			var t := r.randf_range(0.75, 1.5)
			if y < MapaRelevo.NIVEL_AGUA + 0.02 or cor.r > 0.25 or no[a].y < 0.8 or sorte < cor.b * 0.96:
				continue
			var x := u * 2.0 - 32.0
			var z := v * 2.0 - 32.0
			if not livre(x + c.x, z + c.z, -0.6):
				continue
			var qual := "junco" if cor.g > 0.45 else "seara" if cor.a + r.randf_range(-0.2, 0.2) > 0.5 else "relva"
			if qual == "junco":
				t *= 1.7
			elif qual == "seara":
				t *= 1.25
			_junta(listas[qual], Basis(Vector3.UP, giro).scaled(Vector3(t * 1.35, t, t * 1.35)), Vector3(x, y - 0.03, z))
		l.append(listas)
	return l


# ---------- Montagem (linha principal) ----------

func _monta(r: Dictionary) -> void:
	var b: Bloco = _blocos[r.k]
	var lod: int = r.lod
	b.a_caminho = false
	b.flora = r.flora
	var antes := b.lod
	b.lod = lod
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = r.v
	d[Mesh.ARRAY_NORMAL] = r.n
	d[Mesh.ARRAY_COLOR] = r.c
	d[Mesh.ARRAY_INDEX] = r.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	m.surface_set_material(0, MAT_CHAO)
	if b.chao == null:
		b.chao = MeshInstance3D.new()
		b.chao.position = centro(r.k)
		add_child(b.chao)
	b.chao.mesh = m
	b.chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.alturas = r.h
	if antes != lod:
		for p in b.plantas:
			p.queue_free()
		b.plantas.clear()
		b.ervas.clear()
		if lod == 0:
			for i in 3:
				_planta(b, "pinheiro%d" % i, true)
				_planta(b, "rocha%d" % i, true)
			_planta(b, "morta", true)
			for q in 4:
				for n: String in r.erva[q]:
					_erva_no(b, n, r.erva[q][n], q)
		else:
			_planta(b, "longe", false)
			if lod == 1:
				_planta(b, "morta", false)
				for i in 3:
					_planta(b, "rocha%d" % i, false)
	_solido(b, r.k, lod == 0)


func _planta(b: Bloco, nome: String, sombra: bool) -> void:
	var dados: PackedFloat32Array = b.flora[nome]
	if dados.is_empty():
		return
	var n := _multi(_malhas[nome], dados)
	n.position = b.chao.position
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	b.plantas.append(n)


func _erva_no(b: Bloco, nome: String, dados: PackedFloat32Array, _q: int) -> void:
	if dados.is_empty() or relva <= 0.0:
		return
	var n := _multi(_malhas[nome], dados)
	n.position = b.chao.position
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.multimesh.visible_instance_count = int(n.multimesh.instance_count * relva)
	n.visibility_range_end = alcance_relva + 18.0
	n.visibility_range_end_margin = 6.0
	add_child(n)
	b.plantas.append(n)
	b.ervas.append(n)


static func _multi(malha: Mesh, dados: PackedFloat32Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = dados.size() / 12
	mm.buffer = dados
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	return n


func _solido(b: Bloco, k: Vector2i, sim: bool) -> void:
	if not sim:
		if b.corpo.is_valid():
			PhysicsServer3D.free_rid(b.corpo)
			b.corpo = RID()
			b.forma = null
		return
	if b.corpo.is_valid():
		return
	b.forma = HeightMapShape3D.new()
	b.forma.map_width = 33
	b.forma.map_depth = 33
	var h := b.alturas.duplicate()
	for i in h.size():
		h[i] *= 0.5 # a forma cresce ao dobro por igual
	b.forma.map_data = h
	var c := centro(k)
	b.corpo = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b.corpo, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(b.corpo, b.forma.get_rid(), Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3.ZERO))
	for p: Vector3 in b.flora.troncos:
		PhysicsServer3D.body_add_shape(b.corpo, _tronco.get_rid(), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.3, 0)))
	for q: Array in b.flora.pedras:
		var i := 0
		while i < ESFERAS.size() - 1 and ESFERAS[i] < float(q[1]) * 0.92:
			i += 1
		PhysicsServer3D.body_add_shape(b.corpo, _bolas[i].get_rid(), Transform3D(Basis.IDENTITY, q[0] - Vector3(0, ESFERAS[i] * 0.22, 0)))
	PhysicsServer3D.body_set_state(b.corpo, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, c))
	PhysicsServer3D.body_set_collision_layer(b.corpo, 1)
	PhysicsServer3D.body_set_collision_mask(b.corpo, 0)
	PhysicsServer3D.body_set_space(b.corpo, get_world_3d().space)


func muda_relva(quanta: float, alcance: float) -> void:
	relva = quanta
	alcance_relva = alcance
	for b: Bloco in _blocos.values():
		for n in b.ervas:
			n.multimesh.visible_instance_count = int(n.multimesh.instance_count * relva)
			n.visibility_range_end = alcance + 18.0


## Pinheiro de longe, 1 m de altura: três cones de cinco lados.
static func _pinheiro_longe() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a: Array in [[0.10, 0.52, 0.25], [0.34, 0.76, 0.18], [0.58, 1.0, 0.115]]:
		for i in 5:
			var p: float = TAU * (i + a[0] * 3.0) / 5.0
			var q: float = TAU * (i + 1 + a[0] * 3.0) / 5.0
			var u := Vector3(cos(p) * a[2], a[0], sin(p) * a[2])
			var v := Vector3(cos(q) * a[2], a[0], sin(q) * a[2])
			for t: Array in [[u, 0.85], [Vector3(0, a[1], 0), 0.55], [v, 0.85]]:
				st.set_color(Color(0.0, t[1], 0.5))
				st.set_normal((Vector3(cos((p + q) * 0.5), 0.8, sin((p + q) * 0.5))).normalized())
				st.add_vertex(t[0])
	st.set_material(MAT_FOLHA)
	return st.commit()

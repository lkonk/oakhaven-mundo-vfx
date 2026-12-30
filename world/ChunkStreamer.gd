class_name ChunkStreamer
extends Node3D
## Terreno em blocos de 64 m, carregados à volta de quem joga. Três pormenores:
##   0 perto: malha de 2 m, erva, rochas inteiras e colisão    1 médio: 4 m, rochas simples    2 longe: 16 m
## As contas correm noutra linha; aqui só se monta o resultado, um bloco por quadro.
## Costura: onde o vizinho é mais grosso, a beira do bloco fino assenta exatamente na dele. Não há frestas
## nem vértices soltos; a saia curta só tapa o instante em que um vizinho está a mudar.

const LADO := 64.0
const N := 16
const PASSOS: Array[float] = [2.0, 4.0, 16.0]
const SAIA: Array[float] = [0.6, 1.2, 5.0]
const MAT_CHAO := preload("res://data/terreno_calcada.tres")
const VIZINHOS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
## Raios das rochas. Cada rocha tem um destes tamanhos, para partilhar a forma de colisão.
const TAMANHOS: Array[float] = [0.32, 0.55, 0.85, 1.25, 1.8, 2.6, 3.6, 4.8]
const PEDRAS := 6
## Tufos tentados em cada quarto de bloco (32 x 32 m), com a densidade no máximo.
const TUFOS := 1500
## Camada de colisão que só a câmara lê: chão, rochas e paredes, sem troncos.
const CAMADA_CAMARA := 1 << 15

## Distâncias a que se troca de pormenor. O perfil do aparelho mexe nisto.
var perto := 104.0
var medio := 250.0
## 0 a 1: quanta erva se desenha perto.
var relva := 1.0
var alcance_relva := 110.0

var _mapa: TerrainGenerator
var _blocos := {} # Vector2i -> Bloco
var _fila: Array[Vector2i] = []
var _costura := {} # blocos cuja beira mudou de vizinho
var _contas := {} # tarefa -> chave
var _trinco := Mutex.new()
var _prontos: Array[Dictionary] = []
var _centro := Vector3.INF
var _vez := 0.0
var _troca := 60.0
var _pedra: Array[Array] = [] # variante -> [perto, longe], cada uma com as listas da malha
var _formas := {}
var _tronco := CylinderShape3D.new()


class Bloco:
	var lod := -1
	var quer := 2
	var a_caminho := false
	var cose := 0
	var d := [] # listas da malha, sem costura (só nos pormenores 0 e 1)
	var chao: MeshInstance3D
	var alturas := PackedFloat32Array() # 33 x 33, só no pormenor 0
	var flora := {}
	var plantas: Array[Node] = []
	var arvores: Array[MultiMeshInstance3D] = []
	var fetos: MultiMeshInstance3D
	var ervas: Array[MultiMeshInstance3D] = []
	var corpo := RID()
	var troncos := RID()
	var forma: HeightMapShape3D


func prepara(mapa: TerrainGenerator) -> void:
	_mapa = mapa
	_tronco.radius = 0.3
	_tronco.height = 5.0
	for i in PEDRAS:
		var m: ArrayMesh = load("res://data/malhas/pedra%d.res" % i)
		_pedra.append([m.surface_get_arrays(0), m.surface_get_arrays(1)])
	for i in 4:
		FloraCalcada.da("arvore%d" % i)
	for i in N:
		for j in N:
			_blocos[Vector2i(i, j)] = Bloco.new()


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
	return _na_malha(b.alturas, (u - floorf(u)) * 32.0, (v - floorf(v)) * 32.0)


static func _na_malha(h: PackedFloat32Array, u: float, v: float) -> float:
	var i := mini(int(u), 31)
	var j := mini(int(v), 31)
	var fx := u - i
	var fz := v - j
	var k := j * 33 + i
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
		_rega()
	_lanca()
	_monta_prontos(1)
	_cose(2)


func _decide() -> void:
	_fila.clear()
	for k: Vector2i in _blocos:
		var b: Bloco = _blocos[k]
		var d := _ate(k)
		var folga := 14.0
		var q := 0 if d < perto - LADO * 0.5 + (folga if b.lod == 0 else 0.0) else 1 if d < medio + (folga if b.lod == 1 else 0.0) else 2
		b.quer = q
		if q != b.lod and not b.a_caminho:
			_fila.append(k)
	_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _pressa(a) < _pressa(b))


## Distância de quem joga à beira do bloco.
func _ate(k: Vector2i) -> float:
	var c := centro(k)
	return maxf(maxf(absf(c.x - _centro.x), absf(c.z - _centro.z)) - LADO * 0.5, 0.0)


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
	_cose(12)
	_rega()


func _exit_tree() -> void:
	for id: int in _contas:
		WorkerThreadPool.wait_for_task_completion(id)
	for b: Bloco in _blocos.values():
		_amolece(b)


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
			h[j * w + i] = _mapa.get_terrain_height(o.x + (i - 1) * passo, o.z + (j - 1) * passo)
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	var u1 := PackedVector2Array()
	var u2 := PackedVector2Array()
	v.resize(n * n)
	no.resize(n * n)
	co.resize(n * n)
	u1.resize(n * n)
	u2.resize(n * n)
	var finas := PackedFloat32Array()
	if lod == 0:
		finas.resize(n * n)
	for j in n:
		for i in n:
			var q := (j + 1) * w + i + 1
			var y := h[q]
			var p := j * n + i
			var normal := Vector3(h[q - 1] - h[q + 1], 2.0 * passo, h[q - w] - h[q + w]).normalized()
			var x := o.x + i * passo
			var z := o.z + j * passo
			var t := _mapa.materia(x, z, y, 1.0 - normal.y)
			v[p] = Vector3(i * passo - LADO * 0.5, y, j * passo - LADO * 0.5)
			no[p] = normal
			co[p] = Color(t[0], t[1], t[2], t[3])
			u1[p] = Vector2(clampf(0.5 + ((h[q - 1] + h[q + 1] + h[q - w] + h[q + w]) * 0.25 - y) * 2.2 / (passo * passo), 0.0, 1.0), _mapa.sombra(x, z))
			u2[p] = Vector2(t[4], t[5])
			if lod == 0:
				finas[p] = y
	var ind := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			ind.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	for lado in 4:
		var b := v.size()
		for i in n:
			var a := _na_beira(lado, i, n)
			v.append(v[a] - Vector3(0, SAIA[lod], 0))
			no.append(no[a])
			co.append(co[a])
			u1.append(u1[a])
			u2.append(u2[a])
			if i > 0:
				var c := _na_beira(lado, i - 1, n)
				if lado == 0 or lado == 3:
					ind.append_array([c, b + i - 1, a, a, b + i - 1, b + i])
				else:
					ind.append_array([c, a, b + i - 1, a, b + i, b + i - 1])
	var r := {"k": k, "lod": lod, "d": _listas(v, no, co, u1, u2, ind), "h": finas}
	if flora.is_empty():
		flora = _semeia(k)
	r["flora"] = flora
	r["pedras"] = _rochedo(flora.pedras, lod, v, n)
	r["longe"] = _assente(flora.longe, lod, v, n)
	if lod == 0:
		r["erva"] = _erva(k, finas, co, u2, no)
	return r


## Altura na malha deste pormenor: de longe o chão é mais grosso, e o que está em cima dele tem de o seguir.
static func _no_grosso(v: PackedVector3Array, n: int, x: float, z: float) -> float:
	var u := clampf((x / LADO + 0.5) * (n - 1), 0.0, n - 1.001)
	var w := clampf((z / LADO + 0.5) * (n - 1), 0.0, n - 1.001)
	var i := int(u)
	var j := int(w)
	var fx := u - i
	var fz := w - j
	var k := j * n + i
	if fx + fz <= 1.0:
		return v[k].y + (v[k + 1].y - v[k].y) * fx + (v[k + n].y - v[k].y) * fz
	return v[k + n + 1].y + (v[k + n].y - v[k + n + 1].y) * (1.0 - fx) + (v[k + 1].y - v[k + n + 1].y) * (1.0 - fz)


func _assente(longe: PackedFloat32Array, lod: int, v: PackedVector3Array, n: int) -> PackedFloat32Array:
	if lod == 0:
		return longe
	var l := longe.duplicate()
	for i in range(0, l.size(), 16):
		l[i + 7] = _no_grosso(v, n, l[i + 3], l[i + 11])
	return l


static func _na_beira(lado: int, i: int, n: int) -> int:
	return i if lado == 0 else (n - 1) * n + i if lado == 1 else i * n if lado == 2 else i * n + n - 1


static func _listas(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, u1: PackedVector2Array, u2: PackedVector2Array, i: PackedInt32Array) -> Array:
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_COLOR] = c
	d[Mesh.ARRAY_TEX_UV] = u1
	d[Mesh.ARRAY_TEX_UV2] = u2
	d[Mesh.ARRAY_INDEX] = i
	return d


static func _junta(l: PackedFloat32Array, b: Basis, o: Vector3) -> void:
	l.append_array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z])


## Árvores, fetos e rochas do bloco. A semente é a do lugar: o mesmo bloco nasce sempre igual.
func _semeia(k: Vector2i) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(k) + 1313
	var c := centro(k)
	var perto_: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var longe := PackedFloat32Array()
	var fetos := PackedFloat32Array()
	var troncos := PackedVector3Array()
	var malha := 5.8
	var n := int(LADO / malha)
	for i in n:
		for j in n:
			var x := c.x - LADO * 0.5 + (i + r.randf()) * malha
			var z := c.z - LADO * 0.5 + (j + r.randf()) * malha
			var sorte := r.randf()
			var giro := r.randf() * TAU
			var tam := r.randf_range(0.62, 1.22)
			var tipo := r.randi() % 3
			var tomba := Vector2(r.randf_range(-0.045, 0.045), r.randf_range(-0.045, 0.045))
			var t := _mapa.terra(x, z)
			var mancha := smoothstep(-0.25, 0.25, _mapa._suave.get_noise_2d(x * 0.8 + 700.0, z * 0.8))
			var viva := 0.12 * mancha + t[TerrainGenerator.MATA] * (0.35 + 0.45 * mancha) + t[TerrainGenerator.SERRA] * 0.26 * mancha
			viva *= (1.0 - t[TerrainGenerator.PAUL]) * (1.0 - t[TerrainGenerator.CINZA]) * (1.0 - 0.85 * t[TerrainGenerator.CAMPO])
			var seca := 0.05 * t[TerrainGenerator.PAUL] + 0.14 * t[TerrainGenerator.CINZA] + 0.025 * t[TerrainGenerator.MATA] + 0.012 * t[TerrainGenerator.CAMPO]
			if sorte > viva + seca:
				continue
			if sorte >= viva:
				tipo = 3
			if _mapa.ate_estrada(x, z) < 3.0 or not livre(x, z, 5.5 if tipo < 3 else 3.5):
				continue
			var h := _mapa.get_terrain_height(x, z)
			if h < MapaRelevo.NIVEL_AGUA + (0.7 if tipo < 3 else -0.8) or h > 62.0 or _mapa.normal(x, z).y < 0.74:
				continue
			var p := Vector3(x, h, z) - c
			var b := Basis.from_euler(Vector3(tomba.x, giro, tomba.y) * (Vector3(1, 1, 1) if tipo < 3 else Vector3(3, 1, 3)))
			_junta(perto_[tipo], b.scaled(Vector3.ONE * tam), p)
			_junta(longe, Basis(Vector3.UP, giro).scaled(Vector3.ONE * tam * FloraCalcada.ALTOS[tipo]), p)
			longe.append_array([tipo, 0.0, 0.0, 0.0])
			troncos.append(p)
	for i in 110:
		var x := c.x + r.randf_range(-0.5, 0.5) * LADO
		var z := c.z + r.randf_range(-0.5, 0.5) * LADO
		var tam := r.randf_range(0.75, 1.75)
		var giro := r.randf() * TAU
		var sorte := r.randf()
		var t := _mapa.terra(x, z)
		var mancha := smoothstep(-0.20, 0.20, _mapa._suave.get_noise_2d(x * 0.8 + 700.0, z * 0.8))
		if sorte > (t[TerrainGenerator.MATA] * 0.9 + t[TerrainGenerator.SERRA] * 0.25) * mancha + 0.02 or _mapa.ate_estrada(x, z) < 0.7 or not livre(x, z, 0.8):
			continue
		var h := _mapa.get_terrain_height(x, z)
		if h > MapaRelevo.NIVEL_AGUA + 0.4 and h < 50.0:
			_junta(fetos, Basis(Vector3.UP, giro).scaled(Vector3.ONE * tam), Vector3(x, h - 0.04, z) - c)
	return {"perto": perto_, "longe": longe, "fetos": fetos, "troncos": troncos, "pedras": _pedregal(k, r)}


## Rochas em família: uma grande com as lascas dela à volta. Só onde a rocha faria sentido, no pé e na
## crista das encostas, nas margens do rio e nos taludes dos diques; nunca em cima de um caminho.
## Cada uma: [variante, tamanho, base, posição, matéria do chão].
func _pedregal(k: Vector2i, r: RandomNumberGenerator) -> Array:
	var c := centro(k)
	var l := []
	for i in 36:
		var x := c.x + (i % 6 + r.randf() - 3.0) * LADO / 6.0
		var z := c.z + (i / 6 + r.randf() - 3.0) * LADO / 6.0
		var sorte := r.randf()
		var grande := r.randf()
		var e := 4.0
		var h := _mapa.get_terrain_height(x, z)
		var hx := _mapa.get_terrain_height(x + e, z)
		var hX := _mapa.get_terrain_height(x - e, z)
		var hz := _mapa.get_terrain_height(x, z + e)
		var hZ := _mapa.get_terrain_height(x, z - e)
		var normal := Vector3(hX - hx, 2.0 * e, hZ - hz).normalized()
		var inclina := 1.0 - normal.y
		var dobra := absf((hx + hX + hz + hZ) * 0.25 - h)
		var margem := 1.0 if absf(absf(x - _mapa.rio_x(z)) - 9.5) < 3.0 and z < 170.0 else 0.0
		var dique := 1.0 if z > 150.0 and z < 430.0 and absf(absf(x) - 6.8) < 1.3 else 0.0
		var chance := smoothstep(0.05, 0.24, inclina) * 0.34 + smoothstep(0.30, 1.0, dobra) * 0.40 + margem * 0.5 + dique * 0.6 + 0.03
		if sorte > chance or h > 44.0 or h < -7.0 or inclina > 0.55:
			continue
		var alvo := lerpf(0.5, 1.9, grande) if dique + margem > 0.0 else lerpf(0.6, 2.0 + 14.0 * inclina, grande * grande)
		var mae := _tamanho(alvo)
		var raio := TAMANHOS[mae]
		if _mapa.ate_estrada(x, z) < raio + 0.9 or not livre(x, z, raio + 0.4):
			continue
		_poe_pedra(l, r, c, x, h, z, mae, normal)
		var a := r.randf() * TAU
		for j in r.randi_range(2, 5):
			a += r.randf_range(0.7, 2.0)
			var d := raio * r.randf_range(0.85, 1.9)
			var qx := x + cos(a) * d
			var qz := z + sin(a) * d
			var filha := _tamanho(raio * r.randf_range(0.18, 0.55))
			if _mapa.ate_estrada(qx, qz) < TAMANHOS[filha] + 0.5 or not livre(qx, qz, TAMANHOS[filha]):
				continue
			_poe_pedra(l, r, c, qx, _mapa.get_terrain_height(qx, qz), qz, filha, normal)
	return l


func _poe_pedra(l: Array, r: RandomNumberGenerator, c: Vector3, x: float, h: float, z: float, tam: int, normal: Vector3) -> void:
	var cima := (Vector3.UP + normal * r.randf_range(0.3, 1.2) + Vector3(r.randf_range(-0.22, 0.22), 0, r.randf_range(-0.22, 0.22))).normalized()
	var lado := cima.cross(Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU)).normalized()
	var b := Basis(lado, cima, lado.cross(cima))
	var t := _mapa.materia(x, z, h, 0.0)
	l.append([r.randi() % PEDRAS, tam, b, Vector3(x, h - TAMANHOS[tam] * 0.06, z) - c, t])


static func _tamanho(raio: float) -> int:
	var i := 0
	while i < TAMANHOS.size() - 1 and TAMANHOS[i] < raio * 0.88:
		i += 1
	return i


## Todas as rochas do bloco numa malha só, com o material do chão: a pedra solta é da mesma pedra da encosta.
func _rochedo(pedras: Array, lod: int, chao: PackedVector3Array, lado_n: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u1 := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ind := PackedInt32Array()
	for q: Array in pedras:
		var tam: int = q[1]
		if tam < [0, 2, 5][lod]:
			continue
		var d: Array = _pedra[q[0]][0 if lod == 0 and tam > 2 else 1]
		var b: Basis = q[2]
		var o: Vector3 = q[3]
		var t: PackedFloat32Array = q[4]
		var raio := TAMANHOS[tam]
		if lod > 0:
			o.y = _no_grosso(chao, lado_n, o.x, o.z) - raio * 0.12
		var cor := Color(t[0], t[1], 1.0, t[3])
		var inicio := v.size()
		for p: Vector3 in d[Mesh.ARRAY_VERTEX]:
			v.append(o + b * p * raio)
			c.append(cor)
			u1.append(Vector2(0.5, clampf(0.35 + (p.y - 0.10) * 2.2, 0.35, 1.0)))
			u2.append(Vector2(0.0, t[5]))
		for p: Vector3 in d[Mesh.ARRAY_NORMAL]:
			n.append(b * p)
		for i: int in d[Mesh.ARRAY_INDEX]:
			ind.append(inicio + i)
	return [] if v.is_empty() else _listas(v, n, c, u1, u2, ind)


## Longe das bases e dos sítios reservados (casas, praças, muros, gente)?
func livre(x: float, z: float, folga: float) -> bool:
	return _mapa.livre(x, z, folga)


## Erva em quatro quartos do bloco. Vem por ordem: os primeiros tufos são os que se veem de mais longe,
## por isso basta desenhar menos deles para a erva rarear com a distância.
func _erva(k: Vector2i, h: PackedFloat32Array, co: PackedColorArray, u2: PackedVector2Array, no: PackedVector3Array) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(k) + 7
	var c := centro(k)
	var l := []
	for q in 4:
		var dados := PackedFloat32Array()
		var ox := (q % 2) * 16
		var oz := (q / 2) * 16
		for i in TUFOS:
			var u := ox + r.randf() * 16.0
			var v := oz + r.randf() * 16.0
			var a := mini(int(v + 0.5), 32) * 33 + mini(int(u + 0.5), 32)
			var sorte := r.randf()
			var giro := r.randf() * TAU
			var t := lerpf(0.55, 1.45, r.randf() * r.randf() + 0.15)
			var tom := r.randf()
			var cor := co[a]
			var normal := no[a]
			if u2[a].x > 0.34 + sorte * 0.4 or normal.y < 0.78 or cor.b > 0.55:
				continue
			var y := _na_malha(h, u, v)
			var cota := y - MapaRelevo.NIVEL_AGUA
			if cota < -0.35 or cota > 46.0:
				continue
			var tipo := 0.0
			var largo := 1.15
			var alto := 0.46
			if cor.r > 0.35 and cota < 1.5:
				if sorte > 0.42:
					continue
				tipo = 3.0
				largo = 0.62
				alto = 1.25
			elif cota < 0.05 or sorte > (cor.g + 0.03) * smoothstep(-0.55, 0.30, _mapa._suave.get_noise_2d((c.x + u * 2.0) * 7.0, (c.z + v * 2.0) * 7.0) + 0.25 * cor.g):
				continue
			else:
				# junto ao caminho e onde a erva rareia, os tufos são mais baixos
				t *= lerpf(0.42, 1.0, clampf((cor.g - sorte * 0.55) * 1.6, 0.0, 1.0) * (1.0 - smoothstep(0.02, 0.5, u2[a].x)))
				var seco := u2[a].y
				if seco > 0.55 + (tom - 0.5) * 0.5 and tom > 0.35:
					tipo = 2.0
					largo = 0.60
					alto = 0.98
				else:
					tipo = 1.0 if tom > 0.5 else 0.0
			var x := u * 2.0 - 32.0
			var z := v * 2.0 - 32.0
			if not _mapa.livre_de_erva(x + c.x, z + c.z):
				continue
			# o pé acompanha a encosta, a folha cresce a direito
			var gx := -normal.x / normal.y
			var gz := -normal.z / normal.y
			var ca := cos(giro) * largo * t
			var sa := sin(giro) * largo * t
			dados.append_array([ca, 0.0, -sa, x, gx * ca + gz * sa, alto * t, -gx * sa + gz * ca, y - 0.03, sa, 0.0, ca, z, tipo, 1.0 - float(i) / TUFOS, u2[a].y, tom])
		l.append(dados)
	return l


# ---------- Montagem (linha principal) ----------

func _monta(r: Dictionary) -> void:
	var k: Vector2i = r.k
	var b: Bloco = _blocos[k]
	var lod: int = r.lod
	b.a_caminho = false
	b.flora = r.flora
	if b.lod >= 0 and lod > b.lod and lod > b.quer:
		return # conta pedida antes de quem joga chegar aqui: tirava-lhe o chão de debaixo dos pés
	var antes := b.lod
	b.lod = lod
	b.d = r.d
	if b.chao == null:
		b.chao = MeshInstance3D.new()
		b.chao.position = centro(k)
		add_child(b.chao)
	_malha_do_chao(b, _vizinhanca(k))
	b.chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.alturas = r.h
	for v in VIZINHOS:
		if _blocos.has(k + v):
			_costura[k + v] = true
	if antes == lod:
		return
	for p in b.plantas:
		p.queue_free()
	b.plantas.clear()
	b.arvores.clear()
	b.ervas.clear()
	b.fetos = null
	if not (r.pedras as Array).is_empty():
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r.pedras)
		m.surface_set_material(0, MAT_CHAO)
		var n := MeshInstance3D.new()
		n.mesh = m
		_planta(b, n, lod == 0)
	_multidao(b, FloraCalcada.da("cartao"), r.longe, true, false)
	if lod == 0:
		for i in 4:
			var n := _multidao(b, FloraCalcada.da("arvore%d" % i), b.flora.perto[i], false, false)
			if n:
				b.arvores.append(n)
		# a sombra das árvores é um cartão virado para o sol: não custa a árvore toda outra vez
		var s := _multidao(b, FloraCalcada.da("sombra"), r.longe, true, true)
		if s:
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		b.fetos = _multidao(b, FloraCalcada.da("feto"), b.flora.fetos, false, false)
		for q in 4:
			var n := _multidao(b, FloraCalcada.da("tufo"), r.erva[q], true, false)
			if n:
				n.set_meta("meio", centro(k) + Vector3((q % 2) * 32.0 - 16.0, 0, (q / 2) * 32.0 - 16.0))
				b.ervas.append(n)
	_solido(b, k, lod == 0)


func _planta(b: Bloco, n: GeometryInstance3D, sombra: bool) -> void:
	n.position = b.chao.position
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	b.plantas.append(n)


func _multidao(b: Bloco, malha: Mesh, dados: PackedFloat32Array, conta: bool, sombra: bool) -> MultiMeshInstance3D:
	if dados.is_empty():
		return null
	var n := _multi(malha, dados, conta)
	_planta(b, n, sombra)
	return n


static func _multi(malha: Mesh, dados: PackedFloat32Array, conta := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = conta
	mm.mesh = malha
	mm.instance_count = dados.size() / (16 if conta else 12)
	mm.buffer = dados
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	return n


## Quanto mais grosso é cada vizinho: 1, 2, 4 ou 8 vezes, quatro lados num só número.
func _vizinhanca(k: Vector2i) -> int:
	var b: Bloco = _blocos[k]
	var c := 0
	for i in 4:
		var viz: Bloco = _blocos.get(k + VIZINHOS[i])
		var vezes := int(PASSOS[viz.lod] / PASSOS[b.lod]) if viz and viz.lod > b.lod else 1
		c |= vezes << (i * 4)
	return c


func _malha_do_chao(b: Bloco, cose: int) -> void:
	b.cose = cose
	var d: Array = b.d
	if cose != 0x1111:
		d = b.d.duplicate()
		var v: PackedVector3Array = (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var n: PackedVector3Array = (d[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		var lado_n := int(LADO / PASSOS[b.lod]) + 1
		for lado in 4:
			var vezes := (cose >> (lado * 4)) & 15
			if vezes < 2:
				continue
			for i in lado_n:
				var resto := i % vezes
				var a := _na_beira(lado, i, lado_n)
				if resto:
					var p := _na_beira(lado, i - resto, lado_n)
					var q := _na_beira(lado, i - resto + vezes, lado_n)
					var t := float(resto) / vezes
					v[a].y = lerpf(v[p].y, v[q].y, t)
					n[a] = n[p].lerp(n[q], t).normalized()
				var s := lado_n * lado_n + lado * lado_n + i
				v[s].y = v[a].y - SAIA[b.lod]
				n[s] = n[a]
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	m.surface_set_material(0, MAT_CHAO)
	b.chao.mesh = m
	if b.lod == 2:
		b.d = [] # o mais grosso nunca precisa de ser cosido


func _cose(quantos: int) -> void:
	for k: Vector2i in _costura.keys():
		_costura.erase(k)
		var b: Bloco = _blocos[k]
		if b.lod < 0 or b.lod > 1:
			continue
		var c := _vizinhanca(k)
		if c != b.cose:
			_malha_do_chao(b, c)
			quantos -= 1
			if quantos <= 0:
				return


## Só se desenha o que se vê: árvores inteiras e fetos perto, e da erva só os tufos que chegam até aqui.
func _rega() -> void:
	for k: Vector2i in _blocos:
		var b: Bloco = _blocos[k]
		if b.lod != 0:
			continue
		var d := _ate(k)
		for n in b.arvores:
			n.visible = d < _troca + 18.0
		if b.fetos:
			b.fetos.visible = d < _troca * 0.6 + 14.0
		for n in b.ervas:
			var m: Vector3 = n.get_meta("meio")
			var longe := Vector2(maxf(absf(m.x - _centro.x) - 16.0, 0.0), maxf(absf(m.z - _centro.z) - 16.0, 0.0)).length() - 8.0
			var parte := 1.0 - sqrt(clampf((longe / alcance_relva - 0.22) / 0.78, 0.0, 1.0))
			var total := n.multimesh.instance_count
			var conta := int(minf(parte, relva) * total)
			n.visible = conta > 0
			if n.multimesh.visible_instance_count != conta:
				n.multimesh.visible_instance_count = conta


func _amolece(b: Bloco) -> void:
	for c: RID in [b.corpo, b.troncos]:
		if c.is_valid():
			PhysicsServer3D.free_rid(c)
	b.corpo = RID()
	b.troncos = RID()
	b.forma = null


func _corpo(camadas: int, k: Vector2i) -> RID:
	var c := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(c, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_state(c, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, centro(k)))
	PhysicsServer3D.body_set_collision_layer(c, camadas)
	PhysicsServer3D.body_set_collision_mask(c, 0)
	return c


func _solido(b: Bloco, k: Vector2i, sim: bool) -> void:
	if not sim:
		_amolece(b)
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
	b.corpo = _corpo(1 | CAMADA_CAMARA, k)
	PhysicsServer3D.body_add_shape(b.corpo, b.forma.get_rid(), Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3.ZERO))
	for q: Array in b.flora.pedras:
		if int(q[1]) > 1:
			PhysicsServer3D.body_add_shape(b.corpo, _forma_da_pedra(q[0], q[1]).get_rid(), Transform3D(q[2], q[3]))
	PhysicsServer3D.body_set_space(b.corpo, get_world_3d().space)
	if not (b.flora.troncos as PackedVector3Array).is_empty():
		b.troncos = _corpo(1, k)
		for p: Vector3 in b.flora.troncos:
			PhysicsServer3D.body_add_shape(b.troncos, _tronco.get_rid(), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.3, 0)))
		PhysicsServer3D.body_set_space(b.troncos, get_world_3d().space)


func _forma_da_pedra(qual: int, tam: int) -> ConvexPolygonShape3D:
	var k := qual * 10 + tam
	if not _formas.has(k):
		var s := ConvexPolygonShape3D.new()
		var pontos := PackedVector3Array()
		for p: Vector3 in _pedra[qual][1][Mesh.ARRAY_VERTEX]:
			pontos.append(p * TAMANHOS[tam])
		s.points = pontos
		_formas[k] = s
	return _formas[k]


## Muda com o perfil do aparelho: quanta erva perto e até onde vão as plantas.
func muda_relva(quanta: float, alcance: float) -> void:
	relva = quanta
	alcance_relva = alcance
	perto = maxf(104.0, alcance + 12.0)
	medio = maxf(250.0, perto + 120.0)
	_troca = clampf(alcance * 0.45, 26.0, 76.0)
	FloraCalcada.troca(_troca)
	FloraCalcada.MAT_ERVA.set_shader_parameter("alcance", alcance)

class_name RelevoMundo
extends Node3D
## O chão: uma árvore de quadrados (128 m ao perto, 2 km ao longe), todos com a mesma malha de 32 x 32,
## e os corpos sólidos (chão, muros, pedras) só à volta de quem joga.

const CASA := 32.0
const RAIO_CORPOS := 74.0
const CAMADA_CAMARA := 1 << 15
const NIVEIS := 5 ## 128, 256, 512, 1024, 2048 m
const N := 32

var mapa: MapaMundo
var material: ShaderMaterial
var _malha: ArrayMesh
var _usados: Array[RID] = []
var _livres: Array[RID] = []
var _no_ar := {} ## Vector3i(nível, i, k) -> RID
var _alto := {} ## Vector3i -> Vector2 (mínimo, máximo)
var _corpos := {} ## Vector2i -> [corpo, formas]
var _fila: Array[Vector2i] = []
var _visto := Vector3(1e9, 0, 0)
var _pes := Vector2i(1 << 20, 0)
var _caixas := {} ## medida arredondada -> RID


func prepara(m: MapaMundo, mat: ShaderMaterial) -> void:
	mapa = m
	material = mat
	_malha = _grelha()
	_mede()
	for i in m.pontes.size():
		_ponte(m.pontes[i])


## Quadrado de 32 x 32 com saia; y é 0 em cima e 1 na saia.
static func _grelha() -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for k in N + 1:
		for i in N + 1:
			v.append(Vector3(i, 0, k))
	for k in N:
		for i in N:
			var o := k * (N + 1) + i
			ix.append_array([o, o + 1, o + N + 1, o + 1, o + N + 2, o + N + 1])
	for lado in 4:
		var o := v.size()
		for y in 2:
			for q in N + 1:
				match lado:
					0: v.append(Vector3(N - q, y, 0))
					1: v.append(Vector3(q, y, N))
					2: v.append(Vector3(0, y, q))
					3: v.append(Vector3(N, y, N - q))
		for q in N:
			ix.append_array([o + q, o + q + 1, o + N + 1 + q, o + q + 1, o + N + 2 + q, o + N + 1 + q])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return r


## Altura mínima e máxima de cada quadrado, para a câmara os poder deixar de fora.
func _mede() -> void:
	var h := mapa.d.alt
	for k in 48:
		for i in 48:
			var lo := 1e9
			var hi := -1e9
			for b in range(0, 33, 4):
				var o := (k * 32 + b) * MapaMundo.N + i * 32
				for a in range(0, 33, 4):
					var q := h[o + a]
					lo = minf(lo, q)
					hi = maxf(hi, q)
			_alto[Vector3i(0, i, k)] = Vector2(lo - 10.0, hi + 10.0)
	for n in range(1, NIVEIS):
		var l := 48 >> n if 48 >> n > 0 else 1
		for k in l:
			for i in l:
				var r := Vector2(1e9, -1e9)
				for q in 4:
					var f: Vector2 = _alto.get(Vector3i(n - 1, i * 2 + (q & 1), k * 2 + (q >> 1)), r)
					r = Vector2(minf(r.x, f.x), maxf(r.y, f.y))
				_alto[Vector3i(n, i, k)] = r


func olha(olho: Vector3) -> void:
	if olho.distance_squared_to(_visto) < 64.0:
		return
	_visto = olho
	var quer := {}
	for k in 3:
		for i in 3:
			_parte(Vector3i(NIVEIS - 1, i, k), olho, quer)
	for q: Vector3i in _no_ar.keys():
		if not quer.has(q):
			var r: RID = _no_ar[q]
			RenderingServer.instance_set_visible(r, false)
			_livres.append(r)
			_no_ar.erase(q)
	for q: Vector3i in quer:
		if not _no_ar.has(q):
			_no_ar[q] = _poe(q)


func _parte(q: Vector3i, olho: Vector3, quer: Dictionary) -> void:
	var l := 128.0 * (1 << q.x)
	var x := MapaMundo.X0 + q.y * l
	var z := MapaMundo.Z0 + q.z * l
	var dx := maxf(maxf(x - olho.x, olho.x - x - l), 0.0)
	var dz := maxf(maxf(z - olho.z, olho.z - z - l), 0.0)
	if q.x > 0 and dx * dx + dz * dz < (l * 0.95) * (l * 0.95):
		for f in 4:
			_parte(Vector3i(q.x - 1, q.y * 2 + (f & 1), q.z * 2 + (f >> 1)), olho, quer)
		return
	if q.y * (1 << q.x) < 48 and q.z * (1 << q.x) < 48:
		quer[q] = true


func _poe(q: Vector3i) -> RID:
	var r: RID
	if _livres.is_empty():
		r = RenderingServer.instance_create2(_malha.get_rid(), get_world_3d().scenario)
		RenderingServer.instance_geometry_set_material_override(r, material.get_rid())
		RenderingServer.instance_geometry_set_cast_shadows_setting(r, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		_usados.append(r)
	else:
		r = _livres.pop_back()
		RenderingServer.instance_set_visible(r, true)
	var e := 4.0 * (1 << q.x)
	var l := 128.0 * (1 << q.x)
	RenderingServer.instance_set_transform(r, Transform3D(Basis.from_scale(Vector3(e, 1, e)), Vector3(MapaMundo.X0 + q.y * l, 0, MapaMundo.Z0 + q.z * l)))
	var a: Vector2 = _alto.get(q, Vector2(-20, 280))
	RenderingServer.instance_set_custom_aabb(r, AABB(Vector3(0, a.x, 0), Vector3(N, a.y - a.x, N)))
	return r


func _exit_tree() -> void:
	for r in _usados:
		RenderingServer.free_rid(r)
	for k: Vector2i in _corpos:
		_solta(k)
	for r: RID in _caixas.values():
		PhysicsServer3D.free_rid(r)


# ---------- Corpos ----------

static func casa(p: Vector3) -> Vector2i:
	return Vector2i(int(floorf((p.x - MapaMundo.X0) / CASA)), int(floorf((p.z - MapaMundo.Z0) / CASA)))


## Põe corpos onde fizerem falta; `quantas` casas por chamada (0: todas).
func pisa(p: Vector3, quantas := 1) -> void:
	var c := casa(p)
	if c != _pes:
		_pes = c
		_fila.clear()
		var r := ceili(RAIO_CORPOS / CASA)
		for k in range(-r, r + 1):
			for i in range(-r, r + 1):
				var q := c + Vector2i(i, k)
				if Vector2(i, k).length() * CASA < RAIO_CORPOS and not _corpos.has(q) and q.x >= 0 and q.y >= 0 and q.x < 192 and q.y < 192:
					_fila.append(q)
		_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
		for q: Vector2i in _corpos.keys():
			if Vector2(q - c).length() * CASA > RAIO_CORPOS + CASA * 1.5:
				_solta(q)
				_corpos.erase(q)
	var n := _fila.size() if quantas == 0 else mini(quantas, _fila.size())
	for i in n:
		var q: Vector2i = _fila.pop_front()
		_corpos[q] = _corpo(q)


func firme(p: Vector3) -> bool:
	return _corpos.has(casa(p))


func _solta(q: Vector2i) -> void:
	for r: RID in _corpos[q]:
		PhysicsServer3D.free_rid(r)


func _novo_corpo(camada: int, f: RID = RID()) -> RID:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(b, camada)
	PhysicsServer3D.body_set_collision_mask(b, 0)
	if f.is_valid():
		PhysicsServer3D.body_add_shape(b, f)
	PhysicsServer3D.body_set_space(b, get_world_3d().space)
	PhysicsServer3D.body_attach_object_instance_id(b, get_instance_id())
	return b


func _corpo(q: Vector2i) -> Array:
	var x0 := MapaMundo.X0 + q.x * CASA
	var z0 := MapaMundo.Z0 + q.y * CASA
	var v := PackedVector3Array()
	var h := mapa.d.alt
	for k in 8:
		for i in 8:
			var o := (q.y * 8 + k) * MapaMundo.N + q.x * 8 + i
			var a := Vector3(x0 + i * 4.0, h[o], z0 + k * 4.0)
			var b := Vector3(a.x + 4.0, h[o + 1], a.z)
			var c := Vector3(a.x, h[o + MapaMundo.N], a.z + 4.0)
			var e := Vector3(b.x, h[o + MapaMundo.N + 1], c.z)
			v.append_array([a, b, c, b, e, c])
	var f := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(f, {"faces": v, "backface_collision": true})
	var r := [_novo_corpo(1 | CAMADA_CAMARA, f), f]
	var muros := RID()
	var baixos := RID()
	var n := q.y * 192 + q.x
	var l := mapa.d.caixas
	for i in range(mapa.d.caixas_em[n], mapa.d.caixas_em[n + 1]):
		var o := i * 7
		var a := Vector3(l[o], l[o + 2], l[o + 4])
		var b := Vector3(l[o + 1], l[o + 3], l[o + 5])
		var alvo := muros if l[o + 6] > 0.5 else baixos
		if not alvo.is_valid():
			alvo = _novo_corpo(1 | CAMADA_CAMARA if l[o + 6] > 0.5 else 1)
			r.append(alvo)
			if l[o + 6] > 0.5:
				muros = alvo
			else:
				baixos = alvo
		PhysicsServer3D.body_add_shape(alvo, _caixa((b - a) * 0.5), Transform3D(Basis.IDENTITY, (a + b) * 0.5))
	return r


## Caixas do mesmo tamanho (ao decímetro) partilham a forma.
func _caixa(meia: Vector3) -> RID:
	var k := Vector3i((meia * 20.0).round()).clamp(Vector3i.ONE, Vector3i.ONE * 9999)
	if not _caixas.has(k):
		var f := PhysicsServer3D.box_shape_create()
		PhysicsServer3D.shape_set_data(f, Vector3(k) / 20.0)
		_caixas[k] = f
	return _caixas[k]


func _ponte(p: Dictionary) -> void:
	var v := PackedVector3Array()
	var pts: Array = p.v
	var esq: Array[Vector3] = []
	var dir: Array[Vector3] = []
	for i in pts.size():
		var a := Vector3(pts[maxi(i - 1, 0)][0], 0, pts[maxi(i - 1, 0)][1])
		var b := Vector3(pts[mini(i + 1, pts.size() - 1)][0], 0, pts[mini(i + 1, pts.size() - 1)][1])
		var t := (b - a).normalized()
		var l := Vector3(-t.z, 0, t.x) * (float(p.l) + 0.3)
		var c := Vector3(pts[i][0], pts[i][2], pts[i][1])
		esq.append(c - l)
		dir.append(c + l)
	for i in range(1, pts.size()):
		v.append_array([esq[i - 1], dir[i - 1], esq[i], dir[i - 1], dir[i], esq[i]])
		# as guardas travam quem passa
		for s: Array in [esq, dir]:
			var a: Vector3 = s[i - 1]
			var b: Vector3 = s[i]
			var u := Vector3.UP * 1.1
			v.append_array([a, b, a + u, b, b + u, a + u])
	var c := StaticBody3D.new()
	c.collision_layer = 1
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(v)
	var f := CollisionShape3D.new()
	f.shape = s
	c.add_child(f)
	add_child(c)

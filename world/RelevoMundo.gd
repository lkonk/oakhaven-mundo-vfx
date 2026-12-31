class_name RelevoMundo
extends Node3D
## O chão: uma árvore de quadrados (128 m ao perto, 2 km ao longe), todos com a mesma malha de 32 x 32,
## e os corpos sólidos (chão, muros, pedras) só à volta de quem joga.

const CASA := 32.0
const RAIO_CORPOS := 74.0
const CAMADA_CAMARA := 1 << 15
const NIVEIS := 5 ## 128, 256, 512, 1024, 2048 m
const QUADROS := 32 ## quadrados de 128 m por lado do mundo
const N := TerrainGenerator.LADO
const PARTES_LADO := 2 ## casas de 32 m por lado de cada setor sólido

## Um setor de 64 x 64 m de mundo sólido.
class Setor:
	var muros := RID()
	var baixos := RID()
	var formas: Array[RID] = []
	var casas: Array[Vector2i] = []

var mapa: MapaMundo
var material: ShaderMaterial
var _malha: ArrayMesh
var _usados: Array[RID] = []
var _livres: Array[RID] = []
var _no_ar := {} ## Vector3i(nível, i, k) -> RID
var _alto := {} ## Vector3i -> Vector2 (mínimo, máximo)
var _setores := {} ## Vector2i -> Setor
var _feitas := {} ## casas de 32 m já sólidas
var _fila: Array[Vector2i] = []
var _visto := Vector3(1e9, 0, 0)
var _pes := Vector2i(1 << 20, 0)
var _caixas := {} ## medida arredondada -> RID


func prepara(m: MapaMundo, mat: ShaderMaterial) -> void:
	mapa = m
	material = mat
	_malha = TerrainGenerator.malha_de_desenho()
	_mede()
	for i in m.pontes.size():
		_ponte(m.pontes[i])


## Altura mínima e máxima de cada quadrado, para a câmara os poder deixar de fora.
func _mede() -> void:
	var h := mapa.d.alt
	for k in QUADROS:
		for i in QUADROS:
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
		var l := maxi(QUADROS >> n, 1)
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
	for k in 2:
		for i in 2:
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
	if q.y * (1 << q.x) < QUADROS and q.z * (1 << q.x) < QUADROS:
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
	for k: Vector2i in _setores.keys():
		_solta(k)
	for r: RID in _caixas.values():
		PhysicsServer3D.free_rid(r)


# ---------- Corpos ----------

## O pedaço de 32 m onde cai este ponto.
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
				if Vector2(i, k).length() * CASA < RAIO_CORPOS and not _feitas.has(q) and q.x >= 0 and q.y >= 0 and q.x < MapaMundo.CASAS and q.y < MapaMundo.CASAS:
					_fila.append(q)
		_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
		for s: Vector2i in _setores.keys():
			# um setor só sai inteiro, quando já nenhuma das suas casas faz falta
			var meio := Vector2(s * PARTES_LADO) + Vector2.ONE * (PARTES_LADO - 1) * 0.5
			if (meio - Vector2(c)).length() * CASA > RAIO_CORPOS + CASA * 2.5:
				_solta(s)
	var n := _fila.size() if quantas == 0 else mini(quantas, _fila.size())
	for i in n:
		_parte_solida(_fila.pop_front())


func firme(p: Vector3) -> bool:
	return _feitas.has(casa(p))


## Quantos corpos estáticos estão no espaço físico, e quantos setores.
func corpos_ativos() -> Vector2i:
	var n := 0
	for s: Setor in _setores.values():
		n += int(s.muros.is_valid()) + int(s.baixos.is_valid())
	return Vector2i(n, _setores.size())


func _solta(q: Vector2i) -> void:
	var s: Setor = _setores[q]
	for r: RID in [s.muros, s.baixos]:
		if r.is_valid():
			PhysicsServer3D.free_rid(r)
	for r in s.formas:
		PhysicsServer3D.free_rid(r)
	for c in s.casas:
		_feitas.erase(c)
	_setores.erase(q)


func _novo_corpo(camada: int) -> RID:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(b, camada)
	PhysicsServer3D.body_set_collision_mask(b, 0)
	PhysicsServer3D.body_set_space(b, get_world_3d().space)
	PhysicsServer3D.body_attach_object_instance_id(b, get_instance_id())
	return b


## Junta ao setor o chão e as caixas desta casa de 32 m. Um setor de 64 m tem no máximo dois corpos:
## chão e muros (param também a câmara), e as coisas baixas (só param quem anda).
func _parte_solida(q: Vector2i) -> void:
	var k := Vector2i(q.x / PARTES_LADO, q.y / PARTES_LADO)
	var s: Setor = _setores.get(k)
	if s == null:
		s = Setor.new()
		s.muros = _novo_corpo(1 | CAMADA_CAMARA)
		_setores[k] = s
	var f := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(f, {"faces": TerrainGenerator.faces_do_chao(mapa.d.alt, q), "backface_collision": true})
	PhysicsServer3D.body_add_shape(s.muros, f)
	s.formas.append(f)
	s.casas.append(q)
	_feitas[q] = true
	var n := q.y * MapaMundo.CASAS + q.x
	var l := mapa.d.caixas
	for i in range(mapa.d.caixas_em[n], mapa.d.caixas_em[n + 1]):
		var o := i * 7
		var a := Vector3(l[o], l[o + 2], l[o + 4])
		var b := Vector3(l[o + 1], l[o + 3], l[o + 5])
		if l[o + 6] <= 0.5 and not s.baixos.is_valid():
			s.baixos = _novo_corpo(1)
		PhysicsServer3D.body_add_shape(s.muros if l[o + 6] > 0.5 else s.baixos, _caixa((b - a) * 0.5), Transform3D(Basis.IDENTITY, (a + b) * 0.5))


## Caixas do mesmo tamanho (ao decímetro) partilham a forma.
func _caixa(meia: Vector3) -> RID:
	var k := Vector3i((meia * 20.0).round()).clamp(Vector3i.ONE, Vector3i.ONE * 9999)
	if not _caixas.has(k):
		var f := PhysicsServer3D.box_shape_create()
		PhysicsServer3D.shape_set_data(f, Vector3(k) / 20.0)
		_caixas[k] = f
	return _caixas[k]


func _ponte(p: Dictionary) -> void:
	var c := StaticBody3D.new()
	c.collision_layer = 1
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(TerrainGenerator.faces_da_ponte(p))
	var f := CollisionShape3D.new()
	f.shape = s
	c.add_child(f)
	add_child(c)

class_name TerrainGenerator
extends RefCounted
## Uma só grelha de alturas (`MapaMundo.d.alt`, um nó de 4 em 4 m) dá a malha que se vê e os triângulos que se pisam.
## Aqui fazem-se as duas coisas, com a mesma diagonal, para nunca haver um degrau entre elas.

const PASSO := 4.0
const LADO := 32 ## quadrados por lado da malha de desenho
const PARTE := 32.0 ## lado, em metros, de cada pedaço de chão sólido
const NOS := 8 ## quadrados de 4 m por lado do pedaço
const PARTES := 192


## Quadrado de 32 x 32 com saia; y é 0 em cima e 1 na saia. A altura entra no shader, lida da mesma grelha.
static func malha_de_desenho() -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for k in LADO + 1:
		for i in LADO + 1:
			v.append(Vector3(i, 0, k))
	for k in LADO:
		for i in LADO:
			var o := k * (LADO + 1) + i
			ix.append_array([o, o + 1, o + LADO + 1, o + 1, o + LADO + 2, o + LADO + 1])
	for lado in 4:
		var o := v.size()
		for y in 2:
			for q in LADO + 1:
				match lado:
					0: v.append(Vector3(LADO - q, y, 0))
					1: v.append(Vector3(q, y, LADO))
					2: v.append(Vector3(0, y, q))
					3: v.append(Vector3(LADO, y, LADO - q))
		for q in LADO:
			ix.append_array([o + q, o + q + 1, o + LADO + 1 + q, o + q + 1, o + LADO + 2 + q, o + LADO + 1 + q])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return r


## Os triângulos sólidos do pedaço `q` (32 x 32 m): os mesmos nós e a mesma diagonal da malha de perto.
static func faces_do_chao(alt: PackedFloat32Array, q: Vector2i) -> PackedVector3Array:
	var x0 := MapaMundo.X0 + q.x * PARTE
	var z0 := MapaMundo.Z0 + q.y * PARTE
	var v := PackedVector3Array()
	v.resize(NOS * NOS * 6)
	var n := 0
	for k in NOS:
		for i in NOS:
			var o := (q.y * NOS + k) * MapaMundo.N + q.x * NOS + i
			var a := Vector3(x0 + i * PASSO, alt[o], z0 + k * PASSO)
			var b := Vector3(a.x + PASSO, alt[o + 1], a.z)
			var c := Vector3(a.x, alt[o + MapaMundo.N], a.z + PASSO)
			var e := Vector3(b.x, alt[o + MapaMundo.N + 1], c.z)
			v[n] = a
			v[n + 1] = b
			v[n + 2] = c
			v[n + 3] = b
			v[n + 4] = e
			v[n + 5] = c
			n += 6
	return v


## Tabuleiro e guardas de uma ponte.
static func faces_da_ponte(p: Dictionary) -> PackedVector3Array:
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
	return v

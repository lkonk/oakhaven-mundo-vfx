extends RefCounted
## Peças simples que se juntam numa malha só: blocos, tornos, tubos, cascos e folhas.
## Cada vértice leva um tom (0 escuro, 1 cheio, 2 aceso) que `coze()` junta com a sombra de contacto e grava em UV.x; UV.y é a altura, de 0 a 1.

var v := PackedVector3Array()
var n := PackedVector3Array()
var tom := PackedFloat32Array()
var ind := PackedInt32Array()
## Onde se está a esculpir: as peças novas entram por aqui.
var x := Transform3D.IDENTITY


## Superfície por função f(u, v). `liso` partilha normais; sem ele cada face é plana. A frente fica virada para fora da peça.
func pano(nu: int, nv: int, f: Callable, cor: Variant = 0.8, liso := true, salta := Callable(), fora := true) -> void:
	var p := PackedVector3Array()
	var t := PackedFloat32Array()
	var meio := Vector3.ZERO
	for j in nv + 1:
		for i in nu + 1:
			var q: Vector3 = f.call(float(i) / nu, float(j) / nv)
			p.append(q)
			meio += q
			t.append(cor.call(float(i) / nu, float(j) / nv) if cor is Callable else float(cor))
	meio /= p.size()
	var tri := PackedInt32Array()
	for j in nv:
		for i in nu:
			if salta.is_valid() and salta.call(i, j):
				continue
			var a := j * (nu + 1) + i
			tri.append_array([a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2])
	if fora:
		var s := 0.0
		for k in range(0, tri.size(), 3):
			s += (p[tri[k + 2]] - p[tri[k]]).cross(p[tri[k + 1]] - p[tri[k]]).dot(p[tri[k]] - meio)
		if s < 0.0:
			for k in range(0, tri.size(), 3):
				var q := tri[k + 1]
				tri[k + 1] = tri[k + 2]
				tri[k + 2] = q
	_mete(p, t, tri, liso)


func _mete(p: PackedVector3Array, t: PackedFloat32Array, tri: PackedInt32Array, liso: bool) -> void:
	var troca := x.basis.determinant() < 0.0
	if not liso:
		for k in range(0, tri.size(), 3):
			var a := x * p[tri[k]]
			var b := x * p[tri[k + (2 if troca else 1)]]
			var c := x * p[tri[k + (1 if troca else 2)]]
			var m := (c - a).cross(b - a).normalized()
			if m == Vector3.ZERO:
				continue
			for q: Vector3 in [a, b, c]:
				ind.append(v.size())
				v.append(q)
				n.append(m)
			tom.append_array([t[tri[k]], t[tri[k + (2 if troca else 1)]], t[tri[k + (1 if troca else 2)]]])
		return
	var base := v.size()
	var soma := PackedVector3Array()
	soma.resize(p.size())
	for k in range(0, tri.size(), 3):
		var a := tri[k]
		var b := tri[k + (2 if troca else 1)]
		var c := tri[k + (1 if troca else 2)]
		var m := (x * p[c] - x * p[a]).cross(x * p[b] - x * p[a])
		for q: int in [a, b, c]:
			soma[q] += m
			ind.append(base + q)
	# fechos de tubo: pontos no mesmo sítio partilham a normal
	var junto := {}
	for i in p.size():
		var c := Vector3i((p[i] * 2000.0).round())
		junto[c] = junto.get(c, Vector3.ZERO) + soma[i]
	for i in p.size():
		v.append(x * p[i])
		n.append((junto[Vector3i((p[i] * 2000.0).round())] as Vector3).normalized())
		tom.append(t[i])


## Bloco com o topo encolhido por `afila` (x, z). `b` roda-o; `torto` desarruma os cantos.
func bloco(c: Vector3, m: Vector3, cor := 0.8, b := Basis.IDENTITY, afila := Vector2.ONE, torto := 0.0) -> void:
	var p := PackedVector3Array()
	for y: float in [-1.0, 1.0]:
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var e := Vector2(s.x * m.x, s.y * m.z) * (afila if y > 0.0 else Vector2.ONE)
			var q := Vector3(e.x, y * m.y, e.y)
			if torto > 0.0:
				q += Vector3(acaso(q + c, 1.0), acaso(q + c, 2.0), acaso(q + c, 3.0)) * torto
			p.append(c + b * q)
	var t := PackedFloat32Array()
	t.resize(8)
	t.fill(cor)
	_mete(p, t, PackedInt32Array([0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6, 3, 0, 4, 3, 4, 7, 4, 5, 6, 4, 6, 7, 3, 2, 1, 3, 1, 0]), false)


## Perfil [(raio, altura)] rodado em Y.
func torno(perfil: Array, lados: int, cor: Variant = 0.8, liso := true, c := Vector3.ZERO) -> void:
	var m := perfil.size() - 1
	pano(lados, m, func(u: float, w: float) -> Vector3:
		var q: Vector2 = perfil[roundi(w * m)]
		return c + Vector3(cos(u * TAU) * q.x, q.y, sin(u * TAU) * q.x), cor, liso)


## Tubo por uma curva que passa nos pontos, com raio em cada um.
func tubo(pontos: Array, raios: Array, lados: int, cor: Variant = 0.8, por := 3, liso := true) -> void:
	var c := Curve3D.new()
	for i in pontos.size():
		var t: Vector3 = (pontos[mini(i + 1, pontos.size() - 1)] - pontos[maxi(i - 1, 0)]) / 6.0
		c.add_point(pontos[i], -t, t)
	var m := (pontos.size() - 1) * por
	var ref := Vector3(0, 0, 1)
	var geral: Vector3 = (pontos[-1] - pontos[0]).normalized()
	if absf(geral.z) > 0.8:
		ref = Vector3.UP
	pano(lados, m, func(u: float, w: float) -> Vector3:
		var k := w * (pontos.size() - 1)
		var i := mini(int(k), pontos.size() - 2)
		var o := c.sample(i, k - i)
		var d := (c.sample(i, minf(k - i + 0.04, 1.0)) - c.sample(i, maxf(k - i - 0.04, 0.0))).normalized()
		var e := d.cross(ref).normalized()
		var g := d.cross(e)
		return o + (e * cos(u * TAU) + g * sin(u * TAU)) * lerpf(raios[i], raios[i + 1], k - i), cor, liso)


## Corpo por cortes ao longo de Z: cada corte é [centro, meia largura, altura para cima, altura para baixo].
func casco(cortes: Array, lados: int, cor: Variant = 0.8, por := 3, liso := true, quadra := 1.0) -> void:
	var m := (cortes.size() - 1) * por
	pano(lados, m, func(u: float, w: float) -> Vector3:
		var k := w * (cortes.size() - 1)
		var i := mini(int(k), cortes.size() - 2)
		var f := k - i
		var a: Array = cortes[maxi(i - 1, 0)]
		var b: Array = cortes[i]
		var c: Array = cortes[i + 1]
		var d: Array = cortes[mini(i + 2, cortes.size() - 1)]
		var o := (b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], f)
		var r := []
		for q in 3:
			r.append(maxf(cubic_interpolate(b[q + 1], c[q + 1], a[q + 1], d[q + 1], f), 0.0))
		var g := u * TAU
		var cx := signf(cos(g)) * pow(absf(cos(g)), quadra)
		var cy := signf(sin(g)) * pow(absf(sin(g)), quadra)
		return o + Vector3(cx * r[0], cy * (r[1] if cy > 0.0 else r[2]), 0), cor, liso)


## Espigão: base larga em `a`, ponta em `b`.
func espigao(a: Vector3, b: Vector3, r: float, cor := 0.9, lados := 5, curva := Vector3.ZERO) -> void:
	tubo([a, a.lerp(b, 0.5) + curva, b], [r, r * 0.62, r * 0.04], lados, cor, 2)


## Folha de duas faces (pena, barbatana): do pé `a` à ponta `b`, meia largura `l`, normal `cima`, com queda `cai`.
func folha(a: Vector3, b: Vector3, l: float, cima: Vector3, cor: Variant = 0.8, cai := 0.0, ponta := 0.55, nv := 5) -> void:
	var d := b - a
	var lado := d.cross(cima).normalized() * l
	pano(2, nv, func(u: float, w: float) -> Vector3:
		var g := minf(w / 0.16, 1.0) * (1.0 if w < ponta else sqrt(maxf(1.0 - pow((w - ponta) / (1.0 - ponta), 2.0), 0.0)))
		return a + d * w + lado * (u * 2.0 - 1.0) * maxf(g, 0.02) + cima * ((1.0 - absf(u * 2.0 - 1.0)) * l * 0.30 - cai * w * w), cor, true, Callable(), false)


## Número certo entre -1 e 1 para um sítio.
static func acaso(p: Vector3, s := 1.0) -> float:
	return fposmod(sin(p.x * 12.9898 * s + p.y * 78.233 + p.z * 37.719) * 43758.5453, 2.0) - 1.0


## Junta outra malha já feita, com o seu tom.
func junta(p: PackedVector3Array, t: PackedFloat32Array, tri: PackedInt32Array) -> void:
	_mete(p, t, tri, true)


## Sombra de contacto por raios e UV; devolve a malha pronta.
func coze(sombra := 0.75, longe := 0.0, raios := 18) -> ArrayMesh:
	var caixa := AABB(v[0], Vector3.ZERO)
	for q in v:
		caixa = caixa.expand(q)
	var alcance := longe if longe > 0.0 else caixa.get_longest_axis_size() * 0.18
	var faces := PackedVector3Array()
	for i in ind:
		faces.append(v[i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	var uv := PackedVector2Array()
	var feito := {}
	for i in v.size():
		var chave := [Vector3i((v[i] * 500.0).round()), Vector3i((n[i] * 6.0).round())]
		if not feito.has(chave):
			var e := n[i].cross(Vector3(0.31, 0.72, 0.62)).normalized()
			var g := n[i].cross(e)
			var tapado := 0.0
			for k in raios:
				var c := sqrt((k + 0.5) / raios)
				var a := k * 2.39996
				var d := (n[i] * sqrt(1.0 - c * c * 0.92) + (e * cos(a) + g * sin(a)) * c).normalized()
				var bate: Dictionary = tm.intersect_ray(v[i] + n[i] * alcance * 0.02, d)
				if not bate.is_empty():
					tapado += 1.0 - clampf((bate.position as Vector3).distance_to(v[i]) / alcance, 0.0, 1.0)
			feito[chave] = 1.0 - sombra * tapado / raios
		var luz: float = feito[chave]
		uv.append(Vector2(tom[i] * luz if tom[i] < 1.5 else tom[i], (v[i].y - caixa.position.y) / maxf(caixa.size.y, 0.001)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

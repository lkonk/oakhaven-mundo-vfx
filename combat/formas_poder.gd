class_name FormasPoder
extends RefCounted
## As malhas dos poderes, feitas por conta uma só vez. Pivô na base, frente em -Z, tamanho de 1 m salvo nota.
## Todas com o mesmo formato (posição, normal, uv): a placa só compila cada matéria uma vez.

## Aparições esculpidas por ferramentas/poderes/vultos.gd: trazem o tom e a sombra na própria malha.
const VULTOS: Array[String] = ["proa", "vela", "leviata_cabeca", "leviata_corpo", "leviata_cauda", "corvo", "corvo_asa", "corvo_asa_e", "manopla", "farol", "feixe", "cadafalso", "lamina", "pendulo", "arco_se", "grade", "lanterna", "carneiro", "ancora", "elo", "andorinha", "vagalhao", "gelo"]
## Bichos a galope, uma malha por pose: pede-se `nome` com `quadros` e o VfxRig3D vai trocando.
const GALOPES: Array[String] = ["cavalo", "loba"]
const QUADROS := 8

static var _livro := {}


static func da(nome: String) -> Mesh:
	if not _livro.has(nome):
		_livro[nome] = _faz(nome)
	return _livro[nome]


static func todas() -> Array[String]:
	var l: Array[String] = ["petala", "chama", "crescente", "cristal", "cristal_b", "espinho", "costela", "bola", "anel", "coluna", "onda", "asa", "helice", "engrenagem", "olho", "iris", "espada", "mao", "serpe", "lanca", "cogumelo", "sino", "guerreiro", "cortina", "parapeito", "gota", "laje", "calice", "malho", "vaso", "rede"]
	l.append_array(VULTOS)
	for g in GALOPES:
		l.append_array(galope(g))
	return l


static func galope(nome: String) -> Array[String]:
	var l: Array[String] = []
	for q in QUADROS:
		l.append("%s_%d" % [nome, q])
	return l


## Veio de vultos.gd? Então pinta-se pelo tom que traz.
static func esculpida(nome: String) -> bool:
	return nome in VULTOS or nome in GALOPES


static func solta() -> void:
	_livro.clear()


static func _faz(n: String) -> Mesh:
	match n:
		"petala": # folha larga, curvada para fora
			return VfxForja.superficie(6, 8, func(u: float, v: float) -> Vector3:
				var l := sin(pow(v, 0.7) * PI) * 0.26
				return Vector3((u - 0.5) * 2.0 * l, v, -v * v * 0.35 + absf(u - 0.5) * l * 0.7))
		"chama": # língua torcida
			return VfxForja.superficie(8, 10, func(u: float, v: float) -> Vector3:
				var r := 0.20 * pow(1.0 - v, 0.75) * (0.6 + 0.9 * sin(minf(v * 2.4 + 0.35, PI)))
				var a := u * TAU + v * 1.6
				return Vector3(cos(a) * r + sin(v * 4.0) * 0.07 * v, v, sin(a) * r * 0.8))
		"crescente":
			return VfxForja.crescente(1.0, 0.34, 2.4)
		"cristal":
			return _cristal(7)
		"cristal_b":
			return _cristal(31)
		"espinho":
			return _corno([Vector3(0, -0.15, 0), Vector3(0.03, 0.3, 0), Vector3(-0.03, 0.65, -0.06), Vector3(0, 1.0, -0.2)], [0.13, 0.11, 0.065, 0.004], 6)
		"costela": # osso que se dobra sobre quem está à frente
			return _corno([Vector3(0, -0.2, 0.05), Vector3(0, 0.25, 0.16), Vector3(0, 0.62, 0.10), Vector3(0, 0.90, -0.14), Vector3(0, 0.98, -0.46)], [0.075, 0.062, 0.055, 0.042, 0.005], 7)
		"bola":
			return VfxForja.superficie(18, 10, func(u: float, v: float) -> Vector3:
				return Vector3(cos(u * TAU) * sin(v * PI), -cos(v * PI), sin(u * TAU) * sin(v * PI)))
		"anel": # frente de choque: saia que abre
			return VfxForja.superficie(40, 4, func(u: float, v: float) -> Vector3:
				var r := 1.0 - 0.16 * pow(v, 0.6)
				return Vector3(cos(u * TAU) * r, v * (0.55 + 0.45 * sin(u * TAU * 7.0) * v), sin(u * TAU) * r))
		"coluna":
			return VfxForja.tubo(func(v: float) -> float: return 1.0 - 0.35 * v + 0.35 * pow(1.0 - v, 5.0), 1.0, 20, 8)
		"onda": # crista que rebenta para -Z, largura 2, altura 1
			return VfxForja.superficie(18, 10, func(u: float, v: float) -> Vector3:
				var c := 1.0 - pow(absf(u * 2.0 - 1.0), 2.6)
				var y := sin(minf(v * 1.35, 1.0) * PI * 0.5) - maxf(v - 0.74, 0.0) * 0.9
				var z := 0.55 * (1.0 - v) - 0.55 * pow(v, 2.2)
				return Vector3((u * 2.0 - 1.0), y * (0.25 + 0.75 * c), z * (0.4 + 0.6 * c) + (1.0 - c) * 0.35))
		"asa": # leque de remiges, para +X
			return _asa()
		"helice":
			return VfxForja.superficie(40, 2, func(u: float, v: float) -> Vector3:
				var a := u * TAU * 1.6
				var r := lerpf(1.0, 0.45, u)
				return Vector3(cos(a) * r, u + (v - 0.5) * 0.26 * sin(u * PI), sin(a) * r))
		"engrenagem":
			return _engrenagem()
		"olho": # pálpebra em amêndoa, deitada, largura 2
			return VfxForja.superficie(44, 5, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var x := cos(a)
				var z := signf(sin(a)) * pow(absf(sin(a)), 1.25) * 0.52
				var w := lerpf(1.0, 0.80, v)
				return Vector3(x * lerpf(1.0, 0.9, v), sin(v * PI) * 0.06, z * w))
		"iris":
			return VfxForja.superficie(28, 5, func(u: float, v: float) -> Vector3:
				var r := lerpf(0.42, 0.12, v)
				return Vector3(cos(u * TAU) * r, -sin(v * PI) * 0.05, sin(u * TAU) * r))
		"espada": # ponta em baixo, no chão; punho em cima; 1 de altura
			return _espada()
		"mao":
			return _mao()
		"serpe":
			return _serpe()
		"lanca": # ponta em baixo
			return _junta([_torno([Vector2(0.0, 0.0), Vector2(0.030, 0.10), Vector2(0.045, 0.17), Vector2(0.012, 0.24)], 4), _torno([Vector2(0.013, 0.22), Vector2(0.015, 0.6), Vector2(0.011, 1.0), Vector2(0.0, 1.01)], 6)])
		"malho":
			return _malho()
		"vaso":
			return _torno([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.30, 0.22), Vector2(0.32, 0.42), Vector2(0.20, 0.62), Vector2(0.10, 0.72), Vector2(0.10, 0.84), Vector2(0.16, 0.90), Vector2(0.0, 0.90)], 11)
		"rede":
			return _rede()
		"cogumelo":
			return _junta([_torno([Vector2(0.10, -0.05), Vector2(0.065, 0.25), Vector2(0.055, 0.62), Vector2(0.09, 0.70)], 9), _torno([Vector2(0.05, 0.66), Vector2(0.30, 0.60), Vector2(0.38, 0.66), Vector2(0.33, 0.80), Vector2(0.18, 0.95), Vector2(0.0, 1.0)], 14)])
		"sino":
			return _torno([Vector2(0.50, 0.0), Vector2(0.52, 0.04), Vector2(0.43, 0.14), Vector2(0.33, 0.40), Vector2(0.29, 0.68), Vector2(0.24, 0.80), Vector2(0.10, 0.87), Vector2(0.06, 0.90), Vector2(0.09, 0.96), Vector2(0.0, 1.0)], 22)
		"guerreiro": # vulto de legionário: manto, elmo, escudo e lança
			var corpo := _torno([Vector2(0.24, 0.0), Vector2(0.20, 0.30), Vector2(0.17, 0.52), Vector2(0.23, 0.70), Vector2(0.20, 0.78), Vector2(0.07, 0.81), Vector2(0.105, 0.87), Vector2(0.10, 0.95), Vector2(0.0, 1.03)], 10)
			var escudo := VfxForja.superficie(5, 6, func(u: float, v: float) -> Vector3:
				var l := 0.17 * (1.0 if v > 0.45 else smoothstep(0.0, 0.45, v))
				return Vector3(-0.17 + (u - 0.5) * 2.0 * l, 0.28 + v * 0.40, -0.23 - cos((u - 0.5) * PI) * 0.05))
			var haste := _corno([Vector3(0.22, 0.62, 0.45), Vector3(0.22, 0.60, -0.2), Vector3(0.21, 0.58, -0.75), Vector3(0.21, 0.57, -0.98)], [0.013, 0.013, 0.026, 0.001], 5)
			return _junta([corpo, escudo, haste])
		"cortina": # véu ondulado: largura 2, altura 1
			return VfxForja.superficie(32, 8, func(u: float, v: float) -> Vector3:
				return Vector3(u * 2.0 - 1.0, v, sin(u * TAU * 2.0) * 0.07 * (0.4 + v)))
		"parapeito":
			return _parapeito()
		"gota":
			return _torno([Vector2(0.0, 0.0), Vector2(0.10, 0.10), Vector2(0.13, 0.25), Vector2(0.09, 0.5), Vector2(0.03, 0.8), Vector2(0.0, 1.0)], 8)
		"laje": # placa de chão arrancada
			return _laje()
		"calice":
			return _torno([Vector2(0.24, 0.0), Vector2(0.22, 0.05), Vector2(0.06, 0.12), Vector2(0.05, 0.40), Vector2(0.09, 0.45), Vector2(0.27, 0.58), Vector2(0.36, 0.78), Vector2(0.38, 1.0), Vector2(0.33, 1.0), Vector2(0.28, 0.76), Vector2(0.0, 0.62)], 18)
	var ficheiro := "res://assets/vultos/%s.res" % n
	if ResourceLoader.exists(ficheiro):
		return load(ficheiro)
	push_error("FormasPoder: não sei fazer '%s'" % n)
	return BoxMesh.new()


# ---------- Ferramentas ----------

## Perfil (raio, altura) rodado.
static func _torno(perfil: Array, lados: int) -> ArrayMesh:
	var n := perfil.size() - 1
	return VfxForja.superficie(lados, n, func(u: float, v: float) -> Vector3:
		var q: Vector2 = perfil[roundi(v * n)]
		return Vector3(cos(u * TAU) * q.x, q.y, sin(u * TAU) * q.x))


## Tubo ao longo de pontos, com raio em cada um.
static func _corno(pontos: Array, raios: Array, lados: int, por := 3) -> ArrayMesh:
	var n := (pontos.size() - 1) * por
	var c := Curve3D.new()
	for i in pontos.size():
		var a: Vector3 = pontos[maxi(i - 1, 0)]
		var b: Vector3 = pontos[mini(i + 1, pontos.size() - 1)]
		var t := (b - a) / 6.0
		c.add_point(pontos[i], -t, t)
	return VfxForja.superficie(lados, n, func(u: float, v: float) -> Vector3:
		var k := v * (pontos.size() - 1)
		var i := mini(int(k), pontos.size() - 2)
		var o := c.sample(i, k - i)
		var o2 := c.sample(i, minf(k - i + 0.05, 1.0)) if k - i < 0.94 else o + (o - c.sample(i, k - i - 0.05))
		var d := (o2 - o).normalized()
		var x := d.cross(Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3.UP).normalized()
		var y := d.cross(x)
		var r := lerpf(raios[i], raios[i + 1], k - i)
		return o + (x * cos(u * TAU) + y * sin(u * TAU)) * r)


static func _junta(malhas: Array) -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	for m: ArrayMesh in malhas:
		var a := m.surface_get_arrays(0)
		var b := p.size()
		p.append_array(a[Mesh.ARRAY_VERTEX])
		n.append_array(a[Mesh.ARRAY_NORMAL])
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		for i: int in a[Mesh.ARRAY_INDEX]:
			ind.append(b + i)
	return VfxForja._malha(p, n, uv, PackedColorArray(), ind)


## Faces planas: cada triângulo com a sua normal.
static func _facetas(tri: PackedVector3Array) -> ArrayMesh:
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	for k in range(0, tri.size(), 3):
		var q := (tri[k + 2] - tri[k]).cross(tri[k + 1] - tri[k]).normalized()
		for i in 3:
			n.append(q)
			uv.append(Vector2(tri[k + i].x + tri[k + i].z, clampf(tri[k + i].y, 0.0, 1.0)))
			ind.append(k + i)
	return VfxForja._malha(tri, n, uv, PackedColorArray(), ind)


static func _bloco(tri: PackedVector3Array, a: Array) -> void:
	# a: oito cantos, base e topo no sentido dos ponteiros visto de cima
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]:
		tri.append_array([a[f[0]], a[f[1]], a[f[2]], a[f[0]], a[f[2]], a[f[3]]])


static func _cristal(semente: int) -> ArrayMesh:
	var m := VfxForja.cristal(semente)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	return _facetas(v)


static func _asa() -> ArrayMesh:
	var l := []
	for i in 9:
		var k := i / 8.0
		var g := lerpf(1.25, -0.55, k) # da remige de cima à de baixo
		var alto := lerpf(1.0, 0.55, k)
		var raiz := Vector3(0.10 + 0.32 * sin(k * PI * 0.8), 0.18 * (1.0 - k), 0.03 * i)
		l.append(VfxForja.superficie(3, 7, func(u: float, v: float) -> Vector3:
			var c := sin(pow(v, 0.8) * PI * 0.94 + 0.06) * 0.085
			var d := Vector3(cos(g - v * 0.35), sin(g - v * 0.35), 0)
			return raiz + d * v * alto + Vector3(-d.y, d.x, 0) * (u - 0.5) * 2.0 * c + Vector3(0, 0, v * v * 0.28)))
	return _junta(l)


static func _engrenagem() -> ArrayMesh:
	var tri := PackedVector3Array()
	var n := 14
	for i in n * 2:
		var a0 := TAU * i / (n * 2)
		var a1 := TAU * (i + 1) / (n * 2)
		var r := 1.0 if i % 2 == 0 else 0.84
		var q := func(a: float, rr: float, y: float) -> Vector3: return Vector3(cos(a) * rr, y, sin(a) * rr)
		_bloco(tri, [q.call(a0, 0.62, -0.05), q.call(a1, 0.62, -0.05), q.call(a1, r, -0.05), q.call(a0, r, -0.05), q.call(a0, 0.62, 0.05), q.call(a1, 0.62, 0.05), q.call(a1, r, 0.05), q.call(a0, r, 0.05)])
	for i in 5: # raios
		var b := Basis(Vector3.UP, TAU * i / 5.0)
		var c := []
		for y: float in [-0.03, 0.03]:
			for s: Vector2 in [Vector2(-0.05, 0.1), Vector2(0.05, 0.1), Vector2(0.07, 0.64), Vector2(-0.07, 0.64)]:
				c.append(b * Vector3(s.x, y, s.y))
		_bloco(tri, c)
	return _facetas(tri)


static func _espada() -> ArrayMesh:
	var tri := PackedVector3Array()
	var l := 0.075
	var g := 0.022
	# lâmina em losango, a afinar para a ponta
	var niveis := [[0.0, 0.0], [0.10, 0.75], [0.62, 1.0]]
	for i in 2:
		var a: Array = niveis[i]
		var b: Array = niveis[i + 1]
		for s in 4:
			var d0: Vector3 = [Vector3(l, 0, 0), Vector3(0, 0, g), Vector3(-l, 0, 0), Vector3(0, 0, -g)][s]
			var d1: Vector3 = [Vector3(l, 0, 0), Vector3(0, 0, g), Vector3(-l, 0, 0), Vector3(0, 0, -g)][(s + 1) % 4]
			var y0 := Vector3(0, a[0], 0)
			var y1 := Vector3(0, b[0], 0)
			tri.append_array([y0 + d0 * a[1], y1 + d1 * b[1], y1 + d0 * b[1], y0 + d0 * a[1], y0 + d1 * a[1], y1 + d1 * b[1]])
	var caixa := func(c: Vector3, m: Vector3) -> void:
		var p := []
		for y: float in [-1.0, 1.0]:
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(c + Vector3(s.x * m.x, y * m.y, s.y * m.z))
		_bloco(tri, p)
	caixa.call(Vector3(0, 0.64, 0), Vector3(0.20, 0.022, 0.034))
	caixa.call(Vector3(0.19, 0.625, 0), Vector3(0.022, 0.04, 0.036))
	caixa.call(Vector3(-0.19, 0.625, 0), Vector3(0.022, 0.04, 0.036))
	caixa.call(Vector3(0, 0.80, 0), Vector3(0.020, 0.15, 0.020))
	caixa.call(Vector3(0, 0.965, 0), Vector3(0.042, 0.035, 0.036))
	return _facetas(tri)


## Mão que sai do chão, a fechar para -Z.
static func _mao() -> ArrayMesh:
	var l := [_corno([Vector3(0, -0.25, 0.05), Vector3(0, 0.12, 0.03), Vector3(0, 0.40, 0), Vector3(0, 0.55, 0)], [0.055, 0.050, 0.075, 0.085], 7)]
	for i in 4:
		var x := (i - 1.5) * 0.052
		var alto := [0.86, 0.96, 0.93, 0.82][i] as float
		l.append(_corno([Vector3(x * 0.9, 0.50, 0), Vector3(x * 1.4, lerpf(0.55, alto, 0.5), 0.03), Vector3(x * 1.9, alto, -0.02), Vector3(x * 1.8, alto + 0.03, -0.13)], [0.030, 0.025, 0.020, 0.007], 5, 2))
	l.append(_corno([Vector3(0.05, 0.40, 0), Vector3(0.15, 0.52, -0.03), Vector3(0.17, 0.62, -0.12)], [0.032, 0.025, 0.008], 5, 2))
	return _junta(l)


## Serpente erguida, cabeça em cima virada a -Z.
static func _serpe() -> ArrayMesh:
	var corpo := _corno([Vector3(0, -0.2, 0.1), Vector3(0, 0.25, 0.02), Vector3(0, 0.62, 0.12), Vector3(0, 0.88, 0.04), Vector3(0, 0.95, -0.10)], [0.085, 0.082, 0.065, 0.048, 0.055], 9, 4)
	var cabeca := _corno([Vector3(0, 0.95, -0.08), Vector3(0, 0.965, -0.16), Vector3(0, 0.94, -0.26), Vector3(0, 0.91, -0.34)], [0.055, 0.078, 0.052, 0.012], 8, 2)
	var maxila := _corno([Vector3(0, 0.91, -0.12), Vector3(0, 0.86, -0.20), Vector3(0, 0.80, -0.29)], [0.05, 0.042, 0.008], 6, 2)
	var capelo := VfxForja.superficie(8, 6, func(u: float, v: float) -> Vector3:
		var l2 := sin(v * PI) * 0.17
		return Vector3((u - 0.5) * 2.0 * l2, 0.55 + v * 0.38, 0.13 - absf(u - 0.5) * 0.18 - v * 0.05))
	return _junta([corpo, cabeca, maxila, capelo])


## Troço de muro de gelo: largura 1, altura 1, com ameias partidas.
static func _parapeito() -> ArrayMesh:
	var tri := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var n := 5
	for i in n:
		var x0 := -0.5 + float(i) / n
		var x1 := x0 + 1.0 / n + 0.02
		var topo := rng.randf_range(0.74, 1.0) if i % 2 == 0 else rng.randf_range(0.55, 0.70)
		var f := rng.randf_range(0.42, 0.55)
		var j := func(q: float) -> float: return rng.randf_range(-q, q)
		_bloco(tri, [Vector3(x0, -0.2, -f), Vector3(x1, -0.2, -f), Vector3(x1, -0.2, f), Vector3(x0, -0.2, f), Vector3(x0 + 0.02 + j.call(0.02), topo + j.call(0.07), -f * 0.62), Vector3(x1 - 0.03 + j.call(0.02), topo + j.call(0.07), -f * 0.62), Vector3(x1 - 0.03, topo + j.call(0.07), f * 0.55), Vector3(x0 + 0.02, topo + j.call(0.07), f * 0.55)])
	return _facetas(tri)


## Malho de forja, com o cabo a subir (Y) e a cabeça deitada em Z. Pivô a meio do peso, para girar no ar.
static func _malho() -> ArrayMesh:
	var tri := PackedVector3Array()
	var caixa := func(c: Vector3, m: Vector3, quina := 1.0) -> void:
		var p := []
		for y: float in [-1.0, 1.0]:
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(c + Vector3(s.x * m.x * (quina if y > 0.0 else 1.0), y * m.y, s.y * m.z))
		_bloco(tri, p)
	caixa.call(Vector3(0, -0.62, 0), Vector3(0.035, 0.62, 0.035))
	caixa.call(Vector3(0, 0.08, 0), Vector3(0.15, 0.17, 0.24), 0.9)
	caixa.call(Vector3(0, 0.08, -0.30), Vector3(0.18, 0.20, 0.07))
	caixa.call(Vector3(0, 0.08, 0.30), Vector3(0.18, 0.20, 0.07))
	caixa.call(Vector3(0, -1.20, 0), Vector3(0.055, 0.06, 0.055))
	return _facetas(tri)


## Rede de corda em cúpula, de raio 1, com chumbos na borda.
static func _rede() -> ArrayMesh:
	var tri := PackedVector3Array()
	var alto := func(p: Vector2) -> Vector3:
		return Vector3(p.x, (0.40 + 0.05 * sin(p.x * 9.0) * cos(p.y * 7.0)) * (1.0 - minf(p.length_squared(), 1.0)) + 0.03, p.y)
	var corda := func(a: Vector3, b: Vector3, g: float) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.UP).normalized() * g
		var y := x.cross(d).normalized() * g
		_bloco(tri, [a - x - y, a + x - y, a + x + y, a - x + y, b - x - y, b + x - y, b + x + y, b - x + y])
	var n := 13
	for i in range(1, n):
		var u := i * 2.0 / n - 1.0
		var l := sqrt(1.0 - u * u)
		for s in 6:
			var a := lerpf(-l, l, s / 6.0)
			var b := lerpf(-l, l, (s + 1) / 6.0)
			corda.call(alto.call(Vector2(u, a)), alto.call(Vector2(u, b)), 0.008)
			corda.call(alto.call(Vector2(a, u)), alto.call(Vector2(b, u)), 0.008)
	for i in 16:
		var a := Vector2.from_angle(TAU * i / 16.0)
		var b := Vector2.from_angle(TAU * (i + 1) / 16.0)
		corda.call(alto.call(a), alto.call(b), 0.014)
		corda.call(alto.call(a) + Vector3(0, -0.05, 0), alto.call(a) + Vector3(a.x, 0, a.y) * 0.07 + Vector3(0, -0.05, 0), 0.032)
	return _facetas(tri)


static func _laje() -> ArrayMesh:
	var tri := PackedVector3Array()
	_bloco(tri, [Vector3(-0.42, -0.16, -0.5), Vector3(0.38, -0.12, -0.46), Vector3(0.5, -0.14, 0.42), Vector3(-0.36, -0.12, 0.5), Vector3(-0.46, 0.08, -0.52), Vector3(0.42, 0.05, -0.5), Vector3(0.52, 0.09, 0.46), Vector3(-0.4, 0.06, 0.52)])
	return _facetas(tri)

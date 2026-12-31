class_name PecasCalcada
extends RefCounted
## Peças feitas por código. Pivô sempre na base, ao centro, +y para cima, frente para -z, 1 = 1 m:
## para trocar por um .glb seu, basta respeitar isto.

static var _feitas := {}
static var _mats := {}


static func madeira() -> AlvenariaCalcada.Materia:
	return _mat("madeira", AlvenariaCalcada.VIGA, Color(0.52, 0.50, 0.48))


static func madeira_clara() -> AlvenariaCalcada.Materia:
	return _mat("clara", AlvenariaCalcada.TABUAS, Color(0.56, 0.53, 0.50))


static func pedra() -> AlvenariaCalcada.Materia:
	return _mat("pedra", AlvenariaCalcada.PEDRA_ESCURA, Color(0.56, 0.56, 0.55))


## Pedra lisa e gasta: campas, menires, lajes.
static func laje() -> AlvenariaCalcada.Materia:
	return _mat("laje", AlvenariaCalcada.REBOCO, Color(0.27, 0.29, 0.33))


static func silhar() -> AlvenariaCalcada.Materia:
	return _mat("silhar", AlvenariaCalcada.PEDRA, Color(0.46, 0.46, 0.47))


static func queimada() -> AlvenariaCalcada.Materia:
	return _mat("queimada", AlvenariaCalcada.PEDRA, Color(0.33, 0.31, 0.31))


static func ferro() -> AlvenariaCalcada.Materia:
	return _mat("ferro", AlvenariaCalcada.FERRO, Color(0.92, 0.92, 0.96))


static func bronze() -> StandardMaterial3D:
	if not _mats.has("bronze"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.25, 0.12)
		m.metallic = 0.4
		m.roughness = 0.42
		_mats["bronze"] = m
	return _mats["bronze"]


## Pano tingido, visto dos dois lados.
static func pano(cor: Color) -> AlvenariaCalcada.Materia:
	var k := "pano" + cor.to_html()
	if not _mats.has(k):
		# a trama tem luz 0.21 em linear: o tom repõe a cor pedida
		var l := cor.srgb_to_linear()
		_mats[k] = AlvenariaCalcada.Materia.new(AlvenariaCalcada.TECIDO, Color(l.r, l.g, l.b) * 2.4, true)
	return _mats[k]


static func _mat(nome: String, camada: int, tom: Color) -> AlvenariaCalcada.Materia:
	if not _mats.has(nome):
		_mats[nome] = AlvenariaCalcada.Materia.new(camada, tom)
	return _mats[nome]


static func solta() -> void:
	_feitas.clear()
	_mats.clear()


static func da(nome: String) -> ArrayMesh:
	if not _feitas.has(nome) and ProxyContract.corpo(nome):
		_feitas[nome] = ProxyContract.malha(nome)
	if not _feitas.has(nome):
		_feitas[nome] = (load("res://world/pecas.gd") as GDScript).call("_" + nome)
	return _feitas[nome]


# ---------- Ferramentas ----------

static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


## Fecha a peça: tudo o que é obra fica numa só superfície; o resto (bronze, armas) leva o material próprio.
static func _fecha(l: Array) -> ArrayMesh:
	var obra := AlvenariaCalcada.Obra.new()
	var soltas := []
	for i in range(0, l.size(), 2):
		var st: SurfaceTool = l[i]
		st.generate_normals()
		if l[i + 1] is AlvenariaCalcada.Materia:
			var d := st.commit_to_arrays()
			AlvenariaCalcada.junta(obra, d[Mesh.ARRAY_VERTEX], d[Mesh.ARRAY_NORMAL], l[i + 1])
		else:
			soltas.append_array([st, l[i + 1]])
	var m := obra.fecha() if obra.v.size() else ArrayMesh.new()
	for i in range(0, soltas.size(), 2):
		var st: SurfaceTool = soltas[i]
		st.set_material(soltas[i + 1])
		st.commit(m)
	return m


static func cx(st: SurfaceTool, c: Vector3, t: Vector3, giro := Vector3.ZERO) -> void:
	var b := Basis.from_euler(giro)
	var h := t * 0.5
	for eixo in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eixo] = s
			var u := Vector3.ZERO
			u[(eixo + 1) % 3] = 1.0
			var v := n.cross(u)
			var o := n * h
			var q: Array[Vector3] = []
			for e: Vector3 in [o - u * h - v * h, o - u * h + v * h, o + u * h + v * h, o + u * h - v * h]:
				q.append(c + b * e)
			FormasMundo._quad(st, q[3], q[2], q[1], q[0])


static func tubo(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, lados := 7, tampa := true) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3(0.21, 0.13, 0.97)).normalized()
	var y := d.cross(x)
	for i in lados:
		var p := x * cos(TAU * i / lados) + y * sin(TAU * i / lados)
		var q := x * cos(TAU * (i + 1) / lados) + y * sin(TAU * (i + 1) / lados)
		FormasMundo._quad(st, a + q * ra, b + q * rb, b + p * rb, a + p * ra)
		if tampa and rb > 0.02:
			for v: Vector3 in [b, b + q * rb, b + p * rb]:
				st.add_vertex(v)


## Sólido de revolução a partir de [raio, altura].
static func roda(st: SurfaceTool, perfil: Array, lados := 14) -> void:
	for k in perfil.size() - 1:
		for i in lados:
			var p := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
			var q := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
			var a: Array = perfil[k]
			var b: Array = perfil[k + 1]
			FormasMundo._quad(st, p * a[0] + Vector3(0, a[1], 0), p * b[0] + Vector3(0, b[1], 0), q * b[0] + Vector3(0, b[1], 0), q * a[0] + Vector3(0, a[1], 0))


## Arco ogival de pedra, ao longo de x. `ate` < 1 deixa-o partido.
static func ogiva(st: SurfaceTool, vao: float, pilar: float, grosso: float, ate := 1.0, y0 := 0.0) -> void:
	var r := vao * 0.62
	var lx := vao * 0.5
	for s: float in [-1.0, 1.0]:
		cx(st, Vector3(s * (lx + grosso * 0.5), y0 + pilar * 0.5, 0), Vector3(grosso, pilar, grosso * 1.15))
		cx(st, Vector3(s * (lx + grosso * 0.5), y0 + pilar, 0), Vector3(grosso * 1.3, grosso * 0.3, grosso * 1.4))
		var n := 7
		var fim := acos((r - lx) / r)
		for i in n:
			if s > 0.0 and float(i) / n > ate:
				break
			var a := fim * (i + 0.5) / n
			var c := Vector3(s * (lx - r + cos(a) * (r + grosso * 0.4)), y0 + pilar + sin(a) * (r + grosso * 0.4), 0)
			cx(st, c, Vector3(grosso * 0.85, r * fim / n * 1.25, grosso * 1.05), Vector3(0, 0, s * a))


# ---------- Peças ----------

static func _parapeito() -> ArrayMesh:
	var s := _st()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 6:
		var alto := r.randf_range(0.55, 0.85) if i != 4 else 0.28
		cx(s, Vector3(0, alto * 0.5 - 0.3, -3.3 + i * 1.32), Vector3(0.5, alto + 0.6, 1.28), Vector3(0, r.randf_range(-0.04, 0.04), r.randf_range(-0.03, 0.03)))
	cx(s, Vector3(0, 0.45, 3.75), Vector3(0.72, 1.7, 0.72))
	cx(s, Vector3(0, 1.36, 3.75), Vector3(0.9, 0.18, 0.9))
	return _fecha([s, pedra()])


static func _plinto() -> ArrayMesh:
	var s := _st()
	cx(s, Vector3(0, 0.05, 0), Vector3(2.1, 0.7, 2.1))
	cx(s, Vector3(0, 0.6, 0), Vector3(1.5, 0.5, 1.5))
	return _fecha([s, pedra()])


static func _forca() -> ArrayMesh:
	var s := _st()
	var f := _st()
	tubo(s, Vector3(0, -0.6, 0), Vector3(0.12, 5.4, 0), 0.2, 0.15)
	tubo(s, Vector3(-0.5, 5.0, 0), Vector3(2.3, 5.25, 0), 0.13, 0.10)
	tubo(s, Vector3(0.05, 3.8, 0), Vector3(1.1, 5.1, 0), 0.08, 0.08)
	tubo(f, Vector3(2.0, 5.2, 0), Vector3(2.03, 3.6, 0), 0.025, 0.025, 4)
	for a in 8: # gaiola
		var p := Vector3(cos(TAU * a / 8), 0, sin(TAU * a / 8)) * 0.36
		tubo(f, Vector3(2.03, 3.6, 0), Vector3(2.03, 3.2, 0) + p, 0.02, 0.02, 4)
		tubo(f, Vector3(2.03, 3.2, 0) + p, Vector3(2.03, 1.9, 0) + p, 0.02, 0.02, 4)
	roda(f, [[0.0, 0.0], [0.38, 0.0], [0.38, 0.06], [0.0, 0.06]], 8)
	return _fecha([s, madeira(), f, ferro()])


static func _campa() -> ArrayMesh:
	var s := _st()
	cx(s, Vector3(0, 0.45, 0), Vector3(0.7, 1.1, 0.18), Vector3(-0.06, 0, 0.05))
	cx(s, Vector3(0.02, 1.05, -0.06), Vector3(0.46, 0.24, 0.17), Vector3(-0.06, 0, 0.05))
	cx(s, Vector3(0, 0.0, 0.95), Vector3(0.85, 0.22, 1.7))
	return _fecha([s, laje()])


static func _campa_cruz() -> ArrayMesh:
	var s := _st()
	cx(s, Vector3(0, 0.75, 0), Vector3(0.2, 1.7, 0.16), Vector3(0.05, 0, -0.07))
	cx(s, Vector3(0.05, 1.15, 0.02), Vector3(0.82, 0.2, 0.15), Vector3(0.05, 0, -0.07))
	cx(s, Vector3(0, 0.05, 0), Vector3(0.6, 0.3, 0.5))
	return _fecha([s, laje()])


static func _menir() -> ArrayMesh:
	var s := _st()
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var aneis: Array[PackedVector3Array] = []
	for k in 6:
		var q := k / 5.0
		var a := PackedVector3Array()
		for i in 7:
			var t := TAU * i / 7.0
			var w := lerpf(1.0, 0.45, q * q) * r.randf_range(0.88, 1.1)
			a.append(Vector3(cos(t) * w * 0.85 + q * 0.3, q * 4.6 - 0.8 + r.randf_range(-0.1, 0.1), sin(t) * w * 0.5))
		aneis.append(a)
	for k in 5:
		for i in 7:
			var j := (i + 1) % 7
			FormasMundo._quad(s, aneis[k][i], aneis[k + 1][i], aneis[k + 1][j], aneis[k][j])
	for i in 7:
		for v: Vector3 in [Vector3(0.3, 4.0, 0), aneis[5][(i + 1) % 7], aneis[5][i]]:
			s.add_vertex(v)
	return _fecha([s, laje()])


static func _estacas() -> ArrayMesh:
	var s := _st()
	for i in 7:
		var x := -1.8 + i * 0.6
		tubo(s, Vector3(x, -0.3, 0.7), Vector3(x + 0.05 * sin(i * 3.0), 1.45, -0.75), 0.10, 0.015, 5, false)
	tubo(s, Vector3(-2.1, 0.45, 0.1), Vector3(2.1, 0.5, 0.1), 0.08, 0.08, 5)
	return _fecha([s, madeira_clara()])


static func _cerca() -> ArrayMesh:
	var s := _st()
	for x: float in [-1.9, 0.0, 1.9]:
		tubo(s, Vector3(x, -0.4, 0), Vector3(x + 0.05, 1.15, 0.03), 0.08, 0.07, 5)
	cx(s, Vector3(0, 0.9, 0.06), Vector3(4.1, 0.12, 0.05), Vector3(0, 0, 0.03))
	cx(s, Vector3(0, 0.45, 0.06), Vector3(4.1, 0.12, 0.05), Vector3(0, 0, -0.04))
	return _fecha([s, madeira()])


static func _banca() -> ArrayMesh:
	var s := _st()
	var p := _st()
	var o := _st()
	for q: Array in [[-1.5, -0.9, 2.1], [1.5, -0.9, 2.1], [-1.5, 0.9, 2.7], [1.5, 0.9, 2.7]]:
		tubo(s, Vector3(q[0], -0.2, q[1]), Vector3(q[0], q[2], q[1]), 0.07, 0.06, 5)
	cx(s, Vector3(0, 0.85, -0.5), Vector3(3.1, 0.1, 1.1))
	cx(s, Vector3(0, 0.42, -0.98), Vector3(3.0, 0.8, 0.06))
	for i in 6: # toldo com barriga
		var a := -1.75 + i * 0.5833
		var b := a + 0.5833
		var fa := 0.14 * sin(PI * float(i) / 6.0)
		var fb := 0.14 * sin(PI * float(i + 1) / 6.0)
		FormasMundo._quad(p, Vector3(a, 2.1 - fa, -1.35), Vector3(a, 2.75 - fa, 1.05), Vector3(b, 2.75 - fb, 1.05), Vector3(b, 2.1 - fb, -1.35))
		FormasMundo._quad(p, Vector3(a, 1.85 - fa, -1.37), Vector3(a, 2.1 - fa, -1.35), Vector3(b, 2.1 - fb, -1.35), Vector3(b, 1.85 - fb, -1.37))
	for i in 5:
		roda_em(o, Vector3(-1.2 + i * 0.6, 0.9, -0.55), [[0.0, 0.0], [0.16, 0.0], [0.2, 0.18], [0.12, 0.3], [0.0, 0.3]], 7)
	return _fecha([s, madeira(), p, pano(Color(0.24, 0.07, 0.05)), o, madeira_clara()])


static func roda_em(st: SurfaceTool, c: Vector3, perfil: Array, lados := 10) -> void:
	for k in perfil.size() - 1:
		for i in lados:
			var p := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
			var q := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
			var a: Array = perfil[k]
			var b: Array = perfil[k + 1]
			FormasMundo._quad(st, c + p * a[0] + Vector3(0, a[1], 0), c + p * b[0] + Vector3(0, b[1], 0), c + q * b[0] + Vector3(0, b[1], 0), c + q * a[0] + Vector3(0, a[1], 0))


static func _pipas() -> ArrayMesh:
	var s := _st()
	var f := _st()
	for q: Vector3 in [Vector3(0, 0, 0), Vector3(0.85, 0, 0.2), Vector3(0.35, 0, -0.75)]:
		roda_em(s, q, [[0.0, 0.0], [0.30, 0.0], [0.37, 0.3], [0.38, 0.5], [0.30, 0.95], [0.0, 0.93]], 9)
		for y: float in [0.22, 0.72]:
			roda_em(f, q, [[0.375, y], [0.385, y + 0.02], [0.375, y + 0.07]], 9)
	cx(s, Vector3(-0.85, 0.32, -0.2), Vector3(0.7, 0.64, 0.7), Vector3(0, 0.3, 0))
	cx(s, Vector3(-0.8, 0.85, -0.15), Vector3(0.5, 0.42, 0.5), Vector3(0, -0.4, 0))
	return _fecha([s, madeira_clara(), f, ferro()])


## Peças que os feitiços agarram e atiram: a origem fica no centro de massa.
static func _barril_solto() -> ArrayMesh:
	return _barril(madeira_clara())


static func _barril_breu() -> ArrayMesh:
	return _barril(queimada())


static func _barril(m: AlvenariaCalcada.Materia) -> ArrayMesh:
	var s := _st()
	var f := _st()
	var c := Vector3(0, -0.46, 0)
	roda_em(s, c, [[0.0, 0.0], [0.30, 0.0], [0.37, 0.28], [0.38, 0.5], [0.36, 0.68], [0.30, 0.92], [0.27, 0.92], [0.26, 0.87], [0.0, 0.87]], 10)
	for y: float in [0.08, 0.25, 0.64, 0.80]:
		var r := 0.385 - 0.32 * pow(y - 0.46, 2.0)
		roda_em(f, c, [[r - 0.01, y], [r + 0.012, y + 0.01], [r + 0.012, y + 0.05], [r - 0.01, y + 0.06]], 10)
	return _fecha([s, m, f, ferro()])


static func _caixote() -> ArrayMesh:
	var s := _st()
	var f := _st()
	cx(s, Vector3.ZERO, Vector3(0.66, 0.66, 0.66))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			cx(f, Vector3(x * 0.32, 0, z * 0.32), Vector3(0.09, 0.72, 0.09))
			cx(f, Vector3(0, x * 0.32, z * 0.33), Vector3(0.72, 0.09, 0.07))
			cx(f, Vector3(x * 0.33, z * 0.32, 0), Vector3(0.07, 0.09, 0.72))
	return _fecha([s, madeira_clara(), f, madeira()])


static func _carroca() -> ArrayMesh:
	var s := _st()
	cx(s, Vector3(0, 0.75, 0), Vector3(1.6, 0.1, 3.0), Vector3(0.10, 0, 0.12))
	for x: float in [-0.8, 0.8]:
		cx(s, Vector3(x, 1.02 + x * 0.12, 0), Vector3(0.07, 0.5, 3.0), Vector3(0.10, 0, 0.12))
	for x: float in [-0.35, 0.35]:
		tubo(s, Vector3(x, 0.7, -1.4), Vector3(x, 0.08, -3.4), 0.06, 0.05, 5)
	for q: Array in [[Vector3(0.98, 0.62, 0.5), 0.0], [Vector3(-1.5, 0.1, 0.9), PI * 0.5]]: # uma roda caída
		var b := Basis(Vector3.BACK, q[1])
		for i in 12:
			var a := TAU * i / 12
			var e := TAU * (i + 1) / 12
			tubo(s, q[0] + b * (Vector3(0, cos(a), sin(a)) * 0.6), q[0] + b * (Vector3(0, cos(e), sin(e)) * 0.6), 0.055, 0.055, 4, false)
			if i % 2 == 0:
				tubo(s, q[0], q[0] + b * (Vector3(0, cos(a), sin(a)) * 0.6), 0.04, 0.03, 4, false)
	return _fecha([s, madeira()])


static func _moinho() -> ArrayMesh:
	var s := _st()
	var m := _st()
	roda(s, [[3.4, -1.0], [3.3, 0.0], [2.5, 8.6], [2.7, 8.7], [2.7, 9.0], [2.3, 9.0]], 16)
	roda(m, [[2.95, 8.9], [2.4, 10.0], [1.3, 11.2], [0.0, 11.8]], 14)
	tubo(m, Vector3(0, 9.7, 0), Vector3(0, 9.9, -3.3), 0.22, 0.18, 8)
	cx(m, Vector3(0, 1.1, -3.12), Vector3(1.2, 2.3, 0.3))
	for y: float in [4.2, 6.6]:
		cx(m, Vector3(0, y, -3.3 + y * 0.095), Vector3(0.7, 0.9, 0.3))
	return _fecha([s, silhar(), m, madeira()])


static func _velas_moinho() -> ArrayMesh:
	var s := _st()
	var p := _st()
	for i in 4:
		var b := Basis(Vector3.BACK, PI * 0.5 * i + 0.3)
		var q := func(v: Vector3) -> Vector3: return b * v
		tubo(s, Vector3.ZERO, q.call(Vector3(0, 6.6, 0)), 0.11, 0.05, 5)
		for k in 9:
			var y := 1.4 + k * 0.62
			tubo(s, q.call(Vector3(-0.1, y, 0)), q.call(Vector3(1.35, y, 0.05)), 0.03, 0.03, 4, false)
		tubo(s, q.call(Vector3(1.35, 1.3, 0.05)), q.call(Vector3(1.35, 6.5, 0.05)), 0.035, 0.03, 4, false)
		for k: int in [0, 1, 2, 4, 5, 7]: # pano roto
			if (k + i) % 4 == 3:
				continue
			var y := 1.4 + k * 0.62
			FormasMundo._quad(p, q.call(Vector3(0.05, y, 0.03)), q.call(Vector3(0.05, y + 0.6, 0.03)), q.call(Vector3(1.3, y + 0.56, 0.12)), q.call(Vector3(1.3, y + 0.05, 0.12)))
	return _fecha([s, madeira(), p, pano(Color(0.34, 0.30, 0.24))])


## A Porta Afogada, no fim da calçada: de onde eles sobem.
static func _porta_afogada() -> ArrayMesh:
	var s := _st()
	ogiva(s, 9.0, 8.0, 2.4, 0.72, -5.0)
	for x: float in [-1.0, 1.0]:
		cx(s, Vector3(x * 8.6, -1.5, 0.6), Vector3(2.2, 7.0, 2.4), Vector3(0, 0.2, x * 0.06))
		cx(s, Vector3(x * 8.6, 2.4, 0.6), Vector3(1.4, 1.2, 1.6), Vector3(0, 0.5, x * 0.1))
		cx(s, Vector3(x * 12.4, -2.8, 1.8), Vector3(5.0, 4.0, 1.6), Vector3(0, -x * 0.35, 0.05))
	return _fecha([s, silhar()])


static func _arco() -> ArrayMesh:
	var s := _st()
	ogiva(s, 3.6, 3.6, 0.8, 1.0, -0.3)
	return _fecha([s, queimada()])


static func _arco_partido() -> ArrayMesh:
	var s := _st()
	ogiva(s, 3.6, 3.6, 0.8, 0.3, -0.3)
	return _fecha([s, queimada()])


static func _coluna() -> ArrayMesh:
	var s := _st()
	cx(s, Vector3(0, 0.1, 0), Vector3(1.4, 0.8, 1.4))
	roda(s, [[0.55, 0.4], [0.46, 0.7], [0.42, 3.4], [0.5, 3.55], [0.34, 3.9], [0.0, 3.7]], 10)
	return _fecha([s, queimada()])


static func _parede_ruina() -> ArrayMesh:
	var s := _st()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 7:
		var h := 2.2 + 2.6 * absf(sin(i * 1.7 + 0.6)) + r.randf() * 0.5
		cx(s, Vector3(-3.6 + i * 1.2, h * 0.5 - 0.5, 0), Vector3(1.22, h + 0.6, 0.85))
	return _fecha([s, queimada()])


static func _sino() -> ArrayMesh:
	var s := _st()
	roda(s, [[0.0, 1.3], [0.45, 0.6], [0.74, 0.0], [0.82, 0.0], [0.66, 0.25], [0.5, 0.7], [0.42, 1.25], [0.28, 1.46], [0.0, 1.5]], 18)
	return _fecha([s, bronze()])


static func _campanario() -> ArrayMesh:
	var s := _st()
	for x: float in [-1.3, 1.3]:
		tubo(s, Vector3(x * 1.25, -0.4, 0), Vector3(x, 3.6, 0), 0.16, 0.14, 6)
		tubo(s, Vector3(x * 1.2, 0.2, -0.9), Vector3(x, 2.4, 0), 0.09, 0.08, 5)
	cx(s, Vector3(0, 3.6, 0), Vector3(3.3, 0.24, 0.26))
	return _fecha([s, madeira()])


static func _arca() -> ArrayMesh:
	var s := _st()
	var f := _st()
	cx(s, Vector3(0, 0.3, 0), Vector3(1.0, 0.56, 0.6))
	for x: float in [-0.44, 0.0, 0.44]:
		cx(f, Vector3(x, 0.3, 0), Vector3(0.08, 0.58, 0.63))
	cx(f, Vector3(0, 0.46, -0.32), Vector3(0.18, 0.2, 0.06))
	return _fecha([s, madeira_clara(), f, ferro()])


## Tampa: pivô na dobradiça, atrás.
static func _tampa() -> ArrayMesh:
	var s := _st()
	var f := _st()
	var n := 6
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		var p := func(t: float, x: float, r: float) -> Vector3: return Vector3(x, sin(t) * r * 0.8, -0.3 + cos(t) * r)
		FormasMundo._quad(s, p.call(a, 0.5, 0.3), p.call(b, 0.5, 0.3), p.call(b, -0.5, 0.3), p.call(a, -0.5, 0.3))
		for x: float in [-0.44, 0.0, 0.44]:
			FormasMundo._quad(f, p.call(a, x + 0.04, 0.315), p.call(b, x + 0.04, 0.315), p.call(b, x - 0.04, 0.315), p.call(a, x - 0.04, 0.315))
		for x: float in [-0.5, 0.5]:
			var t := [Vector3(x, 0, -0.3), p.call(a, x, 0.3), p.call(b, x, 0.3)]
			if x < 0.0:
				t.reverse()
			for v: Vector3 in t:
				s.add_vertex(v)
	return _fecha([s, madeira_clara(), f, ferro()])


static func _fogueira() -> ArrayMesh:
	var s := _st()
	var m := _st()
	for i in 9:
		var a := TAU * i / 9
		cx(s, Vector3(cos(a) * 0.85, 0.08, sin(a) * 0.85), Vector3(0.42, 0.34, 0.36), Vector3(0.2 * sin(i * 2.0), -a, 0.15 * cos(i * 3.0)))
	for i in 5:
		var a := TAU * i / 5 + 0.3
		tubo(m, Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), Vector3(-cos(a) * 0.1, 0.62, -sin(a) * 0.1), 0.085, 0.06, 6)
	return _fecha([s, laje(), m, madeira()])


static func _estante() -> ArrayMesh:
	var s := _st()
	tubo(s, Vector3(0, -0.2, 0), Vector3(0, 1.0, 0), 0.10, 0.08, 6)
	cx(s, Vector3(0, 0.05, 0), Vector3(0.6, 0.12, 0.6))
	cx(s, Vector3(0, 1.08, 0), Vector3(0.62, 0.06, 0.48), Vector3(-0.45, 0, 0))
	var p := _st()
	for x: float in [-0.13, 0.13]:
		cx(p, Vector3(x, 1.13, 0.01), Vector3(0.25, 0.025, 0.36), Vector3(-0.45, 0, -x * 0.5))
	return _fecha([s, madeira(), p, pano(Color(0.62, 0.54, 0.38))])


static func _tenda() -> ArrayMesh:
	var s := _st()
	var p := _st()
	for z: float in [-1.6, 1.6]:
		tubo(s, Vector3(0, -0.2, z), Vector3(0, 2.4, z), 0.06, 0.05, 5)
	tubo(s, Vector3(0, 2.35, -1.8), Vector3(0, 2.35, 1.8), 0.05, 0.05, 5)
	for x: float in [-1.0, 1.0]:
		for i in 4:
			var a := i / 4.0
			var b := (i + 1) / 4.0
			var f := func(t: float) -> Vector3: return Vector3(x * 1.7 * t, 2.38 * (1.0 - t) - 0.18 * sin(PI * t), 0)
			FormasMundo._quad(p, f.call(a) + Vector3(0, 0, -1.8), f.call(b) + Vector3(0, 0, -1.8), f.call(b) + Vector3(0, 0, 1.8), f.call(a) + Vector3(0, 0, 1.8))
	return _fecha([s, madeira(), p, pano(Color(0.27, 0.24, 0.19))])


## Mastro e pano. O pano ondula em wind_sway.gdshader, preso em cima à travessa.
static func _estandarte() -> ArrayMesh:
	var s := _st()
	tubo(s, Vector3(0, -0.5, 0), Vector3(0, 4.6, 0), 0.05, 0.035, 5)
	tubo(s, Vector3(-0.62, 4.3, 0.05), Vector3(0.62, 4.3, 0.05), 0.03, 0.03, 4)
	cx(s, Vector3(0, 4.68, 0), Vector3(0.09, 0.2, 0.09))
	var m := _fecha([s, madeira()])
	EstandartesMundo.junta_pano(m)
	return m


static func _lamina_cravada() -> ArrayMesh:
	var s := _st()
	var m := _st()
	cx(s, Vector3(0, 0.45, 0), Vector3(0.065, 0.9, 0.014))
	cx(m, Vector3(0, 0.92, 0), Vector3(0.3, 0.045, 0.05))
	cx(m, Vector3(0, 1.05, 0), Vector3(0.04, 0.24, 0.04))
	return _fecha([s, ferro(), m, madeira()])


static func _lanca_cravada() -> ArrayMesh:
	var m := _st()
	tubo(m, Vector3(0, -0.3, 0), Vector3(0.25, 2.5, 0.1), 0.03, 0.022, 5)
	return _fecha([m, madeira()])


static func _balista() -> ArrayMesh:
	var s := _st()
	var f := _st()
	for x: float in [-0.6, 0.6]:
		tubo(s, Vector3(x, 0, 0.7), Vector3(0, 1.1, 0), 0.09, 0.08, 5)
		tubo(s, Vector3(x, 0, -0.7), Vector3(0, 1.1, 0), 0.09, 0.08, 5)
		tubo(s, Vector3(0, 1.25, -1.0), Vector3(x * 2.4, 1.35, -0.5), 0.09, 0.05, 6)
		tubo(f, Vector3(x * 2.4, 1.35, -0.5), Vector3(0, 1.3, 0.7), 0.015, 0.015, 4)
	cx(s, Vector3(0, 1.2, 0), Vector3(0.24, 0.2, 2.4))
	tubo(f, Vector3(0, 1.36, 0.7), Vector3(0, 1.36, -1.7), 0.035, 0.03, 5)
	return _fecha([s, madeira_clara(), f, ferro()])


static func _nome(q: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = q # o Elenco troca pela matéria verdadeira
	return m


## Escudo de mão: tábua curva com aro, umbigo e travessas de ferro. Frente para +z, punho na origem.
## `perfil` devolve a meia largura à altura t (0 em baixo, 1 em cima).
static func _tabua(alto: float, baixo: float, curva: float, perfil: Callable) -> ArrayMesh:
	var m := _st()
	var a := _st()
	var c := _st()
	const N := 9
	const L := 6
	var ponto := func(i: int, k: int, dz: float) -> Vector3:
		var t := float(i) / N
		var u := float(k) / L * 2.0 - 1.0
		var w: float = perfil.call(t)
		return Vector3(u * w, lerpf(-baixo, alto, t), 0.075 - curva * u * u * w * w * 9.0 + dz)
	for i in N:
		for k in L:
			FormasMundo._quad(m, ponto.call(i, k, 0.0), ponto.call(i, k + 1, 0.0), ponto.call(i + 1, k + 1, 0.0), ponto.call(i + 1, k, 0.0))
			FormasMundo._quad(m, ponto.call(i + 1, k, -0.02), ponto.call(i + 1, k + 1, -0.02), ponto.call(i, k + 1, -0.02), ponto.call(i, k, -0.02))
	# aro à volta
	var volta: Array[Vector3] = []
	for i in N + 1:
		volta.append(ponto.call(i, L, -0.008))
	for k in range(L - 1, -1, -1):
		volta.append(ponto.call(N, k, -0.008))
	for i in range(N - 1, -1, -1):
		volta.append(ponto.call(i, 0, -0.008))
	for k in range(1, L + 1):
		volta.append(ponto.call(0, k, -0.008))
	for i in volta.size() - 1:
		if volta[i].distance_to(volta[i + 1]) > 0.004:
			tubo(a, volta[i], volta[i + 1], 0.016, 0.016, 5, false)
	# travessas, rebites e umbigo
	for t: int in [2, 6]:
		for k in L:
			var p: Vector3 = ponto.call(t, k, 0.006)
			var q: Vector3 = ponto.call(t, k + 1, 0.006)
			tubo(a, p, q, 0.014, 0.014, 4, false)
	roda_z(a, Vector3(0, 0.0, 0.075), [[0.0, 0.085], [0.03, 0.08], [0.065, 0.045], [0.08, 0.0]])
	tubo(c, Vector3(0, -0.09, 0.0), Vector3(0, 0.09, 0.0), 0.014, 0.014, 6)
	return _fecha([m, _nome("tabua"), a, _nome("ferro"), c, _nome("couro")])


## Uma calote virada para +z: `perfil` é [avanço, raio].
static func roda_z(st: SurfaceTool, c: Vector3, perfil: Array, lados := 10) -> void:
	for i in perfil.size() - 1:
		for k in lados:
			var q: Array[Vector3] = []
			for e: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var g := TAU * float(e[1]) / lados
				q.append(c + Vector3(cos(g) * float(perfil[e[0]][1]), sin(g) * float(perfil[e[0]][1]), float(perfil[e[0]][0])))
			FormasMundo._quad(st, q[0], q[1], q[2], q[3])


## O de cavaleiro, em bico.
static func _escudo() -> ArrayMesh:
	return _tabua(0.36, 0.52, 0.10, func(t: float) -> float: return 0.27 * pow(clampf(t * 1.55, 0.02, 1.0), 0.62))


## O pavês: quase uma porta, para quem anda em muro.
static func _paves() -> ArrayMesh:
	return _tabua(0.44, 0.78, 0.12, func(t: float) -> float: return 0.31 * (0.90 + 0.10 * sin(t * PI)))


static func _alabarda() -> ArrayMesh:
	var h := _st()
	var a := _st()
	var c := _st()
	tubo(h, Vector3(0, -1.05, 0), Vector3(0, 0.98, 0), 0.017, 0.015, 7)
	tubo(c, Vector3(0, -0.12, 0), Vector3(0, 0.2, 0), 0.021, 0.021, 7)
	# espigão
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(0, 0.95, 0.012 * s), Vector3(-0.035, 1.05, 0), Vector3(0, 1.42, 0)], [Vector3(0, 0.95, 0.012 * s), Vector3(0, 1.42, 0), Vector3(0.035, 1.05, 0)]]:
			if s < 0.0:
				q.reverse()
			for v: Vector3 in q:
				a.add_vertex(v)
	# lâmina em meia-lua para +x, gancho para -x
	var fio: Array[Vector3] = []
	var costa: Array[Vector3] = []
	for i in 9:
		var t := i / 4.0 - 1.0
		fio.append(Vector3(0.075 + 0.135 * cos(t * 1.15), 0.80 + 0.25 * t, 0))
		costa.append(Vector3(0.012 + 0.105 * t * t, 0.80 + t * lerpf(0.06, 0.235, absf(t)), 0.011 * (1.0 - absf(t))))
	for i in 8:
		for s: float in [-1.0, 1.0]:
			var k := Vector3(1, 1, s)
			var q := [costa[i] * k, costa[i + 1] * k, fio[i + 1], fio[i]]
			if s < 0.0:
				q.reverse()
			FormasMundo._quad(a, q[0], q[1], q[2], q[3])
	for s: float in [-1.0, 1.0]:
		for q: Array in [[Vector3(-0.012, 0.86, 0.01 * s), Vector3(-0.012, 0.74, 0.01 * s), Vector3(-0.17, 0.70, 0)]]:
			if s < 0.0:
				q.reverse()
			for v: Vector3 in q:
				a.add_vertex(v)
	return _fecha([h, _nome("madeira"), a, _nome("metal"), c, _nome("couro")])


## Uma folha de gume: perfil do fio e da costa, com a espessura no meio.
static func _gume(a: SurfaceTool, fio: Array[Vector3], costa: Array[Vector3]) -> void:
	for i in fio.size() - 1:
		for s: float in [-1.0, 1.0]:
			var k := Vector3(1, 1, s)
			var q := [costa[i] * k, costa[i + 1] * k, fio[i + 1], fio[i]]
			if s < 0.0:
				q.reverse()
			FormasMundo._quad(a, q[0], q[1], q[2], q[3])


static func _machado() -> ArrayMesh:
	var h := _st()
	var a := _st()
	var c := _st()
	tubo(h, Vector3(0, -0.24, 0), Vector3(0, 0.80, 0), 0.019, 0.016, 7)
	tubo(c, Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), 0.023, 0.022, 7)
	cx(a, Vector3(0, 0.70, 0), Vector3(0.07, 0.15, 0.052))
	var fio: Array[Vector3] = []
	var costa: Array[Vector3] = []
	for i in 9:
		var t := i / 4.0 - 1.0
		fio.append(Vector3(0.12 + 0.13 * cos(t * 1.25), 0.69 + 0.20 * t - 0.03 * t * t, 0))
		costa.append(Vector3(0.03 + 0.085 * t * t, 0.70 + 0.115 * t, 0.024 * (1.0 - 0.7 * absf(t))))
	fio.reverse()
	costa.reverse()
	_gume(a, fio, costa)
	cx(a, Vector3(-0.065, 0.70, 0), Vector3(0.08, 0.075, 0.045))
	return _fecha([h, _nome("madeira"), a, _nome("metal"), c, _nome("couro")])


static func _foice() -> ArrayMesh:
	var h := _st()
	var a := _st()
	var c := _st()
	tubo(h, Vector3(0.04, -0.85, 0), Vector3(-0.02, 0.1, 0), 0.018, 0.017, 7)
	tubo(h, Vector3(-0.02, 0.1, 0), Vector3(0.03, 1.02, 0), 0.017, 0.015, 7)
	tubo(c, Vector3(-0.02, -0.1, 0), Vector3(-0.015, 0.18, 0), 0.022, 0.021, 7)
	tubo(a, Vector3(0.02, 0.92, 0), Vector3(0.035, 1.06, 0), 0.028, 0.024, 7)
	var fio: Array[Vector3] = []
	var costa: Array[Vector3] = []
	for i in 13:
		var t := i / 12.0
		var b := t * 1.75
		var p := Vector3(0.03 + 0.78 * sin(b) * 0.92, 1.02 - 0.62 * (1.0 - cos(b)) * 0.72, 0)
		var l := 0.085 * pow(1.0 - t, 0.6) + 0.002
		costa.append(p + Vector3(sin(b) * 0.4, cos(b), 0).normalized() * l * 0.35 + Vector3(0, 0, 0.010 * (1.0 - t)))
		fio.append(p - Vector3(sin(b) * 0.4, cos(b), 0).normalized() * l)
	_gume(a, fio, costa)
	return _fecha([h, _nome("madeira"), a, _nome("metal"), c, _nome("couro")])


static func _adaga() -> ArrayMesh:
	var a := _st()
	var c := _st()
	tubo(c, Vector3(0, -0.075, 0), Vector3(0, 0.055, 0), 0.016, 0.014, 7)
	tubo(a, Vector3(0, -0.105, 0), Vector3(0, -0.07, 0), 0.02, 0.022, 7)
	cx(a, Vector3(0, 0.07, 0), Vector3(0.13, 0.02, 0.026))
	for s: float in [-1.0, 1.0]:
		var fio: Array[Vector3] = []
		var costa: Array[Vector3] = []
		for i in 6:
			var t := i / 5.0
			fio.append(Vector3(s * 0.024 * (1.0 - pow(t, 2.4)), 0.08 + 0.36 * t, 0))
			costa.append(Vector3(0, 0.08 + 0.36 * t, 0.008 * (1.0 - t * 0.8)))
		if s < 0.0:
			_gume(a, fio, costa)
		else:
			_gume(a, costa, fio)
	return _fecha([a, _nome("metal"), c, _nome("couro")])


static func _arco_caca() -> ArrayMesh:
	var h := _st()
	var c := _st()
	var f := _st()
	var antes := Vector3.ZERO
	for i in 17:
		var t := i / 8.0 - 1.0
		var p := Vector3(0.0, 0.74 * t, 0.20 * (1.0 - t * t) - 0.20 - 0.10 * pow(absf(t), 5.0) * -1.0)
		if i > 0:
			tubo(h, antes, p, lerpf(0.018, 0.009, absf(t)), lerpf(0.018, 0.009, absf(t)), 6)
		antes = p
	tubo(c, Vector3(0, -0.08, 0), Vector3(0, 0.08, 0), 0.023, 0.023, 7)
	tubo(f, Vector3(0, -0.74, -0.10), Vector3(0, 0.74, -0.10), 0.0022, 0.0022, 4)
	return _fecha([h, _nome("madeira"), c, _nome("couro"), f, _nome("couro")])


static func _seta() -> ArrayMesh:
	var m := _st()
	var f := _st()
	var p := _st()
	tubo(m, Vector3(0, 0, 0.42), Vector3(0, 0, -0.38), 0.010, 0.010, 5)
	tubo(f, Vector3(0, 0, -0.38), Vector3(0, 0, -0.50), 0.022, 0.002, 4)
	for i in 3:
		cx(p, Vector3(0, 0.03, 0.34).rotated(Vector3.BACK, TAU * i / 3.0), Vector3(0.004, 0.045, 0.14), Vector3(0, 0, TAU * i / 3.0))
	return _fecha([m, madeira_clara(), f, ferro(), p, pano(Color(0.75, 0.70, 0.60))])


static func _vara() -> ArrayMesh:
	var h := _st()
	var a := _st()
	var g := _st()
	tubo(h, Vector3(0, -0.40, 0), Vector3(0, 0.62, 0), 0.015, 0.017, 7)
	for y: float in [-0.12, 0.12, 0.60]:
		tubo(a, Vector3(0, y - 0.015, 0), Vector3(0, y + 0.015, 0), 0.023, 0.023, 8)
	for i in 3: # três garras a segurar o cristal
		var r := Vector3(0.055, 0, 0).rotated(Vector3.UP, TAU * i / 3.0)
		tubo(a, Vector3(0, 0.62, 0), r + Vector3(0, 0.70, 0), 0.010, 0.008, 5)
		tubo(a, r + Vector3(0, 0.70, 0), r * 0.55 + Vector3(0, 0.84, 0), 0.008, 0.003, 5)
	for i in 6:
		var u := Vector3(0.036, 0, 0).rotated(Vector3.UP, TAU * i / 6.0)
		var v := Vector3(0.036, 0, 0).rotated(Vector3.UP, TAU * (i + 1) / 6.0)
		for t: Array in [[Vector3(0, 0.66, 0), u + Vector3(0, 0.74, 0), v + Vector3(0, 0.74, 0)], [Vector3(0, 0.86, 0), v + Vector3(0, 0.74, 0), u + Vector3(0, 0.74, 0)]]:
			for q: Vector3 in t:
				g.add_vertex(q)
	var luz := StandardMaterial3D.new()
	luz.resource_name = "cristal"
	return _fecha([h, _nome("madeira"), a, _nome("latao"), g, luz])


static func _turfa() -> ArrayMesh:
	var s := _st()
	var n := 0
	for y in 4:
		for i in 4 - y:
			cx(s, Vector3((i - (3 - y) * 0.5) * 0.36, 0.09 + y * 0.17, 0.05 * sin(n * 2.1)), Vector3(0.33, 0.16, 0.62), Vector3(0, 0.12 * sin(n * 5.0), 0))
			n += 1
	return _fecha([s, pano(Color(0.30, 0.20, 0.13))])


static func _minerio() -> ArrayMesh:
	var s := _st()
	var f := _st()
	for i in 5:
		var a := TAU * i / 5.0
		cx(s, Vector3(cos(a) * 0.34, 0.16, sin(a) * 0.3), Vector3(0.42, 0.44, 0.38), Vector3(a, a * 2.0, 0.4))
	cx(s, Vector3(0, 0.36, 0), Vector3(0.44, 0.5, 0.4), Vector3(0.5, 0.4, 0.2))
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		cx(f, Vector3(cos(a) * 0.42, 0.24 + 0.16 * sin(i * 2.0), sin(a) * 0.38), Vector3(0.15, 0.10, 0.13), Vector3(a, i, 0.6))
	return _fecha([s, laje(), f, bronze()])


static func _virote() -> ArrayMesh:
	var m := _st()
	var f := _st()
	tubo(m, Vector3(0, 0, 0.9), Vector3(0, 0, -0.7), 0.022, 0.02, 5)
	tubo(f, Vector3(0, 0, -0.7), Vector3(0, 0, -1.02), 0.045, 0.004, 4)
	return _fecha([m, madeira_clara(), f, ferro()])

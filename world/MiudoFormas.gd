class_name MiudoFormas
extends RefCounted
## As malhas pequenas do chão, montadas por contas: nenhuma vem de ficheiro. Cor e carta no COLOR, claro e vento no UV
## (ver shaders/miudo.gdshader). `fina` é a de perto; a outra, com menos faces, serve ao longe.

const PROPRIA := 0.0
const ROCHA := 1.0 / 3.0
const TERRA := 2.0 / 3.0
const RELVA := 1.0

static var _s: SurfaceTool
static var _r := RandomNumberGenerator.new()


static func da(nome: String, fina: bool) -> ArrayMesh:
	_s = SurfaceTool.new()
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_r.seed = hash(nome)
	Callable(MiudoFormas, "_" + nome).call(fina)
	_s.generate_normals()
	return _s.commit()


static func _tri(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	for p: Vector3 in [a, b, c]:
		_s.set_smooth_group(-1)
		_s.set_color(cor)
		_s.set_uv(Vector2(0, 1))
		_s.add_vertex(p)


static func _ponto(raio: float) -> Vector3:
	var p := Vector2.from_angle(_r.randf() * TAU) * raio * sqrt(_r.randf())
	return Vector3(p.x, 0, p.y)


## Pedra achatada: anel em baixo, anel em cima, tampa. As faces ficam secas, a direito.
static func _pedra(o: Vector3, t: Vector3, cor: Color, lados := 5) -> void:
	var a: Array[Vector3] = []
	var b: Array[Vector3] = []
	var g := _r.randf() * TAU
	for i in lados:
		var d := Vector3(cos(g + TAU * i / lados), 0, sin(g + TAU * i / lados))
		a.append(o + d * t * _r.randf_range(0.8, 1.15) + Vector3.DOWN * t.y * 0.3)
		b.append(o + d * t * _r.randf_range(0.45, 0.75) + Vector3.UP * t.y * _r.randf_range(0.75, 1.1))
	for i in lados:
		var j := (i + 1) % lados
		_tri(a[i], b[i], a[j], cor)
		_tri(a[j], b[i], b[j], cor)
		if i > 1:
			_tri(b[0], b[i], b[i - 1], cor)


## Pau ou osso de três faces entre dois pontos.
static func _vara(a: Vector3, b: Vector3, ra: float, rb: float, cor: Color, lados := 3) -> void:
	var d := (b - a).normalized()
	var u := (Vector3.UP.cross(d) if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for i in lados:
		var q := u.rotated(d, TAU * i / lados)
		var w := u.rotated(d, TAU * (i + 1) / lados)
		_tri(a + q * ra, a + w * ra, b + q * rb, cor)
		_tri(a + w * ra, b + w * rb, b + q * rb, cor)


static func _vert(p: Vector3, uv: Vector2, cor: Color) -> void:
	_s.set_smooth_group(-1)
	_s.set_color(cor)
	_s.set_uv(uv)
	_s.add_vertex(p)


## Folha dobrada pelo veio, da raiz para a ponta. `n` 1: quatro faces; mais: sobe e cai em `n` pedaços.
static func _lamina(o: Vector3, rumo: Vector3, longo: float, largo: float, sobe: float, cai: float, n: int, cor: Color) -> void:
	var l := Vector3(-rumo.z, 0, rumo.x) * largo
	var no := func(t: float) -> Vector3: return o + rumo * longo * t + Vector3.UP * (sobe * t - cai * t * t)
	var meio: Array[float] = [0.0, 0.42, 1.0]
	if n > 1:
		meio = [0.0, 0.3, 0.68, 1.0]
	for i in meio.size() - 1:
		var a: Vector3 = no.call(meio[i])
		var b: Vector3 = no.call(meio[i + 1])
		var wa := 0.0 if i == 0 else (1.0 if i == 1 else 0.72)
		var wb := 1.0 if i == 0 else (0.72 if i == 1 and n > 1 else 0.0)
		for lado: float in [-1.0, 1.0]:
			var c := a + l * lado * wa + Vector3.UP * largo * 0.35 * wa
			var d := b + l * lado * wb + Vector3.UP * largo * 0.35 * wb
			if wb > 0.0:
				_vert(a, Vector2(0, 0.66), cor)
				_vert(b, Vector2(0, 0.70), cor)
				_vert(d, Vector2(0, 1.12), cor)
			if wa > 0.0:
				_vert(a, Vector2(0, 0.66), cor)
				_vert(d, Vector2(0, 1.0), cor)
				_vert(c, Vector2(0, 1.12), cor)


## Fronde de feto: um arco com pares de penas que diminuem para a ponta.
static func _fronde(rumo: Vector3, longo: float, sobe: float, cai: float, pares: int, cor: Color) -> void:
	var l := Vector3(-rumo.z, 0, rumo.x)
	var no := func(t: float) -> Vector3: return rumo * longo * t + Vector3.UP * (sobe * t - cai * t * t)
	for i in pares:
		var t := 0.12 + 0.80 * i / pares
		var a: Vector3 = no.call(t)
		var b: Vector3 = no.call(t + 0.95 / pares)
		var w := longo * 0.30 * (1.0 - t * 0.82)
		for lado: float in [-1.0, 1.0]:
			_vert(a, Vector2(1, 0.62), cor)
			_vert(b, Vector2(1, 0.72), cor)
			_vert(a.lerp(b, 0.9) + l * lado * w + Vector3.DOWN * w * 0.22, Vector2(1, 1.15), cor)


static func _seixos(_f: bool) -> void:
	for i in 5:
		var t := _r.randf_range(0.04, 0.13)
		var c := _r.randf_range(0.55, 0.78)
		_pedra(_ponto(0.6), Vector3(t, t * 0.62, t * 0.86), Color(c, c, c, ROCHA), 4)


static func _penedos(f: bool) -> void:
	for i in (3 if f else 1):
		var t := _r.randf_range(0.22, 0.34) if i else 0.46
		_pedra(_ponto(0.75) if i else Vector3.ZERO, Vector3(t, t * 0.8, t * 0.9), Color(0.66, 0.66, 0.66, ROCHA), 6 if f else 4)


## Cantaria partida: blocos com um canto a menos.
static func _lascas(_f: bool) -> void:
	for i in 5:
		var o := _ponto(0.8)
		var t := Vector3(_r.randf_range(0.10, 0.24), _r.randf_range(0.05, 0.13), _r.randf_range(0.08, 0.16))
		var c := _r.randf_range(0.60, 0.76)
		_pedra(o, t, Color(c, c * 0.98, c * 0.94, PROPRIA), 4)


static func _cacos(_f: bool) -> void:
	for i in 6:
		var o := _ponto(0.42) + Vector3.UP * 0.02
		var a := _r.randf() * TAU
		var t := _r.randf_range(0.07, 0.14)
		var d := Vector3(cos(a), 0.35, sin(a)) * t
		var e := Vector3(-sin(a), -0.1, cos(a)) * t
		var cor := Color(0.72, 0.42, 0.30, PROPRIA) if i % 3 else Color(0.45, 0.50, 0.52, PROPRIA)
		_tri(o - d - e, o + d * 0.7, o - d * 0.4 + e, cor)
		_tri(o + d * 0.7, o + d + e * 0.9, o - d * 0.4 + e, cor.darkened(0.12))


static func _gravetos(_f: bool) -> void:
	for i in 4:
		var o := _ponto(0.5) + Vector3.UP * 0.025
		var d := Vector3.RIGHT.rotated(Vector3.UP, _r.randf() * TAU) * _r.randf_range(0.25, 0.5)
		var cor := Color(0.44, 0.35, 0.27, PROPRIA).lightened(_r.randf() * 0.1)
		_vara(o - d, o + d + Vector3.UP * 0.05, 0.022, 0.010, cor)
		var m := o + d * _r.randf_range(-0.2, 0.3)
		_vara(m, m + d.rotated(Vector3.UP, 0.8) * 0.45 + Vector3.UP * 0.06, 0.012, 0.005, cor)


static func _folhas(_f: bool) -> void:
	for i in 10:
		var o := _ponto(0.85) + Vector3.UP * _r.randf_range(0.02, 0.05)
		var a := _r.randf() * TAU
		var k := _r.randf()
		var cor := Color(0.66, 0.36, 0.16, PROPRIA) if k < 0.35 else (Color(0.70, 0.54, 0.22, PROPRIA) if k < 0.6 else Color(0.52, 0.50, 0.34, RELVA))
		_lamina(o, Vector3(cos(a), 0, sin(a)), _r.randf_range(0.13, 0.22), 0.055, _r.randf_range(-0.02, 0.07), 0.05, 1, cor)


static func _cogumelos(_f: bool) -> void:
	for i in 3:
		var o := _ponto(0.22)
		var h := _r.randf_range(0.10, 0.24)
		var r := h * _r.randf_range(0.42, 0.62)
		_vara(o + Vector3.DOWN * 0.03, o + Vector3.UP * h, r * 0.24, r * 0.18, Color(0.84, 0.80, 0.70, PROPRIA))
		var cor := Color(0.72, 0.28, 0.20, PROPRIA) if i else Color(0.62, 0.44, 0.30, PROPRIA)
		var topo := o + Vector3.UP * (h + r * 0.5)
		for k in 6:
			var u := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
			var v := Vector3(cos(TAU * (k + 1) / 6.0), 0, sin(TAU * (k + 1) / 6.0))
			var c := o + Vector3.UP * h
			var m := c + Vector3.UP * r * 0.34
			_tri(c + u * r, m + u * r * 0.7, c + v * r, cor)
			_tri(c + v * r, m + u * r * 0.7, m + v * r * 0.7, cor)
			_tri(topo, m + v * r * 0.7, m + u * r * 0.7, cor.lightened(0.08))


static func _fetos(_f: bool) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + _r.randf() * 0.7
		var l := _r.randf_range(0.42, 0.68)
		_fronde(Vector3(cos(a), 0, sin(a)), l, l * 1.15, l * 0.85, 5, Color(0.56, 0.62, 0.40, RELVA))


static func _rosetas(_f: bool) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + _r.randf() * 0.4
		_lamina(Vector3.UP * 0.02, Vector3(cos(a), 0, sin(a)), _r.randf_range(0.14, 0.24), 0.05, 0.10, 0.09, 2, Color(0.62, 0.68, 0.50, RELVA))


static func _conchas(_f: bool) -> void:
	for i in 5:
		var o := _ponto(0.5)
		var r := _r.randf_range(0.035, 0.08)
		var cor := Color(0.88, 0.80, 0.72, PROPRIA).lerp(Color(0.80, 0.58, 0.54, 0.0), _r.randf())
		var g := _r.randf() * TAU
		for k in 5: # leque
			var u := Vector3(cos(g + k * 0.5), 0, sin(g + k * 0.5)) * r * 1.6
			var v := Vector3(cos(g + k * 0.5 + 0.5), 0, sin(g + k * 0.5 + 0.5)) * r * 1.6
			_tri(o + Vector3.UP * r * 0.7, o + v, o + u, cor.darkened(0.12 * (k % 2)))
	for i in 4: # algas
		var a := _r.randf() * TAU
		_lamina(_ponto(0.4) + Vector3.UP * 0.02, Vector3(cos(a), 0, sin(a)), 0.34, 0.03, 0.03, 0.03, 2, Color(0.30, 0.36, 0.20, PROPRIA))


static func _ossos(_f: bool) -> void:
	var cor := Color(0.82, 0.78, 0.68, PROPRIA)
	for i in 4: # costelas
		var x := -0.25 + i * 0.16
		var m := Vector3(x, 0.24 - absf(i - 1.5) * 0.03, 0.10)
		_vara(Vector3(x, 0.02, -0.12), m, 0.018, 0.016, cor)
		_vara(m, Vector3(x + 0.03, 0.05, 0.26), 0.016, 0.007, cor)
	_vara(Vector3(-0.36, 0.03, -0.13), Vector3(0.34, 0.03, -0.11), 0.026, 0.018, cor.darkened(0.1))
	_vara(Vector3(0.2, 0.02, 0.4), Vector3(0.55, 0.03, 0.28), 0.02, 0.026, cor)
	_pedra(Vector3(0.52, 0.06, -0.12), Vector3(0.10, 0.12, 0.09), cor, 6)
	_pedra(Vector3(0.62, 0.03, -0.12), Vector3(0.05, 0.05, 0.05), cor.darkened(0.08), 4)


## O que ficou de uma luta: setas cravadas e uma lâmina partida.
static func _ferros(_f: bool) -> void:
	for i in 3:
		var o := _ponto(0.5)
		var c := o + Vector3(_r.randf_range(-0.25, 0.25), _r.randf_range(0.42, 0.62), _r.randf_range(-0.25, 0.25))
		_vara(o, c, 0.012, 0.012, Color(0.46, 0.36, 0.26, PROPRIA))
		var d := (c - o).normalized()
		var s := d.cross(Vector3.RIGHT).normalized() * 0.035
		for q: Vector3 in [s, s.rotated(d, TAU / 3.0), s.rotated(d, TAU * 2.0 / 3.0)]:
			_tri(c - d * 0.14, c - d * 0.03 + q, c - d * 0.01, Color(0.52, 0.20, 0.18, PROPRIA))
	var p := Vector3(0.3, 0.0, -0.2)
	var e := Vector3(0.05, 0, 0.02)
	_tri(p - e, p + Vector3(0.10, 0.5, 0.05) - e * 0.8, p + e, Color(0.50, 0.48, 0.48, PROPRIA))
	_tri(p + e, p + Vector3(0.10, 0.5, 0.05) - e * 0.8, p + Vector3(0.12, 0.42, 0.05) + e * 0.8, Color(0.62, 0.60, 0.60, PROPRIA))


static func _cristais(_f: bool) -> void:
	for i in 5:
		var o := _ponto(0.24)
		var d := (Vector3.UP + o * 2.2).normalized()
		var h := _r.randf_range(0.16, 0.46)
		var r := h * 0.17
		var cor := Color(0.52, 0.66, 0.86, PROPRIA).lerp(Color(0.62, 0.52, 0.84, 0.0), _r.randf())
		_vara(o - d * 0.05, o + d * h * 0.7, r, r * 0.8, cor, 5)
		_vara(o + d * h * 0.7, o + d * h, r * 0.8, 0.002, cor.lightened(0.18), 5)


static func _gelo(_f: bool) -> void:
	for i in 4:
		var t := _r.randf_range(0.12, 0.30)
		_pedra(_ponto(0.7), Vector3(t, t * 0.34, t * 0.8), Color(0.80, 0.86, 0.95, PROPRIA))


static func _troncos(f: bool) -> void:
	var cor := Color(0.46, 0.38, 0.30, PROPRIA)
	var a := Vector3(-1.0, 0.10, 0.0)
	var b := Vector3(1.1, 0.16, 0.12)
	_vara(a, b, 0.19, 0.14, cor, 7 if f else 4)
	if not f:
		return
	for q: Array in [[a, (a - b).normalized(), 0.19], [b, (b - a).normalized(), 0.14]]: # topos cortados
		var u := Vector3.UP.cross(q[1]).normalized() * float(q[2])
		for i in 7:
			_tri(q[0], q[0] + u.rotated(q[1], TAU * i / 7.0), q[0] + u.rotated(q[1], TAU * (i + 1) / 7.0), Color(0.68, 0.56, 0.40, PROPRIA))
	_vara(Vector3(0.3, 0.2, 0.05), Vector3(0.55, 0.5, 0.35), 0.05, 0.02, cor)
	for i in 3: # orelhas-de-pau
		var o := Vector3(-0.5 + i * 0.4, 0.2 + i * 0.03, 0.17)
		_lamina(o, Vector3(0, 0, 1), 0.12, 0.07, 0.01, 0.0, 1, Color(0.74, 0.56, 0.34, PROPRIA))
	for i in 4:
		var t := _r.randf_range(0.06, 0.11)
		_pedra(Vector3(-0.8 + i * 0.5, 0.24, _r.randf_range(-0.06, 0.06)), Vector3(t * 1.4, t * 0.5, t), Color(0.46, 0.56, 0.34, RELVA))

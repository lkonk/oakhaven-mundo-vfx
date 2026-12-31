class_name StructurePlinthBuilder
extends RefCounted
## Alicerces: mede o chão por baixo de uma construção e enterra-lhe um embasamento de pedra,
## com a forma da base, para nada ficar no ar numa encosta. Não conhece jogo nem ficheiros.

## Quanto o embasamento sobe por dentro da parede, e quanto sai para fora dela.
const ENCAIXE := 0.35
const SAI := 0.18
## O fundo fica entre estas medidas abaixo do chão no centro (`origin_ground`).
const FUNDO_MIN := 4.0
const FUNDO_MAX := 12.0
const PEDRA := Color(0.43, 0.43, 0.43)
const PENEDO := Color(0.36, 0.38, 0.42)
## Feitios: pedra aparelhada, penedo (por baixo de rocha) e estacas (por baixo de madeira no alto).
enum { SILHAR, FRAGA, ESTACAS }


## A base de uma construção: retângulo rodado e o que se mediu do chão por baixo dele.
class Base:
	var centro := Vector2.ZERO ## x, z
	var meia := Vector2.ONE
	var giro := 0.0
	var topo := 0.0 ## altura onde assenta a construção
	var origem := 0.0 ## chão no centro (origin_ground)
	var baixo := 0.0 ## o ponto mais fundo de todos os medidos
	var alto := 0.0
	var feitio := 0

	func ponto(a: float, b: float) -> Vector2:
		return centro + Vector2(a * meia.x, b * meia.y).rotated(giro)

	## O maior vão entre a base e o chão.
	func folga() -> float:
		return topo - baixo

	## Desce sempre abaixo do ponto mais fundo, e fica entre os 4 e os 12 m abaixo do chão ao centro.
	func fundo() -> float:
		return minf(clampf(baixo - 1.0, origem - FUNDO_MAX, origem - FUNDO_MIN), baixo - 0.5)


## Mede o chão nos cantos e no centro. Bases grandes medem-se também a meio, de 4 em 4 metros.
static func mede(centro: Vector2, meia: Vector2, giro: float, topo: float, chao: Callable) -> Base:
	var r := Base.new()
	r.centro = centro
	r.meia = meia
	r.giro = giro
	r.topo = topo
	r.origem = chao.call(centro.x, centro.y)
	r.baixo = r.origem
	r.alto = r.origem
	var nx := maxi(ceili(meia.x / 2.0), 1)
	var nz := maxi(ceili(meia.y / 2.0), 1)
	for i in nx + 1:
		for k in nz + 1:
			var q := r.ponto(i * 2.0 / nx - 1.0, k * 2.0 / nz - 1.0)
			var y: float = chao.call(q.x, q.y)
			r.baixo = minf(r.baixo, y)
			r.alto = maxf(r.alto, y)
	return r


## O mesmo, a partir da caixa de uma construção.
static func amostra(a: AABB, chao: Callable) -> Base:
	var c := a.get_center()
	return mede(Vector2(c.x, c.z), Vector2(a.size.x, a.size.z) * 0.5, 0.0, a.position.y, chao)


## O retângulo mais pequeno que cobre estes pontos (x, z): [centro, meia, giro].
static func abraca(pontos: PackedVector2Array) -> Array:
	var c := Geometry2D.convex_hull(pontos)
	var melhor := [Vector2.ZERO, Vector2.ZERO, 0.0]
	var area := INF
	for i in range(1, c.size()):
		var g := (c[i] - c[i - 1]).angle()
		var r := Rect2(c[0].rotated(-g), Vector2.ZERO)
		for p in c:
			r = r.expand(p.rotated(-g))
		if r.get_area() < area and r.size.length_squared() > 0.01:
			area = r.get_area()
			melhor = [r.get_center().rotated(g), r.size * 0.5, g]
	return melhor


## Junta o embasamento ao desenho.
static func ergue(k: KitRuina, b: Base) -> void:
	match b.feitio:
		ESTACAS: _estacas(k, b)
		FRAGA: _talude(k, b, KitRuina.ROCHA, PENEDO, 0.12)
		_: _talude(k, b, KitRuina.SILHARIA, PEDRA, 0.05)


## Quatro panos inclinados e uma soleira por cima.
static func _talude(k: KitRuina, b: Base, pad: int, cor: Color, abre: float) -> void:
	var cimo := b.topo + ENCAIXE
	var fundo := b.fundo()
	var m := b.meia + Vector2.ONE * SAI
	var f := m + Vector2.ONE * minf((cimo - fundo) * abre, 1.4)
	var alto: Array[Vector3] = []
	var pe: Array[Vector3] = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var a := b.centro + (m * s).rotated(b.giro)
		var c := b.centro + (f * s).rotated(b.giro)
		alto.append(Vector3(a.x, b.topo + 0.04, a.y))
		pe.append(Vector3(c.x, fundo, c.y))
	for i in 4:
		var j := (i + 1) % 4
		var fora := (alto[i] + alto[j]) * 0.5 - Vector3(b.centro.x, alto[i].y, b.centro.y)
		k.quad(pe[i], pe[j], alto[j], alto[i], fora, pad, cor)
	k.quad(alto[0], alto[1], alto[2], alto[3], Vector3.UP, KitRuina.TALHADA if pad == KitRuina.SILHARIA else pad, cor * 1.15)


## Pés de madeira com travessas em cruz; os muito estreitos são um poste só.
static func _estacas(k: KitRuina, b: Base) -> void:
	var fundo := b.baixo - 1.5
	var grosso := clampf(minf(b.meia.x, b.meia.y) * 0.24, 0.12, 0.36)
	if b.meia.x < 0.5 and b.meia.y < 0.5:
		k.trave(Vector3(b.centro.x, fundo, b.centro.y), Vector3(b.centro.x, b.topo + 0.3, b.centro.y), 0.13, 0.13)
		return
	var pes: Array[Vector2] = []
	for s: Vector2 in [Vector2(-0.82, -0.82), Vector2(0.82, -0.82), Vector2(0.82, 0.82), Vector2(-0.82, 0.82)]:
		var q := b.ponto(s.x, s.y)
		pes.append(q)
		var fora := (q - b.centro) * 0.16
		k.trave(Vector3(q.x + fora.x, fundo, q.y + fora.y), Vector3(q.x, b.topo + 0.25, q.y), grosso, grosso)
	var alt := b.topo - b.baixo
	for i in 4:
		var a := pes[i]
		var c := pes[(i + 1) % 4]
		k.trave(Vector3(a.x, b.topo - 0.12, a.y), Vector3(c.x, b.topo - 0.12, c.y), 0.2, 0.26)
		k.trave(Vector3(a.x, b.baixo + alt * 0.25, a.y), Vector3(c.x, b.topo - alt * 0.12, c.y), 0.12, 0.18)
		k.trave(Vector3(c.x, b.baixo + alt * 0.25, c.y), Vector3(a.x, b.topo - alt * 0.12, a.y), 0.12, 0.18)


## As caixas sólidas (avental) do embasamento. As rodadas cortam-se em fatias alinhadas com o mundo.
static func avental(b: Base) -> Array[AABB]:
	var r: Array[AABB] = []
	if b.feitio == ESTACAS: # passa-se por entre as estacas; só elas param
		var pes := [Vector2.ZERO] if b.meia.x < 0.5 and b.meia.y < 0.5 else [Vector2(-0.88, -0.88), Vector2(0.88, -0.88), Vector2(0.88, 0.88), Vector2(-0.88, 0.88)]
		for s: Vector2 in pes:
			var q := b.ponto(s.x, s.y)
			r.append(AABB(Vector3(q.x - 0.2, b.baixo - 1.0, q.y - 0.2), Vector3(0.4, b.topo - b.baixo + 1.0, 0.4)))
		return r
	var fundo := b.fundo()
	var torto := absf(sin(b.giro * 2.0)) > 0.06
	var n := clampi(ceili(maxf(b.meia.x, b.meia.y) * 2.0 / 0.9), 1, 14) if torto else 1
	var ao_comprido := b.meia.x >= b.meia.y
	var largo := minf(b.meia.x, b.meia.y)
	var m := clampi(ceili(largo * 2.0 / 0.9), 1, 10) if torto else 1
	for i in n:
		for j in m:
			var u := Vector2((i + 0.5) * 2.0 / n - 1.0, (j + 0.5) * 2.0 / m - 1.0)
			var q := b.ponto(u.x, u.y) if ao_comprido else b.ponto(u.y, u.x)
			var l := Vector2(b.meia.x / n, b.meia.y / m) if ao_comprido else Vector2(b.meia.x / m, b.meia.y / n)
			if absf(sin(b.giro)) > 0.707 and not torto:
				l = Vector2(l.y, l.x)
			elif torto:
				l = Vector2.ONE * maxf(l.x, l.y) * (absf(cos(b.giro)) + absf(sin(b.giro))) # os quadrados direitos tapam o torto
			r.append(AABB(Vector3(q.x - l.x, fundo, q.y - l.y), Vector3(l.x * 2.0, b.topo - fundo, l.y * 2.0)))
	return r

class_name BeiraPecas
extends RefCounted
## O que se encontra à beira do caminho e o que se vê de longe, feito com o `KitRuina`: marcos de légua, carroças,
## acampamentos, alminhas, muros caídos, lampiões das pontes, poldras nos vaus, torres, aquedutos e naves em ruína.
## Cada peça nasce de um ponto do chão, um giro e uma semente: a mesma semente dá sempre a mesma peça.
## A frente é o lado da estrada (+Z local). As caixas sólidas ficam em `kit.caixas`, as luzes em `luzes`.

const TIPOS: Array[String] = ["legua", "carroca", "acampa", "alminha", "muro", "colunas", "cerca", "lampiao", "arco", "gaiola", "campas", "poldras", "torre", "aqueduto", "nave"]
const LONGE: Array[String] = ["torre", "aqueduto", "nave"] ## as que se veem a mais de um quilómetro
const PALHA := Color(0.52, 0.43, 0.24)
const LONA := Color(0.46, 0.38, 0.30)
const MADEIRA_VELHA := Color(0.30, 0.25, 0.22)
const OSSO := Color(0.62, 0.58, 0.48)

var kit: KitRuina
var chao: Callable
var luzes: Array[Dictionary] = [] ## {p, c, f, r}
var agua := 0.0 ## nível da água, para as poldras
var _pe := Vector3.ZERO
var _b := Basis.IDENTITY
var _giro := 0.0


func _init(k: KitRuina, c: Callable) -> void:
	kit = k
	chao = c


func ergue(tipo: String, x: float, z: float, giro: float, semente: int) -> void:
	kit.sorte.seed = semente
	_pe = Vector3(x, chao.call(x, z), z)
	_giro = giro
	_b = Basis(Vector3.UP, giro)
	call("_" + tipo)


## O chão a `x` metros para o lado e `z` para a frente, mais `y`.
func _em(x: float, z: float, y := 0.0) -> Vector3:
	var q := _pe + _b * Vector3(x, 0, z)
	q.y = float(chao.call(q.x, q.z)) + y
	return q


## O mesmo ponto, à altura do pé da peça: para o que é direito.
func _de(x: float, y: float, z: float) -> Vector3:
	return _pe + _b * Vector3(x, y, z)


func _r(a: float, b: float) -> float:
	return kit.sorte.randf_range(a, b)


func _solido(p: Vector3, l: float, alto: float) -> void:
	kit.caixas.append(AABB(p - Vector3(l * 0.5, 1.5, l * 0.5), Vector3(l, alto + 1.5, l)))


func _luz(p: Vector3, cor: Color, forca: float, raio: float) -> void:
	luzes.append({"p": p, "c": cor, "f": forca, "r": raio})


func _pedra() -> Color:
	return KitRuina.PEDRA.lerp(KitRuina.PEDRA_FRIA, kit.sorte.randf())


# ---------- Beira da estrada ----------

func _legua() -> void:
	var cor := _pedra()
	kit.bloco(_de(0, -1.2, 0), Vector3(1.3, 1.45, 1.1), KitRuina.TALHADA, KitRuina.PEDRA_FRIA, _giro)
	kit.bloco(_de(0, 0.25, 0), Vector3(0.95, 0.22, 0.75), KitRuina.TALHADA, cor, _giro)
	kit.bloco(_de(0, 0.47, 0), Vector3(0.62, 1.55, 0.42), KitRuina.TALHADA, KitRuina.CLARA, _giro, 0.86)
	kit.bloco(_de(0, 2.02, 0), Vector3(0.72, 0.16, 0.52), KitRuina.TALHADA, cor, _giro)
	kit.bloco(_de(0, 2.18, 0), Vector3(0.5, 0.42, 0.36), KitRuina.TALHADA, KitRuina.CLARA, _giro, 0.1)
	# a placa das letras, funda, e três riscos por légua
	kit.bloco(_de(0, 1.15, 0.2), Vector3(0.38, 0.52, 0.06), KitRuina.ESCURO, Color(0.20, 0.20, 0.23), _giro)
	for i in 3:
		kit.bloco(_de(0, 1.25 + i * 0.14, 0.235), Vector3(0.26 - 0.05 * i, 0.035, 0.03), KitRuina.FERRO, Color(0.62, 0.50, 0.28), _giro)
	kit.entulho(_pe, 1.5, 5, chao, 0.28)
	_solido(_pe, 0.9, 2.3)


func _roda(p: Vector3, eixo: Vector3, raio: float) -> void:
	var s := eixo.cross(Vector3.UP).normalized() if absf(eixo.y) < 0.9 else Vector3.RIGHT
	var w := eixo.cross(s).normalized()
	var ant := p + s * raio
	for i in range(1, 11):
		var a := TAU * i / 10.0
		var q := p + (s * cos(a) + w * sin(a)) * raio
		kit.trave(ant, q, 0.13, 0.11, KitRuina.TABUA, MADEIRA_VELHA)
		if i % 2 == 0:
			kit.trave(p, q, 0.06, 0.06, KitRuina.TABUA, KitRuina.MADEIRA)
		ant = q
	kit.trave(p - eixo * 0.14, p + eixo * 0.14, 0.2, 0.2, KitRuina.FERRO, Color(0.25, 0.25, 0.28))


## Um cilindro de `lados` faces entre dois pontos, com os topos: barris, troncos, tambores de coluna.
func _rolo(a: Vector3, b: Vector3, ra: float, rb: float, lados: int, pad: int, cor: Color, topo := Color(0, 0, 0, 0)) -> void:
	var d := (b - a).normalized()
	var s := (Vector3.UP.cross(d) if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var w := d.cross(s).normalized()
	for i in lados:
		var u := TAU * i / lados
		var v := TAU * (i + 1) / lados
		var p := s * cos(u) + w * sin(u)
		var q := s * cos(v) + w * sin(v)
		kit.quad(a + p * ra, a + q * ra, b + q * rb, b + p * rb, p + q, pad, cor)
		var t := topo if topo.a > 0.0 else cor
		kit.quad(b, b + p * rb, b + q * rb, b, d, pad, t)
		kit.quad(a, a + p * ra, a + q * ra, a, -d, pad, t)


func _barril(p: Vector3, deitado: bool) -> void:
	var e := Basis(Vector3.UP, _r(0, TAU)) * Vector3(0.9, 0.0, 0.0) if deitado else Vector3(0, 0.95, 0)
	var a := p + (Vector3.UP * 0.33 - e * 0.5 if deitado else Vector3.DOWN * 0.08)
	var ferro := Color(0.26, 0.26, 0.29)
	_rolo(a, a + e * 0.5, 0.27, 0.36, 9, KitRuina.TABUA, KitRuina.MADEIRA, MADEIRA_VELHA)
	_rolo(a + e, a + e * 0.5, 0.27, 0.36, 9, KitRuina.TABUA, KitRuina.MADEIRA, MADEIRA_VELHA)
	for x: float in [0.18, 0.74]:
		_rolo(a + e * x, a + e * (x + 0.08), 0.345, 0.345, 9, KitRuina.FERRO, ferro)


## Tombada para o lado, com um eixo partido e a carga no chão.
func _carroca() -> void:
	var cai := _r(0.16, 0.30)
	var h := 0.62
	var f := func(x: float, z: float, y := 0.0) -> Vector3: return _de(x, h + y - x * 0.0 + z * cai, z)
	for i in 6:
		var z := -0.75 + i * 0.3
		if i != 4:
			kit.trave(f.call(-1.5, z), f.call(1.5 - _r(0, 0.5), z), 0.27, 0.07)
	for z: float in [-0.8, 0.8]:
		kit.trave(f.call(-1.6, z), f.call(1.6, z), 0.1, 0.14, KitRuina.TABUA, MADEIRA_VELHA)
		for i in 4:
			var x := -1.4 + i * 0.93
			kit.trave(f.call(x, z), f.call(x, z * 1.15, 0.75 if i != 2 or z < 0.0 else 0.4), 0.08, 0.08)
		kit.trave(f.call(-1.5, z * 1.08, 0.45), f.call(1.4 if z < 0.0 else 0.3, z * 1.08, 0.45), 0.06, 0.2)
	kit.trave(f.call(1.4, -0.35), _em(3.6, -0.5, 0.12), 0.1, 0.1)
	kit.trave(f.call(1.4, 0.35), _em(3.5, 0.55, 0.12), 0.1, 0.1)
	kit.trave(f.call(0.1, -1.1, -0.1), f.call(0.1, 1.05, -0.1), 0.12, 0.12, KitRuina.TABUA, MADEIRA_VELHA)
	_roda(f.call(0.1, 1.12, -0.12), _b * Vector3(0, -cai, 1).normalized(), 0.72)
	_roda(_em(-1.9, -1.9, 0.12), Vector3(0.1, 1, 0.08).normalized(), 0.72)
	_barril(_em(-2.4, 0.9), false)
	_barril(_em(2.3, 1.5), true)
	kit.bloco(_em(-2.0, 1.8, -0.15), Vector3(0.7, 0.6, 0.55), KitRuina.TABUA, KitRuina.MADEIRA, _giro + 0.5)
	kit.bloco(_em(1.0, 2.1, -0.15), Vector3(0.8, 0.45, 0.5), KitRuina.SILHARIA, PALHA, _giro + 1.1, 0.75)
	_solido(_em(-0.8, 0), 1.8, 1.5)
	_solido(_em(0.8, 0), 1.8, 1.5)


## Tenda, troncos à roda da brasa, uma panela e o que ficou para trás.
func _acampa() -> void:
	var a := 1.75
	var tras := -2.6
	var y := maxf(_em(-1.3, tras).y, _em(1.3, tras).y) - _pe.y
	for lado: float in [-1.0, 1.0]:
		var p: Array[Vector3] = [_em(lado * 1.35, tras - 1.3, -0.05), _em(lado * 1.35, tras + 1.3, -0.05), _de(0, y + a, tras + 1.3), _de(0, y + a - 0.12, tras - 1.3)]
		kit.quad(p[0], p[1], p[2], p[3], _b * Vector3(lado, 0.6, 0), KitRuina.ESCURO, LONA)
		kit.quad(p[0], p[1], p[2], p[3], _b * Vector3(-lado, -0.6, 0), KitRuina.ESCURO, LONA * 0.45)
		kit.trave(_em(lado * 0.75, tras + 1.36, -0.2), _de(-lado * 0.12, y + a + 0.3, tras + 1.36), 0.07, 0.07)
		kit.trave(_em(lado * 0.75, tras - 1.36, -0.2), _de(-lado * 0.12, y + a + 0.2, tras - 1.36), 0.07, 0.07)
	kit.trave(_de(0, y + a, tras - 1.5), _de(0, y + a + 0.1, tras + 1.6), 0.08, 0.08)
	kit.bloco(_em(0.3, tras + 0.1, -0.05), Vector3(0.8, 0.14, 1.8), KitRuina.ESCURO, PALHA * 0.7, _giro)
	var f := _em(0, 0.9)
	for i in 9:
		var g := TAU * i / 9.0
		var q := _em(cos(g) * 0.62, 0.9 + sin(g) * 0.62, -0.12)
		kit.bloco(q, Vector3(0.3, _r(0.24, 0.34), 0.24), KitRuina.ROCHA, KitRuina.PEDRA_FRIA, g, 0.8)
	for i in 4:
		var g := _r(0, TAU)
		kit.trave(f + Vector3(cos(g), 0.04, sin(g)) * 0.42, f + Vector3(-cos(g), 0.26, -sin(g)) * Vector3(0.2, 1, 0.2), 0.11, 0.11, KitRuina.BRASA if i < 2 else KitRuina.TABUA, Color(0.9, 0.36, 0.12) if i < 2 else Color(0.12, 0.10, 0.10))
	for i in 3:
		var g := TAU * i / 3.0 + 0.3
		kit.trave(f + Vector3(cos(g) * 0.75, 0, sin(g) * 0.75), f + Vector3(0, 1.35, 0), 0.05, 0.05, KitRuina.TABUA, MADEIRA_VELHA)
	kit.bloco(f + Vector3.UP * 0.55, Vector3(0.32, 0.26, 0.32), KitRuina.FERRO, Color(0.16, 0.16, 0.18), 0.4, 1.15)
	_rolo(_em(-1.9, 0.2, 0.18), _em(-1.5, 1.9, 0.18), 0.21, 0.18, 7, KitRuina.TABUA, MADEIRA_VELHA, KitRuina.MADEIRA * 1.3)
	_rolo(_em(1.7, 0.1, 0.18), _em(1.9, 1.6, 0.18), 0.19, 0.21, 7, KitRuina.TABUA, MADEIRA_VELHA, KitRuina.MADEIRA * 1.3)
	_barril(_em(-2.0, -1.4), false)
	kit.bloco(_em(2.1, -1.5, -0.1), Vector3(0.7, 0.55, 0.5), KitRuina.TABUA, KitRuina.MADEIRA, _giro + 0.4)
	_solido(_em(0, tras), 2.2, 1.7)
	_luz(f + Vector3.UP * 0.5, Color(1.0, 0.56, 0.24), 3.0, 11.0)


func _alminha() -> void:
	kit.bloco(_de(0, -1.4, 0), Vector3(1.5, 1.6, 1.3), KitRuina.TALHADA, KitRuina.PEDRA_FRIA, _giro)
	kit.bloco(_de(0, 0.2, 0), Vector3(0.9, 1.1, 0.7), KitRuina.SILHARIA, _pedra(), _giro, 0.94)
	for lado: float in [-1.0, 1.0]:
		kit.bloco(_de(lado * 0.36, 1.3, 0), Vector3(0.18, 0.75, 0.66), KitRuina.TALHADA, KitRuina.CLARA, _giro)
	kit.bloco(_de(0, 1.3, -0.26), Vector3(0.6, 0.75, 0.14), KitRuina.ESCURO, Color(0.13, 0.13, 0.17), _giro)
	kit.bloco(_de(0, 2.05, 0), Vector3(1.15, 0.14, 0.95), KitRuina.TALHADA, KitRuina.CLARA, _giro)
	kit.bloco(_de(0, 2.19, 0), Vector3(1.05, 0.5, 0.85), KitRuina.TALHADA, _pedra(), _giro, 0.12)
	kit.bloco(_de(0, 2.55, 0), Vector3(0.1, 0.55, 0.1), KitRuina.FERRO, Color(0.24, 0.24, 0.27), _giro)
	kit.bloco(_de(0, 2.8, 0), Vector3(0.36, 0.09, 0.09), KitRuina.FERRO, Color(0.24, 0.24, 0.27), _giro)
	for i in 3:
		var p := _de(-0.18 + i * 0.18, 1.3, 0.12 + 0.05 * (i % 2))
		var h := _r(0.10, 0.24)
		kit.bloco(p, Vector3(0.07, h, 0.07), KitRuina.TALHADA, Color(0.80, 0.72, 0.55), _giro)
		kit.bloco(p + Vector3.UP * h, Vector3(0.05, 0.11, 0.05), KitRuina.LUME, Color(1.0, 0.72, 0.34), _giro, 0.2)
	_luz(_de(0, 1.55, 0.35), Color(1.0, 0.70, 0.36), 2.2, 8.0)
	kit.entulho(_pe, 1.8, 6, chao, 0.3)
	_solido(_pe, 1.1, 2.4)


## Muro de campo, de pedra solta, comido aos bocados. Cada troço assenta no seu chão.
func _muro() -> void:
	var n := 5 + kit.sorte.randi() % 4
	var falta := kit.sorte.randi() % n
	for i in n:
		var x := (i - (n - 1) * 0.5) * 1.55
		var alto := _r(0.75, 1.25) * (0.45 if absi(i - falta) == 1 else 1.0) * (0.6 if i == 0 or i == n - 1 else 1.0)
		if i == falta:
			kit.entulho(_em(x, 0.5), 1.2, 7, chao, 0.42)
			continue
		var cor := _pedra()
		var p := _em(x, _r(-0.08, 0.08), -1.0)
		kit.bloco(p, Vector3(1.7, 1.0 + alto, 0.75), KitRuina.SILHARIA, cor, _giro + _r(-0.05, 0.05), 0.9)
		for k in 2:
			kit.bloco(p + _b * Vector3(-0.4 + k * 0.8, 0.95 + alto, _r(-0.1, 0.1)), Vector3(_r(0.45, 0.75), _r(0.16, 0.3), 0.55), KitRuina.TALHADA, KitRuina.CLARA * _r(0.8, 1.0), _giro + _r(-0.2, 0.2), 0.85)
		if kit.sorte.randf() < 0.5:
			kit.hera(p + _b * Vector3(0, 1.0, 0.36), 1.4, alto, _b * Vector3(0, 0, 1))
		_solido(p + Vector3.UP, 1.65, alto)


func _colunas() -> void:
	for i in 4:
		var x := -3.6 + i * 2.4
		var alto := _r(1.0, 4.6) if i != 1 else _r(4.0, 5.2)
		var p := _em(x, 0)
		var cor := _pedra()
		kit.bloco(p + Vector3.DOWN * 1.2, Vector3(1.3, 1.55, 1.3), KitRuina.TALHADA, KitRuina.PEDRA_FRIA, _giro)
		var y := 0.35
		while y < alto:
			var t := minf(_r(0.8, 1.2), alto - y + 0.1)
			var fora := Vector3(_r(-0.03, 0.03), 0, _r(-0.03, 0.03))
			_rolo(p + Vector3.UP * y + fora, p + Vector3.UP * (y + t) + fora, 0.46, 0.445, 10, KitRuina.TALHADA, cor * _r(0.92, 1.1), KitRuina.CLARA)
			y += t
		if i == 1:
			kit.bloco(p + Vector3.UP * (y - 0.06), Vector3(1.25, 0.4, 1.25), KitRuina.TALHADA, KitRuina.CLARA, _giro)
			kit.hera(p + _b * Vector3(0, 0.4, 0.42), 0.8, y - 0.6, _b * Vector3(0, 0, 1))
		_solido(p, 0.95, y)
	for i in 3: # o fuste que tombou, em tambores
		var x := -0.6 + i * 1.25
		_rolo(_em(x, 1.9 + i * 0.22, 0.28), _em(x + 1.1, 2.1 + i * 0.22, 0.28), 0.45, 0.45, 10, KitRuina.TALHADA, KitRuina.PEDRA, KitRuina.CLARA)
	kit.entulho(_em(0, 1.4), 3.6, 9, chao, 0.5)


func _cerca() -> void:
	var n := 7 + kit.sorte.randi() % 4
	var ant := Vector3.INF
	for i in n:
		var x := (i - (n - 1) * 0.5) * 1.7
		var p := _em(x, _r(-0.1, 0.1))
		var cai := _b * Vector3(_r(-0.16, 0.16), 0, _r(-0.14, 0.2))
		var alto := _r(1.05, 1.45)
		kit.trave(p + Vector3.DOWN * 0.5, p + Vector3.UP * alto + cai, 0.15, 0.15, KitRuina.TABUA, MADEIRA_VELHA)
		if ant != Vector3.INF and kit.sorte.randf() < 0.86:
			kit.trave(ant + Vector3.UP * 0.95, p + Vector3.UP * (0.92 if kit.sorte.randf() < 0.85 else 0.1), 0.07, 0.15)
			if kit.sorte.randf() < 0.8:
				kit.trave(ant + Vector3.UP * 0.5, p + Vector3.UP * 0.48, 0.07, 0.15)
		ant = p
		_solido(p, 0.35, 1.1)


## Poste com lanterna de ferro: marca as cabeças das pontes.
func _lampiao() -> void:
	kit.bloco(_de(0, -1.0, 0), Vector3(0.75, 1.35, 0.75), KitRuina.TALHADA, _pedra(), _giro, 0.86)
	kit.trave(_de(0, 0.2, 0), _de(_r(-0.08, 0.08), 3.0, 0), 0.18, 0.18, KitRuina.TABUA, MADEIRA_VELHA)
	kit.trave(_de(0, 2.8, -0.15), _de(0, 2.8, 0.85), 0.11, 0.11, KitRuina.TABUA, MADEIRA_VELHA)
	kit.trave(_de(0, 2.2, 0.05), _de(0, 2.75, 0.55), 0.08, 0.08, KitRuina.TABUA, MADEIRA_VELHA)
	var p := _de(0, 2.15, 0.75)
	var ferro := Color(0.20, 0.20, 0.23)
	kit.trave(p + Vector3.UP * 0.42, p + Vector3.UP * 0.65, 0.03, 0.03, KitRuina.FERRO, ferro)
	kit.bloco(p + Vector3.UP * 0.34, Vector3(0.36, 0.14, 0.36), KitRuina.FERRO, ferro, _giro, 0.3)
	kit.bloco(p + Vector3.DOWN * 0.04, Vector3(0.32, 0.05, 0.32), KitRuina.FERRO, ferro, _giro)
	kit.bloco(p, Vector3(0.18, 0.32, 0.18), KitRuina.LUME, Color(1.0, 0.70, 0.32), _giro, 0.8)
	for i in 4:
		var q := p + _b * Vector3(0.13 * (1 if i < 2 else -1), 0, 0.13 * (1 if i % 2 else -1))
		kit.trave(q, q + Vector3.UP * 0.35, 0.03, 0.03, KitRuina.FERRO, ferro)
	_solido(_pe, 0.5, 2.6)
	_luz(p + Vector3.UP * 0.15, Color(1.0, 0.68, 0.34), 3.4, 13.0)


## Um vão de ogiva sozinho, com metade do outro caída.
func _arco() -> void:
	var cor := _pedra()
	for lado: float in [-1.0, 1.0]:
		var p := _em(lado * 2.1, 0)
		var y := _pe.y - 1.6
		kit.bloco(Vector3(p.x, minf(y, p.y - 1.0), p.z), Vector3(1.5, _pe.y + 0.6 - minf(y, p.y - 1.0), 1.6), KitRuina.TALHADA, KitRuina.PEDRA_FRIA, _giro)
		_solido(p, 1.2, 3.6)
	kit.ogiva(_pe, 2.9, 2.9, 1.1, 0.9, _giro, cor, 0.4)
	for lado: float in [-1.0, 1.0]:
		kit.bloco(_de(lado * 2.1, 0.5, 0), Vector3(1.05, 4.9 if lado < 0.0 else 3.4, 1.2), KitRuina.SILHARIA, cor, _giro, 0.95)
	kit.bloco(_de(3.6, -1.2, 0), Vector3(2.0, _r(2.4, 3.2), 0.9), KitRuina.SILHARIA, _pedra(), _giro, 0.9)
	_solido(_em(3.5, 0), 2.1, 1.6)
	kit.hera(_de(-2.1, 0.6, 0.62), 1.2, 4.4, _b * Vector3(0, 0, 1))
	kit.entulho(_em(3.2, 1.6), 2.6, 10, chao, 0.55)


## Gaiola de ferro num poste, com o que resta de quem lá ficou.
func _gaiola() -> void:
	kit.trave(_de(0, -0.8, 0), _de(0.1, 4.4, 0), 0.24, 0.24, KitRuina.TABUA, MADEIRA_VELHA)
	kit.trave(_de(0, 4.1, -0.3), _de(0, 4.2, 1.35), 0.16, 0.16, KitRuina.TABUA, MADEIRA_VELHA)
	kit.trave(_de(0, 3.2, 0.05), _de(0, 4.05, 0.8), 0.1, 0.1, KitRuina.TABUA, MADEIRA_VELHA)
	var p := _de(0, 1.75, 1.15)
	var ferro := Color(0.27, 0.21, 0.19)
	kit.trave(p + Vector3.UP * 1.8, p + Vector3.UP * 2.4, 0.04, 0.04, KitRuina.FERRO, ferro)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var q := Vector3(cos(a), 0, sin(a)) * 0.4
		var w := Vector3(cos(b), 0, sin(b)) * 0.4
		kit.trave(p + q, p + q + Vector3.UP * 1.4, 0.035, 0.035, KitRuina.FERRO, ferro)
		kit.trave(p + q + Vector3.UP * 1.4, p + Vector3.UP * 1.8, 0.035, 0.035, KitRuina.FERRO, ferro)
		for y: float in [0.0, 0.7, 1.4]:
			kit.trave(p + q + Vector3.UP * y, p + w + Vector3.UP * y, 0.05, 0.05, KitRuina.FERRO, ferro)
	kit.bloco(p, Vector3(0.5, 0.05, 0.5), KitRuina.TABUA, MADEIRA_VELHA, _giro)
	kit.bloco(p + _b * Vector3(0.1, 0.05, 0.05), Vector3(0.2, 0.22, 0.24), KitRuina.TALHADA, OSSO, _giro + 0.7, 0.85)
	kit.trave(p + _b * Vector3(-0.2, 0.1, -0.1), p + _b * Vector3(0.15, 0.1, -0.2), 0.05, 0.05, KitRuina.TALHADA, OSSO)
	_solido(_pe, 0.45, 3.0)


## Campas de beira de estrada: montes de terra com cruzes de pau e uma vela.
func _campas() -> void:
	var n := 3 + kit.sorte.randi() % 3
	for i in n:
		var x := (i - (n - 1) * 0.5) * 1.75
		var z := _r(-0.4, 0.4)
		kit.bloco(_em(x, z + 0.4, -0.25), Vector3(0.95, 0.5, 1.9), KitRuina.ROCHA, Color(0.33, 0.27, 0.22), _giro + _r(-0.08, 0.08), 0.62)
		var p := _em(x, z - 0.75)
		var cai := _b * Vector3(_r(-0.2, 0.2), 0, _r(-0.12, 0.12))
		if i % 3 == 1:
			kit.bloco(p + Vector3.DOWN * 0.5, Vector3(0.7, _r(1.2, 1.6), 0.18), KitRuina.TALHADA, _pedra(), _giro + _r(-0.1, 0.1), 0.85)
		else:
			var alto := _r(1.0, 1.4)
			kit.trave(p + Vector3.DOWN * 0.4, p + Vector3.UP * alto + cai, 0.11, 0.11, KitRuina.TABUA, MADEIRA_VELHA)
			var m := p + Vector3.UP * alto * 0.72 + cai * 0.72
			kit.trave(m - _b.x * 0.36, m + _b.x * 0.36 + Vector3.UP * _r(-0.1, 0.1), 0.09, 0.09, KitRuina.TABUA, MADEIRA_VELHA)
	var v := _em(0.3, 1.5)
	kit.bloco(v, Vector3(0.09, 0.2, 0.09), KitRuina.TALHADA, Color(0.80, 0.72, 0.55))
	kit.bloco(v + Vector3.UP * 0.2, Vector3(0.06, 0.12, 0.06), KitRuina.LUME, Color(1.0, 0.72, 0.34), 0.0, 0.2)
	_luz(v + Vector3.UP * 0.4, Color(1.0, 0.70, 0.36), 1.4, 6.0)


## Poldras: pedras de passar o vau a pé enxuto. O rio corre ao longo de X, passa-se ao longo de Z.
func _poldras() -> void:
	var z := -13.0
	while z < 13.0:
		var p := _em(_r(-0.18, 0.18), z)
		if p.y < agua + 0.12:
			var topo := agua + _r(0.16, 0.26)
			kit.bloco(Vector3(p.x, p.y - 0.8, p.z), Vector3(_r(1.15, 1.4), topo - p.y + 0.8, _r(0.95, 1.15)), KitRuina.ROCHA, _pedra(), _giro + _r(-0.3, 0.3), 0.88)
			kit.caixas.append(AABB(Vector3(p.x - 0.6, topo - 1.4, p.z - 0.6), Vector3(1.2, 1.4, 1.2)))
		z += 1.35


# ---------- Ao longe ----------

func _torre() -> void:
	var raio := _r(4.2, 5.4)
	var alto := _r(20.0, 28.0)
	var falha := kit.sorte.randi() % 12
	var cota := func(i: int) -> float:
		var d := absi(posmod(i - falha + 6, 12) - 6)
		return _pe.y + (alto if d > 3 else alto * (0.42 + 0.17 * d) + 1.2 * (i % 2))
	kit.torre(_pe, raio, 12, cota, kit.sorte.randi() % 12, 7.0)
	for i in 3: # cachorros e o piso que resta por dentro
		var a := TAU * i / 3.0 + _giro
		kit.bloco(_pe + Vector3(cos(a) * (raio - 1.5), alto * 0.4, sin(a) * (raio - 1.5)), Vector3(1.0, 0.4, 1.0), KitRuina.TALHADA, KitRuina.CLARA, a)
	kit.entulho(_pe + _b * Vector3(0, 0, raio + 2.5), 6.0, 22, chao, 1.1)
	kit.entulho(_pe, raio + 4.0, 14, chao, 0.7)
	kit.hera(_pe + Vector3(0, 1.5, raio + 0.1), 3.0, alto * 0.45, Vector3.BACK)
	# uma vigia que nunca se apagou
	var l := _pe + Vector3(0, alto * 0.62, 0)
	kit.bloco(l, Vector3(0.9, 0.35, 0.9), KitRuina.FERRO, Color(0.2, 0.2, 0.22), 0.0, 1.3)
	kit.trave(l + Vector3(-raio + 0.6, 0, 0), l + Vector3(raio - 0.6, 0, 0), 0.3, 0.3)
	kit.bloco(l + Vector3.UP * 0.35, Vector3(0.7, 0.8, 0.7), KitRuina.LUME, Color(1.0, 0.56, 0.22), 0.6, 0.1)
	_luz(l + Vector3.UP, Color(1.0, 0.60, 0.28), 4.5, 18.0)


func _aqueduto() -> void:
	var n := 5
	var passo := 7.2
	var reto := _r(8.0, 10.0)
	var cor := _pedra()
	var y := -1e9
	for i in n + 1:
		y = maxf(y, _em((i - n * 0.5) * passo, 0).y)
	for i in n + 1:
		var x := (i - n * 0.5) * passo
		var p := _em(x, 0)
		var topo := y + reto
		if i == n:
			topo = p.y + _r(4.0, 6.0)
		kit.bloco(p + Vector3.DOWN * 3.0, Vector3(3.0, 4.2, 3.4), KitRuina.SILHARIA, KitRuina.PEDRA_FRIA, _giro, 0.92)
		kit.bloco(p + Vector3.UP * 1.2, Vector3(2.0, topo - p.y - 1.2, 2.4), KitRuina.SILHARIA, cor, _giro, 0.97)
		_solido(p, 2.6, topo - p.y)
	for i in n - 1:
		var x := (i - n * 0.5 + 0.5) * passo
		var q := _de(x, y - _pe.y + reto - 1.2, 0)
		kit.ogiva(q, passo - 2.0, 1.2, 2.3, 1.3, _giro, cor)
		var cimo := q.y + 1.2 + (passo - 2.0) * 0.86
		kit.bloco(Vector3(q.x, cimo + 0.6, q.z), Vector3(passo + 0.1, 0.35, 2.9), KitRuina.TALHADA, KitRuina.CLARA, _giro)
		if i != 2:
			for lado: float in [-1.0, 1.0]:
				kit.bloco(Vector3(q.x, cimo + 0.95, q.z) + _b * Vector3(0, 0, lado * 1.05), Vector3(passo, 1.1, 0.5), KitRuina.SILHARIA, cor, _giro)
	kit.entulho(_em((n * 0.5 - 0.5) * passo, 0), 5.5, 26, chao, 1.2)
	kit.hera(_de(-n * 0.5 * passo + passo, 1.0, 1.25), 1.8, reto - 2.0, _b * Vector3(0, 0, 1))


## A empena de uma catedral que ficou de pé: três naves, janela alta com vitral partido, contrafortes.
func _nave() -> void:
	var cor := _pedra()
	var reto := _r(8.5, 10.5)
	var pe := _pe.y - 3.0
	var cimo := kit.ogiva(_de(0, 0, 0), 6.2, reto, 1.8, 2.4, _giro, cor, 3.0)
	for lado: float in [-1.0, 1.0]:
		var alto := cimo + (3.4 if lado < 0.0 else -2.2)
		kit.bloco(Vector3(_de(lado * 4.3, 0, 0).x, pe, _de(lado * 4.3, 0, 0).z), Vector3(2.6, alto + 3.0, 2.2), KitRuina.SILHARIA, cor, _giro, 0.96)
		kit.bloco(_de(lado * 4.3, alto, 0), Vector3(2.0, 2.6 if lado < 0.0 else 0.6, 1.8), KitRuina.TALHADA, KitRuina.CLARA, _giro, 0.15 if lado < 0.0 else 0.8)
		_solido(_em(lado * 4.3, 0), 2.6, alto)
		for z: float in [1.9, 3.1]: # contraforte em dois lanços
			var p := _em(lado * 4.4, z, -1.5)
			kit.bloco(p, Vector3(1.5, (reto if z < 2.0 else reto * 0.55) + 1.5, 1.4), KitRuina.SILHARIA, KitRuina.PEDRA_FRIA, _giro, 0.86)
		_solido(_em(lado * 4.4, 2.3), 2.5, reto * 0.5)
		_solido(_em(lado * 5.9, 0), 1.0, 5.0)
		# as naves de lado: um vão mais baixo, um inteiro e outro meio
		var m := _em(lado * 8.0, 0)
		kit.ogiva(Vector3(m.x, _pe.y, m.z), 3.6, 4.6, 1.4, 1.4, _giro, cor, 3.0, 1.0 if lado < 0.0 else 0.5)
		kit.bloco(_em(lado * 10.7, 0, -2.0), Vector3(1.7, (8.6 if lado < 0.0 else 3.4) + 2.0, 1.7), KitRuina.SILHARIA, cor, _giro, 0.94)
		_solido(_em(lado * 10.7, 0), 1.8, 6.0 if lado < 0.0 else 3.0)
	# pedra rendada e o que sobra do vitral
	for x: float in [-2.4, -0.8, 0.8, 2.4]: # pelo vão grande não se passa: tem peitoril e colunelos
		_solido(_em(x, 0), 1.7, 6.0)
	for x: float in [-1.55, 0.0, 1.55]:
		kit.bloco(_de(x, 0.0, 0), Vector3(0.26, reto + (4.6 if x == 0.0 else 3.2), 0.4), KitRuina.TALHADA, KitRuina.CLARA, _giro)
	kit.bloco(_de(0, 2.4, 0), Vector3(6.2, 0.4, 0.5), KitRuina.TALHADA, KitRuina.CLARA, _giro)
	for i in 4:
		if i == 2:
			continue
		var x := -2.32 + i * 1.55
		var h := _r(2.6, reto - 3.4)
		for lado: float in [-1.0, 1.0]:
			kit.quad(_de(x - 0.68, 2.8, 0.05 * lado), _de(x + 0.68, 2.8, 0.05 * lado), _de(x + 0.68, 2.8 + h, 0.05 * lado), _de(x - 0.68, 2.8 + h * 0.86, 0.05 * lado), _b * Vector3(0, 0, lado), KitRuina.VITRAL, Color(0.42, 0.34, 0.62))
	for i in 4: # o arranque das colunas da nave, para trás
		for lado: float in [-1.0, 1.0]:
			var p := _em(lado * 4.3, -4.5 - i * 4.0)
			var alto := maxf(_r(0.6, 6.5) - i * 0.6, 0.7)
			kit.bloco(p + Vector3.DOWN * 1.5, Vector3(1.7, 2.0, 1.7), KitRuina.TALHADA, KitRuina.PEDRA_FRIA, _giro)
			kit.bloco(p + Vector3.UP * 0.5, Vector3(1.1, alto, 1.1), KitRuina.SILHARIA, cor, _giro, 0.95)
			_solido(p, 1.2, alto + 0.5)
	kit.entulho(_em(5.5, -3.0), 6.5, 26, chao, 1.0)
	kit.hera(_de(-4.3, 1.0, 1.12), 2.2, reto, _b * Vector3(0, 0, 1))
	_luz(_de(0, 1.6, -2.0), Color(0.72, 0.60, 1.0), 2.6, 14.0)

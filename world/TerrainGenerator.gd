class_name TerrainGenerator
extends MapaRelevo
## Relevo do mapa de 1 x 1 km. Matemática pura: a mesma pergunta dá sempre a mesma resposta,
## em qualquer linha de execução. Terreno, plantas, casas, inimigos e mapa em papel perguntam aqui.
## x cresce para leste, z para sul. A cidade fica no meio; o paul e o mar, a sul.

const LADO := 1024.0
const CIDADE := Vector2(0, 60)
const RAIO_CIDADE := 66.0
const ALTO_CIDADE := 6.0
## A calçada: do portão do mar até à Porta Afogada.
const CALCADA_DE := 126.0
const CALCADA_ATE := 432.0
const ALTO_CALCADA := -0.9
const GRADE := 32.0

## Pontos de cada estrada. "dique" = passa por cima da água.
const ESTRADAS: Array[Dictionary] = [
	{"largo": 3.0, "p": [[0, -4], [8, -60], [-6, -130], [26, -200], [2, -265], [-26, -318], [-30, -352]]},
	{"largo": 2.4, "p": [[4, -40], [-60, -52], [-120, -62], [-168, -62], [-215, -60], [-285, -34], [-308, 30], [-300, 62]]},
	{"largo": 2.0, "p": [[-285, -34], [-330, -62], [-362, -92]]},
	{"largo": 2.6, "p": [[7, -52], [70, -76], [122, -94], [190, -62], [246, 22], [282, 96]]},
	{"largo": 2.4, "p": [[122, -94], [182, -172], [238, -252], [296, -312]]},
	{"largo": 2.2, "p": [[2, -265], [-70, -290], [-124, -302], [-164, -302], [-235, -280], [-322, -206], [-362, -92]]},
	{"largo": 1.7, "dique": true, "p": [[0, 236], [-80, 252], [-160, 282], [-214, 292]]},
	{"largo": 1.7, "dique": true, "p": [[0, 304], [92, 312], [172, 300], [212, 296]]},
	{"largo": 2.0, "p": [[282, 96], [262, 170], [228, 240], [212, 296]]},
]
## Subida máxima das estradas (metros por metro).
const RAMPA := 0.34
## Pontes sobre o rio: z de cada uma (ficam ao longo de x).
const PONTES: Array[float] = [-62.0, -302.0]

var _largo := FastNoiseLite.new()
var _segs: Array[PackedFloat32Array] = [] # x0 z0 h0 x1 z1 h1 largo
var _casa_seg := {} # quadrado de 32 m -> índices
var _casa_base := {}


func _init(cfg: MundoConfig) -> void:
	super(cfg)
	_largo.seed = cfg.semente + 21
	_largo.frequency = 0.0052
	_largo.fractal_octaves = 3
	for e in ESTRADAS:
		_traca(e)


## Linha central do rio: x para cada z.
func rio_x(z: float) -> float:
	return -160.0 + 26.0 * sin(z * 0.0135 + 0.4) + 7.0 * sin(z * 0.041)


## 1 = plenamente dentro da terra. mata, campo, cinza, paul, serra.
func terra(x: float, z: float) -> Dictionary:
	var n := _largo.get_noise_2d(x + 400.0, z) * 60.0
	var paul := smoothstep(118.0, 172.0, z + n * 0.5 + 24.0 * smoothstep(90.0, 0.0, absf(x)) * -1.0)
	var serra := smoothstep(-215.0, -300.0, z + n) * smoothstep(190.0, 120.0, x + n)
	var cinza := smoothstep(150.0, 215.0, x + n) * smoothstep(-175.0, -235.0, z + n * 0.6)
	var mata := smoothstep(-185.0, -225.0, x + n * 0.5) * (1.0 - paul) * (1.0 - serra * 0.7)
	var campo := smoothstep(70.0, 130.0, x + n) * (1.0 - cinza) * (1.0 - paul) * (1.0 - serra)
	return {"mata": mata, "campo": campo, "cinza": cinza, "paul": paul, "serra": serra}


func altura(x: float, z: float) -> float:
	var h := _com_estradas(x, z)
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	if _casa_base.has(k):
		for i: int in _casa_base[k]:
			var b := bases[i]
			var d := Vector2(x - b.x, z - b.y).length()
			if d < b.z * 1.55 + 1.5:
				h = lerpf(b.w, h, smoothstep(b.z, b.z * 1.55 + 1.5, d))
	return h


## Aplana um círculo. `alto` = NAN usa a altura que o chão já tem ali.
func assenta(x: float, z: float, raio: float, alto := NAN) -> float:
	var h := alto if not is_nan(alto) else _com_estradas(x, z)
	bases.append(Vector4(x, z, raio, h))
	var a := raio * 1.55 + 2.0
	for i in range(floori((x - a) / GRADE), floori((x + a) / GRADE) + 1):
		for j in range(floori((z - a) / GRADE), floori((z + a) / GRADE) + 1):
			(_casa_base.get_or_add(Vector2i(i, j), []) as Array).append(bases.size() - 1)
	return h


func junta_base(x: float, z: float, raio: float) -> void:
	assenta(x, z, raio)


## Distância à estrada mais próxima (99 se longe).
func ate_estrada(x: float, z: float) -> float:
	var melhor := 99.0
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	if _casa_seg.has(k):
		for i: int in _casa_seg[k]:
			melhor = minf(melhor, _dist(_segs[i], x, z).x - _segs[i][6])
	if z > CALCADA_DE - 6.0 and z < CALCADA_ATE:
		melhor = minf(melhor, absf(x) - 3.4)
	return melhor


func estrada(x: float, z: float) -> float:
	var f := _suave.get_noise_2d(x * 5.0, z * 5.0)
	var v := 1.0 - smoothstep(-0.3, 1.5, ate_estrada(x, z) + f * 1.6)
	var dx := Vector2(x - CIDADE.x, z - CIDADE.y)
	if dx.length() < RAIO_CIDADE - 4.0: # ruas e praça da cidade
		var rua := 1.0 - smoothstep(3.6, 5.6, absf(x) + f * 1.5)
		var travessa := 1.0 - smoothstep(2.6, 4.4, absf(z - CIDADE.y) + f * 1.5)
		var praca := 1.0 - smoothstep(15.0, 19.0, dx.length() + f * 3.0)
		v = maxf(v, maxf(praca, maxf(rua, travessa)))
	return v


func normal(x: float, z: float) -> Vector3:
	var e := 1.0
	return Vector3(altura(x - e, z) - altura(x + e, z), 2.0 * e, altura(x, z - e) - altura(x, z + e)).normalized()


func humidade(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.2, 2.2, altura(x, z) - NIVEL_AGUA)


# ---------- Camadas ----------

## O chão bruto: colinas, serras, paul e mar. Sem estradas nem rio.
func _bruto(x: float, z: float) -> float:
	var t := terra(x, z)
	var h := 7.0 + _largo.get_noise_2d(x, z) * 13.0 + _suave.get_noise_2d(x, z) * 2.6
	h = lerpf(h, 6.5 + _largo.get_noise_2d(x, z) * 6.0 + _suave.get_noise_2d(x, z) * 1.2, t.campo)
	h = lerpf(h, 12.0 + _suave.get_noise_2d(x * 1.3, z * 1.3) * 5.0, t.cinza)
	var serra: float = t.serra
	if serra > 0.0:
		var c := _crista.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + 0.5
		h += serra * (10.0 + 20.0 * c)
	# socalcos: a pedra parte-se em degraus nas encostas altas
	var passo := 7.0
	var q := h / passo + _suave.get_noise_2d(x * 0.6, z * 0.6) * 0.5
	var degrau := (floorf(q) + smoothstep(0.52, 0.94, q - floorf(q))) * passo
	h = lerpf(h, degrau - _suave.get_noise_2d(x * 0.6, z * 0.6) * 0.5 * passo, clampf(serra * 0.85 + 0.3 * float(t.mata) + 0.25 * float(t.cinza), 0.0, 0.85))
	# a cidade está num outeiro, com espaço à volta
	var dc := Vector2(x - CIDADE.x, z - CIDADE.y).length()
	h = lerpf(ALTO_CIDADE, h, smoothstep(RAIO_CIDADE + 6.0, RAIO_CIDADE + 58.0, dc))
	# paul: ilhotas de lama entre poças
	var ilhas := -4.7 + _suave.get_noise_2d(x * 1.7 + 90.0, z * 1.7) * 3.4 + _largo.get_noise_2d(x * 2.0, z * 2.0 + 70.0) * 2.0
	h = lerpf(h, ilhas, float(t.paul) * smoothstep(RAIO_CIDADE + 3.0, RAIO_CIDADE + 22.0, dc))
	# montes que fecham o mapa a norte, leste e oeste
	var beira := maxf(maxf(absf(x), -z), 0.0)
	var m := smoothstep(408.0, 505.0, beira + _suave.get_noise_2d(x, z) * 10.0) * (1.0 - smoothstep(300.0, 430.0, z) * 0.55)
	h += m * (26.0 + 72.0 * (_crista.get_noise_2d(x * 0.75, z * 0.75) * 0.5 + 0.5))
	# mar aberto
	return lerpf(h, -16.0, smoothstep(430.0, 500.0, z + _suave.get_noise_2d(x, z) * 12.0) * (1.0 - m * 0.8))


func _com_estradas(x: float, z: float) -> float:
	var h := _bruto(x, z)
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	if _casa_seg.has(k):
		var perto := 99.0
		var alvo := 0.0
		var soma := 0.0
		for i: int in _casa_seg[k]:
			var s := _segs[i]
			var d := _dist(s, x, z)
			var a := d.x - s[6]
			if a > 9.0:
				continue
			var w := 1.0 / (0.05 + maxf(a, 0.0) ** 2.0)
			alvo += lerpf(s[2], s[5], d.y) * w
			soma += w
			perto = minf(perto, a)
		if soma > 0.0:
			h = lerpf(alvo / soma, h, smoothstep(0.6, 8.0, perto))
	# o rio corta tudo, menos o paul, onde se espraia
	if z < 190.0:
		var d := absf(x - rio_x(z))
		var fundo := NIVEL_AGUA - 2.3 + _suave.get_noise_2d(x * 3.0, z * 3.0) * 0.7
		var largo := 7.4 + 1.6 * _suave.get_noise_2d(z * 1.7, 40.0)
		h = lerpf(minf(h, lerpf(NIVEL_AGUA + 3.0, h, smoothstep(largo, largo + 34.0, d))), h, smoothstep(largo + 20.0, largo + 40.0, d))
		h = lerpf(fundo, h, smoothstep(largo * 0.72, largo * 1.45, d)) if z < 130.0 else lerpf(fundo, h, maxf(smoothstep(largo * 0.72, largo * 1.45, d), smoothstep(130.0, 190.0, z)))
	# a calçada: aterro direito pelo meio da água
	if z > CALCADA_DE - 14.0 and z < CALCADA_ATE + 12.0 and absf(x) < 13.0:
		var y := lerpf(ALTO_CIDADE, ALTO_CALCADA, smoothstep(CALCADA_DE, CALCADA_DE + 34.0, z))
		var fim := smoothstep(CALCADA_ATE, CALCADA_ATE + 10.0, z)
		var lado := smoothstep(4.3, 7.4, absf(x) + _suave.get_noise_2d(x * 3.0, z * 3.0) * 0.8)
		h = lerpf(y, h, maxf(lado, fim))
	return h


func _dist(s: PackedFloat32Array, x: float, z: float) -> Vector2:
	var dx := s[3] - s[0]
	var dz := s[4] - s[1]
	var t := clampf(((x - s[0]) * dx + (z - s[1]) * dz) / maxf(dx * dx + dz * dz, 0.001), 0.0, 1.0)
	return Vector2(Vector2(x - s[0] - dx * t, z - s[1] - dz * t).length(), t)


## Curva suave pelos pontos, partida em troços de 7 m com altura alisada.
func _traca(e: Dictionary) -> void:
	var c := Curve2D.new()
	var p: Array = e.p
	for i in p.size():
		var a := Vector2(p[maxi(i - 1, 0)][0], p[maxi(i - 1, 0)][1])
		var b := Vector2(p[mini(i + 1, p.size() - 1)][0], p[mini(i + 1, p.size() - 1)][1])
		var t := (b - a) / 6.0
		c.add_point(Vector2(p[i][0], p[i][1]), -t, t)
	var n := maxi(int(c.get_baked_length() / 7.0), 2)
	var pts: Array[Vector2] = []
	var hs := PackedFloat32Array()
	for i in n + 1:
		var q := c.sample_baked(c.get_baked_length() * i / n)
		pts.append(q)
		hs.append(maxf(_bruto(q.x, q.y), ALTO_CALCADA - 1.0 if e.get("dique", false) else NIVEL_AGUA + 1.6))
	for vez in 5:
		var o := hs.duplicate()
		for i in range(1, n):
			hs[i] = (o[i - 1] + o[i] * 2.0 + o[i + 1]) * 0.25
	# nenhuma estrada sobe mais do que se sobe a pé: onde o monte é mais bruto, abre-se um corte
	# e à beira do rio todas descem à altura da ponte
	var degrau := c.get_baked_length() / n * RAMPA
	for i in n + 1:
		if pts[i].y < 190.0 and absf(pts[i].x - rio_x(pts[i].y)) < 16.0:
			hs[i] = minf(hs[i], NIVEL_AGUA + 4.4)
	for i in range(1, n + 1):
		hs[i] = minf(hs[i], hs[i - 1] + degrau)
	for i in range(n - 1, -1, -1):
		hs[i] = minf(hs[i], hs[i + 1] + degrau)
	for i in n:
		_segs.append(PackedFloat32Array([pts[i].x, pts[i].y, hs[i], pts[i + 1].x, pts[i + 1].y, hs[i + 1], e.largo]))
		var r := Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(float(e.largo) + 10.0)
		for a in range(floori(r.position.x / GRADE), floori(r.end.x / GRADE) + 1):
			for b in range(floori(r.position.y / GRADE), floori(r.end.y / GRADE) + 1):
				(_casa_seg.get_or_add(Vector2i(a, b), []) as Array).append(_segs.size() - 1)

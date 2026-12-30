class_name TerrainGenerator
extends MapaRelevo
## Relevo do mapa de 1 x 1 km. Matemática pura: a mesma pergunta dá sempre a mesma resposta,
## em qualquer linha de execução. Há uma só função de altura, `get_terrain_height(x, z)`: malha,
## colisão, pés, inimigos, adereços e mapa em papel perguntam todos aqui.
##   base     soma de ruídos lisos (vales e planícies)
##   cristas  ruído em lâmina (serras e montes que fecham o mapa)
##   socalcos degraus suaves nas encostas altas
##   máscaras estradas em vala, rio, calçada, praça e a base de cada construção
## `materia(...)` diz de que é feito o chão, e `terra(...)` em que terra se está.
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
## O que devolve `terra`.
enum { MATA, CAMPO, CINZA, PAUL, SERRA }
## O que devolve `materia`: pesos do chão, na ordem em que o material os lê.
enum { LAMA, ERVA, ROCHA, PO, VIA, SECO }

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
## Base maior do que isto (m) manda na estrada. As mais pequenas seguem o chão que a estrada lhes deixar.
const PRACA := 5.0
## Pontes sobre o rio: z de cada uma (ficam ao longo de x).
const PONTES: Array[float] = [-62.0, -302.0]

var _largo := FastNoiseLite.new()
var _soltas: Array[int] = [] # bases pequenas, à altura do chão
var _tracos: Array[Dictionary] = [] # pts largo degrau piso
var _segs: Array[PackedFloat32Array] = [] # x0 z0 h0 x1 z1 h1 largo peso0 peso1
var _casa_seg := {} # quadrado de 32 m -> índices
var _casa_base := {}
var _casa_reserva := {}
var _casa_planta := {}
var reservas: Array[Vector3] = [] # x, z, raio
var plantas: Array[PackedFloat32Array] = [] # x z cos sen meia_largura meio_fundo


func _init(cfg: MundoConfig) -> void:
	super(cfg)
	_largo.seed = cfg.semente + 21
	_largo.frequency = 0.0052
	_largo.fractal_octaves = 3
	for e in ESTRADAS:
		_traca(e)
	acerta_estradas()


## Linha central do rio: x para cada z.
func rio_x(z: float) -> float:
	return -160.0 + 26.0 * sin(z * 0.0135 + 0.4) + 7.0 * sin(z * 0.041)


## Quanto se está dentro de cada terra, de 0 a 1: [MATA, CAMPO, CINZA, PAUL, SERRA].
func terra(x: float, z: float) -> PackedFloat32Array:
	var n := _largo.get_noise_2d(x + 400.0, z) * 60.0
	var paul := smoothstep(118.0, 172.0, z + n * 0.5 - 24.0 * smoothstep(90.0, 0.0, absf(x)))
	var serra := smoothstep(-215.0, -300.0, z + n) * smoothstep(190.0, 120.0, x + n)
	var cinza := smoothstep(150.0, 215.0, x + n) * smoothstep(-175.0, -235.0, z + n * 0.6)
	var mata := smoothstep(-185.0, -225.0, x + n * 0.5) * (1.0 - paul) * (1.0 - serra * 0.7)
	var campo := smoothstep(70.0, 130.0, x + n) * (1.0 - cinza) * (1.0 - paul) * (1.0 - serra)
	return PackedFloat32Array([mata, campo, cinza, paul, serra])


## De que é feito o chão num ponto: [LAMA, ERVA, ROCHA, PO, VIA, SECO].
## VIA vai de 0 a 2: 1 é terra batida, 2 é calçada. O que falta a lama + erva + pó para 1 é manta de floresta.
func materia(x: float, z: float, y: float, inclina: float) -> PackedFloat32Array:
	var t := terra(x, z)
	var m := _suave.get_noise_2d(x * 1.4 - 300.0, z * 1.4)
	var lama := maxf(1.0 - smoothstep(0.25, 1.9, y - NIVEL_AGUA + m), t[PAUL] * smoothstep(0.05, 0.35, m + 0.05) * 0.8)
	var folhagem := clampf(t[MATA] * 1.15 + t[SERRA] * 0.35, 0.0, 1.0) * smoothstep(-0.28, 0.10, _suave.get_noise_2d(x * 0.8 + 700.0, z * 0.8))
	var po := t[CINZA]
	var erva := (1.0 - lama) * (1.0 - po) * (1.0 - folhagem * 0.9)
	var via := estrada(x, z)
	if via > 0.0:
		var d := Vector2(x - CIDADE.x, z - CIDADE.y).length()
		var laje := 1.0 - smoothstep(RAIO_CIDADE + 2.0, RAIO_CIDADE + 16.0, d + m * 10.0)
		if absf(x) < 9.0 and z > CALCADA_DE - 14.0:
			laje = 1.0
		# longe da cidade a calçada velha só aparece aos bocados
		via *= 1.0 + maxf(laje, smoothstep(0.12, 0.34, _suave.get_noise_2d(x * 1.1, z * 1.1 + 50.0)) * 0.85)
	return PackedFloat32Array([lama * (1.0 - po), erva, smoothstep(0.24, 0.42, inclina + m * 0.10), po, via, clampf(t[CAMPO] + m * 0.7 + t[SERRA] * 0.25 + 0.06, 0.0, 1.0)])


## A altura do chão, em metros. É a única conta de altura do jogo.
func get_terrain_height(x: float, z: float) -> float:
	var h := _com_estradas(x, z)
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	if _casa_base.has(k):
		for i: int in _casa_base[k]:
			var b := bases[i]
			var d := Vector2(x - b.x, z - b.y).length()
			if d < b.z * 1.55 + 1.5:
				h = lerpf(b.w, h, smoothstep(b.z, b.z * 1.55 + 1.5, d))
	return h


## Nome antigo da mesma conta, para as peças que vêm da biblioteca `mundo_vfx`.
func altura(x: float, z: float) -> float:
	return get_terrain_height(x, z)


## Aplana um círculo. `alto` = NAN usa a altura que o chão já tem ali.
func assenta(x: float, z: float, raio: float, alto := NAN) -> float:
	var h := alto if not is_nan(alto) else _com_estradas(x, z)
	if is_nan(alto) and raio < PRACA:
		_soltas.append(bases.size())
	bases.append(Vector4(x, z, raio, h))
	var a := raio * 1.55 + 2.0
	for i in range(floori((x - a) / GRADE), floori((x + a) / GRADE) + 1):
		for j in range(floori((z - a) / GRADE), floori((z + a) / GRADE) + 1):
			(_casa_base.get_or_add(Vector2i(i, j), []) as Array).append(bases.size() - 1)
	return h


func junta_base(x: float, z: float, raio: float) -> void:
	assenta(x, z, raio)


## Guarda um sítio sem mexer no chão: ali não nascem árvores nem rochas.
func reserva(x: float, z: float, raio: float) -> void:
	_mete(_casa_reserva, reservas, Vector3(x, z, raio), Rect2(x - raio - 6.0, z - raio - 6.0, raio * 2.0 + 12.0, raio * 2.0 + 12.0))


## A planta de uma construção: meia largura e meio fundo, rodados. O chão escurece à volta dela.
func planta(x: float, z: float, giro: float, meia: Vector2) -> void:
	var r := meia.length() + 3.0
	_mete(_casa_planta, plantas, PackedFloat32Array([x, z, cos(giro), sin(giro), meia.x, meia.y]), Rect2(x - r, z - r, r * 2.0, r * 2.0))


func _mete(casa: Dictionary, lista: Array, o: Variant, r: Rect2) -> void:
	lista.append(o)
	for a in range(floori(r.position.x / GRADE), floori(r.end.x / GRADE) + 1):
		for b in range(floori(r.position.y / GRADE), floori(r.end.y / GRADE) + 1):
			(casa.get_or_add(Vector2i(a, b), []) as Array).append(lista.size() - 1)


## Longe das bases (casas, praças, muros) e dos sítios reservados?
func livre(x: float, z: float, folga: float) -> bool:
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	for i: int in _casa_base.get(k, []):
		if Vector2(x - bases[i].x, z - bases[i].y).length() < bases[i].z + folga:
			return false
	for i: int in _casa_reserva.get(k, []):
		if Vector2(x - reservas[i].x, z - reservas[i].y).length() < reservas[i].z + folga:
			return false
	return true


## Distância à parede mais próxima: negativa lá dentro, 9 se não há nenhuma perto.
func ate_parede(x: float, z: float) -> float:
	var melhor := 9.0
	for i: int in _casa_planta.get(Vector2i(floori(x / GRADE), floori(z / GRADE)), []):
		var p := plantas[i]
		var dx := x - p[0]
		var dz := z - p[1]
		var q := Vector2(absf(dx * p[2] - dz * p[3]) - p[4], absf(dx * p[3] + dz * p[2]) - p[5])
		melhor = minf(melhor, q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0))
	return melhor


## A erva cresce até às paredes, mas não na praça nem dentro de casa.
func livre_de_erva(x: float, z: float) -> bool:
	return ate_parede(x, z) > 0.35


## Sombra de contacto: 1 longe das paredes, 0 encostado a elas.
func sombra(x: float, z: float) -> float:
	return smoothstep(-0.6, 2.4, ate_parede(x, z))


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
	return Vector3(get_terrain_height(x - e, z) - get_terrain_height(x + e, z), 2.0 * e, get_terrain_height(x, z - e) - get_terrain_height(x, z + e)).normalized()


func humidade(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.2, 2.2, get_terrain_height(x, z) - NIVEL_AGUA)


# ---------- Camadas ----------

## O chão bruto: colinas, serras, paul e mar. Sem estradas nem rio.
func _bruto(x: float, z: float) -> float:
	var t := terra(x, z)
	var h := 7.0 + _largo.get_noise_2d(x, z) * 13.0 + _suave.get_noise_2d(x, z) * 2.6
	h = lerpf(h, 6.5 + _largo.get_noise_2d(x, z) * 6.0 + _suave.get_noise_2d(x, z) * 1.2, t[CAMPO])
	h = lerpf(h, 12.0 + _suave.get_noise_2d(x * 1.3, z * 1.3) * 5.0, t[CINZA])
	var serra := t[SERRA]
	if serra > 0.0:
		var c := _crista.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + 0.5
		h += serra * (10.0 + 20.0 * c)
	# socalcos: a pedra parte-se em degraus nas encostas altas
	var passo := 7.0
	var q := h / passo + _suave.get_noise_2d(x * 0.6, z * 0.6) * 0.5
	var degrau := (floorf(q) + smoothstep(0.52, 0.94, q - floorf(q))) * passo
	h = lerpf(h, degrau - _suave.get_noise_2d(x * 0.6, z * 0.6) * 0.5 * passo, clampf(serra * 0.85 + 0.3 * t[MATA] + 0.25 * t[CINZA], 0.0, 0.85))
	# a cidade está num outeiro, com espaço à volta
	var dc := Vector2(x - CIDADE.x, z - CIDADE.y).length()
	h = lerpf(ALTO_CIDADE, h, smoothstep(RAIO_CIDADE + 6.0, RAIO_CIDADE + 58.0, dc))
	# paul: ilhotas de lama entre poças
	var ilhas := -4.7 + _suave.get_noise_2d(x * 1.7 + 90.0, z * 1.7) * 3.4 + _largo.get_noise_2d(x * 2.0, z * 2.0 + 70.0) * 2.0
	h = lerpf(h, ilhas, t[PAUL] * smoothstep(RAIO_CIDADE + 3.0, RAIO_CIDADE + 22.0, dc))
	# montes que fecham o mapa a norte, leste e oeste
	var beira := maxf(maxf(absf(x), -z), 0.0)
	var m := smoothstep(408.0, 505.0, beira + _suave.get_noise_2d(x, z) * 10.0) * (1.0 - smoothstep(300.0, 430.0, z) * 0.55)
	h += m * (26.0 + 72.0 * (_crista.get_noise_2d(x * 0.75, z * 0.75) * 0.5 + 0.5))
	# mar aberto
	return lerpf(h, -16.0, smoothstep(430.0, 500.0, z + _suave.get_noise_2d(x, z) * 12.0) * (1.0 - m * 0.8))


func _com_estradas(x: float, z: float) -> float:
	var h := _bruto(x, z)
	# o rio corta tudo, menos o paul, onde se espraia
	var ao_rio := 99.0
	if z < 190.0:
		var d := absf(x - rio_x(z))
		ao_rio = d
		var fundo := NIVEL_AGUA - 2.3 + _suave.get_noise_2d(x * 3.0, z * 3.0) * 0.7
		var largo := 7.4 + 1.6 * _suave.get_noise_2d(z * 1.7, 40.0)
		# entre os montes do norte o rio abre um vale largo; cá em baixo, só as margens
		var abre := 34.0 + 150.0 * smoothstep(-330.0, -470.0, z)
		h = lerpf(minf(h, lerpf(NIVEL_AGUA + 3.0, h, smoothstep(largo, largo + abre, d))), h, smoothstep(largo + abre * 0.6, largo + abre * 1.18, d))
		h = lerpf(fundo, h, smoothstep(largo * 0.72, largo * 1.45, d)) if z < 130.0 else lerpf(fundo, h, maxf(smoothstep(largo * 0.72, largo * 1.45, d), smoothstep(130.0, 190.0, z)))
	# as estradas vêm por cima: em vala no monte, em aterro no vale. Por cima da água só passa a ponte
	var k := Vector2i(floori(x / GRADE), floori(z / GRADE))
	if _casa_seg.has(k) and ao_rio > 9.5:
		var perto := 99.0
		var alvo := 0.0
		var soma := 0.0
		for i: int in _casa_seg[k]:
			var s := _segs[i]
			var d := _dist(s, x, z)
			var a := d.x - s[6]
			if a > 9.0:
				continue
			var w := lerpf(s[7], s[8], d.y) / (0.05 + maxf(a, 0.0) ** 2.0)
			alvo += lerpf(s[2], s[5], d.y) * w
			soma += w
			perto = minf(perto, a)
		if soma > 0.0:
			var e := lerpf(alvo / soma, h, smoothstep(0.6, 8.0, perto))
			# em vala: o leito gasto fica abaixo e a terra tirada faz um cômoro de cada lado
			var gasto := 1.0 - smoothstep(-1.0, 0.7, perto)
			var comoro := smoothstep(0.7, 2.4, perto) * (1.0 - smoothstep(3.0, 6.4, perto))
			e += comoro * (0.42 + 0.55 * _suave.get_noise_2d(x * 4.0, z * 4.0)) - gasto * 0.16
			h = lerpf(h, e, smoothstep(9.5, 12.5, ao_rio))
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


## Curva suave pelos pontos, partida em troços de 7 m. As alturas vêm depois, em `acerta_estradas`.
func _traca(e: Dictionary) -> void:
	var c := Curve2D.new()
	var p: Array = e.p
	for i in p.size():
		var a := Vector2(p[maxi(i - 1, 0)][0], p[maxi(i - 1, 0)][1])
		var b := Vector2(p[mini(i + 1, p.size() - 1)][0], p[mini(i + 1, p.size() - 1)][1])
		var t := (b - a) / 6.0
		c.add_point(Vector2(p[i][0], p[i][1]), -t, t)
	var n := maxi(int(c.get_baked_length() / 7.0), 2)
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(c.sample_baked(c.get_baked_length() * i / n))
	_tracos.append({"pts": pts, "largo": float(e.largo), "degrau": c.get_baked_length() / n * RAMPA, "piso": ALTO_CALCADA - 1.0 if e.get("dique", false) else NIVEL_AGUA + 1.6})


## Dá altura a todas as estradas. Corre duas vezes: ao nascer e depois de marcados os lugares, para cada
## uma chegar às praças, às pontes e às outras estradas já à altura certa e sem subir mais do que RAMPA.
func acerta_estradas() -> void:
	_segs.clear()
	_casa_seg.clear()
	for t in _tracos:
		var pts: PackedVector2Array = t.pts
		var n := pts.size() - 1
		var hs := PackedFloat32Array()
		var preso := PackedByteArray()
		var pesa := PackedFloat32Array() # a ponta que nasce noutra estrada entra nela sem fazer degrau
		for i in n + 1:
			var q := pts[i]
			var h := maxf(_bruto(q.x, q.y), t.piso)
			var fica := 0
			if q.y < 190.0 and absf(q.x - rio_x(q.y)) < 16.0:
				h = minf(h, NIVEL_AGUA + 4.4)
				fica = 1
			var peso := 1.0
			if i == 0 or i == n: # nasce ou acaba noutra estrada: à altura dela
				var perto := INF
				for s in _segs:
					var d := _dist(s, q.x, q.y)
					if d.x < minf(perto, s[6]):
						perto = d.x
						h = lerpf(s[2], s[5], d.y)
						fica = 1
						peso = 0.004
			for b in bases:
				if b.z >= PRACA and Vector2(q.x - b.x, q.y - b.y).length() < b.z * 1.25 + 1.0:
					h = b.w
					fica = 1
			hs.append(h)
			preso.append(fica)
			pesa.append(peso)
		for vez in 5:
			var o := hs.duplicate()
			for i in range(1, n):
				if not preso[i]:
					hs[i] = (o[i - 1] + o[i] * 2.0 + o[i + 1]) * 0.25
		# nenhuma sobe mais do que se sobe a pé: abre-se um corte no monte ou levanta-se um aterro no vale
		var g: float = t.degrau
		for vez in 3:
			for i in range(1, n + 1):
				if not preso[i]:
					hs[i] = clampf(hs[i], hs[i - 1] - g, hs[i - 1] + g)
			for i in range(n - 1, -1, -1):
				if not preso[i]:
					hs[i] = clampf(hs[i], hs[i + 1] - g, hs[i + 1] + g)
		for i in n:
			_segs.append(PackedFloat32Array([pts[i].x, pts[i].y, hs[i], pts[i + 1].x, pts[i + 1].y, hs[i + 1], t.largo, pesa[i], pesa[i + 1]]))
			var r := Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(float(t.largo) + 10.0)
			for a in range(floori(r.position.x / GRADE), floori(r.end.x / GRADE) + 1):
				for b in range(floori(r.position.y / GRADE), floori(r.end.y / GRADE) + 1):
					(_casa_seg.get_or_add(Vector2i(a, b), []) as Array).append(_segs.size() - 1)
	for i in _soltas:
		bases[i].w = _com_estradas(bases[i].x, bases[i].y)

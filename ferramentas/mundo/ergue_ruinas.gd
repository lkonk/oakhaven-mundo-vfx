extends SceneTree
## Ergue por código o que o mapa novo pede: pontes, a grande Calçada, a Sé dos Afogados e as seis cidades em ruínas.
## Uso: godot --headless --path . -s ferramentas/mundo/ergue_ruinas.gd -- PASTA [PARTE]
## Lê PASTA/obra.json; grava world/obras/c*.res, PASTA/novas.json e PASTA/novas_cx.bin.
## Depois: ferramentas/mapa/pacote.py e grava_mapa.gd outra vez, para as caixas e as plantas darem por elas.

const K := preload("res://world/KitRuina.gd")
const FUNDO := -9.0
const CINZA := Color(0.50, 0.49, 0.47)
const ESCURA := Color(0.31, 0.32, 0.37)
const AFOGADA := Color(0.40, 0.47, 0.47)
const AZULADA := Color(0.50, 0.57, 0.66)
const TIJOLO := Color(0.55, 0.29, 0.21)
const CAL := Color(0.70, 0.64, 0.54)
const FERRO := Color(0.17, 0.17, 0.20)
const VELHA := Color(0.33, 0.27, 0.22)

var de := ""
var mapa: MapaMundo
var pecas: Array[Dictionary] = []
var luzes: Array[Dictionary] = []
var caixas := PackedFloat32Array()
var ocupados: Array[Rect2] = []
var acaso := RandomNumberGenerator.new()


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	de = arg[0] + ("" if arg[0].ends_with("/") else "/")
	mapa = MapaMundo.new(load("res://world/dados/mundo.res"))
	var d := DirAccess.open(ObrasMundo.PASTA)
	for f in d.get_files():
		if f.begins_with("c"):
			d.remove(f)
	var obra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(de + "obra.json"))
	_pontes(obra.pontes)
	_se(Vector3(-260, 15, 1528))
	var m: Dictionary = obra.mapa
	_portagem(Vector3(-260, 9, 288))
	for n: String in ["penhalta", "rubral", "vidral", "altalua", "carvalhosa"]:
		acaso.seed = hash(n)
		ocupados.clear()
		var o := Vector3(m[n].x, 0, m[n].z)
		o.y = mapa.chao(o.x, o.z)
		call("_" + n, o)
	var f := FileAccess.open(de + "novas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"pecas": pecas, "luzes": luzes}))
	FileAccess.open(de + "novas_cx.bin", FileAccess.WRITE).store_buffer(caixas.to_byte_array())
	print("ruínas: ", pecas.size(), " peças, ", caixas.size() / 7, " caixas, ", luzes.size(), " luzes")
	quit()


## Grava um conjunto já em coordenadas do mundo. `miudo` só aparece de perto.
func _poe(k: KitRuina, miudo: KitRuina, ate := 420.0, chao_liso := false) -> void:
	if k.v.is_empty():
		return
	var cx := AABB(k.v[0], Vector3.ZERO)
	for q in k.v:
		cx = cx.expand(q)
	var o := cx.get_center().snapped(Vector3.ONE)
	o.y = snappedf(cx.position.y, 1.0)
	for x: KitRuina in [k, miudo]:
		for i in x.v.size():
			x.v[i] -= o
		for q in x.caixas:
			caixas.append_array([q.position.x, q.end.x, q.position.y, q.end.y, q.position.z, q.end.z, 0.0])
	var nome := "c%03d" % pecas.size()
	var perto := KitRuina.new()
	perto.junta(k, 0, Vector3.ZERO)
	perto.junta(miudo, 0, Vector3.ZERO)
	_grava(perto.malha(), nome + "_p")
	var meio := k.malha_de(0.9)
	var longe := k.malha_de(3.2)
	_grava(meio, nome + "_m")
	_grava(longe, nome + "_l")
	cx.position -= o
	pecas.append({"nome": nome, "o": [o.x, o.y, o.z], "c": [cx.position.x, cx.position.y, cx.position.z, cx.size.x, cx.size.y, cx.size.z],
		"ate": ate, "meio": meio != null, "longe": longe != null, "liso": chao_liso, "g": 0})
	print(nome, " ", Vector2(o.x, o.z), " ", perto.ix.size() / 3, " ", meio.surface_get_array_index_len(0) / 3 if meio else 0, " ", longe.surface_get_array_index_len(0) / 3 if longe else 0)


func _grava(m: ArrayMesh, n: String) -> void:
	if m:
		ResourceSaver.save(m, ObrasMundo.PASTA + n + ".res", ResourceSaver.FLAG_COMPRESS)


func _luz(p: Vector3, forca := 0.6) -> void:
	luzes.append({"x": snappedf(p.x, 0.01), "y": snappedf(p.y, 0.01), "z": snappedf(p.z, 0.01), "forca": forca})


func _chao(x: float, z: float) -> float:
	return mapa.chao(x, z)


## Onda de 0 a 1, para partir paredes sem as deixar iguais.
static func _onda(s: float, q: float) -> float:
	return clampf(0.5 + 0.34 * sin(s * 0.41 + q * 1.7) + 0.24 * sin(s * 1.13 + q * 3.1) + 0.12 * sin(s * 2.9 + q), 0.0, 1.0)


static func _caido(alto: float, ruina: float, q: float) -> Callable:
	return func(s: float) -> float: return alto * (1.0 - ruina * _onda(s, q))


# ------------------------------------------------------------------ pontes

func _pontes(l: Array) -> void:
	for i in l.size():
		var p: Dictionary = l[i]
		var v: Array[Vector3] = []
		for q: Array in p.v:
			v.append(Vector3(q[0], q[2], q[1]))
		# as pontas entram um pouco pela estrada dentro
		v.insert(0, v[0] + (v[0] - v[1]).slide(Vector3.UP).normalized() * 1.5)
		v.append(v[-1] + (v[-1] - v[-2]).slide(Vector3.UP).normalized() * 1.5)
		acaso.seed = 40 + i
		if p.has("calcada"):
			_calcada(v, str(p.calcada))
			continue
		var fundo := 1e9
		for q in v:
			fundo = minf(fundo, _chao(q.x, q.z) - q.y)
		if fundo < -14.0:
			_suspensa(v, i)
		elif fundo > -5.5 and i % 2 == 1:
			_madeira(v, i)
		else:
			_pedra(v, i, float(p.l) + 0.35, 13.0)


## Ponto a `s` metros do começo e a direção para o lado.
func _em(v: Array[Vector3], s: float) -> Array:
	for i in v.size() - 1:
		var l := v[i].distance_to(v[i + 1])
		if s <= l or i == v.size() - 2:
			var d := (v[i + 1] - v[i]).normalized()
			return [v[i].lerp(v[i + 1], clampf(s / l, 0.0, 1.0)), d.cross(Vector3.UP).normalized(), d]
		s -= l
	return []


func _comprido(v: Array[Vector3]) -> float:
	var l := 0.0
	for i in v.size() - 1:
		l += v[i].distance_to(v[i + 1])
	return l


## Um troço de ponte de pedra, de `s0` a `s1`, com arcos e pegões até ao fundo.
func _troco(k: KitRuina, miudo: KitRuina, v: Array[Vector3], s0: float, s1: float, g: float, arcos: int, cor: Color, falta: float, guarda := 1.05) -> void:
	var l := (s1 - s0) / arcos
	for a in arcos:
		var b0 := s0 + a * l
		var pe := minf(l * 0.13, 2.2)
		var meio: Vector3 = _em(v, b0 + l * 0.5)[0]
		var nivel := maxf(minf(_chao(meio.x, meio.z), meio.y - 3.0), -1.4)
		var n := maxi(int(l / 1.6), 6)
		var curva := func(s: float, y: float) -> float:
			var q := (s - b0 - l * 0.5) / (l * 0.5 - pe)
			if absf(q) >= 1.0:
				return -99.0
			var alto := minf(y - 1.0 - nivel, l * 0.62)
			return y - 1.0 - alto + alto * sqrt(1.0 - q * q)
		for j in n:
			var x0 := b0 + l * j / n
			var x1 := b0 + l * (j + 1) / n
			var p: Array = _em(v, x0)
			var r: Array = _em(v, x1)
			var P: Vector3 = p[0]
			var R: Vector3 = r[0]
			var h0: float = curva.call(x0, P.y)
			var h1: float = curva.call(x1, R.y)
			var chao_p := _chao(P.x, P.z) - 3.0
			var chao_r := _chao(R.x, R.z) - 3.0
			var y0 := maxf(h0, minf(chao_p, P.y - 1.0))
			var y1 := maxf(h1, minf(chao_r, R.y - 1.0))
			if h0 < -90.0 and h1 > -90.0:
				y0 = minf(y0, y1)
			var baixo := func(q: Vector3, lado: Vector3, y: float, e: float) -> Vector3: return Vector3(q.x, y, q.z) + lado * e
			for e: float in [-1.0, 1.0]:
				var f: Vector3 = p[1] * e
				k.quad(baixo.call(P, p[1], y0, g * e), baixo.call(R, r[1], y1, g * e), R + r[1] * g * e, P + p[1] * g * e, f, K.SILHARIA, cor)
				if h0 > -90.0 and h1 > -90.0:
					var u := g * e + e * 0.12
					miudo.quad(baixo.call(P, p[1], y0, u), baixo.call(R, r[1], y1, u), baixo.call(R, r[1], minf(y1 + 0.7, R.y), u), baixo.call(P, p[1], minf(y0 + 0.7, P.y), u), f, K.TALHADA, cor.lightened(0.14 + 0.07 * (j % 2)))
			k.quad(baixo.call(P, p[1], y0, -g), baixo.call(P, p[1], y0, g), baixo.call(R, r[1], y1, g), baixo.call(R, r[1], y1, -g), Vector3.DOWN, K.SILHARIA, cor.darkened(0.2))
			if (h0 < -90.0) != (h1 < -90.0): # a face do pegão virada ao vão
				var q := R if h0 < -90.0 else P
				var w: Vector3 = r[1] if h0 < -90.0 else p[1]
				var t := y1 if h0 < -90.0 else y0
				var c := (chao_r if h0 < -90.0 else chao_p)
				if t > c:
					k.quad(baixo.call(q, w, c, -g), baixo.call(q, w, c, g), baixo.call(q, w, t, g), baixo.call(q, w, t, -g), r[2] * (1.0 if h0 < -90.0 else -1.0), K.SILHARIA, cor)
			k.quad(P - p[1] * g, P + p[1] * g, R + r[1] * g, R - r[1] * g, Vector3.UP, K.CALCADA, cor.lerp(Color(0.55, 0.52, 0.46), 0.4))
			# guardas, com falhas
			for e: float in [-1.0, 1.0]:
				var partida := _onda(x0 * 0.6, e * 4.0 + b0) < falta
				var alto := 0.28 if partida else guarda
				var a0: Vector3 = P + p[1] * (g - 0.25) * e
				var a1: Vector3 = R + r[1] * (g - 0.25) * e
				k.trave(a0 + Vector3.UP * alto * 0.5, a1 + Vector3.UP * alto * 0.5, 0.5, alto, K.SILHARIA, cor.darkened(acaso.randf() * 0.12))
				if not partida:
					miudo.trave(a0 + Vector3.UP * (alto + 0.08), a1 + Vector3.UP * (alto + 0.08), 0.68, 0.18, K.TALHADA, cor.lightened(0.18))
					if absf(a0.x - a1.x) < 1.4 or absf(a0.z - a1.z) < 1.4:
						var cx := AABB(a0, Vector3.ZERO).expand(a1).grow(0.25)
						cx.size.y = maxf(a0.y, a1.y) + alto - cx.position.y
						k.caixas.append(cx)
		# talha-mares
		var t: Array = _em(v, b0)
		var T: Vector3 = t[0]
		var solo := _chao(T.x, T.z)
		if solo < T.y - 3.0:
			for e: float in [-1.0, 1.0]:
				var q: Vector3 = T + t[1] * e * g
				k.bloco(Vector3(q.x, solo - 3.0, q.z), Vector3(pe * 2.0, T.y - 1.4 - solo + 3.0, 2.4), K.SILHARIA, cor.darkened(0.08), atan2(t[1].x, t[1].z), 0.72)


func _pedra(v: Array[Vector3], i: int, g: float, vao: float) -> void:
	var k := KitRuina.new(i)
	var m := KitRuina.new(i + 90)
	var l := _comprido(v)
	var cor: Color = [CINZA, AFOGADA, CAL.darkened(0.2), ESCURA.lightened(0.12)][i % 4]
	_troco(k, m, v, 0.0, l, g, maxi(roundi(l / vao), 1), cor, 0.3)
	for s: float in [1.2, l - 1.2]:
		var p := _em(v, s)
		for e: float in [-1.0, 1.0]:
			var q: Vector3 = p[0] + p[1] * e * (g + 0.5)
			k.pilar(q, 3.4 if e > 0.0 or s > 2.0 else 2.1, 0.95, true, 5.0)
			if e > 0.0:
				_candeia(m, q + Vector3.UP * 3.5)
	_poe(k, m)


func _candeia(m: KitRuina, p: Vector3) -> void:
	m.bloco(p, Vector3(0.62, 0.12, 0.62), K.FERRO, FERRO)
	m.bloco(p + Vector3.UP * 0.12, Vector3(0.4, 0.55, 0.4), K.LUME, Color(1.0, 0.62, 0.26))
	m.bloco(p + Vector3.UP * 0.67, Vector3(0.66, 0.34, 0.66), K.FERRO, FERRO, 0.0, 0.2)
	_luz(p + Vector3.UP * 0.4, 0.5)


func _madeira(v: Array[Vector3], i: int) -> void:
	var k := KitRuina.new(i)
	var m := KitRuina.new(i + 90)
	var l := _comprido(v)
	var s := 0.0
	while s < l:
		var p := _em(v, s)
		var q: Vector3 = p[0]
		var t := 0.62
		k.trave(q - p[1] * acaso.randf_range(2.75, 3.1) - Vector3.UP * 0.1, q + p[1] * acaso.randf_range(2.75, 3.1) - Vector3.UP * 0.1, t * 0.9, 0.16, K.TABUA, VELHA.lightened(acaso.randf() * 0.2))
		s += t
	for e: float in [-1.0, 1.0]:
		var ant := Vector3.INF
		s = 0.0
		while s <= l:
			var p := _em(v, s)
			var q: Vector3 = p[0] + p[1] * e * 2.75
			var solo := _chao(q.x, q.z) - 2.5
			k.trave(Vector3(q.x, solo, q.z) + p[1] * e * 0.5, q + Vector3.UP * 1.25, 0.32, 0.32, K.TABUA, VELHA)
			if ant != Vector3.INF:
				k.trave(ant - Vector3.UP * 0.35, q - Vector3.UP * 0.35, 0.3, 0.36, K.TABUA, VELHA.darkened(0.15))
				if acaso.randf() > 0.22:
					k.trave(ant + Vector3.UP * 1.1, q + Vector3.UP * (1.1 if acaso.randf() > 0.15 else 0.2), 0.14, 0.16, K.TABUA, VELHA)
				if e > 0.0:
					k.trave(q - p[1] * 5.6 + Vector3.UP * -2.4, q - Vector3.UP * 0.5, 0.2, 0.2, K.TABUA, VELHA.darkened(0.2))
			ant = q
			s += 4.0
	_poe(k, m, 260.0)


## Ponte de abismo: dois pórticos de pedra, correntes e tábuas.
func _suspensa(v: Array[Vector3], i: int) -> void:
	var k := KitRuina.new(i)
	var m := KitRuina.new(i + 90)
	var l := _comprido(v)
	var cor: Color = [ESCURA, CINZA, AZULADA.darkened(0.2)][i % 3]
	var alto := clampf(l * 0.14, 7.0, 11.0)
	var topos := []
	for s: float in [2.2, l - 2.2]:
		var p := _em(v, s)
		var giro := atan2(p[2].x, p[2].z)
		for e: float in [-1.0, 1.0]:
			var q: Vector3 = p[0] + p[1] * e * 4.0
			k.bloco(q - Vector3.UP * 9.0, Vector3(2.0, 9.0 + alto, 2.4), K.SILHARIA, cor, giro, 0.86, true)
			k.agulha(q + Vector3.UP * alto, 1.35, 2.8, 4, K.TALHADA, cor.lightened(0.12))
			topos.append(q + Vector3.UP * (alto - 0.4))
		k.trave(p[0] - p[1] * 4.0 + Vector3.UP * (alto - 1.4), p[0] + p[1] * 4.0 + Vector3.UP * (alto - 1.4), 1.3, 1.0, K.SILHARIA, cor)
		_candeia(m, p[0] + p[1] * 2.6 + Vector3.UP * (alto - 2.9))
	var n := int(l / 0.62)
	for j in n:
		var p := _em(v, j * 0.62 + 0.3)
		var q: Vector3 = p[0]
		k.trave(q - p[1] * acaso.randf_range(2.6, 3.0) - Vector3.UP * 0.1, q + p[1] * acaso.randf_range(2.6, 3.0) - Vector3.UP * 0.1, 0.56, 0.14, K.TABUA, VELHA.lightened(acaso.randf() * 0.2))
	for e in 2:
		var lado := -1.0 if e == 0 else 1.0
		var ant: Vector3 = topos[e]
		var ab := Vector3.INF
		var q := 22
		for j in range(1, q + 1):
			var t := float(j) / q
			var p := _em(v, 2.2 + (l - 4.4) * t)
			var y: float = lerpf(topos[e].y, topos[2 + e].y, t) - (alto - 2.0) * (1.0 - pow(2.0 * t - 1.0, 2.0))
			var c: Vector3 = p[0] + p[1] * lado * lerpf(2.9, 4.0, pow(2.0 * t - 1.0, 2.0))
			c.y = maxf(y, p[0].y + 1.1)
			k.trave(ant, c, 0.24, 0.24, K.FERRO, FERRO)
			var b: Vector3 = p[0] + p[1] * lado * 2.85
			m.trave(c, b, 0.09, 0.09, K.FERRO, FERRO)
			if ab != Vector3.INF:
				k.trave(ab - Vector3.UP * 0.3, b - Vector3.UP * 0.3, 0.26, 0.34, K.TABUA, VELHA.darkened(0.2))
				m.trave(ab + Vector3.UP * 0.95, b + Vector3.UP * 0.95, 0.09, 0.09, K.FERRO, FERRO)
			ant = c
			ab = b
	_poe(k, m, 420.0)


# ------------------------------------------------------------------ a Calçada

func _calcada(v: Array[Vector3], nome: String) -> void:
	var l := _comprido(v)
	var trocos := roundi(l / 64.0)
	var c := l / trocos
	var g := 5.2
	for t in trocos:
		var k := KitRuina.new(t + 7)
		var m := KitRuina.new(t + 70)
		_troco(k, m, v, t * c, (t + 1) * c, g, 4, AFOGADA, 0.33, 1.25)
		for a in 4:
			var p := _em(v, t * c + a * c / 4.0)
			for e: float in [-1.0, 1.0]:
				var q: Vector3 = p[0] + p[1] * e * (g + 1.5)
				var solo := maxf(_chao(q.x, q.z), FUNDO)
				if solo > p[0].y - 2.0:
					continue
				k.bloco(Vector3(q.x, solo - 2.0, q.z), Vector3(3.6, p[0].y + 0.3 - solo + 2.0, 3.6), K.SILHARIA, AFOGADA.darkened(0.1), 0.0, 0.88, true)
				if a == 2:
					_afogado(k, q + Vector3.UP * 0.3, -p[1] * e, 0.55 if (t * 3 + int(e)) % 5 == 0 else 1.0)
				elif a % 2 == 1 and (t + a + int(e)) % 3 != 0:
					var h := 5.4 if (t + a) % 4 else 2.6
					k.pilar(q + Vector3.UP * 0.3, h, 1.0, true, 0.3)
					if h > 5.0:
						var x := q + Vector3.UP * (h + 0.1)
						k.trave(x, x - p[1] * e * 1.9 + Vector3.UP * 0.5, 0.3, 0.3, K.FERRO, FERRO)
						_candeia(m, x - p[1] * e * 1.8 + Vector3.UP * -0.5)
			m.entulho(p[0] + p[1] * 3.0, 2.2, 7, func(_x: float, _z: float) -> float: return p[0].y, 0.4)
		if t == trocos / 2:
			_portico(k, m, _em(v, (t + 0.5) * c), g, 15.0, AFOGADA, 0.62)
		_poe(k, m, 700.0)
	# à entrada, o pórtico grande; do lado da Sé, o último marco
	var k := KitRuina.new(300)
	var m := KitRuina.new(301)
	_portico(k, m, _em(v, 5.0 if nome == "sul" else l - 5.0), g, 21.0, AFOGADA, 1.0)
	_poe(k, m, 900.0)
	# torres que a lagoa já engoliu até meio
	for i in 5:
		var p := _em(v, l * (0.14 + i * 0.17))
		var q: Vector3 = p[0] + p[1] * (34.0 + i * 13 % 25) * (1.0 if i % 2 else -1.0)
		var solo := _chao(q.x, q.z)
		if solo > -2.0:
			continue
		var kk := KitRuina.new(310 + i)
		var mm := KitRuina.new(320 + i)
		q.y = solo
		var alto: float = [15.0, 26.0, 12.0, 20.0, 31.0][i]
		_torreao(kk, mm, q, 8.0, alto, 0.45, AFOGADA, alto > 24.0)
		_poe(kk, mm, 800.0)


## Arco grande atravessado na estrada. `parte` abaixo de 1 deixa-o partido.
func _portico(k: KitRuina, m: KitRuina, p: Array, g: float, alto: float, cor: Color, parte: float) -> void:
	var o: Vector3 = p[0]
	var ao_z := absf(p[2].z) > absf(p[2].x)
	var a := KitRuina.new(5)
	var b := KitRuina.new(6)
	var solo := -8.0
	for e: float in [-1.0, 1.0]:
		var h := alto if e < 0.0 or parte >= 1.0 else alto * 0.62
		a.bloco(Vector3(e * (g + 2.6), solo, 0), Vector3(4.4, h - solo, 5.6), K.SILHARIA, cor, 0.0, 0.94, true)
		for f: float in [-1.0, 1.0]:
			a.bloco(Vector3(e * (g + 2.6), solo, f * 3.4), Vector3(2.0, h * 0.72 - solo, 1.8), K.SILHARIA, cor.darkened(0.1), 0.0, 0.75)
			b.bloco(Vector3(e * (g + 2.6), 4.2, f * 2.86), Vector3(1.5, 3.6, 0.2), K.ESCURO, K.VAO)
		b.bloco(Vector3(e * (g + 2.6), h * 0.72, 0), Vector3(5.0, 0.4, 6.2), K.TALHADA, cor.lightened(0.18))
		if h == alto:
			a.agulha(Vector3(e * (g + 2.6), h, 0), 3.0, alto * 0.5, 4, K.TALHADA, cor.darkened(0.12), Vector3.ZERO, 1.0 if e < 0.0 else 0.5)
	var fecho := a.ogiva(Vector3.ZERO, g * 2.0 + 0.8, alto * 0.42, 3.6, 1.8, 0.0, cor, 0.0, parte)
	if parte >= 1.0:
		for i in 5:
			a.bloco(Vector3(-4.0 + i * 2.0, fecho - 0.1, 0), Vector3(0.7, 3.0 - absf(i - 2.0) * 0.7, 0.7), K.TALHADA, cor.lightened(0.1), 0.0, 0.5)
	b.hera(Vector3(-g - 2.6, 1.0, 2.9), 3.2, alto * 0.6, Vector3.BACK)
	b.hera(Vector3(g + 2.6, 1.0, -2.9), 3.0, alto * 0.45, Vector3.FORWARD)
	k.junta(a, 0 if ao_z else 1, o)
	m.junta(b, 0 if ao_z else 1, o)


## Estátua: um afogado de manto, de pé, com as mãos na espada. `inteira` abaixo de 1 perde a cabeça e os ombros.
func _afogado(k: KitRuina, p: Vector3, olha: Vector3, inteira: float) -> void:
	var g := atan2(olha.x, olha.z)
	var b := Basis(Vector3.UP, g)
	var cor := AFOGADA.lightened(0.16)
	k.bloco(p, Vector3(2.8, 1.2, 2.8), K.TALHADA, AFOGADA, g, 0.94)
	var y := 1.2
	k.bloco(p + Vector3.UP * y, Vector3(2.3, 3.6, 1.9), K.TALHADA, cor, g, 0.66)
	for e: float in [-0.75, -0.25, 0.3, 0.8]: # pregas do manto
		k.trave(p + b * Vector3(e * 1.05, y, 0.92), p + b * Vector3(e * 0.7, y + 3.5, 0.56), 0.2, 0.22, K.TALHADA, cor.darkened(0.1))
	if inteira < 1.0:
		return
	k.bloco(p + Vector3.UP * (y + 3.6), Vector3(1.55, 2.0, 1.25), K.TALHADA, cor, g, 1.22)
	k.bloco(p + Vector3.UP * (y + 5.6), Vector3(2.0, 0.55, 1.5), K.TALHADA, cor, g, 0.55)
	k.bloco(p + Vector3.UP * (y + 6.0), Vector3(1.05, 1.0, 1.1), K.TALHADA, cor.darkened(0.05), g, 0.8)
	k.agulha(p + Vector3.UP * (y + 7.0), 0.62, 0.7, 4, K.TALHADA, cor.darkened(0.05), b * Vector3(0, 0, -0.25))
	k.bloco(p + Vector3.UP * (y + 6.12) + b * Vector3(0, 0, 0.5), Vector3(0.62, 0.72, 0.16), K.ESCURO, K.VAO, g)
	for e: float in [-1.0, 1.0]:
		k.trave(p + b * Vector3(e * 1.0, y + 5.6, 0.0), p + b * Vector3(e * 0.95, y + 4.1, 0.55), 0.5, 0.5, K.TALHADA, cor)
		k.trave(p + b * Vector3(e * 0.95, y + 4.1, 0.55), p + b * Vector3(0.0, y + 3.9, 1.15), 0.42, 0.42, K.TALHADA, cor)
	k.trave(p + b * Vector3(0, y + 4.3, 1.2), p + b * Vector3(0, y - 0.1, 1.35), 0.34, 0.12, K.FERRO, Color(0.36, 0.40, 0.42))
	k.trave(p + b * Vector3(-0.7, y + 3.7, 1.2), p + b * Vector3(0.7, y + 3.7, 1.2), 0.18, 0.2, K.FERRO, Color(0.36, 0.40, 0.42))


# ------------------------------------------------------------------ peças de cidade

## Torre quadrada com andares marcados, contrafortes, frestas e, se `ponta`, agulha de quatro águas.
func _torreao(k: KitRuina, m: KitRuina, o: Vector3, lado: float, alto: float, ruina: float, cor: Color, ponta: bool, pad := K.SILHARIA, tpad := K.TELHA, tcor := Color(0.26, 0.29, 0.36)) -> void:
	var h := lado * 0.5
	var g := 1.2 + lado * 0.03
	var andar := 6.6
	for e in 4:
		var vaos := []
		if e == 0:
			vaos.append([0.0, 2.4, 0.0, 3.9, true])
		var y := andar * 0.9
		while y + 4.5 < alto:
			var u := float(int(y / andar))
			if fmod(u + e, 2.0) < 1.0 or y > alto * 0.62:
				vaos.append([0.0, lado * (0.2 if y < alto * 0.62 else 0.42), y, y + (2.6 if y < alto * 0.62 else 4.6), true])
			y += andar
		var q: Vector3 = o + [Vector3(0, 0, h), Vector3(h, 0, 0), Vector3(0, 0, -h), Vector3(-h, 0, 0)][e]
		var t := _caido(alto, ruina if not ponta else 0.0, e * 1.9 + o.x)
		k.parede(q, e % 2, -h - g * 0.5, h + g * 0.5, g, t, vaos, pad, cor, 6.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := o + Vector3(x * (h + 0.4), -6.0, z * (h + 0.4))
			var a := alto * (0.8 if ponta or acaso.randf() > ruina else 0.45)
			k.bloco(p, Vector3(2.3, a * 0.6 + 6.0, 2.3), pad, cor.darkened(0.1), 0.0, 0.92, true)
			k.bloco(p + Vector3.UP * (a * 0.6 + 6.0), Vector3(1.7, a * 0.4, 1.7), pad, cor, 0.0, 0.8)
			if ponta:
				k.agulha(p + Vector3.UP * (a + 6.0), 1.2, lado * 0.7, 4, K.TALHADA, cor.lightened(0.1))
	var y := andar
	while y < alto * (1.0 - ruina):
		for e in 4:
			var q: Vector3 = o + [Vector3(0, y, h + g * 0.5), Vector3(h + g * 0.5, y, 0), Vector3(0, y, -h - g * 0.5), Vector3(-h - g * 0.5, y, 0)][e]
			k.bloco(q, Vector3(lado + g, 0.35, 0.4) if e % 2 == 0 else Vector3(0.4, 0.35, lado + g), K.TALHADA, cor.lightened(0.16))
		y += andar * 2.0
	if ponta:
		for e in 4:
			var q: Vector3 = o + [Vector3(0, alto, h), Vector3(h, alto, 0), Vector3(0, alto, -h), Vector3(-h, alto, 0)][e]
			k.bloco(q, Vector3(lado + g * 1.6, 0.8, g * 1.6) if e % 2 == 0 else Vector3(g * 1.6, 0.8, lado + g * 1.6), K.TALHADA, cor.lightened(0.14))
		k.agulha(o + Vector3.UP * (alto + 0.8), lado * 0.74, lado * 2.2, 4 if lado < 9.0 else 8, tpad, tcor)
	else:
		m.entulho(o + Vector3(h, 0, h), lado * 0.9, 22, _chao, 0.9)


## Casa de quatro paredes à volta da origem, porta para +Z. Devolve-a por juntar.
## e: pad, cor, tpad, tcor, ruina, bico (inclinação do telhado), telha (0 a 1, quanto resta), ogiva, travado (vigas à vista)
func _casa(w: float, d: float, h: float, e: Dictionary) -> Array:
	var k := KitRuina.new(acaso.randi())
	var m := KitRuina.new(acaso.randi())
	var r: float = e.ruina
	var g: float = e.get("grosso", 0.7)
	var og: bool = e.get("ogiva", false)
	var hw := w * 0.5
	var hd := d * 0.5
	var emp := hw * float(e.bico)
	var q := acaso.randf() * 9.0
	var frente := func(s: float) -> float: return minf(h + emp * (1.0 - absf(s) / hw), (h + emp) * (1.18 - r * _onda(s, q)))
	var tras := func(s: float) -> float: return minf(h + emp * (1.0 - absf(s) / hw), (h + emp) * (1.1 - r * 1.25 * _onda(s, q + 3.0)))
	var jan := []
	for x: float in ([-0.3, 0.3] if w > 6.0 else [0.0]):
		jan.append([x * w, 1.1, h * 0.52 if h > 5.0 else 1.3, (h * 0.52 if h > 5.0 else 1.3) + 1.5, og])
	k.parede(Vector3(0, 0, hd), 0, -hw, hw, g, frente, [[0.0, 1.9, 0.0, 2.9, og]] + (jan if h > 4.4 else []), e.pad, e.cor)
	k.parede(Vector3(0, 0, -hd), 0, -hw, hw, g, tras, jan, e.pad, e.cor)
	var lados := {}
	for x: float in [-1.0, 1.0]:
		lados[x] = _caido(h, r * (1.0 if x > 0.0 else 0.5), q + x)
		var vaos := []
		for i in maxi(int(d / 4.0), 1):
			vaos.append([-hd + (i + 0.5) * d / maxi(int(d / 4.0), 1), 1.1, 1.2, 2.8, og])
		k.parede(Vector3(x * hw, 0, 0), 1, -hd - g * 0.5, hd + g * 0.5, g, lados[x], vaos, e.pad, e.cor.darkened(0.04))
	# vigamento e o que resta das telhas
	var cume := h + emp
	var n := maxi(int(d / 1.6), 3)
	for i in n + 1:
		var z := -hd + d * i / n
		for x: float in [-1.0, 1.0]:
			if lados[x].call(z) > h * 0.72 and _onda(i * 2.1, q + x) > r * 0.5:
				k.trave(Vector3(x * (hw + 0.4), h - 0.3, z), Vector3(0, cume, z), 0.2, 0.26, K.TABUA, VELHA.darkened(0.2))
	if r < 0.8:
		k.trave(Vector3(0, cume, -hd), Vector3(0, cume, hd * (1.0 - r)), 0.26, 0.3, K.TABUA, VELHA.darkened(0.2))
	for i in n:
		for x: float in [-1.0, 1.0]:
			for f in 3:
				if _onda(i * 1.3 + f * 0.9, q + x * 5.0) > float(e.telha) * (1.0 if x < 0.0 else 0.6):
					continue
				var z0 := -hd - 0.2 + (d + 0.4) * i / n
				if lados[x].call(z0 + 0.8) < h * 0.72:
					continue
				var z1 := -hd - 0.2 + (d + 0.4) * (i + 1) / n
				var baixo := Vector3(x * (hw + 0.7), h - 0.7 * float(e.bico) + 0.2, 0)
				var a := baixo.lerp(Vector3(0, cume + 0.25, 0), f / 3.0)
				var b := baixo.lerp(Vector3(0, cume + 0.25, 0), (f + 1) / 3.0)
				var lado := Vector3(x, 1.0, 0)
				k.quad(a + Vector3(0, 0, z0), a + Vector3(0, 0, z1), b + Vector3(0, 0, z1), b + Vector3(0, 0, z0), lado, e.tpad, e.tcor)
				k.quad(a + Vector3(0, -0.12, z0), a + Vector3(0, -0.12, z1), b + Vector3(0, -0.12, z1), b + Vector3(0, -0.12, z0), -lado, K.TABUA, VELHA.darkened(0.45))
	if e.get("travado", false):
		for z: float in [-1.0, 1.0]:
			for i in 4:
				var x := -hw + w * i / 3.0
				if minf(frente.call(x) if z > 0.0 else tras.call(x), h) > h * 0.8:
					k.trave(Vector3(x, -0.4, z * (hd + g * 0.5)), Vector3(x, h, z * (hd + g * 0.5)), 0.26, 0.16, K.TABUA, VELHA.darkened(0.25))
			k.trave(Vector3(-hw, h * 0.5, z * (hd + g * 0.5)), Vector3(hw, h * 0.5, z * (hd + g * 0.5)), 0.16, 0.24, K.TABUA, VELHA.darkened(0.25))
	if e.get("chamine", acaso.randf() > 0.5):
		k.bloco(Vector3(hw * 0.45, -1.0, -hd - 0.5), Vector3(1.5, cume + 2.4, 1.1), K.SILHARIA, (e.cor as Color).darkened(0.12), 0.0, 0.8, true)
	return [k, m]


## Onde cabe um lote: longe das estradas, das outras casas e dos sítios que têm de ficar livres.
func _cabe(p: Vector3, w: float, d: float, livres: Array, folga := 1.6) -> bool:
	var r := Rect2(p.x - w * 0.5, p.z - d * 0.5, w, d).grow(folga)
	for q in ocupados:
		if q.intersects(r):
			return false
	for q: Vector3 in livres: # x, z, raio
		if q.x > r.position.x - q.z and q.x < r.end.x + q.z and q.y > r.position.y - q.z and q.y < r.end.y + q.z:
			return false
	for i in 5:
		for j in 5:
			var x := r.position.x + r.size.x * i / 4.0
			var z := r.position.y + r.size.y * j / 4.0
			if mapa.ate_estrada(x, z) < 4.6 or absf(mapa.chao(x, z) - p.y) > 1.6 or mapa.ocupado(x, z, 0.6):
				return false
	ocupados.append(r.grow(-folga))
	return true


## Enche uma coroa de casas viradas ao centro, por sectores (cada sector é uma peça).
func _bairro(o: Vector3, de_: float, ate: float, quantas: int, livres: Array, faz: Callable) -> void:
	var setor := {}
	var feitas := 0
	for i in quantas * 14:
		if feitas >= quantas:
			break
		var a := acaso.randf() * TAU
		var r := acaso.randf_range(de_, ate)
		var p := o + Vector3(sin(a), 0, cos(a)) * r
		p = p.snapped(Vector3(0.5, 0, 0.5))
		p.y = _chao(p.x, p.z)
		var w := acaso.randf_range(7.0, 11.0)
		var d := acaso.randf_range(8.0, 14.0)
		var q := posmod(roundi(a / (PI * 0.5)) + 2, 4)
		if not _cabe(p, w if q % 2 == 0 else d, d if q % 2 == 0 else w, livres):
			continue
		var c: Array = faz.call(w, d, feitas)
		var s := int(a / (PI * 0.5))
		var par: Array = setor.get_or_add(s, [KitRuina.new(s), KitRuina.new(s + 9)])
		(par[0] as KitRuina).junta(c[0], q, p)
		(par[1] as KitRuina).junta(c[1], q, p)
		(par[1] as KitRuina).entulho(p + Vector3(w * 0.4, 0, d * 0.4), 5.0, 9, _chao, 0.55)
		feitas += 1
	for s: int in setor:
		_poe(setor[s][0], setor[s][1], 480.0)
	print("  casas: ", feitas)


## Pano de muro em segmentos ao longo de um arco, partido, sem fechar as estradas.
func _cerca(o: Vector3, r: float, a0: float, a1: float, alto: float, ruina: float, cor: Color, pad := K.SILHARIA) -> void:
	var k := KitRuina.new(77)
	var m := KitRuina.new(78)
	var n := maxi(int((a1 - a0) * r / 7.0), 1)
	for i in n:
		var a := lerpf(a0, a1, (i + 0.5) / n)
		var p := o + Vector3(sin(a), 0, cos(a)) * r
		if mapa.ate_estrada(p.x, p.z) < 8.0 or _onda(i * 1.9, r) < 0.24 or mapa.ocupado(p.x, p.z, 4.0):
			continue
		p.y = _chao(p.x, p.z)
		var h := alto * (1.0 - ruina * _onda(i * 3.7, r + 2.0))
		k.bloco(p - Vector3.UP * 5.0, Vector3(7.4, h + 5.0, 2.0), pad, cor.darkened(acaso.randf() * 0.12), a, 0.95)
		k.bloco(p + Vector3.UP * h, Vector3(2.4, 1.1, 0.8), pad, cor, a)
		for s: float in [-2.4, 0.0, 2.4]: # caixas pequenas seguem o arco
			var q := p + Vector3(cos(a), 0, -sin(a)) * s
			k.caixas.append(AABB(q + Vector3(-1.4, -5.0, -1.4), Vector3(2.8, h + 5.0, 2.8)))
		if i % 3 == 0:
			m.entulho(p + Vector3(sin(a), 0, cos(a)) * 3.0, 4.0, 12, _chao, 0.8)
		if i % 4 == 1:
			m.hera(p + Vector3(sin(a), 0, cos(a)) * 1.05, 5.0, h * 0.9, Vector3(sin(a), 0, cos(a)))
	_poe(k, m, 480.0)


# ------------------------------------------------------------------ a Portagem

func _portagem(o: Vector3) -> void:
	acaso.seed = 21
	ocupados.clear()
	var livres := [Vector3(o.x, 291.0, 15.0), Vector3(-254.5, 279.5, 14.0), Vector3(-262.0, 236.0, 6.0)]
	for g in DadosCalcada.GENTE:
		for r: Array in g.rotina:
			livres.append(Vector3(r[0], r[1], 2.4))
	# a porta: duas torres redondas, o arco sem fecho e as folhas no chão
	var k := KitRuina.new(1)
	var m := KitRuina.new(2)
	var p := Vector3(-260, 9, 230)
	for e: float in [-1.0, 1.0]:
		var alto := 27.0 if e < 0.0 else 15.0
		k.torre(p + Vector3(e * 11.5, 0, 0), 6.2, 18, func(i: int) -> float: return p.y + (alto if e < 0.0 else alto * (0.55 + 0.6 * _onda(i * 0.9, 2.0))), 9, 7.0, 1.4, e < 0.0)
	k.ogiva(p, 10.4, 7.6, 5.0, 2.6, 0.0, CINZA, 2.0, 0.56)
	for e: float in [-1.0, 1.0]:
		for i in 6:
			m.trave(p + Vector3(e * 3.2 + i * 0.72 - 1.8, 0.16 + 0.02 * i, 8.0), p + Vector3(e * 3.6 + i * 0.72 - 1.8, 0.2 + 0.02 * i, 16.5), 0.66, 0.22, K.TABUA, VELHA)
	k.agulha(p + Vector3(-11.5, 27.0, 0), 6.9, 11.0, 12, K.TELHA, Color(0.33, 0.22, 0.20), Vector3(0.8, 0, 0.4), 0.62)
	m.hera(p + Vector3(-11.5, 1.0, 6.3), 4.0, 16.0, Vector3.BACK)
	m.hera(p + Vector3(11.5, 1.0, -6.3), 4.4, 9.0, Vector3.FORWARD)
	m.entulho(p + Vector3(10.0, 0, 8.0), 9.0, 60, _chao, 1.3)
	_poe(k, m, 900.0)
	# muralha caída para os dois lados
	for e in 2:
		k = KitRuina.new(3 + e)
		m = KitRuina.new(5 + e)
		var x0 := -340.0 if e == 0 else -242.0
		var x1 := -278.0 if e == 0 else -190.0
		var chao := func(x: float) -> float: return _chao(x, 230.0)
		k.pano(x0, x1, 230.0, 3.0, chao, func(x: float) -> float:
			var t := absf(x + 260.0) - 18.0
			return _chao(x, 230.0) + maxf(12.5 - t * 0.12 - 9.0 * _onda(x * 0.5, 1.0 + e) * smoothstep(4.0, 26.0, t), 0.6), 5.0)
		for i in 3:
			k.contraforte(lerpf(x0, x1, 0.2 + i * 0.3), 231.5, 1.0, 5.0, 11.0)
		m.entulho(Vector3((x0 + x1) * 0.5, 0, 234.0), 20.0, 70, _chao, 1.0)
		m.hera(Vector3(lerpf(x0, x1, 0.6), 9.5, 228.4), 8.0, 7.0, Vector3.FORWARD)
		_poe(k, m, 700.0)
	# a sineira e a capela sem teto
	var t := Vector3(-291.0, _chao(-291.0, 322.0), 322.0)
	k = KitRuina.new(8)
	m = KitRuina.new(9)
	_torreao(k, m, t, 8.5, 36.0, 0.0, CAL.darkened(0.12), true, K.SILHARIA, K.TELHA, Color(0.33, 0.22, 0.20))
	ocupados.append(Rect2(t.x - 7, t.z - 7, 14, 14))
	var c := _casa(13.0, 26.0, 9.5, {"pad": K.SILHARIA, "cor": CAL.darkened(0.1), "tpad": K.TELHA, "tcor": Color(0.33, 0.22, 0.20), "ruina": 0.55, "bico": 1.15, "telha": 0.22, "ogiva": true, "grosso": 1.1, "chamine": false})
	var cp := t + Vector3(20.0, 0, 3.0)
	k.junta(c[0], 2, cp)
	m.junta(c[1], 2, cp)
	ocupados.append(Rect2(cp.x - 8, cp.z - 14, 16, 28))
	_poe(k, m, 900.0)
	# o mercado: arcada de duas alas com meio telhado
	k = KitRuina.new(10)
	m = KitRuina.new(11)
	var q := Vector3(-231.0, _chao(-231.0, 300.0), 300.0)
	for i in 6:
		var z := q.z - 15.0 + i * 5.0
		for x: float in [-5.0, 5.0]:
			var cai := x > 0.0 and i in [3, 4]
			k.pilar(Vector3(q.x + x, q.y, z), 2.2 if cai else 5.4, 0.9)
			if i < 5 and not (x > 0.0 and i in [2, 3, 4]):
				k.ogiva(Vector3(q.x + x, q.y, z + 2.5), 4.1, 3.0, 0.8, 0.9, PI * 0.5, CINZA)
		if i < 5:
			k.trave(Vector3(q.x - 5.8, q.y + 7.4, z), Vector3(q.x, q.y + 10.0, z), 0.25, 0.3)
			if i != 2:
				k.quad(Vector3(q.x - 6.4, q.y + 7.4, z - 0.3), Vector3(q.x - 6.4, q.y + 7.4, z + 5.0), Vector3(q.x, q.y + 10.3, z + 5.0), Vector3(q.x, q.y + 10.3, z - 0.3), Vector3(-1, 2, 0), K.TELHA, Color(0.40, 0.25, 0.21))
				k.quad(Vector3(q.x - 6.4, q.y + 7.3, z - 0.3), Vector3(q.x - 6.4, q.y + 7.3, z + 5.0), Vector3(q.x, q.y + 10.2, z + 5.0), Vector3(q.x, q.y + 10.2, z - 0.3), Vector3(1, -2, 0), K.TABUA, VELHA.darkened(0.4))
	for i in 4:
		m.bloco(q + Vector3(-2.5 + (i % 2) * 4.0, 0, -11.0 + i * 6.0), Vector3(2.6, 0.95, 1.2), K.TABUA, VELHA, 0.1 * i)
	m.entulho(q + Vector3(4.5, 0, 6.0), 6.0, 50, _chao, 0.9)
	ocupados.append(Rect2(q.x - 7, q.z - 17, 14, 34))
	_poe(k, m, 600.0)
	var est := [{"pad": 18, "cor": CAL, "tpad": K.TELHA, "tcor": Color(0.42, 0.25, 0.20), "ruina": 0.62, "bico": 0.9, "telha": 0.34, "travado": true},
		{"pad": K.SILHARIA, "cor": CINZA, "tpad": K.TELHA, "tcor": Color(0.34, 0.23, 0.21), "ruina": 0.85, "bico": 0.9, "telha": 0.12}]
	_bairro(o, 22.0, 66.0, 24, livres, func(w: float, d: float, i: int) -> Array: return _casa(w, d, 6.4 if i % 3 else 3.6, est[i % 2]))


# ------------------------------------------------------------------ a Sé dos Afogados

func _se(o: Vector3) -> void:
	acaso.seed = 88
	var cor := AFOGADA
	# a coroa: catorze pilares à volta do terreiro, com costelas que já não fecham a cúpula
	var n := 14
	for metade in 2:
		var k := KitRuina.new(20 + metade)
		var m := KitRuina.new(30 + metade)
		for i in n:
			var a := TAU * (i + 0.5) / n
			if (sin(a) > 0.0) != (metade == 0):
				continue
			var d := Vector3(sin(a), 0, cos(a))
			var p := o + d * 50.5
			if absf(d.x) < 0.24: # a entrada e a saída
				continue
			var inteiro: bool = i in [1, 2, 4, 8, 9, 11, 12]
			var alto: float = 27.0 if inteiro else [12.0, 17.0, 8.0][i % 3]
			k.bloco(p - Vector3.UP * 4.0, Vector3(4.2, 7.0, 4.2), K.TALHADA, cor.darkened(0.1), a, 0.92)
			k.bloco(p + Vector3.UP * 3.0, Vector3(2.9, alto - 3.0, 2.9), K.SILHARIA, cor, a, 0.9)
			k.caixas.append(AABB(p - Vector3(1.9, 4.0, 1.9), Vector3(3.8, alto + 4.0, 3.8)))
			for e: float in [-1.0, 1.0]: # colunelos
				k.bloco(p + Vector3(d.z, 0, -d.x) * e * 1.7 + Vector3.UP * 3.0, Vector3(0.7, alto - 3.4, 0.7), K.TALHADA, cor.lightened(0.12), a)
			m.entulho(p - d * 4.0, 5.0, 12, _chao, 1.0)
			if inteiro:
				k.bloco(p + Vector3.UP * alto, Vector3(4.0, 1.2, 4.0), K.TALHADA, cor.lightened(0.14), a, 1.1)
				k.agulha(p + Vector3.UP * (alto + 1.2) + d * 0.8, 1.7, 9.0, 4, K.TALHADA, cor.darkened(0.08))
				k.costela(p + Vector3.UP * (alto + 1.0), o + Vector3.UP * 52.0, 9.0, 1.7, 2.1, [0.66, 0.42, 0.55, 0.3][i % 4], 14, K.TALHADA, cor)
				k.costela(p + Vector3.UP * (alto - 4.0), p + d * 17.0 + Vector3.UP * -6.0, 5.0, 1.4, 1.6, 1.0, 8, K.TALHADA, cor.darkened(0.06))
				_candeia(m, p - d * 1.9 + Vector3.UP * 4.2)
				m.hera(p - d * 1.5 + Vector3.UP * 3.0, 2.6, alto - 6.0, -d)
				var b := TAU * (i + 1.5) / n
				if i in [1, 8, 11]: # arcos que ainda ligam dois pilares
					var c := o + Vector3(sin(b), 0, cos(b)) * 50.5
					k.costela(p + Vector3.UP * (alto - 6.0), c + Vector3.UP * (alto - 6.0), 7.5, 1.8, 1.6, 1.0, 12, K.TALHADA, cor.lightened(0.08))
					k.trave(p + Vector3.UP * (alto + 0.4), c + Vector3.UP * (alto + 0.4), 2.0, 1.6, K.SILHARIA, cor)
		_poe(k, m, 1600.0)
	# a fachada, a nascente do terreiro, virada para ele: rosácea, três portais e as duas torres
	var fx := o.x - 79.0
	var k := KitRuina.new(41)
	var m := KitRuina.new(42)
	var f := Vector3(fx, o.y, o.z)
	var vaos := [[0.0, 7.0, 0.0, 14.0, true], [-13.0, 4.6, 0.0, 9.5, true], [13.0, 4.6, 0.0, 9.5, true], [-13.0, 3.6, 17.0, 27.0, true], [13.0, 3.6, 17.0, 27.0, true]]
	for i in 7: # a rosácea, por fatias, para ficar redonda
		var x := -7.5 + (i + 0.5) * 15.0 / 7.0
		var r := sqrt(maxf(7.6 * 7.6 - x * x, 1.0))
		vaos.append([x, 15.0 / 7.0, 27.0 - r, 27.0 + r, false])
	k.parede(f, 1, -21.0, 21.0, 4.4, func(s: float) -> float: return 42.0 + 15.0 * (1.0 - absf(s) / 21.0) - (15.0 * _onda(s, 1.0) if s > 2.0 else 0.0), vaos, K.SILHARIA, cor, 6.0)
	for i in 12: # os raios da rosácea e o vidro que resta
		var a := TAU * i / 12.0
		var c := f + Vector3(0, 27.0, 0)
		var d := Vector3(0, cos(a), sin(a))
		k.trave(c + d * 1.4, c + d * 7.6, 0.5, 0.5, K.TALHADA, cor.lightened(0.18))
		if i % 5 != 2:
			var e := Vector3(0, cos(a + TAU / 12.0), sin(a + TAU / 12.0))
			for s: float in [-0.1, 0.1]:
				k.quad(c + d * 1.4 + Vector3(s, 0, 0), c + e * 1.4 + Vector3(s, 0, 0), c + e * 7.2 + Vector3(s, 0, 0), c + d * 7.2 + Vector3(s, 0, 0), Vector3(s, 0, 0), K.VITRAL, Color(0.35, 0.55, 0.62))
	k.costela(f + Vector3(2.4, 27.0, -7.8), f + Vector3(2.4, 27.0, 7.8), 8.2, 0.7, 0.9, 1.0, 14, K.TALHADA, cor.lightened(0.2))
	k.costela(f + Vector3(2.4, 27.0, -7.8), f + Vector3(2.4, 27.0, 7.8), -8.2, 0.7, 0.9, 1.0, 14, K.TALHADA, cor.lightened(0.2))
	for q: Array in vaos.slice(0, 3): # portais em degraus
		for j in 3:
			k.ogiva(f + Vector3(2.5 + j * 0.8, 0, q[0]), float(q[1]) + 0.6 + j * 1.3, float(q[3]) - float(q[1]) * 0.9 + 0.3, 0.9, 0.9 - j * 0.2, PI * 0.5, cor.lightened(0.05 * j))
		m.bloco(f + Vector3(6.5, -0.3, q[0]), Vector3(4.0, 0.5, float(q[1]) + 5.0), K.TALHADA, cor.lightened(0.2))
	for e: float in [-11.0, 11.0]: # reis afogados de cada lado da porta grande
		_afogado(k, f + Vector3(7.5, 0, e * 0.62), Vector3.RIGHT, 1.0)
	_poe(k, m, 1800.0)
	for e: float in [-1.0, 1.0]:
		k = KitRuina.new(43)
		m = KitRuina.new(44)
		_torreao(k, m, f + Vector3(-2.0, 0, e * 29.0), 14.5, 62.0 if e < 0.0 else 50.0, 0.0 if e < 0.0 else 0.42, cor, e < 0.0, K.SILHARIA, K.TELHA, Color(0.24, 0.33, 0.36))
		m.hera(f + Vector3(6.2, 1.0, e * 29.0), 7.0, 30.0, Vector3.RIGHT)
		_poe(k, m, 2200.0)
	# a nave, que desce para a lagoa: cada par de pilares mais baixo do que o anterior
	k = KitRuina.new(45)
	m = KitRuina.new(46)
	for i in 7:
		var x := fx - 11.0 - i * 9.5
		var solo := _chao(x, o.z)
		for e: float in [-1.0, 1.0]:
			var p := Vector3(x, minf(solo, o.y) - 3.0, o.z + e * 11.0)
			var alto := (o.y + 26.0 - i * 3.1) * (1.0 if (i + int(e)) % 3 else 0.62) - p.y
			k.bloco(p, Vector3(2.6, alto, 2.6), K.SILHARIA, cor.darkened(0.03 * i), 0.0, 0.9, true)
			k.bloco(p + Vector3.UP * alto, Vector3(3.2, 0.7, 3.2), K.TALHADA, cor.lightened(0.12))
			if (i + int(e)) % 3 and i < 6:
				k.costela(p + Vector3.UP * alto, Vector3(x, p.y + alto, o.z), 10.0, 1.1, 1.2, 1.0 if i % 2 == 0 else 0.5, 8, K.TALHADA, cor)
			if i % 2 == 0:
				k.costela(p + Vector3.UP * (alto - 6.0), p + Vector3(0, 2.0, e * 12.0), 3.0, 1.0, 1.3, 1.0, 7, K.TALHADA, cor.darkened(0.08))
	_poe(k, m, 1500.0)
	# pináculos soltos à beira da ilha
	for i in 6:
		var a := deg_to_rad([32.0, 68.0, 118.0, 152.0, 210.0, 334.0][i])
		var p := o + Vector3(sin(a), 0, cos(a)) * 88.0
		if mapa.ate_estrada(p.x, p.z) < 9.0:
			continue
		p.y = _chao(p.x, p.z)
		k = KitRuina.new(50 + i)
		m = KitRuina.new(60 + i)
		_torreao(k, m, p, 7.0, [18.0, 30.0, 14.0, 24.0, 20.0, 27.0][i], 0.5, cor, i in [1, 5], K.SILHARIA, K.TELHA, Color(0.24, 0.33, 0.36))
		_poe(k, m, 900.0)
	for e: float in [-1.0, 1.0]:
		k = KitRuina.new(70)
		m = KitRuina.new(71)
		_portico(k, m, [o + Vector3(0, 0, e * 78.0), Vector3.RIGHT, Vector3.BACK], 6.0, 24.0, cor, 1.0 if e < 0.0 else 0.6)
		_poe(k, m, 1200.0)


# ------------------------------------------------------------------ as outras cinco

## Penhalta: praça-forte de pedra escura, aqueduto partido e a torre a que chamavam o Degrau.
func _penhalta(o: Vector3) -> void:
	var livres := [Vector3(o.x, o.z, 15.0)]
	var p := _sitio(o, 44.0, 20.0, livres)
	var k := KitRuina.new(1)
	var m := KitRuina.new(2)
	_torreao(k, m, p, 15.0, 44.0, 0.3, ESCURA, false)
	k.junta(_solta(func(a: KitRuina, b: KitRuina) -> void: _torreao(a, b, Vector3.ZERO, 9.0, 62.0, 0.0, ESCURA, true, K.SILHARIA, K.TELHA, Color(0.22, 0.24, 0.30))), 0, p)
	_poe(k, m, 1500.0)
	k = KitRuina.new(3)
	m = KitRuina.new(4)
	var z := o.z + 58.0
	for i in 13: # aqueduto
		var x := o.x - 78.0 + i * 12.0
		if mapa.ate_estrada(x, z) < 6.0:
			continue
		var y := _chao(x, z)
		var cai: bool = i in [4, 5, 9]
		var topo := o.y + 24.0
		k.bloco(Vector3(x, y - 5.0, z), Vector3(3.2, (9.0 if cai else topo - y) + 5.0, 3.6), K.SILHARIA, ESCURA.lightened(0.06), 0.0, 0.92, true)
		if not cai:
			k.bloco(Vector3(x, topo - 9.2, z), Vector3(4.4, 9.4, 3.3), K.SILHARIA, ESCURA.lightened(0.02))
		if not cai and i < 12 and not (i + 1) in [4, 5, 9] and mapa.ate_estrada(x + 12.0, z) > 6.0:
			k.ogiva(Vector3(x + 6.0, topo - 9.0, z), 9.0, 0.6, 2.8, 1.6, 0.0, ESCURA.lightened(0.08))
			k.trave(Vector3(x, topo + 0.5, z), Vector3(x + 12.0, topo + 0.5, z), 3.4, 0.7, K.TALHADA, ESCURA.lightened(0.2))
		elif cai:
			m.entulho(Vector3(x, 0, z), 7.0, 26, _chao, 1.3)
	_poe(k, m, 1100.0)
	_cerca(o, 70.0, 0.0, TAU, 9.0, 0.7, ESCURA)
	_bairro(o, 22.0, 64.0, 20, livres, func(w: float, d: float, i: int) -> Array:
		return _casa(w, d, 7.5 if i % 2 else 4.2, {"pad": K.SILHARIA if i % 3 else 13, "cor": ESCURA.lightened(0.1), "tpad": K.TELHA, "tcor": Color(0.24, 0.26, 0.33), "ruina": 0.6, "bico": 1.5, "telha": 0.42, "grosso": 1.0, "chamine": true}))


## Rubral: tijolo, fornos em garrafa e o moinho que perdeu as velas.
func _rubral(o: Vector3) -> void:
	var livres := [Vector3(o.x, o.z, 15.0)]
	for i in 6:
		var p := _sitio(o, 30.0 + i * 5.0, 13.0, livres)
		if p == Vector3.ZERO:
			continue
		var k := KitRuina.new(i)
		var m := KitRuina.new(i + 9)
		var alto := 13.0 + (i * 5) % 9
		if i == 0:
			_moinho(k, m, p)
		else:
			_forno(k, m, p, 5.4, alto, i in [2, 5])
		_poe(k, m, 800.0)
	_cerca(o, 68.0, 0.4, TAU, 4.6, 0.6, TIJOLO, 2)
	_bairro(o, 20.0, 64.0, 24, livres, func(w: float, d: float, i: int) -> Array:
		return _casa(w, d, 3.8 if i % 3 else 6.6, {"pad": 2 if i % 2 else 18, "cor": TIJOLO if i % 2 else Color(0.72, 0.52, 0.40), "tpad": K.TELHA, "tcor": Color(0.55, 0.24, 0.17), "ruina": 0.66, "bico": 0.62, "telha": 0.4, "travado": i % 4 == 0}))


func _forno(k: KitRuina, m: KitRuina, p: Vector3, r: float, alto: float, roto: bool) -> void:
	var lados := 14
	var perfil := [Vector2(1.0, -3.0), Vector2(1.0, 2.5), Vector2(1.08, 2.6), Vector2(1.08, 3.5), Vector2(0.99, 3.6), Vector2(0.95, 6.0), Vector2(0.66, alto * 0.62), Vector2(0.42, alto * 0.9), Vector2(0.52, alto * 0.91), Vector2(0.52, alto)]
	for i in lados:
		var a := TAU * i / lados
		var b := TAU * (i + 1) / lados
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		for j in perfil.size() - 1:
			if roto and i in [3, 4, 5, 6] and j > 4 or i == 0 and j == 0:
				continue
			var q: Vector2 = perfil[j]
			var s: Vector2 = perfil[j + 1]
			var f := da + db
			k.quad(p + da * r * q.x + Vector3.UP * q.y, p + db * r * q.x + Vector3.UP * q.y, p + db * r * s.x + Vector3.UP * s.y, p + da * r * s.x + Vector3.UP * s.y, f, 2, TIJOLO.darkened(0.08 * (j % 2)))
			k.quad(p + da * r * q.x * 0.9 + Vector3.UP * q.y, p + db * r * q.x * 0.9 + Vector3.UP * q.y, p + db * r * s.x * 0.9 + Vector3.UP * s.y, p + da * r * s.x * 0.9 + Vector3.UP * s.y, -f, 2, TIJOLO.darkened(0.55))
		if i != 0:
			var c := p + (da + db).normalized() * r * 0.95
			k.caixas.append(AABB(c - Vector3(1.0, 3.0, 1.0), Vector3(2.0, 9.0, 2.0)))
	m.bloco(p + Vector3(0, -0.2, 0), Vector3(3.4, 0.9, 3.4), K.BRASA if not roto else K.CALCADA, Color(0.9, 0.38, 0.1) if not roto else TIJOLO)
	if not roto:
		_luz(p + Vector3(0, 1.4, r * 0.6), 0.8)
	m.entulho(p + Vector3(r, 0, 0), 5.0, 24, _chao, 0.7)


func _moinho(k: KitRuina, m: KitRuina, p: Vector3) -> void:
	k.torre(p, 5.2, 14, func(i: int) -> float: return p.y + (17.0 if i < 9 else 17.0 - (i - 8) * 1.6), 0, 5.0, 1.0, false)
	k.agulha(p + Vector3.UP * 17.0, 6.0, 6.5, 14, K.TELHA, Color(0.55, 0.24, 0.17), Vector3(0.6, 0, 0), 0.7)
	var c := p + Vector3(0, 15.0, 6.3)
	k.trave(p + Vector3(0, 15.0, 0), c + Vector3(0, 0, 0.8), 0.7, 0.7, K.TABUA, VELHA)
	for i in 4:
		var a := i * PI * 0.5 + 0.5
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		var l: float = [12.0, 5.0, 12.0, 11.0][i]
		k.trave(c, c + d * l, 0.4, 0.4, K.TABUA, VELHA)
		for j in int(l) - 2:
			m.trave(c + d * (2.2 + j) - s * 0.2, c + d * (2.2 + j) + s * 2.2, 0.12, 0.14, K.TABUA, VELHA.lightened(0.1))
		if l > 11.0:
			for f: float in [-0.05, 0.05]:
				k.quad(c + d * 3.0 + Vector3(0, 0, f), c + d * (l - 3.0 * (i % 3)) + Vector3(0, 0, f), c + d * (l - 1.0) + s * 1.6 + Vector3(0, 0, f), c + d * 3.0 + s * 2.2 + Vector3(0, 0, f), Vector3(0, 0, f), K.ESCURO, Color(0.62, 0.36, 0.26))


## Vidral: agulhas claras, uma delas caída ao comprido, e estufas de vidro partido.
func _vidral(o: Vector3) -> void:
	var livres := [Vector3(o.x, o.z, 15.0)]
	for i in 6:
		var p := _sitio(o, 26.0 + i * 6.0, 11.0, livres)
		if p == Vector3.ZERO:
			continue
		var k := KitRuina.new(i)
		var m := KitRuina.new(i + 9)
		var alto: float = [34.0, 24.0, 41.0, 17.0, 28.0, 21.0][i]
		var parte := i == 3
		k.torre(p, 3.9, 8, func(j: int) -> float: return p.y + (alto if not parte else alto * (0.6 + 0.4 * _onda(j * 1.0, 4.0))), 0, 5.0, 0.8, false)
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			var d := Vector3(sin(a), 0, cos(a))
			var y := 5.0
			while y + 5.0 < alto * (0.6 if parte else 1.0):
				k.bloco(p + d * 3.62 + Vector3.UP * y, Vector3(1.5, 4.2, 0.14), K.VITRAL, Color(0.42, 0.62, 0.78), a)
				y += 7.0
			k.bloco(p + Vector3(sin(a + PI / 8.0), 0, cos(a + PI / 8.0)) * 4.0 - Vector3.UP * 4.0, Vector3(0.8, (alto * 0.6 if parte else alto) + 4.0, 0.8), K.TALHADA, AZULADA.lightened(0.2), a + PI / 8.0)
		if parte: # a ponta que caiu, deitada
			var q := p + Vector3(9.0, 1.2, 4.0)
			for j in 6:
				var a := TAU * j / 6.0
				var b := TAU * (j + 1) / 6.0
				var da := Vector3(0, sin(a), cos(a))
				var db := Vector3(0, sin(b), cos(b))
				k.bico(q + da * 3.0, q + db * 3.0, q + Vector3(17.0, -1.4, 5.0), da + db, K.TELHA, Color(0.34, 0.46, 0.60))
			m.entulho(p + Vector3(6.0, 0, 2.0), 7.0, 46, _chao, 1.0)
		else:
			k.agulha(p + Vector3.UP * alto, 4.9, 17.0 + i * 2.0, 8, K.TELHA, Color(0.34, 0.46, 0.60), Vector3(sin(i * 2.0), 0, cos(i * 3.0)) * 1.4)
		_poe(k, m, 1500.0)
	_cerca(o, 66.0, 0.0, TAU, 3.2, 0.5, AZULADA)
	_bairro(o, 20.0, 62.0, 18, livres, func(w: float, d: float, i: int) -> Array:
		if i % 3 == 0:
			return _estufa(w, d)
		return _casa(w, d, 6.0 if i % 2 else 9.0, {"pad": 18 if i % 2 else K.SILHARIA, "cor": Color(0.66, 0.70, 0.76) if i % 2 else AZULADA, "tpad": K.TELHA, "tcor": Color(0.34, 0.46, 0.60), "ruina": 0.5, "bico": 1.7, "telha": 0.5, "ogiva": true}))


func _estufa(w: float, d: float) -> Array:
	var k := KitRuina.new(acaso.randi())
	var m := KitRuina.new(acaso.randi())
	var n := maxi(int(d / 2.0), 4)
	for e: float in [-1.0, 1.0]:
		k.parede(Vector3(e * w * 0.5, 0, 0), 1, -d * 0.5, d * 0.5, 0.5, func(_s: float) -> float: return 1.05, [], K.SILHARIA, AZULADA)
	for i in n + 1:
		var z := -d * 0.5 + d * i / n
		var ant := Vector3(w * 0.5, 1.0, z)
		for j in range(1, 9):
			var a := PI * j / 8.0
			var p := Vector3(cos(a) * w * 0.5, 1.0 + sin(a) * w * 0.62, z)
			k.trave(ant, p, 0.16, 0.2, K.FERRO, Color(0.30, 0.36, 0.42))
			if i < n and acaso.randf() > 0.42:
				var f := (ant + p) * 0.5 - Vector3(0, 1.0, z)
				for lado: float in [-1.0, 1.0]:
					k.quad(ant, p, p + Vector3(0, 0, d / n), ant + Vector3(0, 0, d / n), f * lado, K.VITRAL, Color(0.46, 0.68, 0.78))
			ant = p
	for i in 3:
		m.bloco(Vector3(0, 0, -d * 0.3 + i * d * 0.3), Vector3(w * 0.4, 0.7, 1.6), K.SILHARIA, AZULADA.darkened(0.1))
		m.hera(Vector3(0, 0.0, -d * 0.3 + i * d * 0.3 + 0.84), w * 0.4, 0.8, Vector3.BACK)
	return [k, m]


## Altalua: o arco da lua, de pé no meio das forjas frias.
func _altalua(o: Vector3) -> void:
	var livres := [Vector3(o.x, o.z, 15.0)]
	var p := _sitio(o, 40.0, 22.0, livres)
	var k := KitRuina.new(1)
	var m := KitRuina.new(2)
	var cor := Color(0.36, 0.34, 0.42)
	var c := p + Vector3.UP * 23.0
	var q := 30
	for i in q: # crescente: grosso em baixo, afiado nas pontas
		var a := lerpf(-2.45, 2.45, float(i) / q)
		var b := lerpf(-2.45, 2.45, float(i + 1) / q)
		if i in [20, 21]:
			continue
		var ga := 5.4 * pow(cos(a / 2.45 * PI * 0.5), 0.8) + 0.3
		var gb := 5.4 * pow(cos(b / 2.45 * PI * 0.5), 0.8) + 0.3
		var da := Vector3(sin(a), -cos(a), 0)
		var db := Vector3(sin(b), -cos(b), 0)
		for z: float in [-1.0, 1.0]:
			k.quad(c + da * 22.0 + Vector3(0, 0, z * 1.6), c + db * 22.0 + Vector3(0, 0, z * 1.6), c + db * (22.0 - gb) + Vector3(0, 0, z * 1.6), c + da * (22.0 - ga) + Vector3(0, 0, z * 1.6), Vector3(0, 0, z), K.TALHADA, cor.lightened(0.05 * (i % 2)))
			if i % 3 == 0:
				var t := c + (da + db).normalized() * (22.0 - ga * 0.5)
				m.bloco(t + Vector3(0, -0.5, z * 1.66), Vector3(1.0, 1.0, 0.1), 12, Color(0.62, 0.74, 1.0))
		k.quad(c + da * 22.0 + Vector3(0, 0, -1.6), c + db * 22.0 + Vector3(0, 0, -1.6), c + db * 22.0 + Vector3(0, 0, 1.6), c + da * 22.0 + Vector3(0, 0, 1.6), da, K.SILHARIA, cor.darkened(0.1))
		k.quad(c + da * (22.0 - ga) + Vector3(0, 0, -1.6), c + db * (22.0 - gb) + Vector3(0, 0, -1.6), c + db * (22.0 - gb) + Vector3(0, 0, 1.6), c + da * (22.0 - ga) + Vector3(0, 0, 1.6), -da, K.SILHARIA, cor.lightened(0.1))
	k.bloco(p - Vector3.UP * 4.0, Vector3(17.0, 7.4, 7.0), K.SILHARIA, cor, 0.0, 0.8, true)
	m.entulho(p + Vector3(12.0, 0, 3.0), 10.0, 50, _chao, 1.4)
	_poe(k, m, 1600.0)
	for i in 5:
		p = _sitio(o, 28.0 + i * 7.0, 15.0, livres)
		if p == Vector3.ZERO:
			continue
		k = KitRuina.new(i + 4)
		m = KitRuina.new(i + 14)
		_forja(k, m, p, i, cor)
		_poe(k, m, 800.0)
	_cerca(o, 68.0, 0.0, TAU, 6.0, 0.7, cor)
	_bairro(o, 20.0, 63.0, 16, livres, func(w: float, d: float, i: int) -> Array:
		return _casa(w, d, 5.0 if i % 2 else 7.4, {"pad": K.SILHARIA if i % 2 else 18, "cor": cor if i % 2 else Color(0.52, 0.49, 0.58), "tpad": K.FERRO if i % 3 == 0 else K.TELHA, "tcor": Color(0.26, 0.24, 0.34), "ruina": 0.55, "bico": 0.75, "telha": 0.5, "chamine": true}))


func _forja(k: KitRuina, m: KitRuina, p: Vector3, i: int, cor: Color) -> void:
	k.torre(p, 6.0, 12, func(j: int) -> float: return p.y + 5.0 + 3.0 * _onda(j * 1.3, i), 0, 4.0, 1.0, false)
	var alto := 17.0 + float(i * 3 % 8)
	k.bloco(p + Vector3(0, -3.0, -5.2), Vector3(4.4, 9.0, 4.0), K.SILHARIA, cor.darkened(0.12), 0.0, 0.7, true)
	k.bloco(p + Vector3(0, 6.0, -5.2), Vector3(2.8, alto, 2.6), K.SILHARIA, cor, 0.0, 0.72)
	k.bloco(p + Vector3(0, 6.0 + alto, -5.2), Vector3(2.6, 0.8, 2.4), K.FERRO, FERRO, 0.0, 1.2)
	m.bloco(p + Vector3(0, 0, -3.0), Vector3(2.6, 1.1, 1.6), K.SILHARIA, cor.darkened(0.2))
	m.bloco(p + Vector3(0, 1.1, -3.0), Vector3(2.0, 0.3, 1.1), K.BRASA, Color(0.55, 0.68, 1.0))
	_luz(p + Vector3(0, 1.8, -2.4), 0.8)
	m.bloco(p + Vector3(1.2, 0, 0.4), Vector3(0.7, 0.7, 0.7), K.TABUA, VELHA)
	m.bloco(p + Vector3(1.2, 0.7, 0.4), Vector3(1.5, 0.45, 0.5), K.FERRO, FERRO, 0.3, 1.15)


## Carvalhosa: tudo madeira. O salão de três telhados, a paliçada e as casas em estacas.
func _carvalhosa(o: Vector3) -> void:
	var livres := [Vector3(o.x, o.z, 15.0)]
	var p := _sitio(o, 40.0, 26.0, livres)
	var k := KitRuina.new(1)
	var m := KitRuina.new(2)
	var tab := Color(0.42, 0.29, 0.19)
	var tel := Color(0.36, 0.34, 0.20)
	for i in 3:
		var w := 17.0 - i * 5.2
		var d := 25.0 - i * 6.4
		var h: float = [5.5, 4.2, 4.0][i]
		var y: float = [0.0, 9.5, 17.6][i]
		var c := _casa(w, d, h, {"pad": K.TABUA, "cor": tab.darkened(0.06 * i), "tpad": K.TELHA, "tcor": tel, "ruina": [0.3, 0.42, 0.5][i], "bico": 0.62 + i * 0.35, "telha": [0.86, 0.7, 0.6][i], "chamine": false, "grosso": 0.5})
		if i > 0:
			c[0].caixas.clear()
		k.junta(c[0], 0, p + Vector3.UP * y)
		for x: float in [-1.0, 1.0]: # cabeças de dragão nas pontas do telhado
			var a := p + Vector3(0, y + h + w * 0.5 * (0.62 + i * 0.35), x * d * 0.5)
			k.trave(a, a + Vector3(0, 1.6, x * 2.0), 0.36, 0.5, K.TABUA, tab.darkened(0.2))
			k.trave(a + Vector3(0, 1.6, x * 2.0), a + Vector3(0, 1.3, x * 3.4), 0.3, 0.44, K.TABUA, tab.darkened(0.2))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.trave(p + Vector3(x * 4.4, 0.0, z * 7.0), p + Vector3(x * 4.0, 17.0, z * 6.4), 0.7, 0.7, K.TABUA, tab.darkened(0.25))
	_poe(k, m, 1100.0)
	k = KitRuina.new(3)
	m = KitRuina.new(4)
	for i in 190: # paliçada
		var a := TAU * i / 190.0
		var q := o + Vector3(sin(a), 0, cos(a)) * 67.0
		if mapa.ate_estrada(q.x, q.z) < 7.0 or _onda(i * 0.35, 5.0) < 0.28 or mapa.ocupado(q.x, q.z, 1.0):
			continue
		q.y = _chao(q.x, q.z)
		var h := 4.2 + acaso.randf() * 1.6 - (2.4 if acaso.randf() < 0.16 else 0.0)
		var tomba := Vector3(sin(a), 0, cos(a)) * acaso.randf_range(-0.2, 0.9)
		k.trave(q - Vector3.UP * 2.0, q + Vector3.UP * h + tomba, 0.62, 0.62, K.TABUA, tab.darkened(acaso.randf() * 0.25))
		k.agulha(q + Vector3.UP * h + tomba, 0.44, 0.9, 4, K.TABUA, tab.lightened(0.15))
		if i % 2 == 0:
			k.caixas.append(AABB(q + Vector3(-1.1, -2.0, -1.1), Vector3(2.2, h + 2.0, 2.2)))
	_poe(k, m, 600.0)
	for i in 3: # torres de vigia em madeira
		p = _sitio(o, 48.0 + i * 5.0, 9.0, livres)
		if p == Vector3.ZERO:
			continue
		k = KitRuina.new(6 + i)
		m = KitRuina.new(9 + i)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				k.trave(p + Vector3(x * 3.2, -2.0, z * 3.2), p + Vector3(x * 2.0, 15.0, z * 2.0), 0.5, 0.5, K.TABUA, tab.darkened(0.2))
				k.caixas.append(AABB(p + Vector3(x * 3.0 - 0.5, -2, z * 3.0 - 0.5), Vector3(1, 8, 1)))
		for y in 3:
			for e in 4:
				var a := e * PI * 0.5
				var s := Vector3(cos(a), 0, -sin(a))
				var f := Vector3(sin(a), 0, cos(a))
				var r := 3.0 - y * 0.32
				k.trave(p + (f - s) * r + Vector3.UP * (1.0 + y * 4.4), p + (f + s) * (r - 0.3) + Vector3.UP * (5.2 + y * 4.4), 0.2, 0.24, K.TABUA, tab)
		k.bloco(p + Vector3.UP * 12.0, Vector3(6.0, 0.4, 6.0), K.TABUA, tab)
		if i != 1:
			k.agulha(p + Vector3.UP * 15.2, 4.6, 5.0, 4, K.TELHA, tel)
			_luz(p + Vector3(0, 13.2, 0), 0.7)
		_poe(k, m, 700.0)
	_bairro(o, 20.0, 60.0, 20, livres, func(w: float, d: float, i: int) -> Array:
		return _casa(w, d, 3.6 if i % 3 else 6.2, {"pad": K.TABUA if i % 2 else 18, "cor": tab if i % 2 else Color(0.62, 0.52, 0.38), "tpad": K.TELHA, "tcor": tel if i % 3 else Color(0.50, 0.31, 0.16), "ruina": 0.5, "bico": 1.35, "telha": 0.55, "travado": i % 2 == 0, "grosso": 0.5}))


## Primeiro sítio livre, a `r` metros do centro, para uma peça de `lado` metros. ZERO se não houver.
func _sitio(o: Vector3, r: float, lado: float, livres: Array) -> Vector3:
	for i in 220:
		var a := acaso.randf() * TAU
		var p := (o + Vector3(sin(a), 0, cos(a)) * clampf(r + i * 0.12, 0.0, 74.0)).snapped(Vector3(0.5, 0, 0.5))
		p.y = _chao(p.x, p.z)
		if _cabe(p, lado, lado, livres):
			return p
	printerr("sem sítio para ", lado, " em ", o)
	return Vector3.ZERO


func _solta(faz: Callable) -> KitRuina:
	var a := KitRuina.new(3)
	faz.call(a, KitRuina.new(4))
	return a

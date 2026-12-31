class_name MapaMundo
extends RefCounted
## Perguntas ao mundo de 4 x 4 km: altura, terra, estrada, água, pontes e lugares. Só lê; não desenha nada.
## O sul, por onde se chega, é -Z; as montanhas do norte ficam em +Z. A carta desenha-se com o norte para cima.

const X0 := -2296.0
const Z0 := -438.0
const LADO := 4096.0
const N := 1025
const PASSO := 4.0
const MAR := -0.75 ## nível do mar e das lagoas
const BORDA := 40.0 ## até onde se anda, a contar da beira da carta
const CASAS := 128 ## casas de 32 m por lado (caixas e chão sólido)
const HORTAS := 64 ## casas de 64 m por lado (plantas)

var d: DadosMundo
var terras: Array = [] ## nomes das terras, pelo índice de `bio`
var lugares: Array[Dictionary] = []
var pontes: Array = []
var _na_ponte := {} ## casa de 16 m -> [[a, b, meia largura], ...]
var _rios := {} ## casa de 64 m -> pontos [x, z, y, largura]


func _init(dados: DadosMundo) -> void:
	d = dados
	terras = d.mundo.nomes
	for l: Dictionary in d.mundo.lugares:
		var q := l.duplicate()
		q.em = Vector2(l.x, l.z)
		q.raio = float(l.get("r", 24.0))
		lugares.append(q)
	pontes = d.mundo.pontes
	for p: Dictionary in pontes:
		for i in range(1, p.v.size()):
			var a := Vector3(p.v[i - 1][0], p.v[i - 1][2], p.v[i - 1][1])
			var b := Vector3(p.v[i][0], p.v[i][2], p.v[i][1])
			var l := float(p.l) + 0.35
			for kx in range(int(floorf((minf(a.x, b.x) - l) / 16.0)), int(floorf((maxf(a.x, b.x) + l) / 16.0)) + 1):
				for kz in range(int(floorf((minf(a.z, b.z) - l) / 16.0)), int(floorf((maxf(a.z, b.z) + l) / 16.0)) + 1):
					(_na_ponte.get_or_add(Vector2i(kx, kz), []) as Array).append([a, b, l])


## Altura do terreno, com os mesmos triângulos que se veem e se pisam.
func chao(x: float, z: float) -> float:
	var u := clampf((x - X0) / PASSO, 0.0, N - 1.001)
	var v := clampf((z - Z0) / PASSO, 0.0, N - 1.001)
	var i := int(u)
	var k := int(v)
	var f := u - i
	var g := v - k
	var o := k * N + i
	var h := d.alt
	if f + g <= 1.0:
		return h[o] + f * (h[o + 1] - h[o]) + g * (h[o + N] - h[o])
	return h[o + N + 1] + (1.0 - f) * (h[o + N] - h[o + N + 1]) + (1.0 - g) * (h[o + 1] - h[o + N + 1])


## Altura do tabuleiro da ponte neste ponto, ou NAN.
func tabuleiro(x: float, z: float) -> float:
	var l: Variant = _na_ponte.get(Vector2i(int(floorf(x / 16.0)), int(floorf(z / 16.0))))
	if l == null:
		return NAN
	var melhor := NAN
	for s: Array in l:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var e := Vector2(b.x - a.x, b.z - a.z)
		var p := Vector2(x - a.x, z - a.z)
		var t := clampf(p.dot(e) / maxf(e.length_squared(), 0.01), 0.0, 1.0)
		if (p - e * t).length() < s[2]:
			var y := lerpf(a.y, b.y, t)
			if is_nan(melhor) or y > melhor:
				melhor = y
	return melhor


func altura(x: float, z: float) -> float:
	var t := tabuleiro(x, z)
	return t if not is_nan(t) else chao(x, z)


func normal(x: float, z: float) -> Vector3:
	return Vector3(chao(x - 2.0, z) - chao(x + 2.0, z), 4.0, chao(x, z - 2.0) - chao(x, z + 2.0)).normalized()


func _no(x: float, z: float) -> int:
	return clampi(roundi((z - Z0) / PASSO), 0, N - 1) * N + clampi(roundi((x - X0) / PASSO), 0, N - 1)


## Nome da terra: "miolo", "breu", "m_neve", "penedia"...
func terra(x: float, z: float) -> String:
	return terras[d.bio[_no(x, z)]]


## Metros até à estrada mais próxima (no máximo 25).
func ate_estrada(x: float, z: float) -> float:
	return d.via[_no(x, z)] * 0.1


func estrada(x: float, z: float) -> float:
	return 1.0 - smoothstep(1.8, 3.6, ate_estrada(x, z))


func dentro(p: Vector3) -> bool: # x e z
	return p.x > X0 + BORDA and p.x < X0 + LADO - BORDA and p.z > Z0 + BORDA and p.z < Z0 + LADO - BORDA


func lugar_em(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, p.z)
	for l in lugares:
		if (l.em as Vector2).distance_to(q) < l.raio:
			return l
	return {}


## Há alguma parede ou pedra neste ponto, à altura de uma pessoa?
func ocupado(x: float, z: float, folga := 0.5) -> bool:
	var c := int((z - Z0) / 32.0) * CASAS + int((x - X0) / 32.0)
	if c < 0 or c + 1 >= d.caixas_em.size():
		return true
	var y := altura(x, z)
	for i in range(d.caixas_em[c], d.caixas_em[c + 1]):
		var o := i * 7
		var q := d.caixas
		if x > q[o] - folga and x < q[o + 1] + folga and z > q[o + 4] - folga and z < q[o + 5] + folga and q[o + 3] > y + 0.4 and q[o + 2] < y + 1.6:
			return true
	return false


## Onde este ponto cai nas cartas do chão, de 0 a 1.
static func uv(q: Vector2) -> Vector2:
	return (q - Vector2(X0, Z0)) / LADO


## Onde este ponto cai no mapa pintado: o norte (+Z) fica em cima.
static func uv_carta(q: Vector2) -> Vector2:
	return Vector2.ONE - uv(q)


## Sítio firme e seco perto de `p`, para pôr alguém.
func livre_perto(p: Vector2, folga := 0.8, ate := 24.0) -> Vector3:
	for i in 60:
		var r := ate * sqrt(i / 60.0)
		var q := p + Vector2.from_angle(i * 2.4) * r
		var h := altura(q.x, q.y)
		if h > MAR + 0.3 and normal(q.x, q.y).y > 0.8 and not ocupado(q.x, q.y, folga):
			return Vector3(q.x, h, q.y)
	return Vector3(p.x, altura(p.x, p.y), p.y)

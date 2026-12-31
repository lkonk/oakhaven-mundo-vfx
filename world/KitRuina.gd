class_name KitRuina
extends RefCounted
## Pedra, arcos, torres e madeira montados por código (kitbash), no formato do material das construções:
## UV em metros e a matéria no alfa da cor (tabela no topo de shaders/dark_fantasy_masonry.gdshader).
## Cada peça deita também as suas caixas de colisão em `caixas`, alinhadas com os eixos do mundo.

const SILHARIA := 1
const TELHA := 3
const TABUA := 4
const VITRAL := 6
const BRASA := 8
const LUME := 10
const FERRO := 11
const ROCHA := 15
const TALHADA := 16
const HERA := 17
const CALCADA := 19
const ESCURO := 0

const PEDRA := Color(0.50, 0.49, 0.47)
const PEDRA_FRIA := Color(0.40, 0.43, 0.49)
const CLARA := Color(0.60, 0.57, 0.51)
const MADEIRA := Color(0.36, 0.27, 0.20)
const VAO := Color(0.05, 0.06, 0.09)
const MUSGO := Color(0.24, 0.34, 0.16)

var v := PackedVector3Array()
var n := PackedVector3Array()
var u := PackedVector2Array()
var c := PackedColorArray()
var ix := PackedInt32Array()
var caixas: Array[AABB] = []
var sorte := RandomNumberGenerator.new()


func _init(semente := 1) -> void:
	sorte.seed = semente


func malha() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Um quadrilátero a-b-c-d à volta, visto do lado de `fora`.
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, fora: Vector3, pad: int, cor: Color) -> void:
	var nn := (p1 - p0).cross(p3 - p0)
	if nn.length_squared() < 1e-6:
		nn = (p2 - p1).cross(p3 - p1)
	nn = nn.normalized()
	var troca := nn.dot(fora) < 0.0
	if troca:
		nn = -nn
	var s := Vector3.UP.cross(nn).normalized() if absf(nn.y) < 0.8 else Vector3.RIGHT
	var w := nn.cross(s)
	var o := v.size()
	for q: Vector3 in [p0, p1, p2, p3]:
		v.append(q)
		n.append(nn)
		u.append(Vector2(q.dot(s), q.dot(w)))
		c.append(Color(cor.r, cor.g, cor.b, pad * 8.0 / 255.0))
	# o Godot mostra a face cujos vértices andam no sentido do relógio
	ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3] if troca else [o, o + 2, o + 1, o, o + 3, o + 2])


## Caixa com a base em `pe`; `fecho` encolhe o topo (contrafortes, base em talude).
func bloco(pe: Vector3, t: Vector3, pad := SILHARIA, cor := PEDRA, giro := 0.0, fecho := 1.0, solido := false) -> void:
	var b := Basis(Vector3.UP, giro)
	var x := t.x * 0.5
	var z := t.z * 0.5
	var k: Array[Vector3] = []
	for y in 2:
		var f := 1.0 if y == 0 else fecho
		for q: Vector2 in [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)]:
			k.append(pe + b * Vector3(q.x * f, t.y * y, q.y * f))
	for i in 4:
		var j := (i + 1) % 4
		quad(k[i], k[j], k[j + 4], k[i + 4], b * [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i], pad, cor)
	quad(k[4], k[5], k[6], k[7], Vector3.UP, pad, cor)
	if solido:
		var e := absf(cos(giro)) * t.x + absf(sin(giro)) * t.z
		var g := absf(sin(giro)) * t.x + absf(cos(giro)) * t.z
		caixas.append(AABB(pe - Vector3(e * 0.5, 0, g * 0.5), Vector3(e, t.y, g)))


## Trave entre dois pontos quaisquer.
func trave(a: Vector3, b: Vector3, largo: float, alto: float, pad := TABUA, cor := MADEIRA) -> void:
	var d := (b - a).normalized()
	var s := (Vector3.UP.cross(d) if absf(d.y) < 0.95 else Vector3.RIGHT).normalized() * largo * 0.5
	var w := d.cross(s).normalized() * alto * 0.5
	var q := [s + w, -s + w, -s - w, s - w]
	for i in 4:
		var j := (i + 1) % 4
		quad(a + q[i], b + q[i], b + q[j], a + q[j], (q[i] + q[j]).normalized(), pad, cor)
	quad(a + q[0], a + q[1], a + q[2], a + q[3], -d, pad, cor)
	quad(b + q[0], b + q[1], b + q[2], b + q[3], d, pad, cor)


## Pano de muralha ao longo de X, de x0 a x1. `chao(x)` dá a base; o alicerce desce `funda` metros abaixo dela.
## `alto(x)` dá o topo (cota): é por aí que a parede se mostra inteira ou caída.
func pano(x0: float, x1: float, z: float, grosso: float, chao: Callable, alto: Callable, funda := 5.0, ameias := true) -> void:
	var passo := 1.3
	var q := maxi(ceili((x1 - x0) / passo), 1)
	passo = (x1 - x0) / q
	var m := grosso * 0.5
	var topo := PackedFloat32Array()
	for i in q:
		var x := x0 + (i + 0.5) * passo
		topo.append(snappedf(float(alto.call(x)), 0.4))
	for i in q:
		var a := x0 + i * passo
		var b := a + passo
		var y0 := minf(float(chao.call(a)), float(chao.call(b))) - funda
		var pe := y0 + funda + 1.5
		var y := topo[i]
		if y <= pe - 1.4:
			continue
		var cor := PEDRA.lerp(PEDRA_FRIA, sorte.randf() * 0.7)
		for lado: float in [-1.0, 1.0]:
			var f := Vector3(0, 0, lado)
			var za := z + lado * (m + 0.55)
			var zb := z + lado * m
			var s := minf(pe, y)
			quad(Vector3(a, y0, za), Vector3(b, y0, za), Vector3(b, s, za), Vector3(a, s, za), f, SILHARIA, PEDRA_FRIA)
			quad(Vector3(a, s, za), Vector3(b, s, za), Vector3(b, s + 0.35, zb), Vector3(a, s + 0.35, zb), Vector3(0, 1, lado), SILHARIA, CLARA)
			if y > pe:
				quad(Vector3(a, s, zb), Vector3(b, s, zb), Vector3(b, y, zb), Vector3(a, y, zb), f, SILHARIA, cor)
		quad(Vector3(a, y, z - m), Vector3(b, y, z - m), Vector3(b, y, z + m), Vector3(a, y, z + m), Vector3.UP, SILHARIA, CLARA)
		# os degraus entre colunas de altura diferente
		var ant := topo[i - 1] if i > 0 else y0
		var seg := topo[i + 1] if i < q - 1 else y0
		if ant < y:
			quad(Vector3(a, maxf(ant, y0), z - m), Vector3(a, maxf(ant, y0), z + m), Vector3(a, y, z + m), Vector3(a, y, z - m), Vector3.LEFT, SILHARIA, PEDRA_FRIA)
		if seg < y:
			quad(Vector3(b, maxf(seg, y0), z - m), Vector3(b, maxf(seg, y0), z + m), Vector3(b, y, z + m), Vector3(b, y, z - m), Vector3.RIGHT, SILHARIA, PEDRA_FRIA)
		if ameias and i % 2 == 0 and absf(ant - y) < 0.3 and absf(seg - y) < 0.3 and sorte.randf() < 0.86:
			bloco(Vector3((a + b) * 0.5, y, z + (m - 0.3)), Vector3(passo * 0.96, 1.0 + sorte.randf() * 0.2, 0.6), SILHARIA, cor)
			bloco(Vector3((a + b) * 0.5, y, z - (m - 0.3)), Vector3(passo * 0.96, 1.0 + sorte.randf() * 0.2, 0.6), SILHARIA, cor)
		if ameias and i % 6 == 3 and y - pe > 4.5: # seteiras
			for lado: float in [-1.0, 1.0]:
				bloco(Vector3((a + b) * 0.5, pe + 2.6, z + lado * (m - 0.03)), Vector3(0.24, 1.4, 0.1), ESCURO, VAO)
	# as colisões seguem a parede, quatro colunas de cada vez, e entram umas nas outras
	for i in range(0, q, 4):
		var y := 1e9
		for k in range(i, mini(i + 4, q)):
			y = minf(y, topo[k])
		var a := x0 + i * passo
		var b := x0 + mini(i + 4, q) * passo
		var y0 := minf(float(chao.call(a)), float(chao.call(b))) - funda
		if y > y0 + funda + 0.3:
			caixas.append(AABB(Vector3(a - 0.15, y0, z - m - 0.1), Vector3(b - a + 0.3, y + 1.0 - y0, grosso + 0.2)))


## Contraforte encostado a uma face da muralha.
func contraforte(x: float, z: float, lado: float, y0: float, alto: float) -> void:
	bloco(Vector3(x, y0, z + lado * 0.8), Vector3(1.8, alto * 0.62, 1.7), SILHARIA, PEDRA_FRIA, 0.0, 0.94, true)
	bloco(Vector3(x, y0 + alto * 0.62, z + lado * 0.55), Vector3(1.5, alto * 0.30, 1.2), SILHARIA, PEDRA, 0.0, 0.86)
	bloco(Vector3(x, y0 + alto * 0.60, z + lado * 0.85), Vector3(2.0, 0.22, 1.9), TALHADA, CLARA)


## Torre redonda e oca. `topo(i)` dá a cota de cada lado; `porta` é o lado aberto por baixo, ou -1.
func torre(p: Vector3, raio: float, lados: int, topo: Callable, porta := -1, funda := 6.0, grosso := 1.1, ameias := true) -> void:
	var alt := PackedFloat32Array()
	for i in lados:
		alt.append(snappedf(float(topo.call(i)), 0.4))
	var ri := raio - grosso
	for i in lados:
		var a := TAU * i / lados
		var b := TAU * (i + 1) / lados
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		var dm := (da + db).normalized()
		var y := alt[i]
		var y0 := p.y - funda
		var pe := p.y + 1.6
		var cor := PEDRA.lerp(PEDRA_FRIA, sorte.randf() * 0.8)
		var de := y0
		if i == porta:
			de = p.y + 3.1
		else:
			quad(p + da * (raio + 0.6) + Vector3.UP * (y0 - p.y), p + db * (raio + 0.6) + Vector3.UP * (y0 - p.y), p + db * (raio + 0.6) + Vector3.UP * 1.6, p + da * (raio + 0.6) + Vector3.UP * 1.6, dm, SILHARIA, PEDRA_FRIA)
			quad(p + da * (raio + 0.6) + Vector3.UP * 1.6, p + db * (raio + 0.6) + Vector3.UP * 1.6, p + db * raio + Vector3.UP * 2.0, p + da * raio + Vector3.UP * 2.0, dm + Vector3.UP, TALHADA, CLARA)
			de = pe
		var sobe := func(d: Vector3, r: float, yy: float) -> Vector3: return Vector3(p.x + d.x * r, yy, p.z + d.z * r)
		quad(sobe.call(da, raio, de), sobe.call(db, raio, de), sobe.call(db, raio, y), sobe.call(da, raio, y), dm, SILHARIA, cor)
		var dentro := p.y + 3.1 if i == porta else p.y - 0.4
		quad(sobe.call(da, ri, dentro), sobe.call(db, ri, dentro), sobe.call(db, ri, y), sobe.call(da, ri, y), -dm, SILHARIA, PEDRA_FRIA * 0.7)
		quad(sobe.call(da, ri, y), sobe.call(db, ri, y), sobe.call(db, raio, y), sobe.call(da, raio, y), Vector3.UP, SILHARIA, CLARA)
		if i == porta:
			quad(sobe.call(da, ri, de), sobe.call(db, ri, de), sobe.call(db, raio, de), sobe.call(da, raio, de), Vector3.DOWN, TALHADA, CLARA)
			for d: Vector3 in [da, db]:
				quad(sobe.call(d, ri, p.y - 0.4), sobe.call(d, raio, p.y - 0.4), sobe.call(d, raio, de), sobe.call(d, ri, de), (dm - d).slide(Vector3.UP), TALHADA, CLARA)
		var seg := alt[(i + 1) % lados]
		if absf(seg - y) > 0.1:
			var lo := minf(seg, y)
			var hi := maxf(seg, y)
			var f := db.cross(Vector3.UP) * (1.0 if seg > y else -1.0)
			quad(sobe.call(db, ri, lo), sobe.call(db, raio, lo), sobe.call(db, raio, hi), sobe.call(db, ri, hi), f, SILHARIA, PEDRA_FRIA)
		# cordão e cachorros por baixo do parapeito
		var cimo := p.y + (alt[0] - p.y) - 1.6
		if ameias and y > cimo + 1.0:
			quad(sobe.call(da, raio + 0.35, cimo), sobe.call(db, raio + 0.35, cimo), sobe.call(db, raio + 0.35, y), sobe.call(da, raio + 0.35, y), dm, SILHARIA, PEDRA)
			quad(sobe.call(da, raio, cimo - 0.5), sobe.call(db, raio, cimo - 0.5), sobe.call(db, raio + 0.35, cimo), sobe.call(da, raio + 0.35, cimo), dm + Vector3.DOWN, TALHADA, CLARA)
			quad(sobe.call(da, raio, y), sobe.call(db, raio, y), sobe.call(db, raio + 0.35, y), sobe.call(da, raio + 0.35, y), Vector3.UP, SILHARIA, CLARA)
			if i % 2 == 0:
				bloco(sobe.call(dm, raio + 0.02, y), Vector3(TAU * raio / lados * 0.95, 1.0, 0.6), SILHARIA, PEDRA, atan2(dm.x, dm.z))
		if i % 4 == 1 and y - p.y > 7.0:
			bloco(sobe.call(dm, raio - 0.03, p.y + 5.0), Vector3(0.26, 1.5, 0.1), ESCURO, VAO, atan2(dm.x, dm.z))
		if i != porta:
			var meio: Vector3 = sobe.call(dm, raio - grosso * 0.5, 0.0)
			var l := TAU * raio / lados
			var ex := absf(dm.x) * grosso + absf(dm.z) * l
			var ez := absf(dm.z) * grosso + absf(dm.x) * l
			caixas.append(AABB(Vector3(meio.x - ex * 0.5, y0, meio.z - ez * 0.5), Vector3(ex, y - y0, ez)))


## Vão em ogiva atravessado numa parede: abre ao longo de Z (ou de X com `giro` a 90 graus).
## `p` é o chão no meio do vão. Devolve a altura do fecho.
func ogiva(p: Vector3, vao: float, reto: float, grosso: float, por_cima: float, giro := 0.0, cor := PEDRA, funda := 0.0, partido := 1.0) -> float:
	var b := Basis(Vector3.UP, giro)
	var r := vao * 0.86
	var pts: Array[Vector2] = [Vector2(-vao * 0.5, -funda)]
	var fim := acos((r - vao * 0.5) / r)
	for i in 7:
		var a := fim * i / 6.0
		pts.append(Vector2(-vao * 0.5 + r - r * cos(a), reto + r * sin(a)))
	var alto := pts[-1].y
	for i in range(6, -1, -1):
		pts.append(Vector2(-pts[i + 1].x, pts[i + 1].y))
	pts.append(Vector2(vao * 0.5, -funda))
	var cimo := alto + por_cima
	var g := grosso * 0.5
	var no := func(q: Vector2, z: float) -> Vector3: return p + b * Vector3(q.x, q.y, z)
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var d := pts[i]
		if float(i) / pts.size() > partido:
			break
		# o intradorso, com aduelas mais claras
		quad(no.call(a, -g), no.call(d, -g), no.call(d, g), no.call(a, g), b * Vector3(-(a.x + d.x), -0.4 if i > 1 and i < pts.size() - 1 else 0.0, 0), TALHADA, CLARA)
		if a.x == d.x:
			continue
		for lado: float in [-1.0, 1.0]:
			var f := b * Vector3(0, 0, lado)
			quad(no.call(a, lado * g), no.call(d, lado * g), no.call(Vector2(d.x, cimo), lado * g), no.call(Vector2(a.x, cimo), lado * g), f, SILHARIA, cor)
			# aduelas salientes
			var ca := Vector2(0, reto)
			var oa := a + (a - ca).normalized() * 0.42
			var od := d + (d - ca).normalized() * 0.42
			quad(no.call(a, lado * (g + 0.1)), no.call(d, lado * (g + 0.1)), no.call(od, lado * (g + 0.1)), no.call(oa, lado * (g + 0.1)), f, TALHADA, CLARA.darkened(0.12 * (i % 2)))
			quad(no.call(oa, lado * g), no.call(od, lado * g), no.call(od, lado * (g + 0.1)), no.call(oa, lado * (g + 0.1)), Vector3.UP, TALHADA, CLARA)
		quad(no.call(Vector2(a.x, cimo), -g), no.call(Vector2(d.x, cimo), -g), no.call(Vector2(d.x, cimo), g), no.call(Vector2(a.x, cimo), g), Vector3.UP, SILHARIA, CLARA)
	# os ombros, onde o arco assenta
	for lado: float in [-1.0, 1.0]:
		if lado < 0.0 or partido >= 1.0:
			bloco(p + b * Vector3(lado * (vao * 0.5 + 0.34), reto - 0.5, 0), Vector3(0.72, cimo - reto + 0.5, grosso * 0.98), SILHARIA, cor, giro)
	return cimo


## Pilar com base e capitel.
func pilar(p: Vector3, alto: float, largo: float, solido := true, funda := 2.0) -> void:
	bloco(p + Vector3(0, -funda, 0), Vector3(largo * 1.5, funda + 0.5, largo * 1.5), TALHADA, PEDRA_FRIA)
	bloco(p + Vector3(0, 0.5, 0), Vector3(largo, alto - 0.9, largo), SILHARIA, PEDRA, 0.0, 0.94)
	bloco(p + Vector3(0, alto - 0.4, 0), Vector3(largo * 1.35, 0.4, largo * 1.35), TALHADA, CLARA)
	if solido:
		caixas.append(AABB(p - Vector3(largo * 0.6, funda, largo * 0.6), Vector3(largo * 1.2, alto + funda, largo * 1.2)))


## Pedras caídas à volta de um ponto. Sem colisão própria: passa-se por cima.
func entulho(p: Vector3, raio: float, quantas: int, chao: Callable, tam := 0.5) -> void:
	for i in quantas:
		var a := sorte.randf() * TAU
		var r := raio * sqrt(sorte.randf())
		var q := p + Vector3(cos(a) * r, 0, sin(a) * r)
		var t := tam * sorte.randf_range(0.4, 1.3) * (1.2 - r / raio * 0.6)
		q.y = float(chao.call(q.x, q.z)) - t * 0.42
		bloco(q, Vector3(t * 1.5, t, t), SILHARIA, PEDRA.lerp(CLARA, sorte.randf()), sorte.randf() * TAU, 0.9)


## Hera que cai do alto de uma face virada para `fora`: ramos de comprimentos diferentes, mais cheios em cima.
func hera(p: Vector3, largo: float, alto: float, fora: Vector3) -> void:
	var s := Vector3.UP.cross(fora).normalized()
	var x := -largo * 0.5
	var cai := 0.6
	while x < largo * 0.5:
		var l := sorte.randf_range(0.35, 0.8)
		cai = clampf(cai + sorte.randf_range(-0.34, 0.34), 0.15, 1.0) * (1.0 - 0.6 * pow(absf(x) / (largo * 0.5), 3.0))
		var a := p + s * x + fora * sorte.randf_range(0.04, 0.12) + Vector3.UP * alto
		var b := a + s * l
		var f := Vector3.DOWN * alto * cai
		quad(a + f, b + f * sorte.randf_range(0.8, 1.05), b, a, fora, HERA, MUSGO.lerp(Color(0.16, 0.30, 0.20), sorte.randf()))
		x += l * 0.82

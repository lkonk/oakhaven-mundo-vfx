class_name FloraCalcada
extends RefCounted
## As plantas do mapa. As malhas fazem-se aqui, por conta; ramos, casca, fetos e erva são recortes
## de fotografias livres (assets/texturas). Tudo tem o pivô no chão.
##   abetos 0 a 2 e árvore morta (3)    feto    tufo de erva    cartão das árvores de longe

const MAT_FOLHA := preload("res://data/folha.tres")
const MAT_FETO := preload("res://data/feto.tres")
const MAT_LONGE := preload("res://data/arvore_longe.tres")
const MAT_SOMBRA := preload("res://data/arvore_sombra.tres")
const MAT_ERVA := preload("res://data/erva.tres")
## Altura de cada árvore, em metros.
const ALTOS: Array[float] = [12.5, 15.0, 17.5, 9.5]
## Onde está a casca na textura das folhas: u0, u1, v0, v1.
const CASCA := Vector4(0.7495, 0.9965, 0.6715, 0.9965)

static var _feitas := {}


## Malha pronta, feita uma só vez: "arvore0" a "arvore3", "feto", "tufo", "cartao", "sombra".
static func da(nome: String) -> ArrayMesh:
	if not _feitas.has(nome):
		var m: ArrayMesh
		match nome:
			"feto":
				m = _feto()
				m.surface_set_material(0, MAT_FETO)
			"tufo":
				m = _tufo()
				m.surface_set_material(0, MAT_ERVA)
			"cartao":
				m = _cartao()
				m.surface_set_material(0, MAT_LONGE)
			"sombra":
				m = _cartao()
				m.surface_set_material(0, MAT_SOMBRA)
			"arvore3":
				m = _morta(ALTOS[3])
				m.surface_set_material(0, MAT_FOLHA)
			_:
				var i := int(nome.right(1))
				m = _abeto(41 + i * 7, ALTOS[i])
				m.surface_set_material(0, MAT_FOLHA)
		_feitas[nome] = m
	return _feitas[nome]


## Até onde vai a árvore de perto, em metros. Depois dela entra o cartão, no mesmo grão.
static func troca(metros: float) -> void:
	for m: ShaderMaterial in [MAT_FOLHA, MAT_LONGE]:
		m.set_shader_parameter("troca", metros)
	MAT_FETO.set_shader_parameter("troca", metros * 0.6)


static func vento(v: Vector4) -> void:
	for m: ShaderMaterial in [MAT_FOLHA, MAT_FETO, MAT_ERVA]:
		m.set_shader_parameter("mundo_vento", v)


## Os cartões de sombra viram-se para o sol.
static func sol(para: Vector3) -> void:
	MAT_SOMBRA.set_shader_parameter("sol", para)


## Onde está a câmara e quem pisa a erva. Uma vez por quadro.
static func olha(camara: Vector3, pes: Vector3) -> void:
	for m: ShaderMaterial in [MAT_FOLHA, MAT_FETO, MAT_LONGE, MAT_ERVA]:
		m.set_shader_parameter("olho", camara)
	MAT_ERVA.set_shader_parameter("pisa", pes)


# ---------- Malhas ----------

class Molde:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func ponto(p: Vector3, normal: Vector3, uv: Vector2, cor: Color) -> void:
		v.append(p)
		n.append(normal)
		u.append(uv)
		c.append(cor)

	## Liga duas filas de `largo` pontos, a que começa em `a` e a que começa em `b`.
	func liga(a: int, b: int, largo: int) -> void:
		for k in largo - 1:
			i.append_array([a + k, a + k + 1, b + k, a + k + 1, b + k + 1, b + k])

	## Tubo de casca. A textura vai e volta em espelho: não há costura nem repetição à vista.
	func tubo(pontos: Array[Vector3], raios: Array[float], lados: int, mexe: Vector2, luz: Vector2) -> void:
		var antes := -1
		var corre := 0.0
		for k in pontos.size():
			var d := (pontos[mini(k + 1, pontos.size() - 1)] - pontos[maxi(k - 1, 0)]).normalized()
			var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
			var y := d.cross(x)
			var t := float(k) / (pontos.size() - 1)
			var agora := v.size()
			var alto := pingpong(corre, 1.0)
			for l in lados + 1:
				var a := TAU * l / lados
				var fora := x * cos(a) + y * sin(a)
				ponto(pontos[k] + fora * raios[k], fora, Vector2(lerpf(CASCA.x, CASCA.y, pingpong(l * 2.0 / lados, 1.0)), lerpf(CASCA.z, CASCA.w, alto)), Color(lerpf(mexe.x, mexe.y, t), lerpf(luz.x, luz.y, t), 0.5))
			if antes >= 0:
				for l in lados:
					i.append_array([antes + l, antes + l + 1, agora + l, antes + l + 1, agora + l + 1, agora + l])
			antes = agora
			corre += 1.0

	func fecha() -> ArrayMesh:
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_NORMAL] = n
		d[Mesh.ARRAY_TEX_UV] = u
		d[Mesh.ARRAY_COLOR] = c
		d[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		return m


## Abeto: tronco limpo em baixo, andares de ramos que descem em baixo e sobem no cimo.
static func _abeto(semente: int, alto: float) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var m := Molde.new()
	var eixo: Array[Vector3] = []
	var raios: Array[float] = []
	for k in 7:
		var t := k / 6.0
		eixo.append(Vector3(r.randf_range(-0.06, 0.06) * t, -0.5 + (alto * 0.95 + 0.5) * t, r.randf_range(-0.06, 0.06) * t))
		raios.append(alto * lerpf(0.0205, 0.0012, pow(t, 0.8)) * (1.45 if k == 0 else 1.0))
	m.tubo(eixo, raios, 7, Vector2(0.0, 0.25), Vector2(0.80, 0.45))
	# ramos secos no tronco nu
	var nu := alto * r.randf_range(0.17, 0.24)
	for k in 5:
		var y := nu * r.randf_range(0.5, 1.05)
		var a := r.randf() * TAU
		var d := Vector3(cos(a), r.randf_range(-0.25, 0.1), sin(a))
		var o := Vector3(0, y, 0)
		m.tubo([o, o + d * r.randf_range(0.7, 1.5)], [0.030, 0.008], 3, Vector2(0.0, 0.2), Vector2(0.5, 0.9))
	var y := nu
	var giro := r.randf() * TAU
	while y < alto * 0.955:
		var k := clampf((y - nu) / (alto * 0.955 - nu), 0.0, 1.0)
		var comp := alto * 0.235 * pow(1.0 - k, 0.82) * lerpf(0.70, 1.0, smoothstep(0.0, 0.18, k)) + 0.36
		var passo := lerpf(alto * 0.062, alto * 0.030, k)
		var quantos := 6 if k < 0.5 else 5 if k < 0.8 else 4
		for i in quantos:
			var a := giro + TAU * (i + r.randf_range(-0.3, 0.3)) / quantos
			_ramo(m, r, Vector3(0, y + r.randf_range(-0.5, 0.5) * passo, 0), a, comp * r.randf_range(0.74, 1.16), lerpf(-0.06, 0.55, k * k), k, 1.0)
		# ramos curtos e caídos, na sombra: tapam o tronco
		if k < 0.8:
			for i in 3:
				_ramo(m, r, Vector3(0, y + r.randf_range(0.2, 0.8) * passo, 0), giro + TAU * (i + 0.5) / 3.0, comp * 0.52, -0.75, k, 0.55)
		giro += 0.83
		y += passo
	# o cimo: dois ramos em pé, cruzados
	for a: float in [0.4, 0.4 + PI * 0.5]:
		var s := Vector3(cos(a), 0, sin(a)) * alto * 0.026
		var b := m.v.size()
		for t: float in [0.0, 1.0]:
			for l: float in [-1.0, 1.0]:
				m.ponto(Vector3(0, alto * lerpf(0.885, 1.0, t), 0) + s * l * (1.0 - t * 0.4), Vector3(0, 1, 0), Vector2(lerpf(0.45, 0.995, t), 0.166 + 0.163 * l), Color(0.7, 1.0, 0.5))
		m.liga(b, b + 2, 2)
	return m.fecha()


## Um ramo: folha dobrada em telhado, para se ver de lado, com a queda própria do peso.
static func _ramo(m: Molde, r: RandomNumberGenerator, o: Vector3, a: float, comp: float, sobe: float, k: float, luz: float) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var s := Vector3(-sin(a), 0, cos(a))
	var meia := comp * lerpf(0.25, 0.32, k)
	var tomba := r.randf_range(-0.55, 0.55)
	var acaso := r.randf()
	var v0 := 0.002 if r.randf() < 0.5 else 0.3345
	var b := m.v.size()
	var partes := 2 if k < 0.6 else 1
	for f in partes + 1:
		var t := float(f) / partes
		var meio := o + d * comp * t + Vector3(0, comp * (sobe * t - 0.30 * t * t), 0)
		for l: float in [-1.0, 0.0, 1.0]:
			var p := meio + s * l * meia + Vector3(0, -absf(l) * meia * 0.95 + l * meia * tomba, 0)
			var normal := (d * (0.35 + 0.65 * t) + Vector3(0, 0.80, 0) + s * l * 0.5).normalized()
			m.ponto(p, normal, Vector2(lerpf(0.002, 0.996, t), v0 + (l * 0.5 + 0.5) * 0.330), Color(t * lerpf(0.4, 1.0, k), lerpf(0.28, 1.0, t) * lerpf(0.70, 1.0, k) * luz, acaso))
	for f in partes:
		m.liga(b + f * 3, b + f * 3 + 3, 3)


## Árvore morta: tronco torto e ramos nus, na mesma casca.
static func _morta(alto: float) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 907
	var m := Molde.new()
	var eixo: Array[Vector3] = [Vector3(0, -0.5, 0)]
	var raios: Array[float] = [0.36]
	var p := Vector3(0, 0.3, 0)
	var d := Vector3(0.05, 1, 0.0)
	for k in 6:
		eixo.append(p)
		raios.append(lerpf(0.25, 0.045, k / 5.0))
		d = (d + Vector3(r.randf_range(-0.2, 0.2), 0.25, r.randf_range(-0.2, 0.2))).normalized()
		p += d * (alto - 0.3) / 5.4
	m.tubo(eixo, raios, 7, Vector2(0.0, 0.35), Vector2(0.75, 1.0))
	for k in 12:
		var t := lerpf(0.28, 0.97, k / 11.0) * 5.0 + 1.0
		var i := mini(int(t), eixo.size() - 2)
		var o := eixo[i].lerp(eixo[i + 1], t - i)
		var a := k * 2.4 + r.randf_range(-0.4, 0.4)
		var comp := lerpf(3.1, 0.9, k / 11.0) * r.randf_range(0.7, 1.2)
		var g := Vector3(cos(a), r.randf_range(0.25, 0.75), sin(a)).normalized()
		var meio := o + g * comp * 0.5
		var fim := meio + (g + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.15, 0.6), r.randf_range(-0.4, 0.4))).normalized() * comp * 0.5
		var grosso := lerpf(0.085, 0.03, k / 11.0)
		m.tubo([o, meio, fim], [grosso, grosso * 0.6, 0.008], 4, Vector2(0.1, 0.8), Vector2(0.8, 1.0))
		for j in 3:
			var q := o.lerp(meio, r.randf_range(0.5, 1.0)) if j == 0 else meio.lerp(fim, r.randf_range(0.0, 0.8))
			var h := (g + Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 1.0), r.randf_range(-1, 1))).normalized()
			m.tubo([q, q + h * comp * r.randf_range(0.2, 0.42)], [grosso * 0.4, 0.005], 3, Vector2(0.5, 1.0), Vector2(0.9, 1.0))
	return m.fecha()


## Feto: oito folhas em roda, arqueadas. Um metro de largura.
static func _feto() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var m := Molde.new()
	for i in 8:
		var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-sin(a), 0, cos(a))
		var comp := r.randf_range(0.52, 0.78)
		var pe := r.randf_range(0.55, 1.05)
		var u0 := 3.0 / 1024.0 + (i % 3) * 0.25
		var b := m.v.size()
		for f in 4:
			var t := f / 3.0
			var p := d * comp * (t * 0.35 + t * t * 0.65) + Vector3(0, comp * pe * (t * 1.5 - t * t * 1.05), 0)
			for l: float in [-1.0, 1.0]:
				m.ponto(p + s * l * comp * 0.33 + Vector3(0, -0.02, 0), (Vector3(0, 1, 0) + d * t * 0.6).normalized(), Vector2(u0 + (l * 0.5 + 0.5) * 0.2441, lerpf(0.998, 0.671, t)), Color(t * 0.35, lerpf(0.35, 1.0, t), r.randf()))
			if f > 0:
				m.liga(b + f * 2 - 2, b + f * 2, 2)
	return m.fecha()


## Tufo: três cartões em triângulo, 1 m de lado e 1 m de alto. A instância dá-lhe a medida.
static func _tufo() -> ArrayMesh:
	var m := Molde.new()
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		var s := Vector3(cos(a), 0, sin(a)) * 0.5
		var fora := Vector3(-sin(a), 0, cos(a)) * 0.13
		var b := m.v.size()
		for t: float in [0.0, 0.45, 1.0]:
			for l: float in [-1.0, 1.0]:
				# em leque: apertado no pé, aberto em cima
				m.ponto(s * l * lerpf(0.58, 1.12, t) + fora * (0.7 + t * 1.5) + Vector3(0, t, 0), Vector3.UP, Vector2(l * 0.5 + 0.5, 1.0 - t), Color(t, 1, 1))
		m.liga(b, b + 2, 2)
		m.liga(b + 2, b + 4, 2)
	return m.fecha()


static func _cartao() -> ArrayMesh:
	var m := Molde.new()
	for y: float in [0.0, 1.0]:
		for x: float in [-0.5, 0.5]:
			m.ponto(Vector3(x, y, 0), Vector3.UP, Vector2(x + 0.5, 1.0 - y), Color.WHITE)
	m.liga(0, 2, 2)
	return m.fecha()

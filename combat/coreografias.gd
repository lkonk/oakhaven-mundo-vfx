class_name Coreografias
extends RefCounted
## O desenho de cada poder: uma lista de peças com o seu tempo. Quem lhes dá vida é VfxRig3D.
## Cada função tem o nome (id) do poder no PowersRegistry. Frente é -Z; o centro é onde o poder nasce.
##   m     corpo (matéria com luz), energia (recortada), veu (luz que se vê através), aviso, chao, faiscas, fumo, lascas, luz, reflexo
##   f     forma, de FormasPoder         n   quantas        em(k)   onde fica cada uma
##   atraso, solta   segundos entre uma e a seguinte, ao nascer e ao sair
##   anda(t)         move a peça toda     cada(k, t)  move uma a uma (só para poucas)

const V := Vector3.ONE


static func de(id: String, r: VfxRig3D) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	l.assign(Callable(Coreografias, id).call(r))
	return l


# ---------- Ajudas ----------

static func em(pos: Vector3, tam := Vector3.ONE, giro := 0.0, tomba := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(tomba, giro, 0)) * Basis.from_scale(tam), pos)


## A peça k de n numa roda de raio r, com a frente (-Z) para fora.
static func roda(k: int, n: int, r: float, tam := Vector3.ONE, y := 0.0, tomba := 0.0, fase := 0.0) -> Transform3D:
	var a := TAU * (k + fase) / n
	return em(Vector3(-sin(a) * r, y, -cos(a) * r), tam, a, tomba)


## Número fixo entre a e b para a peça k.
static func dado(k: int, a: float, b: float, s := 1.0) -> float:
	return lerpf(a, b, fposmod(sin((k + 1) * 12.9898 * s) * 43758.5453, 1.0))


static func sobe(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


static func aviso(bate: float, extra := {}) -> Dictionary:
	var d := {"m": "aviso", "bate": bate, "ate": bate + 0.35, "sai": 0.45}
	d.merge(extra, true)
	return d


static func luz(de_t: float, ate: float, forca := 3.0, extra := {}) -> Dictionary:
	var d := {"m": "luz", "de": de_t, "ate": ate, "forca": forca, "pos": Vector3(0, 1.4, 0)}
	d.merge(extra, true)
	return d


## Frente de choque rente ao chão, que abre até `raio`.
static func choque(de_t: float, raio: float, alto := 0.7, extra := {}) -> Dictionary:
	var d := {"m": "energia", "f": "anel", "de": de_t, "entra": 0.12, "ate": de_t + 0.22, "sai": 0.35, "come": 0.42, "ponta": 0.35, "escala": Vector2(5, 0.5),
		"anda": func(t: float) -> Transform3D:
			var k := 1.0 - pow(1.0 - clampf((t - de_t) / 0.5, 0.0, 1.0), 2.6)
			return Transform3D(Basis.from_scale(Vector3(maxf(raio * k, 0.1), alto * (1.0 - k * 0.5), maxf(raio * k, 0.1))), Vector3(0, 0.02, 0))}
	d.merge(extra, true)
	return d


# ---------- Aparições (malhas de assets/vultos, esculpidas por ferramentas/poderes/vultos.gd) ----------

const MADEIRA_FUNDA: Array[Color] = [Color(0.03, 0.09, 0.16), Color(0.24, 0.42, 0.46), Color(0.74, 1.0, 0.90)]
const FERRO_VELHO: Array[Color] = [Color(0.03, 0.04, 0.08), Color(0.17, 0.22, 0.30), Color(0.84, 0.94, 1.0)]
const PEDRA_DA_SE: Array[Color] = [Color(0.07, 0.08, 0.15), Color(0.36, 0.41, 0.46), Color(0.98, 0.94, 0.78)]
const ESPUMA: Array[Color] = [Color(0.06, 0.30, 0.42), Color(0.42, 0.82, 0.86), Color(0.94, 1.0, 1.0)]


## Um vulto inteiro, que se move por `anda`. Não incha ao nascer: entra em cena pelo próprio movimento.
static func vulto(f: String, de_t: float, ate: float, cor: Array[Color], anda: Callable, extra := {}) -> Dictionary:
	var d := {"m": "corpo", "f": f, "de": de_t, "entra": 0.05, "ate": ate, "sai": 0.7, "cresce": Vector3.ZERO, "silhueta": 0.55, "escala": 0.30, "cor": cor, "anda": anda}
	d.merge(extra, true)
	return d


## Coroa de água que salta à volta de um ponto.
static func repuxo(de_t: float, raio: float, alto: float, onde := Vector3.ZERO, n := 22) -> Dictionary:
	return {"m": "energia", "f": "petala", "n": n, "de": de_t, "atraso": 0.006, "entra": 0.16, "ate": de_t + 0.26, "sai": 0.55, "cresce": Vector3(0.3, 1, 0.3), "salto": 1.6, "fecha": Vector3(0, 0.6, 0), "come": 0.30, "ponta": 0.25, "claro": 0.62, "corre": Vector2(0, -1.6), "escala": Vector2(1.6, 0.5), "cor": ESPUMA, "chao": true,
		"em": func(k: int) -> Transform3D:
			var a := TAU * k / n + dado(k, -0.12, 0.12)
			var r := raio * (0.72 if k % 2 else 1.0)
			return em(onde + Vector3(-sin(a) * r, -0.1, -cos(a) * r), Vector3(1.5, 1.0, 1.5) * alto * dado(k, 0.55, 1.0, 2.0), a, dado(k, -0.75, -0.25, 3.0))}


## Rumo de uma peça que segue a direção `d` com o dorso para cima.
static func rumo(d: Vector3) -> Basis:
	var z := -d.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	return Basis(x, z.cross(x), z)


# ---------- Escola ----------

static func centelha(_r: VfxRig3D) -> Array:
	return [
		# as andorinhas são os tiros (ProjetilCalcada); aqui só o ninho de brasa que se abre na mão
		{"m": "energia", "f": "petala", "n": 9, "de": 0.02, "atraso": 0.006, "entra": 0.07, "ate": 0.10, "sai": 0.24, "claro": 0.75, "ponta": 0.35, "salto": 2.4, "voa": Vector3(0, 2.2, 0), "trava": 3.0,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.BACK, TAU * k / 9.0 + 0.2) * Basis(Vector3.RIGHT, -0.75) * Basis.from_scale(Vector3(0.5, dado(k, 0.4, 0.9), 0.5)), Vector3(-0.2, 1.3, -0.7))},
		{"m": "halo", "de": 0.02, "entra": 0.05, "ate": 0.12, "sai": 0.22, "raio": 0.8, "forca": 0.7, "raios": 0.7, "pos": Vector3(-0.2, 1.3, -0.8)},
		{"m": "faiscas", "de": 0.08, "pos": Vector3(-0.2, 1.3, -0.7), "dir": Vector3(0, 0.3, -1), "espalha": 40.0, "v": Vector2(4, 11)},
		luz(0.03, 0.22, 4.0, {"pos": Vector3(-0.2, 1.3, -0.8)}),
	]


static func estilha(_r: VfxRig3D) -> Array:
	var gelo: Array[Color] = [Color(0.03, 0.12, 0.36), Color(0.16, 0.50, 0.84), Color(0.90, 1.0, 1.0)]
	return [
		# sete dardos de gelo do tamanho de um braço e, por onde passam, cristas que rompem o chão
		{"m": "corpo", "f": "gelo", "n": 7, "de": 0.16, "entra": 0.06, "ate": 0.60, "sai": 0.25, "cresce": Vector3.ZERO, "silhueta": 0.6, "cor": gelo,
			"cada": func(k: int, t: float) -> Transform3D:
				var a := deg_to_rad((k - 3) * 8.5)
				var d := 0.9 + maxf(t - 0.2, 0.0) * 20.0
				return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, k * 1.3 + t * 9.0) * Basis.from_scale(Vector3(0.42, 0.72, 0.42)), Vector3(sin(a) * d, 1.15 + 0.12 * (k % 2), -cos(a) * d))},
		{"m": "corpo", "f": "gelo", "n": 20, "de": 0.24, "atraso": func(k: int) -> float: return (k / 5) * 0.10, "entra": 0.12, "ate": 1.2, "sai": 0.5, "solta": func(k: int) -> float: return (k / 5) * 0.03, "salto": 1.8, "silhueta": 0.45, "cor": gelo, "chao": true,
			"em": func(k: int) -> Transform3D:
				var a := deg_to_rad((k % 5 - 2) * 12.0) + dado(k, -0.07, 0.07)
				var d := 2.7 + (k / 5) * 2.5 + dado(k, -0.6, 0.6, 4.0)
				return em(Vector3(sin(a) * d, -0.05, -cos(a) * d), Vector3(1.0, dado(k, 0.75, 1.25, 2.0), 1.0) * (0.55 + 0.17 * (k / 5)), -a + dado(k, -0.5, 0.5, 5.0), dado(k, -0.40, -0.15, 3.0))},
		{"m": "energia", "f": "petala", "n": 7, "de": 0.2, "entra": 0.1, "ate": 0.55, "sai": 0.4, "come": 0.40, "claro": 0.5, "ponta": 0.4,
			"cada": func(k: int, t: float) -> Transform3D:
				var a := deg_to_rad((k - 3) * 8.5)
				var d := 0.9 + maxf(t - 0.2, 0.0) * 20.0
				return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.6, 2.4, 0.6)), Vector3(sin(a) * d, 1.05, -cos(a) * d))},
		{"m": "fumo", "de": 0.3, "pos": Vector3(0, 0.3, -3.0), "raio": 2.0, "dir": Vector3(0, 0.1, -1), "espalha": 40.0, "v": Vector2(2, 5), "alfa": 0.28},
		{"m": "faiscas", "de": 0.3, "pos": Vector3(0, 0.6, -4.0), "raio": 2.2, "v": Vector2(1, 5), "tom": Color(0.8, 0.95, 1.0)},
		luz(0.15, 0.5, 1.8, {"pos": Vector3(0, 1.6, -2.5)}),
	]


static func vaga(_r: VfxRig3D) -> Array:
	# um vagalhão com garras de espuma levanta-se à frente e varre tudo
	var corre := func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -clampf(t - 0.25, 0.0, 1.15) * 13.0))
	var mar: Array[Color] = [Color(0.01, 0.07, 0.16), Color(0.06, 0.36, 0.46), Color(0.82, 1.0, 0.98)]
	return [
		{"m": "corpo", "f": "vagalhao", "n": 1, "de": 0.16, "entra": 0.26, "ate": 1.28, "sai": 0.45, "cresce": Vector3(0.45, 1, 0.6), "salto": 1.5, "fecha": Vector3(0, 0.75, 0), "miolo": 0.10, "silhueta": 0.25, "cor": mar,
			"anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, -0.05, -0.2), Vector3(0.94, 0.94 + 0.05 * sin(t * 13.0), 0.94))},
		{"m": "fumo", "de": 0.25, "ate": 1.25, "raio": 2.6, "espalha": 60.0, "v": Vector2(1, 3), "alfa": 0.4, "cauda": 1.2, "tom": Color(0.62, 0.82, 0.86), "anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, 0.4, 1.4))},
		{"m": "faiscas", "de": 0.25, "ate": 1.25, "raio": 2.6, "v": Vector2(2, 6), "cauda": 0.8, "tom": Color(0.7, 0.95, 0.95), "anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, 2.8, -0.6))},
		luz(0.25, 1.25, 1.2, {"anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, 2.2, 3.0))}),
	]


static func veu(_r: VfxRig3D) -> Array:
	return [
		aviso(0.25, {"raio": 1.9, "runas": 10.0, "ate": 0.5}),
		# redoma de luar: a silhueta acende, o meio deixa ver quem está dentro
		{"m": "veu", "f": "bola", "n": 2, "de": 0.1, "atraso": 0.08, "entra": 0.35, "ate": 7.1, "sai": 0.7, "come": 0.42, "casca": 1.0, "escala": Vector2(2.0, 0.8), "corre": Vector2(0.10, -0.10), "claro": 0.7, "forca": 0.85,
			"em": func(k: int) -> Transform3D: return em(Vector3(0, 0.95, 0), Vector3(1.5, 1.55, 1.5) * [1.0, 1.08][k], k * 2.0),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.5), Vector3.ZERO)},
		# fases da lua a rodar, com cristais entre elas
		{"m": "energia", "f": "crescente", "n": 4, "de": 0.18, "atraso": 0.06, "entra": 0.3, "ate": 7.1, "sai": 0.5, "come": 0.12, "claro": 0.75, "escala": Vector2(0.8, 0.3), "corre": Vector2(0.2, 0.0),
			"em": func(k: int) -> Transform3D:
				var a := TAU * k / 4.0
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 1.2) * Basis.from_scale(Vector3(0.46, 1.0, 0.46)), Vector3(-sin(a) * 1.62, 1.05 + 0.25 * (k % 2), -cos(a) * 1.62)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 1.1), Vector3(0, 0.07 * sin(t * 2.0), 0))},
		{"m": "corpo", "f": "cristal", "n": 8, "de": 0.2, "entra": 0.3, "ate": 7.1, "sai": 0.5, "miolo": 1.2, "silhueta": 1.4, "gira": 1.2,
			"em": func(k: int) -> Transform3D: return roda(k, 8, 1.6, V * [0.42, 0.26][k % 2], 0.55 + 0.9 * (k % 2), 0.0, 0.5),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -t * 0.9), Vector3(0, 0.12 * sin(t * 1.7), 0))},
		{"m": "faiscas", "de": 0.3, "ate": 7.0, "raio": 1.5, "peso": 0.7, "v": Vector2(0.1, 0.7), "quanto": 0.3, "pos": Vector3(0, 0.8, 0)},
		choque(7.0, 2.6, 0.5), luz(0.15, 7.0, 1.0, {"alcance": 5.0}),
	]


static func roda_de_brasa(r: VfxRig3D) -> Array:
	return [
		aviso(0.3, {"dentes": 12.0, "entra": 0.15, "so_beira": 1.0}),
		{"m": "energia", "f": "petala", "n": 30, "de": 0.26, "entra": 0.16, "ate": 0.5, "sai": 0.5, "atraso": 0.004, "ponta": 0.25, "claro": 0.75, "salto": 2.2,
			"em": func(k: int) -> Transform3D: return roda(k, 30, 1.0 + 0.5 * (k % 3), V * dado(k, 1.3, 2.3), 0.0, -0.95 + 0.25 * (k % 3)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(1, 1, 1) + Vector3(1, 0, 1) * sobe(t, 0.26, 0.6) * 1.3), Vector3.ZERO)},
		{"m": "chao", "de": 0.35, "entra": 0.35, "ate": 5.9, "sai": 0.9, "raio": 5.0, "tapa": 0.62, "racha": 0.7, "lume": 0.8},
		{"m": "energia", "f": "chama", "n": 26, "de": 0.45, "atraso": 0.02, "entra": 0.3, "ate": 5.8, "sai": 0.7, "solta": 0.02, "ponta": 0.45, "corre": Vector2(0.1, -1.7), "claro": 0.6, "chao": true, "ondula": 0.10,
			"em": func(k: int) -> Transform3D: return roda(k, 26, r.raio * dado(k, 0.88, 0.99), Vector3(1.5, dado(k, 0.75, 1.5, 2.0), 1.5), -0.05, 0.0, dado(k, -0.2, 0.2))},
		{"m": "faiscas", "de": 0.28, "raio": 2.4, "v": Vector2(4, 11), "pos": Vector3(0, 0.3, 0)},
		{"m": "fumo", "de": 0.35, "raio": 3.0, "alfa": 0.5, "tom": Color(0.10, 0.08, 0.075)}, luz(0.26, 5.6, 2.6, {"alcance": 9.0}),
	]


static func chao_de_vidro(r: VfxRig3D) -> Array:
	return [
		aviso(0.4, {"lados": 6.0, "runas": 12.0}),
		{"m": "chao", "de": 0.36, "entra": 0.35, "ate": 6.0, "sai": 0.9, "raio": 5.2, "tapa": 0.72, "racha": 1.0, "lume": 0.75, "cor": [Color(0.05, 0.13, 0.20), Color(0.30, 0.52, 0.66), Color(0.80, 0.94, 1.0)]},
		{"m": "corpo", "f": "cristal", "n": 34, "de": 0.36, "atraso": 0.009, "entra": 0.2, "ate": 5.8, "sai": 0.7, "solta": 0.012, "miolo": 0.35, "rugoso": 0.12, "silhueta": 0.9, "chao": true, "salto": 2.2,
			"em": func(k: int) -> Transform3D:
				var d := r.raio * sqrt((k + 1) / 35.0)
				var a := k * 2.39996
				return em(Vector3(cos(a) * d, 0, sin(a) * d), Vector3(1, dado(k, 0.7, 1.5, 2.0), 1) * lerpf(0.55, 1.35, d / r.raio) * dado(k, 0.7, 1.1), a, dado(k, -0.5, 0.5, 3.0))},
		choque(0.38, 5.2, 0.9), {"m": "lascas", "de": 0.4, "raio": 2.4, "v": Vector2(3, 7), "brasa": 0.7},
		{"m": "fumo", "de": 0.42, "raio": 3.0, "alfa": 0.4, "v": Vector2(0.2, 0.9)}, luz(0.36, 1.0, 3.2),
	]


static func sorvedouro(_r: VfxRig3D) -> Array:
	return [
		aviso(0.65, {"voltas": 3.0, "runas": 0.0, "ate": 0.7}),
		{"m": "chao", "de": 0.35, "entra": 0.5, "ate": 4.7, "sai": 0.7, "raio": 5.5, "roda": 1.6, "onda": 0.4, "racha": 0.0, "tapa": 0.9, "lume": 0.85},
		{"m": "corpo", "f": "helice", "n": 4, "de": 0.45, "atraso": 0.1, "entra": 0.6, "ate": 4.7, "sai": 0.4, "rugoso": 0.12, "miolo": 0.25, "silhueta": 0.9, "corre": Vector2(1.4, 0.0),
			"em": func(k: int) -> Transform3D: return em(Vector3(0, 0.05, 0), Vector3(4.6 - k * 0.5, 1.2 + 0.5 * k, 4.6 - k * 0.5), TAU * k / 4.0),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * (3.0 + t * 0.8)).scaled(Vector3(1, 1, 1) - Vector3(0.55, 0, 0.55) * sobe(t, 4.2, 4.8)), Vector3.ZERO)},
		{"m": "faiscas", "de": 0.6, "ate": 4.6, "raio": 4.6, "v": Vector2(0.5, 2.5), "radial": -14.0, "peso": 1.0, "tom": Color(0.5, 0.85, 0.85)},
		{"m": "corpo", "f": "gota", "n": 18, "de": 4.75, "entra": 0.12, "ate": 5.1, "sai": 0.5, "voa": Vector3(0, 5.5, 0), "trava": 1.5, "rugoso": 0.1, "miolo": 0.3, "silhueta": 1.0,
			"em": func(k: int) -> Transform3D: return roda(k, 18, 0.5 + 0.35 * (k % 3), Vector3(1.6, dado(k, 1.4, 2.8), 1.6), 0.0, -0.75 + 0.3 * (k % 3))},
		choque(4.78, 5.4, 1.0), luz(4.72, 5.0, 4.0),
	]


# ---------- No lugar de três dos doze primeiros (PowersRegistry.REFEITOS) ----------

static func naufragio(_r: VfxRig3D) -> Array:
	# rompe o chão de proa ao alto, fica um instante suspenso, tomba e volta ao fundo
	var nau := func(t: float) -> Transform3D:
		var s := 1.0 - pow(1.0 - clampf((t - 0.42) / 0.62, 0.0, 1.0), 3.0)
		var tomba := pow(clampf((t - 2.25) / 0.70, 0.0, 1.0), 2.0)
		var salta := sin(clampf((t - 2.95) / 0.35, 0.0, 1.0) * PI) * 0.06
		var y := lerpf(-9.5, 0.4, s) - tomba * 0.5 - sobe(t, 3.15, 4.7) * 6.5 + sin(t * 2.2) * 0.10
		var b := Basis(Vector3.UP, 1.12) * Basis(Vector3.RIGHT, lerpf(lerpf(1.15, 0.72, s), 0.06, tomba) + salta) * Basis(Vector3.BACK, 0.10 * sin(t * 1.6))
		return Transform3D(b * Basis.from_scale(V * 0.64), Vector3(2.0 - 1.0 * tomba, y, 0.4))
	return [
		aviso(0.85, {"runas": 0.0, "voltas": 1.0, "ate": 0.95}),
		{"m": "chao", "de": 0.15, "entra": 0.7, "ate": 3.9, "sai": 0.9, "raio": 5.4, "racha": 0.0, "onda": 1.0, "tapa": 0.92, "lume": 0.6},
		vulto("proa", 0.42, 4.1, MADEIRA_FUNDA, nau),
		vulto("vela", 0.42, 4.1, [Color(0.05, 0.12, 0.20), Color(0.36, 0.56, 0.58), Color(0.84, 1.0, 0.94)], nau, {"ondula": 0.012, "ondula_n": 1.2, "ondula_v": 3.0}),
		repuxo(0.55, 2.4, 3.4), repuxo(0.80, 3.4, 2.0, Vector3.ZERO, 28), repuxo(2.92, 4.4, 2.6, Vector3(-1.0, 0, 0), 30),
		choque(0.85, 5.0, 0.8, {"cor": ESPUMA}), choque(2.95, 6.4, 1.2, {"cor": ESPUMA}),
		{"m": "lascas", "de": 0.55, "raio": 1.4, "v": Vector2(4, 9)},
		{"m": "faiscas", "de": 0.7, "ate": 2.9, "raio": 1.6, "peso": -9.0, "v": Vector2(0.5, 2.5), "tom": Color(0.72, 0.96, 0.96), "pos": Vector3(-0.6, 3.6, 0)},
		{"m": "fumo", "de": 2.95, "raio": 2.8, "alfa": 0.5, "tom": Color(0.62, 0.82, 0.86)},
		luz(0.5, 3.0, 2.2, {"pos": Vector3(0, 2.6, 2.0), "alcance": 9.0}),
	]


static func corvo_mor(_r: VfxRig3D) -> Array:
	const FEZ := 0.42
	var voo := func(t: float) -> Vector3:
		var s := (t - FEZ) / 1.05
		return Vector3(0.0, 1.75 + 5.6 * pow(absf(s - 0.42) / 0.55, 2.0), 4.5 - 24.0 * s)
	var corpo := func(t: float) -> Transform3D:
		var o: Vector3 = voo.call(t)
		return Transform3D(rumo((voo.call(t + 0.02) as Vector3) - o) * Basis(Vector3.BACK, 0.10 * sin(t * 5.0)) * Basis.from_scale(V * 1.25), o)
	var asa := func(lado: float) -> Callable: return func(t: float) -> Transform3D:
		var bate := 0.12 + 0.55 * sin(t * 15.0) * (1.0 - 0.85 * sobe(t, 0.62, 0.78) * (1.0 - sobe(t, 1.05, 1.2)))
		return (corpo.call(t) as Transform3D) * Transform3D(Basis(Vector3.BACK, bate * lado) * Basis(Vector3.UP, -0.12 * lado), Vector3(0.30 * lado, 0.28, -0.35))
	var preto: Array[Color] = [Color(0.012, 0.008, 0.03), Color(0.085, 0.06, 0.15), Color(0.72, 0.56, 1.0)]
	return [
		{"m": "aviso", "modo": 1, "raio": 2.7, "comprido": 3.1, "pos": Vector3(0, 0, -9.0), "entra": 0.25, "bate": 0.65, "ate": 1.0, "sai": 0.5},
		vulto("corvo", FEZ, 1.42, preto, corpo), vulto("corvo_asa", FEZ, 1.42, preto, asa.call(1.0)), vulto("corvo_asa_e", FEZ, 1.42, preto, asa.call(-1.0)),
		# três rasgões que as garras deixam, um atrás do outro
		{"m": "energia", "f": "petala", "n": 33, "de": 0.66, "atraso": func(k: int) -> float: return (k / 3) * 0.058, "entra": 0.07, "ate": 1.15, "solta": func(k: int) -> float: return (k / 3) * 0.05, "sai": 0.45, "come": 0.22, "claro": 0.85, "ponta": 0.3, "chao": true,
			"em": func(k: int) -> Transform3D: return em(Vector3((k % 3 - 1) * 0.95 + dado(k, -0.1, 0.1), 0.02, -1.6 - (k / 3) * 1.38), Vector3(0.85, dado(k, 1.5, 2.2), 1.1), 0.0, -1.25)},
		# penas que ficam no ar
		{"m": "corpo", "f": "petala", "n": 30, "de": 0.55, "atraso": 0.026, "entra": 0.1, "ate": 1.7, "sai": 0.6, "voa": Vector3(0, -0.7, 0), "gira": 2.2, "silhueta": 0.3, "cor": preto,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(dado(k, -1.4, 1.4), k * 1.7, dado(k, -1.2, 1.2, 2.0))) * Basis.from_scale(Vector3(0.45, 0.62, 0.45)), Vector3(dado(k, -3.4, 3.4, 3.0), dado(k, 0.8, 3.6, 4.0), 1.0 - k * 0.55))},
		{"m": "fumo", "de": 0.6, "ate": 1.35, "raio": 1.4, "tom": Color(0.20, 0.12, 0.30), "alfa": 0.6, "cauda": 1.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, ((voo.call(t) as Vector3) * Vector3(1, 0, 1)) + Vector3(0, 0.4, 0))},
		luz(0.45, 1.4, 2.6, {"alcance": 8.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (voo.call(t) as Vector3) + Vector3(0, -0.6, 1.0))}),
	]


static func manopla(_r: VfxRig3D) -> Array:
	# sai do chão à direita, arma o balanço e varre até à esquerda, de palma aberta
	var anda := func(t: float) -> Transform3D:
		var s := 1.0 - pow(1.0 - clampf((t - 0.10) / 0.42, 0.0, 1.0), 3.0)
		var varre := pow(clampf((t - 0.74) / 0.52, 0.0, 1.0), 1.35)
		var arma := sobe(t, 0.40, 0.72) * (1.0 - sobe(t, 0.74, 0.86))
		var x := 5.6 + arma * 0.9 - varre * 12.2
		var y := lerpf(-6.8, -0.2, s) - sobe(t, 1.55, 2.45) * 7.2
		var tomba := -0.34 * arma + 0.62 * sobe(t, 0.76, 1.0) * (1.0 - 0.55 * sobe(t, 1.2, 1.6))
		return Transform3D(Basis(Vector3.BACK, tomba) * Basis(Vector3.UP, -0.25 * varre) * Basis.from_scale(V * 1.02), Vector3(x, y, -1.2 * sin(varre * PI)))
	var rente := func(t: float) -> Transform3D:
		var o: Vector3 = (anda.call(t) as Transform3D).origin
		return Transform3D(Basis.IDENTITY, Vector3(o.x, 0.3, o.z))
	return [
		{"m": "aviso", "modo": 1, "raio": 6.4, "comprido": 0.50, "entra": 0.25, "bate": 0.8, "ate": 1.0, "sai": 0.45, "runas": 0.0},
		vulto("manopla", 0.08, 2.2, FERRO_VELHO, anda, {"metal": 0.35, "veios": 0.0}),
		# a terra que a mão empurra e o ar que ela corta
		{"m": "corpo", "f": "laje", "n": 24, "de": 0.12, "atraso": func(k: int) -> float: return 0.0 if k < 10 else 0.66 + (k - 10) * 0.032, "entra": 0.10, "ate": 1.9, "sai": 0.5, "salto": 2.4, "silhueta": 0.1, "chao": true, "cor": [Color(0.10, 0.09, 0.14), Color(0.34, 0.31, 0.36), Color(0.86, 0.86, 0.94)],
			"em": func(k: int) -> Transform3D:
				var a := TAU * k / 10.0
				var o := Vector3(5.6 + cos(a) * 1.5, 0.02, sin(a) * 1.5) if k < 10 else Vector3(4.4 - (k - 10) * 0.82, 0.02, dado(k, -1.6, 1.2))
				return em(o, V * dado(k, 0.7, 1.25), a + k, dado(k, 0.4, 0.9, 2.0))},
		{"m": "energia", "f": "crescente", "n": 3, "de": 0.78, "atraso": 0.05, "entra": 0.12, "ate": 1.20, "sai": 0.35, "come": 0.34, "claro": 0.6, "cresce": Vector3.ZERO,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.12 * (k - 1)) * Basis.from_scale(Vector3(2.4, 1.0, 1.8)), Vector3(1.0, 0.9 + k * 1.25, 0)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (rente.call(t) as Transform3D).origin)},
		{"m": "lascas", "de": 0.12, "raio": 1.0, "pos": Vector3(5.6, 0.2, 0), "v": Vector2(4, 8)},
		{"m": "fumo", "de": 0.74, "ate": 1.3, "raio": 1.2, "tom": Color(0.40, 0.38, 0.42), "alfa": 0.6, "cauda": 1.2, "anda": rente},
		{"m": "faiscas", "de": 0.78, "ate": 1.25, "raio": 1.0, "v": Vector2(3, 9), "dir": Vector3(-1, 0.6, 0), "anda": rente},
		luz(0.6, 1.4, 2.0, {"anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (rente.call(t) as Transform3D).origin + Vector3(-1.5, 2.0, 1.5))}),
	]


# ---------- Dons ----------

static func passo_de_nevoa(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "cortina", "n": 9, "entra": 0.1, "atraso": 0.034, "ate": 0.16, "solta": 0.05, "sai": 0.5, "come": 0.5, "beira": 0.45, "escala": Vector2(0.8, 0.5), "corre": Vector2(0.5, -0.2), "claro": 0.35, "forca": 0.75,
			"em": func(k: int) -> Transform3D: return em(Vector3(dado(k, -0.14, 0.14), 0.05, -0.8 * k), Vector3(0.75, dado(k, 1.3, 1.9, 2.0), 1.0), PI * 0.5 + dado(k, -0.25, 0.25, 3.0))},
		{"m": "energia", "f": "petala", "n": 14, "entra": 0.1, "ate": 0.12, "sai": 0.4, "come": 0.42, "em": func(k: int) -> Transform3D: return roda(k, 14, 0.2, V * dado(k, 0.8, 1.5), 0.1 + 0.1 * (k % 4), -1.0)},
		{"m": "fumo", "raio": 0.7, "pos": Vector3(0, 0.9, 0), "alfa": 0.7, "v": Vector2(0.5, 2.2)},
		{"m": "fumo", "de": 0.26, "raio": 0.6, "pos": Vector3(0, 0.9, -7.0), "alfa": 0.55}, luz(0.0, 0.25, 1.6),
	]


static func lanternas(r: VfxRig3D) -> Array:
	# andam em roda com o herói, baloiçam, e a que bate vai lá e volta
	var fica := func(k: int, t: float) -> Transform3D:
		var a := t * 0.85 + TAU * k / 7.0
		var nasce := sobe(t, 0.1 + k * 0.05, 0.6 + k * 0.05)
		var o := Vector3(cos(a) * 2.15, lerpf(-0.4, 1.55 + 0.42 * (k % 2), nasce) + 0.10 * sin(t * 2.2 + k * 1.9), sin(a) * 2.15)
		var b: Array = r.bote(k, 0.55)
		var q: float = b[0]
		return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.14 * sin(t * 2.6 + k)) * Basis(Vector3.RIGHT, 0.12 * cos(t * 2.1 + k) - q * 0.9), o.lerp(b[1], q))
	return [
		{"m": "corpo", "f": "lanterna", "n": 7, "de": 0.1, "atraso": 0.05, "entra": 0.35, "ate": 9.0, "sai": 0.6, "silhueta": 0.4, "escala": 0.8, "cor": [Color(0.09, 0.06, 0.08), Color(0.46, 0.32, 0.22), Color(1.0, 0.84, 0.50)],
			"cada": func(k: int, t: float) -> Transform3D: return (fica.call(k, t) as Transform3D) * Transform3D(Basis.from_scale(V * 0.78), Vector3.ZERO)},
		{"m": "energia", "f": "chama", "n": 7, "de": 0.35, "atraso": 0.05, "entra": 0.25, "ate": 8.9, "sai": 0.4, "come": 0.10, "claro": 0.95, "corre": Vector2(0, -2.0),
			"cada": func(k: int, t: float) -> Transform3D: return (fica.call(k, t) as Transform3D) * Transform3D(Basis.from_scale(Vector3(1.15, 0.46, 1.15)), Vector3(0, -0.18, 0))},
		{"m": "faiscas", "de": 0.5, "ate": 8.8, "raio": 2.1, "peso": 0.8, "v": Vector2(0.1, 0.7), "quanto": 0.35, "pos": Vector3(0, 0.8, 0)},
		luz(0.4, 8.9, 1.9, {"alcance": 7.0, "pos": Vector3(0, 1.8, 0)}),
	]


static func juramento_dos_reis(r: VfxRig3D) -> Array:
	return [
		aviso(0.7, {"lados": 3.0, "runas": 9.0}),
		# cada espada roda com o herói de ponta para baixo; quando bate, deita-se sobre o alvo
		{"m": "corpo", "f": "espada", "n": 3, "de": 0.35, "atraso": 0.12, "entra": 0.45, "ate": 9.6, "sai": 0.6, "cai": 0.0, "cresce": Vector3(0, 1, 0), "metal": 0.75, "rugoso": 0.35, "veios": 1.0, "silhueta": 1.1, "miolo": 0.12,
			"cada": func(k: int, t: float) -> Transform3D:
				var a := t * 1.9 + TAU * k / 3.0
				var fica := Vector3(cos(a) * 1.75, 0.55 + 0.12 * sin(t * 2.0 + k), sin(a) * 1.75)
				var b: Array = r.bote(k)
				var q: float = b[0]
				var alvo: Vector3 = b[1]
				var d := (alvo - fica).normalized() if q > 0.0 else Vector3.DOWN
				var para := Quaternion(Vector3.DOWN, d) if d.dot(Vector3.UP) < 0.98 else Quaternion.IDENTITY
				var g := Quaternion.IDENTITY.slerp(para, minf(q * 1.6, 1.0))
				return Transform3D((Basis(g) * Basis(Vector3.UP, -a)) * Basis.from_scale(V * 1.75), fica.lerp(alvo - d * 0.3, q))},
		{"m": "energia", "f": "crescente", "n": 3, "de": 0.6, "entra": 0.3, "ate": 9.4, "sai": 0.4, "come": 0.62, "claro": 0.2, "forca": 0.8,
			"em": func(k: int) -> Transform3D: return em(Vector3(0, 0.9, 0), Vector3(1.85, 1.0, 1.85), -TAU * k / 3.0 - PI * 0.5 + 1.25),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -t * 1.9), Vector3.ZERO)},
		{"m": "faiscas", "de": 0.4, "raio": 1.6, "v": Vector2(1, 4)}, luz(0.4, 9.2, 1.1, {"alcance": 5.0}),
	]


static func sopro_da_serpe(_r: VfxRig3D) -> Array:
	return [
		{"m": "aviso", "modo": 2, "abre": 0.42, "raio": 9.0, "runas": 0.0, "entra": 0.12, "bate": 0.24, "ate": 1.55, "sai": 0.3},
		{"m": "energia", "f": "chama", "n": 40, "de": 0.18, "entra": 0.18, "ate": 1.55, "sai": 0.3, "ponta": 0.3, "corre": Vector2(0.3, -2.8), "claro": 0.62, "ondula": 0.06,
			"cada": func(k: int, t: float) -> Transform3D:
				var q := fposmod((t - 0.18) * 1.9 + k / 40.0, 1.0)
				var a := dado(k, -0.40, 0.40)
				var y := dado(k, -0.10, 0.16, 2.0)
				var d := Vector3(sin(a), y, -cos(a)).normalized()
				var s: float = lerpf(0.4, 2.7, q) * (1.0 - smoothstep(0.75, 1.0, q)) * (1.0 if t > 0.18 + k / 76.0 else 0.0)
				return Transform3D(Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(s, s * 1.25, s)), Vector3(-0.1, 1.35 - q * 0.5, -0.5) + d * q * 7.2)},
		{"m": "chao", "de": 0.3, "entra": 0.5, "ate": 1.7, "sai": 0.6, "raio": 3.0, "comprido": 1.3, "pos": Vector3(0, 0, -5.4), "tapa": 0.4, "lume": 0.7},
		{"m": "faiscas", "de": 0.2, "ate": 1.55, "pos": Vector3(0, 1.3, -1.0), "dir": Vector3(0, 0.05, -1), "espalha": 24.0, "v": Vector2(8, 15), "peso": -2.0},
		luz(0.18, 1.55, 3.4, {"pos": Vector3(0, 1.4, -3.4), "alcance": 9.0}),
	]


static func salto_da_fornalha(r: VfxRig3D) -> Array:
	return [
		aviso(0.78, {"dentes": 8.0, "lados": 8.0, "so_beira": 1.0}),
		{"m": "chao", "de": 0.76, "entra": 0.18, "ate": 2.6, "sai": 1.0, "raio": 5.6, "racha": 0.9, "tapa": 0.55, "lume": 0.75},
		{"m": "corpo", "f": "laje", "n": 26, "de": 0.77, "atraso": 0.006, "entra": 0.16, "ate": 2.7, "sai": 0.8, "salto": 2.8, "rugoso": 0.95, "veios": 0.7, "silhueta": 0.12, "chao": true, "cor": [Color(0.11, 0.09, 0.14), Color(0.31, 0.22, 0.23), Color(1.00, 0.55, 0.20)],
			"em": func(k: int) -> Transform3D:
				var anel := k % 3
				return roda(k, 26, r.raio * (0.34 + 0.27 * anel) * dado(k, 0.92, 1.08), Vector3(1.0, 1.4, 1.0) * dado(k, 0.7, 1.25, 2.0), 0.16, 0.55 + 0.25 * anel)},
		{"m": "energia", "f": "petala", "n": 20, "de": 0.76, "entra": 0.14, "ate": 0.98, "sai": 0.4, "claro": 0.45, "ponta": 0.3, "come": 0.55,
			"em": func(k: int) -> Transform3D: return roda(k, 20, 0.6 + 0.8 * (k % 2), V * dado(k, 1.2, 2.2), 0.0, -0.7 + 0.35 * (k % 2))},
		choque(0.77, 6.0, 1.2), {"m": "lascas", "de": 0.78, "raio": 1.8, "v": Vector2(5, 11), "brasa": 0.8}, {"m": "faiscas", "de": 0.77, "raio": 1.6, "v": Vector2(5, 13)},
		{"m": "fumo", "de": 0.82, "raio": 2.8, "tom": Color(0.11, 0.09, 0.08), "alfa": 0.7}, luz(0.76, 1.5, 5.0, {"alcance": 11.0}),
	]


static func cavalaria(r: VfxRig3D) -> Array:
	const V_CARGA := 15.0
	var frente := func(t: float) -> float: return 6.6 - maxf(t - 0.35, 0.0) * V_CARGA
	# o da frente nasce já diante do herói; os outros passam-lhe pelos lados
	var lugares: Array[Vector3] = [Vector3(0.0, 0, -7.4), Vector3(-2.3, 0, -2.6), Vector3(2.4, 0, -3.1), Vector3(-4.5, 0, 0.0), Vector3(4.4, 0, 0.5)]
	var lua: Array[Color] = [Color(0.02, 0.05, 0.16), Color(0.11, 0.24, 0.44), Color(0.78, 0.96, 1.0)]
	var sitio := func(k: int, t: float) -> Vector3:
		var o: Vector3 = lugares[k] + Vector3(0, 0, frente.call(t))
		o.y = r.piso(o.x, o.z)
		return o
	var grupo := func(quais: Array, fase: int, de_t: float) -> Dictionary:
		return {"m": "corpo", "f": "cavalo", "quadros": 17.0, "fase": fase, "n": quais.size(), "de": de_t, "entra": 0.22, "ate": 1.75, "sai": 0.65, "cresce": Vector3(0, 1, 0), "salto": 0.8, "silhueta": 0.8, "miolo": 0.10, "escala": 0.45, "cor": lua,
			"cada": func(k: int, t: float) -> Transform3D: return Transform3D(Basis.from_scale(V * 1.06), sitio.call(quais[k], t))}
	return [
		{"m": "aviso", "modo": 1, "raio": 4.8, "comprido": 2.0, "pos": Vector3(0, 0, -9.6), "entra": 0.3, "bate": 0.7, "ate": 1.4, "sai": 0.6},
		grupo.call([0], 0, 0.42), grupo.call([1, 4], 3, 0.36), grupo.call([2, 3], 6, 0.36),
		# água que os cascos levantam, em leque atrás de cada um
		{"m": "energia", "f": "petala", "n": 40, "de": 0.45, "entra": 0.15, "ate": 1.7, "sai": 0.5, "come": 0.42, "claro": 0.55, "ponta": 0.35, "corre": Vector2(0, -2.4), "cor": ESPUMA,
			"cada": func(k: int, t: float) -> Transform3D:
				var o: Vector3 = sitio.call(k % 5, t)
				var g := (k / 5) * 0.9 - 3.1
				var pula := fposmod(t * 3.4 + dado(k, 0.0, 1.0), 1.0)
				return Transform3D(Basis.from_euler(Vector3(1.0 - pula * 0.5, g * 0.35, 0)) * Basis.from_scale(Vector3(1.0, sin(pula * PI) * dado(k, 0.9, 1.7, 2.0) + 0.01, 1.0)), o + Vector3(g * 0.22, 0.0, 0.3 + pula * 1.5 + 0.10 * absf(g)))},
		{"m": "fumo", "de": 0.45, "ate": 1.7, "raio": 3.4, "tom": Color(0.52, 0.62, 0.86), "alfa": 0.45, "cauda": 1.2, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0.3, float(frente.call(t)) - 1.0))},
		{"m": "faiscas", "de": 0.5, "ate": 1.7, "raio": 3.2, "v": Vector2(1, 5), "tom": Color(0.80, 0.90, 1.0), "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0.9, float(frente.call(t)) - 3.0))},
		luz(0.45, 1.7, 2.6, {"alcance": 10.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 2.4, float(frente.call(t)) - 4.0))}),
	]


static func outro_de_mim(_r: VfxRig3D) -> Array:
	return [
		{"m": "reflexo", "ate": 5.65}, aviso(5.6, {"raio": 4.4, "entra": 0.3, "runas": 14.0, "ate": 5.7}),
		{"m": "energia", "f": "cortina", "n": 4, "de": 0.0, "entra": 0.25, "ate": 0.4, "sai": 0.5, "come": 0.5, "beira": 0.4, "em": func(k: int) -> Transform3D: return roda(k, 4, 0.45, Vector3(0.4, 2.0, 1), 0.0)},
		{"m": "corpo", "f": "cristal_b", "n": 24, "de": 5.6, "entra": 0.05, "ate": 5.95, "sai": 0.5, "voa": Vector3(0, 9.0, 0), "trava": 2.0, "miolo": 0.9, "rugoso": 0.1, "silhueta": 1.4,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, k * 2.4) * Basis(Vector3.RIGHT, -dado(k, 0.5, 1.6)) * Basis.from_scale(V * dado(k, 0.35, 0.8, 2.0)), Vector3(0, dado(k, 0.5, 1.5, 3.0), 0))},
		choque(5.62, 4.6, 0.9), {"m": "faiscas", "de": 5.62, "raio": 0.8, "pos": Vector3(0, 1.0, 0)}, luz(5.58, 5.9, 4.0),
	]


static func pendulo(_r: VfxRig3D) -> Array:
	const ALTO := 8.7
	# passa por baixo aos 1, 2, 3 e 4 segundos; na última vai com tudo
	var ang := func(t: float) -> float: return 1.12 * sin((t - 1.0) * PI) * sobe(t, 0.1, 0.55)
	var anda := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, ang.call(t)) * Basis.from_scale(V * 0.84), Vector3(0, ALTO + 5.0 * (1.0 - sobe(t, 0.12, 0.6)), 0))
	var oiro: Array[Color] = [Color(0.10, 0.04, 0.04), Color(0.46, 0.27, 0.09), Color(1.0, 0.90, 0.56)]
	var lamina := func(t: float) -> Transform3D: return (anda.call(t) as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, -9.7, 0))
	return [
		{"m": "aviso", "modo": 1, "raio": 4.6, "comprido": 0.34, "entra": 0.3, "bate": 1.0, "ate": 4.0, "sai": 0.4, "runas": 0.0},
		vulto("pendulo", 0.12, 4.75, oiro, anda, {"metal": 0.45, "sai": 0.6}),
		{"m": "corpo", "f": "engrenagem", "n": 2, "de": 0.12, "entra": 0.35, "ate": 4.75, "sai": 0.6, "metal": 0.7, "silhueta": 0.7, "cor": oiro,
			"cada": func(k: int, t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(ang.call(t)) * [1.0, -1.6][k]) * Basis.from_scale(V * [2.1, 1.25][k]), Vector3([0.0, 2.9][k], ALTO + [0.0, 0.9][k], -0.35))},
		# o rasto da lâmina: um arco que fica no ar por onde ela passou
		{"m": "energia", "f": "crescente", "n": 1, "de": 0.7, "entra": 0.2, "ate": 4.3, "sai": 0.4, "cresce": Vector3.ZERO, "come": 0.38, "claro": 0.7,
			"anda": func(t: float) -> Transform3D:
				var v := cos((t - 1.0) * PI)
				return (lamina.call(t) as Transform3D) * Transform3D(Basis(Vector3.BACK, -PI * 0.5 * signf(v)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(2.6, 1.0, 3.2) * (0.05 + absf(v))), Vector3(-signf(v) * 1.2, 0, 0))},
		# areia parada no ar
		{"m": "corpo", "f": "gota", "n": 36, "de": 0.4, "atraso": 0.008, "entra": 0.3, "ate": 4.7, "sai": 0.4, "miolo": 0.8, "silhueta": 1.0, "fecha": V, "voa": Vector3(0, -0.05, 0),
			"em": func(k: int) -> Transform3D: return em(Vector3(dado(k, -6, 6), dado(k, 0.5, 4.2, 2.0), dado(k, -4.5, 5, 3.0)), V * dado(k, 0.10, 0.24, 4.0), k)},
		{"m": "faiscas", "de": 0.95, "ate": 4.1, "raio": 0.7, "v": Vector2(2, 7), "anda": lamina},
		choque(1.0, 4.6, 0.5), choque(4.0, 7.0, 1.0),
		{"m": "lascas", "de": 3.98, "raio": 1.0, "v": Vector2(4, 9)},
		luz(0.5, 4.4, 2.4, {"alcance": 8.0, "anda": func(t: float) -> Transform3D: return (lamina.call(t) as Transform3D).translated(Vector3(0, 0.8, 1.4))}),
	]


# ---------- Cantos ----------

static func farol(_r: VfxRig3D) -> Array:
	const LUME := 5.35 # altura da lanterna
	var torre := func(t: float) -> Transform3D:
		var s := 1.0 - pow(1.0 - clampf((t - 0.28) / 0.55, 0.0, 1.0), 3.0)
		return Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(V * 0.76), Vector3(sin(t * 60.0) * 0.05 * (1.0 - s), lerpf(-7.6, 0.0, s) - sobe(t, 5.95, 6.8) * 6.0, 0))
	# a regra (MagiaCalcada._feixe) roda à mesma velocidade, a partir do mesmo instante
	var feixe := func(k: int, t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, 2.6 * (t - 1.2) + PI * k) * Basis(Vector3.RIGHT, -0.33) * Basis.from_scale(Vector3(3.4, 1.5, 14.6)), Vector3(0, LUME, 0))
	return [
		aviso(0.8, {"runas": 8.0, "lados": 8.0, "ate": 0.95}),
		vulto("farol", 0.26, 6.0, PEDRA_DA_SE, torre),
		{"m": "corpo", "f": "laje", "n": 18, "de": 0.32, "atraso": 0.01, "entra": 0.14, "ate": 5.9, "sai": 0.6, "salto": 2.4, "silhueta": 0.1, "chao": true, "cor": [Color(0.12, 0.09, 0.14), Color(0.40, 0.34, 0.34), Color(0.95, 0.86, 0.66)],
			"em": func(k: int) -> Transform3D: return roda(k, 18, dado(k, 2.4, 3.3), V * dado(k, 0.6, 1.2, 2.0), 0.02, dado(k, 0.4, 0.9, 3.0))},
		{"m": "veu", "f": "feixe", "n": 2, "de": 1.1, "entra": 0.25, "ate": 5.7, "sai": 0.35, "cresce": Vector3(1, 1, 0), "salto": 0.0, "come": 0.05, "ponta": 0.55, "claro": 0.55, "forca": 0.85, "corre": Vector2(0, -0.5), "cada": feixe},
		{"m": "veu", "f": "feixe", "n": 2, "de": 1.15, "entra": 0.25, "ate": 5.7, "sai": 0.35, "cresce": Vector3(1, 1, 0), "salto": 0.0, "come": 0.0, "ponta": 0.35, "claro": 1.0, "forca": 0.9, "corre": Vector2(0, -0.9), "cada": func(k: int, t: float) -> Transform3D: return (feixe.call(k, t) as Transform3D) * Transform3D(Basis.from_scale(Vector3(0.38, 0.45, 1.0)), Vector3.ZERO)},
		{"m": "halo", "de": 0.95, "entra": 0.25, "ate": 5.7, "sai": 0.4, "raio": 2.4, "forca": 0.9, "raios": 0.6, "pos": Vector3(0, LUME, 0)},
		# o chão arde por onde a luz passa
		{"m": "faiscas", "de": 1.2, "ate": 5.7, "raio": 1.3, "peso": 2.0, "v": Vector2(0.5, 3.0), "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Basis(Vector3.UP, 2.6 * (t - 1.2)) * Vector3(0, 0.3, -7.5))},
		choque(0.8, 4.4, 0.9, {"cor": ESPUMA}), {"m": "fumo", "de": 0.4, "raio": 2.4, "alfa": 0.6, "tom": Color(0.46, 0.42, 0.44)},
		luz(1.0, 5.7, 3.4, {"alcance": 9.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Basis(Vector3.UP, 2.6 * (t - 1.2)) * Vector3(0, 1.8, -5.0))}),
	]


static func cadafalso(_r: VfxRig3D) -> Array:
	const E := 0.82
	var armacao := func(t: float) -> Transform3D:
		var s := 1.0 - pow(1.0 - clampf((t - 0.10) / 0.36, 0.0, 1.0), 3.0)
		return Transform3D(Basis.from_scale(V * E), Vector3(0, lerpf(-6.4, 0.0, s) - sobe(t, 2.1, 2.9) * 6.4, 0))
	var folha := func(t: float) -> Transform3D:
		var a: Transform3D = armacao.call(t)
		var cai := pow(clampf((t - 1.16) / 0.19, 0.0, 1.0), 2.2)
		var treme := 0.03 * sin(t * 70.0) * sobe(t, 0.8, 1.15) * (1.0 - cai)
		return a * Transform3D(Basis.IDENTITY, Vector3(treme, lerpf(5.0, 0.12, cai), 0))
	return [
		aviso(1.35, {"lados": 4.0, "runas": 0.0, "dentes": 12.0, "ate": 1.4}),
		vulto("cadafalso", 0.08, 2.25, FERRO_VELHO, armacao), vulto("lamina", 0.08, 2.25, [Color(0.10, 0.10, 0.20), Color(0.58, 0.64, 0.82), Color(0.98, 1.0, 1.0)], folha, {"metal": 0.6}),
		# correntes que sobem do estrado e prendem
		{"m": "corpo", "f": "elo", "n": 36, "de": 0.40, "atraso": func(k: int) -> float: return (k % 9) * 0.012, "entra": 0.10, "ate": 1.75, "sai": 0.4, "silhueta": 0.5, "cor": FERRO_VELHO,
			"em": func(k: int) -> Transform3D:
				var a := TAU * (k / 9) / 4.0 + 0.78
				var q := (k % 9) / 8.0
				var pe := Vector3(cos(a) * 1.9, 0.05, sin(a) * 1.1)
				var d := Vector3(0, 1.25, 0) - pe
				return Transform3D(rumo(d) * Basis(Vector3.BACK, PI * 0.5 * (k % 2)) * Basis.from_scale(V * 0.62), pe + d * q)},
		# o golpe: um risco de luz a prumo e a terra aberta em dois
		{"m": "energia", "f": "petala", "n": 2, "de": 1.30, "entra": 0.04, "ate": 1.42, "sai": 0.35, "come": 0.12, "claro": 1.0, "salto": 0.0, "em": func(k: int) -> Transform3D: return em(Vector3(0, -0.4, 0.08), Vector3(1.5, 7.2, 1.0), PI * k)},
		{"m": "energia", "f": "petala", "n": 18, "de": 1.35, "entra": 0.07, "ate": 1.5, "sai": 0.4, "come": 0.25, "claro": 0.8, "chao": true,
			"em": func(k: int) -> Transform3D: return em(Vector3(dado(k, -1.2, 1.2), 0, 0), Vector3(1.0, dado(k, 1.3, 2.6, 2.0), 1.0), PI * (k % 2) + dado(k, -0.5, 0.5, 3.0), -1.0)},
		{"m": "corpo", "f": "laje", "n": 16, "de": 1.35, "entra": 0.08, "ate": 2.2, "sai": 0.5, "salto": 2.6, "silhueta": 0.1, "chao": true, "cor": [Color(0.10, 0.09, 0.14), Color(0.34, 0.31, 0.36), Color(0.86, 0.86, 0.94)],
			"em": func(k: int) -> Transform3D: return em(Vector3((k / 2 - 3.5) * 0.36, 0.02, 0.45 if k % 2 else -0.45), V * dado(k, 0.4, 0.8), PI * (k % 2), 0.8)},
		choque(1.35, 3.8, 0.8), {"m": "lascas", "de": 1.35, "raio": 0.8, "v": Vector2(4, 10)}, {"m": "faiscas", "de": 1.34, "raio": 0.7, "v": Vector2(5, 13)},
		luz(1.28, 1.7, 5.0, {"pos": Vector3(0, 1.6, 1.4)}),
	]


static func tres_badaladas(_r: VfxRig3D) -> Array:
	var l := [
		aviso(0.75, {"runas": 24.0, "dentes": 3.0, "ate": 2.9}),
		{"m": "corpo", "f": "sino", "cor": [Color(0.24, 0.10, 0.07), Color(0.72, 0.42, 0.16), Color(1.0, 0.90, 0.56)], "de": 0.1, "entra": 0.55, "ate": 2.95, "sai": 0.6, "cresce": Vector3.ZERO, "cai": 5.0, "metal": 0.85, "rugoso": 0.32, "veios": 0.6, "silhueta": 1.0, "miolo": 0.06,
			"anda": func(t: float) -> Transform3D:
				var q := 0.0
				for b: float in [0.75, 1.75, 2.85]:
					if t > b:
						q = exp(-(t - b) * 3.0) * sin((t - b) * 11.0) * 0.34
				return Transform3D(Basis(Vector3.BACK, q) * Basis.from_scale(V * 1.5), Vector3(sin(q) * -1.4, 2.65, 0))},
		{"m": "faiscas", "de": 2.85, "raio": 1.0, "pos": Vector3(0, 2.4, 0), "v": Vector2(4, 11)},
	]
	for i in 3:
		var q: float = [0.75, 1.75, 2.85][i]
		var raio: float = [4.6, 6.4, 8.6][i]
		l.append(choque(q, raio, 0.8 + 0.6 * i, {"escala": Vector2(9, 0.5)}))
		l.append(luz(q, q + 0.12, 3.0 + i, {"pos": Vector3(0, 2.2, 0), "sai": 0.5, "alcance": 9.0}))
	return l


static func veu_da_aurora(_r: VfxRig3D) -> Array:
	return [
		aviso(0.5, {"runas": 0.0, "lados": 7.0, "ate": 0.8}),
		# duas voltas de cortinas de luz: verde por fora, violeta por dentro, a ondular ao contrário uma da outra
		{"m": "veu", "f": "cortina", "n": 7, "de": 0.3, "atraso": 0.07, "entra": 0.9, "ate": 9.1, "sai": 1.0, "cresce": Vector3(0, 1, 0), "salto": 0.2, "come": 0.36, "beira": 0.7, "ponta": 0.85, "escala": Vector2(0.9, 0.12), "corre": Vector2(0.07, 0.04), "claro": 0.6, "forca": 1.0, "cor": [Color(0.03, 0.20, 0.30), Color(0.12, 0.86, 0.58), Color(0.78, 1.0, 0.84)],
			"em": func(k: int) -> Transform3D: return roda(k, 7, 3.9, Vector3(2.0, dado(k, 3.4, 5.0), 3.0), -0.1, 0.10),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.22), Vector3.ZERO)},
		{"m": "veu", "f": "cortina", "n": 5, "de": 0.5, "atraso": 0.07, "entra": 0.9, "ate": 9.0, "sai": 1.0, "cresce": Vector3(0, 1, 0), "salto": 0.2, "come": 0.42, "beira": 0.8, "ponta": 0.9, "escala": Vector2(1.2, 0.10), "corre": Vector2(-0.09, 0.05), "claro": 0.4, "forca": 0.8, "cor": [Color(0.12, 0.05, 0.32), Color(0.46, 0.34, 1.0), Color(0.86, 0.80, 1.0)],
			"em": func(k: int) -> Transform3D: return roda(k, 5, 3.2, Vector3(1.9, dado(k, 4.4, 6.2), 3.0), 0.0, 0.14),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -t * 0.17), Vector3.ZERO)},
		{"m": "energia", "f": "petala", "n": 28, "de": 0.4, "atraso": 0.02, "entra": 0.5, "ate": 9.0, "sai": 0.7, "ponta": 0.35, "come": 0.40, "claro": 0.55, "corre": Vector2(0, -0.7), "chao": true, "ondula": 0.05, "cor": [Color(0.03, 0.22, 0.32), Color(0.14, 0.80, 0.62), Color(0.82, 1.0, 0.90)],
			"em": func(k: int) -> Transform3D: return roda(k, 28, 4.1 * dado(k, 0.95, 1.04), V * dado(k, 0.45, 0.95, 2.0), 0.0, -0.25)},
		{"m": "chao", "de": 0.4, "entra": 0.8, "ate": 9.0, "sai": 1.0, "raio": 4.5, "racha": 0.4, "onda": 0.25, "tapa": 0.30, "lume": 0.6, "cor": [Color(0.03, 0.18, 0.26), Color(0.12, 0.60, 0.52), Color(0.7, 1.0, 0.88)]},
		{"m": "faiscas", "de": 0.6, "ate": 9.0, "raio": 3.2, "peso": 0.6, "v": Vector2(0.1, 0.6), "quanto": 0.4, "pos": Vector3(0, 1.2, 0), "tom": Color(0.6, 0.95, 0.85)},
		luz(0.4, 9.0, 1.2, {"tom": Color(0.35, 0.9, 0.75), "alcance": 7.0}),
	]


# ---------- Artes ----------

static func matilha(r: VfxRig3D) -> Array:
	const V_LOBO := 15.0
	var brasa: Array[Color] = [Color(0.05, 0.01, 0.02), Color(0.34, 0.07, 0.03), Color(1.0, 0.72, 0.28)]
	var rumos: Array[float] = [0.0, 0.33, -0.31, 0.66, -0.65]
	var sitio := func(k: int, t: float) -> Transform3D:
		var a := rumos[k] + 0.05 * sin(t * 5.0 + k)
		var d := 1.3 + maxf(t - 0.28 - 0.03 * k, 0.0) * V_LOBO
		var o := Vector3(-sin(a) * d, 0, -cos(a) * d)
		o.y = r.piso(o.x, o.z)
		return Transform3D(Basis(Vector3.UP, a), o)
	var grupo := func(quais: Array, fase: int) -> Dictionary:
		return {"m": "corpo", "f": "loba", "quadros": 20.0, "fase": fase, "n": quais.size(), "de": 0.16, "entra": 0.16, "ate": 1.4, "sai": 0.6, "salto": 1.6, "veios": 0.12, "silhueta": 1.3, "escala": 0.35, "cor": brasa,
			"cada": func(k: int, t: float) -> Transform3D: return (sitio.call(quais[k], t) as Transform3D) * Transform3D(Basis.from_scale(V * 1.32), Vector3.ZERO)}
	return [
		{"m": "aviso", "modo": 2, "abre": 0.75, "raio": 8.0, "runas": 0.0, "entra": 0.12, "bate": 0.3, "ate": 0.45, "sai": 0.4},
		grupo.call([0], 0), grupo.call([1, 4], 3), grupo.call([2, 3], 5),
		# o lume do dorso, que fica para trás
		{"m": "energia", "f": "chama", "n": 20, "de": 0.22, "entra": 0.12, "ate": 1.4, "sai": 0.45, "come": 0.30, "claro": 0.6, "corre": Vector2(0, -2.6),
			"cada": func(k: int, t: float) -> Transform3D:
				var q := (k / 5) / 3.0
				var pula := 0.75 + 0.25 * sin(t * 21.0 + k * 2.3)
				return (sitio.call(k % 5, t) as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.95 + q * 0.4) * Basis.from_scale(Vector3(0.75 - q * 0.2, (0.85 + q * 0.35) * pula, 0.75 - q * 0.2)), Vector3(0.08 * sin(k * 3.1), 1.42 - q * 0.30, -0.70 + q * 1.9))},
		# pegadas a arder
		{"m": "energia", "f": "petala", "n": 40, "de": 0.34, "atraso": func(k: int) -> float: return (k / 5) * 0.12, "entra": 0.10, "ate": 1.3, "solta": func(k: int) -> float: return (k / 5) * 0.06, "sai": 0.5, "come": 0.34, "claro": 0.5, "chao": true,
			"em": func(k: int) -> Transform3D:
				var a: float = rumos[k % 5]
				var d := 2.0 + (k / 5) * 1.85
				return em(Vector3(-sin(a) * d + dado(k, -0.2, 0.2), -0.05, -cos(a) * d), Vector3(1.1, dado(k, 0.5, 1.1, 2.0), 1.1), k * 1.7, -0.25)},
		{"m": "faiscas", "de": 0.2, "raio": 0.6, "dir": Vector3(0, 0.3, -1), "espalha": 50.0, "v": Vector2(5, 13), "pos": Vector3(0, 0.7, -1.0)},
		luz(0.2, 1.35, 2.8, {"alcance": 9.0, "anda": func(t: float) -> Transform3D: return (sitio.call(0, t) as Transform3D).translated_local(Vector3(0, 1.4, 1.0))}),
	]


static func gravidade_invertida(r: VfxRig3D) -> Array:
	var alto := func(t: float) -> float: return sobe(t, 0.6, 1.8) * (1.0 - pow(sobe(t, 4.72, 5.0), 2.0))
	return [
		aviso(0.7, {"dentes": 4.0, "lados": 4.0, "gira": -0.5, "ate": 4.7, "so_beira": 1.0}),
		{"m": "corpo", "f": "laje", "n": 30, "de": 0.55, "entra": 0.25, "ate": 5.3, "sai": 0.7, "rugoso": 0.95, "veios": 0.6, "silhueta": 0.35, "cor": [Color(0.10, 0.09, 0.18), Color(0.33, 0.29, 0.43), Color(0.70, 0.68, 1.00)],
			"cada": func(k: int, t: float) -> Transform3D:
				var q: float = alto.call(t)
				var d := r.raio * 0.92 * sqrt((k + 0.5) / 30.0)
				var a := k * 2.39996 + q * 0.25 * t
				var y := q * (dado(k, 0.5, 3.4) + 0.12 * sin(t * 1.3 + k))
				var p := Vector3(cos(a) * d, 0, sin(a) * d)
				p.y = r.piso(p.x, p.z) - 0.03 + y
				return Transform3D(Basis.from_euler(Vector3(dado(k, -1, 1) * q * t * 0.5, k, dado(k, -1, 1, 2.0) * q * t * 0.4)) * Basis.from_scale(V * dado(k, 0.35, 1.1, 3.0)), p)},
		{"m": "energia", "f": "espinho", "n": 26, "de": 0.7, "atraso": 0.03, "entra": 0.5, "ate": 4.7, "sai": 0.3, "come": 0.45, "ponta": 0.3, "corre": Vector2(0, -2.0), "claro": 0.4, "chao": true, "voa": Vector3(0, 0.12, 0),
			"em": func(k: int) -> Transform3D: return roda(k, 26, r.raio * dado(k, 0.4, 0.97), Vector3(0.28, dado(k, 1.4, 3.2, 2.0), 0.28))},
		choque(5.0, 5.4, 1.0), {"m": "lascas", "de": 5.0, "raio": 3.0, "v": Vector2(3, 8), "brasa": 0.4}, {"m": "fumo", "de": 5.0, "raio": 3.0, "tom": Color(0.12, 0.11, 0.13), "alfa": 0.7}, luz(0.7, 4.9, 1.5),
	]


static func sentenca(r: VfxRig3D) -> Array:
	return [
		aviso(0.75, {"lados": 2.0, "runas": 16.0, "so_beira": 1.0}),
		{"m": "veu", "f": "coluna", "n": 2, "de": 0.2, "entra": 0.4, "ate": 0.7, "sai": 0.35, "come": 0.12, "ponta": 0.8, "claro": 0.8, "forca": 1.3, "em": func(k: int) -> Transform3D: return em(Vector3.ZERO, Vector3([0.9, 0.35][k], 14.0, [0.9, 0.35][k]))},
		{"m": "corpo", "f": "espada", "de": 0.5, "entra": 0.25, "ate": 6.25, "sai": 0.7, "cresce": Vector3.ZERO, "cai": 16.0, "metal": 0.7, "rugoso": 0.38, "veios": 0.8, "silhueta": 0.5, "cor": [Color(0.12, 0.13, 0.30), Color(0.44, 0.50, 0.74), Color(0.95, 0.98, 1.0)], "em": func(_k: int) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(0.05, 0.35, 0.07)) * Basis.from_scale(Vector3(7.2, 6.4, 7.2)), Vector3(0, -0.75, 0))},
		{"m": "corpo", "f": "laje", "n": 28, "de": 0.75, "entra": 0.14, "atraso": 0.004, "ate": 6.3, "sai": 0.8, "salto": 2.8, "rugoso": 0.92, "veios": 0.8, "silhueta": 0.12, "chao": true, "cor": [Color(0.12, 0.11, 0.18), Color(0.34, 0.33, 0.42), Color(0.80, 0.88, 1.00)],
			"em": func(k: int) -> Transform3D: return roda(k, 28, 0.9 + 1.15 * (k % 4) * dado(k, 0.85, 1.1), V * (1.3 - 0.2 * (k % 4)), 0.12, 0.95 - 0.16 * (k % 4))},
		{"m": "chao", "de": 0.75, "entra": 0.2, "ate": 6.2, "sai": 0.8, "raio": r.raio, "racha": 1.0, "tapa": 0.35, "lume": 0.45},
		choque(0.75, 6.0, 1.3), choque(6.25, 5.4, 1.1), {"m": "lascas", "de": 0.76, "raio": 1.2, "v": Vector2(5, 12), "brasa": 0.5}, {"m": "faiscas", "de": 6.22, "raio": 1.2, "pos": Vector3(0, 2.0, 0)},
		{"m": "fumo", "de": 0.8, "raio": 2.6, "tom": Color(0.12, 0.12, 0.13), "alfa": 0.65}, luz(0.72, 1.3, 4.6, {"alcance": 11.0}),
	]


static func leviata(r: VfxRig3D) -> Array:
	const GOMOS := 15
	const LONGE := 15.0
	# o salto é um arco de 15 m; cada gomo vai atrás do que lhe vai à frente
	var arco := func(u: float) -> Vector3: return Vector3(0.55 * sin(u * 5.0), 4.0 * u * (1.0 - u) * 7.4 - 1.5, -2.6 - LONGE * u)
	var cabeca := func(t: float) -> float: return (t - 0.42) / 1.18 - 0.04
	var gomo := func(u: float, tam: float) -> Transform3D:
		var o: Vector3 = arco.call(u)
		return Transform3D(rumo((arco.call(u + 0.01) as Vector3) - o) * Basis.from_scale(V * tam), o)
	var agua: Array[Color] = [Color(0.02, 0.10, 0.22), Color(0.10, 0.42, 0.52), Color(0.72, 1.0, 0.92)]
	var fundo := r.piso(0, -2.6 - LONGE)
	return [
		{"m": "aviso", "modo": 1, "raio": 2.6, "comprido": 3.0, "pos": Vector3(0, 0, -9.0), "entra": 0.25, "bate": 0.55, "ate": 0.9, "sai": 0.5},
		{"m": "chao", "de": 0.10, "entra": 0.5, "ate": 2.0, "sai": 0.7, "raio": 2.8, "racha": 0.0, "onda": 1.0, "tapa": 0.92, "lume": 0.6, "pos": Vector3(0, 0, -3.4)},
		{"m": "chao", "de": 1.05, "entra": 0.5, "ate": 2.5, "sai": 0.6, "raio": 3.6, "racha": 0.0, "onda": 1.0, "tapa": 0.92, "lume": 0.6, "pos": Vector3(0, 0, -1.8 - LONGE)},
		vulto("leviata_cabeca", 0.40, 2.5, agua, func(t: float) -> Transform3D: return gomo.call(cabeca.call(t), 0.92), {"miolo": 0.06}),
		vulto("leviata_corpo", 0.40, 2.6, agua, func(_t: float) -> Transform3D: return Transform3D.IDENTITY, {"n": GOMOS, "miolo": 0.06,
			"cada": func(k: int, t: float) -> Transform3D: return gomo.call(float(cabeca.call(t)) - 0.030 - k * 0.0455, 0.92 * (1.0 - 0.5 * pow(k / float(GOMOS), 1.6)))}),
		vulto("leviata_cauda", 0.40, 2.6, agua, func(t: float) -> Transform3D: return gomo.call(float(cabeca.call(t)) - 0.030 - GOMOS * 0.0455, 0.52), {"miolo": 0.06}),
		repuxo(0.46, 1.5, 3.6, Vector3(0, 0, -3.6)), repuxo(0.70, 2.2, 1.8, Vector3(0, 0, -3.6)),
		repuxo(1.50, 1.9, 3.8, Vector3(0, fundo, -1.8 - LONGE)), repuxo(1.72, 3.2, 2.4, Vector3(0, fundo, -1.8 - LONGE), 28),
		# a água que lhe escorre do ventre
		{"m": "faiscas", "de": 0.5, "ate": 1.9, "raio": 1.0, "peso": -11.0, "v": Vector2(0.4, 2.0), "tom": Color(0.72, 0.96, 0.98), "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (arco.call(clampf(float(cabeca.call(t)) - 0.12, 0.05, 0.95)) as Vector3))},
		choque(1.6, 5.4, 1.0, {"cor": ESPUMA, "anda": func(t: float) -> Transform3D:
			var k := 1.0 - pow(1.0 - clampf((t - 1.6) / 0.5, 0.0, 1.0), 2.6)
			return Transform3D(Basis.from_scale(Vector3(maxf(5.4 * k, 0.1), 1.0 - k * 0.5, maxf(5.4 * k, 0.1))), Vector3(0, fundo, -1.8 - LONGE))}),
		{"m": "fumo", "de": 1.55, "raio": 2.4, "alfa": 0.5, "tom": Color(0.62, 0.84, 0.88), "pos": Vector3(0, fundo + 0.4, -1.8 - LONGE)},
		luz(0.45, 1.9, 2.8, {"alcance": 10.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (arco.call(clampf(cabeca.call(t), 0.0, 1.0)) as Vector3) + Vector3(0, 0.6, 2.6))}),
	]


static func calice_da_fonte(r: VfxRig3D) -> Array:
	return [
		aviso(0.6, {"lados": 5.0, "runas": 10.0, "ate": 0.8}),
		{"m": "chao", "de": 0.35, "entra": 0.8, "ate": 7.8, "sai": 1.0, "raio": 4.3, "racha": 0.0, "onda": 1.0, "tapa": 0.72, "lume": 0.9, "cor": [Color(0.02, 0.14, 0.17), Color(0.16, 0.55, 0.58), Color(0.80, 1.0, 0.95)]},
		{"m": "corpo", "f": "calice", "de": 0.3, "entra": 0.5, "ate": 7.8, "sai": 0.8, "metal": 0.85, "rugoso": 0.3, "veios": 0.3, "silhueta": 0.8, "gira": 0.4, "cor": [Color(0.14, 0.09, 0.03), Color(0.72, 0.52, 0.22), Color(0.9, 1.0, 0.9)], "em": func(_k: int) -> Transform3D: return em(Vector3(0, 0, -1.6), V * 1.25)},
		# a água transborda e cai em arco
		{"m": "corpo", "f": "petala", "n": 14, "de": 0.6, "atraso": 0.03, "entra": 0.5, "ate": 7.7, "sai": 0.5, "rugoso": 0.08, "miolo": 0.35, "silhueta": 1.0, "corre": Vector2(0, -1.5), "cor": [Color(0.04, 0.24, 0.28), Color(0.3, 0.72, 0.74), Color(0.85, 1.0, 0.97)],
			"em": func(k: int) -> Transform3D:
				var a := TAU * k / 14.0
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -2.35) * Basis.from_scale(Vector3(0.75, 1.3, 1.6)), Vector3(-sin(a) * 0.40, 1.22, -1.6 - cos(a) * 0.40))},
		{"m": "faiscas", "de": 0.7, "ate": 7.6, "raio": r.raio * 0.8, "peso": 0.9, "v": Vector2(0.2, 0.9), "quanto": 0.4, "tom": Color(0.7, 0.95, 0.85)}, luz(0.5, 7.6, 1.5, {"pos": Vector3(0, 1.6, -1.6)}),
	]


static func portao_da_se(_r: VfxRig3D) -> Array:
	const E := 0.68
	var arco := func(t: float) -> Transform3D:
		var s := 1.0 - pow(1.0 - clampf((t - 0.08) / 0.30, 0.0, 1.0), 3.0)
		return Transform3D(Basis.from_scale(V * E), Vector3(0, lerpf(-5.6, 0.0, s) - sobe(t, 7.0, 7.9) * 5.6, 0))
	# a grade cai com o arco já de pé; no fim sobe e deixa sair a luz
	var grade := func(t: float) -> Transform3D:
		return (arco.call(t) as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 4.6 * (1.0 - pow(clampf((t - 0.30) / 0.15, 0.0, 1.0), 2.0)) + 4.4 * sobe(t, 6.15, 6.5), 0))
	var onda := func(t: float) -> float: return -maxf(t - 6.5, 0.0) * 18.0
	return [
		{"m": "aviso", "modo": 1, "raio": 2.6, "comprido": 0.30, "entra": 0.12, "bate": 0.4, "ate": 0.6, "sai": 0.4, "runas": 0.0},
		vulto("arco_se", 0.06, 7.2, PEDRA_DA_SE, arco), vulto("grade", 0.28, 7.0, FERRO_VELHO, grade, {"metal": 0.4}),
		# o vão enche-se de luz fina, que se vê através
		{"m": "veu", "f": "cortina", "de": 0.45, "entra": 0.35, "ate": 6.3, "sai": 0.4, "cresce": Vector3(0, 1, 0), "salto": 0.0, "come": 0.10, "claro": 0.25, "forca": 0.24, "corre": Vector2(0.0, 0.25), "escala": Vector2(2.0, 0.5), "em": func(_k: int) -> Transform3D: return em(Vector3(0, 0, -0.1), Vector3(1.18, 3.1, 0.6))},
		{"m": "corpo", "f": "laje", "n": 16, "de": 0.12, "entra": 0.12, "ate": 6.9, "sai": 0.6, "salto": 2.4, "silhueta": 0.1, "chao": true, "cor": PEDRA_DA_SE,
			"em": func(k: int) -> Transform3D: return em(Vector3((1.0 if k % 2 else -1.0) * (1.9 + dado(k, -0.7, 0.7)), 0.02, dado(k, -0.9, 0.9, 2.0)), V * dado(k, 0.4, 0.8, 3.0), k * 1.1, 0.7)},
		{"m": "faiscas", "de": 0.44, "raio": 1.4, "v": Vector2(2, 7), "pos": Vector3(0, 0.2, 0)},
		{"m": "fumo", "de": 0.42, "raio": 2.0, "alfa": 0.6, "tom": Color(0.52, 0.46, 0.44), "pos": Vector3(0, 0.2, 0)},
		# a saída: a luz presa sai em feixes, rente ao chão
		{"m": "veu", "f": "feixe", "n": 9, "de": 6.35, "entra": 0.22, "ate": 6.95, "sai": 0.6, "cresce": Vector3(1, 1, 1), "salto": 0.0, "come": 0.06, "ponta": 0.55, "claro": 0.6, "forca": 0.8, "corre": Vector2(0, -0.9),
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, (k - 4) * 0.055) * Basis(Vector3.RIGHT, -0.02 + 0.03 * (k % 3)) * Basis.from_scale(Vector3(1.5, 1.3, 15.0)), Vector3((k - 4) * -0.24, 0.7 + 0.75 * (k % 3), 0))},
		{"m": "energia", "f": "onda", "n": 1, "de": 6.45, "entra": 0.14, "ate": 7.2, "sai": 0.4, "cresce": Vector3(0, 1, 0), "come": 0.34, "claro": 0.6, "ponta": 0.3,
			"anda": func(t: float) -> Transform3D: return em(Vector3(0, 0, onda.call(t)), Vector3(3.4, 1.15, 1.8))},
		{"m": "faiscas", "de": 6.5, "ate": 7.2, "raio": 2.4, "v": Vector2(2, 7), "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 1.0, onda.call(t)))},
		luz(0.4, 6.2, 1.2, {"pos": Vector3(0, 2.2, 0.8)}), luz(6.3, 7.1, 4.6, {"alcance": 10.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0.8 + float(onda.call(t))))}),
	]


static func muralha_de_inverno(_r: VfxRig3D) -> Array:
	var lugar := func(k: int) -> Transform3D:
		var p: Array = [[0.0, -1.7, 3.0, 0.0], [-3.3, -0.5, 2.8, 0.65], [3.3, -0.5, 2.8, -0.65]][k]
		return Transform3D(Basis(Vector3.UP, p[3]), Vector3(p[0], 0, p[1]))
	return [
		aviso(0.5, {"modo": 1, "raio": 5.0, "comprido": 0.34, "pos": Vector3(0, 0, -1.1), "ate": 0.6}),
		{"m": "corpo", "f": "parapeito", "n": 3, "de": 0.42, "atraso": 0.09, "entra": 0.3, "ate": 7.0, "sai": 0.8, "cresce": Vector3(0, 1, 0), "salto": 1.6, "rugoso": 0.16, "miolo": 0.16, "veios": 0.9, "silhueta": 0.7, "chao": true, "escala": 0.8, "cor": [Color(0.08, 0.15, 0.21), Color(0.34, 0.52, 0.64), Color(0.86, 0.97, 1.0)],
			"em": func(k: int) -> Transform3D: return (lugar.call(k) as Transform3D).scaled_local(Vector3([3.1, 2.9, 2.9][k], [2.5, 2.2, 2.2][k], 1.25))},
		{"m": "corpo", "f": "cristal", "n": 36, "de": 0.5, "atraso": 0.012, "entra": 0.22, "ate": 6.9, "solta": 0.01, "sai": 0.6, "salto": 2.4, "miolo": 0.4, "rugoso": 0.1, "silhueta": 1.0, "chao": true,
			"em": func(k: int) -> Transform3D:
				var x := (lugar.call(k % 3) as Transform3D) * em(Vector3(dado(k, -1.4, 1.4), 0, dado(k, -0.75, 0.75, 2.0)), Vector3(1.1, dado(k, 0.8, 2.0, 3.0), 1.1) * dado(k, 0.6, 1.1), k, dado(k, -0.75, 0.2, 5.0))
				return x},
		{"m": "chao", "de": 0.5, "entra": 0.4, "ate": 6.8, "sai": 0.9, "raio": 5.6, "tapa": 0.5, "racha": 0.9, "lume": 0.6, "cor": [Color(0.06, 0.13, 0.19), Color(0.32, 0.50, 0.62), Color(0.80, 0.94, 1.0)]},
		{"m": "lascas", "de": 0.5, "raio": 2.8, "v": Vector2(3, 8), "brasa": 0.6}, {"m": "fumo", "de": 0.55, "raio": 3.4, "alfa": 0.45, "v": Vector2(0.2, 1.0)},
		choque(0.5, 5.6, 0.8), {"m": "lascas", "de": 7.0, "raio": 2.8, "v": Vector2(2, 5), "brasa": 0.6}, luz(0.45, 1.3, 3.0),
	]


static func salto_do_arquipelago(_r: VfxRig3D) -> Array:
	return [
		aviso(0.08, {"voltas": 4.0, "runas": 0.0, "entra": 0.04, "ate": 0.25, "sai": 0.3}),
		{"m": "energia", "f": "helice", "n": 4, "de": 0.0, "atraso": 0.03, "entra": 0.22, "ate": 0.55, "sai": 0.5, "come": 0.42, "escala": Vector2(2.4, 0.5), "corre": Vector2(-1.5, 0), "claro": 0.55,
			"em": func(k: int) -> Transform3D: return em(Vector3.ZERO, Vector3(1.5 + 0.25 * k, 2.6 + 0.5 * k, 1.5 + 0.25 * k), TAU * k / 4.0),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -t * 7.0), Vector3(0, t * 0.8, 0))},
		{"m": "energia", "f": "petala", "n": 16, "de": 0.03, "entra": 0.14, "ate": 0.25, "sai": 0.35, "come": 0.42, "em": func(k: int) -> Transform3D: return roda(k, 16, 0.7, V * dado(k, 1.0, 1.9), 0.0, -1.2)},
		{"m": "corpo", "f": "laje", "n": 12, "de": 0.03, "entra": 0.15, "ate": 1.0, "sai": 0.5, "voa": Vector3(0, 1.6, 0), "trava": 1.4, "rugoso": 0.9, "silhueta": 0.2, "chao": true, "cor": [Color(0.14, 0.13, 0.18), Color(0.38, 0.36, 0.38), Color(0.80, 1.00, 0.95)], "em": func(k: int) -> Transform3D: return roda(k, 12, dado(k, 0.5, 1.7), V * dado(k, 0.2, 0.5, 2.0), 0.1, 0.5)},
		choque(0.05, 4.0, 0.6), {"m": "fumo", "de": 0.04, "raio": 1.4, "v": Vector2(1, 4), "espalha": 88.0, "alfa": 0.6, "tom": Color(0.3, 0.32, 0.31)}, luz(0.0, 0.3, 1.8),
	]


# ---------- Artes maiores ----------

static func engrenagens(r: VfxRig3D) -> Array:
	return [
		aviso(0.9, {"dentes": 24.0, "runas": 24.0, "gira": 0.12, "ate": 6.5, "so_beira": 1.0}),
		# relógio partido: uma roda grande deitada e seis ao alto, engrenadas
		{"m": "corpo", "f": "engrenagem", "n": 7, "de": 0.3, "atraso": 0.09, "entra": 0.6, "ate": 6.45, "sai": 0.9, "metal": 0.9, "rugoso": 0.28, "veios": 0.9, "silhueta": 0.8,
			"cada": func(k: int, t: float) -> Transform3D:
				var q := 0.35 * t + 1.6 * sobe(t, 0.4, 1.2) + 9.0 * pow(sobe(t, 6.0, 6.5), 2.0)
				if k == 0:
					return Transform3D(Basis(Vector3.UP, q * 0.3) * Basis.from_scale(Vector3(4.6, 3.0, 4.6)), Vector3(0, 5.2 - 4.9 * pow(sobe(t, 6.15, 6.5), 2.0), 0))
				var a := TAU * k / 6.0
				var s: float = [1.0, 2.1, 1.4, 1.8, 1.25, 2.2, 1.5][k]
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5 - 0.12) * Basis(Vector3.UP, q * (1.0 if k % 2 == 0 else -1.0) * 2.0 / s) * Basis.from_scale(Vector3(s, 2.2, s)), Vector3(-sin(a) * 8.0, s * 0.82, -cos(a) * 8.0))},
		{"m": "veu", "f": "coluna", "n": 6, "de": 0.7, "atraso": 0.06, "entra": 0.4, "ate": 6.4, "sai": 0.3, "come": 0.20, "corre": Vector2(0, -0.5), "claro": 0.25, "forca": 0.8, "em": func(k: int) -> Transform3D: return roda(k, 6, 4.6, Vector3(0.20, 5.2, 0.20), 0.0, 0.0, 0.5)},
		{"m": "corpo", "f": "gota", "n": 36, "de": 0.6, "atraso": 0.01, "entra": 0.3, "ate": 6.4, "sai": 0.2, "fecha": V, "miolo": 0.8, "metal": 0.6, "silhueta": 0.9, "em": func(k: int) -> Transform3D: return roda(k, 36, r.raio * dado(k, 0.15, 0.9), V * dado(k, 0.12, 0.3, 3.0), dado(k, 0.5, 4.0, 2.0)), "anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.05), Vector3.ZERO)},
		choque(0.62, 9.5, 0.9), choque(6.48, 10.0, 2.0), {"m": "lascas", "de": 6.48, "raio": 3.0, "v": Vector2(5, 13), "brasa": 0.9}, {"m": "faiscas", "de": 6.48, "raio": 3.0, "v": Vector2(6, 15)},
		luz(0.5, 6.4, 1.8, {"pos": Vector3(0, 3.0, 0), "alcance": 11.0}), luz(6.46, 6.7, 6.0, {"alcance": 14.0}),
	]


static func asas_da_mare(_r: VfxRig3D) -> Array:
	var bate := func(t: float) -> float: return 0.42 + 0.16 * sin(t * 2.4) - 1.5 * sobe(t, 7.5, 7.98) + 0.9 * (1.0 - sobe(t, 0.3, 0.9))
	return [
		aviso(0.5, {"raio": 2.8, "lados": 0.0, "voltas": 2.0, "runas": 12.0}),
		{"m": "corpo", "f": "asa", "n": 2, "de": 0.25, "entra": 0.6, "ate": 7.95, "sai": 0.4, "salto": 1.4, "rugoso": 0.3, "miolo": 0.12, "veios": 0.9, "silhueta": 1.0, "corre": Vector2(0.0, 0.7), "escala": 1.3, "cor": [Color(0.03, 0.14, 0.30), Color(0.08, 0.50, 0.62), Color(0.72, 1.0, 0.96)],
			"cada": func(k: int, t: float) -> Transform3D:
				var s := 1.0 if k == 0 else -1.0
				var a: float = bate.call(t)
				return Transform3D(Basis(Vector3.UP, -s * a) * Basis.from_scale(Vector3(s * 2.5, 2.5, 2.5)), Vector3(s * 0.12, 1.15, 0.28))},
		{"m": "faiscas", "de": 0.5, "ate": 7.8, "raio": 1.4, "pos": Vector3(0, 1.6, 0.6), "v": Vector2(0.4, 1.8), "peso": -3.0, "quanto": 0.5, "tom": Color(0.6, 0.9, 0.9)},
		{"m": "chao", "de": 0.4, "entra": 0.6, "ate": 7.8, "sai": 0.6, "raio": 2.8, "racha": 0.0, "onda": 0.9, "tapa": 0.35, "lume": 0.7},
		{"m": "corpo", "f": "onda", "de": 7.9, "entra": 0.16, "ate": 8.85, "sai": 0.4, "cresce": Vector3(0.4, 1, 0.4), "fecha": Vector3(0, 0.8, 0), "rugoso": 0.1, "miolo": 0.26, "silhueta": 0.9, "corre": Vector2(0, 0.9), "anda": func(t: float) -> Transform3D: return em(Vector3(0, 0, -clampf(t - 8.0, 0.0, 0.95) * 15.0), Vector3(4.8, 3.3, 3.4))},
		{"m": "fumo", "de": 8.0, "ate": 8.9, "raio": 3.4, "alfa": 0.5, "cauda": 1.2, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -clampf(t - 8.0, 0.0, 0.95) * 15.0))},
		luz(0.4, 8.8, 1.5, {"pos": Vector3(0, 1.8, 0.7)}),
	]


static func serpes_do_breu(r: VfxRig3D) -> Array:
	return [
		aviso(0.9, {"lados": 7.0, "runas": 21.0, "so_beira": 1.0}),
		{"m": "chao", "de": 0.5, "entra": 0.6, "ate": 7.2, "sai": 0.9, "raio": 6.8, "racha": 0.8, "roda": 0.5, "tapa": 0.85, "lume": 0.55},
		{"m": "corpo", "f": "serpe", "n": 7, "de": 0.75, "atraso": 0.08, "entra": 0.5, "ate": 7.2, "sai": 0.7, "cresce": Vector3(0.6, 1, 0.6), "salto": 1.8, "rugoso": 0.22, "veios": 1.4, "silhueta": 0.7, "ondula": 0.09, "ondula_n": 4.0, "ondula_v": 2.8, "cor": [Color(0.03, 0.015, 0.05), Color(0.26, 0.09, 0.42), Color(0.88, 0.66, 1.0)],
			"cada": func(k: int, t: float) -> Transform3D:
				var enrola := sobe(t, 5.7, 7.1)
				var a := TAU * k / 7.0 + enrola * 5.0
				var d := lerpf(4.8, 1.3, enrola)
				var p := Vector3(cos(a) * d, 0, sin(a) * d)
				p.y = r.piso(p.x, p.z)
				var b: Array = r.bote(k)
				var vira := atan2(p.x, p.z) + PI # olha para fora
				if float(b[0]) > 0.0:
					var q: Vector3 = (b[1] as Vector3) - p
					vira = lerp_angle(vira, atan2(-q.x, -q.z), minf(float(b[0]) * 2.0, 1.0))
				var alto: float = [3.0, 3.6, 2.8, 3.9, 3.1, 3.5, 2.9][k]
				return Transform3D(Basis.from_euler(Vector3(-1.05 * float(b[0]), vira, 0)) * Basis.from_scale(Vector3(alto * 1.15, alto * (1.0 + 0.2 * float(b[0])), alto * 1.15)), p)},
		{"m": "corpo", "f": "laje", "n": 28, "de": 0.78, "atraso": func(k: int) -> float: return (k / 4) * 0.08, "entra": 0.2, "ate": 7.0, "sai": 0.7, "salto": 2.4, "rugoso": 0.9, "silhueta": 0.15, "chao": true, "cor": [Color(0.10, 0.09, 0.15), Color(0.28, 0.22, 0.33), Color(0.80, 0.60, 1.00)],
			"em": func(k: int) -> Transform3D:
				var a := TAU * (k / 4) / 7.0
				var g := TAU * (k % 4) / 4.0 + k
				return em(Vector3(cos(a) * 4.8 + cos(g) * 0.7, 0.1, sin(a) * 4.8 + sin(g) * 0.7), V * dado(k, 0.5, 0.9), g, 0.6)},
		{"m": "energia", "f": "helice", "n": 5, "de": 5.8, "atraso": 0.05, "entra": 0.5, "ate": 7.15, "sai": 0.35, "come": 0.46, "corre": Vector2(-2.0, 0), "em": func(k: int) -> Transform3D: return em(Vector3.ZERO, Vector3(5.6 - 0.7 * k, 1.6 + k * 0.6, 5.6 - 0.7 * k), TAU * k / 5.0), "anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 6.0).scaled(Vector3.ONE - Vector3(0.6, 0, 0.6) * sobe(t, 6.5, 7.25)), Vector3.ZERO)},
		{"m": "energia", "f": "petala", "n": 24, "de": 7.28, "entra": 0.12, "ate": 7.5, "sai": 0.5, "claro": 0.7, "em": func(k: int) -> Transform3D: return roda(k, 24, 0.8 + 0.7 * (k % 2), V * dado(k, 2.0, 3.8), 0.0, -0.9 + 0.4 * (k % 2))},
		choque(7.28, 7.4, 1.6), {"m": "fumo", "de": 7.3, "raio": 3.4, "tom": Color(0.09, 0.05, 0.13), "alfa": 0.75}, luz(0.8, 7.2, 1.7, {"alcance": 9.0}), luz(7.26, 7.5, 5.0, {"alcance": 12.0}),
	]


static func olho_do_fundo(_r: VfxRig3D) -> Array:
	var foco := Vector3(0, 15.0, -3.0)
	var olha := Basis(Vector3.RIGHT, 0.5)
	return [
		aviso(3.4, {"raio": 7.4, "runas": 32.0, "lados": 11.0, "gira": 0.25, "entra": 0.8, "ate": 3.6, "so_beira": 1.0}),
		# rasgão no céu: pálpebra enorme, íris e pestanas de luz
		{"m": "energia", "f": "olho", "n": 2, "de": 0.3, "entra": 0.5, "ate": 3.7, "sai": 0.8, "come": 0.12, "escala": Vector2(6, 0.5), "corre": Vector2(0.12, 0), "claro": 0.3, "em": func(k: int) -> Transform3D: return em(Vector3.ZERO, V * [1.0, 1.16][k]),
			"anda": func(t: float) -> Transform3D: return Transform3D(olha * Basis.from_scale(Vector3(8.0, 2.0, 0.3 + 8.0 * sobe(t, 0.8, 2.0) * (1.0 - 0.9 * sobe(t, 3.7, 4.2)))), foco)},
		{"m": "energia", "f": "iris", "n": 3, "de": 1.0, "entra": 0.6, "ate": 3.7, "sai": 0.5, "come": 0.10, "escala": Vector2(9, 0.6), "corre": Vector2(-0.25, 0.5), "claro": 0.7, "em": func(k: int) -> Transform3D: return em(Vector3(0, -0.05 * k, 0), V * [1.0, 0.62, 0.3][k], k),
			"anda": func(t: float) -> Transform3D: return Transform3D((olha * Basis(Vector3.UP, t * 0.5)) * Basis.from_scale(V * (7.0 - 2.6 * sobe(t, 2.2, 3.35))), foco)},
		# o fio que procura e depois a coluna
		{"m": "energia", "f": "coluna", "de": 1.5, "entra": 0.4, "ate": 3.36, "sai": 0.1, "come": 0.2, "claro": 0.9, "corre": Vector2(0, 2.0),
			"anda": func(t: float) -> Transform3D:
				var q := 1.0 - sobe(t, 1.6, 3.0)
				var p := Vector3(sin(t * 4.0) * 4.5, 0, cos(t * 3.1) * 4.5) * q
				var d := foco - p
				return Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(0.10, d.length(), 0.10)), p)},
		{"m": "energia", "f": "coluna", "n": 2, "de": 3.38, "entra": 0.07, "ate": 3.95, "sai": 0.6, "cresce": Vector3(1, 0, 1), "fecha": Vector3(1, 0, 1), "salto": 2.4, "come": 0.34, "escala": Vector2(3, 0.8), "corre": Vector2(0.1, 3.0), "claro": 0.8, "em": func(k: int) -> Transform3D: return em(Vector3(0, -0.2, 0), Vector3([2.6, 1.4][k], 17.0, [2.6, 1.4][k]))},
		{"m": "energia", "f": "petala", "n": 34, "de": 3.4, "entra": 0.16, "ate": 3.9, "sai": 0.6, "claro": 0.75, "ponta": 0.2, "salto": 2.0, "em": func(k: int) -> Transform3D: return roda(k, 34, 1.8 + 1.5 * (k % 3), V * dado(k, 2.6, 4.8), 0.0, -0.95 + 0.33 * (k % 3))},
		{"m": "chao", "de": 3.4, "entra": 0.25, "ate": 5.3, "sai": 1.0, "raio": 8.4, "racha": 1.0, "tapa": 0.8},
		choque(3.4, 10.5, 2.4), {"m": "lascas", "de": 3.42, "raio": 3.0, "v": Vector2(7, 16), "brasa": 0.9}, {"m": "faiscas", "de": 3.4, "raio": 3.0, "v": Vector2(8, 18)},
		{"m": "fumo", "de": 3.5, "raio": 4.4, "tom": Color(0.07, 0.06, 0.12), "alfa": 0.8}, luz(1.2, 3.35, 1.6, {"alcance": 10.0}), luz(3.38, 4.0, 8.0, {"alcance": 18.0, "pos": Vector3(0, 3, 0)}),
	]


# ---------- Feitiços de base ----------

static func mao_que_ergue(_r: VfxRig3D) -> Array:
	# uma bolha do fundo fecha-se, sobe com quem lá estiver e rebenta
	var centro := func(t: float) -> Vector3: return Vector3(0, 1.15 + 0.85 * sobe(t, 0.15, 0.7) + 0.08 * sin(t * 2.6), 0)
	var agua: Array[Color] = [Color(0.03, 0.10, 0.34), Color(0.22, 0.56, 0.92), Color(0.86, 0.98, 1.0)]
	return [
		{"m": "veu", "f": "bola", "n": 1, "de": 0.04, "entra": 0.28, "ate": 2.55, "sai": 0.16, "salto": 1.6, "casca": 0.75, "claro": 0.35, "forca": 0.85, "come": 0.05, "corre": Vector2(0.12, 0.3), "escala": Vector2(2.0, 1.0), "cor": agua,
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.5) * Basis.from_scale(Vector3(2.5 + 0.07 * sin(t * 5.0), 2.3 - 0.07 * sin(t * 5.0), 2.5 + 0.07 * cos(t * 4.0))), centro.call(t))},
		# reflexos claros na casca, como numa bolha a sério
		{"m": "veu", "f": "crescente", "n": 2, "de": 0.12, "entra": 0.2, "ate": 2.5, "sai": 0.14, "come": 0.05, "claro": 0.35, "forca": 0.55, "cor": agua,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, [0.75, 3.9][k]) * Basis.from_scale(Vector3(1.0, 1.0, 1.0) * [1.9, 1.5][k]), Vector3(0, 0, 1.15)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, centro.call(t))},
		{"m": "corpo", "f": "bola", "n": 30, "de": 0.1, "atraso": 0.05, "entra": 0.2, "ate": 2.5, "sai": 0.2, "miolo": 0.9, "silhueta": 1.6, "cor": agua,
			"cada": func(k: int, t: float) -> Transform3D:
				var q := fposmod(t * dado(k, 0.45, 0.9) + dado(k, 0.0, 1.0, 2.0), 1.0)
				var a := k * 2.4 + t * 0.6
				var r := dado(k, 0.4, 2.4, 3.0)
				return Transform3D(Basis.from_scale(V * dado(k, 0.05, 0.17, 4.0) * sin(q * PI)), Vector3(cos(a) * r, q * 4.6, sin(a) * r))},
		{"m": "energia", "f": "petala", "n": 26, "de": 2.56, "entra": 0.08, "ate": 2.7, "sai": 0.35, "voa": Vector3(0, 5.0, 0), "trava": 3.0, "come": 0.3, "claro": 0.7, "cor": agua,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, k * 2.4) * Basis(Vector3.RIGHT, -dado(k, 0.2, 2.6)) * Basis.from_scale(V * dado(k, 0.7, 1.3, 2.0)), Vector3(0, 1.9, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0))},
		{"m": "faiscas", "de": 2.56, "pos": Vector3(0, 2.0, 0), "raio": 1.6, "v": Vector2(1, 5), "tom": Color(0.80, 0.94, 1.0)}, luz(0.1, 2.5, 1.6, {"pos": Vector3(0, 2.0, 1.5)}),
	]


static func arpao_de_mare(r: VfxRig3D) -> Array:
	# uma âncora de navio voa por cima da besta, crava-se atrás dela e vem arrastada pela corrente
	var mao := func() -> Vector3: return Vector3(0.35, 1.25, r.longe - 0.5)
	var ferro := func(t: float) -> Transform3D:
		var vai := clampf(t / 0.18, 0.0, 1.0)
		var volta := maxf(r.longe - 2.4, 0.0) * sobe(t, 0.30, 0.64)
		var o := Vector3(0.45, 1.3, r.longe - 1.2).lerp(Vector3(0, -0.12, -0.85), vai) + Vector3(0, sin(vai * PI) * 1.5, volta)
		return Transform3D(Basis(Vector3.RIGHT, 0.30 * vai + 0.22 * sobe(t, 0.28, 0.40)) * Basis(Vector3.BACK, (1.0 - vai) * 4.4 + 0.05 * sin(t * 50.0) * sobe(t, 0.30, 0.36) * (1.0 - sobe(t, 0.55, 0.64))) * Basis.from_scale(V * (0.45 + 0.65 * vai)), o)
	var mar: Array[Color] = [Color(0.02, 0.06, 0.12), Color(0.13, 0.31, 0.38), Color(0.78, 1.0, 0.94)]
	return [
		{"m": "corpo", "f": "ancora", "n": 1, "entra": 0.05, "ate": 0.80, "sai": 0.35, "cresce": Vector3.ZERO, "silhueta": 0.7, "cor": mar, "anda": ferro},
		{"m": "corpo", "f": "elo", "n": 30, "entra": 0.05, "ate": 0.66, "sai": 0.3, "cresce": Vector3.ZERO, "silhueta": 0.6, "cor": mar,
			"cada": func(k: int, t: float) -> Transform3D:
				var a: Vector3 = (ferro.call(t) as Transform3D) * Vector3(0, 2.95, 0)
				var b: Vector3 = mao.call()
				var d := b - a
				var q := k * 0.48 / maxf(d.length(), 0.01)
				if d.z < 0.3 or q > 1.0:
					return Transform3D(Basis.from_scale(V * 0.001), b)
				var barriga := 0.45 * (1.0 - sobe(t, 0.20, 0.30)) + 0.05
				return Transform3D(rumo(d) * Basis(Vector3.BACK, PI * 0.5 * (k % 2)) * Basis.from_scale(V * 0.98), a + d * q - Vector3(0, sin(q * PI) * barriga, 0))},
		repuxo(0.17, 1.1, 2.0, Vector3(0, 0, -0.85), 16),
		# rego aberto no chão enquanto vem
		{"m": "lascas", "de": 0.30, "ate": 0.62, "raio": 0.7, "v": Vector2(3, 7), "cauda": 0.5, "brasa": 0.0, "anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, (ferro.call(t) as Transform3D).origin + Vector3(0, 0.25, 0))},
		{"m": "faiscas", "de": 0.17, "pos": Vector3(0, 0.6, -0.8), "dir": Vector3(0, 1, 0.4), "espalha": 60.0, "v": Vector2(3, 9)}, luz(0.12, 0.6, 1.8, {"pos": Vector3(0, 1.4, 0.8)}),
	]


static func coice_de_ar(_r: VfxRig3D) -> Array:
	# a cabeça de um carneiro feito de vento sai de lado, endireita-se e marra
	var marra := func(t: float) -> float: return 1.0 - pow(1.0 - clampf((t - 0.05) / 0.40, 0.0, 1.0), 2.2)
	var corre := func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -6.2 * float(marra.call(t))))
	var ar: Array[Color] = [Color(0.03, 0.10, 0.20), Color(0.16, 0.42, 0.50), Color(0.92, 1.0, 0.90)]
	return [
		{"m": "corpo", "f": "carneiro", "de": 0.03, "entra": 0.09, "ate": 0.52, "sai": 0.40, "salto": 1.6, "silhueta": 0.45, "cor": ar,
			"anda": func(t: float) -> Transform3D:
				var q: float = marra.call(t)
				return (corre.call(t) as Transform3D) * Transform3D(Basis(Vector3.UP, 1.25 - 0.55 * q) * Basis(Vector3.RIGHT, 0.30 - 0.70 * q) * Basis.from_scale(V * (1.0 + 0.60 * q)), Vector3(-0.55 * (1.0 - q), 1.35 + 0.35 * q, -1.3))},
		# fitas de vento que ficam para trás, em redemoinho
		{"m": "veu", "f": "crescente", "n": 7, "de": 0.08, "atraso": 0.03, "entra": 0.10, "ate": 0.34, "sai": 0.36, "come": 0.22, "claro": 0.6, "forca": 0.8, "cor": ar,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.BACK, k * 2.1) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.6, 1.0) * (1.1 + 0.16 * k)), Vector3(0, 1.4, -1.6 - 0.8 * k)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)) * Transform3D(Basis(Vector3.BACK, t * 7.0), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -1.4, 0))},
		{"m": "energia", "f": "petala", "n": 12, "de": 0.38, "entra": 0.08, "ate": 0.50, "sai": 0.34, "come": 0.36, "claro": 0.55, "ponta": 0.35, "salto": 2.0, "cor": ar,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.BACK, TAU * k / 12.0 + 0.2) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3(1.1, dado(k, 1.8, 2.8), 1.1)), Vector3(0, 1.5, -8.6) + Basis(Vector3.BACK, TAU * k / 12.0 + 0.2) * Vector3(0, 0.9, 0))},
		{"m": "fumo", "de": 0.10, "ate": 0.45, "raio": 0.9, "dir": Vector3(0, 0.12, 1), "espalha": 40.0, "v": Vector2(1, 4), "alfa": 0.45, "cauda": 0.7, "tom": Color(0.46, 0.42, 0.36), "anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, 0.2, -1.2))},
		{"m": "lascas", "de": 0.14, "raio": 0.8, "pos": Vector3(0, 0.2, -1.6), "dir": Vector3(0, 0.35, -1), "espalha": 30.0, "v": Vector2(6, 13), "brasa": 0.0}, luz(0.08, 0.4, 1.4, {"anda": func(t: float) -> Transform3D: return (corre.call(t) as Transform3D) * em(Vector3(0, 2.4, 0.8))}),
	]


# ---------- Habilidades de quem não conjura: aço, terra e lume de forja ----------

const ACO: Array[Color] = [Color(0.13, 0.13, 0.22), Color(0.58, 0.60, 0.70), Color(1.0, 0.94, 0.82)]
const TERRA: Array[Color] = [Color(0.13, 0.09, 0.10), Color(0.44, 0.32, 0.23), Color(0.86, 0.68, 0.46)]
const SANGUE: Array[Color] = [Color(0.20, 0.03, 0.07), Color(0.72, 0.13, 0.12), Color(1.0, 0.66, 0.42)]
const PO := Color(0.42, 0.34, 0.27)


## Rasto de lâmina à volta do herói: três crescentes de aço seguidos.
static func _volta(de_t: float, r: float, cor: Array[Color], lado := 1.0) -> Dictionary:
	return {"m": "energia", "f": "crescente", "n": 3, "de": de_t, "atraso": 0.045, "entra": 0.07, "ate": de_t + 0.07, "solta": 0.045, "sai": 0.24, "claro": 0.6, "come": 0.46, "ponta": 0.3, "cor": cor,
		"em": func(k: int) -> Transform3D: return em(Vector3(0, 1.0 + 0.09 * k, 0), Vector3(r, 1.0, r) * (1.0 - 0.05 * k), lado * (-1.0 + TAU * k / 3.0), 0.05 * lado)}


static func ceifa_do_portao(_r: VfxRig3D) -> Array:
	return [
		_volta(0.03, 4.1, ACO),
		{"m": "energia", "f": "petala", "n": 18, "de": 0.12, "entra": 0.08, "ate": 0.22, "sai": 0.35, "claro": 0.4, "ponta": 0.35, "cor": TERRA, "em": func(k: int) -> Transform3D: return roda(k, 18, 3.4, V * dado(k, 0.8, 1.7), 0.0, -1.15)},
		choque(0.12, 5.6, 0.55, {"cor": TERRA}),
		{"m": "faiscas", "de": 0.1, "raio": 3.0, "pos": Vector3(0, 0.9, 0), "v": Vector2(5, 12), "tom": Color(1.0, 0.72, 0.36)},
		{"m": "fumo", "de": 0.14, "raio": 3.2, "alfa": 0.5, "tom": PO, "v": Vector2(2, 5)}, luz(0.08, 0.2, 1.6, {"tom": Color(1.0, 0.8, 0.55)}),
	]


static func muro_de_hastes(_r: VfxRig3D) -> Array:
	return [
		{"m": "corpo", "f": "lanca", "n": 7, "de": 0.05, "atraso": 0.02, "entra": 0.1, "ate": 5.4, "solta": 0.03, "sai": 0.5, "salto": 1.6, "metal": 0.75, "rugoso": 0.35, "silhueta": 0.15, "chao": true, "cor": [Color(0.12, 0.09, 0.10), Color(0.42, 0.30, 0.22), Color(0.92, 0.88, 0.82)],
			# cravadas ao contrário: a ponta para cima e para a frente
			"em": func(k: int) -> Transform3D: return Transform3D(Basis.from_euler(Vector3(PI - 0.62 + dado(k, -0.08, 0.08), (k - 3) * -0.10, 0)) * Basis.from_scale(Vector3(3.4, 2.7, 3.4)), Vector3((k - 3) * 0.80, 2.15, -1.25 + 0.10 * absf(k - 3.0)))},
		{"m": "corpo", "f": "laje", "n": 21, "de": 0.09, "atraso": 0.006, "entra": 0.12, "ate": 5.3, "sai": 0.5, "salto": 2.4, "rugoso": 0.95, "silhueta": 0.12, "chao": true, "cor": TERRA,
			"em": func(k: int) -> Transform3D: return em(Vector3((k / 3 - 3) * 0.80 + dado(k, -0.25, 0.25), 0.02, 0.25 + dado(k, -0.35, 0.35, 2.0)), V * dado(k, 0.3, 0.6), k * 2.1, 0.4)},
		{"m": "fumo", "de": 0.1, "raio": 2.2, "alfa": 0.55, "tom": PO, "v": Vector2(1, 4)}, {"m": "lascas", "de": 0.1, "raio": 2.2, "v": Vector2(3, 8), "brasa": 0.0},
		{"m": "faiscas", "de": 0.12, "raio": 2.0, "pos": Vector3(0, 0.4, 0), "v": Vector2(3, 8), "tom": Color(1.0, 0.75, 0.4)}, choque(0.12, 3.6, 0.4, {"cor": TERRA}),
	]


static func arranque_da_porta_norte(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "lanca", "n": 1, "entra": 0.06, "ate": 0.42, "sai": 0.25, "claro": 0.8, "cor": ACO, "em": func(_k: int) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(7.0, 3.4, 7.0)), Vector3(0, 1.1, -2.6)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -9.0 * sobe(t, 0.04, 0.44)))},
		{"m": "energia", "f": "petala", "n": 14, "entra": 0.08, "ate": 0.42, "sai": 0.25, "claro": 0.35, "come": 0.42, "corre": Vector2(0, 3.0), "cor": ACO,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.BACK, TAU * k / 14.0) * Basis(Vector3.RIGHT, 0.95) * Basis.from_scale(Vector3(0.9, dado(k, 1.6, 2.8), 0.9)), Vector3(0, 1.1, -1.9)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, t * 5.0), Vector3.ZERO).translated(Vector3(0, 0, -9.0 * sobe(t, 0.04, 0.44)))},
		{"m": "corpo", "f": "laje", "n": 24, "de": 0.08, "atraso": func(k: int) -> float: return (k / 2) * 0.03, "entra": 0.1, "ate": 1.0, "sai": 0.5, "salto": 2.4, "rugoso": 0.95, "silhueta": 0.1, "chao": true, "cor": TERRA,
			"em": func(k: int) -> Transform3D: return em(Vector3((k % 2 * 2 - 1) * dado(k, 0.5, 0.9), 0.02, -0.7 * (k / 2) - 0.6), V * dado(k, 0.3, 0.62), k * 1.7, 0.5)},
		{"m": "fumo", "de": 0.05, "raio": 0.8, "pos": Vector3(0, 0.3, -2.0), "alfa": 0.5, "tom": PO, "v": Vector2(1, 4)}, {"m": "fumo", "de": 0.3, "raio": 1.2, "pos": Vector3(0, 0.3, -7.5), "alfa": 0.55, "tom": PO, "v": Vector2(2, 5)},
		{"m": "faiscas", "de": 0.38, "raio": 0.7, "pos": Vector3(0, 1.0, -10.5), "dir": Vector3(0, 0.3, -1), "espalha": 60.0, "v": Vector2(5, 13), "tom": Color(1.0, 0.75, 0.4)}, luz(0.36, 0.5, 2.0, {"pos": Vector3(0, 1.2, -9.5), "tom": Color(1.0, 0.8, 0.55)}),
	]


static func ultimo_turno(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "petala", "n": 12, "de": 0.1, "entra": 0.2, "ate": 0.5, "sai": 0.5, "claro": 0.4, "cor": SANGUE, "em": func(k: int) -> Transform3D: return roda(k, 12, 0.7, V * dado(k, 1.0, 2.0), 0.0, -0.3)},
		{"m": "energia", "f": "chama", "n": 9, "de": 0.35, "entra": 0.4, "ate": 8.9, "sai": 0.3, "claro": 0.25, "come": 0.45, "forca": 0.8, "corre": Vector2(0, -1.4), "cor": SANGUE, "em": func(k: int) -> Transform3D: return roda(k, 9, 0.75, V * dado(k, 0.4, 0.75), 0.0),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 0.9), Vector3.ZERO)},
		{"m": "chao", "de": 0.3, "entra": 0.5, "ate": 8.9, "sai": 0.6, "raio": 1.8, "racha": 0.7, "tapa": 0.3, "lume": 0.4, "cor": SANGUE},
		{"m": "faiscas", "de": 0.4, "ate": 8.8, "raio": 0.8, "peso": -1.0, "v": Vector2(0.4, 1.4), "quanto": 0.3, "tom": Color(1.0, 0.4, 0.2)},
		_volta(8.98, 5.0, SANGUE), _volta(9.03, 3.8, SANGUE, -1.0), choque(9.05, 6.2, 1.1, {"cor": SANGUE}),
		{"m": "lascas", "de": 9.05, "raio": 2.0, "v": Vector2(4, 10), "brasa": 0.4}, {"m": "fumo", "de": 9.06, "raio": 3.0, "alfa": 0.6, "tom": Color(0.26, 0.10, 0.09)}, luz(0.4, 8.8, 0.8, {"tom": Color(1.0, 0.35, 0.2)}), luz(9.03, 9.2, 4.0, {"tom": Color(1.0, 0.45, 0.25)}),
	]


static func bigorna(r: VfxRig3D) -> Array:
	return [
		aviso(0.66, {"runas": 0.0, "dentes": 6.0, "so_beira": 1.0, "cor": TERRA}),
		{"m": "chao", "de": 0.64, "entra": 0.12, "ate": 3.0, "sai": 1.0, "raio": 5.2, "racha": 1.0, "tapa": 0.6, "lume": 0.25, "cor": [TERRA[0], Color(0.34, 0.21, 0.14), Color(0.72, 0.46, 0.26)]},
		# placas de chão levantadas como uma bigorna partida, mais altas no fim da racha
		{"m": "corpo", "f": "laje", "n": 36, "de": 0.66, "atraso": func(k: int) -> float: return (k / 12) * 0.05, "entra": 0.13, "ate": 2.6, "sai": 0.7, "salto": 2.6, "rugoso": 0.95, "silhueta": 0.1, "chao": true, "cor": TERRA,
			"em": func(k: int) -> Transform3D: return roda(k % 12, 12, r.raio * (0.30 + 0.27 * (k / 12)) * dado(k, 0.9, 1.1), Vector3(1.0, 1.8, 1.0) * dado(k, 0.55, 0.9, 2.0) * (0.8 + 0.25 * (k / 12)), 0.05, 0.75, 0.5 * (k / 12))},
		{"m": "energia", "f": "petala", "n": 14, "de": 0.65, "entra": 0.07, "ate": 0.7, "sai": 0.3, "claro": 0.55, "come": 0.55, "ponta": 0.35, "cor": [TERRA[0], Color(0.72, 0.46, 0.24), Color(1.0, 0.82, 0.52)], "em": func(k: int) -> Transform3D: return roda(k, 14, 0.7 + 0.9 * (k % 2), V * dado(k, 1.1, 2.0), 0.0, -0.75)},
		choque(0.66, 6.2, 1.0, {"cor": TERRA}), {"m": "lascas", "de": 0.66, "raio": 1.6, "v": Vector2(6, 13), "brasa": 0.15}, {"m": "faiscas", "de": 0.66, "raio": 0.8, "v": Vector2(6, 14), "tom": Color(1.0, 0.72, 0.36)},
		{"m": "fumo", "de": 0.68, "raio": 3.0, "alfa": 0.7, "tom": PO, "v": Vector2(2, 6)}, luz(0.65, 0.8, 3.0, {"tom": Color(1.0, 0.75, 0.45)}),
	]


static func brasa_no_ferro(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "chama", "n": 11, "de": 0.1, "entra": 0.14, "ate": 0.5, "sai": 0.45, "claro": 0.6, "corre": Vector2(0, -2.6), "salto": 2.0, "em": func(k: int) -> Transform3D: return roda(k, 11, 0.95, V * dado(k, 1.0, 1.9), 0.0, -0.25)},
		{"m": "energia", "f": "helice", "n": 2, "de": 0.15, "entra": 0.2, "ate": 0.55, "sai": 0.4, "come": 0.45, "corre": Vector2(-3.0, 0), "em": func(k: int) -> Transform3D: return em(Vector3(0, 0.3, 0), Vector3(1.3, 1.9, 1.3), PI * k), "anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 9.0), Vector3.ZERO)},
		{"m": "faiscas", "de": 0.25, "raio": 0.6, "pos": Vector3(0, 1.2, 0), "v": Vector2(5, 12)}, {"m": "lascas", "de": 0.28, "raio": 0.6, "v": Vector2(3, 8), "brasa": 1.0},
		# o que fica: fagulhas a cair do ferro enquanto dura
		{"m": "faiscas", "de": 0.6, "ate": 11.8, "raio": 0.7, "pos": Vector3(0.3, 1.2, -0.3), "v": Vector2(0.4, 2.0), "quanto": 0.4},
		choque(0.28, 3.2, 0.7), {"m": "chao", "de": 0.28, "entra": 0.2, "ate": 1.6, "sai": 0.8, "raio": 2.8, "racha": 0.7, "tapa": 0.4, "lume": 0.8}, luz(0.2, 0.55, 3.4), luz(0.6, 11.8, 0.9, {"alcance": 5.0}),
	]


static func arremesso_do_malho(_r: VfxRig3D) -> Array:
	var lugar := func(t: float) -> Vector3:
		if t < 0.6:
			return Vector3(0, 1.1, -0.8 - 13.2 * clampf((t - 0.03) / 0.57, 0.0, 1.0))
		return Vector3(0.5 * sin(clampf((t - 0.6) / 0.52, 0.0, 1.0) * PI), 1.1, -14.0 + 13.4 * sobe(t, 0.6, 1.12))
	return [
		{"m": "corpo", "f": "malho", "n": 1, "entra": 0.04, "ate": 1.12, "sai": 0.05, "metal": 0.8, "rugoso": 0.35, "silhueta": 0.2, "cor": [Color(0.12, 0.10, 0.14), Color(0.44, 0.42, 0.46), Color(1.0, 0.92, 0.78)], "em": func(_k: int) -> Transform3D: return em(Vector3.ZERO, V * 1.35),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -t * 21.0), lugar.call(t))},
		# o rasto redondo de um malho a girar
		{"m": "energia", "f": "crescente", "n": 2, "entra": 0.06, "ate": 1.08, "sai": 0.1, "claro": 0.4, "come": 0.42, "forca": 0.8, "cor": ACO, "em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * k) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(1.6, 1.0, 1.6)), Vector3.ZERO),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -t * 21.0), lugar.call(t))},
		{"m": "corpo", "f": "laje", "n": 26, "de": 0.06, "atraso": func(k: int) -> float: return (k / 2) * 0.042, "entra": 0.1, "ate": 1.0, "sai": 0.5, "salto": 2.2, "rugoso": 0.95, "silhueta": 0.1, "chao": true, "cor": TERRA,
			"em": func(k: int) -> Transform3D: return em(Vector3((k % 2 * 2 - 1) * dado(k, 0.35, 0.75), 0.0, -1.0 * (k / 2) - 1.2), V * dado(k, 0.22, 0.48), k * 1.7, 0.5)},
		{"m": "fumo", "de": 0.1, "raio": 0.8, "pos": Vector3(0, 0.3, -3.0), "alfa": 0.4, "tom": PO}, {"m": "fumo", "de": 0.56, "raio": 1.0, "pos": Vector3(0, 0.5, -14.0), "alfa": 0.55, "tom": PO, "v": Vector2(2, 5)},
		{"m": "faiscas", "de": 0.58, "raio": 0.4, "pos": Vector3(0, 1.0, -14.0), "v": Vector2(4, 11), "tom": Color(1.0, 0.75, 0.4)},
	]


static func couraca_quente(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "petala", "n": 14, "de": 0.12, "entra": 0.14, "ate": 0.45, "sai": 0.45, "claro": 0.6, "ponta": 0.25, "em": func(k: int) -> Transform3D: return roda(k, 14, 0.6, V * dado(k, 1.3, 2.4), 0.1, -0.7)},
		# língua a língua, a volta do corpo inteira
		{"m": "energia", "f": "chama", "n": 14, "de": 0.3, "atraso": 0.03, "entra": 0.35, "ate": 8.3, "sai": 0.5, "claro": 0.4, "come": 0.42, "corre": Vector2(0, -2.0), "em": func(k: int) -> Transform3D: return roda(k, 14, 1.0 + 0.35 * (k % 2), V * dado(k, 0.7, 1.35), 0.0, -0.1),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 1.3), Vector3.ZERO)},
		{"m": "chao", "de": 0.3, "entra": 0.5, "ate": 8.3, "sai": 0.8, "raio": 2.8, "racha": 0.8, "tapa": 0.45, "lume": 0.8},
		{"m": "faiscas", "de": 0.4, "ate": 8.2, "raio": 1.3, "peso": -0.8, "v": Vector2(0.6, 2.2), "quanto": 0.5}, {"m": "fumo", "de": 0.3, "raio": 1.4, "alfa": 0.4}, choque(0.32, 3.2, 0.8), luz(0.3, 8.3, 1.8),
	]


# ---------- Habilidades de assinatura de quem conjura: água do paul e lume da Sé ----------

const HABITO: Array[Color] = [Color(0.07, 0.045, 0.06), Color(0.19, 0.125, 0.115), Color(0.52, 0.30, 0.17)]


static func salto_da_garca(r: VfxRig3D) -> Array:
	return [
		aviso(0.6, {"runas": 0.0, "dentes": 3.0, "so_beira": 1.0}),
		# duas asas de água que se fecham sobre o alvo quando ela cai
		{"m": "energia", "f": "asa", "n": 2, "de": 0.06, "entra": 0.2, "ate": 0.58, "sai": 0.3, "claro": 0.45, "come": 0.4, "ponta": 0.25, "corre": Vector2(0.6, -1.4),
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI * k) * Basis.from_scale(Vector3(2.7, 2.7, 2.7)), Vector3(0.25 - 0.5 * k, 0, 0)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(1.0, 1.0 - 0.45 * sobe(t, 0.35, 0.6), 1.0)), Vector3(0, 2.6 * (1.0 - sobe(t, 0.3, 0.6)) + 0.3, 0))},
		{"m": "corpo", "f": "lanca", "n": 1, "de": 0.34, "entra": 0.1, "ate": 1.3, "sai": 0.4, "salto": 1.5, "miolo": 0.35, "rugoso": 0.12, "silhueta": 0.8, "em": func(_k: int) -> Transform3D: return em(Vector3.ZERO, Vector3(3.6, 3.2, 3.6)),
			"anda": func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * 3.0), Vector3(0, 4.2 * (1.0 - sobe(t, 0.36, 0.6)), 0))},
		{"m": "energia", "f": "petala", "n": 18, "de": 0.59, "entra": 0.08, "ate": 0.72, "sai": 0.4, "claro": 0.5, "ponta": 0.3, "salto": 1.8, "em": func(k: int) -> Transform3D: return roda(k, 18, 0.5 + 0.7 * (k % 2), V * dado(k, 1.2, 2.5), 0.0, -0.65)},
		{"m": "corpo", "f": "gota", "n": 14, "de": 0.6, "entra": 0.1, "ate": 0.75, "sai": 0.35, "voa": Vector3(0, 3.0, 0), "cai": 9.0, "rugoso": 0.1, "miolo": 0.3, "em": func(k: int) -> Transform3D: return roda(k, 14, dado(k, 0.7, 2.4), V * dado(k, 0.25, 0.5), 0.4)},
		{"m": "chao", "de": 0.58, "entra": 0.2, "ate": 1.4, "sai": 0.7, "raio": r.raio, "racha": 0.2, "tapa": 0.5, "lume": 0.25},
		choque(0.6, r.raio * 1.25, 0.8), {"m": "faiscas", "de": 0.58, "raio": 1.2, "v": Vector2(4, 10), "pos": Vector3(0, 0.3, 0)}, luz(0.55, 0.8, 2.4),
	]


static func rio_de_lancas(_r: VfxRig3D) -> Array:
	var l := []
	for m in 3: # cada maré: uma crista e as lanças que ela traz
		var de_t := 0.05 + 0.30 * m
		var meia := 1.5 + 0.3 * m
		var corre := func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.6 - 12.4 * clampf((t - de_t) / 0.62, 0.0, 1.0)))
		l.append({"m": "energia", "f": "onda", "n": 1, "de": de_t, "entra": 0.1, "ate": de_t + 0.56, "sai": 0.24, "claro": 0.35, "come": 0.42, "corre": Vector2(0.0, 1.8), "em": func(_k: int) -> Transform3D: return em(Vector3.ZERO, Vector3(meia, 1.45 + 0.3 * m, 1.6)), "anda": corre})
		l.append({"m": "corpo", "f": "lanca", "n": 5 + m, "de": de_t, "atraso": 0.012, "entra": 0.08, "ate": de_t + 0.60, "sai": 0.2, "miolo": 0.4, "rugoso": 0.1, "silhueta": 0.8,
			"em": func(k: int) -> Transform3D:
				var x := (k - (4 + m) * 0.5) * (meia * 1.7 / (4 + m))
				return Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.10) * Basis.from_scale(Vector3(3.3, dado(k + m, 1.9, 2.5), 3.3)), Vector3(x, dado(k, 0.7, 1.7, 2.0), -1.7 + absf(x) * 0.45)), "anda": corre})
		l.append({"m": "faiscas", "de": de_t + 0.5, "raio": meia, "pos": Vector3(0, 0.7, -12.6), "dir": Vector3(0, 0.6, -1), "espalha": 50.0, "v": Vector2(3, 9), "quanto": 0.6})
	l.append({"m": "energia", "f": "petala", "n": 14, "de": 1.22, "entra": 0.08, "ate": 1.34, "sai": 0.4, "claro": 0.5, "ponta": 0.3, "em": func(k: int) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -13.0)) * roda(k, 14, 0.8, V * dado(k, 1.3, 2.6), 0.0, -0.6)})
	l.append(luz(0.05, 1.3, 1.8, {"pos": Vector3(0, 1.3, -5.0), "alcance": 9.0}))
	return l


static func procissao(_r: VfxRig3D) -> Array:
	# frades de hábito, dois a dois, de vela na mão: o corpo é sombra quente, só o lume brilha
	var anda := func(t: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, -12.6 * clampf((t - 0.3) / 2.3, 0.0, 1.0)))
	var lugar := func(k: int) -> Vector3: return Vector3((k % 2 * 2 - 1) * (0.62 + 0.18 * (k / 2)), 0.0, -1.3 + 1.15 * (k / 2))
	var passo := func(k: int) -> float: return dado(k, -0.06, 0.06)
	return [
		{"m": "corpo", "f": "sino", "n": 8, "de": 0.12, "atraso": 0.05, "entra": 0.28, "ate": 2.5, "solta": 0.05, "sai": 0.45, "silhueta": 0.55, "rugoso": 0.9, "ondula": 0.03, "cor": HABITO,
			"em": func(k: int) -> Transform3D: return em(lugar.call(k), Vector3(0.66, 1.28, 0.66), passo.call(k), 0.06), "anda": anda},
		{"m": "corpo", "f": "gota", "n": 8, "de": 0.14, "atraso": 0.05, "entra": 0.28, "ate": 2.5, "solta": 0.05, "sai": 0.4, "silhueta": 0.6, "rugoso": 0.9, "cor": HABITO,
			"em": func(k: int) -> Transform3D: return em((lugar.call(k) as Vector3) + Vector3(0, 1.52, -0.10), Vector3(0.62, 0.60, 0.70), 0.0, PI - 0.5), "anda": anda},
		{"m": "energia", "f": "chama", "n": 8, "de": 0.2, "atraso": 0.05, "entra": 0.2, "ate": 2.55, "solta": 0.05, "sai": 0.35, "claro": 0.55, "corre": Vector2(0, -2.2), "salto": 1.6,
			"em": func(k: int) -> Transform3D: return em((lugar.call(k) as Vector3) + Vector3(0, 1.02, -0.62), V * dado(k, 0.42, 0.56), k * 1.3), "anda": anda},
		# o chão que eles pisam fica aceso
		{"m": "energia", "f": "chama", "n": 20, "de": 0.4, "atraso": func(k: int) -> float: return (k / 2) * 0.2, "entra": 0.14, "ate": 0.9, "solta": 0.2, "sai": 0.5, "claro": 0.35, "come": 0.45, "corre": Vector2(0, -2.0),
			"em": func(k: int) -> Transform3D: return em(Vector3((k % 2 * 2 - 1) * dado(k, 0.3, 1.3), 0.0, -1.6 - 1.15 * (k / 2)), V * dado(k, 0.35, 0.75, 2.0), k * 2.0)},
		{"m": "faiscas", "de": 0.4, "ate": 2.5, "raio": 1.2, "peso": -0.9, "v": Vector2(0.4, 1.8), "quanto": 0.5, "pos": Vector3(0, 0.6, -5.0)}, luz(0.25, 2.5, 2.2, {"pos": Vector3(0, 1.6, -4.5), "alcance": 9.0}),
	]


static func ultima_vela(r: VfxRig3D) -> Array:
	var quando := func(k: int) -> float: return 1.2 * k / 7.0
	var onde := func(k: int) -> Vector3: return PowersRegistry.espalha(k, 7, 4.2)
	return [
		aviso(0.75, {"runas": 9.0, "ate": 4.2, "so_beira": 1.0}),
		# cada círio: coluna que cai, coto de cera que fica e a chama em cima
		{"m": "energia", "f": "coluna", "n": 7, "de": 0.66, "atraso": quando, "entra": 0.08, "ate": 0.80, "solta": quando, "sai": 0.32, "claro": 0.6, "come": 0.4, "corre": Vector2(0, 3.0), "em": func(k: int) -> Transform3D: return em(onde.call(k), Vector3(0.62, 6.0, 0.62))},
		{"m": "corpo", "f": "coluna", "n": 7, "de": 0.74, "atraso": quando, "entra": 0.12, "ate": 4.1, "sai": 0.5, "salto": 1.7, "rugoso": 0.6, "silhueta": 0.2, "chao": true, "cor": [Color(0.42, 0.28, 0.22), Color(0.90, 0.78, 0.58), Color(1.0, 0.95, 0.80)],
			"em": func(k: int) -> Transform3D: return em(onde.call(k), Vector3(0.24, dado(k, 0.8, 1.5), 0.24))},
		{"m": "energia", "f": "chama", "n": 7, "de": 0.78, "atraso": quando, "entra": 0.12, "ate": 4.1, "sai": 0.4, "claro": 0.6, "corre": Vector2(0, -2.4), "salto": 1.8, "em": func(k: int) -> Transform3D: return em((onde.call(k) as Vector3) + Vector3(0, dado(k, 0.8, 1.5), 0), V * dado(k, 0.7, 1.05, 2.0), k * 1.1)},
		{"m": "energia", "f": "petala", "n": 28, "de": 0.76, "atraso": func(k: int) -> float: return 1.2 * (k / 4) / 7.0, "entra": 0.08, "ate": 0.86, "solta": func(k: int) -> float: return 1.2 * (k / 4) / 7.0, "sai": 0.35, "claro": 0.45, "ponta": 0.3,
			"em": func(k: int) -> Transform3D: return Transform3D(Basis.IDENTITY, onde.call(k / 4)) * roda(k % 4, 4, 0.45, V * dado(k, 0.8, 1.4), 0.0, -0.8)},
		{"m": "chao", "de": 0.8, "entra": 1.2, "ate": 4.2, "sai": 0.8, "raio": r.raio, "racha": 0.45, "tapa": 0.35, "lume": 0.55},
		{"m": "faiscas", "de": 0.9, "ate": 4.1, "raio": 3.6, "peso": -1.0, "v": Vector2(0.4, 1.8), "quanto": 0.6}, luz(0.7, 4.2, 2.6, {"alcance": 9.0}),
	]


# ---------- Consumíveis ----------

static func punhado_de_sal(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "petala", "n": 13, "entra": 0.08, "ate": 0.18, "sai": 0.4, "claro": 0.55, "come": 0.55, "ponta": 0.2, "voa": Vector3(0, 0, -5.0), "trava": 3.0, "cor": [Color(0.42, 0.40, 0.46), Color(0.82, 0.80, 0.80), Color(1.0, 0.99, 0.95)],
			"em": func(k: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, (6 - k) * 0.10) * Basis(Vector3.RIGHT, -PI * 0.5 + dado(k, 0.0, 0.4)) * Basis.from_scale(Vector3(1.1, dado(k, 1.6, 3.0), 1.1)), Vector3(0, 1.2, -0.5))},
		{"m": "fumo", "de": 0.03, "raio": 0.5, "pos": Vector3(0, 1.2, -1.0), "dir": Vector3(0, 0.05, -1), "espalha": 36.0, "v": Vector2(5, 11), "alfa": 0.75, "tom": Color(0.80, 0.78, 0.76)},
		{"m": "lascas", "de": 0.03, "raio": 0.3, "pos": Vector3(0, 1.2, -0.8), "dir": Vector3(0, 0.2, -1), "espalha": 34.0, "v": Vector2(7, 14), "brasa": 0.0, "tom": Color(0.92, 0.91, 0.88)},
	]


static func rede_de_chumbos(r: VfxRig3D) -> Array:
	return [
		aviso(0.45, {"runas": 0.0, "so_beira": 1.0, "cor": TERRA}),
		{"m": "corpo", "f": "rede", "n": 1, "entra": 0.12, "ate": 3.75, "sai": 0.45, "cresce": Vector3(0.35, 0.35, 0.35), "salto": 1.1, "rugoso": 0.95, "silhueta": 0.35, "cor": [Color(0.16, 0.11, 0.09), Color(0.62, 0.46, 0.28), Color(1.0, 0.86, 0.58)], "em": func(_k: int) -> Transform3D: return em(Vector3.ZERO, Vector3(3.0, 2.6, 3.0)),
			"anda": func(t: float) -> Transform3D:
				var c := sobe(t, 0.05, 0.45)
				return Transform3D(Basis(Vector3.UP, (1.0 - c) * 2.4) * Basis.from_scale(Vector3(0.45 + 0.55 * c, 1.0 - 0.15 * sobe(t, 0.45, 0.6) + 0.03 * sin(t * 17.0) * sobe(t, 0.5, 0.8), 0.45 + 0.55 * c)), Vector3(0, 1.2 * (1.0 - c) + 2.4 * sin(c * PI), r.longe * (1.0 - c)))},
		choque(0.45, 3.6, 0.4, {"cor": TERRA}), {"m": "fumo", "de": 0.45, "raio": 2.4, "alfa": 0.5, "tom": PO, "v": Vector2(1, 4)}, {"m": "lascas", "de": 0.45, "raio": 2.6, "v": Vector2(2, 6), "brasa": 0.0},
	]


static func vaso_de_azeite(r: VfxRig3D) -> Array:
	return [
		aviso(0.45, {"runas": 0.0, "so_beira": 1.0}),
		{"m": "corpo", "f": "vaso", "n": 1, "entra": 0.05, "ate": 0.42, "sai": 0.04, "rugoso": 0.6, "silhueta": 0.3, "cor": [Color(0.20, 0.08, 0.06), Color(0.68, 0.32, 0.16), Color(1.0, 0.76, 0.42)], "em": func(_k: int) -> Transform3D: return em(Vector3(0, -0.45, 0), V),
			"anda": func(t: float) -> Transform3D:
				var c := clampf(t / 0.45, 0.0, 1.0)
				return Transform3D(Basis(Vector3.RIGHT, -t * 15.0), Vector3(0, 1.4 * (1.0 - c) + 2.6 * sin(c * PI) + 0.3, r.longe * (1.0 - c)))},
		{"m": "corpo", "f": "cristal_b", "n": 9, "de": 0.45, "entra": 0.05, "ate": 0.7, "sai": 0.5, "cai": 9.0, "rugoso": 0.7, "silhueta": 0.1, "cor": [Color(0.20, 0.08, 0.06), Color(0.68, 0.32, 0.16), Color(1.0, 0.76, 0.42)], "em": func(k: int) -> Transform3D: return roda(k, 9, dado(k, 0.3, 1.1), V * dado(k, 0.14, 0.3), 0.3, 1.1)},
		{"m": "energia", "f": "petala", "n": 15, "de": 0.45, "entra": 0.09, "ate": 0.62, "sai": 0.35, "claro": 0.6, "ponta": 0.3, "em": func(k: int) -> Transform3D: return roda(k, 15, 0.5, V * dado(k, 1.5, 2.8), 0.0, -0.8)},
		{"m": "chao", "de": 0.45, "entra": 0.3, "ate": 5.0, "sai": 0.9, "raio": 3.4, "racha": 0.35, "onda": 0.4, "tapa": 0.85, "lume": 0.7},
		{"m": "energia", "f": "chama", "n": 26, "de": 0.5, "atraso": 0.014, "entra": 0.25, "ate": 4.7, "solta": 0.02, "sai": 0.5, "claro": 0.35, "come": 0.4, "corre": Vector2(0, -2.2), "chao": true,
			"em": func(k: int) -> Transform3D: return roda(k, 26, 2.8 * sqrt(dado(k, 0.02, 1.0, 5.0)), V * dado(k, 0.7, 1.6), 0.0)},
		choque(0.45, 4.0, 0.8), {"m": "faiscas", "de": 0.45, "raio": 0.8, "v": Vector2(4, 11)}, {"m": "faiscas", "de": 0.8, "ate": 4.6, "raio": 2.4, "peso": -0.8, "v": Vector2(0.6, 2.4), "quanto": 0.5}, {"m": "fumo", "de": 0.6, "raio": 2.4, "alfa": 0.55}, luz(0.44, 0.7, 4.0), luz(0.7, 4.7, 1.8),
	]


# ---------- Soltas ----------

## Um barril de breu que rebenta: bola de fogo que sobe em cogumelo, aduelas a voar e o breu a arder no chão.
static func estoiro_de_breu(_r: VfxRig3D) -> Array:
	return [
		{"m": "energia", "f": "bola", "n": 5, "entra": 0.09, "atraso": 0.025, "ate": 0.16, "solta": 0.04, "sai": 0.42, "claro": 0.6, "come": 0.34, "corre": Vector2(0.2, -1.8), "escala": Vector2(1.6, 1.2), "salto": 1.5, "voa": Vector3(0, 2.6, 0), "trava": 2.0,
			"em": func(k: int) -> Transform3D: return roda(k, 4, 0.0 if k == 4 else 0.95, V * (1.5 if k == 4 else dado(k, 0.8, 1.15)), 1.9 if k == 4 else 0.9)},
		{"m": "energia", "f": "petala", "n": 20, "entra": 0.07, "ate": 0.14, "sai": 0.34, "claro": 0.75, "ponta": 0.3, "come": 0.5, "salto": 2.2, "em": func(k: int) -> Transform3D: return roda(k, 20, 0.5 + 0.5 * (k % 2), V * dado(k, 1.8, 3.3), 0.1, -0.95 + 0.5 * (k % 2))},
		{"m": "chao", "entra": 0.2, "ate": 1.5, "sai": 0.6, "raio": 3.6, "racha": 0.4, "onda": 0.4, "tapa": 0.8, "lume": 0.8},
		{"m": "energia", "f": "chama", "n": 16, "de": 0.12, "atraso": 0.012, "entra": 0.2, "ate": 1.3, "solta": 0.02, "sai": 0.4, "claro": 0.35, "come": 0.4, "corre": Vector2(0, -2.2), "chao": true, "em": func(k: int) -> Transform3D: return roda(k, 16, dado(k, 0.6, 2.8), V * dado(k, 0.6, 1.3), 0.0)},
		choque(0.02, 5.0, 1.0), {"m": "lascas", "raio": 0.6, "pos": Vector3(0, 0.6, 0), "v": Vector2(6, 14), "brasa": 0.9}, {"m": "faiscas", "raio": 0.6, "pos": Vector3(0, 0.8, 0), "v": Vector2(6, 15)},
		{"m": "fumo", "de": 0.1, "raio": 1.8, "pos": Vector3(0, 1.4, 0), "alfa": 0.8, "tom": Color(0.10, 0.07, 0.09), "v": Vector2(1, 4)}, luz(0.0, 0.22, 7.0, {"alcance": 13.0}), luz(0.22, 1.4, 1.6),
	]

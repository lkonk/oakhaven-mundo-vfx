class_name ObjetosQuest
extends RefCounted
## As coisas pequenas que as histórias, os colégios e as masmorras pedem para tocar. Pivô no chão, ao centro.

static var _feitas := {}
static var _luzes := {}


static func solta() -> void:
	_feitas.clear()
	_luzes.clear()


## Material que brilha: cristais, runas, olhos.
static func luz(cor: Color, forca := 1.6) -> StandardMaterial3D:
	var k := "%s%.1f" % [cor.to_html(), forca]
	if not _luzes.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor * 0.5
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = forca
		m.roughness = 0.4
		_luzes[k] = m
	return _luzes[k]


static func da(nome: String) -> ArrayMesh:
	if not _feitas.has(nome):
		_feitas[nome] = _faz(nome)
	return _feitas[nome]


static func _gema(st: SurfaceTool, c: Vector3, r: float, alto: float) -> void:
	for i in 6:
		var u := Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 6.0)
		var v := Vector3(r, 0, 0).rotated(Vector3.UP, TAU * (i + 1) / 6.0)
		for t: Array in [[Vector3(0, -alto * 0.4, 0), u, v], [Vector3(0, alto, 0), v, u]]:
			for q: Vector3 in t:
				st.add_vertex(c + q)


static func _faz(nome: String) -> ArrayMesh:
	var a := PecasCalcada._st()
	var b := PecasCalcada._st()
	var c := PecasCalcada._st()
	var ferro := PecasCalcada.ferro()
	var pedra := PecasCalcada.pedra()
	var bronze := PecasCalcada.bronze()
	var madeira := PecasCalcada.madeira()
	match nome:
		"chave", "alianca":
			PecasCalcada.tubo(a, Vector3(0, 0, 0), Vector3(0, 0.75, 0), 0.30, 0.24, 8)
			PecasCalcada.cx(a, Vector3(0, 0.80, 0), Vector3(0.62, 0.1, 0.62))
			PecasCalcada.tubo(b, Vector3(-0.2, 0.90, 0), Vector3(0.12, 0.90, 0), 0.022, 0.022, 6)
			PecasCalcada.roda_em(b, Vector3(0.19, 0.88, 0), [[0.05, 0.0], [0.09, 0.02], [0.05, 0.04]])
			PecasCalcada.cx(b, Vector3(-0.17, 0.90, 0.05), Vector3(0.03, 0.03, 0.09))
			return PecasCalcada._fecha([a, pedra, b, bronze])
		"ovo":
			for i in 9:
				var t := TAU * i / 9.0
				PecasCalcada.cx(a, Vector3(cos(t) * 0.42, 0.10, sin(t) * 0.42), Vector3(0.36, 0.2, 0.2), Vector3(0, -t, 0))
			PecasCalcada.roda_em(b, Vector3(0, 0.05, 0), [[0.0, 0.0], [0.17, 0.08], [0.23, 0.24], [0.17, 0.44], [0.0, 0.58]], 12)
			return PecasCalcada._fecha([a, pedra, b, PecasCalcada.pano(Color(0.42, 0.30, 0.50))])
		"grampo":
			PecasCalcada.cx(a, Vector3(0, 0.18, 0), Vector3(0.9, 0.36, 0.9))
			PecasCalcada.tubo(b, Vector3(-0.22, 0.3, 0), Vector3(-0.22, 0.8, 0), 0.055, 0.055, 7)
			PecasCalcada.tubo(b, Vector3(0.22, 0.3, 0), Vector3(0.22, 0.8, 0), 0.055, 0.055, 7)
			PecasCalcada.tubo(b, Vector3(-0.26, 0.8, 0), Vector3(0.26, 0.8, 0), 0.06, 0.06, 7)
			for i in 6:
				PecasCalcada.cx(b, Vector3(0, 0.62 + 0.13 * i, 0.12 * i), Vector3(0.14, 0.05, 0.16), Vector3(0.5, 0, PI * 0.5 * (i % 2)))
			return PecasCalcada._fecha([a, pedra, b, ferro])
		"lume", "lente", "vidro":
			var cor: Color = {"lume": Color(0.35, 0.65, 1.0), "lente": Color(0.95, 0.92, 0.7), "vidro": Color(0.5, 0.95, 0.85)}[nome]
			for i in 5:
				PecasCalcada.cx(a, Vector3(cos(i * 1.4) * 0.28, 0.08, sin(i * 1.4) * 0.28), Vector3(0.3, 0.18, 0.24), Vector3(0.2 * i, i, 0))
			_gema(b, Vector3(0, 0.34, 0), 0.15, 0.42)
			_gema(b, Vector3(0.19, 0.2, 0.06), 0.09, 0.24)
			return PecasCalcada._fecha([a, pedra, b, luz(cor)])
		"runa", "laje", "ardosia", "molde":
			PecasCalcada.cx(a, Vector3(0, 0.62, 0), Vector3(0.72, 1.24, 0.2), Vector3(-0.08, 0, 0))
			for q: Array in [[-0.12, 0.95, 0.5], [0.1, 0.8, -0.6], [-0.05, 0.62, 0.2], [0.12, 0.45, 0.8]]:
				PecasCalcada.cx(b, Vector3(q[0], q[1], 0.115 - (0.62 - q[1]) * 0.08), Vector3(0.26, 0.035, 0.02), Vector3(-0.08, 0, q[2]))
			return PecasCalcada._fecha([a, pedra, b, luz(Color(1.0, 0.72, 0.38) if nome != "runa" else Color(0.5, 0.85, 1.0))])
		"sinal":
			for i in 3:
				var t := TAU * i / 3.0
				PecasCalcada.tubo(a, Vector3(cos(t) * 0.5, 0, sin(t) * 0.5), Vector3(cos(t) * 0.16, 1.15, sin(t) * 0.16), 0.04, 0.035, 6)
			PecasCalcada.roda_em(b, Vector3(0, 1.1, 0), [[0.0, 0.0], [0.26, 0.04], [0.36, 0.26], [0.32, 0.26], [0.0, 0.14]], 10)
			for i in 5:
				PecasCalcada.tubo(c, Vector3(cos(i * 1.3) * 0.18, 1.2, sin(i * 1.3) * 0.18), Vector3(-cos(i * 1.3) * 0.12, 1.42, -sin(i * 1.3) * 0.12), 0.045, 0.04, 5)
			return PecasCalcada._fecha([a, madeira, b, ferro, c, madeira])
		"estandarte":
			PecasCalcada.tubo(a, Vector3(-0.8, 0.08, 0.3), Vector3(1.0, 0.5, -0.2), 0.03, 0.03, 6)
			PecasCalcada.cx(b, Vector3(0.45, 0.22, 0.12), Vector3(0.9, 0.02, 0.8), Vector3(0.25, 0.2, 0.22))
			return PecasCalcada._fecha([a, madeira, b, PecasCalcada.pano(Color(0.55, 0.10, 0.08))])
		"alavanca", "comporta":
			PecasCalcada.cx(a, Vector3(0, 0.35, 0), Vector3(0.5, 0.7, 0.36))
			PecasCalcada.tubo(b, Vector3(0, 0.62, 0), Vector3(0.45, 1.35, 0), 0.035, 0.03, 6)
			PecasCalcada.tubo(b, Vector3(0, 0.62, -0.24), Vector3(0, 0.62, 0.24), 0.08, 0.08, 8)
			return PecasCalcada._fecha([a, madeira, b, ferro])
		"raiz":
			for i in 6:
				var t := TAU * i / 6.0
				PecasCalcada.tubo(a, Vector3(cos(t) * 0.95, -0.1, sin(t) * 0.95), Vector3(cos(t + 0.5) * 0.18, 0.7, sin(t + 0.5) * 0.18), 0.12, 0.07, 6)
			_gema(b, Vector3(0, 0.6, 0), 0.12, 0.4)
			return PecasCalcada._fecha([a, madeira, b, luz(Color(1.0, 0.62, 0.2))])
		"carta", "fita", "sapato", "apito", "pista":
			PecasCalcada.cx(a, Vector3(0, 0.16, 0), Vector3(0.7, 0.32, 0.5), Vector3(0, 0.3, 0))
			match nome:
				"carta", "pista":
					PecasCalcada.cx(b, Vector3(0, 0.34, 0), Vector3(0.32, 0.015, 0.22), Vector3(0, 0.5, 0.04))
				"fita":
					PecasCalcada.tubo(c, Vector3(0.1, 0, 0), Vector3(0.0, 1.7, 0), 0.022, 0.02, 6)
					PecasCalcada.cx(b, Vector3(0.12, 1.25, 0), Vector3(0.28, 0.05, 0.02), Vector3(0, 0, -0.5))
					PecasCalcada.cx(b, Vector3(0.1, 1.12, 0.02), Vector3(0.05, 0.34, 0.02), Vector3(0, 0, 0.2))
					return PecasCalcada._fecha([a, pedra, b, PecasCalcada.pano(Color(0.62, 0.08, 0.06)), c, madeira])
				_:
					PecasCalcada.cx(b, Vector3(0, 0.37, 0), Vector3(0.09, 0.08, 0.2), Vector3(0, 0.4, 0))
					PecasCalcada.cx(b, Vector3(0.01, 0.42, 0.05), Vector3(0.08, 0.06, 0.08), Vector3(0, 0.4, 0))
			return PecasCalcada._fecha([a, pedra, b, PecasCalcada.pano(Color(0.80, 0.72, 0.55) if nome in ["carta", "pista"] else Color(0.45, 0.22, 0.12))])
		"bigorna":
			PecasCalcada.tubo(a, Vector3(0, 0, 0), Vector3(0, 0.45, 0), 0.32, 0.28, 9)
			PecasCalcada.cx(b, Vector3(0, 0.52, 0), Vector3(0.34, 0.14, 0.24))
			PecasCalcada.cx(b, Vector3(0, 0.64, 0), Vector3(0.18, 0.14, 0.14))
			PecasCalcada.cx(b, Vector3(0.02, 0.77, 0), Vector3(0.62, 0.14, 0.24))
			PecasCalcada.tubo(b, Vector3(0.32, 0.79, 0), Vector3(0.62, 0.82, 0), 0.08, 0.02, 7)
			return PecasCalcada._fecha([a, madeira, b, ferro])
		"vara":
			PecasCalcada.tubo(a, Vector3(0, 0, 0), Vector3(0.12, 1.9, 0), 0.03, 0.022, 6)
			for i in 12:
				PecasCalcada.cx(b, Vector3(0.012 + i * 0.006, 0.7 + i * 0.07, 0.024), Vector3(0.05, 0.012, 0.012))
			return PecasCalcada._fecha([a, madeira, b, PecasCalcada.pano(Color(0.8, 0.75, 0.6))])
		"campa":
			return PecasCalcada.da("campa")
		"sino", "peso":
			var y := 1.5 if nome == "sino" else 0.0
			if nome == "sino":
				for s: float in [-0.6, 0.6]:
					PecasCalcada.tubo(a, Vector3(s, 0, 0), Vector3(s, 2.3, 0), 0.06, 0.05, 6)
				PecasCalcada.tubo(a, Vector3(-0.75, 2.3, 0), Vector3(0.75, 2.3, 0), 0.06, 0.06, 6)
			else:
				PecasCalcada.tubo(a, Vector3(0, 0.7, 0), Vector3(0, 4.6, 0), 0.025, 0.025, 5)
			PecasCalcada.roda_em(b, Vector3(0, y, 0), [[0.0, 0.0], [0.36, 0.0], [0.33, 0.08], [0.24, 0.32], [0.20, 0.55], [0.10, 0.68], [0.0, 0.70]], 12)
			return PecasCalcada._fecha([a, madeira if nome == "sino" else ferro, b, bronze])
		"olho", "olho_fechado":
			PecasCalcada.cx(a, Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.5))
			PecasCalcada.roda_em(a, Vector3(0, 1.1, 0), [[0.0, 0.0], [0.34, 0.1], [0.42, 0.36], [0.34, 0.62], [0.0, 0.74]], 12)
			if nome == "olho":
				_gema(b, Vector3(0, 1.42, 0.30), 0.2, 0.22)
				return PecasCalcada._fecha([a, pedra, b, luz(Color(1.0, 0.75, 0.25), 2.2)])
			PecasCalcada.cx(b, Vector3(0, 1.45, 0.40), Vector3(0.5, 0.04, 0.06))
			return PecasCalcada._fecha([a, pedra, b, pedra])
		"flor", "lanterna":
			if nome == "flor":
				PecasCalcada.tubo(a, Vector3.ZERO, Vector3(0.05, 0.95, 0), 0.03, 0.022, 6)
				for i in 6:
					var t := TAU * i / 6.0
					PecasCalcada.cx(b, Vector3(0.05 + cos(t) * 0.2, 1.02, sin(t) * 0.2), Vector3(0.26, 0.03, 0.15), Vector3(0, -t, 0.5))
				_gema(c, Vector3(0.05, 1.02, 0), 0.08, 0.12)
				return PecasCalcada._fecha([a, PecasCalcada.pano(Color(0.16, 0.34, 0.12)), b, PecasCalcada.pano(Color(0.78, 0.42, 0.60)), c, luz(Color(1.0, 0.85, 0.4))])
			PecasCalcada.tubo(a, Vector3.ZERO, Vector3(0, 1.7, 0), 0.05, 0.04, 6)
			PecasCalcada.tubo(a, Vector3(0, 1.65, 0), Vector3(0.4, 1.75, 0), 0.03, 0.03, 6)
			for y: float in [1.25, 1.6]:
				PecasCalcada.cx(b, Vector3(0.4, y, 0), Vector3(0.24, 0.03, 0.24))
			_gema(c, Vector3(0.4, 1.38, 0), 0.07, 0.16)
			return PecasCalcada._fecha([a, madeira, b, ferro, c, luz(Color(1.0, 0.7, 0.3))])
		"marca":
			for i in 8:
				var t := TAU * i / 8.0
				PecasCalcada.cx(a, Vector3(cos(t) * 0.7, 0.05, sin(t) * 0.7), Vector3(0.5, 0.07, 0.1), Vector3(0, -t + PI * 0.5, 0))
			return PecasCalcada._fecha([a, luz(Color(1.0, 0.78, 0.35), 2.0)])
		"cova":
			PecasCalcada.cx(a, Vector3(0, 0.05, 0), Vector3(1.1, 0.1, 2.0))
			return PecasCalcada._fecha([a, madeira])
		"boca":
			for s: float in [-1.0, 1.0]:
				PecasCalcada.cx(a, Vector3(1.05 * s, 0.95, -0.9), Vector3(0.44, 1.9, 0.5))
				PecasCalcada.cx(a, Vector3(1.05 * s, 0.2, 0.2), Vector3(0.36, 0.5, 2.3))
			PecasCalcada.cx(a, Vector3(0, 2.05, -0.9), Vector3(2.9, 0.42, 0.62))
			for i in 7:
				var t := PI * i / 6.0
				PecasCalcada.cx(a, Vector3(cos(t) * 2.1, 0.5, -1.6 - sin(t) * 1.0), Vector3(1.3, 1.5 + sin(t) * 1.4, 1.1), Vector3(0.1 * i, t, 0.15))
			PecasCalcada.cx(b, Vector3(0, 0.95, -1.1), Vector3(1.75, 1.9, 0.1))
			PecasCalcada.cx(c, Vector3(0, 2.06, -0.57), Vector3(0.7, 0.07, 0.03))
			var escuro := StandardMaterial3D.new()
			escuro.albedo_color = Color(0.012, 0.012, 0.018)
			escuro.roughness = 1.0
			return PecasCalcada._fecha([a, pedra, b, escuro, c, luz(Color(1.0, 0.75, 0.4), 2.0)])
	PecasCalcada.cx(a, Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.5))
	_gema(b, Vector3(0, 0.75, 0), 0.1, 0.25)
	return PecasCalcada._fecha([a, pedra, b, luz(Color(1.0, 0.72, 0.38))])


## A peça posta no mundo, com o lume que diz "aqui".
static func poe(pai: Node, nome: String, onde: Vector3, giro := 0.0, chama := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = da(nome)
	m.visibility_range_end = 160.0
	pai.add_child(m)
	m.global_position = onde
	m.rotation.y = giro
	if chama:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 1.0
		var lume := ShaderMaterial.new()
		lume.shader = preload("res://shaders/lume.gdshader")
		VfxForja.peca(m, q, lume, Vector3(0, maxf(m.mesh.get_aabb().end.y, 0.4) + 0.35, 0)).visibility_range_end = 70.0
	return m

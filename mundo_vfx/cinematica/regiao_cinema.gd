class_name RegiaoCinema
extends Node3D
## Uma região nova do trailer, feita por código: costa, neve, cinza ou catedral.
##   var r := RegiaoCinema.new(); add_child(r); r.monta("costa")

const BASE := preload("res://mundo_vfx/texturas/chao_lama_pedra.jpg")
const MOD := "res://mundo_vfx/modelos/%s.glb"
const NOMES := {"costa": "Costa dos Sinos", "neve": "Passo do Dorso Branco", "cinza": "Campo das Mil Lâminas", "catedral": "Catedral Soterrada"}

var qual := ""
var hora: AmbienteHora
var relevo: RelevoRegiao
var sino: Node3D
var velas: Array[OmniLight3D] = []
var clima: GPUParticles3D
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func altura(x: float, z: float) -> float:
	return relevo.altura(x, z) if relevo else 0.0


func chao(x: float, z: float) -> Vector3:
	return Vector3(x, altura(x, z), z)


func monta(nome: String) -> void:
	qual = nome
	_rng.seed = 1313
	match nome:
		"costa": _costa()
		"neve": _neve()
		"cinza": _cinza()
		"catedral": _catedral()


func _process(delta: float) -> void:
	_t += delta
	if sino:
		sino.rotation.z = sin(_t * 0.9) * 0.07
	for i in velas.size():
		velas[i].light_energy = 1.5 + 0.25 * sin(_t * 11.0 + i * 2.0) + 0.2 * sin(_t * 17.0 + i)


static func _hora(v: Dictionary) -> AmbienteHora:
	var h := AmbienteHora.new()
	for k: String in v:
		h.set(k, v[k])
	return h


func _terreno(lado: float, passo: float, valores: Dictionary) -> void:
	var c := MundoConfig.new()
	c.tamanho = lado
	c.malha = passo
	relevo = RelevoRegiao.new(c, qual)
	var t := TerrenoMundo.new()
	add_child(t)
	t.constroi(relevo)
	valores["base"] = BASE
	var m := VfxForja.mat("chao_regiao", valores)
	for f in t.get_children():
		if f is MeshInstance3D:
			f.material_override = m


func _pedra(clara: Color, escura: Color, topo := Color(0.2, 0.22, 0.12), quanto := 0.0, blocos := false) -> ShaderMaterial:
	return VfxForja.mat("rocha", {"cor_clara": clara, "cor_escura": escura, "cor_musgo": topo, "musgo": quanto, "blocos": blocos})


func _muitos(malha: Mesh, lista: Array[Transform3D], material: Material = null, sombra := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _modelo(nome: String, p: Vector3, giro := 0.0, tam := 1.0, tomba := Vector2.ZERO) -> Node3D:
	var n: Node3D = (load(MOD % nome) as PackedScene).instantiate()
	add_child(n)
	n.transform = Transform3D(Basis.from_euler(Vector3(tomba.x, giro, tomba.y)).scaled(Vector3.ONE * tam), p)
	return n


## Chuva, neve, cinza ou pó à volta da câmara.
func _ar(quantas: int, vida: float, tam: Vector2, cor: Color, v: Vector3, caixa: Vector3, risco := false, brilha := false) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.albedo_texture = VfxForja._risco() if risco else _ponto()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = brilha
	if brilha or risco:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if not risco:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 2.5
	var q := QuadMesh.new()
	q.size = tam
	q.material = m
	var g := GPUParticles3D.new()
	g.amount = quantas
	g.lifetime = vida
	g.preprocess = vida
	g.draw_pass_1 = q
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if risco:
		g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = caixa
	p.direction = v.normalized()
	p.spread = 4.0 if risco else 18.0
	p.initial_velocity_min = v.length() * 0.8
	p.initial_velocity_max = v.length() * 1.2
	p.gravity = Vector3.ZERO
	p.scale_min = 0.5
	p.scale_max = 1.5
	if not risco:
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 1.2
		p.turbulence_noise_scale = 3.0
	g.process_material = p
	add_child(g)
	clima = g


static var _tex_ponto: GradientTexture2D


static func _ponto() -> GradientTexture2D:
	if _tex_ponto == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
		_tex_ponto = GradientTexture2D.new()
		_tex_ponto.gradient = g
		_tex_ponto.fill = GradientTexture2D.FILL_RADIAL
		_tex_ponto.fill_from = Vector2(0.5, 0.5)
		_tex_ponto.fill_to = Vector2(1.0, 0.5)
		_tex_ponto.width = 32
		_tex_ponto.height = 32
	return _tex_ponto


func _bruma(p: Vector3, caixa: Vector3, quantos: int, tam: Vector2, cor: Color, densidade := 0.3, anda := Vector3(0.6, 0, 0)) -> GPUParticles3D:
	var g := VfxForja.fumo(self, quantos, 14.0, cor, tam, {"sempre": true, "explosao": 0.0, "densidade": densidade, "gravidade": 0.0, "vel": Vector2(anda.length() * 0.6, anda.length() * 1.3), "direcao": anda.normalized(), "espalha": 14.0})
	var m: ParticleProcessMaterial = g.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = caixa
	(g.draw_pass_1 as QuadMesh).material.set_shader_parameter("suave", tam.y * 0.25)
	g.preprocess = 14.0
	g.visibility_aabb = AABB(-caixa - Vector3.ONE * 30.0, caixa * 2.0 + Vector3.ONE * 60.0)
	g.position = p
	g.emitting = true
	return g


## Tubo que segue uma lista de pontos.
static func _tubos(st: SurfaceTool, l: PackedVector3Array, r0: float, r1: float, lados := 6) -> void:
	var n := l.size()
	var a: Array[PackedVector3Array] = []
	var ref := Vector3(0.13, 0.31, 0.94).normalized()
	for i in n:
		var d := (l[mini(i + 1, n - 1)] - l[maxi(i - 1, 0)]).normalized()
		var x := d.cross(ref).normalized()
		var y := d.cross(x)
		var r := lerpf(r0, r1, float(i) / (n - 1))
		var anel := PackedVector3Array()
		for k in lados:
			anel.append(l[i] + (x * cos(TAU * k / lados) + y * sin(TAU * k / lados)) * r)
		a.append(anel)
	for i in n - 1:
		for k in lados:
			var q := (k + 1) % lados
			FormasMundo._quad(st, a[i][k], a[i + 1][k], a[i + 1][q], a[i][q])


# ---------- Costa dos Sinos ----------

func _costa() -> void:
	hora = _hora({"nome": "Tempestade", "direcao_graus": Vector2(-24, 28), "luz": Color(0.62, 0.74, 0.86), "energia_luz": 1.6, "cor_astro": Color(0.8, 0.88, 0.95), "brilho_astro": 0.6, "raio_astro": 0.020,
		"topo": Color(0.055, 0.075, 0.10), "horizonte": Color(0.30, 0.38, 0.42), "nuvem": Color(0.05, 0.065, 0.085), "nuvem_luz": Color(0.50, 0.58, 0.62), "nuvens": 0.86, "estrelas": 0.0,
		"ambiente": Color(0.30, 0.39, 0.46), "energia_ambiente": 0.95, "nevoa": Color(0.21, 0.28, 0.32), "densidade_nevoa": 0.0048, "nevoa_baixa": 0.08, "vento": 2.4, "fogos": 1.4})
	_terreno(420.0, 2.0, {"manto": Color(0.17, 0.20, 0.11), "manto2": Color(0.09, 0.105, 0.065), "textura": 0.6, "pedra": Color(0.27, 0.285, 0.30), "pedra2": Color(0.075, 0.08, 0.095), "molhado": 0.5, "corte": 0.80})
	var mar := PlaneMesh.new()
	mar.size = Vector2(620, 420)
	mar.subdivide_width = 230
	mar.subdivide_depth = 170
	var ma := VfxForja.peca(self, mar, VfxForja.mat("mar", {"cor_ceu": Color(0.27, 0.34, 0.38)}), Vector3(0, MapaRelevo.NIVEL_AGUA, -150))
	ma.custom_aabb = AABB(Vector3(-320, -8, -220), Vector3(640, 16, 440))
	# a capela dos sinos, na ponta
	var y := altura(0, 2)
	_modelo("capela", Vector3(0, y - 0.6, 4), PI)
	_modelo("muralha", chao(-1.0, 22) - Vector3(0, 1.2, 0), 1.35, 0.8)
	_modelo("torre_vigia", chao(-52, 52) - Vector3(0, 1, 0), 0.4, 1.3)
	for q: Array in [[0.0, 7.0, 9.0, 16.0], [0.0, 19.0, 4.0, 14.0]]:
		var l := VfxForja.luz(self, Color(1.0, 0.62, 0.30), q[3], 0.0)
		l.position = Vector3(q[0], y + q[1], -q[2])
		l.light_energy = 5.0
	for x: float in [-3.6, 3.6]:
		var b: Node3D = preload("res://mundo_vfx/mundo/braseiro.tscn").instantiate()
		add_child(b)
		b.position = chao(x, -8.5)
		b.scale = Vector3.ONE * 1.25
	# farelhões
	var pm := _pedra(Color(0.25, 0.265, 0.28), Color(0.06, 0.065, 0.08), Color(0.10, 0.12, 0.07), 0.45)
	for i in 3:
		var l: Array[Transform3D] = []
		for k in 13:
			var x := _rng.randf_range(-150, 150)
			var z := _rng.randf_range(-85, 10)
			if absf(x) < 26.0 or (relevo.beira(x, z) > -5.0):
				continue
			var s := _rng.randf_range(3.0, 11.0)
			var alto := s * _rng.randf_range(1.6, 3.0)
			l.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))).scaled(Vector3(s, alto, s)), Vector3(x, -6.0 + alto * 0.35, z)))
		for k in 26:
			var a := _rng.randf() * TAU
			var s := _rng.randf_range(1.0, 3.6)
			l.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())).scaled(Vector3(s * 1.4, s, s)), Vector3(cos(a) * _rng.randf_range(19, 30), -4.2, -14.0 + sin(a) * _rng.randf_range(8, 16))))
		_muitos(FormasMundo.rocha(i + 31), l, pm)
	_naufragio(Vector3(-30, -4.6, -46), 0.75, Vector2(0.10, 0.36), 30.0)
	_naufragio(Vector3(44, -6.0, -78), -0.5, Vector2(-0.16, -0.30), 24.0)
	# erva só no cimo da ponta
	var tufo := FormasMundo.tufo()
	var erva: Array[Transform3D] = []
	for i in 9000:
		var p := Vector2(_rng.randf_range(-24, 24), _rng.randf_range(-22, 46))
		var h := altura(p.x, p.y)
		if h > 10.5 and relevo.normal(p.x, p.y).y > 0.82 and (Vector2(p.x, p.y - 4.0) / Vector2(5.0, 10.5)).length() > 1.0:
			var s := _rng.randf_range(0.6, 1.25)
			erva.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s * 1.3, s, s * 1.3)), Vector3(p.x, h - 0.03, p.y)))
	var me := VfxForja.mat("relva", {"cor_raiz": Color(0.035, 0.045, 0.025), "cor_ponta": Color(0.20, 0.23, 0.12), "cor_seca": Color(0.29, 0.26, 0.15), "mundo_vento": Vector4(0.9, 0, 0.42, 2.6), "brejo": Vector3(9999, 9999, 1)})
	_muitos(tufo, erva, me, false)
	# borrifo no pé da arriba
	_bruma(Vector3(0, 0.5, -24), Vector3(30, 1, 6), 40, Vector2(12, 24), Color(0.40, 0.47, 0.51), 0.14, Vector3(0.4, 1.6, 0.8))
	_bruma(Vector3(0, -1.0, -80), Vector3(150, 2, 60), 50, Vector2(18, 34), Color(0.26, 0.33, 0.37), 0.28, Vector3(2.4, 0, 0.6))
	_ar(900, 1.1, Vector2(0.018, 0.75), Color(0.55, 0.66, 0.74, 0.28), Vector3(-7, -26, 5), Vector3(17, 14, 17), true)


## Esqueleto de um navio encalhado: quilha, cavernas, tábuas e mastro partido.
func _naufragio(p: Vector3, giro: float, tomba: Vector2, comp: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var r := RandomNumberGenerator.new()
	r.seed = int(comp)
	var meia := comp * 0.5
	var boca := comp * 0.15
	var perfil := func(u: float, a: float) -> Vector3: # u ao longo, a = -1 a 1 de borda a borda
		var w := boca * pow(sin(PI * clampf(u * 0.92 + 0.05, 0.0, 1.0)), 0.55)
		var sobe := pow(absf(u - 0.5) * 2.0, 3.0) * comp * 0.08
		var q := absf(a)
		return Vector3(signf(a) * w * pow(q, 0.55), sobe + comp * 0.19 * pow(q, 2.1), (u - 0.5) * comp)
	var quilha := PackedVector3Array()
	for i in 15:
		quilha.append(perfil.call(i / 14.0, 0.0) - Vector3(0, 0.25, 0))
	quilha.append(Vector3(0, comp * 0.30, meia * 1.13))
	_tubos(st, quilha, 0.34, 0.24)
	var n := int(comp / 1.35)
	for i in range(1, n):
		var u := float(i) / n
		for s: float in [-1.0, 1.0]:
			var ate := 1.0 if r.randf() > 0.35 else r.randf_range(0.45, 0.9)
			var l := PackedVector3Array()
			for k in 9:
				l.append(perfil.call(u, s * ate * k / 8.0) + Vector3(r.randf_range(-0.03, 0.03), 0, 0))
			_tubos(st, l, 0.21, 0.11, 5)
	for s: float in [-1.0, 1.0]:
		for f in 13:
			var a := 0.24 + f * 0.062
			var u0 := r.randf_range(0.03, 0.35)
			while u0 < 0.95:
				var u1 := minf(u0 + r.randf_range(0.10, 0.32), 0.97)
				if r.randf() > a * 0.75:
					var m := 6
					for k in m:
						var ua := lerpf(u0, u1, float(k) / m)
						var ub := lerpf(u0, u1, float(k + 1) / m)
						var g := 0.053
						FormasMundo._quad(st, perfil.call(ua, s * a) * Vector3(1.04, 1, 1), perfil.call(ub, s * a) * Vector3(1.04, 1, 1), perfil.call(ub, s * (a + g)) * Vector3(1.04, 1, 1), perfil.call(ua, s * (a + g)) * Vector3(1.04, 1, 1))
				u0 = u1 + r.randf_range(0.02, 0.16)
	_tubos(st, PackedVector3Array([Vector3(0, 0, 1), Vector3(0.5, comp * 0.22, 0.6), Vector3(1.6, comp * 0.47, -0.4)]), 0.34, 0.20, 7)
	_tubos(st, PackedVector3Array([Vector3(-comp * 0.16, comp * 0.33, 0.2), Vector3(1.0, comp * 0.36, 0), Vector3(comp * 0.2, comp * 0.31, -0.3)]), 0.12, 0.09, 5)
	st.generate_normals()
	var m := VfxForja.peca(self, st.commit(), _pedra(Color(0.17, 0.14, 0.115), Color(0.045, 0.036, 0.03), Color(0.07, 0.085, 0.05), 0.35), p)
	m.rotation = Vector3(tomba.x, giro, tomba.y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# ---------- Passo do Dorso Branco ----------

func _neve() -> void:
	hora = _hora({"nome": "Nevasca", "direcao_graus": Vector2(-19, 152), "luz": Color(0.80, 0.87, 1.0), "energia_luz": 1.15, "cor_astro": Color(0.93, 0.96, 1.0), "brilho_astro": 0.8, "raio_astro": 0.05,
		"topo": Color(0.40, 0.48, 0.59), "horizonte": Color(0.60, 0.67, 0.76), "nuvem": Color(0.40, 0.47, 0.57), "nuvem_luz": Color(0.62, 0.68, 0.76), "nuvens": 0.45, "estrelas": 0.0,
		"ambiente": Color(0.40, 0.48, 0.62), "energia_ambiente": 0.72, "nevoa": Color(0.42, 0.49, 0.58), "densidade_nevoa": 0.0062, "nevoa_baixa": 0.05, "vento": 2.2, "fogos": 1.4})
	var pd := Color(0.30, 0.325, 0.37)
	_terreno(400.0, 2.0, {"manto": Color(0.58, 0.64, 0.74), "manto2": Color(0.38, 0.45, 0.57), "textura": 0.0, "trilho": Color(0.24, 0.26, 0.31), "pedra": pd, "pedra2": Color(0.085, 0.095, 0.125), "corte": 0.70, "ondas": 0.9})
	var gelada := _pedra(pd, Color(0.10, 0.11, 0.14), Color(0.62, 0.68, 0.78), 0.92)
	# sentinelas de pedra: cavaleiros colossais, de joelhos e de pé
	for q: Array in [[-17.0, -26.0, 0.9, 7.5, "guarda", "parado"], [16.0, -44.0, -0.75, 9.0, "cavaleiro", "ajoelhado"], [-15.0, -72.0, 0.6, 10.5, "cavaleiro", "ajoelhado"], [20.0, -98.0, -0.55, 12.0, "guarda", "parado"]]:
		var x: float = relevo.trilho_x(q[1]) + q[0]
		_estatua(q[4], q[5], chao(x, q[1]) - Vector3(0, q[3] * 0.16, 0), q[2], q[3], gelada)
	var pin := FormasMundo.pinheiro(4, 10.0)
	pin.surface_set_material(0, VegetacaoMundo.MAT_TRONCO)
	var fol := VfxForja.mat("folhagem", {"cor_dentro": Color(0.075, 0.095, 0.11), "cor_fora": Color(0.50, 0.56, 0.65)})
	pin.surface_set_material(1, fol)
	var arv: Array[Transform3D] = []
	for i in 900:
		var x := _rng.randf_range(-90, 90)
		var z := _rng.randf_range(-150, 40)
		var a := absf(x - relevo.trilho_x(z))
		if a > 19.0 and relevo.normal(x, z).y > 0.74 and arv.size() < 170:
			arv.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.2)), chao(x, z) - Vector3(0, 0.3, 0)))
	_muitos(pin, arv)
	for i in 3:
		var l: Array[Transform3D] = []
		for k in 70:
			var z := _rng.randf_range(-130, 35)
			var a := _rng.randf_range(4.0, 26.0)
			var x := relevo.trilho_x(z) + a * (1.0 if _rng.randf() > 0.5 else -1.0)
			var s := _rng.randf_range(0.3, 1.0) ** 2.0 * lerpf(1.6, 5.0, a / 26.0)
			l.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))).scaled(Vector3(s * 1.3, s * 1.2, s)), chao(x, z)))
		_muitos(FormasMundo.rocha(i + 51), l, gelada)
	_bruma(Vector3(0, 6, -60), Vector3(40, 5, 70), 46, Vector2(14, 28), Color(0.50, 0.57, 0.66), 0.34, Vector3(5, 0, 1.5))
	_bruma(Vector3(0, 0.4, -10), Vector3(14, 0.5, 26), 40, Vector2(2.5, 6), Color(0.68, 0.74, 0.82), 0.34, Vector3(6, 0, 1.0))
	_ar(1500, 2.2, Vector2(0.045, 0.045), Color(0.86, 0.90, 0.97, 0.85), Vector3(7, -2.2, 1.5), Vector3(16, 9, 16))


## Um personagem do jogo transformado em estátua colossal.
func _estatua(quem: String, pose: String, p: Vector3, giro: float, tam: float, material: Material) -> void:
	var f := Figura.new()
	f.quem = quem
	add_child(f)
	f.position = p
	f.rotation.y = giro + PI
	f.scale = Vector3.ONE * tam
	f.pes.active = false
	if f.capa:
		f.capa.queue_free()
		f.capa = null
	f.faz(pose, {"entra": 0.0})
	f.anima(0.6)
	f.anima(0.01)
	for m in f.malhas:
		m.material_override = material
		m.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))


# ---------- Campo das Mil Lâminas ----------

func _cinza() -> void:
	hora = _hora({"nome": "Poente de cinza", "direcao_graus": Vector2(-7, 176), "luz": Color(1.0, 0.64, 0.42), "energia_luz": 1.7, "cor_astro": Color(1.0, 0.60, 0.32), "brilho_astro": 1.5, "raio_astro": 0.075,
		"topo": Color(0.10, 0.065, 0.07), "horizonte": Color(0.50, 0.27, 0.16), "nuvem": Color(0.09, 0.055, 0.055), "nuvem_luz": Color(0.68, 0.36, 0.21), "nuvens": 0.70, "estrelas": 0.0,
		"ambiente": Color(0.36, 0.31, 0.34), "energia_ambiente": 1.15, "nevoa": Color(0.27, 0.165, 0.125), "densidade_nevoa": 0.0060, "nevoa_baixa": 0.25, "vento": 1.6, "fogos": 1.4})
	_terreno(400.0, 2.0, {"manto": Color(0.235, 0.215, 0.205), "manto2": Color(0.115, 0.10, 0.10), "textura": 0.35, "pedra": Color(0.20, 0.17, 0.165), "pedra2": Color(0.06, 0.05, 0.05), "corte": 0.72, "ondas": 0.7, "brasas": 0.75})
	# lâminas de perto, com o modelo do jogo
	for a: String in ["espada", "montante", "lanca"]:
		var o := Elenco.arma(a)
		var m: Mesh = o.mesh.duplicate()
		for i in m.get_surface_count():
			m.surface_set_material(i, Elenco.materia("vigia", m.surface_get_material(i).resource_name))
		o.free()
		var ponta := m.get_aabb().end.y
		var l: Array[Transform3D] = []
		for i in 60:
			var p := _espalha(1.5, 17.0)
			if (absf(p.x) < 2.2 and p.y > -5.5) or (a == "lanca" and absf(p.x) < 6.0): # o caminho da câmara e dos atores
				continue
			l.append(_cravada(p, ponta, 1.12))
		_muitos(m, l)
	# e milhares ao longe, com uma lâmina simples
	var aco := StandardMaterial3D.new()
	aco.albedo_color = Color(0.20, 0.185, 0.18)
	aco.metallic = 0.65
	aco.roughness = 0.42
	for lote in 4:
		var l: Array[Transform3D] = []
		for i in 950:
			l.append(_cravada(_espalha(14.0 if lote == 0 else 28.0, 34.0 if lote == 0 else 105.0), 1.0, 1.25))
		_muitos(_lamina(), l, aco, lote == 0)
	# estandartes caídos em combate
	var haste := CylinderMesh.new()
	haste.top_radius = 0.035
	haste.bottom_radius = 0.05
	haste.height = 5.0
	haste.radial_segments = 6
	var pano := PlaneMesh.new()
	pano.orientation = PlaneMesh.FACE_Z
	pano.size = Vector2(1.9, 1.5)
	pano.subdivide_width = 14
	pano.subdivide_depth = 4
	pano.center_offset = Vector3(0.95, 0, 0)
	var mp := [VfxForja.mat("pano", {"cor": Color(0.23, 0.028, 0.025)}), VfxForja.mat("pano", {"cor": Color(0.05, 0.065, 0.09)})]
	var mh := _pedra(Color(0.12, 0.09, 0.07), Color(0.04, 0.03, 0.025))
	for i in 26:
		var p := _espalha(7.0, 60.0)
		var h := Node3D.new()
		add_child(h)
		h.position = chao(p.x, p.y)
		h.rotation = Vector3(_rng.randf_range(-0.22, 0.22), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.28, 0.28))
		VfxForja.peca(h, haste, mh, Vector3(0, 2.2, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		VfxForja.peca(h, pano, mp[i % 2], Vector3(0.03, 3.85, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in 24:
		var p := _espalha(24.0, 90.0)
		_modelo("pinheiro_morto", chao(p.x, p.y) - Vector3(0, 0.3, 0), _rng.randf() * TAU, _rng.randf_range(0.7, 1.25))
	_modelo("torre_vigia", chao(-34, -52) - Vector3(0, 2.5, 0), 0.5, 1.4, Vector2(0.10, 0.16))
	_modelo("muralha", chao(38, -60) - Vector3(0, 2.4, 0), 0.35, 1.3, Vector2(0.05, 0.05))
	var fogueiras := [Vector2(-9, -11), Vector2(11, -17), Vector2(-22, -30), Vector2(25, -38)]
	for f: Vector2 in fogueiras:
		var b := VfxForja.peca(self, QuadMesh.new(), preload("res://mundo_vfx/dados/chama.tres"), chao(f.x, f.y) + Vector3(0, 1.1, 0))
		(b.mesh as QuadMesh).size = Vector2(2.4, 3.4)
		var l := VfxForja.luz(self, Color(1.0, 0.45, 0.15), 13.0, 0.0)
		l.position = chao(f.x, f.y) + Vector3(0, 1.6, 0)
		l.light_energy = 2.4
		_bruma(chao(f.x, f.y) + Vector3(0, 6, 0), Vector3(1, 4, 1), 10, Vector2(3, 8), Color(0.085, 0.065, 0.06), 0.5, Vector3(0.8, 1.3, 0.2))
	_bruma(Vector3(0, 1.0, -30), Vector3(60, 0.8, 50), 46, Vector2(9, 20), Color(0.34, 0.17, 0.11), 0.26, Vector3(1.6, 0, 0.3))
	_ar(700, 5.0, Vector2(0.032, 0.032), Color(1.0, 0.42, 0.12, 1.0), Vector3(1.8, 0.7, 0.4), Vector3(17, 6, 17), false, true)


func _espalha(de: float, ate: float) -> Vector2:
	var a := _rng.randf() * TAU
	var r := sqrt(_rng.randf_range(de * de, ate * ate))
	return Vector2(cos(a) * r, sin(a) * r)


func _cravada(p: Vector2, ponta: float, tam: float) -> Transform3D:
	var b := Basis.from_euler(Vector3(PI + _rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.34, 0.34)))
	b = Basis(Vector3.UP, _rng.randf() * TAU) * b
	b = b.scaled(Vector3.ONE * tam * _rng.randf_range(0.9, 1.15))
	return Transform3D(b, chao(p.x, p.y) - b * Vector3(0, ponta * _rng.randf_range(0.68, 0.86), 0))


static func _lamina() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			var l := [Vector3(0, 0.0, 0.008 * s), Vector3(0, 0.86, 0.006 * s), Vector3(0.028 * e, 0.84, 0), Vector3(0.034 * e, 0.0, 0)]
			if s * e < 0:
				l.reverse()
			FormasMundo._quad(st, l[0], l[1], l[2], l[3])
			var t := [Vector3(0, 0.86, 0.006 * s), Vector3(0, 1.0, 0), Vector3(0.028 * e, 0.84, 0)]
			if s * e > 0:
				t.reverse()
			for v: Vector3 in t:
				st.add_vertex(v)
	FormasMundo._caixa(st, Vector3(0, -0.01, 0), Vector3(0.24, 0.028, 0.03))
	FormasMundo._caixa(st, Vector3(0, -0.12, 0), Vector3(0.026, 0.2, 0.026))
	FormasMundo._caixa(st, Vector3(0, -0.24, 0), Vector3(0.05, 0.05, 0.04))
	st.generate_normals()
	return st.commit()


# ---------- Catedral Soterrada ----------

const VAO := 8.5
const VAOS := 9
const MEIA := 7.5
const ALTO := 17.0
const NAVE := 13.5


func _catedral() -> void:
	hora = _hora({"nome": "Debaixo da terra", "direcao_graus": Vector2(-62, 118), "luz": Color(0.62, 0.76, 1.0), "energia_luz": 2.4, "cor_astro": Color.BLACK, "brilho_astro": 0.0,
		"topo": Color(0.02, 0.028, 0.04), "horizonte": Color(0.018, 0.024, 0.034), "nuvem": Color(0.015, 0.02, 0.03), "nuvem_luz": Color(0.03, 0.04, 0.05), "nuvens": 0.0, "estrelas": 0.0,
		"ambiente": Color(0.30, 0.37, 0.48), "energia_ambiente": 1.5, "nevoa": Color(0.075, 0.105, 0.15), "densidade_nevoa": 0.011, "nevoa_baixa": 0.0, "vento": 0.4, "fogos": 1.0})
	var pedra := _pedra(Color(0.25, 0.255, 0.275), Color(0.10, 0.105, 0.12), Color(0.22, 0.215, 0.21), 0.55, true)
	var lisa := _pedra(Color(0.27, 0.275, 0.295), Color(0.10, 0.105, 0.125), Color(0.24, 0.235, 0.23), 0.5)
	var comp := VAO * VAOS
	# chão com montes de cinza
	var piso := PlaneMesh.new()
	piso.size = Vector2(50, comp + 40)
	VfxForja.peca(self, piso, pedra, Vector3(0, 0, -comp * 0.5 + 10))
	var monte := VfxForja.superficie(20, 12, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU) * v, 0.34 * pow(1.0 - v, 1.6) - 0.02, sin(u * TAU) * v))
	var mc := _pedra(Color(0.24, 0.235, 0.235), Color(0.15, 0.145, 0.15), Color(0.26, 0.255, 0.25), 0.8)
	var lm: Array[Transform3D] = []
	for i in 34:
		var s := _rng.randf_range(1.2, 4.5)
		var x := _rng.randf_range(5.0, 13.0) * (1.0 if _rng.randf() > 0.5 else -1.0)
		lm.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s * _rng.randf_range(0.8, 1.6))), Vector3(x, 0, -_rng.randf() * comp + 4)))
	for q: Vector3 in [Vector3(1.2, 4.6, -VAO * 2.5), Vector3(-1.6, 5.6, -VAO * 5.5)]:
		lm.append(Transform3D(Basis.IDENTITY.scaled(Vector3(q.y, q.y * 0.9, q.y)), Vector3(q.x, 0, q.z)))
	_muitos(monte, lm, mc)
	# pilares em feixe
	var fuste := VfxForja.superficie(48, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.86 + 0.22 * pow(absf(cos(a * 4.0)), 0.6)
		r *= 1.0 + 0.45 * pow(1.0 - minf(v * 12.0, 1.0), 2.0) + 0.42 * smoothstep(0.90, 1.0, v)
		return Vector3(cos(a) * r, v * ALTO, sin(a) * r))
	var lp: Array[Transform3D] = []
	for i in VAOS + 1:
		for s: float in [-1.0, 1.0]:
			lp.append(Transform3D(Basis.IDENTITY, Vector3(s * MEIA, 0, -i * VAO)))
	_muitos(fuste, lp, lisa)
	# nervuras em ogiva e panos da abóbada, com dois buracos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ogiva := func(u: float) -> Vector2: # 0 a 1 -> x, y sobre a nave
		var c := absf(u * 2.0 - 1.0)
		return Vector2((u * 2.0 - 1.0) * MEIA, ALTO + NAVE * 0.62 * sqrt(maxf(1.0 - pow(c, 1.75), 0.0)))
	for i in VAOS + 1:
		var z := -i * VAO
		var l := PackedVector3Array()
		for k in 21:
			var q: Vector2 = ogiva.call(k / 20.0)
			l.append(Vector3(q.x, q.y, z))
		_tubos(st, l, 0.42, 0.42, 7)
		if i == VAOS:
			continue
		var buraco := i in [2, 5]
		for s: float in [0.0, 1.0]:
			var d := PackedVector3Array()
			for k in (9 if buraco and s > 0.5 else 21):
				var u := k / 20.0
				var q: Vector2 = ogiva.call(u)
				d.append(Vector3(q.x, q.y - 0.1, z - VAO * (u if s < 0.5 else 1.0 - u)))
			_tubos(st, d, 0.26, 0.26, 6)
		# arcos entre pilares e parede alta
		for s: float in [-1.0, 1.0]:
			var a := PackedVector3Array()
			for k in 15:
				var u := k / 14.0
				a.append(Vector3(s * MEIA, ALTO * 0.60 + 5.2 * sqrt(maxf(1.0 - pow(absf(u * 2.0 - 1.0), 1.8), 0.0)), z - 0.8 - (VAO - 1.6) * u))
			_tubos(st, a, 0.36, 0.36, 6)
			for k in 14:
				FormasMundo._quad(st, Vector3(s * MEIA, a[k].y, a[k].z), Vector3(s * MEIA, ALTO + 1.5, a[k].z), Vector3(s * MEIA, ALTO + 1.5, a[k + 1].z), Vector3(s * MEIA, a[k + 1].y, a[k + 1].z))
		for j in 8:
			for k in 20:
				var u := (k + 0.5) / 20.0
				var w := (j + 0.5) / 8.0
				if buraco and Vector2((u - 0.56) * 2.3, w - 0.5).length() < 0.42 + 0.09 * sin(k * 2.7 + j * 4.1):
					continue
				var p0: Vector2 = ogiva.call(k / 20.0)
				var p1: Vector2 = ogiva.call((k + 1) / 20.0)
				var b := 0.32
				var za := z - VAO * j / 8.0
				var zb := z - VAO * (j + 1) / 8.0
				FormasMundo._quad(st, Vector3(p0.x, p0.y + b, za), Vector3(p1.x, p1.y + b, za), Vector3(p1.x, p1.y + b, zb), Vector3(p0.x, p0.y + b, zb))
	st.generate_normals()
	VfxForja.peca(self, st.commit(), lisa)
	# paredes das naves laterais, com janelas altas
	var parede := BoxMesh.new()
	parede.size = Vector3(1.0, ALTO + 4, comp + 20)
	var jan := QuadMesh.new()
	jan.size = Vector2(3.4, 10.5)
	var tecto := BoxMesh.new()
	tecto.size = Vector3(9.0, 0.6, comp + 20)
	var mv := VfxForja.mat("vitral", {"forca": 0.62})
	for s: float in [-1.0, 1.0]:
		VfxForja.peca(self, parede, pedra, Vector3(s * 15.5, ALTO * 0.5, -comp * 0.5 + 5))
		VfxForja.peca(self, tecto, lisa, Vector3(s * 11.6, ALTO * 0.98, -comp * 0.5 + 5))
		for i in VAOS:
			var v := VfxForja.peca(self, jan, mv, Vector3(s * 14.9, 7.6, -(i + 0.5) * VAO))
			v.rotation.y = -s * PI * 0.5
	# topo: rosácea e altar
	var fz := -comp - 7.0
	var fundo := BoxMesh.new()
	fundo.size = Vector3(34, 36, 1)
	VfxForja.peca(self, fundo, pedra, Vector3(0, 14, fz - 0.6))
	var ros := QuadMesh.new()
	ros.size = Vector2(11.5, 11.5)
	VfxForja.peca(self, ros, VfxForja.mat("vitral", {"forca": 1.5, "redondo": true}), Vector3(0, 16.5, fz))
	var aro := TorusMesh.new()
	aro.inner_radius = 5.6
	aro.outer_radius = 6.5
	aro.rings = 40
	aro.ring_segments = 8
	VfxForja.peca(self, aro, lisa, Vector3(0, 16.5, fz + 0.1)).rotation.x = PI * 0.5
	for i in 5: # degraus
		var d := BoxMesh.new()
		d.size = Vector3(13.0 - i * 1.4, 0.26, 9.0 - i * 1.2)
		VfxForja.peca(self, d, lisa, Vector3(0, 0.13 + i * 0.26, fz + 6.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# o sino
	sino = Node3D.new()
	add_child(sino)
	sino.position = Vector3(0, 21.0, fz + 8.0)
	var perfil := func(v: float) -> float:
		return 2.15 * (0.40 + 0.22 * smoothstep(0.0, 0.25, v) + 0.12 * v + 0.42 * pow(v, 5.0)) if v > 0.06 else 0.75 * sqrt(v / 0.06)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.20, 0.145, 0.085)
	bronze.metallic = 0.8
	bronze.roughness = 0.5
	bronze.cull_mode = BaseMaterial3D.CULL_DISABLED
	var corpo := VfxForja.peca(sino, VfxForja.superficie(36, 26, func(u: float, v: float) -> Vector3:
		var r: float = perfil.call(v) + 0.05 * float(absf(v - 0.78) < 0.03 or absf(v - 0.35) < 0.025)
		return Vector3(cos(u * TAU) * r, -3.6 - v * 4.6, sin(u * TAU) * r)), bronze)
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var badalo := SphereMesh.new()
	badalo.radius = 0.42
	badalo.height = 0.9
	VfxForja.peca(sino, badalo, bronze, Vector3(0, -8.5, 0))
	var corda := CylinderMesh.new()
	corda.top_radius = 0.13
	corda.bottom_radius = 0.13
	corda.height = 10.0
	VfxForja.peca(sino, corda, bronze, Vector3(0, 1.4, 0))
	# velas
	var vela := CylinderMesh.new()
	vela.top_radius = 0.045
	vela.bottom_radius = 0.055
	vela.height = 1.0
	vela.radial_segments = 7
	var cera := StandardMaterial3D.new()
	cera.albedo_color = Color(0.52, 0.45, 0.33)
	cera.emission_enabled = true
	cera.emission = Color(0.30, 0.13, 0.04)
	var chama := QuadMesh.new()
	chama.size = Vector2(0.24, 0.38)
	chama.center_offset = Vector3(0, 0.15, 0)
	var lv: Array[Transform3D] = []
	var lc: Array[Transform3D] = []
	for g in 26:
		var s := 1.0 if g % 2 else -1.0
		var c := Vector3(s * _rng.randf_range(4.6, 6.3), 0, -_rng.randf() * comp) if g < 16 else Vector3(s * _rng.randf_range(2.4, 5.6), 0.0, fz + _rng.randf_range(3.0, 10.5))
		if g >= 16:
			c.y = clampf((6.5 - absf(c.x)) / 0.7, 0.0, 4.0) * 0.26 if absf(c.z - fz - 6.0) < 3.0 else 0.0
		for k in _rng.randi_range(4, 9):
			var h := _rng.randf_range(0.12, 0.5)
			var p := c + Vector3(_rng.randf_range(-0.55, 0.55), 0, _rng.randf_range(-0.55, 0.55))
			lv.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, h, 1)), p + Vector3(0, h * 0.5, 0)))
			var f := VfxForja.peca(self, chama, preload("res://mundo_vfx/dados/chama.tres"), p + Vector3(0, h, 0))
			f.visibility_range_end = 60.0
	_muitos(vela, lv, cera, false)
	for q: Vector3 in [Vector3(-4.5, 1.5, fz + 9), Vector3(4.5, 1.5, fz + 9), Vector3(-5.2, 1.3, -VAO * 1.6), Vector3(5.2, 1.3, -VAO * 3.4), Vector3(-5.2, 1.3, -VAO * 5.2), Vector3(0, 2.5, fz + 4)]:
		var l := VfxForja.luz(self, Color(1.0, 0.58, 0.26), 9.5, 0.0)
		l.position = q
		velas.append(l)
	# luz que entra pelos buracos da abóbada e pela rosácea
	for q: Array in [[Vector3(0.9, ALTO + 8.0, -VAO * 2.5), Vector3(1.6, 0, -VAO * 2.5), 26.0], [Vector3(0.9, ALTO + 8.0, -VAO * 5.5), Vector3(-1.4, 0, -VAO * 5.5), 24.0], [Vector3(0, 16.5, fz + 0.6), Vector3(0, 0.0, fz + 21.0), 15.0]]:
		var sp := SpotLight3D.new()
		add_child(sp)
		sp.look_at_from_position(q[0], q[1], Vector3(0.01, 0, 1).normalized())
		sp.light_color = Color(0.62, 0.77, 1.0)
		sp.light_energy = q[2]
		sp.spot_range = 36.0
		sp.spot_angle = 17.0
		sp.spot_attenuation = 0.7
		sp.shadow_enabled = true
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		for k in 3:
			var r0 := 0.7 + 0.5 * k
			var r1 := 2.0 + 0.8 * k
			var eixo := (b - a)
			var bx := eixo.cross(Vector3(0, 0.1, 1)).normalized()
			var by := eixo.cross(bx).normalized()
			var f := VfxForja.superficie(22, 5, func(u: float, v: float) -> Vector3:
				return a + eixo * v + (bx * cos(u * TAU) + by * sin(u * TAU)) * lerpf(r0, r1, v))
			VfxForja.peca(self, f, VfxForja.mat("facho", {"forca": 0.20, "cor": Color(0.50, 0.68, 1.0)}))
	# cinza que cai pelos buracos
	for x: float in [2.5, 5.5]:
		var g := VfxForja.particulas(self, null, 160, 3.2, {"sempre": true, "explosao": 0.0, "raio": 0.7, "gravidade": -3.6, "vel": Vector2(0.0, 0.2)})
		var qm := QuadMesh.new()
		qm.size = Vector2(0.03, 0.09)
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.6, 0.66, 0.75, 0.7)
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = pm
		g.draw_pass_1 = qm
		g.position = Vector3(1, ALTO + 6, -VAO * x)
		g.visibility_aabb = AABB(Vector3(-5, -30, -5), Vector3(10, 35, 10))
		g.preprocess = 3.0
		g.emitting = true
	_bruma(Vector3(0, 0.6, -comp * 0.5), Vector3(11, 0.4, comp * 0.5), 46, Vector2(4, 9), Color(0.11, 0.15, 0.21), 0.30, Vector3(0.3, 0, 0.5))
	_ar(420, 6.0, Vector2(0.02, 0.02), Color(0.62, 0.72, 0.9, 0.55), Vector3(0.15, -0.12, 0.1), Vector3(9, 7, 12), false, true)

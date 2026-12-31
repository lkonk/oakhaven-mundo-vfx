class_name VfxRig3D
extends VfxPoder
## A imagem dos poderes sem cena própria. Quatro fases, três camadas, tudo emprestado pelo PoolManager:
##   geometria   cachos (MultiMesh) com matéria recortada, animados na placa gráfica
##   partículas  faíscas, fumo e lascas de vida curta
##   halo        um clarão macio virado para a lente, com raios de luz se se pedirem
##   luz         uma OmniLight3D de raio curto, devolvida mal se apaga
## As coreografias vivem em Coreografias: listas de peças com tempos. Aqui só se dá vida a essas listas.
## Sem lugar na reserva, a peça não aparece e o resto segue; o aviso no chão tem prioridade sobre tudo.

const POR_CACHO := 40
const NASCE := {"aviso": PoolManager.AVISO, "chao": PoolManager.GEOMETRIA, "corpo": PoolManager.GEOMETRIA, "energia": PoolManager.GEOMETRIA, "veu": PoolManager.GEOMETRIA, "halo": PoolManager.LUZ, "faiscas": PoolManager.PARTICULAS, "fumo": PoolManager.PARTICULAS, "lascas": PoolManager.PARTICULAS, "luz": PoolManager.LUZ}
const PADRAO := {
	"energia": {"de": 0.0, "entra": 0.3, "ate": 99.0, "sai": 0.5, "cresce": Vector3.ONE, "salto": 1.2, "fecha": Vector3.ZERO, "voa": Vector3.ZERO, "trava": 0.0, "cai": 0.0, "gira": 0.0, "ondula": 0.0, "ondula_n": 3.0, "ondula_v": 5.0, "escala": Vector2(1.0, 0.6), "corre": Vector2(0.0, -0.8), "come": 0.35, "ponta": 0.0, "beira": 0.0, "casca": 0.0, "claro": 0.5, "forca": 1.0},
	"corpo": {"de": 0.0, "entra": 0.3, "ate": 99.0, "sai": 0.6, "cresce": Vector3.ONE, "salto": 1.2, "fecha": Vector3.ZERO, "voa": Vector3.ZERO, "trava": 0.0, "cai": 0.0, "gira": 0.0, "ondula": 0.0, "ondula_n": 3.0, "ondula_v": 5.0, "metal": 0.0, "rugoso": 0.5, "veios": 0.0, "silhueta": 0.5, "miolo": 0.0, "corre": Vector2.ZERO, "escala": 0.45, "tinta": 0.0},
	"aviso": {"entra": 0.35, "bate": 1.0, "ate": 1.4, "sai": 0.5, "modo": 0, "comprido": 1.0, "abre": 0.8, "lados": 0.0, "dentes": 0.0, "voltas": 0.0, "runas": 18.0, "gira": 0.3, "so_beira": 0.0},
	"chao": {"de": 0.0, "entra": 0.5, "ate": 5.0, "sai": 0.8, "comprido": 1.0, "racha": 1.0, "onda": 0.0, "roda": 0.0, "tapa": 0.75, "lume": 1.0},
}

const DO_TRACO: Array[String] = ["de", "entra", "ate", "sai", "cresce", "salto", "fecha", "voa", "trava", "cai", "gira", "ondula", "ondula_n", "ondula_v"]

static var _pronto := false

var ficha := {}
var cores: Array = []
## Metros entre quem lança e o centro do poder.
var longe := 0.0
## Peças em cena: {no, tipo, p (a receita), nasceu}
var _pecas: Array[Dictionary] = []
var _receitas: Array[Dictionary] = []
var _espera := 0
var _bate := {} # lutador -> [instante, ponto]
var _reflexo: Figura


static func prepara_reserva() -> void:
	if _pronto:
		return
	_pronto = true
	for n in FormasPoder.todas():
		FormasPoder.da(n)
	PoolManager.regista(&"cacho", _faz_cacho, 6)
	PoolManager.regista(&"projeta", _faz_projeta, 3)
	PoolManager.regista(&"halo", _faz_halo, 2)
	PoolManager.regista(&"faiscas", func() -> Node3D:
		return _solta(VfxForja.faiscas(_oficina(), 44, 0.9, Color.WHITE, Vector2(3, 9), {"longo": 0.42})), 2)
	PoolManager.regista(&"fumo", func() -> Node3D:
		return _solta(VfxForja.fumo(_oficina(), 12, 1.5, Color.WHITE, Vector2(1.2, 2.6), {"densidade": 0.42, "espalha": 80.0, "gravidade": 0.5, "trava": 1.2, "explosao": 0.7})), 1)
	PoolManager.regista(&"lascas", _faz_lascas, 1)
	PoolManager.regista(&"luz", func() -> Node3D:
		return _solta(VfxForja.luz(_oficina(), Color.WHITE, 8.0, 0.0)), 2)


## As ajudas da Forja penduram a peça no pai que lhes dão; a reserva quer pendurá-la ela.
static func _oficina() -> Node3D:
	return Node3D.new()


static func _solta(n: Node3D) -> Node3D:
	var o := n.get_parent()
	o.remove_child(n)
	o.free()
	return n


static func _faz_cacho() -> Node3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_custom_data = true
	m.multimesh.mesh = FormasPoder.da("bola")
	m.multimesh.instance_count = POR_CACHO
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-14, -6, -26), Vector3(28, 26, 40))
	return m


static func _faz_projeta() -> Node3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 2.0
	m.mesh = b
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.sorting_offset = -20.0
	return m


static func _faz_halo() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 8.0
	m.sorting_offset = 2.0
	return m


static func _faz_lascas() -> Node3D:
	var g := VfxForja.destrocos(_oficina(), 20, 1.3, {"raio": 1.2, "espalha": 55.0, "gravidade": -14.0})
	var mm: ShaderMaterial = ShaderMaterial.new()
	mm.shader = preload("res://shaders/lasca.gdshader")
	g.material_override = mm
	return _solta(g)


## Uma matéria por nó e por tipo, reaproveitada: só os valores mudam.
static func _materia(no: Node3D, tipo: String) -> ShaderMaterial:
	var chave := "mat_" + tipo
	if not no.has_meta(chave):
		var m := ShaderMaterial.new()
		m.shader = {"energia": preload("res://shaders/poder_energia.gdshader"), "veu": preload("res://shaders/poder_veu.gdshader"), "corpo": preload("res://shaders/poder_corpo.gdshader"), "aviso": preload("res://shaders/power_telegraph.gdshader"), "chao": preload("res://shaders/poder_chao.gdshader"), "halo": preload("res://shaders/poder_halo.gdshader")}[tipo]
		m.set_shader_parameter("ruido", VfxForja.RUIDO)
		no.set_meta(chave, m)
		if tipo == "corpo":
			var tr := ShaderMaterial.new()
			tr.shader = preload("res://shaders/poder_traco.gdshader")
			no.set_meta("mat_traco", tr)
	return no.get_meta(chave)


## Desenha uma peça de cada matéria antes do combate, para nada compilar a meio de um golpe.
static func aquece(l: VfxLancador) -> void:
	prepara_reserva()
	var c := l.get_viewport().get_camera_3d()
	if c == null:
		return
	var em := c.global_position - c.global_basis.z * 30.0 - c.global_basis.y * 24.0
	for i: int in [17, 23, 20]:
		var p: VfxRig3D = l.lanca(i, em, em)
		for q in 4:
			p.t = float(PowersRegistry.aviso(i)) + 0.35 * q
			await l.get_tree().process_frame
		p.para()


func lanca(de: Vector3, ate: Vector3, altura_do_chao: Callable = Callable()) -> void:
	prepara_reserva()
	ficha = PowersRegistry.de(indice)
	nome = ficha.nome
	duracao = PowersRegistry.duracao(indice)
	raio = ficha.raio
	cores = PowersRegistry.cores(indice)
	if ativo:
		para()
	super(de, ate, altura_do_chao)


func _comeca() -> void:
	_bate.clear()
	_pecas.clear()
	_espera = 0
	var d := (alvo - origem) * Vector3(1, 0, 1)
	if d.length() < 0.001 and dono:
		d = -dono.global_basis.z
	longe = d.length()
	rotation = Vector3(0, atan2(-d.x, -d.z), 0)
	if ficha.mira == "eu" or ficha.mira == "segue":
		global_position = origem
	_receitas = Coreografias.de(ficha.id, self)
	_receitas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("de", 0.0)) < float(b.get("de", 0.0)))


func para() -> void:
	if not ativo:
		return
	for q in _pecas:
		PoolManager.devolve(q.no)
	_pecas.clear()
	if _reflexo:
		_reflexo.visible = false
	super()


func _quadro(_delta: float) -> void:
	if ficha.mira == "segue" and dono:
		global_position = dono.global_position
		if ficha.get("segura", 0.0) > 0.0 or ficha.id == "asas_da_mare":
			rotation.y = (dono as Node3D).global_rotation.y
	while _espera < _receitas.size() and t >= float(_receitas[_espera].get("de", 0.0)):
		_poe(_receitas[_espera])
		_espera += 1
	var sai := false
	for q in _pecas:
		if not PoolManager.esta_vivo(q.no) or q.no.get_meta("dono_rig", null) != self:
			q.fora = true # a reserva precisou do lugar
			sai = true
			continue
		_anima(q)
		if t > float(q.p.get("ate", 99.0)) + float(q.p.get("sai", 0.5)) + float(q.p.get("cauda", 0.0)):
			PoolManager.devolve(q.no)
			q.fora = true
			sai = true
	if sai:
		_pecas = _pecas.filter(func(q: Dictionary) -> bool: return not q.has("fora"))
	if _reflexo and _reflexo.visible:
		_reflexo.anima(get_process_delta_time())


## Um lutador (espada, serpe) acertou neste ponto do mundo.
func bate_em(k: int, onde: Vector3) -> void:
	_bate[k] = [t, onde]


## Quanto o lutador `k` está lançado (0 a 1 e volta) e para onde, em coordenadas do poder.
func bote(k: int, dura := 0.42) -> Array:
	if not _bate.has(k):
		return [0.0, Vector3.ZERO]
	var q := (t - float(_bate[k][0])) / dura
	return [sin(clampf(q, 0.0, 1.0) * PI) if q < 1.0 else 0.0, to_local(_bate[k][1])]


## Altura do chão num ponto do poder, relativa ao centro dele.
func piso(x: float, z: float) -> float:
	var g := global_transform * Vector3(x, 0, z)
	return float(chao.call(g.x, g.z)) - global_position.y


# ---------- Peças ----------

func _poe(p: Dictionary) -> void:
	var tipo: String = p.m
	if tipo == "reflexo":
		_poe_reflexo(p)
		return
	var chave: StringName = &"cacho" if tipo in ["corpo", "energia", "veu"] else &"projeta" if tipo in ["aviso", "chao"] else StringName(tipo)
	var no := PoolManager.pede(chave, p.get("importa", NASCE[tipo]))
	if no == null:
		return
	no.set_meta("dono_rig", self)
	var q := {"no": no, "tipo": tipo, "p": p}
	var c: Array = p.get("cor", cores)
	match tipo:
		"corpo", "energia", "veu":
			var mm: MultiMesh = (no as MultiMeshInstance3D).multimesh
			mm.mesh = FormasPoder.da(p.f) if not p.has("quadros") else FormasPoder.da("%s_0" % p.f)
			var n := mini(int(p.get("n", 1)), POR_CACHO)
			mm.visible_instance_count = n
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(p.f) + indice * 31
			for k in n:
				if p.has("em"):
					var x: Transform3D = p.em.call(k)
					if p.get("chao", false):
						x.origin.y += piso(x.origin.x, x.origin.z)
					mm.set_instance_transform(k, x)
				else:
					mm.set_instance_transform(k, Transform3D.IDENTITY)
				var a: Variant = p.get("atraso", 0.0)
				var espera: float = a.call(k) if a is Callable else float(a) * k
				var s: Variant = p.get("solta", 0.0)
				mm.set_instance_custom_data(k, Color(espera, rng.randf(), s.call(k) if s is Callable else float(s) * k, rng.randf()))
			var mat := _materia(no, tipo)
			_afina(mat, tipo, p, c)
			(no as MultiMeshInstance3D).material_override = mat
			q.mat = mat
			if tipo == "corpo": # o contorno de tinta, se o perfil o deixa
				var tr: ShaderMaterial = no.get_meta("mat_traco")
				mat.next_pass = tr if float(QualityProfiles.agora().traco) > 0.0 else null
				if mat.next_pass:
					tr.set_shader_parameter("cor_funda", c[0])
					for k: String in DO_TRACO:
						tr.set_shader_parameter(k, p.get(k, PADRAO.corpo[k]))
					q.traco = tr
		"halo":
			var mat := _materia(no, tipo)
			mat.set_shader_parameter("cor_meia", c[1])
			mat.set_shader_parameter("cor_clara", c[2])
			mat.set_shader_parameter("raios", p.get("raios", 0.0))
			(no as MeshInstance3D).material_override = mat
			q.mat = mat
		"aviso", "chao":
			var mat := _materia(no, tipo)
			var r: float = p.get("raio", raio)
			_afina(mat, tipo, p, c)
			mat.set_shader_parameter("raio", r)
			mat.set_shader_parameter("nivel_agua", MapaMundo.MAR)
			(no as MeshInstance3D).material_override = mat
			q.mat = mat
			q.medida = Vector3(r, 0.45 + r * 0.05, r * float(p.get("comprido", 1.0)))
		"faiscas", "fumo", "lascas":
			_sopra(no as GPUParticles3D, tipo, p, c)
		"luz":
			(no as OmniLight3D).light_color = p.get("tom", c[1])
			(no as OmniLight3D).omni_range = p.get("alcance", 7.0)
	_pecas.append(q)
	_anima(q)


## A matéria de um aviso no chão, para quem marca o chão sem ser um poder (EnemyAreas).
static func materia_de_aviso(no: Node3D) -> ShaderMaterial:
	return _materia(no, "aviso")


## Onde pôr uma marca redonda de raio `r`, deitada na encosta de `altura` (x, z).
static func deitado_em(onde: Vector3, r: float, altura: Callable) -> Transform3D:
	return _deitado(Transform3D(Basis.IDENTITY, onde), Vector3(r, 0.20 + r * 0.04, r), altura)


## A caixa de um desenho no chão, deitada na encosta: assim é baixa e não pinta quem está em cima.
func _deita(x: Transform3D, medida: Vector3) -> Transform3D:
	return _deitado(x, medida, chao)


static func _deitado(x: Transform3D, medida: Vector3, chao_em: Callable) -> Transform3D:
	var f := x.basis.x.normalized() * medida.x * 0.6
	var g := x.basis.z.normalized() * medida.z * 0.6
	var h := func(d: Vector3) -> Vector3:
		var o := x.origin + d
		return Vector3(o.x, chao_em.call(o.x, o.z), o.z)
	var a: Vector3 = h.call(f)
	var b: Vector3 = h.call(-f)
	var c: Vector3 = h.call(g)
	var e: Vector3 = h.call(-g)
	var eixo := (a - b).normalized()
	var cima := (c - e).cross(a - b).normalized()
	var meio := (a + b + c + e) * 0.25
	return Transform3D(Basis(eixo * medida.x, cima * medida.y, eixo.cross(cima) * medida.z), (meio + Vector3(x.origin.x, float(chao_em.call(x.origin.x, x.origin.z)), x.origin.z)) * 0.5)


func _afina(m: ShaderMaterial, tipo: String, p: Dictionary, c: Array) -> void:
	m.set_shader_parameter("cor_funda", c[0])
	m.set_shader_parameter("cor_meia", c[1])
	m.set_shader_parameter("cor_clara", c[2])
	var base: Dictionary = PADRAO["energia" if tipo == "veu" else tipo]
	for k: String in base:
		m.set_shader_parameter(k, p.get(k, base[k]))
	if tipo == "corpo" and not p.has("tinta") and FormasPoder.esculpida(p.f):
		m.set_shader_parameter("tinta", 1.0)


func _sopra(g: GPUParticles3D, tipo: String, p: Dictionary, c: Array) -> void:
	var m: ParticleProcessMaterial = g.process_material
	var sempre: bool = p.has("ate")
	g.one_shot = not sempre
	g.explosiveness = 0.0 if sempre else 0.95
	g.amount_ratio = p.get("quanto", 1.0)
	m.emission_sphere_radius = p.get("raio", 0.5)
	var v: Vector2 = p.get("v", Vector2(3, 9) if tipo != "fumo" else Vector2(0.4, 1.6))
	m.initial_velocity_min = v.x
	m.initial_velocity_max = v.y
	m.direction = p.get("dir", Vector3.UP)
	m.spread = p.get("espalha", 70.0)
	m.gravity = Vector3(0, p.get("peso", {"faiscas": -9.0, "fumo": 0.5, "lascas": -15.0}[tipo]), 0)
	m.radial_accel_min = p.get("radial", 0.0)
	m.radial_accel_max = m.radial_accel_min
	if tipo == "lascas":
		(g.material_override as ShaderMaterial).set_shader_parameter("cor", (c[1] as Color).lerp(c[0], 0.4))
		(g.material_override as ShaderMaterial).set_shader_parameter("brasa", (c[2] as Color) * float(p.get("brasa", 0.25)))
	else:
		if tipo == "faiscas":
			((g.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("cor_clara", c[2])
		var cor: Color = p.get("tom", (c[1] as Color).lerp(c[2], 0.35) if tipo == "faiscas" else (c[1] as Color).lerp(c[0], 0.40).lerp(c[2], 0.12))
		m.color = Color(cor.r, cor.g, cor.b, lerpf(0.72, 1.0, p.get("alfa", 1.0)))
	g.restart()
	g.emitting = true


func _anima(q: Dictionary) -> void:
	var no: Node3D = q.no
	var p: Dictionary = q.p
	var x := global_transform
	if p.has("anda"):
		x = x * (p.anda.call(t) as Transform3D)
	elif p.has("pos"):
		x = x * Transform3D(Basis.IDENTITY, p.pos)
	match q.tipo:
		"aviso", "chao":
			if not q.has("deitado") or p.has("anda"):
				q.deitado = _deita(x, q.medida)
			no.global_transform = q.deitado
			(q.mat as ShaderMaterial).set_shader_parameter("t", t)
		"corpo", "energia", "veu":
			no.global_transform = x
			(q.mat as ShaderMaterial).set_shader_parameter("t", t)
			if q.has("traco"):
				(q.traco as ShaderMaterial).set_shader_parameter("t", t)
			if p.has("quadros"): # bicho a galope: uma malha por pose
				var pose := posmod(int(t * float(p.quadros)) + int(p.get("fase", 0)), FormasPoder.QUADROS)
				if int(q.get("pose", 0)) != pose:
					q.pose = pose
					(no as MultiMeshInstance3D).multimesh.mesh = FormasPoder.da("%s_%d" % [p.f, pose])
			if p.has("cada"):
				var mm: MultiMesh = (no as MultiMeshInstance3D).multimesh
				for k in mm.visible_instance_count:
					mm.set_instance_transform(k, p.cada.call(k, t))
		"faiscas", "fumo", "lascas":
			no.global_transform = x
			if p.has("ate") and t > float(p.ate):
				(no as GPUParticles3D).emitting = false
		"halo":
			var h := _sobe_e_desce(p) * (0.94 + 0.06 * sin(t * 19.0))
			no.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * float(p.get("raio", 3.0)) * 2.0 * (0.7 + 0.3 * h)), x.origin)
			(q.mat as ShaderMaterial).set_shader_parameter("t", t)
			(q.mat as ShaderMaterial).set_shader_parameter("forca", float(p.get("forca", 1.0)) * h)
		"luz":
			no.global_transform = x
			(no as OmniLight3D).light_energy = float(p.get("forca", 3.0)) * _sobe_e_desce(p) * (0.9 + 0.1 * sin(t * 23.0))


## Acende em `entra` segundos e apaga-se em `sai`, para luzes e clarões.
func _sobe_e_desce(p: Dictionary) -> float:
	var sobe := clampf((t - float(p.get("de", 0.0))) / float(p.get("entra", 0.08)), 0.0, 1.0)
	var desce := 1.0 - clampf((t - float(p.ate)) / float(p.get("sai", 0.5)), 0.0, 1.0)
	return sobe * desce * desce


## Reflexo do herói, com o corpo dele: fica parado em guarda até se partir.
func _poe_reflexo(p: Dictionary) -> void:
	var h := dono as HeroiCalcada
	if h == null:
		return
	if _reflexo and _reflexo.quem != h.quem:
		_reflexo.queue_free()
		_reflexo = null
	if _reflexo == null:
		_reflexo = Figura.new()
		_reflexo.quem = h.quem
		add_child(_reflexo)
		_reflexo.top_level = true
	_reflexo.global_transform = Transform3D(h.global_basis.orthonormalized(), global_position)
	_reflexo.visible = true
	_reflexo.desfaz(0.0)
	_reflexo.tinge(Color(cores[1].r, cores[1].g, cores[1].b, 1.0))
	_reflexo.recorta(1.6)
	_reflexo.anda(0.0)
	_reflexo.faz("aparar_segura", {"entra": 0.0})
	get_tree().create_timer(float(p.ate) - t, false, true).timeout.connect(func() -> void:
		if _reflexo:
			_reflexo.visible = false)


func _exit_tree() -> void:
	for q in _pecas:
		if is_instance_valid(q.no):
			PoolManager.devolve(q.no)
	_pecas.clear()

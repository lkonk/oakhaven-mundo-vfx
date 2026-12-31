class_name EfeitosCalcada
extends EfeitosJogo
## Acrescenta aos efeitos do teste os que são só deste jogo.


func prepara() -> void:
	super()
	_faz("lua", 2, func() -> Node3D:
		var c := VfxForja.peca(self, VfxForja.crescente(1.0, 0.36, 4.6), VfxForja.energia(Color(0.05, 0.1, 0.25), Color(0.45, 0.62, 1.0), Color(0.95, 0.98, 1.0), {"corre": Vector2(0.4, 1.6), "escala": Vector2(3.0, 1.0), "forca": 0.9}))
		c.visible = false
		return c)
	_faz("lasca", 2, func() -> Node3D: return VfxForja.faiscas(self, 46, 0.62, Color(1.0, 0.86, 0.55), Vector2(5, 15), {"raio": 0.05, "espalha": 88.0, "gravidade": -17.0, "largo": 0.022, "longo": 0.5}))
	_faz("estrela", 2, func() -> Node3D:
		var c := VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("faisca_aparo"))
		c.visible = false
		return c)
	_faz("risco", 3, func() -> Node3D:
		var c := VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("corte_ar"))
		c.visible = false
		return c)
	_faz("tabua", 3, func() -> Node3D:
		var b := BoxMesh.new()
		b.size = Vector3(0.5, 0.14, 1.6)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.42, 0.25, 0.13)
		m.roughness = 0.9
		b.material = m
		var g := VfxForja.particulas(self, b, 18, 1.0, {"raio": 0.3, "espalha": 70.0, "gravidade": -15.0})
		var q: ParticleProcessMaterial = g.process_material
		q.scale_min = 0.2
		q.scale_max = 0.5
		q.initial_velocity_min = 3.0
		q.initial_velocity_max = 8.0
		q.angle_min = -180.0
		q.angle_max = 180.0
		q.scale_curve = VfxForja.curva([1.0, 1.0, 0.8, 0.0])
		return g)
	_faz("cinza", 3, func() -> Node3D: return VfxForja.faiscas(self, 44, 1.1, Color(1.0, 0.45, 0.12), Vector2(4, 11), {"raio": 0.5, "espalha": 75.0, "gravidade": -9.0, "largo": 0.04, "longo": 0.3}))


## Uma peça de madeira que se parte.
func lascas(onde: Vector3) -> void:
	_solta("tabua", onde)
	poeira(onde, 1.4)


## `em` é a matéria de quem levou: carne, metal ou alma (ou o nome antigo da espécie).
func golpe(onde: Vector3, dir: Vector3, em: String) -> void:
	super(onde, dir, {"alma": "espectro", "metal": "cavaleiro"}.get(em, em))


func fagulhas(onde: Vector3) -> void:
	_solta("cinza", onde + Vector3(0, 0.2, 0))
	_solta("pedra", onde)


func meia_lua(onde: Vector3, giro: float, raio: float, cor: Color) -> void:
	var c: MeshInstance3D = _tira("lua")
	c.global_position = onde
	c.rotation = Vector3(0.10, giro + 2.0, 0)
	c.scale = Vector3(raio, 1.0, raio)
	c.visible = true
	var m: ShaderMaterial = c.material_override
	m.set_shader_parameter("cor_meio", cor)
	var t := create_tween().set_parallel()
	t.tween_property(c, "rotation:y", giro - 1.4, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("corte", k), 0.08, 1.0, 0.34).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(func() -> void: c.visible = false)


## Aparo perfeito, em três camadas: a estrela branca do choque, as lascas de ferro e o ar que se abre.
func aparo_perfeito(onde: Vector3, giro: float) -> void:
	var c: MeshInstance3D = _tira("estrela")
	c.global_position = onde
	c.visible = true
	var m: ShaderMaterial = c.material_override
	m.set_shader_parameter("volta", randf_range(-0.5, 0.5))
	c.scale = Vector3.ONE * 2.1
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0, 1.0, 0.30)
	t.tween_callback(func() -> void: c.visible = false)
	var frente := Vector3(-sin(giro), 0.35, -cos(giro))
	_solta("lasca", onde, frente)
	_solta("aco", onde, Vector3(0, 0.6, 0) - frente)
	risco(onde, giro, randf_range(-0.5, 0.5), 2.3, Color(1.0, 0.90, 0.70))


## Um corte fino e direito no ar, virado para quem o deu. `tomba` em radianos.
func risco(onde: Vector3, giro: float, tomba: float, tamanho: float, cor: Color) -> void:
	var c: MeshInstance3D = _tira("risco")
	c.global_position = onde
	c.rotation = Vector3(0, giro, tomba)
	c.scale = Vector3(tamanho, tamanho * 0.42, 1)
	c.visible = true
	var m: ShaderMaterial = c.material_override
	m.set_shader_parameter("cor", cor)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0, 1.0, 0.24)
	t.tween_callback(func() -> void: c.visible = false)


## A execução: dois cortes cruzados, a matéria do inimigo e as lascas para o lado de lá.
func execucao(onde: Vector3, dir: Vector3, cor: Color, em: String) -> void:
	var giro := atan2(-dir.x, -dir.z)
	golpe(onde, -dir, em)
	golpe(onde, dir, em)
	_solta("lasca", onde, dir + Vector3(0, 0.3, 0))
	risco(onde - dir * 0.35, giro, 0.62, 3.6, cor)
	risco(onde - dir * 0.30, giro, -0.38, 2.8, Color(1.0, 0.55, 0.35))


## A arma mudou de forma: faíscas a correr do punho à ponta.
func estalo(de: Vector3, ate: Vector3, forte: bool) -> void:
	_solta("aco", de, (ate - de).normalized() + Vector3(0, 0.2, 0))
	_solta("aco", ate, (ate - de).normalized() + Vector3(0, 0.4, 0))
	brilho(de.lerp(ate, 0.4), 1.1 if forte else 0.7, Color(1.0, 0.72, 0.42))

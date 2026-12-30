class_name MundoCalcada
extends Node3D
## O mapa de 1 x 1 km: relevo, blocos, lugares, água, céu e clima. Não conhece regras do jogo.

const BASE := "res://mundo_vfx/mundo/mundo.tscn"
const CONFIG := preload("res://data/mundo_calcada.tres")

signal andou(quanto: float)

var config: MundoConfig = CONFIG
var mapa: TerrainGenerator
var blocos: ChunkStreamer
var lugares: LugaresCalcada
var atmosfera: AtmosferaMundo
const AGUA_DO_CEU := preload("res://mundo_vfx/dados/agua.tres") # a atmosfera escreve aqui a cor do céu

var fogos: Array[FogoCalcada] = []
var fogueiras := {} # id do lugar -> FogoCalcada
var arcas: Array[ArcaCalcada] = []
var folhas: Array[Node3D] = []
var portao: Node3D
var chuva := 0.0

var _velas: MeshInstance3D
var _agua: MeshInstance3D
var _clima: RegiaoCinema
var _nevoa: Array[GPUParticles3D] = []
var _grade_y := 0.0


func ergue(onde: Vector3) -> void:
	mapa = TerrainGenerator.new(config)
	lugares = LugaresCalcada.new()
	lugares.marca(mapa)
	_ceu()
	_mar()
	blocos = ChunkStreamer.new()
	add_child(blocos)
	blocos.prepara(mapa)
	andou.emit(0.15)
	await get_tree().process_frame
	lugares.ergue(self)
	_objetos()
	andou.emit(0.3)
	await get_tree().process_frame
	blocos.despacha(onde)
	var tudo := maxf(blocos.falta(), 1.0)
	while blocos.falta() > 0:
		blocos.despacha(onde)
		andou.emit(0.3 + 0.7 * (1.0 - blocos.falta() / tudo))
		await get_tree().process_frame


func altura(x: float, z: float) -> float:
	var h := blocos.altura(x, z) if blocos else NAN
	return h if not is_nan(h) else mapa.altura(x, z)


## Espera que o chão à volta de `p` esteja fino, antes de lá pôr alguém.
func espera_chao(p: Vector3) -> void:
	for i in 600:
		blocos.despacha(p)
		if blocos.firme(p):
			return
		await get_tree().process_frame


func sobre_ponte(p: Vector3) -> bool:
	for z in TerrainGenerator.PONTES:
		if absf(p.z - z) < 2.8 and absf(p.x - mapa.rio_x(z)) < 13.0:
			return true
	return false


func lugar_em(p: Vector3) -> Dictionary:
	for l in LugaresCalcada.LISTA:
		if (l.em as Vector2).distance_to(Vector2(p.x, p.z)) < float(l.raio):
			return l
	return {}


func _process(delta: float) -> void:
	if _velas:
		_velas.rotate_object_local(Vector3.BACK, delta * 0.32)


# ---------- Montagem ----------

func _ceu() -> void:
	var b := (load(BASE) as PackedScene).instantiate()
	atmosfera = b.get_node("Atmosfera")
	b.remove_child(atmosfera)
	b.free()
	for n in ["NevoaRio", "NevoaPantano"]:
		var g: GPUParticles3D = atmosfera.get_node(n)
		atmosfera.remove_child(g)
		g.free()
	var h: Array[AmbienteHora] = [preload("res://data/hora_dia.tres"), preload("res://data/hora_entardecer.tres"), preload("res://data/hora_noite.tres"), preload("res://data/hora_lua.tres")]
	atmosfera.horas = h
	add_child(atmosfera)
	atmosfera.hora_mudou.connect(func(_n: String) -> void: _sopra())
	_sopra()


func _sopra() -> void:
	if blocos:
		blocos.vento(Vector4(0.9, 0.0, 0.42, atmosfera.horas[atmosfera.atual].vento + chuva * 0.8))


func _mar() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(3200, 2600)
	p.subdivide_width = 24
	p.subdivide_depth = 24
	_agua = MeshInstance3D.new()
	_agua.mesh = p
	_agua.material_override = preload("res://data/agua_calcada.tres")
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua.position = Vector3(0, MapaRelevo.NIVEL_AGUA, 400)
	add_child(_agua)


func _objetos() -> void:
	for l in lugares.luzes:
		FogoCalcada.cria(self, FogoCalcada.Tipo.TOCHA, Vector3(l.x, mapa.altura(l.x, l.z), l.z))
	for l in lugares.fogos:
		var f := FogoCalcada.cria(self, FogoCalcada.Tipo.FOGO, Vector3(l.x, mapa.altura(l.x, l.z), l.z), false)
		f.id = "fogo%d" % fogos.size()
		fogos.append(f)
	for l in LugaresCalcada.LISTA:
		if l.has("fogueira"):
			var q: Vector2 = l.fogueira
			var f := FogoCalcada.cria(self, FogoCalcada.Tipo.FOGUEIRA, Vector3(q.x, mapa.altura(q.x, q.y), q.y), l.id == "portagem")
			f.id = l.id
			fogueiras[l.id] = f
		for i in (l.arcas as Array).size():
			var a: Array = l.arcas[i]
			var n := ArcaCalcada.new("%s_%d" % [l.id, i], a[2])
			add_child(n)
			n.position = Vector3(a[0], mapa.altura(a[0], a[1]), a[1])
			var c: Vector2 = l.em
			n.rotation.y = atan2(n.position.x - c.x, n.position.z - c.y)
			arcas.append(n)
	for f in LugaresCalcada.FOLHAS:
		var n := MeshInstance3D.new()
		n.mesh = PecasCalcada.da("estante")
		add_child(n)
		n.position = Vector3(f[0], mapa.altura(f[0], f[1]), f[1])
		n.rotation.y = PI
		n.visibility_range_end = 90.0
		folhas.append(n)
	# ponte: a mesma peça do teste, atravessada
	for z in TerrainGenerator.PONTES:
		var x := mapa.rio_x(z)
		var a := mapa.altura(x - 13.0, z)
		var b := mapa.altura(x + 13.0, z)
		var m := MeshInstance3D.new()
		m.mesh = FormasMundo.ponte(27.0, 5.4, 8.0)
		m.material_override = preload("res://mundo_vfx/dados/ponte.tres")
		add_child(m)
		m.position = Vector3(x, (a + b) * 0.5 - 0.12, z)
		m.rotation = Vector3(0, PI * 0.5, 0)
		m.rotate_object_local(Vector3.RIGHT, -atan2(b - a, 26.0))
		m.create_trimesh_collision()
	_velas = MeshInstance3D.new()
	_velas.mesh = PecasCalcada.da("velas_moinho")
	add_child(_velas)
	var t := Transform3D(Basis(Vector3.UP, 0.9), Vector3(254, mapa.altura(254, 34), 34))
	_velas.global_transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 9.9, -3.35))
	# nau encalhada, com o mesmo casco do trailer
	var r := RegiaoCinema.new()
	add_child(r)
	r._naufragio(Vector3(-234, -3.2, 302), 0.75, Vector2(0.08, 0.34), 30.0)
	_clima = r
	_grade()


## Grade do portão do mar: desce à noite. Leva pancada no lugar da cidade.
func _grade() -> void:
	portao = StaticBody3D.new()
	(portao as StaticBody3D).collision_layer = 1
	var s := PecasCalcada._st()
	for i in 9:
		PecasCalcada.tubo(s, Vector3(-2.4 + i * 0.6, 0.0, 0), Vector3(-2.4 + i * 0.6, 5.4, 0), 0.075, 0.075, 5, false)
	for y: float in [0.7, 1.9, 3.1, 4.3]:
		PecasCalcada.cx(s, Vector3(0, y, 0), Vector3(5.2, 0.14, 0.1))
	var m := MeshInstance3D.new()
	m.mesh = PecasCalcada._fecha([s, PecasCalcada.ferro()])
	portao.add_child(m)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(5.4, 5.6, 0.5)
	c.shape = b
	c.position.y = 2.8
	portao.add_child(c)
	add_child(portao)
	_grade_y = TerrainGenerator.ALTO_CIDADE
	portao.position = Vector3(0, _grade_y + 5.2, 122.6)


func grade(desce: bool, segundos := 1.6) -> void:
	var y := _grade_y if desce else _grade_y + 5.2
	if segundos <= 0.0:
		portao.position.y = y
		return
	create_tween().tween_property(portao, "position:y", y, segundos).set_trans(Tween.TRANS_BOUNCE if desce else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Chuva presa à câmara mas solta no mundo: os pingos não andam com quem joga.
func chove(quanto: float) -> void:
	chuva = quanto
	if quanto > 0.0 and _clima.clima == null:
		_clima._ar(700, 1.1, Vector2(0.016, 0.7), Color(0.5, 0.6, 0.68, 0.24), Vector3(-5, -24, 4), Vector3(17, 14, 17), true)
	if _clima.clima:
		_clima.clima.emitting = quanto > 0.0
	(ChunkStreamer.MAT_CHAO as ShaderMaterial).set_shader_parameter("molhado", quanto)
	_sopra()


func segue(p: Vector3, camara: Vector3, delta: float) -> void:
	blocos.segue(p, delta)
	var olho := get_viewport().get_camera_3d()
	FloraCalcada.olha(olho.global_position if olho else camara, p)
	(_agua.material_override as ShaderMaterial).set_shader_parameter("mundo_ceu", AGUA_DO_CEU.get_shader_parameter("mundo_ceu"))
	(atmosfera.get_node("Cinzas") as Node3D).global_position = p + Vector3(0, 6, 0)
	if _clima and _clima.clima:
		_clima.clima.global_position = camara + Vector3(0, 9, 0)

class_name MundoCalcada
extends Node3D
## O mundo de 6 x 6 km com o que nele se usa: fogos, fogueiras, arcas, folhas, portão e chuva.
## O que só se vê (chão, construções, flora, céu) está em CenarioAventura. Não conhece regras do jogo.

signal andou(quanto: float)

## Vão da grade: onde assenta e quanto sobe para se passar por baixo.
const GRADE := Vector3(0, 0, -0.55)
const GRADE_SOBE := 3.55
## Mais longe do que isto as peças soltas nem se desenham.
const PERTO := 150.0

var cenario: CenarioAventura
var mapa: MapaMundo
var atmosfera: BiomeAtmosphere

var fogos: Array[FogoCalcada] = []
var fogueiras := {} # id do lugar -> FogoCalcada
var arcas: Array[ArcaCalcada] = []
var folhas: Array[Node3D] = []
var portao: Node3D
var a_cavalo := false
var chuva := 0.0

var _clima: RegiaoCinema
var _a_viajar := false
var _soltos: Array[Node3D] = []
var _vez := 0


func ergue(onde: Vector3) -> void:
	cenario = CenarioAventura.new()
	add_child(cenario)
	cenario.ergue()
	mapa = cenario.mapa
	atmosfera = cenario.ar
	andou.emit(0.2)
	await get_tree().process_frame
	_objetos()
	_grade()
	_clima = RegiaoCinema.new()
	add_child(_clima)
	andou.emit(0.3)
	var antes := 0
	while not cenario.pronto(onde) and antes < 900:
		cenario.segue(onde, onde + Vector3(0, 3, 0), 0.016, true)
		antes += 1
		andou.emit(0.3 + 0.7 * (1.0 - exp(-antes / 60.0)))
		await get_tree().process_frame


## Volta a ler o perfil de qualidade.
func ajusta() -> void:
	cenario.ajusta()


## Altura do piso: tabuleiro de ponte, se houver, ou o chão.
func altura(x: float, z: float) -> float:
	if z < -2000.0: # dentro de uma masmorra
		return FundoCalcada.SITIO.y
	var t := mapa.tabuleiro(x, z)
	var h := mapa.altura(x, z)
	return h if is_nan(t) else maxf(h, t)


func firme(p: Vector3) -> bool:
	if z_fundo(p):
		return true
	return cenario.relevo.firme(p)


## Espera que o chão e as paredes à volta de `p` existam, antes de lá pôr alguém.
## Longe de tudo, à espera de quem desce.
func z_fundo(p: Vector3) -> bool:
	return FundoCalcada.dentro(p)


## Apaga o céu e acende a pedra.
func desce(tom: Color, luz: Color) -> void:
	cenario.visible = false
	atmosfera.gruta = tom.lerp(luz, 0.35)
	atmosfera.refaz()


func sobe() -> void:
	cenario.visible = true
	atmosfera.gruta = Color.BLACK
	atmosfera.refaz()


func espera_chao(p: Vector3) -> void:
	if z_fundo(p):
		return
	atmosfera.salta(p)
	_a_viajar = true # até lá chegar, quem manda no carregamento é o destino
	var q := Vector3(p.x, altura(p.x, p.z), p.z)
	for i in 900:
		cenario.segue(q, q + Vector3(0, 3, 0), 0.016, true)
		if cenario.pronto(q):
			break
		await get_tree().process_frame
	_a_viajar = false


func sobre_ponte(p: Vector3) -> bool:
	var t := mapa.tabuleiro(p.x, p.z)
	return not is_nan(t) and absf(p.y - t) < 1.5


func lugar_em(p: Vector3) -> Dictionary:
	return LugaresCalcada.em(Vector2(p.x, p.z))


## Pousa em chão livre perto de (x, z). `teto` é a altura certa, quando assenta numa construção.
func pousa(x: float, z: float, folga := 0.8, teto: Variant = null) -> Vector3:
	if teto != null:
		return Vector3(x, float(teto), z)
	if z < -2000.0:
		return Vector3(x, FundoCalcada.SITIO.y, z)
	var q := mapa.livre_perto(Vector2(x, z), folga, 14.0)
	return Vector3(q.x, altura(q.x, q.z), q.z)


# ---------- Montagem ----------

func _objetos() -> void:
	for f: Array in LugaresCalcada.FOGOS:
		var y: float = f[1] if f[1] != null else altura(f[0], f[2])
		var n := FogoCalcada.cria(self, FogoCalcada.Tipo.FOGO, Vector3(f[0], y, f[2]), false)
		n.id = "fogo%d" % fogos.size()
		fogos.append(n)
	for l in LugaresCalcada.LISTA:
		if l.has("fogueira"):
			var q: Vector2 = l.fogueira
			var f := FogoCalcada.cria(self, FogoCalcada.Tipo.FOGUEIRA, pousa(q.x, q.y, 1.2), l.id == "portagem")
			f.id = l.id
			# os lugares passam a saber o sítio exato, para se viajar para lá
			l.fogueira = Vector2(f.position.x, f.position.z)
			fogueiras[l.id] = f
			_soltos.append(f)
		var arc: Array = l.arcas
		for i in arc.size():
			_arca("%s_%d" % [l.id, i], arc[i], l.em)
	EstandartesMundo.ergue(self)
	for i in LugaresCalcada.SOLTAS.size():
		var a: Array = LugaresCalcada.SOLTAS[i]
		_arca("solta_%d" % i, a, Vector2(a[0], a[1] + 1.0))
	for f: Array in LugaresCalcada.FOLHAS:
		var n := MeshInstance3D.new()
		n.mesh = PecasCalcada.da("estante")
		add_child(n)
		n.position = pousa(f[0], f[1], 0.7)
		n.rotation.y = PI
		n.visibility_range_end = 90.0
		folhas.append(n)
	for n in _soltos:
		n.visible = false


func _arca(id: String, a: Array, meio: Vector2) -> void:
	var n := ArcaCalcada.new(id, a[2])
	add_child(n)
	n.position = pousa(a[0], a[1], 0.9, a[3] if a.size() > 3 else null)
	n.rotation.y = atan2(n.position.x - meio.x, n.position.z - meio.y)
	arcas.append(n)
	_soltos.append(n)


## Grade do portão do mar: desce à noite e leva pancada no lugar da cidade.
func _grade() -> void:
	portao = StaticBody3D.new()
	(portao as StaticBody3D).collision_layer = 1
	var m := MeshInstance3D.new()
	m.mesh = load("res://world/obras/grade.res")
	m.material_override = cenario.mats.obra
	portao.add_child(m)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(5.0, 3.6, 0.4)
	c.shape = b
	c.position.y = 1.8
	portao.add_child(c)
	add_child(portao)
	grade(false, 0.0)


func grade(desce: bool, segundos := 1.6) -> void:
	var y := GRADE.y if desce else GRADE.y + GRADE_SOBE
	portao.position = Vector3(GRADE.x, portao.position.y, GRADE.z)
	portao.visible = true
	if segundos <= 0.0:
		portao.position.y = y
		portao.visible = desce
		return
	var t := create_tween()
	t.tween_property(portao, "position:y", y, segundos).set_trans(Tween.TRANS_BOUNCE if desce else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not desce: # em cima fica dentro da parede
		t.tween_callback(portao.hide)


## Chuva presa à câmara mas solta no mundo: os pingos não andam com quem joga.
func chove(quanto: float) -> void:
	chuva = quanto
	if quanto > 0.0 and _clima.clima == null:
		_clima._ar(700, 1.1, Vector2(0.016, 0.7), Color(0.5, 0.6, 0.68, 0.24), Vector3(-5, -24, 4), Vector3(17, 14, 17), true)
	if _clima.clima:
		_clima.clima.emitting = quanto > 0.0
	atmosfera.chove(quanto)


func segue(p: Vector3, camara: Vector3, delta: float) -> void:
	if not _a_viajar:
		var olho := get_viewport().get_camera_3d()
		cenario.a_cavalo = a_cavalo
		cenario.relva.abre = 2.1 if a_cavalo else 1.25
		cenario.segue(p, olho.global_position if olho else camara, delta)
	for i in 18: # fogueiras e arcas longe não gastam luz nem desenho
		_vez = (_vez + 1) % _soltos.size()
		var n := _soltos[_vez]
		n.visible = n.global_position.distance_squared_to(p) < PERTO * PERTO
	if _clima.clima:
		_clima.clima.global_position = camara + Vector3(0, 9, 0)

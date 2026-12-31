class_name RelvaMundo
extends Node3D
## Cinco tapetes de relva (dos pés ao longe) e dois de flores. Cada casa é um grupo de tufos que se muda
## para a frente quando se anda; quem decide o tamanho e a cor é o shader, pelas cartas do mundo.

const CASA := 12.0
const AOS_PES := 11.0
const ANDA := 3.0 ## metros que se anda até se voltar a escolher as casas

class Tapete:
	var de := 0.0
	var ate := 0.0
	var nos: Array[MultiMeshInstance3D] = []
	var casa := 12.0
	var em := Vector2(1e9, 0)
	var mat: ShaderMaterial

## Até onde a relva se abre à volta de quem passa: 1,25 m a pé, mais a cavalo.
var abre := 1.25
var mapa: MapaMundo
var tapetes: Array[Tapete] = []
var _base: ShaderMaterial
var _carta: Image ## a carta da relva: o alfa diz quanta cresce
var _tingia: Array[bool] = [false, false]


func prepara(m: MapaMundo, mat: ShaderMaterial, densidade: float, alcance: float) -> void:
	mapa = m
	_base = mat
	if _carta == null:
		_carta = (mat.get_shader_parameter("relva") as Texture2D).get_image()
		if _carta and _carta.is_compressed() and _carta.decompress() != OK:
			_carta = null
	for t in tapetes:
		for n in t.nos:
			n.queue_free()
	tapetes.clear()
	var perto := clampf(14.0 + 16.0 * densidade, 14.0, 30.0)
	var meio := clampf(alcance * 0.42, 26.0, 74.0)
	var fino := 1 if densidade > 0.9 else 0 # nos perfis altos cada lâmina dobra-se em mais um sítio
	# aos pés a lâmina dobra-se bem; dali para lá são os mesmos tufos, no mesmo sítio, com metade dos triângulos
	_tapete(_tufo(6, 0.62, 0.031, 2 + fino), int(155 * densidade), CASA * 0.5, 0.0, AOS_PES, 1.0, false, 77)
	_tapete(_tufo(6, 0.62, 0.034, 1), int(155 * densidade), CASA * 0.5, AOS_PES - 3.0, perto, 1.0, false, 77)
	_tapete(_tufo(5, 0.66, 0.053, 1 + fino), int(190 * (0.4 + 0.6 * densidade)), CASA, perto - 4.0, minf(perto + 14.0, meio), 1.15, false, 79)
	if meio > perto + 16.0:
		_tapete(_tufo(5, 0.66, 0.086, 0), int(190 * (0.4 + 0.6 * densidade)), CASA, perto + 11.0, meio, 1.15, false, 79)
	_tapete(_tufo(5, 0.8, 0.13, 0), int(260 * (0.4 + 0.6 * densidade)), CASA * 2.0, meio - 6.0, alcance, 1.5, false)
	_tapete(_flor(5), int(150 * densidade), CASA, 0.0, 16.0, 1.0, true, 80)
	_tapete(_flor(2), int(150 * densidade), CASA, 13.0, meio * 0.8, 1.0, true, 80)


func _tapete(malha: ArrayMesh, quantos: int, casa: float, de: float, ate: float, grosso: float, flores: bool, semente := 0) -> void:
	if quantos < 1:
		return
	var t := Tapete.new()
	t.de = de
	t.ate = ate
	t.casa = casa
	t.mat = _base.duplicate()
	t.mat.set_shader_parameter("de", de)
	t.mat.set_shader_parameter("ate", ate)
	t.mat.set_shader_parameter("grosso", grosso)
	t.mat.set_shader_parameter("flores", flores)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = quantos
	var r := RandomNumberGenerator.new()
	r.seed = semente if semente > 0 else 77 + tapetes.size()
	var lado := ceili(sqrt(quantos))
	for i in quantos:
		var p := Vector2((i % lado + r.randf()) / lado, (i / lado + r.randf()) / lado) * casa
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.75, 1.3))
		mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, 0, p.y)))
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), 0, 0))
	var n := ceili((ate + ANDA) / t.casa) * 2 + 1
	for k in n * n:
		var c := MultiMeshInstance3D.new()
		c.multimesh = mm
		c.material_override = t.mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.visible = false
		add_child(c)
		t.nos.append(c)
	tapetes.append(t)


func segue(olho: Vector3, pes: Vector3) -> void:
	for t in tapetes:
		t.mat.set_shader_parameter("olho", olho)
		t.mat.set_shader_parameter("pisa", Vector4(pes.x, pes.y, pes.z, abre))
		var c := Vector2i(int(floorf(olho.x / t.casa)), int(floorf(olho.z / t.casa)))
		if t.em.distance_to(Vector2(olho.x, olho.z)) < ANDA:
			continue
		t.em = Vector2(olho.x, olho.z)
		var lado := int(sqrt(t.nos.size()))
		var m := lado / 2
		# cada casa do mundo calha sempre no mesmo nó: só se mudam as da beira
		for k in lado:
			for i in lado:
				var q := c + Vector2i(i - m, k - m)
				var no := t.nos[posmod(q.y, lado) * lado + posmod(q.x, lado)]
				var o := Vector2(q) * t.casa
				var meio := o + Vector2.ONE * t.casa * 0.5
				var d := meio.distance_to(Vector2(olho.x, olho.z))
				if d > t.ate + t.casa * 0.71 + ANDA or d < t.de - 3.0 - t.casa * 0.71 - ANDA:
					no.visible = false
					continue
				if not _cresce(o, t.casa):
					no.visible = false
					continue
				var h := [mapa.chao(meio.x, meio.y), mapa.chao(o.x, o.y), mapa.chao(o.x + t.casa, o.y), mapa.chao(o.x, o.y + t.casa), mapa.chao(o.x + t.casa, o.y + t.casa)]
				no.visible = true
				no.position = Vector3(o.x, 0, o.y)
				no.custom_aabb = AABB(Vector3(-1, float(h.min()) - 2.0, -1), Vector3(t.casa + 2.0, float(h.max()) - float(h.min()) + 5.0, t.casa + 2.0))


## Nasce relva nalgum ponto desta casa? No mar, na neve funda e nas praças o tapete nem se desenha.
func _cresce(o: Vector2, l: float) -> bool:
	if _carta == null:
		return true
	for k in 4:
		for i in 4:
			var q := MapaMundo.uv(o + Vector2(i, k) * l / 3.0) * Vector2(_carta.get_size())
			var p := Vector2i(clampi(int(q.x), 0, _carta.get_width() - 1), clampi(int(q.y), 0, _carta.get_height() - 1))
			if _carta.get_pixelv(p).a > 0.09 and mapa.chao(o.x + i * l / 3.0, o.y + k * l / 3.0) > -0.3:
				return true
	return false


## Lâminas curvas em leque; a cor vermelha guarda a altura (0 no pé, 1 na ponta).
static func _tufo(laminas: int, alto: float, larg: float, partes: int) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in laminas:
		var a := TAU * i / laminas + r.randf() * 0.9
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x)
		var o := d * r.randf_range(0.02, 0.16)
		var h := alto * r.randf_range(0.62, 1.12)
		var cai := r.randf_range(0.22, 0.6) * h
		var ant: Array[Vector3] = []
		for q in partes + 1:
			var t := float(q) / (partes + 1)
			var c := o + d * cai * t * t + Vector3.UP * h * t * (1.0 - 0.12 * t)
			var w := larg * (1.0 - t * 0.55)
			var ago: Array[Vector3] = [c - l * w, c + l * w]
			if q > 0:
				var t0 := float(q - 1) / (partes + 1)
				for v: Array in [[ant[0], t0], [ant[1], t0], [ago[0], t], [ant[1], t0], [ago[1], t], [ago[0], t]]:
					s.set_color(Color(v[1], v[1], v[1]))
					s.add_vertex(v[0])
			ant = ago
		var tp := float(partes) / (partes + 1)
		var p := o + d * cai + Vector3.UP * h * 0.88
		for v: Array in [[ant[0], tp], [ant[1], tp], [p, 1.0]]:
			s.set_color(Color(v[1], v[1], v[1]))
			s.add_vertex(v[0])
	return s.commit()


## `petalas`: cinco ao perto; ao longe bastam duas, largas.
static func _flor(petalas: int) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 4:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.04, 0.4)
		var h := r.randf_range(0.42, 0.74)
		var q := r.randf_range(0.05, 0.085) * (1.0 if petalas > 2 else 1.35)
		s.set_color(Color(0.1, 0.1, 0.1))
		s.add_vertex(o - Vector3(0.01, 0, 0))
		s.add_vertex(o + Vector3(0.01, 0, 0))
		s.add_vertex(o + Vector3.UP * h)
		for k in petalas:
			var e := TAU * k / petalas + a
			s.set_color(Color(0.6, 0.6, 0.6))
			s.add_vertex(o + Vector3.UP * (h - 0.02))
			s.set_color(Color(1, 1, 1))
			s.add_vertex(o + Vector3(cos(e - 0.52) * q, h + 0.045, sin(e - 0.52) * q))
			s.add_vertex(o + Vector3(cos(e + 0.52) * q, h + 0.045, sin(e + 0.52) * q))
	return s.commit()


# ---------- Clareiras da magia ----------

static var _clareiras: Array[Dictionary] = []


## Um poder deita a relva à volta de `onde` e tinge-a, para se ver o que ele faz no chão. Só as duas mais novas contam.
## Com `rumo` e `longe` é um corredor.
static func clareira(onde: Vector3, raio: float, cor: Color, de: float, dura: float, rumo := Vector3.ZERO, longe := 0.0) -> void:
	_clareiras.push_front({"onde": onde, "raio": raio, "cor": cor, "t": -de, "dura": dura, "corre": Vector4(rumo.x, rumo.z, longe, 0.0)})
	if _clareiras.size() > 2:
		_clareiras.resize(2)


static func fecha_clareiras() -> void:
	_clareiras.clear()


func _process(delta: float) -> void:
	for c in _clareiras:
		c.t += delta
	_clareiras = _clareiras.filter(func(c: Dictionary) -> bool: return c.t < c.dura + 2.5)
	for k in 2:
		var ha := k < _clareiras.size()
		var letra: String = ["a", "b"][k]
		var tinta := Vector4.ZERO
		if ha:
			var c := _clareiras[k]
			var q := smoothstep(0.0, 0.25, float(c.t)) * smoothstep(float(c.dura) + 2.5, float(c.dura), float(c.t))
			tinta = Vector4(c.cor.r, c.cor.g, c.cor.b, q)
			for t in tapetes:
				t.mat.set_shader_parameter("poder_" + letra, Vector4(c.onde.x, c.onde.y, c.onde.z, c.raio))
				t.mat.set_shader_parameter("corre_" + letra, c.corre)
		if ha or _tingia[k]:
			for t in tapetes:
				t.mat.set_shader_parameter("tinta_" + letra, tinta)
		_tingia[k] = ha

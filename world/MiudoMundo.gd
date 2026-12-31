class_name MiudoMundo
extends Node3D
## O que está caído no chão, em casas de 32 m à volta de quem joga: um MultiMeshInstance3D por espécie e por casa,
## com `visibility_range_begin`/`end`. Nada disto tem colisão. Quantos, onde e até onde: data/densidade.json.
## O sítio de cada coisa sai de contas com a casa: volta-se lá e está tudo na mesma.

const CASA := 32.0
const DADOS := "res://data/densidade.json"

class Especie:
	var nome := ""
	var por := 1
	var de := Vector2i(1, 1)
	var raio := 1.0
	var onde: Array = []
	var so: Array = []
	var menos: Array = []
	var escala := Vector2.ONE
	var ate := 40.0
	var longe := 0.0 ## a partir daqui serve a malha simples; 0 = não tem
	var malhas: Array[ArrayMesh] = []
	var mats: Array[ShaderMaterial] = []

var especies: Array[Especie] = []
var densidade := 1.0
var alcance := 1.0
var _mapa: MapaMundo
var _flora: FloraMundo
var _base: ShaderMaterial
var _casas := {} ## Vector2i -> Array de nós
var _tarefas := {} ## id -> [casa, resultado]
var _fila: Array[Vector2i] = []
var _em := Vector2i(1 << 20, 0)
var _maior := 0.0


func prepara(m: MapaMundo, flora: FloraMundo, mat: ShaderMaterial) -> void:
	name = "Miudo"
	_mapa = m
	_flora = flora
	_base = mat
	var tudo: Dictionary = (load(DADOS) as JSON).data.miudo
	for nome: String in tudo:
		if nome == "_":
			continue
		var q: Dictionary = tudo[nome]
		var e := Especie.new()
		e.nome = nome
		e.por = int(q.por)
		e.de = Vector2i(int(q.de[0]), int(q.de[1]))
		e.raio = q.raio
		e.onde = q.onde
		e.so = q.get("so", [])
		e.menos = q.get("menos", [])
		e.escala = Vector2(q.escala[0], q.escala[1])
		e.ate = q.ate
		e.longe = q.get("longe", 0.0)
		e.malhas.append(MiudoFormas.da(nome, true))
		if e.longe > 0.0:
			e.malhas.append(MiudoFormas.da(nome, false))
		for i in e.malhas.size():
			e.mats.append(mat.duplicate() as ShaderMaterial)
		especies.append(e)


## `d` é a densidade do perfil (0 a 1); `r` encurta ou estica os alcances.
func ajusta(d: float, r: float) -> void:
	limpa()
	densidade = d
	alcance = r
	_maior = 0.0
	for e in especies:
		_maior = maxf(_maior, e.ate * r)
		for i in e.mats.size():
			e.mats[i].set_shader_parameter("de", e.longe * r if i == 1 else 0.0)
			e.mats[i].set_shader_parameter("ate", e.longe * r if i == 0 and e.longe > 0.0 else e.ate * r)


func materiais() -> Array[ShaderMaterial]:
	var r: Array[ShaderMaterial] = []
	for e in especies:
		r.append_array(e.mats)
	return r


func limpa() -> void:
	for t: int in _tarefas:
		WorkerThreadPool.wait_for_task_completion(t)
	_tarefas.clear()
	_fila.clear()
	for l: Array in _casas.values():
		for n: Node in l:
			n.queue_free()
	_casas.clear()
	_em = Vector2i(1 << 20, 0)


func _exit_tree() -> void:
	for t: int in _tarefas:
		WorkerThreadPool.wait_for_task_completion(t)


func segue(olho: Vector3, tudo := false) -> void:
	for e in especies:
		for m in e.mats:
			m.set_shader_parameter("olho", olho)
	var c := Vector2i(int(floorf(olho.x / CASA)), int(floorf(olho.z / CASA)))
	if c != _em:
		_em = c
		_decide(olho)
	while _tarefas.size() < (4 if tudo else 1) and not _fila.is_empty():
		var k: Vector2i = _fila.pop_front()
		var caixa := [k, null]
		_tarefas[WorkerThreadPool.add_task(func() -> void: caixa[1] = espalha(k))] = caixa
	for id: int in _tarefas.keys():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			var x: Array = _tarefas[id]
			_tarefas.erase(id)
			_monta(x[0], x[1])
			if not tudo:
				break


func falta() -> int:
	return _fila.size() + _tarefas.size()


func _decide(olho: Vector3) -> void:
	var p := Vector2(olho.x, olho.z)
	var a_caminho := _tarefas.values().map(func(x: Array) -> Vector2i: return x[0])
	_fila.clear()
	var r := ceili(_maior / CASA)
	for z in range(-r, r + 1):
		for x in range(-r, r + 1):
			var k := _em + Vector2i(x, z)
			if not _casas.has(k) and not k in a_caminho and _longe(k, p) < _maior:
				_fila.append(k)
	_fila.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _longe(a, p) < _longe(b, p))
	for k: Vector2i in _casas.keys():
		if _longe(k, p) > _maior + CASA:
			for n: Node in _casas[k]:
				n.queue_free()
			_casas.erase(k)


static func _longe(k: Vector2i, p: Vector2) -> float:
	var a := Vector2(k) * CASA
	return p.distance_to(p.clamp(a, a + Vector2.ONE * CASA))


## O que há numa casa: {índice da espécie: transformações}. Corre fora do fio principal.
func espalha(k: Vector2i) -> Dictionary:
	var r := {}
	var canto := Vector2(k) * CASA
	var meio := canto + Vector2.ONE * CASA * 0.5
	var terra := _mapa.terra(meio.x, meio.y)
	var s := RandomNumberGenerator.new()
	var copas := _flora.copas(Vector3(meio.x, 0, meio.y), CASA * 0.75) if _flora else ([] as Array[Vector4])
	for i in especies.size():
		var e := especies[i]
		if (not e.so.is_empty() and not terra in e.so) or terra in e.menos:
			continue
		s.seed = hash([k.x, k.y, e.nome])
		var l := PackedFloat32Array()
		var grupos := int(e.por * densidade + s.randf())
		for g in grupos:
			var c := _centro(e, canto, copas, s)
			if c.x == INF:
				continue
			for n in s.randi_range(e.de.x, e.de.y):
				var q := c + Vector2.from_angle(s.randf() * TAU) * e.raio * sqrt(s.randf())
				var h := _mapa.chao(q.x, q.y)
				if h < MapaMundo.MAR - 0.1 or not is_nan(_mapa.tabuleiro(q.x, q.y)) or _mapa.ocupado(q.x, q.y, 0.1):
					continue
				if _mapa.ate_estrada(q.x, q.y) < (4.6 if e.nome in ["penedos", "troncos"] else 2.4) and e.nome != "seixos":
					continue
				var nor := _mapa.normal(q.x, q.y)
				var t := s.randf_range(e.escala.x, e.escala.y)
				var b := (Basis(Quaternion(Vector3.UP, nor)) * Basis(Vector3.UP, s.randf() * TAU)).scaled(Vector3.ONE * t)
				l.append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, q.x, b.x.y, b.y.y, b.z.y, h - 0.02, b.x.z, b.y.z, b.z.z, q.y]))
		if not l.is_empty():
			r[i] = l
	return r


## Um sítio da casa que sirva a esta espécie; x infinito se em poucas tentativas não houver.
func _centro(e: Especie, canto: Vector2, copas: Array[Vector4], s: RandomNumberGenerator) -> Vector2:
	for i in 6:
		var q := canto + Vector2(s.randf(), s.randf()) * CASA
		var quer: String = e.onde[s.randi() % e.onde.size()]
		match quer:
			"mata":
				if copas.is_empty():
					continue
				var a := copas[s.randi() % copas.size()]
				q = Vector2(a.x, a.z) + Vector2.from_angle(s.randf() * TAU) * s.randf_range(0.9, 4.5)
				if not Rect2(canto, Vector2.ONE * CASA).has_point(q):
					continue
			"estrada":
				var v := _mapa.ate_estrada(q.x, q.y)
				if v < 1.4 or v > 7.0:
					continue
			"parede":
				if not _mapa.ocupado(q.x, q.y, 2.4) or _mapa.ocupado(q.x, q.y, 0.3):
					continue
			"praia":
				var h := _mapa.chao(q.x, q.y)
				if h < MapaMundo.MAR or h > 1.6:
					continue
			"rocha":
				var y := _mapa.normal(q.x, q.y).y
				if y > 0.94 or y < 0.70:
					continue
			_:
				if _mapa.normal(q.x, q.y).y < 0.88 or _mapa.ate_estrada(q.x, q.y) < 2.5:
					continue
		return q
	return Vector2(INF, 0)


func _monta(k: Vector2i, dados: Dictionary) -> void:
	var nos := []
	for i: int in dados:
		var e := especies[i]
		var l: PackedFloat32Array = dados[i]
		for v in e.malhas.size():
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.mesh = e.malhas[v]
			m.instance_count = l.size() / 12
			m.buffer = l
			var n := MultiMeshInstance3D.new()
			n.multimesh = m
			n.material_override = e.mats[v]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			# o Godot mede ao centro da caixa: a folga é meia diagonal da casa. O fim suave faz-se no shader
			n.visibility_range_begin = maxf(e.longe * alcance - CASA * 0.75, 0.0) if v == 1 else 0.0
			n.visibility_range_begin_margin = 2.0 if v == 1 else 0.0
			n.visibility_range_end = (e.longe if v == 0 and e.longe > 0.0 else e.ate) * alcance + CASA * 0.75
			n.visibility_range_end_margin = 2.0
			add_child(n)
			nos.append(n)
	_casas[k] = nos

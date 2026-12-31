class_name ObjetosFisicos
extends Node3D
## Barris e caixotes que os feitiços puxam, erguem e atiram, e que as armas empurram e partem.
## Uma reserva pequena de RigidBody3D muda-se para o lugar onde o herói está; fora dela não custa nada.
## Não travam ninguém: quem passa por eles desvia-os.

## Quantos por perfil de desempenho (Mínimo a Máximo).
const QUANTOS: Array[int] = [6, 8, 12, 14, 16]
const POR_SITIO := 5
const CAMADA := 16
const ACORDA := 46.0
const LARGA := 80.0
## Pressa (m/s) a partir da qual magoa quem apanha, e a partir da qual se parte contra a pedra.
const FERE := 5.0
const PARTE := 9.0
const PECAS: Array[String] = ["barril_solto", "caixote", "barril_solto", "barril_breu", "caixote"]


class Objeto:
	extends RigidBody3D
	var peca := ""
	var sitio := ""
	var forma: CollisionShape3D
	var malha: MeshInstance3D
	var vida := 2.0
	var ergue := 0.0 # segundos que ainda flutua
	var lancado := 0.0 # segundos em que fere quem apanha
	var feridos: Array[InimigoCalcada] = []


var jogo: JogoCalcada
var _todos: Array[Objeto] = []
var _partidos := {} # [lugar, k] -> dia em que se partiu
var _ve := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	for i in QUANTOS[clampi(OpcoesCalcada.perfil, 0, QUANTOS.size() - 1)]:
		var o := Objeto.new()
		o.collision_layer = CAMADA
		o.collision_mask = 1 | CAMADA
		o.mass = 14.0
		o.continuous_cd = true
		o.can_sleep = true
		o.angular_damp = 1.6
		o.linear_damp = 0.25
		o.freeze = true
		o.visible = false
		o.forma = CollisionShape3D.new()
		o.add_child(o.forma)
		o.malha = MeshInstance3D.new()
		o.add_child(o.malha)
		o.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(o)
		_todos.append(o)


func recolhe_tudo() -> void:
	for o in _todos:
		_recolhe(o)


func vivos() -> Array[Objeto]:
	return _todos.filter(func(o: Objeto) -> bool: return o.visible)


func _recolhe(o: Objeto) -> void:
	o.visible = false
	o.freeze = true
	o.sitio = ""
	o.process_mode = Node.PROCESS_MODE_DISABLED
	o.global_position = Vector3(0, -400, 0)


## Põe um objeto pronto a usar. Devolve null se a reserva acabou.
func poe(peca: String, onde: Vector3, giro := 0.0, sitio := "") -> Objeto:
	for o in _todos:
		if o.visible:
			continue
		o.peca = peca
		o.sitio = sitio
		o.malha.mesh = PecasCalcada.da(peca)
		if peca == "caixote":
			var b := BoxShape3D.new()
			b.size = Vector3.ONE * 0.7
			o.forma.shape = b
		else:
			var c := CylinderShape3D.new()
			c.radius = 0.37
			c.height = 0.92
			o.forma.shape = c
		o.vida = 2.0
		o.ergue = 0.0
		o.lancado = 0.0
		o.gravity_scale = 1.4
		o.process_mode = Node.PROCESS_MODE_INHERIT
		o.global_transform = Transform3D(Basis(Vector3.UP, giro), onde)
		o.linear_velocity = Vector3.ZERO
		o.angular_velocity = Vector3.ZERO
		o.visible = true
		o.freeze = false
		o.sleeping = true
		return o
	return null


func _physics_process(delta: float) -> void:
	if jogo == null or not jogo.pronto:
		return
	_ve -= delta
	if _ve <= 0.0:
		_ve = 0.7
		_acerta_sitios()
	var h := jogo.heroi
	for o in _todos:
		if not o.visible:
			continue
		if o.ergue > 0.0:
			o.ergue -= delta
			var chao := jogo.mundo.altura(o.global_position.x, o.global_position.z)
			o.linear_velocity.y = lerpf(o.linear_velocity.y, (chao + 2.0 - o.global_position.y) * 3.0, 1.0 - exp(-6.0 * delta))
			o.linear_velocity.x *= exp(-1.5 * delta)
			o.linear_velocity.z *= exp(-1.5 * delta)
			if o.ergue <= 0.0:
				o.gravity_scale = 1.4
		var v := o.linear_velocity.length()
		if o.lancado > 0.0:
			o.lancado -= delta
			_voa(o, v)
			if not o.visible:
				continue
		elif not o.sleeping and o.global_position.y < jogo.mundo.altura(o.global_position.x, o.global_position.z) - 1.5:
			_recolhe(o)
			continue
		# quem passa desvia-os, sem ficar preso
		var d := (o.global_position - h.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.85 and absf(o.global_position.y - h.global_position.y) < 1.6 and h.velocity.length() > 0.8:
			o.apply_central_impulse(d.normalized() * o.mass * 22.0 * delta * clampf(h.velocity.length() / 3.0, 0.5, 2.0))


## A voar: apanha inimigos, e desfaz-se contra o que o trave de repente.
func _voa(o: Objeto, v: float) -> void:
	var antes: float = o.get_meta("v", v)
	o.set_meta("v", v)
	if v > FERE:
		for i in jogo.mestre.vivos():
			if i in o.feridos or (i.global_position + Vector3(0, i.ficha.altura * 0.5, 0)).distance_to(o.global_position) > i.ficha.raio + 0.75:
				continue
			o.feridos.append(i)
			var dir := (o.linear_velocity * Vector3(1, 0, 1)).normalized()
			i.leva((16.0 + v * 2.6) * jogo.partida.forca(), o.global_position - dir, 6.0, "tecnica")
			if i.ativo and not i.morto:
				i.arremessa(dir * v * 0.55 + Vector3(0, 3.0, 0))
			jogo.impacto.para(0.06)
			_parte(o)
			return
	if antes > PARTE and v < antes * 0.5:
		_parte(o)


func _parte(o: Objeto) -> void:
	var onde := o.global_position
	var breu := o.peca == "barril_breu"
	if o.sitio != "":
		_partidos[o.sitio] = jogo.partida.ciclo
	_recolhe(o)
	jogo.efeitos.lascas(onde)
	AudioBusManager.toca("pancada", onde, -2.0, 1.25)
	if breu:
		_rebenta(onde)


## O barril de breu pega fogo e leva os vizinhos com ele.
func _rebenta(onde: Vector3) -> void:
	var cor := Color(1.0, 0.42, 0.1)
	var piso := jogo.no_chao(onde)
	jogo.vfx.lanca(PowersRegistry.ESTOIRO, piso + Vector3(0, 0, 0.1), piso)
	jogo.efeitos.brilho(onde, 5.0, cor)
	jogo.efeitos.pancada(jogo.no_chao(onde), 1.6)
	jogo.impacto.abana(0.8)
	AudioBusManager.toca("estoura", onde, 5.0, 0.8)
	for i in jogo.mestre.vivos():
		var d := (i.global_position - onde) * Vector3(1, 0, 1)
		if d.length() < 4.2 + i.ficha.raio:
			i.leva(46.0 * jogo.partida.forca(), onde, 4.0, "feitico", "dano")
			i.sofre("queima", 4.0, 7.0, onde)
			if i.ativo and not i.morto:
				i.arremessa(d.normalized() * 7.0 + Vector3(0, 5.0, 0))
	var h := jogo.heroi
	if h.global_position.distance_to(onde) < 2.6:
		h.leva(14.0, onde, true)
	for o in vivos():
		if o.global_position.distance_to(onde) < 4.5:
			atira(o, (o.global_position - onde).normalized() * 8.0 + Vector3(0, 4.0, 0))


# ---------- O que lhes fazem ----------

func atira(o: Objeto, v: Vector3) -> void:
	o.gravity_scale = 1.4
	o.ergue = 0.0
	o.sleeping = false
	o.linear_velocity = v
	o.angular_velocity = Vector3(v.z, 0, -v.x) * 0.6
	o.lancado = 1.8
	o.set_meta("v", v.length())
	o.feridos.clear()


## Um golpe de arma, em leque: empurra, e à segunda parte.
func bate(onde: Vector3, raio: float, dir: Vector3, arco: float, forte: bool) -> void:
	for o in vivos():
		var d := (o.global_position - onde) * Vector3(1, 0, 1)
		if d.length() > raio + 0.3 or arco < 360.0 and d.length() > 0.5 and rad_to_deg(d.angle_to(dir)) > arco * 0.5:
			continue
		o.vida -= 2.0 if forte and o.ergue <= 0.0 else 1.0
		if o.vida <= 0.0 and not forte:
			_parte(o)
			continue
		var para := (dir if dir != Vector3.ZERO else d.normalized()).normalized()
		atira(o, para * (13.0 if forte or o.ergue > 0.0 else 6.0) + Vector3(0, 3.0, 0))


## Um feitiço passou por aqui: cada categoria mexe neles à sua maneira.
func feitico(categoria: String, centro: Vector3, raio: float, dir: Vector3, a: Dictionary) -> void:
	for o in vivos():
		var d := (o.global_position - centro) * Vector3(1, 0, 1)
		if d.length() > raio + 0.4 or absf(o.global_position.y - centro.y) > 5.0:
			continue
		match categoria:
			"controle":
				o.sleeping = false
				if float(a.get("traz", 0.0)) > 0.0:
					var para := (jogo.heroi.global_position - o.global_position) * Vector3(1, 0, 1)
					atira(o, para.normalized() * clampf(para.length() * 1.5, 4.0, 13.0) + Vector3(0, 4.0, 0))
				elif float(a.get("puxa", 0.0)) > 0.0:
					o.linear_velocity = -d * 1.6 + Vector3(0, 1.0, 0)
				elif (a.get("efeito", [""]) as Array)[0] == "ergue":
					o.ergue = float(a.efeito[1])
					o.gravity_scale = 0.0
					o.angular_velocity = Vector3(0.5, 0.8, 0.3)
			"forca":
				var para := dir if dir != Vector3.ZERO else d.normalized()
				atira(o, para * clampf(float(a.get("empurra", 8.0)) * 1.15, 6.0, 19.0) + Vector3(0, 4.5, 0))
			"dano":
				if float(a.get("x", 1.0)) > 0.4:
					_parte(o)


## Um tiro nosso bateu num deles.
func tiro(onde: Vector3, fogo: bool) -> bool:
	for o in vivos():
		if o.global_position.distance_to(onde) < 0.62:
			if fogo and o.peca == "barril_breu" or o.vida <= 1.0:
				_parte(o)
			else:
				o.vida -= 1.0
				o.sleeping = false
				o.apply_central_impulse((o.global_position - onde).normalized() * o.mass * 3.0)
			return true
	return false


# ---------- Onde estão ----------

## Sítios fixos: à volta de cada bando, escolhidos pelo número do lugar. Os partidos voltam no dia seguinte.
func _acerta_sitios() -> void:
	var h := jogo.heroi.global_position
	if FundoCalcada.dentro(h):
		return
	for o in vivos():
		if o.sitio != "" and o.global_position.distance_to(h) > LARGA:
			_recolhe(o)
	for l in LugaresCalcada.LISTA:
		if (l.em as Vector2).distance_to(Vector2(h.x, h.z)) > ACORDA + float(l.raio):
			continue
		for k in POR_SITIO:
			var id := "%s_%d" % [l.id, k]
			if int(_partidos.get(id, -1)) == jogo.partida.ciclo or _todos.any(func(o: Objeto) -> bool: return o.sitio == id):
				continue
			var q := _sitio(l, k)
			if q == Vector3.INF or q.distance_to(h) > ACORDA or not jogo.mundo.firme(q) or _ocupado(q):
				continue
			if poe(PECAS[k % PECAS.size()], q + Vector3(0, 0.52, 0), k * 1.3, id) == null:
				return


func _sitio(l: Dictionary, k: int) -> Vector3:
	var bando: Array = l.get("bando", [])
	var c: Vector2 = l.em
	if not bando.is_empty():
		var b: Array = bando[(k / 3) % bando.size()]
		c = Vector2(b[1], b[2])
	elif l.has("fogueira"):
		c = l.fogueira
	var q := c + Vector2.from_angle(hash(l.id) % 628 * 0.01 + (k % 3) * 0.55 + (k / 3) * 2.4) * (3.4 + (k % 3) * 0.75)
	var m := jogo.mundo.mapa
	var y := m.altura(q.x, q.y)
	if y < MapaMundo.MAR + 0.4 or m.estrada(q.x, q.y) > 0.3 or absf(m.altura(q.x + 0.8, q.y) - y) > 0.4 or absf(m.altura(q.x, q.y + 0.8) - y) > 0.4:
		return Vector3.INF
	return Vector3(q.x, y, q.y)


func _ocupado(q: Vector3) -> bool:
	var p := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.4
	p.shape = s
	p.transform.origin = q + Vector3(0, 0.95, 0)
	p.collision_mask = 1 | 2 | 4 | CAMADA
	return not get_world_3d().direct_space_state.intersect_shape(p, 1).is_empty()

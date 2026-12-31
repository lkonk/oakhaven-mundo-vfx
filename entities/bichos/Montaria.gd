class_name Montaria
extends CharacterBody3D
## O cavalo (ou a loba): corpo e vontade própria. Quem monta pede com a vara, as esporas e a rédea; o bicho é que
## corre. Pesa, derrapa, escolhe por onde passar, segue a estrada de rédea solta e recusa o que o mata.
## O herói, no estado RIDE, chama `conduz()` uma vez por quadro e senta-se em `corpo.sela()`.

signal montou
signal desmontou
signal recusou

enum Est { SOLTO, VEM, FOGE, MONTADO }

## m/s para a vara a meio, a três quartos e a fundo; e com as esporas.
const PASSO := 1.9
const TROTE := 4.6
const CANTER := 8.6
const GALOPE := 14.2
const ACELERA := 7.0
const TRAVA := 13.0
const GRAVIDADE := 21.0
const SALTO := 8.6
const SALTO_2 := 7.4
## A partir daqui o cavalo atropela quem é leve.
const ATROPELA := 7.5
const FUNDO := MapaMundo.MAR - 0.7 ## água mais funda do que isto não se atravessa
const VISTAS: Array[float] = [0.32, -0.32, 0.64, -0.64, 1.05, -1.05]

## O que cada barda muda: gasto de brio, velocidade, volta e força da carga. O índice é o fato que veste.
const BARDAS: Array[Dictionary] = [
	{"nome": "Só a sela", "diz": "O mais rápido. Duas pancadas fortes e atira-te ao chão.", "ferro": 0, "moedas": 0, "brio": 1.0, "vel": 1.0, "volta": 1.0, "carga": 1.0},
	{"nome": "Barda de couro", "diz": "Peitoral de couro e manta acolchoada. Aguenta mais pancadas.", "ferro": 4, "moedas": 45, "brio": 0.72, "vel": 1.0, "volta": 1.0, "carga": 1.1},
	{"nome": "Barda de malha", "diz": "Malha na garupa, escamas no peito. A carga bate mais forte.", "ferro": 10, "moedas": 140, "brio": 0.48, "vel": 0.965, "volta": 0.95, "carga": 1.3},
	{"nome": "Barda de placas", "diz": "Aço do focinho à garupa. Nada o deita abaixo; corre menos.", "ferro": 20, "moedas": 320, "brio": 0.26, "vel": 0.92, "volta": 0.86, "carga": 1.65},
]

var jogo: JogoCalcada
var corpo: BichoVivo
var qual := ""
var fato := -1
var est := Est.SOLTO
var rumo := 0.0
var v := 0.0
## Coragem, de 0 a 1: os golpes e as esporas gastam-na, o descanso repõe.
var brio := 1.0
var derrapa := false
var no_ar := false
var saltos := 0

var _w := 0.0
var _plana := Vector3.ZERO
var _desvio := 0.0
var _saida := 99.0
var _baixo := 0.0
var _vez := 0
var _nega := 0.0
var _esporas := 0.0
var _corria := false
var _redea := false
var _lado := Vector3.ZERO
var _lado_t := 0.0
var _vem_t := 0.0
var _vem_d := 99.0
var _empata := 0.0
var _foge_t := 0.0
var _deita := 0.0
var _sobe := 0.0
var _abate := 0.0
var _levou := {}
var _fome := 0.0
var _trancado := 0.0 # há quanto tempo empurra sem sair do sítio
var _fuga := 0.0 # por que lado contorna
var _fuga_t := 0.0
var _longe_t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	collision_layer = 0
	collision_mask = 1
	floor_max_angle = deg_to_rad(Passada.MONTADA)
	floor_snap_length = 0.7
	floor_constant_speed = false
	safe_margin = 0.02
	var c := CapsuleShape3D.new()
	c.radius = 0.52
	c.height = 1.9
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = 0.97
	add_child(s)
	var peito := SphereShape3D.new()
	peito.radius = 0.36
	s = CollisionShape3D.new()
	s.shape = peito
	s.position = Vector3(0, 1.35, -0.85)
	add_child(s)


## Põe o bicho e o fato que a partida diz.
func acerta() -> void:
	var m: Dictionary = jogo.partida.mont
	var q := "loba" if m.get("quem", "cavalo") == "loba" else "cavalo"
	var f := int(m.get("fato", 0))
	if q != qual:
		if corpo:
			corpo.queue_free()
		corpo = BichoVivo.new()
		add_child(corpo)
		corpo.prepara(q, f)
		corpo.pisou.connect(_pisou)
		ManchaContacto.junta(corpo, 0.95, jogo.mundo.altura)
		qual = q
		fato = f
	elif f != fato:
		corpo.veste(f)
		fato = f


func _barda() -> Dictionary:
	return BARDAS[clampi(fato, 0, 3)]


func nome() -> String:
	return "a loba" if qual == "loba" else "o cavalo"


func poe(onde: Vector3, olha: float) -> void:
	global_position = Vector3(onde.x, jogo.mundo.altura(onde.x, onde.z) + 0.05, onde.z)
	rumo = olha
	rotation.y = olha
	if est != Est.MONTADO:
		est = Est.SOLTO
	para()
	reset_physics_interpolation()


func para() -> void:
	v = 0.0
	_w = 0.0
	_plana = Vector3.ZERO
	velocity = Vector3.ZERO
	_desvio = 0.0
	derrapa = false
	no_ar = false
	saltos = 0
	_nega = 0.0
	_lado_t = 0.0
	_trancado = 0.0
	_fuga_t = 0.0


func frente() -> Vector3:
	return Vector3(-sin(rumo), 0, -cos(rumo))


func voz(q := 0.0) -> void:
	AudioBusManager.toca("rosna" if qual == "loba" else "relincho", global_position, q)


# ---------- Chamar ----------

## Assobio. Se estiver longe ou tapado, aparece fora de vista, atrás de quem o chama.
func chama() -> void:
	if est == Est.MONTADO:
		return
	var h := jogo.heroi.global_position
	AudioBusManager.toca("assobio", h)
	if global_position.distance_to(h) > 45.0 or _tapado(global_position, h):
		if not _surge(h):
			jogo.hud.aviso(("A loba" if qual == "loba" else "O cavalo") + " não chega aqui")
			return
	est = Est.VEM
	_vem_t = 0.0
	_vem_d = 99.0
	_empata = 0.0


func _tapado(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.3, 0), b + Vector3(0, 1.3, 0), 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _surge(h: Vector3) -> bool:
	var atras := jogo.camara.vista() + PI
	for i in 48:
		var n := i % 24
		var a := atras + (1.0 if n % 2 else -1.0) * n * 0.13
		var d := 5.0 if i > 23 else 18.0 if n < 12 else 9.0
		var x := h.x - sin(a) * d
		var z := h.z - cos(a) * d
		var y := jogo.mundo.altura(x, z)
		if y < MapaMundo.MAR - 0.1 or absf(y - h.y) > 6.0:
			continue
		var p := Vector3(x, y, z)
		if _ocupado(p) or d < 12.0 and _tapado(p, h):
			continue
		poe(p, a + PI)
		return true
	return false


func _ocupado(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.7
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0))
	q.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Num sítio livre ao pé de `onde` (chegar de viagem, abrir a partida).
func perto_de(onde: Vector3, olha: float) -> void:
	for r: float in [3.4, 5.0, 7.0]:
		for i in 12:
			var a := olha + 1.9 + i * TAU / 12.0
			var p := Vector3(onde.x - sin(a) * r, 0, onde.z - cos(a) * r)
			p.y = jogo.mundo.altura(p.x, p.z)
			if p.y > MapaMundo.MAR + 0.1 and absf(p.y - onde.y) < 1.6 and not _ocupado(p):
				poe(p, olha)
				return
	poe(onde, olha)


# ---------- Com alguém na sela ----------

func sobe_alguem() -> void:
	est = Est.MONTADO
	v = 0.0
	corpo.sossega("parado")
	montou.emit()


func desce_alguem() -> void:
	est = Est.SOLTO
	derrapa = false
	desmontou.emit()


## Metros livres numa direção: paredes, encostas a pique, buracos e água funda. Em `_baixo` fica a distância
## a um obstáculo que se salta.
func _livre(a: float, ate: float) -> float:
	var espaco := get_world_3d().direct_space_state
	var dir := Vector3(-sin(a), 0, -cos(a))
	var p := global_position
	var y := p.y
	_baixo = 0.0
	var d := 0.0
	while d < ate:
		var antes := Vector3(p.x + dir.x * d, y, p.z + dir.z * d)
		d += 1.5
		var x := p.x + dir.x * d
		var z := p.z + dir.z * d
		var h := jogo.mundo.altura(x, z)
		if h - y > 1.5 or h - y < -2.6 or h < FUNDO:
			return d - 0.8
		var q := PhysicsRayQueryParameters3D.create(antes + Vector3(0, 0.75, 0), Vector3(x, h + 0.75, z), 1, [get_rid()])
		var r := espaco.intersect_ray(q)
		if r and (r.normal as Vector3).y < 0.6:
			q = PhysicsRayQueryParameters3D.create(antes + Vector3(0, 1.75, 0), Vector3(x, h + 1.75, z) + dir * 0.8, 1, [get_rid()])
			if espaco.intersect_ray(q).is_empty():
				if _baixo == 0.0:
					_baixo = d - 0.7
				y = h
				continue
			return d - 0.9
		q = PhysicsRayQueryParameters3D.create(antes + Vector3(0, 1.75, 0), Vector3(x, h + 1.75, z), 1, [get_rid()])
		if not espaco.intersect_ray(q).is_empty():
			return d - 0.9
		y = h
	return ate


## Inclina-se para o lado que tem saída e para a estrada; salta sozinho o que é baixo; trava no que não passa.
func _vontade(delta: float, dif: float, solto: bool) -> void:
	if v < 1.8 or derrapa:
		_desvio *= exp(-6.0 * delta)
		return
	_vez += 1
	if _vez % 3:
		return
	var alcance := 3.0 + v * 0.62
	var a0 := rumo + clampf(dif, -0.35, 0.35)
	var l0 := _livre(a0, alcance)
	var baixo := _baixo
	if baixo > 0.0 and l0 > baixo + 1.5 and v > 5.0 and baixo < v * 0.32 and not no_ar:
		salta()
		return
	var quer := 0.0
	if l0 < alcance:
		var m := l0 - 0.6
		var q := 0.0
		for a in VISTAS:
			var n := _livre(a0 + a, alcance) - absf(a) * 3.0 - (1.6 if _desvio != 0.0 and signf(a) != signf(_desvio) else 0.0)
			if n > m:
				m = n
				q = a
		_saida = maxf(l0, m + absf(q) * 3.0)
		quer = q * clampf(1.25 - l0 / alcance, 0.25, 1.0)
		if _saida < 1.7 + v * 0.17 and v > 4.5 and _nega <= 0.0 and not no_ar:
			_recusa()
			return
	elif v > 3.0 and absf(dif) < 0.5:
		_saida = 99.0
		var m := _fora_da_estrada(0.0)
		if m > 1.1 and m < (12.0 if solto else 7.0):
			quer = clampf((_fora_da_estrada(-0.3) - _fora_da_estrada(0.3)) * 0.16, -1.0, 1.0) * (0.42 if solto else 0.2)
	_desvio += (quer - _desvio) * minf(1.0, delta * 3.0 * (8.0 if l0 < alcance else 3.0))


## Metros até à estrada, sete metros à frente e `a` para o lado.
func _fora_da_estrada(a: float) -> float:
	var x := global_position.x - sin(rumo + a) * 7.0
	var z := global_position.z - cos(rumo + a) * 7.0
	return jogo.mundo.mapa.ate_estrada(x, z)


## Encostado a uma parede e ainda a pedir: escolhe o lado mais aberto e dá a volta.
func _contorna(alvo: float) -> void:
	_trancado = 0.0
	var m := 1.2
	for a: float in [0.7, -0.7, 1.2, -1.2, 1.7, -1.7, 2.4, -2.4]:
		var n := _livre(alvo + a, 6.0) - absf(a) * 0.9 + (0.8 if signf(a) == signf(_fuga) else 0.0)
		if n > m:
			m = n
			_fuga = a
			_fuga_t = 0.55 + absf(a) * 0.25


func _recusa() -> void:
	derrapa = true
	_nega = 2.4
	corpo.faz("empina", 1.0, 0.1)
	voz()
	AudioBusManager.toca("derrapa", global_position)
	recusou.emit()


## Um passo do corpo. `quer` é a direção pedida (0 a 1 de comprimento), `corre` as esporas, `redea` travar.
func conduz(delta: float, quer: Vector3, corre: bool, redea: bool) -> void:
	var m := quer.length()
	var solto := m < 0.06
	var alvo := rumo if solto else atan2(-quer.x, -quer.z)
	if _fuga_t > 0.0:
		_fuga_t -= delta
		if not solto:
			alvo += _fuga
	elif _trancado > 0.22 and not solto and not no_ar:
		_contorna(alvo)
	var dif := angle_difference(rumo, alvo)
	_nega = maxf(_nega - delta, 0.0)
	_abate = maxf(_abate - delta, 0.0)
	brio = minf(brio + delta * (0.11 if not corre else 0.0), 1.0)
	if corre and not _corria and not solto:
		_esporas = 0.55
		if v > 1.0:
			v += 1.1
		AudioBusManager.toca("espora", global_position)
	_corria = corre
	_esporas = maxf(_esporas - delta, 0.0)
	if corre and v > CANTER:
		brio = maxf(brio - delta * 0.035, 0.0)
	# puxar para trás a correr: derrapa, assenta nos posteriores e roda
	if not no_ar and not derrapa and v > 5.2 and (m > 0.4 and absf(dif) > 2.15 or redea and v > 7.0):
		derrapa = true
		corpo.faz("trava", 1.0, 0.12, true)
		AudioBusManager.toca("derrapa", global_position)
	if derrapa and (v < 1.1 or no_ar or not redea and _nega <= 0.0 and absf(dif) < 1.2):
		derrapa = false
		if corpo.gesto == "trava":
			corpo.larga()
	if redea and not no_ar and v < 0.5 and not _redea:
		empina()
	_redea = redea
	if not no_ar:
		_vontade(delta, 0.0 if solto else dif, solto)
	var f := frente()
	var p := global_position
	var ladeira := (jogo.mundo.altura(p.x + f.x, p.z + f.z) - jogo.mundo.altura(p.x - f.x, p.z - f.z)) * 0.5
	var base := 0.0 if solto or redea else PASSO if m < 0.42 else TROTE if m < 0.78 else GALOPE if corre and brio > 0.02 else CANTER
	base *= float(_barda().vel) * (1.04 if qual == "loba" else 1.0)
	var molhado := p.y < MapaMundo.MAR + 0.05 and jogo.mundo.altura(p.x, p.z) < MapaMundo.MAR - 0.15
	var va := base * (0.5 if molhado else 1.0) * (1.0 - clampf(ladeira, -0.08, 0.55) * 0.75)
	va *= 1.0 - 0.42 * minf(1.0, absf(dif)) if absf(dif) < 2.15 else 0.0 if v > 1.5 else 0.3
	if absf(_desvio) > 0.25:
		va = minf(va, maxf(3.4, va * 0.8))
	if not no_ar:
		var ac := 0.0
		if derrapa:
			ac = -16.0
		elif va > v:
			ac = minf((va - v) / delta, ACELERA * (1.25 if qual == "loba" else 1.0) * (1.0 - 0.72 * clampf(v / GALOPE, 0.0, 1.0)) + (5.0 if _esporas > 0.0 else 0.0))
		else:
			ac = -minf((v - va) / delta, TRAVA if redea else 1.9 + v * 0.12 if solto else 5.5)
		v = maxf(v + ac * delta, 0.0)
	# quanto mais corre, mais larga é a volta; o corpo leva tempo a entrar na curva e a sair dela
	var wm := 0.9 if derrapa else 2.4 if no_ar else 4.4 if v < 1.4 else 4.7 / (1.0 + v * 0.165) * (1.2 if qual == "loba" else 1.0) * float(_barda().volta)
	var w := clampf((0.0 if solto else dif * (5.0 if v < 2.0 else 3.4)) + _desvio * 2.6, -wm, wm)
	_w += (w - _w) * (1.0 - exp(-(12.0 if v < 2.0 else 6.5) * delta))
	if solto and v < 0.3:
		_w = 0.0
	rumo = wrapf(rumo + _w * delta, -PI, PI)
	# a massa segue em frente um instante antes de obedecer ao rumo novo
	var piso := 0.65 if jogo.mundo.chuva > 0.3 else 1.0
	_plana = _plana.lerp(frente() * v, 1.0 - exp(-(2.6 if no_ar else 3.2 if derrapa else 15.0) * piso * delta))
	var extra := Vector3.ZERO
	if _lado_t > 0.0:
		_lado_t -= delta
		extra = _lado * 8.0 * smoothstep(0.0, 0.3, _lado_t)
	_move(delta, _plana + extra)
	if v > ATROPELA:
		_atropela()
	if qual == "loba":
		_morde(delta)


func _move(delta: float, plana: Vector3) -> void:
	var antes := global_position
	velocity = Vector3(plana.x, velocity.y, plana.z)
	var no_chao := is_on_floor()
	if no_ar:
		velocity.y -= GRAVIDADE * (0.92 if velocity.y < 0.0 else 1.0) * delta
	elif no_chao:
		velocity.y = -3.0
	else:
		velocity.y -= GRAVIDADE * delta
	var queda := velocity.y
	floor_snap_length = 0.0 if no_ar and velocity.y > 0.0 else maxf(0.7, Passada.prende(plana.length(), delta, Passada.MONTADA))
	move_and_slide()
	rotation.y = rumo
	var chao := jogo.mundo.altura(global_position.x, global_position.z)
	if jogo.mundo.mapa.altura(global_position.x, global_position.z) > global_position.y + 0.9:
		global_position.y = chao + 0.05
		velocity.y = 0.0
	# água funda ou fora do mundo: não entra
	if chao < FUNDO and global_position.y < MapaMundo.MAR + 0.4 or not jogo.mundo.mapa.dentro(global_position):
		global_position = Vector3(antes.x, antes.y, antes.z)
		v = minf(v, 1.0) * 0.5
		_plana = Vector3.ZERO
		if chao < FUNDO and jogo.mundo.altura(antes.x, antes.z) < FUNDO: # caiu lá de cima: sai pela margem mais perto
			_sai_da_agua()
	if no_ar and is_on_floor() and queda <= 0.0:
		no_ar = false
		saltos = 0
		v *= 0.94
		corpo.faz("desce", 1.4, 0.05)
		jogo.efeitos.poeira(global_position, 1.3)
		AudioBusManager.toca("pousa", global_position, 0.0 if queda < -9.0 else -5.0)
		if est == Est.MONTADO:
			jogo.camara.treme(0.28 if queda < -9.0 else 0.14)
	elif not no_ar and not is_on_floor() and global_position.y - chao > 0.9 and v > 4.0:
		no_ar = true
		saltos = 1
		velocity.y = maxf(velocity.y, 0.6)
	# esbarrou: perde o balanço
	var andou := ((global_position - antes) * Vector3(1, 0, 1)).length()
	var devia := plana.length() * delta
	if devia > 0.01 and andou < devia * 0.4 and not no_ar and _degrau(plana.normalized()):
		return
	_trancado = _trancado + delta if devia > 0.004 and andou < devia * 0.4 else maxf(_trancado - delta, 0.0)
	if devia > 0.01 and andou < devia * 0.4:
		if v > 7.5 and not no_ar:
			AudioBusManager.toca("pancada", global_position, -6.0)
			jogo.camara.treme(0.3)
			v *= 0.3
		else:
			v *= 0.9
		_plana *= 0.5


## Pedra baixa ou soleira: levanta as patas e passa por cima.
func _degrau(dir: Vector3) -> bool:
	for h: float in [0.45, 0.9]:
		var t := global_transform.translated(Vector3(0, h, 0))
		if not test_move(global_transform, Vector3(0, h, 0)) and not test_move(t, dir * 0.6):
			global_position += Vector3(0, h, 0) + dir * 0.12
			velocity.y = 0.0
			return true
	return false


func _sai_da_agua() -> void:
	for r: float in [4.0, 8.0, 14.0, 22.0, 34.0]:
		for i in 16:
			var x := global_position.x + cos(i * TAU / 16.0) * r
			var z := global_position.z + sin(i * TAU / 16.0) * r
			if jogo.mundo.altura(x, z) > MapaMundo.MAR + 0.1 and not _ocupado(Vector3(x, jogo.mundo.altura(x, z), z)):
				global_position = Vector3(x, jogo.mundo.altura(x, z) + 0.1, z)
				jogo.efeitos.agua(global_position)
				return


## Salto; no ar, um segundo impulso.
func salta() -> bool:
	if derrapa or saltos >= 2 or no_ar and velocity.y > 5.5:
		return false
	var segundo := no_ar
	velocity.y = SALTO_2 if segundo else SALTO
	saltos = 2 if segundo else 1
	no_ar = true
	v = maxf(v, 5.0) + 0.6
	corpo.faz("sobe", 1.0, 0.06, true)
	AudioBusManager.toca("salto", global_position, -2.0)
	jogo.efeitos.poeira(global_position, 1.0)
	if segundo:
		jogo.efeitos.anel(global_position, Color(0.55, 0.7, 0.62), 2.2)
	return true


## Passo ao lado, para fugir a um golpe.
func esquiva(para: Vector3) -> bool:
	if no_ar or _lado_t > 0.0 or brio < 0.12:
		return false
	var d := global_basis.x
	_lado = d * (signf(para.dot(d)) if absf(para.dot(d)) > 0.1 else 1.0)
	_lado_t = 0.42
	brio -= 0.1
	jogo.efeitos.poeira(global_position, 1.0)
	AudioBusManager.toca("rola", global_position, -4.0)
	return true


## Empina. Os cascos afastam quem é leve e está à frente.
func empina() -> void:
	corpo.faz("empina", 1.0, 0.12)
	voz()
	var j := jogo
	get_tree().create_timer(0.75, false, true).timeout.connect(func() -> void:
		if est == Est.MONTADO and corpo.gesto == "empina":
			var c := global_position + frente() * 1.8
			j.efeitos.pancada(j.no_chao(c), 1.0)
			AudioBusManager.toca("pancada", c)
			j.mestre.fere(c, 2.6, 22.0 * j.partida.forca(), frente(), 360.0, 9.0))


func _atropela() -> void:
	var agora := Time.get_ticks_msec()
	var c := global_position + frente() * 1.2
	for i in jogo.mestre.vivos():
		var d := (i.global_position - c) * Vector3(1, 0, 1)
		if d.length() > 1.05 + i.ficha.raio or absf(i.global_position.y - global_position.y) > 1.6 or agora - int(_levou.get(i.get_instance_id(), -9000)) < 900:
			continue
		_levou[i.get_instance_id()] = agora
		var leve: bool = i.ficha.raio < 0.5 and not i.ficha.chefe
		jogo.mestre.fere(i.global_position, 0.6, (1.3 if leve else 0.8) * v * jogo.partida.forca(), frente(), 360.0, 7.0 if leve else 2.0)
		AudioBusManager.toca("carne", i.global_position)
		jogo.camara.treme(0.22)
		v *= 0.9 if leve else 0.45


## Com alguém na sela, a loba morde sozinha o que lhe passa à frente da boca.
func _morde(delta: float) -> void:
	_fome -= delta
	if _fome > 0.0:
		return
	var c := global_position + frente() * 1.6
	var a := jogo.mestre.mais_perto(c, frente(), 1.9)
	if a:
		_fome = 1.1
		corpo.faz("morde", 1.2, 0.06)
		voz()
		jogo.mestre.fere(c, 1.9, 20.0 * float(_barda().carga) * jogo.partida.forca(), frente(), 360.0, 3.0)


## Devolve true se o golpe deita o cavaleiro abaixo.
func leva(dano: float, forte: bool) -> bool:
	brio -= (dano * 0.012 + (0.32 if forte else 0.08)) * float(_barda().brio) * (1.15 if qual == "loba" else 1.0)
	if brio <= 0.0:
		brio = 0.6
		corpo.faz("empina", 1.2, 0.08)
		voz(2.0)
		return true
	_abate = 0.25
	if randf() < 0.4:
		voz()
	return false


# ---------- Sozinho ----------

func _physics_process(delta: float) -> void:
	if jogo == null or corpo == null or est == Est.MONTADO:
		return
	var h := jogo.heroi.global_position
	var longe := global_position.distance_to(h)
	visible = longe < 220.0
	if longe > 90.0: # ao longe o chão pode não estar montado: fica quieto
		para()
		return
	_longe_t += delta
	if _longe_t > 0.4:
		_longe_t = 0.0
		if est != Est.FOGE and jogo.mestre.mais_perto(global_position, frente(), 6.0):
			est = Est.FOGE
			_foge_t = 4.0
			corpo.faz("empina", 1.2, 0.1)
			voz()
	corpo.sossega("pasta" if est == Est.SOLTO and longe > 3.5 and jogo.partida.fase != "noite" else "parado")
	var vm := 0.0
	var alvo := rumo
	match est:
		Est.FOGE:
			_foge_t -= delta
			var a := jogo.mestre.mais_perto(global_position, frente(), 14.0)
			if a:
				var d := global_position - a.global_position
				alvo = atan2(-d.x, -d.z)
			vm = 9.0
			if _foge_t <= 0.0:
				est = Est.SOLTO
		Est.VEM:
			var d := h - global_position
			alvo = atan2(-d.x, -d.z)
			vm = 9.5 if longe > 9.0 else 4.0 if longe > 4.5 else 2.2
			_vem_t += delta
			if longe < 2.4 or _vem_t > 12.0:
				est = Est.SOLTO
			elif longe < _vem_d - 0.5:
				_vem_d = longe
				_empata = 0.0
			else:
				_empata += delta
				if _empata > 1.2:
					_empata = 0.0
					_vem_d = 99.0
					if _surge(h):
						est = Est.VEM
	if vm > 0.0:
		_vez += 1
		if _vez % 4 == 0:
			var l := _livre(alvo, 5.0)
			_desvio = 0.0
			if l < 4.0:
				for a in VISTAS:
					var n := _livre(alvo + a, 5.0)
					if n > l + 0.4:
						l = n
						_desvio = a
		alvo += _desvio
	rumo = rotate_toward(rumo, alvo, (3.2 if v > 6.0 else 5.0) * delta) if vm > 0.0 else rumo
	v = move_toward(v, vm, (11.0 if v > vm else 8.0) * delta)
	if v < 0.01 and is_on_floor():
		return
	_plana = frente() * v
	_move(delta, _plana)


func _process(delta: float) -> void:
	if corpo == null or not visible or jogo == null:
		return
	if est != Est.MONTADO:
		imagem(delta)


## Inclinação do corpo pela ladeira e pela curva, e a animação. Montado, quem chama é o herói.
func imagem(delta: float) -> void:
	corpo.velocidade = v
	var f := frente()
	var p := global_position
	var quer := 0.0
	if no_ar:
		quer = clampf(velocity.y * 0.028, -0.30, 0.26)
		if corpo.gesto == "sobe" and velocity.y < -1.5:
			corpo.larga()
	else:
		quer = atan(clampf((jogo.mundo.altura(p.x + f.x * 0.9, p.z + f.z * 0.9) - jogo.mundo.altura(p.x - f.x * 0.9, p.z - f.z * 0.9)) / 1.8, -0.6, 0.6)) * 0.85
	_sobe = lerpf(_sobe, quer, 1.0 - exp(-(5.0 if no_ar else 9.0) * delta))
	_deita = lerpf(_deita, clampf(_w * v * 0.018, -0.24, 0.24), 1.0 - exp(-6.0 * delta))
	corpo.rotation = Vector3(-_sobe, PI, 0)
	corpo.rotation.z = -_deita
	corpo.position.y = 0.02 - absf(_sobe) * 0.12
	corpo.olha = lerpf(corpo.olha, clampf(_w * 0.28, -0.5, 0.5), 1.0 - exp(-5.0 * delta))
	corpo.anima(delta)


func _pisou(pata: int) -> void:
	var o := global_position + frente() * (0.7 if pata < 2 else -0.7) + global_basis.x * (0.2 if pata % 2 else -0.2)
	var perto := est == Est.MONTADO
	if not perto and global_position.distance_to(jogo.heroi.global_position) > 30.0:
		return
	var agua := o.y < MapaMundo.MAR + 0.2
	if agua:
		jogo.efeitos.agua(Vector3(o.x, MapaMundo.MAR + 0.03, o.z))
	elif v > 5.0 and pata % 2 == 0:
		jogo.efeitos.poeira(o, 0.6 + v * 0.03)
	var piso := "casco_agua" if agua else "casco_madeira" if jogo.mundo.sobre_ponte(o) else "casco_pedra" if absf(o.x) < 62.0 and o.z > -122.0 and o.z < 66.0 else "casco_terra"
	AudioBusManager.toca(piso, o, -13.0 + minf(v, 13.0) * 0.6)

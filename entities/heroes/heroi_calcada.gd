class_name HeroiCalcada
extends CharacterBody3D
## O jogador: movimento com peso, salto, esquiva, combo, defesa, frasco, magia e nado. A imagem está em Figura;
## os números de cada herói, em DadosCalcada.HEROIS.

signal vida_mudou(agora: float, maximo: float)
signal caiu
signal levantou

## Os estados e as regras de corte vivem em CombatFSM; aqui está o corpo.
const E := CombatFSM.E

const ANDA := 1.9
const CORRE := 4.4
const DISPARA := 6.7
const GRAVIDADE := 21.0
const SALTO := 7.4
## Segundos em que ainda se salta depois de sair da beira.
const BEIRA := 0.16
var jogo: JogoCalcada
var ficha := {}
var figura: Figura
var quem := "brites"
var fsm := CombatFSM.new()
var oficio := OficioCalcada.new(self)
var estado: int:
	get:
		return fsm.estado
	set(v):
		fsm.vai(v)
var morto := false
var vida := 100.0
var vida_max := 100.0
var folego := 100.0
var folego_max := 100.0
## Quanto a guarda ainda aguenta. A zero, abre-se.
var aprumo := 60.0
var aprumo_max := 60.0
## Três gemas de 1. Enche ao lutar, gasta-se nos poderes.
var fulgor := 0.0
var frascos := 3
## Brasas do martelo de Fernão, 0 a 5.
var calor := 0
var curar_em := 0.0 # descanso do círculo de Gaspar
var alvo: InimigoCalcada:
	get:
		return fsm.alvo
	set(v):
		fsm.alvo = v
var preso: bool:
	get:
		return fsm.preso
	set(v):
		fsm.preso = v
## Comandos: o HUD, o teclado e o controle escrevem aqui.
var mover := Vector2.ZERO
var defende := false

var _t: float:
	get:
		return fsm.t
	set(v):
		fsm.t = v
var _golpe := {}
var _bateu := 0
var _passo_n := 0
var _dir := Vector3.FORWARD
var _no_ar := 0.0
var _lancou := false
var _solta_em := 0.82
var _some := 0.0 # desfeito em névoa, no Passo de Névoa
var _pouso := 0.0 # quanto o corpo cede ao cair
var _pouso_v := 0.0
var _corre_poder := Vector3.ZERO
var _corre_t := 0.0
var _antes_v := Vector3.ZERO
var _tomba := 0.0
var _empurra := Vector3.ZERO
var _invencivel := 0.0
var _inclina := 0.0
var _vy := 0.0
var _tonto := 0.42
var _rasto: RastoLamina
var _repouso := 0.0
var _galga := 0.0 # quanto a figura ainda tem de subir para apanhar o corpo, depois de um degrau
var _ladeira := 1.0
var _parado := 0.0
var _ica_de := Vector3.ZERO
var _ica_ate := Vector3.ZERO
var _sela := CavaleiroPose.new()
var _braco := "" # o que os braços fazem na sela: golpe, poder, frasco
var _braco_t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(Passada.HEROI)
	floor_snap_length = Passada.PRENDE
	wall_min_slide_angle = deg_to_rad(6)
	floor_constant_speed = true # a subir ou a descer, a passada mede o mesmo chão
	floor_stop_on_slope = true
	var c := CapsuleShape3D.new()
	c.radius = 0.33
	c.height = 1.75
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = 0.875
	add_child(s)
	_rasto = RastoLamina.new()
	add_child(_rasto)


func veste(q: String) -> void:
	quem = q
	ficha = DadosCalcada.HEROIS[q]
	if figura:
		figura.queue_free()
	figura = Figura.new()
	figura.quem = q
	add_child(figura)
	figura.chao = jogo.chao_em(self)
	figura.pes.chao = figura.chao
	figura.passo.connect(_passo)
	ManchaContacto.junta(figura, 0.42)
	if figura.capa:
		figura.capa.arruma()
	calor = 0
	if estado != E.DEAD:
		estado = E.IDLE
	pega_arma()
	mede()


## Põe na mão a arma que a partida diz, com os golpes dela.
func pega_arma() -> void:
	var f := oficio.toma()
	var base: Dictionary = DadosCalcada.HEROIS[quem]
	ficha = ArmasLivres.ficha(base, f) if f != "" else base.duplicate()
	ficha.rasto = oficio.cor(ficha.rasto)
	figura.empunha(f if f != "" else Elenco.LISTA[quem].arma, f == "adagas")
	figura.arma.visible = true
	_rasto.para()
	_rasto.cor = ficha.rasto
	fsm.laco_firme = jogo.partida.sabe("v2")
	calor = 0


## Troca entre a arma do ofício e a segunda.
func troca_arma() -> void:
	if morto or not (fsm.livre() or estado in [E.RIDE, E.AIR]) or _braco != "":
		return
	jogo.partida.outra = not jogo.partida.outra
	jogo.partida.acerta_soma()
	pega_arma()
	mede()
	figura.acende(0.25)
	AudioBusManager.toca("metal", global_position, -8.0)
	jogo.hud.aviso(ficha.arma if oficio.familia == "" else String(jogo.partida.na_mao().get("n", ficha.arma)))


## Volta a ler vida, fôlego e aprumo da partida (nível, atributos, melhorias).
func mede() -> void:
	var p := jogo.partida
	vida_max = p.vida_max()
	folego_max = p.folego_max()
	aprumo_max = p.aprumo_max()
	vida = minf(vida, vida_max)
	frascos = mini(frascos, p.frascos_max())
	vida_mudou.emit(vida, vida_max)


func acende_fulgor(q: float) -> void:
	fulgor = minf(fulgor + q * (1.4 if jogo.partida.tem("lagrima") else 1.0) * (1.25 if jogo.partida.sabe("c3") else 1.0), 3.0)


## Guarda o comando por um instante: quem aperta cedo não o perde.
func pede(o_que: String) -> void:
	fsm.pede(o_que, OpcoesCalcada.memoria)


func aparece(onde: Vector3, olha: float) -> void:
	global_position = onde
	velocity = Vector3.ZERO
	rotation.y = olha
	_dir = Vector3(-sin(olha), 0, -cos(olha))
	if estado == E.RIDE:
		_larga_sela()
	preso = false
	alvo = null
	_empurra = Vector3.ZERO
	if not morto:
		estado = E.IDLE
		figura.solta_acao(0.1)
	if figura.capa:
		figura.capa.arruma()


## Uns segundos sem levar golpes, ao chegar ou ao levantar.
func descansa(segundos: float) -> void:
	_invencivel = maxf(_invencivel, segundos)


func frente() -> Vector3:
	return -global_basis.z.normalized()


func _rumo() -> Vector3:
	var b := Basis(Vector3.UP, jogo.camara.vista())
	return (b * Vector3(mover.x, 0, mover.y)).limit_length(1.0)


func _physics_process(delta: float) -> void:
	if jogo == null:
		return
	fsm.passo(delta)
	oficio.quadro(delta)
	_invencivel = maxf(_invencivel - delta, 0.0)
	_repouso += delta
	if estado in [E.IDLE, E.MOVE, E.PARRY, E.SWIM, E.DRINK, E.RIDE]:
		folego = minf(folego + delta * (34.0 if estado != E.PARRY else 13.0) * (1.2 if jogo.partida.sabe("levada") else 1.0), folego_max)
	aprumo = minf(aprumo + delta * (14.0 if estado != E.PARRY else 3.0), aprumo_max)
	curar_em = maxf(curar_em - delta, 0.0)
	if vida < vida_max and not morto and (jogo.partida.tem("lia") or _repouso > 9.0):
		vida = minf(vida + delta * (1.6 if _repouso < 9.0 else 3.0), vida_max)
		vida_mudou.emit(vida, vida_max)
	if preso and not fsm.alvo_vale(global_position, 24.0):
		fsm.prende(jogo.mestre.mais_perto(global_position, frente(), 14.0))
	var rumo := _rumo()
	var forca := rumo.length()
	var vai := Vector3.ZERO
	var acel := 11.0
	var no_chao := is_on_floor()
	var agua := MapaMundo.MAR
	_ladeira = lerpf(_ladeira, Passada.ladeira(get_floor_normal(), rumo) if no_chao else 1.0, 1.0 - exp(-9.0 * delta))
	if global_position.y < agua - 1.05 and estado not in [E.SWIM, E.DEAD, E.RIDE] and jogo.mundo.altura(global_position.x, global_position.z) < agua - 1.2:
		estado = E.SWIM
		_t = 0.0
		figura.faz("boiar", {"entra": 0.3})
		jogo.efeitos.agua(global_position)
		AudioBusManager.toca("agua", global_position)
	match estado:
		E.IDLE, E.MOVE:
			fsm.anda(forca > 0.06)
			vai = _velocidade(rumo, forca)
			if not no_chao:
				_no_ar += delta
				if _no_ar > BEIRA:
					estado = E.AIR
					_t = 0.0
					figura.faz("no_ar", {"entra": 0.22})
			else:
				_no_ar = 0.0
			# preso numa ribanceira do rio: iça-se
			_parado = _parado + delta if forca > 0.5 and Vector2(get_real_velocity().x, get_real_velocity().z).length() < 0.8 else 0.0
			if _parado > 0.3 and global_position.y < agua + 4.6 and _acha_margem(rumo.normalized()):
				_parado = 0.0
				return
			_ouve(no_chao)
		E.AIR:
			vai = _velocidade(rumo, forca)
			acel = 3.2
			_no_ar += delta
			# entalado entre pedras: escorrega para fora ou salta para o próximo lugar firme
			_parado = _parado + delta if get_real_velocity().length() < 0.7 and _t > 0.4 else 0.0
			if _parado > 0.25:
				_parado = 0.0
				if _acha_margem(rumo.normalized() if forca > 0.3 else frente(), -3.0):
					return
				if get_slide_collision_count() > 0:
					_empurra = get_slide_collision(0).get_normal() * Vector3(6, 0, 6)
			if fsm.ordem == "salto" and _no_ar < BEIRA:
				_salta()
			elif no_chao and velocity.y <= 0.1:
				_aterra()
		E.DODGE:
			var k := _t / 0.74
			vai = _dir * lerpf(8.6, 3.2, smoothstep(0.25, 1.0, k))
			acel = 24.0
			if k >= 1.0 or (k > 0.72 and fsm.ordem != ""):
				estado = E.IDLE
				figura.solta_acao(0.2)
				_ouve(no_chao)
		E.ATTACK:
			vai = _quadro_golpe(rumo, forca)
			acel = 22.0
		E.CAST:
			vai = rumo * ANDA * 0.8
			_vira_alvo(delta, 9.0)
			if not _lancou and _t > 0.30:
				_lancou = true
				_solta_em = 0.82
				var pd := PowersRegistry.de(jogo.partida.poder)
				if pd.has("segura"): # sopro: fica de braços abertos e pode virar-se
					_solta_em = 0.3 + float(pd.segura)
					figura.faz("magia_segura", {"torso": true, "entra": 0.1})
				else:
					figura.faz("magia_solta", {"torso": forca > 0.1, "entra": 0.06, "sai": 0.3})
				jogo.lanca_poder()
			if _lancou and fsm.corta() or _t > float(_solta_em):
				estado = E.IDLE
				figura.solta_acao(0.22)
				_ouve(no_chao)
		E.PARRY:
			vai = rumo * ANDA * 0.85
			if preso:
				_vira_alvo(delta, 10.0)
			if not defende and _t > 0.25:
				estado = E.IDLE
				figura.solta_acao(0.2)
			elif fsm.corta():
				figura.solta_acao(0.1)
				estado = E.IDLE
				_ouve(no_chao)
		E.DRINK:
			vai = rumo * ANDA * 0.9
			if not _lancou and _t > 0.62:
				_lancou = true
				frascos -= 1
				vida = minf(vida + vida_max * 0.45 * (1.0 + jogo.partida.soma("cura")), vida_max)
				vida_mudou.emit(vida, vida_max)
				AudioBusManager.toca("cura", global_position)
				jogo.efeitos.brilho(global_position + Vector3(0, 1.2, 0), 1.6, Color(0.9, 0.55, 0.25))
			if _t > 1.05 or _lancou and fsm.ordem == "esquiva":
				estado = E.IDLE
				figura.solta_acao(0.2)
				_ouve(no_chao)
		E.STAGGER:
			acel = 6.0
			if _t > _tonto:
				estado = E.IDLE
				_ouve(no_chao)
		E.RIDE:
			_cavalga(delta, rumo)
			return
		E.SWIM:
			_nada(delta, rumo, forca)
			return
		E.CLIMB:
			var k := minf(_t / 0.7, 1.0)
			global_position = _ica_de.lerp(_ica_ate, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * 0.7, 0)
			velocity = Vector3.ZERO
			_vira(delta, _ica_ate - _ica_de, 10.0)
			_imagem(delta)
			if k >= 1.0:
				_vy = 0.0
				_aterra()
			return
		E.DEAD:
			if _t > 3.2:
				jogo.caiu_heroi()
	_empurra = _empurra.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	if _corre_t > 0.0: # levado por um poder
		_corre_t -= delta
		vai = _corre_poder
		acel = 60.0
	var k := 1.0 - exp(-acel * delta)
	velocity.x = lerpf(velocity.x, vai.x + _empurra.x, k)
	velocity.z = lerpf(velocity.z, vai.z + _empurra.z, k)
	_vy = velocity.y
	velocity.y = -2.0 if no_chao and velocity.y <= 0.0 else velocity.y - GRAVIDADE * (1.0 if velocity.y > 0.0 else 1.35) * delta
	if collision_mask == 1 and estado != E.ATTACK:
		collision_mask = 3
	if estado in [E.IDLE, E.MOVE, E.AIR, E.DRINK] and forca > 0.05 or estado == E.DODGE:
		_vira(delta, _dir if estado == E.DODGE else rumo, 14.0 if estado == E.DODGE else 10.0 if no_chao else 4.0)
	floor_max_angle = deg_to_rad(Passada.HEROI_MARGEM if global_position.y < agua + 3.6 else Passada.HEROI)
	floor_snap_length = Passada.prende(Vector2(velocity.x, velocity.z).length(), delta)
	_sobe_degrau(no_chao)
	_contorna(delta)
	move_and_slide()
	_segura_no_mundo()
	_imagem(delta)


## Soleira ou lanço de escada: passa por cima sem parar. O corpo sobe já, a figura vem atrás.
func _sobe_degrau(no_chao: bool) -> void:
	var plana := Vector3(velocity.x, 0, velocity.z)
	if not no_chao or plana.length() < 0.8 or not (fsm.livre() or estado == E.DODGE):
		return
	var h := Passada.degrau(self, plana.normalized())
	if h > 0.04:
		global_position.y += h
		_galga = maxf(_galga - h, -Passada.DEGRAU)


## Um tronco ou um poste fino não trava a corrida: desliza-se para o lado mais aberto.
func _contorna(delta: float) -> void:
	var plana := Vector3(velocity.x, 0, velocity.z)
	if not fsm.livre() or plana.length() < 1.2:
		return
	var toque := KinematicCollision3D.new()
	if not test_move(global_transform, plana * maxf(delta, 0.016) * 2.0, toque):
		return
	var n := toque.get_normal() * Vector3(1, 0, 1)
	if n.length() < 0.6 or plana.normalized().dot(-n.normalized()) < 0.8:
		return
	var lado := Vector3(-plana.z, 0, plana.x).normalized()
	var melhor := 0.0
	for s: float in [1.0, -1.0]:
		if not test_move(global_transform.translated(lado * s * 0.75), plana.normalized() * 0.8):
			var nota := 1.0 + s * n.dot(lado)
			if nota > absf(melhor):
				melhor = nota * s
	if melhor != 0.0:
		velocity += lado * signf(melhor) * plana.length() * 0.75


func _velocidade(rumo: Vector3, forca: float) -> Vector3:
	if forca < 0.06:
		return Vector3.ZERO
	var v := lerpf(0.9, ANDA, forca / 0.55) if forca < 0.55 else lerpf(ANDA, CORRE, inverse_lerp(0.55, 0.9, minf(forca, 0.9)))
	if forca > 0.985 and InputRouter.disparar and folego > 1.0:
		v = DISPARA
	return rumo.normalized() * v * _ladeira * float(ficha.passo) * (1.0 + jogo.partida.soma("vel"))


func _vira(delta: float, dir: Vector3, rapidez: float) -> void:
	if dir.length() < 0.05:
		return
	var antes := rotation.y
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rapidez * delta))
	var giro := angle_difference(antes, rotation.y) / maxf(delta, 0.001)
	_inclina = lerpf(_inclina, clampf(giro * 0.045, -0.24, 0.24) * clampf(figura.velocidade / CORRE, 0.0, 1.2), 1.0 - exp(-8.0 * delta))


func _vira_alvo(delta: float, rapidez: float) -> void:
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, frente() if mover.length() < 0.2 else _rumo(), 18.0 if estado == E.CAST else float(ficha.chega))
	if a:
		_vira(delta, a.global_position - global_position, rapidez)
	elif mover.length() > 0.2:
		_vira(delta, _rumo(), rapidez)


func _ouve(no_chao: bool) -> void:
	if defende and no_chao and fsm.ordem == "":
		estado = E.PARRY
		_t = 0.0
		figura.faz("aparar_segura", {"torso": true, "entra": 0.08})
		return
	match fsm.ordem:
		"golpe":
			_passo_n = 0
			_ataca(ficha.combo[0])
		"pesado":
			if figura.velocidade > 5.0:
				_ataca(ficha.investe)
			elif ficha.pesado.has("circulo") and curar_em > 0.0:
				fsm.ordem = ""
				jogo.hud.aviso("O círculo volta em %d s" % ceili(curar_em))
			else:
				_ataca(ficha.pesado)
		"esquiva":
			if folego > 9.0:
				_rola()
		"frasco":
			fsm.ordem = ""
			if frascos <= 0:
				jogo.hud.aviso("O frasco está vazio")
			elif vida < vida_max:
				estado = E.DRINK
				_t = 0.0
				_lancou = false
				figura.faz("beber", {"torso": true, "ritmo": 1.5, "entra": 0.1})
		"salto":
			if no_chao or _no_ar < BEIRA:
				_salta()
		"poder":
			if jogo.pode_lancar():
				estado = E.CAST
				_t = 0.0
				_lancou = false
				figura.faz("magia_abre", {"ritmo": 1.4, "torso": mover.length() > 0.1, "entra": 0.08})
				AudioBusManager.toca("magia", global_position)
			fsm.ordem = ""


func _salta() -> void:
	fsm.ordem = ""
	estado = E.AIR
	_t = 0.0
	_no_ar = 1.0
	velocity.y = SALTO * (1.12 if jogo.partida.sabe("vao") else 1.0)
	figura.faz("salto", {"entra": 0.05, "ritmo": 1.5, "sai": 0.25})
	get_tree().create_timer(0.5, false, true).timeout.connect(func() -> void:
		if estado == E.AIR and figura.acao == "salto":
			figura.faz("no_ar", {"entra": 0.3}))
	AudioBusManager.toca("salto", global_position, -6.0)


func _aterra() -> void:
	_no_ar = 0.0
	estado = E.IDLE
	var forte := _vy < -13.0
	_pouso_v = clampf(_vy * 0.16, -2.6, -0.5) # as pernas dobram conforme a queda
	jogo.efeitos.poeira(global_position, 1.2 if forte else 0.7)
	AudioBusManager.toca("pousa", global_position, 0.0 if forte else -6.0)
	if forte:
		jogo.camara.treme(0.3)
	if mover.length() > 0.3 and not forte:
		figura.solta_acao(0.16)
	else:
		figura.faz("pousa", {"entra": 0.06, "ritmo": 1.5, "sai": 0.3})


func _rola() -> void:
	fsm.ordem = ""
	folego = maxf(folego - float(ficha.get("rola", 18.0)) * (0.5 if jogo.partida.tem("penas") else 1.0) * (0.7 if jogo.partida.sabe("fuso") else 1.0), 0.0)
	oficio.esquivou()
	estado = E.DODGE
	_t = 0.0
	_dir = _rumo().normalized() if mover.length() > 0.2 else frente()
	_invencivel = 0.42
	figura.faz("rola", {"ritmo": 1.95, "entra": 0.05, "sai": 0.22})
	jogo.efeitos.poeira(global_position, 0.8)
	AudioBusManager.toca("rola", global_position, -4.0)


func _ataca(g: Dictionary) -> void:
	fsm.ordem = ""
	if folego < 6.0:
		return
	folego -= 9.0 if not g.get("forte", false) else 18.0
	estado = E.ATTACK
	_t = 0.0
	g = oficio.prepara(g)
	_golpe = g
	_bateu = 0
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, _rumo() if mover.length() > 0.2 else frente(), float(ficha.chega))
	_dir = ((a.global_position - global_position) * Vector3(1, 0, 1)).normalized() if a else (_rumo().normalized() if mover.length() > 0.2 else frente())
	figura.faz(g.a, {"ritmo": g.get("ritmo", 1.0), "entra": 0.07, "sai": 0.22})
	if not g.has("tiro") and not g.has("circulo"):
		_rasto.comeca(figura)
	if g.get("atravessa", false): # passa por entre eles
		_invencivel = maxf(_invencivel, 0.4)
		collision_mask = 1
	if g.get("recua", false):
		_corre_poder = -_dir * 15.0
		_corre_t = 0.24
		_invencivel = maxf(_invencivel, 0.3)


func _quadro_golpe(rumo: Vector3, forca: float) -> Vector3:
	var c: float = _t * float(_golpe.get("ritmo", 1.0))
	var bate: float = _golpe.bate
	var chega_se := 1.0 if not _golpe.get("atravessa", false) else -9.0
	_vira(get_physics_process_delta_time(), _dir, 16.0 if c < bate else 0.0)
	if _bateu == 0 and c >= bate or _bateu == 1 and _golpe.has("bate2") and c >= float(_golpe.bate2):
		_bateu += 1
		_bate()
	if c >= bate + 0.13 and (_bateu > 1 or not _golpe.has("bate2") or c > float(_golpe.bate2) + 0.1):
		_rasto.para()
		if fsm.ordem == "golpe" and _golpe.get("de", _golpe) in ficha.combo:
			_passo_n = (_passo_n + 1) % ficha.combo.size()
			_ataca(ficha.combo[_passo_n])
			return Vector3.ZERO
		if fsm.corta():
			estado = E.IDLE
			_ouve(is_on_floor())
			return Vector3.ZERO
	if c >= float(_golpe.fim):
		estado = E.IDLE
		_rasto.para()
		if forca > 0.1:
			figura.solta_acao(0.25)
		elif _golpe.has("volta"):
			figura.faz(_golpe.volta, {"entra": 0.05, "sai": 0.3})
		return rumo * ANDA
	var d := INF
	if alvo or jogo.mestre.mais_perto(global_position, _dir, 5.0):
		var q := alvo if preso and alvo else jogo.mestre.mais_perto(global_position, _dir, 5.0)
		if q:
			d = ((q.global_position - global_position) * Vector3(1, 0, 1)).length() - q.ficha.raio
	if float(_golpe.passo) > 0.0 and c > bate - 0.2 and c < bate + 0.03 and d > chega_se:
		return _dir * float(_golpe.passo) / 0.23
	return Vector3.ZERO


func _bate() -> void:
	var p := jogo.partida
	var peso: float = _golpe.dano * p.forca() * fsm.bonus()
	var forte: bool = _golpe.get("forte", false)
	var mira := alvo if preso else jogo.mestre.mais_perto(global_position, _dir, float(ficha.chega) if float(ficha.chega) > 9.0 else 15.0)
	if _golpe.has("circulo"):
		curar_em = 14.0
		jogo.abre_circulo(jogo.no_chao(global_position))
		return
	if _golpe.has("tiro"):
		_dispara(peso, mira)
		oficio.remata(_golpe, global_position, _dir, peso)
		return
	var centro := global_position + _dir * 0.4
	if _golpe.has("chao"):
		centro = jogo.no_chao(global_position + _dir * 1.7)
		jogo.efeitos.pancada(centro, _golpe.chao)
		AudioBusManager.toca("pancada", centro, -2.0)
		jogo.camara.treme(0.3)
	AudioBusManager.toca("corta", global_position)
	if _golpe.has("lua"):
		jogo.efeitos.meia_lua(global_position + Vector3(0, 1.05, 0), rotation.y, float(_golpe.raio), ficha.rasto)
	var arco: float = _golpe.arco if not _golpe.has("chao") else 360.0
	var n := oficio.fere(centro, _golpe.raio, peso, _dir, arco, 5.0 if forte else 2.5, _golpe)
	oficio.remata(_golpe, centro, _dir, peso)
	if quem == "fernao" and oficio.familia == "":
		if _golpe.has("calor") and calor >= 5:
			calor = 0
			jogo.efeitos.anel(centro, Color(1.0, 0.42, 0.1), 6.0)
			jogo.efeitos.fagulhas(centro)
			AudioBusManager.toca("estoura", centro, 3.0)
			jogo.camara.treme(0.7)
			n += jogo.mestre.fere(centro, 5.5, 70.0 * p.forca(), Vector3.ZERO, 360.0, 9.0)
		elif n > 0:
			calor = mini(calor + 1, 5)
	if p.tem("brasa") and _golpe.get("de", {}) == ficha.combo[2]:
		jogo.efeitos.anel(centro, Color(1.0, 0.4, 0.1), 4.0)
		jogo.mestre.fere(centro, 3.8, 16.0 * p.fe(), Vector3.ZERO, 360.0, 2.0)
	if n > 0:
		fsm.elo("arma")
		acende_fulgor(0.10 * minf(n, 3) * (1.6 if forte else 1.0))
		jogo.camara.golpe(_dir, 0.34 if forte else 0.18)
		jogo.impacto.para(0.085 if forte else 0.045)


func _dispara(peso: float, mira: InimigoCalcada) -> void:
	var t: String = _golpe.tiro
	var de := global_position + Vector3(0, 1.5 if estado != E.RIDE else 2.6, 0) + _dir * 0.5
	if t in ["chama", "luz"]:
		de = figura.arma.global_transform * Vector3(0, 0.84, 0)
	var n := int(_golpe.get("leque", 1))
	for i in n:
		var lado := (i - (n - 1) * 0.5) * 0.2
		jogo.atira(de, mira if lado == 0.0 or t == "luz" else null, peso, t, _dir.rotated(Vector3.UP, lado))
	AudioBusManager.toca("fogo" if t == "chama" else "corta", global_position, -3.0)
	if t == "machado" or t == "setaforte":
		jogo.camara.golpe(_dir, 0.16)
	if t == "machado": # vai e volta
		figura.arma.visible = false


## O machado voltou à mão.
func apanha_arma() -> void:
	if not figura.arma.visible:
		figura.arma.visible = true
		AudioBusManager.toca("metal", global_position, -6.0)


func leva(dano: float, de: Vector3, forte: bool, quem_bate: InimigoCalcada = null) -> void:
	if morto:
		return
	if _invencivel > 0.0:
		return
	dano *= jogo.magia.passa_dano() * (1.0 - jogo.partida.soma("defesa"))
	dano *= float(DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].dano)
	if jogo.partida.tem("sal") and quem_bate and quem_bate.ficha.quem in ["afogado", "rastejo", "lanceiro"]:
		dano *= 0.8
	var fora := ((global_position - de) * Vector3(1, 0, 1)).normalized()
	if estado == E.PARRY and frente().dot(-fora) > 0.2:
		var peito := global_position + frente() * 0.6 + Vector3(0, 1.25, 0)
		jogo.efeitos.aparo(peito)
		if _t < oficio.janela():
			AudioBusManager.toca("aparo", peito, 3.0)
			jogo.impacto.para(0.11)
			jogo.camara.treme(0.3)
			jogo.hud.aviso("Aparou!")
			figura.faz("aparar", {"torso": true, "ritmo": 1.6, "entra": 0.03})
			if quem_bate:
				quem_bate.aparado()
			oficio.aparou(quem_bate)
			_invencivel = 0.3
			acende_fulgor(0.4)
			aprumo = minf(aprumo + 18.0, aprumo_max)
			if jogo.partida.tem("dente"):
				vida = minf(vida + 12.0, vida_max)
				vida_mudou.emit(vida, vida_max)
			return
		AudioBusManager.toca("metal", peito)
		aprumo -= dano * (1.5 if forte else 1.1) * oficio.custo_guarda()
		dano *= 0.2
		_empurra = fora * 4.0
		_repouso = 0.0
		if aprumo > 0.0:
			_perde(dano)
			return
		aprumo = aprumo_max * 0.5
		jogo.hud.aviso("Guarda aberta")
		forte = true
	_repouso = 0.0
	figura.acende(0.8)
	_empurra = fora * (8.0 if forte else 4.5)
	_rasto.para()
	jogo.efeitos.golpe(global_position + Vector3(0, 1.2, 0), fora, "heroi")
	AudioBusManager.toca("ferido", global_position)
	jogo.camara.treme(0.6 if forte else 0.35)
	jogo.hud.sangra(dano / vida_max)
	_perde(dano)
	if morto:
		return
	if estado == E.RIDE:
		_invencivel = 0.45
		if jogo.montaria.leva(dano, forte):
			desmonta(true)
		return
	if estado == E.ATTACK and _golpe.get("firme", false):
		_invencivel = 0.25 # o martelo não para a meio
		return
	if forte or estado not in [E.CAST, E.ATTACK]:
		estado = E.STAGGER
		_t = 0.0
		_tonto = 0.62 if forte else 0.42
		figura.faz(["ferido", "ferido_b"].pick_random(), {"entra": 0.04, "ritmo": 0.9})
	_invencivel = 0.35


func _perde(dano: float) -> void:
	vida = maxf(vida - dano, 0.0)
	vida_mudou.emit(vida, vida_max)
	if vida <= 0.0 and jogo.partida.tem("corda") and jogo.partida.corda != jogo.partida.dia:
		jogo.partida.corda = jogo.partida.dia
		vida = vida_max * 0.35
		_invencivel = 2.0
		vida_mudou.emit(vida, vida_max)
		jogo.hud.aviso("A corda partiu-se")
		return
	if vida <= 0.0 and oficio.segura():
		vida = vida_max * 0.25
		_invencivel = 2.0
		vida_mudou.emit(vida, vida_max)
		jogo.hud.aviso("A última porta aguentou")
		return
	if vida <= 0.0:
		if estado == E.RIDE:
			desmonta(true)
		morto = true
		preso = false
		estado = E.DEAD
		_t = 0.0
		figura.faz("morte", {"entra": 0.08, "fixa": true})
		AudioBusManager.toca("morte_heroi", global_position)
		caiu.emit()


## Onde nasce um tiro de magia: à frente da mão livre.
func mao_livre() -> Vector3:
	return global_position + frente() * 0.55 + Vector3(0, 1.35, 0) - global_basis.x * 0.25


func recebe_vida(q: float) -> void:
	if morto or vida >= vida_max:
		return
	vida = minf(vida + q, vida_max)
	vida_mudou.emit(vida, vida_max)


## Movimentos que um poder pede ao corpo: investida, recuo, salto sobre o alvo, impulso no ar.
func leva_poder(a: Dictionary, dir: Vector3, ate: Vector3) -> void:
	if estado == E.RIDE: # o corpo que se move é o do cavalo
		if a.faz == "investida":
			jogo.montaria.v = maxf(jogo.montaria.v, 15.5)
		elif a.faz in ["salto", "impulso"]:
			jogo.montaria.salta()
		return
	match a.faz:
		"investida", "recua":
			var d := dir if a.faz == "investida" else -dir
			var v: float = float(a.longe) / float(a.get("dur", 0.22))
			_dir = d
			_empurra = Vector3.ZERO
			_corre_poder = d * v
			_corre_t = float(a.get("dur", 0.22))
			_invencivel = maxf(_invencivel, _corre_t + 0.15)
			if a.get("some", false):
				_some = _corre_t + 0.08
		"salto":
			var d := (ate - global_position) * Vector3(1, 0, 1)
			d = d.limit_length(11.0)
			var t: float = a.dur
			_corre_poder = d / t
			_corre_t = t
			velocity.y = GRAVIDADE * 1.15 * t * 0.5
			_invencivel = maxf(_invencivel, t + 0.2)
			figura.faz("salto", {"entra": 0.05, "ritmo": 1.1, "sai": 0.2})
			estado = E.AIR
		"impulso":
			velocity.y = float(a.v)
			_corre_poder = frente() * float(a.frente)
			_corre_t = 0.5
			_no_ar = 1.0
			figura.faz("salto", {"entra": 0.05, "ritmo": 1.2, "sai": 0.25})
			estado = E.AIR


func cura_tudo() -> void:
	morto = false
	vida = vida_max
	folego = folego_max
	aprumo = aprumo_max
	frascos = jogo.partida.frascos_max()
	estado = E.IDLE
	_invencivel = 1.5
	figura.solta_acao(0.0)
	vida_mudou.emit(vida, vida_max)
	levantou.emit()


func _nada(delta: float, rumo: Vector3, forca: float) -> void:
	var fundo := jogo.mundo.altura(global_position.x, global_position.z)
	var y := MapaMundo.MAR - 1.32 + 0.05 * sin(_t * 1.8)
	velocity = velocity.lerp(rumo * (3.9 if jogo.partida.sabe("mare") else 2.6), 1.0 - exp(-3.0 * delta))
	velocity.y = (y - global_position.y) * 4.0
	if forca > 0.1 and figura.acao != "nadar":
		figura.faz("nadar", {"entra": 0.4})
	elif forca <= 0.1 and figura.acao != "boiar":
		figura.faz("boiar", {"entra": 0.4})
	_vira(delta, rumo, 5.0)
	if forca > 0.5 and _t > 0.5 and (fundo > MapaMundo.MAR - 1.9 or is_on_wall()) and _acha_margem(rumo.normalized()):
		return
	if fundo > MapaMundo.MAR - 1.15 or fsm.ordem == "salto":
		if fsm.ordem == "salto":
			_salta()
		else:
			estado = E.IDLE
			figura.solta_acao(0.35)
	floor_max_angle = deg_to_rad(Passada.HEROI_NADO)
	move_and_slide()
	_imagem(delta)


## Procura à frente o primeiro lugar seco onde se fica de pé e salta para lá.
func _acha_margem(dir: Vector3, sobe := 0.5) -> bool:
	for i in range(1, 15):
		var p := global_position + dir * 0.4 * i
		var h := jogo.mundo.altura(p.x, p.z)
		if h > maxf(MapaMundo.MAR - 0.5, global_position.y + sobe) and jogo.mundo.mapa.normal(p.x, p.z).y > 0.68:
			estado = E.CLIMB
			_t = 0.0
			_ica_de = global_position
			_ica_ate = jogo.no_chao(Vector3(p.x, h + 1.0, p.z))
			figura.faz("salto", {"entra": 0.1, "ritmo": 1.5, "sai": 0.2})
			jogo.efeitos.agua(global_position)
			AudioBusManager.toca("agua", global_position, -4.0)
			return true
	return false


# ---------- A cavalo ----------

## Chama, monta ou desmonta, conforme onde o cavalo está.
func cavalo() -> void:
	var m := jogo.montaria
	if estado == E.RIDE:
		desmonta()
	elif not fsm.livre():
		return
	elif m.global_position.distance_to(global_position) < 3.6:
		monta()
	else:
		m.chama()


func monta() -> void:
	if not fsm.livre() or jogo.montaria.est == Montaria.Est.FOGE:
		return
	estado = E.RIDE
	_braco = ""
	_rasto.para()
	figura.solta_acao(0.15)
	_sela.senta(figura)
	jogo.montaria.sobe_alguem()
	collision_mask = 0
	velocity = Vector3.ZERO
	AudioBusManager.toca("rola", global_position, -8.0)


## `caiu`: atirado abaixo por um golpe.
func desmonta(atirado := false) -> void:
	var m := jogo.montaria
	var de := global_position
	for lado: float in [-1.15, 1.15, 0.0]:
		var p := m.global_position + m.global_basis.x * lado
		p.y = jogo.mundo.altura(p.x, p.z) + 0.05
		if absf(p.y - m.global_position.y) < 2.5 and not m._ocupado(p - Vector3(0, 0.55, 0)):
			de = p if not m.no_ar else Vector3(p.x, m.global_position.y, p.z)
			break
	_larga_sela()
	global_position = de
	velocity = m.velocity * (0.6 if atirado else 0.35)
	_vy = 0.0
	if atirado:
		estado = E.STAGGER
		_t = 0.0
		_tonto = 0.9
		_invencivel = 0.9
		figura.faz("ferido", {"entra": 0.05, "ritmo": 0.7})
		jogo.camara.treme(0.5)
	else:
		estado = E.IDLE
		figura.faz("pousa", {"entra": 0.06, "ritmo": 1.5, "sai": 0.3})
	jogo.efeitos.poeira(de, 0.9)


func _larga_sela() -> void:
	estado = E.IDLE
	_braco = ""
	_rasto.para()
	collision_mask = 1 | 2
	_sela.larga(figura)
	jogo.montaria.desce_alguem()


func _cavalga(delta: float, rumo: Vector3) -> void:
	var m := jogo.montaria
	if _sela.k < 0.75:
		m.conduz(delta, Vector3.ZERO, false, false)
	else:
		m.conduz(delta, rumo, InputRouter.disparar and mover.length() > 0.8, defende)
		_ordens_na_sela(rumo)
	global_position = m.global_position
	rotation.y = m.rumo
	velocity = m.velocity
	_bracos(delta)
	m.imagem(delta)
	figura.anda(0.0)
	figura.pes.peso = 0.0
	_sela.antes(figura)
	figura.anima(delta)
	var vira := 0.0
	if _braco == "golpe" or _braco == "poder":
		vira = clampf(angle_difference(m.rumo, atan2(-_dir.x, -_dir.z)), -1.5, 1.5)
	_sela.quadro(delta, figura, m, vira, _braco != "")
	_rasto.quadro(delta)


func _ordens_na_sela(rumo: Vector3) -> void:
	match fsm.ordem:
		"salto":
			if jogo.montaria.salta():
				fsm.gasta()
		"esquiva":
			fsm.gasta()
			if jogo.montaria.esquiva(rumo):
				_invencivel = maxf(_invencivel, 0.4)
		"golpe", "pesado":
			if _braco == "" or _braco == "golpe" and _braco_t * float(_golpe.get("ritmo", 1.0)) > float(_golpe.get("bate2", _golpe.bate)) + 0.16:
				_golpe_na_sela(fsm.ordem == "pesado")
		"poder":
			if _braco == "" and jogo.pode_lancar():
				_braco = "poder"
				_braco_t = 0.0
				_lancou = false
				_mira_na_sela(18.0)
				figura.faz("magia_abre", {"ritmo": 1.4, "torso": true, "entra": 0.08})
				AudioBusManager.toca("magia", global_position)
				fsm.gasta()
		"frasco":
			if _braco == "":
				fsm.gasta()
				if frascos <= 0:
					jogo.hud.aviso("O frasco está vazio")
				elif vida < vida_max:
					_braco = "frasco"
					_braco_t = 0.0
					_lancou = false
					figura.faz("beber", {"torso": true, "ritmo": 1.5, "entra": 0.1})


func _mira_na_sela(ate: float) -> void:
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, frente(), ate)
	_dir = ((a.global_position - global_position) * Vector3(1, 0, 1)).normalized() if a else frente()


## O golpe a cavalo leva o peso do galope.
func _golpe_na_sela(forte: bool) -> void:
	fsm.gasta()
	if folego < 6.0:
		return
	folego -= 14.0 if forte else 7.0
	var base: Dictionary = ficha.combo[_passo_n % ficha.combo.size()]
	if forte:
		base = ficha.pesado if ficha.pesado.has("tiro") or not ficha.has("investe") else ficha.investe
		if base.has("circulo"):
			base = ficha.combo[0]
	_passo_n += 1
	_golpe = oficio.prepara(base)
	var perto := float(ficha.chega) < 9.0
	if perto:
		_golpe.raio = float(_golpe.raio) + 1.2
		_golpe.dano = float(_golpe.dano) * (1.0 + 0.6 * clampf(jogo.montaria.v / Montaria.GALOPE, 0.0, 1.0))
	_braco = "golpe"
	_braco_t = 0.0
	_bateu = 0
	_mira_na_sela(float(ficha.chega) + (2.5 if perto else 4.0))
	figura.faz(_golpe.a, {"torso": true, "ritmo": _golpe.get("ritmo", 1.0), "entra": 0.07, "sai": 0.22})
	if not _golpe.has("tiro"):
		_rasto.comeca(figura)


func _bracos(delta: float) -> void:
	if _braco == "":
		return
	_braco_t += delta
	match _braco:
		"golpe":
			var c := _braco_t * float(_golpe.get("ritmo", 1.0))
			if _bateu == 0 and c >= float(_golpe.bate) or _bateu == 1 and _golpe.has("bate2") and c >= float(_golpe.bate2):
				_bateu += 1
				_bate()
			if c > float(_golpe.get("bate2", _golpe.bate)) + 0.13:
				_rasto.para()
			if c < float(_golpe.fim):
				return
		"poder":
			if not _lancou and _braco_t > 0.30:
				_lancou = true
				figura.faz("magia_solta", {"torso": true, "entra": 0.06, "sai": 0.3})
				jogo.lanca_poder()
			if _braco_t < 0.82:
				return
		"frasco":
			if not _lancou and _braco_t > 0.62:
				_lancou = true
				frascos -= 1
				recebe_vida(vida_max * 0.45 * (1.0 + jogo.partida.soma("cura")))
				AudioBusManager.toca("cura", global_position)
				jogo.efeitos.brilho(global_position + Vector3(0, 2.2, 0), 1.6, Color(0.9, 0.55, 0.25))
			if _braco_t < 1.05:
				return
	_braco = ""
	figura.solta_acao(0.22)


func _segura_no_mundo() -> void:
	if FundoCalcada.dentro(global_position):
		if global_position.y < FundoCalcada.SITIO.y - 2.0:
			global_position.y = FundoCalcada.SITIO.y + 0.2
			velocity.y = 0.0
		return
	var m := jogo.mundo.mapa.altura(global_position.x, global_position.z)
	if global_position.y < m - 1.2:
		global_position.y = m + 0.1
		velocity.y = 0.0
	if not jogo.mundo.mapa.dentro(global_position):
		global_position.x = clampf(global_position.x, -MapaMundo.FIM, MapaMundo.FIM)
		global_position.z = clampf(global_position.z, -560.0, MapaMundo.Z0 + MapaMundo.LADO - 60.0)


func _imagem(delta: float) -> void:
	# no chão conta a velocidade ao longo da encosta: é essa que os pés têm de acompanhar
	var v := get_real_velocity().length() if is_on_floor() and Engine.time_scale > 0.5 else Vector2(velocity.x, velocity.z).length()
	var pelas_pernas := estado in [E.IDLE, E.MOVE, E.PARRY, E.CAST, E.DRINK]
	figura.anda(v if pelas_pernas else 0.0)
	figura.rotation.z = _inclina if fsm.livre() else lerpf(figura.rotation.z, 0.0, 0.2)
	# arranca debruçado, trava para trás; no pouso as pernas cedem como uma mola
	var plana := Vector3(velocity.x, 0, velocity.z)
	var puxa := (plana - _antes_v).dot(frente()) / maxf(delta, 0.001)
	_antes_v = plana
	_tomba = lerpf(_tomba, clampf(-puxa * 0.012, -0.16, 0.12) if fsm.livre() else 0.0, 1.0 - exp(-7.0 * delta))
	figura.rotation.x = _tomba
	_pouso_v += (-_pouso * 190.0 - _pouso_v * 17.0) * minf(delta, 0.03)
	_pouso = clampf(_pouso + _pouso_v * minf(delta, 0.03), -0.22, 0.04)
	_galga = lerpf(_galga, 0.0, 1.0 - exp(-16.0 * delta))
	figura.position.y = _pouso + _galga
	if InputRouter.disparar and v > 5.2 and fsm.livre():
		folego = maxf(folego - delta * 42.0, 0.0)
	figura.pes.peso = move_toward(figura.pes.peso, 1.0 if estado in [E.IDLE, E.MOVE, E.ATTACK, E.CAST, E.PARRY, E.DRINK, E.STAGGER] and is_on_floor() else 0.0, delta * 7.0)
	figura.anima(delta)
	if _some > 0.0:
		_some -= delta
		figura.desfaz(0.82 if _some > 0.0 else 0.0)
	_rasto.quadro(delta)


func _passo(_pe: int, onde: Vector3) -> void:
	if estado not in [E.IDLE, E.MOVE, E.PARRY, E.CAST, E.DRINK] or not is_on_floor():
		return
	var agua := onde.y < MapaMundo.MAR + 0.25
	if agua:
		jogo.efeitos.agua(Vector3(onde.x, MapaMundo.MAR + 0.03, onde.z))
	elif figura.velocidade > 3.0:
		jogo.efeitos.poeira(onde, 0.35)
	var piso := "passo_agua" if agua else "passo_madeira" if jogo.mundo.sobre_ponte(onde) else "passo_pedra" if jogo.mundo.mapa.estrada(onde.x, onde.z) > 0.5 else "passo_terra"
	AudioBusManager.toca(piso, onde, -14.0 + minf(figura.velocidade, 6.0))

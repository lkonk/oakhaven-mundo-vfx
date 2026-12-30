class_name HeroiCalcada
extends CharacterBody3D
## O jogador: movimento com peso, salto, esquiva, combo, defesa, frasco, magia e nado. A imagem está em Figura;
## os números de cada herói, em DadosCalcada.HEROIS.

signal vida_mudou(agora: float, maximo: float)
signal caiu
signal levantou

enum E { LIVRE, AR, ROLA, GOLPE, MAGIA, DEFENDE, BEBE, FERIDO, NADA, ICA, MORTO }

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
var estado := E.LIVRE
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
var alvo: InimigoCalcada
var preso := false
## Comandos: o HUD, o teclado e o controle escrevem aqui.
var mover := Vector2.ZERO
var defende := false

var _t := 0.0
var _pedido := ""
var _pedido_t := 0.0
var _golpe := {}
var _bateu := 0
var _passo_n := 0
var _dir := Vector3.FORWARD
var _no_ar := 0.0
var _lancou := false
var _empurra := Vector3.ZERO
var _invencivel := 0.0
var _inclina := 0.0
var _vy := 0.0
var _tonto := 0.42
var _rasto: RastoLamina
var _repouso := 0.0
var _parado := 0.0
var _ica_de := Vector3.ZERO
var _ica_ate := Vector3.ZERO


func prepara(j: JogoCalcada) -> void:
	jogo = j
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.45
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
	_rasto.para()
	_rasto.cor = ficha.rasto
	calor = 0
	if estado != E.MORTO:
		estado = E.LIVRE
	mede()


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
	fulgor = minf(fulgor + q * (1.4 if jogo.partida.tem("lagrima") else 1.0), 3.0)


## Guarda o comando por um instante: quem aperta cedo não o perde.
func pede(o_que: String) -> void:
	_pedido = o_que
	_pedido_t = OpcoesCalcada.memoria


func aparece(onde: Vector3, olha: float) -> void:
	global_position = onde
	velocity = Vector3.ZERO
	rotation.y = olha
	_dir = Vector3(-sin(olha), 0, -cos(olha))
	preso = false
	alvo = null
	_empurra = Vector3.ZERO
	if not morto:
		estado = E.LIVRE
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
	_t += delta
	_pedido_t = maxf(_pedido_t - delta, 0.0)
	if _pedido_t <= 0.0:
		_pedido = ""
	_invencivel = maxf(_invencivel - delta, 0.0)
	_repouso += delta
	if estado in [E.LIVRE, E.DEFENDE, E.NADA, E.BEBE]:
		folego = minf(folego + delta * (34.0 if estado != E.DEFENDE else 13.0), folego_max)
	aprumo = minf(aprumo + delta * (14.0 if estado != E.DEFENDE else 3.0), aprumo_max)
	curar_em = maxf(curar_em - delta, 0.0)
	if vida < vida_max and not morto and (jogo.partida.tem("lia") or _repouso > 9.0):
		vida = minf(vida + delta * (1.6 if _repouso < 9.0 else 3.0), vida_max)
		vida_mudou.emit(vida, vida_max)
	if preso and (alvo == null or alvo.morto or not alvo.ativo or alvo.global_position.distance_to(global_position) > 24.0):
		alvo = jogo.mestre.mais_perto(global_position, frente(), 14.0)
		preso = alvo != null
	var rumo := _rumo()
	var forca := rumo.length()
	var vai := Vector3.ZERO
	var acel := 11.0
	var no_chao := is_on_floor()
	var agua := MapaRelevo.NIVEL_AGUA
	if global_position.y < agua - 1.05 and estado not in [E.NADA, E.MORTO] and jogo.mundo.altura(global_position.x, global_position.z) < agua - 1.2:
		estado = E.NADA
		_t = 0.0
		figura.faz("boiar", {"entra": 0.3})
		jogo.efeitos.agua(global_position)
		AudioBusManager.toca("agua", global_position)
	match estado:
		E.LIVRE:
			vai = _velocidade(rumo, forca)
			if not no_chao:
				_no_ar += delta
				if _no_ar > BEIRA:
					estado = E.AR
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
		E.AR:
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
			if _pedido == "salto" and _no_ar < BEIRA:
				_salta()
			elif no_chao and velocity.y <= 0.1:
				_aterra()
		E.ROLA:
			var k := _t / 0.74
			vai = _dir * lerpf(8.6, 3.2, smoothstep(0.25, 1.0, k))
			acel = 24.0
			if k >= 1.0 or (k > 0.72 and _pedido != ""):
				estado = E.LIVRE
				figura.solta_acao(0.2)
				_ouve(no_chao)
		E.GOLPE:
			vai = _quadro_golpe(rumo, forca)
			acel = 22.0
		E.MAGIA:
			vai = rumo * ANDA * 0.8
			_vira_alvo(delta, 9.0)
			if not _lancou and _t > 0.36:
				_lancou = true
				figura.faz("magia_solta", {"torso": forca > 0.1, "entra": 0.06, "sai": 0.3})
				jogo.lanca_poder()
			if _t > 0.82:
				estado = E.LIVRE
		E.DEFENDE:
			vai = rumo * ANDA * 0.85
			if preso:
				_vira_alvo(delta, 10.0)
			if not defende and _t > 0.25:
				estado = E.LIVRE
				figura.solta_acao(0.2)
			elif _pedido in ["golpe", "esquiva", "salto"]:
				figura.solta_acao(0.1)
				estado = E.LIVRE
				_ouve(no_chao)
		E.BEBE:
			vai = rumo * ANDA * 0.9
			if not _lancou and _t > 0.62:
				_lancou = true
				frascos -= 1
				vida = minf(vida + vida_max * 0.45, vida_max)
				vida_mudou.emit(vida, vida_max)
				AudioBusManager.toca("cura", global_position)
				jogo.efeitos.brilho(global_position + Vector3(0, 1.2, 0), 1.6, Color(0.9, 0.55, 0.25))
			if _t > 1.05 or _lancou and _pedido == "esquiva":
				estado = E.LIVRE
				figura.solta_acao(0.2)
				_ouve(no_chao)
		E.FERIDO:
			acel = 6.0
			if _t > _tonto:
				estado = E.LIVRE
				_ouve(no_chao)
		E.NADA:
			_nada(delta, rumo, forca)
			return
		E.ICA:
			var k := minf(_t / 0.7, 1.0)
			global_position = _ica_de.lerp(_ica_ate, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * 0.7, 0)
			velocity = Vector3.ZERO
			_vira(delta, _ica_ate - _ica_de, 10.0)
			_imagem(delta)
			if k >= 1.0:
				_vy = 0.0
				_aterra()
			return
		E.MORTO:
			if _t > 3.2:
				jogo.caiu_heroi()
	_empurra = _empurra.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	var k := 1.0 - exp(-acel * delta)
	velocity.x = lerpf(velocity.x, vai.x + _empurra.x, k)
	velocity.z = lerpf(velocity.z, vai.z + _empurra.z, k)
	_vy = velocity.y
	velocity.y = -2.0 if no_chao and velocity.y <= 0.0 else velocity.y - GRAVIDADE * (1.0 if velocity.y > 0.0 else 1.35) * delta
	if estado in [E.LIVRE, E.AR, E.BEBE] and forca > 0.05 or estado == E.ROLA:
		_vira(delta, _dir if estado == E.ROLA else rumo, 14.0 if estado == E.ROLA else 10.0 if no_chao else 4.0)
	floor_max_angle = deg_to_rad(70.0 if global_position.y < agua + 3.6 else 52.0)
	move_and_slide()
	_segura_no_mundo()
	_imagem(delta)


func _velocidade(rumo: Vector3, forca: float) -> Vector3:
	if forca < 0.06:
		return Vector3.ZERO
	var v := lerpf(0.9, ANDA, forca / 0.55) if forca < 0.55 else lerpf(ANDA, CORRE, inverse_lerp(0.55, 0.9, minf(forca, 0.9)))
	if forca > 0.985 and InputRouter.disparar and folego > 1.0:
		v = DISPARA
	return rumo.normalized() * v * float(ficha.passo)


func _vira(delta: float, dir: Vector3, rapidez: float) -> void:
	if dir.length() < 0.05:
		return
	var antes := rotation.y
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rapidez * delta))
	var giro := angle_difference(antes, rotation.y) / maxf(delta, 0.001)
	_inclina = lerpf(_inclina, clampf(giro * 0.035, -0.16, 0.16) * clampf(figura.velocidade / CORRE, 0.0, 1.0), 1.0 - exp(-8.0 * delta))


func _vira_alvo(delta: float, rapidez: float) -> void:
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, frente() if mover.length() < 0.2 else _rumo(), 18.0 if estado == E.MAGIA else float(ficha.chega))
	if a:
		_vira(delta, a.global_position - global_position, rapidez)
	elif mover.length() > 0.2:
		_vira(delta, _rumo(), rapidez)


func _ouve(no_chao: bool) -> void:
	if defende and no_chao and _pedido == "":
		estado = E.DEFENDE
		_t = 0.0
		figura.faz("aparar_segura", {"torso": true, "entra": 0.08})
		return
	match _pedido:
		"golpe":
			_passo_n = 0
			_ataca(ficha.combo[0])
		"pesado":
			if figura.velocidade > 5.0:
				_ataca(ficha.investe)
			elif ficha.pesado.has("circulo") and curar_em > 0.0:
				_pedido = ""
				jogo.hud.aviso("O círculo volta em %d s" % ceili(curar_em))
			else:
				_ataca(ficha.pesado)
		"esquiva":
			if folego > 9.0:
				_rola()
		"frasco":
			_pedido = ""
			if frascos <= 0:
				jogo.hud.aviso("O frasco está vazio")
			elif vida < vida_max:
				estado = E.BEBE
				_t = 0.0
				_lancou = false
				figura.faz("beber", {"torso": true, "ritmo": 1.5, "entra": 0.1})
		"salto":
			if no_chao or _no_ar < BEIRA:
				_salta()
		"poder":
			if jogo.pode_lancar():
				estado = E.MAGIA
				_t = 0.0
				_lancou = false
				figura.faz("magia_abre", {"ritmo": 1.4, "torso": mover.length() > 0.1, "entra": 0.08})
				AudioBusManager.toca("magia", global_position)
			_pedido = ""


func _salta() -> void:
	_pedido = ""
	estado = E.AR
	_t = 0.0
	_no_ar = 1.0
	velocity.y = SALTO
	figura.faz("salto", {"entra": 0.05, "ritmo": 1.5, "sai": 0.25})
	get_tree().create_timer(0.5, false, true).timeout.connect(func() -> void:
		if estado == E.AR and figura.acao == "salto":
			figura.faz("no_ar", {"entra": 0.3}))
	AudioBusManager.toca("salto", global_position, -6.0)


func _aterra() -> void:
	_no_ar = 0.0
	estado = E.LIVRE
	var forte := _vy < -13.0
	jogo.efeitos.poeira(global_position, 1.2 if forte else 0.7)
	AudioBusManager.toca("pousa", global_position, 0.0 if forte else -6.0)
	if forte:
		jogo.camara.treme(0.3)
	if mover.length() > 0.3 and not forte:
		figura.solta_acao(0.16)
	else:
		figura.faz("pousa", {"entra": 0.06, "ritmo": 1.5, "sai": 0.3})


func _rola() -> void:
	_pedido = ""
	folego = maxf(folego - float(ficha.get("rola", 18.0)) * (0.5 if jogo.partida.tem("penas") else 1.0), 0.0)
	estado = E.ROLA
	_t = 0.0
	_dir = _rumo().normalized() if mover.length() > 0.2 else frente()
	_invencivel = 0.42
	figura.faz("rola", {"ritmo": 1.95, "entra": 0.05, "sai": 0.22})
	jogo.efeitos.poeira(global_position, 0.8)
	AudioBusManager.toca("rola", global_position, -4.0)


func _ataca(g: Dictionary) -> void:
	_pedido = ""
	if folego < 6.0:
		return
	folego -= 9.0 if not g.get("forte", false) else 18.0
	estado = E.GOLPE
	_t = 0.0
	_golpe = g
	_bateu = 0
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, _rumo() if mover.length() > 0.2 else frente(), float(ficha.chega))
	_dir = ((a.global_position - global_position) * Vector3(1, 0, 1)).normalized() if a else (_rumo().normalized() if mover.length() > 0.2 else frente())
	figura.faz(g.a, {"ritmo": g.get("ritmo", 1.0), "entra": 0.07, "sai": 0.22})
	if not g.has("tiro") and not g.has("circulo"):
		_rasto.comeca(figura)


func _quadro_golpe(rumo: Vector3, forca: float) -> Vector3:
	var c: float = _t * float(_golpe.get("ritmo", 1.0))
	var bate: float = _golpe.bate
	_vira(get_physics_process_delta_time(), _dir, 16.0 if c < bate else 0.0)
	if _bateu == 0 and c >= bate or _bateu == 1 and _golpe.has("bate2") and c >= float(_golpe.bate2):
		_bateu += 1
		_bate()
	if c >= bate + 0.13 and (_bateu > 1 or not _golpe.has("bate2") or c > float(_golpe.bate2) + 0.1):
		_rasto.para()
		if _pedido == "golpe" and _golpe in ficha.combo:
			_passo_n = (_passo_n + 1) % ficha.combo.size()
			_ataca(ficha.combo[_passo_n])
			return Vector3.ZERO
		if _pedido in ["esquiva", "salto", "poder", "pesado"]:
			estado = E.LIVRE
			_ouve(is_on_floor())
			return Vector3.ZERO
	if c >= float(_golpe.fim):
		estado = E.LIVRE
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
	if float(_golpe.passo) > 0.0 and c > bate - 0.2 and c < bate + 0.03 and d > 1.0:
		return _dir * float(_golpe.passo) / 0.23
	return Vector3.ZERO


func _bate() -> void:
	var p := jogo.partida
	var peso: float = _golpe.dano * p.forca()
	var forte: bool = _golpe.get("forte", false)
	var mira := alvo if preso else jogo.mestre.mais_perto(global_position, _dir, float(ficha.chega) if float(ficha.chega) > 9.0 else 15.0)
	if _golpe.has("circulo"):
		curar_em = 14.0
		jogo.abre_circulo(jogo.no_chao(global_position))
		return
	if _golpe.has("tiro"):
		var chama: bool = _golpe.tiro == "chama"
		var de := figura.arma.global_transform * Vector3(0, 0.84, 0) if chama else global_position + Vector3(0, 1.5, 0) + _dir * 0.5
		jogo.atira(de, mira, peso, _golpe.tiro, _dir)
		AudioBusManager.toca("fogo" if chama else "corta", global_position, -3.0)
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
	var n := jogo.mestre.fere(centro, _golpe.raio, peso, _dir, arco, 5.0 if forte else 2.5, 2.0 if quem == "mecia" else 1.3)
	if quem == "fernao":
		if _golpe.has("calor") and calor >= 5:
			calor = 0
			jogo.efeitos.anel(centro, Color(1.0, 0.42, 0.1), 6.0)
			jogo.efeitos.fagulhas(centro)
			AudioBusManager.toca("estoura", centro, 3.0)
			jogo.camara.treme(0.7)
			n += jogo.mestre.fere(centro, 5.5, 70.0 * p.forca(), Vector3.ZERO, 360.0, 9.0)
		elif n > 0:
			calor = mini(calor + 1, 5)
	if p.tem("brasa") and _golpe == ficha.combo[2]:
		jogo.efeitos.anel(centro, Color(1.0, 0.4, 0.1), 4.0)
		jogo.mestre.fere(centro, 3.8, 16.0 * p.fe(), Vector3.ZERO, 360.0, 2.0)
	if n > 0:
		acende_fulgor(0.10 * minf(n, 3) * (1.6 if forte else 1.0))
		jogo.camara.golpe(_dir, 0.34 if forte else 0.18)
		jogo.pausa_golpe(0.085 if forte else 0.045)


func leva(dano: float, de: Vector3, forte: bool, quem_bate: InimigoCalcada = null) -> void:
	if morto:
		return
	if _invencivel > 0.0:
		return
	dano *= float(DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].dano)
	if jogo.partida.tem("sal") and quem_bate and quem_bate.ficha.quem in ["afogado", "rastejo", "lanceiro"]:
		dano *= 0.8
	var fora := ((global_position - de) * Vector3(1, 0, 1)).normalized()
	if estado == E.DEFENDE and frente().dot(-fora) > 0.2:
		var peito := global_position + frente() * 0.6 + Vector3(0, 1.25, 0)
		jogo.efeitos.aparo(peito)
		if _t < 0.26:
			AudioBusManager.toca("aparo", peito, 3.0)
			jogo.pausa_golpe(0.11)
			jogo.camara.treme(0.3)
			jogo.hud.aviso("Aparou!")
			figura.faz("aparar", {"torso": true, "ritmo": 1.6, "entra": 0.03})
			if quem_bate:
				quem_bate.aparado()
			_invencivel = 0.3
			acende_fulgor(0.4)
			aprumo = minf(aprumo + 18.0, aprumo_max)
			if jogo.partida.tem("dente"):
				vida = minf(vida + 12.0, vida_max)
				vida_mudou.emit(vida, vida_max)
			return
		AudioBusManager.toca("metal", peito)
		aprumo -= dano * (1.5 if forte else 1.1)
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
	if estado == E.GOLPE and _golpe.get("firme", false):
		_invencivel = 0.25 # o martelo não para a meio
		return
	if forte or estado not in [E.MAGIA, E.GOLPE]:
		estado = E.FERIDO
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
	if vida <= 0.0:
		morto = true
		preso = false
		estado = E.MORTO
		_t = 0.0
		figura.faz("morte", {"entra": 0.08, "fixa": true})
		AudioBusManager.toca("morte_heroi", global_position)
		caiu.emit()


func cura_tudo() -> void:
	morto = false
	vida = vida_max
	folego = folego_max
	aprumo = aprumo_max
	frascos = jogo.partida.frascos_max()
	estado = E.LIVRE
	_invencivel = 1.5
	figura.solta_acao(0.0)
	vida_mudou.emit(vida, vida_max)
	levantou.emit()


func _nada(delta: float, rumo: Vector3, forca: float) -> void:
	var fundo := jogo.mundo.altura(global_position.x, global_position.z)
	var y := MapaRelevo.NIVEL_AGUA - 1.32 + 0.05 * sin(_t * 1.8)
	velocity = velocity.lerp(rumo * 2.6, 1.0 - exp(-3.0 * delta))
	velocity.y = (y - global_position.y) * 4.0
	if forca > 0.1 and figura.acao != "nadar":
		figura.faz("nadar", {"entra": 0.4})
	elif forca <= 0.1 and figura.acao != "boiar":
		figura.faz("boiar", {"entra": 0.4})
	_vira(delta, rumo, 5.0)
	if forca > 0.5 and _t > 0.5 and (fundo > MapaRelevo.NIVEL_AGUA - 1.9 or is_on_wall()) and _acha_margem(rumo.normalized()):
		return
	if fundo > MapaRelevo.NIVEL_AGUA - 1.15 or _pedido == "salto":
		if _pedido == "salto":
			_salta()
		else:
			estado = E.LIVRE
			figura.solta_acao(0.35)
	floor_max_angle = deg_to_rad(75)
	move_and_slide()
	_imagem(delta)


## Procura à frente o primeiro lugar seco onde se fica de pé e salta para lá.
func _acha_margem(dir: Vector3, sobe := 0.5) -> bool:
	for i in range(1, 15):
		var p := global_position + dir * 0.4 * i
		var h := jogo.mundo.altura(p.x, p.z)
		if h > maxf(MapaRelevo.NIVEL_AGUA - 0.5, global_position.y + sobe) and jogo.mundo.mapa.normal(p.x, p.z).y > 0.68:
			estado = E.ICA
			_t = 0.0
			_ica_de = global_position
			_ica_ate = jogo.no_chao(Vector3(p.x, h + 1.0, p.z))
			figura.faz("salto", {"entra": 0.1, "ritmo": 1.5, "sai": 0.2})
			jogo.efeitos.agua(global_position)
			AudioBusManager.toca("agua", global_position, -4.0)
			return true
	return false


func _segura_no_mundo() -> void:
	var m := jogo.mundo.altura(global_position.x, global_position.z)
	if global_position.y < m - 1.2:
		global_position.y = m + 0.1
		velocity.y = 0.0
	var l := jogo.mundo.config.tamanho * 0.47
	global_position.x = clampf(global_position.x, -l, l)
	global_position.z = clampf(global_position.z, -l, l)


func _imagem(delta: float) -> void:
	# no chão conta a velocidade ao longo da encosta: é essa que os pés têm de acompanhar
	var v := get_real_velocity().length() if is_on_floor() and Engine.time_scale > 0.5 else Vector2(velocity.x, velocity.z).length()
	var pelas_pernas := estado in [E.LIVRE, E.DEFENDE, E.MAGIA, E.BEBE]
	figura.anda(v if pelas_pernas else 0.0)
	figura.rotation.z = _inclina if estado == E.LIVRE else lerpf(figura.rotation.z, 0.0, 0.2)
	if InputRouter.disparar and v > 5.2 and estado == E.LIVRE:
		folego = maxf(folego - delta * 42.0, 0.0)
	figura.pes.peso = move_toward(figura.pes.peso, 1.0 if estado in [E.LIVRE, E.GOLPE, E.MAGIA, E.DEFENDE, E.BEBE, E.FERIDO] and is_on_floor() else 0.0, delta * 7.0)
	figura.anima(delta)
	_rasto.quadro(delta)


func _passo(_pe: int, onde: Vector3) -> void:
	if estado not in [E.LIVRE, E.DEFENDE, E.MAGIA, E.BEBE] or not is_on_floor():
		return
	var agua := onde.y < MapaRelevo.NIVEL_AGUA + 0.25
	if agua:
		jogo.efeitos.agua(Vector3(onde.x, MapaRelevo.NIVEL_AGUA + 0.03, onde.z))
	elif figura.velocidade > 3.0:
		jogo.efeitos.poeira(onde, 0.35)
	var piso := "passo_agua" if agua else "passo_madeira" if jogo.mundo.sobre_ponte(onde) else "passo_pedra" if jogo.mundo.mapa.estrada(onde.x, onde.z) > 0.5 else "passo_terra"
	AudioBusManager.toca(piso, onde, -14.0 + minf(figura.velocidade, 6.0))

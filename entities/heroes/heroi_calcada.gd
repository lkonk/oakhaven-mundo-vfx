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
const SO_FORA_DO_CHAO: Array[String] = ["no_ar", "boiar", "nadar"]
var jogo: JogoCalcada
var ficha := {}
var figura: Figura
var quem := "brites"
## Os nós da cena (heroi_calcada.tscn).
@onready var corpo: CollisionShape3D = $Corpo
@onready var hurtbox: HurtBox3D = $HurtBox
@onready var hitbox: HitBox3D = $HitBox
@onready var fsm: CombatFSM = $StateMachine
@onready var rola: EstadoRola = $StateMachine/Rolamento
@onready var passo: EstadoQuickstep = $StateMachine/Quickstep
@onready var golpe: EstadoGolpe = $StateMachine/Golpe
@onready var aparo: EstadoAparo = $StateMachine/Aparo
@onready var execucao: EstadoExecucao = $StateMachine/Execucao
@onready var troca: EstadoTransforma = $StateMachine/Transformacao
@onready var tempo_aparo: ParryComponent = $Aparo
@onready var rally: RallyComponent = $Rally
@onready var caster: SpellCasterComponent = $SpellCaster
@onready var assinatura: SignatureSkillComponent = $Assinatura
@onready var forma: WeaponFormComponent = $FormaDaArma
@onready var traco: ClassTraitComponent = $Traco
@onready var progressao: CharacterProgression = $Progressao
@onready var montado: MountedCombatComponent = $Montado
@onready var desce: EstadoDesmonta = $StateMachine/Desmonta
@export var dados: MeleeCombatData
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
var sentido := Vector3.FORWARD
var _no_ar := 0.0
var _lancou := false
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
var rasto: RastoLamina
var _repouso := 0.0
var _segundo := 0.0 # descanso do Segundo fôlego
var _galga := 0.0 # quanto a figura ainda tem de subir para apanhar o corpo, depois de um degrau
var _ladeira := 1.0
var _parado := 0.0
var _ica_de := Vector3.ZERO
var _ica_ate := Vector3.ZERO
var sela := CavaleiroPose.new()
var _da_sela := "" # como acaba o salto da sela: "corre", "rola", "golpe" ou "cai"


func prepara(j: JogoCalcada) -> void:
	jogo = j
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(Passada.HEROI)
	floor_snap_length = Passada.PRENDE
	wall_min_slide_angle = deg_to_rad(6)
	floor_constant_speed = true # a subir ou a descer, a passada mede o mesmo chão
	floor_stop_on_slope = true
	hurtbox.dono = self
	hurtbox.mede(0.33, 1.75)
	fsm.liga(self)
	forma.h = self
	montado.liga(self)
	progressao.liga(self)
	rally.recuperou.connect(_no_rally)
	rasto = RastoLamina.new()
	add_child(rasto)


func veste(q: String) -> void:
	quem = q
	ficha = DadosCalcada.HEROIS[q]
	caster.liga(self, CharacterClassData.de(q))
	assinatura.liga(self, CharacterClassData.de(q))
	traco.liga(self, CharacterClassData.de(q))
	oficio.encanto = {}
	if figura:
		figura.queue_free()
	figura = Figura.new()
	figura.quem = q
	figura.luta = true
	add_child(figura)
	figura.chao = jogo.chao_em(self)
	figura.pes.chao = figura.chao
	figura.passo.connect(_passo)
	ManchaContacto.junta(figura, 0.42)
	if figura.capa:
		figura.capa.arruma()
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
	var peca: String = f if f != "" else Elenco.LISTA[quem].arma
	figura.empunha(peca, f == "adagas")
	ficha = forma.pega(peca, ficha)
	figura.arma.visible = true
	rasto.para()
	rasto.cor = ficha.rasto
	fsm.laco_firme = jogo.partida.sabe("v2")


## Troca entre a arma do ofício e a segunda.
func troca_arma() -> void:
	if morto or not (fsm.livre() or estado in [E.RIDE, E.AIR]) or montado.ocupado():
		return
	jogo.partida.outra = not jogo.partida.outra
	jogo.partida.acerta_soma()
	pega_arma()
	mede()
	figura.acende(0.25)
	AudioBusManager.toca("metal", global_position, -8.0)
	jogo.hud.aviso(ficha.arma if oficio.familia == "" or forma.pesada() else String(jogo.partida.na_mao().get("n", ficha.arma)))


## Muda a forma da arma, com o estalo e as faíscas. Os golpes passam a ser os da outra forma.
func transforma() -> void:
	if forma.dados == null:
		return
	forma.muda()
	ficha = forma.ficha_atual()
	rasto.cor = ficha.rasto
	var l := figura.lamina()
	jogo.efeitos.estalo(figura.arma.global_transform * Vector3(0, l.x, 0), figura.arma.global_transform * Vector3(0, l.y, 0), forma.pesada())
	AudioBusManager.toca("transforma" if forma.pesada() else "transforma_fecha", global_position, 0.0)
	figura.acende(0.2)
	jogo.camara.treme(0.16 if forma.pesada() else 0.08)
	jogo.hud.aviso(forma.nome())


## Parte da vida voltou a bater: um brilho cor de brasa no peito, do lado de quem levou.
func _no_rally(q: float) -> void:
	if q >= 1.0:
		jogo.efeitos.brilho(global_position + Vector3(0, 1.25, 0) + frente() * 0.2, 0.7, Color(1.0, 0.45, 0.2))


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
	sentido = Vector3(-sin(olha), 0, -cos(olha))
	if estado in [E.RIDE, E.DISMOUNT]:
		_larga_sela()
	_da_sela = ""
	preso = false
	alvo = null
	_empurra = Vector3.ZERO
	if not morto:
		estado = E.IDLE
		figura.solta_acao(0.1)
	if figura.capa:
		figura.capa.arruma()


## Levado por uma força durante `segundos`: investidas, recuos, saltos de poder.
func arremessa(v: Vector3, segundos: float) -> void:
	_corre_poder = v
	_corre_t = segundos


## Empurrão que se desfaz sozinho.
func empurra(v: Vector3) -> void:
	_empurra = v


## Uns segundos sem levar golpes, ao chegar ou ao levantar.
func descansa(segundos: float) -> void:
	_invencivel = maxf(_invencivel, segundos)


func frente() -> Vector3:
	return -global_basis.z.normalized()


func para_onde() -> Vector3:
	var b := Basis(Vector3.UP, jogo.camara.vista())
	return (b * Vector3(mover.x, 0, mover.y)).limit_length(1.0)


func _physics_process(delta: float) -> void:
	if jogo == null:
		return
	fsm.passo(delta)
	oficio.quadro(delta)
	rally.quadro(delta)
	tempo_aparo.quadro(delta)
	_invencivel = maxf(_invencivel - delta, 0.0)
	_repouso += delta
	if estado in [E.IDLE, E.MOVE, E.PARRY, E.SWIM, E.DRINK, E.RIDE, E.DISMOUNT]:
		folego = minf(folego + delta * (34.0 if estado != E.PARRY else 13.0) * (1.2 if jogo.partida.sabe("levada") else 1.0) * (1.25 if jogo.partida.sabe("folego3") else 1.0), folego_max)
	_segundo = maxf(_segundo - delta, 0.0)
	if folego < 1.0 and _segundo <= 0.0 and jogo.partida.sabe("folego3"):
		_segundo = 60.0
		folego = folego_max * 0.5
		jogo.hud.aviso("Segundo fôlego")
	aprumo = minf(aprumo + delta * (14.0 if estado != E.PARRY else 3.0) * (1.5 if jogo.partida.sabe("resist2") else 1.0), aprumo_max)
	curar_em = maxf(curar_em - delta, 0.0)
	if vida < vida_max and not morto and (jogo.partida.tem("lia") or _repouso > 9.0):
		vida = minf(vida + delta * (1.6 if _repouso < 9.0 else 3.0), vida_max)
		vida_mudou.emit(vida, vida_max)
	if preso and not fsm.alvo_vale(global_position, 24.0):
		fsm.prende(jogo.mestre.mais_perto(global_position, frente(), 14.0))
	var rumo := para_onde()
	var forca := rumo.length()
	var vai := Vector3.ZERO
	var acel := 11.0
	var no_chao := is_on_floor()
	var agua := MapaMundo.MAR
	_ladeira = lerpf(_ladeira, Passada.ladeira(get_floor_normal(), rumo) if no_chao else 1.0, 1.0 - exp(-9.0 * delta))
	if global_position.y < agua - 1.05 and estado not in [E.SWIM, E.DEAD, E.RIDE, E.DISMOUNT] and jogo.mundo.altura(global_position.x, global_position.z) < agua - 1.2:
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
				# de pés no chão não há pose de voo nem de nado, venha donde vier; e quem anda não espera pelo fim do pouso
				if figura.acao in SO_FORA_DO_CHAO or figura.acao == "pousa" and forca > 0.3:
					figura.solta_acao(0.14)
			# preso numa ribanceira do rio: iça-se
			_parado = _parado + delta if forca > 0.5 and Vector2(get_real_velocity().x, get_real_velocity().z).length() < 0.8 else 0.0
			if _parado > 0.3 and global_position.y < agua + 4.6 and _acha_margem(rumo.normalized()):
				_parado = 0.0
				return
			ouve(no_chao)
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
			if _da_sela != "" and _da_sela != "cai" and fsm.ordem in ["golpe", "pesado"]:
				fsm.gasta()
				_da_sela = "golpe"
			if fsm.ordem == "salto" and _no_ar < BEIRA:
				_salta()
			elif no_chao and velocity.y <= 0.1:
				_aterra()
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
				ouve(no_chao)
		E.STAGGER:
			acel = 6.0
			if _t > _tonto:
				estado = E.IDLE
				ouve(no_chao)
		E.RIDE:
			_cavalga(delta, rumo)
			return
		E.DISMOUNT:
			if desce.leva(delta):
				_larga_sela()
				figura.faz("pousa", {"entra": 0.12, "ritmo": 1.7, "sai": 0.25})
				ouve(true)
			return
		E.SWIM:
			_nada(delta, rumo, forca)
			return
		E.CLIMB:
			var k := minf(_t / 0.7, 1.0)
			global_position = _ica_de.lerp(_ica_ate, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * 0.7, 0)
			velocity = Vector3.ZERO
			vira(delta, _ica_ate - _ica_de, 10.0)
			_imagem(delta)
			if k >= 1.0:
				_vy = 0.0
				_aterra()
			return
		E.DEAD:
			if _t > 3.2:
				jogo.caiu_heroi()
		_: # os estados de luta: cada um é um nó da StateMachine
			var no := fsm.no()
			vai = no.quadro(delta, rumo, forca, no_chao)
			acel = no.acel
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
	if na_mira():
		vira_alvo(delta, 11.0)
	elif estado in [E.IDLE, E.MOVE, E.AIR, E.DRINK] and forca > 0.05:
		vira(delta, rumo, 10.0 if no_chao else 4.0)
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
	if not no_chao or plana.length() < 0.8 or not (fsm.livre() or estado in [E.DODGE, E.QUICKSTEP]):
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
	if na_mira():
		var c := frente().dot(rumo.normalized()) # 1 a direito, 0 de lado, -1 para trás
		v *= lerpf(dados.lado_ritmo, 1.0, c) if c > 0.0 else lerpf(dados.lado_ritmo, dados.tras_ritmo, -c)
	return rumo.normalized() * v * _ladeira * float(ficha.passo) * (1.0 + jogo.partida.soma("vel"))


func vira(delta: float, dir: Vector3, rapidez: float) -> void:
	if dir.length() < 0.05:
		return
	var antes := rotation.y
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rapidez * delta))
	var giro := angle_difference(antes, rotation.y) / maxf(delta, 0.001)
	_inclina = lerpf(_inclina, clampf(giro * 0.045, -0.24, 0.24) * clampf(figura.velocidade / CORRE, 0.0, 1.2), 1.0 - exp(-8.0 * delta))


func vira_alvo(delta: float, rapidez: float) -> void:
	var a := alvo if preso else jogo.mestre.mais_perto(global_position, frente() if mover.length() < 0.2 else para_onde(), 18.0 if estado == E.CAST else float(ficha.chega))
	if a:
		vira(delta, a.global_position - global_position, rapidez)
	elif mover.length() > 0.2:
		vira(delta, para_onde(), rapidez)


## Preso a um inimigo e a andar: o peito fica nele e os pés vão para onde a vara manda. A correr a sério, não.
func na_mira() -> bool:
	return preso and alvo != null and fsm.livre() and is_on_floor() and not (InputRouter.disparar and mover.length() > 0.8)


## Gasta a ordem guardada: decide o estado que vem a seguir.
func ouve(no_chao: bool) -> void:
	if defende and no_chao and fsm.ordem == "":
		aparo.comeca()
		return
	match fsm.ordem:
		"golpe":
			var aberto := execucao.procura() if no_chao else null
			if aberto:
				execucao.comeca(aberto)
			else:
				golpe.passo_n = 0
				golpe.comeca(ficha.combo[0])
		"pesado":
			if figura.velocidade > 5.0:
				golpe.comeca(ficha.investe)
			elif ficha.pesado.has("circulo") and curar_em > 0.0 and not traco.abre_ja():
				fsm.ordem = ""
				jogo.hud.aviso("O círculo volta em %d s" % ceili(curar_em))
			else:
				golpe.comeca(ficha.pesado)
		"esquiva":
			if folego > (9.0 if not preso else 5.0):
				if preso and no_chao:
					passo.comeca()
				else:
					rola.comeca()
		"forma":
			if forma.dados:
				troca.comeca()
			else:
				fsm.gasta()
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
		"poder": # o botão grande: lume básico de quem conjura, consumível de quem não
			if caster.can_use_magic():
				caster.basico()
			else:
				assinatura.atira_item()
		"casa1", "casa2", "casa3", "casa4":
			var casa := CombatFSM.CASAS.find(fsm.ordem)
			if caster.can_use_magic():
				caster.conjura(casa)
			else:
				assinatura.usa(casa)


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
	if _da_sela != "":
		_acaba_salto()
		return
	_pouso_v = clampf(_vy * 0.16, -2.6, -0.5) # as pernas dobram conforme a queda
	if _vy > -2.5: # um degrau, ou acabado de chegar: nem pó nem baque
		return
	jogo.efeitos.poeira(global_position, 1.2 if forte else 0.7)
	AudioBusManager.toca("pousa", global_position, 0.0 if forte else -6.0)
	if forte:
		jogo.camara.treme(0.3)
	if mover.length() > 0.3 and not forte:
		figura.solta_acao(0.16)
	else:
		figura.faz("pousa", {"entra": 0.06, "ritmo": 1.5, "sai": 0.3})


func dispara(peso: float, mira: InimigoCalcada) -> void:
	var t: String = golpe.atual.tiro
	var de := global_position + Vector3(0, 1.5 if estado != E.RIDE else 2.6, 0) + sentido * 0.5
	if t in ["chama", "luz"]:
		de = figura.arma.global_transform * Vector3(0, 0.84, 0)
	var n := int(golpe.atual.get("leque", 1))
	for i in n:
		var lado := (i - (n - 1) * 0.5) * 0.2
		jogo.atira(de, mira if lado == 0.0 or t == "luz" else null, peso, t, sentido.rotated(Vector3.UP, lado))
	AudioBusManager.toca("fogo" if t == "chama" else "corta", global_position, -3.0)
	if t == "machado" or t == "setaforte":
		jogo.camara.golpe(sentido, 0.16)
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
		if estado in [E.DODGE, E.QUICKSTEP]:
			traco.esquivou_de(quem_bate)
		return
	dano *= jogo.magia.passa_dano() * (1.0 - jogo.partida.defesa())
	dano *= float(DadosCalcada.DIFICULDADES[jogo.partida.dificuldade].dano)
	if jogo.partida.tem("sal") and quem_bate and quem_bate.ficha.quem in ["afogado", "rastejo", "lanceiro"]:
		dano *= 0.8
	var fora := ((global_position - de) * Vector3(1, 0, 1)).normalized()
	var na_guarda := estado == E.PARRY and (frente().dot(-fora) > 0.2 or traco.cobre_costas())
	if na_guarda:
		dano = aparo.recebe(dano, fora, forte, quem_bate)
		if dano < 0.0:
			return
		_repouso = 0.0
		if aprumo > 0.0:
			_perde(dano)
			rally.perdeu(dano, true)
			return
		aprumo = aprumo_max * 0.5
		jogo.hud.aviso("Guarda aberta")
		forte = true
	var antes := dano
	dano = traco.recebe(dano, quem_bate)
	var vela := dano < antes * 0.5 # uma vela apagou-se no lugar dele: dói menos e não atira ao chão
	if vela or forte and estado == E.ATTACK and jogo.partida.sabe("resist3"):
		forte = false
	_repouso = 0.0
	figura.acende(0.8)
	_empurra = fora * (8.0 if forte else 4.5)
	rasto.para()
	jogo.efeitos.golpe(global_position + Vector3(0, 1.2, 0), fora, "heroi")
	AudioBusManager.toca("ferido", global_position)
	jogo.camara.treme(0.6 if forte else 0.35)
	jogo.hud.sangra(dano / vida_max)
	_perde(dano)
	if morto:
		return
	rally.perdeu(dano)
	if estado == E.RIDE:
		_invencivel = 0.45
		if jogo.montaria.leva(dano, forte):
			desmonta(true)
		return
	if estado == E.ATTACK and golpe.atual.get("firme", false):
		_invencivel = 0.25 # o martelo não para a meio
		traco.aguentou()
		return
	if forte or estado not in [E.CAST, E.ATTACK] and not vela:
		estado = E.STAGGER
		_t = 0.0
		_tonto = (0.62 if forte else 0.42) * (0.5 if jogo.partida.sabe("resist3") else 1.0)
		figura.faz(["ferido", "ferido_b"].pick_random(), {"entra": 0.04, "ritmo": 0.9})
	_invencivel = 0.35


func _perde(dano: float) -> void:
	vida = maxf(vida - dano, 0.0)
	vida_mudou.emit(vida, vida_max)
	if vida <= 0.0 and jogo.partida.tem("corda") and jogo.partida.corda != jogo.partida.ciclo:
		jogo.partida.corda = jogo.partida.ciclo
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
		rally.limpa()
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
			sentido = d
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
			if estado == E.CAST: # habilidade: o corpo já leva a arma ao alto, o estado fica até bater no chão
				_no_ar = 0.0
				return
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
	rally.limpa()
	vida = vida_max
	folego = folego_max
	aprumo = aprumo_max
	frascos = jogo.partida.frascos_max()
	assinatura.repoe()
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
	vira(delta, rumo, 5.0)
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
# O que se faz na sela está em MountedCombatComponent, a pose em CavaleiroPose, sair parado em EstadoDesmonta.

## Chama, monta ou desmonta, conforme onde o cavalo está.
func cavalo() -> void:
	var m := jogo.montaria
	if estado == E.RIDE:
		desmonta()
	elif not fsm.livre():
		return
	elif m.global_position.distance_to(global_position) < (4.4 if m.est == Montaria.Est.VEM else 3.6):
		monta()
	else:
		m.chama()
		if mover.length() < 0.8:
			figura.faz("chamar", {"torso": true, "entra": 0.12})
			get_tree().create_timer(0.7, false, true).timeout.connect(func() -> void:
				if figura.acao == "chamar":
					figura.solta_acao(0.25))


## Também se salta para a sela com o cavalo a correr ao lado: ele não perde a pressa.
func monta() -> void:
	if not fsm.livre() or jogo.montaria.est == Montaria.Est.FOGE:
		return
	estado = E.RIDE
	montado.larga()
	figura.solta_acao(0.15)
	sela.senta(figura)
	jogo.montaria.sobe_alguem()
	collision_mask = 0
	velocity = Vector3.ZERO
	AudioBusManager.toca("rola", global_position, -8.0)


## Sai da sela. Parado, passa a perna; em andamento, salta para o lado e acaba a correr; a galope, a rolar.
## `atirado`: deitado abaixo por um golpe.
func desmonta(atirado := false) -> void:
	var m := jogo.montaria
	var x := m.global_basis.x
	# para onde aponta a vara; sem vara, para o lado de quem vê, que o cavalo não o tape
	var ve := (jogo.camara.lente.global_position - m.global_position).dot(x)
	var quer := signf(para_onde().dot(x)) if absf(para_onde().dot(x)) > 0.3 else 1.0 if ve > 1.2 else -1.0
	var lado := quer
	var onde := m.global_position
	var achou := false
	for s: float in [quer, -quer]:
		var p := m.global_position + x * s * 1.15
		p.y = jogo.mundo.altura(p.x, p.z)
		if jogo.no_chao(p).y > p.y:
			p.y = jogo.no_chao(p).y
		if absf(p.y - m.global_position.y) < 1.6 and not m.ocupado(p - Vector3(0, 0.55, 0)):
			lado = s
			onde = p + Vector3(0, 0.03, 0)
			achou = true
			break
	var vel := m.velocity * Vector3(1, 0, 1)
	var depressa := vel.length()
	montado.larga()
	if achou and not atirado and not m.no_ar and depressa < 1.6 and sela.k > 0.9:
		m.desce_alguem()
		m.fisica.v = 0.0
		collision_mask = 1 | 2
		desce.comeca(m, lado, onde)
		return
	_larga_sela()
	global_position = m.global_position + (x * lado * 0.75 if achou else Vector3.ZERO) + Vector3(0, 0.75, 0)
	var fora := x * lado * (2.6 + depressa * 0.09)
	velocity = vel * (0.72 if atirado else 0.88) + fora + Vector3(0, 4.6 if atirado else 4.0 + depressa * 0.07, 0)
	_no_ar = 1.0
	estado = E.AIR
	_t = 0.0
	_da_sela = "cai" if atirado else "rola" if depressa > 6.0 else "corre"
	rotation.y = m.rumo
	if atirado:
		_invencivel = 1.1
		figura.faz("derrubado", {"entra": 0.07, "ritmo": 1.0, "fixa": true})
		jogo.camara.treme(0.5)
	else:
		_invencivel = maxf(_invencivel, 0.5)
		figura.faz("salto", {"entra": 0.06, "ritmo": 1.4, "sai": 0.2})
		AudioBusManager.toca("salto", global_position, -5.0)


## Fim do salto da sela, já no chão. O balanço do cavalo ainda vem no corpo.
func _acaba_salto() -> void:
	var como := _da_sela
	_da_sela = ""
	_no_ar = 0.0
	estado = E.IDLE
	jogo.efeitos.poeira(global_position, 1.2)
	AudioBusManager.toca("pousa", global_position, -3.0)
	var plana := velocity * Vector3(1, 0, 1)
	match como:
		"golpe": # cai em cima de quem estiver, com o peso da corrida
			var g: Dictionary = ficha.get("investe", ficha.combo[0]).duplicate()
			g.dano = float(g.dano) * (1.0 + 0.05 * plana.length())
			g.forte = true
			golpe.passo_n = 0
			golpe.comeca(g)
		"rola":
			if mover.length() < 0.2 and plana.length() > 1.0:
				rotation.y = atan2(-plana.x, -plana.z)
			rola.comeca()
		"cai":
			estado = E.STAGGER
			_t = 0.0
			_tonto = 1.25
			_invencivel = 1.4
			empurra(plana * 0.6)
			get_tree().create_timer(0.45, false, true).timeout.connect(func() -> void:
				if estado == E.STAGGER and not morto:
					figura.faz("levantar", {"entra": 0.18, "ritmo": 1.5, "sai": 0.25}))
		_:
			_pouso_v = -0.9
			empurra(plana * 0.5)
			if mover.length() < 0.3:
				figura.faz("pousa", {"entra": 0.06, "ritmo": 1.6, "sai": 0.25})
			else:
				figura.solta_acao(0.12)


func _larga_sela() -> void:
	estado = E.IDLE
	montado.larga()
	collision_mask = 1 | 2
	sela.larga(figura)
	if jogo.montaria.est == Montaria.Est.MONTADO:
		jogo.montaria.desce_alguem()


func _cavalga(delta: float, rumo: Vector3) -> void:
	var m := jogo.montaria
	if sela.k < 0.75:
		m.conduz(delta, Vector3.ZERO if m.v < 3.0 else m.frente(), false, false)
	else:
		m.conduz(delta, rumo, InputRouter.disparar and mover.length() > 0.8, defende)
		montado.ordens(rumo)
	if estado != E.RIDE: # a ordem tirou-o da sela
		return
	global_position = m.global_position
	rotation.y = m.rumo
	velocity = m.velocity
	montado.quadro(delta)
	m.imagem(delta)
	figura.anda(0.0)
	figura.pes.peso = 0.0
	sela.antes(figura)
	figura.anima(delta)
	sela.quadro(delta, figura, m, montado.vira(), montado.ocupado(), montado.pende())
	rasto.quadro(delta)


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
		global_position.x = clampf(global_position.x, MapaMundo.X0 + MapaMundo.BORDA, MapaMundo.X0 + MapaMundo.LADO - MapaMundo.BORDA)
		global_position.z = clampf(global_position.z, MapaMundo.Z0 + MapaMundo.BORDA, MapaMundo.Z0 + MapaMundo.LADO - MapaMundo.BORDA)


func _imagem(delta: float) -> void:
	# no chão conta a velocidade ao longo da encosta: é essa que os pés têm de acompanhar
	var v := get_real_velocity().length() if is_on_floor() and Engine.time_scale > 0.5 else Vector2(velocity.x, velocity.z).length()
	var pelas_pernas := estado in [E.IDLE, E.MOVE, E.PARRY, E.CAST, E.DRINK, E.TRANSFORM]
	figura.anda(v if pelas_pernas else 0.0)
	if preso and is_on_floor() and (na_mira() or estado in [E.PARRY, E.ATTACK, E.CAST, E.EXECUTE, E.TRANSFORM]):
		var l := (Vector3(velocity.x, 0, velocity.z) if pelas_pernas else Vector3.ZERO) * global_basis
		figura.anda_na_mira(Vector2(l.x, -l.z))
	elif estado != E.QUICKSTEP:
		figura.larga_mira()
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
	figura.pes.peso = move_toward(figura.pes.peso, 1.0 if estado in [E.IDLE, E.MOVE, E.ATTACK, E.CAST, E.PARRY, E.DRINK, E.STAGGER, E.QUICKSTEP, E.EXECUTE, E.TRANSFORM] and is_on_floor() else 0.0, delta * 7.0)
	figura.anima(delta)
	if _some > 0.0:
		_some -= delta
		figura.desfaz(0.62 if _some > 0.0 else 0.0)
	rasto.quadro(delta)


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

class_name Inimigo
extends CharacterBody3D
## Um inimigo. Regras aqui (vida, golpes, estados); a imagem está em Figura.

enum E { RONDA, PERSEGUE, RODEIA, GOLPE, FERIDO, CAIDO, MORTO }

var ficha: FichaInimigo
var mestre: MestreInimigos
var figura: Figura
var ativo := false
var morto := false
var vida := 1.0
var estado := E.RONDA
var casa := Vector3.ZERO
var furia := false

var _t := 0.0
var _espera := 0.0
var _alvo := Vector3.ZERO
var _golpe := {}
var _batidas := 0
var _abalo := 0.0
var _empurra := Vector3.ZERO
var _lado := 1.0
var _some := 0.0
var _boia := 0.0
var _olho: MeshInstance3D
var _salta_anima := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	floor_max_angle = deg_to_rad(58)
	floor_snap_length = 0.6
	var c := CapsuleShape3D.new()
	c.radius = ficha.raio
	c.height = ficha.altura
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = ficha.altura * 0.5
	add_child(s)
	figura = Figura.new()
	figura.quem = ficha.quem
	figura.trocas = ficha.trocas
	add_child(figura)
	figura.passo.connect(func(_p: int, onde: Vector3) -> void:
		if ficha.raio > 0.45:
			mestre.jogo.efeitos.poeira(onde, 0.6 if not ficha.chefe else 0.4)
			mestre.jogo.sons.toca("passo_pesado", onde, -8.0))
	_olho = VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("clarao", {"cor": Color(1.0, 0.35, 0.2)}), Vector3(0, ficha.altura * 0.93, 0))
	_olho.visible = false


func nasce(onde: Vector3, olha := 0.0) -> void:
	casa = onde
	global_position = onde
	rotation.y = olha
	vida = ficha.vida
	morto = false
	ativo = true
	furia = false
	estado = E.RONDA
	_t = 0.0
	_espera = randf_range(0.5, 2.0)
	_alvo = onde
	_abalo = 0.0
	_empurra = Vector3.ZERO
	velocity = Vector3.ZERO
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = 2
	figura.solta_acao(0.0)
	figura.desfaz(0.0)
	figura.pes.peso = 0.0 if ficha.flutua else 1.0
	figura.chao = mestre.jogo.chao_em(self)
	figura.pes.chao = figura.chao
	if figura.capa:
		figura.capa.visible = true
		figura.capa.arruma()


func recolhe() -> void:
	ativo = false
	morto = false
	visible = false
	collision_layer = 0
	process_mode = Node.PROCESS_MODE_DISABLED


func a_atacar() -> bool:
	return estado == E.GOLPE


func _ate_heroi() -> Vector3:
	return (mestre.jogo.heroi.global_position - global_position) * Vector3(1, 0, 1)


## Chamado pelo mestre algumas vezes por segundo.
func decide() -> void:
	if morto or estado in [E.GOLPE, E.FERIDO, E.CAIDO]:
		return
	var h := mestre.jogo.heroi
	var d := _ate_heroi().length()
	if estado == E.RONDA:
		if d < ficha.vista and not h.morto:
			estado = E.PERSEGUE
			mestre.jogo.sons.toca("rosna_" + ficha.quem, global_position)
			for i in mestre.todos: # chama os vizinhos
				if i.ativo and i.estado == E.RONDA and i.global_position.distance_to(global_position) < 9.0:
					i.estado = E.PERSEGUE
		return
	if h.morto or d > ficha.vista * 2.2 or global_position.distance_to(casa) > 55.0:
		estado = E.RONDA
		_alvo = casa
		return
	if _espera <= 0.0 and d < _alcance_max():
		var g := _escolhe(d)
		if not g.is_empty() and mestre.pede_vez(self):
			_ataca(g)
			return
	estado = E.RODEIA if d < ficha.alcance * 1.9 else E.PERSEGUE


func _alcance_max() -> float:
	var m := 0.0
	for g in ficha.golpes:
		m = maxf(m, float(g.alc) + float(g.passo) * 0.8)
	return m


func _escolhe(d: float) -> Dictionary:
	var l: Array[Dictionary] = []
	for g in ficha.golpes:
		if g.get("furia", false) and not furia:
			continue
		if g.get("longe", false) != (d > ficha.alcance * 1.6) and not g.get("projetil", false):
			continue
		if d < float(g.alc) + float(g.passo) * 0.7:
			l.append(g)
	return l.pick_random() if not l.is_empty() else {}


func _ataca(g: Dictionary) -> void:
	estado = E.GOLPE
	_golpe = g
	_batidas = 0
	_t = 0.0
	figura.faz(g.a, {"ritmo": _ritmo(), "entra": 0.14, "sai": 0.3})
	mestre.jogo.sons.toca("aviso" if ficha.quem != "espectro" else "sussurro", global_position, -4.0)
	_olho.visible = true


func _ritmo() -> float:
	return float(_golpe.ritmo) * (1.18 if furia else 1.0)


func leva(dano: float, de: Vector3, forca := 3.0) -> void:
	if morto or not ativo:
		return
	vida -= dano
	figura.acende(1.0)
	var fora := (global_position - de) * Vector3(1, 0, 1)
	var peito := global_position + Vector3(0, ficha.altura * 0.62, 0)
	mestre.jogo.efeitos.golpe(peito, -fora.normalized(), ficha.quem)
	mestre.jogo.hud.numero(peito + Vector3(0, 0.5, 0), dano)
	mestre.jogo.sons.toca("carne" if ficha.quem in ["carnical", "bruto"] else "metal", peito)
	_empurra = fora.normalized() * forca * (14.0 / (14.0 + ficha.firmeza)) * 1.6
	if estado == E.RONDA:
		estado = E.PERSEGUE
	if vida <= 0.0:
		_morre()
		return
	if ficha.chefe and not furia and vida < ficha.vida * 0.5:
		furia = true
		_abalo = 0.0
		figura.faz("chamar", {"ritmo": 1.6, "sai": 0.3})
		estado = E.FERIDO
		_t = 0.0
		_espera = 1.3
		mestre.jogo.efeitos.anel(global_position, Color(0.3, 0.8, 1.0), 7.0)
		mestre.jogo.camara.treme(0.7)
		mestre.jogo.sons.toca("rosna_cavaleiro", global_position, 4.0)
		return
	_abalo += dano
	if _abalo >= ficha.firmeza:
		_abalo = 0.0
		_olho.visible = false
		_t = 0.0
		if dano > ficha.vida * 0.3 and not ficha.chefe and not ficha.flutua:
			estado = E.CAIDO
			figura.faz("derrubado", {"entra": 0.06, "fixa": true})
		else:
			estado = E.FERIDO
			figura.faz(["ferido", "ferido_b"].pick_random(), {"entra": 0.05, "ritmo": 0.75})
			_espera = 0.45


func _morre() -> void:
	morto = true
	estado = E.MORTO
	_t = 0.0
	_olho.visible = false
	collision_layer = 0
	figura.faz("morte", {"entra": 0.08, "fixa": true, "ritmo": 1.15})
	mestre.jogo.sons.toca("morte_" + ficha.quem, global_position)
	mestre.morreu.emit(self)
	if ficha.chefe:
		mestre.chefe_mudou.emit(null)


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	_t += delta
	_espera = maxf(_espera - delta, 0.0)
	_abalo = maxf(_abalo - delta * ficha.firmeza * 0.25, 0.0)
	var h := mestre.jogo.heroi
	var longe := global_position.distance_to(h.global_position)
	var vai := Vector3.ZERO
	var olha := Vector3.ZERO
	match estado:
		E.RONDA:
			var d := (_alvo - global_position) * Vector3(1, 0, 1)
			if d.length() < 0.6 or _t > 9.0:
				if _espera <= 0.0:
					_alvo = casa + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
					_espera = randf_range(2.0, 5.0)
					_t = 0.0
			elif _espera <= 0.0 or d.length() > 7.0:
				vai = d.normalized() * ficha.andar
				olha = d
		E.PERSEGUE:
			olha = _ate_heroi()
			if olha.length() > ficha.alcance * 0.85:
				vai = olha.normalized() * ficha.velocidade
		E.RODEIA:
			olha = _ate_heroi()
			var dir := olha.normalized()
			var falta := olha.length() - ficha.alcance * (1.15 if _espera <= 0.0 else 1.5)
			if _t > 2.2:
				_t = 0.0
				_lado = -_lado if randf() < 0.6 else _lado
			vai = (dir * clampf(falta, -1.0, 1.0) + Vector3(-dir.z, 0, dir.x) * _lado * 0.75).limit_length(1.0) * ficha.andar * 1.35
		E.GOLPE:
			_quadro_golpe(delta, h)
			olha = _ate_heroi() if _batidas == 0 or _golpe.get("furia", false) else Vector3.ZERO
			var c := _t * _ritmo()
			var b: float = _golpe.bate[mini(_batidas, _golpe.bate.size() - 1)]
			if c > b - 0.28 and c < b + 0.02 and _ate_heroi().length() > ficha.raio + 1.0:
				vai = -global_basis.z * float(_golpe.passo) / 0.3 * _ritmo() / _golpe.bate.size()
		E.FERIDO:
			if _t > (0.42 if not ficha.chefe else 1.3 if furia and _espera > 0.0 else 0.5):
				estado = E.RODEIA
		E.CAIDO:
			if _t > 1.5 and figura.acao == "":
				figura.faz("levantar", {"entra": 0.2, "ritmo": 1.2})
				_t = -1.2
			elif _t > -0.05 and _t < 0.1 and figura.acao == "levantar":
				estado = E.RODEIA
		E.MORTO:
			if _t > 2.3:
				_some = (_t - 2.3) / 1.6
				figura.desfaz(clampf(_some, 0.001, 1.0))
				if _some >= 1.0:
					recolhe()
					return
	if olha.length() > 0.1:
		var alvo := atan2(-olha.x, -olha.z)
		rotation.y = lerp_angle(rotation.y, alvo, 1.0 - exp(-(4.0 if estado == E.GOLPE else 8.0) * delta))
	_empurra = _empurra.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	var acel := 1.0 - exp(-10.0 * delta)
	velocity.x = lerpf(velocity.x, vai.x + _empurra.x, acel)
	velocity.z = lerpf(velocity.z, vai.z + _empurra.z, acel)
	velocity.y = velocity.y - 22.0 * delta if not is_on_floor() else -1.0
	if longe < 60.0:
		move_and_slide()
	var m := mestre.jogo.mundo.altura(global_position.x, global_position.z)
	if global_position.y < m - 1.5:
		global_position.y = m + 0.2
	if ficha.flutua:
		_boia += delta
		figura.position.y = 0.32 + 0.09 * sin(_boia * 1.9) - (0.3 if morto else 0.0) * minf(_t, 1.0)
	_anima(delta, longe)


func _quadro_golpe(_d: float, h: HeroiJogo) -> void:
	var c := _t * _ritmo()
	var b: Array = _golpe.bate
	if _batidas < b.size():
		var falta := (float(b[_batidas]) - c) / _ritmo()
		_olho.visible = falta < 0.42 and falta > 0.05
		_olho.scale = Vector3.ONE * (0.9 if ficha.raio < 0.45 else 1.5) * clampf(1.0 - absf(falta - 0.22) * 4.0, 0.05, 1.0)
		if c >= float(b[_batidas]):
			_batidas += 1
			_bate(h)
	elif c > float(_golpe.fim):
		_olho.visible = false
		if _golpe.has("segue") and _ate_heroi().length() < 4.6 and (furia or randf() < 0.65):
			_ataca(ficha.golpes[int(_golpe.segue)])
			return
		_espera = randf_range(ficha.espera.x, ficha.espera.y) * (0.6 if furia else 1.0)
		estado = E.RODEIA
		_t = 0.0


func _bate(h: HeroiJogo) -> void:
	var j := mestre.jogo
	if _golpe.get("projetil", false):
		figura.faz("magia_solta", {"entra": 0.05, "sai": 0.3})
		j.atira(figura.osso("hand_l") + Vector3(0, 0.1, 0), h, ficha.dano, false)
		return
	j.sons.toca("corta", global_position, 0.0 if ficha.raio < 0.45 else 3.0)
	var frente := -global_basis.z
	if _golpe.get("chao", false):
		var p := global_position + frente * float(_golpe.alc) * 0.7
		j.efeitos.pancada(j.no_chao(p), 1.6)
		j.camara.treme(0.55 if longe_de(h) < 9.0 else 0.2)
		j.sons.toca("pancada", p)
	var d := _ate_heroi()
	if d.length() < float(_golpe.alc) and absf(h.global_position.y - global_position.y) < 2.0 and rad_to_deg(d.angle_to(frente)) < float(_golpe.arco) * 0.5:
		h.leva(ficha.dano * float(_golpe.forca), global_position, ficha.raio > 0.45, self)


func longe_de(n: Node3D) -> float:
	return global_position.distance_to(n.global_position)


## O herói aparou no momento certo.
func aparado() -> void:
	_olho.visible = false
	_t = 0.0
	estado = E.FERIDO
	_espera = 1.1
	_abalo = 0.0
	figura.faz("ferido_b", {"entra": 0.04, "ritmo": 0.4})


## Longe da câmara a animação avança menos vezes.
func _anima(delta: float, longe: float) -> void:
	figura.anda(Vector2(velocity.x, velocity.z).length() if estado != E.GOLPE else 0.0)
	_salta_anima += delta
	if longe > 55.0:
		return
	if longe > 26.0 and _salta_anima < 0.05:
		return
	figura.pes.active = longe < 18.0 and not ficha.flutua and not morto
	figura.anima(_salta_anima)
	_salta_anima = 0.0

class_name InimigoCalcada
extends CharacterBody3D
## Um inimigo. Regras aqui (vida, golpes, estados); a imagem está em Figura.
## Guarda um lugar, de dia e de noite, e volta para ele se o deixarem.
## Como luta vem todo de fora: `arq` (EnemyArchetype) diz o jeito e os golpes, `selector` escolhe e `cerebro` conta o tempo.
## Aqui não há nomes de inimigos: um golpe novo é uma linha em res://data/movesets/.

enum E { RONDA, PERSEGUE, RODEIA, GOLPE, FERIDO, CAIDO, MORTO, EXPOSTO }

var ficha: FichaInimigo
var mestre: MestreCalcada
var figura: Figura
var ativo := false
var morto := false
var vida := 1.0
var vida_cheia := 1.0
## Sair de GOLPE, seja porque caminho for, larga o golpe a meio e devolve o lugar.
var estado := E.RONDA:
	set(v):
		var antes := estado
		estado = v
		if antes == E.GOLPE and v != E.GOLPE:
			_larga_golpe()
var casa := Vector3.ZERO
var furia := false
var lugar := ""
## Dureza da terra de onde vem (1 a 7) e, se for um veterano ou senhor, o nome próprio.
var nivel := 1
var nome := ""
var senhor := false
## Quando foi chamado pela última vez (relógio do mestre).
var usado := 0.0
var sobe := 0.0 # segundos a sair da água
## Segundos de guarda partida que faltam: enquanto houver, o herói pode executá-lo.
var exposto := 0.0
var hurtbox: HurtBox3D
var hitbox: HitBox3D
var aberto := 0.0 # aparado ou sem aprumo: leva o dobro

var _t := 0.0
var _espera := 0.0
var _alvo := Vector3.ZERO
var arq: EnemyArchetype
var cerebro := EnemyBrainFSM.new()
var selector := PatternSelector.new()
var fase := 1
## O passo da série que está a bater agora.
var _golpe := {}
var _distracao := &"" # o que o herói fez de errado há pouco
var _distrai := 0.0
var _passo_t := 0.0 # para o vaivém dos duelistas
var _guarda_alta := false
var _salto := 0.0
var _abalo := 0.0
var _empurra := Vector3.ZERO
var _lado := 1.0
var _some := 0.0
var _boia := 0.0
var _olho: MeshInstance3D
var _salta_anima := 0.0
var _preso_t := 0.0 # há quanto tempo empurra uma parede
var _volta_t := 0.0 # segundos que ainda anda ao longo dela
var _volta := Vector3.ZERO
var _volta_lado := 1.0
## Males em curso: nome -> [segundos, força]. Os chefes sacodem-nos depressa e não gelam nem flutuam.
var males := {}
## O que as armas do herói lhe vão deixando: medidas de runa (0 a 1), fendas do machado, ecos e a veia aberta.
var medidas := {}
var fendas := 0
var ecos := 0
var veia := 0.0
var _conta := 0.0 # dano guardado enquanto as engrenagens o prendem
var _arde := 0.0
var _puxao := Vector3.ZERO
var _alto := 0.0
## Guarda mágica: "" ou a categoria que a parte ("controle", "forca", "dano"), e o que ainda aguenta (1 a 0).
var guarda := ""
var guarda_q := 0.0
var _casca: MeshInstance3D
## Atirado pelo ar: velocidade e segundos que faltam até se dar por caído.
var _voo := Vector3.ZERO
var _voa := 0.0
var _bateu_em: Array[InimigoCalcada] = []
var _no_ar_golpes := 0 # pancadas de arma que já levou suspenso
var _tamanho := 1.0
var _escala := 1.0 # da figura, sem o tamanho de cada um


func _ready() -> void:
	arq = ficha.arquetipo
	cerebro.passou.connect(_passou)
	cerebro.segurou.connect(func(q: float) -> void: figura.apressa(q))
	cerebro.soltou.connect(func(q: float) -> void: figura.apressa(q))
	cerebro.bateu.connect(_bate)
	cerebro.mudou.connect(_mudou)
	cerebro.acabou.connect(_acabou)
	collision_layer = 2
	collision_mask = 1 | 2 | 4
	floor_max_angle = deg_to_rad(Passada.INIMIGO)
	floor_snap_length = 0.6
	floor_constant_speed = true
	var c := CapsuleShape3D.new()
	c.radius = ficha.raio
	c.height = ficha.altura
	var s := CollisionShape3D.new()
	s.shape = c
	s.position.y = ficha.altura * 0.5
	add_child(s)
	hurtbox = HurtBox3D.new()
	hurtbox.name = "HurtBox"
	add_child(hurtbox)
	hurtbox.dono = self
	hurtbox.mede(ficha.raio, ficha.altura)
	hitbox = HitBox3D.new()
	hitbox.name = "HitBox"
	hitbox.procura = HurtBox3D.DO_HEROI
	add_child(hitbox)
	hitbox.tocou.connect(_tocou)
	figura = FiguraFera.new() if ficha.fera != "" else Figura.new()
	figura.quem = ficha.quem
	figura.trocas = ficha.trocas
	add_child(figura)
	_escala = figura.scale.x
	ManchaContacto.junta(figura, ficha.raio * 1.15)
	figura.passo.connect(func(_p: int, onde: Vector3) -> void:
		if ficha.raio > 0.45:
			mestre.jogo.efeitos.poeira(onde, 0.6 if not ficha.chefe else 0.4)
			AudioBusManager.toca("passo_pesado", onde, -8.0))
	_olho = VfxForja.peca(self, QuadMesh.new(), VfxForja.mat("clarao", {"cor": Color(1.0, 0.35, 0.2)}), Vector3(0, ficha.altura * 0.93, 0))
	_olho.visible = false


## `extra`: {perigo, nome, vida (vezes), escala}. É assim que um lugar mais longe tem gente mais dura.
func nasce(onde: Vector3, olha := 0.0, extra := {}) -> void:
	nivel = maxi(int(extra.get("perigo", 1)), 1)
	nome = extra.get("nome", "")
	senhor = ficha.chefe or extra.has("nome")
	var tam: float = extra.get("escala", 1.0)
	if tam != _tamanho:
		_tamanho = tam
		figura.scale = Vector3.ONE * _escala * tam
	casa = onde
	global_position = onde
	rotation.y = olha
	vida_cheia = ficha.vida * float(dificil().vida) * float(extra.get("vida", 1.0)) * (1.0 + 0.26 * (nivel - 1)) * _pelas_historias()
	vida = vida_cheia
	morto = false
	ativo = true
	furia = false
	fase = 1
	estado = E.RONDA
	selector.esquece()
	_distrai = 0.0
	_guarda_alta = false
	_salto = 0.0
	_t = 0.0
	_espera = randf_range(0.5, 2.0)
	_alvo = onde
	lugar = ""
	sobe = 0.0
	aberto = 0.0
	exposto = 0.0
	hurtbox.liga(true)
	_abalo = 0.0
	_empurra = Vector3.ZERO
	males.clear()
	medidas.clear()
	fendas = 0
	ecos = 0
	veia = 0.0
	_conta = 0.0
	_puxao = Vector3.ZERO
	_alto = 0.0
	_voa = 0.0
	_no_ar_golpes = 0
	_poe_guarda(extra.get("guarda", _sorteia_guarda()))
	figura.tinge(Color(0, 0, 0, 0))
	velocity = Vector3.ZERO
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = 2
	figura.solta_acao(0.0)
	figura.desfaz(0.0)
	figura.recorta(0.0 if mestre.jogo.partida.fase == "dia" else 0.21)
	figura.pes.peso = 0.0 if ficha.flutua else 1.0
	figura.chao = mestre.jogo.chao_em(self)
	figura.pes.chao = figura.chao
	if figura.capa:
		figura.capa.visible = true
		figura.capa.arruma()


func dano() -> float:
	return ficha.dano * (1.0 + 0.16 * (nivel - 1))


func chama_se() -> String:
	return nome if nome != "" else ficha.nome


func recolhe() -> void:
	ativo = false
	estado = E.RONDA
	_voa = 0.0
	_poe_guarda("")
	morto = false
	visible = false
	exposto = 0.0
	hitbox.fecha()
	hurtbox.liga(false)
	collision_layer = 0
	process_mode = Node.PROCESS_MODE_DISABLED


## Avisa ou bate. A recuperar já não é perigo: é a vez do herói.
func a_atacar() -> bool:
	return estado == E.GOLPE and cerebro.perigoso()


## Acabou de bater e ainda não se recompôs.
func a_recuperar() -> bool:
	return estado == E.GOLPE and cerebro.estado == EnemyBrainFSM.S.RECOVERY


## Sai da água ou do chão antes de se mexer.
func emerge(segundos := 1.4) -> void:
	sobe = segundos
	figura.position.y = -1.9
	_espera = 1.5


## O que as escolhas das histórias mudam em toda a parte: o sal enfraquece os afogados, o sino endurece-os.
func _pelas_historias() -> float:
	var p := mestre.jogo.partida
	var q := 0.8 if p.decidiu("sal") and ficha.quem in ["afogado", "rastejo", "lanceiro"] else 1.0
	return q * (1.1 if p.decidiu("fim") == "sino" and ficha.quem in ["afogado", "rastejo", "lanceiro", "casco", "sineiro"] else 1.0)


func dificil() -> Dictionary:
	return DadosCalcada.DIFICULDADES[mestre.jogo.partida.dificuldade]


## Para onde quer ir: o herói, ou o reflexo que ele deixou.
func _ate_heroi() -> Vector3:
	var q: Vector3 = mestre.jogo.heroi.global_position if mestre.jogo.magia.isco == null or ficha.chefe else mestre.jogo.magia.isco
	return (q - global_position) * Vector3(1, 0, 1)


# ---------- Guarda mágica ----------

const COR_GUARDA := {"controle": Color(0.62, 0.36, 1.0), "forca": Color(0.22, 0.92, 0.68), "dano": Color(1.0, 0.38, 0.14)}
## Quanto de cada golpe passa enquanto a guarda está de pé.
const PASSA_GUARDA := 0.3


## Alguns trazem a guarda; mais, quanto mais longe se anda e mais nível se tem. Só depois do nível 2.
func _sorteia_guarda() -> String:
	var n: int = mestre.jogo.partida.nivel()
	if ficha.chefe or n < 3 or GameState.is_training_area or randf() > minf(0.06 + 0.012 * n + 0.02 * nivel, 0.3):
		return ""
	return COR_GUARDA.keys().pick_random()


func _poe_guarda(qual: String) -> void:
	guarda = qual
	guarda_q = 1.0 if qual != "" else 0.0
	if qual == "":
		if _casca:
			_casca.visible = false
		return
	if _casca == null:
		var b := SphereMesh.new()
		b.radial_segments = 20
		b.rings = 10
		_casca = VfxForja.peca(self, b, VfxForja.mat("guarda_magica", {}))
		_casca.scale = Vector3(ficha.raio * 2.0 + 0.95, ficha.altura + 0.5, ficha.raio * 2.0 + 0.95)
	_casca.position.y = ficha.altura * 0.5
	_casca.visible = true
	var m: ShaderMaterial = _casca.material_override
	m.set_shader_parameter("cor", COR_GUARDA[qual])
	m.set_shader_parameter("modo", ["controle", "forca", "dano"].find(qual))
	m.set_shader_parameter("resta", 1.0)
	m.set_shader_parameter("clarao", 0.0)


## Um golpe bate na guarda. `q` é quanto lhe tira; verdadeiro se já não há guarda e o golpe passa inteiro.
func embate(q: float) -> bool:
	if guarda == "":
		return true
	guarda_q -= q
	if guarda_q > 0.001:
		var m: ShaderMaterial = _casca.material_override
		m.set_shader_parameter("resta", guarda_q)
		m.set_shader_parameter("clarao", 1.0)
		create_tween().tween_property(m, "shader_parameter/clarao", 0.0, 0.25)
		AudioBusManager.toca("aparo", global_position, -9.0)
		return false
	quebra_guarda()
	return true


## A guarda estala: ele perde o pé e fica aberto um instante.
func quebra_guarda() -> void:
	if guarda == "":
		return
	var cor: Color = COR_GUARDA[guarda]
	var peito := global_position + Vector3(0, ficha.altura * 0.55, 0)
	_poe_guarda("")
	mestre.jogo.efeitos.anel(global_position, cor, 3.2)
	mestre.jogo.efeitos.brilho(peito, 2.4, cor)
	mestre.jogo.efeitos.aparo(peito)
	mestre.jogo.impacto.para(0.07)
	AudioBusManager.toca("estoura", peito, 1.0)
	mestre.quebrou.emit(self)
	if estado not in [E.CAIDO, E.MORTO, E.EXPOSTO]:
		_atordoa(0.9)
		aberto = maxf(aberto, 1.4)


## Quanto um golpe tira à guarda. A categoria certa e as habilidades de assinatura partem-na de uma vez.
func _peso_na_guarda(tipo: String, categoria: String, forca: float) -> float:
	if tipo == "tecnica" or categoria == guarda:
		return 1.0
	if tipo == "arma":
		return 0.5 if forca >= 5.0 else 0.22
	if tipo == "lume":
		return 0.15
	return 0.34


# ---------- Pelo ar ----------

## Atirado por um feitiço ou por uma habilidade. Os chefes não saem do chão e os pesados voam pouco.
func arremessa(v: Vector3) -> void:
	if morto or not ativo or guarda != "":
		return
	if ficha.chefe:
		_empurra = v * Vector3(0.35, 0, 0.35)
		return
	if ficha.raio > 0.45:
		v *= Vector3(0.6, 0.45, 0.6)
	if males.has("ergue"): # já sem peso: vai mais longe
		males.erase("ergue")
		v *= 1.3
	global_position.y += _alto + 0.05
	_alto = 0.0
	_voo = v
	_voa = 1.6
	_puxao = Vector3.ZERO
	_empurra = Vector3.ZERO
	_bateu_em.clear()
	if estado != E.EXPOSTO:
		hitbox.fecha()
		_olho.visible = false
		estado = E.FERIDO
		figura.faz("derrubado" if ficha.fera == "" and not ficha.flutua else "ferido", {"entra": 0.08, "ritmo": 0.8, "fixa": true})


## Um quadro no ar: paredes, outros inimigos e a queda magoam conforme a pressa.
func _quadro_voo(delta: float) -> void:
	_t = 0.0
	_voa -= delta
	_voo.y -= 21.0 * delta
	velocity = _voo
	move_and_slide()
	var plana := Vector3(_voo.x, 0, _voo.z)
	var chao := mestre.jogo.mundo.altura(global_position.x, global_position.z)
	var caiu := is_on_floor() and _voo.y < 0.0
	if global_position.y < chao - 0.05:
		global_position.y = chao
		caiu = true
	for k in get_slide_collision_count():
		var c := get_slide_collision(k)
		if c.get_collider() is InimigoCalcada or absf(c.get_normal().y) > 0.5:
			continue
		if plana.length() > 5.0 and plana.normalized().dot(-c.get_normal()) > 0.45:
			_embate_em(c.get_position(), plana.length() * 3.0)
			_voo = c.get_normal() * 2.0 + Vector3(0, minf(_voo.y, 0.0), 0)
			plana = Vector3.ZERO
			break
	if plana.length() > 4.0:
		for i in mestre.vivos():
			if i == self or i in _bateu_em or i.global_position.distance_to(global_position) > ficha.raio + i.ficha.raio + 0.45:
				continue
			_bateu_em.append(i)
			i._bateu_em.append(self)
			_embate_em((global_position + i.global_position) * 0.5 + Vector3(0, 0.8, 0), plana.length() * 1.6)
			i.leva(plana.length() * 2.4, global_position, 2.0, "queda")
			if i.ativo and not i.morto and i._voa <= 0.0:
				i.arremessa(plana * 0.55 + Vector3(0, 2.5, 0))
			_voo *= Vector3(0.45, 1.0, 0.45)
			break
	if morto or not ativo:
		_voa = 0.0
		return
	if caiu or _voa <= 0.0:
		_voa = 0.0
		var q := -_voo.y
		_empurra = plana * 0.5
		mestre.jogo.efeitos.poeira(global_position, 1.0)
		AudioBusManager.toca("pousa", global_position, 0.0)
		if q > 8.0:
			leva((q - 8.0) * 4.0, global_position + global_basis.z, 0.0, "queda")
		if morto or estado == E.EXPOSTO:
			return
		if ficha.fera == "" and not ficha.flutua:
			estado = E.CAIDO
			_t = 0.4
		else:
			estado = E.FERIDO
			_espera = 0.7
			figura.solta_acao(0.2)


func _embate_em(onde: Vector3, dano: float) -> void:
	mestre.jogo.efeitos.pancada(onde, 0.8)
	mestre.jogo.impacto.para(0.05)
	mestre.jogo.impacto.abana(0.3)
	AudioBusManager.toca("pancada", onde, -2.0)
	leva(dano, onde, 0.0, "queda")


# ---------- Males ----------

func sofre(que: String, segundos: float, q: float, de := Vector3.ZERO) -> void:
	if morto or not ativo or guarda != "":
		return
	if que == "ergue" and not males.has("ergue"):
		_no_ar_golpes = 0
	if ficha.chefe:
		segundos *= 0.4
		if que in ["gela", "ergue", "prende"]:
			que = "abranda"
			q = 0.5
	elif que == "ergue" and ficha.raio > 0.45:
		que = "prende" # os pesados não saem do chão
	if que == "atordoa":
		if estado not in [E.CAIDO, E.MORTO, E.EXPOSTO]:
			_atordoa(segundos)
		return
	var ja: Array = males.get(que, [0.0, 0.0])
	males[que] = [maxf(ja[0], segundos), minf(ja[1], q) if que == "abranda" and ja[0] > 0.0 else maxf(ja[1], q)]
	if que in ["gela", "ergue"] and estado == E.GOLPE:
		estado = E.RODEIA
		_olho.visible = false
		figura.solta_acao(0.15)
	if estado == E.RONDA and de != Vector3.ZERO:
		estado = E.PERSEGUE


func tem_mal(que: String) -> bool:
	return males.has(que)


## Tira aprumo sem tirar vida.
func abala(q: float) -> void:
	if morto or not ativo or guarda != "":
		return
	_abalo += q
	if _abalo >= ficha.firmeza and estado not in [E.CAIDO, E.MORTO, E.EXPOSTO]:
		_abalo = 0.0
		_atordoa(0.5)
		aberto = 1.1


func puxa_para(onde: Vector3, v: float) -> void:
	if guarda != "" or _voa > 0.0:
		return
	var d := (onde - global_position) * Vector3(1, 0, 1)
	if d.length() > 0.5:
		_puxao = d.normalized() * v * (0.25 if ficha.chefe else 0.7 if ficha.raio > 0.45 else 1.0) * minf(d.length(), 1.0)


## Verdadeiro se o golpe ficou guardado para o fim, por ter o tempo preso.
func guarda_conta(dano: float) -> bool:
	if mestre.conta_em(global_position) <= 0.0:
		return false
	_conta += dano
	figura.acende(0.5)
	return true


func paga_conta() -> void:
	if _conta <= 0.0:
		return
	var q := _conta * 1.25
	_conta = 0.0
	leva(q, global_position + global_basis.z, 4.0, "feitico")


func _atordoa(segundos: float) -> void:
	hitbox.fecha()
	_olho.visible = false
	estado = E.FERIDO
	_t = minf(0.42 - segundos, 0.0)
	_espera = maxf(_espera, segundos)
	figura.faz(["ferido", "ferido_b"].pick_random(), {"entra": 0.05, "ritmo": clampf(0.42 / segundos, 0.3, 0.8)})


## Enche a medida de uma runa; cheia, o mal acontece.
func enche(que: String, q: float) -> void:
	if morto or not ativo:
		return
	var j := mestre.jogo
	var m := float(medidas.get(que, 0.0)) + q * (1.0 + j.partida.soma("mal")) * (0.55 if ficha.chefe else 1.0)
	medidas[que] = fmod(m, 1.0) if m >= 1.0 else m
	if m < 1.0:
		return
	var peito := global_position + Vector3(0, ficha.altura * 0.6, 0)
	match que:
		"fogo":
			sofre("queima", 5.0, 9.0 * j.partida.fe(), peito)
		"gelo":
			sofre("gela", 2.2, 1.0, peito)
			sofre("abranda", 5.0, 0.55, peito)
		"veneno":
			sofre("veneno", 10.0, 5.5 * j.partida.fe(), peito)
		"sangue":
			j.efeitos.golpe(peito, Vector3.UP, "carne")
			j.efeitos.anel(global_position, Color(0.9, 0.12, 0.1), 2.4)
			AudioBusManager.toca("carne", peito, 3.0)
			vida -= vida_cheia * (0.04 if ficha.chefe else 0.12)
			j.hud.numero(peito + Vector3(0, 0.8, 0), vida_cheia * (0.04 if ficha.chefe else 0.12))
			j.heroi.oficio.hemorragia(self)
			if vida <= 0.0:
				_morre()


## Passa o tempo dos males; devolve quanto da velocidade sobra (0 = preso).
func _passa_males(delta: float) -> float:
	var v := 1.0
	var tom := Color(0, 0, 0, 0)
	for m: String in males.keys():
		var l: Array = males[m]
		l[0] = float(l[0]) - delta
		if l[0] <= 0.0:
			males.erase(m)
			continue
		match m:
			"queima", "veneno":
				_arde += delta
				if _arde > 0.5:
					_arde = 0.0
					vida -= float(l[1]) * 0.5
					mestre.jogo.hud.numero(global_position + Vector3(0, ficha.altura * 0.9, 0), float(l[1]) * 0.5)
					if vida <= 0.0:
						_morre()
						return 0.0
				tom = Color(1.0, 0.30, 0.05, 0.55) if m == "queima" else Color(0.35, 0.85, 0.18, 0.5)
			"gela":
				v = 0.0
				tom = Color(0.45, 0.78, 1.0, 1.0)
			"prende", "ergue":
				v = 0.0
			"abranda":
				v = minf(v, float(l[1]))
				if tom.a <= 0.0:
					tom = Color(0.35, 0.6, 0.9, 0.35)
			"marca":
				if tom.a <= 0.0:
					tom = Color(1.0, 0.12, 0.06, 0.6)
	figura.tinge(tom)
	var quer := 1.5 if males.has("ergue") else 0.0
	_alto = lerpf(_alto, quer, 1.0 - exp(-(5.0 if quer > 0.0 else 12.0) * delta)) if absf(_alto - quer) > 0.01 else quer
	return v


## Chamado pelo mestre algumas vezes por segundo.
func decide() -> void:
	if morto or sobe > 0.0 or estado in [E.GOLPE, E.FERIDO, E.CAIDO, E.EXPOSTO] or males.has("gela") or males.has("ergue"):
		return
	var h := mestre.jogo.heroi
	var d := _ate_heroi().length()
	if estado == E.RONDA:
		if d < ficha.vista and not h.morto:
			estado = E.PERSEGUE
			AudioBusManager.toca("rosna_" + ficha.quem, global_position)
			if ficha.chefe:
				mestre.chefe_mudou.emit(self)
			for i in mestre.todos: # chama os vizinhos
				if i.ativo and i.estado == E.RONDA and not i.ficha.chefe and i.global_position.distance_to(global_position) < 9.0:
					i.estado = E.PERSEGUE
		return
	if h.morto or d > ficha.vista * 2.2 or global_position.distance_to(casa) > 55.0:
		estado = E.RONDA
		_alvo = casa
		return
	if _espera <= 0.0 and d < arq.alcance_max() and _tenta(d):
		return
	estado = E.RODEIA if d < maxf(arq.preferred_distance * 1.5, arq.preferred_distance + 2.5) else E.PERSEGUE


# ---------- Golpes ----------

## O herói bebeu o frasco ou falhou um golpe ali perto: alguns não perdoam.
func repara(que: StringName) -> void:
	if morto or not ativo or estado not in [E.RODEIA, E.PERSEGUE] or randf() > arq.react_to_heal_or_whiff or _ate_heroi().length() > arq.alcance_max():
		return
	_distracao = que
	_distrai = 0.9
	_espera = 0.0


func _tenta(d: float) -> bool:
	var p := selector.escolhe(arq, d, vida / vida_cheia, mestre.agora(), randf(), _distracao if _distrai > 0.0 else &"")
	if p == null:
		return false
	var demora := randf() * p.telegraph_jitter_sec
	var pressa := 1.15 if furia else 1.0
	if p.fere() and not mestre.pede_vez(self, maxf(p.telegraph_sec / pressa, EnemyBrainFSM.LEITURA) + demora, arq.aggro_slot_cost):
		return false
	selector.usou(p, mestre.agora())
	_distrai = 0.0
	_baixa_guarda()
	estado = E.GOLPE
	_t = 0.0
	cerebro.comeca(p, pressa, demora)
	if p.fere():
		AudioBusManager.toca("aviso" if not ficha.flutua else "sussurro", global_position, -4.0)
	return true


## Ataca já, com este golpe, sem pedir vez. Para as provas e para as cenas.
func forca_golpe(id: StringName) -> void:
	_baixa_guarda()
	estado = E.GOLPE
	_t = 0.0
	cerebro.comeca(arq.padrao(id))


func _passou(n: int, g: Dictionary, ritmo: float) -> void:
	_golpe = g
	figura.faz(g.a, {"ritmo": ritmo, "entra": 0.14 if n == 0 else 0.09, "sai": 0.3})


func _mudou(_de: int, para: int) -> void:
	if para == EnemyBrainFSM.S.RECOVERY:
		_olho.visible = false
		mestre.arena.devolve(self)


func _acabou(inteiro: bool) -> void:
	if inteiro and estado == E.GOLPE:
		_espera = randf_range(arq.pause_sec.x, arq.pause_sec.y) * (0.6 if furia else 1.0)
		_t = 0.0
		estado = E.RODEIA


func _larga_golpe() -> void:
	cerebro.interrompe()
	mestre.arena.devolve(self)
	_olho.visible = false
	_salto = 0.0
	if figura and not morto:
		figura.desfaz(0.0)


## Quanto dura a corrida para cima do herói: começa antes da pancada, para se ver vir.
func _corrida(g: Dictionary) -> float:
	return clampf(absf(float(g.get("passo", 0.0))) / 13.0, 0.2, 0.55)


## O passo do golpe, em m/s: avança (ou recua) só no fim do aviso, e para antes de atravessar o herói.
func _avanca() -> Vector3:
	var g := _golpe
	var falta := cerebro.falta()
	var passo: float = g.get("passo", 0.0)
	_salto = 0.0
	if g.is_empty() or falta < -0.5 or passo == 0.0:
		return Vector3.ZERO
	var dura := _corrida(g)
	if falta > dura:
		return Vector3.ZERO
	if g.has("arco_y"):
		_salto = sin(PI * clampf(1.0 - falta / dura, 0.0, 1.0)) * float(g.arco_y)
	if passo > 0.0 and _ate_heroi().length() < ficha.raio + 1.0:
		return Vector3.ZERO
	return -global_basis.z * passo / dura / (g.bate as Array).size()


## A direção que ainda corrige enquanto ataca. Zero = já escolheu.
func _mira() -> Vector3:
	match cerebro.estado:
		EnemyBrainFSM.S.TELEGRAPH:
			return Vector3.ZERO if cerebro.padrao.lock_rotation_during_telegraph and cerebro.t > 0.25 else _ate_heroi()
		EnemyBrainFSM.S.EXECUTING:
			if _golpe.get("vira", false) or cerebro.n > 0 and cerebro.batidas == 0 and cerebro.falta() > 0.16:
				return _ate_heroi()
	return Vector3.ZERO


func _quadro_golpe(delta: float) -> void:
	var d := _ate_heroi().length()
	if cerebro.pode_desistir() and d > cerebro.padrao.max_range + 1.5:
		figura.solta_acao(0.25)
		_espera = 0.4
		estado = E.RODEIA
		return
	cerebro.ainda = d < 5.0 + ficha.raio + maxf(float(_golpe.get("alc", 0.0)) - 2.5, 0.0) and not mestre.jogo.heroi.morto
	cerebro.quadro(delta)
	if estado != E.GOLPE:
		return
	if not cerebro.ocupado(): # posto em GOLPE por fora, sem golpe nenhum
		estado = E.RODEIA
		return
	var falta := cerebro.falta()
	_olho.visible = falta < 0.42 and falta > 0.05 and float(_golpe.get("forca", 0.0)) > 0.0
	_olho.scale = Vector3.ONE * (0.9 if ficha.raio < 0.45 else 1.5) * clampf(1.0 - absf(falta - 0.22) * 4.0, 0.05, 1.0)
	if _olho.visible: # o brilho sai da cabeça, esteja ela onde estiver
		_olho.global_position = figura.osso("Head") - global_basis.z * 0.14 + Vector3(0, 0.08, 0)
	if _golpe.has("some") and cerebro.estado == EnemyBrainFSM.S.TELEGRAPH:
		figura.desfaz(clampf(1.0 - falta / 0.3, 0.0, 0.85))


func _bate(g: Dictionary) -> void:
	_golpe = g
	var j := mestre.jogo
	var h := j.heroi
	if g.has("some"):
		_some_se(g.some)
	if g.has("chama"):
		for i in int(g.get("quantos", 2)):
			var a := randf() * TAU
			var p := global_position + Vector3(cos(a), 0, sin(a)) * 3.5
			p.y = j.mundo.altura(p.x, p.z) + 0.1
			var n := mestre.solta(g.chama, p, rotation.y)
			if n:
				n.casa = casa
				n.estado = E.PERSEGUE
				n.sobe = 1.0
		j.efeitos.anel(global_position, arq.warning_color, 5.0)
		AudioBusManager.toca("canto", global_position, 2.0)
	var forca: float = g.get("forca", 0.0)
	if forca <= 0.0:
		return
	# a pancada que também racha o chão reparte a força: ninguém leva duas vezes o golpe inteiro
	var resto := dano() * forca * (0.45 if g.has("alc") else 1.0)
	if g.has("onda"):
		j.solta_onda(global_position, float(g.onda), resto, self)
	if g.has("area"):
		_marca_areas(g.area, resto)
	if g.get("projetil", false):
		_dispara(g, h)
	var alc: float = g.get("alc", 0.0)
	if alc <= 0.0:
		return
	AudioBusManager.toca("corta", global_position, 0.0 if ficha.raio < 0.45 else 3.0)
	var frente := -global_basis.z
	if g.get("chao", false):
		var p := global_position + frente * alc * 0.7
		j.efeitos.pancada(j.no_chao(p), 1.6)
		j.camara.treme(0.55 if longe_de(h) < 9.0 else 0.2)
		if longe_de(h) < 7.0:
			j.impacto.para(0.05)
		AudioBusManager.toca("pancada", p)
	if j.magia.isco != null and not ficha.chefe:
		return # bateu no reflexo
	# o raio do herói já conta na HurtBox dele
	hitbox.abre(global_position, alc - 0.33, frente, float(g.get("arco", 100.0)), h.dados.hitbox_inimigo)


## `tiros` em leque de `leque` graus, ou lado a lado se não o tiver.
func _dispara(g: Dictionary, h: HeroiCalcada) -> void:
	if ficha.fera == "":
		figura.faz("magia_solta", {"entra": 0.05, "sai": 0.3})
	var de := figura.osso("hand_l") + Vector3(0, 0.1, 0)
	var n := int(g.get("tiros", 1))
	var leque: float = deg_to_rad(g.get("leque", 0.0))
	for i in n:
		var q := float(i) - (n - 1) * 0.5
		var dir := (-global_basis.z).rotated(Vector3.UP, -q * leque / maxf(n - 1.0, 1.0))
		mestre.jogo.atira(de + global_basis.x * q * (0.8 if leque == 0.0 else 0.15), h, dano() * float(g.forca), "alma", dir)


## `onde`: heroi (a primeira onde ele está, as outras atrás dele), frente (em linha), eu (à minha volta), roda (um anel à volta dele e a última ao meio: foge-se pelos vãos).
func _marca_areas(a: Dictionary, q: float) -> void:
	var h := mestre.jogo.heroi
	var n := int(a.get("quantos", 1))
	var raio: float = a.raio
	var demora: float = a.get("demora", 0.8)
	var gira := randf() * TAU
	for i in n:
		var p := global_position
		var mais: float = float(a.get("cada", 0.16)) * i
		match String(a.get("onde", "heroi")):
			"heroi":
				p = h.global_position + h.velocity * Vector3(1, 0, 1) * mais * 0.8
				if i > 0:
					p += Vector3(cos(gira + i * 2.4), 0, sin(gira + i * 2.4)) * raio * 1.55
			"frente":
				p += -global_basis.z * (ficha.raio + raio * (0.9 + 1.5 * i))
			"roda":
				p = h.global_position
				if i < n - 1:
					p += Vector3(cos(gira + TAU * i / (n - 1)), 0, sin(gira + TAU * i / (n - 1))) * raio * 2.1
		mestre.areas.marca(p, raio, demora + mais, q, self, arq.warning_color)


## Desfaz-se e volta noutro sítio: às costas do herói ou longe dele, sem atravessar paredes.
func _some_se(para: String) -> void:
	var j := mestre.jogo
	var h := j.heroi
	var dir := h.global_basis.z if para == "costas" else (global_position - h.global_position) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.1 else global_basis.z
	var longe := ficha.raio + 1.9 if para == "costas" else maxf(arq.preferred_distance, 7.0)
	if para != "costas":
		dir = dir.rotated(Vector3.UP, randf_range(-1.0, 1.0))
	var peito := h.global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(peito, peito + dir * (longe + ficha.raio), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r:
		longe = maxf(peito.distance_to(r.position) - ficha.raio - 0.2, ficha.raio + 0.9)
	j.efeitos.anel(global_position, arq.warning_color, 1.6)
	var p := h.global_position + dir * longe
	p.y = j.mundo.altura(p.x, p.z) + 0.05
	if absf(p.y - h.global_position.y) < 2.5 and p.y > MapaMundo.MAR - 0.3:
		global_position = p
		velocity = Vector3.ZERO
	var olha := _ate_heroi()
	rotation.y = atan2(-olha.x, -olha.z)
	j.efeitos.brilho(global_position + Vector3(0, ficha.altura * 0.6, 0), 1.8, arq.warning_color)
	AudioBusManager.toca("sussurro", global_position, 0.0)
	create_tween().tween_method(func(k: float) -> void:
		if not morto:
			figura.desfaz(k), 0.85, 0.0, 0.3)


# ---------- Guarda de arma ----------

## Só quem tem escudo ou ferro para isso, a rodear, de frente. Baixa-a para bater: é aí que se entra.
func _quadro_guarda_alta() -> void:
	var quer := arq.guard_ratio > 0.0 and estado == E.RODEIA and _ate_heroi().length() < arq.preferred_distance + 3.0
	if quer and (not _guarda_alta or figura.acao == ""):
		_guarda_alta = true
		figura.faz("aparar_segura", {"torso": true, "entra": 0.22, "sai": 0.2})
	elif not quer and _guarda_alta:
		_baixa_guarda()


func _baixa_guarda() -> void:
	if _guarda_alta:
		_guarda_alta = false
		if figura.acao == "aparar_segura":
			figura.solta_acao(0.15)


## Quanto do golpe passa a guarda. Um golpe pesado abre-a.
func _apara(dano_dele: float, de: Vector3, forca: float) -> float:
	var vem := ((de - global_position) * Vector3(1, 0, 1)).normalized()
	if not _guarda_alta or (-global_basis.z).dot(vem) < 0.35:
		return dano_dele
	var onde := global_position - global_basis.z * (ficha.raio + 0.25) + Vector3(0, ficha.altura * 0.62, 0)
	mestre.jogo.efeitos.aparo(onde)
	AudioBusManager.toca("aparo", onde, -3.0)
	if forca >= 5.0:
		_baixa_guarda()
		_atordoa(0.8)
		aberto = maxf(aberto, 0.9)
		return dano_dele
	_espera = minf(_espera, 0.25) # responde a quem lhe bate no escudo
	return dano_dele * (1.0 - arq.guard_ratio)


## `tipo`: arma, feitico, tecnica, item ou queda. `categoria` é a do feitiço, para a guarda mágica.
func leva(dano: float, de: Vector3, forca := 3.0, tipo := "arma", categoria := "") -> void:
	if morto or not ativo:
		return
	if tipo == "arma":
		dano = _apara(dano, de, forca)
	if a_recuperar():
		dano *= 1.2
	if guarda != "" and tipo != "resto" and not embate(_peso_na_guarda(tipo, categoria, forca)):
		dano *= PASSA_GUARDA
	if males.has("ergue") and tipo == "arma": # suspenso, a arma malha à vontade: até quatro pancadas o seguram no ar
		dano *= 1.25
		_no_ar_golpes += 1
		if _no_ar_golpes <= 4:
			males.ergue[0] = maxf(float(males.ergue[0]), 0.55)
	if males.has("marca"):
		dano *= float(males.marca[1])
	if males.has("gela"):
		dano *= 1.25
	if aberto > 0.0:
		dano *= 1.8
	if veia > 0.0:
		dano *= 1.2
	vida -= dano
	mestre.levou.emit(self, dano)
	figura.acende(1.0)
	var fora := (global_position - de) * Vector3(1, 0, 1)
	var peito := global_position + Vector3(0, ficha.altura * 0.62, 0)
	mestre.jogo.efeitos.golpe(peito, -fora.normalized(), ficha.materia)
	mestre.jogo.hud.numero(peito + Vector3(0, 0.5, 0), dano)
	AudioBusManager.toca("carne" if ficha.materia == "carne" else "metal" if ficha.materia == "metal" else "alma", peito)
	_empurra = fora.normalized() * forca * (14.0 / (14.0 + ficha.firmeza)) * 1.6
	if estado == E.RONDA:
		estado = E.PERSEGUE
		if ficha.chefe:
			mestre.chefe_mudou.emit(self)
	if vida <= 0.0:
		_morre()
		return
	var nova := arq.fase(vida / vida_cheia)
	if ficha.chefe and nova > fase:
		fase = nova
		furia = true
		exposto = 0.0
		hitbox.fecha()
		_abalo = 0.0
		estado = E.FERIDO
		figura.faz("chamar", {"ritmo": 1.6, "sai": 0.3})
		_t = -0.8
		_espera = 0.5
		mestre.jogo.efeitos.anel(global_position, Color(0.3, 0.8, 1.0), 7.0)
		mestre.jogo.camara.treme(0.7)
		AudioBusManager.toca("rosna_" + ficha.quem, global_position, 4.0)
		return
	fase = nova
	if estado == E.EXPOSTO or _voa > 0.0 or guarda != "": # de joelhos, no ar ou com guarda já não vacila mais
		return
	# a meio de certos golpes aguenta mais; depois de falhar, menos
	_abalo += dano * (1.0 - cerebro.padrao.poise_damage_reduction if a_atacar() else 1.4 if a_recuperar() else 1.0)
	if _abalo >= ficha.firmeza:
		_abalo = 0.0
		aberto = 1.1
		_olho.visible = false
		_t = 0.0
		if dano > vida_cheia * 0.3 and not ficha.chefe and not ficha.flutua:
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
	_voa = 0.0
	_poe_guarda("")
	_olho.visible = false
	exposto = 0.0
	hitbox.fecha()
	hurtbox.liga(false)
	collision_layer = 0
	figura.faz("morte", {"entra": 0.08, "fixa": true, "ritmo": 1.15})
	AudioBusManager.toca("morte_" + ficha.quem, global_position)
	mestre.morreu.emit(self)
	if ficha.chefe:
		mestre.chefe_mudou.emit(null)


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	# o tempo pode correr mais devagar para ele do que para o herói
	var real := delta
	var tempo := mestre.tempo_em(global_position)
	if males.has("gela"):
		tempo = 0.0
	delta *= tempo
	_t += delta
	_espera = maxf(_espera - delta, 0.0)
	_distrai = maxf(_distrai - delta, 0.0)
	aberto = maxf(aberto - delta, 0.0)
	veia = maxf(veia - delta, 0.0)
	if sobe > 0.0 and not morto:
		sobe -= delta
		figura.position.y = -1.9 * clampf(sobe / 1.4, 0.0, 1.0)
		rotation.y = lerp_angle(rotation.y, 0.0, delta * 3.0)
		_anima(delta, global_position.distance_to(mestre.jogo.heroi.global_position))
		return
	if morto and estado != E.MORTO:
		return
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
			if olha.length() > arq.preferred_distance * 0.85:
				vai = olha.normalized() * ficha.velocidade
		E.RODEIA:
			olha = _ate_heroi()
			vai = _rodeia(olha, delta)
		E.GOLPE:
			_quadro_golpe(delta)
			if estado == E.GOLPE:
				olha = _mira()
				vai = _avanca()
		E.FERIDO:
			if _t > (0.42 if not ficha.chefe else 0.5):
				estado = E.RODEIA
		E.EXPOSTO:
			exposto -= delta
			if exposto <= 0.0:
				exposto = 0.0
				figura.solta_acao(0.3)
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
	if not morto:
		_quadro_guarda_alta()
	if olha.length() > 0.1:
		var alvo := atan2(-olha.x, -olha.z)
		rotation.y = lerp_angle(rotation.y, alvo, 1.0 - exp(-(arq.turn_rate if estado == E.GOLPE else 8.0) * delta))
	var solto := _passa_males(real) if not morto else 1.0
	if morto and estado != E.MORTO:
		return
	if _voa > 0.0 and not morto:
		_quadro_voo(real)
		if ativo:
			figura.position.y = 0.0
			figura.pes.peso = 0.0
			_anima(delta, longe)
		return
	_empurra = _empurra.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * real))
	_puxao = _puxao.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * real))
	var acel := 1.0 - exp(-10.0 * real)
	vai = _contorna(vai, delta) * solto * tempo + _puxao
	velocity.x = lerpf(velocity.x, vai.x + _empurra.x, acel)
	velocity.z = lerpf(velocity.z, vai.z + _empurra.z, acel)
	velocity.y = velocity.y - 22.0 * real if not is_on_floor() else -1.0
	if longe < 55.0 and mestre.jogo.mundo.firme(global_position):
		move_and_slide()
	elif estado != E.MORTO:
		# longe do herói não há colisões: anda pela altura do mapa
		global_position += Vector3(velocity.x, 0, velocity.z) * real
		global_position.y = mestre.jogo.mundo.altura(global_position.x, global_position.z)
	var m := mestre.jogo.mundo.altura(global_position.x, global_position.z)
	if global_position.y < m - 1.5:
		global_position.y = m + 0.2
	if ficha.flutua:
		_boia += delta
		figura.position.y = 0.32 + 0.09 * sin(_boia * 1.9) - (0.3 if morto else 0.0) * minf(_t, 1.0) + _alto
	elif _alto > 0.0 or _salto > 0.0 or figura.position.y != 0.0:
		figura.position.y = _alto + _salto
		figura.pes.peso = 0.0 if figura.position.y > 0.05 else 1.0
	_anima(delta, longe)


## Entre dois golpes: a distância de que gosta, a medir o herói, a procurar-lhe as costas ou a fugir dele.
func _rodeia(olha: Vector3, delta: float) -> Vector3:
	var dir := olha.normalized()
	var d := olha.length()
	var h := mestre.jogo.heroi
	_passo_t += delta
	if _t > 2.2:
		_t = 0.0
		if randf() < arq.flank_bias:
			var costas := h.global_position + h.global_basis.z * d - global_position
			_lado = 1.0 if Vector3(-dir.z, 0, dir.x).dot(costas) > 0.0 else -1.0
		elif randf() < 0.6:
			_lado = -_lado
	var v := ficha.andar * 1.35 * arq.strafe_speed_mult
	if arq.kite_distance > 0.0 and d < arq.kite_distance:
		return (-dir + Vector3(-dir.z, 0, dir.x) * _lado * 0.6).normalized() * maxf(v, ficha.velocidade * 0.75)
	var quer := arq.preferred_distance * (1.0 if _espera <= 0.0 else 1.25) + sin(_passo_t * 2.6) * arq.footsies_m
	return (dir * clampf((d - quer) * 1.6, -1.0, 1.0) + Vector3(-dir.z, 0, dir.x) * _lado * 0.75).limit_length(1.0) * v


## Parede no caminho: segue-a por um instante. Se por ali não der, tenta o outro lado.
func _contorna(vai: Vector3, delta: float) -> Vector3:
	var v := vai.length()
	if v < 0.6 or estado == E.GOLPE:
		_preso_t = 0.0
		return vai
	if _volta_t > 0.0:
		_volta_t -= delta
		return _volta * v
	var anda := (get_real_velocity() * Vector3(1, 0, 1)).dot(vai / v)
	_preso_t = _preso_t + delta if is_on_wall() and anda < v * 0.4 else 0.0
	if _preso_t > 0.3:
		_preso_t = 0.0
		var n := (get_wall_normal() * Vector3(1, 0, 1)).normalized()
		_volta = (Vector3(-n.z, 0, n.x) * _volta_lado + n * 0.2).normalized()
		_volta_t = randf_range(0.8, 1.5)
		if randf() < 0.4:
			_volta_lado = -_volta_lado
		return _volta * v
	return vai


## A HitBox deste golpe encontrou o herói.
func _tocou(b: HurtBox3D) -> void:
	var h := b.dono as HeroiCalcada
	if h and estado == E.GOLPE and absf(h.global_position.y - global_position.y) < 2.0:
		h.leva(dano() * float(_golpe.get("forca", 1.0)), global_position, ficha.raio > 0.45, self)


func longe_de(n: Node3D) -> float:
	return global_position.distance_to(n.global_position)


## Aparo perfeito: a guarda parte-se, cai de joelhos e pode ser executado durante `segundos`.
func parte_guarda(segundos: float) -> void:
	if morto or not ativo:
		return
	quebra_guarda()
	hitbox.fecha()
	_olho.visible = false
	estado = E.EXPOSTO
	exposto = segundos
	aberto = segundos
	_t = 0.0
	_abalo = 0.0
	_espera = 0.6
	figura.faz("ferido_b" if ficha.fera != "" or ficha.flutua else "agachado", {"entra": 0.12, "ritmo": 0.5 if ficha.fera == "" else 0.25, "sai": 0.35})


## Aparo normal: o golpe resvala, perde o passo mas fica de pé.
func desviado(q: float) -> void:
	if morto or not ativo or estado == E.EXPOSTO:
		return
	hitbox.fecha()
	_baixa_guarda()
	_atordoa(0.55 if not ficha.chefe else 0.3)
	abala(q)


## O herói já o tem na ponta do ferro: não se mexe até ao golpe.
func fica_a_merce(segundos: float) -> void:
	quebra_guarda()
	exposto = maxf(exposto, segundos)
	aberto = maxf(aberto, segundos)
	velocity = Vector3.ZERO
	_empurra = Vector3.ZERO


func acaba_execucao() -> void:
	exposto = 0.0
	if estado == E.EXPOSTO:
		estado = E.FERIDO
		_t = 0.0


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

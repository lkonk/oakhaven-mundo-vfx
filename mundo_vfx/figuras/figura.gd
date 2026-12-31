class_name Figura
extends Node3D
## Corpo de um personagem: modelo, animação, pés no chão, arma e capa. Não sabe de vida nem de dano.
##   figura.anda(velocidade)          mistura parado, andar, correr e disparar
##   figura.faz("golpe_1")            ação por cima da marcha
##   figura.faz("beber", {"torso": true})   só da cintura para cima

## Um pé acabou de pousar.
signal passo(pe: int, onde: Vector3)
signal acabou(nome: String)

const ANIM := preload("res://mundo_vfx/figuras/modelos/animacoes.glb")
## Velocidade a que cada passada não escorrega, em m/s, para 1,8 m de altura.
const V_ANDA := 1.45
const V_CORRE := 3.9
const V_DISPARA := 6.4
const ANCA := 0.9167
## Camadas de desenho: a do mundo e a segunda, só das figuras, onde bate a luz por trás.
const CAMADAS := 3
const TORSO: Array[String] = ["spine_02", "spine_03", "neck_01", "Head", "clavicle", "upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]
## Os pontos dos dois BlendSpace2D: x para a direita, y para a frente; 1 é a andar, 2 a correr.
const MIRA := {"guarda": Vector2.ZERO, "andar": Vector2(0, 1), "correr": Vector2(0, 2), "andar_dir": Vector2(1, 0), "andar_esq": Vector2(-1, 0),
	"correr_dir": Vector2(2, 0), "correr_esq": Vector2(-2, 0), "andar_b": Vector2(0, -1), "andar_b_dir": Vector2(0.71, -0.71), "andar_b_esq": Vector2(-0.71, -0.71)}
const PASSO := {"passo_f": Vector2(0, 1), "passo_b": Vector2(0, -1), "passo_dir": Vector2(1, 0), "passo_esq": Vector2(-1, 0)}
const CICLOS: Array[String] = ["parado", "andar", "correr", "disparar", "no_ar", "guarda", "magia_segura", "falar", "tocha", "sentado", "sentado_fala", "ajoelhado", "andar_b", "agachado", "empurrar", "nadar", "boiar", "aparar_segura", "bracos_cruzados", "lanterna", "colher", "regar", "lenha", "carregar", "nao", "chamar", "z_parado", "z_andar"]

@export var quem := "vigia"
## Substitui o parado e o andar, ex.: {"parado": "bracos_cruzados"}.
@export var trocas := {}

var esqueleto: Skeleton3D
var arvore: AnimationTree
var malhas: Array[MeshInstance3D] = []
var arma: MeshInstance3D
var mao: BoneAttachment3D
var mao_e: BoneAttachment3D
var outra: MeshInstance3D # segunda lâmina, na mão esquerda
var escudo: MeshInstance3D
## O escudo vai preso ao antebraço, virado para a frente na pose de guarda ("aparar_segura").
static var ESCUDO := Transform3D(Basis.from_euler(Vector3(-0.18, -1.58, -1.70)), Vector3(-0.055, 0.15, 0.0))
var _forma_d: WeaponFormData
var _forma_k := 0.0
var _forma_t: Tween
var _solta_outra := Transform3D.IDENTITY
var pes: PesNoChao
var capa: CapaTecido
## Quem luta com mira presa (os heróis) leva a máquina de estados completa. Escolher antes de entrar na árvore.
var luta := false
var acao := ""
var velocidade := 0.0
## func(x, z) -> float. Vazio = pés não se adaptam.
var chao := Callable()

static var _livro: AnimationLibrary
var _bt: AnimationNodeBlendTree
var _livre := ""
var _na_mira := Vector2.ZERO
var _ritmo_passo := 1.0
var _vez := 0
var _acao_t := 0.0
var _acao_fim := 0.0
var _acao_ritmo := 1.0
var _fixa := false
var _clarao := 0.0
var _pe_alto: Array[bool] = [false, false]


func _ready() -> void:
	_monta()


## Quem leva contorno, para o TracoFigura o tirar ao longe.
func malhas_do_traco() -> Array[MeshInstance3D]:
	return malhas


func _monta() -> void:
	add_to_group(&"traco")
	var d: Dictionary = Elenco.LISTA[quem]
	var novo := ProxyContract.corpo(quem)
	var m: Node3D = (novo if novo else load(Elenco.M + d.modelo + ".glb") as PackedScene).instantiate()
	add_child(m)
	m.rotation.y = PI # o modelo olha para +Z; o jogo usa -Z como frente
	scale = Vector3.ONE * float(d.get("escala", 1.0))
	esqueleto = m.find_children("*", "Skeleton3D", true, false)[0]
	esqueleto.motion_scale = esqueleto.get_bone_rest(esqueleto.find_bone("pelvis")).origin.length() / ANCA
	if novo: # um modelo trazido de fora traz as suas matérias
		malhas.assign(m.find_children("*", "MeshInstance3D", true, false))
	else:
		malhas = Elenco.veste(m, quem)
	ProxyContract.veste_corpo(self, esqueleto)
	for mi in malhas:
		mi.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.4), Vector3(2.8, 3.2, 2.8))
		mi.layers = CAMADAS
	_monta_arvore(m)
	pes = PesNoChao.new()
	esqueleto.add_child(pes)
	mao = BoneAttachment3D.new()
	esqueleto.add_child(mao)
	mao.bone_name = "hand_r"
	if d.has("arma"):
		empunha(d.arma)
	if d.has("escudo"):
		_poe_escudo(d.escudo)
	if d.has("capa"):
		capa = CapaTecido.new()
		capa.cor = d.capa
		capa.layers = CAMADAS
		add_child(capa)
		capa.prende(self)


func _poe_escudo(nome: String) -> void:
	var braco := BoneAttachment3D.new()
	esqueleto.add_child(braco)
	braco.bone_name = "lowerarm_l"
	escudo = Elenco.arma(nome)
	Elenco.veste(escudo, quem)
	escudo.layers = CAMADAS
	malhas.append(escudo)
	braco.add_child(escudo)
	escudo.transform = ESCUDO


func empunha(nome: String, par := false) -> void:
	_forma_d = null
	if arma:
		malhas.erase(arma)
		arma.queue_free()
	if outra:
		malhas.erase(outra)
		outra.queue_free()
		outra = null
	if par: # a mesma peça na outra mão
		if mao_e == null:
			mao_e = BoneAttachment3D.new()
			esqueleto.add_child(mao_e)
			mao_e.bone_name = "hand_l"
		outra = Elenco.arma(nome)
		Elenco.veste(outra, quem)
		outra.layers = CAMADAS
		malhas.append(outra)
		mao_e.add_child(outra)
		outra.transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0, 0)), Vector3(0.028, 0.092, 0.0))
	arma = Elenco.arma(nome)
	Elenco.veste(arma, quem)
	arma.layers = CAMADAS
	malhas.append(arma)
	mao.add_child(arma)
	arma.transform = pega(nome)
	ProxyContract.marca(arma, ProxyContract.CHAO)
	ProxyContract.marca(arma, ProxyContract.BOCA, Vector3(0, arma.get_aabb().end.y, 0))


## Dá à peça uma segunda forma, para `forma` a levar de uma à outra. Chamar depois de `empunha`.
func prepara_forma(d: WeaponFormData) -> void:
	_forma_d = d
	_forma_k = 0.0
	for p: MeshInstance3D in [arma, outra]:
		if p:
			var antes := p.mesh
			p.mesh = PecaMorfa.de(antes, d)
			for i in p.mesh.get_surface_count():
				p.set_surface_override_material(i, p.get_surface_override_material(i))
	_solta_outra = outra.transform if outra else Transform3D.IDENTITY


## 0 = forma rápida, 1 = pesada. A peça corre de uma para a outra; `ja` salta a passagem.
func forma(k: float, ja := false) -> void:
	if arma == null or _forma_d == null:
		return
	if _forma_t:
		_forma_t.kill()
	if ja:
		_poe_forma(k)
		return
	_forma_t = create_tween()
	_forma_t.tween_method(_poe_forma, _forma_k, k, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _poe_forma(k: float) -> void:
	_forma_k = k
	for p: MeshInstance3D in [arma, outra]:
		if p:
			p.set_blend_shape_value(0, k)
	var bico := ProxyContract.acha(arma, ProxyContract.BOCA)
	if bico:
		bico.position.y = PecaMorfa.ponta(arma.mesh, _forma_d, k)
	if outra and _forma_d.junta: # as duas lâminas numa só, uma para cada lado do punho
		var com := mao if k > 0.5 else mao_e
		if outra.get_parent() != com:
			outra.reparent(com, false)
		outra.transform = arma.transform * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO) if k > 0.5 else _solta_outra


## Onde começa e onde acaba a lâmina, em metros ao longo da arma, na forma em que ela está.
func lamina() -> Vector2:
	var ponta := arma.mesh.get_aabb().end.y if _forma_d == null else PecaMorfa.ponta(arma.mesh, _forma_d, _forma_k)
	return Vector2(ponta * 0.42, ponta * 0.99)


## De onde sai um feitiço: a ponta da arma ou, sem ela, a palma direita.
func boca() -> Vector3:
	var b := ProxyContract.acha(arma if arma else self, ProxyContract.BOCA if arma else ProxyContract.MAO_D)
	return b.global_position if b else osso("hand_r")


## Encaixe da arma na palma direita.
static func pega(nome: String) -> Transform3D:
	var b := Basis.from_euler(Vector3(PI * 0.5, 0, 0))
	var p := Vector3(-0.028, 0.092, 0.0)
	match nome:
		"lanca", "cajado", "alabarda":
			pass
		"martelo", "machado":
			p.x = -0.035
		"arco":
			b = b * Basis(Vector3.UP, PI * 0.5)
	return Transform3D(b, p)


func _monta_arvore(m: Node3D) -> void:
	if _livro == null:
		_livro = _le_livro()
	var ap := AnimationPlayer.new()
	m.add_child(ap)
	ap.root_node = ap.get_path_to(m)
	ap.add_animation_library("", _livro)
	_bt = AnimationNodeBlendTree.new()
	var nomes: Array[String] = ["parado", "andar", "correr", "disparar"]
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 3.0
	bs.sync = true
	for i in 4:
		_ponto(bs, trocas.get(nomes[i], nomes[i]), float(i))
	_bt.add_node("marcha", _maquina(bs) if luta else bs)
	_livre = "parameters/marcha/livre/blend_position" if luta else "parameters/marcha/blend_position"
	var ts := AnimationNodeTimeScale.new()
	_bt.add_node("ritmo", ts)
	_bt.connect_node("ritmo", 0, "marcha")
	var antes := "ritmo"
	for s: String in ["a", "b"]:
		var a := AnimationNodeAnimation.new()
		a.animation = "parado"
		var t := AnimationNodeTimeScale.new()
		var o := AnimationNodeOneShot.new()
		_bt.add_node("clipe_" + s, a)
		_bt.add_node("tempo_" + s, t)
		_bt.add_node("acao_" + s, o)
		_bt.connect_node("tempo_" + s, 0, "clipe_" + s)
		_bt.connect_node("acao_" + s, 0, antes)
		_bt.connect_node("acao_" + s, 1, "tempo_" + s)
		for f in _livro.get_animation("parado").get_track_count():
			var c := _livro.get_animation("parado").track_get_path(f)
			var osso := str(c.get_concatenated_subnames())
			for q in TORSO:
				if osso.begins_with(q):
					o.set_filter_path(c, true)
		antes = "acao_" + s
	_bt.connect_node("output", 0, antes)
	arvore = AnimationTree.new()
	arvore.tree_root = _bt
	m.add_child(arvore)
	arvore.anim_player = arvore.get_path_to(ap)
	arvore.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	arvore.active = true
	arvore.advance(randf() * 2.0)


## A máquina de quem luta com a mira presa. Três estados, com passagem suave entre eles:
##   livre  BlendSpace1D  parado, andar, correr, disparar (vira-se para onde vai)
##   mira   BlendSpace2D  anda em todas as direções sem tirar o peito do alvo
##   passo  BlendSpace2D  o quickstep; acaba e volta sozinho à mira
func _maquina(livre: AnimationNodeBlendSpace1D) -> AnimationNodeStateMachine:
	var m := AnimationNodeStateMachine.new()
	m.add_node("livre", livre, Vector2(200, 100))
	var mira := AnimationNodeBlendSpace2D.new()
	mira.min_space = Vector2(-2, -1)
	mira.max_space = Vector2(2, 2)
	mira.sync = true
	for n: String in MIRA:
		_ponto(mira, n, MIRA[n])
	m.add_node("mira", mira, Vector2(500, 100))
	var passo_b := AnimationNodeBlendSpace2D.new()
	for n: String in PASSO:
		_ponto(passo_b, n, PASSO[n])
	m.add_node("passo", passo_b, Vector2(500, 300))
	for l: Array in [["livre", "mira", 0.22], ["mira", "livre", 0.22], ["mira", "passo", 0.05], ["livre", "passo", 0.05]]:
		var t := AnimationNodeStateMachineTransition.new()
		t.xfade_time = l[2]
		m.add_transition(l[0], l[1], t)
	var volta := AnimationNodeStateMachineTransition.new()
	volta.xfade_time = 0.12
	volta.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
	volta.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	m.add_transition("passo", "mira", volta)
	var entra := AnimationNodeStateMachineTransition.new()
	entra.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	m.add_transition("Start", "livre", entra)
	return m


## O Godot 4.7 pede um nome em cada ponto; o 4.3 não o aceita.
static func _ponto(bs: AnimationRootNode, clipe: String, onde: Variant) -> void:
	var a := AnimationNodeAnimation.new()
	a.animation = clipe
	if bs.get_method_argument_count("add_blend_point") > 3:
		bs.callv("add_blend_point", [a, onde, -1, clipe])
	else:
		bs.callv("add_blend_point", [a, onde])


static func _le_livro() -> AnimationLibrary:
	var c := ANIM.instantiate()
	var ap: AnimationPlayer = c.find_children("*", "AnimationPlayer", true, false)[0]
	var l := AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		a.loop_mode = Animation.LOOP_LINEAR if String(n) in CICLOS else Animation.LOOP_NONE
		l.add_animation(n, a)
	PassosGerados.junta(l, c.find_children("*", "Skeleton3D", true, false)[0])
	c.free()
	return l


func anda(v: float) -> void:
	velocidade = v


## Peito no alvo: `local` é a velocidade vista pelo corpo, x para a direita e y para a frente, em m/s.
func anda_na_mira(local: Vector2) -> void:
	if not luta:
		return
	_na_mira = local
	if _maq().get_current_node() == &"livre" or _maq().get_current_node() == &"":
		_maq().travel(&"mira")


func larga_mira() -> void:
	if luta and _maq().get_current_node() != &"livre":
		_maq().travel(&"livre")


## O quickstep. `local` como em anda_na_mira, só a direção.
func passo_rapido(local: Vector2, ritmo := 1.0) -> void:
	solta_acao(0.05)
	arvore.set("parameters/marcha/passo/blend_position", local.normalized())
	_ritmo_passo = ritmo
	_maq().start(&"passo", true)


func estado_da_arvore() -> StringName:
	return _maq().get_current_node() if luta else &"livre"


func _maq() -> AnimationNodeStateMachinePlayback:
	return arvore.get("parameters/marcha/playback")


## opcoes: torso (bool), ritmo (float), entra (s), sai (s), fixa (bool, fica na última pose), de (s)
func faz(nome: String, opcoes := {}) -> void:
	_fixa = false
	arvore.active = true
	var antiga := "b" if _vez % 2 else "a"
	_vez += 1
	var s := "b" if _vez % 2 else "a"
	var torso: bool = opcoes.get("torso", false)
	var ritmo: float = opcoes.get("ritmo", 1.0)
	var o: AnimationNodeOneShot = _bt.get_node("acao_" + s)
	(_bt.get_node("clipe_" + s) as AnimationNodeAnimation).animation = nome
	o.filter_enabled = torso
	o.fadein_time = opcoes.get("entra", 0.12)
	o.fadeout_time = opcoes.get("sai", 0.25)
	(_bt.get_node("acao_" + antiga) as AnimationNodeOneShot).fadeout_time = o.fadein_time + 0.06
	arvore.set("parameters/acao_%s/request" % antiga, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	arvore.set("parameters/tempo_%s/scale" % s, ritmo)
	arvore.set("parameters/acao_%s/request" % s, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	acao = nome
	_acao_t = 0.0
	var a := _livro.get_animation(nome)
	_acao_fim = INF if a.loop_mode != Animation.LOOP_NONE else a.length / ritmo
	_acao_ritmo = ritmo
	_fixa = opcoes.get("fixa", false)


## Muda a pressa do gesto que está a correr, sem o recomeçar: arma devagar, bate depressa.
func apressa(ritmo: float) -> void:
	if acao == "":
		return
	arvore.set("parameters/tempo_%s/scale" % ("b" if _vez % 2 else "a"), ritmo)
	if _acao_fim < INF:
		_acao_fim = _acao_t + (_acao_fim - _acao_t) * _acao_ritmo / maxf(ritmo, 0.001)
	_acao_ritmo = ritmo


func solta_acao(sai := 0.2) -> void:
	for s: String in ["a", "b"]:
		(_bt.get_node("acao_" + s) as AnimationNodeOneShot).fadeout_time = sai
		arvore.set("parameters/acao_%s/request" % s, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	acao = ""
	_fixa = false
	arvore.active = true


static func dura(nome: String) -> float:
	return _livro.get_animation(nome).length


## Clarão de golpe, de 0 a 1.
func acende(q := 1.0) -> void:
	_clarao = q


## 0 = inteiro, 1 = desfeito em brasas.
func desfaz(k: float) -> void:
	for mi in malhas:
		mi.set_instance_shader_parameter("desfaz", k)
	if capa:
		capa.visible = k < 0.9
		capa.set_instance_shader_parameter("desfaz", k)


var _tinta := Color(0, 0, 0, 0)


## Cobre a figura com a cor de um mal (gelo, fogo, veneno). Alfa 0 limpa.
func tinge(cor: Color) -> void:
	if cor.is_equal_approx(_tinta):
		return
	_tinta = cor
	for mi in malhas:
		mi.set_instance_shader_parameter("mal", cor)


## Luz na silhueta, para se ler a figura de noite.
func recorta(k: float) -> void:
	for mi in malhas:
		mi.set_instance_shader_parameter("contorno", k)


## Avança a animação. O dono chama a cada quadro (ou menos vezes, se estiver longe).
func anima(delta: float) -> void:
	var v := velocidade / (scale.x if scale.x > 0.0 else 1.0)
	var alvo := 0.0
	var ritmo := 1.0
	if v < V_ANDA:
		alvo = v / V_ANDA
	elif v < V_CORRE:
		alvo = 1.0 + inverse_lerp(V_ANDA, V_CORRE, v)
	else:
		alvo = 2.0 + minf(inverse_lerp(V_CORRE, V_DISPARA, v), 1.0)
		ritmo = maxf(1.0, v / V_DISPARA)
	var k := 1.0 - exp(-12.0 * delta)
	arvore.set(_livre, lerpf(arvore.get(_livre), alvo, k))
	if luta:
		match _maq().get_current_node():
			&"mira":
				# de lado e para trás os passos são mais curtos: o que falta em pose ganha-se em ritmo
				var q := _na_mira / (scale.x if scale.x > 0.0 else 1.0)
				var ponto := q.normalized() * (q.length() / V_ANDA if q.length() < V_ANDA else 1.0 + clampf(inverse_lerp(V_ANDA, V_CORRE, q.length()), 0.0, 1.0))
				if ponto.y < 0.0:
					ponto = ponto.limit_length(1.0)
					ritmo = clampf(q.length() / V_ANDA, 1.0, 1.9)
				arvore.set("parameters/marcha/mira/blend_position", (arvore.get("parameters/marcha/mira/blend_position") as Vector2).lerp(ponto, k))
			&"passo":
				ritmo = _ritmo_passo
	arvore.set("parameters/ritmo/scale", ritmo)
	if arvore.active:
		arvore.advance(delta)
	if acao != "":
		_acao_t += delta
		if _acao_t >= _acao_fim - (0.03 if _fixa else 0.0):
			var n := acao
			if _fixa:
				arvore.active = false
				_fixa = false
			acao = ""
			acabou.emit(n)
	if _clarao > 0.0:
		_clarao = maxf(_clarao - delta * 6.5, 0.0)
		for mi in malhas:
			mi.set_instance_shader_parameter("clarao", _clarao)
	_ve_passos()


func _ve_passos() -> void:
	if velocidade < 0.4:
		return
	for i in 2:
		var p := esqueleto.global_transform * esqueleto.get_bone_global_pose(pes.ossos[i][2]).origin
		var h := (p.y - global_position.y) / scale.y
		if _pe_alto[i] and h < 0.125:
			_pe_alto[i] = false
			passo.emit(i, p)
		elif h > 0.17:
			_pe_alto[i] = true


func osso(nome: String) -> Vector3:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone(nome)).origin

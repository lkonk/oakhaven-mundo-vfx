class_name ClassTraitComponent
extends Node3D
## O traço de cada ofício: uma medida própria, que se enche a jogar como ele pede e que o Pesado gasta.
##   brites  Vigia   guardar golpes ergue hastes; com elas a guarda cobre as costas; o Pesado atira-as em fila
##   fernao  Forja   acertar (ou levar a meio de uma pancada) acende brasas; com cinco, o Pesado rebenta o chão
##   mecia   Paul    esquivar por um triz assinala o inimigo e junta gotas; o Pesado leva mais uma lança por gota
##   gaspar  Velas   feitiços que acertam acendem velas; cada uma apaga-se no lugar de um golpe; o círculo atira-as
## Quem luta só avisa (guardou, acertou, esquivou_de, recebe, pesado_bateu…). Textos, máximo e cor estão em CharacterClassData.

signal mudou(n: int)

const BRITES := &"brites"
const FERNAO := &"fernao"
const MECIA := &"mecia"
const GASPAR := &"gaspar"
## Peças que cabem à vista: as que se têm, mais as que vão no ar ou estão em cima de um inimigo.
const PECAS := 12
## Depois de começar a esquiva, até quando um golpe conta como "por um triz".
const TRIZ := 0.30
const SINAL := 6.0
## Segundos que uma haste ou uma vela leva a chegar.
const VOA := 0.20
const HASTE_DANO := 26.0
const VELA_DANO := 24.0
## O que passa de um golpe que uma vela apagou.
const VELA_PASSA := 0.33

const FORMA := {BRITES: "lanca", FERNAO: "cristal", MECIA: "gota", GASPAR: "chama"}
const CORES := {
	BRITES: [Color(0.13, 0.15, 0.30), Color(0.52, 0.62, 0.88), Color(0.95, 0.98, 1.0), 1.0],
	FERNAO: [Color(0.20, 0.05, 0.05), Color(0.96, 0.30, 0.06), Color(1.0, 0.84, 0.42), 1.7],
	MECIA: [Color(0.04, 0.34, 0.50), Color(0.24, 0.84, 0.88), Color(0.86, 1.0, 0.97), 1.45],
	GASPAR: [Color(0.62, 0.18, 0.03), Color(1.0, 0.58, 0.14), Color(1.0, 0.92, 0.60), 1.7],
}

static var _malhas := {}

var h: HeroiCalcada
var classe: CharacterClassData
## Quantas hastes, brasas, gotas ou velas há agora.
var n := 0
## Mécia: inimigo assinalado -> segundos que faltam.
var sinais := {}

var _multi: MultiMesh
var _imagem := MultiMeshInstance3D.new()
var _material := ShaderMaterial.new()
var _ha: Array[float] = [] # quanto cada peça já apareceu
var _no_ar: Array[Dictionary] = [] # {de, ate, t, espera, faz}
var _tempo := 0.0
var _rebentou := false
var _calado := 0.0 # descanso entre dois ganhos do mesmo golpe


func _ready() -> void:
	_material.shader = preload("res://shaders/traco_classe.gdshader")
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_custom_data = true
	_imagem.multimesh = _multi
	_imagem.top_level = true
	_imagem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_imagem.custom_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 12, 40))
	_imagem.material_override = _material
	add_child(_imagem)
	_ha.resize(PECAS)
	_ha.fill(0.0)


func liga(heroi: HeroiCalcada, c: CharacterClassData) -> void:
	h = heroi
	classe = c
	sinais.clear()
	_no_ar.clear()
	_ha.fill(0.0)
	_multi.instance_count = 0
	_multi.mesh = _malha(c.id)
	_multi.instance_count = PECAS
	for k in PECAS:
		_multi.set_instance_custom_data(k, Color(0, 0, 0, 0))
	var cores: Array = CORES[c.id]
	_material.set_shader_parameter("funda", cores[0])
	_material.set_shader_parameter("meia", cores[1])
	_material.set_shader_parameter("clara", cores[2])
	_material.set_shader_parameter("brilho", cores[3])
	_material.set_shader_parameter("tem_cera", c.id == GASPAR)
	_poe(0)


func maximo() -> int:
	return classe.traco_max + (1 if h.jogo.partida.sabe("br1") or h.jogo.partida.sabe("ga1") else 0)


## A árvore mudou.
func acerta() -> void:
	_poe(mini(n, maximo()))


func ganha(quantos: int) -> void:
	if quantos <= 0 or n >= maximo():
		return
	_poe(mini(n + quantos, maximo()))
	AudioBusManager.toca("toque", h.global_position, -6.0, 0.9 + 0.12 * n)


func _poe(q: int) -> void:
	if q != n:
		n = q
		mudou.emit(n)


# ---------- O que a luta avisa ----------

## Um golpe chegou à guarda. `de_costas`: só a Vigia o apanhou.
func guardou(o_que: ParryComponent.Aparo) -> void:
	if classe.id != BRITES:
		return
	if o_que == ParryComponent.Aparo.PERFEITO:
		ganha(maximo() if h.jogo.partida.sabe("br4") else 2)
	else:
		ganha(1)


func cobre_costas() -> bool:
	return classe.id == BRITES and n > 0


## Quanto passa a uma guarda erguida (1 = o costume).
func passa_guarda() -> float:
	return 0.5 if cobre_costas() and h.jogo.partida.sabe("br2") else 1.0


## Um golpe encontrou o corpo a esquivar. Só conta no princípio da esquiva.
func esquivou_de(i: InimigoCalcada) -> void:
	if classe.id != MECIA or i == null or i.morto or h.fsm.t > TRIZ or _calado > 0.0:
		return
	_calado = 0.5
	ganha(1)
	assinala(i)
	if h.jogo.partida.sabe("me2"):
		h.folego = minf(h.folego + h.rola.custo(), h.folego_max)
	h.jogo.impacto.para(0.08)
	h.jogo.efeitos.agua(h.global_position)
	h.jogo.efeitos.risco(h.global_position + Vector3(0, 1.1, 0), h.rotation.y, 0.3, 1.9, Color(0.62, 1.0, 0.92))


func assinala(i: InimigoCalcada) -> void:
	if classe.id == MECIA and not i.morto and i.ativo:
		sinais[i] = SINAL * (2.0 if h.jogo.partida.sabe("me1") else 1.0)


## Gasta o sinal deste inimigo, se o tiver.
func quebra(i: InimigoCalcada) -> bool:
	if not sinais.has(i):
		return false
	sinais.erase(i)
	var j := h.jogo
	j.efeitos.anel(i.global_position, classe.traco_cor, 2.2)
	j.efeitos.agua(i.global_position + Vector3(0, i.ficha.altura * 0.5, 0))
	AudioBusManager.toca("agua", i.global_position, -2.0, 1.4)
	if j.partida.sabe("me3"):
		for o in j.mestre.vivos():
			if o != i and o.global_position.distance_to(i.global_position) < 4.0:
				assinala(o)
	if j.partida.sabe("me4"):
		j.magia.adianta(2.0)
	return true


## Um feitiço feriu alguém. Um lançamento só acende uma vela.
func feitico_acertou() -> void:
	if classe.id == GASPAR and _calado <= 0.0:
		_calado = 1.2
		ganha(1)


## A arma acertou em `quantos`.
func acertou(quantos: int, g: Dictionary) -> void:
	var ja := _rebentou # a pancada que rebenta não acende
	_rebentou = false
	if classe.id != FERNAO or quantos <= 0 or ja:
		return
	var pesada: bool = g.get("pesado", false) or g.get("de", {}) == h.ficha.get("investe")
	ganha(2 if pesada and h.jogo.partida.sabe("fe1") else 1)


## Levou um golpe a meio de uma pancada que não se larga.
func aguentou() -> void:
	if classe.id == FERNAO:
		ganha(1)


## O golpe passou à guarda e à esquiva. Devolve o que ainda dói.
func recebe(dano: float, de: InimigoCalcada) -> float:
	match classe.id:
		FERNAO:
			if h.jogo.partida.sabe("fe3"):
				return dano * (1.0 - 0.04 * n)
		GASPAR:
			if n > 0:
				_poe(n - 1)
				h.jogo.efeitos.brilho(h.global_position + Vector3(0, 1.5, 0), 1.5, classe.traco_cor)
				AudioBusManager.toca("fogo", h.global_position, -5.0, 1.5)
				if de and h.jogo.partida.sabe("ga2"):
					de.sofre("queima", 4.0, 8.0 * h.jogo.partida.fe(), h.global_position)
				return dano * VELA_PASSA
	return dano


## O círculo de Gaspar pode abrir-se já?
func abre_ja() -> bool:
	return classe.id == GASPAR and n >= maximo() and h.jogo.partida.sabe("ga4")


## O Pesado bateu (na última pancada, se tiver duas). Gasta a medida. Devolve quantos feriu a mais.
func pesado_bateu(centro: Vector3, dir: Vector3, peso: float) -> int:
	if n <= 0:
		return 0
	var j := h.jogo
	match classe.id:
		BRITES:
			for k in n:
				var ate := j.chao_de(h.global_position + dir * (2.8 + 1.9 * k))
				_atira(k, ate, 0.05 * k, func() -> void: _crava(ate, dir))
				if j.partida.sabe("br3"):
					h.acende_fulgor(0.25)
					h.folego = minf(h.folego + 8.0, h.folego_max)
			_poe(0)
		FERNAO:
			if n < classe.traco_max:
				return 0
			_rebentou = true
			_poe(2 if j.partida.sabe("fe4") else 0)
			j.efeitos.anel(centro, Color(1.0, 0.42, 0.1), 6.0)
			j.efeitos.fagulhas(centro)
			AudioBusManager.toca("estoura", centro, 3.0)
			j.camara.treme(0.7)
			var q := j.mestre.fere(centro, 5.5, 70.0 * j.partida.forca(), Vector3.ZERO, 360.0, 9.0)
			if j.partida.sabe("fe2"):
				for i in j.mestre.vivos():
					if i.global_position.distance_to(centro) < 5.5:
						i.sofre("queima", 4.0, 9.0 * j.partida.forca(), centro)
			return q
		MECIA:
			var alvos := _perto(16.0)
			for k in n:
				var lado := (k / 2 + 1) * (1 if k % 2 else -1) * 0.16
				j.atira(h.global_position + Vector3(0, 1.4, 0) + dir * 0.4, alvos[k % alvos.size()] if not alvos.is_empty() else null, peso * 0.5, "lanca", dir.rotated(Vector3.UP, lado))
			_poe(0)
		GASPAR:
			var alvos := _perto(12.0)
			if alvos.is_empty():
				return 0
			for k in n:
				var a: InimigoCalcada = alvos[k % alvos.size()]
				_atira(k, a.global_position + Vector3(0, a.ficha.altura * 0.6, 0), 0.08 * k, _queima.bind(a))
			_poe(0)
	return 0


func _perto(ate: float) -> Array:
	var l: Array = h.jogo.mestre.vivos().filter(func(i: InimigoCalcada) -> bool: return i.global_position.distance_to(h.global_position) < ate)
	l.sort_custom(func(a: InimigoCalcada, b: InimigoCalcada) -> bool: # primeiro quem está assinalado, depois quem está perto
		return a.global_position.distance_squared_to(h.global_position) - (999.0 if sinais.has(a) else 0.0) < b.global_position.distance_squared_to(h.global_position) - (999.0 if sinais.has(b) else 0.0))
	return l


func _crava(onde: Vector3, dir: Vector3) -> void:
	var j := h.jogo
	j.efeitos.pancada(onde, 0.9)
	j.camara.treme(0.16)
	AudioBusManager.toca("metal", onde, -1.0, 0.85)
	h.oficio.fere(onde, 1.7, HASTE_DANO * j.partida.forca(), dir, 360.0, 5.0, {"forte": true})
	for i in j.mestre.vivos():
		if i.global_position.distance_to(onde) < 1.7 + i.ficha.raio:
			i.abala(22.0)


func _queima(a: InimigoCalcada) -> void:
	if not a.ativo or a.morto:
		return
	var j := h.jogo
	j.efeitos.brilho(a.global_position + Vector3(0, a.ficha.altura * 0.6, 0), 1.7, classe.traco_cor)
	AudioBusManager.toca("fogo", a.global_position, -2.0, 1.2)
	a.leva(VELA_DANO * j.partida.fe(), h.global_position, 2.0, "feitico", "dano")
	if not a.morto:
		a.sofre("queima", 3.0, 6.0 * j.partida.fe(), h.global_position)


# ---------- Imagem ----------

func _atira(k: int, ate: Vector3, espera: float, faz: Callable) -> void:
	_no_ar.append({"de": _lugar(k), "ate": ate, "t": -espera, "faz": faz, "feito": false})
	_ha[k] = 0.0


func _process(delta: float) -> void:
	if h == null or classe == null:
		return
	delta = minf(delta, 0.1)
	_tempo += delta
	_calado = maxf(_calado - delta, 0.0)
	if n > 0 and classe.id == GASPAR and h.jogo.partida.sabe("ga3"):
		h.recebe_vida(0.5 * n * delta)
	for i: InimigoCalcada in sinais.keys():
		sinais[i] = float(sinais[i]) - delta
		if float(sinais[i]) <= 0.0 or i.morto or not i.ativo:
			sinais.erase(i)
	var ha_que_ver := n > 0 or not _no_ar.is_empty() or not sinais.is_empty() or _ha.any(func(x: float) -> bool: return x > 0.0)
	_imagem.visible = ha_que_ver and h.visible
	if not ha_que_ver:
		return
	_imagem.global_transform = Transform3D(Basis.IDENTITY, h.global_position)
	var soma := 0
	for k in maximo():
		_ha[k] = move_toward(_ha[k], 1.0 if k < n else 0.0, delta * 5.0)
		_mostra(soma, _lugar(k), _ha[k])
		soma += 1
	for q in _no_ar:
		q.t = float(q.t) + delta
		if soma < PECAS:
			_mostra(soma, _a_voar(q), 1.0 if float(q.t) < 0.55 else 1.0 - (float(q.t) - 0.55) / 0.35)
			soma += 1
		if not q.feito and float(q.t) >= VOA:
			q.feito = true
			(q.faz as Callable).call()
	_no_ar = _no_ar.filter(func(q: Dictionary) -> bool: return float(q.t) < (0.9 if classe.id == BRITES else VOA + 0.05))
	for i: InimigoCalcada in sinais:
		if soma < PECAS: # a gota de cabeça para baixo por cima de quem falhou
			var b := Basis(Vector3.UP, _tempo * 3.0) * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(0.34, 0.42, 0.34))
			_mostra(soma, Transform3D(b, i.global_position + Vector3(0, i.ficha.altura + 0.62 + 0.06 * sin(_tempo * 4.0), 0)), clampf(float(sinais[i]) * 2.0, 0.0, 1.0))
			soma += 1
	while soma < PECAS:
		_multi.set_instance_custom_data(soma, Color(0, 0, 0, 0))
		soma += 1


func _mostra(k: int, onde: Transform3D, quanto: float) -> void:
	onde.origin -= h.global_position
	_multi.set_instance_transform(k, onde)
	_multi.set_instance_custom_data(k, Color(quanto, 0, 0, 0))


func _a_voar(q: Dictionary) -> Transform3D:
	var de: Transform3D = q.de
	var k := clampf(float(q.t) / VOA, 0.0, 1.0)
	var p := de.origin.lerp(q.ate, k) + Vector3(0, sin(k * PI) * 0.9, 0)
	if classe.id != BRITES:
		return Transform3D(de.basis, p)
	# a haste vira-se de ponta para o chão, à frente
	var fora := ((q.ate as Vector3) - de.origin) * Vector3(1, 0, 1)
	var cai := Basis(Vector3.UP, atan2(-fora.x, -fora.z)) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(2.0, 1.75, 2.0))
	return Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(cai.get_rotation_quaternion(), k)) * Basis.from_scale(Vector3(2.0, 1.75, 2.0)), p)


## Onde fica a peça k enquanto não se gasta.
func _lugar(k: int) -> Transform3D:
	var o := h.global_position
	var g := h.global_basis.orthonormalized()
	var ha := lerpf(0.35, 1.0, _ha[k])
	var sobe := 1.0 if h.estado != CombatFSM.E.RIDE else 2.1
	match classe.id:
		BRITES: # em leque, atrás dos ombros, de ponta para cima
			var a := (k - (maximo() - 1) * 0.5) * 0.36
			var base := Vector3(sin(a) * 0.42, sobe - 0.05 + 0.03 * sin(_tempo * 1.7 + k), 0.52)
			return Transform3D(g * Basis(Vector3.BACK, PI - a) * Basis.from_scale(Vector3(2.0, 1.75, 2.0) * ha), o + g * (base + Vector3(sin(a), cos(a), 0) * 1.75))
		FERNAO: # à volta da cabeça do martelo
			var arma := h.figura.arma
			var ponta := arma.global_transform * Vector3(0, h.figura.lamina().y * 0.86, 0) if arma and arma.visible else o + Vector3(0, 1.4, 0)
			var a := _tempo * 2.6 + TAU * k / classe.traco_max
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, a * 1.7) * Basis.from_scale(Vector3(0.29, 0.13, 0.26) * (1.0 if k % 2 else 0.74) * ha), ponta + Vector3(cos(a) * 0.42, sin(a * 1.3 + k) * 0.22, sin(a) * 0.42))
		MECIA: # à roda da cintura
			var a := _tempo * 1.5 + TAU * k / classe.traco_max
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.37, 0.46, 0.37) * ha), o + Vector3(cos(a) * 0.72, sobe - 0.05 + 0.10 * sin(_tempo * 2.2 + k * 2.0), sin(a) * 0.72))
	var a := _tempo * 0.75 + TAU * k / maximo()
	return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.9 * ha), o + Vector3(cos(a) * 0.86, sobe + 0.32 + 0.07 * sin(_tempo * 1.6 + k * 1.9), sin(a) * 0.86))


static func _malha(id: StringName) -> Mesh:
	if not _malhas.has(id):
		_malhas[id] = FormasPoder.da(FORMA[id]) if id != GASPAR else _vela()
	return _malhas[id]


## Coto de cera com a chama em cima. COLOR.r diz qual é qual.
static func _vela() -> ArrayMesh:
	var cera := CylinderMesh.new()
	cera.top_radius = 0.045
	cera.bottom_radius = 0.055
	cera.height = 0.24
	cera.radial_segments = 8
	cera.rings = 0
	var saida := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[cera.get_mesh_arrays(), Transform3D.IDENTITY, Color(0, 0, 0)], [FormasPoder.da("chama").surface_get_arrays(0), Transform3D(Basis.from_scale(Vector3(0.24, 0.26, 0.24)), Vector3(0, 0.12, 0)), Color(1, 0, 0)]]:
		var v: PackedVector3Array = q[0][Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = q[0][Mesh.ARRAY_NORMAL]
		var ind: PackedInt32Array = q[0][Mesh.ARRAY_INDEX] if q[0][Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var tr: Transform3D = q[1]
		for i in ind:
			st.set_color(q[2])
			st.set_normal((tr.basis.inverse().transposed() * nn[i]).normalized())
			st.add_vertex(tr * v[i])
	return st.commit(saida)

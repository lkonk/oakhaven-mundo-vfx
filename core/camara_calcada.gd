class_name CamaraCalcada
extends Node3D
## Câmara de ombro: segue com peso, desvia das paredes, prende-se ao alvo e treme.
## O recuo é medido por um SpringArm3D que só vê a camada CAMADA_CAMARA: chão, rochas e paredes.
## A escala (galope, curvas, coisas gigantes) é de EscalaCamara.
## Troncos, gente e inimigos não a empurram; as folhas junto da lente abrem-se em grão (folha.tres).

@export var distancia := 4.6
@export var ombro := 0.42
## Saídas quando há parede atrás: volta e inclinação a mais.
const SAIDAS: Array[Vector2] = [Vector2(0.6, -0.1), Vector2(-0.6, -0.1), Vector2(1.15, -0.15), Vector2(-1.15, -0.15), Vector2(1.55, -0.2), Vector2(-1.55, -0.2), Vector2(0, -0.6), Vector2(0, -1.0), Vector2(0.9, -0.85), Vector2(-0.9, -0.85)]

var jogo: JogoCalcada
var giro := 0.0
var inclina := -0.16
var lente: Camera3D
var escala: EscalaCamara

var _foco := Vector3.ZERO
var _dist := 4.6
var _desvio := Vector2.ZERO # volta (x) e subida (y) da câmera quando há parede atrás
var _t := 0.0
var _quieta := 9.0
var _lado := 0.42
var _lume: OmniLight3D
var _coice := Vector3.ZERO
var sensivel := 1.0
var _raio := SphereShape3D.new()
var _braco: SpringArm3D
var _saida := Vector2.ZERO
var _procura := 0.0
var _fov := 62.0
var _cena := 0.0 # 0 a jogar, 1 no retrato de quem fala
var _plano := Transform3D.IDENTITY
var _posou := false # a última cena foi a do menu: ao sair, corta depressa


func prepara(j: JogoCalcada) -> void:
	jogo = j
	escala = EscalaCamara.new(j)
	lente = Camera3D.new()
	lente.fov = 62
	lente.near = 0.08
	lente.far = 1300.0
	add_child(lente)
	lente.make_current()
	# luz fraca que acompanha a vista: lê-se o herói mesmo de noite, sem estourar
	var l := OmniLight3D.new()
	l.light_color = Color(0.80, 0.86, 1.0)
	l.light_energy = 3.2
	l.light_specular = 0.25
	l.omni_range = 13.0
	l.omni_attenuation = 0.8
	l.position = Vector3(-1.6, 1.1, -1.4)
	lente.add_child(l)
	_lume = l
	_raio.radius = 0.22
	_braco = SpringArm3D.new()
	_braco.top_level = true
	_braco.shape = _raio
	_braco.margin = 0.06
	_braco.collision_mask = RelevoMundo.CAMADA_CAMARA
	_braco.spring_length = distancia
	add_child(_braco)


func gira(d: Vector2) -> void:
	giro -= d.x * 0.0052 * sensivel
	inclina = clampf(inclina - d.y * 0.0042 * sensivel, -1.15, 0.55)
	_quieta = 0.0


func treme(f: float) -> void:
	jogo.impacto.abana(f)


## Empurrão curto no sentido da pancada, com um pouco de tremor.
func golpe(dir: Vector3, f: float) -> void:
	treme(f)
	if jogo.impacto.com_tremor:
		_coice = dir * f * 0.22


func salta_para(onde: Vector3, g: float) -> void:
	giro = g
	inclina = -0.12
	_foco = onde + Vector3(0, 1.5, 0)
	escala.assenta(_foco)
	_dist = distancia
	_coice = Vector3.ZERO
	_desvio = Vector2.ZERO
	_cena = 0.0


func _process(delta: float) -> void:
	if jogo == null or jogo.heroi == null:
		return
	_t += delta
	_quieta += delta
	var h := jogo.heroi
	var monta := h.estado == CombatFSM.E.RIDE
	var vel := jogo.montaria.v if monta else h.figura.velocidade
	var pe := jogo.painel.de_pe() # em pé o ecrã é estreito: menos ombro, mais campo de vista
	escala.quadro(delta, _foco, giro + _desvio.x, inclina, pe)
	var p := h.global_position + escala.fuga + Vector3(0, escala.altura, 0)
	var k := 1.0 - exp(-escala.segue * delta)
	_foco.x = lerpf(_foco.x, p.x, k)
	_foco.z = lerpf(_foco.z, p.z, k)
	_foco.y = lerpf(_foco.y, p.y, 1.0 - exp(-7.0 * delta))
	if h.preso and h.alvo:
		var a := h.alvo.global_position + Vector3(0, h.alvo.ficha.altura * 0.55, 0) - _foco
		giro = lerp_angle(giro, atan2(-a.x, -a.z), 1.0 - exp(-6.0 * delta))
		inclina = lerpf(inclina, clampf(atan2(a.y, Vector2(a.x, a.z).length()) - 0.2, -0.7, 0.2), 1.0 - exp(-4.0 * delta))
	elif monta and _quieta > 0.8 and vel > 2.0:
		# a cavalo a vista segue o rumo, mais depressa quanto mais se corre
		var volta := angle_difference(giro, h.rotation.y)
		if absf(volta) < 2.6:
			giro += volta * (1.0 - exp(-(0.6 + vel * 0.11) * delta))
		inclina = lerpf(inclina, -0.13, 1.0 - exp(-0.8 * delta))
	elif _quieta > 1.6 and h.mover.length() > 0.4 and h.fsm.livre():
		# volta devagar para trás do herói, sem roubar a mão do jogador
		var lado := angle_difference(giro, h.rotation.y)
		if absf(lado) < 2.4:
			giro += lado * (1.0 - exp(-0.9 * delta))
		inclina = lerpf(inclina, -0.16, 1.0 - exp(-0.6 * delta))
	_procura -= delta
	if _procura <= 0.0:
		_procura = 0.07
		_saida = _foge_da_parede()
	_desvio = _desvio.lerp(_saida, 1.0 - exp(-4.5 * delta))
	var b := Basis.from_euler(Vector3(clampf(inclina + escala.ergue + _desvio.y, -1.4, 0.6), giro + _desvio.x, 0))
	# preso a um alvo, afasta-se para o lado: o herói não tapa quem o ataca
	_lado = lerpf(_lado, (1.15 if h.preso and h.alvo else ombro) * (0.42 if pe else 1.0), 1.0 - exp(-4.0 * delta))
	var de := _foco + b.x * _livre_lado(b.x)
	_lume.light_energy = lerpf(_lume.light_energy, 5.6 if jogo.partida.fase == "noite" else 3.0, 1.0 - exp(-delta))
	var quer := (distancia + escala.recuo) * (1.3 if h.preso and h.alvo and h.alvo.ficha.raio > 0.45 else 1.0) * (0.70 if h.estado == CombatFSM.E.EXECUTE else 1.0)
	_braco.global_transform = Transform3D(b, de)
	_braco.spring_length = quer
	var livre := clampf(_braco.get_hit_length(), minf(0.1, quer), quer)
	_dist = livre if livre < _dist else lerpf(_dist, livre, 1.0 - exp(-4.0 * delta))
	var c := de + b.z * _dist
	c.y = maxf(c.y, jogo.mundo.altura(c.x, c.z) + 0.3)
	c.y = maxf(c.y, MapaMundo.MAR + 0.35)
	var s := jogo.impacto.tremor()
	_coice = _coice.lerp(Vector3.ZERO, 1.0 - exp(-11.0 * delta))
	c += _coice
	lente.global_transform = Transform3D(b, c + b.x * s.x + b.y * s.y)
	lente.rotate_object_local(Vector3.BACK, s.z + escala.rolo)
	_fov = lerpf(_fov, (74.0 if pe else 62.0) + escala.campo * (0.7 if pe else 1.0), 1.0 - exp(-4.0 * delta))
	lente.fov = _fov
	_conversa(delta)


## A conversa tem câmera própria. A do jogo continua por baixo: ao acabar, volta-se ao mesmo sítio.
func _conversa(delta: float) -> void:
	var com := jogo.hud.com_quem()
	var posa := jogo.painel.mostra_heroi()
	_cena = move_toward(_cena, 1.0 if com or posa else 0.0, delta * (1.9 if com or posa else 9.0 if _posou else 2.6))
	if com:
		_plano = _retrato(com)
	elif posa:
		_plano = _pose()
	if com or posa:
		_posou = posa
	var k := smoothstep(0.0, 1.0, _cena)
	if k > 0.0:
		lente.global_transform = lente.global_transform.interpolate_with(_plano, k)
		lente.fov = lerpf(_fov, 44.0 if jogo.painel.de_pe() else 35.0, k)


## O herói de frente, no lado do ecrã que a folha do menu deixa livre (por cima dela, em pé).
func _pose() -> Transform3D:
	var pe := jogo.painel.de_pe()
	var h := jogo.heroi
	var alvo := h.global_position + Vector3(0, 1.42 if pe else 1.0, 0)
	var dir := h.frente().rotated(Vector3.UP, 0.52 if pe or h.quem != "fernao" else -0.30) # o martelo não tapa a cara
	var b := Basis.looking_at(-dir, Vector3.UP)
	var quer := 3.0 if pe else 3.7
	var longe := _livre(alvo, dir, quer)
	var desvio := Vector2(0.0, -0.62) if pe else Vector2(-1.62, 0.12)
	return Transform3D(b, alvo + dir * longe + (b.x * desvio.x + b.y * desvio.y) * (longe / quer))


## De frente, à altura dos olhos, por cima do ombro do herói. O rosto fica no terço de cima: em baixo há texto.
func _retrato(com: MoradorCalcada) -> Transform3D:
	var pe := jogo.painel.de_pe()
	var rosto := com.global_position + Vector3(0, 1.58, 0)
	var u := (jogo.heroi.global_position - com.global_position) * Vector3(1, 0, 1)
	u = u.normalized() if u.length() > 0.3 else com.global_basis.z
	var dir := (u + Vector3.UP.cross(u) * (0.30 if pe else 0.44)).normalized()
	var longe := _livre(rosto, dir, 3.1 if pe else 2.6)
	var c := rosto + dir * longe + Vector3(0, 0.02, 0)
	var b := Basis.looking_at(rosto - c, Vector3.UP)
	return Transform3D(b.rotated(Vector3.UP, 0.0 if pe else 0.09) * Basis(Vector3.RIGHT, -0.16 if pe else -0.125), c)


## Para onde o jogador está mesmo a olhar.
func vista() -> float:
	return giro + _desvio.x


## Encostado a uma parede, a câmera roda para o lado mais aberto, ou sobe, em vez de entrar no herói.
func _foge_da_parede() -> Vector2:
	var bom := Vector2.ZERO
	var nota := _livre(_foco, Basis.from_euler(Vector3(inclina, giro, 0)).z, 3.0)
	if nota > 2.3 and _desvio.length() < 0.12:
		return bom
	for g: Vector2 in SAIDAS:
		var n := _livre(_foco, Basis.from_euler(Vector3(maxf(inclina + g.y, -1.4), giro + g.x, 0)).z, 3.0)
		n -= absf(g.x) * 0.6 + absf(g.y) * 0.35
		if g.dot(_desvio) > 0.1:
			n += 0.4 # já ia para ali: não hesita
		if n > nota + 0.2:
			nota = n
			bom = g
	return bom


func _livre_lado(x: Vector3) -> float:
	return signf(_lado) * minf(absf(_lado), _livre(_foco, x * signf(_lado), absf(_lado) + 0.01))


func _livre(de: Vector3, dir: Vector3, d: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _raio
	q.transform = Transform3D(Basis.IDENTITY, de)
	q.motion = dir * d
	q.collision_mask = RelevoMundo.CAMADA_CAMARA
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return maxf(d * r[0], minf(0.1, d)) if r.size() > 0 else d

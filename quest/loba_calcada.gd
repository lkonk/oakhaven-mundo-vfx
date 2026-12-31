class_name LobaCalcada
extends Node3D
## Geada, a loba: está presa num ferro de caçadores a nascente de Penhalta. Não se vence, amansa-se: anda-se quando
## ela sossega, pára-se quando ela rosna. Solta, passa a ser a segunda montada.

const TOCA := Vector2(446, 744)
const VOLTA := -2.356
const GUARDAS := [["gelado", -4.0, 3.0], ["gelado", 4.6, 4.4], ["arqueiro", 0.0, 7.4]]
const NIVEL := 3

var jogo: JogoCalcada
## Confiança, de 0 a 1.
var conf := 0.0
var alerta := false
var _bicho: BichoVivo
var _ferro: MeshInstance3D
var _t := 0.0
var _humor := 3.0
var _graca := 0.0
var _susto := 0.0
var _anda := 0.0
var _antes := Vector3.ZERO
var _chegou := false
var _perto := false


func prepara(j: JogoCalcada) -> void:
	jogo = j


func retoma() -> void:
	conf = 0.0
	_chegou = false
	_limpa()


func cama() -> Vector3:
	return _em(0.3, -2.6)


## 0: guardada pelos caçadores; 1: por amansar; 2: solta.
func passo() -> int:
	return int(jogo.partida.mont.get("toca", 0))


func _em(x: float, z: float) -> Vector3:
	var q := Vector3(x, 0, z).rotated(Vector3.UP, VOLTA) + Vector3(TOCA.x, 0, TOCA.y)
	q.y = jogo.mundo.altura(q.x, q.z)
	return q


func _limpa() -> void:
	_perto = false
	if _bicho:
		_bicho.queue_free()
		_bicho = null
	if _ferro:
		_ferro.queue_free()
		_ferro = null


func _process(delta: float) -> void:
	if jogo == null or not jogo.pronto or not jogo.a_correr or GameState.is_training_area:
		return
	var h := jogo.heroi
	var d := Vector2(h.global_position.x, h.global_position.z).distance_to(TOCA)
	if passo() == 2 or d > 110.0 or jogo.fundos.ativo():
		if _bicho:
			_limpa()
		_chegou = false
		return
	if _bicho == null:
		_nasce()
	_anima(delta)
	if d < 60.0 and not jogo.partida.viu("uivo"):
		jogo.partida.vistos.append("uivo")
		AudioBusManager.toca("geme", cama())
		jogo.hud.titulo("Um uivo na neve", "Curto, sempre do mesmo sítio. Há ferro no chão.")
	if passo() == 0:
		if not _chegou and d < 26.0:
			_chegou = true
			for g: Array in GUARDAS:
				var q := _em(g[1], g[2])
				jogo._nasce(g[0], q.x, q.z, "toca")
			jogo.hud.aviso("Os caçadores gelaram à volta do que apanharam. Ainda o guardam.")
		elif _chegou and not jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.lugar == "toca"):
			jogo.partida.mont.toca = 1
			SaveManager.grava()
			jogo.hud.aviso("A loba está presa pela pata. Anda quando ela sossega, pára quando ela rosna.")
		return
	_amansa(delta)


func _amansa(delta: float) -> void:
	var h := jogo.heroi
	var p := h.global_position
	var d := p.distance_to(cama())
	var luta := jogo.mestre.vivos().any(func(i: InimigoCalcada) -> bool: return i.global_position.distance_to(p) < 14.0)
	_perto = d < 11.0 and not luta
	if not _perto:
		conf = maxf(conf - delta * 0.05, 0.0)
		_antes = p
		return
	var v := 9.0 if h.estado == CombatFSM.E.RIDE else ((p - _antes) * Vector3(1, 0, 1)).length() / maxf(delta, 0.004)
	_antes = p
	_anda = lerpf(_anda, v, minf(1.0, delta * 10.0))
	if conf >= 1.0:
		alerta = false
		return
	_humor -= delta
	if _humor <= 0.0:
		alerta = not alerta
		_humor = randf_range(1.5, 2.4) if alerta else randf_range(2.4, 4.0)
		if alerta:
			_graca = 0.55
			AudioBusManager.toca("geme", cama(), -2.0)
			_bicho.faz("morde", 0.7, 0.15)
	_graca -= delta
	_susto = maxf(_susto - delta, 0.0)
	var bate := h.estado == CombatFSM.E.ATTACK or h.estado == CombatFSM.E.CAST
	if _susto <= 0.0 and (bate or alerta and _graca <= 0.0 and _anda > 0.7 or _anda > 5.0 and d < 8.0):
		_susto = 1.4
		conf = maxf(conf - (1.0 if bate else 0.34), 0.0)
		alerta = true
		_humor = 1.8
		_graca = 0.9
		_bicho.faz("morde", 1.2, 0.06)
		AudioBusManager.toca("geme", cama(), 2.0)
	if not alerta:
		var teto := 1.0 - clampf((d - 2.9) / 9.0, 0.0, 0.8)
		if conf < teto:
			conf = minf(teto, conf + delta * (0.09 + 0.12 * (1.0 - d / 11.0)))
		if d < 3.1 and conf > 0.99:
			conf = 1.0
			jogo.hud.aviso("Ela baixa as orelhas. Abre o ferro.")


func _nasce() -> void:
	_bicho = BichoVivo.new()
	add_child(_bicho)
	_bicho.prepara("loba", -1)
	_bicho.global_position = cama()
	_bicho.rotation.y = VOLTA + PI
	ManchaContacto.junta(_bicho, 0.95, jogo.mundo.altura)
	var a := TorusMesh.new()
	a.inner_radius = 0.17
	a.outer_radius = 0.23
	a.rings = 14
	a.ring_segments = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.30, 0.32)
	m.metallic = 0.3
	m.roughness = 0.6
	a.material = m
	_ferro = MeshInstance3D.new()
	_ferro.mesh = a
	add_child(_ferro)
	_ferro.global_position = _em(0.44, -2.22) + Vector3(0, 0.06, 0)
	_antes = jogo.heroi.global_position


func _anima(delta: float) -> void:
	var p := jogo.heroi.global_position - cama()
	if p.length() < 26.0:
		_bicho.rotation.y = rotate_toward(_bicho.rotation.y, atan2(-p.x, -p.z), delta * 1.2)
	_bicho.velocidade = 0.0
	_bicho.anima(delta)


func usaveis(prova: Callable) -> void:
	if passo() == 1 and conf >= 1.0 and jogo.partida.fase != "noite":
		prova.call(cama(), "Abrir o ferro", _coleira, 3.6)


func _coleira() -> void:
	var painel := jogo.painel
	painel._abre({"tipo": "fala", "titulo": "A coleira", "texto": "Debaixo do pelo há uma coleira de criança, já apertada de mais. Alguém riscou nela um nome com a ponta de um prego: «Geada». E por baixo, em letras que não cabiam: «é da Lia, devolver».",
		"itens": [painel.item("Alargar a coleira e abrir o ferro", "Ela esperou por alguém que cheirasse ao Paul.", _solta, true, false, {"icone": "cavalo"})]}, "")


func _solta() -> void:
	var m: Dictionary = jogo.partida.mont
	m.toca = 2
	m.loba = true
	m.quem = "loba"
	var onde := cama()
	_limpa()
	jogo.montaria.acerta()
	jogo.montaria.poe(onde, VOLTA + PI)
	jogo.montaria.empina()
	jogo.partida.ganha("xp", 120)
	jogo.painel._retoma()
	jogo.hud.titulo("Geada", "A loba da Lia. Vem quando assobiares.")
	jogo.hud.aviso("Em Peças, Montada, escolhes entre ela e o cavalo.")
	SaveManager.grava()


## Para o HUD: [ícone, texto, aflito].
func marca() -> Array:
	if passo() != 1 or not _perto:
		return []
	return ["cavalo", "Ela rosna. Não te mexas." if alerta else "Abre o ferro." if conf >= 1.0 else "Devagar. %d%%" % int(conf * 100.0), alerta]

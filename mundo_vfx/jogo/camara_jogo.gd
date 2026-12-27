class_name CamaraJogo
extends Node3D
## Câmara de ombro: segue com peso, desvia das paredes, prende-se ao alvo e treme.

@export var distancia := 4.6
@export var ombro := 0.42
var jogo: JogoTeste
var giro := 0.0
var inclina := -0.16
var lente: Camera3D

var _foco := Vector3.ZERO
var _dist := 4.6
var _tremor := 0.0
var _t := 0.0
var _quieta := 9.0
var _raio := SphereShape3D.new()


func prepara(j: JogoTeste) -> void:
	jogo = j
	lente = Camera3D.new()
	lente.fov = 62
	lente.near = 0.08
	lente.far = 420.0
	add_child(lente)
	lente.make_current()
	# luz fraca que acompanha a vista: lê-se o herói mesmo de noite, sem estourar
	var l := OmniLight3D.new()
	l.light_color = Color(0.80, 0.86, 1.0)
	l.light_energy = 3.2
	l.light_specular = 0.25
	l.omni_range = 10.0
	l.omni_attenuation = 0.8
	l.position = Vector3(-1.6, 1.1, -1.4)
	lente.add_child(l)
	_raio.radius = 0.22


func gira(d: Vector2) -> void:
	giro -= d.x * 0.0052
	inclina = clampf(inclina - d.y * 0.0042, -1.15, 0.55)
	_quieta = 0.0


func treme(f: float) -> void:
	_tremor = maxf(_tremor, f)


func salta_para(onde: Vector3, g: float) -> void:
	giro = g
	inclina = -0.12
	_foco = onde + Vector3(0, 1.5, 0)
	_dist = distancia


func _process(delta: float) -> void:
	if jogo == null or jogo.heroi == null:
		return
	_t += delta
	_quieta += delta
	_tremor = maxf(_tremor - delta * 1.8, 0.0)
	var h := jogo.heroi
	var p := h.global_position + Vector3(0, 1.5 if h.estado != HeroiJogo.E.NADA else 1.75, 0)
	var k := 1.0 - exp(-13.0 * delta)
	_foco.x = lerpf(_foco.x, p.x, k)
	_foco.z = lerpf(_foco.z, p.z, k)
	_foco.y = lerpf(_foco.y, p.y, 1.0 - exp(-7.0 * delta))
	if h.preso and h.alvo:
		var a := h.alvo.global_position + Vector3(0, h.alvo.ficha.altura * 0.55, 0) - _foco
		giro = lerp_angle(giro, atan2(-a.x, -a.z), 1.0 - exp(-6.0 * delta))
		inclina = lerpf(inclina, clampf(atan2(a.y, Vector2(a.x, a.z).length()) - 0.2, -0.7, 0.2), 1.0 - exp(-4.0 * delta))
	elif _quieta > 1.6 and h.mover.length() > 0.4 and h.estado == HeroiJogo.E.LIVRE:
		# volta devagar para trás do herói, sem roubar a mão do jogador
		var lado := angle_difference(giro, h.rotation.y)
		if absf(lado) < 2.4:
			giro += lado * (1.0 - exp(-0.9 * delta))
		inclina = lerpf(inclina, -0.16, 1.0 - exp(-0.6 * delta))
	var com: Morador = jogo.hud.a_falar_com()
	if com:
		# conversa: por cima do ombro, à altura do rosto
		var d := com.global_position - h.global_position
		giro = lerp_angle(giro, atan2(-d.x, -d.z) - 0.42, 1.0 - exp(-5.0 * delta))
		inclina = lerpf(inclina, -0.03, 1.0 - exp(-5.0 * delta))
		_foco = _foco.lerp(com.global_position + Vector3(0, 1.5, 0) - d * 0.12, 1.0 - exp(-9.0 * delta))
	var b := Basis.from_euler(Vector3(inclina, giro, 0))
	var de := _foco + b.x * (ombro if com == null else -0.12)
	var quer := 1.9 if com else distancia * (1.3 if h.preso and h.alvo and h.alvo.ficha.raio > 0.45 else 1.0)
	var livre := _livre(de, b.z, quer)
	_dist = livre if livre < _dist else lerpf(_dist, livre, 1.0 - exp(-4.0 * delta))
	var c := de + b.z * _dist
	c.y = maxf(c.y, jogo.mundo.altura(c.x, c.z) + 0.3)
	c.y = maxf(c.y, MapaRelevo.NIVEL_AGUA + 0.35)
	var s := _tremor * _tremor
	lente.global_transform = Transform3D(b, c + b.x * sin(_t * 47.0) * 0.14 * s + b.y * sin(_t * 61.0 + 1.0) * 0.14 * s)
	lente.rotate_object_local(Vector3.BACK, sin(_t * 39.0) * 0.012 * s)
	var fov := 62.0 + 7.0 * clampf((h.figura.velocidade - 5.0) / 1.7, 0.0, 1.0)
	if com:
		fov = 48.0
	lente.fov = lerpf(lente.fov, fov, 1.0 - exp(-4.0 * delta))


func _livre(de: Vector3, dir: Vector3, d: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _raio
	q.transform = Transform3D(Basis.IDENTITY, de)
	q.motion = dir * d
	q.collision_mask = 1
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return maxf(d * r[0], 0.7) if r.size() > 0 else d

class_name CavaleiroPose
extends RefCounted
## Senta uma Figura na sela: pernas abertas nos estribos, tronco que se debruça com a corrida, mão na rédea.
## Corre depois de `figura.anima()`, por cima do que a animação deixou nos ossos.

const PERNA := Vector3(0.66, -0.46, -0.60)
const CANELA := Vector3(0.02, -0.96, 0.28)
const PE := Vector3(0.30, -0.10, -0.95)
const REDEA := Vector3(-0.07, 0.30, -0.50)
const REDEA_D := Vector3(0.13, 0.28, -0.44)

## Ossos que esta pose roda por cima da animação.
const RODADOS: Array[String] = ["spine_01", "spine_02", "neck_01"]

## 0 de pé no chão, 1 sentado.
var k := 0.0

var _de := Transform3D.IDENTITY
var _livre := 1.0
var _curva := 0.0
var _escala := 1.0
var _segura := 0.0 # o corpo atrasa-se quando o cavalo arranca e adianta-se quando trava
var _espora := 0.0


func senta(f: Figura) -> void:
	_de = f.global_transform
	_escala = f.scale.x
	k = 0.0


func larga(f: Figura) -> void:
	k = 0.0
	f.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _escala), Vector3.ZERO)
	f.esqueleto.reset_bone_poses()
	if f.capa:
		f.capa.arruma()


## Chamar antes de `figura.anima()`. Nem todos os clipes escrevem todos os ossos: sem isto,
## a inclinação de cada passo somava-se à do anterior e o tronco dava a volta.
func antes(f: Figura) -> void:
	for n in RODADOS:
		var i := f.esqueleto.find_bone(n)
		if i >= 0:
			f.esqueleto.set_bone_pose_rotation(i, f.esqueleto.get_bone_rest(i).basis.get_rotation_quaternion())


## `vira`: quanto o tronco roda para o alvo; `ocupado`: os braços estão a bater ou a lançar;
## `pende`: quanto se debruça para o lado do golpe (direita positiva).
func quadro(delta: float, f: Figura, m: Montaria, vira: float, ocupado: bool, pende := 0.0) -> void:
	k = minf(k + delta / 0.5, 1.0)
	_livre = move_toward(_livre, 0.0 if ocupado else 1.0, delta * 6.0)
	var corre := clampf(m.v / Montaria.GALOPE, 0.0, 1.0)
	var e := f.esqueleto
	var sela := m.corpo.sela()
	var frente := Basis(sela.basis.orthonormalized() * Basis(Vector3.UP, PI))
	# o corpo do cavaleiro não acompanha o dorso todo: absorve metade do balanço
	var direito := Basis(Vector3.UP, m.rumo)
	var b := Basis(direito.get_rotation_quaternion().slerp(frente.get_rotation_quaternion(), 0.6))
	var debruca := lerpf(0.06, 0.52, corre * corre) + (0.22 if m.no_ar else 0.0) - (0.28 if m.derrapa else 0.0)
	_curva = lerpf(_curva, debruca * (1.0 if _livre > 0.5 else 0.45) + absf(pende) * 0.7, 1.0 - exp(-(6.0 if pende == 0.0 else 14.0) * delta))
	_segura = lerpf(_segura, clampf(-m.fisica.puxa * 0.020, -0.20, 0.30), 1.0 - exp(-7.0 * delta))
	_espora = move_toward(_espora, 1.0 if m.esporeado() else 0.0, delta * (14.0 if m.esporeado() else 4.0))
	b = b * Basis(Vector3.BACK, -pende * 0.35)
	f.global_transform = Transform3D(b.scaled(Vector3.ONE * _escala), f.global_position)
	var para := e.global_basis.orthonormalized().inverse() * b # do cavaleiro para o esqueleto
	_roda(e, "spine_01", Quaternion(para * Vector3.BACK, -pende * 0.75) * Quaternion(para * Vector3.UP, vira * 0.35) * Quaternion(para * Vector3.RIGHT, -(_curva + _segura) * 0.6))
	_roda(e, "spine_02", Quaternion(para * Vector3.UP, vira * 0.45) * Quaternion(para * Vector3.RIGHT, -(_curva + _segura) * 0.4))
	_roda(e, "neck_01", Quaternion(para * Vector3.RIGHT, _curva * 0.75))
	for s: float in [-1.0, 1.0]:
		var l := "_l" if s < 0.0 else "_r"
		aponta(e, "thigh" + l, "calf" + l, para * Vector3((PERNA.x + _espora * 0.16) * s, PERNA.y, PERNA.z + _espora * 0.12))
		aponta(e, "calf" + l, "foot" + l, para * Vector3(CANELA.x * s, CANELA.y, CANELA.z + corre * 0.25 + _espora * 0.55))
		aponta(e, "foot" + l, "ball" + l, para * Vector3(PE.x * s, PE.y, PE.z))
	# a bacia assenta na sela; a correr levanta-se nos estribos
	var quer := sela.origin + b.y * (0.06 + 0.10 * corre - m.fisica.cede * 0.55)
	f.global_position += quer - f.osso("pelvis")
	if k < 1.0:
		var q := smoothstep(0.0, 1.0, k)
		var t := f.global_transform
		f.global_transform = _de.interpolate_with(t, q)
		f.global_position.y += sin(q * PI) * 0.35
	if _livre > 0.02:
		_braco(e, "l", sela.origin + b * REDEA, b, _livre * k)
		_braco(e, "r", sela.origin + b * REDEA_D, b, _livre * k)


## Começa a sair da sela, parado. Daqui até ao fim quem manda na figura é `desce()`.
func comeca_descer(f: Figura) -> void:
	_escala = f.scale.x if k <= 0.0 else _escala
	k = 1.0


## `k` de 0 a 1: ergue-se nos estribos, passa a perna de fora por cima da garupa e escorrega de frente para o cavalo.
func desce(f: Figura, m: Montaria, lado: float, q: float, chao: Transform3D) -> void:
	var e := f.esqueleto
	var cai := smoothstep(0.40, 1.0, q)
	var volta := smoothstep(0.0, 0.50, q)
	var sela := m.corpo.sela()
	var b := Basis(Vector3.UP, m.rumo + lado * 1.05 * sin(smoothstep(0.12, 1.0, q) * PI))
	f.global_transform = Transform3D(b.scaled(Vector3.ONE * _escala), f.global_position)
	var para := e.global_basis.orthonormalized().inverse() * b
	var dobra := 0.62 * sin(minf(q * 1.25, 1.0) * PI)
	_roda(e, "spine_01", Quaternion(para * Vector3.RIGHT, -dobra * 0.6))
	_roda(e, "spine_02", Quaternion(para * Vector3.RIGHT, -dobra * 0.4))
	_roda(e, "neck_01", Quaternion(para * Vector3.RIGHT, dobra * 0.5))
	var peso := 1.0 - smoothstep(0.62, 1.0, q)
	for s: float in [-1.0, 1.0]:
		var l := "_l" if s < 0.0 else "_r"
		var coxa := Vector3(PERNA.x * s, PERNA.y, PERNA.z)
		var canela := CANELA
		if s != lado: # a perna de fora: sobe por trás da sela e vem juntar-se à outra
			var alto := Vector3(0.45 * s, 0.10, 0.90)
			coxa = coxa.lerp(alto, minf(volta * 2.0, 1.0)).lerp(Vector3(0.10 * s, -0.95, 0.15), clampf(volta * 2.0 - 1.0, 0.0, 1.0))
			canela = canela.lerp(Vector3(0.0, -0.45, 0.85), sin(volta * PI))
		else:
			coxa = coxa.lerp(Vector3(0.06 * s, -0.99, 0.02), volta)
		aponta(e, "thigh" + l, "calf" + l, para * coxa, peso)
		aponta(e, "calf" + l, "foot" + l, para * Vector3(canela.x * s, canela.y, canela.z), peso)
	var na_sela := f.global_position + sela.origin + Vector3(0, 0.08 + 0.26 * sin(volta * PI), 0) - f.osso("pelvis")
	f.global_position = na_sela.lerp(chao.origin, cai)
	_braco(e, "l", sela.origin + Basis(Vector3.UP, m.rumo) * Vector3(0.10 * lado, 0.12, -0.32), b, 1.0 - smoothstep(0.55, 0.85, q))


static func _roda(e: Skeleton3D, osso: String, q: Quaternion) -> void:
	var i := e.find_bone(osso)
	if i < 0:
		return
	var g := e.get_bone_global_pose(i)
	poe_osso(e, i, Basis(q) * g.basis)


static func poe_osso(e: Skeleton3D, i: int, global: Basis) -> void:
	var pai := e.get_bone_parent(i)
	var p := e.get_bone_global_pose(pai).basis if pai >= 0 else Basis.IDENTITY
	e.set_bone_pose_rotation(i, (p.orthonormalized().inverse() * global.orthonormalized()).get_rotation_quaternion())


## Vira um osso para que o seguinte fique na direção pedida, com a torção que já tinha.
static func aponta(e: Skeleton3D, osso: String, seguinte: String, dir: Vector3, peso := 1.0) -> void:
	var i := e.find_bone(osso)
	var n := e.find_bone(seguinte)
	if i < 0 or n < 0:
		return
	var g := e.get_bone_global_pose(i)
	var agora := (e.get_bone_global_pose(n).origin - g.origin).normalized()
	var q := Quaternion(agora, dir.normalized())
	poe_osso(e, i, Basis(Quaternion.IDENTITY.slerp(q, peso)) * g.basis)


## Leva a mão a um ponto do mundo, com o cotovelo para baixo e para fora.
static func _braco(e: Skeleton3D, l: String, onde: Vector3, b: Basis, peso: float) -> void:
	var u := e.find_bone("upperarm_" + l)
	var c := e.find_bone("lowerarm_" + l)
	var h := e.find_bone("hand_" + l)
	if u < 0 or c < 0 or h < 0:
		return
	var inv := e.global_transform.affine_inverse()
	var ombro := e.get_bone_global_pose(u).origin
	var cot := e.get_bone_global_pose(c).origin
	var mao := e.get_bone_global_pose(h).origin
	var a1 := ombro.distance_to(cot)
	var a2 := cot.distance_to(mao)
	var d := inv * onde - ombro
	var longe := clampf(d.length(), 0.1, (a1 + a2) * 0.985)
	d = d.normalized()
	var polo := (inv.basis.orthonormalized() * (b * Vector3(-0.55 if l == "l" else 0.55, -1.0, 0.5))).normalized()
	polo = (polo - d * polo.dot(d)).normalized()
	var cosseno := clampf((a1 * a1 + longe * longe - a2 * a2) / (2.0 * a1 * longe), -1.0, 1.0)
	var alvo := ombro + d * a1 * cosseno + polo * a1 * sqrt(1.0 - cosseno * cosseno)
	aponta(e, "upperarm_" + l, "lowerarm_" + l, alvo - ombro, peso)
	aponta(e, "lowerarm_" + l, "hand_" + l, ombro + d * longe - e.get_bone_global_pose(c).origin, peso)

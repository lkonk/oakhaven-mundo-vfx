class_name PassosGerados
extends RefCounted
## Animações que os pacotes não trazem, feitas uma vez ao carregar a partir das que há:
## andar e correr de lado com a mira presa (a anca vira para onde se vai, o tronco fica no alvo)
## e o quickstep nas quatro direções (poses com os pés resolvidos por IK).
## O modelo olha para +Z e tem a esquerda em +X.

const RAIZ := "Armature/Skeleton3D:"
const COLUNA: Array[String] = ["spine_01", "spine_02", "spine_03"]
## nome novo: [de onde sai, graus que a anca vira]. Positivo vira para a esquerda.
const LADOS := {
	"andar_esq": ["andar", 72.0], "andar_dir": ["andar", -72.0], "correr_esq": ["correr", 66.0], "correr_dir": ["correr", -66.0],
	"andar_b_esq": ["andar_b", -42.0], "andar_b_dir": ["andar_b", 42.0]}
## nome: para onde vai, no espaço do modelo.
const RAPIDOS := {"passo_f": Vector3(0, 0, 1), "passo_b": Vector3(0, 0, -1), "passo_esq": Vector3(1, 0, 0), "passo_dir": Vector3(-1, 0, 0)}
const DURA := 0.42
## instante, anca desce, anca avança, tronco inclina (graus), pé da frente [avanço, altura], pé de trás [avanço, altura]
const QUADROS: Array[Array] = [
	[0.00, 0.03, 0.00, 0.0, [0.00, 0.00], [0.00, 0.00]],
	[0.06, 0.09, 0.05, 15.0, [0.18, 0.09], [-0.26, 0.00]],
	[0.16, 0.05, 0.08, 12.0, [0.34, 0.09], [-0.42, 0.12]],
	[0.27, 0.15, 0.02, -7.0, [0.36, 0.00], [-0.14, 0.07]],
	[0.35, 0.09, 0.00, -3.0, [0.16, 0.00], [-0.03, 0.02]],
	[0.42, 0.04, 0.00, 0.0, [0.00, 0.00], [0.00, 0.00]]]


static func junta(l: AnimationLibrary, esq: Skeleton3D) -> void:
	for n: String in LADOS:
		if not l.has_animation(n):
			l.add_animation(n, _lado(l.get_animation(LADOS[n][0]), esq, deg_to_rad(float(LADOS[n][1]))))
	for n: String in RAPIDOS:
		if not l.has_animation(n):
			l.add_animation(n, _rapido(l.get_animation("guarda"), esq, RAPIDOS[n]))


static func _lado(de: Animation, esq: Skeleton3D, giro: float) -> Animation:
	var a: Animation = de.duplicate(true)
	var pai := _global(esq, esq.get_bone_parent(esq.find_bone("pelvis"))).basis.get_rotation_quaternion()
	var anca := de.find_track(NodePath(RAIZ + "pelvis"), Animation.TYPE_ROTATION_3D)
	var volta := pai.inverse() * Quaternion(Vector3.UP, giro) * pai
	for k in de.track_get_key_count(anca):
		a.track_set_key_value(anca, k, volta * (de.track_get_key_value(anca, k) as Quaternion))
	# o tronco desfaz a volta, um terço em cada vértebra, à volta da vertical
	for n in COLUNA:
		var t := de.find_track(NodePath(RAIZ + n), Animation.TYPE_ROTATION_3D)
		var tempos: Array[float] = []
		var trilho := t
		if t >= 0:
			for k in de.track_get_key_count(t):
				tempos.append(de.track_get_key_time(t, k))
		else: # o pacote deixou esta vértebra em repouso
			trilho = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(trilho, NodePath(RAIZ + n))
			for k in de.track_get_key_count(anca):
				tempos.append(de.track_get_key_time(anca, k))
		for k in tempos.size():
			var q := pai * _volta_de(de, esq, "pelvis", tempos[k])
			for m in COLUNA:
				if m == n:
					break
				q *= _volta_de(de, esq, m, tempos[k])
			var nova := q.inverse() * Quaternion(Vector3.UP, -giro / COLUNA.size()) * q * _volta_de(de, esq, n, tempos[k])
			if t >= 0:
				a.track_set_key_value(t, k, nova)
			else:
				a.rotation_track_insert_key(trilho, tempos[k], nova)
	return a


## A rotação de um osso num instante; em repouso, se a animação não lhe mexe.
static func _volta_de(de: Animation, esq: Skeleton3D, osso: String, quando: float) -> Quaternion:
	var t := de.find_track(NodePath(RAIZ + osso), Animation.TYPE_ROTATION_3D)
	return de.rotation_track_interpolate(t, quando) if t >= 0 else esq.get_bone_rest(esq.find_bone(osso)).basis.get_rotation_quaternion()


static func _rapido(base: Animation, esq: Skeleton3D, dir: Vector3) -> Animation:
	var a := Animation.new()
	a.length = DURA
	var trilhos := {} # osso -> trilho de rotação
	var n_anca := esq.find_bone("pelvis")
	var pose: Array[Transform3D] = []
	for i in esq.get_bone_count():
		var caminho := NodePath(RAIZ + esq.get_bone_name(i))
		var t := esq.get_bone_rest(i)
		var r := base.find_track(caminho, Animation.TYPE_ROTATION_3D)
		if r >= 0:
			t.basis = Basis(base.rotation_track_interpolate(r, 0.0))
			trilhos[i] = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(trilhos[i], caminho)
		if i == n_anca:
			t.origin = base.position_track_interpolate(base.find_track(caminho, Animation.TYPE_POSITION_3D), 0.0)
		pose.append(t)
	var sobe := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(sobe, NodePath(RAIZ + "pelvis"))
	var pernas: Array[Array] = []
	for l: String in ["l", "r"]:
		pernas.append([esq.find_bone("thigh_" + l), esq.find_bone("calf_" + l), esq.find_bone("foot_" + l)])
	# vai à frente o pé do lado para onde se vai; em linha reta, o que já estava adiantado
	var pes: Array[Vector3] = [_soma(esq, pose, pernas[0][2]).origin, _soma(esq, pose, pernas[1][2]).origin]
	var frente := 0 if pes[0].dot(dir) >= pes[1].dot(dir) else 1
	var eixo := Vector3.UP.cross(dir).normalized()
	var pai := _global(esq, esq.get_bone_parent(n_anca))
	for q: Array in QUADROS:
		var p: Array[Transform3D] = pose.duplicate()
		var g: Transform3D = pai * p[n_anca]
		g.origin += Vector3(0, -float(q[1]), 0) + dir * float(q[2])
		p[n_anca] = pai.affine_inverse() * g
		for m in COLUNA:
			var i := esq.find_bone(m)
			var acima := _soma(esq, p, esq.get_bone_parent(i)).basis.get_rotation_quaternion()
			p[i].basis = Basis(acima.inverse() * Quaternion(eixo, deg_to_rad(float(q[3]) / COLUNA.size())) * acima) * p[i].basis
		for l in 2:
			var d: Array = q[4] if l == frente else q[5]
			_perna(esq, p, pernas[l], pes[l] + dir * float(d[0]) + Vector3(0, float(d[1]), 0))
		for i: int in trilhos:
			a.rotation_track_insert_key(trilhos[i], q[0], p[i].basis.get_rotation_quaternion())
		a.position_track_insert_key(sobe, q[0], p[n_anca].origin)
	return a


## Dobra uma perna até o pé chegar a `alvo`, sem virar a planta.
static func _perna(esq: Skeleton3D, p: Array, o: Array, alvo: Vector3) -> void:
	var coxa := _soma(esq, p, o[0])
	var canela := _soma(esq, p, o[1])
	var pe := _soma(esq, p, o[2])
	var planta := pe.basis
	var l1 := coxa.origin.distance_to(canela.origin)
	var l2 := canela.origin.distance_to(pe.origin)
	var v := alvo - coxa.origin
	var d := clampf(v.length(), 0.15, l1 + l2 - 0.004)
	var para := v.normalized()
	var adiante := Vector3(0, 0, 1) - para * para.z # os joelhos dobram para a frente
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var joelho := coxa.origin + para * x + adiante.normalized() * sqrt(maxf(l1 * l1 - x * x, 0.0))
	coxa.basis = Basis(Quaternion((canela.origin - coxa.origin).normalized(), (joelho - coxa.origin).normalized())) * coxa.basis
	p[o[0]] = _soma(esq, p, esq.get_bone_parent(o[0])).affine_inverse() * coxa
	canela = _soma(esq, p, o[1])
	pe = _soma(esq, p, o[2])
	canela.basis = Basis(Quaternion((pe.origin - canela.origin).normalized(), (coxa.origin + para * d - canela.origin).normalized())) * canela.basis
	p[o[1]] = _soma(esq, p, o[0]).affine_inverse() * canela
	var fica := _soma(esq, p, o[1])
	p[o[2]] = Transform3D(fica.basis.inverse() * planta, (p[o[2]] as Transform3D).origin)


static func _soma(esq: Skeleton3D, p: Array, i: int) -> Transform3D:
	var t := Transform3D.IDENTITY
	while i >= 0:
		t = (p[i] as Transform3D) * t
		i = esq.get_bone_parent(i)
	return t


static func _global(esq: Skeleton3D, i: int) -> Transform3D:
	return esq.get_bone_global_rest(i) if i >= 0 else Transform3D.IDENTITY

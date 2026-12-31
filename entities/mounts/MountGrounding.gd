class_name MountGrounding
extends RefCounted
## Assenta as quatro patas no relevo: o tronco acompanha a encosta só em parte e cada perna dobra o que falta
## (IK de dois ossos por cima da animação). Corre depois de `BichoVivo.anima()`.

## Osso de cima, joelho e boleto de cada perna: mão esquerda, mão direita, pé esquerdo, pé direito.
const PERNAS := [["f2E", "f3E", "f4E"], ["f2D", "f3D", "f4D"], ["t2E", "t3E", "t4E"], ["t2D", "t3D", "t4D"]]
## Quanto do declive passa para o tronco: ao comprido e de lado.
const AO_COMPRIDO := 0.74
const DE_LADO := 0.34
const MAXIMO := 0.42
const LONGE := 40.0

## Declive debaixo do corpo (rad): a subir em frente é positivo; à direita mais alto é positivo.
var sobe := 0.0
var lado := 0.0
## Quanto o corpo desceu para a pata mais funda chegar ao chão.
var desce := 0.0
## 0 no ar, 1 no chão.
var peso := 1.0

var _i: Array[PackedInt32Array] = []
var _repouso: PackedFloat32Array = []
var _d: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]


func prepara(e: Skeleton3D) -> void:
	for p: Array in PERNAS:
		var l: PackedInt32Array = [e.find_bone(p[0]), e.find_bone(p[1]), e.find_bone(p[2])]
		_i.append(l)
		_repouso.append(e.get_bone_global_rest(l[2]).origin.y)


## Lê o declive debaixo das patas. `chao`: func(x, z) -> float.
func le(delta: float, p: Vector3, f: Vector3, chao: Callable) -> void:
	var x := Vector3(-f.z, 0, f.x) # a direita de quem olha em frente
	var fr: float = chao.call(p.x + f.x * 0.85, p.z + f.z * 0.85)
	var tr: float = chao.call(p.x - f.x * 0.75, p.z - f.z * 0.75)
	var di: float = chao.call(p.x + x.x * 0.4, p.z + x.z * 0.4)
	var es: float = chao.call(p.x - x.x * 0.4, p.z - x.z * 0.4)
	var k := 1.0 - exp(-10.0 * delta)
	sobe = lerpf(sobe, atan(clampf((fr - tr) / 1.6, -0.9, 0.9)), k)
	lado = lerpf(lado, atan(clampf((di - es) / 0.8, -0.7, 0.7)), k)


## Dobra as pernas. `no_ar`: solta-as devagar.
func assenta(delta: float, corpo: BichoVivo, chao: Callable, no_ar: bool, longe: float) -> void:
	peso = move_toward(peso, 0.0 if no_ar or longe > LONGE else 1.0, delta * (9.0 if no_ar else 5.0))
	if peso < 0.01:
		desce = lerpf(desce, 0.0, 1.0 - exp(-8.0 * delta))
		return
	var e := corpo.esqueleto
	var t := e.global_transform
	var fundo := 0.0
	var falta: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
	for n in 4:
		var l := e.get_bone_global_pose(_i[n][2]).origin
		var g := t * l
		var y: float = chao.call(g.x, g.z)
		# altura a que a animação leva o casco, contada do chão verdadeiro
		falta[n] = clampf(y + l.y - (g.y + desce), -MAXIMO, MAXIMO)
		fundo = minf(fundo, falta[n])
	desce = lerpf(desce, -fundo, 1.0 - exp(-12.0 * delta))
	var inv := t.basis.inverse()
	var k := 1.0 - exp(-20.0 * delta)
	for n in 4:
		_d[n] = lerpf(_d[n], falta[n] + desce, k)
		if absf(_d[n]) > 0.006:
			_dobra(e, _i[n], inv * Vector3(0, _d[n] * peso, 0))


## Leva o boleto a `mais` do sítio onde estava, sem mudar o lado para que o joelho dobra nem a pose do casco.
static func _dobra(e: Skeleton3D, l: PackedInt32Array, mais: Vector3) -> void:
	var ga := e.get_bone_global_pose(l[0])
	var gb := e.get_bone_global_pose(l[1])
	var gc := e.get_bone_global_pose(l[2])
	var a := ga.origin
	var b := gb.origin
	var c := gc.origin
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var ate := c + mais - a
	var longe := clampf(ate.length(), absf(ab - bc) + 0.02, (ab + bc) * 0.998)
	var u := ate.normalized()
	var velho := (c - a).normalized()
	var polo := (b - a) - velho * (b - a).dot(velho)
	if polo.length() < 0.004: # perna esticada: dobra para a frente nas mãos, para trás nos pés
		polo = Vector3(0, 0, 1.0 if e.get_bone_name(l[0]).begins_with("f") else -1.0)
	polo = (polo - u * polo.dot(u)).normalized()
	var cosseno := clampf((ab * ab + longe * longe - bc * bc) / (2.0 * ab * longe), -1.0, 1.0)
	var joelho := a + u * ab * cosseno + polo * ab * sqrt(1.0 - cosseno * cosseno)
	var fim := a + u * longe
	CavaleiroPose.poe_osso(e, l[0], Basis(Quaternion((b - a).normalized(), (joelho - a).normalized())) * ga.basis)
	CavaleiroPose.poe_osso(e, l[1], Basis(Quaternion((c - b).normalized(), (fim - joelho).normalized())) * gb.basis)
	CavaleiroPose.poe_osso(e, l[2], gc.basis)

class_name MountInertia
extends RefCounted
## A física do corpo, só contas: quanto acelera, que curva aguenta, quanto escorrega e quanto se inclina.
## Não conhece nós nem terreno; recebe o que lhe pedem e o piso, e diz a velocidade a dar ao corpo. Prova-se sem abrir o jogo.

const G := 9.8

var d: MountData
## Velocidade em frente (m/s), volta (rad/s) e rumo (rad).
var v := 0.0
var w := 0.0
var rumo := 0.0
## Velocidade no chão: segue o rumo com atraso, por isso a garupa sai um pouco nas curvas.
var plana := Vector3.ZERO
var derrapa := false
## Aderência e andamento do piso, já amaciados.
var piso := Vector2.ONE
## Peso a mais do arreio: multiplica a massa.
var carga := 1.0
## Inclinação para dentro da curva, focinho acima ou abaixo por arrancar e travar, e quanto a garupa cede (m).
var tomba := 0.0
var arfa := 0.0
var cede := 0.0
## Aceleração em frente deste quadro, para quem vai em cima se segurar.
var puxa := 0.0

var _tomba_v := 0.0
var _arfa_v := 0.0
var _cede_v := 0.0


func _init(dados: MountData) -> void:
	d = dados


func frente() -> Vector3:
	return Vector3(-sin(rumo), 0, -cos(rumo))


func para() -> void:
	v = 0.0
	w = 0.0
	plana = Vector3.ZERO
	derrapa = false
	puxa = 0.0


func massa() -> float:
	return d.massa * carga


## Volta mais apertada que aguenta a esta velocidade, em rad/s.
func volta_max(vel := v) -> float:
	return minf(d.volta_max, d.agarra * piso.x / maxf(vel, 0.1) / lerpf(1.0, massa(), 0.35))


## Raio da curva mais apertada a esta velocidade, em metros.
func raio_min(vel := v) -> float:
	return vel / maxf(volta_max(vel), 0.01)


## Metros até parar, com a rédea puxada.
func para_em(vel := v) -> float:
	return vel * vel * massa() / (2.0 * d.trava * lerpf(0.6, 1.0, piso.x))


## Velocidade: `quer` m/s. `esporas` dá o arranque; `redea` trava; `solto`, ninguém pede nada.
func anda(delta: float, quer: float, esporas: bool, redea: bool, solto: bool) -> void:
	var antes := v
	var m := massa()
	var a := 0.0
	if derrapa:
		a = -d.derrapa * lerpf(0.55, 1.0, piso.x) / lerpf(1.0, m, 0.5)
	elif quer > v:
		a = minf((quer - v) / delta, (d.arranca * (1.0 - 0.74 * clampf(v / d.galope, 0.0, 1.0)) + (d.esporas if esporas else 0.0)) / m)
	else:
		a = -minf((v - quer) / delta, (d.trava if redea else d.solta + v * 0.12 if solto else 3.8) / m)
	# no limite da curva as patas raspam e perde-se pressa
	var uso := absf(w) * v / maxf(d.agarra * piso.x, 0.1)
	if v > 4.0 and uso > 0.7:
		a -= d.raspa * (uso - 0.7) / 0.3
	v = maxf(v + a * delta, 0.0)
	puxa = lerpf(puxa, (v - antes) / delta, 1.0 - exp(-9.0 * delta))


## Volta: `dif` é o ângulo até onde querem ir; `mais`, o que o bicho acrescenta por vontade dele (rad/s).
func vira(delta: float, dif: float, mais: float, solto: bool, no_ar: bool) -> void:
	var k := clampf(v / d.galope, 0.0, 1.0)
	var m := lerpf(1.0, massa(), 0.6)
	var acel := lerpf(d.entra_curva.x, d.entra_curva.y, sqrt(k)) / m
	var teto := volta_max() * (0.55 if derrapa else 0.35 if no_ar else 1.0)
	# para não passar do rumo: a volta que ainda se consegue travar a tempo
	var quer := 0.0 if solto else signf(dif) * minf(absf(dif) * (5.0 if v < 2.0 else 3.6), sqrt(1.7 * acel * absf(dif)))
	quer = clampf(quer + mais, -teto, teto)
	if solto and v < 0.3:
		quer = 0.0
	var trava := 1.7 if absf(quer) < absf(w) or signf(quer) != signf(w) else 1.0
	w = move_toward(w, quer, acel * trava * delta)
	rumo = wrapf(rumo + w * delta, -PI, PI)


## A massa segue em frente um instante antes de obedecer ao rumo novo.
func leva(delta: float, no_ar: bool) -> Vector3:
	var r := 2.4 if no_ar else 3.0 * piso.x if derrapa else 9.5 * piso.x * piso.x
	plana = plana.lerp(frente() * v, 1.0 - exp(-r * delta))
	return plana


## Quanto o corpo escorrega de lado em relação ao rumo (rad).
func deslize() -> float:
	return angle_difference(atan2(-plana.x, -plana.z), rumo) if plana.length() > 1.0 else 0.0


## As três molas da imagem: inclinar na curva, arfar a arrancar e a travar, ceder nas pancadas do chão.
func molas(delta: float, no_ar: bool) -> void:
	var passos := ceili(delta / 0.012)
	var dt := delta / passos
	var quer := clampf(atan(w * v / G) * d.tomba, -d.tomba_max, d.tomba_max) if not no_ar else 0.0
	var arf := clampf(puxa * 0.011, -0.15, 0.10) if not no_ar else 0.0
	for i in passos:
		_tomba_v += ((quer - tomba) * d.mola.x - _tomba_v * d.mola.y) * dt
		tomba += _tomba_v * dt
		_arfa_v += ((arf - arfa) * 62.0 - _arfa_v * 9.0) * dt
		arfa += _arfa_v * dt
		_cede_v += (-cede * d.suspensao.x - _cede_v * d.suspensao.y) * dt
		cede = clampf(cede + _cede_v * dt, -0.24, 0.08)


## Pancada de baixo para cima (pousar, um degrau) ou no focinho (tropeçar).
func leva_pancada(baixo: float, focinho := 0.0) -> void:
	_cede_v -= baixo
	_arfa_v -= focinho

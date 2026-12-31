class_name Passada
extends RefCounted
## Como um corpo assenta no terreno: limites de encosta, quanto se prende ao chão e quanto custa a ladeira.
## Só contas, sem nós: serve ao herói, aos inimigos e às montadas, e prova-se sem abrir o jogo.

## Ângulo máximo que cada um sobe, em graus.
const HEROI := 52.0
const HEROI_MARGEM := 70.0 # junto à água, para sair dela
const HEROI_NADO := 75.0
const INIMIGO := 58.0
const MONTADA := 50.0

## Comprimento de prender ao chão, parado e no máximo, em metros.
const PRENDE := 0.40
const PRENDE_MAX := 0.85
## Degrau que se sobe sem saltar.
const DEGRAU := 0.42

## Encosta (graus) até onde não se nota diferença.
const PLANO := 8.0
const SOBE_MENOS := 0.42 # na encosta máxima, a subir
const DESCE_MAIS := 0.10 # a favor da encosta suave
const DESCE_TRAVA := 0.22 # a descer a pique, trava-se


## Fator de velocidade para quem anda em `rumo` num chão com esta `normal`. 1 no plano.
static func ladeira(normal: Vector3, rumo: Vector3, maximo := HEROI) -> float:
	var plana := Vector3(rumo.x, 0, rumo.z)
	if plana.length_squared() < 0.0001 or normal.y > 0.9999 or normal.y < 0.05:
		return 1.0
	plana = plana.normalized()
	# inclinação no sentido em que se anda: positiva a subir
	var graus := rad_to_deg(atan2(-(normal.x * plana.x + normal.z * plana.z), normal.y))
	if graus > PLANO:
		return 1.0 - SOBE_MENOS * smoothstep(PLANO, maximo, graus)
	if graus < -PLANO:
		return 1.0 + DESCE_MAIS * smoothstep(PLANO, 20.0, -graus) - (DESCE_MAIS + DESCE_TRAVA) * smoothstep(26.0, maximo, -graus)
	return 1.0


## Quanto prender ao chão: a correr por cima de uma lomba, o chão foge mais por passo.
static func prende(v: float, delta: float, maximo := HEROI) -> float:
	return clampf(PRENDE + v * delta * tan(deg_to_rad(minf(maximo, 60.0))) * 1.5, PRENDE, PRENDE_MAX)


## Altura do degrau à frente que `c` consegue subir andando em `dir`, ou 0. Não mexe no corpo.
static func degrau(c: CharacterBody3D, dir: Vector3, alto := DEGRAU) -> float:
	var frente := dir * 0.32
	if not c.test_move(c.global_transform, frente):
		return 0.0
	for k in 3:
		var h := alto * (k + 1) / 3.0
		if c.test_move(c.global_transform, Vector3(0, h, 0)):
			return 0.0
		var la := c.global_transform.translated(Vector3(0, h, 0))
		if c.test_move(la, frente):
			continue
		# só conta se em cima houver chão onde se fique de pé
		var toque := KinematicCollision3D.new()
		if c.test_move(la.translated(frente), Vector3(0, -h - 0.05, 0), toque) and toque.get_normal().y > cos(c.floor_max_angle):
			return h + toque.get_travel().y + 0.01
		return 0.0
	return 0.0

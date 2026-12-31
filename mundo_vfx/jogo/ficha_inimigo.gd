class_name FichaInimigo
extends Resource
## Números de uma espécie. Cada .tres em dados/inimigos é um inimigo; mude aqui sem tocar no código.

@export var quem := "carnical"
@export var nome := "Carniçal"
@export var vida := 60.0
@export var dano := 12.0
@export var velocidade := 3.6
@export var andar := 1.1
@export var vista := 17.0
## SUPERSEDED por EnemyArchetype.preferred_distance; só o teste antigo (mundo_vfx/jogo/inimigo.gd) o lê.
@export var alcance := 1.9
@export var raio := 0.38
@export var altura := 1.75
## Golpe acumulado que o faz cambalear.
@export var firmeza := 18.0
## SUPERSEDED por EnemyArchetype.pause_sec.
@export var espera := Vector2(0.9, 2.0)
@export var chefe := false
@export var flutua := false
## Bicho de quatro patas ou de asas, com esqueleto próprio (ver FiguraFera). Vazio = figura de gente.
@export var fera := ""
## Som e faísca ao levar: carne, metal ou alma.
@export_enum("carne", "metal", "alma") var materia := "carne"
@export var xp := 12
## Trocas de animação da marcha.
@export var trocas := {}
## O jeito de lutar e os golpes, em res://data/movesets/.
@export var arquetipo: EnemyArchetype
## SUPERSEDED por EnemyArchetype.patterns; só o teste antigo os lê. Cada golpe: a (clipe), ritmo, bate (segundos do clipe), alc, arco (graus), passo (m), forca, fim (s)
@export var golpes: Array[Dictionary] = []

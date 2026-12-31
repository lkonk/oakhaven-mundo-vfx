class_name MountData
extends Resource
## Tudo o que distingue uma montaria: andamentos, peso, curva, salto, chamada. Um `.tres` por bicho em data/montarias/.
## Nenhum destes números está escrito no código que os usa.

const PASTA := "res://data/montarias/%s.tres"

@export var id: StringName = &"cavalo"
@export var nome := "o cavalo"

@export_group("Andamentos (m/s)")
@export var passo := 1.9
@export var trote := 4.6
@export var canter := 8.6
@export var galope := 14.2

@export_group("Peso")
## 1 é um cavalo com sela. Mais massa: demora mais a arrancar, a travar e a virar.
@export_range(0.5, 2.0) var massa := 1.0
## Força das pernas, em m/s² à partida; perde-se à medida que corre.
@export var arranca := 6.8
@export var esporas := 4.6
## A rédea puxada; a derrapagem; e o que trava sozinho, de rédea solta.
@export var trava := 11.0
@export var derrapa := 13.5
@export var solta := 1.7
@export var perde_brio := 0.035

@export_group("Curva")
## Aderência lateral, em m/s². O raio mínimo da curva é v² a dividir por isto.
@export var agarra := 13.0
## Volta mais depressa possível, quase parado (rad/s).
@export var volta_max := 4.2
## Quão depressa o corpo entra na curva, parado e a galope (rad/s²).
@export var entra_curva := Vector2(16.0, 4.2)
## Velocidade que perde ao curvar no limite (m/s²).
@export var raspa := 2.6

@export_group("Inclinação")
## Parte da inclinação que a física pediria, e o máximo (rad).
@export_range(0.0, 1.0) var tomba := 0.46
@export var tomba_max := 0.40
## Mola da inclinação e da suspensão: rigidez e travão.
@export var mola := Vector2(70.0, 11.0)
@export var suspensao := Vector2(150.0, 13.0)

@export_group("Salto")
@export var salto := 8.6
@export var salto_2 := 7.4

@export_group("Terreno")
## Terra -> (aderência, andamento). O que não está aqui vale 1.
@export var pisos := {
	"estrada": Vector2(1.08, 1.03), "ponte": Vector2(0.92, 1.0), "agua": Vector2(0.55, 0.5),
	"m_neve": Vector2(0.64, 0.92), "geada": Vector2(0.62, 0.92), "ossario": Vector2(0.72, 0.93), "arcos": Vector2(0.80, 0.96),
	"breu": Vector2(0.84, 0.97), "bruma": Vector2(0.80, 0.95), "m_brasa": Vector2(0.80, 0.97), "penedia": Vector2(0.94, 0.98),
	"marca": Vector2(0.66, 0.92), "paul": Vector2(0.84, 0.95), "costa": Vector2(0.86, 0.97), "cinza": Vector2(0.86, 0.98),
	"laminas": Vector2(0.92, 0.97), "pontes": Vector2(0.94, 0.98)}
@export var chuva := 0.80
## Salto de altura no chão, em metros, que o faz tropeçar a correr.
@export var tropeca := 0.42

@export_group("Chamada")
## A que distâncias pode nascer fora da imagem, da melhor para a pior.
@export var nasce: Array[float] = [36.0, 30.0, 24.0, 18.0]
@export var chega_v := 13.0
## Segundos a correr ao lado de quem corre, à espera que monte.
@export var ao_lado := 7.0


static func de(q: String) -> MountData:
	return load(PASTA % q)

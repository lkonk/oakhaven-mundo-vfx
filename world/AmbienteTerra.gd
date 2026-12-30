class_name AmbienteTerra
extends Resource
## O que cada terra faz ao ar: multiplica ou soma por cima da hora do dia (AmbienteHora).
## A terra neutra é a cidade: tudo a 1. Duplique um .tres para afinar outra.

@export var nome := "Cidade"
@export_group("Luz")
@export var luz := Color.WHITE
@export_range(0.0, 2.0) var energia_luz := 1.0
@export var ambiente := Color.WHITE
@export_range(0.0, 2.0) var energia_ambiente := 1.0
@export_group("Ar")
@export var nevoa := Color.WHITE
@export_range(0.0, 3.0) var densidade := 1.0
## Névoa rasteira, só abaixo da cota da água.
@export_range(0.0, 4.0) var baixa := 1.0
@export var ceu := Color.WHITE
@export_range(-0.5, 0.5) var nuvens := 0.0
@export_range(0.0, 2.0) var vento := 1.0
@export_group("Cor")
@export_range(0.0, 2.0) var saturacao := 1.0
@export_range(0.5, 1.5) var contraste := 1.0
@export_group("O que anda no ar")
@export var po := Color(0.75, 0.70, 0.62)
@export_range(0.0, 1.0) var po_quanto := 0.2
@export_range(0.2, 4.0) var po_tamanho := 1.0
@export_range(0.0, 3.0) var po_queda := 0.05

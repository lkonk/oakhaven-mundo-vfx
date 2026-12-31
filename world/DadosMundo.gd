class_name DadosMundo
extends Resource
## O mundo de 4 x 4 km já calculado: relevo, estradas, flora, caixas de colisão e tabelas.
## Feito por ferramentas/mapa/ e gravado por ferramentas/mundo/grava_mapa.gd; não se edita à mão.

@export var alt := PackedFloat32Array() ## altura de cada nó, de 4 em 4 metros
@export var via := PackedByteArray() ## distância à estrada, em decímetros
@export var bio := PackedByteArray() ## terra de cada nó (índice em `mundo.nomes`)
@export var flora := PackedByteArray() ## 12 bytes por planta ou pedra, por casas de 64 m
@export var flora_em := PackedInt32Array()
@export var caixas := PackedFloat32Array() ## x0 x1 y0 y1 z0 z1 câmara, por casas de 32 m
@export var caixas_em := PackedInt32Array()
@export var pecas: Array = [] ## construções: nome, origem, alcance, caixa
@export var rios: Array = []
@export var mundo := {} ## lugares, estradas, pontes, luzes, regiões

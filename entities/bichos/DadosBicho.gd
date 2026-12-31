class_name DadosBicho
extends Resource
## Um bicho com esqueleto próprio: malhas, ossos e movimentos já medidos. Feito por ferramentas/web/assa_bichos.gd.

## Uma malha por fato (sem arreio, com barda…).
@export var malhas: Array[ArrayMesh] = []
@export var nomes: PackedStringArray = []
@export var pais: PackedInt32Array = []
@export var posicoes: PackedVector3Array = []
## nome -> {dur, gira, n, v?, pos: PackedVector3Array (só a raiz), rot: Array[Quaternion] (n x ossos)}
@export var clipes := {}
@export var assento := Vector3.ZERO
@export var olhos: Array = []
@export var cor_olho := Color.BLACK
@export var cabeca := 0

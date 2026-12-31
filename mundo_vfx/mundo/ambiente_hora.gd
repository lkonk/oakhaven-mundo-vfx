class_name AmbienteHora
extends Resource
## Uma hora do dia: céu, luz, névoa e ambiente. Duplique um .tres para criar outra.

@export var nome := "Dia"
@export_group("Astro")
@export var direcao_graus := Vector2(-38.0, -145.0)
@export var luz := Color(1.0, 0.95, 0.85)
@export_range(0.0, 4.0) var energia_luz := 1.2
@export var cor_astro := Color(1.0, 0.95, 0.85)
@export_range(0.0, 2.0) var brilho_astro := 1.4
@export_range(0.01, 0.2) var raio_astro := 0.03
@export_group("Céu")
@export var topo := Color(0.2, 0.32, 0.5)
## A cor do céu a meia altura (só no céu pintado).
@export var meio := Color(0.4, 0.5, 0.6)
@export var horizonte := Color(0.6, 0.65, 0.68)
@export var nuvem := Color(0.4, 0.43, 0.48)
@export var nuvem_luz := Color(0.9, 0.88, 0.84)
@export_range(0.0, 1.0) var nuvens := 0.5
@export_range(0.0, 1.0) var estrelas := 0.0
@export_group("Ar")
@export var ambiente := Color(0.45, 0.5, 0.6)
@export_range(0.0, 5.0) var energia_ambiente := 0.7
@export var nevoa := Color(0.55, 0.6, 0.65)
@export_range(0.0, 0.03, 0.0005) var densidade_nevoa := 0.005
@export_range(0.0, 1.0) var nevoa_baixa := 0.3
## Ar em camadas (mundo grande): a quantos metros se perde quase dois terços da cor.
@export_range(100.0, 4000.0) var alcance_ar := 1200.0
## Névoa rente ao chão, por metro. Enche covas e pousa na água.
@export_range(0.0, 0.03, 0.0005) var camada := 0.002
@export_range(0.5, 20.0) var camada_alta := 5.0
## Bancos de névoa soltos, de 0 a 1.
@export_range(0.0, 1.0) var bancos := 0.2
## Clarão do astro no ar, e raios de luz entre as copas.
@export_range(0.0, 2.0) var clarao := 0.4
@export_range(0.0, 2.0) var fachos := 0.5
@export_range(0.0, 3.0) var vento := 1.0
@export_range(0.0, 3.0) var fogos := 0.6
@export_group("Acabamento")
## Luz fria por trás das figuras, para se lerem no escuro.
@export_range(0.0, 3.0) var contraluz := 0.0
@export var cor_contraluz := Color(0.55, 0.68, 0.95)
@export_range(0.2, 3.0) var exposicao := 1.0
## Cor em dois tons: para onde puxam as sombras e para onde puxam os claros. Cinza médio não mexe.
@export var tom_sombra := Color(0.42, 0.48, 0.66)
@export var tom_claro := Color(0.58, 0.51, 0.40)
@export_range(0.0, 1.0) var tom_forca := 0.5
## Quanto brilham as janelas: 0 de dia, 1 noite fechada.
@export_range(0.0, 1.0) var janelas := 0.0

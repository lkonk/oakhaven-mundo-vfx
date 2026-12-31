class_name MeleeCombatData
extends Resource
## Todos os números do corpo a corpo: esquivas, rally, aparo, execução e janelas de corte.
## O ficheiro que o jogo lê é `data/combate_corpo.tres`: abre-se no Inspetor e afina-se sem tocar em código.

@export_group("Quickstep (com a mira presa)")
## Segundos que dura o passo.
@export_range(0.2, 0.8, 0.01) var passo_dura := 0.42
## Segundos intocável, a contar do primeiro quadro.
@export_range(0.0, 0.6, 0.01) var passo_iframes := 0.28
## Velocidade à saída e à chegada, em m/s.
@export var passo_velocidade := Vector2(12.5, 2.6)
## Parte do fôlego do rolamento que o passo gasta.
@export_range(0.1, 1.0, 0.01) var passo_custo := 0.62
## A partir desta parte do passo já se pode atacar, aparar ou dar outro passo.
@export_range(0.2, 1.0, 0.01) var passo_corta := 0.58

@export_group("Rolamento (sem mira)")
@export_range(0.4, 1.2, 0.01) var rola_dura := 0.74
@export_range(0.0, 0.8, 0.01) var rola_iframes := 0.42
@export var rola_velocidade := Vector2(8.6, 3.2)
@export_range(0.2, 1.0, 0.01) var rola_corta := 0.72
## Fôlego gasto, se a arma não disser outro.
@export var rola_custo := 18.0

@export_group("Andar com a mira presa")
## Quanto se perde de velocidade de lado e para trás.
@export_range(0.3, 1.0, 0.01) var lado_ritmo := 0.80
@export_range(0.3, 1.0, 0.01) var tras_ritmo := 0.62

@export_group("Golpe")
## Segundos (da animação) entre a pancada e o primeiro corte da recuperação.
@export_range(0.0, 0.4, 0.01) var corta_golpe := 0.13
## A esquiva e o aparo cortam um pouco antes dos outros.
@export_range(0.0, 0.4, 0.01) var corta_esquiva := 0.08
## Segundos que a HitBox fica aberta a partir da pancada.
@export_range(0.0, 0.3, 0.01) var hitbox_aberta := 0.09
@export_range(0.0, 0.3, 0.01) var hitbox_inimigo := 0.05

@export_group("Rally")
## Parte do dano levado que ainda se pode recuperar.
@export_range(0.0, 1.0, 0.01) var rally_parte := 0.62
@export_range(0.0, 1.0, 0.01) var rally_guarda := 1.0
## Segundos em que fica inteiro, e segundos que leva a esvaziar depois.
@export_range(0.0, 6.0, 0.05) var rally_segura := 1.3
@export_range(0.1, 6.0, 0.05) var rally_esvazia := 1.7
## Vida recuperada por ponto de dano dado.
@export_range(0.0, 2.0, 0.01) var rally_por_dano := 0.42

@export_group("Aparo")
## Segundos do aparo perfeito, a contar de erguer a arma.
@export_range(0.03, 0.4, 0.01) var perfeito := 0.14
## Segundos que o aparo normal dura para lá da janela do ofício.
@export_range(0.0, 0.4, 0.01) var normal_mais := 0.08
## Erguer outra vez antes disto encolhe as janelas para metade: não vale martelar o botão.
@export_range(0.0, 1.5, 0.01) var martela := 0.45
## O que o aparo normal gasta: aprumo fixo, aprumo por ponto de dano e fôlego.
@export var normal_aprumo := 8.0
@export var normal_por_dano := 0.35
@export var normal_folego := 9.0
@export var normal_abala := 14.0
@export_range(0.0, 0.14, 0.005) var pausa_normal := 0.05
@export_range(0.0, 0.14, 0.005) var pausa_perfeito := 0.13

@export_group("Execução")
## Segundos em que o inimigo fica de guarda partida.
@export_range(0.5, 5.0, 0.05) var exposto := 2.4
@export_range(0.5, 5.0, 0.05) var exposto_chefe := 1.9
## Distância, em metros para lá do corpo dele, a que se pode executar.
@export var execucao_alcance := 2.7
## Vezes o primeiro golpe da série (o inimigo aberto ainda leva mais 80%).
@export var execucao_dano := 3.2
@export var execucao_dano_chefe := 2.5
@export var execucao_fulgor := 0.5

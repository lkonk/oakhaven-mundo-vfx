class_name CameraScaleData
extends Resource
## Os números da câmera que respira com a velocidade e com o tamanho do que está à frente.
## Afina-se em data/camara_escala.tres; quem os usa é EscalaCamara.

@export_group("A cavalo")
## Metros a mais em relação à câmera a pé: parado e a galope.
@export var recuo_parado := 1.7
@export var recuo_galope := 3.7
## Altura do ponto que se segue, por cima do chão, parado e a galope.
@export var altura := Vector2(2.25, 2.0)
## Campo de vista a mais, em graus, a galope.
@export var campo_galope := 12.0
## Metros que a vista se adianta ao cavalo a galope, e quanto se chega para dentro da curva.
@export var adianta := 1.5
@export var dentro := 1.6
## Quanto a imagem se deita com o cavalo na curva, em radianos por radiano. Pouco: enjoa.
@export_range(0.0, 0.4) var rolo := 0.09
## Rapidez com que a câmera acompanha: parado e a arrancar. Menos é mais solta.
@export var segue := Vector2(13.0, 7.5)
@export_group("A pé")
@export var campo_corrida := 7.0
@export_group("Coisas gigantes")
## A partir de que altura, em metros, uma construção ou criatura conta como gigante.
@export var alto_min := 20.0
## Mais larga do que isto é muralha ou serra, não é uma figura para enquadrar.
@export var raio_max := 70.0
## Tamanho no olhar (altura / distância) em que a câmera começa a recuar e em que já recuou tudo.
@export var tamanho := Vector2(0.85, 1.80)
## Metros, graus e inclinação para cima no máximo.
@export var recuo_gigante := 5.0
@export var campo_gigante := 9.0
@export var ergue := 0.30
## A pé recua menos: o combate precisa do herói grande.
@export_range(0.0, 1.0) var a_pe := 0.6
## Em luta com alguém deste tamanho para cima, em metros, a câmera também se afasta.
@export var chefe_min := 2.4
@export var recuo_chefe := 1.1
@export_group("Ritmo")
## Rapidez com que a escala entra e sai, em 1/s. Lenta: sente-se, não se vê.
@export var entra := 1.1
@export var sai := 0.7

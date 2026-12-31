extends SceneTree
## Corre o fiscal do mundo inteiro e escreve em `world/dados/alicerces.res` o que falta: embasamentos, corpos e tapa-frestas.
## Uso: godot --headless --path . -s ferramentas/mundo/alicerces.gd -- [PARTE PARTES] | junta PARTES
## Em partes corre em paralelo; `junta` cose os pedaços (user://alicerces_N.res) no ficheiro final.

func _init() -> void:
	_corre.call_deferred()


func _corre() -> void:
	(load("res://ferramentas/mundo/alicerces_obra.gd") as GDScript).new().corre(root)
	quit()

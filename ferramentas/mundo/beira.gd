extends SceneTree
## Escolhe o sítio de cada peça da beira da estrada e escreve `world/dados/beira.res`.
## Uso: godot --headless --path . -s ferramentas/mundo/beira.gd
## Os números estão em `data/densidade.json`, em "corredor". Correr depois de mudar estradas, construções ou essas contas.

func _init() -> void:
	(load("res://ferramentas/mundo/beira_obra.gd") as GDScript).new().corre()
	quit()

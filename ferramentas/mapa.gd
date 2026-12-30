extends SceneTree
## Mede o mundo para desenhar o mapa. Depois de mexer no terreno, nas estradas ou nos lugares:
##   godot --headless --path . -s ferramentas/mapa.gd && python3 ferramentas/mapa.py
## Escreve em user://mapa: alturas, estradas, terras e onde estão as casas.

const N := 512


func _init() -> void:
	var m = load("res://world/TerrainGenerator.gd").new(load("res://data/mundo_calcada.tres"))
	var l = load("res://world/regions/lugares.gd").new()
	l.marca(m)
	DirAccess.make_dir_recursive_absolute("user://mapa")
	var f := FileAccess.open("user://mapa/chao.bin", FileAccess.WRITE)
	for j in N:
		for i in N:
			var x := (i + 0.5) / N * 1024.0 - 512.0
			var z := (j + 0.5) / N * 1024.0 - 512.0
			var t: PackedFloat32Array = m.terra(x, z)
			for v: float in [m.altura(x, z), m.estrada(x, z), t[0], t[1], t[2], t[3]]:
				f.store_float(v)
	f.close()
	var o := FileAccess.open("user://mapa/obras.json", FileAccess.WRITE)
	o.store_string(JSON.stringify(l.obras.map(func(q): return [q.m, q.x, q.z, q.g])))
	o.close()
	print(ProjectSettings.globalize_path("user://mapa"))
	quit()

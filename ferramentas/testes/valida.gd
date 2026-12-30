extends SceneTree
## Corre o SceneValidator no jogo montado. Sem nomes, corre todas as provas; "beiras" e "camara" repetem-se
## em vários sítios do mapa.
##   godot --headless --path . --fixed-fps 60 -s ferramentas/testes/valida.gd [-- assentes colados ...]
## Sai com 0 se tudo passou, 1 se houver algum problema.

const SITIOS: Array[Vector3] = [Vector3(-370, 0, -100), Vector3(-30, 0, -380), Vector3(300, 0, -320), Vector3(0, 0, 250)]


func _initialize() -> void:
	_corre.call_deferred()


func _corre() -> void:
	await process_frame
	# um script passado por -s compila antes dos autoloads: aqui nada se chama pelo nome da classe
	var provador: GDScript = load("res://core/SceneValidator.gd")
	var j: Node = load("res://principal.tscn").instantiate()
	root.add_child(j)
	while not j.pronto:
		await process_frame
	var quais := OS.get_cmdline_user_args()
	if quais.is_empty():
		quais = PackedStringArray(provador.PROVAS)
	var maus := 0
	if "camara" in quais or "beiras" in quais:
		j.painel._ensaio("mecia") # no ensaio nada se grava
		while not j.a_correr:
			await process_frame
	for prova in quais:
		var t := Time.get_ticks_msec()
		var l: PackedStringArray = provador.prova(prova, j)
		if prova in ["camara", "beiras"]:
			for s in SITIOS:
				await j.muda_para(s, 0.0)
				for i in 4:
					await physics_frame
				l.append_array(provador.prova(prova, j))
		maus += l.size()
		print("%s %s: %d (%d ms)" % ["ok   " if l.is_empty() else "FALHA", prova, l.size(), Time.get_ticks_msec() - t])
		for q in l.slice(0, 25):
			print("        ", q)
	print("PROBLEMAS: ", maus)
	quit(0 if maus == 0 else 1)

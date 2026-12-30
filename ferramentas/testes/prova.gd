extends SceneTree
## Corre uma cena de teste com o jogo inteiro: godot --headless --fixed-fps 30 -s ferramentas/testes/prova.gd -- CENA [argumentos]
## As cenas estão em ferramentas/testes/cenas/. Com imagem (sem --headless) as fotos vão para a pasta PASTA, ou user://fotos.
var j; var pasta := "user://fotos"; var t0 := 0
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if OS.get_environment("PASTA") != "":
		pasta = OS.get_environment("PASTA")
	desenha = OS.get_environment("PINTA") != ""
	DirAccess.make_dir_recursive_absolute(pasta)
	_vai.call_deferred(a[0] if a.size() else "nucleo")
var desenha := true
func pinta(sim: bool) -> void:
	if not desenha: RenderingServer.render_loop_enabled = sim
const PADRAO := {"noites": ["2", "brites"], "chefes": ["brites"], "poderes": ["todos"], "semana": ["nova", "2"], "trambolhoes": ["1"], "estradas": ["0"]}
const PARTIDA := "user://save_campaign.json"
var cena := ""
## Como as cenas esperam: vazio, cena, argumentos.
func args() -> PackedStringArray:
	var a := OS.get_cmdline_user_args()
	return PackedStringArray([""]) + (a if a.size() > 1 else PackedStringArray([cena] + PADRAO.get(cena, [])))
func q(n: int) -> void:
	for i in n: await process_frame
func seg(s: float) -> void:
	await create_timer(s, true, false, true).timeout
func foto(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	if not RenderingServer.render_loop_enabled:
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [pasta, n], 0.9)
	print("FOTO ", n, " fps ", Engine.get_frames_per_second(), " dc ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	pinta(false)
func grande(n: String, w := 2532, h := 1170) -> void:
	if DisplayServer.get_name() == "headless": return
	var a := root.size
	root.size = Vector2i(w, h)
	await q(3)
	await foto(n)
	root.size = a
	await q(2)
func _vai(cen: String) -> void:
	await process_frame
	t0 = Time.get_ticks_msec()
	cena = cen
	# a partida de quem corre a prova volta ao que era no fim
	var guardada := FileAccess.get_file_as_bytes(PARTIDA) if FileAccess.file_exists(PARTIDA) else PackedByteArray()
	if not guardada.is_empty():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PARTIDA), ProjectSettings.globalize_path("user://antes_da_prova.json"))
	pinta(false)
	j = load("res://principal.tscn").instantiate()
	root.add_child(j)
	while not j.pronto: await process_frame
	print("PRONTO ms ", Time.get_ticks_msec() - t0)
	var c = load("res://ferramentas/testes/cenas/%s.gd" % cen).new()
	c.r = self; c.j = j
	await c.corre()
	if not guardada.is_empty() and cena != "semana": # a semana continua-se de uma corrida para a outra
		FileAccess.open(PARTIDA, FileAccess.WRITE).store_buffer(guardada)
	print("FIM")
	quit()

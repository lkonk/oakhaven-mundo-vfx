extends SceneTree
## Junta as fortalezas das outras cidades (cidades.js, converte.py e assa.gd) ao mundo já feito.
## Uso: godot --headless -s ferramentas/web/junta_cidades.gd -- PRE SAI


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load("res://world/dados/mundo.res") as DadosMundo
	d.pecas = d.pecas.filter(func(p: Dictionary) -> bool: return not String(p.nome).begins_with("o9"))
	for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(a[0] + "/malhas.json")).pecas:
		var c := load("res://world/obras/%s_p.res" % p.nome) as ArrayMesh
		d.pecas.append({"nome": p.nome, "o": Vector3(p.o[0], 0, p.o[2]), "ate": float(p.longe_m), "caixa": c.get_aabb(), "meio": p.has("meio"), "longe": p.has("longe"), "liso": p.get("liso", false)})
	if not d.mundo.has("cidades"):
		var novas := {} # casa de 32 m -> caixas
		for b: Array in JSON.parse_string(FileAccess.get_file_as_string(a[1] + "/caixas.json")):
			if not int(b[6]) & 1 or absf(b[3] - 3.7) < 0.02 and b[5] - b[4] < 0.6 or absf(b[3] - 5.3) < 0.02 and b[5] - b[4] < 0.6: # portas e grade: ficam abertas
				continue
			for k in range(int((b[4] - MapaMundo.Z0) / 32.0), int((b[5] - MapaMundo.Z0) / 32.0) + 1):
				for i in range(int((b[0] - MapaMundo.X0) / 32.0), int((b[1] - MapaMundo.X0) / 32.0) + 1):
					var q := k * 192 + i
					if not novas.has(q):
						novas[q] = PackedFloat32Array()
					var l: PackedFloat32Array = novas[q]
					l.append_array([b[0], b[1], b[2], b[3], b[4], b[5], float(int(b[6]) >> 1 & 1)])
					novas[q] = l
		var tudo := PackedFloat32Array()
		var em := PackedInt32Array([0])
		for q in 192 * 192:
			tudo.append_array(d.caixas.slice(d.caixas_em[q] * 7, d.caixas_em[q + 1] * 7))
			if novas.has(q):
				tudo.append_array(novas[q])
			em.append(tudo.size() / 7)
		d.caixas = tudo
		d.caixas_em = em
		d.mundo.cidades = {"luzes": JSON.parse_string(FileAccess.get_file_as_string(a[1] + "/luzes.json"))}
	ResourceSaver.save(d, "res://world/dados/mundo.res", ResourceSaver.FLAG_COMPRESS)
	print("peças ", d.pecas.size(), " caixas ", d.caixas.size() / 7)
	quit()

extends RefCounted
## O mundo assente: `integridade mundo PARTE PARTES` audita todos os blocos; `integridade chao` lança raios
## ao chão ativo de vários sítios e conta os corpos sólidos. O registo vai para user://integridade_PARTE.txt.

var r; var j


func ve(ok: bool, texto: String) -> void:
	print("LOG ", "ok    " if ok else "FALHA ", texto)


func corre() -> void:
	var a: PackedStringArray = r.args()
	var f := WorldIntegrityValidator.new(j.mundo.cenario)
	if a.size() > 2 and a[2] == "chao":
		await _chao(f)
	else:
		_mundo(f, int(a[3]) if a.size() > 3 else 0, int(a[4]) if a.size() > 4 else 1)


func _mundo(f: WorldIntegrityValidator, parte: int, partes: int) -> void:
	var registo := FileAccess.open("user://integridade_%d.txt" % parte, FileAccess.WRITE)
	var soma := {}
	var n := 0
	var vistos := 0
	for z in range(-2, 22):
		for x in range(-11, 14):
			n += 1
			if n % partes != parte:
				continue
			var q := f.audit_chunk(Vector2i(x, z))
			if q.pecas == 0:
				continue
			vistos += 1
			registo.store_line(WorldIntegrityValidator.relatorio(q))
			for p: Dictionary in q.problemas:
				soma[p.codigo] = int(soma.get(p.codigo, 0)) + 1
				var linha := "  %s em (%.0f, %.0f, %.0f), medida %.2f" % [p.codigo, p.onde.x, p.onde.y, p.onde.z, p.medida]
				registo.store_line(linha)
				print("LOG ", q.chunk, linha)
	ve(vistos > 0, "%d blocos com construções auditados" % vistos)
	for c in ["FLOATING_STRUCTURE", "OPEN_BASE", "WALL_GAP", "MISSING_ACTIVE_COLLISION"]:
		ve(int(soma.get(c, 0)) == 0, "%s: %d" % [c, int(soma.get(c, 0))])


func _chao(f: WorldIntegrityValidator) -> void:
	var w := WorldManifest.atual()
	for id in ["desembarque", "corvos", "carvalho", "torre", "carvao", "deitado"]:
		var l := LugaresCalcada.de(id)
		if l.is_empty():
			continue
		var p := Vector3(l.x, 0, l.z)
		await j.mundo.espera_chao(p)
		p.y = j.mundo.altura(p.x, p.z)
		j.heroi.global_position = p + Vector3(0, 0.1, 0)
		await r.q(4)
		p = j.heroi.global_position # numa encosta pode ter escorregado
		var perto := func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < 50.0 # sólido garantido: RAIO_CORPOS menos meia diagonal de uma casa
		var maus := []
		var blocos := {}
		for d in [Vector3.ZERO, Vector3(60, 0, 60), Vector3(-60, 0, 60), Vector3(60, 0, -60), Vector3(-60, 0, -60)]:
			blocos[w.chunk_de(p + d)] = true
		for k: Vector2i in blocos:
			maus.append_array(f.audita_chao(k, j.get_world_3d().direct_space_state, perto, 8.0))
		ve(maus.is_empty(), "%s: chão sólido onde se vê (%d falhas)" % [id, maus.size()] + "".join(maus.slice(0, 4).map(func(m: Dictionary) -> String: return " %.0v" % m.onde)))
		var c: Vector2i = j.mundo.cenario.relevo.corpos_ativos()
		ve(c.x <= c.y * 2, "%s: %d corpos sólidos em %d setores" % [id, c.x, c.y])

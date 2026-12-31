extends RefCounted
## O trabalho de `alicerces.gd`, à parte: só se lê depois de os autoloads existirem.

const ATE := Vector2i(8, 15)
const LIVRE := 2.4 ## metros do eixo da estrada que ficam desimpedidos
const DE := Vector2i(-9, -2)


func corre(root: Node) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "junta":
		var tudo := AlicercesMundo.new()
		for i in int(a[1]):
			var p: AlicercesMundo = load("user://alicerces_%d.res" % i)
			tudo.bases.append_array(p.bases)
			tudo.caixas.append_array(p.caixas)
		print("FISCAL gravado ", error_string(ResourceSaver.save(tudo, AlicercesMundo.FICHEIRO, ResourceSaver.FLAG_COMPRESS)), " embasamentos ", tudo.quantas_bases(), " caixas ", tudo.caixas.size() / 6)
		return
	if not a.is_empty() and a[0] == "remata":
		_remata(root)
		return
	var parte := int(a[0]) if a.size() > 1 else 0
	var partes := int(a[1]) if a.size() > 1 else 1
	ChunkStreamer.sem_alicerces = true
	var c := CenarioAventura.new()
	root.add_child(c)
	c.ergue()
	var f := WorldIntegrityValidator.new(c)
	var r := AlicercesMundo.new()
	var soma := {}
	var n := 0
	for z in range(DE.y, ATE.y + 1):
		for x in range(DE.x, ATE.x + 1):
			n += 1
			if n % partes != parte:
				continue
			var q := f.audit_chunk(Vector2i(x, z))
			for p: Dictionary in q.problemas:
				soma[p.codigo] = int(soma.get(p.codigo, 0)) + 1
				match p.codigo:
					"OPEN_BASE":
						var b := StructurePlinthBuilder.abraca(p.peca.base)
						r.junta_base(b[0], b[1], b[2], p.peca.caixa.position.y)
					"MISSING_ACTIVE_COLLISION":
						r.junta_caixa((p.peca.caixa as AABB).grow(-0.05))
					"WALL_GAP":
						r.junta_caixa(p.caixa)
					"FLOATING_STRUCTURE":
						if float(p.medida) < 12.0:
							_assenta(c.mapa, r, p.pes)
							soma["assentes"] = int(soma.get("assentes", 0)) + 1
						print("FISCAL no ar ", q.chunk, " ", (p.onde as Vector3).snappedf(1), " ", (p.caixa as AABB).size.snappedf(0.1), " folga ", snappedf(p.medida, 0.1))
	ResourceSaver.save(r, "user://alicerces_%d.res" % parte)
	print("FISCAL ", soma, " em ", Time.get_ticks_msec() / 1000, " s")


## Dá pés ao que estava no ar. Uma parede comprida por cima de uma estrada fica com o vão aberto.
func _assenta(mapa: MapaMundo, r: AlicercesMundo, pes: Array) -> void:
	for p: Dictionary in pes:
		var b := StructurePlinthBuilder.abraca(p.pontos)
		var c: Vector2 = b[0]
		var m: Vector2 = (b[1] as Vector2).max(Vector2.ONE * 0.1)
		var alto: float = p.topo - mapa.chao(c.x, c.y)
		if p.topo - StructurePlinthBuilder.mede(c, m, b[2], p.topo, mapa.chao).baixo > 4.0 and minf(m.x, m.y) > 1.6:
			var livre := _desvia(mapa, c, m, b[2])
			c = livre[0]
			m = livre[1]
		var pau: bool = p.materia in [0, KitRuina.TABUA] or m.x < 0.4 and m.y < 0.4
		var feitio := StructurePlinthBuilder.ESTACAS if pau and (alto > 2.0 or maxf(m.x, m.y) > 1.5) else StructurePlinthBuilder.FRAGA if p.materia == WorldIntegrityValidator.ROCHA else StructurePlinthBuilder.SILHAR
		var deitado := m.x >= m.y
		var n := maxi(roundi(maxf(m.x, m.y) / 1.5), 1) if feitio == StructurePlinthBuilder.SILHAR else 1
		for i in n:
			var u := (i + 0.5) * 2.0 / n - 1.0
			var q := c + (Vector2(u * m.x, 0) if deitado else Vector2(0, u * m.y)).rotated(b[2])
			if n > 1 and mapa.ate_estrada(q.x, q.y) < 3.2:
				continue
			r.junta_base(q, Vector2(m.x / n, m.y) if deitado else Vector2(m.x, m.y / n), b[2], p.topo, feitio)


## Um pé alto e grosso encolhe do lado da estrada, para se passar a cavalo.
func _desvia(mapa: MapaMundo, c: Vector2, m: Vector2, giro: float) -> Array:
	var r := Rect2(-m, m * 2.0)
	for volta in 12:
		var pior := LIVRE
		var onde := Vector2.ZERO
		for i in 5:
			for k in 5:
				var u := r.position + r.size * Vector2(i, k) * 0.25
				var q := c + u.rotated(giro)
				var e := mapa.ate_estrada(q.x, q.y)
				if e < pior:
					pior = e
					onde = u - r.get_center()
		if pior >= LIVRE or minf(r.size.x, r.size.y) < 1.8:
			break
		var lado := Vector2(signf(onde.x), 0) if absf(onde.x) / r.size.x > absf(onde.y) / r.size.y else Vector2(0, signf(onde.y))
		r = Rect2(r.position + lado.min(Vector2.ZERO) * -0.35, r.size - lado.abs() * 0.35)
	return [c + r.get_center().rotated(giro), r.size * 0.5]


## Segunda volta, já com os alicerces postos: tapa as frestas que ficaram entre eles e os muros antigos.
func _remata(root: Node) -> void:
	var c := CenarioAventura.new()
	root.add_child(c)
	c.ergue()
	var f := WorldIntegrityValidator.new(c)
	var tudo: AlicercesMundo = load(AlicercesMundo.FICHEIRO)
	var n := 0
	for x in f.frestas(f.caixas_em(Rect2(MapaMundo.X0, MapaMundo.Z0, MapaMundo.LADO, MapaMundo.LADO), true)):
		tudo.junta_caixa(x[2])
		n += 1
	print("FISCAL rematadas ", n, " ", error_string(ResourceSaver.save(tudo, AlicercesMundo.FICHEIRO, ResourceSaver.FLAG_COMPRESS)))

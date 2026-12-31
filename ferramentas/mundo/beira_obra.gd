extends RefCounted
## Quem escolhe os sítios (ver `beira.gd`). Tudo sai da mesma semente: correr outra vez dá o mesmo mundo.

var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/densidade.json")).corredor
var d: DadosMundo
var mapa: MapaMundo
var flora: FloraMundo
var sorte := RandomNumberGenerator.new()
var feito := BeiraDados.new()
var postas: Array[Vector3] = [] ## x, z, raio
var vista := {} ## casa de 64 m -> [Vector4(x0, z0, x1, z1)] do que já lá está
var rio: Array[Vector4] = [] ## x, nível, z, meia largura
var altas: Array[Array] = [] ## [topo, alcance]
var conta := {}


func corre() -> void:
	sorte.seed = 20261231
	d = load("res://world/dados/mundo.res")
	ZonaInicial.molda(d)
	mapa = MapaMundo.new(d)
	flora = FloraMundo.new()
	flora.prepara(mapa, ShaderMaterial.new(), ShaderMaterial.new(), ShaderMaterial.new())
	_le_rios()
	_ve_o_que_ha()
	_lampioes()
	_vaus()
	_leguas()
	_ao_longe()
	_enche()
	_escreve()
	flora.free()


# ---------- O que já lá está ----------

func _junta_vista(a: Vector4) -> void:
	var f := float(c.visto)
	for z in range(floori((a.y - f) / 64.0), floori((a.w + f) / 64.0) + 1):
		for x in range(floori((a.x - f) / 64.0), floori((a.z + f) / 64.0) + 1):
			(vista.get_or_add(Vector2i(x, z), []) as Array).append(a)


func _ve_o_que_ha() -> void:
	var m := d.mundo
	for q: Dictionary in (m.recantos as Array) + (m.lugares as Array):
		var r := float(q.r) * 0.7
		_junta_vista(Vector4(q.x - r, q.z - r, q.x + r, q.z + r))
	for p: Dictionary in d.pecas:
		var b: AABB = p.caixa
		b.position += p.o as Vector3
		_junta_vista(Vector4(b.position.x, b.position.z, b.end.x, b.end.z))
		if b.size.y > 16.0:
			altas.append([b.get_center() + Vector3.UP * b.size.y * 0.42, minf(1500.0, (b.size.length() * 0.5 + b.size.y * 2.0) * 26.0)])


## Há alguma coisa à vista de quem passa aqui?
func _tem(p: Vector2) -> bool:
	for a: Vector4 in vista.get(Vector2i(floori(p.x / 64.0), floori(p.y / 64.0)), []):
		if p.distance_to(p.clamp(Vector2(a.x, a.y), Vector2(a.z, a.w))) < float(c.visto):
			return true
	return false


func _le_rios() -> void:
	for r: Dictionary in d.rios:
		if r.tipo != "agua":
			continue
		var v: PackedVector3Array = (load(ObrasMundo.PASTA + str(r.nome) + ".res") as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size() - 8, 9):
			var q := v[i + 4] + (r.o as Vector3)
			rio.append(Vector4(q.x, q.y, q.z, v[i].distance_to(v[i + 8]) * 0.5))


func _na_agua(x: float, z: float, y: float) -> bool:
	if y < MapaMundo.MAR + 0.5:
		return true
	for r in rio:
		if absf(r.x - x) < r.w + 4.0 and absf(r.z - z) < r.w + 4.0 and Vector2(r.x - x, r.z - z).length() < r.w + 4.0 and y < r.y + 0.4:
			return true
	return false


## Cabe aqui uma peça deste tamanho, sem entrar na estrada, numa parede, numa árvore ou na água?
func _cabe(p: Vector2, lado: Vector2, raio: float, fundo: float, desnivel: float, da_estrada: float) -> bool:
	if not mapa.dentro(Vector3(p.x, 0, p.y)):
		return false
	for q in postas:
		if Vector2(q.x, q.y).distance_to(p) < q.z + raio + 1.5:
			return false
	for l: Dictionary in d.mundo.lugares:
		if Vector2(l.x, l.z).distance_to(p) < float(l.r) + raio + 3.0:
			return false
	for l: Array in LugaresCalcada.SOLTAS:
		if Vector2(l[0], l[1]).distance_to(p) < raio + 5.0:
			return false
	var frente := lado.orthogonal()
	var baixo := INF
	var alto := -INF
	for i in 5:
		for k in 3:
			var q := p + lado * raio * (i - 2) * 0.5 + frente * fundo * (k - 1)
			var y := mapa.chao(q.x, q.y)
			baixo = minf(baixo, y)
			alto = maxf(alto, y)
			if alto - baixo > desnivel or mapa.ate_estrada(q.x, q.y) < da_estrada or mapa.ocupado(q.x, q.y, 1.2) or not is_nan(mapa.tabuleiro(q.x, q.y)) or _na_agua(q.x, q.y, y):
				return false
	for t in flora.copas(Vector3(p.x, 0, p.y), raio + 4.0):
		var q := Vector2(t.x, t.z) - p
		if absf(q.dot(lado)) < raio + 0.8 and absf(q.dot(frente)) < fundo + 0.8:
			return false
	return true


func _poe(tipo: String, p: Vector2, giro: float, agua := 0.0) -> void:
	feito.lista.append_array(PackedFloat32Array([BeiraPecas.TIPOS.find(tipo), p.x, p.y, giro, sorte.randi() % 100000, agua]))
	var t: Array = c.tamanho.get(tipo, [10.0, 2.0])
	postas.append(Vector3(p.x, p.y, t[0]))
	var r := float(t[0]) * 0.7
	_junta_vista(Vector4(p.x - r, p.y - r, p.x + r, p.y + r))
	conta[tipo] = int(conta.get(tipo, 0)) + 1


## Procura sítio para `tipo` de um lado ou do outro da estrada, virado para ela.
func _ao_lado(tipo: String, p: Vector2, rumo: Vector2) -> bool:
	var t: Array = c.tamanho[tipo]
	var lados := [1.0, -1.0] if sorte.randf() < 0.5 else [-1.0, 1.0]
	for longe: float in [0.0, 1.5, 3.5, 6.0, 9.0]:
		for s: float in lados:
			var fora := rumo.orthogonal() * s
			var q := p + fora * (3.4 + float(t[1]) + longe)
			if _cabe(q, rumo, t[0], t[1], 0.5 if tipo in ["carroca", "acampa"] else 0.9 + float(t[0]) * 0.32, 2.4 if tipo == "legua" else 2.8):
				_poe(tipo, q, atan2(-fora.x, -fora.y) + sorte.randf_range(-0.12, 0.12))
				return true
	return false


# ---------- As camadas ----------

## Um lampião em cada cabeça de ponte, em lados trocados.
func _lampioes() -> void:
	for p: Dictionary in d.mundo.pontes:
		var v: Array = p.v
		for fim in 2:
			var a := Vector2(v[0][0], v[0][1]) if fim == 0 else Vector2(v[-1][0], v[-1][1])
			var b := Vector2(v[1][0], v[1][1]) if fim == 0 else Vector2(v[-2][0], v[-2][1])
			var rumo := (a - b).normalized()
			var pos := false
			for s: float in [1.0, -1.0]:
				for ao: float in [1.4, 3.0, 5.0, 7.5]:
					var fora := rumo.orthogonal() * s
					var q := a + rumo * ao + fora * (float(p.l) * 0.5 + 0.9 + ao * 0.12)
					var y := mapa.chao(q.x, q.y)
					if pos or mapa.ocupado(q.x, q.y, 0.35) or _na_agua(q.x, q.y, y) or absf(y - mapa.altura(a.x, a.y)) > 1.6 or mapa.ate_estrada(q.x, q.y) < 1.2:
						continue
					_poe("lampiao", q, atan2(-fora.x, -fora.y))
					pos = true
			if not pos:
				conta["ponte sem lampião"] = int(conta.get("ponte sem lampião", 0)) + 1


## Poldras onde um rio baixo passa perto da estrada e longe de uma ponte.
func _vaus() -> void:
	var feitos: Array[Vector2] = []
	for i in range(1, rio.size() - 1):
		if feitos.size() >= int(c.vaus):
			break
		var r := rio[i]
		var p := Vector2(r.x, r.z)
		var ao := Vector2(rio[i + 1].x - rio[i - 1].x, rio[i + 1].z - rio[i - 1].z)
		var funda := r.y - mapa.chao(r.x, r.z)
		if ao.length() > 40.0 or funda < 0.25 or funda > 1.7 or absf(rio[i + 1].y - rio[i - 1].y) > 1.2 or mapa.ate_estrada(r.x, r.z) < 5.0:
			continue
		if feitos.any(func(q: Vector2) -> bool: return q.distance_to(p) < 260.0):
			continue
		var perto := false
		for e: Array in d.mundo.estradas:
			perto = perto or e.any(func(q: Array) -> bool: return Vector2(q[0], q[1]).distance_to(p) < 70.0)
		if not perto or d.mundo.pontes.any(func(b: Dictionary) -> bool: return Vector2(b.v[0][0], b.v[0][1]).distance_to(p) < 90.0):
			continue
		var passa := ao.normalized().orthogonal()
		var enxuto := 0
		var livre := true
		for s: float in [-1.0, 1.0]:
			for m in range(3, 13):
				var q := p + passa * s * m
				if mapa.ocupado(q.x, q.y, 0.4):
					livre = false
				if mapa.chao(q.x, q.y) > r.y + 0.1:
					enxuto += 1 if mapa.chao(q.x, q.y) < r.y + 2.6 else 0
					break
		if not livre or enxuto < 2:
			continue
		_poe("poldras", p, atan2(passa.x, passa.y), r.y)
		feitos.append(p)


func _anda(e: Array, passo: float, faz: Callable) -> void:
	var resto := 0.0
	var tudo := 0.0
	for i in range(1, e.size()):
		var a := Vector2(e[i - 1][0], e[i - 1][1])
		var b := Vector2(e[i][0], e[i][1])
		var l := a.distance_to(b)
		while resto < l:
			faz.call(a.lerp(b, resto / l), (b - a) / l, tudo + resto)
			resto += passo
		resto -= l
		tudo += l


func _leguas() -> void:
	for e: Array in d.mundo.estradas:
		var g := {"falta": float(c.legua) * 0.5}
		_anda(e, 6.0, func(p: Vector2, rumo: Vector2, _m: float) -> void:
			g.falta -= 6.0
			if float(g.falta) > 0.0:
				return
			for q in postas:
				if q.z == 1.2 and Vector2(q.x, q.y).distance_to(p) < float(c.legua) * 0.5:
					return
			if _ao_lado("legua", p, rumo):
				g.falta = float(c.legua))


func _ve(olho: Vector3, t: Vector3) -> bool:
	for s in range(1, 30):
		var v := olho.lerp(t, s / 30.0)
		if mapa.chao(v.x, v.z) > v.y:
			return false
	return true


## Marcos altos onde a estrada vê menos de dois.
func _ao_longe() -> void:
	var cegos: Array[Array] = [] # [olho, quantos vê]
	for e: Array in d.mundo.estradas:
		_anda(e, 120.0, func(p: Vector2, _r: Vector2, _m: float) -> void:
			var olho := Vector3(p.x, mapa.altura(p.x, p.y) + 1.7, p.y)
			var n := 0
			for a in altas:
				if n < 2 and olho.distance_to(a[0]) < float(a[1]) and _ve(olho, a[0]):
					n += 1
			if n < 2:
				cegos.append([olho, n]))
	conta["cegos antes"] = cegos.size()
	var tipos := ["torre", "nave", "aqueduto"]
	for vez in int(c.marcos_ao_longe):
		if cegos.is_empty():
			break
		var melhor := []
		for tenta in 300:
			var olho: Vector3 = cegos[sorte.randi() % cegos.size()][0]
			var p := Vector2(olho.x, olho.z) + Vector2.from_angle(sorte.randf() * TAU) * sorte.randf_range(60.0, 300.0)
			var tipo: String = tipos[(vez + tenta / 150) % 3]
			var t: Array = c.tamanho[tipo]
			var giro := sorte.randf() * TAU
			if not _cabe(p, Vector2(cos(giro), -sin(giro)), t[0], t[1], 3.4 if tipo == "torre" else 4.6, 7.0):
				continue
			var topo := Vector3(p.x, mapa.chao(p.x, p.y) + (18.0 if tipo == "torre" else 12.0), p.y)
			var ganha := 0.0
			for q in cegos:
				if (q[0] as Vector3).distance_to(topo) < 900.0 and _ve(q[0], topo):
					ganha += 2.0 - int(q[1]) * 0.7
			if ganha > 0.0 and (melhor.is_empty() or ganha > float(melhor[0])):
				melhor = [ganha, tipo, p, giro, topo]
		if melhor.is_empty():
			continue
		_poe(melhor[1], melhor[2], melhor[3])
		for q in cegos:
			if (q[0] as Vector3).distance_to(melhor[4]) < 900.0 and _ve(q[0], melhor[4]):
				q[1] += 1
		cegos = cegos.filter(func(q: Array) -> bool: return int(q[1]) < 2)
	conta["cegos depois"] = cegos.size()
	conta["cegos sem nada"] = cegos.filter(func(q: Array) -> bool: return int(q[1]) == 0).size()


## O resto dos vazios, à sorte da terra em que se está. Nunca duas vezes a mesma peça seguida.
func _enche() -> void:
	var g := {"ultima": ""}
	for e: Array in d.mundo.estradas:
		g.vazio = 0.0
		_anda(e, 5.0, func(p: Vector2, rumo: Vector2, _m: float) -> void:
			if _tem(p):
				g.vazio = 0.0
				return
			g.vazio += 5.0
			if float(g.vazio) < float(c.vazio):
				return
			var saco: Dictionary = c.saco.get(mapa.terra(p.x, p.y), c.saco._)
			var l := []
			for t: String in saco:
				for i in int(saco[t]):
					l.append(t)
			for i in 6:
				var t: String = l[sorte.randi() % l.size()]
				if t != g.ultima and _ao_lado(t, p, rumo):
					g.ultima = t
					g.vazio = 0.0
					return
			for t: String in ["alminha", "gaiola"]: # onde nada maior cabe
				if _ao_lado(t, p, rumo):
					g.ultima = t
					g.vazio = 0.0
					return)


func _escreve() -> void:
	var b := BeiraPecas.new(KitRuina.new(), mapa.chao)
	var tris := {}
	for i in feito.quantas():
		var antes := b.kit.ix.size()
		b.kit.caixas.clear()
		feito.ergue(i, b)
		for vez in 3: # tapa as frestas entre os troços da mesma peça
			for f in WorldIntegrityValidator.acha_frestas(b.kit.caixas, mapa.chao):
				b.kit.caixas.append(f[2])
		for q in b.kit.caixas:
			feito.caixas.append_array(PackedFloat32Array([q.position.x, q.position.y, q.position.z, q.size.x, q.size.y, q.size.z]))
		tris[feito.tipo(i)] = (b.kit.ix.size() - antes) / 3
	for l in b.luzes:
		feito.luzes.append_array(PackedFloat32Array([l.p.x, l.p.y, l.p.z, l.c.r, l.c.g, l.c.b, l.f, l.r]))
	ResourceSaver.save(feito, BeiraDados.FICHEIRO, ResourceSaver.FLAG_COMPRESS)
	print("BEIRA ", feito.quantas(), " peças, ", feito.caixas.size() / 6, " caixas, ", b.luzes.size(), " luzes, ", b.kit.ix.size() / 3, " triângulos")
	print("BEIRA ", conta)
	print("BEIRA triângulos por peça ", tris)

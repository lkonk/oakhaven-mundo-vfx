class_name ZonaInicial
extends Node3D
## `chunk_0_0`: a ilha onde a jornada começa, a noroeste da Portagem. Feita de raiz por código e pela semente do manifesto:
## praia e naufrágio, garganta, capela caída, muralha partida com a porta, fogueira, ponte de oito arcos até terra.
##   molda()  antes de haver mapa: relevo, estrada, ponte, luzes, plantas e colisões
##   pinta()  as cartas de cor do terreno
##   ergue()  as construções
## O relevo entra na mesma carta de alturas que faz a malha e a colisão do chão: as duas nunca se separam.

const MEIO := Vector2(-320.0, -192.0)
const RAIO := Vector2(106.0, 118.0)
## Caminho da praia à ponte: x, altura, z.
const TRILHO: Array[Vector3] = [Vector3(-338, 0.5, -292), Vector3(-335, 0.9, -276), Vector3(-341, 3.6, -254), Vector3(-334, 6.6, -232),
	Vector3(-324, 8.6, -210), Vector3(-320, 9.0, -190), Vector3(-320, 9.0, -166), Vector3(-320, 9.0, -146), Vector3(-320, 8.4, -118), Vector3(-320, 7.0, -86)]
const EM_TERRA: Array[Vector3] = [Vector3(-320, 4.2, 62), Vector3(-320, 4.2, 82), Vector3(-321, 5.0, 104), Vector3(-324, 6.5, 120.5)]
const PONTE_DE := Vector3(-320, 7.0, -88)
const PONTE_ATE := Vector3(-320, 4.2, 64)
const PONTE_MEIA := 3.0 ## meia largura do tabuleiro
const ARCOS := 8
const MURO_Z := -178.0
const CAPELA := Vector3(-276.0, 9.2, -214.0)
const VIGIA := Vector3(-390.0, 17.0, -214.0)
const FUNDO := -6.6

static var _ruido: FastNoiseLite
static var _semente := 1

var mapa: MapaMundo
var material: ShaderMaterial


# ---------- Dados do mundo ----------

## Muda os dados do mundo uma vez por arranque. `d` é o recurso partilhado: a marca evita moldá-lo duas vezes.
static func molda(d: DadosMundo) -> void:
	_semente = WorldManifest.atual().world_seed
	_ruido = FastNoiseLite.new()
	_ruido.seed = _semente
	_ruido.frequency = 0.021
	if d.mundo.has("zona_inicial"):
		return
	d.mundo.zona_inicial = WorldManifest.atual().world_id
	var terra: int = (d.mundo.nomes as Array).find("miolo")
	for k in range(_k(-330.0), _k(130.0) + 1):
		for i in range(_i(-450.0), _i(-190.0) + 1):
			var o := k * MapaMundo.N + i
			var p := Vector2(MapaMundo.X0 + i * 4.0, MapaMundo.Z0 + k * 4.0)
			var h := _altura(p, d.alt[o])
			if h != d.alt[o]:
				d.alt[o] = h
				d.bio[o] = terra
			d.via[o] = mini(d.via[o], int(clampf(_ate_trilho(p).x * 10.0, 0.0, 250.0)))
	for l: Array[Vector3] in [TRILHO, EM_TERRA]:
		(d.mundo.estradas as Array).append(l.map(func(q: Vector3) -> Array: return [q.x, q.z, q.y]))
	var v := []
	for i in ARCOS + 1:
		var q := PONTE_DE.lerp(PONTE_ATE, float(i) / ARCOS)
		v.append([q.x, q.z, q.y])
	(d.mundo.pontes as Array).append({"v": v, "l": PONTE_MEIA})
	for t: Vector3 in [Vector3(-323.6, 12.2, -181.6), Vector3(-316.4, 12.2, -174.4), Vector3(-323.0, 9.9, -90), Vector3(-317, 9.9, -90), Vector3(-317.3, 8.6, -31), Vector3(-322.7, 7.6, 7), Vector3(-317, 7.1, 62), Vector3(-276, 12.4, -224.6)]:
		(d.mundo.luzes.tochas as Array).append({"x": t.x, "y": t.y, "z": t.z, "forca": 0.7})
	(d.mundo.luzes.brasas as Array).append({"x": VIGIA.x, "y": VIGIA.y + 14.5, "z": VIGIA.z, "c": 0xffa050, "f": 20.0, "r": 26.0})
	_semeia(d)


static func _i(x: float) -> int:
	return roundi((x - MapaMundo.X0) / MapaMundo.PASSO)


static func _k(z: float) -> int:
	return roundi((z - MapaMundo.Z0) / MapaMundo.PASSO)


## Distância ao trilho e a altura dele nesse ponto.
static func _ate_trilho(p: Vector2) -> Vector2:
	var r := Vector2(1e6, 0)
	for l: Array[Vector3] in [TRILHO, EM_TERRA]:
		for i in range(1, l.size()):
			var a := Vector2(l[i - 1].x, l[i - 1].z)
			var e := Vector2(l[i].x, l[i].z) - a
			var t := clampf((p - a).dot(e) / e.length_squared(), 0.0, 1.0)
			var s := (a + e * t).distance_to(p)
			if s < r.x:
				r = Vector2(s, lerpf(l[i - 1].y, l[i].y, t))
	return r


## Dentro da ilha é menos de 1; a costa não é redonda.
static func costa(p: Vector2) -> float:
	var q := (p - MEIO) / RAIO
	return q.length() + _ruido.get_noise_2dv(p * 1.3) * 0.17 + _ruido.get_noise_2dv(p * 3.7) * 0.05


static func _altura(p: Vector2, era: float) -> float:
	var h := era
	var praia := smoothstep(-248.0, -284.0, p.y) * smoothstep(74.0, 40.0, absf(p.x + 338.0))
	var r := costa(p)
	var t := _ate_trilho(p)
	if r < 1.3:
		var alto := 8.8 + _ruido.get_noise_2dv(p) * 2.2
		alto = lerpf(alto, 7.0, smoothstep(-128.0, -84.0, p.y))
		# as duas encostas que apertam a garganta
		alto += 9.0 * smoothstep(9.0, 26.0, t.x) * smoothstep(-296.0, -262.0, p.y) * smoothstep(-206.0, -232.0, p.y)
		# o outeiro da torre de vigia
		var v := p.distance_to(Vector2(VIGIA.x, VIGIA.z))
		alto = maxf(alto, lerpf(VIGIA.y, 8.0, smoothstep(9.0, 34.0, v)))
		# pátio da fogueira e adro da capela, planos
		var patio := maxf(absf(p.x + 320.0) - 24.0, absf(p.y + 164.0) - 24.0)
		alto = lerpf(9.0, alto, smoothstep(0.0, 9.0, patio))
		alto = lerpf(CAPELA.y, alto, smoothstep(17.0, 27.0, p.distance_to(Vector2(CAPELA.x, CAPELA.z))))
		alto = lerpf(alto, 0.5 + 1.6 * smoothstep(-292.0, -262.0, p.y), praia)
		var dentro := 1.0 - smoothstep(lerpf(0.90, 0.82, praia), lerpf(1.02, 1.16, praia), r)
		h = maxf(era, lerpf(FUNDO, alto, dentro))
	# o chão do trilho manda sobre o resto
	if t.x < 13.0:
		h = lerpf(t.y, h, smoothstep(3.6, 13.0, t.x)) if p.y < -80.0 or p.y > 58.0 else h
	return h


## Pinheiros, árvores secas, mato e rochas, com os mesmos dados das plantas do resto do mundo.
static func _semeia(d: DadosMundo) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = _semente
	var tipos: Array = d.mundo.tipos
	var novas := {} # casa de 64 m -> PackedByteArray
	var corpos: Array[AABB] = []
	var m := MapaMundo.new(d)
	var poe := func(nome: String, x: float, z: float, e: float, y: float) -> void:
		var kx := floori((x - MapaMundo.X0) / 64.0)
		var kz := floori((z - MapaMundo.Z0) / 64.0)
		var b := PackedByteArray()
		b.resize(12)
		b.encode_u16(0, int((x - MapaMundo.X0 - kx * 64.0) * 512.0) + 8192)
		b.encode_u16(2, int((z - MapaMundo.Z0 - kz * 64.0) * 512.0) + 8192)
		b.encode_u16(4, int((y + 40.0) * 160.0))
		b[6] = g.randi() % 256
		b[7] = tipos.find(nome)
		b.encode_u16(8, int(e * 4096.0))
		b.encode_u16(10, int(e * g.randf_range(0.88, 1.18) * 4096.0))
		var n := kz * MapaMundo.HORTAS + kx
		if not novas.has(n):
			novas[n] = PackedByteArray()
		novas[n].append_array(b)
	# falésias à volta, a vestir a encosta; pilhas de rocha no mar
	for i in 46:
		var a := TAU * i / 46.0 + g.randf_range(-0.05, 0.05)
		var dir := Vector2(cos(a), sin(a))
		var p := MEIO + dir * RAIO * 1.0
		for q in 24:
			if costa(p) < 0.97:
				p += dir * 1.5
			else:
				p -= dir * 1.5
		if p.distance_to(Vector2(-338, -300)) < 44.0 or absf(p.x + 320.0) < 9.0:
			continue
		var y := m.chao(p.x, p.y)
		var e := g.randf_range(0.62, 1.0)
		poe.call(["falesia", "falesia", "esporao", "colunas"][i % 4], p.x, p.y, e, minf(y, 1.0) - 3.0)
		corpos.append(AABB(Vector3(p.x - 3.0 * e, -8, p.y - 3.0 * e), Vector3(6.0 * e, 12.0, 6.0 * e)))
	for q: Array in [[-420.0, -308.0, 0.9], [-282.0, -330.0, 1.05], [-262.0, -322.0, 0.7], [-441.0, -262.0, 1.0], [-196.0, -224.0, 1.1], [-204.0, -160.0, 0.8], [-352.0, -58.0, 0.8], [-286.0, -40.0, 1.0], [-436.0, -128.0, 0.9]]:
		poe.call("agulhao" if q[2] > 0.85 else "chamine", q[0], q[1], q[2], -7.0)
	var feitas := 0
	for i in 2600:
		var p := MEIO + Vector2(g.randf_range(-1.0, 1.0), g.randf_range(-1.0, 1.0)) * RAIO
		var r := costa(p)
		var t := _ate_trilho(p).x
		if r > 0.93 or t < 5.0 or _ocupado(p, 3.5):
			continue
		var y := m.chao(p.x, p.y)
		var em_pe := m.normal(p.x, p.y).y
		var mata := _ruido.get_noise_2dv(p * 0.8 + Vector2(300, 0))
		var s := g.randf()
		if y > 4.0 and em_pe > 0.86 and mata > -0.05 and s < 0.17 and t > 7.0:
			var nome: String = ["pinheiro", "pinheiro", "cipreste", "seca"][g.randi() % 4]
			var e := g.randf_range(0.75, 1.15)
			poe.call(nome, p.x, p.y, e, y - 0.15)
			corpos.append(AABB(Vector3(p.x - 0.3, y - 1.0, p.y - 0.3), Vector3(0.6, 6.0, 0.6)))
			feitas += 1
		elif y > 2.5 and s < 0.44:
			poe.call("urze" if s < 0.32 else "silva", p.x, p.y, g.randf_range(0.6, 1.2), y - 0.05)
		elif s < 0.50:
			poe.call("rocha", p.x, p.y, g.randf_range(0.4, 1.2), y - 0.15)
		elif s < 0.512 and em_pe > 0.8:
			var e := g.randf_range(0.6, 1.0)
			poe.call("pedregulho" if s < 0.506 else "tombadas", p.x, p.y, e, y - 0.3)
			corpos.append(AABB(Vector3(p.x - 1.3 * e, y - 1.0, p.y - 1.3 * e), Vector3(2.6 * e, 2.6 * e + 1.0, 2.6 * e)))
		elif y < 1.2 and y > -0.7 and s < 0.7:
			poe.call("canico", p.x, p.y, g.randf_range(0.6, 1.0), y - 0.1)
	_junta_flora(d, novas)
	junta_caixas(d, corpos)


## Sítio de construção: nada cresce aqui.
static func _ocupado(p: Vector2, folga: float) -> bool:
	if absf(p.y - MURO_Z) < 3.0 + folga:
		return true
	if absf(p.x + 320.0) < 13.0 + folga and p.y > -196.0 and p.y < -132.0:
		return true
	return p.distance_to(Vector2(CAPELA.x, CAPELA.z)) < 13.0 + folga or p.distance_to(Vector2(VIGIA.x, VIGIA.z)) < 7.0 + folga


static func _junta_flora(d: DadosMundo, novas: Dictionary) -> void:
	var tudo := PackedByteArray()
	var em := PackedInt32Array()
	var casas: Array = novas.keys()
	casas.sort()
	var de := 0 # plantas antigas já copiadas
	var mais := 0
	em.resize(d.flora_em.size())
	var j := 0
	for n in d.flora_em.size():
		em[n] = d.flora_em[n] + mais
		if j < casas.size() and casas[j] == n:
			var ate := d.flora_em[n + 1]
			tudo.append_array(d.flora.slice(de * 12, ate * 12))
			tudo.append_array(novas[n])
			mais += novas[n].size() / 12
			de = ate
			j += 1
	tudo.append_array(d.flora.slice(de * 12))
	d.flora = tudo
	d.flora_em = em


## Acrescenta caixas de colisão às casas de 32 m em que caem. Cada casa fica só com a parte dela.
static func junta_caixas(d: DadosMundo, l: Array[AABB], camara := 1.0) -> void:
	var novas := {}
	for b in l:
		for kz in range(floori((b.position.z - MapaMundo.Z0) / 32.0), floori((b.end.z - MapaMundo.Z0 - 0.001) / 32.0) + 1):
			for kx in range(floori((b.position.x - MapaMundo.X0) / 32.0), floori((b.end.x - MapaMundo.X0 - 0.001) / 32.0) + 1):
				var x := MapaMundo.X0 + kx * 32.0
				var z := MapaMundo.Z0 + kz * 32.0
				# meio metro de sobra: quem anda na divisa não encontra uma fresta
				var q := b.intersection(AABB(Vector3(x - 0.5, b.position.y, z - 0.5), Vector3(33.0, b.size.y, 33.0)))
				if q.size.x > 0.02 and q.size.z > 0.02:
					(novas.get_or_add(kz * MapaMundo.CASAS + kx, []) as Array).append_array([q.position.x, q.end.x, q.position.y, q.end.y, q.position.z, q.end.z, camara])
	var casas: Array = novas.keys()
	casas.sort()
	var tudo := PackedFloat32Array()
	var em := PackedInt32Array()
	em.resize(d.caixas_em.size())
	var de := 0
	var mais := 0
	var j := 0
	for n in d.caixas_em.size():
		em[n] = d.caixas_em[n] + mais
		if j < casas.size() and casas[j] == n:
			var ate := d.caixas_em[n + 1]
			tudo.append_array(d.caixas.slice(de * 7, ate * 7))
			tudo.append_array(PackedFloat32Array(novas[n]))
			mais += (novas[n] as Array).size() / 7
			de = ate
			j += 1
	tudo.append_array(d.caixas.slice(de * 7))
	d.caixas = tudo
	d.caixas_em = em


# ---------- Cores do chão ----------

## Devolve a carta `nome` com a ilha pintada.
static func pinta(nome: String, t: Texture2D, d: DadosMundo) -> Texture2D:
	var img := t.get_image()
	if img == null or img.is_empty():
		return t
	img.clear_mipmaps()
	var l := MapaMundo.LADO / img.get_width()
	if nome == "nor":
		l = 4.0
	var x0 := MapaMundo.X0
	var z0 := MapaMundo.Z0
	for k in range(floori((-332.0 - z0) / l), ceili((132.0 - z0) / l)):
		for i in range(floori((-452.0 - x0) / l), ceili((-186.0 - x0) / l)):
			var p := Vector2(x0 + i * l, z0 + k * l)
			match nome:
				"nor":
					if i < 3 or k < 3:
						continue
					var o := k * MapaMundo.N + i
					var h := d.alt
					var q := Vector3(h[o - 1] - h[o + 1], 8.0, h[o - MapaMundo.N] - h[o + MapaMundo.N]).normalized()
					var volta := (h[o - 3] + h[o + 3] + h[o - 3 * MapaMundo.N] + h[o + 3 * MapaMundo.N]) * 0.25 - h[o]
					img.set_pixel(i, k, Color(q.x * 0.5 + 0.5, q.z * 0.5 + 0.5, clampf(0.4 + volta * 0.05, 0.1, 0.85), 1.0))
				"masc":
					var s := _ate_trilho(p).x
					var era := img.get_pixel(i, k).r
					if s < 7.0:
						era = maxf(era, 0.46 * smoothstep(4.4, 1.6, s + _ruido.get_noise_2dv(p * 9.0) * 1.4))
					var patio := maxf(absf(p.x + 320.0) - 11.0, absf(p.y + 166.0) - 20.0)
					var adro := maxf(absf(p.x - CAPELA.x) - 7.0, absf(p.y - CAPELA.z) - 11.0)
					era = maxf(era, 0.86 * smoothstep(1.5, -1.5, minf(patio, adro) + _ruido.get_noise_2dv(p * 6.0) * 4.0))
					img.set_pixel(i, k, Color(era, era, era))
				_:
					var f := smoothstep(1.35, 1.1, costa(p))
					if f <= 0.0:
						continue
					var quer: Color = {"relva": Color(0.42, 0.58, 0.31, 0.86), "chao": Color(0.47, 0.43, 0.36, 0.0), "rocha": Color(0.47, 0.50, 0.57, 0.0), "flor": Color(0.62, 0.47, 0.78, 0.45)}[nome]
					# na areia não cresce relva
					if nome in ["relva", "flor"]:
						quer.a *= smoothstep(2.2, 5.0, d.alt[_k(p.y) * MapaMundo.N + _i(p.x)])
					img.set_pixel(i, k, img.get_pixel(i, k).lerp(quer, f))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ---------- Construções ----------

func ergue(m: MapaMundo, mat: ShaderMaterial, d: DadosMundo) -> void:
	mapa = m
	material = mat
	name = "chunk_0_0"
	var caixas: Array[AABB] = []
	for q: Array in [["Muralha", _muralha], ["Capela", _capela], ["Vigia", _vigia], ["Ponte", _ponte], ["Naufragio", _naufragio]]:
		var k := KitRuina.new(_semente + hash(q[0]))
		var miudo := KitRuina.new(_semente + 7 + hash(q[0]))
		(q[1] as Callable).call(k, miudo)
		_no(q[0], k, 0.0)
		_no(q[0] + "Miudo", miudo, 130.0)
		caixas.append_array(k.caixas)
		caixas.append_array(miudo.caixas)
	if not d.mundo.has("zona_erguida"):
		d.mundo.zona_erguida = true
		junta_caixas(d, caixas)


## `ate` metros: a partir daí não se desenha. 0 = vê-se sempre (é silhueta de horizonte).
func _no(nome: String, k: KitRuina, ate: float) -> void:
	if k.v.is_empty():
		return
	var i := MeshInstance3D.new()
	i.name = nome
	i.mesh = k.malha()
	i.material_override = material
	i.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if ate > 0.0:
		i.visibility_range_end = ate
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)


func _chao(x: float, z: float) -> float:
	return mapa.chao(x, z)


## A muralha que cortava a ilha: a leste está quase inteira, a oeste caiu. No meio, a porta entre duas torres.
func _muralha(k: KitRuina, miudo: KitRuina) -> void:
	var z := MURO_Z
	var base := func(x: float) -> float: return minf(minf(_chao(x, z - 1.6), _chao(x, z + 1.6)), _chao(x, z))
	var oeste := func(x: float) -> float:
		var cai := smoothstep(-346.0, -372.0, x)
		var vala := smoothstep(5.0, 1.0, absf(x + 384.0))
		return 18.4 - cai * (3.0 + 3.4 * absf(sin(x * 0.31))) - vala * 9.0 + _ruido.get_noise_1d(x * 5.0) * 2.4 * cai
	var leste := func(x: float) -> float:
		return 18.4 - 7.5 * smoothstep(7.0, 0.5, absf(x + 262.0)) - 6.0 * smoothstep(-236.0, -222.0, x) - absf(_ruido.get_noise_1d(x * 6.0)) * 1.8 * smoothstep(-290.0, -270.0, x)
	k.pano(-412.0, -329.2, z, 2.6, base, oeste, 5.0)
	k.pano(-310.8, -221.0, z, 2.6, base, leste, 5.0)
	for x: float in [-404.0, -366.0, -348.0, -296.0, -280.0, -244.0]:
		for lado: float in [-1.0, 1.0]:
			var y := _chao(x, z + lado * 2.2)
			k.contraforte(x, z + lado * 1.3, lado, y - 3.0, 9.6)
	# a porta
	var p := Vector3(-320.0, 9.0, z)
	k.torre(Vector3(-326.6, 9.0, z), 4.2, 14, func(i: int) -> float: return 25.0 if i not in [9, 10, 11] else 21.6 - (i - 9) * 0.8)
	k.torre(Vector3(-313.4, 9.0, z), 4.2, 14, func(i: int) -> float: return 25.0 if i in [0, 1, 11, 12, 13] else 18.6 + absf(sin(i * 2.1)) * 3.0)
	var cimo := k.ogiva(p, 5.4, 3.6, 4.4, 2.2, 0.0, KitRuina.PEDRA)
	k.caixas.append(AABB(Vector3(-322.6, 9.0 + 7.4, z - 2.2), Vector3(5.2, cimo - 7.4, 4.4)))
	for i in 3:
		k.bloco(Vector3(-321.8 + i * 1.8, 9.0 + cimo, z + 1.7), Vector3(1.0, 1.1, 0.7))
	# restos da grade, presa a meio
	for i in 6:
		var x := -322.2 + i * 0.88
		miudo.trave(Vector3(x, 14.8 - (i * 7 % 3) * 0.5, z - 1.0), Vector3(x, 16.6, z - 1.0), 0.12, 0.12, KitRuina.FERRO, Color(0.25, 0.24, 0.25))
	miudo.trave(Vector3(-322.6, 15.6, z - 1.0), Vector3(-317.4, 15.6, z - 1.0), 0.1, 0.14, KitRuina.FERRO, Color(0.25, 0.24, 0.25))
	# lanternas da porta
	_lanterna(miudo, Vector3(-323.6, 12.0, z - 3.6), Vector3(-0.5, 0, 0.6))
	_lanterna(miudo, Vector3(-316.4, 12.0, z + 3.6), Vector3(0.5, 0, -0.6))
	for q: Array in [[-384.0, z + 4.0, 6.0, 40], [-262.0, z - 4.0, 5.0, 30], [-262.0, z + 5.0, 5.0, 26], [-311.0, z - 6.5, 3.2, 18], [-226.0, z + 2.0, 6.0, 24]]:
		miudo.entulho(Vector3(q[0], 0, q[1]), q[2], q[3], _chao, 0.9)
	for q: Array in [[-340.0, 5.0], [-354.0, 7.0], [-300.0, 6.0], [-288.0, 8.0], [-250.0, 5.0]]:
		miudo.hera(Vector3(q[0], 11.0, z - 1.36), q[1], 6.4, Vector3.FORWARD)
		miudo.hera(Vector3(q[0] + 6.0, 10.6, z + 1.36), q[1] * 0.8, 5.6, Vector3.BACK)
	# o pátio: muretes, colunas soltas e o resguardo da fogueira
	for q: Vector3 in [Vector3(-331.5, 9, -156), Vector3(-331.5, 9, -147), Vector3(-308.5, 9, -156), Vector3(-308.5, 9, -147), Vector3(-331.5, 9, -138)]:
		k.pilar(q, 4.6 if q.z < -140.0 else 2.2, 0.8)
	k.ogiva(Vector3(-331.5, 9, -151.5), 8.0, 4.6, 0.9, 0.7, PI * 0.5, KitRuina.PEDRA_FRIA, 0.0, 0.62)
	k.ogiva(Vector3(-308.5, 9, -151.5), 8.0, 4.6, 0.9, 0.7, PI * 0.5, KitRuina.PEDRA_FRIA)
	miudo.entulho(Vector3(-331.0, 0, -146.0), 5.0, 30, _chao, 0.7)
	miudo.entulho(Vector3(-308.0, 0, -138.0), 4.0, 20, _chao, 0.6)


## Capela de uma nave só: arcos de um lado, o outro caído, e a janela grande de pé contra o céu.
func _capela(k: KitRuina, miudo: KitRuina) -> void:
	var o := CAPELA
	for i in 5:
		var z := o.z - 10.0 + i * 5.0
		k.pilar(Vector3(o.x + 6.4, o.y, z), 5.2, 0.9)
		if i in [0, 1, 4]:
			k.pilar(Vector3(o.x - 6.4, o.y, z), 5.2 if i < 2 else 2.4, 0.9)
		if i < 4:
			k.ogiva(Vector3(o.x + 6.4, o.y, z + 2.5), 4.1, 5.0, 0.9, 1.2, PI * 0.5)
	k.ogiva(Vector3(o.x - 6.4, o.y, o.z - 7.5), 4.1, 5.0, 0.9, 1.0, PI * 0.5, KitRuina.PEDRA, 0.0, 0.7)
	# a cabeceira, com a janela
	var z := o.z - 12.2
	var topo := func(x: float) -> float: return o.y + 12.6 - absf(x - o.x) * 0.95 - (1.6 if x < o.x - 5.0 else 0.0)
	var base := func(_x: float) -> float: return o.y
	k.pano(o.x - 7.4, o.x - 2.6, z, 1.3, base, topo, 4.0, false)
	k.pano(o.x + 2.6, o.x + 7.4, z, 1.3, base, topo, 4.0, false)
	k.bloco(Vector3(o.x, o.y - 4.0, z), Vector3(5.4, 6.4, 1.3), KitRuina.SILHARIA, KitRuina.PEDRA, 0.0, 1.0, true)
	k.ogiva(Vector3(o.x, o.y + 2.4, z), 5.2, 4.4, 1.3, 1.6)
	for i in 3: # pinázios
		k.trave(Vector3(o.x - 1.3 + i * 1.3, o.y + 2.4, z), Vector3(o.x - 1.3 + i * 1.3, o.y + 7.6 + (1.6 if i == 1 else 0.0), z), 0.22, 0.26, KitRuina.TALHADA, KitRuina.CLARA)
	for q: Vector2 in [Vector2(-1.95, 3.0), Vector2(0.65, 3.6), Vector2(1.95, 2.0), Vector2(-0.65, 1.2)]:
		var a := Vector3(o.x + q.x - 0.55, o.y + 2.5, z)
		k.quad(a, a + Vector3(1.1, 0, 0), a + Vector3(1.1, q.y, 0), a + Vector3(0, q.y - 0.5, 0), Vector3.FORWARD, KitRuina.VITRAL, Color(0.6, 0.4, 0.3))
		k.quad(a + Vector3(0, 0, 0.02), a + Vector3(1.1, 0, 0.02), a + Vector3(1.1, q.y, 0.02), a + Vector3(0, q.y - 0.5, 0.02), Vector3.BACK, KitRuina.VITRAL, Color(0.6, 0.4, 0.3))
	# altar e degraus
	k.bloco(Vector3(o.x, o.y - 0.5, o.z - 8.8), Vector3(7.0, 0.72, 4.0), KitRuina.TALHADA, KitRuina.CLARA)
	k.bloco(Vector3(o.x, o.y + 0.2, o.z - 9.6), Vector3(2.4, 1.1, 1.0), KitRuina.TALHADA, KitRuina.CLARA, 0.0, 1.0, true)
	_lanterna(miudo, Vector3(o.x, o.y + 3.0, z + 1.4), Vector3(0, 0, -0.9))
	k.pano(o.x - 7.4, o.x - 2.4, o.z + 12.0, 1.2, base, func(x: float) -> float: return o.y + 3.4 + (x - o.x + 7.4) * 0.5, 4.0, false)
	miudo.entulho(Vector3(o.x - 6.0, 0, o.z + 3.0), 5.5, 46, _chao, 0.85)
	miudo.entulho(Vector3(o.x + 2.0, 0, o.z + 9.0), 5.0, 26, _chao, 0.6)
	miudo.hera(Vector3(o.x - 5.0, o.y + 1.6, z + 0.66), 3.4, 6.0, Vector3.BACK)
	miudo.hera(Vector3(o.x + 5.0, o.y + 1.6, z - 0.66), 3.6, 7.0, Vector3.FORWARD)


## A torre de vigia, com a brasa ainda acesa: é o marco que se vê de qualquer lado da ilha.
func _vigia(k: KitRuina, miudo: KitRuina) -> void:
	var p := VIGIA
	k.torre(p, 5.0, 16, func(i: int) -> float: return p.y + (13.0 if i < 9 or i > 14 else 8.2 + (i % 3) * 1.2), 3)
	k.bloco(p + Vector3(0, 11.0, 0), Vector3(1.6, 1.6, 1.6), KitRuina.FERRO, Color(0.2, 0.19, 0.2), 0.4, 1.3)
	k.bloco(p + Vector3(0, 12.4, 0), Vector3(1.7, 0.5, 1.7), KitRuina.BRASA, Color(0.9, 0.4, 0.1), 0.4, 0.8)
	for i in 4:
		var a := i * TAU / 4.0 + 0.3
		k.trave(p + Vector3(cos(a) * 4.4, 9.0, sin(a) * 4.4), p + Vector3(cos(a) * 0.5, 11.2, sin(a) * 0.5), 0.3, 0.3)
	miudo.entulho(p + Vector3(-5.0, 0, 3.0), 6.0, 40, _chao, 0.9)
	miudo.hera(p + Vector3(0, 1.0, 5.04), 2.2, 7.0, Vector3.BACK)


## Ponte de oito arcos. Os pegões descem abaixo do fundo do mar; a meio, uma torre de portagem por onde se passa.
func _ponte(k: KitRuina, miudo: KitRuina) -> void:
	var de := PONTE_DE
	var ate := PONTE_ATE
	var l := (ate.z - de.z) / ARCOS
	var g := PONTE_MEIA + 0.35
	var y := func(z: float) -> float: return lerpf(de.y, ate.y, (z - de.z) / (ate.z - de.z))
	for i in ARCOS + 1:
		var z := de.z + i * l
		var t: float = y.call(z)
		var ponta := i == 0 or i == ARCOS
		k.bloco(Vector3(de.x, FUNDO - 5.0, z), Vector3(g * 2.0 + 1.0, t - 0.6 - FUNDO + 5.0, 6.0 if ponta else 3.4), KitRuina.SILHARIA, KitRuina.PEDRA_FRIA, 0.0, 0.94)
		k.caixas.append(AABB(Vector3(de.x - g - 0.5, FUNDO - 5.0, z - 1.7), Vector3(g * 2.0 + 1.0, t - 0.5 - FUNDO + 5.0, 3.4)))
		if ponta:
			for lado: float in [-1.0, 1.0]:
				k.pilar(Vector3(de.x + lado * (g + 0.6), t, z), 3.0, 1.1, true, 5.0)
				_lanterna(miudo, Vector3(de.x + lado * (g - 0.55), t + 1.9, z), Vector3(lado * 0.7, 0, 0))
			continue
		for lado: float in [-1.0, 1.0]: # talha-mares
			var a := Vector3(de.x + lado * (g + 0.4), FUNDO, z)
			var bico := a + Vector3(lado * 2.2, 0, 0)
			for s: float in [-1.0, 1.0]:
				k.quad(a + Vector3(0, 0, s * 1.8), bico, bico + Vector3(-lado * 0.6, t - 2.6 - FUNDO, 0), a + Vector3(0, t - 1.8 - FUNDO, s * 1.8), Vector3(lado, 0, s), KitRuina.SILHARIA, KitRuina.PEDRA_FRIA)
	# arcos, tímpanos, tabuleiro e guardas, vão a vão
	var n := 10
	for i in ARCOS:
		var z0 := de.z + i * l
		var a0 := z0 + 1.7
		var a1 := z0 + l - 1.7
		for j in n:
			var s0 := lerpf(a0, a1, float(j) / n)
			var s1 := lerpf(a0, a1, float(j + 1) / n)
			var curva := func(s: float) -> float:
				var q := (s - (a0 + a1) * 0.5) / ((a1 - a0) * 0.5)
				return lerpf(-0.4, float(y.call(s)) - 1.15, sqrt(maxf(1.0 - q * q, 0.0)))
			var h0: float = curva.call(s0)
			var h1: float = curva.call(s1)
			var t0: float = y.call(s0)
			var t1: float = y.call(s1)
			for lado: float in [-1.0, 1.0]:
				var x := de.x + lado * g
				k.quad(Vector3(x, h0, s0), Vector3(x, h1, s1), Vector3(x, t1, s1), Vector3(x, t0, s0), Vector3(lado, 0, 0), KitRuina.SILHARIA, KitRuina.PEDRA)
				var xa := x + lado * 0.1
				k.quad(Vector3(xa, h0, s0), Vector3(xa, h1, s1), Vector3(xa, minf(h1 + 0.6, t1), s1), Vector3(xa, minf(h0 + 0.6, t0), s0), Vector3(lado, 0, 0), KitRuina.TALHADA, KitRuina.CLARA.darkened(0.12 * (j % 2)))
			k.quad(Vector3(de.x - g, h0, s0), Vector3(de.x + g, h0, s0), Vector3(de.x + g, h1, s1), Vector3(de.x - g, h1, s1), Vector3.DOWN, KitRuina.SILHARIA, KitRuina.PEDRA_FRIA)
		var t0: float = y.call(z0)
		var t1: float = y.call(z0 + l)
		k.quad(Vector3(de.x - g, t0, z0), Vector3(de.x + g, t0, z0), Vector3(de.x + g, t1, z0 + l), Vector3(de.x - g, t1, z0 + l), Vector3.UP, KitRuina.CALCADA, KitRuina.PEDRA)
		var passos := 9
		for j in passos:
			var s := z0 + (j + 0.5) * l / passos
			for lado: float in [-1.0, 1.0]:
				var falta := k.sorte.randf() < (0.34 if i in [2, 5] else 0.06)
				var alto := 0.35 if falta else 1.05
				k.bloco(Vector3(de.x + lado * g, float(y.call(s)) - 0.5, s), Vector3(0.5, alto + 0.5, l / passos * 1.01), KitRuina.SILHARIA, KitRuina.PEDRA.lerp(KitRuina.PEDRA_FRIA, k.sorte.randf()))
				if not falta:
					miudo.bloco(Vector3(de.x + lado * g, float(y.call(s)) + alto, s), Vector3(0.64, 0.16, l / passos * 0.98), KitRuina.TALHADA, KitRuina.CLARA)
	# a torre do meio
	var zt := de.z + 4.0 * l
	var yt: float = y.call(zt)
	for lado: float in [-1.0, 1.0]:
		k.bloco(Vector3(de.x + lado * 4.3, FUNDO - 5.0, zt), Vector3(2.6, yt + 11.0 - FUNDO + 5.0 - (3.0 if lado > 0.0 else 0.0), 5.6), KitRuina.SILHARIA, KitRuina.PEDRA, 0.0, 0.97, true)
	var cimo := k.ogiva(Vector3(de.x, yt, zt), 6.0, 3.4, 4.6, 3.0)
	k.caixas.append(AABB(Vector3(de.x - 3.0, yt + 7.6, zt - 2.3), Vector3(6.0, cimo - 7.6, 4.6)))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			if i != 3:
				k.bloco(Vector3(de.x - 4.6 + i * 1.9, yt + cimo if absf(i - 2.0) < 1.5 else yt + (11.0 if i < 2 else 8.0), zt + s * 2.0), Vector3(1.0, 1.1, 0.7))
	_lanterna(miudo, Vector3(de.x + 3.5, yt + 2.9, zt - 3.5), Vector3(0, 0, 0.8))
	_lanterna(miudo, Vector3(de.x - 3.5, yt + 2.9, zt + 3.5), Vector3(0, 0, -0.8))
	miudo.hera(Vector3(de.x - 4.3, yt - 1.0, zt - 2.86), 2.4, 8.0, Vector3.FORWARD)
	miudo.entulho(Vector3(de.x + 1.5, 0, zt + 7.0), 1.6, 12, func(_x: float, z: float) -> float: return y.call(z), 0.5)


## Lanterna de ferro. `preso` vai da lanterna à parede ou ao pilar que segura o braço.
func _lanterna(k: KitRuina, p: Vector3, preso: Vector3) -> void:
	var ferro := Color(0.2, 0.19, 0.2)
	var braco := p + Vector3(0, 0.62, 0)
	k.trave(braco - preso.normalized() * 0.12, braco + preso, 0.07, 0.09, KitRuina.FERRO, ferro)
	k.trave(p + preso + Vector3(0, 0.1, 0), braco + preso * 0.35, 0.05, 0.06, KitRuina.FERRO, ferro)
	k.trave(p + Vector3(0, 0.3, 0), braco, 0.04, 0.04, KitRuina.FERRO, ferro)
	k.bloco(p + Vector3(0, -0.30, 0), Vector3(0.30, 0.06, 0.30), KitRuina.FERRO, Color(0.2, 0.19, 0.2))
	k.bloco(p + Vector3(0, -0.24, 0), Vector3(0.22, 0.42, 0.22), KitRuina.LUME, Color(1.0, 0.62, 0.26))
	k.bloco(p + Vector3(0, 0.18, 0), Vector3(0.38, 0.16, 0.38), KitRuina.FERRO, Color(0.2, 0.19, 0.2), 0.0, 0.4)


## O barco em que se veio: quilha partida, cavernas ao léu, mastro caído e carga pela areia.
func _naufragio(k: KitRuina, miudo: KitRuina) -> void:
	var o := Vector3(-354.0, 0.0, -294.0)
	var b := Basis(Vector3.UP, 0.62) * Basis(Vector3.BACK, 0.22)
	var no := func(x: float, y: float, z: float) -> Vector3: return o + b * Vector3(x, y, z)
	k.trave(no.call(0, -0.5, -9), no.call(0, -0.3, 8), 0.5, 0.6)
	k.trave(no.call(0, -0.3, 8), no.call(0, 3.6, 11.4), 0.5, 0.6)
	var lados := func(z: float, t: float) -> Vector3: # secção do casco: t de 0 (quilha) a 1 (amurada)
		var w := 3.1 * sqrt(maxf(1.0 - pow(absf(z) / 12.0, 2.4), 0.05))
		return Vector3(w * sin(t * PI * 0.5), 3.0 * (1.0 - cos(t * PI * 0.5)) - 0.4, z)
	for i in 9:
		var z := -8.0 + i * 2.0
		for lado: float in [-1.0, 1.0]:
			var ate := 6 if lado < 0.0 or i in [0, 1, 6, 7, 8] else 3 + i % 2
			for j in ate:
				var p: Vector3 = lados.call(z, j / 6.0)
				var q: Vector3 = lados.call(z, (j + 1) / 6.0)
				k.trave(no.call(p.x * lado, p.y, z), no.call(q.x * lado, q.y, z), 0.24, 0.3)
	for j in 5: # o forro que resta
		for i in 8:
			for lado: float in [-1.0, 1.0]:
				if lado > 0.0 and i in [2, 3, 4] or k.sorte.randf() < 0.22:
					continue
				var z0 := -8.0 + i * 2.0
				var a: Vector3 = lados.call(z0, (j + 0.1) / 5.0)
				var c: Vector3 = lados.call(z0 + 2.0, (j + 0.1) / 5.0)
				var e: Vector3 = lados.call(z0 + 2.0, (j + 0.95) / 5.0)
				var f: Vector3 = lados.call(z0, (j + 0.95) / 5.0)
				var fora := b * Vector3(lado, -0.4, 0)
				for s in 2: # as duas faces
					k.quad(no.call(a.x * lado, a.y, a.z) + fora * 0.16, no.call(c.x * lado, c.y, c.z) + fora * 0.16, no.call(e.x * lado, e.y, e.z) + fora * 0.16, no.call(f.x * lado, f.y, f.z) + fora * 0.16, fora if s == 0 else -fora, KitRuina.TABUA, KitRuina.MADEIRA)
	k.trave(Vector3(-348.0, 0.6, -290.0), Vector3(-343.5, 1.5, -279.0), 0.42, 0.42)
	k.trave(Vector3(-347.6, 1.3, -285.6), Vector3(-343.0, 0.9, -287.0), 0.2, 0.2)
	for i in 4:
		k.caixas.append(AABB(o + b * Vector3(0, 0, -7.5 + i * 5.0) - Vector3(2.3, 1.5, 2.3), Vector3(4.6, 3.8, 4.6)))
	for q: Array in [[-343.0, -293.0, 0.3], [-331.0, -285.0, 1.1], [-330.0, -286.4, 0.2], [-345.0, -281.0, 0.8]]:
		var y := _chao(q[0], q[1])
		miudo.bloco(Vector3(q[0], y - 0.15, q[1]), Vector3(0.95, 0.85, 0.95), KitRuina.TABUA, KitRuina.MADEIRA.lightened(0.12), q[2])
		miudo.bloco(Vector3(q[0], y + 0.68, q[1]), Vector3(1.0, 0.08, 1.0), KitRuina.TABUA, KitRuina.MADEIRA, q[2])
	for i in 12:
		var x := -338.0 + miudo.sorte.randf_range(-14, 12)
		var z := -288.0 + miudo.sorte.randf_range(-6, 9)
		if Vector2(x + 338.0, z + 288.0).length() < 2.5:
			continue
		var y := _chao(x, z) + 0.06
		var a := miudo.sorte.randf() * TAU
		miudo.trave(Vector3(x, y, z), Vector3(x + cos(a) * 1.8, y + 0.1, z + sin(a) * 1.8), 0.26, 0.07)

class_name FundoCalcada
extends Node3D
## Uma masmorra: seis salas e os corredores que as ligam, feitas por código a partir da planta da versão web.
## Fica fora do mapa, a grande altura, e fecha-se por todos os lados. Não sabe nada de regras: só de pedra e luz.

const SITIO := Vector3(0, 60, -3000)
const L := 1.25 # lado de uma casa da planta
const BAIXA := 4.0

var tom := Color.GRAY
var luz := Color.WHITE
var brilho := Color.WHITE
## nome -> {x, z, a, b, h}: centro e meias medidas em metros, já no sítio.
var salas := {}
var portoes: Array[StaticBody3D] = []

var _casas := {} # Vector2i -> nome de quem é a casa
var _alto := {}
var _parede: AlvenariaCalcada.Materia
var _chao: AlvenariaCalcada.Materia
var _corpo: StaticBody3D
var _r := RandomNumberGenerator.new()


static func dentro(p: Vector3) -> bool:
	return p.z < -2000.0


func ergue(reg: String, f: Dictionary, i: int) -> void:
	_r.seed = i * 911 + 5
	var t: Dictionary = f.tom
	tom = Color.hex((int(t.p) << 8) | 0xff)
	luz = Color.hex((int(t.luz) << 8) | 0xff)
	brilho = Color.hex((int(f.brilho) << 8) | 0xff)
	var claro := Color(0.36, 0.36, 0.36).lerp(tom, 0.75)
	_parede = AlvenariaCalcada.Materia.new(AlvenariaCalcada.PEDRA, claro)
	_chao = AlvenariaCalcada.Materia.new(AlvenariaCalcada.PEDRA_ESCURA, claro * 0.92)
	_corpo = StaticBody3D.new()
	_corpo.collision_layer = 1 | RelevoMundo.CAMADA_CAMARA
	add_child(_corpo)
	var s := -1 if i % 2 else 1
	_sala("subida", 0, 5, 3, 3, 4.6)
	_sala("combate", 0, 19, 5, 4 if i % 3 == 1 else 5, 5.4)
	_sala("segredo", -s * 15, 19, 3, 3, 4.6)
	_sala("enigma", s * 16, 19, 6, 6, 6.4)
	_sala("guarda", s * 16, 41, 8, 9, 8.6)
	_sala("fonte", s * 16, 57, 3, 3, 6.0)
	for q: Array in [["subida", "combate"], ["combate", "enigma"], ["enigma", "guarda"], ["guarda", "fonte"], ["combate", "segredo"]]:
		_liga(q[0], q[1])
	for dono: String in _alto:
		_pedra(dono)
	for z: float in [28.0, 52.5]:
		portoes.append(_portao(s * 16 * L, z * L))
	_adereca(f.deco)
	_ilumina()


func _sala(nome: String, cx: int, cz: int, a: int, b: int, h: float) -> void:
	salas[nome] = {"x": cx * L, "z": cz * L, "a": (a + 0.5) * L, "b": (b + 0.5) * L, "h": h, "c": Vector2i(cx, cz)}
	_alto[nome] = h
	for x in range(cx - a, cx + a + 1):
		for z in range(cz - b, cz + b + 1):
			_casas[Vector2i(x, z)] = nome


func _liga(p: String, q: String) -> void:
	var a: Vector2i = salas[p].c
	var b: Vector2i = salas[q].c
	var nome := p + "_" + q
	_alto[nome] = BAIXA
	var de := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var ate := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	var lado := Vector2i(1, 0) if a.x == b.x else Vector2i(0, 1)
	for x in range(de.x - lado.x, ate.x + lado.x + 1):
		for z in range(de.y - lado.y, ate.y + lado.y + 1):
			if not _casas.has(Vector2i(x, z)):
				_casas[Vector2i(x, z)] = nome


func _solido(c: Vector3, t: Vector3) -> void:
	var f := BoxShape3D.new()
	f.size = t
	var s := CollisionShape3D.new()
	s.shape = f
	s.position = c
	_corpo.add_child(s)


## Chão, teto e paredes de uma sala ou de um corredor, numa só malha: assim cada uma só recebe as suas luzes.
func _pedra(dono: String) -> void:
	var p := PecasCalcada._st()
	var c := PecasCalcada._st()
	var h: float = _alto[dono]
	var minhas: Array[Vector2i] = []
	for k: Vector2i in _casas:
		if _casas[k] == dono:
			minhas.append(k)
	var de: Vector2i = minhas.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return Vector2i(mini(a.x, b.x), mini(a.y, b.y)))
	var ate: Vector2i = minhas.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return Vector2i(maxi(a.x, b.x), maxi(a.y, b.y)))
	var meio := Vector3((de.x + ate.x) * 0.5 * L, 0, (de.y + ate.y) * 0.5 * L)
	var tam := Vector3((ate.x - de.x + 1) * L, 0, (ate.y - de.y + 1) * L)
	# lajes do chão, ligeiramente desiguais, por cima de uma placa inteira
	PecasCalcada.cx(c, meio + Vector3(0, -0.32, 0), Vector3(tam.x, 0.5, tam.z))
	var n := Vector2i(maxi(int(tam.x / 1.8), 1), maxi(int(tam.z / 1.8), 1))
	for i in n.x:
		for j in n.y:
			var q := Vector3((i + 0.5) / n.x - 0.5, 0, (j + 0.5) / n.y - 0.5) * tam
			PecasCalcada.cx(c, meio + q + Vector3(0, -0.06 + _r.randf() * 0.025, 0), Vector3(tam.x / n.x - 0.05, 0.12, tam.z / n.y - 0.05))
	PecasCalcada.cx(p, meio + Vector3(0, h + 0.3, 0), Vector3(tam.x + 1.0, 0.6, tam.z + 1.0))
	_solido(meio + Vector3(0, -0.5, 0), Vector3(tam.x, 1.0, tam.z))
	_solido(meio + Vector3(0, h + 0.4, 0), Vector3(tam.x + 1.0, 0.8, tam.z + 1.0))
	# paredes: troços seguidos da mesma face juntam-se num só bloco
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var feitas := {}
		for k in minhas:
			if feitas.has(k) or _casas.get(k + d, "") == dono:
				continue
			var outro: String = _casas.get(k + d, "")
			if outro != "" and _alto[outro] >= h:
				continue
			var anda := Vector2i(absi(d.y), absi(d.x))
			var a := k
			while _casas.get(a - anda, "") == dono and _casas.get(a - anda + d, "") == outro:
				a -= anda
			var b := a
			feitas[a] = true
			while _casas.get(b + anda, "") == dono and _casas.get(b + anda + d, "") == outro:
				b += anda
				feitas[b] = true
			var y0 := 0.0 if outro == "" else float(_alto[outro])
			var longo := (absi(b.x - a.x) + absi(b.y - a.y) + 1) * L
			var o := Vector3((a.x + b.x) * 0.5 * L + d.x * (L * 0.5 + 0.35), (y0 + h) * 0.5, (a.y + b.y) * 0.5 * L + d.y * (L * 0.5 + 0.35))
			var t := Vector3(0.7 if d.x else longo + 0.02, h - y0, 0.7 if d.y else longo + 0.02)
			PecasCalcada.cx(p, o, t)
			_solido(o, t)
			if y0 == 0.0: # rodapé e pilastras, para a parede não ser um plano
				var f := Vector3(-d.x, 0, -d.y)
				PecasCalcada.cx(c, Vector3(o.x, 0.18, o.z) + f * 0.42, Vector3(0.16 if d.x else longo, 0.36, 0.16 if d.y else longo))
				var m := int(longo / 3.4)
				for i in m:
					var u := ((i + 0.5) / m - 0.5) * longo
					var w := Vector3(u if d.y else 0.0, 0, u if d.x else 0.0)
					PecasCalcada.cx(p, Vector3(o.x, h * 0.5, o.z) + w + f * 0.5, Vector3(0.34 if d.x else 0.6, h, 0.34 if d.y else 0.6))
					PecasCalcada.cx(c, Vector3(o.x, h - 0.5, o.z) + w + f * 0.62, Vector3(0.6 if d.x else 0.8, 0.3, 0.6 if d.y else 0.8))
	# nervuras no teto das salas
	if salas.has(dono):
		var k := maxi(int(tam.z / 3.4), 1)
		for i in k:
			var z := meio.z + ((i + 0.5) / k - 0.5) * tam.z
			for q in 9:
				var a := PI * (q + 0.5) / 9.0
				PecasCalcada.cx(c, Vector3(meio.x - cos(a) * tam.x * 0.49, h - 1.3 + sin(a) * 1.15, z), Vector3(tam.x * 0.19, 0.3, 0.42), Vector3(0, 0, atan2(cos(a) * 1.15, sin(a) * tam.x * 0.49)))
	var mi := MeshInstance3D.new()
	mi.mesh = PecasCalcada._fecha([p, _parede, c, _chao])
	add_child(mi)


func _portao(x: float, z: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = Vector3(x, 0, z)
	var f := BoxShape3D.new()
	f.size = Vector3(3.9, BAIXA, 0.4)
	var s := CollisionShape3D.new()
	s.shape = f
	s.position.y = BAIXA * 0.5
	b.add_child(s)
	var st := PecasCalcada._st()
	for i in 9:
		PecasCalcada.tubo(st, Vector3((i - 4) * 0.45, 0, 0), Vector3((i - 4) * 0.45, BAIXA, 0), 0.05, 0.05, 6)
	for y: float in [0.6, 2.0, 3.4]:
		PecasCalcada.cx(st, Vector3(0, y, 0), Vector3(3.9, 0.09, 0.09))
	var m := MeshInstance3D.new()
	m.mesh = PecasCalcada._fecha([st, PecasCalcada.ferro()])
	b.add_child(m)
	add_child(b)
	return b


func abre_portao(i: int) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(portoes[i], "position:y", BAIXA - 0.1, 1.8)
	AudioBusManager.toca("portao", portoes[i].global_position)


## Peças soltas junto às paredes, ao gosto de cada terra.
func _adereca(deco: Array) -> void:
	for nome: String in salas:
		if nome in ["subida"]:
			continue
		var s: Dictionary = salas[nome]
		for d: String in deco:
			var n := 7 if nome == "guarda" else 4
			for i in n:
				var lado := _r.randi() % 4
				var u := _r.randf_range(-0.8, 0.8)
				var q := Vector3(s.x + u * s.a, 0, s.z + (1.0 if lado == 0 else -1.0) * (s.b - 1.0)) if lado < 2 else Vector3(s.x + (1.0 if lado == 2 else -1.0) * (s.a - 1.0), 0, s.z + u * s.b)
				if absf(q.x - s.x) < 2.8 or absf(q.z - s.z) < 2.8: # deixa livres as portas
					continue
				_poe(d, q, atan2(s.x - q.x, s.z - q.z), s)


func _poe(d: String, q: Vector3, giro: float, s: Dictionary) -> void:
	var m := MeshInstance3D.new()
	match d:
		"cristais", "gelo", "cogumelos":
			m.mesh = _feixe(d)
			m.scale = Vector3.ONE * _r.randf_range(0.7, 1.5)
		"velas", "ouro", "luas", "folhas", "poca":
			m.mesh = _velas(d)
		"raizes":
			m.mesh = ObjetosQuest.da("raiz")
			m.scale = Vector3(1.0, 1.6, 1.0) * _r.randf_range(0.6, 1.1)
		"lava":
			var st := PecasCalcada._st()
			PecasCalcada.cx(st, Vector3(0, 0.02, 0), Vector3(1.5, 0.05, 2.4))
			m.mesh = PecasCalcada._fecha([st, ObjetosQuest.luz(Color(1.0, 0.32, 0.06), 2.4)])
		"reis", "correntes", "ossos":
			m.mesh = PecasCalcada.da("coluna")
			m.scale = Vector3(0.8, minf((float(s.h) - 0.4) / maxf(m.mesh.get_aabb().size.y, 0.1), 1.4), 0.8)
		"estandartes":
			m.mesh = PecasCalcada.da("estandarte")
		"lancas":
			m.mesh = PecasCalcada.da("lanca_cravada")
		"bigornas":
			m.mesh = ObjetosQuest.da("bigorna")
	if m.mesh == null:
		m.queue_free()
		return
	m.position = q
	m.rotation.y = giro if d in ["estandartes", "raizes"] else _r.randf() * TAU
	add_child(m)


func _feixe(d: String) -> ArrayMesh:
	var a := PecasCalcada._st()
	var b := PecasCalcada._st()
	for i in 6:
		var t := i * 1.9
		var o := Vector3(cos(t), 0, sin(t)) * 0.12 * i
		var h := _r.randf_range(0.5, 1.7)
		if d == "cogumelos":
			PecasCalcada.tubo(a, o * 1.5, o * 1.7 + Vector3(0, h * 0.8, 0), 0.06, 0.04, 6)
			PecasCalcada.roda_em(b, o * 1.7 + Vector3(0, h * 0.72, 0), [[0.0, -0.02], [0.32, 0.0], [0.24, 0.14], [0.0, 0.22]], 9)
		else:
			PecasCalcada.tubo(b, o, o * 2.4 + Vector3(0, h, 0), 0.14, 0.01, 5)
			PecasCalcada.cx(a, o * 1.2, Vector3(0.3, 0.2, 0.3), Vector3(0, t, 0))
	return PecasCalcada._fecha([a, _chao, b, ObjetosQuest.luz(brilho, 0.9)])


func _velas(d: String) -> ArrayMesh:
	var a := PecasCalcada._st()
	var b := PecasCalcada._st()
	for i in 6:
		var o := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * (0.12 + 0.07 * i)
		if d == "ouro":
			PecasCalcada.roda_em(b, o + Vector3(0, 0.02 * i, 0), [[0.0, 0.0], [0.13, 0.0], [0.13, 0.04], [0.0, 0.04]], 8)
			continue
		var h := _r.randf_range(0.15, 0.55)
		PecasCalcada.tubo(a, o, o + Vector3(0, h, 0), 0.05, 0.045, 6)
		PecasCalcada.tubo(b, o + Vector3(0, h, 0), o + Vector3(0, h + 0.13, 0), 0.03, 0.002, 5)
	if d == "ouro":
		return PecasCalcada._fecha([b, PecasCalcada.bronze()])
	return PecasCalcada._fecha([a, PecasCalcada.pano(Color(0.75, 0.70, 0.55)), b, ObjetosQuest.luz(luz, 3.0)])


func _ilumina() -> void:
	for nome: String in salas:
		var s: Dictionary = salas[nome]
		var l: Array = [Vector3(s.x, float(s.h) - 1.6, s.z)] if float(s.a) < 5.0 else [Vector3(s.x - s.a * 0.55, float(s.h) - 2.4, s.z - s.b * 0.5), Vector3(s.x + s.a * 0.55, float(s.h) - 2.4, s.z + s.b * 0.5)]
		for q: Vector3 in l:
			var o := OmniLight3D.new()
			o.position = q
			o.light_color = luz
			o.light_energy = 2.4
			o.omni_range = maxf(s.a, s.b) * 1.7 + 4.0
			o.omni_attenuation = 0.8
			add_child(o)
			var c := MeshInstance3D.new() # o lustre de onde ela sai
			c.mesh = _lustre()
			c.position = q
			add_child(c)


func _lustre() -> ArrayMesh:
	var a := PecasCalcada._st()
	var b := PecasCalcada._st()
	for i in 8:
		var t := TAU * i / 8.0
		var o := Vector3(cos(t), 0, sin(t)) * 0.7
		PecasCalcada.cx(a, o, Vector3(0.08, 0.06, 0.58), Vector3(0, -t, 0))
		PecasCalcada.tubo(b, o + Vector3(0, 0.05, 0), o + Vector3(0, 0.26, 0), 0.04, 0.004, 5)
	PecasCalcada.tubo(a, Vector3.ZERO, Vector3(0, 2.6, 0), 0.02, 0.02, 5)
	return PecasCalcada._fecha([a, PecasCalcada.ferro(), b, ObjetosQuest.luz(luz, 3.2)])


## Um ponto de uma sala, já no mundo. u e v de -1 a 1.
func em(sala: String, u := 0.0, v := 0.0) -> Vector3:
	var s: Dictionary = salas[sala]
	return SITIO + Vector3(s.x + u * s.a, 0.05, s.z + v * s.b)


func na_sala(p: Vector3) -> String:
	var k := Vector2i(roundi((p.x - SITIO.x) / L), roundi((p.z - SITIO.z) / L))
	return _casas.get(k, "")


## O meio de cada casa de chão, visto de cima.
func planta() -> PackedVector2Array:
	var l := PackedVector2Array()
	for k: Vector2i in _casas:
		l.append(Vector2(SITIO.x + k.x * L, SITIO.z + k.y * L))
	return l

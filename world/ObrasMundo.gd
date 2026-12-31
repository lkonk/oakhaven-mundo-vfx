class_name ObrasMundo
extends Node3D
## As construções: cada peça tem três malhas (perto, meio, longe) lidas do disco à medida que se anda.
## As de longe são pequenas e ficam sempre em memória, para os marcos se verem no horizonte.

const PASTA := "res://world/obras/"
const AO_MESMO_TEMPO := 3

class Peca:
	var nome := ""
	var o := Vector3.ZERO
	var meio_ := Vector3.ZERO ## centro da caixa
	var raio := 0.0
	var ate := 300.0
	var tem := [true, false, false]
	var malhas: Array[Mesh] = [null, null, null]
	var a_ler := -1
	var no: MeshInstance3D
	var mostra := -1
	var quer := -1
	var alto := 0.0

	func no_longe() -> float:
		return clampf((raio + alto * 2.0) * 26.0, 0.0, 2600.0)

var pecas: Array[Peca] = []
var material: ShaderMaterial
var rios: Array = []
var alcance := 1.0 ## multiplicador do perfil
var _vez := 0
var _lendo: Array[Peca] = []


func prepara(d: DadosMundo, mat: ShaderMaterial, agua: Material, lava: Material) -> void:
	material = mat
	for q: Dictionary in d.pecas:
		var p := Peca.new()
		var c: AABB = q.caixa
		p.nome = q.nome
		p.o = q.o
		p.meio_ = p.o + c.get_center()
		p.raio = Vector2(c.size.x, c.size.z).length() * 0.5
		p.ate = float(q.ate)
		p.alto = c.size.y
		p.tem = [true, bool(q.meio), bool(q.longe)]
		p.no = MeshInstance3D.new()
		p.no.material_override = mat
		p.no.visible = false
		p.no.position = p.o
		p.no.rotation.y = int(q.get("g", 0)) * PI * 0.5
		p.no.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(p.no)
		pecas.append(p)
	for r: Dictionary in d.rios:
		var n := MeshInstance3D.new()
		n.mesh = load(PASTA + r.nome + ".res")
		n.position = r.o
		n.material_override = lava if r.tipo == "lava" else agua
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 1400.0 + float(r.raio)
		add_child(n)
		rios.append(n)


## Qual das malhas serve a esta distância: 0 perto, 1 meio, 2 longe, -1 nenhuma.
func _qual(p: Peca, olho: Vector3) -> int:
	var d := maxf(Vector2(p.meio_.x - olho.x, p.meio_.z - olho.z).length() - p.raio, 0.0) / alcance
	if d < 95.0:
		return 0
	if d < maxf(260.0, p.ate * 0.7):
		return 1
	# quanto maior, mais longe se vê
	if d < maxf(p.ate * 1.6, p.no_longe()):
		return 2
	return -1


func segue(olho: Vector3, tudo := false) -> void:
	var n := pecas.size() if tudo else maxi(pecas.size() / 12, 1)
	for i in n:
		_vez = (_vez + 1) % pecas.size()
		var p := pecas[_vez]
		p.quer = _qual(p, olho)
		_acerta(p)
	for p: Peca in _lendo.duplicate():
		var c := _caminho(p, p.a_ler)
		var e := ResourceLoader.load_threaded_get_status(c)
		if e == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_lendo.erase(p)
		var qual := p.a_ler
		p.a_ler = -1
		if e == ResourceLoader.THREAD_LOAD_LOADED:
			p.malhas[qual] = ResourceLoader.load_threaded_get(c)
		_acerta(p)
	if _lendo.size() < AO_MESMO_TEMPO:
		var melhor: Peca = null
		var md := 1e18
		for p in pecas:
			if p.quer >= 0 and p.a_ler < 0 and p.malhas[_existe(p, p.quer)] == null:
				var d := p.meio_.distance_squared_to(olho) - p.raio * p.raio
				if d < md:
					md = d
					melhor = p
		if melhor:
			melhor.a_ler = _existe(melhor, melhor.quer)
			ResourceLoader.load_threaded_request(_caminho(melhor, melhor.a_ler))
			_lendo.append(melhor)


static func _existe(p: Peca, q: int) -> int:
	while q > 0 and not p.tem[q]:
		q -= 1
	return q


static func _caminho(p: Peca, q: int) -> String:
	return PASTA + p.nome + ["_p.res", "_m.res", "_l.res"][q]


func _acerta(p: Peca) -> void:
	if p.quer < 0:
		if p.mostra >= 0:
			p.no.visible = false
			p.no.mesh = null
			p.mostra = -1
			p.malhas = [null, null, null]
		return
	var q := _existe(p, p.quer)
	if p.malhas[q] == null:
		# enquanto não chega, serve a que houver
		for r in [q + 1, q - 1, q + 2, q - 2]:
			if r >= 0 and r < 3 and p.malhas[r] != null:
				q = r
				break
		if p.malhas[q] == null:
			return
	if q != p.mostra:
		p.no.mesh = p.malhas[q]
		p.no.visible = true
		p.no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.mostra = q
		if q == _existe(p, p.quer):
			for r in 3:
				if absi(r - q) > 1:
					p.malhas[r] = null


## Quantas peças ainda faltam à volta deste ponto.
func falta(olho: Vector3, raio := 260.0) -> int:
	var n := 0
	for p in pecas:
		if Vector2(p.meio_.x - olho.x, p.meio_.z - olho.z).length() - p.raio < raio and (p.quer < 0 or p.malhas[_existe(p, p.quer)] == null):
			if _qual(p, olho) >= 0:
				n += 1
	return n

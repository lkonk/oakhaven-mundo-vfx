class_name ContactoMundo
extends Node
## A sombra do pé das coisas: um quadro de 128 m à volta de quem joga, com tudo o que toca no chão
## (paredes, alicerces, penedos, troncos) pintado e esbatido. O chão, a relva e o miúdo leem-no em `contacto()`
## (aventura.gdshaderinc). Faz-se fora do fio principal, só quando se anda 24 m.

const LADO := 128.0
const N := 256 ## pontos por lado: meio metro cada
const ANDA := 24.0

var _mapa: MapaMundo
var _flora: FloraMundo
var _tex: ImageTexture
var _em := Vector2(1e9, 0)
var _tarefa := -1
var _feito: Image
var _canto := Vector2.ZERO


func prepara(m: MapaMundo, flora: FloraMundo) -> void:
	name = "Contacto"
	_mapa = m
	_flora = flora
	_tex = ImageTexture.create_from_image(Image.create_empty(N, N, false, Image.FORMAT_R8))


func _exit_tree() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)


## Devolve verdadeiro quando há quadro novo; `quadro()` e `em()` dizem qual.
func segue(p: Vector3) -> bool:
	if _tarefa < 0 and Vector2(p.x, p.z).distance_to(_em) > ANDA:
		_em = Vector2(p.x, p.z)
		var c := (_em - Vector2.ONE * LADO * 0.5).snapped(Vector2.ONE * 0.5)
		_tarefa = WorkerThreadPool.add_task(func() -> void: _feito = pinta(_mapa, _flora, c))
		_canto = c
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		_tex.update(_feito)
		return true
	return false


## Manda outra vez o quadro (os materiais foram refeitos).
func repete() -> void:
	_em = Vector2(1e9, 0)


func pronto() -> bool:
	return _tarefa < 0


func quadro() -> Texture2D:
	return _tex


func em() -> Vector4:
	return Vector4(_canto.x, _canto.y, LADO, 1.0)


## O quadro com canto em `c`: 1 debaixo das paredes, a cair em metro e meio.
static func pinta(m: MapaMundo, flora: FloraMundo, c: Vector2) -> Image:
	var i := Image.create_empty(N, N, false, Image.FORMAT_R8)
	var q := m.d.caixas
	var de := Vector2i(int((c.x - MapaMundo.X0) / 32.0), int((c.y - MapaMundo.Z0) / 32.0))
	for kz in range(maxi(de.y, 0), mini(de.y + 4, MapaMundo.CASAS - 1) + 1):
		for kx in range(maxi(de.x, 0), mini(de.x + 4, MapaMundo.CASAS - 1) + 1):
			var casa := kz * MapaMundo.CASAS + kx
			for k in range(m.d.caixas_em[casa], m.d.caixas_em[casa + 1]):
				var o := k * 7
				var chao := m.chao((q[o] + q[o + 1]) * 0.5, (q[o + 4] + q[o + 5]) * 0.5)
				if q[o + 2] > chao + 0.5 or q[o + 3] < chao + 0.25: # não toca no chão, ou é o próprio piso
					continue
				var a := Vector2i(((Vector2(q[o], q[o + 4]) - c) * 2.0).floor())
				var b := Vector2i(((Vector2(q[o + 1], q[o + 5]) - c) * 2.0).ceil())
				i.fill_rect(Rect2i(a, (b - a).max(Vector2i.ONE)), Color(1, 0, 0))
	for p: Vector3 in m.d.mundo.get("pisados", []): # chão batido: acampamentos, campas
		var r := p.z * 2.0
		var a := (Vector2(p.x, p.y) - c) * 2.0
		if a.x > -r and a.y > -r and a.x < N + r and a.y < N + r:
			for y in range(maxi(int(a.y - r), 0), mini(int(a.y + r) + 1, N)):
				for x in range(maxi(int(a.x - r), 0), mini(int(a.x + r) + 1, N)):
					var f := 1.0 - Vector2(x, y).distance_to(a) / r
					if f > 0.0 and i.get_pixel(x, y).r < 0.7:
						i.set_pixel(x, y, Color(minf(f * 1.8, 0.7), 0, 0))
	if flora:
		for t in flora.copas(Vector3(c.x + LADO * 0.5, 0, c.y + LADO * 0.5), LADO * 0.6):
			var a := Vector2i(((Vector2(t.x, t.z) - c) * 2.0).round()) - Vector2i.ONE
			i.fill_rect(Rect2i(a, Vector2i(2, 2)), Color(0.9, 0, 0))
	# esbate: encolhe para metade duas vezes e volta a abrir
	i.resize(N / 2, N / 2, Image.INTERPOLATE_BILINEAR)
	i.resize(N / 4, N / 4, Image.INTERPOLATE_BILINEAR)
	i.resize(N, N, Image.INTERPOLATE_CUBIC)
	return i

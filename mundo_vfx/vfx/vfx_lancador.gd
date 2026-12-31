class_name VfxLancador
extends Node3D
## Lança poderes e reaproveita-os (sem instanciar no meio do combate).
##   $Vfx.lanca(0, heroi.global_position, inimigo.global_position)

signal impacto(posicao: Vector3, raio: float, poder: VfxPoder)
signal abalo(forca: float)

@export var poderes: Array[PackedScene] = []
## Opcional: função func(x, z) -> float com a altura do chão. Sem ela, o chão é y = altura do alvo.
var altura_do_chao: Callable

var _livres := {}


## Quantas instâncias da reserva pesa um poder com cena própria. Zero fora do jogo completo.
@export var peso := 0
## Faz os poderes sem cena (índices acima da lista): func(indice) -> VfxPoder.
var fabrica: Callable
## Índices com cena própria que o jogo já desenha pela `fabrica`.
var refeitos: Array[int] = []


## `quem` é quem lança: os poderes que andam com o herói seguem-no.
func lanca(indice: int, de: Vector3, ate: Vector3, quem: Node3D = null) -> VfxPoder:
	var p := _tira(indice)
	p.dono = quem
	if _tem_cena(indice) and peso > 0:
		p.lugares = PoolManager.reserva_lugares(peso)
	var chao := altura_do_chao
	if not chao.is_valid():
		var y := ate.y
		chao = func(_x: float, _z: float) -> float: return y
	p.lanca(de, ate, chao)
	return p


## Desenha cada poder uma vez, longe da vista, para os shaders compilarem antes do combate.
func aquece() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	for i in poderes.size():
		if not _tem_cena(i):
			continue
		var em := c.global_position - c.global_basis.z * 60.0 - c.global_basis.y * 80.0
		var p := lanca(i, em, em)
		await get_tree().process_frame
		await get_tree().process_frame
		p.para()


func _tem_cena(indice: int) -> bool:
	return indice < poderes.size() and indice not in refeitos


func _tira(indice: int) -> VfxPoder:
	var l: Array = _livres.get_or_add(indice, [])
	for p: VfxPoder in l:
		if not p.ativo:
			return p
	var novo: VfxPoder = poderes[indice].instantiate() if _tem_cena(indice) else fabrica.call(indice)
	novo.indice = indice
	add_child(novo)
	novo.terminou.connect(func() -> void:
		PoolManager.liberta_lugares(novo.lugares)
		novo.lugares = 0)
	novo.impacto.connect(func(pos: Vector3, r: float) -> void: impacto.emit(pos, r, novo))
	novo.abalo.connect(func(f: float) -> void: abalo.emit(f))
	l.append(novo)
	return novo

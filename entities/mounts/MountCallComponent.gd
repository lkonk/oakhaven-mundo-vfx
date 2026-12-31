class_name MountCallComponent
extends Node
## A chamada: o assobio, donde ela vem e como chega. Se não estiver por perto, nasce fora da imagem, já a galope,
## num sítio donde haja caminho até quem chama; ouve-se antes de se ver. Trava ao chegar e fica de lado, pronta a montar.
## Quem chama a correr não precisa de parar: ela põe-se ao lado, à mesma pressa.

signal assobiou
signal chegou
signal nao_chega

const PERTO := 48.0
## Ângulos em volta de quem chama, contados das costas da câmera: os lados primeiro, entram mais cedo na imagem.
const VOLTAS: Array[float] = [1.15, -1.15, 0.85, -0.85, 1.45, -1.45, 0.5, -0.5, 0.2, -0.2, 1.8, -1.8, 2.1, -2.1]

var m: Montaria
## Lado de quem chama por onde encosta: 1 é a direita.
var lado := 1.0
var calma := false

var _t := 0.0
var _responde := 0.0
var _perto_t := 0.0
var _empata := 0.0
var _melhor := 99.0
var _travou := false


func liga(dona: Montaria) -> void:
	m = dona


## Devolve false se não há por onde vir.
func assobia() -> bool:
	var h := m.jogo.heroi
	AudioBusManager.toca("assobio", h.global_position)
	assobiou.emit()
	var p := m.global_position
	if p.distance_to(h.global_position) > PERTO or not _caminho(p, h.global_position):
		if not _nasce_longe():
			nao_chega.emit()
			return false
	_comeca()
	return true


func _comeca() -> void:
	m.est = Montaria.Est.VEM
	_t = 0.0
	_perto_t = 0.0
	_empata = 0.0
	_melhor = 999.0
	_travou = false
	_responde = 0.5
	calma = false
	var h := m.jogo.heroi
	lado = 1.0 if (m.global_position - h.global_position).dot(h.global_basis.x) >= 0.0 else -1.0


## Sem ninguém chamar: volta para perto, sem pressa.
func regressa() -> void:
	_comeca()
	_responde = 0.0
	calma = true


## Onde encosta: ao lado de quem chama e um pouco à frente do que ele anda.
func ponto() -> Vector3:
	var h := m.jogo.heroi
	var plana := h.velocity * Vector3(1, 0, 1)
	var p := h.global_position + h.global_basis.x * lado * 1.75 + plana * 0.55
	return p


## Um passo da aproximação: devolve (rumo pedido, velocidade pedida, 1 se é para travar a fundo).
func quadro(delta: float) -> Vector3:
	var h := m.jogo.heroi
	_t += delta
	if _responde > 0.0:
		_responde -= delta
		if _responde <= 0.0:
			m.voz(-3.0)
	var corre := (h.velocity * Vector3(1, 0, 1)).length()
	var ate := (ponto() - m.global_position) * Vector3(1, 0, 1)
	var d := ate.length()
	var dele := (h.global_position - m.global_position) * Vector3(1, 0, 1)
	if calma and d < 6.0:
		m.est = Montaria.Est.SOLTO
		return Vector3(m.rumo, 0.0, 0.0)
	if d < 1.1 or dele.length() < 2.3:
		if corre < 1.0: # chegou: fica de lado, virada para onde ele olha
			if m.v < 1.2:
				m.est = Montaria.Est.SOLTO
				chegou.emit()
			return Vector3(m.rumo, 0.0, 1.0)
		_perto_t += delta
		if _perto_t > m.dados.ao_lado:
			m.est = Montaria.Est.SOLTO
		return Vector3(h.rotation.y, corre + 0.2, 0.0)
	# vê se anda a ganhar caminho; senão dá a volta por outro lado
	if d < _melhor - 0.5 or corre > 3.0:
		_melhor = minf(d, _melhor)
		_empata = 0.0
	else:
		_empata += delta
	if _empata > 1.6 or _t > 20.0:
		if _t <= 20.0 and _nasce_longe():
			_comeca()
		else:
			m.est = Montaria.Est.SOLTO
			return Vector3(m.rumo, 0.0, 0.0)
	var quer := corre + sqrt(2.0 * m.dados.solta * 2.6 * maxf(d - 0.9, 0.0)) + 1.0
	var rumo := atan2(-ate.x, -ate.z)
	var trava := 0.0
	if corre < 1.0 and m.v > 6.0 and d < m.fisica.para_em() + 1.6:
		trava = 1.0
		if not _travou:
			_travou = true
			m.escorrega()
	return Vector3(rumo, minf(quer, m.dados.chega_v if not calma else m.dados.trote), trava)


## Há chão contínuo e nada pelo meio?
func _caminho(a: Vector3, b: Vector3) -> bool:
	var mundo := m.jogo.mundo
	var n := maxi(2, int(a.distance_to(b) / 2.0))
	var antes := a.y
	var espaco := m.get_world_3d().direct_space_state
	var p := a
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		q.y = mundo.altura(q.x, q.z)
		if absf(q.y - antes) > 1.5 or q.y < Montaria.FUNDO:
			return false
		var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.3, 0), q + Vector3(0, 1.3, 0), 1, [m.get_rid()])
		if not espaco.intersect_ray(r).is_empty():
			return false
		antes = q.y
		p = q
	return true


## Está na imagem? Conta com folga o tamanho do corpo; atrás de uma parede não se vê.
func na_imagem(p: Vector3) -> bool:
	var c := m.jogo.camara.lente
	var centro := p + Vector3(0, 1.2, 0)
	var de := centro - c.global_position
	var l := c.global_basis.inverse() * de
	if l.z > 1.5:
		return false
	var tela := c.get_viewport().get_visible_rect().size
	var meia_v := tan(deg_to_rad(c.fov) * 0.5)
	var meia_h := meia_v * tela.x / maxf(tela.y, 1.0)
	if absf(l.x) - 2.6 > -l.z * meia_h:
		return false
	var r := PhysicsRayQueryParameters3D.create(c.global_position, centro + Vector3(0, 0.9, 0), 1, [m.get_rid()])
	return m.get_world_3d().direct_space_state.intersect_ray(r).is_empty()


func _nasce_longe() -> bool:
	var h := m.jogo.heroi.global_position
	var costas := m.jogo.camara.vista() + PI
	for com_caminho: bool in [true, false]: # primeiro com caminho direto; se não houver, à volta do obstáculo
		for d: float in m.dados.nasce:
			if not com_caminho and d > 25.0:
				continue
			for a in VOLTAS:
				var x := h.x - sin(costas + a) * d
				var z := h.z - cos(costas + a) * d
				var p := Vector3(x, m.jogo.mundo.altura(x, z), z)
				if p.y < MapaMundo.MAR - 0.1 or absf(p.y - h.y) > 9.0 or not m.jogo.mundo.mapa.dentro(p):
					continue
				if m.ocupado(p) or na_imagem(p) or com_caminho and not _caminho(p, h):
					continue
				var para := h - p
				m.poe(p, atan2(-para.x, -para.z))
				m.fisica.v = m.dados.canter
				m.fisica.plana = m.fisica.frente() * m.fisica.v
				return true
	return false

class_name HudRoot
extends CanvasLayer
## A interface inteira. O mundo ocupa o ecrã todo; cada peça vive dentro da margem segura e só se
## redesenha quando o que mostra muda. O resto do jogo fala apenas com este nó.

## Tudo o que se diz ao jogador passa por esta fila: um texto de cada vez.
@onready var avisos: NotificationQueue = $Fila
@onready var etiquetas: EtiquetasHud = $Etiquetas
@onready var barras: BarrasHud = $Barras
@onready var minimapa: MinimapaHud = $Minimapa
@onready var chamada: NpcCallChip = $Chamada
@onready var comandos: ComandosHud = $Comandos
@onready var textos: AvisosHud = $Avisos
@onready var painel: PainelCalcada = $Painel
@onready var _veu: ColorRect = $Veu

var jogo: JogoCalcada
## Há uma partida a correr (ou em pausa). No início está desligado.
var ligado := false
## 0 em luta; sobe até 1 com tudo calmo.
var calma := 0.0

var _pecas: Array[PecaHud] = []
var _a_vista := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j
	_pecas.assign([etiquetas, barras, minimapa, chamada, comandos, textos])
	for p in _pecas:
		p.hud = self
		p.prende(j)
		p.visible = false


func liga(sim: bool) -> void:
	ligado = sim
	_a_vista = 0.0
	for p in _pecas:
		p.visible = sim
		p.recomeca()
	avisos.limpa()
	if not jogo.mestre.chefe_mudou.is_connected(barras.novo_chefe):
		jogo.mestre.chefe_mudou.connect(barras.novo_chefe)


## Tapa ou destapa o ecrã nas viagens.
func cobre(sim: bool) -> void:
	comandos.recomeca()
	_veu.visible = true
	var m: ShaderMaterial = _veu.material
	m.set_shader_parameter("proporcao", comandos.size.x / maxf(comandos.size.y, 1.0))
	var t := create_tween()
	t.tween_method(func(k: float) -> void: m.set_shader_parameter("k", k), 0.0 if sim else 1.0, 1.0 if sim else 0.0, 0.55 if sim else 0.8)
	await t.finished
	if not sim:
		_veu.visible = false


## `icone` só nas descobertas: o do lugar, por cima do nome.
func titulo(nome: String, frase := "", icone := "") -> void:
	avisos.titulo(nome, frase, icone)


func aviso(texto: String) -> void:
	avisos.aviso(texto)


func nota(texto: String, qual: String) -> void:
	avisos.nota(texto, qual)


## Deita fora o que ainda esperava vez: já passou a hora de o dizer.
func esquece() -> void:
	avisos.esquece()


func numero(onde: Vector3, dano: float) -> void:
	etiquetas.numero(onde, dano)


func sangra(q: float) -> void:
	etiquetas.sangra(q)


func com_quem() -> MoradorCalcada:
	return painel.com


func _process(delta: float) -> void:
	if not ligado:
		return
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.1) # a pausa do golpe não congela a interface
	var h := jogo.heroi
	var luta := h.preso or h.estado == HeroiCalcada.E.GOLPE or h._repouso < 4.0
	calma = move_toward(calma, 0.0 if luta else 1.0, delta * (3.0 if luta else 0.7))
	if jogo.a_correr: # com o ecrã coberto o tempo de leitura não conta
		avisos.quadro(delta)
	_a_vista = 0.0 if painel.tapa() else move_toward(_a_vista, 0.0 if painel.aberto() else 1.0, delta * 6.0)
	for p in _pecas:
		p.avanca(delta)
		p.visible = _a_vista > 0.0
		p.modulate.a = _a_vista

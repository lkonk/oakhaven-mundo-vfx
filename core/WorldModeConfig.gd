class_name WorldModeConfig
extends RefCounted
## O modo do jogo, num só sítio: exploração aberta, sem cerco, sem ondas, sem contagem de noites.
## Aqui também está escrito o que deixou de valer (SUPERSEDED) e o que nunca mais se carrega (DEPRECATED_PATHS).
## O mesmo, para ler sem abrir o jogo: PROJECT_MEMORY.md e world/world_memory.json.

const ACTIVE_WORLD_ID := "calcada_aberta_01"
const ACTIVE_SEED := 731_190_426
const PROGRESSION_MODE := "OPEN_LEGACY_ER"
const VISUAL_STYLE := "cel_shading_dark_adventure_fantasy"
const WORLD_SIZE_M := 4096.0
const ENTRY_SCENE_PATH := "res://world/scenes/OpenWorldEntry.tscn"

## Marcos da calçada, e badalos da Sé, que abrem o encontro com Ausenda.
const MARCOS := 5
const BADALOS_PARA_AUSENDA := 1
const BADALOS := 3

## SUPERSEDED: o que era do cerco e saiu do jogo. nome -> o que o substitui.
## Só serve para abrir partidas antigas e para a prova `jornada`; nenhuma regra lê daqui.
const SUPERSEDED := {
	"campos_da_partida": {"portao": "nada: o portão é uma ruína aberta", "livre": "nada: o mundo é sempre livre"},
	"obras": {"grade": "ferro devolvido", "estacas": "ferro devolvido", "soldado": "ferro devolvido", "azeite": "ferro devolvido", "balista": "ferro devolvido"},
	"fases": {"manha": "dia: já não há livro da manhã nem contas da noite"},
	"finais": {"caiu": "nada: não há derrota por queda de muralha", "triste": "nada: a gente da Portagem não é um prazo"},
	"cenas": {"PortagemDefenseEntry.tscn": "res://world/scenes/OpenWorldEntry.tscn"},
	"regras": {"ondas da noite": "encontros e guardas de cada lugar", "relógio de sete noites": "dia e noite como ambiente", "legado HTML5/Three.js": "Godot 4, só"},
}
## Ferro que volta por cada obra de cerco que a partida antiga tivesse.
const FERRO_POR_OBRA := 6

## Caminhos do legado. Estão em `_archive`, que tem `.gdignore`: o Godot nem os vê, e ninguém os pode instanciar.
const DEPRECATED_PATHS: Array[String] = [
	"res://_archive/legacy_html_spawn/",
	"res://world/scenes/PortagemDefenseEntry.tscn",
	"res://principal.tscn",
	"res://core/vigilia_calcada.gd",
	"res://ferramentas/web/",
	"res://ferramentas/testes/cenas/noites.gd",
	"res://ferramentas/testes/cenas/semana.gd",
]


## Verdadeiro se um caminho é do legado e não se pode carregar.
static func deprecated(caminho: String) -> bool:
	return DEPRECATED_PATHS.any(func(q: String) -> bool: return caminho == q or q.ends_with("/") and caminho.begins_with(q))


## Traz uma partida do tempo do cerco (versão 1) para o mundo aberto. As obras da muralha voltam em ferro.
static func migra_partida(velha: Dictionary) -> Dictionary:
	var d := velha.duplicate(true)
	var n := 0
	var obras: Dictionary = d.get("obras", {})
	for o: String in SUPERSEDED.obras:
		n += int(obras.get(o, 0))
		obras.erase(o)
	d.obras = obras
	d.ferro = int(d.get("ferro", 0)) + n * FERRO_POR_OBRA
	var dia := maxi(int(d.get("dia", 1)), 1)
	d.ciclo = dia # os lugares limpos hoje continuam em silêncio até ao próximo descanso
	d.chegados = dia - 1
	d.caravana = {}
	d.fase = "dia"
	d.relogio = 0.0
	d.acabou = false
	d.gente = maxi(int(d.get("gente", 20)), 1)
	for c: String in SUPERSEDED.campos_da_partida:
		d.erase(c)
	return d


## O mapa novo de 4 x 4 km: as moedas caídas num sítio que já não existe voltam à bolsa.
static func migra_mapa(velha: Dictionary) -> Dictionary:
	var d := velha.duplicate(true)
	var caidas: Dictionary = d.get("perdidas", {})
	d.moedas = int(d.get("moedas", 0)) + int(caidas.get("n", 0))
	d.perdidas = {}
	return d

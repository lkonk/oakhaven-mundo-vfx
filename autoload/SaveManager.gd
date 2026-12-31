extends Node
## Guarda a campanha: ficheiro à parte, conferência, cópias rotativas e só depois a troca.
## No ensaio nenhuma função daqui escreve ou apaga: a tranca está em `_commit` e em `apaga`, não em quem chama.
## Se o disco falhar, a partida fica à espera e tenta-se de novo, cada vez com mais intervalo.
## O ficheiro leva a soma de controlo do próprio texto, por isso não depende da versão do Godot.
## Partidas do tempo do cerco abrem na mesma: quem as traz para o mundo aberto é WorldModeConfig.migra_partida.
## Também passa a partida de um aparelho para outro em texto (Base64).

signal saved
signal save_failed(motivo: String)

const CAMINHO := "user://save_campaign.json"
const COPIA := "user://save_campaign.bak.json"
## A partida tal como acabou o dia anterior.
const COPIA_DIA := "user://save_campaign.day.json"
const NOVO := "user://save_campaign.tmp.json"
const ESTRAGADO := "user://save_campaign.corrupt.json"
## Nome usado até 30/12/2026. Lê-se uma vez e passa para o novo.
const ANTIGOS: Array[String] = ["user://calcada_partida.json", "user://calcada_partida.json.bak"]
const VERSAO := 2
## Espera antes de cada nova tentativa, em segundos: 0,5, 1, 2, 4… até 30.
const RECUO := 0.5
const RECUO_MAX := 30.0
## Ao fim de quantas falhas seguidas se avisa quem joga.
const AVISA := 3

var _por_gravar := "" # a última partida que o disco recusou
var _falhas := 0
var _relogio: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_relogio = Timer.new()
	_relogio.one_shot = true
	_relogio.timeout.connect(_tenta)
	add_child(_relogio)
	GameState.training_changed.connect(func(sim: bool) -> void:
		if not sim:
			_tenta())


## A aplicação vai para o fundo ou fecha: é a última oportunidade.
func _notification(o_que: int) -> void:
	if o_que in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_tenta()


## Há uma partida que ainda não chegou ao disco?
func em_falta() -> bool:
	return _por_gravar != ""


static func recuo(falhas: int) -> float:
	return minf(RECUO * pow(2.0, maxi(falhas - 1, 0)), RECUO_MAX)


func existe() -> bool:
	return le() != null


func grava() -> bool:
	if GameState.is_training_area or not GameState.em_campanha:
		return false
	return _commit(_embrulha(GameState.partida))


func le() -> Partida:
	for c: String in [CAMINHO, COPIA, COPIA_DIA]:
		var p := _abre(_texto(c))
		if p:
			return p
	for c in ANTIGOS:
		var j: Variant = _json(_texto(c))
		if j is Dictionary:
			var p := Partida.de_dicionario(j)
			if p:
				return p
	return null


func apaga() -> void:
	if GameState.is_training_area:
		return
	_esquece()
	for c: String in [CAMINHO, COPIA, COPIA_DIA, NOVO] + ANTIGOS:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


## A campanha em texto, para colar noutro aparelho. Vazio se não houver nenhuma.
func exporta() -> String:
	var p := GameState.partida if GameState.em_campanha and not GameState.is_training_area else le()
	return Marshalls.utf8_to_base64(_embrulha(p)) if p else ""


## Devolve "" se correu bem, ou o motivo.
func importa(texto: String) -> String:
	if GameState.is_training_area:
		return "No ensaio não se mexe na partida."
	texto = texto.strip_edges()
	if texto.length() < 40:
		return "Não há nenhuma partida copiada."
	for i in texto.length(): # o Godot escreve um erro na consola se lhe derem outra coisa
		var c := texto.unicode_at(i)
		if not (c >= 48 and c <= 57 or c >= 65 and c <= 90 or c >= 97 and c <= 122 or c in [43, 47, 61]):
			return "Este texto não é uma partida."
	var dentro := Marshalls.base64_to_utf8(texto)
	if _abre(dentro) == null:
		return "A partida copiada está incompleta."
	return "" if _commit(dentro) else "Não foi possível guardar."


# ---------- Por dentro ----------

func _embrulha(p: Partida) -> String:
	var carga := JSON.stringify(p.para_dicionario())
	return JSON.stringify({"versao": VERSAO, "checksum": carga.sha256_text(), "campanha": carga}, "\t")


## Lê o embrulho. Só devolve partida se a versão, a soma e a estrutura estiverem certas.
func _abre(texto: String) -> Partida:
	var j: Variant = _json(texto)
	if not j is Dictionary or int(j.get("versao", 0)) > VERSAO or not j.get("campanha") is String:
		return null
	var carga: String = j.campanha
	if carga.sha256_text() != j.get("checksum", ""):
		return null
	var d: Variant = _json(carga)
	return Partida.de_dicionario(d) if d is Dictionary else null


## O único sítio que escreve a partida no disco.
func _commit(texto: String) -> bool:
	if GameState.is_training_area:
		return false
	var motivo := _escreve(texto)
	if motivo == "":
		_esquece()
		saved.emit()
		return true
	_por_gravar = texto
	_falhas += 1
	if _falhas == AVISA:
		save_failed.emit(motivo)
	_relogio.start(recuo(_falhas))
	return false


func _tenta() -> void:
	if _por_gravar != "":
		_commit(_por_gravar)


func _esquece() -> void:
	_por_gravar = ""
	_falhas = 0
	if _relogio:
		_relogio.stop()


## Escreve à parte, confere, guarda a cópia e troca. Devolve "" ou o motivo da falha.
func _escreve(texto: String) -> String:
	var f := FileAccess.open(NOVO, FileAccess.WRITE)
	if f == null:
		return "Sem espaço para guardar"
	f.store_string(texto)
	f.close()
	if _texto(NOVO) != texto:
		return "A partida não ficou bem escrita"
	if FileAccess.file_exists(CAMINHO):
		# só uma partida inteira vai para a cópia; uma estragada nunca tapa a cópia boa
		var velha := _abre(_texto(CAMINHO))
		if velha:
			var nova := _abre(texto)
			if nova and nova.dia != velha.dia:
				DirAccess.copy_absolute(CAMINHO, COPIA_DIA)
			DirAccess.copy_absolute(CAMINHO, COPIA)
		else:
			DirAccess.copy_absolute(CAMINHO, ESTRAGADO)
	if DirAccess.rename_absolute(NOVO, CAMINHO) != OK:
		return "Não foi possível trocar o ficheiro"
	return ""


func _texto(caminho: String) -> String:
	return FileAccess.get_file_as_string(caminho) if FileAccess.file_exists(caminho) else ""


func _json(texto: String) -> Variant:
	if texto == "":
		return null
	var j := JSON.new()
	return j.data if j.parse(texto) == OK else null

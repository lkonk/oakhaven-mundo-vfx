extends Node
## Guarda a campanha: ficheiro à parte, conferência, cópia rotativa e só depois a troca.
## O ficheiro leva a soma de controlo do próprio texto, por isso não depende da versão do Godot.
## Também passa a partida de um aparelho para outro em texto (Base64).

signal saved
signal save_failed(motivo: String)

const CAMINHO := "user://save_campaign.json"
const COPIA := "user://save_campaign.bak.json"
const NOVO := "user://save_campaign.tmp.json"
const ESTRAGADO := "user://save_campaign.corrupt.json"
## Nome usado até 30/12/2026. Lê-se uma vez e passa para o novo.
const ANTIGOS: Array[String] = ["user://calcada_partida.json", "user://calcada_partida.json.bak"]
const VERSAO := 2


func existe() -> bool:
	return le() != null


func grava() -> bool:
	if GameState.is_training_area or not GameState.em_campanha:
		return false
	return _commit(_embrulha(GameState.partida))


func le() -> Partida:
	for c: String in [CAMINHO, COPIA]:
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
	for c: String in [CAMINHO, COPIA, NOVO] + ANTIGOS:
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


func _commit(texto: String) -> bool:
	var f := FileAccess.open(NOVO, FileAccess.WRITE)
	if f == null:
		save_failed.emit("Sem espaço para guardar")
		return false
	f.store_string(texto)
	f.close()
	if _texto(NOVO) != texto:
		save_failed.emit("A partida não ficou bem escrita")
		return false
	if FileAccess.file_exists(CAMINHO):
		# só uma partida inteira vai para a cópia; uma estragada nunca tapa a cópia boa
		if _abre(_texto(CAMINHO)):
			DirAccess.copy_absolute(CAMINHO, COPIA)
		else:
			DirAccess.copy_absolute(CAMINHO, ESTRAGADO)
	if DirAccess.rename_absolute(NOVO, CAMINHO) != OK:
		save_failed.emit("Não foi possível trocar o ficheiro")
		return false
	saved.emit()
	return true


func _texto(caminho: String) -> String:
	return FileAccess.get_file_as_string(caminho) if FileAccess.file_exists(caminho) else ""


func _json(texto: String) -> Variant:
	if texto == "":
		return null
	var j := JSON.new()
	return j.data if j.parse(texto) == OK else null

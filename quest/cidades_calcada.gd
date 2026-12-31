class_name CidadesCalcada
extends Node3D
## A gente das outras cidades: quem forja, quem vende, quem tem recados e quem só anda na rua.
## Nascem uma a uma quando se chega perto e recolhem-se quando se vai embora.

## id: [x, z, [[quem, nome, serviço, dx, dz, pose, fala, outra fala]]]. As medidas são a partir do meio do pátio, nove metros para dentro da muralha.
const LISTA := {
	"penhalta": [444, 2714, [
		["ferreiro", "Rodrigo, ferreiro de Penhalta", "forja", -6.0, -3.0, "bracos_cruzados", "Aqui o ferro parte com o frio. Bato-lhe duas vezes por cada uma das tuas.", "A pedra desta serra é boa. A gente é que já foi mais."],
		["taberneira", "Aldonça, das peles", "loja", 5.0, -2.0, "falar", "Lã, sebo e facas. O que não aquece, corta.", "Se vires neve azul, não a comas."],
		["guarda", "Mem, da ronda alta", "recado", 0.0, 6.0, "guarda", "Vejo a tua calçada daqui, em dias limpos. À noite prefiro não olhar.", "Há sempre trabalho para quem desce."]]],
	"rubral": [544, 1450, [
		["ferreiro", "Gonçalo, dos foles", "forja", -5.0, 3.0, "bracos_cruzados", "Neste chão nem preciso de carvão. Pouso o ferro e espero.", "Queimaram-me a oficina três vezes. Agora fiz-la de pedra."],
		["moca", "Inês, das romãs", "loja", 5.0, -3.0, "falar", "Romãs, turfa e boatos. Os boatos são de graça.", "Dizem que as papoilas crescem onde alguém não se quis render."],
		["guarda", "Lourenço, sem capitão", "recado", 1.0, -6.0, "guarda", "Ainda faço a ronda. Ninguém me disse para parar.", "Se fores ao Arco-Mãe, vai de dia."]]],
	"vidral": [876, 1846, [
		["anciao", "Teotónio, vidreiro", "forja", -4.0, -4.0, "parado", "O vidro e a lâmina pedem o mesmo: calor, paciência e medo.", "Um espelho bem feito não mente. Os outros são piores."],
		["taberneira", "Beatriz, dos frascos", "loja", 5.0, 2.0, "falar", "Encho-te o frasco. Não perguntes com quê até o beberes.", "A floresta azul anda a comer os caminhos."],
		["moca", "Filipa, que lê reflexos", "recado", 0.0, 6.5, "bracos_cruzados", "Vi-te chegar ontem, no vidro. Vinhas mais cansado.", "Há recados que só um estranho aceita."]]],
	"altalua": [664, 2346, [
		["ferreiro", "Duarte, das velas", "forja", -6.0, 2.0, "bracos_cruzados", "Forjo de noite, com a lua a fazer de fole.", "O aço fica mais claro. Não sei se melhor."],
		["cinzeira", "Irmã Clara", "livro", 0.0, -6.0, "parado", "Guardamos os nomes dos que desceram à água. O livro é o mesmo em todo o lado.", "Dorme cá, se quiseres. A lua não entra pelas janelas de dentro."],
		["taberneira", "Mafalda, do pão branco", "loja", 5.5, -1.0, "falar", "Farinha de lua não há. Mas há pão, e hoje quase não brilha.", "Os lobos sentam-se à porta e esperam. São educados."]]],
	"carvalhosa": [1380, 1990, [
		["ferreiro", "Nuno, lenhador que aprendeu", "forja", -5.0, -3.0, "bracos_cruzados", "Trocava machados por pregos. Agora troco pregos por quem me ajude.", "Não cortes nada que ainda respire."],
		["moca", "Teresa, das castanhas", "loja", 5.0, 3.0, "falar", "Castanhas, ferro velho e um chapéu que foi do meu avô.", "Aqui é outubro. Também era ontem."],
		["anciao", "Vasco, o que conta folhas", "recado", 0.0, 6.0, "sentado", "Faltam quarenta e duas para o inverno. Faltam sempre quarenta e duas.", "Queres trabalho? O Carvalho paga mal, eu pago pior."]]]}

var jogo: JogoCalcada
var _gente := {} # cidade -> Array de moradores
var _t := 0.0


func prepara(j: JogoCalcada) -> void:
	jogo = j


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.3 or jogo == null or not jogo.pronto or not jogo.a_correr:
		return
	_t = 0.0
	var h := Vector2(jogo.heroi.global_position.x, jogo.heroi.global_position.z)
	for id: String in LISTA:
		var c: Array = LISTA[id]
		var d := h.distance_to(Vector2(c[0], c[1]))
		if d < 110.0 and (_gente.get(id, []) as Array).size() < (c[2] as Array).size():
			_nasce(id)
			return
		elif d > 150.0 and _gente.has(id):
			for m: Node in _gente[id]:
				m.queue_free()
			_gente.erase(id)


func _nasce(id: String) -> void:
	if not _gente.has(id):
		_gente[id] = []
	var c: Array = LISTA[id]
	var g: Array = c[2][_gente[id].size()]
	var q := jogo.mundo.pousa(c[0] + g[3], c[1] - 9.0 + g[4], 0.8) # dentro dos muros
	var m := MoradorCalcada.new()
	m.ficha = {"quem": g[0], "nome": g[1], "servico": g[2], "rotina": [[q.x, q.z, g[5], 60.0, rad_to_deg(atan2(q.x - c[0], q.z - c[1] + 9.0))]], "falas": [g[6], g[7]]}
	add_child(m)
	m.prepara(jogo)
	_gente[id].append(m)


func usaveis(prova: Callable) -> void:
	for id: String in _gente:
		for m: MoradorCalcada in _gente[id]:
			prova.call(m.global_position, "Falar com " + String(m.ficha.nome).get_slice(",", 0), jogo.painel.conversa.bind(m), 2.8)

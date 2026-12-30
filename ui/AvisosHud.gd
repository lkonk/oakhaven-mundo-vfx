class_name AvisosHud
extends PecaHud
## A vista da NotificationQueue: um texto de cada vez, no terço de cima, com uma sombra macia por trás.


func avanca(_delta: float) -> void:
	var n := hud.avisos.agora
	assina([n.get("texto", ""), n.get("vezes", 0), int(hud.avisos.forca() * 60.0), jogo.heroi.preso, margem])


func _draw() -> void:
	if not jogo or not hud.ligado:
		return
	var n := hud.avisos.agora
	var k := hud.avisos.forca()
	if n.is_empty() or k <= 0.0:
		return
	var luta := jogo.heroi.preso # em luta, os títulos sobem e encolhem
	var c := Vector2(size.x * 0.5, size.y * (0.15 if luta else 0.25 if not de_pe() else 0.30) - 8.0 * (1.0 - k))
	var largo := margem.size.x - 60.0
	match n.tipo:
		NotificationQueue.TITULO:
			_titulo(n, c, k, largo, luta)
		NotificationQueue.AVISO:
			var tam := cabe(TITULO, n.texto, 36, largo)
			mancha(c - Vector2(0, 10), Vector2(TITULO.get_string_size(n.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.80 + 60, 46), Color(TINTA, 0.62 * k))
			escreve(TITULO, n.texto, c, tam, Color(OSSO, k), 1)
		_:
			var t: String = n.texto + ("  ×%d" % n.vezes if int(n.vezes) > 1 else "")
			var tam := cabe(FORTE, t, 24, largo - 50)
			var w := FORTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			faixa(Rect2(c - Vector2(w * 0.5 + 62, 31), Vector2(w + 124, 46)), Color(TINTA, 0.66 * k))
			icone(n.icone, c + Vector2(-w * 0.5 - 8, -8), 15, Color(BRASA, k))
			escreve(FORTE, t, c + Vector2(16, 0), tam, Color(OSSO, k), 1)


func _titulo(n: Dictionary, c: Vector2, k: float, largo: float, luta: bool) -> void:
	var tam := cabe(TITULO, n.texto, 60 if not luta else 38, largo)
	var w := TITULO.get_string_size(n.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	mancha(c + Vector2(0, 6), Vector2(maxf(w * 0.9, 260.0), 122.0 if not luta else 86.0), Color(TINTA, 0.60 * k))
	if n.icone != "" and not luta:
		icone(n.icone, c - Vector2(0, 78), 30, Color(BRASA, 0.95 * k))
	escreve(TITULO, n.texto, c, tam, Color(OSSO, k), 1)
	filete(c + Vector2(0, 22), minf(w * 0.5 + 30, largo * 0.5) * lerpf(0.4, 1.0, k), Color(OSSO, k * 0.62))
	if n.frase != "":
		escreve(TEXTO, n.frase, c + Vector2(0, 54), cabe(TEXTO, n.frase, 24, largo), Color(OSSO, k * 0.92), 1)

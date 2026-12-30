class_name AreaSegura
extends RefCounted
## Onde a interface pode estar: dentro do ecrã e fora do entalhe, dos cantos redondos e da barra de baixo.
## O mundo ocupa sempre o ecrã inteiro; só a interface se encolhe para esta margem.

const FOLGA := Vector2(24, 16)

## Só para provas: margens a fingir, em fração do ecrã [esquerda, cima, direita, baixo].
static var a_fingir := PackedFloat32Array()


static func margem(vista: Vector2) -> Rect2:
	var a := FOLGA
	var b := FOLGA
	if a_fingir.size() == 4:
		a = a.max(Vector2(a_fingir[0], a_fingir[1]) * vista)
		b = b.max(Vector2(a_fingir[2], a_fingir[3]) * vista)
	elif OS.has_feature("mobile"):
		var w := Vector2(DisplayServer.window_get_size())
		var s := DisplayServer.get_display_safe_area()
		if s.size.x > 0 and w.x > 0.0 and w.y > 0.0:
			a = a.max(Vector2(s.position) * vista / w)
			b = b.max((w - Vector2(s.end)) * vista / w)
	return Rect2(a, vista - a - b)

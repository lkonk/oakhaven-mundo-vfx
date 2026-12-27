class_name RelevoRegiao
extends MapaRelevo
## Relevo das regiões do trailer: costa, neve e cinza. Só muda a forma natural do chão.

var regiao := "costa"


func _init(cfg: MundoConfig, qual: String) -> void:
	super(cfg)
	regiao = qual


## Linha central do desfiladeiro da neve.
func trilho_x(z: float) -> float:
	return 9.0 * sin(z * 0.028) + 3.0 * sin(z * 0.071 + 1.0)


## Costa: distância à beira da arriba, positiva em terra.
func beira(x: float, z: float) -> float:
	var ponta := 46.0 * exp(-pow(x / 17.0, 4.0))
	return z - 26.0 - 12.0 * sin(x * 0.021 + 0.6) + ponta + _suave.get_noise_2d(x * 2.4, z * 2.4) * 9.0


func estrada(x: float, z: float) -> float:
	if regiao == "neve":
		return 1.0 - smoothstep(1.2, 3.4, absf(x - trilho_x(z)) + _suave.get_noise_2d(x * 5.0, z * 5.0) * 1.5)
	return 0.0


func _natural(x: float, z: float) -> float:
	match regiao:
		"costa":
			var d := beira(x, z)
			var topo := 13.0 + _suave.get_noise_2d(x * 1.5, z * 1.5) * 3.0 + smoothstep(25.0, 130.0, d) * (1.0 - 0.75 * smoothstep(150.0, 206.0, maxf(absf(x), absf(z)))) * (18.0 + 42.0 * (_crista.get_noise_2d(x, z) * 0.5 + 0.5))
			var pe := -12.0 + _suave.get_noise_2d(x * 3.0, z * 3.0) * 5.0
			var degrau := smoothstep(-4.0, 0.0, d) * 0.45 + smoothstep(0.5, 4.0, d) * 0.55
			return lerpf(pe, topo, degrau)
		"neve":
			var a := absf(x - trilho_x(z))
			var h := _suave.get_noise_2d(x * 1.6, z * 1.6) * 1.6 * smoothstep(1.0, 7.0, a) - z * 0.07
			h += smoothstep(13.0, 60.0, a + _suave.get_noise_2d(x * 2.0, z * 2.0) * 9.0) * (34.0 + 46.0 * (_crista.get_noise_2d(x * 1.2, z * 1.2) * 0.5 + 0.5))
			return h + smoothstep(-110.0, -190.0, z) * 70.0 * (_crista.get_noise_2d(x * 0.9 + 50.0, z * 0.9) * 0.5 + 0.75)
		_:
			var r := Vector2(x, z).length()
			var h := _suave.get_noise_2d(x * 1.3, z * 1.3) * 2.6 + absf(_suave.get_noise_2d(x * 5.0, z * 2.2)) * 0.7
			return h + smoothstep(95.0, 190.0, r) * (8.0 + 40.0 * (_crista.get_noise_2d(x, z) * 0.5 + 0.5))

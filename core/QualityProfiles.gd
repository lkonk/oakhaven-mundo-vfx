class_name QualityProfiles
extends RefCounted
## Os cinco perfis de celular. As quatro primeiras colunas são o orçamento da especificação;
## as outras afinam o resto do jogo.
##   reserva   instâncias de efeito vivas ao mesmo tempo (PoolManager)
##   vozes     sons ao mesmo tempo em cada barramento (AudioBusManager)
##   relva     até onde se desenham as plantas em MultiMesh, em metros
##   bancos    casas de névoa solta de cada lado (0 = só a névoa pintada nos materiais)
##   fachos    raios de luz entre as copas
##   traco     contorno das figuras, em milésimos da altura da tela (0 = sem contorno)
##   hachura   riscos na sombra das figuras
##   sombra    lado do mapa de sombra, em pixels (0 = só a mancha de contacto debaixo dos pés)

const TABELA: Array[Dictionary] = [
	{"nome": "Mínima", "reserva": 4, "vozes": 4, "relva": 45.0, "sombra": 0, "cascatas": 0, "sombra_m": 20.0, "escala": 0.50, "densidade": 0.30, "lotacao": 7, "fps": 30, "fxaa": 0, "bancos": 0, "fachos": 0, "traco": 0.0, "hachura": 0.00},
	{"nome": "Baixa", "reserva": 8, "vozes": 5, "relva": 75.0, "sombra": 1024, "cascatas": 1, "sombra_m": 45.0, "escala": 0.60, "densidade": 0.45, "lotacao": 8, "fps": 60, "fxaa": 0, "bancos": 5, "fachos": 5, "traco": 2.4, "hachura": 0.00},
	{"nome": "Média", "reserva": 16, "vozes": 8, "relva": 110.0, "sombra": 2048, "cascatas": 2, "sombra_m": 70.0, "escala": 0.72, "densidade": 0.70, "lotacao": 10, "fps": 60, "fxaa": 1, "bancos": 7, "fachos": 9, "traco": 2.6, "hachura": 0.00},
	{"nome": "Alta", "reserva": 28, "vozes": 10, "relva": 160.0, "sombra": 2048, "cascatas": 3, "sombra_m": 100.0, "escala": 0.85, "densidade": 1.0, "lotacao": 12, "fps": 60, "fxaa": 1, "bancos": 9, "fachos": 14, "traco": 2.8, "hachura": 0.70},
	{"nome": "Ultra", "reserva": 48, "vozes": 12, "relva": 220.0, "sombra": 4096, "cascatas": 4, "sombra_m": 140.0, "escala": 1.0, "densidade": 1.0, "lotacao": 14, "fps": 60, "fxaa": 1, "bancos": 11, "fachos": 20, "traco": 2.8, "hachura": 0.70},
]


static func agora() -> Dictionary:
	return TABELA[OpcoesCalcada.perfil]


## Põe a vista e o sol de acordo com o perfil. O resto pergunta a `agora()`.
static func aplica(vista: Viewport, sol: DirectionalLight3D) -> void:
	var p := agora()
	vista.scaling_3d_scale = p.escala
	# sem MSAA de propósito: no Godot 4.3 Mobile ele deixa vazia a profundidade que a água, a névoa e os avisos no chão leem
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if int(p.fxaa) else Viewport.SCREEN_SPACE_AA_DISABLED
	Engine.max_fps = p.fps
	sol.shadow_enabled = int(p.sombra) > 0
	if not sol.shadow_enabled:
		return
	RenderingServer.directional_shadow_atlas_set_size(p.sombra, true)
	sol.directional_shadow_max_distance = p.sombra_m
	sol.directional_shadow_blend_splits = int(p.cascatas) > 1
	match int(p.cascatas):
		1:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		2:
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sol.directional_shadow_split_1 = 0.22
		_:
			# o Godot só tem 1, 2 ou 4 cascatas: para três, a quarta fica com a última fatia, quase vazia
			sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sol.directional_shadow_split_1 = 0.10
			sol.directional_shadow_split_2 = 0.32 if int(p.cascatas) == 3 else 0.24
			sol.directional_shadow_split_3 = 0.98 if int(p.cascatas) == 3 else 0.52

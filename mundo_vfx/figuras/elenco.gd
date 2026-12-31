class_name Elenco
extends RefCounted
## Quem é quem: modelo, matérias, arma e altura. Mude aqui as cores ou acrescente personagens.

const T := "res://mundo_vfx/figuras/texturas/"
const M := "res://mundo_vfx/figuras/modelos/"

const LISTA := {
	"vigia": {"modelo": "vigia", "ranger": "vigia", "pele": "m", "cabelo": Color(0.10, 0.075, 0.06), "arma": "espada", "capa": Color(0.15, 0.165, 0.20)},
	"cinzeira": {"modelo": "cinzeira", "ranger": "cinzeira", "pele": "f", "cabelo": Color(0.155, 0.05, 0.03), "arma": "cajado", "capa": Color(0.25, 0.05, 0.055)},
	"ferreiro": {"modelo": "ferreiro", "campones": "a", "pele": "m_escura", "cabelo": Color(0.05, 0.04, 0.035), "arma": "malho"},
	"anciao": {"modelo": "anciao", "campones": "b", "pele": "m", "cabelo": Color(0.72, 0.70, 0.66)},
	"taberneira": {"modelo": "taberneira", "campones": "a", "pele": "f", "cabelo": Color(0.22, 0.11, 0.05)},
	"moca": {"modelo": "moca", "campones": "b", "pele": "f_escura", "cabelo": Color(0.05, 0.035, 0.03)},
	"guarda": {"modelo": "guarda", "ranger": "guarda", "pele": "m", "cabelo": Color(0.2, 0.13, 0.07), "arma": "lanca"},
	"carnical": {"modelo": "carnical", "campones": "b", "pele": "morta", "olhos": Color(1.0, 0.62, 0.15), "escala": 0.97},
	"bruto": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(1.0, 0.25, 0.05), "arma": "graviton", "escala": 1.38},
	"espectro": {"modelo": "espectro", "ranger": "morto", "pele": "morta", "olhos": Color(0.5, 1.0, 0.85), "fantasma": true, "escala": 1.06},
	"cavaleiro": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(0.35, 0.85, 1.0), "arma": "relampago", "capa": Color(0.05, 0.075, 0.085), "escala": 1.24},
	# A Calçada dos Afogados
	"brites": {"modelo": "cinzeira", "ranger": "vigia", "pele": "f", "cabelo": Color(0.20, 0.10, 0.045), "arma": "alabarda", "capa": Color(0.09, 0.13, 0.20)},
	"fernao": {"modelo": "guarda", "ranger": "guarda", "pele": "m", "cabelo": Color(0.09, 0.06, 0.045), "arma": "martelo", "capa": Color(0.19, 0.12, 0.06), "escala": 1.05},
	"mecia": {"modelo": "cinzeira", "ranger": "guarda", "pele": "f_escura", "cabelo": Color(0.035, 0.03, 0.03), "arma": "lanca", "capa": Color(0.10, 0.17, 0.12), "escala": 0.97},
	"gaspar": {"modelo": "anciao", "campones": "b", "pele": "m", "cabelo": Color(0.42, 0.39, 0.35), "arma": "cajado", "capa": Color(0.16, 0.125, 0.09)},
	"soldado": {"modelo": "guarda", "ranger": "vigia", "pele": "m", "cabelo": Color(0.12, 0.08, 0.05), "arma": "lanca"},
	"bruxa": {"modelo": "bruxa", "ranger": "vigia", "pele": "f", "cabelo": Color(0.22, 0.09, 0.04), "arma": "lua_carmim"},
	"ceifador_alado": {"modelo": "ceifador_alado", "ranger": "morto", "pele": "morta", "escala": 1.3},
	"vazio_roxo": {"modelo": "vazio_roxo", "ranger": "morto", "pele": "morta", "escala": 1.2},
	"cornuda": {"modelo": "cornuda", "ranger": "morto", "pele": "morta"},
	"forjadeira": {"modelo": "forjadeira", "ranger": "morto", "pele": "morta", "arma": "martelo_rubi"},
	"dama_lago": {"modelo": "dama_lago", "ranger": "morto", "pele": "morta", "arma": "espada_lago"},
	"aurea": {"modelo": "aurea", "ranger": "morto", "pele": "morta"},
	"senhor_geada": {"modelo": "senhor_geada", "ranger": "morto", "pele": "morta", "arma": "foice_gelo", "escala": 1.45},
	"mare_viva": {"modelo": "mare_viva", "ranger": "morto", "pele": "morta", "escala": 1.55},
	"abissal": {"modelo": "abissal", "ranger": "morto", "pele": "morta", "escala": 1.35},
	"sentinela_gelo": {"modelo": "sentinela_gelo", "ranger": "morto", "pele": "morta", "arma": "lamina_gelo", "escala": 1.45},
	"glacia": {"modelo": "glacia", "ranger": "morto", "pele": "morta"},
	"guizo": {"modelo": "guizo", "ranger": "morto", "pele": "morta", "escala": 1.3},
	"colosso_gelo": {"modelo": "colosso_gelo", "ranger": "morto", "pele": "morta", "escala": 1.65},
	"rimado": {"modelo": "rimado", "ranger": "morto", "pele": "morta"},
	"palido": {"modelo": "palido", "ranger": "morto", "pele": "morta", "arma": "machado_gelo", "escala": 1.2},
	"vela": {"modelo": "vela", "ranger": "morto", "pele": "morta", "arma": "foice_cera", "escala": 1.25},
	"farao_fogo": {"modelo": "farao_fogo", "ranger": "morto", "pele": "morta", "escala": 1.3},
	"rainha_areia": {"modelo": "rainha_areia", "ranger": "morto", "pele": "morta", "arma": "cetro_sol"},
	"guarda_areia": {"modelo": "guarda_areia", "ranger": "morto", "pele": "morta", "arma": "khopesh"},
	"muralha_areia": {"modelo": "muralha_areia", "ranger": "morto", "pele": "morta", "arma": "alfanje_areia"},
	"am_glacia": {"modelo": "am_glacia", "ranger": "gelo", "pele": "f_gelo", "cabelo": Color(0.85, 0.90, 1.0), "olhos": Color(0.6, 0.95, 1.0), "escala": 1.02},
	"am_guarda_areia": {"modelo": "am_guarda_areia", "campones": "a", "pele": "m_areia", "olhos": Color(0.3, 1.0, 0.85), "arma": "khopesh", "escala": 1.08},
	"am_senhor_sombrio": {"modelo": "am_senhor_sombrio", "ranger": "sombra", "pele": "morta", "brasa": Color(1.0, 0.12, 0.05), "arma": "vigilante", "capa": Color(0.12, 0.01, 0.02), "escala": 1.28},
	"afogado": {"modelo": "afogado", "campones": "a", "pele": "morta", "olhos": Color(0.35, 0.95, 0.85)},
	"rastejo": {"modelo": "rastejo", "campones": "b", "pele": "bruto", "olhos": Color(1.0, 0.75, 0.2), "escala": 0.82},
	"lanceiro": {"modelo": "lanceiro", "ranger": "morto", "pele": "morta", "olhos": Color(0.35, 0.95, 0.85), "arma": "brasa_negra", "escala": 1.02},
	"casco": {"modelo": "casco", "campones": "a", "pele": "bruto", "brasa": Color(0.3, 0.9, 0.8), "arma": "pedreira", "escala": 1.36},
	"vulto": {"modelo": "vulto", "ranger": "morto", "pele": "morta", "olhos": Color(0.55, 0.85, 1.0), "brasa": Color(0.3, 0.45, 1.0), "fantasma": true, "escala": 1.06},
	"sineiro": {"modelo": "sineiro", "campones": "a", "pele": "morta", "cabelo": Color(0.16, 0.17, 0.15), "olhos": Color(0.95, 0.85, 0.4), "brasa": Color(1.0, 0.72, 0.25), "arma": "ametista", "escala": 1.12},
	"alcaide": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(0.35, 0.85, 1.0), "arma": "glaciar", "capa": Color(0.05, 0.075, 0.085), "escala": 1.28},
	"abade": {"modelo": "abade", "ranger": "morto", "pele": "morta", "olhos": Color(1.0, 0.72, 0.35), "brasa": Color(0.25, 0.95, 0.85), "fantasma": true, "arma": "ceifeira", "capa": Color(0.05, 0.13, 0.14), "escala": 1.4},
	"mae": {"modelo": "mae", "ranger": "morto", "pele": "morta", "cabelo": Color(0.75, 0.74, 0.70), "olhos": Color(1.0, 0.2, 0.12), "escala": 1.6, "arma": "espinhos"},
	"cantora": {"modelo": "cantora", "ranger": "morto", "pele": "morta", "cabelo": Color(0.05, 0.10, 0.10), "olhos": Color(0.55, 1.0, 0.95), "brasa": Color(0.2, 0.8, 1.0), "arma": "foice_lua", "escala": 1.45},
	# As terras de fora. "tom" pinta a roupa.
	"arqueiro": {"modelo": "vigia", "ranger": "guarda", "pele": "morta", "olhos": Color(1.0, 0.86, 0.5), "tom": Color(0.72, 0.85, 0.55), "capa": Color(0.12, 0.19, 0.10)},
	"escudeiro": {"modelo": "escudeiro", "ranger": "morto", "pele": "morta", "arma": "delicado", "escala": 1.08},
	"brasido": {"modelo": "carnical", "campones": "a", "pele": "bruto", "olhos": Color(1.0, 0.55, 0.12), "tom": Color(1.35, 0.62, 0.38), "escala": 0.98, "arma": "maresia"},
	"gelado": {"modelo": "gelado", "campones": "b", "pele": "morta", "olhos": Color(0.65, 0.95, 1.0), "arma": "espinha_gelada", "escala": 1.16},
	"enforcado": {"modelo": "penitente", "ranger": "morto", "pele": "morta", "cabelo": Color(0.02, 0.03, 0.03), "olhos": Color(1.0, 0.8, 0.35), "arma": "correntes_lua", "escala": 1.06},
	"carpideira": {"modelo": "carpideira", "ranger": "morto", "pele": "f", "cabelo": Color(0.25, 0.16, 0.07), "olhos": Color(0.6, 0.9, 1.0), "arma": "cristal_frio", "escala": 1.06},
	"semeador": {"modelo": "semeador", "ranger": "morto", "pele": "morta", "arma": "portal", "escala": 1.08},
	"alferes": {"modelo": "alferes", "ranger": "morto", "pele": "morta", "olhos": Color(1.0, 0.45, 0.3), "arma": "labareda", "escala": 1.1},
	"ramudo": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(0.65, 1.0, 0.25), "tom": Color(0.7, 0.95, 0.45), "capa": Color(0.10, 0.17, 0.05), "escala": 1.42},
	"cavaleiro_negro": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(1.0, 0.3, 0.15), "arma": "vigilante", "capa": Color(0.36, 0.06, 0.05), "escala": 1.14},
	"viuva": {"modelo": "viuva", "ranger": "morto", "pele": "morta", "olhos": Color(0.55, 0.9, 1.0), "escala": 1.6},
	"bispo": {"modelo": "bispo", "ranger": "morto", "pele": "morta", "arma": "solar", "escala": 1.6},
	"fundidor": {"modelo": "fundidor", "campones": "a", "pele": "bruto", "arma": "forja_runas", "escala": 1.6},
	"rei": {"modelo": "rei", "pele": "morta", "brasa": Color(1.0, 0.12, 0.08), "arma": "olho_ametista", "escala": 1.75},
	"centuriao": {"modelo": "centuriao", "ranger": "vigia", "pele": "morta", "brasa": Color(1.0, 0.75, 0.2), "arma": "dragao_mare", "escala": 1.45},
	"lenhador": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(0.55, 1.0, 0.3), "arma": "raiz_viva", "tom": Color(0.8, 0.7, 0.42), "capa": Color(0.13, 0.19, 0.07), "escala": 1.86},
	"reflexo": {"modelo": "vigia", "ranger": "morto", "pele": "morta", "olhos": Color(0.7, 0.95, 1.0), "fantasma": true, "arma": "aurora", "capa": Color(0.20, 0.30, 0.38), "escala": 1.0},
	"lobo": {"escala": 1.12}, "tecedeira": {"escala": 1.3}, "draco": {"escala": 1.35}, "gargula": {"escala": 1.5}, "serpe": {"escala": 3.1},
}

static var _feitos := {}


static func materia(quem: String, parte: String) -> ShaderMaterial:
	var chave := quem + "/" + parte
	if _feitos.has(chave):
		return _feitos[chave]
	var d: Dictionary = LISTA.get(quem, {})
	var v := {}
	match parte:
		"ranger":
			v = {"cor_tex": "ranger_%s.jpg" % d.get("ranger", "vigia"), "normal_tex": "ranger_n.png", "orm_tex": "ranger_orm.jpg", "usa_orm": true}
		"campones":
			v = {"cor_tex": "campones_%s.jpg" % d.get("campones", "a"), "normal_tex": "campones_n.png", "orm_tex": "campones_orm.jpg", "usa_orm": true}
		"pele":
			var p: String = d.get("pele", "m")
			v = {"cor_tex": "pele_%s.jpg" % p, "normal_tex": "pele_%s_n.png" % ("f" if p.begins_with("f") or quem == "espectro" else "m"), "rugoso": 0.62, "relevo": 0.8, "lama": 0.4}
		"cabelo":
			v = {"cor_tex": "cabelo.jpg" if d.get("pele", "m").begins_with("m") else "cabelo_b.jpg", "normal_tex": "cabelo_n.png" if d.get("pele", "m").begins_with("m") else "cabelo_b_n.png", "tinta": d.get("cabelo", Color(0.1, 0.07, 0.05)) * 1.6, "rugoso": 0.55, "lama": 0.0}
		"olhos":
			v = {"cor_tex": "olho.png", "rugoso": 0.2, "relevo": 0.0, "lama": 0.0, "borda": 0.0}
			if d.has("olhos"):
				v.merge({"cor_brilho": d.olhos, "brilho": 2.6}, true)
		"metal":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.85, "tinta": Color(0.80, 0.84, 0.92), "relevo": 0.35, "borda": 0.3}
		"ferro":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.75, "tinta": Color(0.42, 0.42, 0.45), "relevo": 0.9, "rugoso": 1.3}
		"latao":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.85, "tinta": Color(0.86, 0.62, 0.32), "relevo": 0.5}
		"madeira":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "tinta": Color(0.27, 0.17, 0.10), "rugoso": 0.85, "relevo": 0.6}
		"couro":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.085, 0.05, 0.032), "rugoso": 0.7, "relevo": 0.7}
		"cristal":
			v = {"tinta": Color(0.25, 0.45, 0.7), "cor_brilho": Color(0.45, 0.78, 1.0), "brilho": 1.5, "relevo": 0.0, "lama": 0.0}
		"osso":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.40, 0.35, 0.26), "rugoso": 0.6, "relevo": 0.5, "lama": 0.0}
		"brasa":
			v = {"tinta": Color.BLACK, "cor_brilho": d.get("brasa", Color(1.0, 0.42, 0.1)), "brilho": 3.0, "relevo": 0.0, "lama": 0.0}
		"vazio":
			v = {"tinta": Color(0.004, 0.008, 0.01), "relevo": 0.0, "lama": 0.0, "borda": 0.0}
		"pedra":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.34, 0.33, 0.29), "rugoso": 0.9, "relevo": 1.0}
		"laje_clara":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.50, 0.49, 0.43), "rugoso": 0.85, "relevo": 0.8}
		"alga":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.045, 0.14, 0.085), "rugoso": 0.4, "relevo": 0.6, "lama": 0.0}
		"ferro_negro":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.6, "tinta": Color(0.13, 0.15, 0.22), "relevo": 0.5}
		"ferrugem":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.55, "tinta": Color(0.55, 0.32, 0.20), "relevo": 0.9, "rugoso": 1.3}
		"corda":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.32, 0.25, 0.15), "rugoso": 0.95, "relevo": 0.8}
		"sangue":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.23, 0.02, 0.025), "rugoso": 0.7, "relevo": 0.5, "lama": 0.0}
		"pena":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.62, 0.59, 0.55), "rugoso": 0.8, "relevo": 0.4, "lama": 0.0}
		"cinza":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.30, 0.27, 0.27), "rugoso": 0.8, "relevo": 0.4, "lama": 0.0}
		"breu":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.025, 0.02, 0.028), "rugoso": 0.8, "relevo": 0.4, "lama": 0.0}
		"veu":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.55, 0.66, 0.80), "rugoso": 0.35, "relevo": 0.3, "lama": 0.0}
		"mare":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.07, 0.17, 0.38), "rugoso": 0.35, "relevo": 0.3, "lama": 0.0}
		"veludo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.42, 0.025, 0.04), "rugoso": 0.75, "relevo": 0.35, "lama": 0.0}
		"purpura":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.17, 0.08, 0.24), "rugoso": 0.7, "relevo": 0.35, "lama": 0.0}
		"ouro":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.55, "tinta": Color(1.25, 0.85, 0.30), "relevo": 0.3}
		"prata":
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "aco": true, "metal": 0.55, "tinta": Color(0.95, 0.98, 1.08), "relevo": 0.3}
		"marfim":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.68, 0.64, 0.50), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"arcano":
			v = {"tinta": Color(0.08, 0.03, 0.14), "cor_brilho": Color(0.55, 0.35, 1.0), "brilho": 1.8, "relevo": 0.0, "lama": 0.0}
		"luz_ciano":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(0.25, 0.95, 0.90), "brilho": 1.7, "relevo": 0.0, "lama": 0.0}
		"luz_roxa":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(0.55, 0.18, 1.0), "brilho": 1.8, "relevo": 0.0, "lama": 0.0}
		"luz_vermelha":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(1.0, 0.08, 0.05), "brilho": 1.9, "relevo": 0.0, "lama": 0.0}
		"luz_amarela":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(1.0, 0.75, 0.15), "brilho": 1.8, "relevo": 0.0, "lama": 0.0}
		"luz_branca":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(1.0, 0.95, 0.80), "brilho": 1.8, "relevo": 0.0, "lama": 0.0}
		"luz_verde":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(0.45, 1.0, 0.30), "brilho": 1.6, "relevo": 0.0, "lama": 0.0}
		"brasa_viva":
			v = {"tinta": Color.BLACK, "cor_brilho": Color(1.0, 0.38, 0.05), "brilho": 2.2, "relevo": 0.0, "lama": 0.0}
		"gelo_vivo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.10, 0.48, 0.68), "rugoso": 0.45, "relevo": 0.4, "lama": 0.0}
		"espuma":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.75, 0.90, 0.95), "rugoso": 0.45, "relevo": 0.4, "lama": 0.0}
		"purpura_viva":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.26, 0.05, 0.40), "rugoso": 0.45, "relevo": 0.4, "lama": 0.0}
		"azul":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.08, 0.13, 0.38), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"azul_escuro":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.035, 0.05, 0.19), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"cabelo_ruivo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.30, 0.11, 0.04), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"jade":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.015, 0.16, 0.15), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"vinho":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.13, 0.02, 0.03), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"alvo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.72, 0.74, 0.76), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"pele_morta":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.36, 0.40, 0.44), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"sangue_vivo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.50, 0.03, 0.02), "rugoso": 0.4, "relevo": 0.35, "lama": 0.0}
		"folha":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.14, 0.30, 0.11), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"folha_clara":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.42, 0.55, 0.24), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"trigo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.80, 0.70, 0.38), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"folha_seca":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.45, 0.24, 0.05), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"nevoa":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.22, 0.36, 0.46), "rugoso": 0.35, "relevo": 0.35, "lama": 0.0}
		"nevoa_clara":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.45, 0.68, 0.78), "rugoso": 0.3, "relevo": 0.35, "lama": 0.0}
		"gelo_pele":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.36, 0.60, 0.66), "rugoso": 0.35, "relevo": 0.35, "lama": 0.0}
		"faixa":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.42, 0.34, 0.21), "rugoso": 0.9, "relevo": 0.35, "lama": 0.0}
		"jade_vivo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.02, 0.36, 0.38), "rugoso": 0.4, "relevo": 0.35, "lama": 0.0}
		"noite":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.07, 0.11, 0.24), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"asa":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.04, 0.05, 0.13), "rugoso": 0.8, "relevo": 0.35, "lama": 0.0}
		"pano":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.025, 0.022, 0.035), "rugoso": 0.9, "relevo": 0.35, "lama": 0.0}
		"carvao":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.035, 0.025, 0.025), "rugoso": 0.7, "relevo": 0.35, "lama": 0.0}
		"loiro":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.90, 0.74, 0.36), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"ardosia":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.09, 0.10, 0.16), "rugoso": 0.4, "relevo": 0.35, "lama": 0.0}
		"cinza_galho":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.3, 0.28, 0.25), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"prata_cabelo":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.66, 0.70, 0.76), "rugoso": 0.6, "relevo": 0.35, "lama": 0.0}
		"palido_pele":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.48, 0.64, 0.60), "rugoso": 0.5, "relevo": 0.35, "lama": 0.0}
		"faixa_clara":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.60, 0.56, 0.45), "rugoso": 0.9, "relevo": 0.35, "lama": 0.0}
		"pano_claro":
			v = {"normal_tex": "aco_n.png", "tinta": Color(0.68, 0.66, 0.56), "rugoso": 0.9, "relevo": 0.35, "lama": 0.0}
		"roxo_claro":
			v = {"tinta": Color(0.3, 0.2, 0.5), "cor_brilho": Color(0.72, 0.55, 1.0), "brilho": 1.3, "relevo": 0.0, "lama": 0.0}
		"vazio_vivo":
			v = {"tinta": Color(0.14, 0.03, 0.32), "cor_brilho": Color(0.45, 0.15, 1.0), "brilho": 0.55, "relevo": 0.0, "lama": 0.0}
		"lava":
			v = {"tinta": Color(0.50, 0.10, 0.02), "cor_brilho": Color(1.0, 0.32, 0.03), "brilho": 0.4, "relevo": 0.0, "lama": 0.0}
		"espirito":
			v = {"tinta": Color(0.05, 0.35, 0.16), "cor_brilho": Color(0.25, 1.0, 0.45), "brilho": 0.5, "relevo": 0.0, "lama": 0.0}
		"ouro_vivo":
			v = {"tinta": Color(0.75, 0.34, 0.06), "cor_brilho": Color(1.0, 0.60, 0.10), "brilho": 0.5, "relevo": 0.0, "lama": 0.0}
		"agua":
			v = {"tinta": Color(0.02, 0.22, 0.25), "cor_brilho": Color(0.10, 0.75, 0.80), "brilho": 0.35, "relevo": 0.0, "lama": 0.0}
		"abismo":
			v = {"tinta": Color(0.06, 0.09, 0.17), "cor_brilho": Color(0.15, 0.35, 0.8), "brilho": 0.08, "relevo": 0.0, "lama": 0.0}
		"gelo_carne":
			v = {"tinta": Color(0.12, 0.50, 0.75), "cor_brilho": Color(0.15, 0.65, 1.0), "brilho": 0.3, "relevo": 0.0, "lama": 0.0}
		"cera":
			v = {"tinta": Color(0.85, 0.62, 0.30), "cor_brilho": Color(1.0, 0.60, 0.20), "brilho": 0.35, "relevo": 0.0, "lama": 0.0}
		_:
			v = {"tinta": Color(0.2, 0.2, 0.2)}
	if d.has("tom") and parte in ["ranger", "campones", "trapo"]:
		v.tinta = d.tom
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon_dark_fantasy.gdshader")
	if d.get("fantasma", false) and parte in ["ranger", "trapo"]:
		m.shader = preload("res://mundo_vfx/shaders/espectro.gdshader")
		v = {"cor_tex": "ranger_morto.jpg"}
	m.set_shader_parameter("ruido", preload("res://mundo_vfx/texturas/ruido.png"))
	if parte not in ["olhos", "vazio", "cristal", "brasa"] and not d.get("fantasma", false):
		TracoFigura.junta(m)
	for k: String in v:
		m.set_shader_parameter(k, load(T + v[k]) if v[k] is String else v[k])
	_feitos[chave] = m
	return m


## Veste uma cena ou malha: cada superfície recebe a matéria com o seu nome.
static func veste(raiz: Node, quem: String) -> Array[MeshInstance3D]:
	var l: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false) + ([raiz] if raiz is MeshInstance3D else []):
		l.append(mi)
		for i in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, materia(quem, o.resource_name if o else "metal"))
	return l


static var _armas: Node


static func arma(nome: String) -> MeshInstance3D:
	if _armas == null:
		_armas = (load(M + "armas.glb") as PackedScene).instantiate()
	var n := MeshInstance3D.new()
	var nova := ProxyContract.malha(nome)
	if nova:
		n.mesh = nova
		n.name = nome
		return n
	if nome in ["alabarda", "machado", "foice", "adagas", "arco", "vara"]:
		n.mesh = PecasCalcada.da({"adagas": "adaga", "arco": "arco_caca"}.get(nome, nome))
		n.name = nome
		return n
	var o: MeshInstance3D = _armas.find_child(nome, true, false)
	n.mesh = o.mesh
	n.name = nome
	return n


static func solta() -> void:
	if _armas:
		_armas.free()
		_armas = null
	_feitos.clear()

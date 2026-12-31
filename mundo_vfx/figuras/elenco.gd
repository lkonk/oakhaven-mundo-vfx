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
	"bruto": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(1.0, 0.25, 0.05), "arma": "martelo", "escala": 1.38},
	"espectro": {"modelo": "espectro", "ranger": "morto", "pele": "morta", "olhos": Color(0.5, 1.0, 0.85), "fantasma": true, "escala": 1.06},
	"cavaleiro": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(0.35, 0.85, 1.0), "arma": "montante", "capa": Color(0.05, 0.075, 0.085), "escala": 1.24},
	# A Calçada dos Afogados
	"brites": {"modelo": "cinzeira", "ranger": "vigia", "pele": "f", "cabelo": Color(0.20, 0.10, 0.045), "arma": "alabarda", "capa": Color(0.09, 0.13, 0.20)},
	"fernao": {"modelo": "guarda", "ranger": "guarda", "pele": "m", "cabelo": Color(0.09, 0.06, 0.045), "arma": "martelo", "capa": Color(0.19, 0.12, 0.06), "escala": 1.05},
	"mecia": {"modelo": "cinzeira", "ranger": "guarda", "pele": "f_escura", "cabelo": Color(0.035, 0.03, 0.03), "arma": "lanca", "capa": Color(0.10, 0.17, 0.12), "escala": 0.97},
	"gaspar": {"modelo": "anciao", "campones": "b", "pele": "m", "cabelo": Color(0.42, 0.39, 0.35), "arma": "cajado", "capa": Color(0.16, 0.125, 0.09)},
	"soldado": {"modelo": "guarda", "ranger": "vigia", "pele": "m", "cabelo": Color(0.12, 0.08, 0.05), "arma": "lanca"},
	"afogado": {"modelo": "afogado", "campones": "a", "pele": "morta", "olhos": Color(0.35, 0.95, 0.85)},
	"rastejo": {"modelo": "carnical", "campones": "b", "pele": "bruto", "olhos": Color(1.0, 0.75, 0.2), "escala": 0.82},
	"lanceiro": {"modelo": "guarda", "ranger": "morto", "pele": "morta", "olhos": Color(0.35, 0.95, 0.85), "arma": "lanca", "escala": 1.02},
	"casco": {"modelo": "casco", "campones": "a", "pele": "bruto", "brasa": Color(0.3, 0.9, 0.8), "arma": "martelo", "escala": 1.36},
	"vulto": {"modelo": "vulto", "ranger": "morto", "pele": "morta", "olhos": Color(0.55, 0.85, 1.0), "brasa": Color(0.3, 0.45, 1.0), "fantasma": true, "escala": 1.06},
	"sineiro": {"modelo": "sineiro", "campones": "a", "pele": "morta", "cabelo": Color(0.16, 0.17, 0.15), "olhos": Color(0.95, 0.85, 0.4), "brasa": Color(1.0, 0.72, 0.25), "arma": "malho", "escala": 1.12},
	"alcaide": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(0.35, 0.85, 1.0), "arma": "montante", "capa": Color(0.05, 0.075, 0.085), "escala": 1.28},
	"abade": {"modelo": "espectro", "ranger": "morto", "pele": "morta", "olhos": Color(1.0, 0.72, 0.35), "fantasma": true, "arma": "cajado", "capa": Color(0.20, 0.18, 0.15), "escala": 1.4},
	"mae": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "morta", "brasa": Color(0.55, 1.0, 0.25), "capa": Color(0.06, 0.09, 0.04), "escala": 1.55},
	"cantora": {"modelo": "cinzeira", "ranger": "morto", "pele": "morta", "cabelo": Color(0.05, 0.10, 0.10), "olhos": Color(0.55, 1.0, 0.95), "arma": "cajado", "capa": Color(0.035, 0.09, 0.10), "escala": 1.45},
	# As terras de fora. "tom" pinta a roupa.
	"arqueiro": {"modelo": "vigia", "ranger": "guarda", "pele": "morta", "olhos": Color(1.0, 0.86, 0.5), "tom": Color(0.72, 0.85, 0.55), "capa": Color(0.12, 0.19, 0.10)},
	"escudeiro": {"modelo": "guarda", "ranger": "morto", "pele": "morta", "olhos": Color(0.6, 1.0, 0.92), "arma": "espada", "escudo": "escudo", "tabua": Color(0.72, 0.22, 0.16), "tom": Color(1.15, 0.95, 0.75), "capa": Color(0.30, 0.09, 0.07), "escala": 1.08},
	"ferrugem": {"modelo": "guarda", "ranger": "morto", "pele": "morta", "olhos": Color(1.0, 0.5, 0.16), "arma": "espada", "escudo": "paves", "tabua": Color(0.95, 0.42, 0.16), "tom": Color(1.45, 0.72, 0.42), "capa": Color(0.24, 0.10, 0.045), "escala": 1.14},
	"brasido": {"modelo": "carnical", "campones": "a", "pele": "bruto", "olhos": Color(1.0, 0.55, 0.12), "tom": Color(1.35, 0.62, 0.38), "escala": 0.98},
	"gelado": {"modelo": "carnical", "campones": "b", "pele": "morta", "olhos": Color(0.65, 0.95, 1.0), "tom": Color(0.75, 1.05, 1.4), "escala": 1.16},
	"enforcado": {"modelo": "carnical", "campones": "a", "pele": "bruto", "olhos": Color(1.0, 0.8, 0.35), "tom": Color(1.0, 0.86, 0.66), "escala": 1.06},
	"carpideira": {"modelo": "cinzeira", "ranger": "morto", "pele": "morta", "cabelo": Color(0.10, 0.09, 0.13), "olhos": Color(0.78, 0.6, 1.0), "arma": "cajado", "tom": Color(0.7, 0.62, 0.95), "capa": Color(0.13, 0.10, 0.20), "escala": 1.06},
	"semeador": {"modelo": "anciao", "campones": "b", "pele": "bruto", "cabelo": Color(0.20, 0.26, 0.08), "olhos": Color(0.75, 1.0, 0.3), "tom": Color(0.85, 1.1, 0.5), "capa": Color(0.14, 0.18, 0.05), "escala": 1.08},
	"alferes": {"modelo": "guarda", "ranger": "vigia", "pele": "morta", "olhos": Color(1.0, 0.45, 0.3), "arma": "lanca", "tom": Color(1.5, 0.6, 0.5), "capa": Color(0.42, 0.06, 0.05), "escala": 1.1},
	"ramudo": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(0.65, 1.0, 0.25), "tom": Color(0.7, 0.95, 0.45), "capa": Color(0.10, 0.17, 0.05), "escala": 1.42},
	"cavaleiro_negro": {"modelo": "cavaleiro", "ranger": "morto", "pele": "morta", "brasa": Color(1.0, 0.3, 0.15), "arma": "montante", "capa": Color(0.36, 0.06, 0.05), "escala": 1.14},
	"viuva": {"modelo": "cinzeira", "ranger": "guarda", "pele": "morta", "cabelo": Color(0.85, 0.92, 0.96), "olhos": Color(0.55, 0.9, 1.0), "arma": "cajado", "tom": Color(1.7, 1.95, 2.2), "capa": Color(0.55, 0.68, 0.76), "escala": 1.6},
	"bispo": {"modelo": "espectro", "ranger": "morto", "pele": "morta", "olhos": Color(0.85, 0.6, 1.0), "fantasma": true, "arma": "cajado", "capa": Color(0.24, 0.10, 0.32), "escala": 1.6},
	"fundidor": {"modelo": "bruto", "ranger": "morto", "campones": "a", "pele": "bruto", "brasa": Color(1.0, 0.45, 0.08), "arma": "martelo", "tom": Color(1.2, 0.7, 0.45), "escala": 1.78},
	"rei": {"modelo": "cavaleiro", "ranger": "guarda", "pele": "morta", "brasa": Color(0.45, 0.75, 1.0), "arma": "montante", "tom": Color(0.75, 0.8, 1.3), "capa": Color(0.10, 0.12, 0.34), "escala": 1.75},
	"centuriao": {"modelo": "cavaleiro", "ranger": "vigia", "pele": "morta", "brasa": Color(1.0, 0.35, 0.2), "arma": "espada", "escudo": "paves", "tabua": Color(0.85, 0.12, 0.10), "tom": Color(1.4, 0.6, 0.5), "capa": Color(0.50, 0.06, 0.05), "escala": 1.45},
	"lenhador": {"modelo": "bruto", "ranger": "morto", "campones": "b", "pele": "bruto", "brasa": Color(0.55, 1.0, 0.3), "arma": "martelo", "tom": Color(0.8, 0.7, 0.42), "capa": Color(0.13, 0.19, 0.07), "escala": 1.86},
	"reflexo": {"modelo": "vigia", "ranger": "morto", "pele": "morta", "olhos": Color(0.7, 0.95, 1.0), "fantasma": true, "arma": "espada", "capa": Color(0.20, 0.30, 0.38), "escala": 1.0},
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
		"tabua": # o escudo leva as cores de quem o usa
			v = {"cor_tex": "aco.jpg", "normal_tex": "aco_n.png", "tinta": d.get("tabua", Color(0.62, 0.40, 0.22)), "rugoso": 0.9, "relevo": 0.8}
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
	if nome in ["escudo", "paves", "alabarda", "machado", "foice", "adagas", "arco", "vara"]:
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

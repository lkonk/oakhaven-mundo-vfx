class_name ArmasLivres
extends RefCounted
## As sete famílias da segunda arma. Cada uma é um jogo de golpes como o dos heróis e uma medida própria (a carga).
## Vêm da versão web; a mecânica de cada carga está em HeroiCalcada._livre_*.

const LISTA: Array[String] = ["espada", "montante", "machado", "foice", "adagas", "arco", "vara"]

const GOLPES := {
	"espada": {
		"arma": "Espada", "rasto": Color(0.74, 0.85, 1.0), "ponta": [0.25, 0.98], "chega": 5.0, "carga": 5,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.40, "volta": "golpe_1_volta", "ritmo": 1.12, "passo": 1.1, "dano": 17.0, "raio": 2.5, "arco": 130.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.47, "volta": "golpe_2_volta", "ritmo": 1.15, "passo": 1.1, "dano": 18.0, "raio": 2.5, "arco": 140.0},
			{"a": "investida", "bate": 0.31, "fim": 0.72, "ritmo": 1.2, "passo": 2.2, "dano": 28.0, "raio": 2.7, "arco": 80.0, "forte": true}],
		"pesado": {"a": "golpe_forte", "bate": 0.48, "bate2": 1.15, "fim": 1.45, "ritmo": 1.25, "passo": 1.8, "dano": 24.0, "raio": 2.7, "arco": 180.0, "forte": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.9, "ritmo": 1.0, "passo": 4.8, "dano": 36.0, "raio": 2.7, "arco": 90.0, "forte": true}},
	"montante": {
		"arma": "Montante", "rasto": Color(1.0, 0.85, 0.6), "ponta": [0.3, 1.5], "chega": 5.4, "carga": 4,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.45, "volta": "golpe_1_volta", "ritmo": 0.70, "passo": 1.1, "dano": 27.0, "raio": 3.1, "arco": 170.0, "firme": true},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.55, "volta": "golpe_2_volta", "ritmo": 0.72, "passo": 1.1, "dano": 29.0, "raio": 3.1, "arco": 180.0, "firme": true},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "ritmo": 0.95, "passo": 1.5, "dano": 46.0, "raio": 3.4, "arco": 320.0, "forte": true, "firme": true, "lua": true}],
		"pesado": {"a": "golpe_3", "bate": 0.64, "fim": 1.05, "ritmo": 0.82, "passo": 1.8, "dano": 54.0, "raio": 3.3, "arco": 200.0, "forte": true, "firme": true, "chao": 1.2},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.85, "passo": 4.2, "dano": 48.0, "raio": 3.1, "arco": 100.0, "forte": true, "firme": true}},
	"machado": {
		"arma": "Machado", "rasto": Color(1.0, 0.68, 0.42), "ponta": [0.45, 0.95], "chega": 4.8, "carga": 5,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.43, "volta": "golpe_1_volta", "ritmo": 0.86, "passo": 1.1, "dano": 22.0, "raio": 2.3, "arco": 120.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.52, "volta": "golpe_2_volta", "ritmo": 0.88, "passo": 1.1, "dano": 24.0, "raio": 2.3, "arco": 130.0},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.0, "ritmo": 1.05, "passo": 1.5, "dano": 40.0, "raio": 2.6, "arco": 120.0, "forte": true, "chao": 0.8}],
		"pesado": {"a": "arremesso", "bate": 0.42, "fim": 0.85, "ritmo": 1.1, "passo": 0.0, "dano": 38.0, "raio": 0.0, "arco": 0.0, "forte": true, "tiro": "machado"},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.92, "passo": 4.4, "dano": 42.0, "raio": 2.5, "arco": 100.0, "forte": true}},
	"foice": {
		"arma": "Foice", "rasto": Color(0.78, 0.62, 1.0), "ponta": [0.75, 1.25], "chega": 5.4, "carga": 6,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.45, "volta": "golpe_1_volta", "ritmo": 0.85, "passo": 0.9, "dano": 18.0, "raio": 3.2, "arco": 260.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.53, "volta": "golpe_2_volta", "ritmo": 0.87, "passo": 0.9, "dano": 19.0, "raio": 3.2, "arco": 270.0},
			{"a": "golpe_3", "bate": 0.64, "fim": 1.02, "ritmo": 1.0, "passo": 1.0, "dano": 33.0, "raio": 3.5, "arco": 360.0, "forte": true, "lua": true}],
		"pesado": {"a": "golpe_3", "bate": 0.64, "fim": 1.05, "ritmo": 0.92, "passo": 0.6, "dano": 40.0, "raio": 4.2, "arco": 360.0, "forte": true, "lua": true, "puxa": 9.0},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "ritmo": 0.95, "passo": 4.4, "dano": 34.0, "raio": 3.2, "arco": 160.0, "forte": true}},
	"adagas": {
		"arma": "Adagas", "rasto": Color(1.0, 0.55, 0.52), "ponta": [0.1, 0.5], "chega": 5.0, "carga": 4, "rola": 9.0, "par": true,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.36, "volta": "golpe_1_volta", "ritmo": 1.55, "passo": 1.2, "dano": 9.5, "raio": 2.1, "arco": 110.0},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.42, "volta": "golpe_2_volta", "ritmo": 1.6, "passo": 1.2, "dano": 10.0, "raio": 2.1, "arco": 110.0},
			{"a": "golpe_1", "bate": 0.21, "fim": 0.36, "volta": "golpe_1_volta", "ritmo": 1.6, "passo": 1.2, "dano": 10.0, "raio": 2.1, "arco": 110.0},
			{"a": "golpe_forte", "bate": 0.48, "bate2": 1.15, "fim": 1.35, "ritmo": 1.75, "passo": 1.6, "dano": 14.0, "raio": 2.3, "arco": 160.0, "forte": true}],
		"pesado": {"a": "investida", "bate": 0.31, "fim": 0.72, "ritmo": 1.35, "passo": 7.5, "dano": 34.0, "raio": 2.4, "arco": 200.0, "forte": true, "atravessa": true},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.75, "ritmo": 1.25, "passo": 5.6, "dano": 30.0, "raio": 2.3, "arco": 100.0, "forte": true}},
	"arco": {
		"arma": "Arco", "rasto": Color(1.0, 0.88, 0.55), "ponta": [0.1, 0.6], "chega": 26.0, "carga": 3,
		"combo": [
			{"a": "arremesso", "bate": 0.42, "fim": 0.62, "ritmo": 1.35, "passo": 0.0, "dano": 17.0, "raio": 0.0, "arco": 0.0, "tiro": "seta"},
			{"a": "arremesso", "bate": 0.42, "fim": 0.62, "ritmo": 1.4, "passo": 0.0, "dano": 18.0, "raio": 0.0, "arco": 0.0, "tiro": "seta"},
			{"a": "arremesso", "bate": 0.42, "fim": 0.72, "ritmo": 1.3, "passo": 0.0, "dano": 14.0, "raio": 0.0, "arco": 0.0, "tiro": "seta", "leque": 3}],
		"pesado": {"a": "arremesso", "bate": 0.42, "fim": 0.85, "ritmo": 0.85, "passo": 0.0, "dano": 46.0, "raio": 0.0, "arco": 0.0, "forte": true, "tiro": "setaforte"},
		"investe": {"a": "arremesso", "bate": 0.42, "fim": 0.8, "ritmo": 1.2, "passo": 0.0, "dano": 30.0, "raio": 0.0, "arco": 0.0, "forte": true, "tiro": "seta", "recua": true}},
	"vara": {
		"arma": "Cetro", "rasto": Color(0.62, 0.85, 1.0), "ponta": [0.3, 0.8], "chega": 17.0, "carga": 4,
		"combo": [
			{"a": "golpe_1", "bate": 0.21, "fim": 0.42, "volta": "golpe_1_volta", "ritmo": 1.05, "passo": 0.0, "dano": 13.0, "raio": 0.0, "arco": 0.0, "tiro": "luz"},
			{"a": "golpe_2", "bate": 0.25, "fim": 0.50, "volta": "golpe_2_volta", "ritmo": 1.05, "passo": 0.0, "dano": 14.0, "raio": 0.0, "arco": 0.0, "tiro": "luz"},
			{"a": "magia_solta", "bate": 0.2, "fim": 0.6, "ritmo": 1.0, "passo": 0.0, "dano": 12.0, "raio": 0.0, "arco": 0.0, "tiro": "luz", "leque": 3}],
		"pesado": {"a": "golpe_3", "bate": 0.64, "fim": 1.0, "ritmo": 1.05, "passo": 0.4, "dano": 32.0, "raio": 3.4, "arco": 360.0, "forte": true, "chao": 1.0},
		"investe": {"a": "investida", "bate": 0.31, "fim": 0.95, "passo": 3.6, "dano": 25.0, "raio": 2.6, "arco": 100.0, "forte": true}},
}


## A ficha do herói com outra arma na mão: o corpo é o mesmo, os golpes são os da arma.
static func ficha(base: Dictionary, tipo: String) -> Dictionary:
	var f := base.duplicate()
	f.erase("rola")
	f.merge(GOLPES[tipo], true)
	return f

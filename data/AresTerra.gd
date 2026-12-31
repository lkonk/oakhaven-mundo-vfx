class_name AresTerra
extends RefCounted
## O ar de cada terra: tinge o céu, a névoa e a luz da hora do dia. O que falta vale 1 (ou 0 nas nuvens).
## perto: quanto mais baixo, mais carregado o ar. camada e fachos multiplicam; bancos soma.
## po: cor do que anda no ar; quanto; tamanho; queda (neve e cinza caem, pólen paira).

const PADRAO := {"luz": Color.WHITE, "forca": 1.0, "ambiente": Color.WHITE, "ceu": Color.WHITE, "nevoa": Color.WHITE, "perto": 1.0, "camada": 1.0, "bancos": 0.0, "fachos": 1.0, "nuvens": 0.0, "vento": 1.0, "cor": 1.06, "po": Color(1.0, 0.93, 0.66), "po_quanto": 0.35, "po_tamanho": 1.0, "po_queda": 0.02}

const TERRAS := {
	"breu": {"camada": 1.9, "bancos": 0.3, "fachos": 1.5, "luz": Color(0.94, 1.0, 0.86), "forca": 0.9, "ambiente": Color(0.78, 1.08, 1.04), "nevoa": Color(0.62, 1.0, 0.92), "perto": 0.45, "po": Color(0.72, 1.0, 0.62), "po_quanto": 0.8, "po_tamanho": 1.4},
	"m_neve": {"camada": 1.0, "bancos": 0.05, "fachos": 0.6, "luz": Color(0.96, 0.98, 1.0), "ambiente": Color(0.98, 1.02, 1.1), "nevoa": Color(1.0, 1.02, 1.06), "perto": 0.6, "nuvens": 0.12, "vento": 1.3, "po": Color.WHITE, "po_quanto": 1.0, "po_tamanho": 1.7, "po_queda": 1.0},
	"geada": {"camada": 1.3, "bancos": 0.15, "fachos": 0.6, "luz": Color(0.92, 0.97, 1.0), "ambiente": Color(0.95, 1.04, 1.12), "nevoa": Color(0.95, 1.02, 1.08), "perto": 0.5, "nuvens": 0.16, "vento": 1.6, "po": Color.WHITE, "po_quanto": 1.0, "po_tamanho": 1.9, "po_queda": 1.3},
	"m_brasa": {"camada": 1.2, "bancos": 0.1, "fachos": 1.0, "luz": Color(1.0, 0.86, 0.74), "ambiente": Color(1.12, 0.86, 0.84), "ceu": Color(1.08, 0.82, 0.74), "nevoa": Color(1.1, 0.72, 0.6), "perto": 0.5, "nuvens": 0.14, "po": Color(1.0, 0.5, 0.2), "po_quanto": 1.0, "po_tamanho": 1.2, "po_queda": 0.25},
	"m_lumes": {"camada": 1.7, "bancos": 0.25, "fachos": 1.5, "ambiente": Color(0.76, 1.05, 1.1), "ceu": Color(0.88, 1.02, 1.05), "nevoa": Color(0.62, 1.02, 1.04), "perto": 0.5, "po": Color(0.5, 1.0, 0.9), "po_quanto": 0.9, "po_tamanho": 1.6},
	"m_reis": {"camada": 0.9, "bancos": 0.0, "fachos": 1.2, "luz": Color(1.0, 0.96, 0.84), "nevoa": Color(1.08, 1.0, 0.84), "po_quanto": 0.5},
	"m_roxo": {"ambiente": Color(1.04, 0.92, 1.12), "ceu": Color(1.0, 0.94, 1.06), "nevoa": Color(1.02, 0.9, 1.08), "po": Color(0.86, 0.7, 1.0), "po_quanto": 0.6},
	"m_azul": {"camada": 1.4, "bancos": 0.15, "fachos": 1.2, "ambiente": Color(0.84, 1.02, 1.12), "nevoa": Color(0.8, 1.0, 1.08), "perto": 0.6, "po": Color(0.6, 0.86, 1.0), "po_quanto": 0.8, "po_tamanho": 1.4},
	"m_lua": {"camada": 1.3, "bancos": 0.1, "fachos": 1.2, "nevoa": Color(0.9, 1.04, 1.0), "po": Color(0.95, 0.98, 1.0), "po_quanto": 0.5},
	"m_outono": {"camada": 1.1, "bancos": 0.05, "fachos": 1.5, "luz": Color(1.0, 0.93, 0.8), "ambiente": Color(1.06, 0.97, 0.92), "nevoa": Color(1.1, 0.96, 0.8), "perto": 0.7, "po": Color(1.0, 0.72, 0.3), "po_quanto": 0.8, "po_tamanho": 2.2, "po_queda": 0.5},
	"ossario": {"camada": 0.8, "bancos": 0.05, "fachos": 0.6, "luz": Color(1.0, 0.95, 0.82), "forca": 1.06, "ceu": Color(1.04, 1.0, 0.92), "nevoa": Color(1.18, 1.0, 0.76), "perto": 0.6, "vento": 1.3, "po": Color(1.0, 0.86, 0.6), "po_quanto": 0.7},
	"olhos": {"camada": 1.4, "bancos": 0.2, "fachos": 0.8, "luz": Color(1.0, 0.86, 0.8), "ambiente": Color(1.1, 0.84, 0.88), "ceu": Color(1.08, 0.82, 0.84), "nevoa": Color(1.12, 0.74, 0.74), "perto": 0.55, "po": Color(1.0, 0.5, 0.42), "po_quanto": 0.7},
	"penedia": {"camada": 0.5, "bancos": -0.1, "fachos": 0.6, "luz": Color(1.0, 0.92, 0.8), "nevoa": Color(1.16, 0.92, 0.76), "perto": 0.75, "po": Color(1.0, 0.8, 0.56), "po_quanto": 0.5},
	"sorvedouro": {"camada": 1.6, "bancos": 0.25, "fachos": 0.8, "luz": Color(0.94, 0.88, 1.0), "forca": 0.92, "ambiente": Color(1.0, 0.88, 1.2), "ceu": Color(0.9, 0.8, 1.12), "nevoa": Color(0.92, 0.78, 1.14), "perto": 0.5, "nuvens": 0.1, "po": Color(0.76, 0.56, 1.0), "po_quanto": 0.9, "po_tamanho": 1.4},
	"laminas": {"camada": 0.7, "bancos": -0.05, "fachos": 0.5, "ambiente": Color(0.96, 1.0, 1.06), "nevoa": Color(0.98, 1.0, 1.04), "nuvens": 0.08, "vento": 1.35},
	"cascatas": {"camada": 1.7, "bancos": 0.3, "fachos": 1.2, "ambiente": Color(0.92, 1.06, 1.06), "nevoa": Color(0.92, 1.05, 1.04), "perto": 0.65, "po": Color(0.9, 1.0, 1.0), "po_quanto": 0.7},
	"fontes": {"camada": 1.4, "bancos": 0.2, "fachos": 1.3, "luz": Color(1.0, 0.97, 0.88), "nevoa": Color(1.02, 1.03, 0.98), "po": Color(1.0, 0.8, 0.9), "po_quanto": 0.8, "po_tamanho": 1.8, "po_queda": 0.3},
	"pontes": {"camada": 1.6, "bancos": 0.25, "fachos": 0.7, "nevoa": Color(0.98, 1.0, 1.04), "perto": 0.7, "nuvens": 0.08, "vento": 1.25},
	"prumo": {"camada": 1.3, "bancos": 0.15, "fachos": 0.7, "luz": Color(0.92, 0.97, 1.0), "ambiente": Color(0.88, 1.0, 1.14), "ceu": Color(0.88, 0.96, 1.08), "nevoa": Color(0.78, 0.98, 1.12), "perto": 0.55, "po": Color(0.66, 0.92, 1.0), "po_quanto": 0.7},
	"ilhas": {"camada": 1.3, "bancos": 0.15, "fachos": 1.1, "ambiente": Color(0.92, 1.08, 1.08), "nevoa": Color(0.92, 1.08, 1.04), "nuvens": 0.1, "po": Color(1.0, 0.96, 0.7), "po_quanto": 0.6, "po_tamanho": 1.4},
	"bruma": {"camada": 2.2, "bancos": 0.45, "fachos": 1.2, "luz": Color(0.96, 0.98, 1.0), "forca": 0.9, "ambiente": Color(0.96, 1.04, 1.06), "nevoa": Color(1.0, 1.04, 1.04), "perto": 0.32, "nuvens": 0.16},
	"costa": {"camada": 0.8, "bancos": -0.05, "fachos": 0.8, "luz": Color(1.0, 0.98, 0.92), "ambiente": Color(0.96, 1.02, 1.06), "nevoa": Color(0.98, 1.02, 1.04), "vento": 1.25, "po": Color(1.0, 0.96, 0.82), "po_quanto": 0.3},
	"portagem": {"camada": 1.0, "bancos": 0.0, "fachos": 1.2, "luz": Color(1.0, 0.97, 0.88), "nevoa": Color(1.04, 1.0, 0.92)},
	"paul": {"camada": 1.9, "bancos": 0.35, "fachos": 1.2, "luz": Color(0.94, 1.0, 0.92), "ambiente": Color(0.86, 1.04, 1.02), "nevoa": Color(0.80, 1.0, 0.94), "perto": 0.5, "po": Color(0.8, 1.0, 0.7), "po_quanto": 0.6},
	"lancas": {"camada": 1.2, "bancos": 0.1, "fachos": 0.7, "luz": Color(1.0, 0.94, 0.86), "ambiente": Color(1.0, 0.96, 0.98), "nevoa": Color(1.06, 0.96, 0.88), "perto": 0.7, "vento": 1.2},
	"cinza": {"camada": 1.5, "bancos": 0.15, "fachos": 0.7, "luz": Color(0.98, 0.95, 0.92), "forca": 0.94, "ceu": Color(0.96, 0.95, 0.98), "nevoa": Color(0.98, 0.95, 0.96), "perto": 0.5, "nuvens": 0.12, "po": Color(0.8, 0.8, 0.82), "po_quanto": 0.8, "po_queda": 0.25},
	"lagoa": {"camada": 1.7, "bancos": 0.3, "fachos": 1.3, "luz": Color(0.96, 0.98, 1.0), "ambiente": Color(0.84, 1.0, 1.10), "ceu": Color(0.94, 0.99, 1.04), "nevoa": Color(0.82, 1.0, 1.06), "perto": 0.55, "po": Color(0.7, 0.95, 1.0), "po_quanto": 0.5},
	"serra": {"camada": 1.0, "bancos": 0.0, "fachos": 0.8, "ambiente": Color(0.98, 1.01, 1.04), "nevoa": Color(1.0, 1.01, 1.03), "perto": 0.8, "nuvens": 0.06, "vento": 1.2},
	"ermo": {"camada": 0.8, "bancos": 0.0, "fachos": 0.9, "luz": Color(1.0, 0.95, 0.84), "nevoa": Color(1.08, 0.99, 0.86), "perto": 0.8, "vento": 1.15, "po": Color(1.0, 0.9, 0.7), "po_quanto": 0.45},
	"marca": {"camada": 1.1, "bancos": 0.1, "fachos": 0.6, "luz": Color(0.95, 0.98, 1.0), "ambiente": Color(0.96, 1.03, 1.12), "nevoa": Color(0.98, 1.02, 1.08), "perto": 0.55, "nuvens": 0.14, "vento": 1.4, "po": Color(1.0, 1.0, 1.0), "po_quanto": 0.9, "po_queda": 0.5},
}

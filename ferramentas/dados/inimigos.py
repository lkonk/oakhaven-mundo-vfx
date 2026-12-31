"""Fichas das espécies trazidas da versão web -> data/inimigos/*.tres. Correr na raiz: python3 ferramentas/dados/inimigos.py"""
import json
P = {"parado": "z_parado", "andar": "z_andar"}; F = {"andar": "parado", "correr": "parado", "disparar": "parado"}
g = lambda a, r, b, alc, arco, passo, forca, fim, **k: dict(a=a, ritmo=r, bate=b if isinstance(b, list) else [b], alc=alc, arco=float(arco), passo=float(passo), forca=forca, fim=fim, **k)
garra = lambda a=2.1, f=1.0: g('z_garra', 1.0, .57, a, 80, 1.5, f, 1.35); gancho = lambda a=2.0, f=.8: g('gancho', .62, .27, a, 80, 1.3, f, .47)
corte = lambda a=2.9, f=.8: g('golpe_1', .55, .23, a, 130, 1.2, f, .43, segue=1); volta = lambda a=2.9, f=.9: g('golpe_2', .55, .27, a, 150, 1.2, f, .53); queda = lambda a=3.4, f=1.2, **k: g('golpe_3', .62, .67, a, 110, 1.6, f, 1.4, **({'chao': True} | k))
corre = lambda a=3.3, p=6, f=1.1: g('investida', .6, .33, a, 70, p, f, 1.1, longe=True); orbe = lambda a=16., n=1, **k: g('magia_abre', .55, .5, a, 360, 0, 1.0, .53, projetil=True, **({'tiros': n} if n > 1 else {}), **k)
anel = lambda r=10., f=1.2, **k: g('golpe_3', .6, .67, r + 4, 360, 0, f, 1.3, onda=r, **k); chama = lambda q, n=1: g('chamar', 1.1, .8, 20., 360, 0, 1.0, 1.3, chama=q, quantos=n, furia=True)
rajada = lambda a=3.4: g('golpe_forte', .85, [.5, 1.17, 1.87, 2.6], a, 150, 4.5, .8, 3.3, furia=True)
# nome, vida, dano, velocidade, andar, vista, alcance, raio, altura, firmeza, espera, matéria, xp, golpes, extras
E = {
 'arqueiro': ('Arqueiro do Poço', 70, 13, 3.2, 1.3, 26, 13, .38, 1.75, 14, (2.0, 3.2), 'carne', 16, [orbe(20.), gancho()], {}),
 'escudeiro': ('Escudeiro sem Voz', 150, 19, 3.1, 1.2, 18, 2.6, .45, 1.9, 48, (1.1, 2.1), 'metal', 22, [corte(), volta(), corre(3.2, 5)], {}),
 'brasido': ('Brasido', 60, 20, 4.8, 1.4, 20, 1.9, .4, 1.7, 12, (.8, 1.6), 'carne', 15, [garra(2.2, 1.0), g('gancho', .5, .27, 2.4, 120, 3.2, 1.3, .47, longe=True)], {'trocas': P}),
 'gelado': ('Gelado', 140, 18, 2.9, 1.0, 17, 2.1, .48, 2.05, 38, (1.2, 2.4), 'metal', 20, [garra(2.4), queda(3.0, 1.2)], {'trocas': P}),
 'enforcado': ('Enforcado', 78, 13, 4.3, 1.3, 19, 1.8, .38, 1.9, 12, (.8, 1.7), 'carne', 13, [garra(2.3), gancho(2.2)], {'trocas': P}),
 'carpideira': ('Carpideira', 90, 14, 2.6, 1.3, 24, 10, .4, 1.85, 12, (2.0, 3.4), 'alma', 22, [orbe(17., 2), chama('afogado', 1) | {'furia': False}], {'flutua': True, 'trocas': F}),
 'semeador': ('Semeador', 130, 16, 2.4, .9, 17, 2.2, .48, 1.9, 34, (1.4, 2.6), 'carne', 22, [garra(2.3), anel(6., .7)], {'trocas': P}),
 'alferes': ('Alferes da Legião', 135, 15, 3.8, 1.4, 22, 2.8, .42, 1.95, 26, (1.0, 2.0), 'metal', 26, [corre(3.4, 6), volta(3.1), chama('lanceiro', 1)], {}),
 'ramudo': ('Ramudo', 220, 21, 2.4, .9, 17, 2.8, .6, 2.6, 70, (1.6, 2.8), 'carne', 30, [queda(3.5), g('golpe_2', .4, .27, 3.4, 170, .8, .8, .53)], {}),
 'tecedeira': ('Tecedeira', 105, 14, 4.8, 1.8, 20, 2.4, .7, 1.5, 14, (.7, 1.6), 'carne', 20, [g('morde', 1.0, .34, 2.5, 80, 1.3, 1.0, .62), g('salta', 1.0, .42, 2.7, 80, 5.0, 1.3, .8, longe=True)], {'fera': 'tecedeira'}),
 'lobo': ('Lobo da Cinza', 70, 14, 7.0, 1.7, 26, 1.9, .42, 1.1, 10, (.7, 1.6), 'carne', 14, [g('morde', 1.0, .34, 2.1, 80, 1.6, 1.0, .62), g('salta', 1.0, .42, 2.3, 70, 5.0, 1.3, .8, longe=True)], {'fera': 'lobo'}),
 'draco': ('Draco', 120, 17, 5.4, 1.5, 24, 2.2, .55, 1.4, 22, (.9, 1.9), 'carne', 24, [g('morde', .9, .34, 2.5, 80, 1.5, 1.0, .62), g('sopra', 1.0, .45, 15., 360, 0, .9, .9, projetil=True)], {'fera': 'draco'}),
 'gargula': ('Gárgula', 160, 22, 5.8, 1.4, 22, 2.4, .55, 1.95, 44, (.9, 1.8), 'metal', 28, [g('morde', .8, .34, 2.7, 90, 1.6, 1.0, .62), g('salta', .85, .42, 3.0, 90, 6.5, 1.3, .8, longe=True)], {'fera': 'gargula'}),
 # senhores
 'cavaleiro_negro': ('O Cavaleiro sem Senhor', 460, 23, 4.4, 1.5, 24, 2.9, .48, 2.0, 80, (.6, 1.3), 'metal', 160, [corte(3.2), volta(3.2), corre(3.4, 7), rajada()], {'chefe': True}),
 'viuva': ('A Viúva Branca', 640, 19, 3.6, 1.6, 26, 8, .55, 2.6, 95, (1.0, 2.0), 'alma', 240, [orbe(18., 4), anel(11.), volta(3.3, 1.2), chama('gelado')], {'chefe': True, 'flutua': True, 'trocas': F}),
 'bispo': ('O Bispo Emparedado', 640, 21, 3.4, 1.6, 26, 8, .55, 2.7, 95, (1.0, 2.0), 'alma', 250, [orbe(18., 3), anel(12.), volta(3.4, 1.2), chama('enforcado', 2)], {'chefe': True, 'flutua': True, 'trocas': F}),
 'fundidor': ('O Fundidor', 860, 30, 3.0, 1.2, 24, 3.6, .8, 3.0, 170, (1.1, 2.2), 'metal', 280, [queda(4.2, 1.2), anel(12.), volta(4.0), chama('brasido', 2)], {'chefe': True}),
 'rei': ('O Rei Debaixo', 980, 27, 3.8, 1.4, 26, 3.7, .75, 3.2, 170, (.8, 1.7), 'metal', 340, [corte(4.0), volta(4.0), queda(4.3), anel(12.), corre(4.0, 8), chama('escudeiro', 2)], {'chefe': True}),
 'centuriao': ('O Centurião das Papoilas', 880, 26, 4.0, 1.5, 26, 3.4, .6, 2.6, 140, (.8, 1.7), 'metal', 300, [corte(3.7), volta(3.7), corre(3.8, 8), rajada(3.8), chama('lanceiro', 2)], {'chefe': True}),
 'lenhador': ('O Lenhador Oco', 1040, 32, 3.3, 1.2, 24, 3.9, .85, 3.3, 200, (1.1, 2.2), 'carne', 340, [queda(4.6, 1.3), g('golpe_2', .4, .27, 4.4, 190, 1.0, .9, .53), anel(12.), chama('ramudo')], {'chefe': True}),
 'reflexo': ('O Teu Reflexo', 620, 24, 5.6, 1.6, 28, 2.8, .42, 1.8, 70, (.4, 1.0), 'alma', 300, [corte(3.0), volta(3.0), queda(3.2), corre(3.2, 8), rajada(3.2)], {'chefe': True}),
 'serpe': ('Urrasca, a Serpe do Castelo', 1300, 28, 4.6, 1.8, 34, 4.6, 1.3, 3.0, 260, (1.0, 2.0), 'carne', 420, [g('morde', .75, .34, 5.0, 90, 2.0, 1.1, .62), g('cauda', .8, .5, 6.2, 360, 0, 1.0, 1.0), g('sopra', .8, .45, 24., 360, 0, .9, 1.0, projetil=True, tiros=5), g('salta', .7, .42, 4.8, 100, 10., 1.3, .9, longe=True)], {'chefe': True, 'fera': 'serpe'}),
}
v = lambda x: json.dumps(x, ensure_ascii=False)
for q, (nome, vida, dano, vel, andar, vista, alc, raio, alto, firme, esp, mat, xp, gs, ex) in E.items():
    l = ['[gd_resource type="Resource" script_class="FichaInimigo" load_steps=2 format=3]', '', '[ext_resource type="Script" path="res://mundo_vfx/jogo/ficha_inimigo.gd" id="1"]', '', '[resource]', 'script = ExtResource("1")', f'quem = "{q}"', f'nome = "{nome}"']
    l += [f'{k} = {float(x)}' for k, x in dict(vida=vida, dano=dano, velocidade=vel, andar=andar, vista=vista, alcance=alc, raio=raio, altura=alto, firmeza=firme).items()] + [f'espera = Vector2({esp[0]}, {esp[1]})']
    l += [f'{k} = {v(ex[k])}' for k in ('chefe', 'flutua', 'fera', 'trocas') if k in ex] + [f'materia = "{mat}"', f'xp = {xp}', 'golpes = Array[Dictionary]([' + ', '.join(v(x) for x in gs) + '])', '']
    open(f'data/inimigos/{q}.tres', 'w').write('\n'.join(l))
print(len(E), 'fichas')

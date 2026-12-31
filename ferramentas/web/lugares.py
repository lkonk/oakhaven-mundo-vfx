"""Junta as tabelas da versão web em data/lugares.json (lugares, guardas, arcas, gente perdida, folhas).
Uso: python3 ferramentas/web/lugares.py SAI        SAI = pasta com tabelas.json e ermo.json (exporta.js tabelas)"""
import json, math, sys
SAI = sys.argv[1]
T = json.load(open(SAI + '/tabelas.json')); E = json.load(open(SAI + '/ermo.json'))
FRASES = {
 'cruz': 'Os quatro caminhos têm testemunhas.', 'moinho': 'Mói de noite, sem vento e sem grão.', 'areal': 'As mesas continuam postas.', 'valas': 'Cavaram fundo. Não chegou.',
 'breu': 'As árvores dão-lhe passagem.', 'carvao': 'O fumo sobe a direito, mesmo com vento.', 'lancas': 'Ninguém veio buscar os que ficaram.', 'abadia': 'O abade reza virado para a parede.',
 'torre': 'Fechou as portas à própria gente.', 'dentes': 'Contam-se doze. À volta, treze.', 'nau': 'Encalhou num mar que ainda não existia.', 'ermida': 'A água já chega ao altar.',
 'estalagem': 'Há sopa ao lume e ninguém à mesa.', 'farol': 'Alumia para dentro.', 'lumes': 'Luzinhas que chamam pelo nome.', 'mina': 'Foram cada vez mais fundo atrás do pão.',
 'colosso': 'Caiu de joelhos e ainda não acabou.', 'convento': 'As irmãs não sentem o frio. É esse o mal.', 'corvos': 'Eles veem-te primeiro.', 'aldeia': 'Os telhados fazem de pontes.',
 'gigante': 'Dormiu aqui, e a serra cresceu à volta.', 'brasal': 'Arde há um ano e ainda há casas.', 'fornalha': 'O ferro sai com voz.', 'reis': 'Onze coroas para um trono.',
 'urzes': 'Roxo até onde a vista alcança.', 'castelo': 'O dragão guarda a porta. A princesa, a chave.', 'covil': 'Os ossos maiores não são de gado.', 'corrente': 'Prende o céu à terra, dizem.',
 'legiao': 'As tendas esperam ordem de levantar.', 'arco': 'Por aqui passou um exército. Ainda passa.', 'cerco': 'Cercaram-se uns aos outros.', 'cabana': 'O mago pede ajuda. Por escrito, em todas as portas.',
 'espelho': 'O que está do outro lado chega primeiro.', 'nome': 'Quem a lê esquece uma palavra.', 'velas': 'Moem luar. O pão sai branco.', 'estrela': 'Os telhados apontam para uma que já caiu.',
 'lobos': 'A cerca está do lado de fora.', 'folhas': 'É outubro todo o ano.', 'carvalho': 'O rei tem raízes e não abdica.', 'escada': 'Sobe-se de joelhos ou não se sobe.',
 'milolhos': 'Fecha um, abrem-se os outros.', 'sorvo': 'Tudo cai para o meio, devagar.', 'monolito': 'Pesa tanto que não toca no chão.', 'ossada': 'Bebe-se água fresca entre as costelas.',
 'deitado': 'O túmulo é do tamanho do rei.', 'espadas': 'Três gigantes largaram-nas e foram-se.', 'trespassada': 'A lança é do tamanho de uma torre.', 'montante': 'A vila cresceu à volta do golpe.',
 'prometida': 'Espera na ponte desde o noivado.', 'guardioes': 'Um olha o nascente. O outro, quem vem de lá.', 'vertedora': 'Verte há mil anos e o cântaro não vaza.', 'santo': 'As cascatas nascem-lhe das mãos.',
 'dragoes': 'Dois dragões de pedra. Um deles, talvez.', 'anjo': 'As asas ficaram à tona.', 'vermelha': 'Casas cavadas como celas de abelha.', 'crista': 'O último degrau antes do céu.',
 'barbas': 'Os rostos da serra ainda franzem a testa.', 'escarpa': 'Reza-se com as costas no abismo.', 'bandeiras': 'O vento lê as mensagens primeiro.', 'esporao': 'Uma casa a mais na ponta do mundo.',
 'lago': 'A torre entrou na água e gostou.', 'pendentes': 'Constroem-se de cima para baixo.', 'arcosmar': 'O mar fez portas para si.', 'abobada': 'O rio aprendeu a andar no escuro.',
 'porta': 'Quem a fez não ficou do lado de cá.', 'boca': 'A pedra tem fome antiga.', 'muralhas': 'O inverno tem fronteira e guarda.', 'agulha': 'Fia neve, e a neve lembra-se.',
 'suspensas': 'Caíram para cima.', 'saloes': 'A montanha tem salas e dono.', 'poco': 'Pestaneja quando lhe atiras uma pedra.', 'ninfeu': 'As fontes repartiram-se com a taça.',
 'cais': 'O barco sai à hora das nuvens.',
}
SEDE = {k: v for k, v in T['quest-ermo']['SEDE'].items()}; SEDE.update({k: v['p'] for k, v in T['quest-ermo']['BADALOS'].items()})
SENHOR = {'abadia': 'abade', 'breu': 'mae', 'torre': 'alcaide', 'convento': 'viuva', 'fornalha': 'fundidor', 'reis': 'rei', 'castelo': 'serpe', 'arco': 'centuriao', 'espelho': 'reflexo', 'carvalho': 'lenhador'}
LONGE = T['quest-longe']['SENHORES_LONGE']; VET = T['quest-itens']['VETERANOS']; PER = T['quest-itens']['PERIGO']
PODER = {'abadia', 'breu', 'torre', 'convento', 'fornalha', 'reis', 'castelo', 'arco', 'espelho', 'carvalho', 'sorvo', 'agulha', 'estrela', 'muralhas'}
lugares = [
 {'id': 'portagem', 'nome': 'Portagem', 'frase': 'Enquanto houver lume, há cidade.', 'x': 0, 'z': -58, 'raio': 62, 'fogueira': [-5.5, -49.5], 'bando': [], 'arcas': [], 'perigo': 0},
 {'id': 'calcada', 'nome': 'A Calçada', 'frase': 'Cinco fogos. O mar respeita-os.', 'x': 0, 'z': 34, 'raio': 32, 'bando': [], 'arcas': [[0, 78, {'fulgor': 1}, None]], 'perigo': 0},
]
for l in T['core-longe']['TODOS']:
    i = l['id']; fx, fz = l['fogo']; r = l['r']
    q = {'id': i, 'nome': l['nome'], 'frase': FRASES[i], 'x': l['x'], 'z': l['z'], 'raio': max(r, 18) + 6, 'fogueira': [l['x'] + fx, l['z'] + fz], 'perigo': PER.get(i, 3), 'bioma': l.get('bioma', '')}
    bando = []; n = 0; a0 = sum(map(ord, i)) * 0.7
    for quem, k in E['GUARDAS'].get(i, []):
        if quem == SENHOR.get(i): continue
        for _ in range(k):
            # em anel à volta do centro, longe da fogueira
            for t in range(24):
                a = a0 + n * 2.4 + t * 0.7; d = r * (0.35 + 0.4 * ((n * 0.618 + t * 0.13) % 1)); x = l['x'] + math.cos(a) * d; z = l['z'] + math.sin(a) * d
                if math.hypot(x - l['x'] - fx, z - l['z'] - fz) > 8: break
            bando.append([quem, round(x, 1), round(z, 1)]); n += 1
    q['bando'] = bando
    if i in VET or i in T['quest-longe']['VETERANOS_LONGE']: q['veterano'] = VET.get(i) or T['quest-longe']['VETERANOS_LONGE'][i]
    s = []
    if i in SENHOR:
        d = SEDE[i]; s.append({'quem': SENHOR[i], 'x': l['x'] + d[0], 'z': l['z'] + d[1]})
    for e in LONGE.get(i, []):
        s.append({'quem': e['t'], 'x': l['x'] + e['p'][0], 'z': l['z'] + e['p'][1], 'nome': e['nome'], 'cor': e['cor'], 'k': e['k'], 'vida': e.get('hp', 1.0)})
    if s: q['senhores'] = s
    q['arcas'] = []
    if i in E['PERDIDOS']:
        p = E['PERDIDOS'][i]; q['perdidos'] = {'x': l['x'] + p['p'][0], 'z': l['z'] + p['p'][1], 'g': p['g'], 'n': p['n'], 'diz': p['diz'], 'ganha': {k: v for k, v in p.items() if k in ('ervas', 'ferro', 'pao', 'ouro')}}
    lugares.append(q)
por = {l['id']: l for l in lugares}; solta = []
base = {l['id']: l for l in T['core-longe']['TODOS']}
for a in E['ARCAS']:
    onde, dx, dz, premio = a[:4]; dy = a[4] if len(a) > 4 else None
    l = onde if isinstance(onde, dict) else base[onde]; x, z = round(l['x'] + dx, 2), round(l['z'] + dz, 2); y = round(l['y'] + dy, 2) if dy else None
    (solta if isinstance(onde, dict) else por[onde]['arcas']).append([x, z, premio, y])
for i in PODER: por[i]['arcas'][0][2]['poder'] = 1
# as 24 folhas: do mais perto ao mais longe, ao lado da fogueira de cada lugar
FO = T['quest-livro']['FOLHAS']; CAD = T['quest-livro']['CADERNOS']; ordem = ['cruz', 'moinho', 'ermida', 'nau', 'areal', 'dentes', 'abadia', 'torre', 'breu', 'valas', 'lancas', 'aldeia', 'convento', 'farol', 'reis', 'fornalha', 'castelo', 'cabana', 'estrela', 'muralhas', 'carvalho', 'anjo', 'guardioes', 'milolhos']
folhas = []
for n, t in enumerate(FO):
    t = t if isinstance(t, str) else t.get('t', ''); q = por[ordem[n]]; fx, fz = q['fogueira']; a = math.atan2(q['z'] - fz, q['x'] - fx) + 0.8
    folhas.append([round(fx + math.cos(a) * 4.5, 1), round(fz + math.sin(a) * 4.5, 1), 'Folha %d. %s' % (n + 1, CAD[n // 6]), t])
regioes = T['core-mapa']['REGIOES']
# gente das figuras novas, posta à mão em data/lugares.json: não vem da versão web, por isso passa de um ficheiro para o outro
NOVOS = {'bruxa', 'vela', 'guizo', 'palido', 'rimado', 'glacia', 'sentinela_gelo', 'senhor_geada', 'colosso_gelo', 'cornuda', 'forjadeira', 'farao_fogo',
         'guarda_areia', 'muralha_areia', 'rainha_areia', 'dama_lago', 'mare_viva', 'aurea', 'ceifador_alado', 'vazio_roxo', 'abissal'}
antes = json.load(open('data/lugares.json'))
for q in antes['lugares']:
    if q['id'] in por:
        por[q['id']]['bando'] += [b for b in q['bando'] if b[0] in NOVOS]
for t, l in antes['ronda'].items():
    E['RONDA'].setdefault(t, []).extend(x for x in l if x in NOVOS and x not in E['RONDA'][t])
json.dump({'lugares': lugares, 'arcas': solta, 'folhas': folhas, 'regioes': regioes, 'ronda': E['RONDA'], 'recantos': [[r['k'], round(r['x'], 1), round(r['z'], 1)] for r in T['core-recantos']['RECANTOS']]}, open('data/lugares.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print(len(lugares), 'lugares', sum(len(l['arcas']) for l in lugares), 'arcas', len(solta), 'soltas', len(folhas), 'folhas', sorted({b[0] for l in lugares for b in l['bando']} | {s['quem'] for l in lugares for s in l.get('senhores', [])}))

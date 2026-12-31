# Como se faz o mapa

O mapa de 4 × 4 km sai destes programas, sem modelar nada à mão. O jogo não precisa deles para correr.

1. Desenho: `geo.py` (montanhas, lagoa, rios, regiões) e `sitios.py` (onde fica cada lugar). Vê-se com `pinta.py`.
2. Mundo: `monta.py`, `estradas.py`, `relevo.py`, `chao.py`, `pontes.py`, `carta.py` (o mapa de pergaminho e o do minimapa), `pacote.py`.
3. No Godot, sem janela: `ferramentas/mundo/grava_mapa.gd`, `ferramentas/mundo/ergue_ruinas.gd` (cidades, Calçada, Sé e pontes), outra vez `pacote.py` e `grava_mapa.gd`.
4. Alicerces e beiras: `ferramentas/mundo/alicerces.gd` e `beira.gd`. No fim, a prova `integridade mundo`.

Trabalha tudo em `/tmp/w4`. As construções soltas (torres, casas, moinhos) vêm do mundo de 6 × 6 km, tal como estava no commit `a5969ca`; o traçado, o relevo, os rios, as estradas e as cidades são novos.

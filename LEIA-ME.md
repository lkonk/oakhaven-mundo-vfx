# A Calçada dos Afogados

Jogo de vigília em Godot 4 (testado no 4.3 e no 4.7, renderizador **Mobile**). Mapa de 1 × 1 km, 7 dias e 7 noites.

## Jogar
Importe o repositório no Xogot (ou clone e abra no Godot), espere a importação e toque em **Executar**. Funciona com o celular deitado ou em pé.

De **dia**, explore: acenda fogueiras (turfa), abra arcas, colha turfa e ferro, fale com a gente da Portagem e enfrente os três senhores (cada um guarda um badalo). Ao **entardecer**, decida quem entra e acenda os cinco fogos da calçada. À **noite**, segure os afogados antes do portão. De **manhã**, escolha uma obra. No sétimo amanhecer, 22 pessoas salvam a cidade.

| | Toque | Teclado | Controle (Xbox) |
|---|---|---|---|
| Andar / correr | vara à esquerda, puxe mais para correr | WASD / Ctrl | alavanca esquerda / L3 |
| Olhar / prender a mira | arraste à direita / losango | – / Tab | alavanca direita / R3 |
| Golpe / pesado | espada / martelo | J / K | X / Y ou RT |
| Esquiva / salto | seta curva / setas para cima | Shift / espaço | B / A |
| Defender e aparar | escudo | L | LB ou LT |
| Poder / trocar | chama / seta ao lado | F / E, Q | RB / direcional ← → |
| Frasco / usar | frasco / botão que aparece | H / R | direcional ↓ / ↑ |
| Mapa / menu | minimapa / três riscas | M / Esc | Back / Start |

As letras mudam em **Opções**: Automático, Switch (GameSir Nova Lite), Xbox ou PlayStation.

**Ensaio**, na tela inicial, tem todos os poderes e chefes e nunca grava na partida.

## Onde fica cada coisa
| Pasta | O quê |
|---|---|
| `calcada/dados/` | inimigos (`.tres`), luz de cada hora, água, terreno, mapa |
| `calcada/jogo/dados_calcada.gd` | heróis, poderes, obras, noites, caravanas, falas, finais |
| `calcada/jogo/partida.gd` | estado da partida e gravação com cópia de segurança |
| `calcada/jogo/vigilia_calcada.gd` | dia, entardecer, noite e manhã |
| `calcada/jogo/hud_calcada.gd`, `painel_calcada.gd` | tela de jogo e menus |
| `calcada/mundo/mapa_calcada.gd` | relevo, rio, estradas e pontes |
| `calcada/mundo/lugares.gd`, `pecas.gd` | os 13 lugares e as peças das construções |
| `mundo_vfx/` | personagens, poderes e o teste anterior (tem o seu `LEIA-ME.md`) |

Trocar uma peça por um `.glb` seu: as peças nascem em `pecas.gd` com o pivô no chão, ao centro. Basta devolver a malha do `.glb` na mesma função.

## Lista de testes no iPhone
Xogot em tela cheia, som ligado, primeiro só com o toque e depois com o GameSir Nova Lite.

- [ ] Abre e chega à tela inicial. Quantos segundos?
- [ ] Nenhum botão fica debaixo do entalhe ou da barra de baixo, deitado e em pé.
- [ ] Praça e estrada a correr: sem saltos na imagem.
- [ ] Noite 3 ou mais, com chuva e três poderes seguidos: continua fluido? (Opções mostra os quadros por segundo.)
- [ ] 15 minutos seguidos: não fecha sozinho nem aquece demais.
- [ ] Atravessar as duas pontes e subir à Torre do Alcaide: não cai nem fica preso.
- [ ] Controle: as letras certas aparecem; andar, correr, golpe, defesa, poder e menus respondem.
- [ ] Som do golpe e do poder sai junto com a imagem; a música muda de dia para noite.
- [ ] Jogar o Ensaio, voltar e ver que **Continuar** está igual.
- [ ] Fechar o Xogot a meio do dia e abrir: a partida volta à última fogueira, conversa ou manhã.

## Origem
Corpos e animações: Quaternius (CC0). Fontes: ver `mundo_vfx/fontes/`. Mundo, efeitos, textos, sons e música: feitos para este jogo, por código.

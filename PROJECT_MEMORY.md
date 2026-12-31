# Memória do projeto: A Calçada dos Afogados

Ler antes de mexer. Se este ficheiro e o código disserem coisas diferentes, manda `core/WorldModeConfig.gd`.

## O que vale (ACTIVE)
| Chave | Valor |
|---|---|
| `active_world_id` | `calcada_aberta_01` |
| `active_seed` | `731190426` |
| `entry_scene_path` | `res://world/scenes/OpenWorldEntry.tscn` |
| `PROGRESSION_MODE` | `OPEN_LEGACY_ER` |
| `VISUAL_STYLE` | `cel_shading_dark_adventure_fantasy` |
| `world_size_m` | `4096.0` (canto em X -2296, Z -438; norte é +Z, poente é +X) |
| manifesto | `res://world/manifest.tres` (blocos de 256 m, `chunk_0_0` = Ilha do Desembarque) |
| construções | assentes em `world/dados/alicerces.res`; mudou uma, corre `ferramentas/mundo/alicerces.gd` e a prova `integridade` |
| beira da estrada | `world/dados/beira.res`; mudaram estradas, construções ou `data/densidade.json` (`corredor`), corre `ferramentas/mundo/beira.gd` e as provas `densidade` e `integridade` |
| golpes dos inimigos | `data/movesets/<inimigo>.tres` (contratos em `ai/`); nunca por nome no código do corpo |
| `spawn_transform` | (-338, 0.6, -288), virado ao norte, para a Ponte da Travessia e a Portagem |

**Campanha:** exploração aberta. Marcos da calçada, fogueiras de regresso, terras que abrem aos poucos (nível, badalos, fogueiras), masmorras, três badalos da Sé e Ausenda no fim da calçada. Dois fins, e o mundo continua depois deles.
**Cidades, portões e muralhas** são ruínas, abrigo e entradas de masmorra. Nunca bases a defender.
**Dia, tarde e noite** são ambiente. À noite há mais encontros. Nada acaba quando a hora muda.
**Cair** deixa as moedas no chão, para ir buscar. **Descansar** enche o herói e volta a povoar os lugares.

## O que deixou de valer (SUPERSEDED)
| Era | Agora |
|---|---|
| Mapa de 6 × 6 km herdado da versão web, com a Portagem inteira e as outras cinco cidades iguais entre si | mapa novo de 4 × 4 km (31/12): relevo, rios, estradas, terras e cidades refeitos; `ferramentas/mapa/LEIA-ME.md` diz como se faz |
| Defesa da cidade, portão com vida, soldados, estacas, balistas, azeite | nada; o ferro das obras volta às partidas antigas |
| Ondas da noite e inimigos em marcha | guardas de cada lugar e encontros ao acaso |
| Relógio de sete noites, livro da manhã, 22 pessoas para vencer | dia e noite sem prazo |
| Derrota por queda da muralha | não há |
| Começar na praça da Portagem | chegar pela praia da Ilha do Desembarque |
| `PortagemDefenseEntry.tscn`, `principal.tscn` | `OpenWorldEntry.tscn` |
| Versão web (HTML5/Three.js) e as ferramentas que a liam | Godot 4, só |

O legado está em `res://_archive/legacy_html_spawn/`. A pasta tem `.gdignore`: o Godot não a vê e nada a pode instanciar. A lista completa é `WorldModeConfig.DEPRECATED_PATHS`. **Nunca usar o legado como recurso de emergência.**

Ficam, por não serem prazo de campanha: o tempo das provas dos colégios (desafio opcional) e a corrida com a Lia.

## Inventário (não se perde nada disto)
`MELHORAR:` para o que existe, `NOVO:` só para o inédito.

- `MELHORAR:` 4 heróis com arma fixa, segunda arma, montarias (cavalo e loba), 43 poderes com 4 fases, 18 terras, 82 lugares, 10 masmorras, 13 colégios, 12 histórias, 33 inimigos, cada um com os seus golpes, clima, companheiros, árvore de talentos, 5 perfis de desempenho.
- `NOVO:` Hoste da Ferrugem (feita). Falta a Cripta da Sé.
- `NOVO:` 11 poderes de aparição (Proa do Naufrágio, Corvo-Mor, Manopla do Gigante, Cortejo de Lanternas, Cavalaria Afogada, O Pêndulo, Farol dos Afogados, Cadafalso, Matilha de Brasa, Salto do Leviatã, Portão da Sé). Entraram no lugar de 11 que saíram; os índices não mudam, por causa das partidas guardadas.
- `MELHORAR:` Andorinhas de Brasa, Estilha, Vaga, Bolha do Fundo, Âncora de Arrasto e Aríete de Vento: as mesmas regras, imagem refeita.
- **Não voltam:** raízes, tentáculos e mãos a brotar do chão (pedido do William, 31/12).

## Regras de feitura
- Godot 4 (Xogot no iPhone), GDScript 4.3 a 4.7, renderizador Mobile.
- Sem modelação à mão, sem UV unwrap nem bake no computador: *kitbash* em GDScript, peças CC0 e *proxies* com `Marker3D` (`origin_ground` e encaixes, `core/ProxyContract.gd`) para trocar por `.glb` depois.
- Imagem: degraus de luz, contraluz pintado, sombras frias e saturadas, quentes só em brasa, lanternas, relíquias e vitrais. Nada de cinzento lavado nem de brilho chapado.
- Um PR pequeno de cada vez. Cada um leva o que mudou, como se liga e a lista de medições no Xogot com a GameSir Nova Lite.

## Plano em curso
1. Memória, modo aberto e fim do cerco (feito).
2. `WorldManifest`, cena de entrada e zona inicial (`chunk_0_0`) (feito).
3. Alicerces, encaixe das muralhas, colisão do terreno e `WorldIntegrityValidator` (feito).
4. `res://ai/`: padrões, arquétipos e um jogo de golpes próprio para cada inimigo (feito).
5. Densidade do mundo e shaders de terreno e de pedra (feito).
6. Mapa novo de 4 × 4 km: Lagoa Negra ao centro, a Calçada a atravessá-la, a Sé na ilha, seis cidades em ruínas (feito).
7. Poderes novos: aparições grandes com silhueta própria (feito).

Por fazer, quando ele escolher: Cripta da Sé (`NOVO:`).

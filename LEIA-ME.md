# A Calçada dos Afogados

Jogo de exploração em Godot 4 (testado no 4.3 e no 4.7, renderizador **Mobile**). Aventura e fantasia num mundo aberto de 4 × 4 km. O que vale e o que já não vale: `PROJECT_MEMORY.md`.

## Jogar
Importe o repositório no Xogot (ou clone e abra no Godot), espere a importação e toque em **Executar**. Funciona com o celular deitado ou em pé.

Vai para onde quiseres. **Fogueiras** (1 turfa) são regresso, descanso e viagem: descansar enche a vida e volta a povoar os lugares. **Cair** deixa as moedas no chão; vai buscá-las antes de cair outra vez. Três senhores guardam os **badalos da Sé**. A sul da Portagem, acende os cinco **marcos da calçada**: com eles acesos e um badalo na mão, Ausenda responde no fim dela. De noite anda mais gente fora de casa. Nada tem prazo.

| | Toque | Teclado | Controle (Xbox) |
|---|---|---|---|
| Andar / correr | vara à esquerda, puxe mais para correr | WASD / Ctrl | alavanca esquerda / L3 |
| Olhar / prender a mira | arraste à direita / losango | – / Tab | alavanca direita / R3 |
| Golpe / pesado | espada / martelo | J / K | X / Y ou RT |
| Rolar (quickstep com a mira presa) / salto | seta curva / setas para cima | Shift / espaço | B / A |
| Defender e aparar | escudo | L | LB |
| Mudar a forma da arma | roda dentada | C | LT |
| Quatro casas (feitiços ou habilidades) | os quatro discos em arco | 1, 2, 3, 4 | RB preso + X, Y, B, A |
| Ataque mágico básico, ou consumível | disco grande | F | toque em RB |
| Trocar o consumível (só quem não faz magia) | seta ao lado | E, Q | direcional → |
| Chamar o cavalo, montar, desmontar | ferradura (cabeça de cavalo) | G | direcional ↑ |
| Trocar de arma | arma pequena | X | direcional ← |
| Frasco / usar | frasco / botão que aparece | H / R | direcional ↓ / ↑ |
| Mapa / menu | minimapa / três riscas | M / Esc | Back / Start |

As letras mudam em **Opções**: Automático, Switch (GameSir Nova Lite), Xbox ou PlayStation.

**A cavalo:** vara a fundo galopa e o botão de correr dá esporas; salto salta (outra vez no ar, segundo salto), defesa puxa a rédea. O golpe corta para o lado do inimigo; o golpe pesado a galope é uma carga; o poder sai da sela só com Gaspar e Mécia (Brites e Fernão atiram o consumível). Desmontar parado passa a perna; em andamento salta para o lado da vara, e golpear no ar cai em cima de quem lá estiver. Sem vara, segue a estrada sozinho. Recusa precipícios e água funda. A loba Geada amansa-se a nascente de Penhalta; as bardas fazem-se na ferreira.

**No mundo:** a Calçada e a Sé, seis cidades em ruínas, 83 lugares, 12 histórias com escolhas, 13 colégios com prova, 10 masmorras, peças de seis raridades com runas, sete segundas armas, uma árvore por ofício e encomendas.

**Gaspar e Mécia fazem magia:** quatro feitiços nas casas, de 46, cada um com a sua recarga, e um ataque básico sem custo. **Brites e Fernão não fazem:** têm quatro habilidades só deles (níveis 1, 3, 6 e 10) e consumíveis contados, que voltam na fogueira. Os feitiços aprendem-se com o nível, nas fogueiras, nas arcas, com as folhas do Livro Afogado e com os três senhores. Escolhem-se em **Menu, Poderes**. Alternar arma e feitiço faz o **laço**: mais 7% por elo.

**Ensaio**, na tela inicial, tem todos os poderes e chefes e nunca grava na partida.

## Onde fica cada coisa
Segue a Especificação Técnica 1.0.

| Pasta | O quê |
|---|---|
| `autoload/` | `GameState` (hora do mundo, ensaio), `SaveManager` (partida, cópia rotativa, código para levar a partida), `InputRouter` (toque, teclado, controles e letras), `AudioBusManager`, `PoolManager` |
| `core/` | `jogo_calcada.gd` liga tudo; `partida.gd` guarda os números; `dados_calcada.gd` tem heróis, obras, encontros e falas; `WorldModeConfig.gd` diz o modo do jogo e o que está SUPERSEDED; `jornada_calcada.gd` tem a hora, o descanso, os marcos e Ausenda; `QualityProfiles.gd` os 5 perfis; `ProxyContract.gd` a troca por `.glb`; `SceneValidator.gd` as provas do mundo |
| `world/` | `MapaMundo.gd` (perguntas ao mundo: altura, estrada, água), `RelevoMundo.gd`, `ObrasMundo.gd`, `FloraMundo.gd` e `RelvaMundo.gd` (o que se vê, por pedaços), `BiomeAtmosphere.gd` (luz de cada terra); os dados estão em `dados/` |
| `combat/` | `CombatFSM.gd`, `HitstopController.gd`, `PowersRegistry.gd` (46 feitiços, 8 habilidades e 3 consumíveis), `SpellCasterComponent.gd`, `SignatureSkillComponent.gd`, `magia_calcada.gd` (o que fazem), `VfxRig3D.gd` e `coreografias.gd` (como se veem) |
| `entities/` | heróis, inimigos, soldados, gente e `bichos/` (cavalo, loba e feras) e `mounts/` (corpo, patas, chamada e luta da montaria) |
| `quest/` | histórias, colégios, masmorras, gente das cidades e a loba |
| `shaders/`, `data/`, `assets/` | shaders, luz de cada hora, inimigos (`.tres`), texturas, sons e desenhos |
| `ui/` | `HudRoot.tscn`, fila de avisos, chamada dos viajantes, menus |
| `ferramentas/` | guiões que desenham o mapa, os ícones e os sons; `mundo/` arruma o mundo já feito; `testes/` |
| `_archive/` | o legado do cerco e da versão web, em quarentena: o Godot não o vê |
| `mundo_vfx/` | personagens, os 12 primeiros poderes e o teste anterior (tem o seu `LEIA-ME.md`) |
| `.claude/skills/` | regras para quem mexer no jogo com o Claude |

**Trocar uma peça por um `.glb`:** pivô `origin_ground` na base, em (0, 0, 0), e os encaixes `socket_hand_r`, `socket_hand_l`, `socket_back` e `socket_vfx_muzzle`. Ver `core/ProxyContract.gd`.

**Poder novo ou mudado:** números e textos em `PowersRegistry.LISTA`; imagem na função com o mesmo nome em `coreografias.gd`; ícone numa linha de `ferramentas/ui_tinta.py`. Os números dos poderes ficam escritos nas partidas guardadas: troca-se o que está no lugar, nunca se apaga nem se muda a ordem.

**Aparições** (navio, leviatã, farol, cavaleiros, lobos e outras, em `assets/vultos/`): esculpidas por `ferramentas/poderes/vultos.gd`, só por código. Refazer uma: `godot --headless --path . -s ferramentas/poderes/vultos.gd -- ancora` (pede o Godot 4.7; as malhas abrem no 4.3) e importar. Um nome novo entra também em `FormasPoder.VULTOS`. Quem anda com pernas tem 8 poses: `"quadros"` (poses por segundo) e `"fase"` na camada.

**Chaves novas dos atos:** `"a"` (metros à frente), `"de_lado"` (a vaga varre da direita para a esquerda), `"executa"` (acaba com quem tiver menos desta parte da vida; chefes não), o ato `"feixe"` (dois raios opostos a rodar) e `"sons"` no poder (sons com atraso).

**Provas sem abrir o jogo:** `godot --headless -s ferramentas/testes/pecas.gd` (peças do avesso), `godot --headless --fixed-fps 60 -s ferramentas/testes/valida.gd` (mundo) e `godot --headless --fixed-fps 30 -s ferramentas/testes/prova.gd -- poderes` (também `fundacao partida`, `fundacao chao`, `sela` com o herói, `copas` com imagem, `nucleo`, `orcamento`, `jornada brites`, `estradas 0`, `chefes brites`).

## Partida salva, chão e câmera
- `autoload/SaveManager.gd`: três ficheiros em `user://` (`save_campaign.json`, `.bak` e `.day`, o fim do dia anterior). Disco que falha: novas tentativas a 0,5, 1, 2, 4 s, até 30 s; o aviso aparece à terceira. No ensaio nada se escreve nem se apaga.
- `core/Passada.gd`: ângulos máximos, travão nas ladeiras, degrau de 42 cm e quanto o corpo se prende ao chão.
- `shaders/aventura.gdshaderinc`, `no_caminho()`: o que fica entre a câmera e o herói abre-se em grão. O raio está em `world/CenarioAventura.gd` (`vigiado`).

## O ar do mundo
- `shaders/aventura.gdshaderinc`, `ar()` e `ar_leve()`: perda de cor com a distância, névoa rente ao chão (enche covas, pousa na água) e clarão do astro. Todos os materiais do mundo escrevem isto em `FOG`; figuras e peças levam a mesma perda pelo `Environment`.
- `world/ArMundo.gd`: bancos de névoa (`banco_nevoa.gdshader`) e raios entre as copas (`facho_luz.gdshader`). São dois desenhos ao todo, e a quantidade vem do perfil (`bancos`, `fachos` em `core/QualityProfiles.gd`; no Mínima não há).
- Onde se afina: `data/hora_*.tres` (`alcance_ar`, `camada`, `camada_alta`, `bancos`, `clarao`, `fachos`) e, terra a terra, `data/AresTerra.gd` (`perto`, `camada`, `bancos`, `fachos`).
- Material novo do mundo: juntar a `mats` em `CenarioAventura` e escrever `FOG`, senão fica recortado contra a serra.

## Etapa 1: toon, contorno, vento, dissolução e cor
Para ver de perto, sem jogar: abrir `galeria/etapa_1.tscn` e correr essa cena. Arrastar roda; os botões mudam o que se vê, a hora, o contorno e a hachura.

| Ficheiro | Onde está ligado | O que se afina |
|---|---|---|
| `shaders/toon_dark_fantasy.gdshader` (conta em `toon.gdshaderinc`) | figuras e armas (`Elenco.materia`); os bichos e a capa usam a mesma conta | `bands` 3, `band_softness` 0,035, `shadow_color` índigo, `shadow_strength` 0,55, `hatch_strength`, `hatch_scale` 30, `rim_color`, `rim_strength` 0,45, `rim_width` 0,34 |
| `shaders/outline.gdshader` | `next_pass` de todas essas matérias, por `TracoFigura.junta()` | `outline_width` em milésimos da altura da tela, `outline_color`, `max_width_m`, `fade_start` 16 e `fade_end` 40 metros (`TracoFigura.LONGE`), `depth_push` |
| `shaders/wind_sway.gdshader` (conta em `wind_sway.gdshaderinc`) | estandartes (`world/EstandartesMundo.gd`), crinas e rabo do cavalo | `anchor`, `sway_length`, `wind_strength`, `wind_speed`, `wind_ripple`, `torn`, `emblem_color` |
| `shaders/dissolve.gdshader` (conta em `dissolve.gdshaderinc`) | inimigos e capas (`figura.desfaz`), relíquias (`DissolveCalcada.desfaz(no, segundos, cor)`) | `edge_width` 0,09, `edge_energy` 3,4, `noise_scale`; o ruído é `data/ruido_dissolve.tres` |

- Mudar todas as figuras de uma vez: `TracoFigura.todos(&"shadow_color", Color(...))`.
- Contorno e hachura por perfil: colunas `traco` e `hachura` de `core/QualityProfiles.gd`. A Mínima não tem contorno; a hachura só entra na Alta e na Ultra.
- A relva e as copas já tinham vento próprio, e a capa é pano simulado: não usam `wind_sway`, mas mexem com o mesmo vento.
- O contorno não entra no mapa de sombras: reconhece-o por a câmera ser ortográfica. Se o jogo ganhar uma câmera ortográfica, tirar essa condição de `outline.gdshader`.
- Crina nova: depois de `assa_bichos.gd`, correr `ferramentas/crinas_ao_vento.gd`, que escreve no alfa da cor quanto cada ponto se solta.
- Num `.gdshaderinc`, o nome de um parâmetro de função não pode ser igual ao de um `uniform` do shader que o inclui: no 4.3 a figura fica branca.

`WorldEnvironment` (feito em `world/BiomeAtmosphere.gd`):

| | Valor |
|---|---|
| Tonemap | Filmic, branco 4,0, exposição 1,0 |
| Brilho | limiar HDR 1,05, intensidade 0,42, força 0,95, `bloom` 0, mistura Screen: só magia, lume e olhos |
| Névoa | exponencial ao longe e camada rasteira por altura (`camada`, `camada_alta` em `data/hora_*.tres`) |
| Contraste | 1,06; saturação por terra |
| Cor em dois tons | `tom_sombra`, `tom_claro`, `tom_forca` em `data/hora_*.tres`; o preto e o branco não mexem |
| Fora do jogo | desfoque de movimento, aberração cromática e grão |

## Etapa 2: nós, estados e combate
`entities/heroes/heroi_calcada.tscn`:

```
Heroi (CharacterBody3D, heroi_calcada.gd)
├ Corpo (CollisionShape3D)
├ HurtBox (HurtBox3D)
├ HitBox (HitBox3D)
├ Aparo (ParryComponent)
├ Rally (RallyComponent)
├ FormaDaArma (WeaponFormComponent)
└ StateMachine (CombatFSM)
   ├ Rolamento, Quickstep, Golpe
   └ Aparo, Execucao, Transformacao
```

A figura, com a `AnimationTree`, nasce por código em `mundo_vfx/figuras/figura.gd`: a máquina "marcha" tem `livre` (BlendSpace1D, andar e correr), `mira` (BlendSpace2D, andar à volta do alvo) e `passo` (BlendSpace2D, quickstep nas quatro direções).

| O quê | Regra | Onde se afina |
|---|---|---|
| Quickstep | com a mira presa; 0,42 s, dos quais 0,28 s sem poder ser ferido; custa 62% do rolamento | `passo_*` |
| Rolamento | sem mira; 0,74 s, 0,42 s sem poder ser ferido | `rola_*` |
| Rally | 62% da vida perdida fica laranja 1,3 s; cada golpe certeiro devolve 42% do dano dado, até esse limite | `rally_*` |
| Parry perfeito | escudo erguido até 0,14 s antes do impacto: faísca, som de metal, pausa de 0,13 s, guarda partida 2,4 s (chefes 1,9 s) | `perfeito`, `exposto*` |
| Parry normal | até cerca de 0,34 s: desvia, gasta fôlego e aprumo. Carregar sem parar corta a janela a metade | `normal_*`, `martela` |
| Execução | botão de golpe junto de quem tem a guarda partida | `execucao_*` |
| Forma da arma | parada, ou a meio da série: muda e bate no mesmo gesto | `data/formas/*.tres`, um ficheiro por arma |
| Cortar a recuperação | esquiva e escudo 0,08 s depois da pancada, o resto 0,13 s | `corta_*` |

Todos os números estão em `data/combate_corpo.tres`, que se abre no inspetor. Prova: `prova.gd -- combate HEROI`.

## Etapa 3: magia, habilidades e objetos com física
Nós novos em `entities/heroes/heroi_calcada.tscn`, já ligados:

```
Heroi
├ SpellCaster (SpellCasterComponent)     casas, recargas e ataque básico; calado se can_use_magic == false
├ Assinatura (SignatureSkillComponent)   habilidades e consumíveis de quem não faz magia
└ StateMachine
   └ Conjura (EstadoConjura)             preparo, saída e recuperação dos dois
```

| O quê | Regra | Onde se afina |
|---|---|---|
| Quem faz magia | `can_use_magic` da classe. Sem ele, feitiço nenhum entra nas casas, nem os de partidas antigas | `data/classes/*.tres` |
| Ataque básico | três centelhas e uma maior no fim, sem custo | `basico_*` da classe |
| Recarga | por feitiço. Só as artes maiores (3 gemas) e as habilidades gastam Fulgor | `descanso` em `PowersRegistry.LISTA`, `RECARGA` |
| Controle | levita, puxa ou prende. Quem está no ar pode ser batido com a arma e fica lá | `CATEGORIAS`, `atos` |
| Força | empurra e arremessa. Quem bate numa parede ou noutro inimigo fere-se | idem |
| Dano | explode e parte defesas | idem |
| Guarda mágica | bolha roxa (controle), verde (força) ou laranja (dano): parte-se com a categoria dessa cor, ou com muita pancada. O desenho na bolha diz o mesmo, sem depender da cor | `guarda` do inimigo |
| Habilidades | nível, animação e momento da pancada | `unique_signature_skills` da classe (`SkillNodeData`) |
| Consumíveis | sal 2, rede 2, azeite 3; repõem-se na fogueira | `itens` da classe |
| Barris e caixotes | levitam, voam, ferem e partem-se; os de breu rebentam com fogo | constantes de `systems/ObjetosFisicos.gd` |
| Chefes | sentem 55% do dano de feitiços e habilidades | `NO_CHEFE` |

**Imagem dos poderes:** todos refeitos em faixas de cor com contorno escuro, para casar com o cenário; só o miolo brilha. Onze aparições grandes tomaram o lugar das raízes e dos que eram só mais um círculo no chão, e seis dos primeiros ganharam forma nova. O desenho está em `combat/coreografias.gd` e as cores por escola em `PowersRegistry.CORES`.

**Peso:** lugares contados por perfil em `PoolManager`; barris vivos por perfil em `ObjetosFisicos.QUANTOS` (6 a 16) e adormecidos longe do herói.

Prova: `prova.gd -- magia HEROI`.

## Etapa 4: montaria e câmera
```
Heroi
├ Montado (MountedCombatComponent)   golpes dos dois lados, carga, magia ou consumível na sela
└ StateMachine
   └ Desmonta (EstadoDesmonta)       sair da sela parado

Montaria (entities/bichos/Montaria.gd) cria sozinha:
  fisica  (MountInertia)             pressa, volta, massa, derrapagem e molas
  apoio   (MountGrounding)           encosta e as quatro patas no chão
  chamada (MountCallComponent)       assobio e aproximação

CamaraCalcada cria: escala (EscalaCamara)
```

| O quê | Regra | Onde se afina |
|---|---|---|
| Peso | arranca devagar, trava com distância e a massa segue em frente um instante antes de obedecer ao rumo | `massa`, `arranca`, `trava` em `data/montarias/cavalo.tres` e `loba.tres` |
| Curva | o raio cresce com a velocidade; a barda pesada e o chão mau abrem-na mais | `agarra`, `volta_max`, `entra_curva` |
| Inclinação | deita-se na curva, arfa a arrancar e a travar, cede ao pousar | `tomba`, `mola`, `suspensao` |
| Terreno | cada terra tem aderência e andamento; a chuva tira aderência; um degrau a correr faz tropeçar | `pisos`, `chuva`, `tropeca` |
| Chamada | nasce sempre fora da imagem, por caminho livre, chega a correr e encosta ao lado; a andar, corre ao lado e monta-se sem parar | `nasce`, `chega_v`, `ao_lado` |
| Golpe na sela | para o lado do inimigo; mais forte com a pressa | nó `Montado` |
| Magia na sela | só com `can_use_magic` | `data/classes/*.tres` |
| Desmontar | parado, a trote (cai a andar), a galope (rola) ou atirado | nó `Desmonta` e `heroi_calcada.gd` |
| Câmera a galope | afasta-se, abre o campo, adianta-se ao cavalo e entra na curva | `data/camara_escala.tres` |
| Coisas gigantes | recua e ergue-se até o topo caber, a cavalo e a pé | idem, grupo "Coisas gigantes" |

**Criatura gigante nova:** pô-la no grupo `gigantes` com `func altura_de_gigante() -> float`. A câmera trata do resto.

**Montaria nova:** copiar `data/montarias/cavalo.tres`, mudar os números e o `id`.

O rolo da câmera na curva desliga-se com o tremor, em **Opções**.

Prova: `prova.gd -- montaria` (ou só uma parte: `corpo`, `chama`, `luta`, `desce`, `camera`).

**Pernas:** `prova.gd -- pernas HEROI SEMENTE SITIOS` corre ao acaso por encostas, saltos, tombos, água e sela, e acusa quem se desloca com as pernas paradas ou quem pisa o chão na pose de queda.

## Etapa 5: classes, habilidades e progressão
```
Heroi
├ Traco (ClassTraitComponent)          a medida própria do ofício: enche-se a jogar, gasta-se no Pesado
└ Progressao (CharacterProgression)    pontos em atributos, lumes na árvore, refazer

data/classes/*.tres   CharacterClassData   atributos base, equipamento, can_use_magic, unique_signature_skills, traço, melhorias
data/arvore/*.tres    SkillBranchData      um ramo comum: vida, fôlego, resistência, lâmina, muralha, chama, sangue, verbo
   cada nó            SkillNodeData        nome, texto, nível, custo, depois_de, precisa_magia, soma (ou a técnica que ensina)
data/SkillTree.gd                          as regras: quem abre o quê e o que falta
ui/PaginaArvore.gd                         a página da árvore e a ficha do ofício
```

| Herói | Começa com | Traço: enche | Traço: gasta | Só dele |
|---|---|---|---|---|
| Brites, não conjura | 10/10/12/10/8, alabarda | **Vigia**: guardar golpes ergue hastes, e com elas a guarda cobre as costas | o Pesado crava-as em fila | Ceifa do Portão, Muro de Hastes, Arranque da Porta Norte, Último Turno |
| Fernão, não conjura | 13/8/9/12/8, martelo | **Forja**: pancadas certeiras, ou aguentar um golpe a meio da sua, acendem brasas | com cinco, o Pesado rebenta o chão | Bigorna, Brasa no Ferro, Arremesso do Malho, Couraça Quente |
| Mécia, conjura | 8/13/7/11/11, lança | **Paul**: esquivar por um triz junta gotas e assinala o inimigo, que leva como se fosse pelas costas | o Pesado leva mais uma lança por gota | Salto da Garça, Rio de Lanças |
| Gaspar, conjura | 8/10/9/10/13, cajado | **Velas**: feitiços que acertam acendem velas, e cada uma apaga-se no lugar de um golpe | o círculo atira-as | Procissão, Última Vela |

Os cinco números são vigor, fôlego, resistência, força e fé. Somam sempre 50.

| O quê | Regra | Onde se afina |
|---|---|---|
| Atributos | base do ofício mais os pontos gastos (um por nível) | `data/classes/*.tres`; quanto vale cada ponto em `DadosCalcada.CONTA` |
| Lumes | um por nível; cada nó pede o anterior e um nível mínimo | `nivel`, `custo`, `depois_de` no nó |
| Magia fechada | o ramo do Verbo só existe para `can_use_magic`; a quem não conjura aparece selado, e um nó escrito à mão na partida não conta | `precisa_magia` no ramo ou no nó |
| Habilidades de assinatura | vêm sozinhas com o nível, não gastam lumes | `nivel` em `unique_signature_skills` |
| Refazer | devolve todos os lumes por 60 moedas; no Ensaio é de graça | `CUSTO_REFAZER` |
| Partidas antigas | os lumes gastos em nós que o ofício já não pode ter voltam, com aviso | `Partida.de_dicionario` |

**Nó novo:** no ramo certo em `data/arvore/`, acrescentar um `SkillNodeData`. Se só soma números, basta `soma`; se muda uma regra, perguntar por ela com `partida.sabe("id")`.

**Classe nova:** copiar um `data/classes/*.tres`, juntar o herói em `DadosCalcada.HEROIS` e, se tiver traço próprio, um caso em `ClassTraitComponent`.

Prova: `prova.gd -- classes HEROI`.

## Mundo aberto, PR 1: fim do cerco
- `NOVO:` `core/WorldModeConfig.gd` (modo, semente, cena de entrada, SUPERSEDED, caminhos proibidos, passagem das partidas antigas), `PROJECT_MEMORY.md`, `CLAUDE.md`, `world/world_memory.json`.
- `NOVO:` moedas que ficam onde se cai, descanso que volta a povoar o mundo, "Deixar passar o tempo" na fogueira, Ausenda como fim da calçada, aliados nas lutas com senhores, lua de sangue de sete em sete noites.
- `MELHORAR:` marcos que ficam acesos, viajantes que se mostram logo, obras do Rui a troco de ferro, separador Jornada, encontros conforme a hora.
- Ligação: `run/main_scene` passa de `principal.tscn` para `res://world/scenes/OpenWorldEntry.tscn` (a mesma árvore: raiz com `core/jogo_calcada.gd` e `HudRoot`). Nada a ligar à mão.
- Onde se afina: horas e encontros em `DadosCalcada.HORAS` e `ENCONTROS`; o que abre Ausenda em `WorldModeConfig`; a luta dela em `JornadaCalcada.chama_ausenda`.
- Prova: `prova.gd -- jornada HEROI`.

## Mundo aberto, PR 2: manifesto e zona inicial
- `NOVO:` `world/WorldManifest.gd` e `world/manifest.tres` (semente, medidas, blocos, cena de entrada, `spawn_transform`, planos da abertura).
- `NOVO:` `world/ZonaInicial.gd`, a ilha de `chunk_0_0`: praia do naufrágio, garganta, capela caída, torre de vigia, muralha partida com porta, fogueira e a Ponte da Travessia, de oito arcos, até à estrada de terra firme.
- `NOVO:` `world/KitRuina.gd`, peças de ruína por código (panos, torres, ogivas, contrafortes, pilares, entulho, hera), com alicerce e caixas de colisão. `core/abertura_calcada.gd`, três planos ao começar; um toque salta.
- `MELHORAR:` menu e escolha do herói no pátio novo, mapa e minimapa com a ilha, relevo e estrada moldados na mesma grelha que serve a malha e a colisão.
- `MELHORAR:` o herói já não levanta pó ao pousar de um degrau.
- Ligação: nada a ligar à mão. `CenarioAventura` chama `ZonaInicial.molda` antes de ler o relevo e `ergue` depois; `JogoCalcada.comeca` corre a abertura.
- `main_scene`: igual ao PR 1. `spawn_transform`: da fogueira da Portagem (2.2, 1.2) para (-338, 0.6, -288), virado a sul.
- Onde se afina: chegada e planos em `manifest.tres`; forma da ilha nas constantes do topo de `ZonaInicial.gd`; quem guarda e arcas em `data/lugares.json` (`desembarque`, `travessia`).
- Prova: `prova.gd -- chegada HEROI PARTE` (`abre`, `quedas`, `pe`, `sela`, `sitios`).

## Mundo aberto, PR 3: alicerces, chão sólido e fiscal
- `NOVO:` `world/WorldIntegrityValidator.gd`: abre as malhas de cada bloco e acusa `FLOATING_STRUCTURE`, `OPEN_BASE`, `WALL_GAP` e `MISSING_ACTIVE_COLLISION`. `audit_chunk(k)` devolve o relatório; `audita_chao` confirma com raios que o chão sólido está onde se vê.
- `NOVO:` `world/StructurePlinthBuilder.gd`: mede o chão nos cantos, nos lados e ao centro e ergue o embasamento, de 4 a 12 m para baixo: pedra aparelhada, penedo ou estacas de madeira. `avental()` dá as caixas sólidas do mesmo sítio.
- `NOVO:` `world/ChunkStreamer.gd` (nó `Blocos`, em `CenarioAventura`): levanta e recolhe os alicerces por blocos de 256 m e avisa por `chunk_entrou` e `chunk_saiu`.
- `NOVO:` `world/CarvalhoRei.gd`: a árvore gigante que segura o castelo do Carvalho-Rei, visível a mais de 2 km.
- `MELHORAR:` malha e colisão do chão saem da mesma conta (`world/TerrainGenerator.gd`); `RelevoMundo` junta o que é sólido em setores de 64 m, com dois corpos no máximo por setor.
- Dados: `world/dados/alicerces.res` (156 embasamentos, 479 caixas que tapam frestas e muros sem corpo). O que paira de propósito está em `data/suspensos.json`, com o porquê.
- Refazer depois de mudar construções: `alicerces.gd -- PARTE 4` (0 a 3), `-- junta 4` e `-- remata` até dar 0 (`godot --headless --path . -s ferramentas/mundo/alicerces.gd`).
- Ligação: nada a ligar à mão. `main_scene` e `spawn_transform`: iguais ao PR 2.
- Prova: `prova.gd -- integridade mundo PARTE PARTES` e `integridade chao`. Último registo: `ferramentas/mundo/integridade.txt`.

## Mundo aberto, PR 4: cada inimigo luta à sua maneira
- `NOVO:` `ai/EnemyPattern.gd` (um golpe), `ai/EnemyArchetype.gd` (o jeito de lutar), `ai/PatternSelector.gd` (escolhe por distância, peso, descanso, fase, repetição e distração do herói), `ai/EnemyBrainFSM.gd` (`NEUTRAL`, `TELEGRAPH`, `EXECUTING`, `RECOVERY`), `ai/ArenaDirector.gd` (lugares para atacar; um colosso ocupa dois) e `ai/EnemyAreas.gd` (marcas no chão, da reserva).
- `NOVO:` 33 tabelas em `data/movesets/<inimigo>.tres`, 165 golpes. A ficha em `data/inimigos/` aponta para a sua em `arquetipo`. `inimigo_calcada.gd` não sabe nomes: um golpe novo é um recurso novo na lista `patterns`.
- `NOVO:` Hoste da Ferrugem (`ferrugem`), com pavês: na mina, na corrente, na porta, nos salões, no campo de espadas e no brasal, e nas rondas da penedia e das brasas.
- `NOVO:` escudos de verdade (`escudo` e `paves`, em `world/pecas.gd`) no Escudeiro, no Centurião e na Ferrugem. De frente aparam a arma; um golpe pesado, um aparo ou as costas abrem-nos.
- `MELHORAR:` o aviso arma a pose, segura-se nela e só então dispara. Nunca há menos de 0,42 s para ler o primeiro golpe nem 0,33 s entre dois. Depois de bater ficam parados e levam mais 20 %.
- `MELHORAR:` `mestre_calcada.gd` conta aos inimigos quando o herói bebe o frasco ou falha um golpe; cada um tem a sua hipótese de o castigar (`react_to_heal_or_whiff`).
- `MELHORAR:` a emboscada da história do sal ficava presa quando sobravam vultos de outra história longe dali.
- `SUPERSEDED:` `golpes`, `alcance` e `espera` de `FichaInimigo`; só o teste antigo de `mundo_vfx/jogo/` os lê.
- Já existiam e ficaram: memória de comandos, mira opcional e laço de 7 % (`CombatFSM`), pausa e tremor (`HitstopController`), reservas (`PoolManager`), limite de vozes (`AudioBusManager`), ensaio que não grava.
- Para afinar no Xogot: abrir o `.tres` do inimigo. `pause_sec` é o fôlego entre golpes, `telegraph_sec` o aviso, `punishable_recovery_sec` o tempo aberto, `base_weight` a frequência.
- Ligação: nada a ligar à mão. `main_scene` e `spawn_transform`: iguais ao PR 2.
- Prova: `prova.gd -- inimigos` (ou só partes: `tabelas escolha relogio lugares corpo todos`). `todos` corre os 165 golpes um a um.

## Mundo aberto, PR 5: um mundo sem vazios
Medido antes e depois: dos 49,5 km de estrada, 12 não tinham nada a menos de 28 m e o maior troço nu tinha 672 m. Agora são 2,7 km, e o maior troço tem 37 m.

- `NOVO:` `world/BeiraMundo.gd`, `world/BeiraPecas.gd` e `world/dados/beira.res`: 332 peças de 15 espécies, feitas com o `KitRuina`. **Corredor:** marcos de légua, carroças, acampamentos, alminhas, muros, cercas, colunas, arcos, gaiolas, campas, lampiões nas cabeças das 37 pontes e poldras em 10 vaus. **Ao longe:** 11 torres com vigia acesa, 8 aquedutos e 5 naves de catedral, postos onde a estrada não via marco nenhum.
- `NOVO:` marco de légua: diz o lugar com fogueira mais perto, a distância e o rumo.
- `NOVO:` `world/FumosMundo.gd` e `shaders/fumo_fogueira.gdshader`: coluna de fumo por cima de cada fogueira, até 1500 m. Acesa é cheia e tem brasa no pé; apagada é um fio.
- `NOVO:` `world/MiudoMundo.gd`, `world/MiudoFormas.gd` e `shaders/miudo.gdshader`: 15 espécies de miudezas (seixos, cacos, folhas, cogumelos, fetos, conchas, ossos, ferros, cristais, gelo, troncos…) em `MultiMeshInstance3D`, com `visibility_range_begin`/`end`, a encolher na distância e sem corpo sólido. O recorte das folhas está na malha e não em alpha-scissor: no celular pinta menos pixels. As copas das árvores continuam com recorte por alfa.
- `NOVO:` `world/ContactoMundo.gd`: carta de 128 m com o pé das paredes, dos troncos e do chão pisado. O terreno escurece ali e a relva não nasce.
- `NOVO:` `shaders/cel_mundo.gdshaderinc`: a luz de tudo o que não é figura. Degraus, sombra índigo, brilho em mancha e recorte contra a luz.
- `MELHORAR:` `triplanar_terrain.gdshader` (o chão do mundo) e `dark_fantasy_masonry.gdshader` (as construções), em espaço de mundo: manchas de centenas de metros, rugosidade desigual, contacto no chão, humidade e escorrências, janelas com sala por dentro. `alvenaria_solta.gdshader` é a pedra dos objetos e das masmorras, agora com a mesma luz.
- `MELHORAR:` relva: lâmina dobrada só até 11 m, casas vazias não se desenham, flores simples ao longe. No perfil Média são 259 mil triângulos em vez de 395 mil, no mesmo sítio.
- `SUPERSEDED:` saíram os materiais e fotografias do mapa antigo de arena (`terreno_calcada`, `erva`, `folha`, `feto`, `arvore_*`), que nada usava.
- **Números:** todos em `data/densidade.json` (`miudo` e `corredor`). Depois de mudar `corredor`, as estradas ou as construções: `godot --headless --path . -s ferramentas/mundo/beira.gd`.
- Ligação: nada a ligar à mão. `CenarioAventura` cria `Beira`, `Contacto` e o miúdo; `mundo_calcada.gd` cria `Fumos`. `main_scene` e `spawn_transform`: iguais ao PR 2.
- Prova: `prova.gd -- densidade` (vazios, marcos à vista, pontes, vaus, miudezas) e `integridade mundo PARTE PARTES`, que agora também vê a beira da estrada.

## Mapa novo de 4 × 4 km
O mapa anterior era o da versão web, só enfeitado. Este foi traçado de novo: relevo, rios, estradas, terras e cidades.

- `NOVO:` a Lagoa Negra ao centro, a Calçada a atravessá-la com arcos, estátuas e torres afundadas, e a Sé dos Afogados numa ilha, com fachada, rosácea, coroa de pilares e a nave a entrar na água. Chega-se pelo sul; as serras fecham o norte.
- `NOVO:` a Portagem em ruínas: porta aberta, panos caídos, sineira, capela, mercado e 24 casas sem telhado. Nada para defender.
- `NOVO:` cinco cidades diferentes entre si: Penhalta (torre e aqueduto na serra), Rubral (fornos de tijolo e moinho), Vidral (agulhas de vidro e estufas), Altalua (crescente de pedra e forjas), Carvalhosa (salão de madeira e paliçada).
- `NOVO:` 18 pontes de pedra, de madeira e suspensas; 41 km de estrada; mapa de pergaminho pintado do relevo novo, com o norte em cima.
- `NOVO:` `ferramentas/mapa/` (o desenho e o mundo) e `ferramentas/mundo/ergue_ruinas.gd` (as construções). Ordem em `ferramentas/mapa/LEIA-ME.md`.
- `MELHORAR:` lugares, casas soltas, colégios, masmorras e histórias mudaram-se para o mapa novo. Os modelos das construções soltas são os que já havia.
- `MELHORAR:` os números da grelha vivem em `world/MapaMundo.gd` (canto, passo de 4 m, 128 × 128 casas) e servem malha, colisão, inimigos, mapa e minimapa.
- `SUPERSEDED:` 454 malhas do mapa antigo, a grade do portão, as dicas de vigia e de portão, `junta_cidades.gd`, `acerta_pontes.gd` e `tira_grade.gd`.
- Partidas antigas abrem: acordam na mesma fogueira, já no sítio novo, e as moedas caídas no mapa antigo voltam à bolsa.
- `main_scene` e `spawn_transform`: iguais. Prova: `estradas cavalo PARTE 24` (0 a 23), `integridade mundo PARTE 4`, `densidade`, `historias`, `jornada`.

## Trailer

Filmado dentro do jogo, em três passos (computador com Godot, Python e ffmpeg; no iPhone não é preciso):

1. Quadros, na pasta da variável `PASTA`: `prova.gd -- trailer grava PLANO,PLANO` com `--resolution 1920x888 --fixed-fps 30`; `foto` em vez de `grava` tira só quatro por plano. Com `--rendering-method forward_plus` e as variáveis `TRATA=1 ESCALA=1.25` a imagem sai com mais amostras, sombras de contacto e sombras maiores: é só para filmar, o celular não aguenta. Planos, câmera e luz: `ferramentas/testes/cenas/trailer.gd`.
2. Música e sons, por código: `python3 ferramentas/trailer/trilha.py som.wav`.
3. Montagem: `python3 ferramentas/trailer/monta.py QUADROS saida.mp4 som.wav`. Ordem, duração, passagens e nomes: `ferramentas/trailer/roteiro.py`. Brilho, claridade, cor e nitidez: `ferramentas/trailer/tratamento.py`; não estão no jogo.

## Lista de testes no iPhone
- [ ] Mapa novo: da praia à Portagem, pela Calçada até à Sé, em tela cheia com a GameSir Nova Lite: quantos quadros por segundo nos perfis Baixa e Média, no pior momento?
- [ ] No meio da Calçada, olhar para a Sé e rodar a câmera: há saltos?
- [ ] As seis cidades distinguem-se de longe? Alguma ainda lembra o mapa antigo?
Xogot em tela cheia, som ligado, primeiro só com o toque e depois com o GameSir Nova Lite.

- [ ] Abre e chega à tela inicial. Quantos segundos?
- [ ] Nenhum botão fica debaixo do entalhe ou da barra de baixo, deitado e em pé.
- [ ] Praça e estrada a correr: sem saltos na imagem.
- [ ] De noite, com chuva e três poderes seguidos: continua fluido? (Opções mostra os quadros por segundo.)
- [ ] Bosque de manhã, rio à tarde e praça à noite: a névoa tem fundo, mas veem-se bem o caminho e quem ataca.
- [ ] Perfis Baixa e Alta no mesmo bosque: quantos quadros por segundo em cada um?
- [ ] `galeria/etapa_1.tscn`: as figuras têm faixas de luz e contorno, o afogado desfaz-se em brasa, o estandarte ondula.
- [ ] Prender a mira e esquivar para os quatro lados: passo curto. Sem mira: rolamento.
- [ ] Erguer o escudo mesmo no impacto: faísca, pausa curta e o botão de golpe acende para a execução. O tempo do parry está justo com o dedo?
- [ ] Levar um golpe e responder logo: a parte laranja da vida volta.
- [ ] Roda dentada parado e a meio dos golpes: a arma muda e bate.
- [ ] Gaspar ou Mécia: lançar as quatro casas seguidas. A recarga lê-se bem no disco? O polegar chega às quatro?
- [ ] Levitar um inimigo e bater-lhe no ar com a arma; arremessá-lo contra um barril de breu.
- [ ] Guarda mágica: percebe-se à primeira que cor de feitiço a parte?
- [ ] Brites ou Fernão: nenhum feitiço aparece nos menus; a habilidade e o consumível saem no botão certo.
- [ ] Quatro poderes ao mesmo tempo numa luta cheia, nos perfis Baixa e Média (iPhone e Android): quantos quadros por segundo, no pior momento?
- [ ] Lugar com muitos inimigos: ligar e desligar o contorno (perfil Mínima e Média) e comparar os quadros por segundo.
- [ ] Carvalho-Rei: a árvore vê-se de longe, sem saltos ao trocar de perto para longe, e a porta do tronco fica à mostra.
- [ ] Galope de Oakhaven ao Passo dos Corvos: os quadros por segundo descem ao entrar num bloco novo?
- [ ] Escudeiro ou Hoste da Ferrugem: percebe-se que o escudo apara e que o golpe pesado o abre?
- [ ] Reflexo, abaixo de dois terços da vida: a série longa lê-se e dá para castigar no fim?
- [ ] Semeador, Fundidor ou Abade: as marcas no chão veem-se na relva, na pedra e na neve, no perfil Baixa?
- [ ] Beber o frasco à frente do Cavaleiro sem Senhor: ele vem para cima, mas dá para fugir?
- [ ] Quatro inimigos à volta (perfis Baixa e Média, iPhone e Android): quantos quadros por segundo, no pior momento?
- [ ] Da Portagem ao Castanheiro a galope, tela cheia, só com o GameSir Nova Lite: a imagem salta quando a relva e as miudezas aparecem? (perfis Baixa, Média e Alta)
- [ ] O mesmo caminho em pé e deitado: quantos quadros por segundo, no pior momento, em cada perfil?
- [ ] Dez minutos seguidos em mundo aberto: o aparelho aquece ou baixa sozinho de perfil?
- [ ] Marco de légua: o letreiro aparece à primeira e lê-se bem?
- [ ] De um alto, de dia e de noite: vê-se o fumo da próxima fogueira?
- [ ] Atravessar um vau pelas poldras a pé: dá para passar sem cair à água?
- [ ] Interior de uma masmorra: a sombra azul deixa ver quem ataca?
- [ ] Encostar às muralhas da torre do alcaide e às casas em encosta: não se atravessa nem se fica preso.
- [ ] 15 minutos seguidos: não fecha sozinho nem aquece demais.
- [ ] Dez minutos a galope por terras diferentes: sem paragens, sem buracos no chão, sem árvores a aparecer em cima.
- [ ] Assobiar, montar, saltar, golpear na sela e desmontar, com o toque e com o controle.
- [ ] Curva apertada a galope: sente-se o peso, sem ficar difícil de guiar com o polegar?
- [ ] Assobiar virado para os quatro lados: o cavalo nunca aparece do nada à frente dos olhos.
- [ ] Dois inimigos, um de cada lado, a galope: o golpe vai para o lado certo.
- [ ] Desmontar a galope e golpear no ar.
- [ ] Guardiões e Colosso Caído, a pé e a cavalo: a câmera afasta-se sem enjoar. O herói continua fácil de ver, deitado e em pé?
- [ ] Dois minutos a galope no perfil Média (iPhone e Android): quantos quadros por segundo, no pior momento?
- [ ] Escolha do herói, deitado e em pé: lê-se a ficha toda sem apertar os olhos?
- [ ] Menu, Árvore: o polegar acerta nos nós à primeira. Acender um e ver a vida ou o fôlego crescer.
- [ ] Brites: guardar três golpes e soltar o Pesado. Fernão: juntar cinco brasas. Mécia: esquivar mesmo no fim. Gaspar: levar um golpe com velas acesas.
- [ ] Os quatro jogam-se de maneira diferente, ou algum traço passa despercebido no meio da luta?
- [ ] Rio de Lanças e Última Vela numa luta cheia, nos perfis Baixa e Média (iPhone e Android): quantos quadros por segundo, no pior momento?
- [ ] Atravessar pontes e subir à Torre do Alcaide: não cai nem fica preso.
- [ ] Controle: as letras certas aparecem; andar, correr, golpe, defesa, poder e menus respondem.
- [ ] Trocar o controle em Opções: as letras do jogo e do mapa mudam na hora.
- [ ] Som do golpe e do poder sai junto com a imagem; a música muda de dia para noite.
- [ ] Jogar o Ensaio, voltar e ver que **Continuar** está igual.
- [ ] Abrir uma partida antiga: continua, com o ferro das obras devolvido e sem falar de noites.
- [ ] Cair longe, voltar ao sítio e apanhar a brasa das moedas. Vê-se de longe?
- [ ] Descansar e ver os lugares à volta outra vez com gente.
- [ ] Acender os cinco marcos e tocar o badalo: a luta com Ausenda a 60 quadros por segundo no perfil Média, em tela cheia, com a GameSir Nova Lite?
- [ ] Nova jornada: a abertura corre sem saltos, um toque salta-a, e o controle fica na mão ao levantar.
- [ ] Da praia à fogueira e pela ponte, a pé e a cavalo, em tela cheia com a GameSir Nova Lite: quadros por segundo nos perfis Baixa e Média, no pior momento? (Olhar para a muralha da praia e para terra do meio da ponte.)
- [ ] Encostar a câmera à muralha, à capela e à torre: não atravessa a pedra.
- [ ] Fechar o Xogot a meio do dia e abrir: a partida volta à última fogueira, conversa ou viagem.

## Origem
Corpos e animações: Quaternius (CC0). Fontes: ver `mundo_vfx/fontes/`. Texturas de pedra, terra, folha e casca: Poly Haven (CC0). Mundo (do jogo web), efeitos, ícones, textos, sons e música: feitos para este jogo, por código.

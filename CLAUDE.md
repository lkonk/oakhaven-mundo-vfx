# A Calçada dos Afogados (Godot 4, Xogot)

Antes de mudar alguma coisa: `PROJECT_MEMORY.md` (o que vale e o que já não vale) e `LEIA-ME.md` (onde fica cada coisa e as provas).

- **Modo:** `OPEN_LEGACY_ER`. Exploração aberta. É proibido voltar a pôr cerco, ondas, contagem de noites ou derrota por queda de muralha. Fonte única: `core/WorldModeConfig.gd`.
- **Entrada:** `res://world/scenes/OpenWorldEntry.tscn`. Nada de `_archive/`: está em quarentena e não serve de recurso de emergência.
- **Só GDScript tipado** (4.3 a 4.7, Mobile). Nada de HTML5 nem Three.js. Nada que peça Blender ou trabalho à mão num computador.
- **Números** em `core/dados_calcada.gd` e `data/*.tres`, nunca soltos nas regras. O estado da campanha é `core/partida.gd`: campo novo entra em `CAMPOS` com valor por omissão.
- **Partida** só se escreve por `SaveManager.grava()`. No ensaio (`GameState.is_training_area`) nada grava.
- **Ciclo de compilação:** `Partida` não pode referir scripts que conheçam o herói ou o jogo; os `.tres` ficariam vazios sem erro.
- **Reservas:** inimigos, tiros e efeitos nunca se instanciam a meio da luta, nem se apagam com `queue_free`.
- **Relatórios:** `MELHORAR:` para o que já existia, `NOVO:` para o inédito.
- **Textos** do jogo em português, curtos, um de cada vez no ecrã.

Provas: `godot --headless --fixed-fps 30 -s ferramentas/testes/prova.gd -- CENA`. Para o modo de jogo, `jornada`. Uma classe nova (`class_name`) pede uma importação antes.

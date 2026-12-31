---
name: calcada-arquiteto
description: Usar antes de mudar a estrutura, a gravação, os comandos ou o ensaio de A Calçada dos Afogados em Godot.
---

# Arquitetura

O jogo é este repositório (`lkonk/oakhaven-mundo-vfx`). Só Godot 4 (GDScript tipado, renderizador Mobile): nada de código web.

## Quem manda em quê
- `autoload/`, por esta ordem: `GameState` (fase, `is_training_area`), `SaveManager`, `InputRouter`, `AudioBusManager`, `PoolManager`. Um autoload não pode ter `class_name` com o seu nome nem depender de imagens por importar.
- `core/partida.gd`: estado e regras de números, sem nós. Campo novo entra em `CAMPOS`, com valor por omissão, para as partidas antigas abrirem.
- `core/dados_calcada.gd`, `data/*.tres` e `combat/PowersRegistry.gd`: todos os números e textos. Nenhum número solto no combate.
- `core/WorldModeConfig.gd`: o modo (mundo aberto, sem cerco) e o que já não vale. `core/jornada_calcada.gd`: hora do mundo, descanso, marcos, Ausenda. `entities/enemies/mestre_calcada.gd`: quem ataca e quando.
- `core/jogo_calcada.gd`: liga as partes. O resto fala por sinais ou por métodos públicos.
- `world/`: terreno e lugares. Não sabe nada de combate.

## Regras
- Gravar é sempre por `SaveManager.grava()`: escreve à parte, confere a soma, guarda a cópia `.bak` e, quando o dia muda, a do dia anterior (`.day`). Se o disco falhar, tenta de novo com espera que dobra. Nada mais escreve a partida.
- Encosta, prender ao chão e degraus: contas e limites em `core/Passada.gd`, para herói, inimigos e montadas.
- Osso rodado por cima da animação: repor o descanso antes de `figura.anima()`. Há clipes que não escrevem todos os ossos.
- Ensaio é `GameState.is_training_area`, que de fora só se lê. Nada grava enquanto estiver ligado; a campanha fica em memória e volta igual.
- Inimigos, tiros e efeitos saem de reservas. Nada de `instantiate()` a meio da luta. O teto por perfil está em `core/QualityProfiles.gd`.
- Peça que um dia será `.glb`: `origin_ground` em (0, 0, 0) e os encaixes de `core/ProxyContract.gd`.
- Uma chamada `call()` estática na própria classe e inferência `:=` sem tipo dão erro: escrever o tipo. `Basis.scaled_local` não existe no 4.3.

## Antes de entregar
`ferramentas/testes/prova.gd` (fundacao, sela, nucleo, orcamento, poderes, jornada, estradas, chefes, toque, trambolhoes) e `valida.gd`, no 4.3 e no 4.7. Abrir também uma cópia limpa do repositório.

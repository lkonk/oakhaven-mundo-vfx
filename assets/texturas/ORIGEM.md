# De onde vêm as texturas

Fotografias e modelos da [Poly Haven](https://polyhaven.com), licença **CC0**: uso livre, sem crédito obrigatório.
Recortadas, juntas numa grelha e com a cor acertada por `ferramentas/texturas_cc0.py`.

| Ficheiro | Camadas e fotografia de origem |
| --- | --- |
| `obra_*` | pedra `medieval_blocks_03`, pedra escura `rock_wall_08`, laje `defense_wall`, entulho `castle_wall_slates`, reboco `grey_plaster`, viga `rough_wood`, tábuas `old_planks_02`, telha `roof_slates_02`, ardósia `grey_roof_tiles_02`, casca `pine_bark`, ferro `rusty_metal_04`, tecido `hessian_230` |
| `data/malhas/pedra*.res` | rochas dos modelos `rock_moss_set_01` e `boulder_01`, reduzidas por `ferramentas/pedras.gd` |

O chão, a relva, as folhas e as miudezas do mundo já não usam fotografias: são as pinceladas de `assets/pintura/`
(feitas por `ferramentas/pintura.py`) e malhas de `world/MiudoFormas.gd`. As fotografias do chão saíram do jogo;
para as voltar a ter como base das pinceladas: `python3 ferramentas/texturas_cc0.py chao`.

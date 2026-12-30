# Oakhaven: teste jogável em Godot 4

**Este é o teste de 27/12.** O jogo completo está em `calcada/` (ver o `LEIA-ME.md` da raiz). Para abrir o teste, execute a cena `mundo_vfx/jogo/jogo.tscn`.

Feito e testado no Godot 4.3 e 4.7, renderizador **Mobile**. Não mexe no projeto "A Cinza de Oakhaven".

## Jogar
Importe este repositório no Xogot (ou clone e abra no Godot), espere a importação e toque em **Executar**.

| | Toque | Teclado | Controle |
|---|---|---|---|
| Andar / correr | lado esquerdo | WASD | alavanca esquerda |
| Olhar | arrastar no lado direito | mouse | alavanca direita |
| Golpe (combo de três) / pesado | espada / martelo | J / K | X / Y |
| Esquiva / salto | botões | Shift / espaço | B / A |
| Defesa e aparar | escudo | L | LB |
| Poder | chama; a seta troca | F | RB |

No **menu** (canto de cima): **Viajar** (Vila, Ponte, Castelo, Pântano), **Poderes** (12), **Hora** (dia, crepúsculo, noite, Lua de Sangue), **Herói** (O Vigia, A Cinzeira), **Invocar** inimigos e **Ajuda**. Chegue perto de alguém da vila para falar.

## Mudar números
- **Inimigos** (vida, dano, golpes): `dados/inimigos/*.tres`.
- **Dano e descanso dos poderes**: `PODERES` em `jogo/jogo.gd`. **Regiões**: `REGIOES`, no mesmo arquivo.
- **Golpes dos heróis**: `figuras/elenco.gd` e `jogo/heroi.gd`.
- A mostra só de mundo e poderes continua em `cena_teste.tscn`.

## Pôr no seu jogo
1. Copie a pasta `mundo_vfx` para a raiz do seu projeto. O caminho tem de ficar `res://mundo_vfx/`.
2. **Mundo:** arraste `mundo_vfx/mundo/mundo.tscn` para a sua cena.
3. **Poderes:** arraste `mundo_vfx/vfx/vfx_lancador.tscn` para a cena e chame:

```gdscript
@onready var mundo: MundoTeste = $Mundo
@onready var vfx: VfxLancador = $Vfx

func _ready() -> void:
	vfx.altura_do_chao = mundo.altura      # o efeito assenta no relevo
	vfx.impacto.connect(_ao_impacto)       # aqui entra o dano
	vfx.aquece()                           # prepara os shaders antes do combate

func atacar(inimigo: Node3D) -> void:
	vfx.lanca(0, global_position, inimigo.global_position)

func _ao_impacto(pos: Vector3, raio: float, _poder: VfxPoder) -> void:
	pass # fira quem estiver a menos de `raio` de `pos`
```

| Nº | Poder | Imagem |
|---|---|---|
| 0 | Selo de Brasa | selo no chão e coluna de fogo |
| 1 | Muralha de Gelo | cristais que rebentam do chão e se partem |
| 2 | Singularidade | buraco negro que dobra a paisagem |
| 3 | Tempestade do Sineiro | sete raios e um maior |
| 4 | Ceifa da Lua | três cortes e uma meia-lua que abre o chão |
| 5 | Maré dos Afogados | paredes de água e almas |
| 6 | Lança Solar | lança de luz que crava e racha o chão |
| 7 | Espinheiro | raízes de espinhos que rompem do chão |
| 8 | Queda de Estrelas | meteoros sobre um selo |
| 9 | Revoada de Corvos | bando que corre e roda sobre o alvo |
| 10 | Correntes do Penitente | correntes que prendem e puxam |
| 11 | Tufão de Cinzas | coluna de cinza que suga |

## Trailer
Abra `mundo_vfx/cinematica/trailer.tscn` e execute a cena. São 18 planos em quatro regiões novas (Costa dos Sinos, Passo do Dorso Branco, Campo das Mil Lâminas, Catedral Soterrada), montadas por `regiao_cinema.gd`. Duração, câmera e atores de cada plano: `trailer.gd`. A trilha vai só no vídeo e é feita por `ferramentas/trilha_trailer.py`. O jogo não usa esta pasta.

## Mudar
- **Relevo, relva, árvores, rochas:** `dados/mundo_config.tres`, depois marque **Refazer** no nó `Mundo`.
- **Casas e castelo:** mova-os dentro de `Mundo/Construcoes` e marque **Refazer**. O chão aplana-se debaixo deles (`raio`, nos metadados).
- **Luz, céu e névoa:** `dados/hora_*.tres`. Por código: `$Mundo/Atmosfera.muda(2)` (0 dia, 1 crepúsculo, 2 noite, 3 Lua de Sangue).
- **Cores, raio e duração dos poderes:** abra `vfx/poderes/*.tscn` e use o Inspetor.

## Celular fraco
Baixe `relva` e `pinheiros` em `mundo_config.tres`, suba `malha` para 2.5 e ponha `VfxForja.qualidade = 0.5` antes de lançar.

## Pastas
- `mundo/` relevo, terreno, vegetação, atmosfera
- `vfx/` base, oficina de peças, lançador e os doze poderes
- `jogo/` herói, inimigos, moradores, câmera, HUD
- `figuras/` os 11 personagens, 56 animações, pés no chão e capa
- `cinematica/` trailer e as suas regiões
- `sons/` 25 sons feitos por `ferramentas/sons.py`
- `shaders/` shaders comentados
- `dados/` materiais e números
- `modelos/`, `personagens/`, `texturas/` os do seu repositório

## Créditos
Corpos e animações de base: Quaternius (Universal Base Characters, Modular Outfits e Universal Animation Library 1 e 2), CC0. Armas, montagem, texturas e ajustes: `ferramentas/personagens/`. Letras em `mundo_vfx/fontes/`, licença OFL.

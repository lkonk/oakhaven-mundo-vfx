---
name: calcada-audio-sfx
description: Usar ao criar ou mexer em sons, mixagem ou sincronia de áudio de A Calçada dos Afogados em Godot.
---

# Áudio

O jogo é este repositório (`lkonk/oakhaven-mundo-vfx`). Só Godot 4 (GDScript tipado, renderizador Mobile): nada de código web.

- Tudo toca por `AudioBusManager.toca(nome, onde, dB, tom)`. Barramentos: `combate`, `passos`, `ambiente`, `ui`, `narrativa`, ligados aos volumes das Opções.
- Cada som tem descanso próprio (ms), há um teto de vozes por barramento conforme o perfil, e o tom e o volume variam um pouco. Som novo repetido: dar-lhe descanso.
- Poder: `p_<escola>` ao lançar, `aviso` onde vai cair, `i_<escola>` ao acertar, no quadro do efeito.
- Sons novos em `ferramentas/sons_calcada.py`, que escreve `assets/sons/*.ogg`. Pico até 0,8.
- Música por fase: dia, tarde, noite, chefe. Alvo perto de -15 LUFS.
- Passo conforme o chão (terra, pedra, água, madeira).
- Medir não é ouvir: dizer sempre que falta o ouvido de uma pessoa.

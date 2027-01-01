# CounterGodot v1.1.0

A maior atualização desde o lançamento: o ciclo de partida agora funciona de
ponta a ponta e os bots jogam limpo.

## Novidades e correções

- **Respawn e placar funcionando:** morrer registra o ponto para o outro time e
  você renasce em 3 segundos no spawn do seu time, com vida cheia. Kill feed e
  tela de vitória ligados.
- **Bots com linha de visão:** eles precisam enxergar você (campo de visão de
  110°) — parede e crate agora protegem de verdade. Ao perder você de vista,
  eles checam o último lugar onde te viram e depois voltam a patrulhar.
- **Bots na velocidade certa:** movimento contínuo a 4 m/s (antes andavam a um
  terço disso), patrulha perto do próprio spawn, desvio de obstáculos e strafe
  em combate.
- **Tiro dos bots balanceado:** cadência e precisão que cai com a distância,
  com tracer e som — nada de morrer em meio segundo através da parede.
- **Solo 3v3 de verdade:** você + 2 bots contra 3 bots, cada um no seu spawn.
- **Controles:** agachar abaixa o boneco e a câmera, joystick analógico
  proporcional ao toque, câmera sem salto ao nascer e pulo sem repetir
  segurando o botão.

## Instalação

Baixe o APK abaixo, abra no celular e permita instalar de fora da Play Store
se o Android pedir. Requisitos: Android 7.0+ (min SDK 24), modo paisagem.
Quem já tem a v1.0.1 pode atualizar pelo botão **ATUALIZAR** no menu do jogo.

## Para o desenvolvedor

Export: `godot --headless --export-debug "Android" build/game.apk`
(version_code 3, version_name 1.1.0 — sincronizados em `export_presets.cfg`,
`UpdateManager.gd` e `version.json`).

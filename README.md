# CounterGodot — TDM FPS (Godot 4.7, GDScript)

Team Deathmatch **3v3** inspirado no Counter-Strike, feito em Godot 4.7 para
Android (e desktop): você e dois bots contra três bots, ou Host/Join com um
amigo na mesma rede. Primeiro time a **50 kills** vence; respawn em 3 segundos.

![Menu do CounterGodot](menu_print.png)

![Gameplay do CounterGodot](game_print.png)

## Baixar e jogar (Android)

1. Baixe o APK da **[release mais recente](https://github.com/lloupp/countergodot/releases/latest)**.
2. Abra o arquivo no celular e permita instalar apps de fora da Play Store, se o Android pedir.
3. Requisitos: Android 7.0+ (min SDK 24), tela em modo paisagem.
4. No menu: **Jogar Solo** contra bots, **Host 7777** para criar a partida ou
   **Join** para entrar no IP de quem criou (mesma rede Wi-Fi).
5. O botão **ATUALIZAR** no menu avisa quando sai uma versão nova.

## Como joga

- **Armas:** pistola, rifle e faca (troca pelo botão/tecla de troca, recarrega no botão de recarga).
- **Bots:** patrulham perto do spawn, perseguem quem veem (precisam de linha de
  visão — parede protege), strafam no combate e atiram com precisão que cai com a distância.
- **Controles touch:** joystick virtual para andar, arrastar para mirar e botões
  de atirar, pular, agachar, recarregar e trocar de arma.
- **Desktop:** WASD + mouse, Shift corre, Ctrl agacha, Espaço pula, R recarrega.

## Para desenvolver

Rodar a partida: `godot --headless --quit-after 5 res://scenes/Main.tscn` ·
Testes: `res://scenes/TestRunner.tscn`.

Export Android (SDK + export templates 4.7, keystore em `android/debug.keystore`):
`godot --headless --export-debug "Android" build/game.apk` → landscape,
arm64-v8a, min SDK 24 / target 34, permissão INTERNET (multiplayer ENet, porta 7777).

Estrutura: `scripts/autoload/` (GameManager/Network/Team/Input/Update),
`scripts/player/`, `scripts/weapons/`, `scripts/ai/Bot.gd`,
`scripts/ui/` (HUD/MainMenu/TouchControls/VirtualJoystick), `scenes/`.

## Assets / Licenças
| Recurso | Origem | Licença |
|---|---|---|
| Fotos menu | Picsum/Unsplash (fundo cidade + thumb) | grátis |
| Sons CC0 | freesound.org / OpenGameArt (`assets/sounds/`) | CC0 |
| Modelo pistola | Kenney Starter Kit FPS (`assets/models/pistol.glb`) | CC0 |
| Geometria/spawns | procedural (Level.tscn) | CC0 |

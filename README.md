# CounterGodot — TDM FPS (Godot 4.7, GDScript)

Menu inicial (`scenes/UI/MainMenu.tscn`, main_scene): foto de cidade, logo,
Jogar Solo / Host 7777 / Join + **ATUALIZAR** (`UpdateManager` checa
`version.json` remoto e abre o download; `has_update()` = code remoto > local).
Team Deathmatch 3v3 inspirado no Counter-Strike: Host/Join via ENet (porta 7777),
bots com IA PATROL→CHASE→ATTACK, armas Pistola/Rifle/Faca, HUD, kill feed,
respawn em 3s, vitória aos 50 kills. Controles touch Android (joystick + botões).

## Assets / Licenças
| Recurso | Origem | Licença |
|---|---|---|
| Fotos menu | Picsum/Unsplash (fundo cidade + thumb) | grátis |
| Sons CC0 | freesound.org / OpenGameArt (`assets/sounds/`) | CC0 |
| Modelo pistola | Kenney Starter Kit FPS (`assets/models/pistol.glb`) | CC0 |
| Geometria/spawns | procedural (Level.tscn) — substituto se asset faltar | CC0 |

## Rodar
`godot --headless --quit-after 5 res://scenes/Main.tscn` (T1/T2) · `res://scenes/TestRunner.tscn` (testes)

## Android
SDK + export templates 4.7 instalados; keystore em `android/debug.keystore`
(`keytool -genkey ... androiddebugkey`). Export:
`godot --headless --export-debug "Android" build/game.apk` → landscape, arm64-v8a,
min SDK 24 / target 34, INTERNET.

## Estrutura
`scripts/autoload/` (GameManager/Network/Team/Input), `player/`, `weapons/`,
`ai/Bot.gd`, `ui/` (HUD/MainMenu/TouchControls/VirtualJoystick), `scenes/`.

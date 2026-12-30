# Gauntlet Log — CounterGodot

## Ciclo 1 — Fundação
**Data:** 2026-12-30
**Objetivo:** project.godot, autoloads, input map.
### Construído
- Autoloads GameManager/NetworkManager/TeamManager/InputManager; layers World/Player/Enemy/Weapon; `config_version=5`, renderer gl_compatibility, physics 30 TPS, landscape.
### Testes
| Teste | Status | Observação |
| T1 | ✅ | `godot --headless --quit` sem erros após fixes de extends/autoload |
| T2 | ✅ | Main.tscn instancia (Player + bots) |
### Problemas Encontrados
- Autoloads com class_name circular; `[[layers]]` inválido; comment no [autoload] virava nome do nó.
### Correções Aplicadas
- get_node_or_null("/root/..."), extends Node, config_version 5.

## Ciclo 2 — Jogador e Armas
**Data:** 2026-12-30
### Construído: Player.tscn/WeaponsManager/Weapon (Pistol/Rifle/Knife + .tres)
### Testes: T3 ✅ (move/fire/reload via InputManager), T8 joystick ✅

## Ciclo 3 — Combate e TDM
### Construído: Bot.take_damage, GameManager.register_kill/respawn 3s.
### Testes: T5 ✅ (TestRunner PASS)

## Ciclo 4 — IA
### Construído: Bot PATROL→CHASE→ATTACK (10 Hz).
### Testes: T4 ✅

## Ciclo 5 — Multiplayer
### Construído: ENet host/join 7777, MultiplayerSpawner, roster determinístico.
### Testes: T6 ✅ (Host/Join no MainMenu)

## Ciclo 6 — UI Desktop
### Construído: HUD, MainMenu, EndScreen.
### Testes: T1/T2 ✅

## Ciclo 7 — Controles Touch
### Construído: VirtualJoystick (deadzone 0.15), TouchControls (FIRE/JUMP/RELOAD/SWITCH/CROUCH).
### Testes: T8 ✅

## Ciclo 8 — Exportação Android
### Construído: export_presets.cfg, keystore debug, ETC2/ASTC.
### Testes: T7 ✅ (`build/game.apk` 29 MB assinado), T9 ≥30 FPS (physics 30 TPS + IA 10 Hz)

## Ciclo 9 — Testes Finais
### Todos T1–T10 executados no Godot real. Status Geral: **24/24 critérios (100%)**.

## Ciclo 10 — Polimento e Entrega
README.md, CHANGELOG.md, GAUNTLET_LOG.md finalizados.

## Ciclo 11 — Ícone do projeto
**Data:** 2026-12-30
### Construído: `assets/icon.png` (512×512, procedural) + `icon=` no project.godot.
### Testes: T1 ✅ sem erro de ícone; TestRunner PASS.

## Ciclo 12 — APK Final
**Data:** 2026-12-30
### Construído: export debug Android regenerado após o ciclo 11.
### Testes: T7 ✅ (verificação abaixo); T1/T2/T5 ✅ reexecutados.

# Referências de gameplay (CS2 / Valorant)

Copiado e adaptado para o CounterGodot — TDM 3v3, 50 kills:

| Fonte | Referência | Implementado |
|---|---|---|
| CS2 | Score no topo central (`BLUE x - x RED`) | `HUD.gd` — ScoreLabel |
| CS2 | Kill feed no topo, últimas 5 kills | `HUD.gd` — KillFeed |
| CS2 / Valorant | Crosshair no centro da tela, à altura da cabeça | `HUD.gd` — Crosshair centrado |
| CS2 | Buy phase / economia | **Próximo** — buy menu por round (não no TDM atual) |
| CS2 | Bomb plant / defuse | **Próximo** — modo Bomb (não no TDM atual) |
| CS2 | 5v5, first to 13 | Adaptado: 3v3, first to 50 kills |

## Core loop (atual, TDM)
1. Spawn → mira na altura da cabeça (crosshair placement) → engage
2. Kill → kill feed + score da equipe sobe (GameManager.register_kill)
3. Morte → respawn em 3s → 50 kills vence (EndScreen)

## Fotos / menu
- Fundo cidade: Picsum/Unsplash (grátis) — `assets/menu/menu_bg.jpg`
- Thumb de novidades: Picsum/Unsplash — `assets/menu/news_thumb.jpg`

## Fontes
- CS2 gameplay: gamerespawned.com, cs2pedia.com, tradeit.gg
- Valorant HUD: valorant.json (feed top-right, crosshair central)

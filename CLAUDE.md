# Crawler — LOVE2D Roguelike

## Project Overview

A dungeon crawling roguelike game built with [LOVE2D](https://love2d.org/) (Lua). Inspired by Rogue, NetHack, Caves of Qud, and Shattered Pixel Dungeon.

## Controls (8-Button Design Constraint)

The game must be fully playable with no more than **8 buttons**. Design all gameplay systems around this constraint.

Proposed button layout (adjust as needed):
| Button | Action |
|--------|--------|
| Up     | Move / interact north |
| Down   | Move / interact south |
| Left   | Move / interact west |
| Right  | Move / interact east |
| A      | Confirm / attack / pick up |
| B      | Cancel / wait / skip turn |
| X      | Open inventory / use item |
| Y      | Character info / map |

## Tech Stack

- **Engine:** LOVE2D (https://love2d.org/) — version 11.x
- **Language:** Lua 5.1 (LuaJIT as bundled with LOVE2D)
- **Entry point:** `main.lua`

## Project Structure

```
crawler/
├── CLAUDE.md
├── main.lua          -- LOVE2D entry point (love.load, love.update, love.draw)
├── conf.lua          -- LOVE2D window/module configuration
├── src/
│   ├── game.lua      -- Core game loop and state machine
│   ├── map.lua       -- Dungeon generation
│   ├── entity.lua    -- Player, enemies, items base class
│   ├── player.lua    -- Player logic
│   ├── enemy.lua     -- Enemy AI
│   ├── combat.lua    -- Turn-based combat resolution
│   ├── items.lua     -- Item definitions and effects
│   ├── ui.lua        -- HUD, menus, inventory screen
│   └── input.lua     -- Input abstraction layer
├── assets/
│   ├── fonts/
│   ├── sprites/
│   └── sounds/
└── lib/              -- Third-party Lua libraries
```

## Architecture Notes

- **Turn-based:** Game world advances one tick per player action (classic roguelike time model).
- **ECS-lite:** Entities share a common base table; components are plain Lua tables mixed in.
- **Map:** Procedurally generated per floor using BSP or room-and-corridor approach.
- **State machine:** Top-level states are `title`, `gameplay`, `inventory`, `gameover`.
- **Input layer:** All input goes through `src/input.lua` so keyboard, gamepad, and future touch can be swapped without touching game logic.

## Roguelike Design Goals

- **Permadeath** — no saves mid-run (or only save-and-quit).
- **Fog of war** — player only sees explored tiles and current line-of-sight.
- **Emergent gameplay** — interactions between items, enemies, and environment create surprising outcomes.
- **Short sessions** — a full run should be completable in under an hour.

## Running the Game

```powershell
# From the crawler/ directory
love .
```

Or drag the `crawler/` folder onto the LOVE2D executable.

## Development Guidelines

- Keep files small and focused; one system per file.
- No global state outside of a single `G` or `Game` table passed by reference.
- Prefer data-driven design: define enemies, items, and rooms as Lua tables in data files rather than hard-coding behavior.
- All gameplay must remain operable with the 8-button constraint — do not add mechanics that require more inputs without revisiting the input map.

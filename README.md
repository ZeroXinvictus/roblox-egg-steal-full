# Steal an Egg - Roblox (Full Build)

Roblox Lua game where players collect eggs, bring them to their base, and can steal from other players.

## Architecture

```
ServerScriptService
  EggSteal
    Core
      Config.lua          -- All tuning in one place
      GameManager.lua     -- Round loop, orchestration
    Services
      EggService.lua      -- Egg spawn, pickup, score
      BiomeService.lua    -- Biome zones + guardian NPCs
      BaseService.lua     -- 4 team bases
      PlayerService.lua   -- Per-player state + notifications
      AntiCheat.lua       -- Speed, teleport, noclip detection
Client
  EggStealClient.lua      -- Dark minimalist HUD panel
```

## Setup

1. Open Roblox Studio, create a new place (Baseplate)
2. **ServerScriptService** → Folder `EggSteal`
3. Inside `EggSteal`, create a Folder `Core` and put:
   - `Script` named `Config` → paste `Core/Config.lua`
   - `Script` named `GameManager` → paste `Core/GameManager.lua`
4. Inside `EggSteal`, create a Folder `Services` and put:
   - `Script` named `EggService` → paste `Services/EggService.lua`
   - `Script` named `BiomeService` → paste `Services/BiomeService.lua`
   - `Script` named `BaseService` → paste `Services/BaseService.lua`
   - `Script` named `PlayerService` → paste `Services/PlayerService.lua`
   - `Script` named `AntiCheat` → paste `Services/AntiCheat.lua`
5. **StarterPlayer > StarterPlayerScripts** → `LocalScript` named `EggStealClient` → paste `Client/EggStealClient.lua`
6. Press F5 to test

## Game Design

### Core Loop
1. Round starts with 12 eggs spawning around 4 bases
2. Eggs have 9 rarity tiers (Common → Divine)
3. Touch an egg to pick it up
4. Carry it back to your assigned base to score
5. Other players can steal eggs within 15 studs (5s cooldown)
6. Biome guardians damage nearby players
7. Round lasts 10 minutes; top scorer wins

### Rarity Tiers
| Tier | Value | Weight | Color |
|------|-------|--------|-------|
| Common | 5 | 40 | White |
| Uncommon | 15 | 25 | Green |
| Rare | 50 | 15 | Blue |
| Epic | 150 | 8 | Purple |
| Legendary | 500 | 4 | Orange |
| Mythic | 1500 | 2 | Red |
| Cosmic | 5000 | 1 | Cyan |
| Eternal | 20000 | 0.5 | White |
| Divine | 100000 | 0.1 | Gold |

## Anti-Cheat

Server-authoritative. Never trusts client input.

| Detection | Method | Action |
|-----------|--------|--------|
| Speed hack | Distance/time per 0.5s, threshold 24*1.4 | Rubber-band + violation score |
| Teleport | Same as speed, larger threshold | Rubber-band |
| Noclip | Raycast under character, 3s no floor | Violation score |
| Honeypot | 3 fake remotes in ReplicatedStorage | Kick + flag |

Violation scores decay over time. 3 sustained flags = kick.

## UI Panel

Dark minimalist. No emoji, no gradients, no glassmorphism.

- Info panel (top-left): score, carry state, base, steal cooldown
- Timer (top-center): round number + time remaining
- Leaderboard (right): top 8 players, rank 1-3 highlighted
- Notification bar (bottom-center): pickup/steal/score events
- Round announcement (center): start/end/winner messages

All colors defined in `THEME` table in client script.

## Tuning

All gameplay parameters in `Core/Config.lua`.

Adjust base positions:
```lua
Config.Game.BaseLocations = {
    Vector3.new(-40, 2, -40),
    Vector3.new(40, 2, -40),
    Vector3.new(-40, 2, 40),
    Vector3.new(40, 2, 40),
}
```

Adjust biome positions:
```lua
Config.Biomes = {
    {Name = "Forest", MinSpeed = 0, Location = Vector3.new(-60, 2, 0)},
    ...
}
```

## File List

| File | Location | Type |
|------|----------|------|
| `Core/Config.lua` | ServerScriptService > EggSteal > Core | Script |
| `Core/GameManager.lua` | ServerScriptService > EggSteal > Core | Script |
| `Services/EggService.lua` | ServerScriptService > EggSteal > Services | Script |
| `Services/BiomeService.lua` | ServerScriptService > EggSteal > Services | Script |
| `Services/BaseService.lua` | ServerScriptService > EggSteal > Services | Script |
| `Services/PlayerService.lua` | ServerScriptService > EggSteal > Services | Script |
| `Services/AntiCheat.lua` | ServerScriptService > EggSteal > Services | Script |
| `Client/EggStealClient.lua` | StarterPlayerScripts | LocalScript |

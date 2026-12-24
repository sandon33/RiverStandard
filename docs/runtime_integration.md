# Runtime Integration Architecture

This document defines how the existing headless simulation modules connect to the live Godot 3D runtime in `scenes/Match.tscn` **without merging rendering logic into simulation state**.

## Ownership & Data Flow

```mermaid
flowchart LR
  Input[MatchInput / HUD Buttons] --> Queue[CommandQueue]
  AI[GovernorAI] --> Queue
  Queue --> Match[MatchController.step_tick]
  Match --> Sim[NavGrid / Movement / Economy / Construction / Production / Combat / Vision / Research]
  Sim --> State[MatchState & System Dicts]
  State --> Terrain[TerrainRenderer]
  State --> Entities[EntityViewManager]
  State --> Fog[FogOverlay]
  State --> HUD[RuntimeHUD]
```

## Runtime Modules

- **`scripts/sim/match.gd` (`MatchController`)**: Owns `Definitions`, `MatchState`, `CommandQueue`, `EconomySystem`, `ConstructionSystem`, `ProductionSystem`, `CombatSystem`, `VisionSystem`, `ResearchSystem`, `MovementSystem`, `GovernorAI`, and `NavGrid`. `start_match(seed)` calls `MatchBootstrap.setup_mirrored_match(...)`. `step_tick()` pops queued player commands, executes them, and steps movement, economy, construction, production, combat, research, vision, and AI.
- **`scripts/view/terrain_renderer.gd`**: Reads `NavGrid` and `map_data["resources"]` to render the `192×192 m` Twin Fords ground, river channel (`WATER`), crossing stones (`FORD`), trees, berry bushes, stone seams, and gold seams. Rebuilds cleanly on `restart()`.
- **`scripts/view/entity_view_manager.gd`**: Binds each entity ID in `MatchState.entities` to a `Node3D` wrapping the matching GLB (`B01_hall.glb`, `B04_yard.glb`, `U01.glb`, `U02_guard.glb`) or explicitly tagged placeholder mesh (`house`, `depot`). Syncs positions, HP bars/tint, selection rings, team dye, and removes freed/dead entities immediately.
- **`scripts/view/runtime_hud.gd`**: Connects the live `HUD` (Stocks, Pop, Age, Selection, Minimap, Pause, Restart, Save, Load, Train Worker, Build House/Depot/Yard) to `MatchController` and `MatchInput`.
- **`scripts/input.gd` (`MatchInput`)**: Projects clicks into the 3D world to select entities, dispatch context-sensitive right-click orders (ground → move, resource → gather, enemy → attack), and handle placement preview mode.

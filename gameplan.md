# River Standard • Game plan

**Working title.** Build a river settlement, defend the people who supply it and decide when to move your army across the ford. An opponent can win by breaking your supply routes even if your field army survives. The target audience is PC strategy players who enjoy readable battles and economic planning. Aim for 20–35 minutes per skirmish.

## Contents

1. [Scope and milestones](#scope-and-milestones)
2. [A match at the ford](#a-match-at-the-ford)
3. [Document directory](#document-directory)

## Scope and milestones

Start with a Windows desktop mouse and keyboard build, an angled 3D camera and local solo play. Confirm the actual renderer and hardware before committing art budgets. Set the fiction in a premodern river basin. Keep societies fictional and give players clear visual information at high zoom.

- **Prototype, phases 0–4.** Select twelve capsules, route around a wall and hold a formation at a crossing.
- **Vertical slice, phases 5–10.** Start from six workers. Build a yard, train guards, survive an attack and destroy the rival hall. Use a minimal HUD and one animated worker.
- **MVP, phases 11–13.** One playable culture mirrored against AI, one age, one balanced map, two research choices, restart, save and accessible controls. Gate on three full matches without editor intervention.
- **Alpha, phases 14–18.** Add a rival culture, second age, alternative routes, adaptive sound, territory and scenarios. Compare match outcomes by starting side.
- **Beta, phases 19–22.** Stabilize persistence, test optional network play, profile large battles and close release blockers. Ship solo independently if network gates fail.
- **Release and support, phases 23–24.** Rehearse clean installs, restore an earlier build and verify old saves.

## A match at the ford

In the first two minutes, send three workers for food, two for wood and one to explore. The near bank has enough timber for safe growth. The far grove offers a shorter haul once a forward depot stands. At minute five, decide between another squad and an escorted builder. Exposing a depot reduces walking time but invites raids.

The signature choice is **the river standard**. In the second age, a worker can raise a public standard on one of two fixed crossing sites. Friendly workers carrying goods near it move faster. The banner reveals its position to both teams. Taking the banner removes the bonus, so opponents have a reason to fight away from the town. Test the simple gathering loop before adding this rule.

## Document directory

Read [game_detail.md](game_detail.md) for shared decisions, [AGENTS.md](AGENTS.md) for task routing and [CHANGELOG.md](CHANGELOG.md) for revisions.

- [architecture.md](docs/architecture.md) — Simulation, scene ownership and data
- [gameplay.md](docs/gameplay.md) — Player rules, economy and combat
- [civilizations.md](docs/civilizations.md) — Factions, characters and research
- [maps.md](docs/maps.md) — Terrain, visibility and map generation
- [ai.md](docs/ai.md) — Workers, wildlife and enemy strategy
- [assets.md](docs/assets.md) — Blender inventory, rigging and export
- [ui_ux.md](docs/ui_ux.md) — Screens, controls and accessibility
- [audio_vfx.md](docs/audio_vfx.md) — Sound, music and visual effects
- [balancing.md](docs/balancing.md) — Numerical reference and worked examples
- [networking.md](docs/networking.md) — Save files, replays and multiplayer
- [mcp_setup.md](docs/mcp_setup.md) — Local tools and connection checks
- [development_tasks.md](docs/development_tasks.md) — Implementation order and acceptance checks
- [testing.md](docs/testing.md) — Reproducible tests and profiling
- [progress.md](docs/progress.md) — Milestones and current handoff
- [known_issues.md](docs/known_issues.md) — Risks and unresolved decisions
- [release.md](docs/release.md) — Build, distribution and maintenance

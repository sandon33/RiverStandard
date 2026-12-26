# MapUpdateV1 Plan (v1.1) — Coastal Valley RTS World (4×+ Scale)

See full interactive artifact: `MapUpdateV1_Plan.md`.

- **Confirmed Terrain Backend:** Deterministic PBR heightfield shader using `Lowland Forge` + `ViviWorldGen` + all 8 bundled PBR sets from `addons/terrain_texture_browser/samples/` (`Grass1`, `Grass3`, `Ground1`, `Ground5`, `Dirt2`, `Sand1`, `Rocks3`, `Rocks6`).
- **Confirmed Map Size:** `192 × 192` playable grid (`384 × 384 m`, exact 4.0× area) framed by a `~560 × 560 m` coastal ocean & jagged mountain vista.
- **Confirmed Extra CC0 Assets:** Download fresh **tall pine/conifer trees, rocks/boulders, wooden pier/dock, and medieval ship** via `asset-library-finder` Mode D.
- **5 Distinct Mine Sites:** **Copper, Iron, Stone, Gold, Sulfur** with clustered rock silhouettes, mineral-tinted ground pads, and gatherable simulation support.
- **Dense Tall Forests & Multi-Layer Blending:** 3–4× denser tall ("long") pines & broadleaf groves, plus multi-layer height/slope/road/shore/mine-pad PBR blending and `SimpleGrassTextured` wind grass.
- **Phases:** M1 (enable plugins & download CC0 assets) → M2 (4× grid + 5 mine types + ViviWorldGen macro layout + height source) → M3 (3D heightfield + multi-layer PBR terrain/water shaders) → M4 (tall forests, 5 mines, rocks, pier/ship, SimpleGrassTextured) → M5 (grounding, minimap, fog, camera, lighting) → M6 (automated & live D3D12 verification + 5 screenshots).
- **Status:** **COMPLETE & VERIFIED (`0.5.0`)** — all 6 phases (M1–M6) shipped and visually verified in live D3D12 (`docs/evidence/map_update_v1/`).

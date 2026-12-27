# MapUpdateV1 Plan | Coastal valley expansion

## Oyster Reach | 27 December 2026

The active design replaces the previous layout. Keep 768 m square and use 1536 cells per axis. House and hall footprints are 3 m and 6 m square. The annotated reference guides the western quarry, foreground outcrop, inland summit and eastern river. See maps.md and evidence/oyster_reach/valley.png. The match uses ViviWorldGen elevation and moisture with the custom terrain mesh. Terrain3D remains a separate evaluation. Earlier layout and grid proposals below are historical.

27 December 2026 | Revision 1.5 | Baseline 690b648 (0.5.1) | First playable expansion pass

## Implementation status

- M7 partial. Terrain3D is enabled in project settings. The separate 128 m sample loaded three materials, saved and reopened a region and passed 900 height and full collision probes. The match still uses the indexed custom mesh. Compare renderer frame times, profile full-map collision and check export before switching. Lowland Forge, SimpleGrassTextured and editor painting trials remain open.
- M8 partial. F5 now loads the 768 m world. Hall footprints, exits, formation spacing, building previews, camera bounds, fog and minimap follow the new scale. The new quick-save name protects older files. Full save restoration and the legacy map selector remain open.
- M9-M11 partial. The 128 x 128 geography lookup drives the expanded map. Remaining work includes terrain chunks, coastline shaping, detailed slopes and final vegetation. M11a now has ore work positions, three delivery checks, explored mineral markers and iron stock display. Mine depletion visuals, interrupted cargo, AI mining, click-through checks and unobstructed routes remain open.
- M11b open. A [candidate portal](https://3dassets.dev/assets/medieval-rts-faction-buildings-mine-entrance-5db603e7) was identified. CDN DNS lookup failed. No external model imported. The local iron portal uses original geometry in scripts/view/iron_portal.gd.
- M12-M13 open. See the [test record](evidence/map_update_v1/expansion/results.md). The reference scenery and performance targets remain outstanding.

**Confirmed world size** 768 x 768 m, or 589,824 square metres. The expanded map halves cell width to 1 m. Keep physical unit sizes, building dimensions, movement speeds, sight and texture scales unchanged. Measure reachable land separately from ocean, cliffs and distant scenery. Build one single-player map against the NPC.

| Layout | World width | Cell width | Grid | Cells |
|---|---:|---:|---:|---:|
| Previous game | 384 m | 2 m | 192 x 192 | 36,864 |
| Previous expansion proposal | 768 m | 2 m | 384 x 384 | 147,456 |
| Live fine grid | 768 m | 1 m | 768 x 768 | 589,824 |

### Fine placement and movement

Use 1 m for placement and local movement. Display grid lines only during placement or debugging. Fade minor lines with zoom and keep a stronger guide every 5 m. Use metres for design values and convert once at the grid boundary. The last valid cell is (767,767). A hall occupying four old cells per side needs eight new cells per side. Preserve footprint centres, formation spacing, work range, sight radius and ford widths. Convert old saves through world coordinates or retain the legacy grid version.

The new grid has 16 times the current cell count. Test 12 x 12 chunks of 64 m each, compact cell arrays, changed fog regions and coarse route planning with fine local paths. A single byte per cell costs 576 KiB per layer. Measure full memory use with occupancy and path caches. Keep terrain mesh spacing independent of gameplay precision. If performance falls short, optimise long-distance routing before changing placement precision.

## 1. Five reference views and what to build

Use the supplied images in upload order as landscape and lighting references. The valley layout, art and settlement remain original. Distances below are tuning proposals.

| View | Composition to achieve | Acceptance from the game camera |
|---|---|---|
| 1. Mine above the woods | Fractured coastal shoulder, timber mine platform, trees at the foot, sunlit glade and distant stream | A worker reaches a level intake beside the cliff. No path crosses the vertical face. Keep the village and mine visible together. |
| 2. Coastal pass | Two overlapping rock silhouettes frame an open meadow with sparse tall trees and the sea beyond | Two formations can pass, team colours remain legible in shade, and neither camera nor selection disappears behind a peak. |
| 3. Harbour | Curved pale beach, shallow green water over visible stones, foam around rocks, timber jetty and anchored sailboat | Shore reads wet to dry, pier meets ground, hull rests at waterline, no rectangular water edge at maximum zoom. |
| 4. River battle | Worn open ground around a shallow ford, clear banks, copper-coloured outcrop and woods behind the battle | Move 50 units across in both directions. Verify silhouettes, selection rings, occlusion, crossing and attack orders. |
| 5. Valley panorama | Broken ridgeline, winding river, layered woods, agricultural terraces, coastal settlement and hazy distance | At high zoom-out trace both approach roads and distinguish cliffs, ford, town and resource types. Keep near shadows crisp. |

The references show developed towns. Capture comparable late-game views through play or a separate test fixture. Keep the normal hall and six-worker opening. No new naval simulation, multiplayer, wall system or copied interface in this pass.

## 2. Proposed geography

Origin NW, x east, z south. Coordinates are metres. Convert through NavGrid. Reserve flat exits before placing detail.

- West coast along x 0-60 with a sheltered southwest bay near (52,560). Extend sea and distant land beyond the camera frustum. Vary shoreline with headlands, pebble shelves and 6-18 m beaches. No scenic props inside playable travel lanes.
- Player and NPC terraces near (144,384) and (624,384). Keep at least a 32 m clear building radius with gradual transitions, two independent exits, worker paths and nearby supplies. Protect additional expansion pads on both banks.
- River near x 384, flowing from the northern highlands into a southern estuary. Use connected bends with 12-26 m widths. Place northern and southern fords near z 204 and 564, snapped to the generated channel. Keep 16-20 m wide crossing lanes, gravel beds and gently sloped approaches. Deep water blocks movement.
- North ridge and staggered coastal outcrops with 35-75 m local relief. Mix broken crests, steep faces, ledges, foot scree and foothills. Keep the middle valley open. Test a low camera with a cliff between the player and selection.
- Branching dirt tracks 3-6 m across link halls, mines and crossings. Leave 40-70 m open approach meadows for battles. Use faint ruts and softened margins. Keep secondary trails narrower.
- Wood and food stay close to home at the current working distances. Preserve five mineral types. Place stone and iron at exposed faces, copper in rusty seams, gold in darker quartz and sulfur in yellow-grey deposits. Each site needs a reachable work cell, recognisable depleted state and a valid return route. Balance useful supply and walking time independently of the scenic coastline.
- Keep starting economies equivalent. Measure nearby trips and first NPC contact against seed 41 before tuning. Add contested outer groves and mineral clusters rather than multiplying starting stocks by four.

## 3. Tool verification and use

Local Godot MCP via the configured @coding-solo/godot-mcp stdio server returned 14 tools. get_godot_version returned 4.8.stable.official.6b1d9928d. get_project_info resolved this project. The four original plugin.cfg entries are enabled in project.godot. MCP get_uid returned exists=true for each entry script below. This verifies file access only. There are no dedicated bake, paint, browse or world-generation commands in this MCP tool list.

| Installed package | MCP entry UID | Planned work and functional check |
|---|---|---|
| ViviWorldGen 0.1.0.3 | uid://dx5cidcq8i5x7 | Retain WorldMacroAdapter and generate(seed). Compare two seeded height and moisture hashes, test a different seed and export a diagnostic overview. Constrain natural output around playable terraces and crossings. |
| Lowland Forge Map Baker 2.1.0 | uid://5ob7nwoprf8x | Bake one isolated ridge test in an editor scratch scene. Check scale, normals, material and collision on 4.8. Use approved outer ridge pieces only. If incompatible, keep procedural ridges. |
| SimpleGrassTextured 2.1.2 | uid://60a3gi7u2kf | Test a grass patch with wind, distance fade and shadow cost. Compare against the existing MultiMesh at fixed camera. Use one grass system per patch. Keep existing grass as fallback. |
| Terrain Texture Browser 1.1 | uid://bl1r8gw6mx4x7 | Check dock preview and packed channels for the eight sample pairs. Test a material round trip with Terrain3D. Preserve the current shader as fallback. |
| Terrain3D 1.1.0 | uid://bsgxo1qywjdf3 | Installed in E:/WORK/GAME/Vasu/vasu/addons/terrain_3d. MCP resolved src/editor_plugin.gd. Godot 4.8 headless registered Terrain3D and Terrain3DData and instantiated a Terrain3D node. Both Windows x86_64 DLLs are present. The editor plugin is enabled. Rendering and export remain untested. |

### M7 Terrain3D compatibility trial

1. Runtime registration passed on 27 December 2026. Use this project's installation. With the plugin enabled, reopen the project and verify its dock and Texture Browser compatibility. Match.tscn has no Terrain3D node yet. Keep the current map intact during the trial.
2. Use ViviWorldGen and WorldMacroAdapter as the seeded geography source. Import a 128 m sample with a road, ford, slope and mine into Terrain3D. Test material painting and collision, save, reopen and compare camera picking, foot height and seam alignment to the same CPU height samples. Target under 0.1 m grounding error on walkable surfaces.
3. Compare the same seed and camera against the existing renderer for memory, frame time and loading. Test Windows export with the release library. Adopt Terrain3D only after these checks pass. Run one terrain renderer and one collision source at a time. Keep simulation independent of editor plugins.

Project skill .agents/skills/godot-4-rts/SKILL.md is installed and was consulted. A local godot-gdscript-patterns folder also exists. No new installation needed. No dedicated skill for these four packages was verified. Use local plugin documentation and source for their APIs. Use MCP run_project, get_debug_output and stop_project for live checks, Godot console for scripted tests and Godot editor for inspector-only operations. Record any unavailable action. Keep imported sources unchanged.

## 4. Implementation sequence and exit checks

### M7 | Baseline and tool trials - in progress

Record seed 41 startup, camera, travel time, accessible cells, memory, draw calls and frame times. Save current five views separately. Run the four functional trials above before adopting their outputs. The existing map uses ViviWorldGen, sample textures and custom MultiMesh grass. Enabling a plugin alone does not establish runtime use.

### M8 | Dimensions, movement and persistence

Centralise size, bounds, hall origins, exits, crossing rows and river samples in map data. Audit scripts/grid.gd, scripts/sim/map_generator.gd, scripts/sim/world_macro_adapter.gd, scripts/vision.gd, scripts/view/fog_overlay.gd, camera, minimap, AI, scenario and test constants. Replace fixed 192-cell assumptions. Preserve odd/even footprint alignment. Check all corners, minimap clicks, zoom limits and fog boundaries. Keep a versioned legacy preset for old saves or reject incompatible maps before changing state. Address R10 separately before claiming full save compatibility.

### M9 | Landform prototype

Generate macro elevation and moisture once per seed. Trial 128 x 128 lookup tables to preserve the previous sample spacing. Cache results by generator version, size and seed. Carve river, cut coast, flatten build sites and smooth transitions. Derive walkability, buildability, water depth and terrain height from the same source. Reject disconnected maps and keep a known passing fallback. Test 64 m terrain chunks with shared border heights and normals. Compare distant lower-detail meshes for cracks.

### M10 | Materials, light and water

Blend Grass1/Grass3 by moisture, Ground1/Ground5 at forest edges and dry patches, Dirt2 on paths, Sand1 on shores and Rocks3/Rocks6 on slopes. Use packed normals and roughness, world-space scale, broad colour variation and cliff projection to limit stretching. Paint wear around work areas. Keep wet stones darker and suppress grass on roads and foundations. Add directional river ripples, shallow depth tint, local whitewater, shore foam and low ocean swell. Use warm angled sunlight, softer sky fill and distance haze. Check glare and shadow flicker while panning.

### M11 | Vegetation, mines and coastal props

Use seeded clumps of tall broadleaf trees, occasional thinner trunks, saplings, shrubs, bracken, meadow flowers and reeds. Vary age, crown, spacing and ground litter. Thin forest margins and protect sightlines. Separate harvestable trunks from decorative instances. Scale density by biome area and batch by chunk. Keep small stones, grass and brush nonblocking. Ground piers, boats, platforms, carts and mine supports. Hide decorations under new construction. Verify every material and asset licence before inclusion.

### M11a | Working gold mines, stone quarries and iron mines

The current generator already places these deposits. Keep copper and sulfur. Prioritise three complete mining loops, preserving existing quantities per side as the starting balance. Distances are measured from the hall in metres.

| Resource | Per side | Starting distance | Visual identity and available models |
|---|---|---|---|
| Gold | 1 x 700 | 48-76 m | Dark quartz with gold seams, Resource_Gold_1.glb and Resource_Gold_2.glb |
| Stone | 2 x 800 | 32-52 m | Stepped pale quarry, cut blocks and rubble, Resource_Rock_1.glb and Resource_Rock_2.glb |
| Iron | 1 x 750 | 48-76 m | Timber shaft, charcoal ore and rust streaks, dedicated iron mine download required under M11b. use the local iron portal during acquisition |

1. Fit each deposit to its slope. Reserve the solid footprint and at least two reachable work positions. Keep two-way access to the hall. Reject seeds with missing sites or blocked returns. Mark explored deposits on the minimap without revealing undiscovered ones.
2. Select villagers and right-click a deposit. Show resource type, remaining quantity and assigned workers. Route to separate work positions, swing the pickaxe on contact, fill cargo and return to a compatible drop-off. Credit stock once on delivery. Repeat until depleted, interrupted or reassigned. Apply identical rules to NPCs.
3. Show full, worked and exhausted variants. Stop extraction at zero, release work slots and notify the player. Test two workers competing for the final unit, interrupted trips, blocked approaches and exhaustion while carrying cargo.
4. Add iron to the live stock display and snapshot capture and restore. The current snapshot explicitly saves stone and gold but omits iron. Preserve remaining deposit amounts, worker cargo, orders and target IDs. Verify old saves load with a safe default. Test save mid-trip, reload, deposit once and compare 100 ticks with uninterrupted play.
5. Verify all three loops using actual player orders at seed 41, followed by NPC collection and automated distribution checks across 100 seeds. Check that no resources duplicate or disappear between deposit, cargo and stock. Capture screenshots of each mine in use and depleted.

### M12 | Playability and performance

Ground units, effects, structures and click rays on the same surface. Verify fog, minimap, AI scouting, terrain occlusion and commands across both fords. Test gathering, building, raiding, retreat and restart. Use changed visibility regions and cached paths if profiling shows full-grid work is expensive. Cull distant foliage, reduce far shadows and limit grass before lowering terrain quality. Preserve simulation results across quality levels.

### M13 | Acceptance and rollback

- Test seeds 0-99 for repeatable layout, valid hall exits, both crossings, reachable resources, legal yard sites, no cliff shortcuts and equivalent paired route lengths within two cells. Report failures by seed. Check reachable land area against the baseline and adjust coast or bounds if expansion is lost to obstacles.
- Run QA10 vision, QA16 terrain, QA13 MVP and e2e_playable_test plus a dedicated enlarged-map test. Independently play a worker route and NPC battle using normal inputs. Record skipped checks as open.
- On the RTX 3060 Ti at 1920 x 1080 run three 60-second camera passes after warmup, including a 250-actor fight. Proposed targets are p95 frame time at or below 16.7 ms and simulation tick at or below 6 ms. Record startup, peak memory and draw calls. Check 1280 x 720 usability and five restarts for retained resources.
- Save five matching gameplay views, overhead navigation mask, test logs and performance results under docs/evidence/map_update_v1/expansion/. Record build, seed, camera and settings. Inspect at normal play zoom as well as panorama. No promotional images as proof.
- Keep the existing 384 m preset available until gates pass. Revert the selected preset if routes, saves or performance regress. Update maps, progress, issues, tasks and changelog with actual results at each verified phase.

## 5. Asset sourcing and scope

The asset-library-finder catalogue returned zero hits for mine. Direct inspection found five GLBs under assets/models/resources/quaternius_map_v1/ and gold.png, stone.png and iron.png under assets/ui/icons/resources/. Reuse the gold and stone models. Iron and copper currently share Mine.glb.

### M11b | Download a dedicated iron mine model (open)

Complete acquisition before final M11a art integration. The generic mine does not satisfy this task.

- [ ] Use asset-library-finder Mode D to source a medieval hillside iron mine with timber braces, a dark entrance and iron-rich rock. Prefer a textured GLB with a distinct silhouette from copper. Exclude modern industrial machinery.
- [ ] Verify a redistributable licence and direct download, preferring CC0. Record author, source, licence and attribution in source_info.json and LICENSES.txt. Stage the complete package in _inbox/ and keep its texture dependencies together. Refresh the catalogue after ingestion.
- [ ] Validate scale, normals, texture paths and licence before promoting the runtime copy to assets/models/resources/iron_mine/. Bind only the iron variant in scripts/view/terrain_renderer.gd. Preserve copper and the existing fallback.
- [ ] Capture a close view and normal gameplay view with iron and copper together. Confirm readable ore, reachable work slots and a successful worker delivery. Record the final source URL and installed file path. Keep this task open until downloaded and verified.

Inventory assets first using the project asset-library-finder workflow. Target gaps include fractured cliff faces, scree, wet pebbles, reeds, foam masks and modular mining supports. Reuse the leafy trees, pier, ship and terrain samples where suitable. For missing assets prefer documented CC0 sources, record creator, source URL, licence, resolution and modifications in LICENSES.txt, stage outside imports and check Godot scale and texture channels before promotion. Keep package sources separate from game assets.

## Prior release record

The previous 0.5.0 completion claim applied to the 384 m map only. Revision 0.5.1 added the ViviWorldGen pipeline and leafy trees. Historical details follow unchanged.

# MapUpdateV1 Plan (v1.1) — Coastal Valley RTS World (4×+ Scale)

See full interactive artifact: `MapUpdateV1_Plan.md`.

- **Confirmed Terrain Backend:** Deterministic PBR heightfield shader using `Lowland Forge` + `ViviWorldGen` + all 8 bundled PBR sets from `addons/terrain_texture_browser/samples/` (`Grass1`, `Grass3`, `Ground1`, `Ground5`, `Dirt2`, `Sand1`, `Rocks3`, `Rocks6`).
- **Confirmed Map Size:** `192 × 192` playable grid (`384 × 384 m`, exact 4.0× area) framed by a `~560 × 560 m` coastal ocean & jagged mountain vista.
- **Confirmed Extra CC0 Assets:** Download fresh **tall pine/conifer trees, rocks/boulders, wooden pier/dock, and medieval ship** via `asset-library-finder` Mode D.
- **5 Distinct Mine Sites:** **Copper, Iron, Stone, Gold, Sulfur** with clustered rock silhouettes, mineral-tinted ground pads, and gatherable simulation support.
- **Dense Tall Forests & Multi-Layer Blending:** 3–4× denser tall ("long") pines & broadleaf groves, plus multi-layer height/slope/road/shore/mine-pad PBR blending and `SimpleGrassTextured` wind grass.
- **Phases:** M1 (enable plugins & download CC0 assets) → M2 (4× grid + 5 mine types + ViviWorldGen macro layout + height source) → M3 (3D heightfield + multi-layer PBR terrain/water shaders) → M4 (tall forests, 5 mines, rocks, pier/ship, SimpleGrassTextured) → M5 (grounding, minimap, fog, camera, lighting) → M6 (automated & live D3D12 verification + 5 screenshots).
- **Status:** **COMPLETE & VERIFIED (`0.5.0`)** — all 6 phases (M1–M6) shipped and visually verified in live D3D12 (`docs/evidence/map_update_v1/`).

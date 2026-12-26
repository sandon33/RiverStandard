# 3D Asset Library — Taxonomy, Rules & Safety Policy

This reference is the single source of truth used by **Find Mode (A)**, **Sort & Ingest Mode (B)**, and **Audit & Catalog-Only Mode (C)**.

## 1. Canonical Top-Level Categories & Subdirectories

| Category | Subdirectories (Detail Tier / Subtype) | Typical Assets |
|---|---|---|
| `characters` | `low_poly`, `detailed_textured`, `isometric_2d`, `creatures_monsters` | Humanoids, heroes, NPCs, warriors, farmers, fantasy monsters |
| `animals` | `low_poly`, `detailed_textured` | Mammals, birds, fish, insects, farm & wild animals |
| `environments` | `low_poly`, `detailed_textured`, `isometric_2d` | Terrains, jungles, farms, ruins, tile maps, Unity/UE scenes |
| `buildings` | `detailed_textured`, `isometric_2d` | Houses, castles, barracks, taverns, temples, towers, bridges |
| `vegetation_nature` | `low_poly`, `detailed_textured` | Trees, bushes, grass packs, plants, rocks, stumps |
| `vehicles_boats` | `detailed_textured` | Boats, ships, carts, wagons |
| `weapons_tools_armor` | `weapons`, `tools`, `armor_clothing` | Swords, axes, pickaxes, fishing rods, armor, helmets, boots |
| `props` | `detailed_textured`, `hair_accessories` | Furniture, barrels, crates, chests, statues, siege props |
| `textures_materials` | `packs`, `standalone` | Seamless PBR sets, metal/stone/ground/bark/grass texture packs |
| `icons_ui` | `weapons_tools`, `armor_clothing`, `resources_items`, `buildings_structures`, `characters_units`, `skills_magic`, `ui_hud`, `atlases`, `svg_gui`, `misc` | UI icons, RTS atlases, SVG HUD elements, icon packs |
| `engine_packages` | `unreal`, `unity` | Complete Unreal `.uproject` folders, Unity `.unitypackage` |

## 2. Reserved System Folders (Do Not Treat as Assets)

- `_catalog/` — `assets_catalog.json`, `assets_catalog.csv`, `CATALOG.md`, `audit_report.md`, `move_plan.csv`, `move_log.jsonl`, `extraction_report.json`
- `_staging/` — temporary extraction area during Sort Mode
- `_review/` — `duplicates/`, `backups/`, `archive_originals/`, `unclassified/` (never auto-deleted!)
- `_inbox/` — drop zone for newly downloaded assets awaiting Sort Mode
- `.agents/` — agent skill files

## 3. Detail Tier Rules

- **`low_poly`**: explicit keywords (`low_poly`, `lowpoly`, `low-poly`, `_low`) OR low triangle count (`< 5,000` props/weapons, `< 15,000` characters/animals/environments) with minimal/small textures (`<= 512px` or flat colors).
- **`detailed_textured`**: PBR maps (`albedo`/`diffuse`/`basecolor`, `normal`, `roughness`, `metallic`, `ao`), explicit keywords (`high`, `realistic`, `enhanced`, `pbr`, `detailed`), or high-res textures (`>= 1024px`).
- **`isometric_2d`**: explicit keywords (`isometric`, `_iso`, `tiles`, `sprite`) or 2D top-down/isometric building/character art.
- **`creatures_monsters`**: non-humanoid or fantasy/sci-fi enemies, monsters, undead, demons, trolls, alien creatures.

## 4. Protected Bundles (Never Split!)

1. **Unreal Engine projects** containing `.uproject` (`Config/`, `Content/`, `*.uasset`, `*.umap`) — move the whole root folder as one unit.
2. **Model folders with `textures/` / `Textures/`** — keep texture folders right next to their `.blend`/`.glb`/`.fbx`/`.obj` model so relative texture paths never break.
3. **`.obj` + `.mtl` pairs** — always keep together.
4. **Companion multi-format bundles** (e.g., `Field(free)` `.abc/.blend/.dae/.fbx/.glb/.obj/.ply/.stl` + `Textures`).

## 5. Naming Rules

- Folder slugs: lowercase `snake_case`, no trailing spaces, strip browser duplicate suffixes like ` (1)`.
- Inside protected bundles or `.obj/.mtl` / Unreal projects, **preserve internal filenames** so engine/material references never break.
- Opaque icon names (e.g., `Gemini_Generated_Image_*.png`): visually inspect and rename to descriptive `snake_case` starting with `atlas_` (for sprite sheets) or `icon_` (for single icons).

## 6. Archive & Duplicate Safety Policy

- **Never delete any file automatically.**
- Exact SHA-256 duplicates → `_review/duplicates/` (in Sort Mode) or reported only (in Audit Mode).
- `.blend1` and `* - Copy.*` backups → `_review/backups/`.
- Original `.zip`/`.7z`/`.rar`/`.tar.*` archives after verified extraction → `_review/archive_originals/`.
- Always log every file move in `_catalog/move_log.jsonl` so operations can be undone with `scripts/undo_moves.py`.

## 7. Icon vs Texture Separation

- Files containing `_albedo`, `_diffuse`, `_basecolor`, `_normal`, `_norm`, `_roughness`, `_metallic`, `_ao`, `_spec`, `_bump`, `_height`, `_emission` or living inside a model's `textures/` folder are **model textures**, NOT UI icons.
- Icon packs, transparent square UI graphics, RTS icon atlases, and `.svg` GUI sheets go into `icons_ui/<subcategory>/`.

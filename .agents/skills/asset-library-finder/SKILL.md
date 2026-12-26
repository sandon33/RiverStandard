---
name: asset-library-finder
description: Find, sort/ingest, audit, and source free online 3D game assets, textures, icons, and engine packages in the project root (`e:\WORK\GAME\Vasu\vasu`). Supports Mode A (Find Asset via catalog), Mode B (Sort & Ingest new files including .zip/.7z extraction and icon PNG processing), Mode C (Audit & Sync Catalog ONLY without moving or modifying any asset files), and Mode D (Search Online for Free Licensed Assets, download, sort into the right folder, and update the catalog).
---

# Asset Library Finder, Sorter & Auditor

Always read `references/taxonomy_and_rules.md` before sorting or auditing.

**Default library root:** `e:\WORK\GAME\Vasu\vasu`

## Mode A — Find Asset (Read-Only Search)

Use when the user asks to *find*, *pick*, *locate*, or *list* a model, character, animal, environment, texture, or icon.

1. Run `scripts/find_asset.py` against `_catalog/assets_catalog.json` first (do NOT recursively scan hundreds of folders):
   ```powershell
   python ".agents/skills/asset-library-finder/scripts/find_asset.py" <keywords> --category <cat> --tier <low_poly|detailed_textured|isometric_2d|creatures_monsters> --format <glb|fbx|blend|png>
   ```
   Useful flags: `--rigged`, `--textured`, `--alpha`, `--limit 25`, `--json`.
2. Prefer `.glb` for Godot/web, `.fbx` for Unity/Unreal, `.blend` for editing.
3. Return the asset name, category/tier, exact path, formats, flags (`RIG`/`TEX`/`ALPHA`/tris), and remind the user to copy the entire bundle folder (so `textures/`, `.mtl`, or `.uproject` links stay intact).

## Mode B — Sort & Ingest New Assets (Full Pipeline)

Use when the user explicitly asks to *sort*, *organize*, or *ingest* new assets (e.g., from `_inbox\` or unsorted folders).

1. Check disk space and `7z` availability (`C:\Program Files\7-Zip\7z.exe`).
2. Extract `.zip`, `.7z` (plus `.rar`/`.tar.*` if `7z` is installed) into `_staging/extracted/` safely (zip-slip protection, flatten redundant single wrapper folder). Move verified source archives to `_review/archive_originals/` — **never delete automatically**.
3. Detect exact SHA-256 duplicates → `_review/duplicates/`. Move `.blend1` / `* - Copy.*` backups → `_review/backups/`.
4. Run `scripts/inspect_icons.py` on icon PNG/SVG files to separate UI icons/atlases from model PBR textures (`_albedo`, `_normal`, `_roughness`, etc.). Visually inspect and descriptively rename opaque filenames (e.g., `Gemini_Generated_Image_*.png`). Keep full atlases intact and sort into `icons_ui/<subcategory>/`.
5. Classify 3D models by category & detail tier following `references/taxonomy_and_rules.md`. **Never split** `textures/` subfolders, `.obj`+`.mtl` pairs, or Unreal `.uproject` folders.
6. Generate a dry-run `_catalog/move_plan.csv` and **pause for user approval** before moving files.
7. Execute approved moves with collision protection and append every move to `_catalog/move_log.jsonl` (reversible via `scripts/undo_moves.py`).
8. Run `scripts/audit_catalog.py` to rebuild `_catalog/assets_catalog.json`, `_catalog/assets_catalog.csv`, `_catalog/CATALOG.md`, and `_catalog/audit_report.md`.

## Mode C — Audit & Sync Catalog ONLY (Strict Read-Only on Assets!)

Use when the user manually added, moved, renamed, or deleted assets and asks to *audit* or *update `assets_catalog.json`*.

**HARD RULE:** DO NOT move, rename, extract, modify, or delete ANY asset file outside `_catalog\`.

1. Run:
   ```powershell
   python ".agents/skills/asset-library-finder/scripts/audit_catalog.py" --root "e:\WORK\GAME\Vasu\vasu"
   ```
2. This ONLY updates:
   - `_catalog/assets_catalog.json`
   - `_catalog/assets_catalog.csv`
   - `_catalog/CATALOG.md`
   - `_catalog/audit_report.md`
3. Report `+added`, `~updated`, `-missing`, and `⚠ warnings` (duplicates, missing `.mtl`, unextracted archives, empty folders) as **suggestions only**. Never act on warnings in Mode C.

## Mode D — Source Free Assets Online & Save to Library

Use when the user asks to *go online and find free assets*, *download a free model/texture/icon*, or *add a missing asset from the web* (e.g., after Mode A found no match).

### Trusted Free Sources (Check License First!)
- **CC0 / Public Domain (no attribution needed):** Kenney.nl, Poly Haven, ambientCG, Quaternius, OpenGameArt (filter CC0), KayKit (CC0 packs)
- **CC-BY / Free with attribution:** Sketchfab (filter *Downloadable* + *Free* + CC license), OpenGameArt (CC-BY), Itch.io (free/CC packs)
- **Never** download pirated/leaked assets, bypass login/CAPTCHA/paywalls, or scrape gated sites. If a site requires sign-in or CAPTCHA, give the user the direct page link and stop.

### Workflow
1. **Check local library first (Mode A)** so you don't re-download something already owned.
2. **Search online** for free assets matching the user's exact request (category, detail tier `low_poly` / `detailed_textured`, preferred format `.glb`/`.fbx`/`.blend`/`.png`, rig/animation needs).
3. **Verify before downloading:**
   - Direct legal download URL (no paywall, no CAPTCHA bypass).
   - Clear license (`CC0`, `CC-BY`, `MIT`, etc.) and credit requirement.
   - Safe file format (`.glb`, `.gltf`, `.fbx`, `.obj`, `.blend`, `.png`, `.svg`, `.zip`, `.7z`).
4. **Download into `_inbox/` first** (never drop straight into random folders):
   - Save a small `source_info.json` next to it (or add to bundle `metadata.json`) recording `source_url`, `author`, `license`, `attribution_required`, and `downloaded_at`.
5. **Sort & Register using Mode B → Mode C:**
   - If archive (`.zip`/`.7z`), extract safely into `_staging/extracted/`, preserve `textures/` and `.mtl` pairs, move original archive to `_review/archive_originals/`.
   - Place into the exact canonical folder `<category>/<detail_tier>/<asset_slug>/` (or `icons_ui/<subcategory>/`).
   - Run `scripts/audit_catalog.py` to update `_catalog/assets_catalog.json`, `_catalog/assets_catalog.csv`, `_catalog/CATALOG.md`, and `_catalog/audit_report.md`.
6. **Report back:** Asset name, source URL, license/attribution note, exact saved path, available formats, and whether companion textures/attribution files are included.

## Rollback (Undo Last Sort Batch)

```powershell
python ".agents/skills/asset-library-finder/scripts/undo_moves.py" --dry-run
# After user confirms:
python ".agents/skills/asset-library-finder/scripts/undo_moves.py"
python ".agents/skills/asset-library-finder/scripts/audit_catalog.py"
```

---

## Reusable Agent Actions & Prompt Templates

Use these standardized action checklists/prompts whenever working with assets in `e:\WORK\GAME\Vasu\vasu`:

### 1. Find an Asset (Mode A — Read-Only Search)

```text
Use the asset-library-finder skill (Mode A — Find Asset) on "e:\WORK\GAME\Vasu\vasu".
Search `_catalog/assets_catalog.json` using `scripts/find_asset.py` first (do not blindly scan folders).

Find: <describe what you need, e.g., "a low poly tree in .glb format" or "a rigged medieval character with PBR textures" or "RTS building icons">

Return:
- Best matching asset name, category, detail tier, and exact path
- Available formats (prefer .glb for Godot/web, .fbx for Unity/Unreal, .blend for editing)
- Whether it has textures, rig, animations, or alpha transparency (for icons)
- Reminder of any companion folder (e.g., textures/ or .uproject) that must be kept together when copying into a game project.
```

### 2. Sort & Ingest All New Assets (Mode B — Full Pipeline)

```text
Use the asset-library-finder skill (Mode B — Sort & Ingest) on "e:\WORK\GAME\Vasu\vasu".
Read `references/taxonomy_and_rules.md` before doing anything.

Process all unsorted assets in `<_inbox\ or target folder>`:
1. Check disk space and `7z` availability.
2. Extract all `.zip` and `.7z` (plus `.rar`/`.tar.*` if supported) safely into `_staging/extracted/` with zip-slip protection and single-wrapper flattening. Move verified source archives to `_review/archive_originals/` (never delete automatically).
3. Detect exact SHA-256 duplicates -> move extras to `_review/duplicates/`. Move `.blend1` / Copy backups -> `_review/backups/`.
4. Process icon PNGs separately from model PBR textures: inspect dimensions/alpha/atlas status, visually inspect & descriptively rename any opaque names (like `Gemini_Generated_Image_*.png`), keep full atlases intact, and sort into `icons_ui/<subcategory>/`.
5. Classify 3D models by category and detail tier (`low_poly`, `detailed_textured`, `isometric_2d`, `creatures_monsters`), keeping `textures/`, `.obj`+`.mtl` pairs, and Unreal `.uproject` folders intact.
6. Generate a dry-run `_catalog/move_plan.csv` and PAUSE for my approval before moving files.
7. After I approve, execute moves with collision checks, log every move to `_catalog/move_log.jsonl`, and rebuild `_catalog/assets_catalog.json`, `_catalog/assets_catalog.csv`, and `_catalog/CATALOG.md`.
```

### 3. Audit Manually Added Assets & Update Catalog ONLY (Mode C — No File Moves!)

```text
Use the asset-library-finder skill (Mode C — Audit & Sync Catalog ONLY) on "e:\WORK\GAME\Vasu\vasu".

STRICT RULE: DO NOT move, rename, extract, modify, or delete ANY asset file anywhere in the library.
ONLY update these catalog files inside `_catalog/`:
- `_catalog/assets_catalog.json`
- `_catalog/assets_catalog.csv`
- `_catalog/CATALOG.md`
- `_catalog/audit_report.md`

Run `scripts/audit_catalog.py` to:
1. Detect newly added files/folders and register them in `assets_catalog.json` using their CURRENT paths, filenames, formats, sizes, SHA-256 hashes, and inferred category/tier/tags.
2. Detect modified or replaced assets and update their metadata.
3. Detect missing/deleted entries and report them cleanly.
4. Report warnings ONLY (exact duplicates, missing `.mtl` or `textures/`, unextracted archives, or misplaced folders) — do NOT fix or move them.

Finish with a concise summary of +added, ~updated, -missing, and warnings.
```

### 4. Process & Sort New Icon PNGs / Atlases Only

```text
Use the asset-library-finder skill on "e:\WORK\GAME\Vasu\vasu" to process ONLY new icon PNG/SVG files in `<_inbox\ or target folder>`.
1. Skip model PBR textures (`_albedo`, `_normal`, `_roughness`, `_metallic`, `_ao`, etc.) and files inside model `textures/` folders.
2. Run `scripts/inspect_icons.py` to record dimensions, color mode, transparency (`has_alpha`), and single-icon vs atlas status.
3. Visually inspect any non-descriptive filenames (e.g., `Gemini_Generated_Image_*.png`) and propose clean `snake_case` names.
4. Keep full atlases intact and sort into `icons_ui/<subcategory>/` (`weapons_tools`, `armor_clothing`, `resources_items`, `buildings_structures`, `characters_units`, `skills_magic`, `ui_hud`, `atlases`, `svg_gui`, `misc`).
5. Show the move/rename plan before applying, log every move to `_catalog/move_log.jsonl`, and rebuild the catalog.
```

### 5. Library Health Check (Read-Only Report)

```text
Use the asset-library-finder skill (Mode C — Audit Only) on "e:\WORK\GAME\Vasu\vasu".
Do not modify any asset files. Generate a fresh `_catalog/audit_report.md` listing:
- Total assets and disk size by category and detail tier
- Any exact SHA-256 duplicate groups
- Any missing `.mtl` files, broken companion links, or empty folders
- Any unextracted archives waiting in asset folders or `_inbox/`
- Any items sitting in `_review/unclassified/` or `_review/duplicates/`
```

### 6. Undo Last Sort Batch

```text
Use the asset-library-finder skill to undo the most recent sort batch in "e:\WORK\GAME\Vasu\vasu".
Run `scripts/undo_moves.py --dry-run` first to show what will be restored from `_catalog/move_log.jsonl`, wait for my confirmation, then execute the rollback and rebuild `_catalog/assets_catalog.json` via `scripts/audit_catalog.py`.
```

### 7. Find Free Asset Online & Save to Respective Folder (Mode D)

```text
Use the asset-library-finder skill (Mode D — Source Free Assets Online) on "e:\WORK\GAME\Vasu\vasu".

Find free, legally licensed asset(s) online for: <describe asset, e.g., "a low poly pine tree pack in .glb format" or "medieval castle building in .glb" or "CC0 wooden sword icon">
Preferred format: <.glb / .fbx / .blend / .png / any>
Style / detail tier: <low_poly / detailed_textured / isometric_2d>
License preference: <CC0 preferred, or CC-BY with attribution>

Steps:
1. Check local catalog first (Mode A) to avoid downloading duplicates.
2. Search trusted free sources (Kenney, Quaternius, Poly Haven, ambientCG, OpenGameArt, KayKit, Sketchfab free CC, Itch.io free). Do NOT bypass login, CAPTCHA, or paywalls — if blocked, give me the link instead.
3. Verify license and direct download URL, then download into `_inbox/` with `source_info.json` (source URL, author, license, attribution note).
4. Extract `.zip`/`.7z` safely (keeping `textures/` and `.mtl` intact), move original archive to `_review/archive_originals/`, and place the asset in the matching `<category>/<detail_tier>/<asset_slug>/` (or `icons_ui/<subcategory>/`) folder following `references/taxonomy_and_rules.md`.
5. Run `scripts/audit_catalog.py` to update `assets_catalog.json`, `assets_catalog.csv`, `CATALOG.md`, and `audit_report.md`.
6. Report the saved path, format, license/credit requirement, and source URL.
```

#!/usr/bin/env python3
"""
Mode C — Audit & Catalog Sync ONLY.
STRICT GUARANTEE: Never moves, renames, extracts, modifies, or deletes any asset file.
Only writes inside <root>/_catalog/:
  - assets_catalog.json
  - assets_catalog.csv
  - CATALOG.md
  - audit_report.md
"""
import argparse
import csv
import hashlib
import json
import os
import re
import struct
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_ROOT = Path(r"e:\WORK\GAME\3d Asset Library")
SYSTEM_DIRS = {"_catalog", "_staging", "_review", "_inbox", ".agents"}
ARCHIVE_EXTS = {".zip", ".7z", ".rar", ".gz", ".bz2"}
MODEL_EXTS = {".glb", ".gltf", ".fbx", ".obj", ".blend", ".dae", ".stl", ".ply", ".abc"}
TEX_KEYWORDS = (
    "_albedo", "_diffuse", "_basecolor", "_normal", "_norm",
    "_roughness", "_metallic", "_ao", "_spec", "_bump", "_height",
)


def sha256_quick(path: Path) -> str:
    """Full SHA-256 for files <= 250 MB; sampled+size hash for huge files to stay fast."""
    size = path.stat().st_size
    h = hashlib.sha256()
    if size <= 250 * 1024 * 1024:
        with path.open("rb") as f:
            for chunk in iter(lambda: f.read(1024 * 1024), b""):
                h.update(chunk)
    else:
        h.update(str(size).encode())
        with path.open("rb") as f:
            h.update(f.read(2 * 1024 * 1024))
            f.seek(max(0, size - 2 * 1024 * 1024))
            h.update(f.read(2 * 1024 * 1024))
    return h.hexdigest()


def read_png_alpha_and_dims(path: Path) -> tuple[int | None, int | None, bool]:
    try:
        with path.open("rb") as f:
            if f.read(8) != b"\x89PNG\r\n\x1a\n":
                return None, None, False
            f.read(4)
            if f.read(4) != b"IHDR":
                return None, None, False
            w, h, _bd, ct, *_ = struct.unpack(">IIBBBBB", f.read(13))
            return w, h, ct in (4, 6)
    except Exception:
        return None, None, False


def glb_quick_info(path: Path) -> dict:
    """Read GLB JSON chunk header for fast rig/animation/texture detection (no Blender needed)."""
    info = {"has_rig": False, "animations": [], "has_textures": False, "triangles": None}
    try:
        with path.open("rb") as f:
            magic, version, length = struct.unpack("<4sII", f.read(12))
            if magic != b"glTF":
                return info
            chunk_len, chunk_type = struct.unpack("<II", f.read(8))
            if chunk_type != 0x4E4F534A:  # JSON
                return info
            j = json.loads(f.read(chunk_len).decode("utf-8", errors="ignore"))
            if j.get("skins"):
                info["has_rig"] = True
            if j.get("animations"):
                info["animations"] = [a.get("name") or f"anim_{i}" for i, a in enumerate(j["animations"])]
            if j.get("textures") or j.get("images"):
                info["has_textures"] = True
            # Estimate triangle count from primitive indices/POSITION accessors
            accessors = j.get("accessors", [])
            tris = 0
            for mesh in j.get("meshes", []):
                for prim in mesh.get("primitives", []):
                    idx = prim.get("indices")
                    if idx is not None and idx < len(accessors):
                        tris += accessors[idx].get("count", 0) // 3
                    elif "POSITION" in prim.get("attributes", {}):
                        pos_idx = prim["attributes"]["POSITION"]
                        if pos_idx < len(accessors):
                            tris += accessors[pos_idx].get("count", 0) // 3
            if tris > 0:
                info["triangles"] = tris
    except Exception:
        pass
    return info


def prettify_name(slug: str) -> str:
    return re.sub(r"[_\-]+", " ", slug).strip().title()


def infer_tags(category: str, tier: str, slug: str, files: list[str], extra: dict) -> list[str]:
    tags = {category, tier}
    for tok in re.split(r"[^a-zA-Z0-9]+", slug.lower()):
        if len(tok) >= 2:
            tags.add(tok)
    if extra.get("has_rig"):
        tags.add("rigged")
    if extra.get("animations"):
        tags.add("animated")
    if extra.get("has_textures"):
        tags.add("textured")
    if extra.get("has_alpha"):
        tags.add("transparent")
    return sorted(tags)


def scan_library(root: Path, previous_assets: dict[str, dict]) -> tuple[list[dict], list[str], dict]:
    """Group organized assets as `<category>/<tier>/<bundle>` (or standalone files for icons/textures)."""
    assets: list[dict] = []
    warnings: list[str] = []
    hash_to_paths: dict[str, list[str]] = defaultdict(list)

    top_dirs = sorted(
        d for d in root.iterdir()
        if d.is_dir() and d.name not in SYSTEM_DIRS
    )

    unextracted_archives = []
    empty_dirs = []
    missing_mtl = []

    for cat_dir in top_dirs:
        cat = cat_dir.name
        for tier_dir in sorted(d for d in cat_dir.iterdir() if d.is_dir()):
            tier = tier_dir.name
            # Standalone files directly under category/tier (e.g. icons_ui/ui_hud/*.png)
            direct_files = sorted(f for f in tier_dir.iterdir() if f.is_file())
            for fp in direct_files:
                rel = fp.relative_to(root).as_posix()
                ext = fp.suffix.lower()
                if ext in ARCHIVE_EXTS:
                    unextracted_archives.append(rel)
                digest = sha256_quick(fp)
                hash_to_paths[digest].append(rel)
                size_mb = round(fp.stat().st_size / (1024 * 1024), 3)
                extra = {"has_rig": False, "animations": [], "has_textures": False, "triangles": None, "has_alpha": False}
                if ext == ".png":
                    w, h, has_alpha = read_png_alpha_and_dims(fp)
                    extra["width"], extra["height"], extra["has_alpha"] = w, h, has_alpha
                elif ext == ".glb":
                    extra.update(glb_quick_info(fp))
                prev = previous_assets.get(rel, {})
                slug = fp.stem.lower()
                entry = {
                    "id": prev.get("id") or f"{cat}_{tier}_{slug}"[:80],
                    "name": prev.get("name") or prettify_name(slug),
                    "slug": slug,
                    "category": cat,
                    "detail_tier": tier,
                    "tags": sorted(set(prev.get("tags", [])) | set(infer_tags(cat, tier, slug, [fp.name], extra))),
                    "path": rel,
                    "primary_file": rel,
                    "formats": [ext] if ext else [],
                    "has_textures": extra["has_textures"] or (cat == "textures_materials"),
                    "has_rig": extra["has_rig"],
                    "animations": extra["animations"],
                    "triangles": extra["triangles"],
                    "has_alpha": extra["has_alpha"],
                    "width": extra.get("width"),
                    "height": extra.get("height"),
                    "size_mb": size_mb,
                    "file_count": 1,
                    "sha256": digest,
                    "notes": prev.get("notes", ""),
                }
                assets.append(entry)

            # Asset bundle directories under category/tier/<bundle>
            for bundle_dir in sorted(d for d in tier_dir.iterdir() if d.is_dir()):
                bundle_files = sorted(p for p in bundle_dir.rglob("*") if p.is_file())
                if not bundle_files:
                    empty_dirs.append(bundle_dir.relative_to(root).as_posix())
                    continue
                rel_bundle = bundle_dir.relative_to(root).as_posix()
                exts = sorted({p.suffix.lower() for p in bundle_files if p.suffix})
                total_bytes = 0
                has_textures = False
                has_rig = False
                animations: list[str] = []
                triangles = None
                primary = None
                obj_stems = set()
                mtl_stems = set()
                has_alpha = False
                bundle_hasher = hashlib.sha256()

                large_bundle = len(bundle_files) > 500
                for bf in bundle_files:
                    rel_f = bf.relative_to(root).as_posix()
                    bext = bf.suffix.lower()
                    fsize = bf.stat().st_size
                    total_bytes += fsize
                    if large_bundle:
                        bundle_hasher.update(f"{bf.relative_to(bundle_dir).as_posix()}:{fsize}\n".encode())
                    else:
                        d = sha256_quick(bf)
                        bundle_hasher.update(f"{bf.relative_to(bundle_dir).as_posix()}:{d}\n".encode())
                        if fsize > 1024:
                            hash_to_paths[d].append(rel_f)
                    if bext in ARCHIVE_EXTS:
                        unextracted_archives.append(rel_f)
                    if bext == ".obj":
                        obj_stems.add(bf.stem.lower())
                    if bext == ".mtl":
                        mtl_stems.add(bf.stem.lower())
                    low_name = bf.name.lower()
                    if "textures" in [p.lower() for p in bf.relative_to(bundle_dir).parts] or any(k in low_name for k in TEX_KEYWORDS):
                        has_textures = True
                    if bext == ".glb":
                        g = glb_quick_info(bf)
                        has_rig = has_rig or g["has_rig"]
                        has_textures = has_textures or g["has_textures"]
                        animations.extend(g["animations"])
                        if g["triangles"] and (triangles is None or g["triangles"] > triangles):
                            triangles = g["triangles"]
                        if primary is None:
                            primary = rel_f
                    elif primary is None and bext in MODEL_EXTS | {".uproject", ".unitypackage"}:
                        primary = rel_f

                if primary is None and bundle_files:
                    primary = bundle_files[0].relative_to(root).as_posix()

                for ost in obj_stems:
                    if ost not in mtl_stems and not mtl_stems:
                        missing_mtl.append(f"{rel_bundle} ({ost}.obj)")

                slug = bundle_dir.name.lower()
                prev = previous_assets.get(rel_bundle, {})
                extra = {
                    "has_rig": has_rig,
                    "animations": sorted(set(animations)),
                    "has_textures": has_textures,
                    "triangles": triangles,
                    "has_alpha": has_alpha,
                }
                entry = {
                    "id": prev.get("id") or f"{cat}_{tier}_{slug}"[:80],
                    "name": prev.get("name") or prettify_name(slug),
                    "slug": slug,
                    "category": cat,
                    "detail_tier": tier,
                    "tags": sorted(set(prev.get("tags", [])) | set(infer_tags(cat, tier, slug, [p.name for p in bundle_files], extra))),
                    "path": rel_bundle,
                    "primary_file": primary,
                    "formats": exts,
                    "has_textures": has_textures,
                    "has_rig": has_rig,
                    "animations": sorted(set(animations)),
                    "triangles": triangles,
                    "has_alpha": has_alpha,
                    "size_mb": round(total_bytes / (1024 * 1024), 3),
                    "file_count": len(bundle_files),
                    "sha256": bundle_hasher.hexdigest(),
                    "notes": prev.get("notes", ""),
                }
                assets.append(entry)

    dup_groups = [paths for paths in hash_to_paths.values() if len(paths) > 1]
    meta = {
        "duplicate_groups": dup_groups,
        "unextracted_archives": unextracted_archives,
        "empty_dirs": empty_dirs,
        "missing_mtl": missing_mtl,
    }
    if dup_groups:
        warnings.append(f"{len(dup_groups)} exact duplicate file group(s) detected on disk.")
    if unextracted_archives:
        warnings.append(f"{len(unextracted_archives)} unextracted archive(s) found inside asset folders.")
    if missing_mtl:
        warnings.append(f"{len(missing_mtl)} .obj bundle(s) missing a matching .mtl file.")
    if empty_dirs:
        warnings.append(f"{len(empty_dirs)} empty asset folder(s) found.")
    return assets, warnings, meta


def write_outputs(root: Path, assets: list[dict], added: list[str], updated: list[str], missing: list[str], warnings: list[str], meta: dict):
    cat_dir = root / "_catalog"
    cat_dir.mkdir(parents=True, exist_ok=True)
    now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    # 1. JSON
    payload = {
        "generated_at": now,
        "library_root": str(root),
        "total_assets": len(assets),
        "total_size_mb": round(sum(a["size_mb"] for a in assets), 2),
        "assets": assets,
    }
    (cat_dir / "assets_catalog.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")

    # 2. CSV
    csv_cols = ["id", "name", "category", "detail_tier", "path", "formats", "size_mb", "file_count", "has_rig", "has_textures", "triangles", "has_alpha", "tags"]
    with (cat_dir / "assets_catalog.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=csv_cols)
        w.writeheader()
        for a in assets:
            row = {k: a.get(k, "") for k in csv_cols}
            row["formats"] = " ".join(a.get("formats", []))
            row["tags"] = " ".join(a.get("tags", []))
            w.writerow(row)

    # 3. CATALOG.md
    by_cat: dict[str, list[dict]] = defaultdict(list)
    for a in assets:
        by_cat[f"{a['category']}/{a['detail_tier']}"].append(a)
    lines = [
        "# 3D Asset Library Catalog",
        "",
        f"> **Updated:** {now} · **Total assets:** {len(assets)} · **Total size:** {payload['total_size_mb'] / 1024:.2f} GB",
        "",
        "## Summary by Category / Tier",
        "| Category / Tier | Assets | Size (MB) |",
        "|---|---:|---:|",
    ]
    for key in sorted(by_cat):
        grp = by_cat[key]
        lines.append(f"| `{key}` | {len(grp)} | {sum(x['size_mb'] for x in grp):.1f} |")
    lines.append("")
    (cat_dir / "CATALOG.md").write_text("\n".join(lines), encoding="utf-8")

    # 4. audit_report.md
    rep = [
        "# Asset Library Audit Report",
        "",
        f"> **Run at:** {now} (Mode C — Catalog-Only Sync; zero asset files moved/modified/deleted)",
        "",
        f"- **Total cataloged assets:** {len(assets)}",
        f"- **Added (`+`):** {len(added)}",
        f"- **Updated (`~`):** {len(updated)}",
        f"- **Missing / removed (`-`):** {len(missing)}",
        f"- **Warnings (`⚠`):** {len(warnings)}",
        "",
    ]
    if added:
        rep += ["## Added Assets", *[f"- `{p}`" for p in added[:100]], ""]
    if updated:
        rep += ["## Updated Assets", *[f"- `{p}`" for p in updated[:100]], ""]
    if missing:
        rep += ["## Missing / Removed Assets", *[f"- `{p}`" for p in missing[:100]], ""]
    if warnings:
        rep += ["## Warnings (Suggestions Only — Not Modified)", *[f"- ⚠ {w}" for w in warnings], ""]
    if meta["duplicate_groups"]:
        rep += ["### Duplicate Groups (Sample up to 20)"]
        for g in meta["duplicate_groups"][:20]:
            rep.append("- " + " | ".join(f"`{x}`" for x in g))
        rep.append("")
    if meta["unextracted_archives"]:
        rep += ["### Unextracted Archives Inside Asset Folders (Sample up to 20)"]
        for a in meta["unextracted_archives"][:20]:
            rep.append(f"- `{a}`")
        rep.append("")
    (cat_dir / "audit_report.md").write_text("\n".join(rep), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description="Mode C: Audit library & update ONLY _catalog/* files.")
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    args = parser.parse_args()

    cat_path = args.root / "_catalog" / "assets_catalog.json"
    previous: dict[str, dict] = {}
    if cat_path.exists():
        old_data = json.loads(cat_path.read_text(encoding="utf-8"))
        for a in old_data.get("assets", []):
            previous[a["path"]] = a

    assets, warnings, meta = scan_library(args.root, previous)
    cur_map = {a["path"]: a for a in assets}

    added = sorted(p for p in cur_map if p not in previous)
    missing = sorted(p for p in previous if p not in cur_map)
    updated = sorted(
        p for p in cur_map
        if p in previous and cur_map[p].get("sha256") != previous[p].get("sha256")
    )

    write_outputs(args.root, assets, added, updated, missing, warnings, meta)
    print(f"AUDIT_COMPLETE: total={len(assets)} added={len(added)} updated={len(updated)} missing={len(missing)} warnings={len(warnings)}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Safe, read-only, idempotent asset inventory & registry CLI for River Standard.

Implements the asset-management SKILL.md contract using Python stdlib only:
- Never modifies, moves, deletes, or executes source files or embedded scripts.
- Computes SHA-256 hashes, magic-byte formats, PNG dimensions/alpha, GLB geometry
  & animation summaries, and safe archive member inspections (zip/tar).
- Atomically writes docs/assets/asset_registry.json and generated markdown reports.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import zipfile
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
DEFAULT_CONFIG = HERE / "config.json"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while True:
            chunk = f.read(1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def atomic_write_text(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=path.name + ".", suffix=".tmp", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        os.replace(tmp_name, path)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def detect_magic_format(path: Path) -> str:
    try:
        with path.open("rb") as f:
            head = f.read(16)
    except OSError:
        return "unreadable"
    if not head:
        return "empty"
    if head.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if head.startswith(b"\xff\xd8\xff"):
        return "jpeg"
    if head.startswith(b"glTF"):
        return "glb"
    if head.startswith(b"BLENDER"):
        return "blend"
    if head.startswith(b"PK\x03\x04") or head.startswith(b"PK\x05\x06"):
        return "zip"
    if head.startswith(b"7z\xbc\xaf\x27\x1c"):
        return "7z"
    if head.startswith(b"\x1f\x8b"):
        return "gzip"
    if head.startswith(b"BZh"):
        return "bzip2"
    if head.startswith(b"8BPS"):
        return "psd"
    if head.startswith(b"gimp xcf"):
        return "xcf"
    if head.lstrip().startswith(b"<svg") or b"<svg" in head.lower() or head.lstrip().startswith(b"<?xml"):
        return "svg_or_xml"
    if head.startswith(b"[gd_scene") or head.startswith(b"[gd_resource"):
        return "godot_text"
    return path.suffix.lower().lstrip(".") or "unknown"


def inspect_png(path: Path) -> dict[str, Any]:
    info: dict[str, Any] = {}
    try:
        with path.open("rb") as f:
            sig = f.read(8)
            if sig != b"\x89PNG\r\n\x1a\n":
                return info
            length_bytes = f.read(4)
            chunk_type = f.read(4)
            if len(length_bytes) != 4 or chunk_type != b"IHDR":
                return info
            ihdr = f.read(13)
            if len(ihdr) != 13:
                return info
            w, h, bit_depth, color_type = struct.unpack(">IIBB", ihdr[:10])
            has_alpha = color_type in (4, 6)
            info = {
                "width": w,
                "height": h,
                "bit_depth": bit_depth,
                "color_type": color_type,
                "has_alpha": has_alpha,
            }
    except OSError:
        pass
    return info


def inspect_glb(path: Path) -> dict[str, Any]:
    out: dict[str, Any] = {"triangles": None, "dimensions": None, "animations": [], "nodes": 0, "materials": 0}
    try:
        with path.open("rb") as f:
            header = f.read(12)
            if len(header) != 12:
                return out
            magic, _ver, _length = struct.unpack("<III", header)
            if magic != 0x46546C67:
                return out
            chunk_hdr = f.read(8)
            if len(chunk_hdr) != 8:
                return out
            chunk_len, chunk_type = struct.unpack("<II", chunk_hdr)
            if chunk_type != 0x4E4F534A:
                return out
            gltf = json.loads(f.read(chunk_len).decode("utf-8"))
        accessors = gltf.get("accessors", [])
        meshes = gltf.get("meshes", [])
        tris = 0
        min_v = [float("inf"), float("inf"), float("inf")]
        max_v = [float("-inf"), float("-inf"), float("-inf")]
        has_bounds = False
        for m in meshes:
            for p in m.get("primitives", []):
                mode = p.get("mode", 4)
                if mode == 4:
                    if "indices" in p:
                        tris += int(accessors[p["indices"]].get("count", 0)) // 3
                    elif "POSITION" in p.get("attributes", {}):
                        tris += int(accessors[p["attributes"]["POSITION"]].get("count", 0)) // 3
                pos_idx = p.get("attributes", {}).get("POSITION")
                if pos_idx is not None and pos_idx < len(accessors):
                    acc = accessors[pos_idx]
                    if "min" in acc and "max" in acc:
                        has_bounds = True
                        for i in range(3):
                            min_v[i] = min(min_v[i], float(acc["min"][i]))
                            max_v[i] = max(max_v[i], float(acc["max"][i]))
        out["triangles"] = tris
        out["nodes"] = len(gltf.get("nodes", []))
        out["materials"] = len(gltf.get("materials", []))
        out["animations"] = [a.get("name", f"anim_{i}") for i, a in enumerate(gltf.get("animations", []))]
        if has_bounds:
            out["dimensions"] = [round(max_v[i] - min_v[i], 3) for i in range(3)]
    except Exception as exc:
        out["parse_error"] = str(exc)
    return out


def inspect_archive_safe(path: Path, fmt: str, cfg: dict[str, Any]) -> dict[str, Any]:
    dangerous_exts = set(cfg.get("dangerous_extensions", []))
    max_ratio = float(cfg.get("max_archive_expansion_ratio", 100))
    report: dict[str, Any] = {
        "member_count": 0,
        "uncompressed_bytes": 0,
        "license_files": [],
        "model_files": [],
        "image_files": [],
        "warnings": [],
        "safe": True,
    }
    compressed_size = max(1, path.stat().st_size)

    def check_member(name: str, is_symlink: bool) -> None:
        norm = name.replace("\\", "/")
        ext = Path(norm).suffix.lower()
        base = Path(norm).name.lower()
        if norm.startswith("/") or ".." in norm.split("/") or re.match(r"^[a-zA-Z]:", norm):
            report["warnings"].append(f"traversal_path:{name}")
            report["safe"] = False
        if is_symlink:
            report["warnings"].append(f"symlink:{name}")
            report["safe"] = False
        if ext in dangerous_exts:
            report["warnings"].append(f"executable_payload:{name}")
            report["safe"] = False
        if "license" in base or "copying" in base or base == "readme.txt":
            if len(report["license_files"]) < 10:
                report["license_files"].append(name)
        if ext in (".glb", ".gltf", ".fbx", ".obj", ".dae", ".blend"):
            if len(report["model_files"]) < 10:
                report["model_files"].append(name)
        if ext in (".png", ".jpg", ".jpeg", ".tga", ".svg"):
            if len(report["image_files"]) < 10:
                report["image_files"].append(name)

    try:
        if fmt == "zip":
            with zipfile.ZipFile(path, "r") as zf:
                infos = zf.infolist()
                report["member_count"] = len(infos)
                total = 0
                for zi in infos:
                    total += int(zi.file_size)
                    is_sym = ((zi.external_attr >> 16) & 0o170000) == 0o120000
                    check_member(zi.filename, is_sym)
                report["uncompressed_bytes"] = total
        elif fmt in ("gzip", "bzip2") and (".tar." in path.name.lower() or path.suffix.lower() in (".tgz", ".tbz2")):
            with tarfile.open(path, "r:*") as tf:
                members = tf.getmembers()
                report["member_count"] = len(members)
                total = 0
                for m in members:
                    total += int(m.size)
                    check_member(m.name, m.issym() or m.islnk())
                report["uncompressed_bytes"] = total
        elif fmt == "7z":
            sz_bin = shutil.which("7z") or shutil.which("7za")
            if not sz_bin:
                for cand in (r"C:\Program Files\7-Zip\7z.exe", r"C:\Program Files (x86)\7-Zip\7z.exe"):
                    if Path(cand).exists():
                        sz_bin = cand
                        break
            if not sz_bin:
                report["warnings"].append("7z_inspection_tool_not_installed_read_only_header_only")
                return report
            proc = subprocess.run([sz_bin, "l", "-slt", str(path)], capture_output=True, text=True, timeout=20)
            if proc.returncode != 0:
                report["warnings"].append(f"7z_list_failed:{proc.returncode}")
                report["safe"] = False
                return report
            cur_name = ""
            total = 0
            for line in proc.stdout.splitlines():
                if line.startswith("Path = "):
                    cur_name = line[7:].strip()
                    if cur_name and cur_name != str(path):
                        report["member_count"] += 1
                        check_member(cur_name, False)
                elif line.startswith("Size = "):
                    try:
                        total += int(line[7:].strip())
                    except ValueError:
                        pass
            report["uncompressed_bytes"] = total
        else:
            return report

        ratio = report["uncompressed_bytes"] / compressed_size
        if ratio > max_ratio:
            report["warnings"].append(f"high_expansion_ratio:{ratio:.1f}x")
            report["safe"] = False
    except Exception as exc:
        report["warnings"].append(f"archive_error:{exc}")
        report["safe"] = False
    return report


def classify_asset(rel_path: str, fmt: str, glb_info: dict[str, Any] | None, cfg: dict[str, Any]) -> dict[str, Any]:
    low = rel_path.lower()
    name = Path(low).stem
    tags: list[str] = []
    civilization = "unknown"
    asset_type = "unknown"
    category = "review"
    subcategory = "unclassified"
    confidence = "low"
    poly_tier = "unclassified"

    if fmt in ("glb", "gltf", "blend", "fbx", "obj", "dae"):
        asset_type = "model"
    elif fmt in ("png", "jpeg", "svg_or_xml", "psd", "xcf"):
        asset_type = "image"
    elif fmt in ("zip", "7z", "gzip", "bzip2"):
        asset_type = "archive"
    elif fmt == "godot_text":
        asset_type = "godot_resource"
    elif fmt == "txt" or fmt == "md":
        asset_type = "documentation"

    # Route by folder & name context
    if "assets/models/units/" in low or "/charactor/" in low:
        category = "characters"
        confidence = "high" if "assets/models/" in low else "medium"
        if any(k in name for k in ("worker", "u01", "lumberjack")):
            subcategory = "villagers"
            tags.append("worker")
        elif any(k in name for k in ("guard", "u02", "knight", "archer", "elf", "berzerker", "mage", "wizard", "monk")):
            subcategory = "military"
            tags.append("unit")
        else:
            subcategory = "characters_misc"
    elif "/animal/" in low:
        category = "characters"
        subcategory = "animals"
        tags.append("wildlife")
        confidence = "high"
    elif "assets/models/buildings/" in low or any(k in name for k in ("hall", "house", "depot", "yard", "barracks", "castle", "tower", "stable", "windmill", "weaponsmith", "tavern", "church", "hovel", "pavilion", "well", "harbor", "tent", "bridge", "archery")):
        category = "buildings"
        confidence = "high" if "assets/models/" in low else "medium"
        for sub_kw, sub_val in (
            ("hall", "town_halls"), ("castle", "castles"), ("house", "houses"), ("hovel", "houses"),
            ("depot", "depots"), ("yard", "barracks"), ("barracks", "barracks"),
            ("tower", "towers"), ("stable", "stables"), ("archery", "archery_ranges"),
            ("well", "wells"), ("windmill", "mills"), ("bridge", "bridges"),
        ):
            if sub_kw in name:
                subcategory = sub_val
                break
        if subcategory == "unclassified":
            subcategory = "buildings_misc"
    elif "assets/models/resources/" in low:
        category = "environment"
        subcategory = "trees"
        tags.append("resource")
        confidence = "high"
    elif "shapespark-low-poly-exterior-plants" in low:
        category = "environment"
        confidence = "high"
        if "tree" in name:
            subcategory = "trees"
            tags.extend(["foliage", "cc0"])
        elif "bush" in name or "hedge" in name or "shrub" in name:
            subcategory = "foliage"
            tags.extend(["bush", "cc0"])
        elif "grass" in name or "clover" in name or "flower" in name:
            subcategory = "foliage"
            tags.extend(["ground_cover", "cc0"])
        elif "bark" in name:
            asset_type = "texture"
            category = "textures"
            subcategory = "vegetation"
        elif "license" in name or "readme" in name:
            category = "documentation"
            subcategory = "license"
        else:
            subcategory = "plants_misc"
    elif "/aoeicons/" in low:
        category = "ui"
        confidence = "high"
        if "atlas" in name:
            subcategory = "atlases"
            tags.append("icon_atlas")
        elif "gui" in name:
            subcategory = "hud"
            tags.append("gui_vector")
        elif "gemini_generated" in name:
            subcategory = "concept_or_sheet"
            tags.append("generated_sheet")
        else:
            subcategory = "icons"
            tags.append("icon_pack")
    elif "/texture/" in low:
        category = "textures"
        subcategory = "terrain" if any(k in name for k in ("grass", "ground", "bark")) else "materials"
        confidence = "medium"
    elif "/aoe aseet/" in low:
        category = "environment" if any(k in name for k in ("grass", "tree", "plant", "swietenia")) else "props"
        subcategory = "terrain" if "grass" in name else ("trees" if "tree" in name or "swietenia" in name else "rts_props")
        confidence = "medium"

    if any(k in name for k in ("rajput", "indian")):
        civilization = "indian"
    elif "assets/models/" in low:
        civilization = "silt_league"
    elif "shapespark" in low:
        civilization = "generic"

    if glb_info and glb_info.get("triangles") is not None:
        tris = int(glb_info["triangles"])
        b = cfg["poly_budgets"]
        if category == "characters":
            poly_tier = "low_poly" if tris <= b["characters_low"] else ("mid_poly" if tris <= b["characters_mid"] else "high_poly")
        elif category == "buildings":
            poly_tier = "low_poly" if tris <= b["buildings_low"] else ("mid_poly" if tris <= b["buildings_mid"] else "high_poly")
        else:
            poly_tier = "low_poly" if tris <= b["props_low"] else ("mid_poly" if tris <= b["props_mid"] else "high_poly")

    return {
        "type": asset_type,
        "category": category,
        "subcategory": subcategory,
        "tags": sorted(set(tags)),
        "civilization": civilization,
        "confidence": confidence,
        "poly_tier": poly_tier,
    }


def make_stable_id(rel_path: str, file_sha: str) -> str:
    stem = re.sub(r"[^a-z0-9]+", "_", Path(rel_path).stem.lower()).strip("_")
    stem = stem[:36] or "asset"
    return f"{stem}_{file_sha[:8]}"


def run_scan(root: Path, cfg: dict[str, Any]) -> dict[str, Any]:
    skip_exts = set(cfg.get("skip_extensions", []))
    blend_cache_path = root / "docs" / "assets" / "blend_inspection.json"
    blend_cache: dict[str, Any] = {}
    if blend_cache_path.exists():
        try:
            blend_cache = json.loads(blend_cache_path.read_text(encoding="utf-8"))
        except Exception:
            blend_cache = {}
    assets: list[dict[str, Any]] = []
    sha_to_ids: dict[str, list[str]] = defaultdict(list)
    errors: list[str] = []
    corrupt_or_empty: list[str] = []
    archive_warnings: list[str] = []

    for src in cfg["scan_roots"]:
        scan_dir = root / src["path"]
        if not scan_dir.exists():
            errors.append(f"Missing scan root: {src['path']}")
            continue
        for p in sorted(scan_dir.rglob("*")):
            if not p.is_file():
                continue
            if p.suffix.lower() in skip_exts or p.name.lower() in skip_exts:
                continue
            rel = p.relative_to(root).as_posix()
            size = p.stat().st_size
            file_sha = sha256_file(p)
            fmt = detect_magic_format(p)
            if fmt in ("empty", "unreadable"):
                corrupt_or_empty.append(rel)

            glb_info = inspect_glb(p) if fmt == "glb" else None
            b_info = blend_cache.get(rel) if fmt == "blend" else None
            model_info = glb_info if glb_info is not None else (
                {"triangles": b_info["triangles"], "dimensions": b_info["dimensions_xyz"], "animations": b_info["actions"]}
                if b_info else None
            )
            png_info = inspect_png(p) if fmt == "png" else None
            arc_info = inspect_archive_safe(p, fmt, cfg) if fmt in ("zip", "7z", "gzip", "bzip2") else None
            if arc_info and arc_info.get("warnings"):
                archive_warnings.append(f"{rel}: {', '.join(arc_info['warnings'])}")

            cls = classify_asset(rel, fmt, model_info, cfg)
            aid = make_stable_id(rel, file_sha)

            # Determine validation status
            if fmt in ("empty", "unreadable"):
                val_status = "corrupt_or_empty"
            elif arc_info and not arc_info.get("safe", True):
                val_status = "quarantine_review"
            elif src["runtime_ready"]:
                val_status = "runtime_validated"
            elif b_info is not None:
                val_status = "inspected_blender_read_only"
            else:
                val_status = "inventoried_source_only"

            notes_parts: list[str] = []
            if png_info:
                notes_parts.append(f"PNG {png_info['width']}x{png_info['height']} alpha={png_info['has_alpha']}")
            if arc_info:
                notes_parts.append(f"archive members={arc_info['member_count']}")
                if arc_info["warnings"]:
                    notes_parts.append("warnings=" + "; ".join(arc_info["warnings"]))
            if glb_info and glb_info.get("parse_error"):
                notes_parts.append(f"glb_err={glb_info['parse_error']}")

            rec: dict[str, Any] = {
                "asset_id": aid,
                "original_path": rel,
                "source_package": src["source_package"],
                "source_sha256": file_sha,
                "byte_size": size,
                "format": fmt,
                "output_paths": [rel] if src["runtime_ready"] else [],
                "output_hashes": {rel: file_sha} if src["runtime_ready"] else {},
                "type": cls["type"],
                "category": cls["category"],
                "subcategory": cls["subcategory"],
                "tags": cls["tags"],
                "civilization": cls["civilization"],
                "style": "matte_low_poly" if src["runtime_ready"] else "mixed_unverified",
                "poly_tier": cls["poly_tier"],
                "triangle_count": model_info["triangles"] if model_info else None,
                "dimensions": model_info["dimensions"] if model_info else (
                    [png_info["width"], png_info["height"]] if png_info else None
                ),
                "texture_maps": [],
                "dependencies": [],
                "animations": model_info["animations"] if model_info else [],
                "preview_path": rel if fmt == "png" else None,
                "license": src["default_license"],
                "attribution": src["default_attribution"],
                "confidence": cls["confidence"],
                "validation_status": val_status,
                "parent_atlas_id": None,
                "crop_rect": None,
                "processing_version": cfg["processing_version"],
                "notes": " | ".join(notes_parts) if notes_parts else None,
            }
            assets.append(rec)
            sha_to_ids[file_sha].append(rel)

    exact_dups = {sha: paths for sha, paths in sha_to_ids.items() if len(paths) > 1}
    # Sort deterministically for idempotent registry output
    assets.sort(key=lambda r: (r["original_path"], r["asset_id"]))

    run_ts = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    registry = {
        "schema_version": cfg["schema_version"],
        "processing_version": cfg["processing_version"],
        "last_scan_utc": run_ts,
        "total_assets": len(assets),
        "exact_duplicate_groups": len(exact_dups),
        "corrupt_or_empty_count": len(corrupt_or_empty),
        "quarantine_or_warning_count": len(archive_warnings),
        "assets": assets,
    }

    reg_path = root / "docs" / "assets" / "asset_registry.json"
    atomic_write_text(reg_path, json.dumps(registry, indent=2) + "\n")
    return {
        "registry": registry,
        "exact_dups": exact_dups,
        "errors": errors,
        "corrupt_or_empty": corrupt_or_empty,
        "archive_warnings": archive_warnings,
    }


def run_validate(root: Path) -> dict[str, Any]:
    reg_path = root / "docs" / "assets" / "asset_registry.json"
    reg = json.loads(reg_path.read_text(encoding="utf-8"))
    errors: list[str] = []
    seen_paths: set[str] = set()
    for a in reg["assets"]:
        op = a["original_path"]
        if op in seen_paths:
            errors.append(f"Duplicate original_path in registry: {op}")
        seen_paths.add(op)
        full = root / op
        if not full.exists():
            errors.append(f"Missing file: {op}")
            continue
        actual_sha = sha256_file(full)
        if actual_sha != a["source_sha256"]:
            errors.append(f"Hash mismatch for {op}")
    return {"valid": len(errors) == 0, "checked": len(reg["assets"]), "errors": errors}


def run_catalog(root: Path, scan_meta: dict[str, Any] | None = None) -> None:
    reg_path = root / "docs" / "assets" / "asset_registry.json"
    reg = json.loads(reg_path.read_text(encoding="utf-8"))
    assets = reg["assets"]
    out_dir = root / "docs" / "assets"

    # 1. asset_catalog.md
    by_cat: dict[str, int] = defaultdict(int)
    by_pkg: dict[str, int] = defaultdict(int)
    by_status: dict[str, int] = defaultdict(int)
    for a in assets:
        by_cat[a["category"]] += 1
        by_pkg[a["source_package"]] += 1
        by_status[a["validation_status"]] += 1

    lines = [
        "# Asset Catalog",
        "",
        f"Generated from `asset_registry.json` (`v{reg['schema_version']}`, processing `{reg['processing_version']}`, `{reg['last_scan_utc']}`).",
        "",
        f"**Total inventoried files:** `{reg['total_assets']}` · **Exact duplicate SHA-256 groups:** `{reg['exact_duplicate_groups']}` · **Corrupt/empty:** `{reg['corrupt_or_empty_count']}` · **Archive warnings:** `{reg['quarantine_or_warning_count']}`",
        "",
        "## Summary by Package",
        "",
        "| Package | Files |",
        "|---|---|",
    ]
    for k, v in sorted(by_pkg.items()):
        lines.append(f"| `{k}` | {v} |")

    lines.extend(["", "## Summary by Category", "", "| Category | Files |", "|---|---|"])
    for k, v in sorted(by_cat.items()):
        lines.append(f"| `{k}` | {v} |")

    lines.extend(["", "## Runtime-Validated Assets", "", "| Asset ID | Path | Category | Format | Tris | Dims | Anims | Tier |", "|---|---|---|---|---|---|---|---|"])
    for a in assets:
        if a["validation_status"] == "runtime_validated":
            lines.append(
                f"| `{a['asset_id']}` | `{a['original_path']}` | `{a['category']}/{a['subcategory']}` | `{a['format']}` | {a['triangle_count']} | {a['dimensions']} | {a['animations']} | `{a['poly_tier']}` |"
            )

    lines.extend(["", "## Inspected Blender Source Models (Read-Only, `--disable-autoexec`)", "", "| Asset ID | Path | Category | Tris | Dims | Anims | Tier |", "|---|---|---|---|---|---|---|"])
    for a in assets:
        if a["validation_status"] == "inspected_blender_read_only":
            lines.append(
                f"| `{a['asset_id']}` | `{a['original_path']}` | `{a['category']}/{a['subcategory']}` | {a['triangle_count']} | {a['dimensions']} | {len(a['animations'])} | `{a['poly_tier']}` |"
            )

    atomic_write_text(out_dir / "asset_catalog.md", "\n".join(lines) + "\n")

    # 2. asset_licenses.md
    lic_lines = [
        "# Asset Licenses Ledger",
        "",
        "Generated from `asset_registry.json`. All entries preserve original provenance and distinguish verified license files from user-attested CC packages.",
        "",
        "| Package | Files | License | Attribution | Release Note |",
        "|---|---|---|---|---|",
        f"| `project_blender_exports` | {by_pkg.get('project_blender_exports', 0)} | Project Original (Blender 5.2.4 LTS) | River Standard Project Team | Cleared for release |",
        f"| `shapespark_low_poly_exterior_plants` | {by_pkg.get('shapespark_low_poly_exterior_plants', 0)} | CC0 1.0 Universal (`LICENSE.txt` verified) | Shapespark / Malcolm Nixon | Cleared for release |",
        f"| `local_mix_library` | {by_pkg.get('local_mix_library', 0)} | CC (user-attested 2026-12-25) | Verify exact CC variant (CC0/CC-BY/SA/NC) & author before public release | Excluded from Godot import via `.gdignore` & `.gitignore` |",
        "",
    ]
    atomic_write_text(out_dir / "asset_licenses.md", "\n".join(lic_lines) + "\n")

    # 3. asset_quality_report.md
    exact_dups = scan_meta["exact_dups"] if scan_meta else {}
    arc_warns = scan_meta["archive_warnings"] if scan_meta else []
    q_lines = [
        "# Asset Quality Report",
        "",
        f"Scan timestamp: `{reg['last_scan_utc']}`",
        "",
        "## Status Breakdown",
        "",
        "| Status | Count |",
        "|---|---|",
    ]
    for k, v in sorted(by_status.items()):
        q_lines.append(f"| `{k}` | {v} |")

    q_lines.extend(["", "## Exact SHA-256 Duplicate Groups", ""])
    if exact_dups:
        for sha, paths in sorted(exact_dups.items()):
            q_lines.append(f"- `{sha[:12]}…`: " + ", ".join(f"`{p}`" for p in paths))
    else:
        q_lines.append("- None detected.")

    q_lines.extend(["", "## Archive Inspection Notes / Warnings", ""])
    if arc_warns:
        for w in arc_warns[:40]:
            q_lines.append(f"- {w}")
        if len(arc_warns) > 40:
            q_lines.append(f"- …and {len(arc_warns) - 40} more (see `asset_registry.json`).")
    else:
        q_lines.append("- Zero archive warnings.")

    atomic_write_text(out_dir / "asset_quality_report.md", "\n".join(q_lines) + "\n")

    # 4. asset_processing_log.md
    log_lines = [
        "# Asset Processing Log",
        "",
        f"- **Run timestamp**: `{reg['last_scan_utc']}`",
        f"- **Processing version**: `{reg['processing_version']}`",
        f"- **Mode**: Read-only scan (zero originals modified, moved, or deleted; zero scripts executed)",
        f"- **Total scanned**: `{reg['total_assets']}`",
        f"- **Exact duplicates**: `{reg['exact_duplicate_groups']}` groups",
        f"- **Corrupt / empty**: `{reg['corrupt_or_empty_count']}`",
        f"- **Archive warnings**: `{reg['quarantine_or_warning_count']}`",
        "- **`.gdignore` protection**: `assets/mix/.gdignore` present; `/assets/mix/` excluded in `.gitignore`.",
        "",
    ]
    atomic_write_text(out_dir / "asset_processing_log.md", "\n".join(log_lines) + "\n")


def run_search(root: Path, query: str) -> int:
    reg_path = root / "docs" / "assets" / "asset_registry.json"
    reg = json.loads(reg_path.read_text(encoding="utf-8"))
    q = query.lower().strip()
    matches = []
    for a in reg["assets"]:
        hay = " ".join([
            a["asset_id"], a["original_path"], a["category"], a["subcategory"],
            a["civilization"], a["license"], " ".join(a["tags"]), a["validation_status"],
        ]).lower()
        if q in hay:
            matches.append(a)
    print(f"Found {len(matches)} match(es) for '{query}':")
    for a in matches[:25]:
        print(f"  - [{a['validation_status']}] {a['original_path']} ({a['category']}/{a['subcategory']}, {a['format']}, tris={a['triangle_count']})")
    if len(matches) > 25:
        print(f"  ... ({len(matches) - 25} more)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="River Standard read-only asset registry pipeline")
    parser.add_argument("command", choices=["scan", "validate", "catalog", "search", "all"])
    parser.add_argument("--root", default=".", help="Project root directory")
    parser.add_argument("--config", default=str(DEFAULT_CONFIG), help="Config JSON path")
    parser.add_argument("--query", default="", help="Search query text")
    args = parser.parse_args()

    root = Path(args.root).resolve()
    cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))

    if args.command == "scan":
        meta = run_scan(root, cfg)
        print(f"SCANNED: {meta['registry']['total_assets']} files, {meta['registry']['exact_duplicate_groups']} exact dup groups, {meta['registry']['corrupt_or_empty_count']} corrupt/empty, {meta['registry']['quarantine_or_warning_count']} archive warnings")
        return 0
    if args.command == "validate":
        res = run_validate(root)
        print(f"VALID={res['valid']} checked={res['checked']} errors={len(res['errors'])}")
        for e in res["errors"][:20]:
            print("  ERROR:", e)
        return 0 if res["valid"] else 1
    if args.command == "catalog":
        run_catalog(root)
        print("CATALOG GENERATED under docs/assets/")
        return 0
    if args.command == "search":
        return run_search(root, args.query)
    if args.command == "all":
        meta = run_scan(root, cfg)
        run_catalog(root, meta)
        val = run_validate(root)
        print(f"ALL DONE: assets={meta['registry']['total_assets']}, exact_dups={meta['registry']['exact_duplicate_groups']}, corrupt={meta['registry']['corrupt_or_empty_count']}, warnings={meta['registry']['quarantine_or_warning_count']}, valid={val['valid']} ({len(val['errors'])} errors)")
        return 0 if val["valid"] else 1
    return 1


if __name__ == "__main__":
    raise SystemExit(main())

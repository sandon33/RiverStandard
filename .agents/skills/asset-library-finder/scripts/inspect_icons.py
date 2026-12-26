#!/usr/bin/env python3
"""Pure-Python PNG/SVG icon inspector (zero external dependencies)."""
import argparse
import json
import struct
from pathlib import Path

TEX_KEYWORDS = (
    "_albedo", "_diffuse", "_basecolor", "_normal", "_norm",
    "_roughness", "_metallic", "_ao", "_spec", "_bump", "_height",
    "_emission", "_emissive", "_orm", "_opacity", "_mask",
)


def read_png_info(path: Path) -> dict | None:
    try:
        with path.open("rb") as f:
            sig = f.read(8)
            if sig != b"\x89PNG\r\n\x1a\n":
                return None
            length_bytes = f.read(4)
            chunk_type = f.read(4)
            if chunk_type != b"IHDR" or len(length_bytes) != 4:
                return None
            ihdr = f.read(13)
            width, height, bit_depth, color_type, comp, filt, interlace = struct.unpack(">IIBBBBB", ihdr)
            # color_type 4 (gray+alpha) or 6 (RGBA) has alpha channel
            has_alpha = color_type in (4, 6)
            return {
                "width": width,
                "height": height,
                "bit_depth": bit_depth,
                "color_type": color_type,
                "has_alpha": has_alpha,
                "aspect": round(width / height, 2) if height else 0,
            }
    except Exception:
        return None


def classify_icon(path: Path, png_info: dict | None) -> str:
    low = path.name.lower()
    parts_low = [p.lower() for p in path.parts]
    if "textures" in parts_low or any(k in low for k in TEX_KEYWORDS):
        return "model_texture"
    if path.suffix.lower() == ".svg":
        return "svg_gui"
    if png_info:
        w, h = png_info["width"], png_info["height"]
        if "atlas" in low or "sheet" in low or "gemini_generated_image" in low or (w >= 1400 and h >= 900 and not png_info["has_alpha"]):
            return "atlas"
        if max(w, h) <= 1024 and 0.6 <= png_info["aspect"] <= 1.6:
            return "single_icon"
        if max(w, h) > 1024:
            return "large_image_or_atlas"
    return "unknown"


def inspect_dir(target: Path) -> list[dict]:
    results = []
    for fp in sorted(target.rglob("*")):
        if not fp.is_file() or fp.suffix.lower() not in {".png", ".svg"}:
            continue
        info = read_png_info(fp) if fp.suffix.lower() == ".png" else None
        kind = classify_icon(fp, info)
        results.append({
            "path": fp.relative_to(target).as_posix(),
            "name": fp.name,
            "ext": fp.suffix.lower(),
            "size_kb": round(fp.stat().st_size / 1024, 1),
            "kind": kind,
            **(info or {}),
        })
    return results


def main():
    parser = argparse.ArgumentParser(description="Inspect PNG/SVG icons and separate from model textures.")
    parser.add_argument("target", type=Path, help="Folder to scan")
    parser.add_argument("--out", type=Path, help="Optional JSON output path")
    args = parser.parse_args()

    items = inspect_dir(args.target)
    counts: dict[str, int] = {}
    for it in items:
        counts[it["kind"]] = counts.get(it["kind"], 0) + 1
    print(f"Scanned {len(items)} image(s): {counts}")
    if args.out:
        args.out.write_text(json.dumps({"counts": counts, "items": items}, indent=2), encoding="utf-8")
        print(f"Wrote report to {args.out}")
    else:
        for it in items[:40]:
            dim = f"{it.get('width', '?')}x{it.get('height', '?')}" if it["ext"] == ".png" else "svg"
            print(f"  [{it['kind']}] {it['path']} ({dim}, alpha={it.get('has_alpha', False)})")


if __name__ == "__main__":
    main()

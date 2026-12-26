#!/usr/bin/env python3
"""Fast read-only search over _catalog/assets_catalog.json (Mode A)."""
import argparse
import json
import sys
from pathlib import Path

DEFAULT_ROOT = Path(r"e:\WORK\GAME\3d Asset Library")


def matches(entry: dict, query: str, category: str | None, tier: str | None, fmt: str | None, rigged: bool, textured: bool, alpha: bool) -> bool:
    if category and entry.get("category", "").lower() != category.lower():
        return False
    if tier and entry.get("detail_tier", "").lower() != tier.lower():
        return False
    if fmt:
        f_norm = fmt.lower() if fmt.startswith(".") else f".{fmt.lower()}"
        formats = [x.lower() for x in entry.get("formats", [])]
        if f_norm not in formats:
            return False
    if rigged and not entry.get("has_rig"):
        return False
    if textured and not entry.get("has_textures"):
        return False
    if alpha and not entry.get("has_alpha"):
        return False
    if query:
        hay = " ".join([
            entry.get("name", ""),
            entry.get("slug", ""),
            entry.get("category", ""),
            entry.get("detail_tier", ""),
            entry.get("path", ""),
            " ".join(entry.get("tags", [])),
            entry.get("notes", ""),
        ]).lower()
        for token in query.lower().split():
            if token not in hay:
                return False
    return True


def main():
    parser = argparse.ArgumentParser(description="Search the 3D Asset Library catalog.")
    parser.add_argument("query", nargs="*", help="Keyword(s) to match against name, slug, tags, path")
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT, help="Library root path")
    parser.add_argument("--category", "-c", help="Filter by category (e.g. characters, animals, icons_ui)")
    parser.add_argument("--tier", "-t", help="Filter by detail tier / subcategory (e.g. low_poly, detailed_textured, ui_hud)")
    parser.add_argument("--format", "-f", help="Filter by file extension (e.g. glb, fbx, blend, png)")
    parser.add_argument("--rigged", action="store_true", help="Only assets with a rig/armature")
    parser.add_argument("--textured", action="store_true", help="Only assets with textures")
    parser.add_argument("--alpha", action="store_true", help="Only icons/images with alpha channel")
    parser.add_argument("--limit", "-n", type=int, default=25, help="Max results to show")
    parser.add_argument("--json", action="store_true", help="Output raw JSON array")
    args = parser.parse_args()

    catalog_path = args.root / "_catalog" / "assets_catalog.json"
    if not catalog_path.exists():
        print(f"ERROR: Catalog not found at {catalog_path}", file=sys.stderr)
        sys.exit(1)

    data = json.loads(catalog_path.read_text(encoding="utf-8"))
    assets = data.get("assets", [])
    q = " ".join(args.query).strip()

    hits = [a for a in assets if matches(a, q, args.category, args.tier, args.format, args.rigged, args.textured, args.alpha)]
    hits = hits[: args.limit]

    if args.json:
        print(json.dumps(hits, indent=2))
        return

    print(f"Found {len(hits)} matching asset(s) (showing up to {args.limit}):")
    for h in hits:
        fmts = ", ".join(h.get("formats", [])) or "none"
        flags = []
        if h.get("has_rig"):
            flags.append("RIG")
        if h.get("has_textures"):
            flags.append("TEX")
        if h.get("has_alpha"):
            flags.append("ALPHA")
        if h.get("triangles"):
            flags.append(f"{h['triangles']:,} tris")
        flag_str = f" [{' | '.join(flags)}]" if flags else ""
        print(f"- {h['name']} ({h['category']}/{h['detail_tier']}){flag_str}")
        print(f"  path: {h['path']}")
        print(f"  formats: {fmts} | size: {h.get('size_mb', 0):.2f} MB")


if __name__ == "__main__":
    main()

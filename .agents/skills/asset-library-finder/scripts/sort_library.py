#!/usr/bin/env python3
"""
Mode B — Repeatable Sort & Ingest pipeline for new assets dropped into _inbox/ (or any target dir).
Safe by default: generates `_catalog/move_plan.csv` and only moves files when `--execute` is passed.
"""
import argparse
import csv
import hashlib
import json
import re
import shutil
import subprocess
import uuid
import zipfile
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_ROOT = Path(r"e:\WORK\GAME\3d Asset Library")
SEVEN_Z = Path(r"C:\Program Files\7-Zip\7z.exe")
ARCHIVE_EXTS = {".zip", ".7z", ".rar", ".gz", ".bz2"}

CATEGORY_RULES = [
    ("characters", "creatures_monsters", ["alien", "monster", "cerberus", "diablous", "troll", "undead", "chargertaur", "demon"]),
    ("characters", "isometric_2d", ["isometric_hero", "tuscan_knight"]),
    ("characters", "low_poly", ["lowpolyboy", "low_poly_boy", "male_survivor_low", "lowpoly"]),
    ("characters", "detailed_textured", ["bandit", "explorer", "survivor", "kairo", "dex_animated", "farmer", "swordsman", "adventurer", "saturno", "yago", "hassan", "hashim", "hasim", "serena", "priest", "archer", "berzerker", "knight", "mage", "dwarf", "elf", "wizard", "monk", "pirate", "bartender", "oldlady", "sinbad", "raider", "fem_char", "guard", "patrol", "handyman", "scavenger", "sports_male", "wood_male", "hunter", "lumberjack", "sailor", "human", "man_player", "adivasi", "dude", "fleur", "malebody", "mudeater"]),
    ("animals", "low_poly", ["caballo_lowpoly"]),
    ("animals", "detailed_textured", ["blackbuck", "antelope", "boar", "butterfly", "chicken", "cow", "deer", "doe", "horse", "rabbit", "wolf", "trout", "sheep", "animal"]),
    ("environments", "low_poly", ["lowpoly_farm", "low_poly_farm", "low_poly_nature", "treasure_island", "nature-pack"]),
    ("environments", "isometric_2d", ["grassland", "grass_and_water", "dark_ruins"]),
    ("environments", "detailed_textured", ["grovescape", "oldruin", "jungle", "asphalt_injection", "burnin_rubber", "field", "forestpack", "island"]),
    ("buildings", "isometric_2d", ["archery_range", "barracks", "castle", "house1", "stable", "wooden_buildings", "broken_tower", "building_pack", "hovel", "tent"]),
    ("buildings", "detailed_textured", ["bait-shack", "bait_shack", "church", "dungeon", "firestation", "tavern", "medieval_building", "pavilion", "temple", "tower", "well", "windmill", "bridge", "harbor", "herbary", "weaponsmith"]),
    ("vegetation_nature", "low_poly", ["low_poly_tree", "tree_pack_low_poly", "low-poly_tree"]),
    ("vegetation_nature", "detailed_textured", ["banana", "tree", "acanthus", "grass_pack", "nature", "rocks", "plants", "stump", "gum_tree", "swietenia"]),
    ("vehicles_boats", "detailed_textured", ["boat", "invertub", "cart"]),
    ("weapons_tools_armor", "weapons", ["sword", "axe", "hatchet", "pickaxe", "scythe"]),
    ("weapons_tools_armor", "tools", ["fishing_rod", "caña", "cana", "tools_gnarly"]),
    ("weapons_tools_armor", "armor_clothing", ["armor", "chestplate", "helmet", "robe", "vest", "hat", "shoes"]),
    ("props", "hair_accessories", ["haireditor"]),
    ("props", "detailed_textured", ["bed", "chest", "barrel", "crate", "statue", "signal_fire", "rts_props", "catapult"]),
    ("icons_ui", "svg_gui", [".svg"]),
    ("icons_ui", "packs", ["icon", "lorc_rpg"]),
    ("textures_materials", "packs", ["pattern_textures", "3d_textures_pack", "metals", "ground", "scavenger_textures", "textures+saturno"]),
]


def safe_slug(text: str) -> str:
    s = re.sub(r"\.(zip|7z|rar|tar\.gz|tar\.bz2|gz|bz2)$", "", text, flags=re.IGNORECASE)
    s = re.sub(r"\s*\(\d+\)\s*$", "", s.strip())
    s = s.lower()
    s = re.sub(r"[^a-z0-9]+", "_", s).strip("_")
    return s or "asset"


def infer_destination(name_or_path: str) -> tuple[str, str]:
    low = name_or_path.lower()
    for cat, tier, kws in CATEGORY_RULES:
        if any(k in low for k in kws):
            return cat, tier
    return "props", "unclassified"


def extract_archive(src: Path, dest_root: Path) -> Path | None:
    dest = dest_root / safe_slug(src.name)
    dest.mkdir(parents=True, exist_ok=True)
    if src.suffix.lower() == ".zip":
        try:
            with zipfile.ZipFile(src, "r") as zf:
                for info in zf.infolist():
                    target = (dest / info.filename).resolve()
                    target.relative_to(dest.resolve())
                zf.extractall(dest)
            return dest
        except Exception:
            pass
    if SEVEN_Z.exists():
        res = subprocess.run([str(SEVEN_Z), "x", "-y", "-bsp0", "-bso0", f"-o{dest}", str(src)], capture_output=True, text=True, timeout=300)
        if res.returncode == 0:
            return dest
    return None


def main():
    parser = argparse.ArgumentParser(description="Mode B: Sort & ingest new assets (dry-run by default).")
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    parser.add_argument("--source", type=Path, default=None, help="Source folder (defaults to <root>/_inbox)")
    parser.add_argument("--execute", action="store_true", help="Apply moves after reviewing move_plan.csv")
    args = parser.parse_args()

    src_dir = args.source or (args.root / "_inbox")
    if not src_dir.exists():
        print(f"Source directory does not exist: {src_dir}")
        return

    plan = []
    stage = args.root / "_staging" / "extracted"
    for item in sorted(src_dir.iterdir()):
        if item.name.startswith("."):
            continue
        if item.is_file() and item.suffix.lower() in ARCHIVE_EXTS:
            cat, tier = infer_destination(item.name)
            dest = f"{cat}/{tier}/{safe_slug(item.name)}"
            if args.execute:
                extracted = extract_archive(item, stage)
                if extracted:
                    plan.append({"src": str(extracted.relative_to(args.root)), "dst": dest, "kind": "extracted_dir"})
                    plan.append({"src": str(item.relative_to(args.root)), "dst": f"_review/archive_originals/{item.name}", "kind": "archive_original"})
                else:
                    plan.append({"src": str(item.relative_to(args.root)), "dst": f"_review/unclassified/{item.name}", "kind": "failed_archive"})
            else:
                plan.append({"src": str(item.relative_to(args.root)), "dst": dest, "kind": "archive_to_extract"})
        else:
            cat, tier = infer_destination(item.name)
            slug = safe_slug(item.stem if item.is_file() else item.name)
            if cat == "icons_ui" and item.is_file():
                dest = f"{cat}/{tier}/{item.name}"
            else:
                dest = f"{cat}/{tier}/{slug}/{item.name}" if item.is_file() else f"{cat}/{tier}/{slug}"
            plan.append({"src": str(item.relative_to(args.root)), "dst": dest, "kind": "dir" if item.is_dir() else "file"})

    plan_csv = args.root / "_catalog" / "move_plan.csv"
    plan_csv.parent.mkdir(parents=True, exist_ok=True)
    with plan_csv.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["src", "dst", "kind"])
        w.writeheader()
        w.writerows(plan)
    print(f"Wrote {len(plan)} row(s) to {plan_csv}")

    if not args.execute:
        print("DRY-RUN ONLY. Review move_plan.csv and re-run with --execute to apply moves.")
        return

    batch_id = f"batch_{datetime.now(timezone.utc).strftime('%Y%m%d_%H%M%S')}_{uuid.uuid4().hex[:6]}"
    log_path = args.root / "_catalog" / "move_log.jsonl"
    moved = 0
    with log_path.open("a", encoding="utf-8") as log:
        for row in plan:
            s = args.root / row["src"]
            d = args.root / row["dst"]
            if not s.exists():
                continue
            d.parent.mkdir(parents=True, exist_ok=True)
            if d.exists():
                # Safe collision rename
                d = d.with_name(f"{d.stem}__{uuid.uuid4().hex[:4]}{d.suffix}")
            shutil.move(str(s), str(d))
            log.write(json.dumps({
                "batch_id": batch_id,
                "action": "move",
                "src": row["src"].replace("\\", "/"),
                "dst": d.relative_to(args.root).as_posix(),
                "ts": datetime.now(timezone.utc).isoformat(),
            }) + "\n")
            moved += 1
    print(f"Executed {moved} move(s) under batch_id={batch_id}. Run audit_catalog.py next.")


if __name__ == "__main__":
    main()

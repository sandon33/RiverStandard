#!/usr/bin/env python3
"""Undo the most recent sort batch using _catalog/move_log.jsonl."""
import argparse
import json
import shutil
from pathlib import Path

DEFAULT_ROOT = Path(r"e:\WORK\GAME\3d Asset Library")


def main():
    parser = argparse.ArgumentParser(description="Undo the most recent move batch logged in move_log.jsonl.")
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    parser.add_argument("--batch", help="Specific batch_id to undo (defaults to most recent)")
    parser.add_argument("--dry-run", action="store_true", help="Show planned rollbacks without moving files")
    args = parser.parse_args()

    log_path = args.root / "_catalog" / "move_log.jsonl"
    if not log_path.exists():
        print(f"No move log found at {log_path}")
        return

    entries = [json.loads(line) for line in log_path.read_text(encoding="utf-8").splitlines() if line.strip()]
    if not entries:
        print("Move log is empty.")
        return

    target_batch = args.batch or entries[-1].get("batch_id")
    batch_entries = [e for e in entries if e.get("batch_id") == target_batch and e.get("action") == "move"]
    print(f"Batch '{target_batch}': {len(batch_entries)} move(s) to revert (dry_run={args.dry_run}).")

    reverted = 0
    for e in reversed(batch_entries):
        src = args.root / e["dst"]
        dst = args.root / e["src"]
        if args.dry_run:
            print(f"  RESTORE: {e['dst']} -> {e['src']}")
            continue
        if not src.exists():
            print(f"  SKIP (missing): {e['dst']}")
            continue
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(src), str(dst))
        reverted += 1

    if not args.dry_run:
        print(f"Reverted {reverted} file(s). Run audit_catalog.py to resync the catalog.")


if __name__ == "__main__":
    main()

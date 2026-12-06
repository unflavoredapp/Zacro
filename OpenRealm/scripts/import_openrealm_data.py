#!/usr/bin/env python3
"""Convert OpenRealm-style JSON game data into LastLight Godot client Data/*.json.

Does NOT ship or download OpenRealm assets. Point --src at a local checkout you
are licensed to use (e.g. openrealm-data-legacy/src/main/resources/data).

Example:
  python3 scripts/import_openrealm_data.py \\
    --src /path/to/openrealm-data-legacy/src/main/resources/data \\
    --dst godot-client/Data
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path


def slug(s: str) -> str:
    s = re.sub(r"[^a-zA-Z0-9]+", "_", s.strip().lower()).strip("_")
    return s or "unknown"


def load_json(path: Path):
    if not path.exists():
        return None
    with path.open() as f:
        return json.load(f)


def convert_enemies(src: list) -> list:
    out = []
    for e in src:
        enemy_id = e.get("enemyId", e.get("id"))
        name = e.get("name") or e.get("enemyName") or f"Enemy {enemy_id}"
        stats = e.get("stats") or e.get("baseStats") or {}
        hp = int(stats.get("hp") or e.get("maxHealth") or e.get("health") or 100)
        dmg = int(stats.get("str") or e.get("damage") or e.get("baseDamage") or 10)
        spd = float(stats.get("spd") or e.get("speed") or 40)
        out.append(
            {
                "Id": f"enemy_{slug(str(name))}_{enemy_id}",
                "Name": str(name),
                "MaxHealth": hp,
                "BaseDamage": max(1, dmg // 2),
                "Speed": 20.0 + spd * 2.0,
                "SpecialAbility": "None",
            }
        )
    return out


def convert_items(src: list) -> list:
    out = []
    for item in src:
        item_id = item.get("itemId", item.get("id"))
        name = item.get("name") or f"Item {item_id}"
        category = str(item.get("category") or item.get("slot") or "Consumable")
        cat_map = {
            "weapon": "Weapon",
            "armor": "Armor",
            "ring": "Ring",
            "ability": "Consumable",
            "consumable": "Consumable",
            "potion": "Consumable",
        }
        category = cat_map.get(category.lower(), "Consumable" if "potion" in name.lower() else "Weapon")
        damage = item.get("damage") or {}
        bonus = int(damage.get("max") or item.get("fameBonus") or item.get("tier") or 5)
        weapon_type = "Single"
        if bonus >= 12:
            weapon_type = "Rapid"
        elif bonus >= 8:
            weapon_type = "Spread"
        elif bonus >= 6:
            weapon_type = "Double"
        out.append(
            {
                "Id": f"item_{slug(str(name))}_{item_id}",
                "Category": category,
                "Name": str(name),
                "StatBonus": max(1, bonus),
                "WeaponType": weapon_type,
            }
        )
    return out


def convert_classes(src: list) -> list:
    out = []
    for c in src:
        class_id = c.get("classId", c.get("id"))
        name = c.get("className") or c.get("name") or f"Class {class_id}"
        base = c.get("baseStats") or {}
        out.append(
            {
                "Id": f"class_{slug(str(name))}",
                "Name": str(name),
                "Description": f"Imported OpenRealm class {class_id}",
                "BaseStats": {
                    "Hp": int(base.get("hp", 150)),
                    "Mp": int(base.get("mp", 100)),
                    "Str": int(base.get("str", 10)),
                    "Dex": int(base.get("dex", 10)),
                    "Spd": int(base.get("spd", 10)),
                    "Vit": int(base.get("vit", 10)),
                    "Wis": int(base.get("wis", 10)),
                    "Def": int(base.get("def", 0)),
                },
                "StartingWeapon": "weapon_basic_staff",
                "StartingArmor": "armor_leather",
            }
        )
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--src", required=True, help="OpenRealm data directory (contains enemies.json, etc.)")
    ap.add_argument("--dst", required=True, help="Output LastLight Data directory")
    ap.add_argument("--merge", action="store_true", help="Merge with existing destination files")
    args = ap.parse_args()

    src = Path(args.src)
    dst = Path(args.dst)
    dst.mkdir(parents=True, exist_ok=True)

    enemies_src = load_json(src / "enemies.json") or load_json(src / "Enemies.json") or []
    items_src = load_json(src / "game-items.json") or load_json(src / "Items.json") or []
    classes_src = load_json(src / "character-classes.json") or load_json(src / "Classes.json") or []

    enemies = convert_enemies(enemies_src if isinstance(enemies_src, list) else [])
    items = convert_items(items_src if isinstance(items_src, list) else [])
    classes = convert_classes(classes_src if isinstance(classes_src, list) else [])

    if args.merge:
        def merge(path: Path, new_rows: list, key: str = "Id") -> list:
            existing = load_json(path) or []
            by_id = {row[key]: row for row in existing if isinstance(row, dict) and key in row}
            for row in new_rows:
                by_id[row[key]] = row
            return list(by_id.values())

        enemies = merge(dst / "Enemies.json", enemies)
        items = merge(dst / "Items.json", items)
        classes = merge(dst / "Classes.json", classes)

    (dst / "Enemies.json").write_text(json.dumps(enemies, indent=2) + "\n")
    (dst / "Items.json").write_text(json.dumps(items, indent=2) + "\n")
    (dst / "Classes.json").write_text(json.dumps(classes, indent=2) + "\n")

    # Preserve rooms if present; otherwise leave bundled Rooms.json alone.
    print(f"Wrote {len(enemies)} enemies, {len(items)} items, {len(classes)} classes -> {dst}")


if __name__ == "__main__":
    main()

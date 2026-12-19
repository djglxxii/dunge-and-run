"""Summarize local Dungeon & Run fights, using effective HP for totals."""
import argparse
from collections import Counter, defaultdict
import json
import os
from pathlib import Path
import sys


def default_path():
    base = Path(os.getenv("APPDATA") or os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
    return base / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / "Dungeon & Run" / "combat.jsonl"


def fights(path):
    with path.open(encoding="utf-8") as stream:
        for n, line in enumerate(stream, 1):
            try:
                fight = json.loads(line)
            except json.JSONDecodeError:
                print(f"Skipping unreadable line {n}", file=sys.stderr)
                continue
            if fight.get("version") == 1:
                yield fight


def report(records):
    floors = defaultdict(Counter)
    heroes = defaultdict(Counter)
    enemies = defaultdict(Counter)
    moves = defaultdict(Counter)
    for fight in records:
        floor = floors[f"{fight['dungeon']} F{fight['floor']}"]
        floor["n"] += 1
        floor[fight["outcome"]] += 1
        floor["rounds"] += fight["rounds"]
        floor["potions"] += fight["potions_used"]
        foes = {key: enemies[unit["kind"]] for key, unit in fight["foes"].items()}
        for enemy in foes.values():
            enemy["n"] += 1
        # Older fights only recorded the final HP snapshot.
        fallen = {e["actor"] for e in fight["events"] if e["type"] == "fall"}
        for hero, start in fight["party"].items():
            if hero in fallen or (start["hp"] and not fight["end_party"][hero]["hp"]):
                heroes[hero]["downs"] += 1
        for event in fight["events"]:
            actor = event["actor"]
            target = event.get("target")
            kind = event["type"]
            hp = event.get("hp", 0)
            if kind == "revive":
                heroes[actor]["revived"] += 1
            elif kind == "action":
                floor["actions"] += 1
                heroes[actor]["actions"] += 1
            elif kind == "guard" and actor in fight["party"]:
                heroes[actor]["guard"] += event["removed"]
            elif kind == "heal":
                heroes[actor]["healed"] += hp
            elif kind == "hit":
                hero = heroes[actor]
                move = moves[event["move"]]
                foe = foes[target]
                hero["dealt"] += hp
                move["hits"] += 1
                move["rolled"] += event["damage"]
                move["effective"] += hp
                move["crits"] += event["critical"]
                foe["taken"] += hp
                if event["before"] == hp:
                    hero["kills"] += 1
                    foe["kills"] += 1
                    if event["before"] == fight["foes"][target]["max"]:
                        foe["one_hit"] += 1
            elif kind == "hurt":
                floor["taken"] += hp
                heroes[target]["taken"] += hp
                if actor in foes:
                    foes[actor]["dealt"] += hp
            elif kind == "stagger":
                foes[actor]["staggers"] += 1
                floor["interrupts"] += event["interrupted"]
    print("Floor                Fights  Wins  Wipes  Escapes   Avg rounds  Actions  HP lost  Draughts  Interrupts")
    for name, r in sorted(floors.items()):
        n = r["n"]
        print(f"{name:21}{n:6}{r['victory']:6}{r['defeat']:7}{r['escape']:9}"
              f"{r['rounds']/n:13.1f}{r['actions']/n:9.1f}{r['taken']/n:9.1f}"
              f"{r['potions']/n:10.1f}{r['interrupts']:12}")
    print("\nHero           Actions    Dealt   Per action    Taken   Healed  Kills  Downs  Revived  Guard broken")
    for name, r in sorted(heroes.items()):
        print(f"{name:14}{r['actions']:8}{r['dealt']:9}{r['dealt']/max(1,r['actions']):13.1f}"
              f"{r['taken']:9}{r['healed']:9}{r['kills']:7}{r['downs']:7}{r['revived']:9}{r['guard']:14}")
    print("\nMove              Hits   Crits   Avg rolled   Avg HP lost  Overkill HP")
    for name, r in sorted(moves.items()):
        n = r["hits"]
        print(f"{name:16}{n:6}{r['crits']:8}{r['rolled']/n:13.1f}{r['effective']/n:14.1f}"
              f"{r['rolled']-r['effective']:13}")
    print("\nEnemy            Seen  Killed  One-hit kills   Staggers  HP dealt  HP lost")
    for name, r in sorted(enemies.items()):
        print(f"{name:16}{r['n']:5}{r['kills']:8}{r['one_hit']:15}{r['staggers']:11}"
              f"{r['dealt']:10}{r['taken']:9}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, nargs="?", default=default_path())
    parser.add_argument("--last", type=int, help="Use the last N resolved fights after filtering")
    parser.add_argument("--dungeon", help="Exact dungeon or encounter name")
    parser.add_argument("--floor", type=int, choices=[1, 2, 3])
    parser.add_argument("--seed", type=int)
    args = parser.parse_args()
    if args.last is not None and args.last < 1:
        parser.error("--last must be positive")
    if not args.file.exists():
        print(f"No combat log yet at {args.file}")
        return
    rows = [f for f in fights(args.file)
            if f["outcome"] in ("victory", "defeat", "escape")
            and all(getattr(args, k) in (None, f[k]) for k in ("dungeon", "floor", "seed"))]
    rows = rows[-args.last:] if args.last else rows
    if not rows:
        print("No resolved fights match these filters.")
        return
    print(f"{len(rows)} fights from {rows[0]['utc']} to {rows[-1]['utc']}\n")
    report(rows)


if __name__ == "__main__":
    main()

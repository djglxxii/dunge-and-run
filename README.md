# Dungeon & Run · The Return Trip

Standalone Godot 4.8 prototype for Windows and Linux. [Design](GAME_DESIGN.md) · [Milestones](DESIGN_PASS.md) · [Art and prompts](docs/ART.md)

Start `build/BrineCells.x86_64` on Linux or `build/BrineCells.exe` on Windows. The builds are self-contained. To play from source, import `project.godot` in Godot 4.8 and press F5.

![Hearthwatch settlement](docs/hearthwatch.png)

## First trip

Click the Tavern to recruit Ash for free. Click the Guild Hall to exchange Ash and Vera. Vera fights up close and Ash can fire from either row. Both are optional. Depart with Enter or the lower-right button.

1. **The Drowned Lock.** Find the brass key. Walk onto it, then face the north gate from the adjacent square and press F. Stand on the stairs beyond it and press F.
2. **The Weigh House.** Step on the pressure plate to unseal the north gate. Each generated floor also has a treasure chest and a hidden cell. Look for a small trident plaque in loose masonry along an outside wall. Inspect it with F and press F again to search.
3. **Gaoler’s Vault.** Watch the hammer. Guard during the wind-up, then hit the Gaoler while its chest is exposed. Collect Breakwater automatically, search earlier floors if desired and press X to extract.

![In-engine Salt Gaoler](docs/gaoler.png)

## Controls

| Input | Action |
| --- | --- |
| WASD, Q / E | Step, strafe and turn |
| Tab or click a foe | Change target |
| 1–4 or weapon icons | Manual attacks by shortcut number, independent of formation |
| Shift + 1–4 | Guard, Lunge or Pierce, Frost, Mend |
| Space / Backspace | Toggle tactical pause / clear queued actions |
| Click two portraits | Swap positions outside tactical pause |
| H or Escape | Dungeon guide or close overlay |
| F | Interact, climb or descend |
| P | Use a draught on the most wounded conscious adventurer |
| M | Toggle map. Click explored tiles to toggle markers |
| I | Party sheet. Select 1–4, then Enter outside combat to cycle relics |
| X | Retreat before victory or extract after victory |
| F5 / F9 | Quicksave outside combat / restore quicksave |

Each character card has two buttons. The left icon triggers a basic attack and the right icon activates the special ability. Hover over either for details and its keyboard shortcut.

Nearby enemies engage automatically. Turn to face flankers. Use Frost on a calling Wickling to prevent reinforcements. If the fight turns against you, X then Enter returns the party to town. Retreat adds wear, stress and fatigue. Fleeing a fight risks injury. Defeat costs more wear and fatigue. Acquired loot stays with the party.

## Recover and retry

Shopping, repairing at the Blacksmith, paying for Infirmary treatment and rotating in Ash preserve the expedition. Re-entry resumes at the last party position, paused if enemies were engaged. The Inn restores the party for free but resets unfinished floors. Injuries reduce maximum health until treated. Loot, practice and XP are limited across resets. Enemy damage, exploration, opened passages and map pins persist until a reset.

The latest automatic checkpoint loads at startup. Checkpoints occur on departure, floor changes, return and settlement transactions. F5 and F9 use a separate quicksave. Saves live under Godot’s user data directory for Dungeon & Run. New seed replaces the active campaign after confirmation. To replay a layout, enter its original numeric seed. Rest changes the layout even with the same campaign seed.

## Prototype boundaries

This is one three-floor expedition. The campaign map, settlement upgrades and later areas remain future milestones. This build uses a fixed cast, one reserve, one relic slot per adventurer, seeded relic strength, party-wide fatigue and gear condition, and simplified individual practice, XP, injuries and stress. Fallen heroes can recover. Permanent death, afflictions, full equipment slots and advanced class promotions are outside this build. The settlement uses a static illustration with clickable services.

## Development

Run with Godot 4.8 on PATH. The last two tests need a graphical display. The trip test writes temporary saves under a separate name.

```sh
godot --headless --import
godot --headless -s tests/layout.gd
godot --headless -s tests/encounter.gd
godot --headless -s tests/trip.gd
godot --audio-driver Dummy -s tests/input.gd
godot --audio-driver Dummy -s tests/town.gd
```

The earlier encounter remains a test fixture. To export, install matching engine templates, create a build directory containing an empty .gdignore file and run

```sh
godot --headless --export-release Linux
godot --headless --export-release Windows
```

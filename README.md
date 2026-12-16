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

## Contact and turns

Monsters patrol and pursue in real time, even if you stand still. A hostile creature on an adjacent cardinal tile starts combat. Initiative and surprise determine who opens. You can take as long as you like on your turn. When the last adjacent enemy falls, exploration resumes immediately. Watch for reinforcements.

![Turn-based encounter in the Brine Cells](docs/combat.png)

Pick a foe in the world, then click actions on illuminated character cards in any order. Each living adventurer has one action. Hover over buttons for costs and over enemies for known traits. Short melee attacks require a front position and an adjacent target directly ahead. Change weapon sets for free once per turn. Swapping positions requires both heroes’ actions and 10 stamina each.

- **Defend** reduces incoming damage and restores extra stamina. End Turn resolves pending casts and has all other unused adventurers defend. Spending every action ends the turn automatically.
- **Guard** lets Brom intercept attacks. **Frost** can interrupt a preparing enemy. Check the chance on the skill before committing. Enemy windups conceal the exact move.
- **Crush, Volley, Flare, and Grace** use two actions across two turns. Complete or cancel them on the card. Cancelling or being interrupted costs resources but preserves charges. Volley hits the original tile and splashes into the four neighboring tiles, including the party if in range. Check the orange preview on the minimap. Flare and Grace each have three uses per rest.
- **Study** records a trait. The bestiary also fills in automatically as you fight. Use the arrow keys to browse.
- **Hazards** cost one action. Face an enemy standing on the floor trap or beneath the Weigh House gate and press F. To choose who operates it, first click their portrait.
- **Turning and fleeing** require the entire party turn. Turn first or finish the round. To flee you need a clear route. Failed attempts improve your odds. One smoke charge per rest guarantees success with a clear path. A successful escape buys three seconds of protection. Press X again in exploration to return home.
- **Recovery** uses combat rounds for skills and stamina. Mana returns during exploration. Venom continues in real time. Victory clears cooldowns, refunds incomplete offensive casts, and completes pending heals. Escape preserves cooldowns for the next encounter.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move or strafe during exploration |
| Q / E / R | Turn left, right, or around |
| Tab or click a foe | Select target |
| 1–4 / Shift + 1–4 | Basic attack / skill by card number |
| Ctrl + 1–4 / Alt + 1–4 | Switch weapon sets / defend |
| Space | End Turn |
| Click two portraits | Swap positions |
| V or speed button | Cycle enemy turn speed from 1× to 3× |
| B / L | Bestiary / battle log |
| H or Escape | Dungeon guide or close overlay |
| F | Interact, use a combat hazard, climb or descend |
| P | Use a draught on the most wounded conscious adventurer. In combat this requires their action. |
| M | Toggle map. Click explored tiles to toggle markers |
| I | Party sheet. Select 1–4, then Enter outside combat to cycle relics |
| X | Disengage in combat, retreat or extract during exploration |
| F5 / F9 | Quicksave outside combat / restore quicksave |

## Recover and retry

Shopping, repairing at the Blacksmith, paying for Infirmary treatment and rotating in Ash preserve the expedition. Re-entry resumes at the last party position. Retreat adds stress, fatigue and wear. The Inn restores the party for free but resets unfinished floors. Injuries reduce maximum health until treated. Loot, practice and XP are limited across resets. Enemy damage, exploration, opened passages and map pins persist until a reset.

The latest automatic checkpoint loads at startup. Checkpoints occur on departure, floor changes, return and settlement transactions. F5 and F9 use a separate quicksave. Saves live under Godot’s user data directory for Dungeon & Run. New seed replaces the active campaign after confirmation. To replay a layout, enter its original numeric seed. Rest changes the layout even with the same campaign seed.

## Prototype boundaries

This is one three-floor expedition. The campaign map, settlement upgrades and later areas remain future milestones. This build uses a fixed cast, one reserve, two preset weapon sets and one relic slot per adventurer, seeded relic strength, party-wide fatigue and gear condition, and simplified individual practice, XP, injuries and stress. Fallen heroes can recover. Permanent death, afflictions, full equipment slots and advanced class promotions are outside this build. The settlement uses a static illustration with clickable services.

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

The earlier bell encounter remains a turn-based test fixture. Run `godot --audio-driver Dummy -s tests/view.gd` to capture interface screenshots in the Godot cache directory. To export, install matching engine templates, create a build directory containing an empty .gdignore file and run

```sh
godot --headless --export-release Linux
godot --headless --export-release Windows
```

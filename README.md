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

Monsters patrol and pursue in real time, even if you stand still. A hostile creature on an adjacent cardinal tile starts combat. Every hero and monster rolls initiative once, from Dexterity or the monster’s quickness plus a d10, and everyone acts one at a time in that order each round. The strip at the top of the screen shows the order. If either side is surprised, everyone on that side loses round one. Reinforcements roll when they join. You can take as long as you like on each hero’s turn. When the last adjacent enemy falls, exploration resumes immediately. Watch for reinforcements.

![Turn-based encounter in the Brine Cells](docs/combat.png)

Pick a foe in the world or on the turn strip, then choose an action from the bar at the bottom of the screen. The bar always belongs to the hero whose turn it is, and keys 1–4 match its four buttons: weapon attack, skill, two-turn cast, and Defend. Each button shows its cost and the damage it expects against the selected foe, based on what the bestiary knows. That hero gets one action, then the turn passes. Hover over buttons for details and over enemies for known traits. The party cards beside the bar show status only.

Attacks take a moment to land. A swing winds up, connects, and leaves a beat before the next turn, and input waits while it plays. Monsters rear back before they lunge. Short melee attacks require a front position and an adjacent target directly ahead. Change weapon sets for free once on each hero’s own turn. To swap positions, click the active hero’s portrait and a partner’s. The swap spends the active hero’s action and 10 stamina from each hero. The partner keeps their turn.

- **Defend** reduces incoming damage and restores extra stamina until that hero’s next turn. Space ends the turn: it completes the active hero’s pending cast, or otherwise has them defend.
- **Guard** lets Brom intercept attacks until Brom’s next turn. **Frost** can interrupt a preparing enemy. Check the chance on the skill before committing. Enemy windups conceal the exact move.
- **Crush, Volley, Flare, and Grace** use two actions across two turns. While a cast is held, the bar offers only Release and Cancel. Cancelling or being interrupted costs resources but preserves charges. Volley hits the original tile and splashes into the four neighboring tiles, including the party if in range. Check the orange preview on the minimap. Flare and Grace each have three uses per rest.
- **Mend and Grace** ask you to choose an ally. The bar turns into the four heroes. Click one, click a highlighted card, or press 1–4. Press Escape or the skill again to cancel. Mend cannot target an unhurt ally. Grace can be reserved for anyone conscious and asks again if that ally falls before it completes. Neither revives the fallen. Victory completes a pending Grace on its chosen ally.
- **Study** records a trait. The bestiary also fills in automatically as you fight. Use the arrow keys to browse.
- **Hazards** cost the active hero’s action. Face an enemy standing on the floor trap or beneath the Weigh House gate and press F.
- **Turning and fleeing** spend the active hero’s action. To flee you need a clear route. Failed attempts improve your odds. One smoke charge per rest guarantees success with a clear path. A successful escape buys three seconds of protection. Press X again in exploration to return home.
- **Recovery** uses combat rounds for skills and stamina. Mana returns during exploration. Venom continues in real time. Victory clears cooldowns, refunds incomplete offensive casts, and completes pending heals. Escape preserves cooldowns for the next encounter.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move or strafe during exploration |
| Q / E / R | Turn left, right, or around |
| Tab or click a foe | Select target |
| 1 / 2 / 3 / 4 | Active hero’s attack / skill / two-turn cast / Defend, matching the action bar |
| 1 / 2 with a cast held | Release / cancel the cast |
| 1–4 while choosing a heal | Pick Brom, Vera or Ash, Orrin, or Nia |
| 5 or click a weapon name | Switch the active hero’s weapon set. Ctrl + 1–4 switches any hero’s set outside combat |
| Space | End the turn: the active hero defends or completes a cast |
| Click two portraits | Swap positions. In combat one must be the active hero. |
| V or speed button | Cycle enemy turn speed from 1× to 3× |
| B / L | Bestiary / battle log |
| H or Escape | Dungeon guide or close overlay |
| F | Interact, use a combat hazard, climb or descend |
| P | Use a draught on the most wounded conscious adventurer. In combat the active hero gives it and spends their action. |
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

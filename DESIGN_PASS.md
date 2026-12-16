# Dungeon & Run — First design pass

[Game design document](GAME_DESIGN.md) · Review and proposals for playtesting

The strongest choice in this game may come **after a loss**. Do I send a fresh team into the tower while its guardian is wounded, or rest my best adventurers and face a new tower? Build the first playable version around that question. It puts recruiting, combat, loot, and map progression in the same short play session.

The decisions in [the game design document](GAME_DESIGN.md) stand. All new rules, numbers, names, and content below are proposals.

## 1. Rules to settle before building the loop

### A dungeon needs a clear finish

**Confirmed.** [Dungeon completion and extraction](GAME_DESIGN.md#dungeon-completion-and-extraction) let the party explore after killing the mini-boss and leave from anywhere without penalty. Test returning from an earlier floor and saving after the kill. Award boss loot only once.

**Proposal.** For a noncombat stop, resolving the encounter commits the choice, even if a mystery event has a bad outcome. Otherwise players could treat every unfavorable result as a failed attempt and pick another route.

### Make retries valuable without making failure profitable

[The reset rules](GAME_DESIGN.md#dungeon-resets-and-exploit-prevention) let players keep loot and regenerate dungeons. A repair bill alone cannot prevent farming. A player can strip the first room, retreat before taking damage, rest, and repeat. Even unwanted gear has value through automatic salvage.

**Confirmed.** [Per-node budgets](GAME_DESIGN.md#dungeon-resets-and-exploit-prevention) limit loot, XP, and skill gains across resets. Guaranteed boss rewards remain available until completion.

**Proposed implementation.** Allocate the budgets when the area map is created. Track what has already been earned separately from the current floor layout.

| Event | What changes | What survives |
| --- | --- | --- |
| Immediate retry | Party, equipment, supplies | Floor layout, opened doors, keys, automap, enemies and their health, remaining rewards |
| Deliberate rest or departure for another node | Regenerate procedural floors, enemies, local keys, and unexplored map. Clear obsolete markers. | Collected loot, earned progression, claimed rewards, node identity and boss |
| Complete the node | Close it and advance the route | Party gains, completion rewards, permanent unlocks |
| Start a new map run | Create fresh node rewards | Campaign-wide unlocks remain unique |

Use a few reward groups per dungeon, such as entrance, depths, and boss. A reset may change the location and contents of unclaimed drops within their original quality tier. Keep rare item rolls fixed once revealed. Reserve the best guaranteed reward for completion. Never let a depleted entrance consume the key or reward needed deeper inside.

**Example.** The party collects two of three early caches and salvages both drops. After resting, a different layout contains one remaining early cache, all unclaimed deeper rewards, and the guaranteed boss drop. Cycling between the two starting nodes cannot replenish either one.

Keep earned XP and skill gains on failure. Cap repeatable XP and practice credit by encounter group across resets, including reserve XP, attribute growth, and healing practice. Apply full XP to every active member on each eligible victory. Enemies generated indefinitely by nests or summoners grant no repeatable progression or loot. Show a depleted reward indicator before re-entry so the player understands why an area pays less.

### Make retreat preferable to a wipe

The player has already chosen to keep all loot. Put the cost on adventurer readiness and equipment. The following is a starting model for testing.

| Outcome | Proposed consequence |
| --- | --- |
| Retreat outside combat | Keep existing wounds and wear. Add fatigue and stress to everyone deployed. |
| Successful Disengage | Fall back several tiles and briefly prevent enemy re-engagement. Apply normal retreat costs only if the player abandons the expedition before defeating the mini-boss. |
| Total defeat | Everyone falls. Apply heavy equipment wear, a lasting injury to each survivor, and a recovery check for each fallen character. Charge for repairs, treatment, and resurrection. |

At zero health, incapacitate the adventurer. Let survivors stabilize them before retreating. Death is possible for an unstabilized casualty. Test the [resurrection limits](GAME_DESIGN.md#resurrection-limits) by following one adventurer through successive deaths, a limit extension, and permanent death.

**Recovery with no gold.** [Free basic recruits](GAME_DESIGN.md#tavern-recruitment) let players rebuild after a wipe. Test two consecutive wipes with no gold, including a full roster of incapacitated veterans and an Ironman save. Check that players can field an equipped party without dismissing a veteran. A party with available reserves should be able to retry without resting.

### Retirement and roster space

[Recruitment commitments and retirement](GAME_DESIGN.md#recruitment-commitments-and-retirement) keep a hire on the roster until retirement or death. Show traits and remaining roster space before confirming a hire.

**Retirement affliction.** [Considering Retirement](GAME_DESIGN.md#considering-retirement) uses the ordinary affliction and treatment system. Test that the player sees the warning and treatment option before retirement becomes final. Tune how repeated trauma raises the risk of irreversible retirement.

**Proposed resurrection rule.** The Chapel keeps a record of adventurers eligible for resurrection. Bringing one back requires an open slot and the resurrection fee. Retirement is final.

**Full-roster test.** If all eight adventurers are incapacitated and the player has no gold, free recruitment alone cannot help. Test a basic recovery option at the Inn that restores incapacitated survivors to fighting condition at no gold cost. It counts as rest, resets the unfinished dungeon, and leaves lasting injuries and afflictions for treatment. This keeps the roster cap intact. If the whole party dies, their vacated slots allow free replacements instead.

**Test for exploits.** A free recruit who immediately retires should grant no settlement bonus. Test a minimum service requirement for veteran benefits and a cap on stacking identical bonuses. Give free starter gear no sale or salvage value so repeated hires cannot generate gold.

### Preserve the difference between rest and visiting home

- Browsing the map, recruiting, swapping gear, buying supplies, and treating an individual leave the dungeon intact. Confirm a reset before resting or **departing** for another node. Previewing a route is safe.
- Re-enter at the dungeon entrance. Keep opened shortcuts and show the deepest reached floor. Test walking time before adding fast travel.
- Preserve boss damage on an immediate retry. Show its remaining health on the node. Test whether repeated retreats trivialize bosses before adding exceptions.
- Advance the clock after an attempt, but tie reserve recovery and shop refreshes to meaningful progress or paid rest. Entering and immediately leaving must not be the best way to recover reserves or reroll recruits. Test this alongside per-expedition spell charges.
- Save the result of a node, its rewards, party state, and map position together. Reloading immediately before or after a transition should never duplicate a reward. Ironman needs a resumable state even after an interruption during combat.

## 2. Combat and progression review

| Risk | First rule to test | What to watch |
| --- | --- | --- |
| Enemy targeting | Put a wounded adventurer in the rear rank against a wolf that favors wounded targets. Move the adventurer to the front, then try Taunt with another reachable frontliner. | Does the wolf respect reach, show its preference when both targets are exposed, and respond to Taunt? |
| Several enemies share a tile | Select a rear enemy with the mouse, then cycle through overlapping enemies with the keyboard. Switch between a bow and a short melee attack on different adventurers’ turns. | Does the selection persist across turns while the highlights correctly reflect each adventurer’s reach? |
| Bestiary progression | Compare an entry after first contact, after witnessing an ability, and after defeating the creature and collecting loot. | Does the entry record the observed ability, kill count, and discovered loot while keeping unseen drops and the next channeled ability hidden? |
| Bestiary discoveries | Reveal a creature’s fire resistance, save and reload, then encounter another of the same type. | Do the bestiary and hover details show fire resistance while keeping untested traits hidden? Can a discovery ability reveal another trait? |
| Enemy information | Hover over an unfamiliar enemy with an active status effect while it channels. | Are health and status icons visible at a glance? Does hovering show name, level, numerical health, and active effects while keeping undiscovered resistances, vulnerabilities, and channeling details hidden? |
| Enemy turn pacing | Replay a turn with several enemies at normal and accelerated animation speeds. | Can players follow the acting enemy and identify who took damage at both speeds? Does the action order stay the same? |
| Party controls | Enter combat, play through both sides’ turns, then return to exploration. Repeat with a successful escape. | Does the action bar show the round, whose turn it is, the four actions, turning, and escape odds without covering the cards or the enemy? Does it disappear after both victory and escape? |
| Four manual attackers compete for attention | Show a party with two available actions, one spent action, and one channeling adventurer. Check that portraits and health bars remain fully visible. | Can players distinguish available, spent, and reserved actions at a glance? |
| Low stamina | Compare light and heavy weapons at full stamina, just below their attack cost, and at zero stamina. Keep fatigue constant. | Can players tell when accuracy and damage will drop and decide whether to attack or defend? |
| Stamina recovery | Compare adventurers with different maximum stamina but identical recovery modifiers. Then vary attributes, fatigue, and Defend one at a time. | Do both recover the same percentage under equal conditions? Can a tired adventurer still recover enough by defending to make a full-strength attack? |
| Consecutive encounters | Finish a fight with low stamina. Compare immediate contact with another patrol against walking or waiting before contact. Repeat after disengaging. | Does stamina recover gradually while moving and standing still, with no instant refill after either outcome? |
| Ending a turn early | Have one adventurer attack, one defend, and two defend by ending the turn with Space. | Do all three defenders receive the same defensive bonuses and extra stamina recovery while the attacker receives neither? Does spending the last action end the turn automatically? |
| Attacking while surrounded | Select a target, turn away, then try a melee attack, a bow, a directional spell, and a radial spell. | Does only the radial spell reach the enemy behind the party? Does its preview identify allies at risk? |
| Turning costs the active hero’s action | Preview the new facing and exposed ranks before a 90-degree or 180-degree turn. | Can players face a rear ambush quickly enough when monsters act between heroes? |
| Dual wielding | Attack with two identical weapons at low and high dual-wielding skill. Start with enough stamina for both strikes. | Does one action produce two strikes and spend both stamina costs? Do off-hand accuracy and damage improve as skill rises? |
| Weapon switching | Switch from a sword and shield to a bow, then try to switch back on the same turn. | Does the first switch preserve the action, update reach, and remove the shield bonus? Is a second switch blocked until the next turn? |
| Clicking a two-handed weapon while both hand slots are occupied | Give it one attack button spanning both slots. Explain disabled gear on hover. | Can a player tell why the Pixie stopped swinging when the potion expired? |
| A party locked in place can get trapped | Show the risks of Disengage before the player commits. | Can a wounded party escape a rear ambush? Can it avoid immediately triggering the same fight again? |
| Out-of-combat mana can fund unlimited healing | Test the injury-based recovery limit with standard spellcasting fatigue. Compare healing spells and potions at the cap, then verify Infirmary treatment restores the limit. | Does a Cleric become mandatory? |
| Mage and Cleric both cast, but their spell access is unclear | Give the Mage broad offensive and utility magic and the Cleric healing and protection. Let either attempt any scroll. Only teach spells on the class list. | Can the player tell who can learn a scroll before consuming it? |
| Skill and level milestones overlap | Use character levels for slots, perks and class abilities. Use skill practice for techniques, proficiency and attributes. Show the next unlock and its source. | Can players predict how to improve a build? |
| More reserve levels without skill practice | Show level and trained skills separately in recruitment and roster views. | Can a reserve contribute after sitting out a biome? |

**Pacing check.** At five biomes and an illustrative 5, 6, 7, 8, and 9 stops, a campaign has 35 stops plus five area bosses. If 21 stops are ordinary dungeons at 15–30 minutes, those alone take 5¼–10½ hours. Elite dungeons, bosses, settlement visits, and retries add time. Measure a complete route before fixing the XP curve. Decide whether a typical party should reach level 50 before the final boss.

### Multi-turn abilities and interrupts

**Timing and interface proposals for [multi-turn abilities](GAME_DESIGN.md#multi-turn-abilities-and-interrupts).** Keep most actions instant. Give selected spells, heavy attacks, and calls for help a visible windup. Use the same timing for adventurers and enemies. Spell preparation still means choosing which spells to memorize before combat.

- Start a two-turn ability. On the next turn, complete it manually through the action bar, then repeat using Space. Verify both paths spend exactly one action and grant no Defend bonus. The opposing side gets one full turn to respond. A three-turn ability adds one intervening action spent channeling and a second chance to respond.
- Verify that players can spot which enemy is preparing an ability and that hovering reveals no further details. Mark a party member’s reserved action on their character card so ending the turn cannot convert it into Defend.
- An interrupt uses a normal action on the responding side’s turn. A successful interrupt cancels the pending effect and frees the interrupted actor to choose a new action on its next turn. Test both successful and failed attempts. Verify that a failed interrupt spends the action while the target continues channeling. Test ordinary damage separately.
- Apply Silence to a channeling Wizard and an Ogre winding up a physical attack. Only the spell should stop. Repeat with stun and incapacitation. Both actions should stop. Verify that resisted effects leave both actions intact and that no second roll occurs.
- Preview the same interrupt against a common enemy and a more resistant boss. Verify that the displayed odds reflect the target, skill level, and relevant attributes and match the chance used for the roll.
- Test the Wickling’s bell with and without an available interrupt. Reverse the roles with a Wizard channeling a spell while an enemy threatens to silence them. Check that the player has a useful alternative to interrupting and that the delayed effect justifies its action cost.
- Verify that interruption consumes the full mana or stamina cost and allows a retry next turn without a cooldown. Interrupt a spell with three uses remaining. Verify that all three remain, then complete the retry and confirm two remain.
- With one turn of channeling left, test turning, failing Disengage, and succeeding at Disengage separately. The first two should leave one turn remaining. A successful escape should cancel the ability.
- Cancel a spell on the caster’s next turn and choose Defend. Verify that the caster receives no mana refund, retains the expedition use, and can defend that turn.
- Win while one adventurer channels an offensive spell and another channels a heal. Verify that the spell is cancelled with a full mana refund and no expedition use spent, while the heal completes exactly once. Repeat with a physical attack to check the stamina refund.
- Defeat the original target during channeling. Verify that a single-target ability allows a new valid target at completion. Repeat with an area spell and move an ally into the selected area. Verify that the tiles stay fixed and friendly fire applies.

### Contact playtests

Test these proposals in the same corridor, junction, and dead end. Check that the transition to combat is clear even with sound muted.

| Situation | Proposed behavior | Balance check |
| --- | --- | --- |
| Player waits in a corridor | A patrolling monster keeps moving. Contact across an open tile edge stops real time immediately. Diagonals, walls, and closed doors block contact. Opening a separating door triggers a fresh check. | Repeat while walking toward the monster. Both approaches should start one encounter without a free hit or a queued step. |
| Player studies the encounter | Freeze the dungeon between turns. Advance nearby alerted enemies by their actions and leave distant patrols frozen. | Waiting a minute to decide should yield the same result as acting immediately, including mana, cooldowns, and reinforcements. |
| First decision | Start combat automatically. Show enemies, threat directions, initiative, and escape odds alongside the action bar. | Can players identify who acts first and find Disengage on their first turn? Does an ambush resolve before they can flee? |
| Nearby patrols | Test combat noise, a call for help, and line of sight separately. Keep an unaware patrol nearby for comparison. | Does each alerted monster wait for its own turn to advance while the unaware patrol stays put? |
| Reinforcements from behind | Bring a patrol into contact behind the party during an ongoing fight. | Does the patrol keep the existing turn order and receive only the normal rear-attack bonus when it attacks? |
| Surprise check | Repeat the same rear approach with quiet and noisy gear, first against an unaware target and then against an alert one. | Over repeated encounters, do noise and alertness each reduce the chance of surprise? |
| Rear ambush | Compare a normal enemy opening with a successful ambush. Warn of opponents behind the party before contact through directional sound and a visual cue. | Verify the party acts immediately after the ambush turn and the accuracy and critical-hit bonuses expire. Can a wounded party survive long enough to turn around? |
| Archer behind a melee guard | Test both sides with a clear shot before contact. Neither can fire. Once engaged, the archer can fire from behind the guard. A lone archer must approach to initiate. | Defeat the guard. If the archer occupies an adjacent tile, combat continues. If it is farther away and no other enemy is adjacent, combat ends immediately. |
| Gate and floor trap | Slam a gate on a monster in the doorway, then trigger a floor trap with and without a monster on its tile. | Does each interaction spend one adventurer’s action? Is it clear which tiles and occupants are at risk? |
| Closing off the last enemy | Test ending contact when a closed door separates the party from the last living enemy. Preserve its health and party cooldowns. | Can repeated opening and closing grant victory rewards, refresh abilities, or deal repeated damage without a response? |
| Escape and renewed contact | Verify that Disengage is unavailable when surrounded. Clear one route and check that a successful escape follows the nearest clear path. Prevent attacks during protection. | Try a dead end, a surrounded party, and a boss doorway. Watch for immediate re-engagement, free attacks, or passing through enemies. |
| Cooldowns after combat | Use a spell with a limited number of expedition uses. Compare winning with disengaging, waiting, and entering another fight. | Does victory clear the cooldown while escape preserves the remaining rounds? Do both outcomes leave the spent use consumed? |
| Fight ends | Defeat the last adjacent enemy while alerted skeletons approach. Verify they resume real-time movement immediately. | A second adjacent enemy should join the current encounter, rolling its own initiative, without out-of-combat recovery. |

## 3. First biome proposal — The Saltglass Reach

A drowned salt works lies below a leaning signal tower. At low tide the old furnaces glow beneath the water. A bell sounds once when the player opens the map. That is enough story to begin.

### The first map

Read upward. Either opening offers a complete path. Every route visits four nodes before the area boss. There are eight possible routes through the map.

```text
                      The Tide Bell
                        AREA BOSS
                       /         \
            Glass Kiln            Salt Vault
          elite dungeon         normal dungeon
                       \         /
                       Pump House
                     normal dungeon
                    /      |       \
             Ore barge  Fog buoy  Stranded crew
             materials  mystery    recruitment
                 |       /   \        |
             Brine Cells     Beacon Stair
               descend          ascend
```

The first two dungeons teach different skills. Brine Cells favors players who want to hold a doorway and earn armor. Beacon Stair rewards quick target selection and offers a ranged weapon. Both can reach the mystery node. Clearing either grants the same first settlement milestone, so no route can block a building.

| Location | What the player does | Payoff |
| --- | --- | --- |
| Brine Cells | Descend two generated floors. Find the brass key and open a shortcut. On a designed third floor, break the Salt Gaoler’s guard after its heavy swing. | Defensive gear and access to the barge or buoy |
| Beacon Stair | Climb two generated floors. Stand on a pressure plate to open a shutter. Interrupt the Wick Keeper before it lights a second beacon and calls help. | Ranged gear and access to the crew or buoy |
| Ore barge, Fog buoy, Stranded crew | Take upgrade materials, risk a blessing or stress, or hire a survivor. | A reason to plan past the first dungeon |
| Pump House | Use a central junction to turn toward flanking enemies. Defeat the Pumpwright before its reinforcements surround the party. | A choice between a tougher elite node and a safer ordinary node |
| Glass Kiln or Salt Vault | Face a mirrored pair of elite glassworkers or a slow guardian that protects an exposed flank. | Better odds of a set piece or a dependable supply of gems |
| The Tide Bell | Face the Bell Diver in a flooded bell chamber. | Guaranteed high-quality reward and the next biome choice |

### One encounter worth prototyping first

A **Crustguard** blocks a two-tile-wide passage. A **Wickling** behind it lifts a lantern and starts ringing a handbell. The party can shoot the caller, interrupt it with a spell, or brace for a flank. If the call finishes, two **Salt Skitters** rush in from a side passage the player passed earlier. The handbell, raised lantern, and pulsing icon convey the same warning.

The encounter should work with four melee adventurers too. The caller steps forward after ringing. A party that withstands the charge can finish the encounter without a ranged attack. Every attack is manual, and each hero’s turn gives time to read the formation.

### Loot that changes the next decision

- **Breakwater**, a shield. Intercepting a hit restores a little stamina to the protected ally. Give it to a frontliner and consider moving a tired Rogue behind them.
- **Gullhook**, a short spear. A successful interrupt shortens the remaining cooldown of an active ability. The spear gives the reserve Warrior a useful rear-row role.
- **Low Tide**, a two-piece cloak and ring set. Once per encounter, swapping places briefly shields both adventurers. The swap still costs stamina and spends both adventurers’ actions.

### Area boss timing

In phase one, the Bell Diver winds up a sweeping strike across the front row. The bell tilts toward the threatened side before it swings. In phase two, the Diver cracks the bell and calls Skitters through the side passages. The player can turn to face them or keep pressure on the boss. Include a visible warning for players who play without sound. No puzzle, prior lore, mandatory class, or mandatory drop gates the fight.
Test the phase transition with the full party. Calling Skitters spends the Diver’s action for that turn. Verify that the Diver cannot also start a sweeping strike and that each Skitter spends its own action to advance.

## 4. Art and sound direction

Use the early dungeon crawlers as references for readable silhouettes, strong perspective, and tactile controls. Give the Reach its own visual language through salt crystals, oxidized copper, black timber, and ribbed bell shapes. Retain the same silhouettes in the overhead landmarks and the rooms beneath them.

| Surface | Direction | Review test |
| --- | --- | --- |
| First-person dungeon | Blue-black stone, chalky deposits, teal reflections and amber oil lamps. Use real recesses in walls and chunky pixel textures. Keep bloom on bright sources. | From three tiles away, distinguish a side exit, an enemy and an interactable lever at once. |
| Monsters | The Crustguard has a broad shell, the Wickling a high crooked lantern, and the Skitter a low triangular body. Begin with idle, anticipation, attack, hit and collapse poses. | Recognize each creature in silhouette. Read its attack without relying on color. |
| Party panel | Static portraits in dark copper frames. Reserve bright accents for readiness, danger and the selected action. Show the same small directional indicators during each hero’s turn. | At 1080p, enlarged UI, and ultrawide, the panel never covers the central enemy or obscures a floor plate. |
| Overworld | Pale salt ridges frame the paths. A warm, continuous line marks accessible branches. An embossed check marks cleared stops. | In a still image, distinguish reachable, cleared, passed, and mystery nodes without animation. |
| Settlement | Warm roof tiles and dry timber contrast with the cold dungeon. A repaired roof or taller chimney shows a building upgrade. | Recognize the Tavern and Blacksmith at night without reading their labels. |

**Audio cue.** Use the same three descending bell notes for the map opening, the Wickling’s warning, and the boss introduction. Thin out the music during exploration so footsteps and the direction of the bell remain audible. Start with one short original loop and one combat layer. Check that repeated pause and resume never restart the music.

**Asset scope.** Approve one corridor, one enemy animation, one four-portrait panel, and one map landmark together before producing a biome set. Test sprite direction changes during turns and under colored lights. Reuse stonework and props across the two opening dungeons, changing vertical direction, room shape, and lighting. Save additional themed asset sets for after the first route works.

## 5. Playable milestones

These milestones describe successive test builds. The full design remains the target.

| Build | Playable scope | Exit test |
| --- | --- | --- |
| 1. The bell encounter | One original 3D room, four static portraits, manual attacks, formation, pause, one spell, one intercept, three enemy behaviors | Win by interrupting the caller and again by defending against reinforcements. Check targeting and readability on both desktop platforms. |
| 2. The return trip | Brine Cells, two generated floors, designed boss room, settlement with rest, repair, supplies and recruitment, one reserve, save and reload | Leave mid-fight, swap in a reserve, resume the same damaged encounter, then compare a rested run. Verify every generated key is reachable before its door. |
| 3. The fork | Add Beacon Stair, both starting choices, all three second-row stops, forward-only map and automatic salvage | Attempt both starts, retreat, switch, and clear one. Confirm the other closes only on success. Repeat the entrance farming test. |
| 4. One complete area | Add the remaining Reach nodes, area boss, all five starting classes, creation, early perks, fixed building milestones and first upgrades | Finish both a safe and an elite route. Compare time, XP, reserve usefulness, and reward quality. Verify first-wipe recovery. |
| 5. Campaign proof | Two short alternative biome openings, one advanced class discovery, one unusual recruit, a biome choice, save checkpoints and Ironman | Carry a roster across areas. Verify an alternate path cannot skip a required building. Resume after a forced interruption without duplicating rewards. |
| 6. Full campaign | Expand to 10–12 possible biomes, 5–6 per run, all 13 buildings, final boss, legacy choices, difficulty tuning and full audio | Complete a campaign, begin New Game+, and verify only selected legacy benefits cross over. |

### Review before expanding content

1. **Failure economy.** Test the per-node reward limits and recovery plan. This affects map generation, saves, and the cost of every expedition.
2. **Failure state.** Test free recruitment when all roster slots are occupied. Balance resurrection fees and permanent trait risks against the availability of free recruits.
3. **Combat feel.** Try the handbell encounter before choosing final cooldowns, enemy counts, or animation budgets.
4. **Later tuning.** Set the starting race list, roster cap, reserve XP, level curve, and legacy allowances after testing a complete area.

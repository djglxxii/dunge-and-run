# Brine Cells playtest 1

The player completed all three floors without using tactical pause.

## Changes and follow-up

| Priority | Observation | Response |
| --- | --- | --- |
| Immediate | The bottom-center buttons made the combat controls confusing. | Removed the duplicate buttons so each action had one home, at first on the character cards. Strict turns later moved them to a single action bar for the active hero, and the cards now show status only. |
| Next playtest | Repeating basic attacks was enough to win. The player is considering removing tactical pause. | Combat now switches to turns on contact. Test basic attacks alone against a mix of interrupts, guarding, and heavy attacks. |
| Immediate | Any hero could act during the party’s turn. The player expected a strict initiative order. | Every hero and monster now rolls initiative once per encounter and acts alone in that order. Turning, fleeing, swapping, hazards and draughts spend the active hero’s action. A surprised side loses round one. |
| Immediate | Rear attacks looked unrestricted. | Label attack types, dim unavailable strikes and show ranged attack trails. Try switching to a ranged set from the rear. |
| Immediate | Combat felt dull without polished sound effects, and attacks lacked weight. | Every attack now winds up, lands, and leaves a beat. Hits hold the frame, shake the camera, flash and knock back the target, and show larger numbers for larger blows. Each weapon has a swing shape and synthesised swing and impact cues. Critical hits, blocks, misses, heals, and deaths have their own. Monsters rear back before lunging. Recorded or composed audio is still a later pass. |
| Immediate | With strict turns, twenty card buttons were on screen while only one hero could act. | One action bar for the active hero. Keys 1–4 are always attack, skill, cast, and Defend. Buttons show cost and expected damage on the selected foe. Cards show status only. |
| Immediate | Fights ran long and were decided by rolls the player could not see coming: a flat miss chance, an interrupt percentage, rare criticals. | Every monster has guard pips. Break them to stagger it: it drops its wind-up, loses a turn, and takes criticals. Frost’s interrupt roll, the Gaoler’s exposed state and the Crustguard’s flat resistance are gone. Rested attacks always land, within 15% of the preview. Monsters have less health and hit about half again as hard, so an ordinary fight is three to five hero actions. Study is no longer an action. |
| Immediate | Every encounter was a single monster. | Monsters now come in groups of up to four that share a tile and fight in two ranks. Melee monsters hold the front, two at most, and Wicklings attack from behind them. Only the sentry by each floor’s entrance stands alone. Health and damage per monster came down to pay for it. |
| Immediate | Playtest 2: far too easy. Ordinary fights lasted two rounds, stamina never ran out, the party was level 5 after one dungeon and level 12 by day 7, and monsters stood right at the stair of three small floors. | Five floors, each 27 tiles across with nothing posted within 16 steps of the stair. Monsters have about 2.4 times the health and hit less hard per blow. Stamina and mana refill after every fight and barely during one. Weapon attacks are cheap and light, skills and casts expensive and strong. Level 2 takes 500 XP, and the first boss gives 400. |
| Later floors | The layouts felt simple but appropriate for an opening dungeon. | Keep early puzzles straightforward. Evaluate variety as later areas are added. |
| Preserve | The visuals worked well. | Keep the current visual direction. |

## Questions for the next session

- Did the action bar make it obvious whose turn it was and what each key would do? Did you look at the cards at all during a fight?
- Do hits feel heavy enough? Is the pause on impact too long once you know the fight, and does the 2× or 3× enemy speed fix that?
- Were the damage previews right often enough to trust, and did an unexpected “Resist” teach you something?
- Did you plan around guard pips, or did staggers just happen? Was it worth using Frost or Crush for the break instead of the damage?
- Monsters hit harder now. Did a single blow ever feel unfair, and did the party need to guard the Gaoler’s sweep to survive?
- In a group, did you choose who to kill first? Was it clear which monsters melee could reach, and did ranged heroes go after the rear rank?
- Are ordinary fights the right length, and does the Gaoler outstay its welcome?
- Did a rear attack leave enough time to turn or escape? Was the transition back to real time clear?
- Did the turn-order strip make it clear who acts next? Did monsters acting between heroes make positioning feel riskier or just slower?

## The Fork party damage pass

The party dealt too much damage early on. This pass replaces the enemy buffs and escort trial. Enemies use their original stats and groups. Weapon power fell by 24–31%, Lunge and Frost by about 20%, and damaging two-turn casts by 15–16%. Healing, guard damage, critical multipliers, equipment bonuses and traps stay the same.

With `BRINE_RUNS=40 godot --headless -s tests/balance.gd`, both strategies use the same 40 map seeds and starting combat seeds. Both heal and drink draughts. The tactical party also uses skills, casts, Guard and rear-rank targeting. The comparison starts from the original Fork build. Clears count first-expedition boss kills.

| Route | Strategy | Mean hero actions per ordinary fight | Mean hero actions per boss encounter | Clears out of 40 |
| --- | --- | --- | --- | --- |
| Brine Cells | Basic | 5.7 → 6.9 | 29.8 → 37.7 | 32 → 19 |
| Brine Cells | Tactical | 5.4 → 6.2 | 25.8 → 37.4 | 36 → 38 |
| Beacon Stair | Basic | 5.3 → 6.7 | 13.0 → 17.0 | 39 → 39 |
| Beacon Stair | Tactical | 5.1 → 6.1 | 10.4 → 12.3 | 40 → 38 |

For the next human session, check whether a basic attack still drops a fresh Skitter too often, whether breaking guard feels worthwhile, and whether the Gaoler fight drags. Beacon Stair still has a high first-attempt clear rate in this sample.

## Build 4 • Saltglass Reach

The player considered the two starting dungeons similar apart from the bosses and was comfortable moving ahead. The opening balance stays unchanged.

The route test exercises all eight paths with forced wins to check map state and rewards. It also plays two full routes using the tactical simulator with seed 20001, a free reserve, Training Grounds and rest and repair before each upper dungeon.

| Route | Hero actions | Active XP | Reserve XP | Final relics |
| --- | ---: | ---: | ---: | --- |
| Brine Cells, Fog Buoy, Salt Vault | 149 | 840 | 235 | Breakwater, Gullhook, Salt Prism, Tide Crown |
| Beacon Stair, Stranded Crew, Glass Kiln | 116 | 940 | 370 | Sunstring, Gullhook, Kilnheart, Tide Crown |

The rested party spent 17 actions and took 18 damage at [Fog Buoy](fog-buoy.png), then in the other run spent 15 actions and took 70 damage at [Stranded Crew](stranded-crew.png). These two runs verify completion. Different starting encounters and initiative rolls limit comparisons of route difficulty. In human play, check whether the extra gems justify the safer branch, whether players notice the survivor’s damage bonus in the Kiln, and whether the Bell Diver’s call leaves enough time to turn toward the side passages.

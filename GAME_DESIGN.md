# Dungeon & Run

*Working title · Gameplay design notes*

[First design pass](DESIGN_PASS.md) covers open rules, a proposed first biome, art direction, and playable milestones. New proposals await review.

## Core idea

A first-person 3D dungeon crawler in the spirit of *Dungeon Master* and *Eye of the Beholder*. Assemble a party of up to four adventurers, fight monsters, improve skills through use, and hunt for better loot. Back at the settlement, choose who to bring and how to equip them for the next expedition.

### Narrative scope

Keep the story minimal. The main reason to push deeper into the campaign is to see what the party can become, what monsters it can defeat, and what treasure it can find.

## Campaign structure

The campaign is finite and culminates in a final boss. Each campaign visits 5–6 biomes from a pool of 10–12. At branching points, the player chooses which biome to visit next. Each biome has its own area map, where the player chooses a route through nodes toward the area boss.

Completing the campaign unlocks New Game+, a more difficult playthrough with additional unlocks.

### Campaign seeds

New campaigns receive an automatically generated seed. Players can view and share it or enter a custom seed at campaign creation. Using the same seed, game version, and generation settings reproduces the same starting world so players can compare strategies.

The seed fixes the starting conditions. Player choices can lead to different outcomes, and dungeon resets still generate fresh layouts.

### Campaign difficulty

Players can choose Easy, Normal, Hard, or Nightmare and customize individual gameplay modifiers. Candidate modifiers include enemy strength, loot abundance, recovery costs, and permanent death rules.

### Saving and loading

Standard campaigns support multiple save slots, quickload, and automatic checkpoint saves. Players can save manually or quicksave outside combat.

Optional Ironman mode maintains a single continuously updated campaign save. Players can resume the campaign but cannot reload earlier states.

### New Game+ legacy

Before starting New Game+, the player chooses a limited number of veteran adventurers, heirloom items, and permanent upgrades to carry into the next campaign.

## Expedition loop

Each expedition is a single node attempt. Whether the player completes the node or fails, they return to the home base before setting out again. This applies to every node type, including non-dungeon stops.

## World map and progression

Each area has an overhead map with two dungeons available at the start. The player chooses which to attempt first. Routes branch toward the area boss at the top of the map.

### Area map size

Routes grow longer as the campaign progresses. Players complete 4–6 nodes before the area boss in early biomes and 8–10 in later biomes. These counts include dungeon and non-dungeon stops along the chosen route. They exclude the boss and nodes on unchosen branches.

### Area map presentation

Each area map depicts its biome as a detailed overhead pixel-art landscape. Branching paths connect miniature dungeon landmarks and other stops, leading to a prominent boss landmark at the top. Atmospheric lighting and environmental animation reflect the biome, from rippling water and drifting clouds to vegetation swaying in the wind.

### Area map visibility

Players can see the entire area map from the start, including every branch, node type, and general reward category. Occasional mystery nodes show their location and connections but conceal their contents.

### Forward-only progression

After completing a node and returning home, the player can choose only among the next nodes connected by a forward route from that node. Returning home preserves the party’s position on the map. Completed nodes stay cleared for the rest of that map run. The player cannot backtrack, replay cleared nodes, or return to a branch they passed up.

### Failed attempts

A failed attempt leaves the node uncleared and the map position unchanged. After returning home, the player can retry the failed node with a recovered or newly assembled party, or choose another forward node available from the same position. If there is only one route, the player must retry that node to advance.

### Rewards and failure penalties

Outright defeat occurs when every deployed adventurer falls in combat. This is distinct from voluntary retreat. A fallen adventurer may be incapacitated or dead.

The party keeps everything it collected during a failed expedition, even if the dungeon later resets. Both defeat and voluntary abandonment must carry a meaningful cost. The penalty must preserve collected loot and discourage repeatedly looting a dungeon and abandoning the attempt.

### Voluntary retreat

Before defeating the mini-boss, the player can retreat from anywhere in the dungeon outside combat for the usual retreat penalties. During combat, the party must first disengage. Disengaging alone incurs no expedition retreat penalties. If the party then chooses to return to the settlement, the usual out-of-combat retreat rules apply.

### Dungeon completion and extraction

Defeating the mini-boss completes the dungeon objective. The party can continue exploring or return to the settlement from anywhere in the dungeon without retreat penalties. The automap still reveals only what the party discovers. Leaving closes the node for this map run and opens the next forward routes.

### Dungeon persistence after failure

After a failed attempt, every floor stays exactly as the party left it. Defeated enemies stay dead, opened doors stay open, and collected loot stays gone. The player can swap adventurers and buy supplies at the home base before retrying without losing that progress.

Resting the party at the home base or choosing a different node resets the unfinished dungeon. The reset affects only that dungeon. Completed nodes stay cleared for the map run.

### Dungeon resets and exploit prevention

A reset generates a fresh layout, enemy population, and loot while keeping the same dungeon theme and mini-boss. A handcrafted boss floor can retain its designed layout.

Each node has separate finite budgets for loot, experience, and skill progression for the current map run. Rewards already earned count against those limits across retries, rests, node switches, and dungeon resets. Guaranteed boss rewards remain reserved until completion, even if the party exhausts the other budgets.

Repeated failures, rests, or node switches must not let players farm unlimited rewards, reroll rare drops for free, or repeatedly earn a one-time unlock. Safeguards must still allow a party to regroup and retry.

### Node types

Following the example of *Cult of the Lamb*, the map mixes explorable dungeons with other stops. Players may choose a route for a particular reward or take a chance on an uncertain outcome.

| Node | What the party encounters |
| --- | --- |
| Dungeon | An explorable 3D dungeon ending in a mini-boss |
| Combat encounter | A single challenging fight in a setting unique to the stop. Victory earns the reward. |
| Resources or items | Special resources or items the party can collect |
| Unlock | An opportunity to unlock something new |
| Recruitment | A potential new party member |
| Random event | An outcome that may help or harm the party |

### Area themes

Each area has a distinct theme, like a biome. Every dungeon in the area incorporates that theme in some way.

## Home base

At the start of a campaign, the settlement name field comes prefilled with a name that fits the setting. Players can keep the default, type their own name, or roll through random suggestions until they find one they like. The chosen name identifies the settlement throughout the campaign.

Between node attempts, players can change their party lineup and visit unlocked buildings.

### Settlement presentation

The home base is an illustrated 2D village. Players click buildings to access their services. Each upgrade visibly changes the building so players can see how the settlement has grown.

Wandering villagers, drifting chimney smoke, flickering window lights, and changing weather bring the village to life.

### Passage of time

Expeditions and resting at the settlement advance the day/night cycle. The village reflects the time of day. Elapsed time affects merchant stock, the recruits available at the Tavern, and adventurer recovery.

### Buildings and services

| Building | Services |
| --- | --- |
| Tavern | Recruit adventurers |
| Inn | Rest and recover from fatigue |
| Blacksmith | Repair and upgrade equipment |
| Infirmary | Heal adventurers and treat injuries |
| Chapel | Resurrect fallen adventurers and remove curses |
| Sanitarium | Relieve stress and treat afflictions |
| General Store | Buy supplies and sell equipment |
| Mage Tower | Research spells and train in magic |
| Enchanter | Enchant equipment and reroll enchantments |
| Jeweler | Craft and socket gems |
| Training Grounds | Train in martial abilities and unlock or increase reserve XP |
| Apothecary | Craft potions and other consumables |
| Guild Hall | Manage the roster, invest in permanent upgrades, and visit the Hall of Heroes |

### Starting party

At campaign creation, players can start with a recommended party of four or create four custom adventurers. For each custom adventurer, players choose a starting race, class, portrait, and name.

### Tavern recruitment

The Tavern always offers free basic recruits so players can rebuild a party even with no gold. A basic recruit has a standard class, a starting race, and no special enhancements. Only advanced or enhanced recruits cost gold. The Tavern generates recruits randomly. Upgrades improve quality and expand the selection while keeping basic hires free.

The Tavern also occasionally offers unique named adventurers with handcrafted backgrounds, portraits, and traits.

### Recruit levels

Campaign progress through the biomes sets the baseline level range for new recruits. Tavern upgrades raise that range, and exceptional recruits can appear above the upgraded range. Basic recruits remain free as their starting levels rise.

### Roster capacity

The roster starts with eight slots shared by active and reserve adventurers. Guild Hall upgrades expand the roster. Unique named adventurers have additional dedicated slots.

The total roster has a finite cap, including dedicated slots. Playtesting will determine the maximum.

### Recruitment commitments and retirement

Once hired, an adventurer cannot be dismissed. They occupy a roster slot until death or retirement. Retirement ends their adventuring career and frees the slot. Retired veterans grant minor permanent bonuses to the settlement.

### Considering Retirement

Severe or repeated trauma can cause the *Considering Retirement* affliction. The adventurer announces their intention to retire. The player can accept the retirement or seek treatment at the Sanitarium through the usual affliction system. If treatment clears the affliction, the adventurer can continue their career.

Repeated trauma increases the chance that the adventurer will insist on retiring. Once retirement takes effect, it is irreversible. The usual roster and veteran bonus rules apply.

### Adventurer customization

Players can rename adventurers, change their portraits, assign nicknames, and select a title from those the adventurer has earned through gameplay achievements.

### Hall of Heroes

The Guild Hall keeps a permanent career record for every adventurer, including active party members, reserves, retirees, and the deceased. Each entry displays the adventurer’s portrait, detailed career statistics, and notable achievements. Where applicable, it also records causes of death, the reason for retirement, and any legacy bonuses the veteran granted the settlement.

### Building unlocks and upgrades

Buildings unlock automatically in a predetermined order as the campaign advances. Milestones can include rescuing an NPC or making a discovery. Every campaign route must provide the required milestones so players cannot miss a building by choosing a different branch.

Once a building opens, the player chooses which of its upgrades to pursue and when to invest in them.

## Inventory and equipment

Keep inventory management simple. The party shares one unlimited inventory. Items stack, sort, and group by category automatically.

Each adventurer has their own equipped gear and two quick-access slots for consumables such as potions and scrolls. During combat, adventurers can use only the consumables equipped in their own quick-access slots.

The prototype starts each adventurer with a Healing Draught and Smoke assigned. Players can change either assignment on the party sheet outside combat. Each slot can be used once per fight. Assigning an item never reserves or duplicates stock. The shared count drops when a hero uses the item.

Outside combat, each used slot automatically refills from the shared inventory if its assigned consumable is in stock. If the party runs out, the slot keeps its assignment and refills when supplies become available outside combat.

### Equipment slots

Each adventurer has 12 active equipment slots, separate from the two consumable slots. Body armor covers the torso and legs as a single piece.

| Slot | Equipment |
| --- | --- |
| Head | Helmets, hats, crowns |
| Body | Armor, robes |
| Hands | Gloves, gauntlets |
| Feet | Boots |
| Main hand | Weapons, wands |
| Off hand | Shields, weapons, magical focuses |
| Neck | Amulets, necklaces |
| Rings (2 slots) | One ring per slot |
| Belt | Belts, sashes |
| Trinket | Unique artifacts |
| Cloak | Cloaks, capes |

### Weapon switching

Each adventurer can equip two weapon sets, each with a main hand and an off hand. Only the active set supplies equipment bonuses and determines attack reach. Once on each of their own turns, an adventurer can switch sets without spending an action. Changing the contents of either set or swapping other gear requires being outside combat.

### Dual wielding

When an adventurer wields two weapons, a basic attack strikes with both weapons in one action. Each weapon consumes its own stamina cost. The off-hand strike has reduced accuracy and damage. Advancing dual-wielding skills progressively reduces both penalties.

### Loot and equipment sets

Equipment follows a *Diablo*-inspired loot system. Most gear rolls random attributes and enchantments, so two items of the same type can offer different benefits. Legendary items and artifacts are handcrafted, with distinctive effects that can change how an adventurer plays.

Equipping multiple pieces from the same set grants additional bonuses. The initial proposal is to keep sets small (two to four pieces), leaving room to mix in other gear.

#### Proposed rarity tiers

| Rarity | Color | Properties |
| --- | --- | --- |
| Common | White | Standard equipment |
| Uncommon | Green | Minor bonuses |
| Rare | Blue | Multiple magical properties |
| Epic | Purple | Powerful modifiers and special effects |
| Legendary | Orange | Unique abilities that shape a character’s build |
| Artifact | Gold | Exceptional properties and individual lore |

### Loot distribution

Biome, enemy type, and difficulty influence random equipment drops. Drops moderately favor the active party’s classes, but gear for other classes can still appear, including equipment for reserve adventurers and future recruits.

### Loot collection and salvage

The party automatically collects loot. Players can configure filters to salvage unwanted equipment as it drops. Salvage converts matching drops into crafting materials and adds them directly to the shared inventory. It applies only to new drops, never to gear already equipped or stored.

### Equipment customization

- Insert gems into socketed equipment to gain additional bonuses.
- Reroll enchantments at the Enchanter.
- Raise an item’s level at the Blacksmith using collected crafting materials.

Crafting materials pool automatically in the shared inventory. Equipment upgrades draw directly from that pool.

### Item level and upgrades

Item level is independent of rarity. Blacksmith upgrades raise item level while preserving existing enchantments and unique properties. Upgrades cost more at higher upgrade levels and for rarer equipment.

### Equipment durability and repairs

Equipment loses durability through normal use. Total party defeat causes significant additional wear. At zero durability, an item becomes ineffective until repaired, but it never breaks or disappears. The penalty is the cost of restoring it at the Blacksmith.

## Party formation

The party has four positions arranged in two rows.

| Row | Left | Right |
| --- | --- | --- |
| Front | Front left | Front right |
| Rear | Rear left | Rear right |

The player can bring up to four characters.

### Directional attacks

The direction of an incoming melee attack determines which adventurers are exposed. Attacks from the front or rear expose the corresponding row. Attacks from the left or right expose both adventurers on that side.

Flanking and rear attacks deal bonus damage. Defensive abilities let adventurers intercept attacks aimed at adjacent allies.

### Weapon reach and formation

Adventurers must face their targets to make melee attacks, fire ranged weapons, or cast offensive spells. Only abilities that explicitly cover other directions, such as Whirlwind or a radial spell, can hit enemies beside or behind the party without turning.

Rear-row adventurers can attack enemies in front of the party with ranged weapons, spells, and long-reach melee weapons such as spears and polearms. Shorter melee weapons cannot normally reach past the front row. Certain class abilities, racial traits, and enchanted weapons can override this restriction.

### Changing formation

Outside combat, the player can rearrange the party freely. During combat, two adventurers can swap positions only if both still have their actions available. The swap spends both actions and costs stamina. Other adventurers keep their remaining actions. Certain abilities allow immediate repositioning.

## Playable races

The roster includes traditional fantasy races at the start and more unusual races to discover as the campaign progresses. Offer a wide variety of short and small adventurers across both groups.

### Roster candidates

- Starting races under consideration include Humans, Elves, Dwarves, Halflings, Half-Orcs, and Gnomes.
- Potential unlockable races include Pixies, Goblins, Ratfolk, Lizardfolk, Minotaurs, Dark Elves, Dragonkin, and sentient Undead.

### Class access and skill affinities

Every race can pursue every standard class. Some advanced classes are exclusive to particular races. Racial affinities affect how quickly adventurers improve specific skills through use, while leaving all standard classes open.

### Physical size and racial modifiers

Races can grant bonuses and penalties to stats and resistances. All adventurers follow the same rules for movement, exploration, and environmental interactions. Race and size grant no special access or ways to bypass hazards.

### Equipment requirements and grip

Equipment eligibility depends on physical size and current attributes. Size also determines how many hands a character needs to wield a weapon. For example, a Halfling might need both hands to wield a longsword that a Human can use one-handed.

Extraordinary strength can overcome a weapon’s usual size restriction. A Pixie who drinks a Potion of Cloud Giant Strength can wield a greatsword with both hands while the effect lasts. These playful combinations are an intended part of the equipment system.

If a temporary effect expires and the wielder no longer meets the weapon’s requirements, the weapon stays equipped but cannot be used until the wielder meets those requirements again.

## Primary attributes

Dexterity covers both coordination and agility. Adventurers have seven primary attributes.

| Attribute | Influences |
| --- | --- |
| Strength | Melee damage, weapon requirements |
| Dexterity | Accuracy, initiative, ranged weapons, evasion, movement recovery, reflexes |
| Constitution | Health, endurance, physical resistance |
| Intelligence | Arcane magic, mana, spell effectiveness |
| Wisdom | Divine magic, healing, mental resistance |
| Charisma | Morale, recruitment, merchant prices |
| Luck | Critical hits, survival rolls, fortunate outcomes |

### Attribute scale

Typical starting scores fall around 30–50. Exceptional adventurers can reach 100 or higher in an attribute.

### Backgrounds and starting traits

Adventurers start with a background that grants minor bonuses, along with randomly generated positive and negative personality traits. Unique named recruits have handcrafted traits. All adventurers can develop additional traits through their experiences.

The game does not track relationships between adventurers. Serving together grants no friendship bonuses or rivalry penalties.

### Starting attributes

Each recruit’s class sets the range for each starting attribute. Roll each attribute randomly within its range, then apply the recruit’s racial modifiers.

During custom party creation, generate three attribute sets for each adventurer using the same class ranges and racial modifiers. The player chooses one set per adventurer, then distributes a small number of bonus points among that adventurer’s attributes.

### Attribute progression

Using related skills gradually raises an adventurer’s base attributes. For example, fighting with heavy weapons develops Strength.

Equipment and magical effects can grant bonuses while equipped or active. Rare potions, artifacts, and special encounters can also grant permanent attribute increases.

## Character progression

Adventurers have fixed classes, and individual skills improve through use. Designated promotions allow an adventurer to advance into a new class.

### Character levels and experience

Each active adventurer earns the full experience point (XP) reward for every monster defeated, regardless of party size. A Training Grounds upgrade lets each reserve adventurer earn a percentage of that reward. Further upgrades increase the percentage.

Earning enough XP raises an adventurer’s character level up to a maximum of 50. Individual skills continue to improve independently through use.

Levels are rare, and each one is an event. A new party reaches level 2 by defeating the boss of its first dungeon, not before. Each later level takes more XP than the one before it. Most of a dungeon’s XP comes from its boss, so clearing every group on the way speeds a level up without replacing the kill.

Character levels unlock new abilities and additional ability slots. Some equipment requires a minimum level in addition to its size and attribute requirements. Advanced class promotions can require both a minimum character level and proficiency in specific skills.

### Level-up rewards

Each level automatically increases maximum health, stamina, and mana according to the adventurer’s class. Class-specific abilities unlock at designated levels. Every five levels, starting at level 5, the player can choose one of three randomly offered perks. Because the prototype’s levels are so few, it offers a perk at every level instead. Eligible perks come from the universal pool and the pools for that adventurer’s race and class. Before choosing, the player can reroll all three offers once for free at each perk milestone.

### Starting classes

| Class | Role |
| --- | --- |
| Warrior | Melee combat and defense |
| Rogue | Precision damage and utility |
| Ranger | Ranged combat |
| Mage | Offensive and utility magic |
| Cleric | Healing and divine magic |

### Non-spellcaster abilities

Non-spellcasting classes learn both active and passive abilities as their skills improve. Active abilities cost stamina and have individual cooldowns measured in combat rounds. Adventurers can also discover rare abilities through training manuals, special encounters, and trainers.

Each non-spellcaster starts with two active ability slots and can unlock up to four total through progression. Basic attacks remain available separately. Learned passive abilities are always active and use no slots.

Adventurers can change equipped active abilities freely at the home base. In a dungeon, they can make changes only outside combat. Each change costs stamina and adds fatigue.

### Advanced classes

Potential later unlocks include Paladin, Necromancer, Berserker, Druid, and Bard.

As the player reaches new world maps, some advanced classes become available for recruitment at the Tavern. Others require an existing adventurer to meet specific skill requirements for promotion.

Certain advanced classes must first be discovered through play. Discovery opportunities include special map nodes, character rescues, hidden locations, and quests.

## Character resources

Each adventurer tracks five resources.

| Resource | Role |
| --- | --- |
| Health | Tracks physical damage and survival |
| Stamina | Fuels physical attacks, blocking, and abilities |
| Mana | Fuels spells and magical abilities |
| Stress | Tracks psychological strain and the risk of afflictions |
| Fatigue | Tracks accumulated exhaustion relieved by rest |

Food and drink are optional consumables that can restore resources or grant temporary bonuses. There are no hunger or thirst meters.

### Resource recovery in dungeons

Each combat round, adventurers automatically recover a percentage of their maximum stamina. Attributes modify the recovery rate, fatigue reduces it, and Defend grants a bonus. The per-round recovery is small. Stamina is a budget for one fight, not a pool that refills during it. Victory restores every adventurer’s stamina and mana in full, so each encounter starts from the same budget. Fatigue lowers the maximum over an expedition. Disengage leaves adventurers with their remaining stamina, which then regenerates in real time during exploration. Health requires healing and does not regenerate on its own.

Accumulated injuries lower the maximum health an adventurer can recover until the Infirmary treats those injuries. Spells and consumables can restore health only up to this reduced limit. Single-target healing spells let the player choose which conscious ally receives the heal. Area heals affect every ally in range without a choice. A channeled heal keeps its chosen ally; if that ally falls first, the player chooses again or cancels.

### Stress and resolve

As stress rises, the adventurer suffers progressively larger attribute penalties. When stress reaches its maximum, the adventurer makes a resolve check. The outcome determines whether they develop a psychological affliction or gain a heroic virtue.

### Afflictions, virtues, and permanent traits

Afflictions persist across expeditions until treated at the Sanitarium. Heroic virtues last until the current expedition ends. Repeated experiences can lead to permanent personality traits. For example, an adventurer who repeatedly shows courage under stress might become Brave, while repeated trauma might leave a lasting phobia.

### Fatigue

Adventurers accumulate fatigue through movement, combat, spellcasting, and other physical exertion. All spells generate fatigue. Healing spells follow the same fatigue rules as other spells, with no additional penalty for healing. Completing dungeon floors, finishing combat encounters, and suffering injuries also add fatigue. Standing idle adds none.

Fatigue penalties build in stages. As adventurers cross fatigue thresholds, stamina and mana regenerate more slowly, maximum stamina drops, and penalties to attributes and combat effectiveness increase.

The following thresholds are proposed for playtesting. Each stage retains the penalties from earlier stages.

| Fatigue | Condition | Additional effects |
| --- | --- | --- |
| 0–24% | Rested | None |
| 25–49% | Winded | Slower stamina and mana regeneration |
| 50–74% | Tired | Lower maximum stamina |
| 75–99% | Exhausted | Attribute and combat penalties |
| 100% | Completely drained | More severe penalties and a higher risk of injury |

### Fatigue recovery

Adventurers recover fatigue by resting at the home base or using consumables. Reserve adventurers also recover fatigue passively while the active party is on an expedition. Only a deliberate party rest at the home base triggers the rest-related dungeon reset. Using consumables and rotating in recovered reserves preserve the unfinished dungeon’s state.

## Spellcasting

The Mage is the starting generalist spellcaster. The Mage can learn and cast spells and use scrolls without choosing a school or tracking separate skills for each school.

Specialized caster classes may become available later in the campaign. A specialist could have an affinity for a school of magic while using the same basic casting rules.

### Preparing and casting spells

Spellcasters choose which spells to memorize from those they know. Each caster has a limited number of preparation slots.

Casting a prepared spell costs mana. Completing the spell starts its individual cooldown, measured in combat rounds. Once the cooldown ends, the caster can use the spell again if they have enough mana. Exceptionally powerful spells also have a limited number of uses per expedition.

### Learning spells

Spellcasters learn basic spells automatically as their magical skills improve. They can also learn spells from scrolls, books, and trainers or through research and upgrades at the Mage Tower. Rare and legendary spells can only be discovered through exploration.

### Changing prepared spells

Spellcasters can change their prepared spells freely at the home base. In a dungeon, they can change spells only outside combat. Doing so consumes a significant amount of mana and adds substantial fatigue.

### Spell scrolls

Inspired by *Baldur’s Gate 3*, spell scrolls offer two uses.

- **Cast immediately.** Any adventurer can attempt to cast the spell without preparing it. Insufficient magical aptitude introduces a chance of failure.
- **Learn permanently.** An adventurer whose spellcasting class can learn the spell may consume the scroll to add it to their known spells instead of casting it. The usual preparation limits apply.

### Scroll casting failure

Magical aptitude affects both the chance of failure and its severity. A minor failure leaves the scroll intact. A more serious failure destroys it. In the worst case, the scroll is destroyed and the caster triggers dangerous magical backlash.

## Combat

### Real-time exploration, initiative-order combat

The party and monsters roam the dungeon in real time. Time passes and monsters keep moving even when the player stands still. Contact occurs when a hostile monster occupies a tile directly next to the party, whether the party or the monster closed the distance. Contact immediately starts turn-based combat in the same first-person view. Only contact starts combat. Neither side can attack or cast offensive spells during exploration. Once engaged, weapon and spell range determine which ranks can attack and which ranks they can target.

Combat ends immediately when no hostile monster remains adjacent to the party. Real-time exploration resumes even if alerted reinforcements are approaching. If they reach the party afterward, contact starts a new encounter.

A brief visual and audio cue signals contact. Combat starts automatically without an Engage / Flee prompt. The combat interface shows the enemies involved, threat directions, the initiative order, and the current chance of a successful Disengage. On an adventurer’s turn, the player can act through the action bar or attempt to disengage.

Resolve surprise once at the start of each encounter with a contested roll. Approach direction, awareness, stealth, equipment noise, and whether the target is already alert all influence the outcome. Every combatant then rolls initiative once for the encounter. Adventurers add a random roll to a value derived from Dexterity. Monsters add the same roll to their species’ quickness. All adventurers and monsters share a single turn order, sorted from highest to lowest, which repeats every round.

Every member of the surprised side loses their turn in the first round. The ambushing side acts in its normal initiative order. From the second round on, everyone acts in initiative order.

Turns are strictly individual. An adventurer can act only when their place in the order comes up, and monsters act one at a time in the same order. The interface shows the round’s order at the top of the screen.

Each adventurer’s turn waits for the player, giving time to plan. This replaces tactical pause and its command queue.

### Actions per turn

Each adventurer gets one action on their own turn. Attacking, casting a spell, using a special ability, defending, or using an item each spends that action and passes the turn. For example, an adventurer who drinks a potion cannot also attack that turn.

Each enemy gets one action on its own turn, including fast creatures and bosses. Moving into attack range spends that action, so the enemy must wait until its next turn to attack.

Ending the turn with Space completes the active adventurer’s pending channeling action. Otherwise the adventurer **Defends**, gaining the same benefits as if the player had selected Defend directly.

**Defend** reduces incoming damage by a fixed percentage, increases armor, block chance, and evasion, and grants extra stamina recovery. It lasts until that adventurer’s next turn. The same rule applies to every class.

Weapons differ in damage, stamina cost, accuracy, critical chance, and special properties. There is no attack speed stat. Dual wielding, exceptional abilities, and special equipment can grant additional strikes within a single action.

Basic attacks cost one action and have no cooldown. They cost very little stamina and do little damage: they are what an adventurer does while recovering, not how a fight is won. Skills and multi-turn abilities deal several times as much and take a quarter to two fifths of the bar, so a fight allows only a few of them. Weapon type and weight determine the stamina cost. An adventurer with insufficient stamina can still make a basic attack, but accuracy and damage are reduced. This penalty depends on current stamina and is separate from fatigue. The player clicks a character’s weapon to trigger each attack.

Victory immediately resets ability and spell cooldowns. After a successful Disengage, remaining cooldowns stay frozen during exploration and resume counting down in the next encounter. Neither outcome restores spent expedition uses.

### Guard and stagger

Every enemy has a small number of guard pips shown under its health bar. Each hit that lands breaks some. Light weapons break one, heavy weapons and power strikes two, and dedicated guard-breaking abilities and big two-turn abilities three or four. An attack made without enough stamina breaks none.

When the last pip breaks the enemy is staggered. It drops any ability it was preparing, loses its next turn, and takes every hit as a critical until that turn passes. It then recovers with its guard restored. Guard does not come back any other way during a fight, so chipping at a tough enemy is never wasted. Some enemies spend their own guard on their heaviest attacks, which gives the party an opening after weathering one.

Stagger is the one shared answer to a dangerous wind-up. Action buttons show how much guard a hit will break and say when it will finish the job, so the choice between raw damage and setting up a stagger is always visible.

Damage has a small spread, 15% either side of the listed value, and the preview shows the range. A rested attacker always hits. One hit in ten is a critical for double damage.

### Status effect durations

Each status effect defines its own duration.

- Combat effects last a set number of rounds or until the encounter ends. Any remaining combat effects expire when combat ends, including after a successful Disengage.
- Timed effects count down in rounds during combat and in real time during exploration. Carry the remaining duration across transitions in either direction. Time spent choosing actions does not count.
- Lasting afflictions persist until treated or removed.

### Multi-turn abilities and interrupts

Adventurers and enemies can use physical and magical abilities that take multiple turns to complete. While an ability is in progress, an opponent can spend its normal action on its own turn to attempt an interrupt.

Starting a multi-turn ability spends one action. On each subsequent turn, channeling automatically reserves the character’s action. The player can use the action bar to continue, complete, or cancel the ability in the desired order. Continuing or completing spends the reserved action. A reserved action remains unspent until resolved, so the player can still cancel before ending the turn.

While an enemy channels, show only that it is preparing an ability. Keep the ability name, effect, timing, targets, interruptibility, damage range, and affected tiles hidden, including on hover.

Once applied, stun and incapacitation cancel both physical and magical channeling. Silence cancels only magical channeling. A resisted effect leaves channeling intact. No additional interrupt roll is required. Ordinary damage alone cannot interrupt channeling.

The prototype handles interrupts through [guard and stagger](#guard-and-stagger) rather than a roll: breaking a channeling enemy’s guard cancels the ability. The rest of this section describes dedicated interrupt effects such as silence, which remain a later addition. Each dedicated interrupt ability has a base chance of success. The acting character’s skill level and relevant attributes modify that chance, as does the target’s interrupt resistance. Particularly powerful enemies have higher resistance. Show the final success percentage before the player commits the action. A failed attempt spends the action and leaves the ability in progress.

A successful interrupt cancels the pending effect. The interrupted actor loses the actions already spent and the full mana or stamina cost. Only completing a limited-use spell or ability consumes an expedition use. The interrupted ability incurs no cooldown, so the actor can try again next turn if it still meets the requirements.

On their turn, a character can voluntarily cancel channeling. Cancelling is a sacrifice: it ends that character’s turn and refunds only half of the original mana or stamina cost. It does not consume an expedition use. An interrupt, by contrast, costs the full amount.

Turning or failing a Disengage attempt pauses all party members’ channeling for that round. They keep their progress and can resume on their next turn. A successful Disengage cancels all channeling by the party.

On victory, cancel the party’s unfinished offensive abilities and refund their full mana or stamina cost. Beneficial abilities such as healing and buffs complete automatically. This rule takes precedence over retargeting when the last enemy falls.

If the target of a single-target ability dies during channeling, the caster or attacker can choose another valid target when the ability completes. The player chooses for adventurers. Area-of-effect abilities resolve on the originally selected tiles, even if the occupants change.

### Selecting enemies

The player clicks an individual enemy in the 3D dungeon view, even when several enemies share a tile. Keyboard controls also let the player cycle through enemies. The selected enemy stays targeted across actions and turns until defeated or replaced by another selection. Choosing an attack or ability highlights valid targets based on party facing, the adventurer’s reach and position, and any exceptions specified by the ability. Selecting an enemy does not override those restrictions.

### Environmental actions in combat

An adventurer can spend one action to operate a combat-relevant object, such as a lever, trap, or destructible object. Where the encounter supports it, the player can slam a gate or door on a monster in the doorway or trigger a floor trap under a monster occupying its tile. Looting and ordinary dungeon interactions remain available only during exploration.

### Friendly fire

All area-of-effect attacks can harm allies, including spells and explosives. Environmental hazards can also harm the party. Before the player commits to a targeted area attack, the preview highlights affected tiles and identifies allies at risk. Perks can reduce friendly-fire damage, and certain abilities inherently protect allies from their effects.

## Injury, death, and resurrection

Adventurers can become incapacitated, suffer lasting injuries, or die depending on the circumstances.

In the prototype, a hero who falls during combat stays down until the party wins that encounter. After pending heals resolve, each hero who fell in the fight returns at 1 HP with venom cleared and the Injured condition. Each fall reduces maximum HP by 10, up to a total penalty of 30. The Infirmary clears injuries. Escape and defeat grant no automatic revival, and a hero who entered combat unconscious remains down.

### Resurrection limits

Each adventurer has a finite number of resurrections. Successive resurrections at the Chapel cost more gold and carry a greater chance of gaining a permanent negative trait. Rare items or Chapel upgrades can extend the limit. If an adventurer dies with no resurrections remaining, the death is permanent.

## Dungeon exploration

### Enemy scaling

Each biome has its own enemy level range. Map depth, elite status, dungeon modifiers, and the selected campaign difficulty further shape encounter difficulty. Enemy levels do not scale with the active party’s level.

### Enemy behavior

Enemy type determines how a creature behaves in the dungeon. Some patrol routes, defend territory, or wait in ambush. Others actively hunt the party. When threatened, enemies may flee or call for reinforcements.

Each monster chooses among valid targets according to its intelligence and behavior. Attack direction, reach, and party formation determine which adventurers it can target. Adventurers can influence that choice with abilities such as Taunt or protect an ally with Guard.

During combat, nearby monsters can become alerted by combat noise, calls for assistance, or line of sight. Alerted monsters can advance on enemy turns and join the encounter. Reinforcements receive the usual flanking and rear-attack bonuses without a new surprise roll. Each newcomer rolls its own initiative and joins the order. A newcomer that sorts ahead of the current turn waits until the next round. Unaware monsters remain frozen until alerted or until real-time exploration resumes.

During combat, enemies approach until they can attack, then hold their position. They do not circle the party to flank it. Ambushers and reinforcements can still attack from the side or rear if they approach from those directions.

### Enemy variants

Dungeons feature standard enemies, elite variants with randomized magical modifiers, unique named enemies, and handcrafted bosses.

Candidate elite modifiers include Vampiric (heals when dealing damage), Molten (leaves burning ground), Frozen (slows attackers), Armored (increases physical resistance), Summoner (calls additional enemies), Frenzied (deals more damage as health falls), and Explosive (detonates on death).

### Enemy respawning

Defeated enemies stay dead until the dungeon resets. Active sources such as summoners, nests, and magical portals can produce new enemies. Destroying a source stops further spawns from that source.

One proposed safeguard against farming is to grant no loot or skill progression for fighting summoned enemies.

### Bestiary

Each creature type has an illustrated entry that fills in progressively through encounters, combat observations, and kills. Entries include a portrait, name, attributes, habitat, observed abilities, resistances, vulnerabilities, lore, kill count, and discovered loot. Learning about an ability does not reveal which ability an enemy is currently channeling.

Combat automatically reveals individual resistances and vulnerabilities as the party encounters them. For example, if a creature resists fire damage, a fire attack reveals that resistance while leaving its other traits unknown. Optional abilities can speed up discovery.

The bestiary permanently records each discovery by creature type. Hovering over another creature of that type in a later encounter shows the resistances and vulnerabilities already discovered.

### Enemy formations and tile occupancy

Creature size determines how many enemies can share a tile and how much space a creature occupies. Enemies can form ranks so melee fighters protect ranged attackers and spellcasters behind them.

The prototype’s first floors use the simplest version of this. A group shares one tile, moves together, and holds at most four creatures in two ranks of two. Only creatures that can attack from behind are placed in the rear rank, so no member of a group is ever left without a way to act. A rear-rank creature can strike any adventurer and cannot be reached by melee while its front rank stands. The first floor has a lone sentry and pairs. The second adds groups of three, and the third and fourth are mostly groups of three and four. No group is posted within sixteen steps of the stair, and groups are spread apart so one fight does not draw in the next. An ordinary group should take five or six rounds.

The following limits are proposed for playtesting.

| Creature size | Occupancy |
| --- | --- |
| Small | Up to four per tile |
| Medium | Up to two per tile |
| Large | One per tile |
| Huge | One creature spans multiple tiles |

### Lighting

Light sources in the environment determine how bright each part of a dungeon is. The party can illuminate dark areas with torches, magical lights, and enchanted equipment. None of these light sources require consumable fuel.

### Automap

The map automatically reveals explored tiles on each dungeon floor and records doors, stairs, and landmarks as the party discovers them. Players can place their own markers on the map.

### Movement

The party moves one grid square at a time and turns in 90-degree increments. Steps and turns animate smoothly between fixed positions and facing directions, as in *Legend of Grimrock*. There is no free-look mode.

### Movement during combat

Once combat begins, the party is locked on its current tile. On any adventurer’s turn, the party can turn 90 degrees left or right or turn 180 degrees to face behind it. Turning spends the active adventurer’s action. Swapping positions also spends the active adventurer’s action and costs stamina from both adventurers. The partner keeps their own turn. To flee, the party must attempt **Disengage**. Turning alone never breaks engagement.

### Disengage

Party attributes, enemy types, fatigue, and injuries determine the chance of escape. The party can disengage from both dungeon mini-bosses and area bosses, but the chance of success is significantly lower. Certain abilities and consumables improve the odds or guarantee escape.

Any adventurer can attempt Disengage on their turn. On failure, that adventurer’s action is spent and the initiative order continues. Each failure improves the odds of subsequent attempts in the same encounter, including boss fights.

If enemies or obstacles block every escape route, Disengage is unavailable until a route opens. On success, the party retreats several tiles along the nearest clear route and real-time exploration resumes. For a brief period, enemies cannot re-engage the party. The player can use that time to regroup, continue exploring, or abandon the expedition.

### Dungeon size and expedition length

Dungeon size varies with biome progression, difficulty, and node type. The area map shows an estimated dungeon size before the player enters.

Even an introductory dungeon has at least five floors: four generated and one for the boss. Generated floors are large enough that the party walks for a while before it meets anything.

Initial playtesting targets are 15–30 minutes for most ordinary dungeons and 30–45 minutes for larger elite dungeons.

### Multiple floors and generation

Each dungeon spans multiple floors. The party might descend into underground chambers or climb through a castle or tower. In either direction, the final floor is the destination.

The game procedurally generates the floors leading up to the mini-boss. The final floor has a more deliberate layout that brings out the dungeon’s theme and sets up its mini-boss encounter. It can be fully handcrafted or combine a designed layout with procedurally varied elements.

### Puzzles and encounters

Keep puzzles simple. Examples include finding a key to unlock a door and activating a pressure plate to open a passage.

### Boss encounters
Bosses take one action per turn, including during phase changes. Each encounter can combine powerful abilities, multi-target attacks, passive effects, reinforcements, and distinct phases to challenge a party of four.

Each dungeon ends with a mini-boss whose unique abilities give the fight a distinct identity while keeping the mechanics straightforward.

Area bosses and the final campaign boss feature more elaborate encounters with multiple combat phases. Each area boss draws on its biome’s theme for the closing battle of that map.

### Boss rewards

Defeating a boss guarantees high-quality loot. Rewards can also include equipment unique to that boss, rare crafting materials, and permanent unlocks.

## Visual direction

[Three gameplay mockups](concepts/README.md) explore the proposed visual direction for the dungeon, settlement, and area map.

### First-person dungeons

Dungeons use fully 3D environments with detailed pixel-art textures. Enemies appear as richly animated 2D sprites within the 3D world.

Preserve the look of early 1990s dungeon crawlers while using a richer color palette, dynamic lighting and shadows, bloom, fog, particles, and modern spell effects.

### Dungeon interface

The first-person 3D view fills most of the screen. A compact, ornate party panel in the lower right mirrors the party’s 2×2 formation. The minimap sits in the upper right. Character cards report status only: portrait, health, stamina and mana, the weapon in hand, and conditions. Clicking the weapon name switches weapon sets. Contextual hints and feedback sit at the bottom of the view.

During combat, an action bar runs along the bottom of the screen beside the party panel. It names whose turn it is and offers that adventurer’s four actions as large buttons: weapon attack, class skill, multi-turn ability, and Defend. Keys 1–4 always match the buttons from left to right, so the same key means the same kind of action on every turn. Each button shows its cost and, where it applies, the expected damage against the selected enemy. The estimate counts only the resistances and vulnerabilities the party has already discovered.

The buttons change with the decision at hand. When a heal needs a target they become the four party members. While an ability is held they become Release and Cancel. A smaller row below holds weapon switching, Study, turning left or right, turning 180°, and Flee with the current Disengage success chance. On an enemy’s turn the bar names the acting monster. A strip at the top of the screen lists the round’s initiative order. The bar disappears when real-time exploration resumes.

### Character panel information

Each adventurer’s panel shows a portrait, health, stamina and mana bars, weapon icons, cooldown indicators, and active status effects. Compact indicators show stress and fatigue. Hovering over an indicator reveals more detail.

A subtle illuminated border marks the adventurer whose turn it is. Every other adventurer’s action buttons stay dim until their turn comes up. A distinct channeling indicator marks a reserved action. Portraits and health bars remain fully visible in every state.

### Combat feedback

Every attack plays out in three beats: a wind-up, the moment of contact, and a short pause before the next turn. Damage, the floating number, and the health bar all change on contact, never before. On a hit the game holds the frame for an instant while the camera shakes and the struck enemy flashes white and recoils. Heavy blows, critical hits, and kills hold longer and shake harder. Health bars keep a pale trail of the damage just taken. A defeated enemy flares, then sinks and fades. Input waits while an action plays out.

Each weapon has its own swing and impact sound: a wide chop for an axe, paired slashes for daggers, a streak for an arrow, a travelling bolt for a spell. Larger hits show larger numbers. Critical hits get their own label, flash, and chime. Breaking an enemy’s guard announces “Staggered” over it with a shattering sound, and the enemy slumps and dims until it recovers. A hit that reveals a resistance or vulnerability labels it.

Enemies act one at a time. A monster rears back and then lunges, and its blow lands when the lunge connects, so the player sees every attack coming. Damage to the party shakes the screen, reddens its edges, and shows the amount over the wounded adventurer’s card. A subtle highlight identifies the acting enemy. Players can adjust enemy turn animation speed in settings without affecting action order or outcomes.

During combat, enemies display health bars and status icons. Hovering over an enemy reveals its name, level, numerical health, and active status effects. Resistances and vulnerabilities remain hidden until discovered through gameplay. Hovering never reveals additional details about a channeled ability.

Floating damage numbers use color to distinguish damage types. Hit effects, distinct critical-hit animations, and enemy health bars show the results of attacks. Players can review events in a collapsible combat log and customize which visual cues appear, including turning off floating numbers.

### Character portraits

Adventurers have detailed, static pixel-art portraits. Their expressions and appearance stay consistent during combat and as their condition changes.

## Platform and engine

The game will run as a standalone desktop application on Windows and Linux, built with Godot 4 and GDScript.

### Resolution and display

The game adapts to different resolutions and aspect ratios, including ultrawide displays. Players can choose windowed or borderless fullscreen mode and adjust the interface scale independently of the game resolution.

The suggested reference resolution for interface design is 1920 × 1080.

## Controls

The game supports keyboard and mouse only. Players can customize keyboard and mouse bindings, including shortcuts for individual character actions. Players can also enable clickable movement arrows on the dungeon screen.

## Music and sound

Pair original, retro-inspired fantasy melodies with modern instrumentation. Give each biome a distinct musical identity. Keep exploration music subdued so the player can hear distant footsteps, dripping water, creaking doors, and nearby creatures.

The score responds to encounters, shifting from exploration music into combat themes. Boss fights have dedicated themes.

### Character voices

Adventurers make nonverbal sounds of exertion, pain, and death. There is no spoken dialogue or narration.

## Design references

| Reference | What to draw from it |
| --- | --- |
| *Dungeon Master* and *Eye of the Beholder* | First-person dungeon crawling and the visual style of the era |
| *Darkest Dungeon* | Recruiting adventurers at a persistent home base |
| *Escape the Mad Empire* | Two starting dungeons and branching routes toward an area boss |
| *Cult of the Lamb* | A mix of dungeon, reward, recruitment, and event nodes that influence route choices |

## Still open

- How far the party falls back and how long enemies must wait to re-engage
- The base stamina recovery percentage, attribute and fatigue modifiers, and Defend bonus

- Which races are available at the start and how players unlock additional races
- How many veterans, heirlooms, and permanent upgrades can carry over into New Game+
- What determines incapacitation, lasting injury, or death
- Starting resurrection limit, cost increases, trait odds, and extension amounts
- What happens if the party falls while exploring after defeating the mini-boss
- How much more severe a full-party defeat should be than retreat, whether skill gains survive failure, and how to prevent farming across resets

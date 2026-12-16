extends SceneTree
var g
var fails = 0


func check(ok, what):
	if not ok:
		fails += 1
		push_error(what)
	else:
		print("PASS ", what)


func advance(seconds):
	for i in ceili(seconds * 30):
		if not g.done:
			g.tick(1. / 30.)


# Fix the initiative order: the listed heroes first, then every awake monster.
func rig(heroes = [0, 1, 2, 3], surprise = 0):
	var entries = []
	var score = 40.
	for h in heroes:
		entries.append({"hero": h, "init": score})
		score -= 1
	for e in g.enemies:
		if e.hp > 0 and e.awake:
			entries.append({"foe": e, "init": score})
			score -= 1
	g.surprise = surprise
	g.arrange(entries)


func fresh(heroes = [0, 1, 2, 3]):
	if g:
		g.free()
	g = load("res://scripts/game.gd").new()
	g.combat_rng.seed = 42
	root.add_child(g)
	g.set_process(false)
	advance(.04)
	if heroes:
		rig(heroes)


# Pass every hero turn with End Turn until it is hero h's turn again.
func until_hero(h):
	for i in 400:
		if not g.engaged or g.active_hero() == h:
			return
		if g.choice():
			g.end_turn()
		else:
			advance(.25)


func sorted(queue):
	for n in queue.size() - 1:
		if queue[n].init < queue[n + 1].init:
			return false
	return true


func _initialize():
	await process_frame
	fresh([])
	var heroes = g.queue.filter(func(x): return x.has("hero"))
	check(
		g.engaged and g.round_no == 1 and g.queue.size() == 6 and heroes.size() == 4 and sorted(g.queue),
		"Contact rolls one initiative order for every combatant"
	)
	var dexterous = true
	var quick = true
	for n in 200:
		var roll = g.initiative({"hero": 0})
		dexterous = dexterous and roll >= 11 and roll < 20.1
		roll = g.initiative({"foe": {"kind": 2}})
		quick = quick and roll >= 14 and roll < 23.1
	check(dexterous and quick, "Initiative is Dexterity / 4 or monster quickness plus d10")

	fresh()
	check(g.active_hero() == 0 and g.choice(), "Highest initiative acts first")
	var life = g.target.hp
	var energy = g.energy[1]
	g.act(1, g.target)
	check(
		g.target.hp == life and g.energy[1] == energy and g.active_hero() == 0,
		"Only the active hero can act"
	)
	g.act(0, g.target)
	check(g.target.hp < life and g.active_hero() == 1, "Acting passes the turn to the next hero")
	var hp = g.hp.duplicate()
	advance(120)
	check(g.hp == hp and g.active_hero() == 1, "Waiting on a decision never advances combat")
	g.move(2, 0)
	check(g.tile == Vector2i(4, 6), "No combat movement")
	g.end_turn()
	check(g.guarding.has(1) and g.active_hero() == 2, "End Turn defends with the active hero only")
	g.move(0, 2)
	advance(.3)
	check(g.facing == 2 and g.active_hero() == 3, "About-face spends the active hero’s action")
	g.act(3, g.enemies[0])
	check(g.active_hero() == 3, "Offensive spells require facing")
	g.end_turn()
	check(g.enemy_side and g.acting == g.enemies[0], "Monsters take their own turns in order")
	advance(4)
	check(g.round_no == 2 and g.active_hero() == 0, "Round two returns to the top of the order")
	check(g.guarding.has(1), "Defend lasts until the hero’s next turn")
	g.move(0, 2)
	advance(.3)
	check(g.active_hero() == 1 and not g.guarding.has(1), "Defend ends when the hero acts again")

	fresh()
	g.swap(0, 2)
	check(
		g.order[0] == 2 and g.energy[0] == 90 and g.energy[2] == 90 and g.active_hero() == 1,
		"Swap spends only the active hero’s action"
	)
	g.swap(2, 3)
	check(g.order[2] == 0 and g.active_hero() == 1, "Swap must include the active hero")
	g.switch_set(2)
	check(g.weapon(2) == "Bolt", "Weapon switches wait for the hero’s turn")
	rig()
	g.act(0, g.target)
	check(g.available(0), "Rear melee blocked")
	g.switch_set(0)
	g.switch_set(0)
	g.act(0, g.target)
	check(g.weapon(0) == "Bow" and g.active_hero() == 1, "One free switch enables rear bow")

	fresh([2, 0, 1, 3])
	g.start_cast(2)
	g.act(4)
	until_hero(2)
	check(
		g.round_no == 2 and g.channel.has(2) and g.ready_for(2) and g.mana[2] == 72,
		"Guard protects a reserved cast until Brom’s next turn"
	)
	g.cancel_cast(2)
	check(
		g.available(2) and g.mana[2] == 72 and g.charges[2] == 3,
		"Cancel preserves action and charge only"
	)
	g.start_cast(2)
	g.hp[3] = 8
	until_hero(3)
	g.start_cast(3)
	g.pick_ally(3)
	g.damage_enemy(g.enemies[0], 999, 0, "Melee")
	g.damage_enemy(g.enemies[1], 999, 1, "Melee")
	check(
		not g.engaged and g.mana[2] == 72 and g.hp[3] == 68 and g.charges[3] == 2,
		"Victory refunds offense and completes heals"
	)
	check(g.queue.is_empty() and g.active_hero() < 0, "Victory clears the initiative order")
	g.act(0, g.target)
	g.move(0, 0)
	advance(.4)
	g.move(0, 0)
	advance(.4)
	check(g.cleared and g.loot, "Loot after clearing")

	fresh([1, 0, 2, 3])
	g.act(1, g.target)
	check(
		g.energy[1] == 82 and g.spent.has(1) and g.active_hero() == 0,
		"Dual wield spends both costs in one action"
	)
	g.energy[0] = 0
	g.act(0, g.target)
	check(g.spent.has(0) and g.energy[0] == 0, "Low stamina attack still permitted")

	fresh()
	g.failures = 10
	g.cooldown[1] = 2
	g.flee()
	check(not g.engaged and g.grace > 0 and g.cooldown[1] == 2, "Escape preserves cooldowns")
	advance(1)
	check(not g.engaged and g.cooldown[1] == 2, "Escape protection and frozen cooldowns")

	fresh()
	g.failures = -20
	g.flee()
	check(g.engaged and g.failures == -19 and g.active_hero() == 1, "Failed flee spends one action")

	fresh()
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		g.spawn(2, g.tile + d, 42, 0.)
	g.flee()
	check(g.odds() == 0 and g.active_hero() == 0, "Surrounded party cannot flee")

	fresh([])
	rig([0, 1, 2, 3], -1)
	check(g.enemy_side and g.round_no == 1, "Ambushed party loses round one")
	hp = g.hp.duplicate()
	advance(4)
	check(g.round_no == 2 and g.active_hero() == 0 and g.hp != hp, "Party acts from round two")
	fresh([])
	rig([0, 1, 2, 3], 1)
	for h in 4:
		g.end_turn()
	check(
		g.round_no == 2 and g.active_hero() == 0 and g.enemies[0].turns == 0,
		"Surprised monsters lose round one"
	)

	fresh([0, 2, 1, 3])
	g.act(4)
	g.start_cast(2)
	until_hero(0)
	g.end_turn()
	g.end_turn()
	check(
		g.charges[2] == 2 and not g.guarding.has(2) and not g.channel.has(2) and g.active_hero() == 1,
		"End Turn completes a reserved action exactly once"
	)

	fresh()
	for i in 400:
		if g.enemies.size() == 4:
			break
		if g.choice():
			g.end_turn()
		else:
			advance(.25)
	check(g.enemies.size() == 4, "Bell calls reinforcements")
	g.enlist()
	check(
		g.queue.filter(func(x): return x.has("foe")).size() == 4 and sorted(g.queue),
		"Reinforcements roll initiative and join the order"
	)
	until_hero(0)
	var steps = g.enemies[2].tile
	advance(30)
	check(g.enemies[2].tile == steps, "Reinforcements wait while choosing actions")
	var active = g.current
	g.spawn(2, Vector2i(4, 8), 38, 0.)
	g.enemies.back().awake = true
	g.enlist()
	check(sorted(g.queue) and is_same(g.queue[g.turn_at], active), "Joining keeps the active turn")

	fresh([0, 2, 1, 3])
	g.start_cast(0)
	g.disable_cast(0, "Silence")
	check(g.channel.has(0), "Silence leaves physical channeling intact")
	g.disable_cast(0, "Stun")
	check(
		not g.channel.has(0) and g.energy[0] == 76 and g.cooldown[0] == 0,
		"Stun interrupts without a second roll"
	)
	g.start_cast(2)
	g.disable_cast(2, "Silence")
	check(
		not g.channel.has(2) and g.charges[2] == 3 and g.mana[2] == 72,
		"Silence cancels magic without consuming a charge"
	)

	fresh([2, 0, 1, 3])
	g.start_cast(2)
	g.act(4)
	until_hero(2)
	g.move(0, 2)
	advance(.3)
	check(g.channel.has(2) and g.charges[2] == 3 and g.active_hero() == 0, "Turning suspends a cast")
	g.flee(true)
	check(
		not g.channel and g.smoke == 0 and not g.engaged,
		"Smoke consumes a charge and ends channeling"
	)

	fresh([1, 0, 2, 3])
	g.start_cast(1)
	g.act(4)
	until_hero(1)
	var health = g.hp.duplicate()
	g.progress(1)
	check(
		g.hp[0] == health[0] - 5 and g.enemies[0].hp == 131,
		"Volley hits original tile and adjacent allies"
	)

	fresh([2, 0, 1, 3])
	g.start_cast(2)
	g.act(4)
	until_hero(2)
	g.damage_enemy(g.target, 999, 1, "Melee")
	g.progress(2)
	check(g.retarget == 2 and g.channel.has(2), "Dead target requires a new selection")
	g.select_target(g.enemies[1])
	g.progress(2)
	check(g.enemies[1].hp == 16 and g.charges[2] == 2, "Retargeted Flare respects fire resistance")

	fresh([3, 0, 1, 2])
	g.hp[0] = 50
	g.hp[1] = 20
	g.act(7)
	check(
		g.ally_pick == "mend" and g.active_hero() == 3 and g.mana[3] == 100,
		"Mend waits for an ally choice"
	)
	g.act(7)
	check(g.ally_pick == "" and g.active_hero() == 3, "Pressing Mend again cancels the choice")
	g.act(7)
	g.pick_ally(2)
	g.hp[3] = 0
	g.pick_ally(3)
	g.hp[3] = 68
	check(
		g.ally_pick == "mend" and g.hp[2] == 52 and g.active_hero() == 3,
		"Mend refuses unhurt and fallen allies"
	)
	g.pick_ally(0)
	check(
		g.hp[0] == 85 and g.hp[1] == 20 and g.mana[3] == 84 and g.active_hero() == 0,
		"Mend heals the chosen ally, not the most wounded"
	)

	fresh([3, 0, 1, 2])
	g.start_cast(3)
	check(g.ally_pick == "grace" and not g.channel.has(3), "Grace waits for an ally choice")
	g.pick_ally(0)
	check(
		g.channel.has(3) and g.channel[3].ally == 0 and g.mana[3] == 72 and g.active_hero() == 0,
		"Grace can reserve a heal for an unhurt ally"
	)
	until_hero(3)
	g.hp[0] = 30
	g.hp[1] = 10
	g.progress(3)
	check(g.hp[0] == 90 and g.hp[1] == 10 and g.charges[3] == 2, "Grace heals its chosen ally")

	fresh([3, 0, 1, 2])
	g.start_cast(3)
	g.pick_ally(1)
	until_hero(3)
	g.hp[1] = 0
	g.hp[0] = 40
	g.end_turn()
	check(
		g.ally_pick == "grace" and g.channel.has(3) and g.active_hero() == 3,
		"Grace asks again when its ally falls"
	)
	g.pick_ally(0)
	check(g.hp[0] == 100 and not g.channel.has(3), "Grace completes on the new ally")

	var outcomes = {}
	for attempt in 24:
		fresh([2, 0, 1, 3])
		g.combat_rng.seed = attempt
		var bell = g.enemies[1]
		bell.wind = 1
		g.act(6, bell)
		outcomes[bell.wind] = true
		if outcomes.size() == 2:
			break
	check(outcomes.size() == 2, "Interrupt can succeed or fail")
	g.free()
	await create_timer(.6).timeout
	quit(fails)

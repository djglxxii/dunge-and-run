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


func fresh():
	if g:
		g.free()
	g = load("res://scripts/game.gd").new()
	g.combat_rng.seed = 42
	root.add_child(g)
	g.set_process(false)
	advance(4)


func _initialize():
	await process_frame
	fresh()
	check(g.choice() and g.round_no == 1, "Adjacent contact gives one opening side")
	var hp = g.hp.duplicate()
	advance(120)
	check(g.hp == hp and g.round_no == 1, "Waiting on a decision never advances combat")
	g.move(2, 0)
	check(g.tile == Vector2i(4, 6), "No combat movement")
	g.act(0, g.target)
	var life = g.target.hp
	g.act(0, g.target)
	g.move(0, 1)
	check(
		g.target.hp == life and life < 185 and g.facing == 0,
		"One action; cannot rotate after attacking"
	)
	g.end_turn()
	check(g.enemy_side and g.guarding.size() == 3, "End Turn defends with unused actions")
	advance(4)
	check(g.round_no == 2 and g.choice(), "Control returns after the enemy turn")
	g.move(0, 2)
	check(g.enemy_side and g.facing == 2, "About-face consumes a party turn")
	advance(5)
	g.act(2, g.enemies[0])
	check(not g.spent.has(2), "Offensive spells require facing")
	fresh()
	g.swap(0, 2)
	check(g.spent.has(0) and g.spent.has(2), "Swap spends both actions")
	g.swap(1, 3)
	advance(5)
	g.act(0, g.target)
	check(g.available(0), "Rear melee blocked")
	g.switch_set(0)
	g.switch_set(0)
	g.act(0, g.target)
	check(g.weapon(0) == "Bow" and g.spent.has(0), "One free switch enables rear bow")
	fresh()
	g.start_cast(2)
	g.act(4)
	g.end_turn()
	advance(5)
	check(g.channel.has(2) and g.ready_for(2) and g.mana[2] == 72, "Guard protects reserved cast")
	g.cancel_cast(2)
	check(
		g.available(2) and g.mana[2] == 72 and g.charges[2] == 3,
		"Cancel preserves action and charge only"
	)
	g.start_cast(2)
	g.hp[3] = 8
	g.start_cast(3)
	g.damage_enemy(g.enemies[0], 999, 0, "Melee")
	g.damage_enemy(g.enemies[1], 999, 1, "Melee")
	check(
		not g.engaged and g.mana[2] == 72 and g.hp[3] == 68 and g.charges[3] == 2,
		"Victory refunds offense and completes heals"
	)
	g.act(0, g.target)
	g.move(0, 0)
	advance(.4)
	g.move(0, 0)
	advance(.4)
	check(g.cleared and g.loot, "Loot after clearing")
	fresh()
	g.act(1, g.target)
	check(g.energy[1] == 82 and g.spent.has(1), "Dual wield spends both costs in one action")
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
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		g.spawn(2, g.tile + d, 42, 0.)
	g.flee()
	check(g.odds() == 0 and g.has_turn(), "Surrounded party cannot flee")
	fresh()
	g.act(4)
	g.start_cast(2)
	g.end_turn()
	advance(4)
	g.end_turn()
	check(
		g.charges[2] == 2 and not g.guarding.has(2) and not g.channel.has(2),
		"End Turn completes reserved action exactly once"
	)
	fresh()
	for turn in 2:
		g.end_turn()
		advance(5)
	check(g.enemies.size() == 4, "Bell calls reinforcements")
	var steps = g.enemies[2].tile
	advance(30)
	check(g.enemies[2].tile == steps, "Reinforcements wait while choosing actions")
	fresh()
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
	fresh()
	g.start_cast(2)
	g.act(4)
	g.end_turn()
	advance(5)
	g.move(0, 2)
	advance(5)
	check(g.channel.has(2) and g.charges[2] == 3, "Turning suspends a cast")
	g.flee(true)
	check(
		not g.channel and g.smoke == 0 and not g.engaged,
		"Smoke consumes a charge and ends channeling"
	)
	fresh()
	g.start_cast(1)
	g.act(4)
	g.end_turn()
	advance(5)
	var health = g.hp.duplicate()
	g.progress(1)
	check(
		g.hp[0] == health[0] - 5 and g.enemies[0].hp == 131,
		"Volley hits original tile and adjacent allies"
	)
	fresh()
	g.start_cast(2)
	g.act(4)
	g.end_turn()
	advance(5)
	g.damage_enemy(g.target, 999, 1, "Melee")
	g.progress(2)
	check(g.retarget == 2 and g.channel.has(2), "Dead target requires a new selection")
	g.select_target(g.enemies[1])
	g.progress(2)
	check(g.enemies[1].hp == 16 and g.charges[2] == 2, "Retargeted Flare respects fire resistance")
	var outcomes = {}
	for attempt in 24:
		fresh()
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

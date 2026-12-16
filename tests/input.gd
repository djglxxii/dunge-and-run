extends SceneTree


func click(p):
	var ev = InputEventMouseButton.new()
	ev.position = p
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	root.push_input(ev, true)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev, true)


func _initialize():
	await process_frame
	var g = load("res://scripts/game.gd").new()
	g.combat_rng.seed = 42
	root.add_child(g)
	for i in 6:
		await process_frame
	var entries = []
	for h in [2, 0, 1, 3]:
		entries.append({"hero": h, "init": 40 - entries.size()})
	for e in g.enemies:
		entries.append({"foe": e, "init": 30 - entries.size()})
	g.surprise = 0
	g.arrange(entries)
	await process_frame
	assert(g.choice() and g.active_hero() == 2)
	click(g.hud.screen(g.enemies[1].sprite.position))
	assert(g.target == g.enemies[1])
	click(Vector2(860, 845))
	assert(g.spent.is_empty())
	click(Vector2(1046 + 100, 587 + 148 + 115))
	assert(g.spent.has(2) and g.active_hero() == 0)
	await process_frame
	click(Vector2(1046 + 100, 587 + 148 + 115))
	assert(g.spent.size() == 1)
	click(Vector2(1046 + 34, 587 + 115))
	assert(g.weapon(0) == "Bow")
	click(Vector2(1046 + 445, 587 - 34))
	assert(g.guarding.size() == 1 and g.active_hero() == 1)
	for n in 2:
		await process_frame
		click(Vector2(1046 + 445, 587 - 34))
	assert(g.enemy_side and g.guarding.size() == 3)
	entries = []
	for h in [3, 0, 1, 2]:
		entries.append({"hero": h, "init": 40 - entries.size()})
	g.arrange(entries)
	g.hp[0] = 50
	await process_frame
	click(Vector2(1046 + 269 + 173, 587 + 148 + 116))
	assert(g.ally_pick == "mend")
	await process_frame
	click(Vector2(1046 + 200, 587 + 40))
	assert(g.hp[0] == 85 and g.ally_pick == "" and g.active_hero() == 0)
	for i in 4:
		await process_frame
	g.page = "Bestiary"
	for i in 4:
		await process_frame
	print("PASS Targeting, turn-gated cards, Mend ally choice, weapon sets, End Turn and bestiary")
	g.free()
	await create_timer(.7).timeout
	quit()

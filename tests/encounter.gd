extends SceneTree

var g
var fails = 0


func check(condition, description):
	if not condition:
		fails += 1
		push_error(description)
	else:
		print("PASS ", description)


func fresh():
	if g:
		g.free()
	g = load("res://scripts/game.gd").new()
	root.add_child(g)
	g.set_process(false)


func key(code, shift = false):
	var ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	ev.shift_pressed = shift
	g._input(ev)


func advance(seconds):
	for i in roundi(seconds * 30):
		if not g.done:
			g.tick(1. / 30.)


func finish():
	for j in 100:
		if g.done or g.cleared:
			return
		if not g.can_see(g.target):
			key(KEY_E)
		else:
			for i in 4:
				if not g.cleared and g.cooldown[i] <= 0:
					g.act(i, g.target)
		advance(.4)


func _initialize():
	await process_frame
	seed(23)
	fresh()
	check(g.cells.walkable(g.tile), "Spawn is walkable")
	key(KEY_W)
	check(g.tile == Vector2i(4, 6), "Cannot walk through the guardian")
	key(KEY_A)
	advance(.4)
	check(g.tile == Vector2i(3, 6), "Strafe left")
	key(KEY_D)
	advance(.4)
	key(KEY_SPACE)
	key(KEY_TAB)
	key(KEY_3, true)
	key(KEY_TAB)
	key(KEY_1, true)
	g._process(.1)
	check(
		not g.engaged and g.queue.size() == 2 and g.time < .81,
		"Pause freezes game and stores separate orders"
	)
	key(KEY_SPACE)
	check(
		g.engaged and g.calling < 0 and g.shield > 0 and g.enemies[1].hp == 32,
		"Frost interrupts and Intercept activates"
	)
	advance(9)
	check(g.enemies.size() == 2, "No summons after interrupt")
	finish()
	check(g.cleared, "Win after interrupting")
	for i in 2:
		key(KEY_W)
		advance(.4)
	check(g.loot, "Retrieve shield")
	key(KEY_X)
	check(g.done == "Extracted", "Extract")
	fresh()
	key(KEY_1)
	advance(9)
	check(g.enemies.size() == 4, "Bell spawns two Skitters")
	advance(2)
	check(
		g.enemies[2].tile == Vector2i(3, 6) and g.enemies[3].tile == Vector2i(5, 6),
		"Skitters flank"
	)
	finish()
	check(g.cleared, "Win against reinforcements")
	fresh()
	g.swap(0, 2)
	key(KEY_1)
	check(not g.engaged, "Rear axe blocked")
	g.swap(1, 3)
	var foe = g.target
	key(KEY_2)
	key(KEY_2, true)
	check(foe.hp == 185 and g.energy[1] == 100, "Rear slash and lunge blocked")
	g.ranger = true
	g.wear = 100
	key(KEY_SPACE)
	key(KEY_2)
	key(KEY_2, true)
	check(g.queue.is_empty(), "Unarmed ranger cannot queue a rear strike")
	key(KEY_SPACE)
	g.wear = 0
	key(KEY_2)
	check(foe.hp == 170, "Rear bow can fire")
	fresh()
	key(KEY_3)
	key(KEY_4)
	check(g.target.hp == 156, "Rear Bolt and Smite are ranged spells")
	fresh()
	g.swap(0, 2)
	g.swap(0, 2)
	key(KEY_1)
	key(KEY_S)
	check(g.hp[0] + g.hp[1] < 176, "Opportunity damage")
	advance(120)
	check(g.done == "Party fallen", "Enemies pursue and defeat party")
	await create_timer(.75).timeout
	quit(fails)

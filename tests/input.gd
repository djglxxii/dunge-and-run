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
	assert(g.choice())
	click(g.hud.screen(g.enemies[1].sprite.position))
	assert(g.target == g.enemies[1])
	click(Vector2(860, 845))
	assert(g.spent.is_empty())
	click(Vector2(1046 + 100, 587 + 148 + 115))
	assert(g.spent.has(2))
	click(Vector2(1046 + 100, 587 + 148 + 115))
	assert(g.spent.size() == 1)
	click(Vector2(1046 + 34, 587 + 115))
	assert(g.weapon(0) == "Bow")
	click(Vector2(1046 + 445, 587 - 34))
	assert(g.enemy_side and g.guarding.size() == 3)
	for i in 4:
		await process_frame
	g.page = "Bestiary"
	for i in 4:
		await process_frame
	print("PASS 3D targeting, card clicks, weapon switching, End Turn and bestiary")
	g.free()
	await create_timer(.7).timeout
	quit()

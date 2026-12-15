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
	root.add_child(g)
	for i in 4:
		await process_frame
	click(Vector2(43, 850))
	assert(g.paused)
	click(g.hud.screen(g.enemies[1].sprite.position))
	assert(g.target == g.enemies[1])
	click(Vector2(860, 845))
	assert(g.queue.is_empty())  # Former shortcut bar must be inert.
	for hero in 4:
		var pos = Vector2(1110 + hero % 2 * 236, 640 + hero / 2 * 121)
		click(pos + Vector2(135, 90))
		assert(g.queue[hero][0] == hero)
		click(pos + Vector2(194, 90))
		assert(g.queue[hero][0] == hero + 4)
	g.queue.clear()
	click(Vector2(1304, 851))
	assert(g.queue[2][0] == 6)
	click(Vector2(1250, 723))
	assert(g.queue[0][0] == 0)
	click(Vector2(43, 850))
	assert(not g.paused and g.calling < 0)
	for i in 10:
		await process_frame
	print("PASS mouse input and tactical pause")
	await create_timer(.7).timeout
	quit()

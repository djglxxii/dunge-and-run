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


func key(k):
	var ev = InputEventKey.new()
	ev.pressed = true
	ev.keycode = k
	root.push_input(ev, true)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev, true)


func wait_frames():
	for i in 4:
		await process_frame


func _initialize():
	await process_frame
	var g = load("res://scripts/trip.gd").new()
	g.saving = false
	root.add_child(g)
	await wait_frames()
	click(Vector2(430, 696))
	assert(g.hired)
	click(Vector2(424, 250))
	assert(g.ranger)
	click(Vector2(609, 32))
	assert(g.potions == 4)
	key(KEY_I)
	await wait_frames()
	assert(g.sheet)
	key(KEY_I)
	await wait_frames()
	click(Vector2(1440, 845))
	await wait_frames()
	assert(not g.home)
	key(KEY_M)
	await wait_frames()
	assert(g.full_map)
	click(Vector2(800, 684))
	assert(g.state.pins == [g.tile])
	key(KEY_ESCAPE)
	key(KEY_X)
	await wait_frames()
	assert(g.dialog == "leave")
	key(KEY_ENTER)
	await wait_frames()
	assert(g.home)
	click(Vector2(1070, 330))
	assert(g.dialog == "rest")
	await wait_frames()
	key(KEY_ENTER)
	assert(not g.floors)
	await wait_frames()
	click(Vector2(120, 855))
	key(KEY_BACKSPACE)
	g.seed_text = "9123"
	key(KEY_ENTER)
	await wait_frames()
	assert(current_scene.world_seed == 9123 and not current_scene.hired)
	key(KEY_ENTER)
	await wait_frames()
	assert(not current_scene.home)
	print("PASS New seed and map pin")
	print("PASS Town, reserve, shop, roster, depart, map, return, rest")
	quit()

extends SceneTree
var g


func click(p):
	var ev = InputEventMouseButton.new()
	ev.position = p
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	root.push_input(ev, true)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev, true)


func key(code):
	var ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	root.push_input(ev, true)


# Centre of the on-screen button that sends this command.
func spot(cmd):
	for h in g.hud.hits:
		if h[1] == cmd:
			return h[0].get_center()
	assert(false, "No button on screen for " + str(cmd))


# Let the staged action play out until a hero can choose again.
func settle():
	for i in 900:
		await process_frame
		if g.choice():
			break
	await process_frame


func order(heroes):
	var entries = []
	for h in heroes:
		entries.append({"hero": h, "init": 40 - entries.size()})
	for e in g.enemies:
		entries.append({"foe": e, "init": 30 - entries.size()})
	g.surprise = 0
	g.arrange(entries)


func _initialize():
	await process_frame
	g = load("res://scripts/game.gd").new()
	g.combat_rng.seed = 42
	root.add_child(g)
	for i in 6:
		await process_frame
	order([2, 0, 1, 3])
	await settle()
	assert(g.choice() and g.active_hero() == 2)
	click(g.hud.screen(g.enemies[1].sprite.position))
	assert(g.target == g.enemies[1])
	# Cards only report status now: clicking one spends nothing.
	click(g.hud.card_rect(0).get_center())
	assert(g.active_hero() == 2 and not g.busy())
	var defend = spot(["press", 3])
	click(spot(["press", 0]))
	assert(g.energy[2] == 96 and g.busy() and g.active_hero() == 2)
	click(defend)
	key(KEY_4)
	assert(not g.guarding.has(2))
	await settle()
	assert(g.active_hero() == 0)
	click(spot(["set", 0]))
	assert(g.weapon(0) == "Bow")
	click(spot(["press", 3]))
	await settle()
	assert(g.guarding.has(0) and g.active_hero() == 1)
	key(KEY_4)
	await settle()
	assert(g.guarding.has(1) and g.active_hero() == 3)
	order([3, 0, 1, 2])
	g.hp[0] = 50
	await settle()
	key(KEY_2)
	assert(g.ally_pick == "mend")
	await process_frame
	click(spot(["ally", 0]))
	assert(g.hp[0] == 85 and g.ally_pick == "")
	await settle()
	assert(g.active_hero() == 0)
	g.page = "Bestiary"
	for i in 4:
		await process_frame
	print("PASS Targeting, status cards, action bar clicks and keys, input lock, Mend, bestiary")
	g.free()
	await create_timer(.7).timeout
	quit()

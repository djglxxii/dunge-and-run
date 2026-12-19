extends SceneTree

const Layout = preload("res://scripts/layout.gd")
var g


func boss(place):
	g.visit(place)
	for d in Layout.FLOORS - 1:
		if place == "Beacon Stair":
			g.collect(g.state.marks.find_key("plate"))
			assert(g.state.unlocked and not g.cells.blocked.has(Layout.gate(g.state)))
		g.tile = Layout.down(g.state)
		g.interact()
	assert(g.depth == Layout.FLOORS - 1)
	g.tile = Vector2i(7, 6)
	g.detect()
	assert(g.engaged)
	return g.enemies[0]


func _initialize():
	await process_frame
	g = load("res://scripts/trip.gd").new()
	g.saving = false
	g.slot_path = "user://fork_test_tmp"
	root.add_child(g)
	g.set_process(false)
	g.saving = true
	g.world_seed = 1729
	g.hire_starters()
	g.save_trip("start")
	g.cycle_supply(0, 0)
	g.save_trip("belt")
	g.cycle_supply(0, 0)
	g.load_trip("belt")
	assert(g.supplies[0] == [g.SMOKE, g.SMOKE])
	g.load_trip("start")
	assert(g.supplies.all(func(b): return b == [g.DRAUGHT, g.SMOKE]))
	g.visit("Fog Buoy")
	assert(g.home and not g.stop)
	for place in g.STARTS:
		g.visit(place)
		g.on_kill(g.enemies[0])
		for i in 12:
			g.practice(0, g.enemies[0], 0)
		g.reward("secret", 32, 10, "Tideglass")
		g.leave()
		assert(g.routes() == g.STARTS)
		g.salvage = 3
	assert(g.xp == 60 and g.careers[0].practice == 20)
	assert(g.items.size() == 1 and g.equipment[0] == 0 and g.materials >= 3)
	var metal = g.materials
	for place in g.STARTS:
		g.visit(place)
		g.on_kill(g.enemies[0])
		g.practice(0, g.enemies[0], 0)
		assert(not g.reward("secret", 32, 10, "Tideglass"))
		assert(g.xp == 60 and g.gold == 120 and g.careers[0].practice == 20)
		assert(g.materials == metal)
		g.leave()
	g.rest()
	g.wear = 10
	g.service("repair")
	assert(g.materials == metal - 2 and g.wear == 0 and g.gold == 120)
	g.save_trip("switched")
	print("PASS Switching, independent reward limits, practice, salvage and repair")

	var keeper = boss("Beacon Stair")
	g.enemy_action(keeper)
	assert(keeper.wind and keeper.phase)
	g.enemy_action(keeper)
	assert(g.enemies.size() == 3 and g.enemies[1].reward == -1)
	g.load_trip("switched")
	assert(g.salvage == 3 and g.materials == metal - 2)
	g.salvage = 0
	keeper = boss("Beacon Stair")
	g.enemy_action(keeper)
	g.chip(keeper, 7)
	g.enemy_action(keeper)
	assert(not keeper.wind and g.enemies.size() == 1)
	g.damage_enemy(keeper, 999, 0, "Melee")
	assert(g.won and g.bag.has("Sunstring"))
	g.leave()
	g.load_trip("auto")
	assert(g.routes() == ["Fog Buoy", "Stranded Crew"])
	g.visit("Brine Cells")
	g.visit("Ore Barge")
	assert(g.home and not g.stop)
	g.save_trip("clear")
	g.visit("Stranded Crew")
	assert(g.engaged and g.careers.size() == 4)
	for e in g.enemies:
		g.damage_enemy(e, 999, 0, "Melee")
	assert(g.won)
	g.leave()
	g.load_trip("auto")
	assert(g.trail == ["Beacon Stair", "Stranded Crew"])
	var crew = g.careers[4]
	assert(crew["class"] == 4 and crew.xp == 100 and g.bench() == [4] and g.routes() == ["Pump House"])
	print("PASS Shutters, beacons, interrupts, extraction, crew and forward-only saves")

	g.load_trip("clear")
	var stock = g.potions
	g.visit("Fog Buoy")
	assert(g.engaged and not g.stop and g.potions == stock)
	for tick in 600:
		if g.has_turn():
			break
		g.tick(.05)
	g.flee(true)
	assert(g.home and not g.stop and not g.floors and g.potions == stock)
	g.visit("Fog Buoy")
	assert(g.engaged and g.enemies.all(func(e): return e.hp == e.max))
	g.leave(true)
	assert(g.home and not g.stop and not g.floors)
	g.rest()
	g.visit("Fog Buoy")
	g.load_trip("auto")
	assert(g.engaged)
	for e in g.enemies:
		g.damage_enemy(e, 999, 0, "Melee")
	g.leave()
	assert(g.potions == stock + 3)
	assert(g.stop == "Fog Buoy" and g.routes() == ["Pump House"])
	g.load_trip("start")
	g.salvage = 3
	var gaoler = boss("Brine Cells")
	g.damage_enemy(gaoler, 999, 0, "Melee")
	g.leave()
	assert(g.routes() == ["Ore Barge", "Fog Buoy"] and not g.bag)
	metal = g.materials
	g.visit("Ore Barge")
	g.visit("Fog Buoy")
	assert(g.materials == metal + 8 and g.stop == "Ore Barge")
	print("PASS Fog Buoy, boss salvage and Ore Barge")
	for slot in ["start", "belt", "switched", "clear", "auto"]:
		DirAccess.remove_absolute(g.slot_path + "." + slot)
	g.free()
	await create_timer(.8).timeout
	quit()

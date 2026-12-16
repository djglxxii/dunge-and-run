extends SceneTree
var g
var fails = 0
const Layout = preload("res://scripts/layout.gd")


func verify(ok, what):
	if not ok:
		fails += 1
		push_error(what)
	else:
		print("PASS ", what)


func advance(s):
	for i in ceili(s * 30.):
		if not g.home:
			g.tick(1. / 30.)


func turn(d):
	for step in 30:
		fight()
		if g.home or g.facing == d:
			return
		g.move(0, 1)
		advance(.27)


# Wait for a hero's turn in the current encounter.
func party_turn():
	for i in 400:
		if g.choice() or not g.engaged or g.home:
			return
		advance(.1)


# Simple autopilot: each hero takes one action on their own turn.
func fight():
	for i in 2000:
		if not g.engaged or g.home:
			return
		if g.choice():
			var h = g.active_hero()
			var foe = g.facing_target()
			if not foe:
				var next = g.enemies.filter(g.adjacent)[0]
				g.move(0, posmod(Layout.DIR.find(next.tile - g.tile) - g.facing, 4))
			else:
				g.target = foe
				var hurt = g.wounded()
				if h == 3 and hurt >= 0 and g.hp[hurt] < g.HP[hurt] - 20:
					g.act(7, g.target)
					g.pick_ally(hurt)
				if g.active_hero() == h and h == 0 and foe.kind == 3 and foe.wind:
					g.act(4, g.target)
				if g.active_hero() == h and (h == 1 or (h == 2 and foe.wind)):
					g.act(h + 4, g.target)
				if g.active_hero() == h and g.available(h):
					g.act(h, g.target)
				if g.engaged and g.active_hero() == h:
					g.end_turn()
		advance(.2)
	verify(false, "Combat ended")


func walk(dest):
	for step in 200:
		if g.tile == dest:
			return true
		var from = {g.tile: g.tile}
		var frontier = [g.tile]
		for at in frontier:
			for d in Layout.DIR:
				var n = at + d
				if not from.has(n) and g.cells.walkable(n):
					from[n] = at
					frontier.append(n)
		if not from.has(dest):
			return false
		var next = dest
		while from[next] != g.tile:
			next = from[next]
		turn(Layout.DIR.find(next - g.tile))
		fight()
		if g.home:
			return false
		g.move(0, 0)
		advance(.3)
		fight()
		if g.home:
			return false
	return false


func _initialize():
	await process_frame
	g = load("res://scripts/trip.gd").new()
	g.slot_path = "user://test_trip_tmp"
	g.saving = false
	root.add_child(g)
	g.set_process(false)
	g.saving = true
	g.combat_rng.seed = 42
	g.world_seed = (
		int(OS.get_environment("BRINE_TEST_SEED"))
		if OS.has_environment("BRINE_TEST_SEED")
		else 75349
	)
	g.depart()
	verify(g.depth == 0 and not g.home, "Enter generated first floor")
	var first = g.state.plan.duplicate()
	g.combat_rng.seed = 42
	advance(3)
	verify(g.engaged, "Contact without player movement")
	party_turn()
	var operator = g.active_hero()
	g.interact()
	var caught = g.target
	var trap_hp = caught.hp
	g.interact()
	verify(g.active_hero() == operator and not g.choice(), "Input waits while the trap fires")
	advance(.6)
	verify(g.active_hero() != operator, "The turn passes once the trap has landed")
	party_turn()
	g.interact()
	verify(
		g.state.sprung and g.active_hero() != operator and trap_hp == 68 and caught.hp == trap_hp,
		"Floor trap spends the active hero’s action and fires once"
	)
	g.act(2, g.target)
	advance(.4)
	var remaining = g.enemies[0].hp
	g.end_turn()
	advance(5)

	g.flee(true)
	verify(not g.engaged and g.grace > 0, "Disengage before retreat")
	g.save_trip("quick")
	g.journal.clear()
	g.load_trip("quick")
	verify(
		g.journal.has(0) and g.state.sprung and g.smoke == 0 and g.grace > 0,
		"Hazard, smoke, escape and bestiary survive reload"
	)
	g.leave()
	g.service("recruit")
	g.service("swap")
	g.service("buy")
	g.depart()
	verify(
		(
			not g.engaged
			and g.enemies[0].hp == remaining
			and remaining < 110
			and g.ranger
			and g.potions == 4
		),
		"Retreat, recruit, supply and resume"
	)
	advance(10)
	fight()
	for attempt in 6:
		if g.paid.has("0/0"):
			break
		advance(5)
		fight()
	verify(g.paid.has("0/0"), "Original guard defeated before reset")
	var initial = g.xp
	g.leave()
	g.rest()
	g.depart()
	verify(g.state.plan != first and g.enemies[0].hp == 110, "Rest regenerates floor")
	advance(4)
	fight()
	verify(g.xp == initial and g.enemies[0].hp == 0, "Repeated kill grants no XP")
	for d in 2:
		var item = g.state.marks.find_key("key" if d == 0 else "plate")
		verify(walk(item), "Reach puzzle item")
		if d == 0:
			verify(walk(Vector2i(7, 3)), "Reach gate")
			turn(0)
			g.interact()
		verify(g.state.unlocked and not g.cells.blocked.has(Layout.GATE), "Open gate")
		var room = g.state.marks.find_key("secret")
		verify(walk(Vector2i(clampi(room.x, 1, 13), room.y)), "Reach hidden room")
		turn(Layout.DIR.find(room - g.tile))
		g.interact()
		g.interact()
		verify(g.state.secret and not g.state.marks.has(room), "Open and loot secret")
		if g.state.marks.values().has("chest"):
			walk(g.state.marks.find_key("chest"))
		verify(
			g.potions == 5 + d and not g.state.marks.values().has("chest"),
			"Collect potion exactly once"
		)
		verify(walk(Layout.DOWN), "Reach stairs")
		g.state.pins.append(Layout.DOWN)
		g.save_trip("quick")
		g.interact()
		verify(g.depth == d + 1, "Descend")
		g.interact()
		verify(g.depth == d and g.state.unlocked, "Ascend preserving state")
		g.load_trip("quick")
		verify(
			(
				g.depth == d
				and g.tile == Layout.DOWN
				and g.state.secret
				and g.state.pins.has(Layout.DOWN)
			),
			"Restore quicksave"
		)
		g.interact()
	verify(walk(Vector2i(7, 8)), "Approach Gaoler")
	advance(4)
	fight()
	verify(g.won and g.bag.has("Breakwater"), "Kill Salt Gaoler")
	g.leave()
	g.free()
	g = load("res://scripts/trip.gd").new()
	g.slot_path = "user://test_trip_tmp"
	root.add_child(g)
	g.set_process(false)
	verify(g.home and g.won and g.gold > 100, "Extract and restore town checkpoint")
	verify(
		g.items.size() == 3 and g.careers[0].xp > 0, "Relic inventory and hero XP survive restart"
	)
	g.load_trip("quick")
	g.interact()
	g.hp = [1, 1, 1, 1]
	for i in 5:
		g.move(0, 0)
		advance(.3)
	advance(2)
	verify(g.engaged, "Approach for wipe test")
	for wave in 2000:
		if g.home:
			break
		if g.choice():
			g.end_turn()
		else:
			advance(.25)
	verify(g.home and g.hp.max() == 0, "Defeated party returns to town")
	g.gold = 0
	g.rest()
	verify(g.hp.min() > 0 and not g.floors, "Recover at zero gold")
	g.build()
	g.enter(1, g.START, 0)
	advance(4)
	party_turn()
	operator = g.active_hero()
	g.interact()
	advance(.6)
	verify(
		g.state.sprung and g.active_hero() != operator, "Portcullis spends an action on floor two"
	)
	for name in ["auto", "quick"]:
		DirAccess.remove_absolute(g.slot_path + "." + name)
	g.free()
	await create_timer(.8).timeout
	quit(fails)

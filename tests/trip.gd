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
	for step in 2000:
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


# Stand where the floor's watch will come over its trap, and let it come.
func approach_guard():
	var dist = Layout.distances(g.state.plan, null, Layout.start(g.state))
	var trap = g.state.trap
	var stand = trap
	for d in Layout.DIR:
		if dist.get(trap + d, 999) < dist[trap]:
			stand = trap + d
	g.enter(g.depth, stand, Layout.DIR.find(trap - stand))
	advance(6)
	verify(g.engaged and g.occupied(trap), "The watch crosses its trap to reach the party")


func _initialize():
	await process_frame
	g = load("res://scripts/trip.gd").new()
	g.slot_path = "user://test_trip_tmp"
	g.saving = false
	root.add_child(g)
	g.set_process(false)
	g.hire_starters()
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
	advance(30)
	turn(1)
	turn(0)
	verify(not g.engaged and g.hp == g.HP, "Waiting and looking around are safe")
	for step in 6:
		g.move(0, 0)
		advance(1.5)
	verify(not g.engaged and g.tile != Layout.start(g.state), "Nothing waits near the stair")
	approach_guard()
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
		g.state.sprung and g.active_hero() != operator and trap_hp == 177 and caught.hp == trap_hp,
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
	# Ash: a Ranger at the class's base attributes.
	g.recruits = [{"class": 4, "name": "Ash", "xp": 0, "stress": 0, "injury": 0, "practice": 0}]
	g.service("guild")
	g.service("hire0")
	g.service("replace1")
	g.service("cancel")
	g.service("buy")
	g.depart()
	verify(
		(
			not g.engaged
			and g.enemies[0].hp == remaining
			and remaining < 257
			and g.cls(1) == 4
			and g.potions == 4
		),
		"Retreat, recruit, supply and resume"
	)
	advance(10)
	fight()
	for attempt in 6:
		if g.paid.has("Brine Cells/0/0"):
			break
		advance(5)
		fight()
	verify(g.paid.has("Brine Cells/0/0"), "Original guard defeated before reset")
	var initial = g.xp
	g.leave()
	g.rest()
	g.depart()
	verify(g.state.plan != first and g.enemies[0].hp == 257, "Rest regenerates floor")
	approach_guard()
	fight()
	verify(g.xp == initial and g.enemies[0].hp == 0, "Repeated kill grants no XP")
	for d in Layout.FLOORS - 1:
		var item = g.state.marks.find_key("key" if d == 0 else "plate")
		verify(walk(item), "Reach puzzle item")
		if d == 0:
			verify(walk(Layout.gate(g.state) + Vector2i.DOWN), "Reach gate")
			turn(0)
			g.interact()
		verify(g.state.unlocked and not g.cells.blocked.has(Layout.gate(g.state)), "Open gate")
		var room = g.state.marks.find_key("secret")
		verify(walk(Vector2i(clampi(room.x, 1, Layout.size(g.state) - 2), room.y)), "Reach hidden room")
		turn(Layout.DIR.find(room - g.tile))
		g.interact()
		g.interact()
		verify(g.state.secret and not g.state.marks.has(room), "Open and loot secret")
		if g.state.marks.values().has("chest"):
			walk(g.state.marks.find_key("chest"))
		verify(
			g.potions == 5 + d + (d + 2) / 2 and not g.state.marks.values().has("chest"),
			"Collect potion exactly once"
		)
		var stair = Layout.down(g.state)
		verify(walk(stair), "Reach stairs")
		g.state.pins.append(stair)
		g.save_trip("quick")
		g.interact()
		verify(g.depth == d + 1, "Descend")
		advance(15)
		verify(not g.engaged, "Quiet landing after descending")
		g.interact()
		verify(g.depth == d and g.state.unlocked, "Ascend preserving state")
		advance(15)
		verify(not g.engaged, "Quiet landing after ascending")
		g.load_trip("quick")
		verify(
			(
				g.depth == d
				and g.tile == stair
				and g.state.secret
				and g.state.pins.has(stair)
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
	g.enter(1, Layout.start(g.floors[1]), 0)
	approach_guard()
	party_turn()
	operator = g.active_hero()
	g.interact()
	# The gate lands on the whole group, so the hit-stop runs longer.
	advance(2)
	verify(
		g.state.sprung and g.active_hero() != operator, "Portcullis spends an action on floor two"
	)
	g.build()
	var landing = Layout.start(g.floors[0])
	g.floors[0].foes[0][1] = landing + Vector2i.UP * 2
	g.enter(0, landing, 0)
	advance(20)
	verify(not g.engaged and g.enemies[0].tile.distance_to(landing) > 2, "Legacy guard moved off landing")
	for name in ["auto", "quick"]:
		DirAccess.remove_absolute(g.slot_path + "." + name)
	g.free()
	await create_timer(.8).timeout
	quit(fails)

extends SceneTree
# Balance report, not a pass/fail test. Plays whole expeditions with a scripted
# party and prints how the fights went, so tuning can start from measurements.
#
#   godot --headless -s tests/balance.gd                  30 expeditions per route and policy
#   BRINE_RUNS=100 godot --headless -s tests/balance.gd   more of them
#
# "basic" only ever uses weapon attacks, plus Mend when someone is badly hurt.
# "smart" also uses skills, two-turn casts and Guard against the sweep, and
# sends ranged heroes after the rear rank. Both drink draughts when hurt.
const Layout = preload("res://scripts/layout.gd")
var g
var fights = []
var dungeon = "Brine Cells"
var policy = "smart"


func advance(seconds):
	for i in ceili(seconds * 10.):
		if not g.home:
			g.tick(.1)


func living():
	var total = 0
	for v in g.hp:
		total += v
	return total


func hurt_most():
	var h = -1
	for i in 4:
		if g.hp[i] > 0 and (h < 0 or g.hp[i] * g.HP[h] < g.hp[h] * g.HP[i]):
			h = i
	return h


# One hero's decision. Returns once the action is spent or nothing was possible.
func decide(h, foe):
	var smart = policy == "smart"
	var weak = hurt_most()
	var low = float(g.hp[weak]) / g.HP[weak]
	if g.channel.has(h):
		g.progress(h)
		if g.channel.has(h) and g.retarget == h:
			g.select_target(foe)
			g.progress(h)
		if g.channel.has(h):
			g.cancel_cast(h)
		else:
			return
	if h == 3 and low < (.6 if smart else .4):
		g.act(7, foe)
		g.pick_ally(weak)
	if g.active_hero() == h and h != 3 and low < .3 and g.potions > 0:
		g.drink()
	if smart and g.active_hero() == h:
		var crowd = g.enemies.filter(func(e): return e.hp > 0 and e.tile == foe.tile).size()
		if h == 0 and foe.kind == 3 and foe.wind:
			g.act(4, foe)
		elif h == 0 and foe.hp > 50 and not foe.wind:
			g.start_cast(0)
		elif h == 1 and crowd > 1 and g.energy[1] >= 70:
			g.start_cast(1)
		elif h == 1:
			g.act(5, foe)
		elif h == 2 and foe.wind:
			g.act(6, foe)
		elif h == 2 and foe.hp > 70 and foe.kind != 1 and (foe.kind >= 3 or g.charges[2] > 2):
			g.start_cast(2)
		elif h == 2:
			g.act(6, foe)
		# Out of breath: defending wins back a fifth of the bar.
		if g.active_hero() == h and h < 2 and g.available(h) and g.energy[h] < g.cost(h):
			g.end_turn()
	if g.active_hero() == h and g.available(h):
		g.act(h, foe)
	if g.engaged and g.active_hero() == h and g.choice():
		g.end_turn()


# Between fights anyone would patch up the worst wounds.
func patch():
	for n in 6:
		var weak = hurt_most()
		if g.home or g.engaged or weak < 0 or g.potions < 1 or g.hp[weak] * 2 > g.HP[weak]:
			return
		g.drink()


# The monster this hero should attack: something they can reach, and for the
# smart party the rear rank whenever a ranged attack can get at it.
func pick(h):
	var ahead = g.enemies.filter(
		func(e): return g.adjacent(e) and e.tile == g.tile + Layout.DIR[g.facing]
	)
	var open = ahead.filter(func(e): return g.reach_error(h, e) == "")
	if open.is_empty():
		return g.facing_target()
	if policy == "smart":
		var back = open.filter(g.rear)
		if not back.is_empty():
			return back[0]
	open.sort_custom(func(a, b): return a.hp < b.hp)
	return open[0]


func fight():
	if not g.engaged or g.home:
		return
	var record = {
		"depth": g.depth,
		"boss": false,
		"actions": 0,
		"taken": 0,
		"staggers": 0,
		"start": float(living()) / (g.HP[0] + g.HP[1] + g.HP[2] + g.HP[3]),
		"foes": "",
		"rounds": 0,
		"won": false
	}
	var last = g.hp.duplicate()
	var reeling = {}
	var met = {}
	for i in 4000:
		for e in g.enemies:
			# Monsters are dictionaries that change, so track them by their sprite.
			var id = e.sprite.get_instance_id()
			if g.engaged and g.adjacent(e):
				met[id] = e.kind
				record.boss = record.boss or e.kind >= 3
			var down = e.get("reel", false)
			if down and not reeling.get(id, false):
				record.staggers += 1
			reeling[id] = down
		for n in 4:
			record.taken += maxi(0, last[n] - g.hp[n])
		last = g.hp.duplicate()
		if not g.engaged or g.home:
			break
		if g.choice():
			var h = g.active_hero()
			var foe = pick(h) if g.facing_target() else null
			record.actions += 1
			if not foe:
				var next = g.enemies.filter(g.adjacent)[0]
				g.move(0, posmod(Layout.DIR.find(next.tile - g.tile) - g.facing, 4))
			else:
				g.target = foe
				decide(h, foe)
		advance(.2)
	var kinds = met.values()
	kinds.sort()
	record.foes = " + ".join(kinds.map(func(k): return g.NAMES[k]))
	record.won = not g.home and not g.engaged
	record.rounds = g.round_no
	record.level = g.level
	record.downs = g.fallen_this_fight.size()
	fights.append(record)
	patch()


func turn(d):
	for step in 30:
		fight()
		if g.home or g.facing == d:
			return
		g.move(0, 1)
		advance(.3)


func walk(dest):
	for step in 1500:
		if g.home:
			return false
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
		if g.home:
			return false
		g.move(0, 0)
		advance(.3)
		fight()
	return false


# One expedition from the town gate to the boss. Returns how it ended.
func play_opening(n):
	g = load("res://scripts/trip.gd").new()
	g.saving = false
	if OS.has_environment("BRINE_LOG_SIM"):
		g.combat_log.path = "user://simulation-" + policy + ".jsonl"
	g.staged = false
	g.world_seed = 20000 + n
	g.combat_rng.seed = n * 7 + 1
	root.add_child(g)
	g.set_process(false)
	g.hire_starters()
	g.speed = 3
	g.visit(dungeon)
	var result = "wiped on floor 1"
	if not g.home:
		for d in Layout.FLOORS - 1:
			var locked = d == 0 and dungeon == "Brine Cells"
			var item = g.state.marks.find_key("key" if locked else "plate")
			if not walk(item):
				break
			if locked:
				if not walk(Layout.gate(g.state) + Vector2i.DOWN):
					break
				turn(0)
				g.interact()
			var chest = g.state.marks.find_key("chest")
			if chest != null:
				walk(chest)
			if not walk(Layout.down(g.state)):
				break
			g.interact()
		if not g.home and g.depth == Layout.FLOORS - 1:
			walk(Vector2i(7, 6))
			for i in 60:
				if g.won or g.home:
					break
				advance(1)
				fight()
	if g.won:
		result = "won"
	elif g.home or g.hp.max() == 0:
		result = "wiped on floor %d" % (g.depth + 1)
	else:
		result = "stuck on floor %d" % (g.depth + 1)
	return [result, g.potions, g.xp, g.level, g.fatigue]


func expedition(n):
	var result = play_opening(n)
	g.free()
	return result


func mean(rows, key):
	if rows.is_empty():
		return 0.
	var total = 0.
	for r in rows:
		total += r[key]
	return total / rows.size()


func report(runs):
	fights = []
	var outcomes = {}
	var draughts = 0.
	var points = 0.
	var tired = 0.
	var levels = {}
	for n in runs:
		var out = expedition(n)
		outcomes[out[0]] = outcomes.get(out[0], 0) + 1
		draughts += out[1]
		points += out[2]
		tired += out[4]
		levels[out[3]] = levels.get(out[3], 0) + 1
	var trash = fights.filter(func(r): return not r.boss)
	var boss = fights.filter(func(r): return r.boss)
	print("\n== %s, %s party, %d expeditions ==" % [dungeon, policy, runs])
	print("outcomes            ", outcomes)
	print("draughts left       %.1f   XP %.0f   fatigue %.0f   levels %s" % [draughts / runs, points / runs, tired / runs, levels])
	for pair in [["ordinary fights", trash], ["Boss", boss]]:
		var rows = pair[1]
		print(
			(
				"%-16s n=%-4d rounds %4.1f   hero actions %5.1f   damage taken %5.1f   staggers %4.2f"
				% [pair[0], rows.size(), mean(rows, "rounds"), mean(rows, "actions"), mean(rows, "taken"), mean(rows, "staggers")]
			)
		)
		print(
			(
				"                 party health at start %3.0f%%   falls per fight %4.2f   won %3.0f%%"
				% [
					mean(rows, "start") * 100,
					mean(rows, "downs"),
					rows.filter(func(r): return r.won).size() * 100. / maxi(1, rows.size())
				]
			)
		)
	var by_size = {}
	for r in trash:
		by_size[r.foes] = by_size.get(r.foes, []) + [r]
	var sizes = by_size.keys()
	sizes.sort_custom(func(a, b): return by_size[a].size() > by_size[b].size())
	for d in Layout.FLOORS - 1:
		var rows = trash.filter(func(r): return r.depth == d)
		print("  floor %d   n=%-4d rounds %4.1f   damage taken %5.1f   health at start %3.0f%%" % [d + 1, rows.size(), mean(rows, "rounds"), mean(rows, "taken"), mean(rows, "start") * 100])
	for size in sizes.slice(0, 8):
		var rows = by_size[size]
		print(
			(
				"  %-40s n=%-4d rounds %4.1f   actions %5.1f   damage taken %5.1f   staggers %4.2f"
				% [size, rows.size(), mean(rows, "rounds"), mean(rows, "actions"), mean(rows, "taken"), mean(rows, "staggers")]
			)
		)


func _initialize():
	await process_frame
	var runs = int(OS.get_environment("BRINE_RUNS")) if OS.has_environment("BRINE_RUNS") else 30
	for place in ["Brine Cells", "Beacon Stair"]:
		dungeon = place
		for p in ["basic", "smart"]:
			policy = p
			report(runs)
	# Let the last audio cues finish before tearing down the audio server.
	await create_timer(.8).timeout
	quit()

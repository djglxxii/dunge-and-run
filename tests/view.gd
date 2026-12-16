extends SceneTree
var g


# The test steps the game itself, so every capture shows an exact moment.
func capture(title):
	for i in 4:
		g.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cache_dir().path_join(title + ".png"))
	print(OS.get_cache_dir().path_join(title + ".png"))


func run(seconds):
	for j in ceili(seconds * 120):
		g.tick(1. / 120.)


# End turns until this hero may act.
func hero_turn(h):
	for n in 8000:
		if g.choice() and g.active_hero() == h:
			return
		if g.choice():
			g.end_turn()
		g.tick(1. / 120.)


func _initialize():
	await process_frame
	g = load("res://scripts/trip.gd").new()
	g.saving = false
	g.combat_rng.seed = 42
	g.world_seed = 75349
	root.add_child(g)
	g.set_process(false)
	await capture("hearthwatch-play")
	g.depart()
	run(.3)
	await capture("cells-play")
	run(4)
	hero_turn(0)
	await capture("cells-turn")
	var foe = g.target
	var life = foe.hp
	g.press(0)
	run(.1)
	await capture("cells-swing")
	for n in 200:
		if foe.hp != life:
			break
		g.tick(1. / 120.)
	await capture("cells-impact")
	run(.2)
	await capture("cells-number")
	for n in 4000:
		if g.enemies.any(func(e): return e.lunge > e.reach * .8):
			break
		if g.choice():
			g.end_turn()
		g.tick(1. / 120.)
	await capture("cells-lunge")
	hero_turn(3)
	g.hp[0] = 40
	g.press(1)
	await capture("mend-pick")
	g.ally_pick = ""
	hero_turn(2)
	g.press(2)
	run(.5)
	hero_turn(2)
	await capture("cells-channel")
	g.help = true
	await capture("cells-help")
	g.help = false
	g.page = "Bestiary"
	await capture("cells-book")
	g.page = ""
	g.enter(2, Vector2i(7, 6), 0)
	run(3)
	hero_turn(0)
	await capture("gaoler-play")
	g.full_map = true
	await capture("vault-map")
	g.free()
	await create_timer(.65).timeout
	quit()

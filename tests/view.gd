extends SceneTree
var g


func capture(title):
	for i in 7:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cache_dir().path_join(title + ".png"))
	print(OS.get_cache_dir().path_join(title + ".png"))


func _initialize():
	await process_frame
	g = load("res://scripts/trip.gd").new()
	g.saving = false
	g.combat_rng.seed = 42
	g.set_process(false)
	g.world_seed = 75349
	root.add_child(g)
	await capture("hearthwatch-play")
	g.depart()
	await capture("cells-play")
	for j in 120:
		g.tick(1. / 30.)
	await capture("cells-turn")
	g.start_cast(2)
	await capture("cells-channel")
	g.page = "Bestiary"
	await capture("cells-book")
	g.page = ""
	g.enter(2, Vector2i(7, 6), 0)
	for j in 100:
		g.tick(1. / 30.)
	await capture("gaoler-play")
	g.full_map = true
	await capture("vault-map")
	g.free()
	await create_timer(.65).timeout
	quit()

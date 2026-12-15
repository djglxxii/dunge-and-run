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
	g.world_seed = 75349
	root.add_child(g)
	await capture("hearthwatch-play")
	g.depart()
	await capture("cells-play")
	g.enter(2, Vector2i(7, 6), 0)
	await capture("gaoler-play")
	g.full_map = true
	await capture("vault-map")
	quit()

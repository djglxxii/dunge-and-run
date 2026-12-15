extends SceneTree


func _initialize():
	var gen = load("res://scripts/layout.gd")
	for i in 500:
		for d in 3:
			var f = gen.make(i, d)
			if not gen.valid(f) or (i < 5 and f != gen.make(i, d)):
				push_error("Invalid floor %d seed %d" % [d, i])
				quit(1)
				return
	print("PASS 500 seeds, both puzzle floors and boss approach")
	quit()

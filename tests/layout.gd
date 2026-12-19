extends SceneTree


func _initialize():
	var gen = load("res://scripts/layout.gd")
	for i in 500:
		for d in gen.FLOORS:
			var stair = gen.make(i, d, true)
			if not gen.valid(stair) or (d < gen.FLOORS - 1 and "plate" not in stair.marks.values()):
				push_error("Invalid stair %d seed %d" % [d, i])
				quit(1)
				return
			var f = gen.make(i, d)
			for floor_data in [f, stair]:
				var distances = gen.distances(floor_data.plan, gen.gate(floor_data), gen.start(floor_data))
				for foe in floor_data.foes:
					assert(distances[foe[1]] >= (4 if gen.boss(floor_data) else gen.QUIET))
				if not gen.boss(floor_data):
					var watch = floor_data.foes[0][1]
					assert(distances[floor_data.trap] == distances[watch] - 1)
			if not gen.valid(f) or (i < 5 and f != gen.make(i, d)):
				push_error("Invalid floor %d seed %d" % [d, i])
				quit(1)
				return
	print("PASS 500 seeds, five floors, quiet landings, Brine Cells and Beacon Stair")
	quit()

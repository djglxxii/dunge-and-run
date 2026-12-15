extends RefCounted

const START = Vector2i(7, 13)
const GATE = Vector2i(7, 2)
const DOWN = Vector2i(7, 1)
const DIR = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const VAULT = [
	"###############",
	"#####.....#####",
	"#####.....#####",
	"###...#.#...###",
	"###.........###",
	"###...#.#...###",
	"#####.....#####",
	"######...######",
	"#######.#######",
	"######...######",
	"######...######",
	"######...######",
	"#######.#######",
	"#######.#######",
	"###############"
]


static func open(plan, p):
	return (
		p.x >= 0
		and p.y >= 0
		and p.y < plan.size()
		and p.x < plan[p.y].length()
		and plan[p.y][p.x] == "."
	)


static func distances(plan, blocked):
	var frontier = [START]
	var dist = {START: 0}
	for p in frontier:
		for d in DIR:
			var n = p + d
			if n != blocked and open(plan, n) and not dist.has(n):
				frontier.append(n)
				dist[n] = dist[p] + 1
	return dist


static func make(run_seed, depth):
	var rng = RandomNumberGenerator.new()
	rng.seed = run_seed * 7919 + depth * 151
	var plan = []
	var f = {
		"plan": plan,
		"level": depth,
		"pins": [],
		"marks": {START: "up"},
		"foes": [],
		"seen": {},
		"unlocked": false,
		"key": false,
		"secret": false,
		"call": 8.0
	}
	if depth == 2:
		f.plan = VAULT.duplicate()
		f.foes = [[3, Vector2i(7, 5), 405]]
		return f
	# Carve a spanning tree of odd cells. Widen junctions into chambers,
	# keeping the top two rows exclusively for the exit and its lock.
	for y in 15:
		plan.append("###############")
	var stack = [START]
	plan[13][7] = "."
	while stack:
		var options = []
		var p = stack.back()
		for d in DIR:
			var n = p + d * 2
			if n.y >= 3 and n.y <= 13 and n.x >= 1 and n.x <= 13 and not open(plan, n):
				options.append(d)
		if options.is_empty():
			stack.pop_back()
		else:
			var dir = options[rng.randi_range(0, options.size() - 1)]
			for i in 2:
				p += dir
				plan[p.y][p.x] = "."
			stack.append(p)
	for i in 6:
		var x = 2 * rng.randi_range(1, 6)
		var y = 2 * rng.randi_range(2, 6)
		if i == 0:
			x = 6
			y = 12
		for a in range(y - 1, y + 2):
			for b in range(x - 1, x + 2):
				plan[a][b] = "."
	plan[12][7] = "."
	plan[2][7] = "."
	plan[1][7] = "."
	var dist = distances(plan, GATE)
	var options = dist.keys().filter(func(p): return dist[p] >= 6 and p != Vector2i(7, 3))
	options.sort_custom(func(a, b): return dist[a] > dist[b])
	var puzzle = options.pop_at(rng.randi_range(0, options.size() / 4))
	var chest = options.pop_at(rng.randi_range(0, options.size() - 1))
	var secret = Vector2i(14 if rng.randi() % 2 else 0, 2 * rng.randi_range(2, 6) + 1)
	plan[secret.y][secret.x] = "."
	f.marks[GATE] = "door"
	f.marks[DOWN] = "down"
	f.marks[puzzle] = "key" if depth == 0 else "plate"
	f.marks[chest] = "chest"
	f.marks[secret] = "secret"
	f.foes.append([0, Vector2i(7, 11), 110 + 20 * depth])
	for i in 3 + depth:
		var k = 1 if i == 0 else (0 if i == 1 else 2)
		f.foes.append([k, options.pop_at(rng.randi_range(0, options.size() - 1)), [120, 58, 42][k]])
	return f


static func valid(f):
	var reach = distances(f.plan, GATE)
	if f.level == 2:
		return reach.has(f.foes[0][1])
	if reach.has(DOWN) or not distances(f.plan, null).has(DOWN):
		return false
	for p in f.marks:
		if p not in [GATE, DOWN] and not reach.has(p):
			return false
	var used = {}
	for foe in f.foes:
		var p = foe[1]
		if not reach.has(p) or used.has(p) or f.marks.has(p):
			return false
		used[p] = true
	return true

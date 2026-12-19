extends "res://scripts/game.gd"

const Layout = preload("res://scripts/layout.gd")
const TITLES = ["The Drowned Lock", "The Weigh House", "The Sluice Rows", "The Deep Cells", "Gaoler’s Vault"]
const BEACON_TITLES = ["Shutter Hall", "The Lantern Walk", "The Oil Store", "The Lens Gallery", "Twin Lights"]
const STARTS = ["Brine Cells", "Beacon Stair"]
const PATHS = {
	"Brine Cells": ["Ore Barge", "Fog Buoy"],
	"Beacon Stair": ["Fog Buoy", "Stranded Crew"],
	"Fog Buoy": ["Pump House"], "Ore Barge": ["Pump House"], "Stranded Crew": ["Pump House"],
	"Pump House": ["Glass Kiln", "Salt Vault"],
	"Glass Kiln": ["The Tide Bell"], "Salt Vault": ["The Tide Bell"], "The Tide Bell": []
}
const STOPS = ["Ore Barge", "Fog Buoy", "Stranded Crew"]
const BATTLES = ["Fog Buoy", "Stranded Crew"]
const ARENAS = ["Pump House", "Glass Kiln", "Salt Vault", "The Tide Bell", "Fog Buoy", "Stranded Crew"]
const ZONES = ["Valve Junction", "The Mirror Floor", "Crystal Passage", "Flooded Belfry", "Fog Buoy", "Stranded Crew"]
const GOALS = ["Break the Pumpwright’s call", "Defeat both glassworkers", "Break the Warden’s armor", "Watch the bell for a sweep", "Silence the Wicklings", "Clear the deck to rescue the crew"]
var trail = []
var upgrades = []
var gems = 0
const FILTERS = ["Keep all", "Salvage power 3–4", "Salvage power 3–6", "Salvage all"]
var dungeon = "Brine Cells"
var stop = ""
var materials = 0
var salvage = 0

# Everything a save holds. There is one save format: SAVE_VERSION.
const SAVE_VERSION = 1
const FIELDS = [
	"careers", "party", "recruits", "items", "equipment", "supplies",
	"world_seed", "revision", "depth", "floors", "tile", "facing", "order",
	"hp", "energy", "mana", "venom", "cooldown", "cast_cd", "charges", "alternate", "smoke",
	"gold", "potions", "wear", "xp", "level", "bag", "paid", "fatigue",
	"won", "home", "shield", "guardian", "day", "report", "journal", "speed",
	"trail", "upgrades", "gems", "dungeon", "stop", "materials", "salvage"
]
const BASE_HP = [100, 76, 52, 68, 74]
const STATS = [
	[51, 36, 48, 31, 35, 34, 35],
	[34, 50, 38, 34, 36, 39, 45],
	[30, 36, 32, 52, 44, 39, 34],
	[35, 34, 40, 42, 51, 38, 37],
	[38, 49, 37, 35, 39, 37, 43]
]
const PRIMARY = [0, 1, 3, 4, 1]
# Levels are rare. Each one takes more than the last: 500 XP for the second,
# 1,000 more for the third, 1,500 more for the fourth.
const LEVEL_HP = 10
const LEVEL_POWER = 2
# Every hired adventurer, in hiring order. A career's index is its identity:
# equipment, supplies, alternate and cast_cd are indexed the same way.
var careers = []
# Career index in each of the four party slots, -1 while a slot is empty.
var party = [-1, -1, -1, -1]
# Candidates waiting at the Guild Hall. They change whenever a day passes.
var recruits = []
var items = []
var equipment = []
var sheet = false
var focused = 0
var world_seed = randi_range(10000, 99999)
var revision = 0
var depth = 0
var floors = []
var state = {}
var home = true
var won = false
var gold = 40
const DRAUGHT = "Draught"
const SMOKE = "Smoke"
const SUPPLY_TYPES = [DRAUGHT, SMOKE, ""]
var supplies = []
var used_supplies = {}
var potions = 3
var xp = 0
var paid = {}
var bag = []
var hazard
var trigger_tile
var day = 1
var report = "Visit the Guild Hall to recruit four adventurers."
var dialog = ""
var seed_text = ""
var full_map = false
const SLOT = "user://campaign"
var slot_path = SLOT
var saving = true


func _ready():
	expedition = true
	if saving and slot_path == SLOT:
		combat_log.path = "user://combat.jsonl"
	# A new campaign starts with an empty roster and a hall full of recruits.
	HEROES = ["", "", "", ""]
	HP = [0, 0, 0, 0]
	hp = [0, 0, 0, 0]
	ghost = [0., 0., 0., 0.]
	charges = [0, 0, 0, 0]
	alternate = []
	cast_cd = []
	if recruits.is_empty():
		refresh_recruits()
	super()
	if saving and FileAccess.file_exists(slot_path + ".auto"):
		load_trip("auto")


func _exit_tree():
	combat_log.finish(self, "quit")


func build():
	floors = []
	if dungeon in ARENAS:
		var arena = Layout.arena(dungeon)
		floors.append(arena)
		return Layout.valid(arena)
	for d in Layout.FLOORS:
		var f = Layout.make(world_seed + revision * 100003, d, dungeon == "Beacon Stair")
		if not Layout.valid(f):
			push_error("Invalid layout at seed " + str(world_seed))
			return false
		floors.append(f)
	return true


func stash():
	if home or state.is_empty():
		return
	state.escape_time = grace
	state.live = []
	for e in enemies:
		var data = {}
		for k in [
			"tile",
			"kind",
			"hp",
			"max",
			"dir",
			"phase",
			"called",
			"alert",
			"turns",
			"step",
			"awake",
			"guard",
			"reel",
			"band",
			"post",
			"reward"
		]:
			data[k] = e[k]
		state.live.append(data)


func dispose():
	combat_log.finish(self, "abandoned")
	if cells and is_instance_valid(cells):
		cells.free()
	cells = null
	fx.clear()
	freeze = 0.
	shake = 0.
	thud = 0.
	kick = 0.
	hud.position = Vector2.ZERO
	enemies.clear()
	caller = null
	target = null
	reset_combat()
	page = ""
	grace = 0.
	hud.selected = -1
	hud.hits.clear()
	start_pos = null
	motion = 0.
	help = false
	full_map = false
	sheet = false
	dialog = ""
	done = ""
	notice = 0
	engaged = false


# Keep stair arrivals quiet until the party leaves the landing. Turning,
# opening menus and waiting never consume this protection.
func on_landing():
	if not state.has("landing"):
		return false
	var offset = (tile - state.landing).abs()
	if offset.x + offset.y >= 2:
		state.erase("landing")
		return false
	return true


func detect():
	if not on_landing():
		super()


func roam(dt):
	if not on_landing():
		super(dt)


# A returning patrol can leave a group blocking the only exit from a stair. Move its living members together, keeping HP.
func clear_landing():
	var dist = Layout.distances(state.plan, null if state.unlocked else gate(), tile)
	var moved = {}
	for e in enemies:
		if e.hp <= 0 or dist.get(e.tile, 4) >= 4:
			continue
		if not moved.has(e.tile):
			for p in dist:
				if dist[p] >= 4 and cells.walkable(p) and not occupied(p) and not state.marks.has(p):
					moved[e.tile] = p
					break
		if moved.has(e.tile):
			e.tile = moved[e.tile]
			e.pos = cells.world(e.tile) + Vector3.UP * e.pos.y
			e.sprite.position = e.pos


func enter(d, p, orientation):
	dispose()
	home = false
	depth = d
	state = floors[d]
	if p in [start(), down()] and dungeon not in BATTLES:
		state.landing = p
	tile = p
	facing = orientation
	goal_angle = -facing * PI / 2.
	cells = Cells.new()
	cells.plan = state.plan
	cells.floor_state = state
	add_child(cells)
	cells.cam.position = eye()
	cells.cam.rotation.y = goal_angle
	seen = state.seen
	reveal()
	grace = state.get("escape_time", 0.)
	setup_hazard()
	if state.has("live"):
		for data in state.live:
			spawn(data.kind, data.tile, data.max, 0.)
			var e = enemies.back()
			e.merge(data, true)
			bands = maxi(bands, e.band)
			e.ghost = float(e.hp)
			e.sprite.visible = e.hp > 0
	else:
		for i in state.foes.size():
			var spec = state.foes[i]
			spawn(spec[0], spec[1], spec[2], 0.)
			enemies.back().reward = i
	if state.get("landing") == tile:
		clear_landing()
	for e in enemies:
		if e.kind == 1:
			caller = e
			bell_light = cells.light_at(e.pos, Cells.AMBER, 1, 2.8)
	cycle()
	tell(zone() + "   •   " + objective())
	detect()


func row_of(place):
	if place in STARTS:
		return 0
	if place in STOPS:
		return 1
	if place == "Pump House":
		return 2
	return 4 if place == "The Tide Bell" else 3


func routes():
	return STARTS if trail.is_empty() else PATHS[trail.back()]


func reset_floors():
	if floors:
		revision += 1
	floors = []
	state = {}
	depth = 0


func visit(place):
	if not home or place not in routes():
		return
	if place != "Ore Barge":
		if not party_ready():
			return tell(RECRUIT_HINT)
		if hp.max() <= 0:
			return tell("Rest at the Inn to recover")
		if dungeon != place:
			reset_floors()
			dungeon = place
			won = false
			cleared = false
		depart()
		return

	stop = place
	trail.append(place)
	dialog = ""
	materials += 8
	report = "Ore Barge   •   +8 metal for repairs"
	save_trip("auto")


# The rescued Ranger signs on with 100 XP. With the roster full, they wait
# among the Guild Hall's recruits instead.
func rescue_crew():
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([world_seed, "crew"])
	var c = new_recruit(rng, 4)
	c.xp = 100
	if careers.size() >= ROSTER_CAP:
		recruits.push_front(c)
		return "%s the Ranger waits at the Guild Hall with 100 XP" % c.name
	var id = sign_on(c)
	return "%s the Ranger joins %s with 100 XP" % [c.name, "the party" if id in party else "the bench"]


func depart():
	if not home or won:
		return
	if not party_ready():
		tell(RECRUIT_HINT)
		return
	if hp.max() <= 0:
		tell("Rest at the Inn to recover")
		return
	if floors.is_empty() and not build():
		return
	# Race, portrait and attributes lock once a hero has been on an expedition.
	for id in party:
		careers[id].veteran = true
	var pos = floors[depth].get(
		"retry", Layout.START + Vector2i.UP if dungeon in BATTLES else Layout.start(floors[depth])
	)
	enter(depth, pos, floors[depth].get("direction", 0))
	save_trip("auto")


func leave(defeat = false):
	if home:
		return
	if engaged and not defeat:
		return tell("Disengage before leaving")
	if defeat:
		combat_log.finish(self, "defeat")
	state.retry = tile
	state.direction = facing
	stash()
	var result = "Retreated   •   Dungeon progress preserved"
	if won:
		if dungeon not in trail:
			trail.append(dungeon)
		result = dungeon + " cleared   •   Choose the next stop on the Reach map"
		if dungeon in BATTLES and not stop:
			stop = dungeon
			if dungeon == "Stranded Crew":
				result = "Crew rescued   •   " + rescue_crew()
			else:
				potions += 3
				result = "Fog Buoy secured   •   +3 draughts"
		elif dungeon == "The Tide Bell":
			result = "Bell Diver defeated   •   Saltglass Reach complete"
		elif dungeon == "Pump House":
			result = "Pump House cleared   •   Apothecary available at the Guild"
		elif dungeon in STARTS:
			result = dungeon + " cleared   •   Training Grounds available at the Guild"
	else:
		for i in 4:
			var c = careers[identity(i)]
			c.stress = mini(100, c.stress + (30 if defeat else 12))
		fatigue = min(100, fatigue + (35 if defeat else 15))
		wear = min(100, wear + (38 if defeat else 7))
		if defeat:
			result = "Party fallen   •   Recover at the Inn"
	day += 1
	refresh_recruits()
	report = result
	dispose()
	home = true
	if dungeon in BATTLES and not won:
		reset_floors()
		if not defeat:
			report = "Escaped   •   Choose a stop or retry the fight"
	shield = 0.
	if defeat:
		cooldown.fill(0)
		cast_cd.fill(0)
	save_trip("auto")


func rest():
	smoke = 1
	mana.fill(100.)
	cooldown.fill(0)
	cast_cd.fill(0)
	for i in 4:
		charges[i] = full_charges(i)
	venom.fill(0.)
	hp = HP.duplicate()
	energy.fill(100.)
	for c in careers:
		c.stress = maxi(0, c.stress - 35)
		c.erase("hp")
		c.erase("charges")
	day += 1
	refresh_recruits()
	fatigue = 0
	if not won:
		reset_floors()
	report = "Party rested   •   Health and energy restored"
	save_trip("auto")


func node_key(place, key):
	return place + "/" + key


func reward(id, coins, points, item = ""):
	var k = node_key(dungeon, "%d/%s" % [depth, id])
	if paid.has(k):
		return false
	paid[k] = true
	gold += coins
	var rose = false
	xp += points
	level = level_of(xp)
	if 0 in upgrades:
		for bid in bench():
			var reserve = careers[bid]
			var prior = level_of(reserve.xp)
			reserve.xp += points / 2
			if reserve.get("hp", 0) > 0:
				reserve.hp += LEVEL_HP * (level_of(reserve.xp) - prior)
	for i in 4:
		var c = careers[identity(i)]
		var before = level_of(c.xp)
		c.xp += points
		var gained = LEVEL_HP * (level_of(c.xp) - before)
		HP[i] += gained
		if hp[i] > 0:
			hp[i] += gained
		if gained:
			rose = true
	if item and item != "Healing draught":
		var power = 3 + abs(hash([world_seed, k])) % 5
		if item == "Tide Crown":
			power = 10
		elif item == "Kilnheart":
			power = 8
		if salvage == 3 or power <= [0, 4, 6, 7][salvage]:
			materials += power
			item += " salvaged   +%d metal" % power
		else:
			bag.append(item)
			items.append({"name": item, "power": power, "guard": item in ["Breakwater", "Salt Prism"]})
			for pid in party:
				if equipment[pid] < 0:
					equipment[pid] = items.size() - 1
					break
	tell(("%s   •   " % item if item else "") + "+%d gold   •   +%d XP" % [coins, points])
	if rose:
		log_event("The party reaches level %d" % level)
		tell("Level %d!   •   Stronger, tougher, and a perk waits at the Guild" % level)
		sound(880)
	return true


func victory():
	super()
	fatigue = mini(100, fatigue + 2)
	if dungeon in BATTLES and not won and hp.max() > 0 and not enemies.any(func(e): return e.hp > 0):
		won = true
		cleared = true
		reward("battle", 24, 60)
		tell("Victory   •   X to return to Hearthwatch")


func on_kill(e):
	if dungeon in BATTLES:
		return
	if e.kind >= 3:
		if e.kind == 6 and enemies.any(func(f): return f.kind == 6 and f.hp > 0):
			tell("The surviving glassworker burns brighter   •   +13 damage")
			return
		won = true
		cleared = true
		if e.kind == 7:
			gems += 3
		var elite = e.kind in [6, 8]
		# The boss of a full dungeon carries most of its XP: beating one is
		# what takes a new party to level 2.
		var points = 400 if dungeon in STARTS else (150 if elite else 100)
		reward("boss", 180 if elite else 125, points, DROPS[e.kind])
		sound(880)
	elif e.reward >= 0:
		reward(str(e.reward), 8, 20)
	wear = min(100, wear + 1)


func summon_tiles():
	var options = []
	for p in Layout.distances(state.plan, gate() if not state.unlocked else null, tile):
		if p != tile and not occupied(p) and cells.walkable(p) and tile.distance_to(p) <= 3:
			options.append(p)
	if dungeon in ["Pump House", "The Tide Bell"]:
		var flanks = []
		for side in [-1, 1]:
			var wing = options.filter(func(p): return (p.x - tile.x) * side > 0 and tile.distance_to(p) >= 2)
			if wing:
				wing.sort_custom(func(a, b): return abs(a.y - tile.y) < abs(b.y - tile.y))
				flanks.append(wing[0])
		if flanks.size() == 2:
			return flanks
	options.sort_custom(func(a, b): return tile.distance_to(a) < tile.distance_to(b))
	return options.slice(0, 2)


func remove_mark(p):
	state.marks.erase(p)
	cells.blocked.erase(p)
	cells.fixtures[p].hide()


func objective():
	if won:
		return "X   Extract to Hearthwatch"
	if dungeon in ARENAS:
		return GOALS[ARENAS.find(dungeon)]
	if Layout.boss(state):
		return "Break guard before the second light" if dungeon == "Beacon Stair" else "Guard the swing, then attack"
	if state.unlocked:
		return "Find the north stair"
	if "plate" in state.marks.values():
		return "Find the pressure plate"
	return "Unlock the north gate" if state.key else "Find the brass key"


func reveal():
	super()
	for d in Cells.DIR:
		for n in range(1, 4):
			var p = tile + d * n
			if p == gate() and state.marks.get(p) == "door":
				seen[p] = true
			if not cells.walkable(p):
				break


func hint():
	var p = tile + Cells.DIR[facing]
	var kind = state.marks.get(p, "")
	if state.marks.get(tile) == "chest":
		return "F   Open chest"
	if kind == "secret" and not state.secret:
		return "F   Inspect loose masonry"
	if kind == "door":
		return "F   Test the gate"
	if kind == "chest" or kind == "secret":
		return "F   Open chest"
	if tile == down() and depth + 1 < floors.size():
		return ("F   Climb to floor " if dungeon == "Beacon Stair" else "F   Descend to floor ") + str(depth + 2)
	if tile == start() and depth > 0:
		return "F   Return to floor " + str(depth)
	return objective()


func interact():
	if engaged:
		return trigger_hazard()
	if state.marks.get(tile) == "chest":
		return collect(tile)
	if motion > 0:
		return
	var p = tile + Cells.DIR[facing]
	var kind = state.marks.get(p, "")
	if kind == "secret" and not state.secret:
		state.secret = true
		cells.blocked.erase(p)
		cells.fixtures[p].hide()
		var room = cells.anchor(cells.world(p))
		cells.fixtures[p] = room
		cells.block(room, Vector3.UP * .46, Vector3(1.44, .92, .9), 3)
		cells.block(room, Vector3.UP * .62, Vector3(1.5, .07, .94), 5)
		cells.stamp(room, "HIDDEN CACHE", 1.5)
		reveal()
		sound(280)
		tell("A hidden cell!   •   F to search")
	elif kind == "door":
		if state.key:
			unseal()
		else:
			tell(objective())
	elif kind in ["chest", "secret"]:
		collect(p)
	elif (tile == down() and depth + 1 < floors.size()) or (tile == start() and depth > 0):
		if engaged:
			return tell("Finish the fight before changing floors")
		var descending = tile == down()
		var to = floors[depth + 1 if descending else depth - 1]
		stash()
		enter(
			depth + 1 if descending else depth - 1,
			Layout.start(to) if descending else Layout.down(to),
			0 if descending else 2
		)
		save_trip("auto")
	else:
		tell(hint())


func unseal():
	state.unlocked = true
	remove_mark(gate())
	reveal()
	tell("The shutter lifts" if dungeon == "Beacon Stair" else "The north gate opens")
	sound(164)


func collect(p):
	var kind = state.marks.get(p, "")
	if kind == "key":
		state.key = true
		remove_mark(p)
		tell("Brass key   •   Face the north gate and press F")
		sound(660)
	elif kind == "plate":
		remove_mark(p)
		unseal()
	elif kind in ["chest", "secret"]:
		remove_mark(p)
		var found = reward(
			kind,
			32,
			10,
			# Every other floor hides a relic. The rest hide a second draught.
			["Tideglass", "Copper seal"][depth / 2 % 2] if kind == "secret" and depth % 2 else "Healing draught"
		)
		if not found:
			tell("Already claimed on this expedition")
		elif kind == "chest" or depth % 2 == 0:
			potions += 1
		sound(880)


func move(step, turn):
	if dungeon in BATTLES:
		return tell(objective())
	var old = tile
	super(step, turn)
	if old != tile:
		if not engaged or state.marks.get(tile) in ["key", "plate"]:
			collect(tile)
		if not state.has("steps"):
			state.steps = 0
		state.steps += 1
		if state.steps % 50 == 0:
			fatigue = mini(100, fatigue + 1)


func tick(dt):
	super(dt)
	if done:
		leave(true)
		return
	for i in 4:
		energy[i] = min(energy[i], max_energy())


# Assignments belong to roster identities, including the reserve. The party
# spends from one shared stock, so assigning a slot never duplicates an item.
func cycle_supply(i, slot):
	if engaged or identity(i) < 0:
		return
	var belt = supplies[identity(i)]
	belt[slot] = SUPPLY_TYPES[(SUPPLY_TYPES.find(belt[slot]) + 1) % SUPPLY_TYPES.size()]
	if home:
		save_trip("auto")


func reset_combat():
	super()
	used_supplies.clear()


func ready_slot(i, item):
	for slot in 2:
		if supplies[identity(i)][slot] == item and not used_supplies.has(Vector2i(i, slot)):
			return slot
	return -1


func supply_error(i, slot):
	var item = supplies[identity(i)][slot]
	if not item:
		return "Empty   •   Open I to assign a consumable"
	if hp[i] <= 0:
		return "Fallen heroes cannot use supplies"
	if engaged and (not available(i) or ally_pick):
		return "Requires " + HEROES[i] + "’s turn and a free action"
	if used_supplies.has(Vector2i(i, slot)):
		return "Used   •   Refills after combat if in stock"
	if item == DRAUGHT:
		if potions < 1:
			return "No draughts left"
		if hp[i] >= HP[i]:
			return HEROES[i] + " is at full health"
	else:
		if not smoke:
			return "No smoke left   •   Rest at the Inn"
		if not engaged:
			return "Smoke   •   Escape during combat with a clear path"
		if not odds():
			return "Smoke needs an open escape route"
	return ""


func use_supply(i, slot):
	var reason = supply_error(i, slot)
	if reason:
		return tell(reason)
	if supplies[identity(i)][slot] == DRAUGHT:
		drink(i, slot)
	else:
		flee(true)


func flee(use_smoke = false):
	if use_smoke and has_turn():
		var h = active_hero()
		if ready_slot(h, SMOKE) < 0:
			return tell("No smoke equipped")
		if not available(h) or ally_pick:
			return tell("Finish or cancel the current action first")
	var in_battle = engaged and dungeon in BATTLES
	super(use_smoke)
	if in_battle and not engaged:
		leave()


# P gives a draught to the most wounded ally. Card clicks target the owner.
func draught_power():
	return 55 if 1 in upgrades else 40


func drink(who = -1, slot = -1):
	if potions < 1:
		return tell("No draughts left")
	var giver = active_hero()
	if engaged:
		if not available(giver) or ally_pick:
			return tell("A ready hero must give the draught")
		if slot < 0:
			slot = ready_slot(giver, DRAUGHT)
		if slot < 0:
			return tell("No ready draught slot on " + HEROES[giver])
	if who < 0:
		for i in 4:
			if hp[i] > 0 and hp[i] < HP[i] and (who < 0 or HP[i] - hp[i] > HP[who] - hp[who]):
				who = i
	if who < 0 or hp[who] <= 0 or hp[who] >= HP[who]:
		return tell("No wounds to mend")
	if engaged:
		used_supplies[Vector2i(giver, slot)] = true
	else:
		giver = who
	combat_log.event(self, "action", HEROES[giver], HEROES[who], {"move": "Draught", "slot": slot + 1})
	potions -= 1
	var before = hp[who]
	hp[who] = min(HP[who], hp[who] + draught_power())
	combat_log.event(self, "heal", HEROES[giver], HEROES[who], {"move": "Draught", "hp": hp[who] - before})
	sound("heal")
	effect(
		"card",
		{"hero": who, "text": "+%d" % (hp[who] - before), "hue": Color.GREEN_YELLOW, "glow": true},
		1.
	)
	tell("Draught   •   " + HEROES[who])
	if engaged:
		finish(giver, .35)


const DEFAULT_NAMES = ["Brom", "Vera", "Orrin", "Nia", "Ash"]
# Total adventurers on the books, party and bench together.
const ROSTER_CAP = 8
const RECRUIT_NAMES = [
	"Brom", "Vera", "Orrin", "Nia", "Ash", "Edda", "Corin", "Hale", "Wren", "Mira",
	"Silas", "Bryn", "Odo", "Kael", "Ilsa", "Rook", "Fenn", "Talia", "Garth", "Petra",
	"Iven", "Sela", "Doran", "Quill", "Maren", "Tove", "Arlo", "Rhea", "Bram", "Lune"
]
const RECRUIT_HINT = "Recruit four adventurers at the Guild Hall"
const RACES = ["Human", "Elf", "Dwarf", "Halfling"]
const ATTRS = ["STR", "DEX", "CON", "INT", "WIS", "CHA", "LCK"]
const PERKS = {
	"Vigor": "+12 max HP", "Precision": "+2 damage", "Iron skin": "−2 incoming damage",
	"Quick hands": "+8 DEX", "Discipline": "+7 primary", "Resilience": "+9 CON"
}
const BUILDINGS = ["Training Grounds", "Apothecary", "Jeweler"]
const PRICES = [65, 90, 100]
# Guild Hall selection: a hired hero by career index, or a recruit by place in
# the pool. At most one is set.
var member = -1
var candidate = -1
var editing_name = false
var draft_name = ""


func hero_name(id):
	return careers[id].get("name", DEFAULT_NAMES[id % DEFAULT_NAMES.size()])


func party_ready():
	return not party.has(-1)


# Hired heroes outside the party.
func bench():
	return range(careers.size()).filter(func(id): return id not in party)


# Race, portrait and attributes stay open until a hero's first expedition.
func editable(id):
	return id >= 0 and not careers[id].get("veteran", false)


func portrait_of(c):
	return c.get("face", c["class"])


func face(i):
	return portrait_of(careers[party[i]])


func cls(i):
	return careers[party[i]]["class"]


func full_charges(i):
	return 5 if party[i] >= 0 and role(i) >= 2 else 0


func new_recruit(rng, k, taken = []):
	taken = taken + careers.map(func(c): return c.name) + recruits.map(func(c): return c.name)
	var names = RECRUIT_NAMES.filter(func(n): return n not in taken)
	return {
		"class": k,
		"name": names[rng.randi_range(0, names.size() - 1)],
		"race": rng.randi_range(0, RACES.size() - 1),
		"face": k,
		"seed": rng.randi(),
		"xp": 0,
		"stress": 0,
		"injury": 0,
		"practice": 0
	}


# A fresh pool every day. It always holds one of each class plus one more, so a
# balanced party is always on offer, but duplicates are the player's call.
func refresh_recruits():
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([world_seed, day, "recruits"])
	var classes = range(CLASSES.size())
	classes.append(rng.randi_range(0, CLASSES.size() - 1))
	recruits = []
	var taken = []
	while classes:
		var c = new_recruit(rng, classes.pop_at(rng.randi_range(0, classes.size() - 1)), taken)
		taken.append(c.name)
		recruits.append(c)
	candidate = -1


# Add a hero to the roster and give them the first empty party slot, if any.
func sign_on(c):
	c = c.duplicate(true)
	careers.append(c)
	equipment.append(-1)
	supplies.append([DRAUGHT, SMOKE])
	alternate.append(false)
	cast_cd.append(0)
	var id = careers.size() - 1
	var slot = party.find(-1)
	if slot >= 0:
		seat(id, slot)
	return id


# The classic four at their classes' base attributes. Tests and balance runs
# start here instead of recruiting.
func hire_starters():
	for k in 4:
		sign_on({"class": k, "name": DEFAULT_NAMES[k], "xp": 0, "stress": 0, "injury": 0, "practice": 0})


func hire(n):
	if n < 0 or n >= recruits.size():
		return
	if careers.size() >= ROSTER_CAP:
		return tell("Roster full   •   %d adventurers" % ROSTER_CAP)
	var c = recruits.pop_at(n)
	var id = sign_on(c)
	member = id
	candidate = -1
	report = "%s the %s %s" % [c.name, CLASSES[c["class"]], "joins the party" if id in party else "waits on the bench"]
	tell(("Party complete   •   Embark from the Reach map" if party_ready() and id in party else report))


# Put a hired hero into a party slot. Whoever held it moves to the bench and
# keeps their health and charges there.
func seat(id, slot):
	if party[slot] >= 0:
		unseat(slot)
	party[slot] = id
	var c = careers[id]
	roster()
	hp[slot] = mini(c.get("hp", HP[slot]), HP[slot])
	ghost[slot] = hp[slot]
	energy[slot] = max_energy()
	mana[slot] = 100.
	cooldown[slot] = 0
	venom[slot] = 0.
	charges[slot] = c.get("charges", full_charges(slot))
	c.erase("hp")
	c.erase("charges")


func unseat(slot):
	var c = careers[party[slot]]
	c.hp = hp[slot]
	c.charges = charges[slot]
	party[slot] = -1
	hp[slot] = 0
	ghost[slot] = 0.
	charges[slot] = 0
	roster()


func stat_roll(c, roll):
	var values = STATS[c["class"]].duplicate()
	# Recruits carry their own seed, so no two roll alike. Heroes from older
	# saves keep their class's base set.
	if roll > 0 or c.has("seed"):
		var rng = RandomNumberGenerator.new()
		rng.seed = hash([c.seed, roll]) if c.has("seed") else hash([world_seed, c["class"], roll])
		for n in values.size():
			values[n] += rng.randi_range(-4, 4)
	return values


static func level_of(points):
	var n = 1
	while points >= 250 * n * (n + 1):
		n += 1
	return n


# XP still needed for the next level.
static func to_next(points):
	var n = level_of(points)
	return 250 * n * (n + 1) - points


func pending_perk(id):
	var c = careers[id]
	return level_of(c.xp) - 1 > c.get("perks", []).size()


func offers(id):
	var c = careers[id]
	var chosen = c.get("perks", [])
	var pool = PERKS.keys().filter(func(k): return k not in chosen)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([world_seed, id, chosen.size()])
	var result = []
	while pool:
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	if c.get("rerolled", false):
		result.reverse()
	return result.slice(0, 3)


func guild_action(cmd):
	var c = careers[member] if member >= 0 else {}
	editing_name = false
	if cmd.begins_with("member"):
		member = int(cmd.substr(6))
		candidate = -1
	elif cmd.begins_with("pool"):
		candidate = int(cmd.substr(4))
		member = -1
	elif cmd.begins_with("hire"):
		hire(int(cmd.substr(4)))
	elif cmd == "map":
		if not party_ready():
			return tell(RECRUIT_HINT)
		editing_name = false
		dialog = "map"
		return
	elif cmd == "bench" and member in party:
		unseat(party.find(member))
		tell(hero_name(member) + " moves to the bench")
	elif cmd == "join" and member >= 0 and member not in party:
		if party_ready():
			return tell("Party full   •   Choose who to replace")
		seat(member, party.find(-1))
		tell(hero_name(member) + " joins the party")
	elif cmd.begins_with("replace") and member >= 0 and member not in party:
		var slot = int(cmd.substr(7))
		var out = hero_name(party[slot])
		seat(member, slot)
		tell("%s replaces %s" % [hero_name(member), out])
	elif cmd.begins_with("pos") and member in party:
		var at = order.find(party.find(member))
		var to = int(cmd.substr(3))
		var other = order[to]
		order[to] = order[at]
		order[at] = other
	elif cmd.begins_with("build"):
		var n = int(cmd.right(1))
		if trail.size() < [1, 3, 4][n] or n in upgrades:
			return
		if gold < PRICES[n]:
			return tell("Not enough gold")
		gold -= PRICES[n]
		upgrades.append(n)
		if n == 2:
			gems += 1
		tell(BUILDINGS[n] + " upgraded")
	elif cmd == "socket" and 2 in upgrades:
		if member < 0:
			return tell("Select a hero first")
		var item = equipment[member]
		if item < 0 or gems < 1 or items[item].get("socket", false):
			return tell("Equip an unsocketed relic and bring one gem")
		gems -= 1
		items[item].power += 2
		items[item].socket = true
		tell(items[item].name + "   •   +2 power")
	elif member < 0:
		pass
	elif cmd == "reroll" and pending_perk(member) and not c.get("rerolled", false):
		c.rerolled = true
	elif cmd in PERKS and pending_perk(member) and cmd in offers(member):
		c.perks = c.get("perks", []) + [cmd]
		c.rerolled = false
		if cmd == "Vigor":
			var slot = party.find(member)
			roster()
			if slot >= 0:
				if hp[slot] > 0:
					hp[slot] += 12
			elif c.has("hp") and c.hp > 0:
				c.hp += 12
	elif cmd == "name":
		editing_name = true
		draft_name = ""
	elif editable(member):
		if cmd == "portrait":
			c.face = (portrait_of(c) + 1) % 5
		elif cmd == "race":
			c.race = (c.get("race", 0) + 1) % RACES.size()
		elif cmd.begins_with("roll"):
			c.roll = int(cmd.right(1))
		elif cmd == "refund":
			c.bonus = []
		elif cmd in ATTRS and c.get("bonus", []).size() < 3:
			c.bonus = c.get("bonus", []) + [ATTRS.find(cmd)]
	save_trip("auto")


func guild_key(ev):
	if not editing_name:
		if ev.keycode == KEY_ESCAPE:
			service("cancel")
		elif ev.keycode == KEY_ENTER:
			service("map")
		return
	if ev.keycode == KEY_ESCAPE:
		editing_name = false
	elif ev.keycode == KEY_ENTER and draft_name:
		for id in careers.size():
			if id != member and hero_name(id).to_lower() == draft_name.to_lower():
				return tell("That name is taken")
		careers[member].name = draft_name
		editing_name = false
		roster()
		save_trip("auto")
	elif ev.keycode == KEY_BACKSPACE:
		draft_name = draft_name.left(-1)
	elif ev.unicode >= 32 and draft_name.length() < 6:
		var next = draft_name + String.chr(ev.unicode)
		if next.is_valid_identifier() and hud.font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= 57:
			draft_name = next


func roster():
	for i in 4:
		var id = party[i]
		HEROES[i] = hero_name(id) if id >= 0 else ""
		HP[i] = capacity(id) if id >= 0 else 0


func service(cmd):
	if dialog == "guild" and cmd != "cancel":
		return guild_action(cmd)
	if dialog == "map" and cmd in routes():
		return visit(cmd)
	match cmd:
		"guild":
			editing_name = false
			dialog = "guild"
			if member >= careers.size():
				member = -1
			if candidate >= recruits.size():
				candidate = -1
			if member < 0 and candidate < 0:
				if party_ready() or not recruits:
					member = party[order[0]]
				else:
					candidate = 0
		"map":
			if not party_ready():
				return tell(RECRUIT_HINT)
			dialog = "map"
		"salvage":
			salvage = (salvage + 1) % FILTERS.size()
			save_trip("auto")
		"rest":
			if floors and not won:
				dialog = "rest"
			else:
				rest()
		"confirm":
			var action = dialog
			dialog = ""
			if action == "rest":
				rest()
			elif action == "leave":
				leave()
			elif action == "seed" and seed_text:
				var replacement = get_script().new()
				replacement.world_seed = int(seed_text)
				replacement.saving = false
				get_tree().root.add_child(replacement)
				get_tree().current_scene = replacement
				replacement.combat_log.path = combat_log.path
				replacement.slot_path = slot_path
				replacement.saving = saving
				replacement.save_trip("auto")
				queue_free()
		"cancel":
			dialog = ""
		"seed":
			seed_text = str(randi_range(10000, 99999))
			dialog = "seed"
		"repair":
			if wear == 0:
				return tell("Gear is fully repaired")
			var metal = mini(materials, ceili(wear / 5.0))
			var cost = maxi(0, wear - metal * 5)
			if gold < cost:
				return tell("Not enough gold")
			materials -= metal
			gold -= cost
			wear = 0
			report = "Equipment repaired"
		"buy":
			if gold < 10:
				return tell("Draughts cost 10 gold")
			potions += 1
			gold -= 10
			report = "Healing draught purchased"
		"heal":
			if gold < 15:
				return tell("Treatment costs 15 gold")
			if hp == HP and not careers.any(func(c): return c.injury > 0):
				return tell("Party at full health")
			for c in careers:
				c.injury = 0
			roster()
			for id in bench():
				careers[id].erase("hp")
			gold -= 15
			hp = HP.duplicate()
			report = "Party treated   •   Dungeon preserved"
	if home and not dialog and not is_queued_for_deletion():
		save_trip("auto")


func save_trip(slot):
	if not saving:
		return
	if engaged and slot != "auto":
		return tell("Cannot save during combat")
	stash()
	var data = {"version": SAVE_VERSION}
	for key in FIELDS:
		data[key] = get(key)
	var path = slot_path + "." + slot
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return tell("Save failed")
	file.store_var(data)
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return tell("Save failed")
	if slot != "auto":
		tell("Game saved")


func load_trip(slot):
	var file = FileAccess.open(slot_path + "." + slot, FileAccess.READ)
	if not file:
		return tell("No save in this slot")
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version") != SAVE_VERSION or not data.has_all(FIELDS):
		return tell("Invalid save")
	combat_log.finish(self, "reload")
	dispose()
	for key in FIELDS:
		set(key, data[key])
	member = -1
	candidate = -1
	roster()
	cleared = won
	if not home:
		enter(depth, tile, facing)
	tell("Game restored")


func _process(dt):
	if home:
		notice -= dt
	if not home and not dialog and not full_map and not sheet and not page and not help:
		tick(min(dt, .1))
	else:
		hud.position = Vector2.ZERO
	hud.queue_redraw()


func _input(ev):
	if not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	var k = ev.keycode
	if dialog == "guild":
		return guild_key(ev)
	if dialog:
		if k == KEY_ESCAPE:
			service("cancel")
		elif dialog == "map":
			if k == KEY_S:
				service("salvage")
			elif k >= KEY_1 and k < KEY_1 + routes().size():
				visit(routes()[k - KEY_1])
		elif k == KEY_ENTER:
			service("confirm")
		elif dialog == "seed":
			if k == KEY_BACKSPACE:
				seed_text = seed_text.left(-1)
			elif k >= KEY_0 and k <= KEY_9 and seed_text.length() < 9:
				seed_text += str(k - KEY_0)
		return
	if sheet:
		if k in [KEY_I, KEY_ESCAPE]:
			sheet = false
		if k >= KEY_1 and k <= KEY_4:
			focused = k - KEY_1
		if k == KEY_ENTER and not engaged:
			cycle_item()
		return
	if page:
		menus(k)
		return
	if k == KEY_I and not full_map and not help:
		if not party_ready():
			return tell(RECRUIT_HINT)
		sheet = true
		return
	if full_map:
		if k in [KEY_M, KEY_ESCAPE]:
			full_map = false
		return
	if not help and menus(k):
		return
	if k == KEY_F9:
		return load_trip("quick")
	if k == KEY_F5:
		return save_trip("quick")
	if home:
		if k == KEY_G:
			service("guild")
		if k in [KEY_ENTER, KEY_M]:
			service("map")
		return
	if not help:
		if k == KEY_X:
			if engaged:
				return flee()
			if won:
				leave()
			else:
				dialog = "leave"
			return
		if k == KEY_M and dungeon not in BATTLES:
			full_map = true
		if k == KEY_F:
			interact()
		if k == KEY_P:
			drink()
	super(ev)


func attributes(i):
	return stats(identity(i))


func training(i):
	return mini(24, careers[identity(i)].practice / 2)


func zone():
	if dungeon in ARENAS:
		return ZONES[ARENAS.find(dungeon)]
	return BEACON_TITLES[depth] if dungeon == "Beacon Stair" else TITLES[depth]


func on_retreat_step(p):
	if state.marks.get(p) in ["plate", "key"]:
		collect(p)


func start():
	return Layout.start(state)


func gate():
	return Layout.gate(state)


func down():
	return Layout.down(state)


# Odd floors hang a portcullis over the landing room. The rest hide a floor trap.
func portcullis():
	return depth % 2 == 1


func setup_hazard():
	trigger_tile = Vector2i(7, 7) if Layout.boss(state) else state.get("trap", Vector2i(6, 11))
	hazard = cells.anchor(cells.world(trigger_tile))
	if state.get("sprung", false):
		return
	if portcullis():
		# The gate hangs across the way the watch comes.
		if not state.has("trap") or state.foes[0][1].y == trigger_tile.y:
			hazard.rotation.y = PI / 2
		cells.arch(hazard.position, hazard.rotation.y)
		for n in range(-4, 5):
			cells.block(hazard, Vector3(n * .34, 3.36, 0), Vector3(.09, 1.5, .1), 4)
	else:
		var iron = cells.materials[4].duplicate()
		iron.albedo_color = Color("653829")
		var ember = cells.materials[5].duplicate()
		ember.emission_energy_multiplier = .64
		for n in range(-2, 3):
			var bar = cells.block(hazard, Vector3(0, .045, n * .35), Vector3(2.2, .06, .13), 4)
			bar.material_override = iron
			for x in [-.94, .94]:
				var mark = cells.block(hazard, Vector3(x, .08, n * .35), Vector3(.13, .02, .09), 5)
				mark.material_override = ember
	cells.light_at(hazard.position + Vector3.UP * .35, Color("ff6a28"), 2., 2.1)


func hazard_ready():
	return (
		not state.get("sprung", false)
		and occupied(trigger_tile)
		and tile + Cells.DIR[facing] == trigger_tile
	)


func trigger_hazard():
	if not choice() or not hazard_ready():
		return tell("Face an occupied trap to trigger it")
	var i = active_hero()
	if not available(i):
		return tell("Finish or cancel the cast first")
	combat_log.event(self, "action", HEROES[i], "", {"move": "Trap"})
	state.sprung = true
	var tween = hazard.create_tween()
	if portcullis():
		tween.tween_property(hazard, "position:y", -1.9, .14)
		tween.tween_property(hazard, "position:y", 0., .55)
	else:
		tween.tween_property(hazard, "position:y", .85, .11)
		tween.tween_property(hazard, "position:y", -.2, .35)
	blow = "Trap"
	for e in enemies:
		if e.tile == trigger_tile and e.hp > 0:
			damage_enemy(e, 80, i, "Trap")
			chip(e, BREAK.Trap)
	finish(i, .45)


func identity(i):
	return party[i]


func capacity(id):
	return vitality(careers[id])


func vitality(c):
	return BASE_HP[c["class"]] + LEVEL_HP * (level_of(c.xp) - 1) - c.injury + (12 if "Vigor" in c.get("perks", []) else 0)


func fallen(i):
	var c = careers[identity(i)]
	c.injury = mini(30, c.injury + 10)
	HP[i] = capacity(identity(i))
	hp[i] = mini(hp[i], HP[i])


func stats(id):
	return profile(careers[id])


func profile(c):
	var primary = PRIMARY[c["class"]]
	var result = stat_roll(c, c.get("roll", 0))
	var race = c.get("race", 0)
	if race:
		result[[0, 1, 2, 6][race]] += 4
		result[0] -= 2
	for n in c.get("bonus", []):
		result[n] += 1
	var perks = c.get("perks", [])
	if "Quick hands" in perks:
		result[1] += 8
	if "Discipline" in perks:
		result[primary] += 7
	if "Resilience" in perks:
		result[2] += 9
	result[primary] += c.practice / 4
	return result


func attack_bonus(i):
	var id = identity(i)
	var c = careers[id]
	var item = equipment[id]
	var bonus = items[item].power if item >= 0 and not items[item].guard and wear < 100 else 0
	if item >= 0 and items[item].name == "Sunstring" and weapon(i) not in ["Bow", "Sling"]:
		bonus = 0
	if "Precision" in c.get("perks", []):
		bonus += 2
	return bonus + LEVEL_POWER * (level_of(c.xp) - 1) + (stats(id)[PRIMARY[c["class"]]] - 45) / 3 - c.stress / 25


func reduce_damage(i, amount):
	var id = identity(i)
	var item = equipment[id]
	var armor = items[item].power if item >= 0 and items[item].guard and wear < 100 else 0
	if "Iron skin" in careers[id].get("perks", []):
		armor += 2
	return maxi(1, amount - armor - (stats(id)[2] - 35) / 6)


func practice(i, enemy, a):
	var c = careers[identity(i)]
	if not support(a) and enemy and enemy.reward >= 0:
		var key = node_key(dungeon, "skill/%d/%d" % [depth, enemy.reward])
		if paid.get(key, 0) < 10:
			paid[key] = paid.get(key, 0) + 1
			c.practice += 1


func cycle_item():
	var id = identity(focused)
	if items.is_empty() or id < 0:
		return
	var next = (equipment[id] + 2) % (items.size() + 1) - 1
	if next >= 0:
		var prev = equipment.find(next)
		if prev >= 0:
			equipment[prev] = -1
	equipment[id] = next
	if home:
		save_trip("auto")
